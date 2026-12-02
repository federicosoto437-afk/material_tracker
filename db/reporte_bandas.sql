\pset footer off

\echo '== Refrescar la vista materializada del reporte =='
REFRESH MATERIALIZED VIEW reporte_inventario_bandas;

\echo '== Banda de detalle: categoria, material, almacen y ubicacion =='
SELECT categoria, sku, material, almacen, ubicacion, cantidad, unidad, valor
FROM reporte_inventario_bandas
ORDER BY categoria, sku, almacen;

\echo '== Bandas de pie de grupo y pie de documento =='
SELECT COALESCE(categoria, 'TOTAL GENERAL') AS banda,
       COUNT(DISTINCT sku) AS materiales,
       COUNT(*) AS registros,
       SUM(valor) AS valor
FROM reporte_inventario_bandas
GROUP BY ROLLUP (categoria)
ORDER BY categoria NULLS LAST;

\echo '== Refresco concurrente sin bloquear lecturas =='
REFRESH MATERIALIZED VIEW CONCURRENTLY reporte_inventario_bandas;
SELECT MAX(generado_en) AS datos_actualizados_al FROM reporte_inventario_bandas;

\echo '== Plan de ejecucion de la consulta del reporte =='
EXPLAIN ANALYZE
SELECT categoria, sku, material, almacen, ubicacion, cantidad, valor
FROM reporte_inventario_bandas
ORDER BY categoria, sku, almacen;
