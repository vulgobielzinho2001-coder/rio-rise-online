extends CharacterBody3D

@export var move_speed := 6.0
@export var run_speed := 9.0
@export var jump_velocity := 5.0
var gravity := 18.0
var touch_direction := Vector2.ZERO
var touch_run := false
var touch_jump := false
var vehicle_mode := false
var vehicle_visual: Node3D
var character_visual: Node3D
var imported_character_instance: Node3D
var character_animation_player: AnimationPlayer
var current_character_animation := ""
var drone_mode := false
var flight_mode := false
var touch_flight_vertical := 0.0
var active_drone: Node3D
var player_camera: Camera3D
var camera_pivot: Node3D
var camera_pitch := -0.25
var touch_drone_vertical := 0.0
var vehicle_headlights: Array[SpotLight3D] = []
var vehicle_fuel: float = 100.0
var vehicle_health: float = 100.0
var collision_damage_cooldown := 0.0
var vehicle_broken_notified := false
var vehicle_top_speed := 14.0
var fuel_save_timer := 0.0
var fuel_empty_notified := false

func _ready() -> void:
    character_visual = get_node_or_null("Visual")
    player_camera = get_node_or_null("CameraPivot/Camera3D")
    camera_pivot = get_node_or_null("CameraPivot")
    vehicle_fuel = RPState.vehicle_fuel
    vehicle_health = RPState.vehicle_health
    _load_imported_character()
    _build_vehicle_visual()

func refresh_character_model() -> void:
    _load_imported_character()

func _load_imported_character() -> void:
    if is_instance_valid(imported_character_instance):
        imported_character_instance.queue_free()
        imported_character_instance = null
    if is_instance_valid(character_visual):
        character_visual.visible = true
        character_visual = get_node_or_null("Visual")
    character_animation_player = null
    current_character_animation = ""
    var character_path := "res://assets/3d/characters/rio-female-base.glb" if RPState.character_gender == "female" else "res://assets/3d/characters/rio-male-base.glb"
    var character_scene := load(character_path) as PackedScene
    if character_scene == null:
        push_warning("Modelo 3D do personagem não foi encontrado; usando o modelo reserva.")
        return
    var imported_character := character_scene.instantiate() as Node3D
    if imported_character == null:
        push_warning("Não foi possível instanciar o personagem 3D; usando o modelo reserva.")
        return
    imported_character_instance = imported_character
    imported_character.name = "ImportedCharacter"
    imported_character.position = Vector3.ZERO
    imported_character.scale = Vector3.ONE
    add_child(imported_character)
    _fit_character_height(imported_character, 1.95)
    # Preserve the model's imported materials and textures; do not flatten its shading.
    if is_instance_valid(character_visual):
        character_visual.visible = false
    character_visual = imported_character
    var animation_players := imported_character.find_children("*", "AnimationPlayer", true, false)
    if not animation_players.is_empty():
        character_animation_player = animation_players[0] as AnimationPlayer
        if character_animation_player != null and character_animation_player.has_animation("idle"):
            current_character_animation = "idle"
            character_animation_player.play("idle")
    if character_animation_player == null:
        push_warning("O modelo do personagem foi carregado sem AnimationPlayer.")

func _fit_character_height(model: Node3D, target_height: float) -> void:
    # Mede o GLB inteiro e aplica escala uniforme para o avatar ter altura humana,
    # sem deformar largura/profundidade nem alterar a cápsula de colisão.
    var bounds := AABB()
    var has_bounds := false
    var pending: Array[Node] = [model]
    while not pending.is_empty():
        var current: Node = pending.pop_back()
        if current is VisualInstance3D:
            var visual := current as VisualInstance3D
            var local_bounds: AABB = model.global_transform.affine_inverse() * visual.global_transform * visual.get_aabb()
            if not has_bounds:
                bounds = local_bounds
                has_bounds = true
            else:
                bounds = bounds.merge(local_bounds)
        for child in current.get_children():
            pending.append(child)
    if not has_bounds or bounds.size.y <= 0.001:
        push_warning("Não foi possível medir a altura do personagem 3D.")
        return
    var uniform_scale := target_height / bounds.size.y
    model.scale = Vector3.ONE * uniform_scale
    model.position = Vector3(
        -bounds.get_center().x * uniform_scale,
        -bounds.position.y * uniform_scale,
        -bounds.get_center().z * uniform_scale
    )

func _update_character_animation() -> void:
    if character_animation_player == null or vehicle_mode or not is_instance_valid(character_visual):
        return
    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var next_animation := "idle"
    if is_on_floor() and horizontal_speed > 0.35:
        if Input.is_action_pressed("ui_accept") or touch_run:
            next_animation = "run" if character_animation_player.has_animation("run") else "walk"
        else:
            next_animation = "walk"
    if next_animation == current_character_animation:
        return
    if character_animation_player.has_animation(next_animation):
        current_character_animation = next_animation
        character_animation_player.play(next_animation, 0.18)

func _get_selected_vehicle_data() -> Dictionary:
    var owned_item_ids: Array = RPState.inventory.keys()
    owned_item_ids.reverse()
    for item_id in owned_item_ids:
        var product: Dictionary = RPState.CATALOG.get(item_id, {})
        if bool(product.get("vehicle", false)) and int(RPState.inventory.get(item_id, 0)) > 0:
            return product
    return {"model": "sedan_medio", "speed": 14.0}


func refresh_vehicle_model() -> void:
    if vehicle_mode:
        return
    if is_instance_valid(vehicle_visual):
        vehicle_visual.queue_free()
    vehicle_headlights.clear()
    _build_vehicle_visual()


func _fit_vehicle_model(model: Node3D) -> void:
    # Veículos importados são normalizados por dimensões reais de automóvel,
    # preservando a proporção original do modelo e sem depender da escala do GLB.
    var bounds := AABB()
    var found := false
    var pending: Array[Node] = [model]
    while not pending.is_empty():
        var current: Node = pending.pop_back()
        if current is VisualInstance3D:
            var visual := current as VisualInstance3D
            var local_bounds: AABB = model.global_transform.affine_inverse() * visual.global_transform * visual.get_aabb()
            bounds = local_bounds if not found else bounds.merge(local_bounds)
            found = true
        for child in current.get_children():
            pending.append(child)
    if not found or minf(bounds.size.x, minf(bounds.size.y, bounds.size.z)) <= 0.001:
        push_warning("Não foi possível medir o veículo: " + model.name)
        return
    # Maior eixo horizontal é o comprimento; o eixo restante é a largura.
    var horizontal_max := maxf(bounds.size.x, bounds.size.z)
    var horizontal_min := minf(bounds.size.x, bounds.size.z)
    var fit_length := 4.6 / horizontal_max
    var fit_width := 1.95 / horizontal_min
    var fit_height := 1.75 / bounds.size.y
    var uniform_scale := minf(fit_length, minf(fit_width, fit_height))
    model.scale = Vector3.ONE * uniform_scale
    model.position = Vector3(
        -bounds.get_center().x * uniform_scale,
        -bounds.position.y * uniform_scale,
        -bounds.get_center().z * uniform_scale
    )

func _build_vehicle_visual() -> void:
    var selected_vehicle := _get_selected_vehicle_data()
    vehicle_top_speed = float(selected_vehicle.get("speed", 14.0))
    vehicle_visual = Node3D.new()
    vehicle_visual.name = "VehicleVisual"
    vehicle_visual.visible = false
    add_child(vehicle_visual)
    var model_path := "res://assets/3d/vehicles/" + str(selected_vehicle.get("model", "sedan_medio")) + ".glb"
    var sedan_scene := load(model_path) as PackedScene
    if sedan_scene == null:
        sedan_scene = load("res://assets/3d/vehicles/sedan.glb") as PackedScene
    if sedan_scene != null:
        var sedan := sedan_scene.instantiate() as Node3D
        if sedan != null:
            vehicle_visual.add_child(sedan)
            _fit_vehicle_model(sedan)
            return
    _vehicle_box(Vector3(0, 0.65, 0), Vector3(2.0, 0.7, 4.0), Color(0.12, 0.30, 0.62))
    _vehicle_box(Vector3(0, 1.25, -0.2), Vector3(1.55, 0.7, 1.9), Color(0.22, 0.43, 0.57))
    for side in [-1.0, 1.0]:
        for z in [-1.25, 1.25]:
            var wheel := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.4
            mesh.bottom_radius = 0.4
            mesh.height = 0.22
            wheel.mesh = mesh
            wheel.position = Vector3(side * 1.02, 0.42, z)
            wheel.rotation_degrees.z = 90
            var material := StandardMaterial3D.new()
            material.albedo_color = Color(0.06, 0.06, 0.07)
            wheel.material_override = material
            vehicle_visual.add_child(wheel)

    for side in [-1.0, 1.0]:
        var lamp_mesh := MeshInstance3D.new()
        var lamp_shape := BoxMesh.new()
        lamp_shape.size = Vector3(0.38, 0.20, 0.08)
        lamp_mesh.mesh = lamp_shape
        lamp_mesh.position = Vector3(side * 0.62, 0.82, -2.04)
        var lamp_material := StandardMaterial3D.new()
        lamp_material.albedo_color = Color(1.0, 0.94, 0.72)
        lamp_material.emission_enabled = true
        lamp_material.emission = Color(1.0, 0.86, 0.58)
        lamp_material.emission_energy_multiplier = 0.0
        lamp_mesh.material_override = lamp_material
        vehicle_visual.add_child(lamp_mesh)

        var headlight := SpotLight3D.new()
        headlight.position = Vector3(side * 0.62, 0.78, -2.08)
        headlight.rotation_degrees.x = -7.0
        headlight.light_color = Color(1.0, 0.88, 0.66)
        headlight.light_energy = 0.0
        headlight.spot_range = 24.0
        headlight.spot_angle = 38.0
        headlight.shadow_enabled = false
        vehicle_visual.add_child(headlight)
        vehicle_headlights.append(headlight)

func _vehicle_box(pos: Vector3, size: Vector3, color: Color) -> void:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    part.material_override = material
    vehicle_visual.add_child(part)

func _physics_process(delta: float) -> void:
    collision_damage_cooldown = maxf(0.0, collision_damage_cooldown - delta)
    if drone_mode:
        _process_drone(delta)
        return
    if flight_mode:
        _process_flight(delta)
        return
    if is_instance_valid(vehicle_visual):
        vehicle_visual.visible = vehicle_mode
    if is_instance_valid(character_visual):
        character_visual.visible = not vehicle_mode

    if not is_on_floor():
        velocity.y -= gravity * delta

    var input_dir := Vector2(
        Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
        Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    ) + touch_direction
    input_dir = input_dir.limit_length()

    if vehicle_mode:
        # No carro, o eixo vertical acelera/freia e o horizontal esterça.
        if abs(input_dir.x) > 0.08:
            rotate_y(-input_dir.x * 1.8 * delta)
        var throttle := -input_dir.y
        var forward := -global_transform.basis.z
        if absf(throttle) > 0.08 and vehicle_fuel > 0.0 and vehicle_health > 0.0:
            vehicle_fuel = maxf(0.0, vehicle_fuel - absf(throttle) * delta * 0.42)
            RPState.vehicle_fuel = vehicle_fuel
            fuel_save_timer += delta
            if fuel_save_timer >= 5.0:
                fuel_save_timer = 0.0
                RPState.save_game()
        if vehicle_fuel <= 0.0 and absf(throttle) > 0.08 and not fuel_empty_notified:
            fuel_empty_notified = true
            RPState.notification.emit("Combustível acabou. Vá ao posto de Nova Aurora.")
        if vehicle_fuel > 0.0:
            fuel_empty_notified = false
        if vehicle_health <= 0.0 and absf(throttle) > 0.08 and not vehicle_broken_notified:
            vehicle_broken_notified = true
            RPState.notification.emit("Motor danificado! Leve o carro à oficina para reparar.")
        var condition_factor := 0.35 + 0.65 * (vehicle_health / 100.0)
        var target_speed := throttle * vehicle_top_speed * condition_factor if vehicle_fuel > 0.0 and vehicle_health > 0.0 else 0.0
        var acceleration := 22.0 * condition_factor
        velocity.x = move_toward(velocity.x, forward.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, forward.z * target_speed, acceleration * delta)
        velocity.y = 0.0
    else:
        var input_strength := clampf(input_dir.length(), 0.0, 1.0)
        var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
        var base_speed := run_speed if (Input.is_action_pressed("ui_accept") or touch_run) else move_speed
        var speed := base_speed * input_strength
        if input_strength > 0.05:
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
            rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
        else:
            velocity.x = move_toward(velocity.x, 0, move_speed * delta * 8.0)
            velocity.z = move_toward(velocity.z, 0, move_speed * delta * 8.0)
        if (Input.is_action_just_pressed("ui_select") or touch_jump) and is_on_floor():
            velocity.y = jump_velocity

    touch_jump = false
    var impact_speed := Vector2(velocity.x, velocity.z).length()
    move_and_slide()
    _update_character_animation()
    var hit_wall := false
    if vehicle_mode:
        for collision_index in range(get_slide_collision_count()):
            var collision := get_slide_collision(collision_index)
            if absf(collision.get_normal().y) < 0.65:
                hit_wall = true
                break
    if vehicle_mode and hit_wall and impact_speed >= 5.0 and collision_damage_cooldown <= 0.0:
        var damage := clampf((impact_speed - 4.0) * 1.8, 5.0, 28.0)
        vehicle_health = maxf(0.0, vehicle_health - damage)
        RPState.vehicle_health = vehicle_health
        RPState.save_game()
        collision_damage_cooldown = 1.2
        RPState.notification.emit("Impacto! Estado do carro: " + str(roundi(vehicle_health)) + "%.")



func honk_vehicle() -> void:
    if not vehicle_mode:
        RPState.notification.emit("Entre no carro para usar a buzina.")
        return
    var sample_rate := 22050
    var duration := 0.42
    var sample_count := int(sample_rate * duration)
    var pcm := PackedByteArray()
    pcm.resize(sample_count * 2)
    for i in range(sample_count):
        var t := float(i) / float(sample_rate)
        var fade_in := minf(1.0, t * 35.0)
        var fade_out := minf(1.0, (duration - t) * 18.0)
        var envelope := fade_in * fade_out
        var wave := (sin(TAU * 440.0 * t) + sin(TAU * 554.0 * t)) * 0.22 * envelope
        pcm.encode_s16(i * 2, int(clampf(wave, -1.0, 1.0) * 32767.0))
    var horn_stream := AudioStreamWAV.new()
    horn_stream.format = AudioStreamWAV.FORMAT_16_BITS
    horn_stream.mix_rate = sample_rate
    horn_stream.stereo = false
    horn_stream.data = pcm
    var horn_player := AudioStreamPlayer3D.new()
    horn_player.stream = horn_stream
    horn_player.unit_size = 8.0
    horn_player.max_distance = 38.0
    add_child(horn_player)
    horn_player.finished.connect(horn_player.queue_free)
    horn_player.play()

func repair_vehicle() -> void:
    vehicle_health = 100.0
    vehicle_broken_notified = false
    RPState.vehicle_health = vehicle_health
    RPState.save_game()

func refill_vehicle_fuel() -> void:
    vehicle_fuel = 100.0
    RPState.vehicle_fuel = vehicle_fuel
    fuel_empty_notified = false
    RPState.save_game()

func set_vehicle_headlight_strength(night_strength: float) -> void:
    var strength := clampf(night_strength, 0.0, 1.0)
    for headlight in vehicle_headlights:
        if is_instance_valid(headlight):
            headlight.light_energy = strength * 2.8

func toggle_flight() -> void:
    if flight_mode:
        flight_mode = false
        touch_flight_vertical = 0.0
        touch_direction = Vector2.ZERO
        velocity = Vector3.ZERO
        if is_instance_valid(camera_pivot):
            camera_pivot.rotation.x = camera_pitch
        if is_instance_valid(player_camera):
            player_camera.position = Vector3(0, 2.5, 6)
            player_camera.fov = 75.0
            player_camera.far = 4000.0
        RPState.notification.emit("Modo de voo desativado.")
        return
    if vehicle_mode or drone_mode:
        RPState.notification.emit("Saia do veículo e encerre o drone antes de voar.")
        return
    flight_mode = true
    velocity = Vector3.ZERO
    global_position.y = maxf(global_position.y, 12.0)
    if is_instance_valid(camera_pivot):
        camera_pivot.rotation.x = deg_to_rad(-68.0)
    if is_instance_valid(player_camera):
        player_camera.position = Vector3(0, 5.0, 16.0)
        player_camera.fov = 82.0
        player_camera.far = 80000.0
    RPState.notification.emit("Modo de voo ativado. Analógico move, SUBIR/DESCER controla altitude. A câmera acompanha de cima.")

func _process_flight(delta: float) -> void:
    var input_dir := Vector2(
        Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
        Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    ) + touch_direction
    input_dir = input_dir.limit_length()
    var direction := (global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
    # Voo mais rápido, com aceleração direta e controle vertical mais responsivo.
    var horizontal_speed := 42.0 if touch_run else 30.0
    velocity.x = direction.x * horizontal_speed * input_dir.length()
    velocity.z = direction.z * horizontal_speed * input_dir.length()
    velocity.y = touch_flight_vertical * 18.0
    if input_dir.length() > 0.08:
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 5.0 * delta)
    move_and_slide()

func toggle_drone() -> void:
    if drone_mode:
        drone_mode = false
        if is_instance_valid(active_drone):
            active_drone.queue_free()
        active_drone = null
        touch_drone_vertical = 0.0
        touch_direction = Vector2.ZERO
        if is_instance_valid(player_camera):
            player_camera.current = true
        RPState.notification.emit("Visão do drone encerrada.")
        return
    if vehicle_mode:
        RPState.notification.emit("Saia do carro antes de pilotar o drone.")
        return
    if int(RPState.inventory.get("drone_recon", 0)) <= 0:
        RPState.notification.emit("Você precisa comprar um drone na loja de eletrônicos.")
        return
    active_drone = Node3D.new()
    active_drone.name = "ReconDrone"
    get_tree().current_scene.add_child(active_drone)
    touch_direction = Vector2.ZERO
    touch_drone_vertical = 0.0
    active_drone.global_position = global_position + Vector3(0, 2.5, 0)
    _build_drone_model(active_drone)
    var drone_camera := Camera3D.new()
    drone_camera.name = "DroneCamera"
    drone_camera.position = Vector3(0, 0.25, -0.15)
    drone_camera.rotation_degrees = Vector3(-8, 0, 0)
    drone_camera.fov = 78.0
    active_drone.add_child(drone_camera)
    drone_camera.make_current()
    drone_mode = true
    RPState.notification.emit("Drone de reconhecimento ativo. Use o direcional para pilotar.")

func _process_drone(delta: float) -> void:
    if not is_instance_valid(active_drone):
        drone_mode = false
        if is_instance_valid(player_camera):
            player_camera.current = true
        return
    active_drone.rotate_y(-touch_direction.x * 1.4 * delta)
    var forward := -active_drone.global_transform.basis.z
    active_drone.global_position += forward * (-touch_direction.y) * 8.0 * delta
    active_drone.global_position.y = clampf(active_drone.global_position.y + touch_drone_vertical * 5.0 * delta, 1.5, 35.0)
    velocity = Vector3.ZERO

func _build_drone_model(parent: Node3D) -> void:
    _drone_box(parent, Vector3.ZERO, Vector3(0.55, 0.18, 0.55), Color(0.12, 0.14, 0.16))
    for side_x in [-1.0, 1.0]:
        for side_z in [-1.0, 1.0]:
            var arm := MeshInstance3D.new()
            var arm_mesh := BoxMesh.new()
            arm_mesh.size = Vector3(0.75, 0.07, 0.08)
            arm.mesh = arm_mesh
            arm.position = Vector3(side_x * 0.42, 0.02, side_z * 0.42)
            arm.rotation.y = deg_to_rad(45.0 * side_x * side_z)
            var arm_mat := StandardMaterial3D.new()
            arm_mat.albedo_color = Color(0.22, 0.24, 0.26)
            arm.material_override = arm_mat
            parent.add_child(arm)
            var rotor := MeshInstance3D.new()
            var rotor_mesh := CylinderMesh.new()
            rotor_mesh.top_radius = 0.22
            rotor_mesh.bottom_radius = 0.22
            rotor_mesh.height = 0.035
            rotor.mesh = rotor_mesh
            rotor.position = Vector3(side_x * 0.72, 0.08, side_z * 0.72)
            var rotor_mat := StandardMaterial3D.new()
            rotor_mat.albedo_color = Color(0.06, 0.07, 0.08)
            rotor.material_override = rotor_mat
            parent.add_child(rotor)

func _drone_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.mesh = mesh
    part.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    part.material_override = material
    parent.add_child(part)

func set_drone_vertical(value: float) -> void:
    if flight_mode:
        touch_flight_vertical = clampf(value, -1.0, 1.0)
    else:
        touch_drone_vertical = clampf(value, -1.0, 1.0)

func apply_camera_drag(delta: Vector2) -> void:
    if drone_mode and is_instance_valid(active_drone):
        active_drone.rotate_y(-delta.x * 0.006)
        var drone_camera := active_drone.get_node_or_null("DroneCamera") as Camera3D
        if is_instance_valid(drone_camera):
            drone_camera.rotation.x = clampf(drone_camera.rotation.x - delta.y * 0.004, deg_to_rad(-65.0), deg_to_rad(35.0))
        return
    rotate_y(-delta.x * 0.006)
    if is_instance_valid(camera_pivot):
        camera_pitch = clampf(camera_pitch - delta.y * 0.004, deg_to_rad(-65.0), deg_to_rad(25.0))
        camera_pivot.rotation.x = camera_pitch

func _make_model_matte(root: Node) -> void:
    # Recria o material visual como fosco e sem especular, preservando a textura de cor.
    if root is MeshInstance3D:
        var mesh_instance := root as MeshInstance3D
        if mesh_instance.mesh != null:
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var source_material := mesh_instance.get_active_material(surface_index)
                if source_material is BaseMaterial3D:
                    var source := source_material as BaseMaterial3D
                    var matte := StandardMaterial3D.new()
                    matte.albedo_color = source.albedo_color
                    if source_material is StandardMaterial3D:
                        matte.albedo_texture = (source_material as StandardMaterial3D).albedo_texture
                    matte.transparency = source.transparency
                    matte.cull_mode = source.cull_mode
                    matte.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
                    matte.metallic = 0.0
                    matte.roughness = 1.0
                    matte.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
                    matte.emission_enabled = false
                    matte.clearcoat_enabled = false
                    matte.rim_enabled = false
                    matte.refraction_enabled = false
                    matte.normal_enabled = false
                    matte.ao_enabled = false
                    matte.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
                    mesh_instance.set_surface_override_material(surface_index, matte)
    for child in root.get_children():
        _make_model_matte(child)
