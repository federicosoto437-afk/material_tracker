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
end
