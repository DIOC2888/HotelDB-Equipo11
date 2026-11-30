/* =====================================================================
   PASO 09. RESPALDO Y RECUPERACION
   ===================================================================== */
USE master;
GO
-- 1) Respaldo completo y verificacion
BACKUP DATABASE HotelDB TO DISK = N'C:\Backups_HotelDB\HotelDB_FULL.bak'
WITH INIT, CHECKSUM, STATS = 10, NAME = N'HotelDB Full';
RESTORE VERIFYONLY FROM DISK = N'C:\Backups_HotelDB\HotelDB_FULL.bak' WITH CHECKSUM;
-- (opcional) diferencial y log
BACKUP DATABASE HotelDB TO DISK = N'C:\Backups_HotelDB\HotelDB_DIFF.bak' WITH DIFFERENTIAL, INIT, CHECKSUM, NAME = N'HotelDB Diff';
BACKUP LOG      HotelDB TO DISK = N'C:\Backups_HotelDB\HotelDB_LOG.trn'  WITH INIT, CHECKSUM, NAME = N'HotelDB Log';
GO
-- 2) Evidencia ANTES de la perdida
SELECT COUNT(*) AS Pagos_Antes, SUM(Monto) AS Monto_Antes FROM HotelDB.dbo.Pago;
GO
-- 3) Simular perdida / modificacion de informacion
DELETE FROM HotelDB.dbo.Pago WHERE PagoID <= 50;
UPDATE HotelDB.dbo.Tarifa SET PrecioNoche = 1;
SELECT COUNT(*) AS Pagos_Despues_Perdida FROM HotelDB.dbo.Pago;
GO
-- 4) Restauracion
ALTER DATABASE HotelDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
RESTORE DATABASE HotelDB FROM DISK = N'C:\Backups_HotelDB\HotelDB_FULL.bak' WITH REPLACE, RECOVERY, STATS = 10;
ALTER DATABASE HotelDB SET MULTI_USER;
GO
-- 5) Verificacion de que la informacion se recupero
SELECT COUNT(*) AS Pagos_Restaurados, SUM(Monto) AS Monto_Restaurado FROM HotelDB.dbo.Pago;
SELECT MIN(PrecioNoche) AS Precio_Minimo_Tarifa FROM HotelDB.dbo.Tarifa;   -- debe volver a ser > 1
GO


