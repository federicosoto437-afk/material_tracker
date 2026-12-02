class ActualizarReporteInventarioJob
  include Sidekiq::Job

  sidekiq_options retry: 3

  def perform
    ReporteInventarioBandas.refrescar!
    Turbo::StreamsChannel.broadcast_refresh_to(ReporteInventarioBandas::CANAL)
  end
end
