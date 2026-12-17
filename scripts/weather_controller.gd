extends Node3D

# Clima dinâmico leve para Android: ciclo solar, céu noturno, nuvens, chuva e vento.
enum WeatherState { CLEAR, CLOUDY, RAIN, STORM, HAIL, HURRICANE, TORNADO }

const DAY_LENGTH_SECONDS := 720.0
const TAU_VALUE := PI * 2.0

var elapsed := 0.0
var weather_timer := 999999.0
var automatic_weather_enabled := false
var disaster_damage_timer := 0.0
var damaged_structures: Dictionary = {}
var weather_state: int = WeatherState.CLEAR
var wind_direction := Vector3(1.0, 0.0, 0.0)
var wind_strength := 0.0
var lightning_flash := 0.0
var lightning_timer := 2.0
var lightning_bolt: MeshInstance3D
var lightning_bolt_timer := 0.0
var lightning_segment_material: StandardMaterial3D
var lightning_segment_nodes: Array[MeshInstance3D] = []
var thunder_player: AudioStreamPlayer3D
var rain_audio: AudioStreamPlayer3D
var tornado_wind_audio: AudioStreamPlayer3D
var hurricane_wind_audio: AudioStreamPlayer3D
var lightning_crack_audio: AudioStreamPlayer3D
var thunder_delay := -1.0
var rng := RandomNumberGenerator.new()

var world_environment: WorldEnvironment
var environment: Environment
var sky_material: ProceduralSkyMaterial
var procedural_sky: Sky
var clear_panorama_sky: Sky
var cloudy_panorama_sky: Sky
var sun: DirectionalLight3D
var moon_light: DirectionalLight3D
var moon: MeshInstance3D
var stars: MultiMeshInstance3D
var clouds: Array[MeshInstance3D] = []
var cloud_material: StandardMaterial3D
var rain: GPUParticles3D
var rain_process: ParticleProcessMaterial
var hail_particles: GPUParticles3D
var hail_process: ParticleProcessMaterial
var tornado: MeshInstance3D
var hurricane_vortex: Node3D
var hurricane_rings: Array[MeshInstance3D] = []
var hurricane_smoke: Array[MeshInstance3D] = []
var tornado_layers: Array[MeshInstance3D] = []
var weather_noise_texture: ImageTexture
var rain_streak_texture: ImageTexture
var hail_speckle_texture: ImageTexture
var last_applied_weather_state := -1

func _ready() -> void:
	add_to_group("weather_controller")
	rng.randomize()
	_build_weather_textures()
	_build_environment()
	_build_sky_objects()
	_build_rain()
	_build_hail()
	_build_weather_audio()
	_build_lightning()
	_update_weather_parameters()
	last_applied_weather_state = weather_state
	_update_weather_followers()

func _process(delta: float) -> void:
	elapsed += delta
	weather_timer -= delta
	if automatic_weather_enabled and weather_timer <= 0.0:
		_choose_weather()
	wind_direction = Vector3(cos(elapsed * 0.055), 0.0, sin(elapsed * 0.055)).normalized()
	_update_disaster_damage(delta)
	_update_day_night()
	_update_clouds(delta)
	if weather_state != last_applied_weather_state:
		_update_weather_parameters()
		last_applied_weather_state = weather_state
	_update_weather_followers()
	_update_lightning(delta)
	_update_weather_effects(delta)
	_update_weather_audio(delta)


func _build_weather_textures() -> void:
	# Texturas procedurais pequenas: não dependem de arquivos externos e pesam pouco no APK.
	weather_noise_texture = _make_noise_image_texture(128, 128, 731, true)
	rain_streak_texture = _make_streak_image_texture()
	hail_speckle_texture = _make_noise_image_texture(64, 64, 194, false)

func _make_noise_image_texture(width: int, height: int, seed_value: int, cloudy: bool) -> ImageTexture:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for y in range(height):
		for x in range(width):
			var wave := (sin(float(x) * 0.13) + cos(float(y) * 0.11) + sin(float(x + y) * 0.07)) / 6.0 + 0.5
			var grain := random.randf_range(-0.22, 0.22)
			var value := clampf(wave + grain, 0.0, 1.0)
			if not cloudy:
				value = clampf(0.55 + grain * 1.8, 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value, clampf(value * 0.9, 0.08, 0.9)))
	return ImageTexture.create_from_image(image)

func _make_streak_image_texture() -> ImageTexture:
	var image := Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var edge := minf(minf(float(y) / 8.0, float(63 - y) / 8.0), 1.0)
		for x in range(16):
			var across := 1.0 - absf(float(x) - 7.5) / 8.0
			var alpha := clampf(edge * across * 0.72, 0.0, 0.72)
			image.set_pixel(x, y, Color(0.78, 0.88, 1.0, alpha))
	return ImageTexture.create_from_image(image)

func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	procedural_sky = Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.20, 0.40, 0.68)
	sky_material.sky_horizon_color = Color(0.72, 0.79, 0.86)
	sky_material.ground_bottom_color = Color(0.12, 0.14, 0.17)
	sky_material.ground_horizon_color = Color(0.55, 0.58, 0.56)
	procedural_sky.sky_material = sky_material
	clear_panorama_sky = _make_panorama_sky("res://assets/materials/sky_clear.exr")
	cloudy_panorama_sky = _make_panorama_sky("res://assets/materials/sky_cloudy.exr")
	environment.sky = procedural_sky
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.0
	sun.shadow_enabled = false
	add_child(sun)

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.48, 0.58, 0.82)
	moon_light.light_energy = 0.0
	moon_light.shadow_enabled = false
	add_child(moon_light)


func _make_panorama_sky(texture_path: String) -> Sky:
	if not ResourceLoader.exists(texture_path):
		return null
	var panorama := load(texture_path) as Texture2D
	if panorama == null:
		return null
	var material := PanoramaSkyMaterial.new()
	material.panorama = panorama
	var sky := Sky.new()
	sky.sky_material = material
	return sky

func _select_sky_panorama(daylight: float) -> void:
	# HDRI panoramas de 1K: céu fotográfico durante o dia; céu procedural à noite.
	# O modo procedural continua como fallback caso o download/importação falhe.
	if daylight < 0.34:
		environment.sky = procedural_sky
	elif weather_state >= WeatherState.CLOUDY and cloudy_panorama_sky != null:
		environment.sky = cloudy_panorama_sky
	elif clear_panorama_sky != null:
		environment.sky = clear_panorama_sky
	else:
		environment.sky = procedural_sky

func _build_sky_objects() -> void:
	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 12.0
	moon_mesh.height = 24.0
	var moon_material := StandardMaterial3D.new()
	moon_material.albedo_color = Color(0.72, 0.78, 0.92)
	moon_material.emission_enabled = true
	moon_material.emission = Color(0.48, 0.56, 0.78)
	moon_material.emission_energy_multiplier = 0.7
	moon = MeshInstance3D.new()
	moon.mesh = moon_mesh
	moon.material_override = moon_material
	add_child(moon)

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.65
	star_mesh.height = 1.3
	var star_material := StandardMaterial3D.new()
	star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_material.albedo_color = Color(0.82, 0.88, 1.0)
	star_material.emission_enabled = true
	star_material.emission = Color(0.65, 0.75, 1.0)
	star_material.emission_energy_multiplier = 1.3
	stars = MultiMeshInstance3D.new()
	var star_multimesh := MultiMesh.new()
	star_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	star_multimesh.mesh = star_mesh
	star_multimesh.instance_count = 150
	for i in range(star_multimesh.instance_count):
		var angle := rng.randf_range(0.0, TAU_VALUE)
		var height := rng.randf_range(0.08, 1.0)
		var horizontal := sqrt(1.0 - height * height)
		var position := Vector3(cos(angle) * horizontal, height, sin(angle) * horizontal) * 460.0
		star_multimesh.set_instance_transform(i, Transform3D(Basis(), position))
	stars.multimesh = star_multimesh
	stars.material_override = star_material
	add_child(stars)

	cloud_material = StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.82, 0.86, 0.92, 0.90)
	cloud_material.albedo_texture = null
	cloud_material.roughness = 1.0
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(10):
		var cloud_mesh := SphereMesh.new()
		cloud_mesh.radius = 1.0
		cloud_mesh.height = 2.0
		var cloud := MeshInstance3D.new()
		cloud.mesh = cloud_mesh
		cloud.material_override = cloud_material
		cloud.scale = Vector3(54.0 + float(i % 3) * 20.0, 13.0 + float(i % 2) * 5.0, 34.0 + float(i % 2) * 12.0)
		cloud.position = Vector3(-300.0 + float(i) * 66.0, 105.0 + float(i % 3) * 11.0, -180.0 + float(i % 4) * 105.0)
		add_child(cloud)
		clouds.append(cloud)

	# Funil alto, largo e com camadas coloridas para continuar visível no céu e contra o solo.
	var funnel_mesh := CylinderMesh.new()
	funnel_mesh.top_radius = 43.0
	funnel_mesh.bottom_radius = 5.5
	funnel_mesh.height = 140.0
	var funnel_material := StandardMaterial3D.new()
	funnel_material.albedo_color = Color(0.72, 0.76, 0.80, 0.82)
	funnel_material.albedo_texture = weather_noise_texture
	funnel_material.uv1_scale = Vector3(3.5, 7.0, 1.0)
	funnel_material.roughness = 1.0
	funnel_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	funnel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tornado = MeshInstance3D.new()
	tornado.mesh = funnel_mesh
	tornado.material_override = funnel_material
	tornado.visible = false
	add_child(tornado)
	var layer_colors := [Color(0.28, 0.48, 0.62, 0.42), Color(0.72, 0.34, 0.22, 0.38), Color(0.48, 0.38, 0.62, 0.34)]
	for layer_index in range(layer_colors.size()):
		var layer_mesh := CylinderMesh.new()
		layer_mesh.top_radius = 36.0 - float(layer_index) * 6.0
		layer_mesh.bottom_radius = 4.0 + float(layer_index)
		layer_mesh.height = 128.0 - float(layer_index) * 12.0
		var layer_material := StandardMaterial3D.new()
		layer_material.albedo_color = layer_colors[layer_index]
		layer_material.albedo_texture = weather_noise_texture
		layer_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		layer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		layer_material.roughness = 1.0
		var layer_node := MeshInstance3D.new()
		layer_node.mesh = layer_mesh
		layer_node.material_override = layer_material
		layer_node.position.y = float(layer_index) * 2.0
		tornado.add_child(layer_node)
		tornado_layers.append(layer_node)

	# Nuvem gigante branca e volumosa, com puffs sobrepostos girando como um furacão.
	hurricane_vortex = Node3D.new()
	hurricane_vortex.visible = false
	add_child(hurricane_vortex)
	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(0.88, 0.91, 0.94, 0.72)
	smoke_material.albedo_texture = weather_noise_texture
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_material.roughness = 1.0
	var smoke_positions := [Vector3.ZERO, Vector3(34, 4, 0), Vector3(-34, 2, 0), Vector3(0, 3, 34), Vector3(0, 1, -34), Vector3(24, 8, 24), Vector3(-24, 7, -24), Vector3(24, 5, -24), Vector3(-24, 6, 24)]
	for smoke_index in range(smoke_positions.size()):
		var smoke_mesh := SphereMesh.new()
		smoke_mesh.radius = 1.0
		smoke_mesh.height = 2.0
		var smoke := MeshInstance3D.new()
		smoke.mesh = smoke_mesh
		smoke.material_override = smoke_material
		if smoke_index == 0:
			smoke.scale = Vector3(66.0, 19.0, 66.0)
		else:
			smoke.scale = Vector3(34.0, 16.0, 31.0)
		smoke.position = smoke_positions[smoke_index] + Vector3(0, 25, 0)
		hurricane_vortex.add_child(smoke)
		hurricane_smoke.append(smoke)
	for i in range(3):
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 10.0
		ring_mesh.outer_radius = 13.0
		ring_mesh.rings = 28
		ring_mesh.ring_segments = 8
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.rotation_degrees.x = 90.0
		ring.position.y = float(i) * 7.0
		ring.scale = Vector3(2.0 + float(i) * 1.25, 1.0, 2.0 + float(i) * 1.25)
		var ring_material := StandardMaterial3D.new()
		ring_material.albedo_color = Color(0.42, 0.46, 0.52, 0.30)
		ring_material.albedo_texture = weather_noise_texture
		ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_material.roughness = 1.0
		ring.material_override = ring_material
		hurricane_vortex.add_child(ring)
		hurricane_rings.append(ring)

func _build_rain() -> void:
	rain_process = ParticleProcessMaterial.new()
	rain_process.direction = Vector3(0.0, -1.0, 0.0)
	rain_process.spread = 5.0
	rain_process.initial_velocity_min = 24.0
	rain_process.initial_velocity_max = 32.0
	rain_process.gravity = Vector3(0.0, -9.8, 0.0)
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(75.0, 22.0, 75.0)
	rain_process.scale_min = 0.65
	rain_process.scale_max = 1.0
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.075, 1.8, 0.075)
	var drop_material := StandardMaterial3D.new()
	drop_material.albedo_color = Color(0.78, 0.88, 1.0, 0.96)
	drop_material.emission_enabled = true
	drop_material.emission = Color(0.34, 0.48, 0.68)
	drop_material.emission_energy_multiplier = 0.35
	drop_material.albedo_texture = rain_streak_texture
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_material.roughness = 1.0
	drop_mesh.material = drop_material
	rain = GPUParticles3D.new()
	rain.amount = 420
	rain.lifetime = 1.8
	rain.visibility_aabb = AABB(Vector3(-100.0, -85.0, -100.0), Vector3(200.0, 180.0, 200.0))
	rain.local_coords = true
	rain.process_material = rain_process
	rain.draw_pass_1 = drop_mesh
	rain.emitting = false
	add_child(rain)


func _build_hail() -> void:
	hail_process = ParticleProcessMaterial.new()
	hail_process.direction = Vector3(0.0, -1.0, 0.0)
	hail_process.spread = 12.0
	hail_process.initial_velocity_min = 16.0
	hail_process.initial_velocity_max = 25.0
	hail_process.gravity = Vector3(0.0, -18.0, 0.0)
	hail_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	hail_process.emission_box_extents = Vector3(70.0, 18.0, 70.0)
	hail_process.scale_min = 0.8
	hail_process.scale_max = 1.5
	var ice_mesh := SphereMesh.new()
	ice_mesh.radius = 0.28
	ice_mesh.height = 0.56
	var ice_material := StandardMaterial3D.new()
	ice_material.albedo_color = Color(0.88, 0.94, 1.0)
	ice_material.emission_enabled = true
	ice_material.emission = Color(0.48, 0.62, 0.82)
	ice_material.emission_energy_multiplier = 0.22
	ice_mesh.material = ice_material
	ice_material.albedo_texture = hail_speckle_texture
	ice_material.roughness = 0.88
	ice_material.metallic = 0.0
	hail_particles = GPUParticles3D.new()
	hail_particles.amount = 220
	hail_particles.lifetime = 2.4
	hail_particles.visibility_aabb = AABB(Vector3(-100.0, -85.0, -100.0), Vector3(200.0, 180.0, 200.0))
	hail_particles.local_coords = true
	hail_particles.process_material = hail_process
	hail_particles.draw_pass_1 = ice_mesh
	hail_particles.emitting = false
	add_child(hail_particles)


func _can_control_weather(actor: Node) -> bool:
	# Permissão temporária para o personagem local de teste.
	# Em multiplayer, a validação final deve ser feita pelo servidor.
	return actor != null and (actor.is_in_group("weather_test_controller") or actor.is_in_group("server_admin") or actor.is_in_group("server_leader"))


# API para o futuro painel administrativo. O servidor deve validar o cargo antes de chamar.
func admin_set_weather(actor: Node, weather_name: String) -> bool:
	if not _can_control_weather(actor):
		return false
	var normalized := weather_name.strip_edges().to_lower()
	var states := {"sol": WeatherState.CLEAR, "limpo": WeatherState.CLEAR, "nublado": WeatherState.CLOUDY, "chuva": WeatherState.RAIN, "tempestade": WeatherState.STORM, "granizo": WeatherState.HAIL, "furacao": WeatherState.HURRICANE, "furacão": WeatherState.HURRICANE, "tornado": WeatherState.TORNADO}
	if not states.has(normalized):
		return false
	weather_state = int(states[normalized])
	automatic_weather_enabled = false
	weather_timer = 999999.0
	_update_weather_parameters()
	return true


func admin_set_time(actor: Node, hour: float) -> bool:
	if not _can_control_weather(actor):
		return false
	var safe_hour := fposmod(hour, 24.0)
	elapsed = (safe_hour / 24.0) * DAY_LENGTH_SECONDS
	_update_day_night()
	return true


func admin_enable_automatic_weather(actor: Node, enabled: bool) -> bool:
	if not _can_control_weather(actor):
		return false
	automatic_weather_enabled = enabled
	if enabled:
		weather_timer = 90.0
	return true


func _choose_weather() -> void:
	var roll := rng.randi_range(0, 99)
	if roll < 42:
		weather_state = WeatherState.CLEAR
	elif roll < 62:
		weather_state = WeatherState.CLOUDY
	elif roll < 79:
		weather_state = WeatherState.RAIN
	elif roll < 89:
		weather_state = WeatherState.STORM
	elif roll < 93:
		weather_state = WeatherState.HAIL
	elif roll < 97:
		weather_state = WeatherState.HURRICANE
	else:
		weather_state = WeatherState.TORNADO
	weather_timer = 85.0 if weather_state == WeatherState.TORNADO else rng.randf_range(90.0, 160.0)

func _update_day_night() -> void:
	var time_of_day := fposmod(elapsed / DAY_LENGTH_SECONDS, 1.0)
	var daylight := maxf(0.0, sin((time_of_day - 0.25) * TAU_VALUE))
	var night := 1.0 - daylight
	_select_sky_panorama(daylight)
	sun.rotation_degrees = Vector3(90.0 - time_of_day * 360.0, -32.0, 0.0)
	moon_light.rotation_degrees = sun.rotation_degrees + Vector3(180.0, 0.0, 0.0)
	sun.light_energy = 0.025 + daylight * 1.05
	moon_light.light_energy = night * 0.17
	environment.ambient_light_energy = 0.10 + daylight * 0.53 + night * 0.035
	sky_material.sky_top_color = Color(0.015, 0.025, 0.075).lerp(Color(0.20, 0.40, 0.68), daylight)
	sky_material.sky_horizon_color = Color(0.07, 0.09, 0.17).lerp(Color(0.72, 0.79, 0.86), daylight)
	sky_material.ground_bottom_color = Color(0.025, 0.03, 0.045).lerp(Color(0.12, 0.14, 0.17), daylight)
	sky_material.ground_horizon_color = Color(0.06, 0.075, 0.12).lerp(Color(0.55, 0.58, 0.56), daylight)
	stars.visible = daylight < 0.10
	moon.visible = daylight < 0.22
	var focus := _focus_position()
	moon.global_position = focus + Vector3(-260.0, 270.0, -360.0)
	stars.global_position = focus
	var night_factor := 1.0 - daylight
	for street_light in get_tree().get_nodes_in_group("weather_street_lights"):
		var light := street_light as OmniLight3D
		if light != null:
			light.light_energy = night_factor * 0.85

func _update_clouds(delta: float) -> void:
	var cover := 0.18
	match weather_state:
		WeatherState.CLOUDY:
			cover = 0.62
		WeatherState.RAIN:
			cover = 0.78
		WeatherState.STORM, WeatherState.HAIL, WeatherState.HURRICANE, WeatherState.TORNADO:
			cover = 0.96
	var drift := 2.0 + wind_strength * 0.55
	var focus := _focus_position()
	for cloud in clouds:
		cloud.position.x += wind_direction.x * drift * delta
		cloud.position.z += wind_direction.z * drift * delta
		# Mantém a cobertura de nuvens sobre a região onde o jogador está,
		# inclusive quando ele atravessa a avenida entre as duas cidades.
		if cloud.global_position.x > focus.x + 380.0:
			cloud.global_position.x = focus.x - 380.0
		elif cloud.global_position.x < focus.x - 380.0:
			cloud.global_position.x = focus.x + 380.0
		if cloud.global_position.z > focus.z + 300.0:
			cloud.global_position.z = focus.z - 300.0
		elif cloud.global_position.z < focus.z - 300.0:
			cloud.global_position.z = focus.z + 300.0

func _update_weather_parameters() -> void:
	match weather_state:
		WeatherState.CLEAR:
			wind_strength = 0.4
		WeatherState.CLOUDY:
			wind_strength = 1.8
		WeatherState.RAIN:
			wind_strength = 3.0
		WeatherState.STORM:
			wind_strength = 7.0
		WeatherState.HAIL:
			wind_strength = 5.0
		WeatherState.HURRICANE:
			wind_strength = 12.0
		WeatherState.TORNADO:
			wind_strength = 8.0
	cloud_material.albedo_color = Color(0.86, 0.89, 0.94, 0.18)
	var cover := 0.18
	match weather_state:
		WeatherState.CLOUDY: cover = 0.62
		WeatherState.RAIN: cover = 0.78
		WeatherState.STORM, WeatherState.HAIL, WeatherState.HURRICANE, WeatherState.TORNADO: cover = 0.96
	cloud_material.albedo_color = Color(0.86, 0.89, 0.94, cover)
	var rain_amount := 0.0
	var hail_active := weather_state == WeatherState.HAIL
	if weather_state == WeatherState.RAIN:
		rain_amount = 0.55
	elif weather_state == WeatherState.STORM:
		rain_amount = 0.82
	elif weather_state == WeatherState.HAIL:
		rain_amount = 0.7
	elif weather_state == WeatherState.HURRICANE or weather_state == WeatherState.TORNADO:
		rain_amount = 1.0
	rain.emitting = rain_amount > 0.0
	hail_particles.emitting = hail_active
	hail_process.direction = Vector3(wind_direction.x * 0.3, -1.0, wind_direction.z * 0.3).normalized()
	rain.amount = 260 if rain_amount < 0.7 else 420
	rain_process.initial_velocity_min = 18.0 + rain_amount * 12.0
	rain_process.initial_velocity_max = 24.0 + rain_amount * 15.0
	tornado.visible = weather_state == WeatherState.TORNADO
	hurricane_vortex.visible = weather_state == WeatherState.HURRICANE
	var wetness := 0.0
	if weather_state == WeatherState.RAIN:
		wetness = 0.45
	elif weather_state == WeatherState.STORM or weather_state == WeatherState.HAIL:
		wetness = 0.75
	elif weather_state == WeatherState.HURRICANE or weather_state == WeatherState.TORNADO:
		wetness = 1.0
	if get_parent() != null and get_parent().has_method("set_weather_wetness"):
		get_parent().call("set_weather_wetness", wetness)

func _update_weather_followers() -> void:
	var focus := _focus_position()
	rain.global_position = focus + Vector3(0.0, 32.0, 0.0)
	hail_particles.global_position = focus + Vector3(0.0, 36.0, 0.0)
	hail_process.direction = Vector3(wind_direction.x * 0.3, -1.0, wind_direction.z * 0.3).normalized()
	rain_process.direction = Vector3(wind_direction.x * 0.45, -1.0, wind_direction.z * 0.45).normalized()
	hurricane_vortex.global_position = focus + Vector3(0.0, 0.0, 0.0)
	if tornado.visible:
		tornado.global_position = focus + Vector3(0.0, 70.0, 0.0)




func _build_weather_audio() -> void:
	# Camadas sonoras separadas para cada fenômeno. Os loops são leves e gerados uma única vez.
	rain_audio = AudioStreamPlayer3D.new()
	rain_audio.name = "RainAmbience"
	rain_audio.max_distance = 1100.0
	rain_audio.unit_size = 90.0
	rain_audio.volume_db = -80.0
	rain_audio.stream = _make_weather_loop("rain")
	add_child(rain_audio)

	tornado_wind_audio = AudioStreamPlayer3D.new()
	tornado_wind_audio.name = "TornadoHowlingWind"
	tornado_wind_audio.max_distance = 1500.0
	tornado_wind_audio.unit_size = 150.0
	tornado_wind_audio.volume_db = -80.0
	tornado_wind_audio.stream = _make_weather_loop("tornado")
	add_child(tornado_wind_audio)

	hurricane_wind_audio = AudioStreamPlayer3D.new()
	hurricane_wind_audio.name = "HurricaneGaleWind"
	hurricane_wind_audio.max_distance = 1800.0
	hurricane_wind_audio.unit_size = 180.0
	hurricane_wind_audio.volume_db = -80.0
	hurricane_wind_audio.stream = _make_weather_loop("hurricane")
	add_child(hurricane_wind_audio)

	lightning_crack_audio = AudioStreamPlayer3D.new()
	lightning_crack_audio.name = "LightningElectricalCrack"
	lightning_crack_audio.max_distance = 1800.0
	lightning_crack_audio.unit_size = 120.0
	lightning_crack_audio.volume_db = -5.0
	lightning_crack_audio.stream = _make_lightning_crack_stream()
	add_child(lightning_crack_audio)


func _make_weather_loop(kind: String) -> AudioStreamWAV:
	# Ruído filtrado em camadas, gotas/transientes e rajadas moduladas para evitar um chiado constante.
	var sample_rate := 16000
	var seconds := 8
	var sample_count := sample_rate * seconds
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var audio_rng := RandomNumberGenerator.new()
	audio_rng.randomize()
	var low := 0.0
	var mid := 0.0
	var high := 0.0
	var phase := 0.0
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var white := audio_rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.012 if kind != "rain" else 0.035)
		mid = lerpf(mid, white, 0.11)
		high = lerpf(high, white, 0.42)
		var sample_value := 0.0
		if kind == "rain":
			var patter := mid * 0.50 + high * 0.22 + low * 0.20
			# Pequenas gotas irregulares dão textura à chuva sem estalos repetidos em padrão.
			if audio_rng.randf() > 0.997:
				patter += audio_rng.randf_range(0.18, 0.62)
			sample_value = patter * (0.90 + 0.08 * sin(t * TAU_VALUE * 0.17))
		elif kind == "tornado":
			phase += TAU_VALUE * (0.22 + 0.10 * sin(t * TAU_VALUE * 0.13)) / float(sample_rate)
			var howl := sin(phase) * 0.20 + sin(phase * 1.51 + 0.7) * 0.09
			var gust := 0.58 + 0.26 * sin(t * TAU_VALUE * 0.31) + 0.12 * sin(t * TAU_VALUE * 0.73)
			sample_value = (low * 0.78 + mid * 0.20 + howl) * gust
		else:
			var gust := 0.62 + 0.22 * sin(t * TAU_VALUE * 0.12) + 0.16 * sin(t * TAU_VALUE * 0.27 + 1.4)
			var deep_gale := sin(t * TAU_VALUE * 38.0) * 0.07 + sin(t * TAU_VALUE * 53.0) * 0.04
			sample_value = (low * 0.88 + mid * 0.24 + deep_gale) * gust
		var pcm := int(clampf(sample_value * 12500.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, pcm)
	var stream := AudioStreamWAV.new()
	stream.data = data
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream


func _make_lightning_crack_stream() -> AudioStreamWAV:
	# Estalo agudo e muito curto do raio; o trovão grave vem depois, separado.
	var sample_rate := 22050
	var sample_count := int(sample_rate * 0.42)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var audio_rng := RandomNumberGenerator.new()
	audio_rng.randomize()
	var low := 0.0
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		low = lerpf(low, audio_rng.randf_range(-1.0, 1.0), 0.48)
		var crack := audio_rng.randf_range(-1.0, 1.0) * exp(-t * 22.0)
		var snap := sin(t * TAU_VALUE * (1750.0 - 900.0 * t)) * exp(-t * 18.0)
		var pcm := int(clampf((crack * 0.48 + snap * 0.36 + low * 0.16) * 19000.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, pcm)
	var stream := AudioStreamWAV.new()
	stream.data = data
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	return stream


func _update_weather_audio(delta: float) -> void:
	var rain_active := weather_state == WeatherState.RAIN or weather_state == WeatherState.STORM or weather_state == WeatherState.HAIL or weather_state == WeatherState.HURRICANE or weather_state == WeatherState.TORNADO
	var tornado_active := weather_state == WeatherState.TORNADO
	var hurricane_active := weather_state == WeatherState.HURRICANE
	rain_audio.global_position = _focus_position()
	tornado_wind_audio.global_position = _focus_position()
	hurricane_wind_audio.global_position = _focus_position()
	_set_loop_audio(rain_audio, rain_active, -15.0 if weather_state == WeatherState.RAIN else -11.0 if rain_active else -80.0)
	_set_loop_audio(tornado_wind_audio, tornado_active, -7.0)
	_set_loop_audio(hurricane_wind_audio, hurricane_active, -8.0)
	if thunder_delay >= 0.0:
		thunder_delay -= delta
		if thunder_delay <= 0.0:
			thunder_delay = -1.0
			if thunder_player != null:
				thunder_player.global_position = _focus_position()
				thunder_player.play()


func _set_loop_audio(player: AudioStreamPlayer3D, active: bool, target_db: float) -> void:
	if player == null:
		return
	if active:
		if not player.playing:
			player.play()
		player.volume_db = target_db
	else:
		if player.playing:
			player.stop()
		player.volume_db = -80.0

func _build_lightning() -> void:
	# Raio procedural em zigue-zague com ramificações; sem textura ou modelo externo.
	var bolt_mesh := ImmediateMesh.new()
	lightning_bolt = MeshInstance3D.new()
	lightning_bolt.name = "VisibleLightningBolt"
	lightning_bolt.mesh = bolt_mesh
	var bolt_material := StandardMaterial3D.new()
	bolt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_material.albedo_color = Color(0.72, 0.88, 1.0, 1.0)
	bolt_material.emission_enabled = true
	bolt_material.emission = Color(0.55, 0.78, 1.0)
	bolt_material.emission_energy_multiplier = 5.0
	lightning_segment_material = bolt_material
	lightning_bolt.material_override = bolt_material
	lightning_bolt.visible = false
	add_child(lightning_bolt)

	thunder_player = AudioStreamPlayer3D.new()
	thunder_player.name = "ProceduralThunder"
	thunder_player.volume_db = -1.0
	thunder_player.max_distance = 1800.0
	thunder_player.unit_size = 120.0
	thunder_player.stream = _make_thunder_stream()
	add_child(thunder_player)

func _make_thunder_stream() -> AudioStreamWAV:
	# Ruído grave com queda gradual, sintetizado localmente para não depender de arquivos.
	var sample_rate := 22050
	var sample_count := sample_rate
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var noise_rng := RandomNumberGenerator.new()
	noise_rng.randomize()
	var low_pass := 0.0
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var envelope := exp(-t * 2.8) * minf(t * 18.0, 1.0)
		low_pass = lerpf(low_pass, noise_rng.randf_range(-1.0, 1.0), 0.075)
		var rumble := low_pass * 0.72 + sin(t * TAU_VALUE * 48.0) * 0.18 + sin(t * TAU_VALUE * 31.0) * 0.10
		var sample_value := int(clampf(rumble * envelope * 17000.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, sample_value)
	var stream := AudioStreamWAV.new()
	stream.data = data
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	return stream

func _add_lightning_segment(point_a: Vector3, point_b: Vector3, radius: float) -> void:
	var direction := point_b - point_a
	var segment_length := direction.length()
	if segment_length < 0.1:
		return
	# Halo azul largo por trás do núcleo branco: dá volume ao raio sem uma linha fina.
	var glow_mesh := CylinderMesh.new()
	glow_mesh.top_radius = radius * 2.8
	glow_mesh.bottom_radius = radius * 3.4
	glow_mesh.height = segment_length * 1.015
	glow_mesh.radial_segments = 7
	var glow_material := StandardMaterial3D.new()
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_material.albedo_color = Color(0.20, 0.48, 1.0, 0.34)
	glow_material.emission_enabled = true
	glow_material.emission = Color(0.12, 0.38, 1.0)
	glow_material.emission_energy_multiplier = 4.0
	var glow := MeshInstance3D.new()
	glow.mesh = glow_mesh
	glow.material_override = glow_material
	glow.position = (point_a + point_b) * 0.5
	glow.quaternion = Quaternion(Vector3.UP, direction.normalized())
	lightning_bolt.add_child(glow)
	lightning_segment_nodes.append(glow)

	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = radius * 1.05
	core_mesh.bottom_radius = radius * 1.35
	core_mesh.height = segment_length
	core_mesh.radial_segments = 6
	var core_material := StandardMaterial3D.new()
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.albedo_color = Color(0.92, 0.97, 1.0)
	core_material.emission_enabled = true
	core_material.emission = Color(0.72, 0.88, 1.0)
	core_material.emission_energy_multiplier = 7.0
	var core := MeshInstance3D.new()
	core.mesh = core_mesh
	core.material_override = core_material
	core.position = (point_a + point_b) * 0.5
	core.quaternion = Quaternion(Vector3.UP, direction.normalized())
	lightning_bolt.add_child(core)
	lightning_segment_nodes.append(core)

func _show_lightning_bolt() -> void:
	if lightning_bolt == null:
		return
	for old_segment in lightning_segment_nodes:
		if is_instance_valid(old_segment):
			old_segment.queue_free()
	lightning_segment_nodes.clear()
	var focus := _focus_position()
	var strike_x := rng.randf_range(-85.0, 85.0)
	var strike_z := rng.randf_range(-85.0, 85.0)
	var start := focus + Vector3(strike_x, 150.0, strike_z)
	var finish := focus + Vector3(strike_x + rng.randf_range(-18.0, 18.0), 1.5, strike_z + rng.randf_range(-18.0, 18.0))
	var mesh := lightning_bolt.mesh as ImmediateMesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var points: Array[Vector3] = [start]
	var segments := 15
	for i in range(1, segments):
		var ratio := float(i) / float(segments)
		var point := start.lerp(finish, ratio)
		point.x += rng.randf_range(-10.0, 10.0)
		point.z += rng.randf_range(-10.0, 10.0)
		points.append(point)
	points.append(finish)
	for i in range(points.size() - 1):
		mesh.surface_add_vertex(points[i])
		mesh.surface_add_vertex(points[i + 1])
		_add_lightning_segment(points[i], points[i + 1], 0.72)
		if i in [2, 5, 8, 11, 13]:
			var branch_end := points[i] + Vector3(rng.randf_range(-30.0, 30.0), -rng.randf_range(16.0, 42.0), rng.randf_range(-30.0, 30.0))
			mesh.surface_add_vertex(points[i])
			mesh.surface_add_vertex(branch_end)
			_add_lightning_segment(points[i], branch_end, 0.82)
			if i in [5, 11]:
				var twig_end := branch_end + Vector3(rng.randf_range(-14.0, 14.0), -rng.randf_range(8.0, 18.0), rng.randf_range(-14.0, 14.0))
				mesh.surface_add_vertex(branch_end)
				mesh.surface_add_vertex(twig_end)
				_add_lightning_segment(branch_end, twig_end, 0.42)
	mesh.surface_end()
	lightning_bolt.visible = true
	lightning_bolt_timer = 0.42
	thunder_delay = rng.randf_range(0.55, 1.35)
	if lightning_crack_audio != null:
		lightning_crack_audio.global_position = finish
		lightning_crack_audio.play()
	# O trovão chega depois do clarão, simulando a propagação do som.

func _update_lightning(delta: float) -> void:
	lightning_timer -= delta
	lightning_flash = maxf(0.0, lightning_flash - delta)
	lightning_bolt_timer = maxf(0.0, lightning_bolt_timer - delta)
	if lightning_bolt != null and lightning_bolt_timer <= 0.0:
		lightning_bolt.visible = false
	if weather_state >= WeatherState.STORM and lightning_timer <= 0.0:
		lightning_timer = rng.randf_range(2.2, 4.8)
		lightning_flash = 0.24
		_show_lightning_bolt()
	var time_of_day := fposmod(elapsed / DAY_LENGTH_SECONDS, 1.0)
	var daylight := maxf(0.0, sin((time_of_day - 0.25) * TAU_VALUE))
	var night := 1.0 - daylight
	var flash_energy := 2.2 if lightning_flash > 0.0 else 0.0
	sun.light_energy = 0.025 + daylight * 1.05 + flash_energy
	environment.ambient_light_energy = 0.10 + daylight * 0.53 + night * 0.035 + flash_energy * 0.55

func _update_weather_effects(delta: float) -> void:
	if weather_state == WeatherState.HURRICANE:
		wind_direction = Vector3(cos(elapsed * 0.24), 0.0, sin(elapsed * 0.24)).normalized()
	if tornado.visible:
		tornado.rotation.y += delta * 0.7
	if hurricane_vortex.visible:
		hurricane_vortex.rotation.y += delta * 0.32
		for i in range(hurricane_rings.size()):
			hurricane_rings[i].rotation.y += delta * (0.45 if i % 2 == 0 else -0.35)
	_apply_disaster_forces(delta)

func _focus_position() -> Vector3:
	var focus_node := get_tree().get_first_node_in_group("weather_focus") as Node3D
	if focus_node != null:
		return focus_node.global_position
	return Vector3.ZERO

func get_wind_force(target_position: Vector3) -> Vector3:
	var force := wind_direction * wind_strength
	force += wind_direction * sin(elapsed * 1.7) * wind_strength * 0.16
	if weather_state == WeatherState.TORNADO or weather_state == WeatherState.HURRICANE:
		var center := tornado.global_position + Vector3(0.0, -68.0, 0.0) if weather_state == WeatherState.TORNADO else _focus_position()
		var offset := target_position - center
		offset.y = 0.0
		var distance := offset.length()
		var radius := 190.0 if weather_state == WeatherState.TORNADO else 260.0
		if distance < radius:
			var influence := 1.0 - distance / radius
			var tangent := Vector3(-offset.z, 0.0, offset.x).normalized()
			if tangent.length_squared() < 0.01:
				tangent = Vector3(cos(elapsed), 0.0, sin(elapsed))
			force += tangent * ((34.0 if weather_state == WeatherState.TORNADO else 24.0) * influence)
			if distance > 0.1:
				force -= offset.normalized() * (14.0 * influence)
			force.y += (34.0 if weather_state == WeatherState.TORNADO else 17.0) * influence
	return force.limit_length(58.0)


func _apply_disaster_forces(delta: float) -> void:
	if weather_state != WeatherState.HURRICANE and weather_state != WeatherState.TORNADO:
		return
	for vehicle_node in get_tree().get_nodes_in_group("weather_vehicles"):
		var vehicle := vehicle_node as RigidBody3D
		if vehicle == null or vehicle.freeze:
			continue
		var distance := vehicle.global_position.distance_to(_focus_position())
		var influence := clampf(1.0 - distance / 260.0, 0.0, 1.0)
		if weather_state == WeatherState.TORNADO:
			var offset := vehicle.global_position - tornado.global_position
			influence = clampf(1.0 - Vector2(offset.x, offset.z).length() / 150.0, 0.0, 1.0)
		if influence > 0.0:
			var force := get_wind_force(vehicle.global_position) * vehicle.mass * (2.2 + influence * 4.0)
			force.y += vehicle.mass * influence * (18.0 if weather_state == WeatherState.TORNADO else 5.0)
			vehicle.apply_central_force(force)
			vehicle.apply_torque(Vector3(0.0, influence * 450.0, influence * 180.0))
	for player_node in get_tree().get_nodes_in_group("rp_players"):
		if not player_node is Node3D:
			continue
		var player := player_node as Node3D
		var player_force := get_wind_force(player.global_position)
		# CharacterBody3D recebe o vento no próprio controlador de movimento
		# para evitar aplicar a mesma força duas vezes por frame.
		if player is RigidBody3D:
			var player_rigid := player as RigidBody3D
			player_rigid.apply_central_force(player_force * player_rigid.mass * 2.0)
		var distance_to_storm := player.global_position.distance_to(_focus_position())
		if weather_state == WeatherState.TORNADO:
			distance_to_storm = Vector2((player.global_position - tornado.global_position).x, (player.global_position - tornado.global_position).z).length()
		if distance_to_storm < 145.0 and player.has_method("apply_weather_damage"):
			player.call("apply_weather_damage", 3.0 * delta)


func _update_disaster_damage(delta: float) -> void:
	for structure_variant in damaged_structures.keys():
		var structure := structure_variant as Node3D
		var data: Dictionary = damaged_structures[structure_variant]
		data["remaining"] = float(data["remaining"]) - delta
		if float(data["remaining"]) <= 0.0:
			if is_instance_valid(structure):
				structure.visible = true
			var debris := data["debris"] as Node3D
			if is_instance_valid(debris):
				debris.queue_free()
			damaged_structures.erase(structure_variant)
		else:
			damaged_structures[structure_variant] = data
	if weather_state != WeatherState.HURRICANE and weather_state != WeatherState.TORNADO:
		return
	disaster_damage_timer -= delta
	if disaster_damage_timer > 0.0:
		return
	disaster_damage_timer = 0.55
	var center := tornado.global_position + Vector3(0.0, -70.0, 0.0) if weather_state == WeatherState.TORNADO else _focus_position()
	var radius := 190.0 if weather_state == WeatherState.TORNADO else 250.0
	var approach_margin := 5.0 # começa a quebrar 5 metros antes da borda de alcance
	var closest: Node3D = null
	var closest_distance := radius + approach_margin
	for structure_node in get_tree().get_nodes_in_group("weather_destructible"):
		var structure := structure_node as Node3D
		if structure == null or damaged_structures.has(structure):
			continue
		var distance := Vector2(structure.global_position.x - center.x, structure.global_position.z - center.z).length()
		if distance < closest_distance:
			closest = structure
			closest_distance = distance
	if closest != null:
		_damage_structure(closest)


func _damage_structure(structure: Node3D) -> void:
	structure.visible = false
	var debris := Node3D.new()
	debris.name = "TemporaryStormDebris"
	debris.global_position = structure.global_position
	add_child(debris)
	var colors := [Color(0.43, 0.40, 0.35), Color(0.58, 0.54, 0.47), Color(0.28, 0.29, 0.29)]
	for i in range(10):
		var shard := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rng.randf_range(1.5, 4.0), rng.randf_range(0.6, 2.2), rng.randf_range(1.2, 3.5))
		shard.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[rng.randi_range(0, colors.size() - 1)]
		material.roughness = 0.95
		shard.material_override = material
		shard.position = Vector3(rng.randf_range(-13.0, 13.0), rng.randf_range(0.2, 5.0), rng.randf_range(-12.0, 12.0))
		shard.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, TAU_VALUE), rng.randf_range(-0.5, 0.5))
		debris.add_child(shard)
	damaged_structures[structure] = {"remaining": 38.0, "debris": debris}
