/* =====================================================================
   12. DATABASE MAIL
   ===================================================================== */
-- Habilitar Database Mail
USE master;
GO
-- Habilitar opciones avanzadas
EXEC sp_configure
    'show advanced options', 1;
GO
RECONFIGURE;
GO
-- Habilitar database mail
EXEC sp_configure
    'Database Mail XPs', 1;
GO
RECONFIGURE;
GO
-- Crear la cuenta de correo
USE msdb;
GO
EXEC dbo.sysmail_add_account_sp
    @account_name = N'CuentaHotel',
    @email_address = N'CONFIGURAR_LOCALMENTE',
    @display_name = N'HotelDB Alertas',
    @mailserver_name = N'CONFIGURAR_LOCALMENTE',
    @port = 587,
    @enable_ssl = 1,
    @username = N'CONFIGURAR_LOCALMENTE',
    @password = N'CONFIGURAR_LOCALMENTE';
GO

-- Crear el perfil
USE msdb;
GO
EXEC dbo.sysmail_add_profile_sp
    @profile_name = N'PerfilHotelMail',
    @description = N'Perfil de correo para notificaciones de HotelDB';
GO
-- Vincular la cuenta con el perfil
EXEC dbo.sysmail_add_profileaccount_sp
    @profile_name = N'PerfilHotelMail',
    @account_name = N'CuentaHotel',
    @sequence_number = 1;
GO
-- Dar acceso al perfil
EXEC dbo.sysmail_add_principalprofile_sp
    @profile_name = N'PerfilHotelMail',
    @principal_name = N'public',
    @is_default = 1;
GO
-- Prueba basica y revision
USE msdb;
GO

EXEC dbo.sp_send_dbmail
    @profile_name = N'PerfilHotelMail',
    @recipients = N'CONFIGURAR_LOCALMENTE',
    @subject = N'Prueba Database Mail - HotelDB',
    @body = N'La configuracion de Database Mail para HotelDB se ha realizado correctamente. El sistema puede enviar notificaciones desde SQL Server.';
GO

-- Verificaciones
USE msdb;
GO
-- Verificar la cuenta
SELECT
    name AS Cuenta,
    email_address AS Correo
FROM dbo.sysmail_account
WHERE name = N'CuentaHotel';
-- Verificar el perfil
SELECT
    name AS Perfil
FROM dbo.sysmail_profile
WHERE name = N'PerfilHotelMail';
-- Verificar relación cuenta-perfil
SELECT
    p.name AS Perfil,
    a.name AS Cuenta
FROM dbo.sysmail_profile p
INNER JOIN dbo.sysmail_profileaccount pa
    ON p.profile_id = pa.profile_id
INNER JOIN dbo.sysmail_account a
    ON pa.account_id = a.account_id
WHERE p.name = N'PerfilHotelMail';
-- Verificar estado del correo
SELECT TOP 5
    mailitem_id,
    subject,
    sent_status,
    sent_date
FROM dbo.sysmail_allitems
ORDER BY mailitem_id DESC;
GO


