-- Elegir en SSMS la base de origen y luego la terminada en _Rec.
SELECT DB_NAME() AS base_actual, * FROM dbo.Resumen ORDER BY id;
SELECT COUNT(*) ventas, SUM(importe) soles FROM dbo.Resumen;
SELECT p.nombre,p.stock, SUM(v.cantidad) unidades_vendidas,
 p.stock+SUM(v.cantidad) inventario_inicial_inferido
FROM dbo.Producto p JOIN dbo.Venta v ON p.id=v.producto
GROUP BY p.nombre,p.stock;
