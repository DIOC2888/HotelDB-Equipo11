/* =====================================================================
   11. DOCUMENTACION TECNICA (catalogo del sistema)
   ===================================================================== */
USE HotelDB;
GO
-- Tablas y numero de filas
SELECT s.name AS Esquema, t.name AS Tabla, SUM(p.rows) AS Filas
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY s.name, t.name ORDER BY t.name;
-- Columnas y tipos de datos
SELECT t.name AS Tabla, c.column_id AS Orden, c.name AS Columna, ty.name AS Tipo, c.max_length, c.precision, c.scale,
       c.is_nullable AS Acepta_NULL, c.is_identity AS Es_Identity
FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id JOIN sys.types ty ON ty.user_type_id = c.user_type_id
ORDER BY t.name, c.column_id;
-- Claves primarias y UNIQUE
SELECT t.name AS Tabla, kc.name AS Restriccion, kc.type_desc AS Tipo, STRING_AGG(c.name, ', ') AS Columnas
FROM sys.key_constraints kc
JOIN sys.tables t ON t.object_id = kc.parent_object_id
JOIN sys.index_columns ic ON ic.object_id = kc.parent_object_id AND ic.index_id = kc.unique_index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
GROUP BY t.name, kc.name, kc.type_desc ORDER BY t.name;
-- Relaciones (claves foraneas)
SELECT fk.name AS FK, tp.name AS Tabla_Hija, cp.name AS Columna_Hija, tr.name AS Tabla_Padre, cr.name AS Columna_Padre
FROM sys.foreign_keys fk
JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
JOIN sys.tables tp ON tp.object_id = fkc.parent_object_id
JOIN sys.columns cp ON cp.object_id = fkc.parent_object_id AND cp.column_id = fkc.parent_column_id
JOIN sys.tables tr ON tr.object_id = fkc.referenced_object_id
JOIN sys.columns cr ON cr.object_id = fkc.referenced_object_id AND cr.column_id = fkc.referenced_column_id
ORDER BY tp.name;
-- Restricciones CHECK
SELECT OBJECT_NAME(parent_object_id) AS Tabla, name AS Restriccion, definition FROM sys.check_constraints ORDER BY 1;
-- Vistas, funciones, procedimientos
SELECT o.name AS Objeto, o.type_desc AS Tipo, m.definition
FROM sys.objects o JOIN sys.sql_modules m ON m.object_id = o.object_id
WHERE o.type IN ('V','FN','IF','TF','P') AND o.is_ms_shipped = 0 ORDER BY o.type_desc, o.name;
-- Triggers
SELECT tr.name AS Trigger_, OBJECT_NAME(tr.parent_id) AS Tabla, tr.is_disabled, m.definition
FROM sys.triggers tr JOIN sys.sql_modules m ON m.object_id = tr.object_id ORDER BY 2;
-- Indices
SELECT t.name AS Tabla, i.name AS Indice, i.type_desc AS Tipo, i.is_unique, i.is_primary_key,
       STRING_AGG(CASE WHEN ic.is_included_column = 0 THEN c.name END, ', ') AS Columnas_Clave,
       STRING_AGG(CASE WHEN ic.is_included_column = 1 THEN c.name END, ', ') AS Columnas_Incluidas
FROM sys.indexes i JOIN sys.tables t ON t.object_id = i.object_id
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE i.type > 0 GROUP BY t.name, i.name, i.type_desc, i.is_unique, i.is_primary_key ORDER BY t.name, i.name;

-- DICCIONARIO RESUMIDO DE OBJETOS
SELECT o.name AS Objeto,
       CASE o.type WHEN 'U' THEN 'Tabla' WHEN 'V' THEN 'Vista' WHEN 'FN' THEN 'Funcion'
                   WHEN 'P' THEN 'Procedimiento' WHEN 'TR' THEN 'Trigger' END AS Tipo,
       d.Proposito
FROM sys.objects o
JOIN (VALUES
 ('TipoHabitacion','Catalogo de tipos de habitacion y su capacidad maxima'),
 ('Habitacion','Habitaciones fisicas del hotel y su estado operativo'),
 ('Huesped','Datos personales y de contacto de los huespedes'),
 ('Tarifa','Precio por noche segun tipo de habitacion y temporada'),
 ('Reservacion','Encabezado de la reservacion de un huesped'),
 ('ReservacionHabitacion','Habitaciones y fechas incluidas en cada reservacion'),
 ('Estadia','Ingreso formal del huesped (check-in / check-out)'),
 ('Consumo','Consumos adicionales cargados a una estadia'),
 ('Pago','Pagos (parciales o totales) aplicados a una estadia'),
 ('AuditoriaCambios','Bitacora de cambios sobre pagos'),
 ('fn_SaldoEstadia','Calcula el saldo pendiente de una estadia'),
 ('vw_SaldoEstadia','Saldo pendiente por estadia con datos del huesped'),
 ('usp_ConsultarReservaciones','Consulta parametrizada de reservaciones'),
 ('usp_RegistrarPago','Registra un pago parcial validando estado y saldo'),
 ('usp_CerrarEstadia','Cierra una estadia solo si no hay saldo pendiente'),
 ('usp_OcupacionPorFecha','Ocupacion del hotel en una fecha dada'),
 ('usp_NotificarResumenDiario','Envia por Database Mail el resumen diario de operacion'),
 ('trg_RH_ValidarReglas','Evita solapamiento de fechas y exceso de capacidad'),
 ('trg_Estadia_ValidarCierre','Impide cerrar una estadia con saldo pendiente'),
 ('trg_Pago_Auditoria','Registra INSERT/UPDATE/DELETE de pagos en AuditoriaCambios')
) d(Objeto, Proposito) ON d.Objeto = o.name
WHERE o.type IN ('U','V','FN','P','TR')
ORDER BY CASE o.type WHEN 'U' THEN 1 WHEN 'V' THEN 2 WHEN 'FN' THEN 3 WHEN 'P' THEN 4 ELSE 5 END, o.name;
GO

