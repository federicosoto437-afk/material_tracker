class ReporteInventarioBandas
  CANAL = "reporte_inventario_bandas"

  Grupo = Struct.new(:categoria, :filas, keyword_init: true) do
    def valor
      filas.sum { |fila| fila["valor"].to_d }
    end

    def materiales
      filas.map { |fila| fila["sku"] }.uniq.size
    end
  end

  attr_reader :categoria_id, :almacen_id

  def self.refrescar!
    modo = poblada? ? "CONCURRENTLY " : ""
    ActiveRecord::Base.connection.execute("REFRESH MATERIALIZED VIEW #{modo}reporte_inventario_bandas")
  end

  def self.poblada?
    ActiveRecord::Base.connection.select_value(<<~SQL) == true
      SELECT ispopulated FROM pg_matviews WHERE matviewname = 'reporte_inventario_bandas'
    SQL
  end

  def initialize(categoria_id: nil, almacen_id: nil)
    @categoria_id = categoria_id.presence&.to_i
    @almacen_id = almacen_id.presence&.to_i
  end

  def filas
    @filas ||= consultar
  end

  def grupos
    @grupos ||= filas.group_by { |fila| fila["categoria"] }.map do |categoria, filas_del_grupo|
      Grupo.new(categoria: categoria, filas: filas_del_grupo)
    end
  end

  def valor_total
    filas.sum { |fila| fila["valor"].to_d }
  end

  def actualizado_en
    valor = filas.first&.dig("generado_en") || ActiveRecord::Base.connection.select_value("SELECT MAX(generado_en) FROM reporte_inventario_bandas")
    valor && Time.zone.parse(valor.to_s)
  end

  def descripcion_filtros
    categoria = categoria_id ? Category.find_by(id: categoria_id)&.name : "Todas"
    almacen = almacen_id ? Warehouse.find_by(id: almacen_id)&.name : "Todos"
    "Categoría: #{categoria || 'Sin datos'} · Almacén: #{almacen || 'Sin datos'}"
  end

  private

  def consultar
    self.class.refrescar! unless self.class.poblada?

    condiciones = []
    valores = []
    if categoria_id
      condiciones << "categoria_id = ?"
      valores << categoria_id
    end
    if almacen_id
      condiciones << "almacen_id = ?"
      valores << almacen_id
    end

    sql = +"SELECT categoria, sku, material, unidad, almacen, ubicacion, cantidad, valor, generado_en FROM reporte_inventario_bandas"
    sql << " WHERE #{condiciones.join(' AND ')}" if condiciones.any?
    sql << " ORDER BY categoria, sku, almacen"

    ActiveRecord::Base.connection.select_all(ActiveRecord::Base.sanitize_sql_array([sql, *valores])).to_a
  end
end
