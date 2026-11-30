USE HotelDB;
GO
/* =====================================================================
   03. REGLAS DE INTEGRIDAD DEL NEGOCIO                        [SCRIPT]
   SQL Server no tiene "exclusion constraints", por eso la regla de
   "no solapar reservaciones" y "no cerrar con saldo" se implementa con
   triggers set-based (funcionan con operaciones multi-fila).
   ===================================================================== */

-- Funcion: saldo pendiente de una estadia = hospedaje + consumos - pagos
CREATE FUNCTION dbo.fn_SaldoEstadia (@EstadiaID INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN (
        SELECT CAST(
              ISNULL((SELECT SUM(DATEDIFF(DAY, rh.FechaEntrada, rh.FechaSalida) * rh.TarifaAplicada)
                      FROM dbo.ReservacionHabitacion rh
                      JOIN dbo.Estadia e ON e.ReservacionID = rh.ReservacionID
                      WHERE e.EstadiaID = @EstadiaID), 0)
            + ISNULL((SELECT SUM(c.Cantidad * c.PrecioUnitario)
                      FROM dbo.Consumo c WHERE c.EstadiaID = @EstadiaID), 0)
            - ISNULL((SELECT SUM(p.Monto)
                      FROM dbo.Pago p WHERE p.EstadiaID = @EstadiaID), 0)
        AS DECIMAL(12,2))
    );
END
GO

-- Trigger de regla de negocio 1: capacidad por tipo y NO solapamiento de fechas por habitacion
CREATE TRIGGER dbo.trg_RH_ValidarReglas
ON dbo.ReservacionHabitacion
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Capacidad maxima del tipo de habitacion
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN dbo.Habitacion h     ON h.HabitacionID = i.HabitacionID
               JOIN dbo.TipoHabitacion t ON t.TipoHabitacionID = h.TipoHabitacionID
               WHERE i.NumeroOcupantes > t.CapacidadMaxima)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'El numero de ocupantes excede la capacidad maxima del tipo de habitacion.', 1;
    END

    -- Solapamiento: intervalos [entrada, salida) -> el dia de salida puede ser entrada de otra reserva
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN dbo.Reservacion ri ON ri.ReservacionID = i.ReservacionID AND ri.Estado <> 'Cancelada'
               JOIN dbo.ReservacionHabitacion o WITH (UPDLOCK, HOLDLOCK)
                    ON o.HabitacionID = i.HabitacionID
                   AND o.ReservacionHabitacionID <> i.ReservacionHabitacionID
                   AND o.FechaEntrada < i.FechaSalida
                   AND o.FechaSalida  > i.FechaEntrada
               JOIN dbo.Reservacion ro ON ro.ReservacionID = o.ReservacionID AND ro.Estado <> 'Cancelada')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'La habitacion ya esta reservada en un periodo que se superpone con las fechas solicitadas.', 1;
    END
END
GO

-- Trigger de regla de negocio 2: no cerrar una estadia con saldo pendiente
CREATE TRIGGER dbo.trg_Estadia_ValidarCierre
ON dbo.Estadia
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE i.Estado = 'Cerrada' AND dbo.fn_SaldoEstadia(i.EstadiaID) > 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, 'No se puede cerrar una estadia mientras exista saldo pendiente.', 1;
    END
END
GO

