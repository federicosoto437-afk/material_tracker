require "test_helper"

class ReporteMaestroDetalleRendimientoTest < ActionDispatch::IntegrationTest
  setup do
    post login_path, params: { email: "supervisor@constructify.com", password: "Super123!" }
    get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id)
  end

  test "el numero de consultas no crece con el numero de materiales" do
    con_pocos = contar_consultas { get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id) }
    crear_materiales(200)
    con_muchos = contar_consultas { get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id) }
    assert_response :success
    assert_equal con_pocos, con_muchos
  end

  test "con 3000 materiales el reporte responde en menos de un segundo" do
    crear_materiales(3000)
    inicio = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id, stock_bajo: 1)
    duracion = Process.clock_gettime(Process::CLOCK_MONOTONIC) - inicio
    assert_response :success
    assert_select "#detalle tbody tr", 25
    assert_operator duracion, :<, 1.0, "El reporte tardó #{duracion.round(3)} s"
  end

  private

  def crear_materiales(cantidad)
    materiales = Array.new(cantidad) do |numero|
      { sku: format("PRF-%05d", numero), name: "Material de prueba #{numero}", unit: "pieza", unit_cost: 10, min_stock: 50, supplier_id: suppliers(:cementos).id, category_id: categories(:cementos).id }
    end
    ids = Material.insert_all!(materiales, returning: :id).rows.flatten
    Stock.insert_all!(ids.map { |id| { material_id: id, warehouse_id: warehouses(:central).id, quantity: id % 100 } })
  end

  def contar_consultas(&bloque)
    consultas = 0
    contador = ->(*, payload) { consultas += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
    ActiveSupport::Notifications.subscribed(contador, "sql.active_record", &bloque)
    consultas
  end
end
