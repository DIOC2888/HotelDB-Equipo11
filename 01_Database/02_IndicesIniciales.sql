USE HotelDB;
GO
/* =====================================================================
   02. INDICES DE LA VERSION 1.0 (minimo 3 adicionales a las PK)   [SCRIPT]
   Nota: los indices sobre Pago / Consumo / Estadia se dejan para la
   seccion 17 (optimizacion), para poder medir ANTES y DESPUES.
   ===================================================================== */
-- Busqueda por habitacion + rango de fechas (tambien acelera la validacion de solapamiento)
CREATE NONCLUSTERED INDEX IX_RH_Habitacion_Fechas
    ON dbo.ReservacionHabitacion (HabitacionID, FechaEntrada, FechaSalida) INCLUDE (ReservacionID);
-- Ocupacion del hotel por fecha
CREATE NONCLUSTERED INDEX IX_RH_Fechas
    ON dbo.ReservacionHabitacion (FechaEntrada, FechaSalida) INCLUDE (HabitacionID, ReservacionID);
-- Busqueda por huesped y estado
CREATE NONCLUSTERED INDEX IX_Reservacion_Huesped_Estado
    ON dbo.Reservacion (HuespedID, Estado);
-- Busqueda por estado y fecha
CREATE NONCLUSTERED INDEX IX_Reservacion_Estado_Fecha
    ON dbo.Reservacion (Estado, FechaReservacion);
-- Busqueda de huesped por nombre
CREATE NONCLUSTERED INDEX IX_Huesped_Apellido_Nombre
    ON dbo.Huesped (Apellido, Nombre);
GO

