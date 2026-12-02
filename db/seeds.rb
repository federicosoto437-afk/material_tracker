admin = User.find_or_create_by!(email: "admin@constructify.com") do |user|
  user.name = "Laura Mendez"
  user.password = "Admin123!"
  user.role = "admin"
end

almacenista = User.find_or_create_by!(email: "almacen@constructify.com") do |user|
  user.name = "Carlos Ruiz"
  user.password = "Almacen123!"
  user.role = "almacenista"
end

cemex = Supplier.find_or_create_by!(name: "Cementos del Norte") do |supplier|
  supplier.contact_name = "Ana Torres"
  supplier.phone = "555-123-4567"
  supplier.email = "ventas@cementosnorte.com"
end

aceros = Supplier.find_or_create_by!(name: "Aceros Industriales") do |supplier|
  supplier.contact_name = "Jorge Lopez"
  supplier.phone = "555-987-6543"
  supplier.email = "contacto@acerosind.com"
end

central = Warehouse.find_or_create_by!(name: "Almacen Central") do |warehouse|
  warehouse.location = "Austin, TX"
end

obra = Warehouse.find_or_create_by!(name: "Obra Torre Norte") do |warehouse|
  warehouse.location = "Round Rock, TX"
end

cementos = Category.find_or_create_by!(name: "Cementos")
aceros_tipo = Category.find_or_create_by!(name: "Aceros")
agregados = Category.find_or_create_by!(name: "Agregados")
mamposteria = Category.find_or_create_by!(name: "Mampostería")
obra_gris = Category.find_or_create_by!(name: "Obra gris")
estructura = Category.find_or_create_by!(name: "Estructura")
[cementos, agregados, mamposteria].each { |categoria| categoria.update!(parent: obra_gris) if categoria.parent_id.nil? }
aceros_tipo.update!(parent: estructura) if aceros_tipo.parent_id.nil?

cemento = Material.find_or_create_by!(sku: "CEM-50") do |material|
  material.name = "Cemento gris 50 kg"
  material.unit = "bulto"
  material.unit_cost = 185.50
  material.min_stock = 100
  material.supplier = cemex
  material.category = cementos
end

varilla = Material.find_or_create_by!(sku: "VAR-38") do |material|
  material.name = "Varilla corrugada 3/8"
  material.unit = "pieza"
  material.unit_cost = 142.00
  material.min_stock = 200
  material.supplier = aceros
  material.category = aceros_tipo
end

unless Movement.exists?
  Movement.create!(material: cemento, warehouse: central, user: almacenista, movement_type: "entrada", quantity: 500)
  Movement.create!(material: varilla, warehouse: central, user: almacenista, movement_type: "entrada", quantity: 300)
  Movement.create!(material: cemento, warehouse: central, user: almacenista, movement_type: "salida", quantity: 120)
  Movement.create!(material: cemento, warehouse: obra, user: almacenista, movement_type: "entrada", quantity: 120)
  Movement.create!(material: varilla, warehouse: central, user: admin, movement_type: "salida", quantity: 150)
end

valle = Supplier.find_or_create_by!(name: "Agregados del Valle") do |supplier|
  supplier.contact_name = "Rosa Medina"
  supplier.phone = "555-222-3344"
  supplier.email = "pedidos@agregadosvalle.com"
end

tabiquera = Supplier.find_or_create_by!(name: "Block y Tabique SA") do |supplier|
  supplier.contact_name = "Hugo Salas"
  supplier.phone = "555-444-5566"
  supplier.email = "ventas@blockytabique.com"
end

sur = Warehouse.find_or_create_by!(name: "Obra Residencial Sur") do |warehouse|
  warehouse.location = "San Marcos, TX"
end

{
  central => ["Pasillo 1 - Estante A", "Pasillo 1 - Estante B", "Pasillo 2 - Estante C", "Patio de agregados", "Patio de block"],
  obra => ["Bodega de obra", "Patio exterior"],
  sur => ["Bodega principal", "Patio de materiales"]
}.each do |almacen, codigos|
  codigos.each { |codigo| Location.find_or_create_by!(warehouse: almacen, code: codigo) }
end

catalogo = [
  ["CEM-50", "Cemento gris 50 kg", "bulto", 185.50, 100, cementos, cemex, [[central, 380, "Pasillo 1 - Estante A"], [obra, 120, "Bodega de obra"]]],
  ["CEM-25", "Cemento gris 25 kg", "bulto", 98.00, 80, cementos, cemex, [[central, 150, "Pasillo 1 - Estante A"], [sur, 60, "Bodega principal"]]],
  ["MOR-50", "Mortero 50 kg", "bulto", 160.00, 60, cementos, cemex, [[central, 90, "Pasillo 1 - Estante B"], [obra, 40, "Bodega de obra"]]],
  ["CAL-25", "Cal hidratada 25 kg", "bulto", 75.00, 50, cementos, cemex, [[central, 70, "Pasillo 1 - Estante B"], [sur, 30, "Bodega principal"]]],
  ["VAR-38", "Varilla corrugada 3/8", "pieza", 142.00, 200, aceros_tipo, aceros, [[central, 150, "Pasillo 2 - Estante C"]]],
  ["VAR-12", "Varilla corrugada 1/2", "pieza", 245.00, 150, aceros_tipo, aceros, [[central, 220, "Pasillo 2 - Estante C"], [obra, 80, "Patio exterior"], [sur, 60, "Patio de materiales"]]],
  ["ALA-16", "Alambre recocido cal. 16", "kg", 38.00, 100, aceros_tipo, aceros, [[central, 250, "Pasillo 2 - Estante C"], [sur, 40, "Bodega principal"]]],
  ["MAL-66", "Malla electrosoldada 6x6", "pieza", 420.00, 30, aceros_tipo, aceros, [[central, 45, "Pasillo 2 - Estante C"], [obra, 20, "Patio exterior"]]],
  ["ARE-01", "Arena de rio", "m3", 350.00, 10, agregados, valle, [[obra, 35, "Patio exterior"], [central, 60, "Patio de agregados"]]],
  ["GRA-34", "Grava 3/4", "m3", 420.00, 15, agregados, valle, [[central, 40, "Patio de agregados"], [obra, 18, "Patio exterior"], [sur, 12, "Patio de materiales"]]],
  ["TEP-01", "Tepetate", "m3", 210.00, 20, agregados, valle, [[sur, 30, "Patio de materiales"]]],
  ["BLK-15", "Block de concreto 15 cm", "pieza", 18.50, 300, mamposteria, tabiquera, [[central, 1000, "Patio de block"], [sur, 400, "Patio de materiales"]]],
  ["BLK-12", "Block de concreto 12 cm", "pieza", 15.20, 300, mamposteria, tabiquera, [[central, 800, "Patio de block"], [obra, 250, "Patio exterior"]]],
  ["TAB-07", "Tabique rojo recocido", "pieza", 6.80, 1000, mamposteria, tabiquera, [[central, 2500, "Patio de block"], [sur, 900, "Patio de materiales"]]]
]

catalogo.each do |sku, nombre, unidad, costo, minimo, categoria, proveedor, existencias|
  material = Material.find_or_create_by!(sku: sku) do |nuevo|
    nuevo.name = nombre
    nuevo.unit = unidad
    nuevo.unit_cost = costo
    nuevo.min_stock = minimo
    nuevo.category = categoria
    nuevo.supplier = proveedor
  end

  existencias.each do |almacen, cantidad, codigo|
    unless material.movements.where(warehouse: almacen).exists?
      Movement.create!(material: material, warehouse: almacen, user: almacenista, movement_type: "entrada", quantity: cantidad, notes: "Inventario inicial")
    end
    ubicacion = Location.find_by!(warehouse: almacen, code: codigo)
    Stock.where(material: material, warehouse: almacen, location_id: nil).update_all(location_id: ubicacion.id)
  end
end

ReporteInventarioBandas.refrescar!
