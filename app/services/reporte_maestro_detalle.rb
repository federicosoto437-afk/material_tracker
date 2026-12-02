class ReporteMaestroDetalle
  POR_PAGINA = 25

  SQL_MAESTRO = <<~SQL
    WITH RECURSIVE arbol AS (
      SELECT id, id AS raiz_id, 0 AS nivel, ARRAY[id] AS camino
      FROM categories
      WHERE parent_id IS NULL
      UNION ALL
      SELECT c.id, a.raiz_id, a.nivel + 1, a.camino || c.id
      FROM categories c
      JOIN arbol a ON c.parent_id = a.id
      WHERE NOT c.id = ANY(a.camino)
    ),
    existencias AS (
      SELECT material_id, SUM(quantity) AS cantidad
      FROM stocks
      GROUP BY material_id
    ),
    materiales AS (
      SELECT a.raiz_id, m.id, m.supplier_id, m.min_stock, m.unit_cost, COALESCE(e.cantidad, 0) AS cantidad
      FROM arbol a
      JOIN materials m ON m.category_id = a.id
      LEFT JOIN existencias e ON e.material_id = m.id
    )
    SELECT r.id,
           r.name AS categoria,
           (SELECT COUNT(*) FROM arbol s WHERE s.raiz_id = r.id AND s.nivel > 0) AS subcategorias,
           COUNT(mt.id) AS materiales,
           COUNT(DISTINCT mt.supplier_id) AS proveedores,
           COUNT(mt.id) FILTER (WHERE mt.cantidad < mt.min_stock) AS con_stock_bajo,
           ROUND(COALESCE(SUM(mt.cantidad * mt.unit_cost), 0), 2) AS valor
    FROM categories r
    LEFT JOIN materiales mt ON mt.raiz_id = r.id
    WHERE r.parent_id IS NULL
    GROUP BY r.id, r.name
    ORDER BY r.name
  SQL

  SQL_DETALLE = <<~SQL
    WITH RECURSIVE arbol AS (
      SELECT id, name, ARRAY[id] AS camino
      FROM categories
      WHERE id = ?
      UNION ALL
      SELECT c.id, c.name, a.camino || c.id
      FROM categories c
      JOIN arbol a ON c.parent_id = a.id
      WHERE NOT c.id = ANY(a.camino)
    ),
    pagina AS (
      SELECT m.id, m.sku, m.name, m.unit, m.min_stock, m.unit_cost, m.supplier_id, a.name AS subcategoria, COUNT(*) OVER () AS total
      FROM arbol a
      JOIN materials m ON m.category_id = a.id
      %{filtro}
      ORDER BY a.name, m.sku
      LIMIT ? OFFSET ?
    )
    SELECT pg.id,
           pg.subcategoria,
           pg.sku,
           pg.name AS material,
           pg.unit AS unidad,
           pg.total,
           p.name AS proveedor,
           p.contact_name AS contacto,
           p.phone AS telefono,
           pg.min_stock AS minimo,
           COALESCE(SUM(s.quantity), 0) AS cantidad,
           ROUND(COALESCE(SUM(s.quantity), 0) * pg.unit_cost, 2) AS valor,
           COALESCE(SUM(s.quantity), 0) < pg.min_stock AS stock_bajo,
           COALESCE(
             json_agg(
               json_build_object('almacen', w.name, 'ubicacion', COALESCE(l.code, 'Sin ubicación asignada'), 'cantidad', s.quantity)
               ORDER BY w.name
             ) FILTER (WHERE s.id IS NOT NULL),
             '[]'
           ) AS existencias
    FROM pagina pg
    JOIN suppliers p ON p.id = pg.supplier_id
    LEFT JOIN stocks s ON s.material_id = pg.id
    LEFT JOIN warehouses w ON w.id = s.warehouse_id
    LEFT JOIN locations l ON l.id = s.location_id
    GROUP BY pg.id, pg.subcategoria, pg.sku, pg.name, pg.unit, pg.total, pg.min_stock, pg.unit_cost, p.id
    ORDER BY pg.subcategoria, pg.sku
  SQL

  FILTRO_STOCK_BAJO = "WHERE (SELECT COALESCE(SUM(st.quantity), 0) FROM stocks st WHERE st.material_id = m.id) < m.min_stock"

  attr_reader :categoria_id, :solo_stock_bajo, :pagina

  def initialize(categoria_id: nil, solo_stock_bajo: false, pagina: 1)
    @categoria_id = categoria_id.presence&.to_i
    @solo_stock_bajo = ActiveModel::Type::Boolean.new.cast(solo_stock_bajo) || false
    @pagina = [pagina.to_i, 1].max
  end

  def maestro
    @maestro ||= ejecutar(SQL_MAESTRO)
  end

  def categoria
    return @categoria if defined?(@categoria)

    @categoria = if categoria_id
      Category.find(categoria_id)
    else
      con_materiales = maestro.find { |fila| fila["materiales"].to_i.positive? }
      con_materiales ? Category.find(con_materiales["id"]) : Category.raices.first
    end
  end

  def subcategorias
    @subcategorias ||= categoria ? categoria.children.pluck(:name) : []
  end

  def detalle
    return [] unless categoria

    @detalle ||= begin
      sql = format(SQL_DETALLE, filtro: solo_stock_bajo ? FILTRO_STOCK_BAJO : "")
      ejecutar(sql, categoria.id, POR_PAGINA, (pagina - 1) * POR_PAGINA).map do |fila|
        existencias = fila["existencias"]
        fila.merge("existencias" => existencias.is_a?(String) ? JSON.parse(existencias) : existencias)
      end
    end
  end

  def total_materiales
    detalle.first ? detalle.first["total"].to_i : 0
  end

  def total_paginas
    [(total_materiales.to_f / POR_PAGINA).ceil, 1].max
  end

  def pagina_anterior
    pagina - 1 if pagina > 1
  end

  def pagina_siguiente
    pagina + 1 if pagina < total_paginas
  end

  private

  def ejecutar(sql, *valores)
    consulta = valores.any? ? ActiveRecord::Base.sanitize_sql_array([sql, *valores]) : sql
    ActiveRecord::Base.connection.select_all(consulta).to_a
  end
end
