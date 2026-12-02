require "csv"

class ReporteInventarioPorTipo
  ENCABEZADOS = ["Tipo", "SKU", "Material", "Unidad", "Cantidad", "Mínimo", "Costo unitario", "Valor", "Estado"].freeze

  BASE = <<~SQL
    WITH inventario AS (
      SELECT c.name AS tipo,
             m.sku,
             m.name AS material,
             m.unit AS unidad,
             COALESCE(SUM(s.quantity), 0) AS cantidad,
             m.min_stock AS minimo,
             m.unit_cost AS costo_unitario,
             ROUND(COALESCE(SUM(s.quantity), 0) * m.unit_cost, 2) AS valor,
             CASE WHEN COALESCE(SUM(s.quantity), 0) < m.min_stock THEN 'Stock bajo' ELSE 'OK' END AS estado
      FROM materials m
      JOIN categories c ON c.id = m.category_id
      LEFT JOIN stocks s ON s.material_id = m.id
      %{filtro}
      GROUP BY c.name, m.id
    )
  SQL

  attr_reader :categoria_id

  def initialize(categoria_id: nil)
    @categoria_id = categoria_id.presence&.to_i
  end

  def detalle
    @detalle ||= consultar(<<~SQL)
      SELECT tipo, sku, material, unidad, cantidad, minimo, costo_unitario, valor, estado
      FROM inventario
      ORDER BY tipo, sku
    SQL
  end

  def resumen
    @resumen ||= consultar(<<~SQL)
      SELECT tipo,
             COUNT(*) AS materiales,
             SUM(valor) AS valor_total,
             COUNT(*) FILTER (WHERE estado = 'Stock bajo') AS con_stock_bajo
      FROM inventario
      GROUP BY tipo
      ORDER BY tipo
    SQL
  end

  def valor_total
    resumen.sum { |fila| fila["valor_total"].to_d }
  end

  def to_csv
    "﻿" + CSV.generate do |csv|
      csv << ENCABEZADOS
      detalle.each do |fila|
        csv << [
          fila["tipo"],
          fila["sku"],
          fila["material"],
          fila["unidad"],
          decimal(fila["cantidad"]),
          decimal(fila["minimo"]),
          decimal(fila["costo_unitario"]),
          decimal(fila["valor"]),
          fila["estado"]
        ]
      end
    end
  end

  def nombre_archivo
    "inventario_por_tipo_#{Date.current.strftime('%Y%m%d')}.csv"
  end

  private

  def consultar(consulta)
    filtro = categoria_id ? "WHERE m.category_id = ?" : ""
    sql = format(BASE, filtro: filtro) + consulta
    sql = ActiveRecord::Base.sanitize_sql_array([sql, categoria_id]) if categoria_id
    ActiveRecord::Base.connection.select_all(sql).to_a
  end

  def decimal(valor)
    format("%.2f", valor.to_d)
  end
end
