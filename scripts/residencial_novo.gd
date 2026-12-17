extends Node3D

# Primeira etapa: bairro residencial em escala real (1 unidade = 1 metro).
# Geometria simples para manter bom desempenho em celulares Android modestos.

const BLOCK_SIZE := 92.0
const ROAD_WIDTH := 18.0
const SIDEWALK_WIDTH := 3.0
const CITY_LIMIT := 300.0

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
	_build_ground()
	_build_roads()
	_build_blocks()
	_build_park()
	_build_lights()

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
	_box(self, Vector3(620, 2, 620), Vector3(0, -1.2, 0), grass)

func _build_roads() -> void:
	for i in range(-2, 3):
		var p := float(i) * BLOCK_SIZE
		_box(self, Vector3(ROAD_WIDTH, 0.12, 620), Vector3(p, 0.05, 0), asphalt)
		_box(self, Vector3(620, 0.12, ROAD_WIDTH), Vector3(0, 0.05, p), asphalt)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(SIDEWALK_WIDTH, 0.22, 620), Vector3(p + side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5), 0.12, 0), concrete)
			_box(self, Vector3(620, 0.22, SIDEWALK_WIDTH), Vector3(0, 0.12, p + side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5)), concrete)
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
	add_child(root)
	var body_mat: Material = house_mats[posmod(style, house_mats.size())]
	var roof_mat: Material = roof_mats[posmod(style, roof_mats.size())]
	# Quintal e lote: casas grandes, separadas e com recuo da calçada.
	_box(root, Vector3(21, 0.18, 25), Vector3(0, 0.1, 0), grass)
	_box(root, Vector3(15, 6.2, 12), Vector3(0, 3.2, -2.5), body_mat)
	_box(root, Vector3(15.8, 0.7, 12.8), Vector3(0, 6.65, -2.5), roof_mat)
	_box(root, Vector3(5.2, 3.2, 0.22), Vector3(0, 2.0, 3.62), _mat(Color(0.27, 0.18, 0.13)))
	# Garagem lateral e portão voltado para a rua.
	_box(root, Vector3(6.2, 2.8, 7.0), Vector3(-5.1, 1.4, 7.0), garage_mat)
	_box(root, Vector3(6.5, 2.3, 0.22), Vector3(-5.1, 1.2, 10.55), gate_mat)
	# Janelas frontais.
	for x in [-4.6, 4.6]:
		_box(root, Vector3(2.4, 1.7, 0.16), Vector3(x, 3.5, 3.66), window_mat)
	# Algumas casas recebem segundo pavimento e varanda para quebrar a repetição.
	if posmod(style, 2) == 1:
		_box(root, Vector3(11.5, 4.0, 7.0), Vector3(0.8, 8.3, -3.0), body_mat)
		_box(root, Vector3(12.2, 0.55, 7.6), Vector3(0.8, 10.55, -3.0), roof_mat)
		_box(root, Vector3(7.2, 0.22, 2.0), Vector3(0.8, 6.5, 4.3), concrete)
		_box(root, Vector3(7.2, 0.9, 0.18), Vector3(0.8, 7.05, 5.2), gate_mat)
		for x in [-1.8, 3.4]:
			_box(root, Vector3(1.8, 1.5, 0.16), Vector3(x, 8.8, 0.62), window_mat)
	# Muros baixos, jardim frontal e entrada de pedestres.
	_box(root, Vector3(21, 1.0, 0.5), Vector3(0, 0.55, 12.5), wall_mat)
	_box(root, Vector3(0.5, 1.0, 25), Vector3(-10.5, 0.55, 0), wall_mat)
	_box(root, Vector3(0.5, 1.0, 25), Vector3(10.5, 0.55, 0), wall_mat)
	_box(root, Vector3(4.0, 0.16, 3.0), Vector3(6.0, 0.2, 8.3), garden_mat)
	_box(root, Vector3(1.4, 0.12, 3.2), Vector3(0, 0.18, 11.0), concrete)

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
