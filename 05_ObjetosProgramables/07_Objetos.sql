/* =====================================================================
   PASO 07. OBJETOS PROGRAMABLES
   ===================================================================== */
USE HotelDB;
GO
-- Vista
CREATE VIEW dbo.vw_SaldoEstadia
AS
SELECT e.EstadiaID, e.ReservacionID, hu.Nombre + ' ' + hu.Apellido AS Huesped,
       e.Estado, e.FechaCheckIn, e.FechaCheckOut,
       dbo.fn_SaldoEstadia(e.EstadiaID) AS SaldoPendiente
FROM dbo.Estadia e
JOIN dbo.Reservacion r ON r.ReservacionID = e.ReservacionID
JOIN dbo.Huesped hu    ON hu.HuespedID = r.HuespedID;
GO

-- Procedimiento 1: consultas parametrizadas (huesped, estado, habitacion, rango de fechas)
CREATE PROCEDURE dbo.usp_ConsultarReservaciones
    @HuespedID    INT         = NULL,
    @Estado       VARCHAR(12) = NULL,
    @HabitacionID INT         = NULL,
    @FechaDesde   DATE        = NULL,
    @FechaHasta   DATE        = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.ReservacionID, hu.HuespedID, hu.Nombre + ' ' + hu.Apellido AS Huesped, r.Estado,
           hb.NumeroHabitacion, th.Nombre AS TipoHabitacion,
           rh.FechaEntrada, rh.FechaSalida, DATEDIFF(DAY, rh.FechaEntrada, rh.FechaSalida) AS Noches,
           rh.TarifaAplicada
    FROM dbo.Reservacion r
    JOIN dbo.Huesped hu ON hu.HuespedID = r.HuespedID
    JOIN dbo.ReservacionHabitacion rh ON rh.ReservacionID = r.ReservacionID
    JOIN dbo.Habitacion hb ON hb.HabitacionID = rh.HabitacionID
    JOIN dbo.TipoHabitacion th ON th.TipoHabitacionID = hb.TipoHabitacionID
    WHERE (@HuespedID    IS NULL OR r.HuespedID = @HuespedID)
      AND (@Estado       IS NULL OR r.Estado = @Estado)
      AND (@HabitacionID IS NULL OR rh.HabitacionID = @HabitacionID)
      AND (@FechaDesde   IS NULL OR rh.FechaSalida  > @FechaDesde)
      AND (@FechaHasta   IS NULL OR rh.FechaEntrada < @FechaHasta)
    ORDER BY rh.FechaEntrada
    OPTION (RECOMPILE);
END
GO

-- Procedimiento 2: modificacion con validaciones (registrar pago parcial)
CREATE PROCEDURE dbo.usp_RegistrarPago
    @EstadiaID  INT,
    @Monto      DECIMAL(12,2),
    @MetodoPago VARCHAR(15),
    @Referencia VARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @Monto IS NULL OR @Monto <= 0
            THROW 50010, 'El monto debe ser mayor que cero.', 1;
        IF @MetodoPago NOT IN ('Efectivo','Tarjeta','Transferencia')
            THROW 50011, 'Metodo de pago invalido.', 1;

        BEGIN TRAN;
            DECLARE @Estado VARCHAR(10), @Saldo DECIMAL(12,2);
            SELECT @Estado = Estado FROM dbo.Estadia WITH (UPDLOCK, HOLDLOCK) WHERE EstadiaID = @EstadiaID;
            IF @Estado IS NULL      THROW 50012, 'La estadia no existe.', 1;
            IF @Estado <> 'Activa'  THROW 50013, 'La estadia ya esta cerrada; no admite pagos.', 1;
            SET @Saldo = dbo.fn_SaldoEstadia(@EstadiaID);
            IF @Monto > @Saldo      THROW 50014, 'El monto excede el saldo pendiente de la estadia.', 1;

            INSERT dbo.Pago (EstadiaID, Monto, MetodoPago, Referencia)
            VALUES (@EstadiaID, @Monto, @MetodoPago, @Referencia);
        COMMIT;

        SELECT @EstadiaID AS EstadiaID, @Monto AS MontoRegistrado, dbo.fn_SaldoEstadia(@EstadiaID) AS SaldoRestante;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- Procedimiento 3: cierre de estadia (check-out)
CREATE PROCEDURE dbo.usp_CerrarEstadia
    @EstadiaID INT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @Estado VARCHAR(10) = (SELECT Estado FROM dbo.Estadia WHERE EstadiaID = @EstadiaID);
        IF @Estado IS NULL     THROW 50020, 'La estadia no existe.', 1;
        IF @Estado = 'Cerrada' THROW 50021, 'La estadia ya estaba cerrada.', 1;
        IF dbo.fn_SaldoEstadia(@EstadiaID) > 0
            THROW 50022, 'No se puede cerrar: la estadia tiene saldo pendiente.', 1;
        UPDATE dbo.Estadia SET Estado = 'Cerrada', FechaCheckOut = SYSDATETIME() WHERE EstadiaID = @EstadiaID;
        SELECT @EstadiaID AS EstadiaID, 'Cerrada' AS Estado;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- Procedimiento 4: ocupacion del hotel por fecha
CREATE PROCEDURE dbo.usp_OcupacionPorFecha
    @Fecha DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Total INT = (SELECT COUNT(*) FROM dbo.Habitacion);
    DECLARE @Ocup  INT = (SELECT COUNT(DISTINCT rh.HabitacionID)
                          FROM dbo.ReservacionHabitacion rh
                          JOIN dbo.Reservacion r ON r.ReservacionID = rh.ReservacionID AND r.Estado <> 'Cancelada'
                          WHERE @Fecha >= rh.FechaEntrada AND @Fecha < rh.FechaSalida);
    SELECT @Fecha AS Fecha, @Total AS TotalHabitaciones, @Ocup AS Ocupadas, @Total - @Ocup AS Disponibles,
           CAST(100.0 * @Ocup / NULLIF(@Total, 0) AS DECIMAL(5,2)) AS PorcentajeOcupacion;
END
GO

-- Procedimiento 5: resumen diario por correo
CREATE PROCEDURE dbo.usp_NotificarResumenDiario
    @Destinatarios NVARCHAR(500) = N'correo@example.invalid',
    @Perfil        SYSNAME       = N'PerfilHotelMail'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @activas INT, @conSaldo INT, @saldo DECIMAL(14,2), @ocup DECIMAL(5,2), @body NVARCHAR(MAX);
    SELECT @activas = COUNT(*),
           @conSaldo = SUM(CASE WHEN SaldoPendiente > 0 THEN 1 ELSE 0 END),
           @saldo = ISNULL(SUM(SaldoPendiente), 0)
    FROM dbo.vw_SaldoEstadia WHERE Estado = 'Activa';
    SELECT @ocup = 100.0 * COUNT(DISTINCT rh.HabitacionID) / NULLIF((SELECT COUNT(*) FROM dbo.Habitacion), 0)
    FROM dbo.ReservacionHabitacion rh JOIN dbo.Reservacion r ON r.ReservacionID = rh.ReservacionID AND r.Estado <> 'Cancelada'
    WHERE CAST(GETDATE() AS DATE) >= rh.FechaEntrada AND CAST(GETDATE() AS DATE) < rh.FechaSalida;

    SET @body = CONCAT(N'Resumen HotelDB ', CONVERT(VARCHAR(16), GETDATE(), 120), CHAR(13), CHAR(10),
                       N'Estadias activas: ', ISNULL(@activas,0), CHAR(13), CHAR(10),
                       N'Estadias activas con saldo pendiente: ', ISNULL(@conSaldo,0), CHAR(13), CHAR(10),
                       N'Saldo total pendiente: ', @saldo, CHAR(13), CHAR(10),
                       N'Ocupacion de hoy (%): ', ISNULL(@ocup,0));

    EXEC msdb.dbo.sp_send_dbmail @profile_name = @Perfil, @recipients = @Destinatarios,
         @subject = N'[HotelDB] Resumen diario de operacion', @body = @body;
END
GO

-- Trigger de auditoria (multi-fila): registra INSERT / UPDATE / DELETE sobre Pago
CREATE TRIGGER dbo.trg_Pago_Auditoria
ON dbo.Pago
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.AuditoriaCambios (Tabla, Operacion, RegistroID, ValorAnterior, ValorNuevo)
    SELECT 'Pago',
           CASE WHEN d.PagoID IS NULL THEN 'INSERT' WHEN i.PagoID IS NULL THEN 'DELETE' ELSE 'UPDATE' END,
           COALESCE(i.PagoID, d.PagoID),
           CASE WHEN d.PagoID IS NOT NULL THEN CONCAT('Estadia=', d.EstadiaID, ';Monto=', d.Monto, ';Metodo=', d.MetodoPago) END,
           CASE WHEN i.PagoID IS NOT NULL THEN CONCAT('Estadia=', i.EstadiaID, ';Monto=', i.Monto, ';Metodo=', i.MetodoPago) END
    FROM inserted i
    FULL OUTER JOIN deleted d ON d.PagoID = i.PagoID;
END
GO

-- Pruebas rapidas de los objetos
EXEC dbo.usp_OcupacionPorFecha @Fecha = '2026-02-15';
EXEC dbo.usp_ConsultarReservaciones @Estado = 'Confirmada', @FechaDesde = '2026-11-01', @FechaHasta = '2026-12-31';
SELECT TOP 5 * FROM dbo.vw_SaldoEstadia WHERE Estado = 'Activa';
GO


