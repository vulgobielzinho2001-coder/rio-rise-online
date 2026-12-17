extends Node3D

var player: CharacterBody3D
var status_label: Label
var parachute_button: Button
var timer_label: Label
var elapsed := 0.0
var landed := false
var zone_radius := 95.0

func _ready() -> void:
	_build_arena()
	_build_hud()
	_run_portal_sequence()

func _build_arena() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.22, 0.48, 0.68)
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.85
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -25, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 9, 17)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	add_child(camera)

	var ground_body := StaticBody3D.new()
	ground_body.position.y = -0.6
	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240, 1, 240)
	ground_shape.shape = box
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240)
	ground.mesh = plane
	ground.position.y = -0.1
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.18, 0.34, 0.22)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	add_child(ground)

	for i in range(28):
		var angle := TAU * float(i) / 28.0
		var distance := 24.0 + float((i * 17) % 55)
		var tree := MeshInstance3D.new()
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.22
		trunk.bottom_radius = 0.35
		trunk.height = 2.2
		tree.mesh = trunk
		tree.position = Vector3(cos(angle) * distance, 1.0, sin(angle) * distance)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.24, 0.16, 0.1)
		tree.material_override = bark
		add_child(tree)

		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.35
		crown_mesh.height = 2.2
		crown.mesh = crown_mesh
		crown.position = tree.position + Vector3(0, 1.8, 0)
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.12, 0.3, 0.16)
		crown.material_override = leaves
		add_child(crown)

	var portal := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 2.0
	ring.outer_radius = 2.35
	portal.mesh = ring
	portal.position = Vector3(0, 2.5, -8)
	portal.rotation_degrees.x = 90
	var portal_material := StandardMaterial3D.new()
	portal_material.albedo_color = Color(0.15, 0.68, 1.0)
	portal_material.emission_enabled = true
	portal_material.emission = Color(0.08, 0.45, 1.0)
	portal_material.emission_energy_multiplier = 2.2
	portal.material_override = portal_material
	portal.name = "Portal"
	portal.visible = false
	add_child(portal)
	set_meta("portal_node", portal)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	status_label = Label.new()
	status_label.position = Vector2(30, 24)
	status_label.size = Vector2(650, 44)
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

	parachute_button = Button.new()
	parachute_button.text = "ABRIR PARAQUEDAS"
	parachute_button.position = Vector2(930, 585)
	parachute_button.size = Vector2(300, 76)
	parachute_button.add_theme_font_size_override("font_size", 20)
	parachute_button.visible = false
	parachute_button.pressed.connect(_open_parachute)
	root.add_child(parachute_button)

	var back_button := Button.new()
	back_button.text = "SAIR"
	back_button.position = Vector2(30, 630)
	back_button.size = Vector2(130, 48)
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	root.add_child(back_button)

func _run_portal_sequence() -> void:
	for count in range(5, 0, -1):
		status_label.text = "PORTAL DE ENTRADA  •  %02d" % count
		await get_tree().create_timer(1.0).timeout
	var portal: MeshInstance3D = get_meta("portal_node")
	portal.visible = true
	status_label.text = "PORTAL ABERTO  •  PREPARE-SE"
	await get_tree().create_timer(1.4).timeout
	_spawn_player()

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "LocalPlayer"
	player.position = Vector3(0, 32, 0)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.8
	collision.shape = capsule_shape
	player.add_child(collision)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.45, 0.82)
	body.material_override = material
	player.add_child(body)
	add_child(player)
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
	if player != null and not landed:
		if player.get_meta("parachute_open", false):
			player.velocity.y = maxf(player.velocity.y, -4.5)
		else:
			player.velocity.y -= 18.0 * delta
		player.move_and_slide()
		if player.is_on_floor():
			landed = true
			parachute_button.visible = false
			status_label.text = "VOCÊ POUSOU  •  TREINO LOCAL"
	if landed:
		elapsed += delta
		timer_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
		if int(elapsed) % 30 == 0 and elapsed > 0.0:
			zone_radius = maxf(18.0, zone_radius - delta * 0.8)
