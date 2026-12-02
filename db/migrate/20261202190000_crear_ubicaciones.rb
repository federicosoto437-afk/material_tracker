class CrearUbicaciones < ActiveRecord::Migration[8.1]
  def up
    create_table :locations do |t|
      t.references :warehouse, null: false, foreign_key: true
      t.string :code, null: false
      t.string :description
      t.timestamps
    end
    add_index :locations, [:warehouse_id, :code], unique: true
    add_reference :stocks, :location, index: true

    execute <<~SQL
      ALTER TABLE locations
        ADD CONSTRAINT locations_id_warehouse_id_key UNIQUE (id, warehouse_id);

      ALTER TABLE stocks
        ADD CONSTRAINT fk_stocks_ubicacion_del_almacen
        FOREIGN KEY (location_id, warehouse_id) REFERENCES locations (id, warehouse_id);
    SQL
  end

  def down
    execute "ALTER TABLE stocks DROP CONSTRAINT fk_stocks_ubicacion_del_almacen"
    remove_reference :stocks, :location, index: true
    drop_table :locations
  end
end
