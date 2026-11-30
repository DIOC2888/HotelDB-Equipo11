USE HotelDB;
GO
/* =====================================================================
   05. VERIFICACION Y PRUEBAS DE REGLAS DE NEGOCIO             [SCRIPT]
   ===================================================================== */
-- a) No debe existir ningun solapamiento entre reservaciones de una misma habitacion
SELECT COUNT(*) AS Solapamientos_Encontrados_Debe_Ser_0
FROM dbo.ReservacionHabitacion a
JOIN dbo.ReservacionHabitacion b ON a.HabitacionID = b.HabitacionID
 AND a.ReservacionHabitacionID < b.ReservacionHabitacionID
 AND a.FechaEntrada < b.FechaSalida AND a.FechaSalida > b.FechaEntrada;

-- b) No debe existir ninguna estadia cerrada con saldo
SELECT COUNT(*) AS Cerradas_Con_Saldo_Debe_Ser_0
FROM dbo.Estadia WHERE Estado = 'Cerrada' AND dbo.fn_SaldoEstadia(EstadiaID) <> 0;

-- c) Prueba: intentar reservar una habitacion ya ocupada (DEBE FALLAR con error 50002)
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.Reservacion (HuespedID, Estado) VALUES (1, 'Confirmada');
    DECLARE @r INT = SCOPE_IDENTITY();
    INSERT dbo.ReservacionHabitacion (ReservacionID, HabitacionID, FechaEntrada, FechaSalida, NumeroOcupantes, TarifaAplicada)
    SELECT TOP (1) @r, rh.HabitacionID, rh.FechaEntrada, rh.FechaSalida, 1, rh.TarifaAplicada
    FROM dbo.ReservacionHabitacion rh JOIN dbo.Reservacion x ON x.ReservacionID = rh.ReservacionID AND x.Estado <> 'Cancelada'
    WHERE rh.ReservacionID <> @r;
    COMMIT;
    PRINT 'ERROR: la reserva solapada fue aceptada.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'OK - Regla aplicada: ' + ERROR_MESSAGE();
END CATCH
GO

-- d) Prueba: cerrar una estadia ACTIVA con saldo pendiente (DEBE FALLAR con error 50003)
BEGIN TRY
    UPDATE TOP (1) dbo.Estadia SET Estado = 'Cerrada', FechaCheckOut = SYSDATETIME()
    WHERE Estado = 'Activa' AND dbo.fn_SaldoEstadia(EstadiaID) > 0;
    PRINT 'Aviso: no hay estadias activas con saldo (o se cerro indebidamente).';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'OK - Regla aplicada: ' + ERROR_MESSAGE();
END CATCH
GO

