/* =====================================================================
   13. SQL SERVER AGENT - JOB DE 3 STEPS
   ===================================================================== */
USE msdb;
GO
-- CREAR OPERADOR SI NO EXISTE
IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysoperators
    WHERE name = N'Operador_Hotel'
)
BEGIN
    EXEC dbo.sp_add_operator
        @name = N'Operador_Hotel',
        @enabled = 1,
        @email_address = N'CONFIGURAR_LOCALMENTE';
END;
GO
-- CREAR JOB SI NO EXISTE
IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysjobs
    WHERE name = N'Job_Mantenimiento_HotelDB'
)
BEGIN
    EXEC dbo.sp_add_job
        @job_name = N'Job_Mantenimiento_HotelDB',
        @description = N'Respaldo, actualizacion de estadisticas y resumen diario por correo de HotelDB',
        @notify_level_email = 2,
        @notify_email_operator_name = N'Operador_Hotel';
END;
GO
-- Verificando si se creo el job y el operador
SELECT
    name AS Nombre_Job,
    description AS Descripcion,
    date_created AS Fecha_Creacion
FROM dbo.sysjobs
WHERE name = N'Job_Mantenimiento_HotelDB';
GO
SELECT
    name AS Operador,
    email_address AS Correo,
    enabled AS Habilitado
FROM dbo.sysoperators
WHERE name = N'Operador_Hotel';
GO
-- Step 1 – Respaldo completo
USE msdb;
GO

IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysjobsteps s
    INNER JOIN dbo.sysjobs j
        ON s.job_id = j.job_id
    WHERE j.name = N'Job_Mantenimiento_HotelDB'
      AND s.step_id = 1
)
BEGIN
    EXEC dbo.sp_add_jobstep
        @job_name = N'Job_Mantenimiento_HotelDB',
        @step_id = 1,
        @step_name = N'1 - Respaldo completo',
        @subsystem = N'TSQL',
        @database_name = N'master',
        @command = N'
            BACKUP DATABASE HotelDB
            TO DISK = N''C:\Backups_HotelDB\HotelDB_Job.bak''
            WITH INIT, CHECKSUM,
            NAME = N''HotelDB Job Full'';
        ',
        @on_success_action = 3,
        @on_fail_action = 2;
END;
GO
-- Verificar que se respaldo correctamente
SELECT
    step_id,
    step_name,
    database_name
FROM msdb.dbo.sysjobsteps
WHERE job_id = (
    SELECT job_id
    FROM msdb.dbo.sysjobs
    WHERE name = N'Job_Mantenimiento_HotelDB'
)
ORDER BY step_id;
GO
-- Step 2 – Actualización de estadísticas
USE msdb;
GO
IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysjobsteps s
    INNER JOIN dbo.sysjobs j
        ON s.job_id = j.job_id
    WHERE j.name = N'Job_Mantenimiento_HotelDB'
      AND s.step_id = 2
)
BEGIN
    EXEC dbo.sp_add_jobstep
        @job_name = N'Job_Mantenimiento_HotelDB',
        @step_id = 2,
        @step_name = N'2 - Actualizar estadisticas',
        @subsystem = N'TSQL',
        @database_name = N'HotelDB',
        @command = N'EXEC sp_updatestats;',
        @on_success_action = 3,
        @on_fail_action = 2;
END;
GO
-- Comprobación
SELECT
    step_id,
    step_name,
    database_name
FROM msdb.dbo.sysjobsteps
WHERE job_id = (
    SELECT job_id
    FROM msdb.dbo.sysjobs
    WHERE name = N'Job_Mantenimiento_HotelDB'
)
ORDER BY step_id;
GO
-- Step 3 – Resumen por Database Mail
USE msdb;
GO
IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysjobsteps s
    INNER JOIN dbo.sysjobs j
        ON s.job_id = j.job_id
    WHERE j.name = N'Job_Mantenimiento_HotelDB'
      AND s.step_id = 3
)
BEGIN
    EXEC dbo.sp_add_jobstep
        @job_name = N'Job_Mantenimiento_HotelDB',
        @step_id = 3,
        @step_name = N'3 - Resumen por Database Mail',
        @subsystem = N'TSQL',
        @database_name = N'HotelDB',
        @command = N'
            EXEC dbo.usp_NotificarResumenDiario
                @Destinatarios = N''correo@example.invalid'';
        ',
        @on_success_action = 1,
        @on_fail_action = 2;
END;
GO
-- Comprobación
SELECT
    step_id,
    step_name,
    database_name,
    on_success_action,
    on_fail_action
FROM msdb.dbo.sysjobsteps
WHERE job_id = (
    SELECT job_id
    FROM msdb.dbo.sysjobs
    WHERE name = N'Job_Mantenimiento_HotelDB'
)
ORDER BY step_id;
GO
-- Programación diaria del Job
USE msdb;
GO

IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysschedules
    WHERE name = N'Diario 02:00 AM'
)
BEGIN
    EXEC dbo.sp_add_jobschedule
        @job_name = N'Job_Mantenimiento_HotelDB',
        @name = N'Diario 02:00 AM',
        @freq_type = 4,
        @freq_interval = 1,
        @active_start_date = 20261127,
        @active_start_time = 020000;
END;
GO
-- Asociar el job al servidor
USE msdb;
GO

IF NOT EXISTS (
    SELECT 1
    FROM dbo.sysjobservers js
    INNER JOIN dbo.sysjobs j
        ON js.job_id = j.job_id
    WHERE j.name = N'Job_Mantenimiento_HotelDB'
)
BEGIN
    EXEC dbo.sp_add_jobserver
        @job_name = N'Job_Mantenimiento_HotelDB',
        @server_name = N'(LOCAL)';
END;
GO
-- Comprobando la programación
SELECT
    j.name AS Job,
    s.name AS Programacion,
    s.enabled AS Habilitada,
    s.freq_type,
    s.freq_interval,
    s.active_start_time
FROM msdb.dbo.sysjobs j
INNER JOIN msdb.dbo.sysjobschedules js
    ON j.job_id = js.job_id
INNER JOIN msdb.dbo.sysschedules s
    ON js.schedule_id = s.schedule_id
WHERE j.name = N'Job_Mantenimiento_HotelDB';
GO
-- Ejecucion manual del job
EXEC msdb.dbo.sp_start_job N'Job_Mantenimiento_HotelDB';
GO
-- Revision del historial
USE msdb;
GO
SELECT
    j.name AS Job,
    h.step_id,
    h.step_name,
    msdb.dbo.agent_datetime(
        h.run_date,
        h.run_time
    ) AS Fecha_Hora,
    CASE h.run_status
        WHEN 0 THEN 'FALLO'
        WHEN 1 THEN 'EXITO'
        WHEN 2 THEN 'REINTENTO'
        WHEN 3 THEN 'CANCELADO'
        WHEN 4 THEN 'EN PROGRESO'
    END AS Estado,
    h.run_duration,
    h.message
FROM msdb.dbo.sysjobhistory h
INNER JOIN msdb.dbo.sysjobs j
    ON j.job_id = h.job_id
WHERE j.name = N'Job_Mantenimiento_HotelDB'
ORDER BY h.instance_id DESC;
GO
-- Verificando que el backup se genero correctamente
RESTORE VERIFYONLY
FROM DISK = N'C:\Backups_HotelDB\HotelDB_Job.bak'
WITH CHECKSUM;
GO
-- Verificando que se envio al correo
USE msdb;
GO
SELECT TOP 10
    mailitem_id,
    recipients,
    subject,
    sent_status,
    sent_date
FROM dbo.sysmail_allitems
ORDER BY mailitem_id DESC;
GO




