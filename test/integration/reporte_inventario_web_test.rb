require "test_helper"

class ReporteInventarioWebTest < ActionDispatch::IntegrationTest
  test "sin sesion redirige al login" do
    get reporte_inventario_path
    assert_redirected_to login_path
  end

  test "el supervisor ve el reporte tabular por tipo" do
    iniciar_sesion
    get reporte_inventario_path
    assert_response :success
    assert_select "h1", "Reporte de inventario por tipo"
    assert_select "#detalle tr.bajo td", "CEM-50"
    assert_select "#detalle td", "Cementos"
    assert_select "a.boton-exportar[href=?]", reporte_inventario_path(format: :csv)
  end

  test "el reporte se exporta como archivo csv" do
    iniciar_sesion
    get reporte_inventario_path(format: :csv)
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match "attachment", response.headers["Content-Disposition"]
    assert_match(/inventario_por_tipo_\d{8}\.csv/, response.headers["Content-Disposition"])
    assert_match "CEM-50", response.body
  end

  test "el csv respeta el filtro por tipo" do
    iniciar_sesion
    get reporte_inventario_path(format: :csv, categoria: categories(:aceros).id)
    assert_response :success
    assert_no_match "CEM-50", response.body
  end

  private

  def iniciar_sesion
    post login_path, params: { email: "supervisor@constructify.com", password: "Super123!" }
  end
end
