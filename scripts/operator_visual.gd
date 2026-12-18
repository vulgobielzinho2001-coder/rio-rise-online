extends Node3D

# Operador leve com proporcao humana de aproximadamente 1,8 m.
# Malhas simples e texturas pequenas para manter bom desempenho no Android.

func _ready() -> void:
	if not _load_quaternius_character():
		_build_operator()

func _load_quaternius_character() -> bool:
	var packed := load("res://assets/characters/Superhero_Male_FullBody.fbx") as PackedScene
	if packed == null:
		return false
	var model := packed.instantiate()
	model.name = "QuaterniusSuperheroMale"
	add_child(model)
	var skin_texture := load("res://assets/characters/T_Superhero_Male_Ligh.png") as Texture2D
	if skin_texture != null:
		_apply_skin_texture(model, skin_texture)
	return true

func _apply_skin_texture(node: Node, texture: Texture2D) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mesh_instance := node as MeshInstance3D
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var material := StandardMaterial3D.new()
			material.albedo_texture = texture
			material.roughness = 0.84
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
			mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_apply_skin_texture(child, texture)

func _build_operator() -> void:
	var fabric := _textured_material("res://assets/textures/operator_fabric.svg", Color(0.82, 0.9, 1.0), 0.9)
	var skin := _textured_material("res://assets/textures/operator_skin.svg", Color(1.0, 0.94, 0.88), 0.95)
	var boots_mat := _textured_material("res://assets/textures/operator_boots.svg", Color(0.9, 0.95, 1.0), 0.92)
	var dark := _material(Color(0.035, 0.055, 0.075), 0.88)
	var armor := _material(Color(0.075, 0.12, 0.17), 0.82)
	var accent := _material(Color(0.04, 0.72, 0.9), 0.62)
	var hair := _material(Color(0.035, 0.028, 0.025), 0.98)

	# Botas e pernas: os pes ficam na altura zero e o topo da cabeca em 1,84 m.
	_box(Vector3(-0.14, 0.09, 0.035), Vector3(0.22, 0.17, 0.36), boots_mat)
	_box(Vector3(0.14, 0.09, 0.035), Vector3(0.22, 0.17, 0.36), boots_mat)
	_capsule(Vector3(-0.14, 0.34, 0.0), 0.105, 0.43, fabric)
	_capsule(Vector3(0.14, 0.34, 0.0), 0.105, 0.43, fabric)
	_capsule(Vector3(-0.14, 0.69, 0.0), 0.12, 0.43, fabric)
	_capsule(Vector3(0.14, 0.69, 0.0), 0.12, 0.43, fabric)

	# Quadril, tronco e colete.
	_box(Vector3(0.0, 0.91, 0.0), Vector3(0.43, 0.24, 0.27), dark)
	_capsule(Vector3(0.0, 1.25, 0.0), 0.235, 0.67, fabric)
	_box(Vector3(0.0, 1.27, 0.155), Vector3(0.39, 0.48, 0.105), armor)
	_box(Vector3(-0.115, 1.27, 0.215), Vector3(0.105, 0.16, 0.035), dark)
	_box(Vector3(0.115, 1.27, 0.215), Vector3(0.105, 0.16, 0.035), dark)
	_box(Vector3(0.0, 1.03, 0.17), Vector3(0.34, 0.08, 0.04), accent)
	_box(Vector3(0.0, 0.93, 0.16), Vector3(0.48, 0.09, 0.08), dark)

	# Bracos, ombros e luvas.
	_capsule(Vector3(-0.31, 1.43, 0.0), 0.115, 0.25, armor)
	_capsule(Vector3(0.31, 1.43, 0.0), 0.115, 0.25, armor)
	var left_arm := _capsule(Vector3(-0.38, 1.17, 0.015), 0.085, 0.48, fabric)
	left_arm.rotation.z = -0.10
	var right_arm := _capsule(Vector3(0.38, 1.17, 0.015), 0.085, 0.48, fabric)
	right_arm.rotation.z = 0.10
	_capsule(Vector3(-0.405, 0.91, 0.035), 0.075, 0.16, dark)
	_capsule(Vector3(0.405, 0.91, 0.035), 0.075, 0.16, dark)

	# Pescoco, rosto e cabelo/cobertura superior.
	_capsule(Vector3(0.0, 1.61, 0.0), 0.075, 0.16, skin)
	_sphere(Vector3(0.0, 1.73, 0.0), Vector3(0.245, 0.29, 0.235), skin)
	_sphere(Vector3(0.0, 1.84, -0.012), Vector3(0.25, 0.13, 0.24), hair)

	# Mochila compacta visivel de lado e por tras.
	_box(Vector3(0.0, 1.25, -0.205), Vector3(0.34, 0.43, 0.18), dark)
	_box(Vector3(0.0, 1.34, -0.305), Vector3(0.24, 0.18, 0.035), armor)
	_box(Vector3(0.0, 1.46, 0.218), Vector3(0.055, 0.12, 0.025), accent)

func _textured_material(path: String, tint: Color, roughness_value: float) -> StandardMaterial3D:
	var material := _material(tint, roughness_value)
	var texture := load(path) as Texture2D
	if texture != null:
		material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return material

func _material(tint: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness_value
	return material

func _box(at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = at
	item.material_override = material
	add_child(item)
	return item

func _capsule(at: Vector3, radius_value: float, height_value: float, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius_value
	mesh.height = height_value
	mesh.radial_segments = 12
	mesh.rings = 6
	item.mesh = mesh
	item.position = at
	item.material_override = material
	add_child(item)
	return item

func _sphere(at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	item.mesh = mesh
	item.position = at
	item.scale = dimensions
	item.material_override = material
	add_child(item)
	return item
