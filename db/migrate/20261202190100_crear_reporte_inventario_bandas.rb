class CrearReporteInventarioBandas < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      CREATE MATERIALIZED VIEW reporte_inventario_bandas AS
      SELECT m.id AS material_id,
             COALESCE(w.id, 0) AS almacen_clave,
             c.id AS categoria_id,
             c.name AS categoria,
             m.sku,
             m.name AS material,
             m.unit AS unidad,
             w.id AS almacen_id,
             COALESCE(w.name, 'Sin existencias') AS almacen,
             COALESCE(l.code, 'Sin ubicación asignada') AS ubicacion,
             COALESCE(s.quantity, 0) AS cantidad,
             ROUND(COALESCE(s.quantity, 0) * m.unit_cost, 2) AS valor,
             now() AS generado_en
      FROM materials m
      JOIN categories c ON c.id = m.category_id
      LEFT JOIN stocks s ON s.material_id = m.id
      LEFT JOIN warehouses w ON w.id = s.warehouse_id
      LEFT JOIN locations l ON l.id = s.location_id;

      CREATE UNIQUE INDEX index_reporte_inventario_bandas_unico
        ON reporte_inventario_bandas (material_id, almacen_clave);

      CREATE INDEX index_reporte_inventario_bandas_orden
        ON reporte_inventario_bandas (categoria, sku, almacen);
    SQL
  end

  def down
    execute "DROP MATERIALIZED VIEW reporte_inventario_bandas"
  end
end
