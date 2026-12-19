USE [LABNOVA_Rec];
GO
-- Probar la aplicación recuperada sin alterar el cierre.
IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE database_id=DB_ID() AND state_desc='ONLINE' AND recovery_model_desc='FULL')
 THROW 51010,'Modo o estado incorrecto',1;
BEGIN TRY
 EXEC dbo.Vender 105,1,1,95;
 THROW 51011,'Venta sin existencias aceptada',1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>51001 THROW;
 SELECT ERROR_NUMBER() AS rechazo_por_stock;
END CATCH;
IF EXISTS(SELECT 1 FROM dbo.Venta WHERE id=105) OR (SELECT stock FROM dbo.Producto WHERE id=1)<>94
 THROW 51012,'El rechazo modifico datos',1;
BEGIN TRANSACTION;
EXECUTE AS USER='Prueba';
EXEC dbo.Vender 105,1,1,1;
SELECT COUNT(*) AS ventas_prueba,SUM(importe) AS total_prueba FROM dbo.Resumen;
REVERT;
IF (SELECT stock FROM dbo.Producto WHERE id=1)<>93 OR (SELECT SUM(importe) FROM dbo.Resumen)<>207.50
 THROW 51013,'Fallo al reabrir caja',1;
ROLLBACK;
IF (SELECT stock FROM dbo.Producto WHERE id=1)<>94 OR (SELECT SUM(importe) FROM dbo.Resumen)<>195 OR EXISTS(SELECT 1 FROM dbo.Venta WHERE id=105)
 THROW 51014,'Cierre alterado',1;
SELECT 'Caja operativa' AS resultado,COUNT(*) AS ventas_finales,SUM(importe) AS cierre FROM dbo.Resumen;
GO
