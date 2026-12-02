\pset footer off

\echo '== Inventario actual clasificado por tipo y cantidad =='
WITH inventario AS (
  SELECT c.name AS tipo,
         m.sku,
         m.name AS material,
         m.unit AS unidad,
         COALESCE(SUM(s.quantity), 0) AS cantidad,
         m.min_stock AS minimo,
         ROUND(COALESCE(SUM(s.quantity), 0) * m.unit_cost, 2) AS valor,
         CASE WHEN COALESCE(SUM(s.quantity), 0) < m.min_stock THEN 'Stock bajo' ELSE 'OK' END AS estado
  FROM materials m
  JOIN categories c ON c.id = m.category_id
  LEFT JOIN stocks s ON s.material_id = m.id
  GROUP BY c.name, m.id
)
SELECT tipo, sku, material, cantidad, unidad, minimo, valor, estado
FROM inventario
ORDER BY tipo, sku;

\echo '== Resumen por tipo =='
WITH inventario AS (
  SELECT c.name AS tipo,
         ROUND(COALESCE(SUM(s.quantity), 0) * m.unit_cost, 2) AS valor,
         COALESCE(SUM(s.quantity), 0) < m.min_stock AS bajo
  FROM materials m
  JOIN categories c ON c.id = m.category_id
  LEFT JOIN stocks s ON s.material_id = m.id
  GROUP BY c.name, m.id
)
SELECT tipo, COUNT(*) AS materiales, COUNT(*) FILTER (WHERE bajo) AS con_stock_bajo, SUM(valor) AS valor_total
FROM inventario
GROUP BY tipo
ORDER BY tipo;

\echo '== Plan de ejecucion =='
EXPLAIN ANALYZE
SELECT c.name AS tipo, m.sku, COALESCE(SUM(s.quantity), 0) AS cantidad
FROM materials m
JOIN categories c ON c.id = m.category_id
LEFT JOIN stocks s ON s.material_id = m.id
GROUP BY c.name, m.id
ORDER BY tipo, m.sku;
