extends Node3D

func _ready() -> void:
    _make_ground()
    _make_city()

func _make_ground() -> void:
    var ground := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(180, 180)
    ground.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.20, 0.42, 0.22)
    ground.material_override = mat
    ground.position.y = -0.08
    add_child(ground)
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(180, 0.2, 180)
    shape.shape = box
    body.add_child(shape)
    body.position.y = -0.1
    add_child(body)

func _make_city() -> void:
    _building(Vector3(0, 2, -18), Vector3(12, 4, 10), Color(0.65, 0.66, 0.68))
    _building(Vector3(18, 3, -18), Vector3(10, 6, 10), Color(0.72, 0.58, 0.42))
    _building(Vector3(-18, 2, -18), Vector3(10, 4, 10), Color(0.62, 0.68, 0.72))
    for i in range(6):
        _building(Vector3(-35 + i * 12, 1.5, 18), Vector3(8, 3, 8), Color(0.75, 0.70, 0.58))
    for i in range(8):
        _building(Vector3(-28 + i * 8, 1.2, 42), Vector3(6, 2.4, 7), Color(0.68, 0.48, 0.42))
    _road(Vector3(0, 0.01, 8), Vector3(110, 0.05, 8))
    _road(Vector3(0, 0.02, -28), Vector3(110, 0.05, 8))

func _building(pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    body.position = pos
    add_child(body)

func _road(pos: Vector3, size: Vector3) -> void:
    var road := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    road.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.12, 0.13)
    road.material_override = mat
    road.position = pos
    add_child(road)
