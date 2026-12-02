require "test_helper"

class ReporteMaestroDetalleTest < ActiveSupport::TestCase
  setup do
    @varilla = Material.create!(sku: "VAR-38", name: "Varilla corrugada 3/8", unit: "pieza", unit_cost: 142, min_stock: 200, supplier: suppliers(:cementos), category: categories(:aceros))
    Stock.create!(material: @varilla, warehouse: warehouses(:central), quantity: 300)
  end

  test "el maestro resume cada categoria principal con sus subcategorias" do
    maestro = ReporteMaestroDetalle.new.maestro
    assert_equal ["Estructura", "Obra gris"], maestro.map { |fila| fila["categoria"] }
    obra_gris = maestro.find { |fila| fila["categoria"] == "Obra gris" }
    assert_equal 2, obra_gris["subcategorias"]
    assert_equal 1, obra_gris["materiales"]
    assert_equal 1, obra_gris["proveedores"]
    assert_equal 1, obra_gris["con_stock_bajo"]
    assert_equal BigDecimal("9275"), obra_gris["valor"].to_d
  end

  test "el maestro suma subcategorias de cualquier nivel" do
    gris = Category.create!(name: "Cemento gris", parent: categories(:cementos))
    Material.create!(sku: "CEM-25", name: "Cemento gris 25 kg", unit: "bulto", unit_cost: 98, min_stock: 0, supplier: suppliers(:cementos), category: gris)
    obra_gris = ReporteMaestroDetalle.new.maestro.find { |fila| fila["categoria"] == "Obra gris" }
    assert_equal 3, obra_gris["subcategorias"]
    assert_equal 2, obra_gris["materiales"]
  end

  test "el detalle trae proveedor y existencias por ubicacion" do
    reporte = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id)
    fila = reporte.detalle.first
    assert_equal ["Cementos", "CEM-50", "Cementos del Norte"], fila.values_at("subcategoria", "sku", "proveedor")
    assert_equal 50, fila["cantidad"].to_d
    assert fila["stock_bajo"]
    assert_equal [{ "almacen" => "Almacen Central", "ubicacion" => "Pasillo 1 - Estante A", "cantidad" => 50.0 }], fila["existencias"]
    assert_equal ["Agregados", "Cementos"], reporte.subcategorias
  end

  test "un material sin existencias aparece con su lista vacia" do
    Material.create!(sku: "ARE-01", name: "Arena de rio", unit: "m3", unit_cost: 350, min_stock: 10, supplier: suppliers(:cementos), category: categories(:agregados))
    arena = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id).detalle.find { |fila| fila["sku"] == "ARE-01" }
    assert_equal [], arena["existencias"]
    assert_equal 0, arena["cantidad"].to_d
  end

  test "sin categoria elegida muestra la primera con materiales" do
    assert_equal categories(:estructura), ReporteMaestroDetalle.new.categoria
    assert_equal ["VAR-38"], ReporteMaestroDetalle.new.detalle.map { |fila| fila["sku"] }
  end

  test "filtra solo los materiales con stock bajo" do
    Material.create!(sku: "CEM-25", name: "Cemento gris 25 kg", unit: "bulto", unit_cost: 98, min_stock: 0, supplier: suppliers(:cementos), category: categories(:cementos))
    todos = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id)
    bajos = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id, solo_stock_bajo: "1")
    assert_equal ["CEM-25", "CEM-50"], todos.detalle.map { |fila| fila["sku"] }
    assert_equal ["CEM-50"], bajos.detalle.map { |fila| fila["sku"] }
    assert_equal 1, bajos.total_materiales
  end

  test "pagina el detalle de 25 en 25" do
    filas = Array.new(30) do |numero|
      { sku: format("BLK-%02d", numero), name: "Block #{numero}", unit: "pieza", unit_cost: 18.5, min_stock: 0, supplier_id: suppliers(:cementos).id, category_id: categories(:agregados).id }
    end
    Material.insert_all!(filas)
    primera = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id)
    segunda = ReporteMaestroDetalle.new(categoria_id: categories(:obra_gris).id, pagina: 2)
    assert_equal 31, primera.total_materiales
    assert_equal 2, primera.total_paginas
    assert_equal 25, primera.detalle.size
    assert_equal 6, segunda.detalle.size
    assert_nil segunda.pagina_siguiente
    assert_equal 1, segunda.pagina_anterior
  end
end
