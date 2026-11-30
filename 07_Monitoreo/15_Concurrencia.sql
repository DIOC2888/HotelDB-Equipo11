/* =====================================================================
   15. CONCURRENCIA Y BLOQUEOS                         [MANUAL guiado]
   Abrir 3 ventanas de consulta en SSMS (A, B y C observadora).
   ===================================================================== */
-- ===== VENTANA A (sesion bloqueadora): NO hacer COMMIT todavia =====
-- USE HotelDB;
-- BEGIN TRAN;
-- UPDATE dbo.Habitacion SET Estado = 'Mantenimiento' WHERE HabitacionID = 1;
-- SELECT @@SPID AS Sesion_A;

-- ===== VENTANA B (sesion bloqueada): quedara "ejecutando" sin terminar =====
-- USE HotelDB;
-- UPDATE dbo.Habitacion SET Estado = 'Limpieza' WHERE HabitacionID = 1;

-- ===== VENTANA C (observadora): identificar bloqueadora, bloqueada, causa y tipo de espera =====
SELECT w.session_id AS Sesion_Bloqueada, w.blocking_session_id AS Sesion_Bloqueadora,
       w.wait_type AS Tipo_Espera, w.wait_duration_ms, w.resource_description
FROM sys.dm_os_waiting_tasks w WHERE w.blocking_session_id IS NOT NULL;

SELECT r.session_id, r.blocking_session_id, r.wait_type, r.wait_time, t.text AS Sentencia_Bloqueada
FROM sys.dm_exec_requests r CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t WHERE r.blocking_session_id <> 0;

SELECT c.session_id AS Sesion_Bloqueadora, t.text AS Ultima_Sentencia_Bloqueadora
FROM sys.dm_exec_connections c CROSS APPLY sys.dm_exec_sql_text(c.most_recent_sql_handle) t
WHERE c.session_id IN (SELECT blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0);

SELECT request_session_id, resource_type, request_mode, request_status
FROM sys.dm_tran_locks WHERE resource_database_id = DB_ID('HotelDB') AND resource_type IN ('KEY','RID','PAGE','OBJECT')
ORDER BY request_session_id;
-- CAUSA: A mantiene un bloqueo exclusivo (X) sobre la fila de Habitacion dentro de una transaccion abierta;
-- B pide un bloqueo incompatible y espera (LCK_M_X). Se explica la causa y SOLO ENTONCES:
-- ===== VENTANA A: ROLLBACK;   (B termina automaticamente) =====
GO

