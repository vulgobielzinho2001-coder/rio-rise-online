extends Node3D

const MATCH_SCENE := "res://scenes/match.tscn"

var selected_mode := "SOLO"
var mode_buttons: Dictionary = {}

func _ready() -> void:
	_build_stage()
	_build_interface()

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.04, 0.09)
	environment.ambient_light_color = Color(0.55, 0.62, 0.82)
	environment.ambient_light_energy = 0.75
	world.environment = environment
	add_child(world)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	key_light.light_energy = 1.6
	key_light.shadow_enabled = true
	add_child(key_light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(2.5, 3.0, 3.0)
	fill.light_color = Color(0.15, 0.55, 1.0)
	fill.light_energy = 2.2
	fill.omni_range = 9.0
	add_child(fill)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 2.25, 8.2)
	camera.fov = 43.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.15, 0.0), Vector3.UP)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	floor_mesh.mesh = plane
	floor_mesh.position.y = -0.08
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.035, 0.055, 0.105)
	floor_material.roughness = 0.82
	floor_mesh.material_override = floor_material
	add_child(floor_mesh)

	var stage := MeshInstance3D.new()
	var stage_mesh := CylinderMesh.new()
	stage_mesh.top_radius = 1.65
	stage_mesh.bottom_radius = 1.9
	stage_mesh.height = 0.22
	stage.mesh = stage_mesh
	stage.position = Vector3(0.0, 0.05, 0.0)
	var stage_material := StandardMaterial3D.new()
	stage_material.albedo_color = Color(0.055, 0.12, 0.22)
	stage_material.metallic = 0.48
	stage_material.roughness = 0.38
	stage.material_override = stage_material
	add_child(stage)

	_create_avatar()

func _create_avatar() -> void:
	var avatar := Node3D.new()
	avatar.name = "LobbyAvatarPreview"
	avatar.position = Vector3(0.0, 0.18, 0.0)
	add_child(avatar)

	_add_avatar_part(avatar, CapsuleMesh.new(), Vector3(0.0, 1.02, 0.0), Vector3(0.62, 0.9, 0.38), Color(0.12, 0.42, 0.78))
	_add_avatar_part(avatar, SphereMesh.new(), Vector3(0.0, 1.78, 0.0), Vector3(0.42, 0.42, 0.42), Color(0.72, 0.53, 0.39))
	_add_avatar_part(avatar, CapsuleMesh.new(), Vector3(-0.22, 0.28, 0.0), Vector3(0.22, 0.68, 0.25), Color(0.055, 0.075, 0.12))
	_add_avatar_part(avatar, CapsuleMesh.new(), Vector3(0.22, 0.28, 0.0), Vector3(0.22, 0.68, 0.25), Color(0.055, 0.075, 0.12))
	_add_avatar_part(avatar, CapsuleMesh.new(), Vector3(-0.43, 1.04, 0.0), Vector3(0.2, 0.68, 0.22), Color(0.72, 0.53, 0.39))
	_add_avatar_part(avatar, CapsuleMesh.new(), Vector3(0.43, 1.04, 0.0), Vector3(0.2, 0.68, 0.22), Color(0.72, 0.53, 0.39))

func _add_avatar_part(parent: Node3D, mesh: Mesh, at: Vector3, scale_value: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.scale = scale_value
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.62
	part.material_override = material
	parent.add_child(part)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	_panel(root, Vector2(0, 0), Vector2(1280, 76), Color(0.018, 0.028, 0.065, 0.94))
	_label(root, "VAYRON", Vector2(30, 13), Vector2(190, 32), 27, Color(0.95, 0.97, 1.0), true)
	_label(root, "ROYALE", Vector2(31, 43), Vector2(150, 18), 13, Color(0.18, 0.72, 1.0), true)
	_label(root, "JOGADOR  |  NÍVEL 1", Vector2(245, 23), Vector2(230, 28), 17, Color(0.8, 0.86, 0.98))
	_label(root, "0 COINS", Vector2(1000, 24), Vector2(105, 28), 16, Color(0.98, 0.82, 0.35), true)
	_label(root, "0 CRISTAIS", Vector2(1110, 24), Vector2(145, 28), 16, Color(0.35, 0.82, 1.0), true)

	_panel(root, Vector2(28, 112), Vector2(205, 300), Color(0.025, 0.045, 0.09, 0.88))
	_label(root, "CENTRAL", Vector2(48, 132), Vector2(150, 24), 17, Color(0.35, 0.78, 1.0), true)
	_label(root, "PERSONAGEM", Vector2(48, 184), Vector2(160, 25), 15, Color.WHITE)
	_label(root, "COFRE", Vector2(48, 228), Vector2(150, 25), 15, Color(0.72, 0.79, 0.91))
	_label(root, "PASSE", Vector2(48, 272), Vector2(150, 25), 15, Color(0.72, 0.79, 0.91))
	_label(root, "MISSÕES", Vector2(48, 316), Vector2(150, 25), 15, Color(0.72, 0.79, 0.91))
	_label(root, "TEMPORADA 01", Vector2(48, 365), Vector2(160, 22), 13, Color(0.25, 0.7, 1.0), true)

	_panel(root, Vector2(1010, 112), Vector2(242, 300), Color(0.025, 0.045, 0.09, 0.88))
	_label(root, "DESTAQUE", Vector2(1032, 132), Vector2(190, 25), 17, Color(0.35, 0.78, 1.0), true)
	_label(root, "NOVA TEMPORADA", Vector2(1032, 190), Vector2(205, 26), 16, Color.WHITE, true)
	_label(root, "Prepare sua equipe.\nEntre na arena.\nSeja o último a ficar.", Vector2(1032, 229), Vector2(205, 100), 15, Color(0.72, 0.8, 0.94))
	_label(root, "TREINO LOCAL DISPONÍVEL", Vector2(1032, 360), Vector2(205, 30), 12, Color(0.35, 0.9, 0.65), true)

	_panel(root, Vector2(260, 505), Vector2(760, 183), Color(0.018, 0.03, 0.075, 0.94))
	_label(root, "SELECIONE O MODO", Vector2(286, 520), Vector2(260, 25), 16, Color(0.82, 0.88, 1.0), true)
	_add_mode_button(root, "SOLO", Vector2(286, 560), Vector2(150, 48))
	_add_mode_button(root, "DUPLA", Vector2(450, 560), Vector2(150, 48))
	_add_mode_button(root, "SQUAD", Vector2(614, 560), Vector2(150, 48))
	_refresh_mode_buttons()
	_button(root, "JOGAR TREINO", Vector2(790, 552), Vector2(205, 62), Color(0.08, 0.58, 0.95), _start_training)
	_label(root, "ONLINE: AINDA NÃO DISPONÍVEL  •  SEM FALSOS JOGADORES", Vector2(286, 638), Vector2(680, 22), 12, Color(0.56, 0.66, 0.82))

	_label(root, "AVATAR DE PRÉVIA", Vector2(505, 90), Vector2(270, 24), 13, Color(0.46, 0.67, 0.9), true)

func _panel(parent: Control, at: Vector2, dimensions: Vector2, tint: Color) -> void:
	var panel := Panel.new()
	panel.position = at
	panel.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_color = Color(0.12, 0.32, 0.55, 0.65)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

func _label(parent: Control, value: String, at: Vector2, dimensions: Vector2, font_size: int, tint: Color, bold := false) -> Label:
	var item := Label.new()
	item.text = value
	item.position = at
	item.size = dimensions
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	if bold:
		item.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		item.add_theme_constant_override("shadow_offset_x", 1)
		item.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(item)
	return item

func _button(parent: Control, caption: String, at: Vector2, dimensions: Vector2, tint: Color, callback: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.position = at
	item.size = dimensions
	item.add_theme_font_size_override("font_size", 17)
	item.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10
	item.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = tint.lightened(0.16)
	item.add_theme_stylebox_override("hover", hover)
	item.add_theme_stylebox_override("pressed", hover)
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func _add_mode_button(parent: Control, mode: String, at: Vector2, dimensions: Vector2) -> void:
	mode_buttons[mode] = _button(parent, mode, at, dimensions, Color(0.075, 0.12, 0.2), _select_mode.bind(mode))

func _select_mode(mode: String) -> void:
	selected_mode = mode
	_refresh_mode_buttons()

func _refresh_mode_buttons() -> void:
	for mode in mode_buttons:
		var item: Button = mode_buttons[mode]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.48, 0.76) if mode == selected_mode else Color(0.075, 0.12, 0.2)
		style.corner_radius_top_left = 9
		style.corner_radius_top_right = 9
		style.corner_radius_bottom_left = 9
		style.corner_radius_bottom_right = 9
		item.add_theme_stylebox_override("normal", style)

func _start_training() -> void:
	var session := {"mode": selected_mode, "session_type": "LOCAL_TRAINING"}
	var tree := get_tree()
	tree.set_meta("vayron_session", session)
	tree.change_scene_to_file(MATCH_SCENE)
