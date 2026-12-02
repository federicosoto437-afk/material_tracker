class Movement < ApplicationRecord
  TYPES = %w[entrada salida ajuste].freeze

  belongs_to :material
  belongs_to :warehouse
  belongs_to :user

  validates :movement_type, inclusion: { in: TYPES }
  validates :quantity, numericality: { other_than: 0 }
  validates :quantity, numericality: { greater_than: 0 }, unless: -> { movement_type == "ajuste" }

  after_commit :programar_actualizacion_del_reporte

  private

  def programar_actualizacion_del_reporte
    ActualizarReporteInventarioJob.perform_async
  rescue RedisClient::Error => error
    Rails.logger.warn("No se pudo programar la actualizacion del reporte: #{error.message}")
  end
end
