require "test_helper"

class ReporteBandasWebTest < ActionDispatch::IntegrationTest
  setup do
    ReporteInventarioBandas.refrescar!
  end

  test "sin sesion redirige al login" do
    get reporte_bandas_path
    assert_redirected_to login_path
  end

  test "la pantalla muestra las bandas del reporte" do
    iniciar_sesion("admin@constructify.com", "Admin123!")
    get reporte_bandas_path
    assert_response :success
    assert_select ".banda-documento h1", "Reporte de inventario de materiales"
    assert_select "thead.banda-pagina th", "Ubicación"
    assert_select "tr.banda-grupo th", "Categoría: Cementos"
    assert_select "tr.banda-detalle td", "Pasillo 1 - Estante A"
    assert_select "tr.banda-pie-grupo td", /Subtotal Cementos/
    assert_select "tfoot.banda-pie-documento th", "Total general"
  end

  test "el reporte se descarga en pdf" do
    iniciar_sesion("almacen@constructify.com", "Almacen123!")
    get reporte_bandas_path(format: :pdf)
    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert response.body.start_with?("%PDF")
  end

  test "actualizar ahora envia el job a sidekiq" do
    iniciar_sesion("almacen@constructify.com", "Almacen123!")
    post actualizar_reporte_bandas_path
    assert_redirected_to reporte_bandas_path
    assert_equal 1, ActualizarReporteInventarioJob.jobs.size
  end

  test "solo el admin puede abrir el panel de sidekiq" do
    iniciar_sesion("almacen@constructify.com", "Almacen123!")
    get "/sidekiq"
    assert_response :not_found
  end

  private

  def iniciar_sesion(email, clave)
    post login_path, params: { email: email, password: clave }
  end
end
