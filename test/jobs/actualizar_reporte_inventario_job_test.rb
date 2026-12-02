require "test_helper"

class ActualizarReporteInventarioJobTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "registrar un movimiento encola la actualizacion del reporte" do
    Movement.create!(material: materials(:cemento), warehouse: warehouses(:central), user: users(:almacenista), movement_type: "entrada", quantity: 25)
    assert_equal 1, ActualizarReporteInventarioJob.jobs.size
  end

  test "el job refresca la vista y avisa a las pantallas abiertas" do
    ReporteInventarioBandas.refrescar!
    Movement.create!(material: materials(:cemento), warehouse: warehouses(:central), user: users(:almacenista), movement_type: "entrada", quantity: 25)
    assert_equal 50, ReporteInventarioBandas.new.filas.first["cantidad"].to_d

    assert_broadcasts(ReporteInventarioBandas::CANAL, 1) do
      ActualizarReporteInventarioJob.drain
    end
    assert_equal 75, ReporteInventarioBandas.new.filas.first["cantidad"].to_d
  end

  test "sidekiq cron programa el job cada minuto" do
    programa = YAML.load_file(Rails.root.join("config/sidekiq_cron.yml"))
    tarea = programa.fetch("actualizar_reporte_inventario")
    assert_equal "* * * * *", tarea["cron"]
    assert_equal ActualizarReporteInventarioJob, tarea["class"].constantize
  end
end
