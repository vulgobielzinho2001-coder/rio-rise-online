extends Node3D

signal loot_collected(player: Node, loot_type: String, pickup_id: int)
signal safe_zone_phase_changed(phase: int, radius: float)
signal safe_zone_damage_requested(player: Node, damage: float)

# Zona de Convergencia: anel energetico original que fecha em fases.
const SAFE_ZONE_START_RADIUS := 36000.0
const SAFE_ZONE_FINAL_RADIUS := 900.0
const SAFE_ZONE_DURATION := 480.0
const SAFE_ZONE_DAMAGE := 8.0
const SAFE_ZONE_DAMAGE_INTERVAL := 1.0
var safe_zone_elapsed := 0.0
var safe_zone_damage_clock := 0.0
var safe_zone_radius := SAFE_ZONE_START_RADIUS
var safe_zone_ring: MeshInstance3D
var safe_zone_label: Label3D
var safe_zone_phase := -1

# Expansao de campo de batalha do VAYRON ROYALE.
# Escala: 1 unidade Godot = 1 metro. O terreno jogavel passa a cobrir 80 x 80 km.
# Objetos distantes usam MultiMesh e nao recebem fisica individual para preservar Android.

const WORLD_SIZE := 80000.0
const HALF_WORLD := WORLD_SIZE * 0.5
const FOREST_COUNT := 28
const LOOT_COUNT := 72

var rng := RandomNumberGenerator.new()
var terrain_mat: StandardMaterial3D
var forest_floor_mat: StandardMaterial3D
var forest_mat: StandardMaterial3D
var trunk_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var dirt_mat: StandardMaterial3D
var sandbag_mat: StandardMaterial3D
var runway_mat: StandardMaterial3D
var jet_mat: StandardMaterial3D
var jet_glass_mat: StandardMaterial3D
var crate_mats: Dictionary = {}
var weapon_mats: Dictionary = {}

func _ready() -> void:
	rng.seed = 8042026
	_make_materials()
	_build_world_floor()
	_build_forests()
	_build_tall_grass_belts()
	_build_trenches()
	_build_supply_points()
	_build_airfields()
	_build_ice_barriers()
	_build_safe_zone()
	_build_world_edge_markers()


func _process(delta: float) -> void:
	if safe_zone_ring == null:
		return
	safe_zone_elapsed = minf(safe_zone_elapsed + delta, SAFE_ZONE_DURATION)
	var progress := safe_zone_elapsed / SAFE_ZONE_DURATION
	# Oito fases com reducao gradual; a ultima area permanece jogavel.
	var phase := mini(7, int(progress * 8.0))
	var eased := progress * progress * (3.0 - 2.0 * progress)
	safe_zone_radius = lerpf(SAFE_ZONE_START_RADIUS, SAFE_ZONE_FINAL_RADIUS, eased)
	safe_zone_ring.scale = Vector3(safe_zone_radius, 1.0, safe_zone_radius)
	if phase != safe_zone_phase:
		safe_zone_phase = phase
		safe_zone_phase_changed.emit(phase + 1, safe_zone_radius)
	if safe_zone_label != null:
		var remaining := maxf(0.0, SAFE_ZONE_DURATION - safe_zone_elapsed)
		safe_zone_label.text = "ZONA DE CONVERGENCIA  |  FASE %d/8  |  %.1f km" % [phase + 1, safe_zone_radius / 1000.0]
	safe_zone_damage_clock += delta
	if safe_zone_damage_clock >= SAFE_ZONE_DAMAGE_INTERVAL:
		safe_zone_damage_clock = 0.0
		_damage_players_outside_zone()

func _build_safe_zone() -> void:
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.18, 0.78, 1.0, 0.92)
	ring_material.emission_enabled = true
	ring_material.emission = Color(0.08, 0.48, 1.0)
	ring_material.emission_energy_multiplier = 2.4
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.82
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 12
	ring_mesh.ring_segments = 8
	safe_zone_ring = MeshInstance3D.new()
	safe_zone_ring.name = "AnelEnergetico_ZonaDeConvergencia"
	safe_zone_ring.mesh = ring_mesh
	safe_zone_ring.material_override = ring_material
	safe_zone_ring.position.y = 0.35
	safe_zone_ring.scale = Vector3(SAFE_ZONE_START_RADIUS, 1.0, SAFE_ZONE_START_RADIUS)
	safe_zone_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(safe_zone_ring)
	var marker := MeshInstance3D.new()
	marker.name = "NucleoHolografico_Zona"
	var core := CylinderMesh.new()
	core.top_radius = 5.0
	core.bottom_radius = 5.0
	core.height = 0.12
	marker.mesh = core
	marker.position = Vector3(0, 0.08, 0)
	marker.material_override = ring_material
	add_child(marker)
	safe_zone_label = Label3D.new()
	safe_zone_label.name = "IndicadorZonaDeConvergencia"
	safe_zone_label.text = "ZONA DE CONVERGENCIA  |  FASE 1/8"
	safe_zone_label.position = Vector3(0, 18, 0)
	safe_zone_label.font_size = 64
	safe_zone_label.pixel_size = 0.035
	safe_zone_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	safe_zone_label.modulate = Color(0.35, 0.88, 1.0)
	add_child(safe_zone_label)

func _damage_players_outside_zone() -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(player) or not player is Node3D:
			continue
		var flat_position := Vector2(player.global_position.x, player.global_position.z)
		if flat_position.length() > safe_zone_radius:
			safe_zone_damage_requested.emit(player, SAFE_ZONE_DAMAGE)
			if player.has_method("take_damage"):
				player.call("take_damage", SAFE_ZONE_DAMAGE)

func _material(color: Color, roughness := 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = 0.0
	return material

func _make_materials() -> void:
	terrain_mat = _material(Color(0.22, 0.31, 0.17))
	forest_floor_mat = _material(Color(0.27, 0.25, 0.16))
	forest_mat = _material(Color(0.10, 0.23, 0.10))
	trunk_mat = _material(Color(0.25, 0.15, 0.085))
	grass_mat = _material(Color(0.20, 0.34, 0.12))
	dirt_mat = _material(Color(0.29, 0.22, 0.14))
	sandbag_mat = _material(Color(0.43, 0.39, 0.27))
	runway_mat = _material(Color(0.105, 0.115, 0.12))
	jet_mat = _material(Color(0.34, 0.39, 0.42), 0.48)
	jet_glass_mat = _material(Color(0.045, 0.14, 0.20), 0.18)
	# Reutiliza a textura Grass003 que o pipeline do projeto ja baixa.
	var ground_path := "res://assets/materials/ground_color.jpg"
	if ResourceLoader.exists(ground_path):
		forest_floor_mat.albedo_texture = load(ground_path) as Texture2D
		forest_floor_mat.uv1_scale = Vector3(14.0, 14.0, 14.0)
	var grass_path := "res://assets/materials/grass_color.jpg"
	if ResourceLoader.exists(grass_path):
		terrain_mat.albedo_texture = load(grass_path) as Texture2D
		terrain_mat.uv1_scale = Vector3(900.0, 900.0, 900.0)
		grass_mat.albedo_texture = terrain_mat.albedo_texture
		grass_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	weapon_mats = {
		"FUZIL": _material(Color(0.20, 0.23, 0.19), 0.55),
		"SNIPER": _material(Color(0.16, 0.19, 0.17), 0.5),
		"ESPINGARDA": _material(Color(0.30, 0.22, 0.15), 0.62),
		"PISTOLA": _material(Color(0.12, 0.14, 0.15), 0.48),
		"RPG": _material(Color(0.25, 0.28, 0.22), 0.65),
		"LANCA-FOGUETES": _material(Color(0.28, 0.31, 0.25), 0.65),
		"LANCA-MORTEIRO": _material(Color(0.34, 0.32, 0.25), 0.72),
		"GRANADA FUMACA": _material(Color(0.52, 0.52, 0.48), 0.8)
	}
	crate_mats = {
		"ARMAS": _material(Color(0.31, 0.34, 0.27)),
		"MUNICAO": _material(Color(0.48, 0.39, 0.18)),
		"MANTIMENTOS": _material(Color(0.43, 0.29, 0.16)),
		"KIT MEDICO": _material(Color(0.68, 0.12, 0.12))
	}

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _build_world_floor() -> void:
	var floor := MeshInstance3D.new()
	floor.name = "Terreno80km"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(WORLD_SIZE, WORLD_SIZE)
	mesh.subdivide_width = 16
	mesh.subdivide_depth = 16
	floor.mesh = mesh
	floor.position.y = -0.08
	floor.material_override = terrain_mat
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor)
	var ground := StaticBody3D.new()
	ground.name = "ColisaoTerreno80km"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WORLD_SIZE, 2.0, WORLD_SIZE)
	collision.shape = shape
	collision.position.y = -1.0
	ground.add_child(collision)
	add_child(ground)

func _multimesh(parent: Node3D, mesh: Mesh, material: Material, transforms: Array[Transform3D], node_name: String) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)

func _build_forests() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.28
	trunk_mesh.bottom_radius = 0.48
	trunk_mesh.height = 5.5
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 3.4
	crown_mesh.height = 6.8
	crown_mesh.radial_segments = 7
	crown_mesh.rings = 4
	for forest_index in range(FOREST_COUNT):
		var angle := TAU * float(forest_index) / float(FOREST_COUNT)
		var radius := rng.randf_range(3500.0, 35000.0)
		var center := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var forest := Node3D.new()
		forest.name = "Floresta_%02d" % (forest_index + 1)
		forest.position = center
		forest.add_to_group("battlefield_forest")
		add_child(forest)
		var forest_floor_mesh := CylinderMesh.new()
		forest_floor_mesh.top_radius = 510.0
		forest_floor_mesh.bottom_radius = 510.0
		forest_floor_mesh.height = 0.08
		var forest_floor := MeshInstance3D.new()
		forest_floor.mesh = forest_floor_mesh
		forest_floor.position.y = -0.04
		forest_floor.material_override = forest_floor_mat
		forest_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		forest.add_child(forest_floor)
		var trunks: Array[Transform3D] = []
		var crowns: Array[Transform3D] = []
		for tree_index in range(260):
			var offset := Vector3(rng.randf_range(-420.0, 420.0), 0.0, rng.randf_range(-420.0, 420.0))
			var scale := rng.randf_range(0.72, 1.35)
			var tree_pos := offset + Vector3(0.0, 2.75 * scale, 0.0)
			trunks.append(Transform3D(Basis().scaled(Vector3(scale, scale, scale)), tree_pos))
			crowns.append(Transform3D(Basis().scaled(Vector3(scale, scale, scale)), offset + Vector3(0.0, 7.1 * scale, 0.0)))
		_multimesh(forest, trunk_mesh, trunk_mat, trunks, "TroncosInstanciados")
		_multimesh(forest, crown_mesh, forest_mat, crowns, "CopasInstanciadas")
		# Sub-bosque com capim em cruz e arbustos instanciados: evita floresta de troncos nus.
		var undergrowth_mesh := CylinderMesh.new()
		undergrowth_mesh.top_radius = 0.01
		undergrowth_mesh.bottom_radius = 0.045
		undergrowth_mesh.height = 1.15
		undergrowth_mesh.radial_segments = 3
		undergrowth_mesh.rings = 1
		var undergrowth: Array[Transform3D] = []
		var undergrowth_cross: Array[Transform3D] = []
		for blade_index in range(900):
			var grass_pos := Vector3(rng.randf_range(-475.0, 475.0), 0.58, rng.randf_range(-475.0, 475.0))
			var grass_scale := rng.randf_range(0.65, 1.25)
			var grass_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(grass_scale, grass_scale, grass_scale))
			undergrowth.append(Transform3D(grass_basis, grass_pos))
			undergrowth_cross.append(Transform3D(grass_basis.rotated(Vector3.UP, PI * 0.5), grass_pos))
		_multimesh(forest, undergrowth_mesh, grass_mat, undergrowth, "SubBosqueCapim_A")
		_multimesh(forest, undergrowth_mesh, grass_mat, undergrowth_cross, "SubBosqueCapim_B")

func _build_tall_grass_belts() -> void:
	# Capim alto de 1,2 a 1,9 m: geometria real, nao apenas textura no chao.
	var blade := CylinderMesh.new()
	blade.top_radius = 0.012
	blade.bottom_radius = 0.055
	blade.height = 1.55
	blade.radial_segments = 3
	blade.rings = 1
	var patch_positions: Array[Vector3] = [
		Vector3(950, 0, 650), Vector3(-980, 0, 720), Vector3(720, 0, -950),
		Vector3(-760, 0, -820), Vector3(2400, 0, 1700), Vector3(-2600, 0, 1900),
		Vector3(3200, 0, -2400), Vector3(-3500, 0, -2100)
	]
	for patch_index in range(patch_positions.size()):
		var patch := Node3D.new()
		patch.name = "CapimAltoCamuflagem_%02d" % (patch_index + 1)
		patch.position = patch_positions[patch_index]
		patch.add_to_group("sniper_concealment")
		add_child(patch)
		var transforms: Array[Transform3D] = []
		for blade_index in range(620):
			var pos := Vector3(rng.randf_range(-95.0, 95.0), 0.78, rng.randf_range(-95.0, 95.0))
			var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var scale := rng.randf_range(0.72, 1.22)
			transforms.append(Transform3D(rotation.scaled(Vector3(scale, scale, scale)), pos))
		_multimesh(patch, blade, grass_mat, transforms, "FolhasAltas_A")
		var cross_transforms: Array[Transform3D] = []
		for transform in transforms:
			cross_transforms.append(Transform3D(transform.basis.rotated(Vector3.UP, PI * 0.5), transform.origin))
		_multimesh(patch, blade, grass_mat, cross_transforms, "FolhasAltas_B")

func _build_trenches() -> void:
	var trench_sites: Array[Vector3] = [
		Vector3(1350, 0, 980), Vector3(-1450, 0, 1120), Vector3(2100, 0, -1600),
		Vector3(-2250, 0, -1450), Vector3(6200, 0, 4800), Vector3(-7100, 0, 5300),
		Vector3(11200, 0, -8700), Vector3(-13500, 0, -9200), Vector3(18500, 0, 14500),
		Vector3(-22000, 0, 18000), Vector3(28500, 0, -24000), Vector3(-31000, 0, -26000)
	]
	for index in range(trench_sites.size()):
		var trench := Node3D.new()
		trench.name = "Trincheira_%02d" % (index + 1)
		trench.position = trench_sites[index]
		trench.rotation.y = rng.randf_range(-0.5, 0.5)
		trench.add_to_group("battlefield_trench")
		add_child(trench)
		_add_box(trench, Vector3(34, 0.45, 5.5), Vector3(0, -0.1, 0), dirt_mat)
		_add_box(trench, Vector3(34, 1.1, 1.2), Vector3(0, 0.55, -3.0), sandbag_mat)
		_add_box(trench, Vector3(34, 1.1, 1.2), Vector3(0, 0.55, 3.0), sandbag_mat)
		for bag_index in range(16):
			var x := -15.0 + float(bag_index) * 2.0
			_add_box(trench, Vector3(1.8, 0.62, 1.05), Vector3(x, 1.2, -3.0), sandbag_mat)
			_add_box(trench, Vector3(1.8, 0.62, 1.05), Vector3(x, 1.2, 3.0), sandbag_mat)

func _build_supply_points() -> void:
	var categories := ["FUZIL", "SNIPER", "ESPINGARDA", "PISTOLA", "RPG", "LANCA-FOGUETES", "LANCA-MORTEIRO", "GRANADA FUMACA", "MUNICAO", "MANTIMENTOS", "KIT MEDICO"]
	for index in range(LOOT_COUNT):
		var category: String = categories[index % categories.size()]
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(180.0, 34000.0)
		var position := Vector3(cos(angle) * radius, 0.55, sin(angle) * radius)
		_spawn_loot(category, position, index)

func _spawn_loot(category: String, pos: Vector3, index: int) -> void:
	var pickup := Area3D.new()
	pickup.name = "Suprimento_%s_%03d" % [category.replace(" ", "_"), index + 1]
	pickup.position = pos
	pickup.monitoring = true
	pickup.monitorable = true
	pickup.add_to_group("battlefield_loot")
	pickup.set_meta("loot_type", category)
	pickup.set_meta("pickup_id", index + 1)
	add_child(pickup)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.5
	collision.shape = sphere
	pickup.add_child(collision)
	pickup.body_entered.connect(_on_loot_body_entered.bind(pickup))
	if weapon_mats.has(category):
		_add_weapon_display(pickup, category)
	else:
		var crate := MeshInstance3D.new()
		var crate_mesh := BoxMesh.new()
		crate_mesh.size = Vector3(1.1, 0.9, 1.1)
		crate.mesh = crate_mesh
		crate.material_override = crate_mats.get(category, crate_mats["ARMAS"])
		pickup.add_child(crate)
	var label := Label3D.new()
	label.text = category
	label.position.y = 1.1
	label.font_size = 24
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pickup.add_child(label)

func _add_weapon_display(parent: Node3D, weapon_type: String) -> void:
	var weapon := Node3D.new()
	weapon.name = "Modelo_" + weapon_type.replace(" ", "_")
	parent.add_child(weapon)
	var body_mesh: Mesh
	var length := 1.45
	if weapon_type == "PISTOLA":
		length = 0.62
	elif weapon_type == "RPG":
		length = 2.1
	elif weapon_type == "GRANADA FUMACA":
		length = 0.38
		body_mesh = CylinderMesh.new()
	elif weapon_type == "SNIPER":
		length = 1.8
	if body_mesh == null:
		var receiver := BoxMesh.new()
		receiver.size = Vector3(0.16, 0.19, length)
		var receiver_node := MeshInstance3D.new()
		receiver_node.mesh = receiver
		receiver_node.material_override = weapon_mats[weapon_type]
		weapon.add_child(receiver_node)
	if weapon_type != "GRANADA FUMACA":
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.035
		barrel.bottom_radius = 0.045
		barrel.height = length * 0.78
		var barrel_node := MeshInstance3D.new()
		barrel_node.mesh = barrel
		barrel_node.rotation.x = PI * 0.5
		barrel_node.position.z = -length * 0.58
		barrel_node.material_override = weapon_mats[weapon_type]
		weapon.add_child(barrel_node)
	if weapon_type == "SNIPER" or weapon_type == "FUZIL":
		var scope := MeshInstance3D.new()
		var scope_mesh := CylinderMesh.new()
		scope_mesh.top_radius = 0.105
		scope_mesh.bottom_radius = 0.105
		scope_mesh.height = 0.38
		scope.mesh = scope_mesh
		scope.rotation.x = PI * 0.5
		scope.position = Vector3(0, 0.17, -0.05)
		scope.material_override = _material(Color(0.035, 0.045, 0.05), 0.25)
		weapon.add_child(scope)
	if weapon_type == "RPG" or weapon_type == "LANCA-FOGUETES" or weapon_type == "LANCA-MORTEIRO":
		var warhead := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.13
		cone.height = 0.32
		warhead.mesh = cone
		warhead.rotation.x = -PI * 0.5
		warhead.position.z = -length * 0.55
		warhead.material_override = _material(Color(0.58, 0.48, 0.24))
		weapon.add_child(warhead)
	if weapon_type == "GRANADA FUMACA":
		var can := MeshInstance3D.new()
		can.mesh = CylinderMesh.new()
		can.scale = Vector3(0.24, 0.55, 0.24)
		can.material_override = weapon_mats[weapon_type]
		weapon.add_child(can)
	weapon.rotation.y = -0.35

func _build_ice_barriers() -> void:
	var ice := _material(Color(0.48, 0.82, 0.94, 0.78), 0.18)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	ice.metallic = 0.12
	for index in range(6):
		var barrier := Node3D.new()
		barrier.name = "Barreira_Cristalina_%02d" % (index + 1)
		barrier.position = Vector3(-1800.0 + float(index) * 620.0, 0, 2600.0)
		barrier.rotation.y = rng.randf_range(-0.18, 0.18)
		barrier.add_to_group("deployable_cover")
		add_child(barrier)
		for shard in range(7):
			var crystal := MeshInstance3D.new()
			var prism := CylinderMesh.new()
			prism.top_radius = 0.08
			prism.bottom_radius = rng.randf_range(0.42, 0.72)
			prism.height = rng.randf_range(2.8, 4.2)
			prism.radial_segments = 5
			crystal.mesh = prism
			crystal.position = Vector3(-3.0 + float(shard), 1.8, 0)
			crystal.rotation.z = rng.randf_range(-0.12, 0.12)
			crystal.material_override = ice
			barrier.add_child(crystal)
		var collision := StaticBody3D.new()
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(7.0, 3.2, 0.7)
		shape_node.shape = shape
		shape_node.position.y = 1.6
		collision.add_child(shape_node)
		barrier.add_child(collision)

func _on_loot_body_entered(body: Node3D, pickup: Area3D) -> void:
	if not is_instance_valid(pickup) or not is_instance_valid(body):
		return
	if not body.is_in_group("player"):
		return
	var loot_type := str(pickup.get_meta("loot_type", ""))
	var pickup_id := int(pickup.get_meta("pickup_id", -1))
	if loot_type.is_empty() or pickup_id < 0:
		return
	loot_collected.emit(body, loot_type, pickup_id)
	pickup.queue_free()

func _build_airfields() -> void:
	var sites: Array[Vector3] = [
		Vector3(6200, 0, 6200), Vector3(-9200, 0, 7400), Vector3(14500, 0, -11800),
		Vector3(-18500, 0, -14500), Vector3(27500, 0, 22500)
	]
	for index in range(sites.size()):
		var small := index > 0
		var airport := Node3D.new()
		airport.name = "Aeroporto_%02d" % (index + 1)
		airport.position = sites[index]
		airport.add_to_group("battlefield_airport")
		add_child(airport)
		var runway_length := 980.0 if small else 1850.0
		var runway_width := 34.0 if small else 58.0
		_add_box(airport, Vector3(runway_width, 0.22, runway_length), Vector3.ZERO, runway_mat)
		_add_box(airport, Vector3(1.0, 0.04, runway_length - 80.0), Vector3(0, 0.14, 0), _material(Color(0.88, 0.86, 0.72)))
		_add_box(airport, Vector3(95, 12, 58), Vector3(100, 6, -runway_length * 0.32), _material(Color(0.40, 0.43, 0.42)))
		_add_box(airport, Vector3(100, 1.0, 62), Vector3(100, 12.5, -runway_length * 0.32), runway_mat)
		var jet_count := 3 if small else 5
		for jet_index in range(jet_count):
			var jet := _make_jet()
			jet.name = "Jato_%02d_%02d" % [index + 1, jet_index + 1]
			var lane := -1.0 if jet_index % 2 == 0 else 1.0
			jet.position = Vector3(lane * 12.0, 1.2, -runway_length * 0.32 + float(jet_index) * 34.0)
			jet.rotation.y = PI if jet_index % 2 == 1 else 0.0
			airport.add_child(jet)

func _make_jet() -> Node3D:
	var jet := Node3D.new()
	var fuselage := CylinderMesh.new()
	fuselage.top_radius = 0.72
	fuselage.bottom_radius = 0.95
	fuselage.height = 16.0
	var body := MeshInstance3D.new()
	body.mesh = fuselage
	body.rotation.x = PI * 0.5
	body.material_override = jet_mat
	jet.add_child(body)
	var nose := MeshInstance3D.new()
	var nose_mesh := CylinderMesh.new()
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.72
	nose_mesh.height = 4.0
	nose.mesh = nose_mesh
	nose.rotation.x = -PI * 0.5
	nose.position.z = -9.0
	nose.material_override = jet_mat
	jet.add_child(nose)
	_add_box(jet, Vector3(12.0, 0.22, 3.8), Vector3(0, 0, -1.0), jet_mat, Vector3(0, 0, -0.08))
	_add_box(jet, Vector3(4.2, 0.18, 2.5), Vector3(0, 0, 6.5), jet_mat)
	_add_box(jet, Vector3(0.7, 1.15, 2.2), Vector3(0, 0.78, 1.0), jet_glass_mat)
	for side in [-1.0, 1.0]:
		var engine := CylinderMesh.new()
		engine.top_radius = 0.28
		engine.bottom_radius = 0.34
		engine.height = 5.2
		var engine_instance := MeshInstance3D.new()
		engine_instance.mesh = engine
		engine_instance.rotation.x = PI * 0.5
		engine_instance.position = Vector3(side * 1.05, -0.25, 4.5)
		engine_instance.material_override = _material(Color(0.12, 0.14, 0.15), 0.65)
		jet.add_child(engine_instance)
	return jet

func _build_world_edge_markers() -> void:
	var marker_mat := _material(Color(0.42, 0.39, 0.28))
	for edge in [-HALF_WORLD, HALF_WORLD]:
		for offset in [-HALF_WORLD, -HALF_WORLD * 0.5, 0.0, HALF_WORLD * 0.5, HALF_WORLD]:
			_add_box(self, Vector3(8, 24, 8), Vector3(edge, 12, offset), marker_mat)
			_add_box(self, Vector3(8, 24, 8), Vector3(offset, 12, edge), marker_mat)
