class ReportesController < WebController
  def inventario
    @categorias = Category.order(:name)
    @reporte = ReporteInventarioPorTipo.new(categoria_id: params[:categoria])

    respond_to do |format|
      format.html
      format.csv do
        send_data @reporte.to_csv, filename: @reporte.nombre_archivo, type: "text/csv; charset=utf-8"
      end
    end
  end

  def bandas
    @categorias = Category.order(:name)
    @almacenes = Warehouse.order(:name)
    @reporte = ReporteInventarioBandas.new(categoria_id: params[:categoria], almacen_id: params[:almacen])

    respond_to do |format|
      format.html
      format.pdf do
        send_data ReporteInventarioPdf.new(@reporte, usuario: usuario_actual).render,
          filename: "reporte_inventario_#{Time.current.strftime('%Y%m%d_%H%M')}.pdf",
          type: "application/pdf",
          disposition: "inline"
      end
    end
  end

  def maestro_detalle
    @reporte = ReporteMaestroDetalle.new(categoria_id: params[:categoria], solo_stock_bajo: params[:stock_bajo], pagina: params[:pagina])
    @reporte.categoria
  end

  def actualizar
    ActualizarReporteInventarioJob.perform_async
    redirect_to reporte_bandas_path(filtros), notice: "Actualización enviada a Sidekiq"
  rescue RedisClient::Error
    redirect_to reporte_bandas_path(filtros), alert: "No hay conexión con Redis; el reporte muestra los últimos datos guardados"
  end

  private

  def filtros
    { categoria: params[:categoria], almacen: params[:almacen] }.compact_blank
  end
end
