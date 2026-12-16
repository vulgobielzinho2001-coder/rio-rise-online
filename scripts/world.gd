extends Node3D

const ROAD_DARK := Color(0.105, 0.11, 0.12)
const SIDEWALK := Color(0.58, 0.57, 0.53)
const WINDOW := Color(0.20, 0.42, 0.58)
const TRUNK := Color(0.30, 0.19, 0.11)
const LEAF := Color(0.16, 0.38, 0.19)

func _ready() -> void:
    _make_environment()
    _make_ground()
    _make_streets()
    _make_neighborhood()

func _make_environment() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)
    var environment_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.68, 0.76)
    env.ambient_light_energy = 0.55
    environment_node.environment = env
    add_child(environment_node)

func _make_ground() -> void:
    var ground_body := StaticBody3D.new()
    ground_body.position = Vector3(0, -0.2, 0)
    add_child(ground_body)
    _box(ground_body, Vector3.ZERO, Vector3(190, 0.4, 190), Color(0.22, 0.39, 0.20))
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(190, 0.4, 190)
    ground_collision.shape = ground_shape
    ground_body.add_child(ground_collision)

func _make_streets() -> void:
    _box(self, Vector3(0, 0.015, 0), Vector3(150, 0.08, 10), ROAD_DARK)
    _box(self, Vector3(0, 0.02, 38), Vector3(150, 0.08, 9), ROAD_DARK)
    _box(self, Vector3(0, 0.02, -38), Vector3(150, 0.08, 9), ROAD_DARK)
    _box(self, Vector3(0, 0.025, 0), Vector3(9, 0.09, 150), ROAD_DARK)
    for x in range(-68, 69, 12):
        _box(self, Vector3(float(x), 0.07, 0), Vector3(5.5, 0.025, 0.16), Color(0.88, 0.82, 0.56))
        _box(self, Vector3(float(x), 0.07, 38), Vector3(5.5, 0.025, 0.16), Color(0.88, 0.82, 0.56))
    for z in [-7.0, 7.0, 31.0, 45.0, -45.0, -31.0]:
        _box(self, Vector3(0, 0.12, z), Vector3(150, 0.22, 2.2), SIDEWALK)
    for x in [-7.0, 7.0]:
        _box(self, Vector3(x, 0.12, 0), Vector3(2.2, 0.22, 150), SIDEWALK)

func _make_neighborhood() -> void:
    var palette := [Color(0.78, 0.68, 0.54), Color(0.67, 0.72, 0.73), Color(0.78, 0.75, 0.65), Color(0.68, 0.58, 0.49), Color(0.73, 0.70, 0.72), Color(0.82, 0.77, 0.65)]
    var index := 0
    for x in [-48.0, -30.0, -12.0, 12.0, 30.0, 48.0]:
        _building(Vector3(x, 3.0, -17.0), Vector3(13, 6, 10), palette[index % palette.size()], 1.0)
        _building(Vector3(x, 3.0, 17.0), Vector3(13, 6, 10), palette[(index + 2) % palette.size()], -1.0)
        index += 1
    _building(Vector3(-22, 5, 55), Vector3(18, 10, 14), Color(0.72, 0.74, 0.76), -1.0)
    _building(Vector3(4, 4, 55), Vector3(18, 8, 14), Color(0.76, 0.65, 0.52), -1.0)
    _building(Vector3(31, 6, 55), Vector3(20, 12, 14), Color(0.65, 0.70, 0.73), -1.0)
    for x in [-60.0, -42.0, -24.0, 24.0, 42.0, 60.0]:
        _tree(Vector3(x, 0, -9.5))
        _tree(Vector3(x, 0, 9.5))
        _streetlight(Vector3(x + 6.0, 0, -8.4))
    _streetlight(Vector3(-12, 0, 8.4))
    _streetlight(Vector3(18, 0, 8.4))

func _building(pos: Vector3, size: Vector3, color: Color, front_sign: float) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    add_child(body)
    _box(body, Vector3.ZERO, size, color)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    var front_z := front_sign * (size.z * 0.5 + 0.055)
    var floors := maxi(1, int(size.y / 3.0))
    var windows_per_floor := maxi(2, int(size.x / 3.2))
    for floor_index in range(floors):
        var y := -size.y * 0.5 + 1.65 + float(floor_index) * 2.7
        for window_index in range(windows_per_floor):
            var x := -size.x * 0.5 + 1.7 + float(window_index) * ((size.x - 3.4) / maxf(1.0, float(windows_per_floor - 1)))
            _box(body, Vector3(x, y, front_z), Vector3(1.35, 1.25, 0.12), WINDOW)
            _box(body, Vector3(x, y, front_z + front_sign * 0.075), Vector3(0.08, 1.35, 0.07), Color(0.83, 0.84, 0.80))
            _box(body, Vector3(x, y, front_z + front_sign * 0.08), Vector3(1.45, 0.08, 0.07), Color(0.83, 0.84, 0.80))
    _box(body, Vector3(0, -size.y * 0.5 + 1.05, front_z), Vector3(1.35, 2.1, 0.16), Color(0.25, 0.16, 0.10))
    _box(body, Vector3(0, -size.y * 0.5 + 2.15, front_z + front_sign * 0.1), Vector3(1.7, 0.12, 0.18), Color(0.91, 0.84, 0.66))
    _box(body, Vector3(0, size.y * 0.5 + 0.12, 0), Vector3(size.x + 0.5, 0.24, size.z + 0.5), Color(0.32, 0.31, 0.29))

func _tree(pos: Vector3) -> void:
    var tree := Node3D.new()
    tree.position = pos
    add_child(tree)
    _cylinder(tree, Vector3(0, 1.25, 0), 0.22, 2.5, TRUNK)
    _sphere(tree, Vector3(0, 3.1, 0), Vector3(1.65, 1.7, 1.55), LEAF)
    _sphere(tree, Vector3(-0.75, 2.85, 0.15), Vector3(1.1, 1.15, 1.1), Color(0.19, 0.43, 0.21))
    _sphere(tree, Vector3(0.7, 2.9, -0.1), Vector3(1.15, 1.2, 1.1), Color(0.13, 0.34, 0.17))

func _streetlight(pos: Vector3) -> void:
    var lamp := Node3D.new()
    lamp.position = pos
    add_child(lamp)
    _cylinder(lamp, Vector3(0, 3.0, 0), 0.10, 6.0, Color(0.19, 0.20, 0.21))
    _box(lamp, Vector3(0.55, 5.85, 0), Vector3(1.2, 0.12, 0.12), Color(0.19, 0.20, 0.21))
    _sphere(lamp, Vector3(1.05, 5.75, 0), Vector3(0.38, 0.2, 0.32), Color(1.0, 0.91, 0.65))

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    instance.material_override = material
    instance.position = pos
    parent.add_child(instance)
    return instance

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    instance.material_override = material
    instance.position = pos
    parent.add_child(instance)

func _sphere(parent: Node3D, pos: Vector3, scale_value: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    instance.mesh = mesh
    instance.scale = scale_value
    instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    instance.material_override = material
    parent.add_child(instance)
