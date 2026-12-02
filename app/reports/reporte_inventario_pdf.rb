class ReporteInventarioPdf
  include ActiveSupport::NumberHelper

  AZUL = "1F3A5F"
  GRIS = "6B7280"
  TEXTO = "111827"
  BLANCO = "FFFFFF"
  FONDO_GRUPO = "E8EEF6"
  FONDO_PIE_GRUPO = "F3F4F6"
  LINEA = "E5E7EB"
  ALTO_FILA = 14
  COLUMNAS = [
    ["SKU", 50, :left],
    ["Material", 135, :left],
    ["Almacén", 90, :left],
    ["Ubicación", 105, :left],
    ["Cantidad", 55, :right],
    ["Unidad", 45, :left],
    ["Valor", 60, :right]
  ].freeze

  def initialize(reporte, usuario:)
    @reporte = reporte
    @usuario = usuario
    @generado_en = Time.current
  end

  def render
    pdf = Prawn::Document.new(
      page_size: "LETTER",
      margin: [100, 36, 50, 36],
      info: { Title: "Reporte de inventario", Author: "Material Tracker", Creator: "Constructify Tech" }
    )
    encabezado_de_documento(pdf)
    if @reporte.grupos.empty?
      pdf.text "No hay materiales con los filtros seleccionados.", size: 10, color: GRIS
    else
      @reporte.grupos.each { |grupo| banda_de_grupo(pdf, grupo) }
    end
    pie_de_documento(pdf)
    encabezado_de_pagina(pdf)
    pie_de_pagina(pdf)
    numerar_paginas(pdf)
    pdf.render
  end

  private

  def encabezado_de_pagina(pdf)
    pdf.repeat(:all) do
      pdf.bounding_box([0, pdf.bounds.top + 70], width: pdf.bounds.width, height: 66) do
        pdf.text "Constructify Tech · Material Tracker", size: 10, style: :bold, color: AZUL
        pdf.text "Reporte de inventario por categoría, cantidad y ubicación", size: 8, color: GRIS
        pdf.move_down 6
        pdf.stroke_color AZUL
        pdf.stroke_horizontal_rule
        pdf.move_down 8
        fila(pdf, COLUMNAS.map(&:first), estilo: :bold, fondo: AZUL, color: BLANCO)
      end
    end
  end

  def pie_de_pagina(pdf)
    texto = "Generado el #{@generado_en.strftime('%d/%m/%Y %H:%M')} por #{@usuario.name}"
    pdf.repeat(:all) do
      pdf.bounding_box([0, -12], width: pdf.bounds.width, height: 24) do
        pdf.stroke_color LINEA
        pdf.stroke_horizontal_rule
        pdf.move_down 5
        pdf.text texto, size: 7, color: GRIS
      end
    end
  end

  def numerar_paginas(pdf)
    pdf.number_pages "Página <page> de <total>", at: [pdf.bounds.right - 150, -17], width: 150, align: :right, size: 7, color: GRIS
  end

  def encabezado_de_documento(pdf)
    actualizado = @reporte.actualizado_en&.strftime("%d/%m/%Y %H:%M:%S") || "sin datos"
    pdf.text "Reporte de inventario de materiales", size: 18, style: :bold, color: AZUL
    pdf.move_down 4
    pdf.text "Datos actualizados al #{actualizado}", size: 9, color: GRIS
    pdf.text "Filtros: #{@reporte.descripcion_filtros}", size: 9, color: GRIS
    pdf.text "#{@reporte.filas.size} registros en #{@reporte.grupos.size} categorías · Valor total #{number_to_currency(@reporte.valor_total)}", size: 9, color: GRIS
    pdf.move_down 14
  end

  def banda_de_grupo(pdf, grupo)
    pdf.start_new_page if pdf.cursor < ALTO_FILA * 4
    encabezado_de_grupo(pdf, grupo)
    grupo.filas.each_with_index do |datos, indice|
      necesario = indice == grupo.filas.size - 1 ? (ALTO_FILA * 2) + 14 : ALTO_FILA + 2
      if pdf.cursor < necesario
        pdf.start_new_page
        encabezado_de_grupo(pdf, grupo, continuacion: true)
      end
      fila(pdf, valores_de_detalle(datos))
    end
    if pdf.cursor < ALTO_FILA + 12
      pdf.start_new_page
      encabezado_de_grupo(pdf, grupo, continuacion: true)
    end
    pie_de_grupo(pdf, grupo)
  end

  def encabezado_de_grupo(pdf, grupo, continuacion: false)
    titulo = "Categoría: #{grupo.categoria}"
    titulo += " (continuación)" if continuacion
    banda(pdf, titulo, fondo: FONDO_GRUPO, color: AZUL)
  end

  def pie_de_grupo(pdf, grupo)
    texto = "Subtotal #{grupo.categoria}: #{grupo.materiales} materiales en #{grupo.filas.size} registros · #{number_to_currency(grupo.valor)}"
    banda(pdf, texto, fondo: FONDO_PIE_GRUPO, color: TEXTO, alineacion: :right)
    pdf.move_down 10
  end

  def pie_de_documento(pdf)
    pdf.start_new_page if pdf.cursor < 60 + (@reporte.grupos.size * 12)
    pdf.move_down 4
    pdf.stroke_color AZUL
    pdf.stroke_horizontal_rule
    pdf.move_down 8
    pdf.text "Resumen del reporte", size: 11, style: :bold, color: AZUL
    pdf.move_down 4
    @reporte.grupos.each do |grupo|
      pdf.text "#{grupo.categoria}: #{grupo.filas.size} registros · #{number_to_currency(grupo.valor)}", size: 9, color: TEXTO
    end
    pdf.move_down 6
    pdf.text "Total general: #{number_to_currency(@reporte.valor_total)}", size: 11, style: :bold, color: TEXTO
    pdf.text "Fin del reporte", size: 8, color: GRIS
  end

  def banda(pdf, texto, fondo:, color:, alineacion: :left)
    y = pdf.cursor
    pdf.fill_color fondo
    pdf.fill_rectangle [0, y], pdf.bounds.width, ALTO_FILA + 2
    pdf.fill_color color
    pdf.text_box texto, at: [4, y - 4], width: pdf.bounds.width - 8, height: ALTO_FILA, size: 9, style: :bold, align: alineacion
    pdf.fill_color TEXTO
    pdf.move_down ALTO_FILA + 2
  end

  def fila(pdf, valores, estilo: :normal, fondo: nil, color: TEXTO)
    y = pdf.cursor
    if fondo
      pdf.fill_color fondo
      pdf.fill_rectangle [0, y], pdf.bounds.width, ALTO_FILA
    end
    pdf.fill_color color
    x = 0
    COLUMNAS.each_with_index do |(_, ancho, alineacion), indice|
      pdf.text_box valores[indice].to_s, at: [x + 3, y - 3], width: ancho - 6, height: ALTO_FILA - 2,
        size: 8, style: estilo, align: alineacion, overflow: :shrink_to_fit, min_font_size: 6
      x += ancho
    end
    pdf.fill_color TEXTO
    pdf.stroke_color LINEA
    pdf.stroke_horizontal_line 0, pdf.bounds.width, at: y - ALTO_FILA
    pdf.move_down ALTO_FILA
  end

  def valores_de_detalle(datos)
    [
      datos["sku"],
      datos["material"],
      datos["almacen"],
      datos["ubicacion"],
      number_to_delimited(format("%.2f", datos["cantidad"].to_d)),
      datos["unidad"],
      number_to_currency(datos["valor"])
    ]
  end
end
