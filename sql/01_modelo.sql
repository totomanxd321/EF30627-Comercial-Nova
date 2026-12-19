SET NOCOUNT ON;
SET XACT_ABORT ON;
CREATE DATABASE [LABNOVA];
GO
ALTER DATABASE [LABNOVA] SET RECOVERY FULL;
SELECT name,state_desc,recovery_model_desc FROM sys.databases WHERE name='LABNOVA';
GO
USE [LABNOVA];
GO
CREATE TABLE dbo.Cliente(id int PRIMARY KEY, nombre nvarchar(60) NOT NULL);
CREATE TABLE dbo.Producto(id int PRIMARY KEY, nombre nvarchar(60) NOT NULL,
 precio decimal(10,2) NOT NULL CHECK(precio>0), stock int NOT NULL CHECK(stock>=0));
CREATE TABLE dbo.Venta(id int PRIMARY KEY, cliente int NOT NULL REFERENCES dbo.Cliente(id),
 producto int NOT NULL REFERENCES dbo.Producto(id),cantidad int NOT NULL CHECK(cantidad>0),
 precio decimal(10,2) NOT NULL CHECK(precio>0), fecha datetime2 NOT NULL DEFAULT SYSDATETIME());
INSERT dbo.Cliente VALUES(1,'Libreria Sol'),(2,'Tienda Norte');
INSERT dbo.Producto VALUES(1,'Cuaderno',12.50,100),(2,'Agenda',30,50);
GO
CREATE VIEW dbo.Resumen AS
 SELECT v.id,c.nombre cliente,p.nombre producto,v.cantidad,v.precio,v.cantidad*v.precio importe
 FROM dbo.Venta v JOIN dbo.Cliente c ON c.id=v.cliente JOIN dbo.Producto p ON p.id=v.producto;
GO
CREATE PROCEDURE dbo.Vender @id int,@cliente int,@producto int,@cantidad int AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  UPDATE dbo.Producto SET stock=stock-@cantidad
   WHERE id=@producto AND stock>=@cantidad AND @cantidad>0;
  IF @@ROWCOUNT<>1 THROW 51001,'Producto o cantidad no disponible',1;
  INSERT dbo.Venta(id,cliente,producto,cantidad,precio)
   SELECT @id,@cliente,id,@cantidad,precio FROM dbo.Producto WHERE id=@producto;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH
END;
GO
CREATE ROLE Caja;
CREATE USER Prueba WITHOUT LOGIN;
ALTER ROLE Caja ADD MEMBER Prueba;
GRANT EXECUTE ON dbo.Vender TO Caja;
GRANT SELECT ON dbo.Resumen TO Caja;
DENY DELETE,UPDATE,INSERT ON dbo.Venta TO Caja;
EXECUTE AS USER='Prueba';
EXEC dbo.Vender 101,1,1,2;
SELECT USER_NAME() usuario,HAS_PERMS_BY_NAME('dbo.Venta','OBJECT','DELETE') puede_borrar;
BEGIN TRY
 DELETE dbo.Venta WHERE id=101;
 THROW 51002,'Fallo de permisos',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>229 THROW;
 SELECT ERROR_NUMBER() borrado_denegado;
END CATCH;
REVERT;
BEGIN TRY
 EXEC dbo.Vender 101,1,1,3;
 THROW 51003,'Se acepto ID duplicado',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>2627 THROW;
 SELECT ERROR_NUMBER() duplicado,stock stock_tras_rollback FROM dbo.Producto WHERE id=1;
END CATCH;
IF (SELECT stock FROM dbo.Producto WHERE id=1)<>98 THROW 51004,'Stock incorrecto',1;
GO
