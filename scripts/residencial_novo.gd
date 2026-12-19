extends Node3D

# Primeira etapa: bairro residencial em escala real (1 unidade = 1 metro).
# Geometria simples para manter bom desempenho em celulares Android modestos.

const BLOCK_SIZE := 92.0
const ROAD_WIDTH := 18.0
const SIDEWALK_WIDTH := 3.0
const CITY_LIMIT := 700.0

var asphalt: StandardMaterial3D
var concrete: StandardMaterial3D
var grass: StandardMaterial3D
var wall_mat: StandardMaterial3D
var stripe_mat: StandardMaterial3D
var window_mat: StandardMaterial3D
var garage_mat: StandardMaterial3D
var gate_mat: StandardMaterial3D
var garden_mat: StandardMaterial3D
var roof_mats: Array[StandardMaterial3D] = []
var house_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	_make_materials()
	_apply_downloaded_pbr_materials()
	_build_weather_system()
	_build_ground()
	_build_roads()
	_build_blocks()
	_build_park()
	_build_lights()
	_build_city_centers()
	_build_favelas()
	_build_connecting_avenue()
	_build_post_apocalyptic_world()
	_build_outer_world_expansion()
	_spawn_flying_character()
	_spawn_weather_test_vehicles()

# Veículos físicos leves para testar a força de furacões e tornados.
# São objetos de teste da cena, não veículos dirigíveis do sistema RP.
func _spawn_weather_test_vehicles() -> void:
	var paint_colors: Array[Color] = [
		Color(0.72, 0.12, 0.09),
		Color(0.12, 0.24, 0.68),
		Color(0.78, 0.72, 0.56)
	]
	var spawn_positions: Array[Vector3] = [
		Vector3(-17.0, 0.0, 0.0),
		Vector3(17.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 19.0)
	]
	for i in range(spawn_positions.size()):
		var vehicle := RigidBody3D.new()
		vehicle.name = "VeiculoTesteTornado_%02d" % (i + 1)
		vehicle.position = spawn_positions[i]
		vehicle.mass = 1150.0
		vehicle.gravity_scale = 1.0
		vehicle.linear_damp = 0.12
		vehicle.angular_damp = 0.22
		vehicle.continuous_cd = true
		vehicle.add_to_group("weather_vehicles")
		add_child(vehicle)

		var collision := CollisionShape3D.new()
		var body_shape := BoxShape3D.new()
		body_shape.size = Vector3(2.0, 1.0, 4.4)
		collision.shape = body_shape
		collision.position = Vector3(0.0, 0.5, 0.0)
		vehicle.add_child(collision)

		var paint := _mat(paint_colors[i], 0.72)
		var glass := _mat(Color(0.08, 0.16, 0.20), 0.28)
		var tire := _mat(Color(0.025, 0.028, 0.03), 0.96)
		_box(vehicle, Vector3(2.0, 0.72, 4.4), Vector3(0.0, 0.72, 0.0), paint)
		_box(vehicle, Vector3(1.72, 0.72, 2.05), Vector3(0.0, 1.38, -0.18), paint)
		_box(vehicle, Vector3(1.56, 0.54, 1.78), Vector3(0.0, 1.42, -0.18), glass)
		_box(vehicle, Vector3(1.82, 0.12, 0.16), Vector3(0.0, 0.42, -2.12), _mat(Color(0.92, 0.88, 0.70)))
		_box(vehicle, Vector3(1.82, 0.12, 0.16), Vector3(0.0, 0.42, 2.12), _mat(Color(0.65, 0.08, 0.06)))
		for x in [-1.02, 1.02]:
			for z in [-1.48, 1.48]:
				var wheel := MeshInstance3D.new()
				var wheel_mesh := CylinderMesh.new()
				wheel_mesh.top_radius = 0.38
				wheel_mesh.bottom_radius = 0.38
				wheel_mesh.height = 0.22
				wheel.mesh = wheel_mesh
				wheel.position = Vector3(x, 0.38, z)
				wheel.rotation.z = PI * 0.5
				wheel.material_override = tire
				vehicle.add_child(wheel)
		var label := Label3D.new()
		label.text = "VEÍCULO DE TESTE %d" % (i + 1)
		label.position = Vector3(0.0, 2.35, 0.0)
		label.font_size = 28
		label.pixel_size = 0.012
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		vehicle.add_child(label)


func _build_weather_system() -> void:
	var weather := Node3D.new()
	weather.name = "WeatherController"
	weather.set_script(load("res://scripts/weather_controller.gd"))
	add_child(weather)


func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _make_materials() -> void:
	asphalt = _mat(Color(0.105, 0.115, 0.12))
	concrete = _mat(Color(0.56, 0.56, 0.53))
	grass = _mat(Color(0.19, 0.34, 0.16))
	wall_mat = _mat(Color(0.72, 0.68, 0.58))
	stripe_mat = _mat(Color(0.88, 0.82, 0.58))
	window_mat = _mat(Color(0.22, 0.42, 0.52), 0.25)
	garage_mat = _mat(Color(0.62, 0.62, 0.59))
	gate_mat = _mat(Color(0.22, 0.25, 0.25))
	garden_mat = _mat(Color(0.12, 0.28, 0.12))
	house_mats = [
		_mat(Color(0.78, 0.70, 0.58)), _mat(Color(0.68, 0.72, 0.70)),
		_mat(Color(0.75, 0.62, 0.52)), _mat(Color(0.82, 0.79, 0.68))
	]
	roof_mats = [
		_mat(Color(0.28, 0.18, 0.15)), _mat(Color(0.34, 0.34, 0.32)),
		_mat(Color(0.42, 0.25, 0.18))
	]


# Texturas PBR CC0 de ambientCG, baixadas no pipeline de build.
# Se a conexão estiver indisponível, os materiais leves originais continuam como fallback.
func _apply_downloaded_pbr_materials() -> void:
	_apply_pbr(asphalt, "res://assets/materials/asphalt", Vector3(90, 90, 90))
	_apply_pbr(concrete, "res://assets/materials/concrete", Vector3(14, 14, 14))
	_apply_pbr(grass, "res://assets/materials/grass", Vector3(120, 120, 120))
	# Grama fosca: elimina reflexo plastico mesmo sob sol forte ou chuva.
	grass.roughness = 1.0
	grass.metallic = 0.0
	grass.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	grass.roughness_texture = null
	grass.normal_enabled = false
	_apply_pbr(wall_mat, "res://assets/materials/concrete", Vector3(5, 5, 5))
	_apply_pbr(garage_mat, "res://assets/materials/concrete", Vector3(4, 4, 4))
	for i in range(house_mats.size()):
		var texture_base := "res://assets/materials/bricks" if i == 2 else "res://assets/materials/concrete"
		_apply_pbr(house_mats[i], texture_base, Vector3(3, 3, 3))

func set_weather_wetness(amount: float) -> void:
	if asphalt == null:
		return
	var wetness: float = clampf(amount, 0.0, 1.0)
	# Asfalto fosco mesmo molhado: evita reflexo plástico/brilho de tela.
	asphalt.roughness = lerpf(0.98, 0.86, wetness)
	asphalt.metallic = 0.0


func _apply_pbr(material: StandardMaterial3D, base_path: String, tiling: Vector3) -> void:
	var color_path := base_path + "_color.jpg"
	if not ResourceLoader.exists(color_path):
		return
	var color_texture := load(color_path) as Texture2D
	if color_texture == null:
		return
	material.albedo_texture = color_texture
	material.uv1_scale = tiling
	var normal_path := base_path + "_normal.jpg"
	if ResourceLoader.exists(normal_path):
		var normal_texture := load(normal_path) as Texture2D
		if normal_texture != null:
			material.normal_enabled = true
			material.normal_texture = normal_texture
			material.normal_scale = 0.45
	var roughness_path := base_path + "_roughness.jpg"
	if ResourceLoader.exists(roughness_path):
		var roughness_texture := load(roughness_path) as Texture2D
		if roughness_texture != null:
			material.roughness_texture = roughness_texture


func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _build_ground() -> void:
	# Primeira expansão territorial: 2,6 km x 2,6 km, mantendo o piso em uma única malha.
	_box(self, Vector3(2600, 2, 2600), Vector3(0, -1.2, 0), grass)
	# Uma única colisão grande evita centenas de corpos físicos no terreno.
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundCollision"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(2600.0, 2.0, 2600.0)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0.0, -1.0, 0.0)
	ground_body.add_child(ground_shape)
	add_child(ground_body)

func _build_roads() -> void:
	for i in range(-2, 3):
		var p := float(i) * BLOCK_SIZE
		_box(self, Vector3(ROAD_WIDTH, 0.12, 1900), Vector3(p, 0.05, 0), asphalt)
		_box(self, Vector3(1900, 0.12, ROAD_WIDTH), Vector3(0, 0.05, p), asphalt)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(SIDEWALK_WIDTH, 0.22, 1900), Vector3(p + side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5), 0.12, 0), concrete)
			_box(self, Vector3(1900, 0.22, SIDEWALK_WIDTH), Vector3(0, 0.12, p + side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5)), concrete)
		# Faixas centrais tracejadas nas avenidas principais.
		if i == 0:
			for z in range(-280, 281, 24):
				_box(self, Vector3(0.35, 0.035, 10), Vector3(0, 0.14, float(z)), stripe_mat)
				_box(self, Vector3(10, 0.035, 0.35), Vector3(float(z), 0.14, 0), stripe_mat)

func _build_blocks() -> void:
	for bx in range(-2, 2):
		for bz in range(-2, 2):
			var center := Vector3((float(bx) + 0.5) * BLOCK_SIZE, 0, (float(bz) + 0.5) * BLOCK_SIZE)
			if bx == -1 and bz == -1:
				continue
			_build_block(center, bx, bz)

func _build_block(center: Vector3, bx: int, bz: int) -> void:
	var lot_positions: Array[Vector3] = [
		Vector3(-25, 0, -23), Vector3(0, 0, -23), Vector3(25, 0, -23),
		Vector3(-25, 0, 23), Vector3(0, 0, 23), Vector3(25, 0, 23)
	]
	for i in range(lot_positions.size()):
		var lot: Vector3 = center + lot_positions[i]
		_build_house(lot, (bx * 7 + bz * 11 + i) % house_mats.size())

func _build_house(pos: Vector3, style: int) -> void:
	var root := Node3D.new()
	root.position = pos
	root.add_to_group("weather_destructible")
	add_child(root)
	var body_mat: Material = house_mats[posmod(style, house_mats.size())]
	var roof_mat: Material = roof_mats[posmod(style, roof_mats.size())]
	# Casas de bairro em escala maior, com fachadas completas e quintais proporcionais.
	var width := 19.0 if posmod(style, 2) == 0 else 21.0
	var depth := 16.0
	var height := 7.2 if posmod(style, 2) == 0 else 8.0
	_box(root, Vector3(25, 0.18, 29), Vector3(0, 0.1, 0), grass)
	_box(root, Vector3(width, height, depth), Vector3(0, height * 0.5, -3.0), body_mat)
	_box(root, Vector3(width + 1.2, 0.7, depth + 1.2), Vector3(0, height + 0.35, -3.0), roof_mat)
	# Garagem lateral maior e portão voltado para a rua.
	_box(root, Vector3(7.0, 3.2, 8.0), Vector3(-6.0, 1.6, 8.0), garage_mat)
	_box(root, Vector3(7.3, 2.6, 0.22), Vector3(-6.0, 1.35, 12.05), gate_mat)
	_box(root, Vector3(2.0, 2.8, 0.2), Vector3(0, 1.4, 5.15), _mat(Color(0.24, 0.16, 0.12)))
	for x in [-6.0, 6.0]:
		_box(root, Vector3(3.0, 2.0, 0.16), Vector3(x, 4.0, 5.12), window_mat)
		_box(root, Vector3(3.4, 0.18, 0.28), Vector3(x, 2.9, 5.18), gate_mat)
	if posmod(style, 2) == 1:
		_box(root, Vector3(14.0, 4.2, 10.0), Vector3(1.0, height + 2.1, -4.0), body_mat)
		_box(root, Vector3(14.8, 0.6, 10.8), Vector3(1.0, height + 4.5, -4.0), roof_mat)
		for x in [-3.5, 5.0]:
			_box(root, Vector3(2.4, 1.8, 0.16), Vector3(x, height + 2.2, 1.12), window_mat)
		_box(root, Vector3(9.0, 0.25, 2.4), Vector3(1.0, height + 0.5, 3.0), concrete)
		_box(root, Vector3(9.0, 0.9, 0.18), Vector3(1.0, height + 1.0, 4.2), gate_mat)
	_box(root, Vector3(25, 1.1, 0.5), Vector3(0, 0.6, 14.5), wall_mat)
	_box(root, Vector3(0.5, 1.1, 29), Vector3(-12.5, 0.6, 0), wall_mat)
	_box(root, Vector3(0.5, 1.1, 29), Vector3(12.5, 0.6, 0), wall_mat)
	_box(root, Vector3(4.5, 0.16, 3.5), Vector3(7.0, 0.2, 9.0), garden_mat)
	_box(root, Vector3(2.0, 0.14, 3.8), Vector3(0, 0.18, 12.8), concrete)

func _build_park() -> void:
	var park := Node3D.new()
	# A praça ocupa o bloco reservado, dentro da malha urbana e fora do cruzamento.
	park.position = Vector3(-BLOCK_SIZE * 0.5, 0, -BLOCK_SIZE * 0.5)
	add_child(park)
	_box(park, Vector3(76, 0.3, 76), Vector3.ZERO, grass)
	_box(park, Vector3(8, 0.2, 76), Vector3.ZERO + Vector3(0, 0.22, 0), concrete)
	_box(park, Vector3(76, 0.2, 8), Vector3(0, 0.23, 0), concrete)
	for x in [-27.0, 27.0]:
		for z in [-27.0, 27.0]:
			_tree(park, Vector3(x, 0, z))
	# Caminhos e área central de convivência.
	_box(park, Vector3(4, 0.18, 54), Vector3(0, 0.28, 0), concrete)
	_box(park, Vector3(54, 0.18, 4), Vector3(0, 0.29, 0), concrete)
	_box(park, Vector3(12, 0.28, 10), Vector3(0, 0.38, 0), garden_mat)
	_box(park, Vector3(10, 0.8, 4), Vector3(0, 0.7, 20), _mat(Color(0.42, 0.28, 0.16)))
	for x in [-15.0, 15.0]:
		_box(park, Vector3(4.5, 0.55, 1.0), Vector3(x, 0.55, -13), wall_mat)

func _tree(parent: Node3D, pos: Vector3) -> void:
	var trunk := _mat(Color(0.28, 0.17, 0.1))
	_apply_pbr(trunk, "res://assets/materials/bark", Vector3(2.5, 2.5, 2.5))
	var leaves := _mat(Color(0.12, 0.27, 0.11))
	_box(parent, Vector3(1.1, 5.5, 1.1), pos + Vector3(0, 2.75, 0), trunk)
	var crown := SphereMesh.new()
	crown.radius = 3.6
	crown.height = 7.2
	var tree_top := MeshInstance3D.new()
	tree_top.mesh = crown
	tree_top.position = pos + Vector3(0, 7.0, 0)
	tree_top.material_override = leaves
	parent.add_child(tree_top)

func _build_lights() -> void:
	var lamp_mat := _mat(Color(0.16, 0.17, 0.17))
	for i in range(-2, 3):
		for z in range(-2, 3):
			if i == 0 and z == 0:
				continue
			var p := Vector3(float(i) * BLOCK_SIZE + 13.0, 0, float(z) * BLOCK_SIZE + 13.0)
			_box(self, Vector3(0.35, 7.5, 0.35), p + Vector3(0, 3.75, 0), lamp_mat)
			_box(self, Vector3(2.0, 0.22, 0.35), p + Vector3(0.8, 7.3, 0), lamp_mat)


# Novos centros urbanos: comércio, saúde e segurança, sem substituir o bairro residencial.
func _build_city_centers() -> void:
	_build_city_hub(Vector3(560, 0, 0), "NOVA AURORA", Color(0.76, 0.72, 0.62))
	_build_city_hub(Vector3(-560, 0, 0), "VALE VERDE", Color(0.67, 0.73, 0.69))

func _build_city_hub(center: Vector3, city_name: String, facade: Color) -> void:
	var district := Node3D.new()
	district.position = center
	add_child(district)
	_box(district, Vector3(430, 0.16, 430), Vector3(0, 0.02, 0), grass)
	# Avenidas largas e quadras conectadas.
	var sidewalk_mat := _mat(Color(0.58, 0.57, 0.53))
	var curb_mat := _mat(Color(0.39, 0.40, 0.39))
	for offset in [-160.0, -80.0, 0.0, 80.0, 160.0]:
		_box(district, Vector3(18, 0.14, 430), Vector3(offset, 0.12, 0), asphalt)
		_box(district, Vector3(430, 0.14, 18), Vector3(0, 0.12, offset), asphalt)
		# Calçadas contínuas dos dois lados de cada avenida, com guia elevada.
		for side in [-1.0, 1.0]:
			var edge: float = offset + side * 10.0
			_box(district, Vector3(3.6, 0.22, 310), Vector3(edge, 0.20, 0), sidewalk_mat)
			_box(district, Vector3(310, 0.22, 3.6), Vector3(0, 0.20, edge), sidewalk_mat)
			_box(district, Vector3(0.22, 0.28, 310), Vector3(offset + side * 8.15, 0.22, 0), curb_mat)
			_box(district, Vector3(310, 0.28, 0.22), Vector3(0, 0.22, offset + side * 8.15), curb_mat)
	# Centro comercial com fachadas maiores e legíveis.
	_service_building(district, Vector3(-78, 0, -78), "SHOPPING / LOJAS", Vector3(54, 15, 34), facade, Color(0.28, 0.31, 0.34))
	_service_building(district, Vector3(78, 0, -78), "HOSPITAL", Vector3(48, 17, 38), Color(0.82, 0.84, 0.82), Color(0.20, 0.48, 0.36))
	_service_building(district, Vector3(-78, 0, 78), "DELEGACIA", Vector3(42, 13, 34), Color(0.65, 0.72, 0.78), Color(0.16, 0.25, 0.38))
	_service_building(district, Vector3(78, 0, 78), "PREFEITURA", Vector3(44, 14, 34), facade, Color(0.38, 0.34, 0.28))
	_service_building(district, Vector3(0, 0, 0), city_name, Vector3(62, 18, 42), Color(0.77, 0.69, 0.54), Color(0.32, 0.22, 0.16))
	# Pequenas lojas de rua em duas fileiras.
	for i in range(4):
		var x := -105.0 + float(i) * 70.0
		_service_building(district, Vector3(x, 0, -22), "COMÉRCIO", Vector3(24, 8, 18), Color(0.75, 0.68, 0.56), Color(0.30, 0.24, 0.20))
		_service_building(district, Vector3(x, 0, 22), "SERVIÇOS", Vector3(24, 8, 18), Color(0.68, 0.73, 0.72), Color(0.24, 0.31, 0.34))
	_build_apartments(district, city_name)
	_build_midrise_neighborhood(district, city_name)
	_build_outer_city_blocks(district, city_name)
	_build_city_streetscape(district)
	_build_traffic_details(district)
	_add_city_label(district, city_name, Vector3(0, 24, -145))

func _service_building(parent: Node3D, pos: Vector3, sign_text: String, dimensions: Vector3, facade_color: Color, roof_color: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.add_to_group("weather_destructible")
	parent.add_child(root)
	var facade := _mat(facade_color)
	_apply_pbr(facade, "res://assets/materials/concrete", Vector3(3, 3, 3))
	var roof := _mat(roof_color)
	_apply_pbr(roof, "res://assets/materials/concrete", Vector3(3, 3, 3))
	var glass := _mat(Color(0.12, 0.30, 0.39), 0.2)
	var trim := _mat(Color(0.88, 0.84, 0.72))
	var dark := _mat(Color(0.12, 0.14, 0.16))
	_box(root, Vector3(dimensions.x, dimensions.y, dimensions.z), Vector3(0, dimensions.y * 0.5, 0), facade)
	_box(root, Vector3(dimensions.x + 1.5, 1.0, dimensions.z + 1.5), Vector3(0, dimensions.y + 0.5, 0), roof)
	# Fachada com vitrines, molduras, pilares e entrada destacada.
	for x in [-dimensions.x * 0.34, 0.0, dimensions.x * 0.34]:
		_box(root, Vector3(dimensions.x * 0.19, dimensions.y * 0.38, 0.28), Vector3(x, dimensions.y * 0.48, dimensions.z * 0.5 + 0.16), glass)
		_box(root, Vector3(0.55, dimensions.y * 0.48, 0.55), Vector3(x - dimensions.x * 0.105, dimensions.y * 0.48, dimensions.z * 0.5 + 0.18), trim)
	_box(root, Vector3(dimensions.x * 0.17, dimensions.y * 0.58, 0.32), Vector3(0, dimensions.y * 0.29, dimensions.z * 0.5 + 0.2), dark)
	_box(root, Vector3(dimensions.x * 0.72, 0.8, 2.2), Vector3(0, dimensions.y + 1.1, dimensions.z * 0.5 + 1.0), roof)
	_box(root, Vector3(dimensions.x * 0.78, 0.28, 2.35), Vector3(0, dimensions.y + 0.62, dimensions.z * 0.5 + 1.0), trim)
	# Marquise e degraus de entrada.
	_box(root, Vector3(dimensions.x * 0.32, 0.45, 3.2), Vector3(0, dimensions.y * 0.72, dimensions.z * 0.5 + 2.0), dark)
	_box(root, Vector3(dimensions.x * 0.34, 0.22, 4.0), Vector3(0, 0.18, dimensions.z * 0.5 + 2.0), concrete)
	# Área de estacionamento frontal, vagas e canteiros.
	_box(root, Vector3(dimensions.x * 1.05, 0.12, 9.0), Vector3(0, 0.08, dimensions.z * 0.5 + 7.0), asphalt)
	for i in range(3):
		var park_x := -dimensions.x * 0.32 + float(i) * dimensions.x * 0.32
		_box(root, Vector3(0.18, 0.025, 5.2), Vector3(park_x, 0.16, dimensions.z * 0.5 + 7.0), stripe_mat)
	# Elementos de fachada e cobertura para evitar aparência de caixas lisas.
	for y in range(1, int(dimensions.y / 3.5)):
		for side in [-1.0, 1.0]:
			_box(root, Vector3(dimensions.x * 0.12, 1.35, 0.18), Vector3(side * dimensions.x * 0.25, float(y) * 3.2, -dimensions.z * 0.5 - 0.12), glass)
	_box(root, Vector3(dimensions.x * 0.55, 0.35, 0.5), Vector3(0, dimensions.y * 0.82, -dimensions.z * 0.5 - 0.3), trim)
	# Equipamentos de ar-condicionado discretos na cobertura.
	for side in [-1.0, 1.0]:
		_box(root, Vector3(3.2, 1.2, 2.4), Vector3(side * dimensions.x * 0.3, dimensions.y + 1.7, 0), dark)
	_add_city_label(root, sign_text, Vector3(0, dimensions.y + 4.0, dimensions.z * 0.5 + 2.2))

func _add_city_label(parent: Node3D, label_text: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = label_text
	label.position = pos
	label.font_size = 64
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.94, 0.72)
	parent.add_child(label)

func _spawn_flying_character() -> void:
	var character := CharacterBody3D.new()
	character.name = "FlyingTestCharacter"
	character.add_to_group("player")
	character.position = Vector3(0, 12, 0)
	character.set_script(load("res://scripts/flying_test_character.gd"))
	add_child(character)


func _build_connecting_avenue() -> void:
	# Eixo viário contínuo que conecta os dois centros urbanos ao bairro residencial.
	_box(self, Vector3(1400, 0.18, 30), Vector3(0, 0.08, 0), asphalt)
	_box(self, Vector3(1400, 0.22, 2.0), Vector3(0, 0.19, -17), concrete)
	_box(self, Vector3(1400, 0.22, 2.0), Vector3(0, 0.19, 17), concrete)
	for x in range(-680, 681, 24):
		_box(self, Vector3(10, 0.035, 0.35), Vector3(float(x), 0.19, 0), stripe_mat)
	# Rotatórias ajardinadas nos acessos dos dois centros.
	for x in [-560.0, 560.0]:
		var island := _mat(Color(0.16, 0.31, 0.13))
		_box(self, Vector3(18, 0.3, 8), Vector3(x, 0.22, 0), island)
		_tree(self, Vector3(x, 0.35, 0))


func _build_apartments(parent: Node3D, city_name: String) -> void:
	var apartment_mat := _mat(Color(0.72, 0.70, 0.64))
	var balcony_mat := _mat(Color(0.24, 0.28, 0.29))
	var glass := _mat(Color(0.16, 0.34, 0.43), 0.22)
	var count := 2 if city_name == "NOVA AURORA" else 1
	for i in range(count):
		var x := -125.0 + float(i) * 250.0
		var building := Node3D.new()
		building.position = Vector3(x, 0, 125)
		building.add_to_group("weather_destructible")
		parent.add_child(building)
		var floors := 5 if city_name == "NOVA AURORA" else 3
		var height := float(floors) * 4.0
		_box(building, Vector3(34, height, 26), Vector3(0, height * 0.5, 0), apartment_mat)
		_box(building, Vector3(36, 1.0, 28), Vector3(0, height + 0.5, 0), balcony_mat)
		for floor in range(floors):
			for side in [-1.0, 1.0]:
				var y := 2.3 + float(floor) * 4.0
				_box(building, Vector3(8.0, 2.0, 0.22), Vector3(side * 8.5, y, 13.2), glass)
				_box(building, Vector3(9.0, 0.22, 1.4), Vector3(side * 8.5, y - 1.15, 14.0), balcony_mat)
		_box(building, Vector3(8, 3.4, 0.3), Vector3(0, 1.7, 13.3), glass)
		_box(building, Vector3(42, 0.18, 12), Vector3(0, 0.12, 22), asphalt)
		for z in [-4.0, 0.0, 4.0]:
			_box(building, Vector3(0.16, 0.025, 3.2), Vector3(0, 0.22, 22 + z), stripe_mat)
	_add_city_label(parent, "RESIDENCIAL", Vector3(0, 12, 145))


func _build_city_streetscape(parent: Node3D) -> void:
	var pole_mat := _mat(Color(0.16, 0.17, 0.18))
	var sign_mat := _mat(Color(0.08, 0.30, 0.22))
	var planter_mat := _mat(Color(0.14, 0.25, 0.12))
	# Calçadas, postes, placas e canteiros nos corredores comerciais.
	for x in [-112.0, -32.0, 48.0, 112.0]:
		for z in [-112.0, 112.0]:
			_box(parent, Vector3(0.35, 6.5, 0.35), Vector3(x, 3.25, z), pole_mat)
			_box(parent, Vector3(2.8, 0.25, 0.8), Vector3(x + 0.9, 6.1, z), trim_material())
			_box(parent, Vector3(1.2, 2.0, 0.18), Vector3(x + 1.5, 4.5, z + 0.8), sign_mat)
	# Árvores e canteiros ao longo das avenidas, fora da faixa de circulação.
	for x in [-145.0, 145.0]:
		for z in range(-100, 101, 40):
			_box(parent, Vector3(5.0, 0.25, 5.0), Vector3(x, 0.18, float(z)), planter_mat)
			_tree(parent, Vector3(x, 0.3, float(z)))
	# Faixas de pedestres nos quatro cruzamentos internos.
	for offset in [-120.0, -40.0, 40.0, 120.0]:
		for stripe in range(5):
			var z: float = float(offset) - 5.0 + float(stripe) * 2.5
			_box(parent, Vector3(7.0, 0.035, 1.0), Vector3(-40.0, 0.22, z), stripe_mat)

	# Iluminação noturna econômica: quatro pontos por cidade, sem sombras dinâmicas.
	for light_x in [-112.0, 112.0]:
		for light_z in [-112.0, 112.0]:
			var street_light := OmniLight3D.new()
			street_light.position = Vector3(light_x, 6.0, light_z)
			street_light.light_color = Color(1.0, 0.82, 0.62)
			street_light.light_energy = 0.0
			street_light.omni_range = 26.0
			street_light.shadow_enabled = false
			street_light.add_to_group("weather_street_lights")
			parent.add_child(street_light)

func trim_material() -> StandardMaterial3D:
	return _mat(Color(0.78, 0.76, 0.68))


# Bairros de morro em escala urbana, com vielas e casas em patamares.
# Geometria compartilhada e simples para preservar o desempenho em Android.
func _build_favelas() -> void:
	_build_favela(Vector3(560, 0, 430), "MORRO DA AURORA", Color(0.72, 0.48, 0.34))
	_build_favela(Vector3(-560, 0, -430), "MORRO DO VALE", Color(0.66, 0.60, 0.43))

func _build_favela(center: Vector3, district_name: String, base_color: Color) -> void:
	var area := Node3D.new()
	area.position = center
	add_child(area)
	var earth := _mat(Color(0.25, 0.20, 0.15), 1.0)
	var earth_light := _mat(Color(0.37, 0.29, 0.21), 1.0)
	var rock := _mat(Color(0.31, 0.32, 0.30), 1.0)
	var path_mat := _mat(Color(0.39, 0.37, 0.33), 1.0)
	var wall := _mat(Color(0.57, 0.53, 0.46), 0.96)
	var roof := _mat(Color(0.22, 0.22, 0.21), 0.96)
	var roof_painted := _mat(Color(0.30, 0.34, 0.35), 0.96)
	var glass := _mat(Color(0.09, 0.20, 0.24), 0.32)
	var trim := _mat(Color(0.78, 0.72, 0.60), 0.95)
	var dark := _mat(Color(0.13, 0.14, 0.13), 0.98)
	_apply_pbr(wall, "res://assets/materials/favela_plaster", Vector3(3.0, 3.0, 3.0))
	_apply_pbr(roof, "res://assets/materials/favela_roof", Vector3(4.0, 4.0, 4.0))
	_apply_pbr(roof_painted, "res://assets/materials/favela_roof_painted", Vector3(4.0, 4.0, 4.0))
	var colors: Array[StandardMaterial3D] = [
		_mat(base_color, 0.98), _mat(Color(0.68, 0.61, 0.49), 0.98),
		_mat(Color(0.48, 0.53, 0.49), 0.98), _mat(Color(0.62, 0.43, 0.34), 0.98),
		_mat(Color(0.75, 0.70, 0.58), 0.98), _mat(Color(0.42, 0.46, 0.48), 0.98)
	]
	for color_index in range(colors.size()):
		var facade_texture := "res://assets/materials/favela_brick" if color_index == 0 or color_index == 3 else "res://assets/materials/favela_worn_plaster" if color_index == 2 or color_index == 5 else "res://assets/materials/favela_plaster"
		_apply_pbr(colors[color_index], facade_texture, Vector3(2.2, 2.2, 2.2))
	# Morro com volume real: encosta arredondada e camadas de terra/pedra, não uma plataforma plana.
	for mound_index in range(3):
		var mound := MeshInstance3D.new()
		var mound_mesh := SphereMesh.new()
		mound_mesh.radius = 1.0
		mound_mesh.height = 2.0
		mound.mesh = mound_mesh
		mound.scale = Vector3(190.0 - float(mound_index) * 22.0, 34.0 - float(mound_index) * 3.0, 155.0 - float(mound_index) * 16.0)
		mound.position = Vector3(0, 8.0 + float(mound_index) * 3.0, -8.0 + float(mound_index) * 12.0)
		mound.material_override = earth if mound_index != 1 else earth_light
		area.add_child(mound)
	# Afloramentos de pedra nas laterais da encosta.
	for rock_pos in [Vector3(-145, 9, -35), Vector3(142, 12, 8), Vector3(-110, 18, 72), Vector3(112, 20, 86), Vector3(0, 28, -92)]:
		var boulder := MeshInstance3D.new()
		var boulder_mesh := SphereMesh.new()
		boulder_mesh.radius = 1.0
		boulder_mesh.height = 2.0
		boulder.mesh = boulder_mesh
		boulder.position = rock_pos
		boulder.scale = Vector3(18, 8, 13)
		boulder.material_override = rock
		area.add_child(boulder)
	# Patamares irregulares acompanham a subida do morro; vielas e escadarias conectam os níveis.
	for tier in range(6):
		var z := -112.0 + float(tier) * 43.0
		var elevation := 2.5 + float(tier) * 4.2
		var width := 285.0 - absf(float(tier) - 2.5) * 15.0
		_box(area, Vector3(width, 1.0, 30.0), Vector3(0, elevation, z), earth_light)
		_box(area, Vector3(width - 8.0, 0.24, 4.0), Vector3(0, elevation + 0.65, z + 17.0), path_mat)
	for x in [-112.0, -56.0, 0.0, 56.0, 112.0]:
		_box(area, Vector3(4.5, 0.25, 250.0), Vector3(x, 2.0, 0), path_mat)
		for step in range(18):
			_box(area, Vector3(4.5, 0.22, 1.7), Vector3(x, 2.0 + float(step) * 0.62, -48.0 + float(step) * 6.0), wall)
	# Vegetação baixa irregular nas bordas, sem cobrir ruas ou construções.
	var vegetation := _mat(Color(0.17, 0.25, 0.12), 1.0)
	for plant_pos in [Vector3(-165, 13, -90), Vector3(164, 16, -55), Vector3(-155, 20, 58), Vector3(150, 24, 105), Vector3(-85, 31, 112), Vector3(88, 29, -112)]:
		var bush := MeshInstance3D.new()
		var bush_mesh := SphereMesh.new()
		bush_mesh.radius = 1.0
		bush_mesh.height = 2.0
		bush.mesh = bush_mesh
		bush.position = plant_pos
		bush.scale = Vector3(10, 4, 8)
		bush.material_override = vegetation
		area.add_child(bush)
	# Casas maiores, com formatos variados, reboco gasto, tijolo aparente, telhados, portas e janelas.
	for row in range(6):
		var z := -105.0 + float(row) * 42.0
		var elevation := 5.0 + float(row) * 4.0
		for col in range(9):
			var x := -126.0 + float(col) * 31.0 + (5.0 if row % 2 == 1 else 0.0)
			var w := 15.0 + float((col + row) % 3) * 2.0
			var d := 12.0 + float((col * 2 + row) % 3) * 1.5
			var h := 7.5 + float((col + row) % 3) * 1.0
			var house := Node3D.new()
			house.add_to_group("weather_destructible")
			house.position = Vector3(x, elevation, z)
			area.add_child(house)
			var body: Material = colors[(col + row * 2) % colors.size()]
			_box(house, Vector3(w, h, d), Vector3(0, h * 0.5, 0), body)
			# Segundo piso em parte das moradias e laje de concreto aparente.
			if (col + row) % 3 == 0:
				_box(house, Vector3(w * 0.72, 3.8, d * 0.72), Vector3(1.0, h + 1.9, -0.6), colors[(col + row + 2) % colors.size()])
				_box(house, Vector3(w * 0.78, 0.35, d * 0.78), Vector3(1.0, h + 3.95, -0.6), wall)
			var chosen_roof: Material = roof_painted if (col + row) % 4 == 0 else roof
			_box(house, Vector3(w + 0.8, 0.5, d + 0.8), Vector3(0, h + 0.28, 0), chosen_roof)
			# Varanda frontal, guarda-corpo e esquadrias.
			_box(house, Vector3(w * 0.58, 0.28, 2.2), Vector3(0, 2.9, d * 0.5 + 1.0), wall)
			_box(house, Vector3(w * 0.58, 0.8, 0.16), Vector3(0, 3.35, d * 0.5 + 2.0), dark)
			for window_x in [-w * 0.28, w * 0.28]:
				_box(house, Vector3(2.8, 2.1, 0.14), Vector3(window_x, h * 0.58, d * 0.5 + 0.08), trim)
				_box(house, Vector3(2.35, 1.7, 0.18), Vector3(window_x, h * 0.58, d * 0.5 + 0.18), glass)
			_box(house, Vector3(1.5, 2.5, 0.16), Vector3(-w * 0.32, 1.25, d * 0.5 + 0.12), dark)
			_box(house, Vector3(w, 0.35, 0.22), Vector3(0, 0.35, d * 0.5 + 0.12), wall)
			# Caixas d'água simples em algumas lajes para dar silhueta de comunidade.
			if (col + row) % 5 == 0:
				var tank := MeshInstance3D.new()
				var tank_mesh := CylinderMesh.new()
				tank_mesh.top_radius = 1.2
				tank_mesh.bottom_radius = 1.2
				tank_mesh.height = 2.4
				tank.mesh = tank_mesh
				tank.position = Vector3(w * 0.25, h + 2.0, -d * 0.2)
				tank.material_override = dark
				house.add_child(tank)
	# Mirante alto e identificação do bairro.
	_box(area, Vector3(34, 0.5, 16), Vector3(0, 34.0, 132.0), path_mat)
	_add_city_label(area, district_name, Vector3(0, 41, 145))

# Conjunto residencial vertical para dar escala de cidade real aos centros urbanos.
# Volumes moderados e materiais compartilhados mantêm o custo baixo no Android.
func _build_midrise_neighborhood(parent: Node3D, city_name: String) -> void:
	var wall_colors: Array[StandardMaterial3D] = [
		_mat(Color(0.69, 0.66, 0.59)),
		_mat(Color(0.58, 0.64, 0.66)),
		_mat(Color(0.72, 0.62, 0.51))
	]
	var glass := _mat(Color(0.13, 0.30, 0.39), 0.22)
	var balcony := _mat(Color(0.22, 0.25, 0.26))
	var roof := _mat(Color(0.29, 0.30, 0.29))
	for facade_material in wall_colors:
		_apply_pbr(facade_material, "res://assets/materials/concrete", Vector3(3, 3, 3))
	_apply_pbr(roof, "res://assets/materials/concrete", Vector3(5, 5, 5))
	var floor_count := 4 if city_name == "NOVA AURORA" else 3
	var spots: Array[Vector3] = [
		Vector3(-78, 0, 0), Vector3(78, 0, 0),
		Vector3(0, 0, -78), Vector3(0, 0, 78)
	]
	for index in range(spots.size()):
		var building := Node3D.new()
		building.position = spots[index]
		building.add_to_group("weather_destructible")
		parent.add_child(building)
		var height := float(floor_count) * 3.4
		var facade: Material = wall_colors[index % wall_colors.size()]
		_box(building, Vector3(28, height, 22), Vector3(0, height * 0.5, 0), facade)
		_box(building, Vector3(29.5, 0.8, 23.5), Vector3(0, height + 0.4, 0), roof)
		# Janelas repetidas por andar e sacadas frontais com guarda-corpo.
		for floor_index in range(floor_count):
			var y := 2.0 + float(floor_index) * 3.4
			for window_x in [-9.0, 0.0, 9.0]:
				_box(building, Vector3(3.8, 1.65, 0.18), Vector3(window_x, y, 11.12), glass)
				_box(building, Vector3(4.4, 0.18, 1.5), Vector3(window_x, y - 1.0, 11.8), balcony)
				_box(building, Vector3(4.4, 0.65, 0.16), Vector3(window_x, y - 0.62, 12.45), balcony)
			for side in [-1.0, 1.0]:
				_box(building, Vector3(0.18, 1.6, 3.6), Vector3(side * 14.12, y, -5.0), glass)
		# Entrada, marquise e pequeno recuo de acesso.
		_box(building, Vector3(5.0, 2.6, 0.22), Vector3(0, 1.35, 11.15), glass)
		_box(building, Vector3(9.0, 0.45, 3.0), Vector3(0, 3.0, 13.0), balcony)
		_box(building, Vector3(34, 0.12, 9), Vector3(0, 0.08, 18), asphalt)
		for bay in [-10.0, 0.0, 10.0]:
			_box(building, Vector3(0.18, 0.025, 5.0), Vector3(bay, 0.16, 18), stripe_mat)


# Quadras residenciais externas para preencher a expansão dos dois centros.
func _build_outer_city_blocks(parent: Node3D, city_name: String) -> void:
	var facade_mats: Array[StandardMaterial3D] = [
		_mat(Color(0.68, 0.66, 0.60)),
		_mat(Color(0.59, 0.65, 0.67)),
		_mat(Color(0.72, 0.62, 0.52))
	]
	var glass := _mat(Color(0.13, 0.30, 0.39), 0.22)
	var rail := _mat(Color(0.20, 0.23, 0.24))
	var roof := _mat(Color(0.28, 0.29, 0.28))
	for facade_material in facade_mats:
		_apply_pbr(facade_material, "res://assets/materials/concrete", Vector3(3, 3, 3))
	_apply_pbr(roof, "res://assets/materials/concrete", Vector3(5, 5, 5))
	var floor_count := 5 if city_name == "NOVA AURORA" else 4
	var locations: Array[Vector3] = [
		Vector3(-185, 0, 0), Vector3(185, 0, 0),
		Vector3(0, 0, -185), Vector3(0, 0, 185)
	]
	for i in range(locations.size()):
		var block := Node3D.new()
		block.position = locations[i]
		block.add_to_group("weather_destructible")
		parent.add_child(block)
		var height := float(floor_count) * 3.6
		_box(block, Vector3(38, height, 30), Vector3(0, height * 0.5, 0), facade_mats[i % facade_mats.size()])
		_box(block, Vector3(40, 0.9, 32), Vector3(0, height + 0.45, 0), roof)
		for floor_index in range(floor_count):
			var y := 2.0 + float(floor_index) * 3.6
			for x in [-13.0, -4.5, 4.5, 13.0]:
				_box(block, Vector3(3.5, 1.7, 0.18), Vector3(x, y, 15.12), glass)
				_box(block, Vector3(4.0, 0.18, 1.6), Vector3(x, y - 1.0, 15.8), rail)
				_box(block, Vector3(4.0, 0.65, 0.16), Vector3(x, y - 0.62, 16.48), rail)
		_box(block, Vector3(6.0, 2.8, 0.22), Vector3(0, 1.4, 15.15), glass)
		_box(block, Vector3(12, 0.4, 4), Vector3(0, 2.8, 18), rail)
		_box(block, Vector3(46, 0.12, 10), Vector3(0, 0.08, 24), asphalt)
		for bay in [-15.0, -5.0, 5.0, 15.0]:
			_box(block, Vector3(0.18, 0.025, 5.5), Vector3(bay, 0.16, 24), stripe_mat)


# Cruzamentos sinalizados, faixas de pedestres e iluminação viária.
func _build_traffic_details(parent: Node3D) -> void:
	var pole := _mat(Color(0.12, 0.14, 0.15))
	var signal_red := _mat(Color(0.72, 0.12, 0.10), 0.35)
	var signal_amber := _mat(Color(0.85, 0.48, 0.08), 0.35)
	var signal_green := _mat(Color(0.12, 0.55, 0.22), 0.35)
	for road_x in [-120.0, -40.0, 40.0, 120.0]:
		for road_z in [-120.0, -40.0, 40.0, 120.0]:
			# Faixas de pedestres em ambos os sentidos.
			for stripe in range(6):
				var offset := -5.0 + float(stripe) * 2.0
				_box(parent, Vector3(0.9, 0.035, 8.0), Vector3(road_x + offset, 0.23, road_z + 12.0), stripe_mat)
				_box(parent, Vector3(8.0, 0.035, 0.9), Vector3(road_x - 12.0, 0.23, road_z + offset), stripe_mat)
			# Semáforo compacto em um canto do cruzamento.
			var base := Vector3(road_x + 10.0, 0, road_z + 10.0)
			_box(parent, Vector3(0.22, 4.8, 0.22), base + Vector3(0, 2.4, 0), pole)
			_box(parent, Vector3(0.9, 1.9, 0.55), base + Vector3(0, 5.0, 0), pole)
			_box(parent, Vector3(0.42, 0.42, 0.12), base + Vector3(0, 5.55, 0.31), signal_red)
			_box(parent, Vector3(0.42, 0.42, 0.12), base + Vector3(0, 5.0, 0.31), signal_amber)
			_box(parent, Vector3(0.42, 0.42, 0.12), base + Vector3(0, 4.45, 0.31), signal_green)


# Primeira camada visual pós-apocalíptica: reaproveita as duas cidades existentes.
# Props estáticos e econômicos; não substituem ruas, prédios nem sistemas de RP.
func _build_post_apocalyptic_world() -> void:
	var city_centers: Array[Vector3] = [Vector3(560, 0, 0), Vector3(-560, 0, 0)]
	for city_index in range(city_centers.size()):
		var ruins := Node3D.new()
		ruins.name = "VestigiosPosApocalipticos_%02d" % (city_index + 1)
		ruins.position = city_centers[city_index]
		add_child(ruins)
		# Vestígios distribuídos nas bordas dos bairros, sem bloquear as avenidas principais.
		_build_abandoned_vehicle(ruins, Vector3(-145, 0, -145), city_index)
		_build_abandoned_vehicle(ruins, Vector3(145, 0, 145), city_index + 1)
		_build_abandoned_vehicle(ruins, Vector3(-188, 0, 42), city_index + 2)
		_build_abandoned_vehicle(ruins, Vector3(188, 0, -42), city_index + 1)
		_build_rubble_pile(ruins, Vector3(-190, 0, 105), city_index)
		_build_rubble_pile(ruins, Vector3(185, 0, -105), city_index + 1)
		_build_rubble_pile(ruins, Vector3(-82, 0, 190), city_index + 2)
		_build_rubble_pile(ruins, Vector3(82, 0, -190), city_index + 1)
		_build_overgrowth_patch(ruins, Vector3(-150, 0.1, 25))
		_build_overgrowth_patch(ruins, Vector3(150, 0.1, -25))
		_build_overgrowth_patch(ruins, Vector3(-25, 0.1, 190))
		_build_overgrowth_patch(ruins, Vector3(25, 0.1, -190))
		_build_overgrowth_patch(ruins, Vector3(-190, 0.1, -25))
		_build_overgrowth_patch(ruins, Vector3(190, 0.1, 25))
	# Marcas de desgaste na avenida entre as cidades, sem bloquear a circulação.
	var crack_mat := _mat(Color(0.055, 0.060, 0.058), 1.0)
	for road_x in [-330.0, -270.0, 270.0, 330.0]:
		var crack := _box(self, Vector3(0.22, 0.035, 5.5), Vector3(road_x, 0.19, 0), crack_mat)
		crack.rotation.y = 0.18 if int(road_x) % 2 == 0 else -0.22
		_box(self, Vector3(2.8, 0.035, 0.18), Vector3(road_x + 1.2, 0.19, 1.8), crack_mat)


func _build_abandoned_vehicle(parent: Node3D, pos: Vector3, variant: int) -> void:
	var wreck := Node3D.new()
	wreck.name = "CarroAbandonado"
	wreck.position = pos
	wreck.rotation.y = float(variant) * 0.72
	parent.add_child(wreck)
	var rust_colors: Array[Color] = [
		Color(0.27, 0.19, 0.14), Color(0.31, 0.29, 0.24), Color(0.22, 0.25, 0.24)
	]
	var rust := _mat(rust_colors[posmod(variant, rust_colors.size())], 1.0)
	_apply_pbr(rust, "res://assets/materials/rusted_metal", Vector3(2.0, 2.0, 2.0))
	var dark_rust := _mat(Color(0.12, 0.105, 0.085), 1.0)
	var broken_glass := _mat(Color(0.12, 0.17, 0.17, 0.55), 0.9)
	var tire := _mat(Color(0.035, 0.038, 0.036), 1.0)
	_box(wreck, Vector3(2.0, 0.62, 4.4), Vector3(0, 0.62, 0), rust)
	var hood := _box(wreck, Vector3(1.95, 0.18, 1.25), Vector3(0, 1.0, -1.45), dark_rust)
	hood.rotation.x = -0.12
	_box(wreck, Vector3(1.72, 0.62, 1.95), Vector3(0, 1.25, 0.05), dark_rust)
	# Vidros escurecidos e parte do para-brisa ausente para sugerir abandono.
	_box(wreck, Vector3(0.68, 0.42, 0.12), Vector3(-0.48, 1.3, -0.96), broken_glass)
	_box(wreck, Vector3(0.68, 0.42, 0.12), Vector3(0.48, 1.3, -0.96), broken_glass)
	_box(wreck, Vector3(1.5, 0.38, 0.12), Vector3(0, 1.3, 1.05), broken_glass)
	for wheel_x in [-1.02, 1.02]:
		for wheel_z in [-1.42, 1.42]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.36
			wheel_mesh.bottom_radius = 0.36
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(wheel_x, 0.36, wheel_z)
			wheel.rotation.z = PI * 0.5
			wheel.material_override = tire
			wreck.add_child(wheel)
	# Pequenas manchas de ferrugem no capô e teto.
	for stain_pos in [Vector3(-0.55, 1.12, -1.35), Vector3(0.48, 1.59, 0.15), Vector3(0.62, 0.96, 1.75)]:
		var stain := _box(wreck, Vector3(0.48, 0.035, 0.38), stain_pos, dark_rust)
		stain.rotation.y = 0.3


func _build_rubble_pile(parent: Node3D, pos: Vector3, variant: int) -> void:
	var pile := Node3D.new()
	pile.position = pos
	pile.rotation.y = float(variant) * 0.9
	parent.add_child(pile)
	var concrete_debris := _mat(Color(0.34, 0.33, 0.29), 1.0)
	var brick_debris := _mat(Color(0.31, 0.20, 0.15), 1.0)
	_apply_pbr(concrete_debris, "res://assets/materials/concrete", Vector3(2.0, 2.0, 2.0))
	_apply_pbr(brick_debris, "res://assets/materials/favela_brick", Vector3(2.0, 2.0, 2.0))
	var pieces: Array[Vector3] = [
		Vector3(-4.0, 0.5, -2.0), Vector3(-1.8, 0.65, 1.0),
		Vector3(1.5, 0.45, -1.5), Vector3(3.6, 0.35, 1.8),
		Vector3(0.0, 1.0, 0.0), Vector3(4.5, 0.25, -2.8)
	]
	for i in range(pieces.size()):
		var size := Vector3(2.2 + float(i % 3), 0.7 + float(i % 2) * 0.55, 1.5 + float((i + 1) % 3) * 0.5)
		var piece := _box(pile, size, pieces[i], brick_debris if i % 2 == 0 else concrete_debris)
		piece.rotation = Vector3(0.08 * float(i), 0.21 * float(i), 0.13 * float(i))


func _build_overgrowth_patch(parent: Node3D, pos: Vector3) -> void:
	var patch := Node3D.new()
	patch.position = pos
	parent.add_child(patch)
	var weed_material := _mat(Color(0.16, 0.24, 0.12), 1.0)
	var dry_material := _mat(Color(0.34, 0.29, 0.18), 1.0)
	_apply_pbr(weed_material, "res://assets/materials/grass", Vector3(1.5, 1.5, 1.5))
	for i in range(5):
		var weed := MeshInstance3D.new()
		var weed_mesh := SphereMesh.new()
		weed_mesh.radius = 1.0
		weed_mesh.height = 2.0
		weed.mesh = weed_mesh
		weed.position = Vector3(float(i - 2) * 2.1, 0.8 + float(i % 2) * 0.25, float((i * 3) % 4) - 1.5)
		weed.scale = Vector3(1.2, 0.9 + float(i % 3) * 0.35, 1.1)
		weed.material_override = dry_material if i == 2 else weed_material
		patch.add_child(weed)



# Expansão inicial do mundo: áreas rurais e serranas ao redor das duas cidades.
# Os elementos distantes são apenas visuais, sem colisões ou física, para poupar o Android.
func _build_outer_world_expansion() -> void:
	var dirt := _mat(Color(0.30, 0.25, 0.17), 1.0)
	var mountain_near := _mat(Color(0.24, 0.31, 0.23), 1.0)
	var mountain_far := _mat(Color(0.34, 0.39, 0.34), 1.0)
	var tree_trunk := _mat(Color(0.25, 0.16, 0.10), 1.0)
	var tree_leaves := _mat(Color(0.12, 0.25, 0.12), 1.0)

	# Estradas de terra levam o jogador para fora dos centros urbanos.
	_box(self, Vector3(18, 0.10, 760), Vector3(850, 0.08, -650), dirt)
	_box(self, Vector3(18, 0.10, 760), Vector3(-850, 0.08, 650), dirt)
	_box(self, Vector3(520, 0.10, 16), Vector3(850, 0.08, -1030), dirt)
	_box(self, Vector3(520, 0.10, 16), Vector3(-850, 0.08, 1030), dirt)

	# Morros de baixa geometria no horizonte; sem colisão para não pesar na física.
	var hill_positions: Array[Vector3] = [
		Vector3(-1050, 45, -1050), Vector3(-780, 32, -1120),
		Vector3(-430, 38, -1160), Vector3(0, 52, -1160),
		Vector3(430, 34, -1160), Vector3(800, 44, -1110),
		Vector3(1080, 48, -1000), Vector3(-1080, 42, 1000),
		Vector3(-790, 34, 1120), Vector3(-420, 48, 1160),
		Vector3(0, 36, 1170), Vector3(420, 54, 1150),
		Vector3(800, 38, 1110), Vector3(1080, 50, 1000)
	]
	for i in range(hill_positions.size()):
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radial_segments = 8
		hill_mesh.rings = 4
		hill_mesh.radius = 1.0
		hill_mesh.height = 2.0
		hill.mesh = hill_mesh
		hill.position = hill_positions[i]
		var scale_x := 170.0 + float((i * 37) % 90)
		var scale_y := 65.0 + float((i * 19) % 55)
		var scale_z := 125.0 + float((i * 23) % 80)
		hill.scale = Vector3(scale_x, scale_y, scale_z)
		hill.material_override = mountain_near if i % 2 == 0 else mountain_far
		add_child(hill)

	# Pequenos bosques nas saídas das cidades, usando materiais compartilhados.
	for i in range(18):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (760.0 + float((i * 41) % 230))
		var z := -780.0 + float(i) * 88.0
		var tree := Node3D.new()
		tree.position = Vector3(x, 0, z)
		add_child(tree)
		_box(tree, Vector3(1.4, 7.0, 1.4), Vector3(0, 3.5, 0), tree_trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radial_segments = 7
		crown_mesh.rings = 4
		crown_mesh.radius = 4.5
		crown_mesh.height = 9.0
		crown.mesh = crown_mesh
		crown.position = Vector3(0, 8.0, 0)
		crown.material_override = tree_leaves
		tree.add_child(crown)

	_add_city_label(self, "ESTRADA RURAL", Vector3(850, 18, -900))
	_add_city_label(self, "REGIÃO SERRANA", Vector3(0, 85, -1120))
