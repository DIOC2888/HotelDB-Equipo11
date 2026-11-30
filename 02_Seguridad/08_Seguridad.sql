/* =====================================================================
   PASO 08. SEGURIDAD
   ===================================================================== */
-- Creación de los logins
USE master;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'lg_recepcion'
)
BEGIN
    CREATE LOGIN lg_recepcion
    WITH PASSWORD = N'CONFIGURAR_LOCALMENTE',
    DEFAULT_DATABASE = HotelDB,
    CHECK_POLICY = ON;
END;

IF NOT EXISTS (
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'lg_gerencia'
)
BEGIN
    CREATE LOGIN lg_gerencia
    WITH PASSWORD = N'CONFIGURAR_LOCALMENTE',
    DEFAULT_DATABASE = HotelDB,
    CHECK_POLICY = ON;
END;
GO


USE master;
GO

-- Verificación de la existencia de los logins creados
SELECT
    name,
    type_desc,
    is_disabled,
    default_database_name
FROM sys.server_principals
WHERE name IN ('lg_recepcion', 'lg_gerencia');

-- Creación de los usuarios y roles
USE HotelDB;
GO

-- CREACIÓN DE USUARIOS

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_principals
    WHERE name = 'usr_recepcion'
)
    CREATE USER usr_recepcion
    FOR LOGIN lg_recepcion;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_principals
    WHERE name = 'usr_gerencia'
)
    CREATE USER usr_gerencia
    FOR LOGIN lg_gerencia;
GO

-- CREACIÓN DE ROLES

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_principals
    WHERE name = 'rol_recepcion'
)
    CREATE ROLE rol_recepcion;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_principals
    WHERE name = 'rol_gerencia'
)
    CREATE ROLE rol_gerencia;
GO

-- ASIGNACIÓN DE USUARIOS A SUS ROLES

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    INNER JOIN sys.database_principals r
        ON rm.role_principal_id = r.principal_id
    INNER JOIN sys.database_principals u
        ON rm.member_principal_id = u.principal_id
    WHERE r.name = 'rol_recepcion'
      AND u.name = 'usr_recepcion'
)
    ALTER ROLE rol_recepcion
    ADD MEMBER usr_recepcion;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    INNER JOIN sys.database_principals r
        ON rm.role_principal_id = r.principal_id
    INNER JOIN sys.database_principals u
        ON rm.member_principal_id = u.principal_id
    WHERE r.name = 'rol_gerencia'
      AND u.name = 'usr_gerencia'
)
    ALTER ROLE rol_gerencia
    ADD MEMBER usr_gerencia;
GO

-- Comprobando la creación de los usuarios
USE HotelDB;
GO

SELECT
    name,
    type_desc
FROM sys.database_principals
WHERE name IN (
    'usr_recepcion',
    'usr_gerencia',
    'rol_recepcion',
    'rol_gerencia'
);

-- Comprobando la asignación de roles
SELECT
    R.name AS Rol,
    U.name AS Usuario
FROM sys.database_role_members RM
INNER JOIN sys.database_principals R
    ON RM.role_principal_id = R.principal_id
INNER JOIN sys.database_principals U
    ON RM.member_principal_id = U.principal_id
WHERE R.name IN ('rol_recepcion', 'rol_gerencia');


-- Asignación de permisos a los roles
USE HotelDB;
GO

-- Verificar tablas
SELECT name, type_desc
FROM sys.objects
WHERE type = 'U'
ORDER BY name;

-- Verificar vistas
SELECT name, type_desc
FROM sys.objects
WHERE type = 'V'
ORDER BY name;

-- Verificar procedimientos almacenados
SELECT name, type_desc
FROM sys.objects
WHERE type = 'P'
ORDER BY name;

-- Asignar los permisos de consulta
USE HotelDB;
GO

GRANT SELECT ON dbo.TipoHabitacion TO rol_recepcion;
GRANT SELECT ON dbo.Habitacion TO rol_recepcion;
GRANT SELECT ON dbo.Tarifa TO rol_recepcion;
GRANT SELECT ON dbo.Huesped TO rol_recepcion;
GRANT SELECT ON dbo.Reservacion TO rol_recepcion;
GRANT SELECT ON dbo.ReservacionHabitacion TO rol_recepcion;
GRANT SELECT ON dbo.Estadia TO rol_recepcion;
GRANT SELECT ON dbo.Consumo TO rol_recepcion;
GRANT SELECT ON dbo.Pago TO rol_recepcion;
GRANT SELECT ON dbo.vw_SaldoEstadia TO rol_recepcion;
GO

-- Permisos de inserción y actualización
GRANT INSERT, UPDATE
ON dbo.Huesped
TO rol_recepcion;

GRANT INSERT, UPDATE
ON dbo.Reservacion
TO rol_recepcion;

GRANT INSERT, UPDATE
ON dbo.ReservacionHabitacion
TO rol_recepcion;

GRANT INSERT, UPDATE
ON dbo.Consumo
TO rol_recepcion;
GO

-- Permitir permisos de ejecución de procedimientos y almacenados
GRANT EXECUTE
ON dbo.usp_ConsultarReservaciones
TO rol_recepcion;

GRANT EXECUTE
ON dbo.usp_OcupacionPorFecha
TO rol_recepcion;

GRANT EXECUTE
ON dbo.usp_RegistrarPago
TO rol_recepcion;

GRANT EXECUTE
ON dbo.usp_CerrarEstadia
TO rol_recepcion;
GO

-- Denegar permisos especiales
DENY DELETE
ON SCHEMA::dbo
TO rol_recepcion;

DENY SELECT
ON dbo.AuditoriaCambios
TO rol_recepcion;
GO

-- Asignación de permisos al rol de gerencia
-- Conceder permisos de consulta
USE HotelDB;
GO

GRANT SELECT
ON SCHEMA::dbo
TO rol_gerencia;
GO

-- Permitir ejecutar procedimientos de consulta
GRANT EXECUTE
ON dbo.usp_ConsultarReservaciones
TO rol_gerencia;

GRANT EXECUTE
ON dbo.usp_OcupacionPorFecha
TO rol_gerencia;
GO

-- Denegar modificaciones
DENY INSERT, UPDATE, DELETE
ON SCHEMA::dbo
TO rol_gerencia;
GO

-- Comprobar los miembros de los roles
USE HotelDB;
GO

SELECT
    R.name AS Nombre_Rol,
    U.name AS Nombre_Usuario
FROM sys.database_role_members RM
INNER JOIN sys.database_principals R
    ON RM.role_principal_id = R.principal_id
INNER JOIN sys.database_principals U
    ON RM.member_principal_id = U.principal_id
ORDER BY R.name;

-- Comprobar los permisos asignados
SELECT
    DP.name AS Nombre_Rol,
    P.permission_name AS Permiso,
    P.state_desc AS Estado,
    OBJECT_NAME(P.major_id) AS Objeto
FROM sys.database_permissions P
INNER JOIN sys.database_principals DP
    ON P.grantee_principal_id = DP.principal_id
WHERE DP.name IN ('rol_recepcion', 'rol_gerencia')
ORDER BY DP.name, P.permission_name;


-- Probar los permisos de recepción
EXECUTE AS USER = 'usr_recepcion';
GO

SELECT
    USER_NAME() AS Usuario_Actual,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'SELECT'
    ) AS Puede_Consultar_Huesped,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'INSERT'
    ) AS Puede_Insertar_Huesped,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'DELETE'
    ) AS Puede_Eliminar_Huesped,
    HAS_PERMS_BY_NAME(
        'dbo.AuditoriaCambios', 'OBJECT', 'SELECT'
    ) AS Puede_Consultar_Auditoria;
GO

REVERT;
GO


-- Probar los permisos de gerencia
EXECUTE AS USER = 'usr_gerencia';
GO

SELECT
    USER_NAME() AS Usuario_Actual,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'SELECT'
    ) AS Puede_Consultar,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'INSERT'
    ) AS Puede_Insertar,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'UPDATE'
    ) AS Puede_Actualizar,
    HAS_PERMS_BY_NAME(
        'dbo.Huesped', 'OBJECT', 'DELETE'
    ) AS Puede_Eliminar;
GO

REVERT;
GO


