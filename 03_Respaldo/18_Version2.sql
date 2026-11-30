USE HotelDB;
GO
/* =====================================================================
   18. VERSION 2.0 - BASE ADMINISTRADA Y OPTIMIZADA            [SCRIPT]
   ===================================================================== */
BACKUP DATABASE HotelDB TO DISK = N'C:\Backups\HotelDB_v2_0_FULL.bak'
WITH INIT, CHECKSUM, STATS = 10, NAME = N'HotelDB - VERSION 2.0 - Administrada y optimizada';
GO
SELECT 'Seguridad'   AS Area, '1.0: sin roles ni permisos diferenciados' AS Version_1_0,
       CONCAT('2.0: ', (SELECT COUNT(*) FROM sys.database_principals WHERE type = 'R' AND name LIKE 'rol[_]%'), ' roles, ',
                       (SELECT COUNT(*) FROM sys.database_principals WHERE type = 'S' AND name LIKE 'usr[_]%'), ' usuarios') AS Version_2_0
UNION ALL SELECT 'Automatizacion', '1.0: procesos manuales',
       CONCAT('2.0: ', (SELECT COUNT(*) FROM msdb.dbo.sysjobs WHERE name LIKE 'Job[_]%HotelDB'), ' job(s) programado(s)')
UNION ALL SELECT 'Monitoreo', '1.0: reactivo', '2.0: DMVs + Extended Events (basado en evidencia)'
UNION ALL SELECT 'Rendimiento', '1.0: consulta original (scans)',
       CONCAT('2.0: ', (SELECT COUNT(*) FROM sys.indexes WHERE object_id IN (OBJECT_ID('dbo.Pago'), OBJECT_ID('dbo.Consumo'), OBJECT_ID('dbo.Estadia')) AND name LIKE 'IX[_]%'),
              ' indices nuevos (scans no agrupados observados)'));
GO
