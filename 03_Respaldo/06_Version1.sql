USE HotelDB;
GO
/* =====================================================================
   PASO 06. VERSION 1.0 - BASE DE DATOS FUNCIONAL
   ===================================================================== */
BACKUP DATABASE HotelDB
TO DISK = N'C:\Backups_HotelDB\HotelDB_v1_0_FULL.bak'
WITH INIT, CHECKSUM, STATS = 10, NAME = N'HotelDB - VERSION 1.0 - Base de datos funcional';
GO


