/* =====================================================================
   14. MONITOREO Y DIAGNOSTICO
   ===================================================================== */
-- Provocar un error controlado en el Step 2
USE msdb;
GO
EXEC dbo.sp_update_jobstep
    @job_name = N'Job_Mantenimiento_HotelDB',
    @step_id = 2,
    @command = N'UPDATE STATISTICS dbo.TablaQueNoExiste;';
GO
-- Ejecutar el Job para provocar el fallo
USE msdb;
GO
EXEC dbo.sp_start_job
    @job_name = N'Job_Mantenimiento_HotelDB';
GO
-- Comprobación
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
    h.message
FROM msdb.dbo.sysjobhistory h
INNER JOIN msdb.dbo.sysjobs j
    ON h.job_id = j.job_id
WHERE j.name = N'Job_Mantenimiento_HotelDB'
ORDER BY h.instance_id DESC;
GO
-- Corregir el error
USE msdb;
GO
EXEC dbo.sp_update_jobstep
    @job_name = N'Job_Mantenimiento_HotelDB',
    @step_id = 2,
    @command = N'EXEC sp_updatestats;';
GO
-- Verificando la corrección del error
SELECT
    step_id,
    step_name,
    command
FROM msdb.dbo.sysjobsteps
WHERE job_id = (
    SELECT job_id
    FROM msdb.dbo.sysjobs
    WHERE name = N'Job_Mantenimiento_HotelDB'
)
AND step_id = 2;
GO
-- Ejecutar nuevamente el Job
EXEC dbo.sp_start_job
    @job_name = N'Job_Mantenimiento_HotelDB';
GO
-- Consultando nuevamente el historial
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
    h.message
FROM msdb.dbo.sysjobhistory h
INNER JOIN msdb.dbo.sysjobs j
    ON h.job_id = j.job_id
WHERE j.name = N'Job_Mantenimiento_HotelDB'
ORDER BY h.instance_id DESC;
GO





