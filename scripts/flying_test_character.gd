extends CharacterBody3D

# Personagem de teste exclusivo para observar o mapa.
# 130 km/h = 36,11 metros por segundo.
const FLY_SPEED := 130.0 / 3.6
var controls := {"forward": false, "back": false, "left": false, "right": false, "up": false, "down": false}
var speed_label: Label

func _ready() -> void:
	name = "PersonagemVooTeste"
	floor_stop_on_slope = false
	_build_avatar()
	_build_camera()
	_build_touch_controls()

func _physics_process(_delta: float) -> void:
	var move := Vector3.ZERO
	if controls["forward"] or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move -= transform.basis.z
	if controls["back"] or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move += transform.basis.z
	if controls["left"] or Input.is_key_pressed(KEY_A):
		move -= transform.basis.x
	if controls["right"] or Input.is_key_pressed(KEY_D):
		move += transform.basis.x
	if controls["up"] or Input.is_key_pressed(KEY_SPACE):
		move += Vector3.UP
	if controls["down"] or Input.is_key_pressed(KEY_CTRL):
		move -= Vector3.UP
	if move.length() > 0.01:
		velocity = move.normalized() * FLY_SPEED
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	if speed_label:
		speed_label.text = "VOO LIVRE  |  130 km/h"

func _build_avatar() -> void:
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.65
	body_mesh.height = 2.4
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.position.y = 1.2
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.48, 0.9)
	body.material_override = body_mat
	add_child(body)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.42
	head_mesh.height = 0.84
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.position = Vector3(0, 2.65, 0)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.78, 0.58, 0.42)
	head.material_override = skin
	add_child(head)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraVoo"
	camera.position = Vector3(0, 8, 19)
	camera.rotation_degrees = Vector3(-20, 0, 0)
	camera.current = true
	camera.fov = 70.0
	add_child(camera)

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ControlesVoo"
	add_child(layer)
	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)

	speed_label = Label.new()
	speed_label.text = "VOO LIVRE  |  130 km/h"
	speed_label.position = Vector2(24, 22)
	speed_label.add_theme_font_size_override("font_size", 22)
	speed_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(speed_label)

	_add_button(panel, "SUBIR", "up", Vector2(1080, 500))
	_add_button(panel, "DESCER", "down", Vector2(1080, 590))
	_add_button(panel, "FRENTE", "forward", Vector2(930, 590))
	_add_button(panel, "RÉ", "back", Vector2(930, 500))
	_add_button(panel, "ESQ.", "left", Vector2(780, 590))
	_add_button(panel, "DIR.", "right", Vector2(780, 500))

func _add_button(parent: Control, caption: String, action: String, pos: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = Vector2(125, 72)
	button.add_theme_font_size_override("font_size", 18)
	button.modulate = Color(0.82, 0.9, 1.0, 0.92)
	button.button_down.connect(func(): controls[action] = true)
	button.button_up.connect(func(): controls[action] = false)
	parent.add_child(button)
