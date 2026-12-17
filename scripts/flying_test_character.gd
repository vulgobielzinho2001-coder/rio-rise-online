extends CharacterBody3D

# Personagem de inspeção do mapa: voo limitado a 130 km/h.
const FLY_SPEED := 130.0 / 3.6
const LOOK_SENSITIVITY := 0.004
const PITCH_MIN := deg_to_rad(-72.0)
const PITCH_MAX := deg_to_rad(-8.0)

var joystick_vector := Vector2.ZERO
var touch_joystick_id := -1
var touch_look_id := -1
var look_last_position := Vector2.ZERO
var controls := {"up": false, "down": false}
var speed_label: Label
var health_label: Label
var weather_health := 100.0
var camera_pivot: Node3D
var camera_pitch := deg_to_rad(-45.0)
var camera_yaw := 0.0
var joystick_base: Panel
var joystick_knob: Panel
var joystick_center := Vector2.ZERO
var joystick_radius := 62.0

func _ready() -> void:
	name = "PersonagemVooTeste"
	add_to_group("weather_focus")
	add_to_group("weather_test_controller")
	add_to_group("rp_players")
	floor_stop_on_slope = false
	_build_avatar()
	_build_camera()
	_build_touch_controls()
	_build_weather_test_controls()

func _physics_process(delta: float) -> void:
	# O analógico acompanha a direção da câmera, como nos jogos RP mobile.
	var forward := Vector3(sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, sin(camera_yaw))
	rotation.y = camera_yaw
	var move := forward * -joystick_vector.y + right * joystick_vector.x
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move += forward
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move -= forward
	if Input.is_key_pressed(KEY_A):
		move -= right
	if Input.is_key_pressed(KEY_D):
		move += right
	if controls["up"] or Input.is_key_pressed(KEY_SPACE):
		move += Vector3.UP
	if controls["down"] or Input.is_key_pressed(KEY_CTRL):
		move -= Vector3.UP
	var desired_velocity: Vector3 = move.normalized() * FLY_SPEED if move.length() > 0.01 else Vector3.ZERO
	velocity = velocity.move_toward(desired_velocity, 28.0 * delta)
	var weather: Node = get_tree().get_first_node_in_group("weather_controller")
	if weather != null:
		var wind_force: Vector3 = weather.call("get_wind_force", global_position) as Vector3
		velocity += wind_force * delta
	velocity = velocity.limit_length(FLY_SPEED + 20.0)
	move_and_slide()
	if speed_label:
		speed_label.text = "VOO LIVRE  •  130 km/h"

func _build_avatar() -> void:
	# Silhueta humana simples, com tronco, cabeça, braços e pernas articulados visualmente.
	var clothing := _make_material(Color(0.10, 0.20, 0.30))
	var pants := _make_material(Color(0.075, 0.085, 0.10))
	var skin := _make_material(Color(0.63, 0.43, 0.31))
	var shoes := _make_material(Color(0.035, 0.04, 0.045))
	_add_capsule(Vector3(0, 1.38, 0), 0.42, 1.05, clothing)
	_add_sphere(Vector3(0, 2.22, 0), 0.25, skin)
	_add_capsule(Vector3(-0.48, 1.38, 0), 0.14, 0.82, clothing, Vector3(0, 0, -0.10))
	_add_capsule(Vector3(0.48, 1.38, 0), 0.14, 0.82, clothing, Vector3(0, 0, -0.10))
	_add_capsule(Vector3(-0.19, 0.48, 0), 0.17, 0.82, pants)
	_add_capsule(Vector3(0.19, 0.48, 0), 0.17, 0.82, pants)
	_add_box(Vector3(-0.19, 0.10, -0.08), Vector3(0.34, 0.18, 0.52), shoes)
	_add_box(Vector3(0.19, 0.10, -0.08), Vector3(0.34, 0.18, 0.52), shoes)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _add_capsule(pos: Vector3, radius: float, height: float, material: Material, tilt := Vector3.ZERO) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = tilt
	node.material_override = material
	add_child(node)

func _add_sphere(pos: Vector3, radius: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	add_child(node)

func _add_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	add_child(node)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraOrbit"
	camera_pivot.position = Vector3(0, 1.55, 0)
	camera_pivot.rotation.y = camera_yaw
	add_child(camera_pivot)
	var camera := Camera3D.new()
	camera.name = "CameraVoo"
	camera.position = Vector3(0, 5.5, 11.5)
	camera.rotation.x = camera_pitch
	camera.fov = 72.0
	camera.near = 0.1
	camera.far = 1800.0
	camera_pivot.add_child(camera)
	camera.make_current()

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ControlesVoo"
	add_child(layer)
	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)

	speed_label = Label.new()
	speed_label.text = "VOO LIVRE  •  130 km/h"
	speed_label.position = Vector2(18, 16)
	speed_label.add_theme_font_size_override("font_size", 18)
	speed_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(speed_label)

	health_label = Label.new()
	health_label.text = "VIDA  •  100/100"
	health_label.position = Vector2(18, 42)
	health_label.add_theme_font_size_override("font_size", 16)
	health_label.add_theme_color_override("font_color", Color(0.78, 1.0, 0.82))
	panel.add_child(health_label)

	var hint := Label.new()
	hint.text = "ARRASTE O LADO DIREITO PARA GIRAR A CÂMERA"
	hint.anchor_left = 0.5
	hint.anchor_right = 1.0
	hint.anchor_top = 0.04
	hint.offset_left = 0
	hint.offset_right = -12
	hint.offset_bottom = 28
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	panel.add_child(hint)

	joystick_base = _make_round_panel(Color(0.06, 0.09, 0.12, 0.48), Vector2(142, 142))
	joystick_base.anchor_left = 0.045
	joystick_base.anchor_top = 0.70
	joystick_base.anchor_right = 0.045
	joystick_base.anchor_bottom = 0.70
	joystick_base.offset_left = 0
	joystick_base.offset_top = 0
	joystick_base.offset_right = 142
	joystick_base.offset_bottom = 142
	panel.add_child(joystick_base)
	joystick_center = Vector2(71, 71)
	joystick_knob = _make_round_panel(Color(0.55, 0.72, 0.86, 0.88), Vector2(58, 58))
	joystick_knob.position = joystick_center - Vector2(29, 29)
	joystick_base.add_child(joystick_knob)

	_add_vertical_button(panel, "SUBIR", "up", 0.70)
	_add_vertical_button(panel, "DESCER", "down", 0.82)

func _make_round_panel(color: Color, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 100
	style.corner_radius_top_right = 100
	style.corner_radius_bottom_left = 100
	style.corner_radius_bottom_right = 100
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.8, 0.88, 0.95, 0.38)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _add_vertical_button(parent: Control, caption: String, action: String, top: float) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = 0.84
	button.anchor_right = 0.98
	button.anchor_top = top
	button.anchor_bottom = top + 0.09
	button.add_theme_font_size_override("font_size", 13)
	button.button_down.connect(func(): controls[action] = true)
	button.button_up.connect(func(): controls[action] = false)
	parent.add_child(button)

func _input(event: InputEvent) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < viewport_size.x * 0.48 and touch.position.y > viewport_size.y * 0.52 and touch_joystick_id == -1:
				touch_joystick_id = touch.index
				_update_joystick(touch.position)
			elif touch.position.x >= viewport_size.x * 0.48 and touch_look_id == -1:
				touch_look_id = touch.index
				look_last_position = touch.position
		else:
			if touch.index == touch_joystick_id:
				touch_joystick_id = -1
				joystick_vector = Vector2.ZERO
				joystick_knob.position = joystick_center - Vector2(29, 29)
			if touch.index == touch_look_id:
				touch_look_id = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == touch_joystick_id:
			_update_joystick(drag.position)
		elif drag.index == touch_look_id:
			_rotate_camera(drag.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.x >= viewport_size.x * 0.48:
			touch_look_id = -2
			look_last_position = event.position
		elif not event.pressed and touch_look_id == -2:
			touch_look_id = -1
	elif event is InputEventMouseMotion and touch_look_id == -2:
		_rotate_camera(event.relative)

func _update_joystick(screen_position: Vector2) -> void:
	var local := screen_position - joystick_base.global_position - joystick_center
	if local.length() > joystick_radius:
		local = local.normalized() * joystick_radius
	joystick_vector = Vector2(local.x / joystick_radius, local.y / joystick_radius)
	joystick_knob.position = joystick_center + local - Vector2(29, 29)

func _rotate_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * LOOK_SENSITIVITY
	camera_pitch = clamp(camera_pitch - delta.y * LOOK_SENSITIVITY, PITCH_MIN, PITCH_MAX)
	camera_pivot.rotation.y = camera_yaw
	camera_pivot.get_node("CameraVoo").rotation.x = camera_pitch


func _build_weather_test_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WeatherTestAdminPanel"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.name = "WeatherPanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -166.0
	panel.offset_right = -8.0
	panel.offset_top = 12.0
	panel.offset_bottom = 340.0
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "CLIMA • TESTE ADM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var weather_options := [
		["SOL", "sol"],
		["CHUVA", "chuva"],
		["TEMPESTADE", "tempestade"],
		["GRANIZO", "granizo"],
		["FURACÃO", "furacao"],
		["TORNADO", "tornado"]
	]
	for option in weather_options:
		var button := Button.new()
		button.text = option[0]
		button.custom_minimum_size = Vector2(0, 38)
		button.pressed.connect(_on_weather_test_pressed.bind(option[1]))
		column.add_child(button)
	var time_row := HBoxContainer.new()
	column.add_child(time_row)
	var morning := Button.new()
	morning.text = "DIA"
	morning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	morning.pressed.connect(_on_weather_time_pressed.bind(12.0))
	time_row.add_child(morning)
	var night := Button.new()
	night.text = "NOITE"
	night.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	night.pressed.connect(_on_weather_time_pressed.bind(0.0))
	time_row.add_child(night)


func _on_weather_test_pressed(weather_name: String) -> void:
	var weather := get_tree().get_first_node_in_group("weather_controller")
	if weather != null:
		weather.call("admin_set_weather", self, weather_name)


func _on_weather_time_pressed(hour: float) -> void:
	var weather := get_tree().get_first_node_in_group("weather_controller")
	if weather != null:
		weather.call("admin_set_time", self, hour)


func apply_weather_damage(amount: float) -> void:
	weather_health = maxf(0.0, weather_health - maxf(0.0, amount))
	if health_label != null:
		health_label.text = "VIDA  •  %d/100" % int(ceil(weather_health))
	if weather_health <= 0.0:
		# No personagem de inspeção, a vida se recupera para permitir continuar o teste.
		weather_health = 100.0
		global_position = Vector3(0.0, 12.0, 0.0)
		if health_label != null:
			health_label.text = "VIDA  •  100/100"
