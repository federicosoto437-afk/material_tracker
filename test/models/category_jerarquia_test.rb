require "test_helper"

class CategoryJerarquiaTest < ActiveSupport::TestCase
  test "una categoria principal tiene subcategorias" do
    assert_equal ["Agregados", "Cementos"], categories(:obra_gris).children.map(&:name)
    assert_equal categories(:obra_gris), categories(:cementos).parent
    assert_equal ["Estructura", "Obra gris"], Category.raices.map(&:name)
  end

  test "una categoria no puede ser su propia madre" do
    obra_gris = categories(:obra_gris)
    obra_gris.parent = obra_gris
    assert_not obra_gris.valid?
    assert_includes obra_gris.errors.attribute_names, :parent
  end

  test "no se permiten ciclos entre categorias" do
    obra_gris = categories(:obra_gris)
    obra_gris.parent = categories(:cementos)
    assert_not obra_gris.valid?
  end

  test "la base de datos rechaza una categoria que se apunta a si misma" do
    obra_gris = categories(:obra_gris)
    assert_raises(ActiveRecord::StatementInvalid) do
      obra_gris.update_column(:parent_id, obra_gris.id)
    end
  end

  test "no se borra una categoria principal con subcategorias" do
    assert_not categories(:estructura).destroy
    assert Category.exists?(categories(:estructura).id)
  end
end
