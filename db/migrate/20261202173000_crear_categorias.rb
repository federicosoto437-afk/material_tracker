class CrearCategorias < ActiveRecord::Migration[8.1]
  def up
    create_table :categories do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :categories, :name, unique: true
    add_reference :materials, :category, foreign_key: true

    execute <<~SQL
      INSERT INTO categories (name, created_at, updated_at)
      VALUES ('Cementos', NOW(), NOW()),
             ('Aceros', NOW(), NOW()),
             ('Agregados', NOW(), NOW()),
             ('Mampostería', NOW(), NOW()),
             ('Sin clasificar', NOW(), NOW());

      UPDATE materials m
      SET category_id = c.id
      FROM categories c
      WHERE c.name = CASE split_part(m.sku, '-', 1)
                       WHEN 'CEM' THEN 'Cementos'
                       WHEN 'VAR' THEN 'Aceros'
                       WHEN 'ARE' THEN 'Agregados'
                       WHEN 'GRA' THEN 'Agregados'
                       WHEN 'BLK' THEN 'Mampostería'
                       ELSE 'Sin clasificar'
                     END;
    SQL

    change_column_null :materials, :category_id, false
  end

  def down
    remove_reference :materials, :category, foreign_key: true
    drop_table :categories
  end
end
