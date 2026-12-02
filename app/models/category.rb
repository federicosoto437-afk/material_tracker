class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, -> { order(:name) }, class_name: "Category", foreign_key: :parent_id, dependent: :restrict_with_error, inverse_of: :parent
  has_many :materials, dependent: :restrict_with_error

  scope :raices, -> { where(parent_id: nil).order(:name) }

  validates :name, presence: true, uniqueness: true
  validate :sin_ciclos

  private

  def sin_ciclos
    visitadas = Set.new
    nodo = parent
    while nodo
      if (persisted? && nodo.id == id) || visitadas.include?(nodo.id)
        errors.add(:parent, "no puede ser la misma categoría ni una de sus subcategorías")
        break
      end
      visitadas << nodo.id
      nodo = nodo.parent
    end
  end
end
