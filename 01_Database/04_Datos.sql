USE HotelDB;
GO
/* =====================================================================
   04. CARGA DE DATOS (generada por script)                    [SCRIPT]
   Resultado esperado: ~2,400 - 2,700 registros en total.
   Para ajustar el volumen cambiar @NumRes (reservaciones) o el TOP de huespedes.
   El script debe ejecutarse COMPLETO como un solo lote.
   ===================================================================== */
SET NOCOUNT ON;

DECLARE @Hoy    DATE = CAST(GETDATE() AS DATE);
DECLARE @NumRes INT  = 400;

-- ---------- Tipos de habitacion ----------
INSERT dbo.TipoHabitacion (Nombre, Descripcion, CapacidadMaxima) VALUES
 ('Sencilla','1 cama individual',1),
 ('Doble','1 cama matrimonial o 2 individuales',2),
 ('Triple','3 camas individuales',3),
 ('Suite','Suite con sala y balcon',4),
 ('Familiar','2 camas matrimoniales',5);

-- ---------- Habitaciones (40: 4 pisos x 10) ----------
;WITH n AS (SELECT TOP (40) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS rn FROM sys.all_objects)
INSERT dbo.Habitacion (NumeroHabitacion, TipoHabitacionID, Piso)
SELECT CAST(((rn-1)/10 + 1) * 100 + ((rn-1) % 10 + 1) AS VARCHAR(10)),
       CASE (rn-1) % 10 WHEN 0 THEN 1 WHEN 1 THEN 1
                        WHEN 2 THEN 2 WHEN 3 THEN 2 WHEN 4 THEN 2 WHEN 5 THEN 2
                        WHEN 6 THEN 3 WHEN 7 THEN 5 WHEN 8 THEN 5 ELSE 4 END,
       (rn-1)/10 + 1
FROM n;

-- ---------- Tarifas (5 tipos x 4 temporadas = 20) ----------
INSERT dbo.Tarifa (TipoHabitacionID, Temporada, VigenteDesde, VigenteHasta, PrecioNoche)
SELECT t.TipoHabitacionID, s.Temporada, s.Desde, s.Hasta, CAST(ROUND(b.Base * s.Factor, 2) AS DECIMAL(10,2))
FROM dbo.TipoHabitacion t
JOIN (VALUES ('Sencilla',40.00),('Doble',65.00),('Triple',90.00),('Suite',180.00),('Familiar',120.00)) b(Nombre, Base)
     ON b.Nombre = t.Nombre
CROSS JOIN (VALUES ('Alta',        '2026-01-01','2026-03-29',1.25),
                   ('Semana Santa','2026-03-30','2026-04-05',1.50),
                   ('Baja',        '2026-04-06','2026-10-31',0.85),
                   ('Fin de Anio', '2026-11-01','2026-12-31',1.40)) s(Temporada, Desde, Hasta, Factor);

-- ---------- Huespedes (300) ----------
DECLARE @Nom TABLE (id INT, v VARCHAR(30));
INSERT @Nom VALUES (1,'Carlos'),(2,'Maria'),(3,'Jose'),(4,'Ana'),(5,'Luis'),(6,'Sofia'),(7,'Miguel'),(8,'Valeria'),
 (9,'Fernando'),(10,'Daniela'),(11,'Javier'),(12,'Camila'),(13,'Andres'),(14,'Gabriela'),(15,'Ricardo'),
 (16,'Paola'),(17,'Diego'),(18,'Lucia'),(19,'Roberto'),(20,'Elena');
DECLARE @Ape TABLE (id INT, v VARCHAR(30));
INSERT @Ape VALUES (1,'Garcia'),(2,'Martinez'),(3,'Lopez'),(4,'Hernandez'),(5,'Gonzalez'),(6,'Rodriguez'),(7,'Perez'),
 (8,'Sanchez'),(9,'Ramirez'),(10,'Torres'),(11,'Flores'),(12,'Rivera'),(13,'Gomez'),(14,'Diaz'),(15,'Reyes'),
 (16,'Morales'),(17,'Cruz'),(18,'Ortiz'),(19,'Mendoza'),(20,'Castillo');
DECLARE @Nac TABLE (id INT, v VARCHAR(40));
INSERT @Nac VALUES (1,'Nicaragua'),(2,'Costa Rica'),(3,'Honduras'),(4,'Estados Unidos'),(5,'Mexico'),(6,'Espania'),(7,'Canada'),(8,'Colombia');

;WITH n AS (SELECT TOP (300) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS rn FROM sys.all_objects)
INSERT dbo.Huesped (Nombre, Apellido, TipoDocumento, NumeroDocumento, Email, Telefono, Nacionalidad, FechaRegistro)
SELECT nm.v, ap.v,
       CASE WHEN n.rn % 10 = 0 THEN 'Pasaporte' ELSE 'Cedula' END,
       CASE WHEN n.rn % 10 = 0 THEN 'P' ELSE 'C' END + RIGHT('00000000' + CAST(n.rn * 7919 AS VARCHAR(12)), 8),
       LOWER(nm.v) + '.' + LOWER(ap.v) + CAST(n.rn AS VARCHAR(5)) + '@correo.com',
       '8' + RIGHT('0000000' + CAST((n.rn * 104729) % 10000000 AS VARCHAR(10)), 7),
       nc.v,
       DATEADD(DAY, -((n.rn * 2) % 600 + 1), SYSDATETIME())
FROM n
JOIN @Nom nm ON nm.id = (n.rn * 7) % 20 + 1
JOIN @Ape ap ON ap.id = ((n.rn * 3) + (n.rn / 20)) % 20 + 1
JOIN @Nac nc ON nc.id = n.rn % 8 + 1;

-- ---------- Plan de reservaciones ----------
CREATE TABLE #Plan (rn INT PRIMARY KEY, HuespedID INT, Entrada DATE, Noches TINYINT, NumHabs TINYINT,
                    Cancela BIT, Ant TINYINT, Salida DATE, Estado VARCHAR(12), FechaRes DATETIME2(0));
;WITH n AS (SELECT TOP (@NumRes) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS rn FROM sys.all_objects)
INSERT #Plan (rn, HuespedID, Entrada, Noches, NumHabs, Cancela, Ant)
SELECT rn,
       ABS(CHECKSUM(NEWID())) % 300 + 1,
       DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 357, '2026-01-01'),
       ABS(CHECKSUM(NEWID())) % 7 + 1,
       CASE WHEN ABS(CHECKSUM(NEWID())) % 100 < 15 THEN 2 ELSE 1 END,
       CASE WHEN ABS(CHECKSUM(NEWID())) % 100 < 12 THEN 1 ELSE 0 END,
       ABS(CHECKSUM(NEWID())) % 30 + 1
FROM n;

UPDATE #Plan SET Salida = DATEADD(DAY, Noches, Entrada);
UPDATE #Plan
SET Estado = CASE WHEN Cancela = 1   THEN 'Cancelada'
                  WHEN Salida <= @Hoy THEN 'Completada'
                  WHEN Entrada <= @Hoy THEN 'Confirmada'
                  WHEN ABS(CHECKSUM(NEWID())) % 10 < 7 THEN 'Confirmada'
                  ELSE 'Pendiente' END,
    FechaRes = DATEADD(HOUR, 9, CAST(CASE WHEN DATEADD(DAY, -Ant, Entrada) > @Hoy THEN @Hoy
                                          ELSE DATEADD(DAY, -Ant, Entrada) END AS DATETIME2(0)));

INSERT dbo.Reservacion (HuespedID, FechaReservacion, Estado)
SELECT HuespedID, FechaRes, Estado FROM #Plan ORDER BY rn;   -- ReservacionID = rn (BD recien creada)

-- ---------- Asignacion de habitaciones sin solapamiento (el trigger lo valida de nuevo) ----------
DECLARE @i INT = 1, @j INT, @k INT, @hab INT, @ent DATE, @sal DATE;
WHILE @i <= @NumRes
BEGIN
    SELECT @ent = Entrada, @sal = Salida, @k = NumHabs FROM #Plan WHERE rn = @i;
    SET @j = 1;
    WHILE @j <= @k
    BEGIN
        SET @hab = NULL;
        SELECT TOP (1) @hab = h.HabitacionID
        FROM dbo.Habitacion h
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ReservacionHabitacion x
                          WHERE x.HabitacionID = h.HabitacionID AND x.FechaEntrada < @sal AND x.FechaSalida > @ent)
          AND NOT EXISTS (SELECT 1 FROM dbo.ReservacionHabitacion y
                          WHERE y.ReservacionID = @i AND y.HabitacionID = h.HabitacionID)
        ORDER BY NEWID();

        IF @hab IS NOT NULL
            INSERT dbo.ReservacionHabitacion (ReservacionID, HabitacionID, FechaEntrada, FechaSalida, NumeroOcupantes, TarifaAplicada)
            SELECT @i, h.HabitacionID, @ent, @sal,
                   ABS(CHECKSUM(NEWID())) % t.CapacidadMaxima + 1,
                   tf.PrecioNoche
            FROM dbo.Habitacion h
            JOIN dbo.TipoHabitacion t ON t.TipoHabitacionID = h.TipoHabitacionID
            JOIN dbo.Tarifa tf ON tf.TipoHabitacionID = h.TipoHabitacionID
                              AND @ent BETWEEN tf.VigenteDesde AND tf.VigenteHasta
            WHERE h.HabitacionID = @hab;
        SET @j += 1;
    END
    SET @i += 1;
END

-- ---------- Estadias: ingreso formal de reservaciones no canceladas cuya entrada ya ocurrio ----------
INSERT dbo.Estadia (ReservacionID, FechaCheckIn, Estado)
SELECT p.rn, DATEADD(MINUTE, 840 + ABS(CHECKSUM(NEWID())) % 180, CAST(p.Entrada AS DATETIME2(0))), 'Activa'
FROM #Plan p
WHERE p.Estado IN ('Completada','Confirmada') AND p.Entrada <= @Hoy;

-- ---------- Consumos (1 a 2 por estadia) ----------
CREATE TABLE #Cat (id INT, Categoria VARCHAR(20), Descripcion VARCHAR(100), Precio DECIMAL(10,2));
INSERT #Cat VALUES (1,'Restaurante','Desayuno buffet',12.00),(2,'Restaurante','Cena a la carta',28.00),
 (3,'Minibar','Bebidas y snacks',7.50),(4,'Lavanderia','Lavado de ropa',15.00),(5,'Spa','Masaje relajante',45.00),
 (6,'Transporte','Traslado aeropuerto',30.00),(7,'Otros','Estacionamiento',8.00);

DECLARE @pase INT = 1;
WHILE @pase <= 2
BEGIN
    SELECT e.EstadiaID, p.Entrada,
           ABS(CHECKSUM(NEWID())) % 7 + 1  AS CatID,
           ABS(CHECKSUM(NEWID())) % 3 + 1  AS Cant,
           ABS(CHECKSUM(NEWID())) % 12     AS Hora,
           ABS(CHECKSUM(NEWID())) % 1000   AS Dia,
           CASE WHEN p.Salida <= @Hoy THEN p.Noches ELSE DATEDIFF(DAY, p.Entrada, @Hoy) + 1 END AS Rango
    INTO #Pick
    FROM dbo.Estadia e JOIN #Plan p ON p.rn = e.ReservacionID
    WHERE @pase = 1 OR ABS(CHECKSUM(NEWID())) % 2 = 0;

    INSERT dbo.Consumo (EstadiaID, Categoria, Descripcion, Cantidad, PrecioUnitario, FechaConsumo)
    SELECT x.EstadiaID, c.Categoria, c.Descripcion, x.Cant, c.Precio,
           DATEADD(HOUR, 8 + x.Hora, CAST(DATEADD(DAY, x.Dia % x.Rango, x.Entrada) AS DATETIME2(0)))
    FROM #Pick x JOIN #Cat c ON c.id = x.CatID;

    DROP TABLE #Pick;
    SET @pase += 1;
END

-- ---------- Pagos (parciales; las estadias terminadas se pagan completas) ----------
SELECT e.EstadiaID, p.Entrada, p.Salida,
       CAST(ISNULL(h.Hosp, 0) + ISNULL(c.Cons, 0) AS DECIMAL(12,2)) AS Total,
       CASE WHEN p.Salida <= @Hoy THEN 1 ELSE 0 END AS Cerrar,
       ABS(CHECKSUM(NEWID())) % 2 AS DosPagos,
       CAST((40 + ABS(CHECKSUM(NEWID())) % 31) / 100.0 AS DECIMAL(4,2)) AS Pct,
       ABS(CHECKSUM(NEWID())) % 3 AS Metodo
INTO #Tot
FROM dbo.Estadia e
JOIN #Plan p ON p.rn = e.ReservacionID
OUTER APPLY (SELECT SUM(DATEDIFF(DAY, rh.FechaEntrada, rh.FechaSalida) * rh.TarifaAplicada) AS Hosp
             FROM dbo.ReservacionHabitacion rh WHERE rh.ReservacionID = e.ReservacionID) h
OUTER APPLY (SELECT SUM(cn.Cantidad * cn.PrecioUnitario) AS Cons
             FROM dbo.Consumo cn WHERE cn.EstadiaID = e.EstadiaID) c;

-- Anticipo / pago parcial (estadias activas y estadias cerradas con dos pagos)
INSERT dbo.Pago (EstadiaID, Monto, MetodoPago, FechaPago, Referencia)
SELECT EstadiaID, CAST(ROUND(Total * Pct, 2) AS DECIMAL(12,2)),
       CHOOSE(Metodo + 1, 'Efectivo', 'Tarjeta', 'Transferencia'),
       DATEADD(HOUR, 15, CAST(Entrada AS DATETIME2(0))),
       CASE WHEN Metodo = 0 THEN NULL ELSE 'REF-' + CAST(EstadiaID AS VARCHAR(10)) + '-A' END
FROM #Tot WHERE Cerrar = 0 OR DosPagos = 1;

-- Pago final (liquida el saldo de las estadias terminadas)
INSERT dbo.Pago (EstadiaID, Monto, MetodoPago, FechaPago, Referencia)
SELECT EstadiaID,
       Total - CASE WHEN DosPagos = 1 THEN CAST(ROUND(Total * Pct, 2) AS DECIMAL(12,2)) ELSE 0 END,
       CHOOSE((Metodo + 1) % 3 + 1, 'Efectivo', 'Tarjeta', 'Transferencia'),
       DATEADD(HOUR, 11, CAST(Salida AS DATETIME2(0))),
       'REF-' + CAST(EstadiaID AS VARCHAR(10)) + '-F'
FROM #Tot WHERE Cerrar = 1;

-- Cierre de estadias terminadas (el trigger valida que el saldo sea 0)
UPDATE e
SET Estado = 'Cerrada', FechaCheckOut = DATEADD(HOUR, 12, CAST(t.Salida AS DATETIME2(0)))
FROM dbo.Estadia e JOIN #Tot t ON t.EstadiaID = e.EstadiaID
WHERE t.Cerrar = 1;

-- Estado operativo actual de las habitaciones
UPDATE h SET Estado = 'Ocupada'
FROM dbo.Habitacion h
WHERE EXISTS (SELECT 1 FROM dbo.ReservacionHabitacion rh
              JOIN dbo.Estadia e ON e.ReservacionID = rh.ReservacionID AND e.Estado = 'Activa'
              WHERE rh.HabitacionID = h.HabitacionID);

DROP TABLE #Tot; DROP TABLE #Cat; DROP TABLE #Plan;

-- ---------- Conteo de registros ----------
;WITH c AS (
    SELECT 'TipoHabitacion' AS Tabla, COUNT(*) AS Registros FROM dbo.TipoHabitacion UNION ALL
    SELECT 'Habitacion', COUNT(*) FROM dbo.Habitacion UNION ALL
    SELECT 'Huesped', COUNT(*) FROM dbo.Huesped UNION ALL
    SELECT 'Tarifa', COUNT(*) FROM dbo.Tarifa UNION ALL
    SELECT 'Reservacion', COUNT(*) FROM dbo.Reservacion UNION ALL
    SELECT 'ReservacionHabitacion', COUNT(*) FROM dbo.ReservacionHabitacion UNION ALL
    SELECT 'Estadia', COUNT(*) FROM dbo.Estadia UNION ALL
    SELECT 'Consumo', COUNT(*) FROM dbo.Consumo UNION ALL
    SELECT 'Pago', COUNT(*) FROM dbo.Pago)
SELECT Tabla, Registros FROM c
UNION ALL SELECT '*** TOTAL (debe estar entre 2000 y 3000) ***', SUM(Registros) FROM c;
GO

