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

func _ready() -> void:
    character_visual = get_node_or_null("Visual")
    _build_vehicle_visual()

func _build_vehicle_visual() -> void:
    vehicle_visual = Node3D.new()
    vehicle_visual.name = "VehicleVisual"
    vehicle_visual.visible = false
    add_child(vehicle_visual)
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
        var target_speed := throttle * 14.0
        velocity.x = move_toward(velocity.x, forward.x * target_speed, 22.0 * delta)
        velocity.z = move_toward(velocity.z, forward.z * target_speed, 22.0 * delta)
        velocity.y = 0.0
    else:
        var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
        var speed := run_speed if (Input.is_action_pressed("ui_accept") or touch_run) else move_speed
        if direction:
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
            if direction.length() > 0.1:
                rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
        else:
            velocity.x = move_toward(velocity.x, 0, speed)
            velocity.z = move_toward(velocity.z, 0, speed)
        if (Input.is_action_just_pressed("ui_select") or touch_jump) and is_on_floor():
            velocity.y = jump_velocity

    touch_jump = false
    move_and_slide()
