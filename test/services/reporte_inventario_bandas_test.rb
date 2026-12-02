require "test_helper"

class ReporteInventarioBandasTest < ActiveSupport::TestCase
  setup do
    ReporteInventarioBandas.refrescar!
  end

  test "agrupa por categoria con detalle de almacen y ubicacion" do
    reporte = ReporteInventarioBandas.new
    assert_equal ["Cementos"], reporte.grupos.map(&:categoria)
    fila = reporte.filas.first
    assert_equal ["CEM-50", "Almacen Central", "Pasillo 1 - Estante A"], fila.values_at("sku", "almacen", "ubicacion")
    assert_equal 50, fila["cantidad"].to_d
    assert_equal BigDecimal("9275"), fila["valor"].to_d
  end

  test "un material sin existencias aparece en su grupo con cantidad cero" do
    Material.create!(sku: "ARE-01", name: "Arena de rio", unit: "m3", unit_cost: 350, min_stock: 10, supplier: suppliers(:cementos), category: categories(:agregados))
    ReporteInventarioBandas.refrescar!
    arena = ReporteInventarioBandas.new.filas.find { |fila| fila["sku"] == "ARE-01" }
    assert_equal "Agregados", arena["categoria"]
    assert_equal "Sin existencias", arena["almacen"]
    assert_equal 0, arena["cantidad"].to_d
  end

  test "los datos cambian solo despues de refrescar la vista" do
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    Stock.create!(material: materials(:cemento), warehouse: obra, quantity: 70)
    assert_equal 1, ReporteInventarioBandas.new.filas.size
    ReporteInventarioBandas.refrescar!
    filas = ReporteInventarioBandas.new.filas
    assert_equal 2, filas.size
    assert_equal "Sin ubicación asignada", filas.find { |fila| fila["almacen"] == "Obra Torre Norte" }["ubicacion"]
  end

  test "filtra por categoria y por almacen" do
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    varilla = Material.create!(sku: "VAR-38", name: "Varilla corrugada 3/8", unit: "pieza", unit_cost: 142, min_stock: 200, supplier: suppliers(:cementos), category: categories(:aceros))
    Stock.create!(material: varilla, warehouse: obra, quantity: 300)
    ReporteInventarioBandas.refrescar!
    assert_equal ["VAR-38"], ReporteInventarioBandas.new(categoria_id: categories(:aceros).id).filas.map { |fila| fila["sku"] }
    assert_equal ["CEM-50"], ReporteInventarioBandas.new(almacen_id: warehouses(:central).id).filas.map { |fila| fila["sku"] }
  end

  test "calcula subtotales por grupo y total general" do
    varilla = Material.create!(sku: "VAR-38", name: "Varilla corrugada 3/8", unit: "pieza", unit_cost: 142, min_stock: 200, supplier: suppliers(:cementos), category: categories(:aceros))
    Stock.create!(material: varilla, warehouse: warehouses(:central), quantity: 300)
    ReporteInventarioBandas.refrescar!
    reporte = ReporteInventarioBandas.new
    aceros = reporte.grupos.find { |grupo| grupo.categoria == "Aceros" }
    assert_equal BigDecimal("42600"), aceros.valor
    assert_equal 1, aceros.materiales
    assert_equal BigDecimal("51875"), reporte.valor_total
  end

  test "si la vista no tiene datos se llena sola" do
    ActiveRecord::Base.connection.execute("REFRESH MATERIALIZED VIEW reporte_inventario_bandas WITH NO DATA")
    assert_not ReporteInventarioBandas.poblada?
    assert_equal ["CEM-50"], ReporteInventarioBandas.new.filas.map { |fila| fila["sku"] }
    assert ReporteInventarioBandas.poblada?
    assert_not_nil ReporteInventarioBandas.new.actualizado_en
  end
end
