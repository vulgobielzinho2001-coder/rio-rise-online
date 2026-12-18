extends Node3D

# Primeira arena compacta: 120 x 120 metros. Expansões futuras serão feitas
# por setores, mantendo o centro e os pontos de interesse já existentes.
const MAP_SIZE := 120.0
const MAP_HALF := MAP_SIZE * 0.5
const GROUND_Y := -0.1

var player: CharacterBody3D
var map_camera: Camera3D
var status_label: Label
var parachute_button: Button
var timer_label: Label
var result_button: Button
var elapsed := 0.0
var landed := false
var zone_radius := 48.0
var portal_node: MeshInstance3D

var mats: Dictionary = {}
var movement_controls: Control
var movement_input := Vector2.ZERO
var sprint_held := false
var jump_requested := false
var match_active := false

func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_make_materials()
	_build_arena()
	_build_hud()
	_run_portal_sequence()

func _process(delta: float) -> void:
	if player != null and map_camera != null:
		var camera_offset := Vector3(0.0, 5.2, 8.4) if landed else Vector3(0.0, 10.0, 16.0)
		var target := player.global_position + camera_offset
		map_camera.global_position = map_camera.global_position.lerp(target, minf(1.0, delta * 5.0))
		map_camera.look_at(player.global_position + Vector3(0.0, 1.05, 0.0), Vector3.UP)

func _make_materials() -> void:
	mats["grass"] = _mat(Color(0.19, 0.34, 0.19), 1.0)
	mats["grass_light"] = _mat(Color(0.27, 0.42, 0.22), 1.0)
	mats["road"] = _mat(Color(0.105, 0.12, 0.13), 0.96)
	mats["road_line"] = _mat(Color(0.82, 0.76, 0.54), 0.9)
	mats["concrete"] = _mat(Color(0.48, 0.49, 0.45), 0.95)
	mats["roof"] = _mat(Color(0.22, 0.25, 0.27), 0.95)
	mats["house_a"] = _mat(Color(0.72, 0.58, 0.39), 0.92)
	mats["house_b"] = _mat(Color(0.58, 0.66, 0.68), 0.92)
	mats["house_c"] = _mat(Color(0.68, 0.43, 0.31), 0.92)
	mats["blue"] = _mat(Color(0.12, 0.35, 0.52), 0.82)
	mats["water"] = _mat(Color(0.035, 0.19, 0.28), 0.3)
	mats["bark"] = _mat(Color(0.25, 0.16, 0.095), 1.0)
	mats["leaves"] = _mat(Color(0.12, 0.29, 0.14), 1.0)
	mats["leaves_light"] = _mat(Color(0.2, 0.38, 0.17), 1.0)
	mats["stone"] = _mat(Color(0.32, 0.35, 0.34), 1.0)

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _build_arena() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.36, 0.58, 0.72)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.82
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	map_camera = Camera3D.new()
	map_camera.position = Vector3(0.0, 24.0, 38.0)
	map_camera.fov = 70.0
	add_child(map_camera)
	map_camera.look_at(Vector3.ZERO, Vector3.UP)
	map_camera.current = true

	_build_terrain()
	_build_roads()
	_build_pois()
	_build_nature()
	_build_map_edge()
	_build_portal()

func _build_terrain() -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "ArenaGroundCollision"
	ground_body.position.y = -0.6
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(MAP_SIZE, 1.0, MAP_SIZE)
	ground_shape.shape = ground_box
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	_add_box(Vector3(0.0, GROUND_Y, 0.0), Vector3(MAP_SIZE, 0.25, MAP_SIZE), mats["grass"], "TerrainBase")
	_add_box(Vector3(0.0, -0.02, 0.0), Vector3(116.0, 0.035, 116.0), mats["grass_light"], "Grassland")

	# Lagoa rasa no canto sudoeste para dar identidade visual ao terreno.
	var lake := MeshInstance3D.new()
	var lake_mesh := CylinderMesh.new()
	lake_mesh.top_radius = 10.0
	lake_mesh.bottom_radius = 10.0
	lake_mesh.height = 0.12
	lake_mesh.radial_segments = 40
	lake.mesh = lake_mesh
	lake.position = Vector3(-39.0, 0.015, 37.0)
	lake.material_override = mats["water"]
	add_child(lake)
	_add_box(Vector3(-39.0, 0.0, 26.0), Vector3(21.0, 0.06, 2.0), mats["stone"], "LakeBank")
	_add_box(Vector3(-50.0, 0.0, 37.0), Vector3(2.0, 0.06, 20.0), mats["stone"], "LakeBank")

func _build_roads() -> void:
	# Duas vias principais e ruas menores ligando todos os pontos de interesse.
	_add_box(Vector3(0.0, 0.035, 0.0), Vector3(8.0, 0.07, 112.0), mats["road"], "MainRoadNorthSouth")
	_add_box(Vector3(0.0, 0.04, 0.0), Vector3(112.0, 0.075, 8.0), mats["road"], "MainRoadEastWest")
	_add_box(Vector3(-25.0, 0.03, -22.0), Vector3(4.5, 0.06, 44.0), mats["road"], "VillageStreet")
	_add_box(Vector3(26.0, 0.03, 22.0), Vector3(4.5, 0.06, 42.0), mats["road"], "WarehouseStreet")
	for x in range(-48, 49, 12):
		if absf(float(x)) > 6.0:
			_add_box(Vector3(float(x), 0.078, 0.0), Vector3(3.2, 0.012, 0.12), mats["road_line"], "RoadMarking")
	for z in range(-48, 49, 12):
		if absf(float(z)) > 6.0:
			_add_box(Vector3(0.0, 0.08, float(z)), Vector3(0.12, 0.012, 3.2), mats["road_line"], "RoadMarking")

func _build_pois() -> void:
	# Vila central: casas pequenas, praça e um prédio de serviços.
	_add_building(Vector3(-20.0, 0.0, -18.0), Vector3(8.0, 4.0, 7.0), mats["house_a"], "VILA CENTRAL")
	_add_building(Vector3(-31.0, 0.0, -17.0), Vector3(7.0, 3.5, 6.0), mats["house_b"], "CASA")
	_add_building(Vector3(-20.0, 0.0, -30.0), Vector3(7.0, 3.8, 6.0), mats["house_c"], "CASA")
	_add_building(Vector3(-32.0, 0.0, -29.0), Vector3(8.0, 4.2, 7.0), mats["house_a"], "CASA")
	_add_box(Vector3(-25.0, 0.08, -8.0), Vector3(15.0, 0.12, 12.0), mats["concrete"], "VillageSquare")
	_add_label("VILA CENTRAL", Vector3(-25.0, 4.5, -18.0))

	# Galpão industrial no lado leste.
	_add_building(Vector3(29.0, 0.0, -25.0), Vector3(18.0, 7.0, 14.0), mats["blue"], "GALPAO")
	_add_box(Vector3(29.0, 7.08, -25.0), Vector3(19.0, 0.35, 15.0), mats["roof"], "WarehouseRoof")
	_add_label("GALPAO", Vector3(29.0, 8.5, -25.0))

	# Fazenda compacta no sul, com celeiro e pequenos canteiros.
	_add_building(Vector3(25.0, 0.0, 36.0), Vector3(12.0, 4.5, 9.0), mats["house_c"], "FAZENDA")
	for i in range(3):
		_add_box(Vector3(14.0 + float(i) * 8.0, 0.09, 47.0), Vector3(5.0, 0.12, 2.2), mats["grass_light"], "FarmPlot")
	_add_label("FAZENDA", Vector3(25.0, 5.8, 36.0))

	# Mirante em uma elevação no noroeste.
	_add_box(Vector3(-39.0, 1.0, -39.0), Vector3(18.0, 2.0, 16.0), mats["stone"], "LookoutHill")
	_add_building(Vector3(-39.0, 2.0, -39.0), Vector3(6.0, 3.0, 5.0), mats["house_b"], "MIRANTE")
	_add_label("MIRANTE", Vector3(-39.0, 6.0, -39.0))

	# Pequeno posto de apoio e área aberta no centro do mapa.
	_add_building(Vector3(17.0, 0.0, 12.0), Vector3(9.0, 4.0, 8.0), mats["house_b"], "POSTO")
	_add_label("POSTO", Vector3(17.0, 5.0, 12.0))
	_add_box(Vector3(0.0, 0.08, 0.0), Vector3(13.0, 0.12, 13.0), mats["concrete"], "CentralLandingPad")
	_add_label("PONTO DE CHEGADA", Vector3(0.0, 0.6, 7.5))

func _build_nature() -> void:
	# Árvores simples e leves, concentradas nas bordas e entre as áreas.
	var tree_positions: Array[Vector2] = [
		Vector2(-49, -8), Vector2(-48, 8), Vector2(-46, 23), Vector2(-44, 48),
		Vector2(-30, 49), Vector2(-12, 49), Vector2(10, 49), Vector2(34, 48),
		Vector2(49, 38), Vector2(48, 18), Vector2(49, -8), Vector2(47, -40),
		Vector2(32, -48), Vector2(10, -49), Vector2(-12, -48), Vector2(-34, -47),
		Vector2(-48, -36), Vector2(-46, -20), Vector2(39, 5), Vector2(-39, 8),
		Vector2(39, 28), Vector2(-8, 35), Vector2(7, -35), Vector2(-12, 20)
	]
	for p in tree_positions:
		_add_tree(Vector3(p.x, 0.0, p.y))

func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.27
	trunk_mesh.height = 2.0
	trunk.mesh = trunk_mesh
	trunk.position = pos + Vector3(0.0, 1.0, 0.0)
	trunk.material_override = mats["bark"]
	add_child(trunk)

	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.25
	crown_mesh.height = 2.1
	crown_mesh.radial_segments = 10
	crown_mesh.rings = 6
	crown.mesh = crown_mesh
	crown.position = pos + Vector3(0.0, 2.35, 0.0)
	crown.material_override = mats["leaves"] if int(absf(pos.x + pos.z)) % 2 == 0 else mats["leaves_light"]
	add_child(crown)

func _build_map_edge() -> void:
	# Água externa e paredões baixos tornam os limites da primeira ilha visíveis.
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(210.0, 210.0)
	water.mesh = water_mesh
	water.position.y = -1.1
	water.material_override = mats["water"]
	add_child(water)

	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 60.0, 1.3, 0.0), Vector3(2.0, 3.0, 120.0), mats["stone"], "IslandCliff")
		_add_box(Vector3(0.0, 1.3, side * 60.0), Vector3(120.0, 3.0, 2.0), mats["stone"], "IslandCliff")

func _build_portal() -> void:
	portal_node = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 2.0
	ring.outer_radius = 2.28
	ring.rings = 32
	ring.ring_segments = 10
	portal_node.mesh = ring
	portal_node.position = Vector3(0.0, 2.6, -8.0)
	portal_node.rotation_degrees.x = 90.0
	var portal_material := StandardMaterial3D.new()
	portal_material.albedo_color = Color(0.12, 0.65, 1.0)
	portal_material.emission_enabled = true
	portal_material.emission = Color(0.08, 0.4, 1.0)
	portal_material.emission_energy_multiplier = 1.6
	portal_node.material_override = portal_material
	portal_node.name = "ArrivalPortal"
	portal_node.visible = false
	add_child(portal_node)

func _add_box(pos: Vector3, size: Vector3, material: Material, node_name: String) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	mesh_instance.name = node_name
	add_child(mesh_instance)
	return mesh_instance

func _add_building(pos: Vector3, size: Vector3, material: Material, sign_text: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	body.name = sign_text.replace(" ", "") + "Building"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

	_add_box(body.position, size, material, body.name + "Visual")
	_add_box(body.position + Vector3(0.0, size.y * 0.5 + 0.16, 0.0), Vector3(size.x + 0.35, 0.32, size.z + 0.35), mats["roof"], body.name + "Roof")
	_add_box(body.position + Vector3(0.0, 1.15, size.z * 0.5 + 0.025), Vector3(minf(size.x * 0.42, 3.0), 1.25, 0.06), mats["blue"], body.name + "FrontWindow")

func _add_label(value: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = value
	label.position = pos
	label.font_size = 30
	label.outline_size = 5
	label.modulate = Color(0.95, 0.98, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.visibility_range_end = 75.0
	add_child(label)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	status_label = Label.new()
	status_label.position = Vector2(30, 24)
	status_label.size = Vector2(700, 44)
	status_label.add_theme_font_size_override("font_size", 25)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(status_label)

	timer_label = Label.new()
	timer_label.position = Vector2(1050, 25)
	timer_label.size = Vector2(190, 40)
	timer_label.text = "00:00"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.add_theme_font_size_override("font_size", 25)
	timer_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(timer_label)

	var map_label := Label.new()
	map_label.position = Vector2(30, 76)
	map_label.size = Vector2(350, 28)
	map_label.text = "ARENA INICIAL  •  120 x 120 m"
	map_label.add_theme_font_size_override("font_size", 16)
	map_label.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
	root.add_child(map_label)

	parachute_button = Button.new()
	parachute_button.text = "ABRIR PARAQUEDAS"
	parachute_button.position = Vector2(930, 585)
	parachute_button.size = Vector2(300, 76)
	parachute_button.add_theme_font_size_override("font_size", 20)
	parachute_button.visible = false
	parachute_button.pressed.connect(_open_parachute)
	root.add_child(parachute_button)

	result_button = Button.new()
	result_button.text = "VOLTAR AO LOBBY"
	result_button.position = Vector2(470, 520)
	result_button.size = Vector2(340, 76)
	result_button.add_theme_font_size_override("font_size", 22)
	result_button.visible = false
	result_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	root.add_child(result_button)

	var back_button := Button.new()
	back_button.text = "VOLTAR AO LOBBY"
	back_button.position = Vector2(30, 640)
	back_button.size = Vector2(190, 52)
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	root.add_child(back_button)
	_build_mobile_controls(root)

func _build_mobile_controls(root: Control) -> void:
	movement_controls = Control.new()
	movement_controls.name = "MobileMovementControls"
	movement_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	movement_controls.visible = false
	root.add_child(movement_controls)
	_make_hold_button(movement_controls, "▲", Rect2(104, 490, 72, 64), Vector2(0.0, 1.0))
	_make_hold_button(movement_controls, "◀", Rect2(30, 556, 72, 64), Vector2(-1.0, 0.0))
	_make_hold_button(movement_controls, "▼", Rect2(104, 556, 72, 64), Vector2(0.0, -1.0))
	_make_hold_button(movement_controls, "▶", Rect2(178, 556, 72, 64), Vector2(1.0, 0.0))
	var sprint_button := _make_action_button(movement_controls, "CORRER", Rect2(1090, 468, 150, 64), Color(0.04, 0.34, 0.52))
	sprint_button.button_down.connect(func(): sprint_held = true)
	sprint_button.button_up.connect(func(): sprint_held = false)
	var jump_button := _make_action_button(movement_controls, "PULAR", Rect2(1090, 548, 150, 76), Color(0.03, 0.48, 0.62))
	jump_button.button_down.connect(func(): jump_requested = true)

func _make_hold_button(parent: Control, caption: String, rect: Rect2, direction: Vector2) -> Button:
	var item := _make_action_button(parent, caption, rect, Color(0.025, 0.12, 0.2, 0.88))
	item.button_down.connect(func(): movement_input = direction)
	item.button_up.connect(func(): movement_input = Vector2.ZERO)
	return item

func _make_action_button(parent: Control, caption: String, rect: Rect2, tint: Color) -> Button:
	var item := Button.new()
	item.text = caption
	item.position = rect.position
	item.size = rect.size
	item.add_theme_font_size_override("font_size", 22)
	item.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color(0.12, 0.78, 0.94, 0.9)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	item.add_theme_stylebox_override("normal", style)
	item.add_theme_stylebox_override("hover", style)
	item.add_theme_stylebox_override("pressed", style)
	parent.add_child(item)
	return item

func _run_portal_sequence() -> void:
	for count in range(5, 0, -1):
		status_label.text = "PORTAL DE ENTRADA  •  %02d" % count
		await get_tree().create_timer(1.0).timeout
	portal_node.visible = true
	portal_node.scale = Vector3.ONE * 0.08
	var portal_tween := create_tween()
	portal_tween.set_parallel(true)
	portal_tween.tween_property(portal_node, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	portal_tween.tween_property(portal_node, "rotation_degrees:z", 360.0, 1.0)
	status_label.text = "PORTAL ABERTO  •  PREPARE-SE"
	await get_tree().create_timer(1.4).timeout
	_spawn_player()

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "LocalPlayer"
	# O operador surge alinhado ao centro do portal e cai de uma altura
	# maior para dar tempo real de tocar no botão do paraquedas.
	player.position = Vector3(0.0, 90.0, -8.0)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.8
	collision.shape = capsule_shape
	player.add_child(collision)

	var operator_script := load("res://scripts/operator_visual.gd") as Script
	var operator := Node3D.new()
	operator.name = "VayronOperator3D"
	operator.set_script(operator_script)
	player.add_child(operator)
	add_child(player)
	# Reposiciona a câmera junto com o jogador antes do primeiro frame da queda.
	# Evita que ela fique no chão olhando para o céu enquanto tenta alcançar o spawn.
	map_camera.global_position = player.global_position + Vector3(0.0, 10.0, 16.0)
	map_camera.look_at(player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	parachute_button.visible = true
	status_label.text = "QUEDA LIVRE  •  TOQUE PARA ABRIR O PARAQUEDAS"

func _open_parachute() -> void:
	if player == null or player.get_meta("parachute_open", false):
		return
	player.set_meta("parachute_open", true)
	parachute_button.text = "PARAQUEDAS ABERTO"
	parachute_button.disabled = true
	status_label.text = "DESCIDA CONTROLADA"

func _physics_process(delta: float) -> void:
	if player == null:
		return
	if not landed:
		if player.get_meta("parachute_open", false):
			player.velocity.y = maxf(player.velocity.y, -4.5)
		else:
			player.velocity.y -= 18.0 * delta
		player.move_and_slide()
		if player.is_on_floor():
			landed = true
			parachute_button.visible = false
			if player.get_meta("parachute_open", false):
				match_active = true
				movement_controls.visible = true
				status_label.text = "TREINO LOCAL  •  USE OS CONTROLES PARA SE MOVER"
			else:
				player.velocity = Vector3.ZERO
				status_label.text = "ELIMINADO  •  PARAQUEDAS NÃO FOI ABERTO"
				result_button.visible = true
	elif match_active:
		elapsed += delta
		timer_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
		var forward := -map_camera.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := map_camera.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		var direction := right * movement_input.x + forward * movement_input.y
		if direction.length() > 1.0:
			direction = direction.normalized()
		var move_speed := 7.2 if sprint_held else 4.8
		player.velocity.x = direction.x * move_speed
		player.velocity.z = direction.z * move_speed
		if player.is_on_floor():
			if jump_requested:
				player.velocity.y = 5.0
			else:
				player.velocity.y = 0.0
		else:
			player.velocity.y -= 18.0 * delta
		jump_requested = false
		player.move_and_slide()
		if direction.length() > 0.08:
			player.rotation.y = atan2(-direction.x, -direction.z)
		var player_flat := Vector2(player.global_position.x, player.global_position.z)
		if player_flat.length() > zone_radius:
			status_label.text = "VOLTE PARA A ÁREA SEGURA"
		else:
			status_label.text = "TREINO LOCAL  •  EXPLORE A ARENA"
