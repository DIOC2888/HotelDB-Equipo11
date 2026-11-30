/* =====================================================================
   10. INTEROPERABILIDAD
   ===================================================================== */
USE master;
GO
-- Crear el servidor vinculado
EXEC sp_addlinkedserver
    @server = N'SRV_REMOTO',
    @srvproduct = N'',
    @provider = N'MSOLEDBSQL',
    @datasrc = N'CONFIGURAR_LOCALMENTE';
GO
-- Configurar autentificaciòn
EXEC sp_addlinkedsrvlogin
    @rmtsrvname = N'SRV_REMOTO',
    @useself = N'FALSE',
    @locallogin = NULL,
    @rmtuser = N'CONFIGURAR_LOCALMENTE',
    @rmtpassword = N'CONFIGURAR_LOCALMENTE';
GO
-- Validar la conexión
EXEC sp_testlinkedserver N'SRV_REMOTO';
GO
-- Consultar información remota
SELECT TOP 5 *
FROM SRV_REMOTO.HotelRemotoDB.dbo.Huesped;
GO
-- Cambiar a la base de datos para crear el sinónimo
USE HotelDB;
GO
IF OBJECT_ID(N'dbo.syn_HuespedRemoto', N'SN') IS NOT NULL
    DROP SYNONYM dbo.syn_HuespedRemoto;
GO
CREATE SYNONYM dbo.syn_HuespedRemoto
FOR SRV_REMOTO.HotelRemotoDB.dbo.Huesped;
GO
-- Validar el sinónimo
SELECT TOP 5 *
FROM dbo.syn_HuespedRemoto;
GO


