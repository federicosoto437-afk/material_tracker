class Location < ApplicationRecord
  belongs_to :warehouse
  has_many :stocks, dependent: :nullify

  validates :code, presence: true, uniqueness: { scope: :warehouse_id }
end
