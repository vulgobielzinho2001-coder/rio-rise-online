extends Node3D

const MATCH_SCENE := "res://scenes/match.tscn"
const SCREEN_SIZE := Vector2(1280.0, 720.0)

var selected_mode := "SOLO"
var mode_buttons: Dictionary = {}
var avatar_root: Node3D
var avatar_torso: Node3D
var avatar_arm_left: Node3D
var avatar_arm_right: Node3D
var stage_time := 0.0
var status_text: Label
var play_button: Button
var entry_overlay: ColorRect
var lobby_ui_layer: CanvasLayer
var is_queueing := false

const COLOR_BG := Color(0.012, 0.022, 0.052)
const COLOR_PANEL := Color(0.018, 0.035, 0.075, 0.94)
const COLOR_BLUE := Color(0.08, 0.62, 1.0)
const COLOR_CYAN := Color(0.12, 0.9, 1.0)
const COLOR_TEXT := Color(0.91, 0.95, 1.0)
const COLOR_MUTED := Color(0.52, 0.64, 0.79)


# Interface principal desenhada para tela horizontal de celular.
func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	_build_lobby_world()
	_build_interface()
	_run_lobby_entry_countdown()

func _process(delta: float) -> void:
	stage_time += delta
	if avatar_root != null:
		avatar_root.rotation.y = sin(stage_time * 0.32) * 0.12
		avatar_root.position.y = 0.18 + sin(stage_time * 1.5) * 0.025
	if avatar_torso != null:
		avatar_torso.rotation.z = sin(stage_time * 1.1) * 0.012
	if avatar_arm_left != null:
		avatar_arm_left.rotation.z = -0.035 + sin(stage_time * 1.2) * 0.018
	if avatar_arm_right != null:
		avatar_arm_right.rotation.z = 0.035 - sin(stage_time * 1.2) * 0.018

func _build_lobby_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.018, 0.035, 0.085)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.43, 0.57, 0.78)
	environment.ambient_light_energy = 0.82
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.42
	environment.glow_strength = 0.72
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.08, 0.18, 0.32)
	environment.fog_density = 0.012
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32.0, -28.0, 0.0)
	sun.light_color = Color(0.62, 0.76, 1.0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)

	var key_light := OmniLight3D.new()
	key_light.position = Vector3(0.0, 4.0, 1.0)
	key_light.light_color = COLOR_CYAN
	key_light.light_energy = 2.0
	key_light.omni_range = 10.0
	add_child(key_light)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 2.9, 9.7)
	camera.fov = 42.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.55, -0.4), Vector3.UP)

	_build_lobby_floor()
	_build_skyline()
	_build_lobby_details()
	_build_portal_arch()
	_build_character_preview()

func _build_lobby_floor() -> void:
	_add_box(Vector3(0.0, -0.22, -2.0), Vector3(48.0, 0.4, 42.0), Color(0.018, 0.035, 0.068), 0.82, 0.18)
	_add_box(Vector3(0.0, -0.015, -0.2), Vector3(15.0, 0.025, 13.0), Color(0.025, 0.065, 0.105), 0.68, 0.32)

	var platform := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 2.35
	cylinder.bottom_radius = 2.55
	cylinder.height = 0.28
	cylinder.radial_segments = 64
	platform.mesh = cylinder
	platform.position = Vector3(0.0, 0.12, -0.35)
	platform.material_override = _material(Color(0.035, 0.095, 0.16), 0.48, 0.55)
	add_child(platform)

	for radius in [2.0, 2.22, 2.48]:
		var ring_node := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = radius
		ring.outer_radius = radius + 0.025
		ring.rings = 64
		ring_node.mesh = ring
		ring_node.position = Vector3(0.0, 0.29 + float(radius - 2.0) * 0.12, -0.35)
		ring_node.material_override = _glow_material(COLOR_CYAN if radius == 2.22 else COLOR_BLUE, 1.5)
		add_child(ring_node)

	for i in range(18):
		var x := -8.0 + float(i) * 0.94
		_add_box(Vector3(x, 0.006, 4.0), Vector3(0.018, 0.012, 6.5), Color(0.04, 0.22, 0.34), 0.8, 0.15)

	for i in range(13):
		var z := -5.0 + float(i) * 0.72
		_add_box(Vector3(-6.5, 0.008, z), Vector3(3.0, 0.012, 0.014), Color(0.035, 0.16, 0.27), 0.8, 0.1)
		_add_box(Vector3(6.5, 0.008, z), Vector3(3.0, 0.012, 0.014), Color(0.035, 0.16, 0.27), 0.8, 0.1)

func _build_skyline() -> void:
	var palette: Array[Color] = [
		Color(0.025, 0.055, 0.105),
		Color(0.035, 0.075, 0.13),
		Color(0.045, 0.09, 0.15),
		Color(0.025, 0.065, 0.12)
	]
	for i in range(28):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (5.8 + float(i % 7) * 1.25)
		var z := -9.0 - float(i % 5) * 2.1
		var height := 3.5 + float((i * 7) % 9) * 0.72
		var width := 0.75 + float(i % 3) * 0.42
		var building := _add_box(Vector3(x, height * 0.5 - 0.1, z), Vector3(width, height, 0.75 + float(i % 4) * 0.3), palette[i % palette.size()], 0.92, 0.12)
		building.name = "LobbySkylineBuilding"
		for floor_index in range(1, 4):
			var window_y := 0.4 + float(floor_index) * height / 4.0
			_add_box(Vector3(x, window_y, z + 0.39), Vector3(width * 0.58, 0.045, 0.018), Color(0.08, 0.32, 0.5), 0.38, 0.5)

	for side in [-1.0, 1.0]:
		var pillar := _add_box(Vector3(side * 4.4, 2.25, -2.8), Vector3(0.18, 4.5, 0.22), Color(0.035, 0.12, 0.2), 0.42, 0.5)
		pillar.name = "NeonLobbyPillar"
		var light_strip := _add_box(Vector3(side * 4.4, 2.25, -2.67), Vector3(0.035, 4.0, 0.025), COLOR_CYAN, 0.3, 0.4)
		light_strip.material_override = _glow_material(COLOR_CYAN, 1.3)

func _build_lobby_details() -> void:
	# Camadas arquitetônicas e painéis de luz para dar profundidade ao cenário.
	_add_box(Vector3(0.0, 5.15, -3.25), Vector3(10.8, 0.22, 0.32), Color(0.025, 0.07, 0.13), 0.38, 0.62)
	var overhead_line := _add_box(Vector3(0.0, 5.03, -3.05), Vector3(9.8, 0.035, 0.035), COLOR_CYAN, 0.3, 0.4)
	overhead_line.material_override = _glow_material(COLOR_CYAN, 1.7)

	for side in [-1.0, 1.0]:
		var screen_x := side * 5.25
		_add_box(Vector3(screen_x, 2.15, -1.65), Vector3(1.65, 2.75, 0.18), Color(0.012, 0.028, 0.055), 0.3, 0.7)
		var screen_face := _add_box(Vector3(screen_x, 2.18, -1.535), Vector3(1.42, 2.42, 0.035), Color(0.018, 0.09, 0.15), 0.28, 0.42)
		for line_index in range(4):
			var line_y := 1.35 + float(line_index) * 0.48
			var accent_color := COLOR_CYAN if line_index == 0 else Color(0.08, 0.3, 0.48)
			var accent := _add_box(Vector3(screen_x, line_y, -1.505), Vector3(0.98 if line_index == 0 else 0.72, 0.035, 0.018), accent_color, 0.25, 0.3)
			accent.material_override = _glow_material(accent_color, 0.9)
		var support := _add_box(Vector3(screen_x, 0.45, -1.65), Vector3(0.12, 0.8, 0.14), Color(0.035, 0.08, 0.13), 0.42, 0.65)

	for side in [-1.0, 1.0]:
		var beacon := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.16
		cylinder.bottom_radius = 0.28
		cylinder.height = 2.8
		cylinder.radial_segments = 16
		beacon.mesh = cylinder
		beacon.position = Vector3(side * 7.1, 1.4, -4.0)
		beacon.material_override = _material(Color(0.025, 0.07, 0.12), 0.38, 0.7)
		add_child(beacon)
		var beacon_light := _add_box(Vector3(side * 7.1, 1.55, -3.82), Vector3(0.045, 2.1, 0.035), COLOR_BLUE, 0.25, 0.4)
		beacon_light.material_override = _glow_material(COLOR_BLUE, 1.5)

	for radius in [3.05, 3.22]:
		var floor_ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius
		torus.outer_radius = radius + 0.018
		torus.rings = 48
		floor_ring.mesh = torus
		floor_ring.position = Vector3(0.0, 0.035, -0.35)
		floor_ring.material_override = _glow_material(COLOR_BLUE if radius < 3.1 else COLOR_CYAN, 0.7)
		add_child(floor_ring)

func _build_portal_arch() -> void:
	for side in [-1.0, 1.0]:
		var post := _add_box(Vector3(side * 2.8, 2.0, -3.8), Vector3(0.16, 4.0, 0.18), Color(0.035, 0.09, 0.17), 0.42, 0.65)
		post.material_override = _material(Color(0.035, 0.09, 0.17), 0.42, 0.65)
	var top := _add_box(Vector3(0.0, 4.0, -3.8), Vector3(5.75, 0.18, 0.2), Color(0.035, 0.09, 0.17), 0.42, 0.65)
	top.name = "PortalArchTop"
	for x in [-2.8, 2.8]:
		var strip := _add_box(Vector3(x, 2.0, -3.68), Vector3(0.045, 3.7, 0.035), COLOR_BLUE, 0.3, 0.4)
		strip.material_override = _glow_material(COLOR_BLUE, 2.0)
	var top_strip := _add_box(Vector3(0.0, 4.0, -3.67), Vector3(5.6, 0.04, 0.035), COLOR_CYAN, 0.3, 0.4)
	top_strip.material_override = _glow_material(COLOR_CYAN, 1.8)

func _build_character_preview() -> void:
	avatar_root = Node3D.new()
	avatar_root.name = "LobbyCharacterPreview"
	avatar_root.position = Vector3(0.0, 0.24, -0.35)
	add_child(avatar_root)

	# Modelo humanoide rigado Quaternius CC0, importado em GLB.
	var packed_character := load("res://assets/characters/vayron_operator.glb") as PackedScene
	if packed_character != null:
		var imported_character := packed_character.instantiate() as Node3D
		if imported_character != null:
			imported_character.name = "VayronOperator3D"
			avatar_root.add_child(imported_character)
			return

	# Operador provisório com mapas de textura próprios e leves.
	var body := _add_capsule(avatar_root, Vector3(0.0, 0.95, 0.0), Vector3(0.48, 0.95, 0.28), Color.WHITE)
	body.material_override = _textured_material("res://assets/textures/operator_fabric.svg", Color(0.82, 0.9, 1.0), 0.88)
	var head := _add_sphere(avatar_root, Vector3(0.0, 1.85, 0.0), Vector3(0.3, 0.34, 0.28), Color.WHITE)
	head.material_override = _textured_material("res://assets/textures/operator_skin.svg", Color(1.0, 0.94, 0.88), 0.92)
	var boots := _add_box_to(avatar_root, Vector3(0.0, 0.48, 0.0), Vector3(0.58, 0.16, 0.34), Color.WHITE)
	boots.material_override = _textured_material("res://assets/textures/operator_boots.svg", Color(0.9, 0.95, 1.0), 0.9)
	_add_box_to(avatar_root, Vector3(0.0, 1.18, -0.145), Vector3(0.16, 0.24, 0.018), COLOR_CYAN)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "LobbyUILayer"
	layer.layer = 2
	lobby_ui_layer = layer
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	# Header
	_panel(root, Rect2(0, 0, 1280, 76), Color(0.012, 0.022, 0.05, 0.96), Color(0.1, 0.34, 0.55, 0.8))
	_label(root, "VAYRON", Rect2(28, 9, 190, 36), 28, COLOR_TEXT, true)
	_label(root, "ROYALE", Rect2(31, 43, 150, 20), 13, COLOR_CYAN, true)
	_label(root, "TEMPORADA 01", Rect2(235, 25, 170, 26), 15, COLOR_MUTED, true)
	_label(root, "NÍVEL 01", Rect2(430, 25, 120, 26), 15, COLOR_TEXT, true)
	_label(root, "0", Rect2(1035, 23, 48, 28), 18, Color(1.0, 0.82, 0.36), true)
	_label(root, "MOEDAS", Rect2(1080, 26, 82, 22), 12, COLOR_MUTED, true)
	_label(root, "0", Rect2(1170, 23, 30, 28), 18, COLOR_CYAN, true)
	_label(root, "GEMAS", Rect2(1200, 26, 65, 22), 12, COLOR_MUTED, true)

	# Left navigation
	_panel(root, Rect2(24, 104, 212, 328), COLOR_PANEL, Color(0.08, 0.28, 0.48, 0.7))
	_label(root, "MENU PRINCIPAL", Rect2(43, 122, 175, 24), 14, COLOR_CYAN, true)
	_nav_item(root, "⌂", "INÍCIO", 168, true)
	_nav_item(root, "◈", "PERSONAGEM", 218, false)
	_nav_item(root, "▣", "COFRE", 268, false)
	_nav_item(root, "★", "PASSE DE BATALHA", 318, false)
	_nav_item(root, "◎", "MISSÕES", 368, false)
	_label(root, "CONTA LOCAL", Rect2(43, 404, 160, 18), 11, Color(0.38, 0.78, 0.63), true)

	# Character identity panel
	_label(root, "SEU OPERADOR", Rect2(490, 96, 300, 24), 13, COLOR_CYAN, true)
	_label(root, "VANGUARDA", Rect2(490, 121, 300, 42), 28, COLOR_TEXT, true)
	_label(root, "OPERADOR 3D • MODELO BASE", Rect2(490, 161, 300, 20), 12, COLOR_MUTED, true)
	_panel(root, Rect2(490, 188, 286, 36), Color(0.02, 0.07, 0.13, 0.88), Color(0.1, 0.42, 0.64, 0.65))
	_label(root, "HUMANOIDE RIGADO • QUATERNIUS CC0", Rect2(503, 198, 270, 18), 10, COLOR_MUTED, true)

	# Right event panel
	_panel(root, Rect2(1000, 106, 252, 304), COLOR_PANEL, Color(0.08, 0.28, 0.48, 0.7))
	_label(root, "DESTAQUE", Rect2(1020, 126, 200, 24), 15, COLOR_CYAN, true)
	_panel(root, Rect2(1018, 164, 216, 112), Color(0.035, 0.12, 0.2), Color(0.13, 0.48, 0.68, 0.75))
	_label(root, "A ARENA", Rect2(1033, 180, 180, 28), 20, COLOR_TEXT, true)
	_label(root, "Uma nova disputa\\ncomeça aqui.", Rect2(1033, 215, 180, 48), 14, COLOR_MUTED)
	_label(root, "MODO DE TREINO", Rect2(1020, 296, 190, 22), 13, Color(0.36, 0.88, 0.67), true)
	_label(root, "Partida local para testar\\na movimentação e o mapa.", Rect2(1020, 324, 210, 48), 13, COLOR_MUTED)

	# Match selection dock
	_panel(root, Rect2(260, 520, 720, 174), Color(0.012, 0.024, 0.055, 0.97), Color(0.1, 0.38, 0.62, 0.9))
	_label(root, "ESCOLHA SUA FILA", Rect2(284, 535, 240, 24), 15, COLOR_TEXT, true)
	_label(root, "SELECIONE COMO QUER JOGAR", Rect2(284, 560, 260, 18), 11, COLOR_MUTED)
	_add_mode_button(root, "SOLO", Rect2(284, 590, 132, 52))
	_add_mode_button(root, "DUPLA", Rect2(426, 590, 132, 52))
	_add_mode_button(root, "SQUAD", Rect2(568, 590, 132, 52))
	_refresh_mode_buttons()
	play_button = _button(root, "JOGAR TREINO", Rect2(728, 584, 225, 64), COLOR_BLUE, _start_training)
	_label(root, "ONLINE AINDA NÃO DISPONÍVEL", Rect2(284, 658, 420, 18), 11, Color(0.94, 0.72, 0.34), true)
	_label(root, "VERSÃO DE DESENVOLVIMENTO", Rect2(1000, 674, 252, 18), 10, Color(0.42, 0.53, 0.68), true)

	# Minimal stage guidance
	status_text = _label(root, "AGUARDANDO JOGADOR", Rect2(495, 470, 300, 22), 12, Color(0.54, 0.75, 0.92), true)
	status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _nav_item(parent: Control, symbol: String, caption: String, y: float, active: bool) -> void:
	if active:
		_panel(parent, Rect2(36, y - 5, 188, 38), Color(0.04, 0.22, 0.36, 0.92), Color(0.12, 0.65, 0.9, 0.9))
	_label(parent, symbol, Rect2(48, y, 28, 24), 18, COLOR_CYAN if active else COLOR_MUTED, true)
	_label(parent, caption, Rect2(82, y + 2, 140, 22), 13, COLOR_TEXT if active else COLOR_MUTED, true)

func _panel(parent: Control, rect: Rect2, tint: Color, outline: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = outline
	style.set_border_width_all(1)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _label(parent: Control, value: String, rect: Rect2, font_size: int, tint: Color, bold := false) -> Label:
	var item := Label.new()
	item.text = value
	item.position = rect.position
	item.size = rect.size
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	if bold:
		item.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		item.add_theme_constant_override("shadow_offset_x", 1)
		item.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(item)
	return item

func _button(parent: Control, caption: String, rect: Rect2, tint: Color, callback: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.position = rect.position
	item.size = rect.size
	item.add_theme_font_size_override("font_size", 17)
	item.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint
	normal.corner_radius_top_left = 9
	normal.corner_radius_top_right = 9
	normal.corner_radius_bottom_left = 9
	normal.corner_radius_bottom_right = 9
	normal.border_color = tint.lightened(0.28)
	normal.set_border_width_all(1)
	item.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = tint.lightened(0.16)
	item.add_theme_stylebox_override("hover", hover)
	item.add_theme_stylebox_override("pressed", hover)
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func _add_mode_button(parent: Control, mode: String, rect: Rect2) -> void:
	mode_buttons[mode] = _button(parent, mode, rect, Color(0.045, 0.095, 0.16), _select_mode.bind(mode))

func _select_mode(mode: String) -> void:
	selected_mode = mode
	_refresh_mode_buttons()

func _refresh_mode_buttons() -> void:
	for mode in mode_buttons:
		var item: Button = mode_buttons[mode]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.035, 0.38, 0.62) if mode == selected_mode else Color(0.045, 0.095, 0.16)
		style.border_color = COLOR_CYAN if mode == selected_mode else Color(0.12, 0.25, 0.38)
		style.set_border_width_all(1)
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		item.add_theme_stylebox_override("normal", style)


func _run_lobby_entry_countdown() -> void:
	entry_overlay = ColorRect.new()
	entry_overlay.color = Color(0.005, 0.012, 0.03, 0.94)
	entry_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	if lobby_ui_layer != null:
		lobby_ui_layer.add_child(entry_overlay)
	var title := Label.new()
	title.text = "VAYRON ROYALE"
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.position = Vector2(-220, -105)
	title.size = Vector2(440, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", COLOR_CYAN)
	entry_overlay.add_child(title)
	var countdown := Label.new()
	countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	countdown.position = Vector2(-120, -15)
	countdown.size = Vector2(240, 100)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.add_theme_font_size_override("font_size", 76)
	countdown.add_theme_color_override("font_color", COLOR_TEXT)
	entry_overlay.add_child(countdown)
	for count in range(3, 0, -1):
		countdown.text = str(count)
		await get_tree().create_timer(1.0).timeout
	countdown.text = "ENTRAR"
	await get_tree().create_timer(0.45).timeout
	entry_overlay.queue_free()
	status_text.text = "LOBBY PRONTO • ESCOLHA SUA FILA"

func _start_training() -> void:
	if is_queueing:
		return
	is_queueing = true
	play_button.disabled = true
	for count in range(40, 0, -1):
		status_text.text = "PARTIDA COMEÇA EM  %02d" % count
		await get_tree().create_timer(1.0).timeout
	status_text.text = "ABRINDO PORTAL..."
	var session := {"mode": selected_mode, "session_type": "LOCAL_TRAINING"}
	get_tree().set_meta("vayron_session", session)
	get_tree().change_scene_to_file(MATCH_SCENE)


func _add_box(at: Vector3, dimensions: Vector3, tint: Color, roughness := 0.7, metallic := 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = at
	item.material_override = _material(tint, roughness, metallic)
	add_child(item)
	return item

func _add_box_to(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = at
	item.material_override = _material(tint, 0.62, 0.12)
	parent.add_child(item)
	return item

func _add_capsule(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.8
	item.mesh = mesh
	item.position = at
	item.scale = dimensions
	item.material_override = _material(tint, 0.58, 0.08)
	parent.add_child(item)
	return item

func _add_sphere(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	item.mesh = mesh
	item.position = at
	item.scale = dimensions
	item.material_override = _material(tint, 0.58, 0.05)
	parent.add_child(item)
	return item


func _textured_material(texture_path: String, tint: Color, roughness: float) -> StandardMaterial3D:
	var material := _material(tint, roughness, 0.0)
	var texture := load(texture_path) as Texture2D
	if texture != null:
		material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return material

func _material(tint: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	return material

func _glow_material(tint: Color, strength: float) -> StandardMaterial3D:
	var material := _material(tint, 0.35, 0.2)
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = strength
	return material
