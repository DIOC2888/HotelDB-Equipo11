/* =====================================================================
   01. BASE DE DATOS Y TABLAS                                  [SCRIPT]
   ===================================================================== */
USE master;
GO
IF DB_ID(N'HotelDB') IS NOT NULL
BEGIN
    ALTER DATABASE HotelDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE HotelDB;
END
GO
CREATE DATABASE HotelDB;
GO
ALTER DATABASE HotelDB SET RECOVERY FULL;   -- necesario para respaldos de log / estrategia de recuperacion
GO
USE HotelDB;
GO

-- 1) Tipos de habitacion (capacidad maxima definida por tipo)
CREATE TABLE dbo.TipoHabitacion (
    TipoHabitacionID INT IDENTITY(1,1) NOT NULL,
    Nombre           VARCHAR(50)  NOT NULL,
    Descripcion      VARCHAR(200) NULL,
    CapacidadMaxima  TINYINT      NOT NULL,
    CONSTRAINT PK_TipoHabitacion        PRIMARY KEY (TipoHabitacionID),
    CONSTRAINT UQ_TipoHabitacion_Nombre UNIQUE (Nombre),
    CONSTRAINT CK_TipoHabitacion_Cap    CHECK (CapacidadMaxima BETWEEN 1 AND 10)
);

-- 2) Habitaciones (cada una pertenece a un tipo)
CREATE TABLE dbo.Habitacion (
    HabitacionID     INT IDENTITY(1,1) NOT NULL,
    NumeroHabitacion VARCHAR(10) NOT NULL,
    TipoHabitacionID INT         NOT NULL,
    Piso             TINYINT     NOT NULL,
    Estado           VARCHAR(15) NOT NULL CONSTRAINT DF_Habitacion_Estado DEFAULT 'Disponible',
    CONSTRAINT PK_Habitacion        PRIMARY KEY (HabitacionID),
    CONSTRAINT UQ_Habitacion_Numero UNIQUE (NumeroHabitacion),
    CONSTRAINT FK_Habitacion_Tipo   FOREIGN KEY (TipoHabitacionID) REFERENCES dbo.TipoHabitacion(TipoHabitacionID),
    CONSTRAINT CK_Habitacion_Piso   CHECK (Piso BETWEEN 1 AND 30),
    CONSTRAINT CK_Habitacion_Estado CHECK (Estado IN ('Disponible','Ocupada','Mantenimiento','Limpieza'))
);

-- 3) Huespedes
CREATE TABLE dbo.Huesped (
    HuespedID       INT IDENTITY(1,1) NOT NULL,
    Nombre          VARCHAR(60)  NOT NULL,
    Apellido        VARCHAR(60)  NOT NULL,
    TipoDocumento   VARCHAR(15)  NOT NULL,
    NumeroDocumento VARCHAR(30)  NOT NULL,
    Email           VARCHAR(100) NOT NULL,
    Telefono        VARCHAR(20)  NULL,
    Nacionalidad    VARCHAR(40)  NOT NULL,
    FechaRegistro   DATETIME2(0) NOT NULL CONSTRAINT DF_Huesped_Fecha DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Huesped        PRIMARY KEY (HuespedID),
    CONSTRAINT UQ_Huesped_Doc    UNIQUE (TipoDocumento, NumeroDocumento),
    CONSTRAINT UQ_Huesped_Email  UNIQUE (Email),
    CONSTRAINT CK_Huesped_TipoDoc CHECK (TipoDocumento IN ('Cedula','Pasaporte','Licencia')),
    CONSTRAINT CK_Huesped_Email   CHECK (Email LIKE '%_@_%._%')
);

-- 4) Tarifas por tipo de habitacion y temporada (la temporada se maneja como vigencia de la tarifa)
CREATE TABLE dbo.Tarifa (
    TarifaID         INT IDENTITY(1,1) NOT NULL,
    TipoHabitacionID INT           NOT NULL,
    Temporada        VARCHAR(20)   NOT NULL,
    VigenteDesde     DATE          NOT NULL,
    VigenteHasta     DATE          NOT NULL,
    PrecioNoche      DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_Tarifa        PRIMARY KEY (TarifaID),
    CONSTRAINT FK_Tarifa_Tipo   FOREIGN KEY (TipoHabitacionID) REFERENCES dbo.TipoHabitacion(TipoHabitacionID),
    CONSTRAINT UQ_Tarifa_TipoVigencia UNIQUE (TipoHabitacionID, VigenteDesde),
    CONSTRAINT CK_Tarifa_Precio    CHECK (PrecioNoche > 0),
    CONSTRAINT CK_Tarifa_Vigencia  CHECK (VigenteHasta >= VigenteDesde),
    CONSTRAINT CK_Tarifa_Temporada CHECK (Temporada IN ('Alta','Baja','Semana Santa','Fin de Anio'))
);

-- 5) Reservaciones (pertenecen a un huesped)
CREATE TABLE dbo.Reservacion (
    ReservacionID    INT IDENTITY(1,1) NOT NULL,
    HuespedID        INT          NOT NULL,
    FechaReservacion DATETIME2(0) NOT NULL CONSTRAINT DF_Reservacion_Fecha DEFAULT SYSDATETIME(),
    Estado           VARCHAR(12)  NOT NULL CONSTRAINT DF_Reservacion_Estado DEFAULT 'Pendiente',
    Observaciones    VARCHAR(200) NULL,
    CONSTRAINT PK_Reservacion        PRIMARY KEY (ReservacionID),
    CONSTRAINT FK_Reservacion_Huesped FOREIGN KEY (HuespedID) REFERENCES dbo.Huesped(HuespedID),
    CONSTRAINT CK_Reservacion_Estado CHECK (Estado IN ('Pendiente','Confirmada','Cancelada','Completada'))
);

-- 6) Detalle: una reservacion puede incluir una o varias habitaciones (intervalo [entrada, salida) )
CREATE TABLE dbo.ReservacionHabitacion (
    ReservacionHabitacionID INT IDENTITY(1,1) NOT NULL,
    ReservacionID   INT           NOT NULL,
    HabitacionID    INT           NOT NULL,
    FechaEntrada    DATE          NOT NULL,
    FechaSalida     DATE          NOT NULL,
    NumeroOcupantes TINYINT       NOT NULL,
    TarifaAplicada  DECIMAL(10,2) NOT NULL,   -- precio por noche congelado al reservar
    CONSTRAINT PK_ReservacionHabitacion PRIMARY KEY (ReservacionHabitacionID),
    CONSTRAINT FK_RH_Reservacion FOREIGN KEY (ReservacionID) REFERENCES dbo.Reservacion(ReservacionID),
    CONSTRAINT FK_RH_Habitacion  FOREIGN KEY (HabitacionID)  REFERENCES dbo.Habitacion(HabitacionID),
    CONSTRAINT UQ_RH_ReservHab   UNIQUE (ReservacionID, HabitacionID),
    CONSTRAINT CK_RH_Fechas      CHECK (FechaSalida > FechaEntrada),
    CONSTRAINT CK_RH_Ocupantes   CHECK (NumeroOcupantes >= 1),
    CONSTRAINT CK_RH_Tarifa      CHECK (TarifaAplicada > 0)
);

-- 7) Estadia formal (se genera al ingresar el huesped)
CREATE TABLE dbo.Estadia (
    EstadiaID     INT IDENTITY(1,1) NOT NULL,
    ReservacionID INT          NOT NULL,
    FechaCheckIn  DATETIME2(0) NOT NULL,
    FechaCheckOut DATETIME2(0) NULL,
    Estado        VARCHAR(10)  NOT NULL CONSTRAINT DF_Estadia_Estado DEFAULT 'Activa',
    CONSTRAINT PK_Estadia         PRIMARY KEY (EstadiaID),
    CONSTRAINT FK_Estadia_Reserv  FOREIGN KEY (ReservacionID) REFERENCES dbo.Reservacion(ReservacionID),
    CONSTRAINT UQ_Estadia_Reserv  UNIQUE (ReservacionID),
    CONSTRAINT CK_Estadia_Estado  CHECK (Estado IN ('Activa','Cerrada')),
    CONSTRAINT CK_Estadia_Cierre  CHECK ( (Estado = 'Activa'  AND FechaCheckOut IS NULL)
                                       OR (Estado = 'Cerrada' AND FechaCheckOut IS NOT NULL AND FechaCheckOut > FechaCheckIn) )
);

-- 8) Consumos adicionales durante la estadia
CREATE TABLE dbo.Consumo (
    ConsumoID      INT IDENTITY(1,1) NOT NULL,
    EstadiaID      INT           NOT NULL,
    Categoria      VARCHAR(20)   NOT NULL,
    Descripcion    VARCHAR(100)  NOT NULL,
    Cantidad       SMALLINT      NOT NULL,
    PrecioUnitario DECIMAL(10,2) NOT NULL,
    FechaConsumo   DATETIME2(0)  NOT NULL CONSTRAINT DF_Consumo_Fecha DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Consumo        PRIMARY KEY (ConsumoID),
    CONSTRAINT FK_Consumo_Estadia FOREIGN KEY (EstadiaID) REFERENCES dbo.Estadia(EstadiaID),
    CONSTRAINT CK_Consumo_Cant   CHECK (Cantidad > 0),
    CONSTRAINT CK_Consumo_Precio CHECK (PrecioUnitario >= 0),
    CONSTRAINT CK_Consumo_Cat    CHECK (Categoria IN ('Restaurante','Minibar','Lavanderia','Spa','Transporte','Otros'))
);

-- 9) Pagos (pueden ser parciales)
CREATE TABLE dbo.Pago (
    PagoID     INT IDENTITY(1,1) NOT NULL,
    EstadiaID  INT           NOT NULL,
    Monto      DECIMAL(12,2) NOT NULL,
    MetodoPago VARCHAR(15)   NOT NULL,
    FechaPago  DATETIME2(0)  NOT NULL CONSTRAINT DF_Pago_Fecha DEFAULT SYSDATETIME(),
    Referencia VARCHAR(40)   NULL,
    CONSTRAINT PK_Pago         PRIMARY KEY (PagoID),
    CONSTRAINT FK_Pago_Estadia FOREIGN KEY (EstadiaID) REFERENCES dbo.Estadia(EstadiaID),
    CONSTRAINT CK_Pago_Monto   CHECK (Monto > 0),
    CONSTRAINT CK_Pago_Metodo  CHECK (MetodoPago IN ('Efectivo','Tarjeta','Transferencia'))
);

-- 10) Auditoria (la alimenta el trigger de la seccion 07)
CREATE TABLE dbo.AuditoriaCambios (
    AuditoriaID   BIGINT IDENTITY(1,1) NOT NULL,
    Tabla         VARCHAR(50)  NOT NULL,
    Operacion     VARCHAR(10)  NOT NULL,
    RegistroID    INT          NOT NULL,
    UsuarioBD     SYSNAME      NOT NULL CONSTRAINT DF_Aud_Usuario DEFAULT USER_NAME(),
    LoginName     SYSNAME      NOT NULL CONSTRAINT DF_Aud_Login   DEFAULT SUSER_SNAME(),
    FechaHora     DATETIME2(0) NOT NULL CONSTRAINT DF_Aud_Fecha   DEFAULT SYSDATETIME(),
    ValorAnterior VARCHAR(400) NULL,
    ValorNuevo    VARCHAR(400) NULL,
    CONSTRAINT PK_AuditoriaCambios PRIMARY KEY (AuditoriaID),
    CONSTRAINT CK_Aud_Operacion CHECK (Operacion IN ('INSERT','UPDATE','DELETE'))
);
GO

