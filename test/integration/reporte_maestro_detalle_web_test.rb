require "test_helper"

class ReporteMaestroDetalleWebTest < ActionDispatch::IntegrationTest
  test "sin sesion redirige al login" do
    get reporte_maestro_detalle_path
    assert_redirected_to login_path
  end

  test "muestra el maestro y el detalle de la categoria elegida" do
    iniciar_sesion
    get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id)
    assert_response :success
    assert_select "turbo-frame#maestro_detalle"
    assert_select "#maestro tr.seleccionada td a", "Obra gris"
    assert_select "#maestro td a", "Estructura"
    assert_select ".detalle-encabezado h2", "Detalle: Obra gris"
    assert_select "#detalle tr.bajo td", "CEM-50"
    assert_select "#detalle td", /Cementos del Norte/
    assert_select "#detalle details li", /Almacen Central · Pasillo 1 - Estante A/
  end

  test "el filtro de stock bajo se mantiene en el detalle" do
    iniciar_sesion
    Material.create!(sku: "CEM-25", name: "Cemento gris 25 kg", unit: "bulto", unit_cost: 98, min_stock: 0, supplier: suppliers(:cementos), category: categories(:cementos))
    get reporte_maestro_detalle_path(categoria: categories(:obra_gris).id, stock_bajo: 1)
    assert_response :success
    assert_select "#detalle td", "CEM-50"
    assert_select "#detalle td", { text: "CEM-25", count: 0 }
    assert_select "input[name=stock_bajo][checked]"
  end

  test "una categoria que no existe responde 404" do
    iniciar_sesion
    get reporte_maestro_detalle_path(categoria: 0)
    assert_response :not_found
  end

  private

  def iniciar_sesion
    post login_path, params: { email: "supervisor@constructify.com", password: "Super123!" }
  end
end
