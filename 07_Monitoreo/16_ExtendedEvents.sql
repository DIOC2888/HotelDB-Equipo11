/* =====================================================================
   16. EXTENDED EVENTS                                 [SCRIPT + MANUAL]
   MANUAL (alternativa): SSMS > Management > Extended Events > XEvent Profiler.
   ===================================================================== */
IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = N'XE_HotelDB')
    DROP EVENT SESSION XE_HotelDB ON SERVER;
GO
CREATE EVENT SESSION XE_HotelDB ON SERVER
ADD EVENT sqlserver.sql_statement_completed
    (ACTION (sqlserver.client_app_name, sqlserver.username, sqlserver.sql_text, sqlserver.session_id)
     WHERE sqlserver.database_name = N'HotelDB'),
ADD EVENT sqlserver.rpc_completed
    (ACTION (sqlserver.client_app_name, sqlserver.username, sqlserver.sql_text, sqlserver.session_id)
     WHERE sqlserver.database_name = N'HotelDB')
ADD TARGET package0.event_file (SET filename = N'XE_HotelDB.xel', max_file_size = (5))
WITH (MAX_DISPATCH_LATENCY = 5 SECONDS);
GO
ALTER EVENT SESSION XE_HotelDB ON SERVER STATE = START;
GO
-- 1) Generar actividad controlada
USE HotelDB;
EXEC dbo.usp_OcupacionPorFecha '2026-03-10';
EXEC dbo.usp_ConsultarReservaciones @Estado = 'Completada', @FechaDesde = '2026-01-01', @FechaHasta = '2026-06-30';
SELECT COUNT(*) FROM dbo.Pago p JOIN dbo.Estadia e ON e.EstadiaID = p.EstadiaID;
GO
-- 2) Capturar / 3) analizar
SELECT  x.ev.value('(@name)[1]', 'varchar(60)')                                   AS Evento,
        x.ev.value('(@timestamp)[1]', 'datetime2')                                AS Fecha_UTC,
        x.ev.value('(data[@name="duration"]/value)[1]', 'bigint') / 1000.0        AS Duracion_ms,
        x.ev.value('(data[@name="logical_reads"]/value)[1]', 'bigint')            AS Lecturas_Logicas,
        x.ev.value('(action[@name="username"]/value)[1]', 'nvarchar(100)')        AS Usuario,
        x.ev.value('(action[@name="sql_text"]/value)[1]', 'nvarchar(300)')        AS Sentencia
FROM (SELECT CAST(event_data AS XML) AS d FROM sys.fn_xe_file_target_read_file(N'XE_HotelDB*.xel', NULL, NULL, NULL)) q
CROSS APPLY q.d.nodes('/event') x(ev)
ORDER BY Fecha_UTC DESC;
-- 4) Explicar: que sentencias se ejecutaron, quien, duracion y lecturas (se usan luego para elegir la consulta a optimizar).
-- Detener la sesion al terminar:  ALTER EVENT SESSION XE_HotelDB ON SERVER STATE = STOP;
GO

