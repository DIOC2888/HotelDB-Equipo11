USE HotelDB;
GO
/* =====================================================================
   17. OPTIMIZACION BASADA EN EVIDENCIA                        [SCRIPT]
   Consulta: saldo de todas las estadias (Pago y Consumo sin indice por EstadiaID)
   ===================================================================== */
USE HotelDB;
GO
-- ===== ANTES =====
-- No limpiar la cache global de la instancia.
SET STATISTICS IO ON; SET STATISTICS TIME ON;
SELECT e.EstadiaID, hu.Apellido,
       ISNULL((SELECT SUM(DATEDIFF(DAY, rh.FechaEntrada, rh.FechaSalida) * rh.TarifaAplicada)
               FROM dbo.ReservacionHabitacion rh WHERE rh.ReservacionID = e.ReservacionID), 0)
     + ISNULL((SELECT SUM(c.Cantidad * c.PrecioUnitario) FROM dbo.Consumo c WHERE c.EstadiaID = e.EstadiaID), 0)
     - ISNULL((SELECT SUM(p.Monto) FROM dbo.Pago p WHERE p.EstadiaID = e.EstadiaID), 0) AS Saldo
FROM dbo.Estadia e
JOIN dbo.Reservacion r ON r.ReservacionID = e.ReservacionID
JOIN dbo.Huesped hu    ON hu.HuespedID = r.HuespedID
WHERE e.FechaCheckIn >= '2026-01-01';
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
-- Registrar: duracion (CPU/elapsed), lecturas logicas por tabla (Pago, Consumo) y plan de ejecucion (Ctrl+M): Table/Clustered Index Scan.
GO
-- ===== INTERVENCION =====
CREATE NONCLUSTERED INDEX IX_Pago_Estadia     ON dbo.Pago    (EstadiaID) INCLUDE (Monto);
CREATE NONCLUSTERED INDEX IX_Consumo_Estadia  ON dbo.Consumo (EstadiaID) INCLUDE (Cantidad, PrecioUnitario);
CREATE NONCLUSTERED INDEX IX_Estadia_Estado   ON dbo.Estadia (Estado, FechaCheckIn) INCLUDE (ReservacionID);
UPDATE STATISTICS dbo.Pago; UPDATE STATISTICS dbo.Consumo; UPDATE STATISTICS dbo.Estadia;
GO
-- ===== DESPUES =====
-- No limpiar la cache global de la instancia.
SET STATISTICS IO ON; SET STATISTICS TIME ON;
SELECT e.EstadiaID, hu.Apellido,
       ISNULL((SELECT SUM(DATEDIFF(DAY, rh.FechaEntrada, rh.FechaSalida) * rh.TarifaAplicada)
               FROM dbo.ReservacionHabitacion rh WHERE rh.ReservacionID = e.ReservacionID), 0)
     + ISNULL((SELECT SUM(c.Cantidad * c.PrecioUnitario) FROM dbo.Consumo c WHERE c.EstadiaID = e.EstadiaID), 0)
     - ISNULL((SELECT SUM(p.Monto) FROM dbo.Pago p WHERE p.EstadiaID = e.EstadiaID), 0) AS Saldo
FROM dbo.Estadia e
JOIN dbo.Reservacion r ON r.ReservacionID = e.ReservacionID
JOIN dbo.Huesped hu    ON hu.HuespedID = r.HuespedID
WHERE e.FechaCheckIn >= '2026-01-01';
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
-- EVIDENCIA: comparar lecturas logicas y tiempos ANTES vs DESPUES (Index Scan no agrupado; comparar evidencia).
-- Mantenimiento de indices (fragmentacion):
SELECT OBJECT_NAME(ips.object_id) AS Tabla, i.name AS Indice, ips.avg_fragmentation_in_percent, ips.page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ips
JOIN sys.indexes i ON i.object_id = ips.object_id AND i.index_id = ips.index_id
WHERE ips.page_count > 8 ORDER BY ips.avg_fragmentation_in_percent DESC;
GO

