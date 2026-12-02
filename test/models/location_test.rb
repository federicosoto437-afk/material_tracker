require "test_helper"

class LocationTest < ActiveSupport::TestCase
  test "el codigo es obligatorio y unico dentro del almacen" do
    assert_not Location.new(warehouse: warehouses(:central), code: "").valid?
    assert_not Location.new(warehouse: warehouses(:central), code: "Pasillo 1 - Estante A").valid?
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    assert Location.new(warehouse: obra, code: "Pasillo 1 - Estante A").valid?
  end

  test "un stock no acepta una ubicacion de otro almacen" do
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    patio = Location.create!(warehouse: obra, code: "Patio exterior")
    stock = stocks(:cemento_central)
    stock.location = patio
    assert_not stock.valid?
    assert_includes stock.errors.attribute_names, :location
  end

  test "la base de datos rechaza la ubicacion de otro almacen" do
    obra = Warehouse.create!(name: "Obra Torre Norte", location: "Round Rock, TX")
    patio = Location.create!(warehouse: obra, code: "Patio exterior")
    assert_raises(ActiveRecord::InvalidForeignKey) do
      stocks(:cemento_central).update_column(:location_id, patio.id)
    end
  end
end
