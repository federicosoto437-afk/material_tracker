require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "el nombre es obligatorio y unico" do
    assert_not Category.new(name: "").valid?
    assert_not Category.new(name: "Cementos").valid?
  end

  test "no se puede borrar un tipo con materiales" do
    assert_not categories(:cementos).destroy
    assert Category.exists?(categories(:cementos).id)
  end

  test "un material necesita un tipo" do
    material = Material.new(sku: "X-1", name: "Prueba", unit: "pieza", unit_cost: 1, min_stock: 0, supplier: suppliers(:cementos))
    assert_not material.valid?
    assert_includes material.errors.attribute_names, :category
  end
end
