USE [LABNOVA_Rec];
GO
SELECT name,state_desc,recovery_model_desc FROM sys.databases WHERE name IN ('LABNOVA','LABNOVA_Rec');
DBCC CHECKDB WITH NO_INFOMSGS, ALL_ERRORMSGS;
SELECT 'DESPUES' etapa,COUNT(*) ventas,SUM(importe) soles FROM dbo.Resumen;
SELECT * FROM dbo.Resumen ORDER BY id;
SELECT id,stock FROM dbo.Producto ORDER BY id;
IF EXISTS(SELECT * FROM #ventas EXCEPT SELECT * FROM dbo.Venta)
 OR EXISTS(SELECT * FROM dbo.Venta EXCEPT SELECT * FROM #ventas)
 OR EXISTS(SELECT * FROM #productos EXCEPT SELECT * FROM dbo.Producto)
 OR EXISTS(SELECT * FROM dbo.Producto EXCEPT SELECT * FROM #productos)
 OR EXISTS(SELECT * FROM #clientes EXCEPT SELECT * FROM dbo.Cliente)
 OR EXISTS(SELECT * FROM dbo.Cliente EXCEPT SELECT * FROM #clientes)
 THROW 51007,'Diferencias respecto al estado previo',1;
IF (SELECT COUNT(*) FROM dbo.Resumen)<>4 OR (SELECT SUM(importe) FROM dbo.Resumen)<>195
 THROW 51008,'No cuadra el cierre',1;
SELECT 'Sin diferencias en las tres tablas, en ambos sentidos' conciliacion;
EXECUTE AS USER='Prueba';
SELECT COUNT(*) ventas_visibles,HAS_PERMS_BY_NAME('dbo.Venta','OBJECT','DELETE') puede_borrar FROM dbo.Resumen;
IF HAS_PERMS_BY_NAME('dbo.Venta','OBJECT','DELETE')<>0 THROW 51009,'Permiso indebido',1;
REVERT;
GO
