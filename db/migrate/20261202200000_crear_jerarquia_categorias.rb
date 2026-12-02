class CrearJerarquiaCategorias < ActiveRecord::Migration[8.1]
  def up
    add_reference :categories, :parent, foreign_key: { to_table: :categories }, index: true

    execute <<~SQL
      ALTER TABLE categories
        ADD CONSTRAINT categories_parent_distinto CHECK (parent_id IS NULL OR parent_id <> id);

      INSERT INTO categories (name, created_at, updated_at)
      SELECT nombre, NOW(), NOW()
      FROM (VALUES ('Obra gris'), ('Estructura')) AS raices(nombre)
      WHERE EXISTS (SELECT 1 FROM categories)
      ON CONFLICT (name) DO NOTHING;

      UPDATE categories
      SET parent_id = (SELECT id FROM categories WHERE name = 'Obra gris')
      WHERE name IN ('Cementos', 'Agregados', 'Mampostería');

      UPDATE categories
      SET parent_id = (SELECT id FROM categories WHERE name = 'Estructura')
      WHERE name = 'Aceros';
    SQL
  end

  def down
    execute "ALTER TABLE categories DROP CONSTRAINT categories_parent_distinto"
    remove_reference :categories, :parent, foreign_key: { to_table: :categories }, index: true
  end
end
