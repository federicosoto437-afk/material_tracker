require "test_helper"

class ReporteInventarioPorTipoTest < ActiveSupport::TestCase
  setup do
    @varilla = Material.create!(sku: "VAR-38", name: "Varilla corrugada 3/8", unit: "pieza", unit_cost: 142, min_stock: 200, supplier: suppliers(:cementos), category: categories(:aceros))
    Stock.create!(material: @varilla, warehouse: warehouses(:central), quantity: 300)
  end

  test "el detalle clasifica los materiales por tipo con su cantidad" do
    filas = ReporteInventarioPorTipo.new.detalle
    assert_equal [["Aceros", "VAR-38"], ["Cementos", "CEM-50"]], filas.map { |fila| [fila["tipo"], fila["sku"]] }
    cemento = filas.find { |fila| fila["sku"] == "CEM-50" }
    assert_equal 50, cemento["cantidad"].to_d
    assert_equal "Stock bajo", cemento["estado"]
  end

  test "un material sin existencias aparece con cantidad cero" do
    Material.create!(sku: "ARE-01", name: "Arena de rio", unit: "m3", unit_cost: 350, min_stock: 10, supplier: suppliers(:cementos), category: categories(:agregados))
    arena = ReporteInventarioPorTipo.new.detalle.find { |fila| fila["sku"] == "ARE-01" }
    assert_equal 0, arena["cantidad"].to_d
    assert_equal "Stock bajo", arena["estado"]
  end

  test "la cantidad suma las existencias de todos los almacenes" do
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    Stock.create!(material: materials(:cemento), warehouse: obra, quantity: 70)
    cemento = ReporteInventarioPorTipo.new.detalle.find { |fila| fila["sku"] == "CEM-50" }
    assert_equal 120, cemento["cantidad"].to_d
    assert_equal "OK", cemento["estado"]
  end

  test "el filtro por tipo devuelve solo los materiales de ese tipo" do
    filas = ReporteInventarioPorTipo.new(categoria_id: categories(:aceros).id).detalle
    assert_equal ["VAR-38"], filas.map { |fila| fila["sku"] }
  end

  test "el filtro no permite inyeccion sql" do
    assert_empty ReporteInventarioPorTipo.new(categoria_id: "0 OR 1=1").detalle
  end

  test "el resumen agrupa por tipo con valor y stock bajo" do
    reporte = ReporteInventarioPorTipo.new
    cementos = reporte.resumen.find { |fila| fila["tipo"] == "Cementos" }
    assert_equal 1, cementos["materiales"]
    assert_equal 1, cementos["con_stock_bajo"]
    assert_equal BigDecimal("9275"), cementos["valor_total"].to_d
    assert_equal BigDecimal("51875"), reporte.valor_total
  end

  test "el csv tiene encabezados y una fila por material" do
    contenido = ReporteInventarioPorTipo.new.to_csv
    assert contenido.start_with?("﻿")
    filas = CSV.parse(contenido.delete_prefix("﻿"))
    assert_equal ReporteInventarioPorTipo::ENCABEZADOS, filas.first
    assert_equal ["Cementos", "CEM-50", "Cemento gris 50 kg", "bulto", "50.00", "100.00", "185.50", "9275.00", "Stock bajo"], filas.last
    assert_equal 3, filas.size
  end
end
