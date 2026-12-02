class Stock < ApplicationRecord
  belongs_to :material
  belongs_to :warehouse
  belongs_to :location, optional: true

  validates :quantity, numericality: { greater_than_or_equal_to: 0 }
  validates :material_id, uniqueness: { scope: :warehouse_id }
  validate :ubicacion_del_mismo_almacen

  private

  def ubicacion_del_mismo_almacen
    return if location.nil? || location.warehouse_id == warehouse_id

    errors.add(:location, "debe pertenecer al mismo almacén")
  end
end
