require "test_helper"

class ReporteInventarioPdfTest < ActiveSupport::TestCase
  setup do
    50.times do |numero|
      material = Material.create!(sku: format("TAB-%02d", numero), name: "Tabique rojo #{numero}", unit: "pieza", unit_cost: 6.8, min_stock: 100, supplier: suppliers(:cementos), category: categories(:agregados))
      Stock.create!(material: material, warehouse: warehouses(:central), quantity: 100 + numero)
    end
    ReporteInventarioBandas.refrescar!
    pdf = ReporteInventarioPdf.new(ReporteInventarioBandas.new, usuario: users(:admin)).render
    @paginas = PDF::Reader.new(StringIO.new(pdf)).pages.map(&:text)
  end

  test "el encabezado de documento aparece solo en la primera pagina" do
    assert_operator @paginas.size, :>=, 2
    assert_includes @paginas.first, "Reporte de inventario de materiales"
    @paginas.drop(1).each { |texto| assert_not_includes texto, "Reporte de inventario de materiales" }
  end

  test "cada pagina repite su encabezado, las columnas y el numero de pagina" do
    @paginas.each_with_index do |texto, indice|
      assert_includes texto, "Constructify Tech"
      assert_includes texto, "Ubicación"
      assert_includes texto, "Página #{indice + 1} de #{@paginas.size}"
    end
  end

  test "cada grupo tiene encabezado, detalle y pie con subtotal" do
    texto = @paginas.join("\n")
    assert_includes texto, "Categoría: Agregados"
    assert_includes texto, "Categoría: Cementos"
    assert_includes texto, "TAB-00"
    assert_includes texto, "Pasillo 1 - Estante A"
    assert_includes texto, "Subtotal Cementos: 1 materiales en 1 registros"
    assert_includes @paginas.last, "Total general"
  end

  test "un grupo que pasa a otra pagina repite su encabezado" do
    assert_includes @paginas.drop(1).join("\n"), "Categoría: Agregados (continuación)"
  end
end
