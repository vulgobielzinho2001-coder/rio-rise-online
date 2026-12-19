extends Node3D

# Expansao territorial: mundo de 80 x 80 km (1 unidade = 1 metro).
# O terreno e dividido em 64 setores visuais; a colisao usa uma unica forma simples.
# Vegetacao distante usa MultiMesh para reduzir chamadas de desenho no Android.

const WORLD_SIZE := 80000.0
const TILE_SIZE := 10000.0
const HALF_WORLD := WORLD_SIZE * 0.5

var terrain_grass: StandardMaterial3D
var terrain_forest: StandardMaterial3D
var terrain_desert: StandardMaterial3D
var terrain_mud: StandardMaterial3D
var water_material: StandardMaterial3D
var tree_trunk_material: StandardMaterial3D
var tree_leaf_material: StandardMaterial3D
var tall_grass_material: StandardMaterial3D
var dirt_material: StandardMaterial3D
var sandbag_material: StandardMaterial3D
var city_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	_make_materials()
	_build_terrain_tiles()
	_build_seas()
	_build_named_cities()
	_build_highways()
	_build_forest_belts()
	_build_tall_grass_fields()
	_build_desert_regions()
	_build_war_fronts()
	_add_region_labels()

func _make_materials() -> void:
	terrain_grass = _material(Color(0.24, 0.36, 0.17))
	terrain_forest = _material(Color(0.12, 0.25, 0.12))
	terrain_desert = _material(Color(0.58, 0.46, 0.27))
	terrain_mud = _material(Color(0.25, 0.24, 0.18))
	water_material = _material(Color(0.035, 0.20, 0.29), 0.24)
	tree_trunk_material = _material(Color(0.24, 0.14, 0.075))
	tree_leaf_material = _material(Color(0.075, 0.19, 0.075))
	tall_grass_material = _material(Color(0.19, 0.31, 0.105))
	tall_grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dirt_material = _material(Color(0.30, 0.22, 0.14))
	sandbag_material = _material(Color(0.43, 0.37, 0.24))
	city_materials = [
		_material(Color(0.58, 0.60, 0.57)),
		_material(Color(0.67, 0.57, 0.45)),
		_material(Color(0.43, 0.49, 0.52))
	]
	var grass_texture_path := "res://assets/materials/grass_color.jpg"
	if ResourceLoader.exists(grass_texture_path):
		var texture := load(grass_texture_path) as Texture2D
		if texture != null:
			terrain_grass.albedo_texture = texture
			terrain_grass.uv1_scale = Vector3(900.0, 900.0, 900.0)
			terrain_forest.albedo_texture = texture
			terrain_forest.uv1_scale = Vector3(700.0, 700.0, 700.0)

func _material(color: Color, roughness: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = 0.0
	return material

func _build_terrain_tiles() -> void:
	for tx in range(8):
		for tz in range(8):
			var center_x := -HALF_WORLD + (float(tx) + 0.5) * TILE_SIZE
			var center_z := -HALF_WORLD + (float(tz) + 0.5) * TILE_SIZE
			var tile := MeshInstance3D.new()
			tile.name = "Terreno_%02d_%02d" % [tx, tz]
			var plane := PlaneMesh.new()
			plane.size = Vector2(TILE_SIZE, TILE_SIZE)
			plane.subdivide_width = 1
			plane.subdivide_depth = 1
			tile.mesh = plane
			tile.position = Vector3(center_x, -0.16, center_z)
			tile.material_override = _terrain_material_for(center_x, center_z)
			add_child(tile)

	var ground_body := StaticBody3D.new()
	ground_body.name = "ColisaoTerreno80km"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WORLD_SIZE, 2.0, WORLD_SIZE)
	collision.shape = shape
	collision.position = Vector3(0.0, -1.15, 0.0)
	ground_body.add_child(collision)
	add_child(ground_body)

func _terrain_material_for(x: float, z: float) -> StandardMaterial3D:
	if x > 10000.0 and z > 5000.0:
		return terrain_desert
	if x < -10000.0 and z > 5000.0:
		return terrain_forest
	if z < -18000.0:
		return terrain_forest
	if absf(x) < 15000.0 and z > 18000.0:
		return terrain_mud
	return terrain_grass

func _build_seas() -> void:
	_add_water("Mar_do_Leste", Vector3(34000.0, -0.02, -2000.0), Vector2(10500.0, 26000.0))
	_add_water("Mar_de_Veyra", Vector3(-35000.0, -0.02, 4000.0), Vector2(9000.0, 30000.0))
	_add_water("Baia_do_Sul", Vector3(5000.0, -0.02, 35500.0), Vector2(26000.0, 8500.0))
	_add_water("Lagoa_Neblina", Vector3(-7000.0, -0.01, -14500.0), Vector2(6500.0, 4200.0))

func _add_water(node_name: String, center: Vector3, dimensions: Vector2) -> void:
	var water := MeshInstance3D.new()
	water.name = node_name
	var plane := PlaneMesh.new()
	plane.size = dimensions
	water.mesh = plane
	water.position = center
	water.material_override = water_material
	add_child(water)

func _build_named_cities() -> void:
	_build_settlement(Vector3(20500.0, 0.0, -18500.0), "PORTO CINZENTO", 1)
	_build_settlement(Vector3(-22500.0, 0.0, -11500.0), "SANTA BRUMA", 0)
	_build_settlement(Vector3(24500.0, 0.0, 17500.0), "FORTALEZA DO LESTE", 2)
	_build_settlement(Vector3(-21500.0, 0.0, 23500.0), "VILA FERRUGEM", 1)
	_build_settlement(Vector3(3500.0, 0.0, 28500.0), "BAIA DO SUL", 0)
	_build_settlement(Vector3(-30000.0, 0.0, 5000.0), "NOVA ESPERANCA", 2)

func _build_settlement(center: Vector3, settlement_name: String, style: int) -> void:
	var district := Node3D.new()
	district.name = settlement_name.replace(" ", "_")
	district.position = center
	add_child(district)
	var road := _material(Color(0.105, 0.11, 0.105))
	_box(district, Vector3(520.0, 0.12, 24.0), Vector3.ZERO, road)
	_box(district, Vector3(24.0, 0.12, 520.0), Vector3.ZERO, road)
	for x in [-180.0, -60.0, 60.0, 180.0]:
		for z in [-180.0, -60.0, 60.0, 180.0]:
			var height := 12.0 + float(posmod(int(absf(x + z)) + style * 7, 4)) * 5.0
			var building := _box(district, Vector3(34.0, height, 28.0), Vector3(x, height * 0.5, z), city_materials[posmod(style + int(absf(x)) / 60, city_materials.size())])
			building.name = "Predio"
			_box(district, Vector3(35.0, 0.8, 29.0), Vector3(x, height + 0.4, z), dirt_material)
	_add_label(district, settlement_name, Vector3(0.0, 32.0, -250.0), 96)

func _build_highways() -> void:
	var highway_material := _material(Color(0.085, 0.09, 0.095), 0.92)
	var line_material := _material(Color(0.82, 0.75, 0.52), 0.9)
	_box(self, Vector3(76000.0, 0.16, 28.0), Vector3(0.0, 0.02, -500.0), highway_material)
	_box(self, Vector3(28.0, 0.16, 76000.0), Vector3(500.0, 0.02, 0.0), highway_material)
	for p in range(-37000, 37001, 160):
		_box(self, Vector3(12.0, 0.035, 0.45), Vector3(float(p), 0.12, -500.0), line_material)
		_box(self, Vector3(0.45, 0.035, 12.0), Vector3(500.0, 0.12, float(p)), line_material)
	_add_label(self, "RODOVIA FEDERAL 01", Vector3(0.0, 12.0, -535.0), 54)
	_add_label(self, "RODOVIA TRANSVERSAL 02", Vector3(535.0, 12.0, 0.0), 54)

func _build_forest_belts() -> void:
	_add_forest(Vector3(-24500.0, 0.0, 15000.0), 420, 8101)
	_add_forest(Vector3(-3000.0, 0.0, -28500.0), 520, 8102)
	_add_forest(Vector3(-30000.0, 0.0, -23000.0), 320, 8103)
	_add_forest(Vector3(12000.0, 0.0, -29000.0), 300, 8104)
	_add_forest(Vector3(5000.0, 0.0, 9000.0), 220, 8105)

func _add_forest(center: Vector3, tree_count: int, seed_value: int) -> void:
	var forest := Node3D.new()
	forest.name = "Floresta_Densa"
	forest.position = center
	add_child(forest)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.42
	trunk_mesh.bottom_radius = 0.72
	trunk_mesh.height = 8.0
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = tree_count
	trunks.custom_aabb = AABB(Vector3(-1800.0, -2.0, -1800.0), Vector3(3600.0, 24.0, 3600.0))
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 4.0
	crown_mesh.height = 8.5
	crown_mesh.radial_segments = 7
	crown_mesh.rings = 4
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = crown_mesh
	crowns.instance_count = tree_count
	crowns.custom_aabb = AABB(Vector3(-1800.0, -2.0, -1800.0), Vector3(3600.0, 24.0, 3600.0))
	for i in range(tree_count):
		var px := rng.randf_range(-1700.0, 1700.0)
		var pz := rng.randf_range(-1700.0, 1700.0)
		var scale := rng.randf_range(0.8, 1.45)
		var trunk_transform := Transform3D(Basis.from_scale(Vector3(scale, scale, scale)), Vector3(px, 4.0 * scale, pz))
		var crown_transform := Transform3D(Basis.from_scale(Vector3(scale, scale, scale)), Vector3(px, 10.0 * scale, pz))
		trunks.set_instance_transform(i, trunk_transform)
		crowns.set_instance_transform(i, crown_transform)
	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.multimesh = trunks
	trunk_instance.material_override = tree_trunk_material
	forest.add_child(trunk_instance)
	var crown_instance := MultiMeshInstance3D.new()
	crown_instance.multimesh = crowns
	crown_instance.material_override = tree_leaf_material
	forest.add_child(crown_instance)
	_add_label(forest, "FLORESTA DENSA", Vector3(0.0, 22.0, -1850.0), 72)

func _build_tall_grass_fields() -> void:
	_add_tall_grass(Vector3(14500.0, 0.0, 6500.0), 1900, 9201)
	_add_tall_grass(Vector3(-13500.0, 0.0, 9000.0), 1700, 9202)
	_add_tall_grass(Vector3(8000.0, 0.0, -11500.0), 1800, 9203)
	_add_tall_grass(Vector3(-5000.0, 0.0, 14500.0), 1500, 9204)
	_add_tall_grass(Vector3(27500.0, 0.0, -8000.0), 1400, 9205)

func _add_tall_grass(center: Vector3, blade_count: int, seed_value: int) -> void:
	var field := Node3D.new()
	field.name = "Campo_Grama_Alta_Camuflagem"
	field.position = center
	field.add_to_group("concealment_vegetation")
	add_child(field)
	var blade_mesh := QuadMesh.new()
	blade_mesh.size = Vector2(0.85, 3.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Tres planos cruzados por tufo: a grama continua visivel de varios angulos.
	for plane_index in range(3):
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = blade_mesh
		multimesh.instance_count = blade_count
		multimesh.custom_aabb = AABB(Vector3(-540.0, -1.0, -540.0), Vector3(1080.0, 12.0, 1080.0))
		for i in range(blade_count):
			var px := rng.randf_range(-520.0, 520.0)
			var pz := rng.randf_range(-520.0, 520.0)
			var height := rng.randf_range(0.85, 1.35)
			var width := rng.randf_range(0.75, 1.35)
			var angle := rng.randf_range(0.0, TAU) + float(plane_index) * PI / 3.0
			var basis := Basis(Vector3.UP, angle).scaled(Vector3(width, height, 1.0))
			multimesh.set_instance_transform(i, Transform3D(basis, Vector3(px, 1.65 * height, pz)))
		var grass_instance := MultiMeshInstance3D.new()
		grass_instance.multimesh = multimesh
		grass_instance.material_override = tall_grass_material
		field.add_child(grass_instance)
	_add_label(field, "CAPIM ALTO", Vector3(0.0, 8.0, -560.0), 42)

func _build_desert_regions() -> void:
	_add_dunes(Vector3(23500.0, 0.0, 25000.0), 6301)
	_add_dunes(Vector3(30000.0, 0.0, 8000.0), 6302)
	_add_label(self, "DESERTO DAS DUNAS VERMELHAS", Vector3(23000.0, 42.0, 22000.0), 100)
	_add_label(self, "DESERTO DE KHAR", Vector3(30000.0, 42.0, 6000.0), 100)

func _add_dunes(center: Vector3, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(28):
		var dune := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 10
		mesh.rings = 5
		dune.mesh = mesh
		dune.position = center + Vector3(rng.randf_range(-2600.0, 2600.0), rng.randf_range(8.0, 24.0), rng.randf_range(-2600.0, 2600.0))
		dune.scale = Vector3(rng.randf_range(300.0, 700.0), rng.randf_range(35.0, 95.0), rng.randf_range(250.0, 600.0))
		dune.material_override = terrain_desert
		add_child(dune)

func _build_war_fronts() -> void:
	_build_trench_line(Vector3(11500.0, 0.0, -2500.0), 0.0, "LINHA RUBRA")
	_build_trench_line(Vector3(-8500.0, 0.0, 18000.0), 0.22, "TRINCHEIRAS DO VALE")
	_build_trench_line(Vector3(26000.0, 0.0, -14500.0), -0.18, "FRENTE DE CINZAS")
	_add_label(self, "ZONA DE GUERRA - SETOR LESTE", Vector3(12500.0, 34.0, -4300.0), 92)

func _build_trench_line(start: Vector3, angle: float, line_name: String) -> void:
	var line := Node3D.new()
	line.name = line_name.replace(" ", "_")
	line.position = start
	line.rotation.y = angle
	add_child(line)
	for segment in range(14):
		var z := float(segment) * 32.0
		var offset_x := 0.0 if segment % 2 == 0 else 5.0
		_box(line, Vector3(7.0, 0.22, 34.0), Vector3(offset_x, -0.02, z), dirt_material)
		_box(line, Vector3(1.1, 1.7, 34.0), Vector3(offset_x - 3.4, 0.82, z), dirt_material)
		_box(line, Vector3(1.1, 1.7, 34.0), Vector3(offset_x + 3.4, 0.82, z), dirt_material)
		for bag in range(4):
			_box(line, Vector3(1.4, 0.65, 2.4), Vector3(offset_x + (-2.0 if bag % 2 == 0 else 2.0), 1.45, z - 12.0 + float(bag) * 2.8), sandbag_material)
		if segment % 3 == 0:
			_box(line, Vector3(2.2, 2.0, 2.0), Vector3(offset_x + 8.0, 0.9, z + 8.0), dirt_material)
	_add_label(line, line_name, Vector3(0.0, 8.0, 465.0), 58)

func _add_region_labels() -> void:
	_add_label(self, "COSTA DAS BRUMAS", Vector3(33000.0, 22.0, -17000.0), 100)
	_add_label(self, "FLORESTA NEGRA", Vector3(-3000.0, 28.0, -30500.0), 100)
	_add_label(self, "FLORESTA ALTA", Vector3(-24500.0, 28.0, 13000.0), 100)
	_add_label(self, "PANTANO DO ORVALHO", Vector3(5000.0, 24.0, 30500.0), 100)
	_add_label(self, "MAR DE VEYRA", Vector3(-35000.0, 20.0, 4000.0), 100)

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_label(parent: Node3D, text_value: String, pos: Vector3, font_size: int) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = pos
	label.font_size = font_size
	label.pixel_size = 0.035
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.93, 0.72)
	parent.add_child(label)
