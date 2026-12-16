extends CharacterBody3D

@export var move_speed := 6.0
@export var run_speed := 9.0
@export var jump_velocity := 5.0
var gravity := 18.0
var touch_direction := Vector2.ZERO
var touch_run := false
var touch_jump := false
var vehicle_mode := false

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    var input_dir := Vector2(
        Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
        Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    ) + touch_direction
    input_dir = input_dir.limit_length()
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var speed := 16.0 if vehicle_mode else (run_speed if (Input.is_action_pressed("ui_accept") or touch_run) else move_speed)
    if direction:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0, speed)
        velocity.z = move_toward(velocity.z, 0, speed)
    if (Input.is_action_just_pressed("ui_select") or touch_jump) and is_on_floor():
        velocity.y = jump_velocity
    touch_jump = false
    move_and_slide()
