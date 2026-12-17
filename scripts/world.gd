extends Node3D

const ROAD_DARK := Color(0.105, 0.11, 0.12)
const SIDEWALK := Color(0.58, 0.57, 0.53)
const WINDOW := Color(0.20, 0.42, 0.58)
const TRUNK := Color(0.30, 0.19, 0.11)
const LEAF := Color(0.16, 0.38, 0.19)

var progress_save_timer := 0.0
var _grass_material_cache: StandardMaterial3D
var _dirt_material_cache: StandardMaterial3D
var _asphalt_material_cache: StandardMaterial3D
var _highway_material_cache: StandardMaterial3D
var _facade_material_cache: StandardMaterial3D
var _brick_material_cache: StandardMaterial3D
var _roof_material_cache: StandardMaterial3D
var _wood_material_cache: StandardMaterial3D
var _concrete_material_cache: StandardMaterial3D


var game_minutes := 480.0
var sun_light: DirectionalLight3D
var world_environment: WorldEnvironment
var street_lamps: Array[OmniLight3D] = []
var navigation_active := false
var navigation_target := Vector3.ZERO
var navigation_target_name := ""
var territory_war_marker: Node3D
var territory_war_blink := 0.0

func _ready() -> void:
    var saved_player := get_node_or_null("Player") as CharacterBody3D
    if saved_player != null:
        # Um save antigo pode ter gravado o centro do personagem dentro do chão.
        # Mantém o jogador acima do piso para a cápsula de colisão iniciar livre.
        var spawn_position: Vector3 = RPState.player_position
        spawn_position.y = maxf(spawn_position.y, 1.0)
        if absf(spawn_position.x) > 90.0 or spawn_position.z < -140.0 or spawn_position.z > 190.0:
            spawn_position = Vector3(0.0, 1.0, 0.0)
        saved_player.global_position = spawn_position
        saved_player.velocity = Vector3.ZERO
    _make_environment()
    _make_ground()
    _make_regional_world()
    _make_streets()
    _make_neighborhood()
    _make_nova_aurora()
    _make_vehicle_dealerships()
    _make_crosswalks()
    _make_traffic_lights()
    _make_player_parking_spots()
    # Ativa trânsito e veículos estacionados; quantidade limitada para manter FPS no Android.
    _make_traffic()
    _make_street_parking()
    _make_residential_homes()
    _make_shop_interior()
    _make_house_interior()
    var owner_sign := Label3D.new()
    owner_sign.name = "HomeOwnerSign"
    owner_sign.position = Vector3(-82, 3.2, 62.8)
    owner_sign.text = "PROPRIETÁRIO: " + RPNetwork.home_owner_name if not RPNetwork.home_owner_name.is_empty() else "CASA À VENDA"
    owner_sign.font_size = 24
    owner_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(owner_sign)
    _make_parked_car()
    _make_delivery_marker()
    _make_bank_atm()
    _make_garage()
    _make_territory_war_marker()
    RPNetwork.territory_war_changed.connect(_update_territory_war_marker)
    _update_territory_war_marker(RPNetwork.get_territory_war_state())

func _make_environment() -> void:
    # Iluminação natural mais cinematográfica, mantendo o renderizador leve para Android.
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-43, -32, 0)
    sun_light.light_color = Color(1.0, 0.91, 0.78)
    sun_light.light_energy = 1.15
    sun_light.shadow_enabled = true
    sun_light.shadow_bias = 0.035
    sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun_light.directional_shadow_max_distance = 250.0
    add_child(sun_light)

    world_environment = WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.075, 0.19, 0.36)
    sky_material.sky_horizon_color = Color(0.52, 0.68, 0.79)
    sky_material.ground_bottom_color = Color(0.11, 0.15, 0.13)
    sky_material.ground_horizon_color = Color(0.43, 0.54, 0.56)
    sky_material.sun_angle_max = 14.0
    sky_material.use_debanding = true
    sky.sky_material = sky_material
    sky.radiance_size = Sky.RADIANCE_SIZE_128
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.82
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.0
    env.tonemap_white = 5.0
    env.adjustment_enabled = true
    env.adjustment_brightness = 1.0
    env.adjustment_contrast = 1.08
    env.adjustment_saturation = 1.08
    env.fog_enabled = true
    env.fog_light_color = Color(0.55, 0.67, 0.75)
    env.fog_density = 0.000022
    env.fog_sun_scatter = 0.16
    world_environment.environment = env
    add_child(world_environment)


func _load_pbr_material(asset_id: String, repeat_scale: Vector3, fallback_color: Color) -> StandardMaterial3D:
    # Materiais procedurais substituem os pacotes externos ausentes/quebrados.
    # Não há caminhos JPG externos: o próprio Godot gera a textura em memória.
    var material := StandardMaterial3D.new()
    material.albedo_color = fallback_color
    material.roughness = 0.92
    material.uv1_scale = repeat_scale
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

    var noise := FastNoiseLite.new()
    noise.seed = absi(asset_id.hash())
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    noise.frequency = 0.075
    noise.fractal_octaves = 3
    noise.fractal_gain = 0.48

    var color_texture := NoiseTexture2D.new()
    color_texture.width = 256
    color_texture.height = 256
    color_texture.seamless = true
    color_texture.generate_mipmaps = true
    color_texture.noise = noise
    material.albedo_texture = color_texture

    var normal_noise := FastNoiseLite.new()
    normal_noise.seed = absi(asset_id.hash()) + 7919
    normal_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    normal_noise.frequency = 0.11
    normal_noise.fractal_octaves = 2
    var normal_texture := NoiseTexture2D.new()
    normal_texture.width = 128
    normal_texture.height = 128
    normal_texture.seamless = true
    normal_texture.as_normal_map = true
    normal_texture.generate_mipmaps = true
    normal_texture.noise = normal_noise
    material.normal_enabled = true
    material.normal_scale = 0.22
    material.normal_texture = normal_texture
    return material

func _make_ground_shader() -> StandardMaterial3D:
    if _grass_material_cache == null:
        _grass_material_cache = _load_pbr_material("Grass001", Vector3(1600.0, 1600.0, 1.0), Color(0.18, 0.30, 0.13))
    return _grass_material_cache

func _make_dirt_material() -> StandardMaterial3D:
    if _dirt_material_cache == null:
        _dirt_material_cache = _load_pbr_material("Ground003", Vector3(32.0, 32.0, 1.0), Color(0.34, 0.27, 0.17))
    return _dirt_material_cache

func _make_asphalt_material() -> StandardMaterial3D:
    if _asphalt_material_cache == null:
        _asphalt_material_cache = _load_pbr_material("Asphalt026B", Vector3(18.0, 4.0, 1.0), Color(0.12, 0.13, 0.14))
    return _asphalt_material_cache

func _make_highway_material() -> StandardMaterial3D:
    if _highway_material_cache == null:
        _highway_material_cache = _load_pbr_material("Road015A", Vector3(220.0, 2.0, 1.0), Color(0.10, 0.11, 0.12))
    return _highway_material_cache

func _make_facade_material() -> StandardMaterial3D:
    if _facade_material_cache == null:
        _facade_material_cache = _load_pbr_material("Plaster001", Vector3(0.65, 0.65, 0.65), Color(0.88, 0.86, 0.81))
        _facade_material_cache.uv1_triplanar = true
        _facade_material_cache.uv1_triplanar_sharpness = 0.5
        _facade_material_cache.roughness = 0.94
    return _facade_material_cache

func _make_brick_material() -> StandardMaterial3D:
    if _brick_material_cache == null:
        _brick_material_cache = _load_pbr_material("Bricks073C", Vector3(1.0, 1.0, 1.0), Color(0.62, 0.31, 0.20))
        _brick_material_cache.uv1_triplanar = true
        _brick_material_cache.uv1_triplanar_sharpness = 0.5
    return _brick_material_cache

func _make_roof_material() -> StandardMaterial3D:
    if _roof_material_cache == null:
        _roof_material_cache = _load_pbr_material("RoofingTiles015B", Vector3(1.0, 1.0, 1.0), Color(0.34, 0.30, 0.27))
        _roof_material_cache.uv1_triplanar = true
        _roof_material_cache.uv1_triplanar_sharpness = 0.5
    return _roof_material_cache

func _make_wood_material() -> StandardMaterial3D:
    if _wood_material_cache == null:
        _wood_material_cache = _load_pbr_material("Wood001", Vector3(1.0, 1.0, 1.0), Color(0.38, 0.23, 0.13))
        _wood_material_cache.uv1_triplanar = true
        _wood_material_cache.uv1_triplanar_sharpness = 0.5
    return _wood_material_cache

func _make_concrete_material() -> StandardMaterial3D:
    if _concrete_material_cache == null:
        _concrete_material_cache = _load_pbr_material("Concrete042A", Vector3(1.0, 1.0, 1.0), Color(0.48, 0.49, 0.47))
        _concrete_material_cache.uv1_triplanar = true
        _concrete_material_cache.uv1_triplanar_sharpness = 0.5
    return _concrete_material_cache

func _make_sidewalk_material() -> StandardMaterial3D:
    return _make_concrete_material()

func _road_surface(parent: Node3D, pos: Vector3, size: Vector3) -> MeshInstance3D:
    var surface := _box(parent, pos, size, ROAD_DARK)
    surface.material_override = _make_asphalt_material()
    return surface

func _sidewalk_surface(parent: Node3D, pos: Vector3, size: Vector3) -> MeshInstance3D:
    var surface := _box(parent, pos, size, SIDEWALK)
    surface.material_override = _make_sidewalk_material()
    return surface

func _make_ground() -> void:
    var ground_body := StaticBody3D.new()
    ground_body.position = Vector3(0, -0.2, 40)
    add_child(ground_body)
    var local_ground := _box(ground_body, Vector3.ZERO, Vector3(190, 0.4, 300), Color(0.22, 0.39, 0.20))
    local_ground.material_override = _make_dirt_material()
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(190, 0.4, 300)
    ground_collision.shape = ground_shape
    ground_body.add_child(ground_collision)

func _make_streets() -> void:
    _road_surface(self, Vector3(0, 0.015, 0), Vector3(150, 0.08, 10))
    _road_surface(self, Vector3(0, 0.02, 38), Vector3(150, 0.08, 9))
    _road_surface(self, Vector3(0, 0.02, -38), Vector3(150, 0.08, 9))
    _road_surface(self, Vector3(0, 0.025, 0), Vector3(9, 0.09, 150))
    for x in range(-68, 69, 12):
        _box(self, Vector3(float(x), 0.07, 0), Vector3(5.5, 0.025, 0.16), Color(0.88, 0.82, 0.56))
        _box(self, Vector3(float(x), 0.07, 38), Vector3(5.5, 0.025, 0.16), Color(0.88, 0.82, 0.56))
    for z in [-7.0, 7.0, 31.0, 45.0, -45.0, -31.0]:
        _sidewalk_surface(self, Vector3(0, 0.12, z), Vector3(150, 0.22, 2.2))
    for x in [-7.0, 7.0]:
        _sidewalk_surface(self, Vector3(x, 0.12, 0), Vector3(2.2, 0.22, 150))

func _make_neighborhood() -> void:
    var palette := [Color(0.78, 0.68, 0.54), Color(0.67, 0.72, 0.73), Color(0.78, 0.75, 0.65), Color(0.68, 0.58, 0.49), Color(0.73, 0.70, 0.72), Color(0.82, 0.77, 0.65)]
    var index := 0
    # Quadras residenciais/comerciais com lotes largos e modelos em escala adulta.
    for x in [-60.0, -36.0, -12.0, 12.0, 36.0, 60.0]:
        var north_path := "res://assets/3d/city_kit/residencial/predio_apartamentos.glb" if index % 2 == 0 else "res://assets/3d/city_kit/comercial/loja_esquina.glb"
        var south_path := "res://assets/3d/city_kit/comercial/mercado.glb" if index % 2 == 0 else "res://assets/3d/city_kit/comercial/restaurante.glb"
        _city_asset(north_path, Vector3(x, 0, -18.0), 6.0, Vector3(22, 22, 18), 1.0)
        _city_asset(south_path, Vector3(x, 0, 18.0), 6.0, Vector3(22, 18, 18), -1.0)
        index += 1
    _city_asset("res://assets/3d/city_kit/comercial/banco.glb", Vector3(-36, 0, 58), 6.0, Vector3(24, 18, 22), -1.0)
    _city_asset("res://assets/3d/city_kit/comercial/loja_esquina.glb", Vector3(0, 0, 58), 6.0, Vector3(24, 18, 22), -1.0)
    _city_asset("res://assets/3d/city_kit/comercial/restaurante.glb", Vector3(36, 0, 58), 6.0, Vector3(24, 18, 22), -1.0)
    _city_asset("res://assets/3d/city_kit/residencial/predio_apartamentos.glb", Vector3(82, 0, 58), 6.0, Vector3(24, 22, 22), 1.0)
    _city_asset("res://assets/3d/city_kit/residencial/casas_comunidade.glb", Vector3(-82, 0, 58), 5.0, Vector3(24, 16, 22), 1.0)
    for x in [-60.0, -42.0, -24.0, 24.0, 42.0, 60.0]:
        _tree(Vector3(x, 0, -9.5))
        _tree(Vector3(x, 0, 9.5))
        _streetlight(Vector3(x + 6.0, 0, -8.4))
    _streetlight(Vector3(-12, 0, 8.4))
    _streetlight(Vector3(18, 0, 8.4))

func _make_nova_aurora() -> void:
    # A avenida liga o bairro inicial ao segundo centro urbano.
    _road_surface(self, Vector3(0, 0.025, 112), Vector3(10, 0.09, 76))
    _box(self, Vector3(0, 0.07, 112), Vector3(0.16, 0.025, 76), Color(0.9, 0.82, 0.55))
    _sidewalk_surface(self, Vector3(-7.0, 0.12, 112), Vector3(2.0, 0.22, 76))
    _sidewalk_surface(self, Vector3(7.0, 0.12, 112), Vector3(2.0, 0.22, 76))

    # Nova Aurora: avenida central, prédios comerciais e praça pública.
    _road_surface(self, Vector3(0, 0.025, 151), Vector3(150, 0.09, 10))
    _sidewalk_surface(self, Vector3(0, 0.12, 143), Vector3(150, 0.22, 2.0))
    _sidewalk_surface(self, Vector3(0, 0.12, 159), Vector3(150, 0.22, 2.0))
    _city_asset("res://assets/3d/city_kit/comercial/banco.glb", Vector3(-36, 0, 130), 6.0, Vector3(26, 18, 22), 1.0)
    _city_asset("res://assets/3d/city_kit/comercial/mercado.glb", Vector3(0, 0, 130), 6.0, Vector3(26, 18, 22), 1.0)
    _city_asset("res://assets/3d/city_kit/comercial/restaurante.glb", Vector3(36, 0, 130), 6.0, Vector3(26, 18, 22), 1.0)
    # Complexo de serviços públicos ampliado: dois hospitais grandes, escola e delegacia.
    _city_asset("res://assets/3d/city_kit/publicos/escola.glb", Vector3(-72, 0, 190), 6.0, Vector3(28, 22, 28), -1.0)
    # Hospital central próximo ao ponto inicial e hospital regional junto ao corredor de trabalhos.
    # Mantidos separados para cobertura e acesso por vias diferentes.
    _city_asset("res://assets/3d/city_kit/publicos/hospital_seis_andares.glb", Vector3(-82, 0, 12), 6.0, Vector3(42, 34, 32), -1.0)
    _city_asset("res://assets/3d/city_kit/publicos/hospital_quatro_alas.glb", Vector3(92, 0, 58), 6.0, Vector3(42, 22, 35), -1.0)
    _city_asset("res://assets/3d/city_kit/publicos/policia.glb", Vector3(75, 0, 190), 6.0, Vector3(28, 20, 26), -1.0)
    _city_asset("res://assets/3d/city_kit/publicos/bombeiros.glb", Vector3(-82, 0, 130), 6.0, Vector3(28, 18, 24), 1.0)

    # Posto de combustível de Nova Aurora.
    _box(self, Vector3(-49, 0.035, 116), Vector3(24, 0.12, 22), Color(0.42, 0.43, 0.41))
    _box(self, Vector3(-49, 4.0, 116), Vector3(18, 0.45, 14), Color(0.82, 0.18, 0.12))
    for post_x in [-56.0, -42.0]:
        for post_z in [111.0, 121.0]:
            _box(self, Vector3(post_x, 2.0, post_z), Vector3(0.35, 4.0, 0.35), Color(0.78, 0.78, 0.72))
    for pump_x in [-54.0, -46.0]:
        _box(self, Vector3(pump_x, 1.0, 116), Vector3(1.0, 2.0, 0.8), Color(0.82, 0.82, 0.78))
        _box(self, Vector3(pump_x, 1.45, 115.55), Vector3(0.72, 0.55, 0.08), Color(0.12, 0.28, 0.34))
    _label(self, Vector3(-49, 5.0, 108.7), "POSTO NOVA AURORA", 22, Color(1.0, 0.91, 0.68))

    # Praça com jardim, bancos e fonte decorativa.
    _box(self, Vector3(61, 0.035, 151), Vector3(34, 0.12, 34), Color(0.66, 0.63, 0.53))
    _box(self, Vector3(61, 0.12, 151), Vector3(9, 0.18, 9), Color(0.42, 0.58, 0.62))
    _cylinder(self, Vector3(61, 0.42, 151), 3.2, 0.55, Color(0.48, 0.58, 0.62))
    _cylinder(self, Vector3(61, 0.78, 151), 1.2, 0.25, Color(0.63, 0.76, 0.80))
    for tree_x in [49.0, 73.0]:
        for tree_z in [139.0, 163.0]:
            _tree(Vector3(tree_x, 0, tree_z))
    _city_prop("res://assets/3d/city_kit/vegetacao/araucaria.glb", Vector3(46, 0, 151), 4.0)
    _city_prop("res://assets/3d/city_kit/vegetacao/ipe_amarelo.glb", Vector3(76, 0, 151), 4.0)
    _city_prop("res://assets/3d/city_kit/mobiliario/ponto_onibus.glb", Vector3(-18, 0, 143), 4.0)
    for bench_x in [52.0, 70.0]:
        _box(self, Vector3(bench_x, 0.55, 151), Vector3(4.0, 0.18, 0.8), Color(0.34, 0.22, 0.13))
        _box(self, Vector3(bench_x, 0.9, 151.35), Vector3(4.0, 0.8, 0.18), Color(0.34, 0.22, 0.13))
    _label(self, Vector3(61, 3.2, 132), "PRAÇA DE NOVA AURORA", 22, Color(0.95, 0.93, 0.82))
    _label(self, Vector3(0, 15, 120), "NOVA AURORA", 32, Color(0.96, 0.88, 0.68))
    for lamp_x in [-42.0, 42.0]:
        _streetlight(Vector3(lamp_x, 0, 143))
        _streetlight(Vector3(lamp_x, 0, 159))


var traffic_vehicles: Array[Dictionary] = []
var traffic_light_timer: float = 0.0
var traffic_horizontal_green: bool = true
var traffic_signal_materials: Array[Dictionary] = []
var pedestrian_signal_materials: Array[Dictionary] = []
var pedestrians: Array[Dictionary] = []
var pedestrian_chat_counts: Dictionary = {}
var npc_job_active := false
var npc_job_target := Vector3.ZERO
var npc_job_name := ""
var npc_job_reward := 600
var npc_job_index := 0
var npc_job_marker: MeshInstance3D

func _make_traffic() -> void:
    # Veículos decorativos circulam em faixas próprias, sem interferir na física do jogador.
    var routes: Array = [
        [Vector3(-68, 0, -2.4), Vector3(68, 0, -2.4)],
        [Vector3(68, 0, 2.4), Vector3(-68, 0, 2.4)],
        [Vector3(-68, 0, 35.6), Vector3(68, 0, 35.6)],
        [Vector3(68, 0, 40.4), Vector3(-68, 0, 40.4)],
        [Vector3(-68, 0, 148.6), Vector3(68, 0, 148.6)],
        [Vector3(68, 0, 153.4), Vector3(-68, 0, 153.4)],
        [Vector3(-2.4, 0, -62), Vector3(-2.4, 0, 68)],
        [Vector3(2.4, 0, 68), Vector3(2.4, 0, -62)],
        [Vector3(-2.4, 0, 95), Vector3(-2.4, 0, 185)],
        [Vector3(2.4, 0, 185), Vector3(2.4, 0, 95)]
    ]
    var colors := [
        Color(0.72, 0.12, 0.10), Color(0.12, 0.28, 0.72),
        Color(0.82, 0.78, 0.66), Color(0.12, 0.48, 0.30),
        Color(0.68, 0.68, 0.70), Color(0.78, 0.48, 0.12),
        Color(0.18, 0.18, 0.20), Color(0.48, 0.22, 0.56),
        Color(0.16, 0.52, 0.62), Color(0.62, 0.24, 0.18)
    ]
    # Cinco veículos ativos mantêm a cidade viva sem sobrecarregar celulares modestos.
    for index in range(mini(5, routes.size())):
        _create_traffic_vehicle(routes[index], colors[index], 5.0 + float(index % 3) * 1.1, index)

func _create_traffic_vehicle(route: Array, paint: Color, speed: float, index: int) -> void:
    var car := Node3D.new()
    car.name = "TrafficVehicle_" + str(index + 1)
    car.position = route[0]
    add_child(car)
    var traffic_models: Array[String] = ["res://assets/3d/vehicles/taxi.glb", "res://assets/3d/vehicles/hatchback_popular.glb", "res://assets/3d/vehicles/sedan_medio.glb", "res://assets/3d/vehicles/suv_luxo.glb", "res://assets/3d/vehicles/sedan_luxo.glb"]
    var vehicle_path := traffic_models[index % traffic_models.size()]
    var sedan_scene := load(vehicle_path) as PackedScene
    if sedan_scene != null:
        var sedan := sedan_scene.instantiate() as Node3D
        if sedan != null:
            car.add_child(sedan)
            _fit_vehicle_display_model(sedan, 4.6, 1.95, 1.75)
    else:
        _box(car, Vector3(0, 0.62, 0), Vector3(1.75, 0.62, 3.5), paint)
        _box(car, Vector3(0, 1.12, 0.18), Vector3(1.38, 0.55, 1.65), Color(0.16, 0.25, 0.30))
    var route_direction: Vector3 = route[1] - route[0]
    car.rotation.y = atan2(-route_direction.x, -route_direction.z)
    var offset := float(index % 4) * 17.0
    car.position = route[0] + route_direction.normalized() * offset
    traffic_vehicles.append({"node": car, "route": route, "target": 1, "speed": speed, "current_speed": speed, "route_index": index})

func _update_traffic(delta: float) -> void:
    for traffic in traffic_vehicles:
        var car: Node3D = traffic["node"]
        if not is_instance_valid(car):
            continue
        var route: Array = traffic["route"]
        var target_index: int = int(traffic["target"])
        var target: Vector3 = route[target_index]
        var direction := target - car.position
        direction.y = 0.0
        var desired_speed := 0.0 if _traffic_vehicle_must_stop(traffic, car.position) else float(traffic["speed"])
        var current_speed := float(traffic.get("current_speed", traffic["speed"]))
        # Frenagem e retomada graduais para evitar paradas bruscas nos semáforos.
        current_speed = move_toward(current_speed, desired_speed, 4.5 * delta)
        traffic["current_speed"] = current_speed
        if direction.length() <= 1.2:
            target_index = 0 if target_index == 1 else 1
            traffic["target"] = target_index
            target = route[target_index]
            direction = target - car.position
            direction.y = 0.0
        if direction.length() > 0.01 and current_speed > 0.01:
            var travel := minf(current_speed * delta, direction.length())
            car.position += direction.normalized() * travel
            car.rotation.y = atan2(-direction.x, -direction.z)


func _make_street_parking() -> void:
    # Vagas paralelas nas avenidas, fora das faixas principais de circulação.
    var parking_rows: Array = [
        {"z": -5.0, "xs": [-48.0, 48.0]},
        {"z": 43.0, "xs": [-48.0, 48.0]},
        {"z": 146.0, "xs": [-40.0, 40.0]},
        {"z": 156.0, "xs": [-40.0, 40.0]}
    ]
    var paints: Array[Color] = [
        Color(0.68, 0.16, 0.12), Color(0.12, 0.30, 0.66),
        Color(0.72, 0.70, 0.62), Color(0.16, 0.42, 0.28),
        Color(0.58, 0.60, 0.64), Color(0.72, 0.42, 0.12),
        Color(0.24, 0.22, 0.28), Color(0.52, 0.24, 0.50)
    ]
    var car_index := 0
    for row in parking_rows:
        var z: float = row["z"]
        for x in row["xs"]:
            var slot := Vector3(float(x), 0.035, z)
            _box(self, slot + Vector3(-2.8, 0, 0), Vector3(0.09, 0.025, 2.35), Color(0.92, 0.88, 0.68))
            _box(self, slot + Vector3(2.8, 0, 0), Vector3(0.09, 0.025, 2.35), Color(0.92, 0.88, 0.68))
            _create_street_parked_car(slot, paints[car_index % paints.size()], car_index)
            car_index += 1


var player_parking_spots: Array[Vector3] = []

func _make_player_parking_spots() -> void:
    player_parking_spots.clear()
    for z in [-5.0, 43.0, 146.0, 156.0]:
        for x in [-60.0, -20.0, 20.0, 60.0]:
            var spot := Vector3(x, 0.04, z)
            player_parking_spots.append(spot)
            var marking := Color(0.95, 0.88, 0.62)
            _box(self, spot + Vector3(-2.55, 0, 0), Vector3(0.07, 0.025, 2.15), marking)
            _box(self, spot + Vector3(2.55, 0, 0), Vector3(0.07, 0.025, 2.15), marking)
            _box(self, spot + Vector3(0, 0, -1.08), Vector3(5.1, 0.025, 0.07), marking)

func park_player_vehicle(player: CharacterBody3D) -> void:
    if not car_in_use or not player.vehicle_mode:
        RPState.notification.emit("Entre no seu carro antes de estacionar.")
        return
    var speed := Vector2(player.velocity.x, player.velocity.z).length()
    if speed > 1.6:
        RPState.notification.emit("Reduza a velocidade e pare completamente para estacionar.")
        return
    var nearest_spot := Vector3.ZERO
    var nearest_distance := INF
    for spot in player_parking_spots:
        var distance := Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length()
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_spot = spot
    if nearest_distance > 5.5:
        RPState.notification.emit("Aproxime o carro de uma vaga demarcada para estacionar.")
        return
    player.global_position = Vector3(nearest_spot.x, player.global_position.y, nearest_spot.z)
    player.rotation.y = PI * 0.5
    player.velocity = Vector3.ZERO
    car_position = Vector3(nearest_spot.x, 0.0, nearest_spot.z)
    RPState.parked_car_position = car_position
    RPState.save_game()
    RPState.notification.emit("Carro estacionado na vaga. A posição foi salva.")


func _create_street_parked_car(slot: Vector3, paint: Color, index: int) -> void:
    var car := Node3D.new()
    car.name = "StreetParkedCar_" + str(index + 1)
    car.position = slot
    car.rotation.y = PI * 0.5
    add_child(car)
    var parked_models: Array[String] = ["res://assets/3d/vehicles/hatchback_popular.glb", "res://assets/3d/vehicles/sedan_medio.glb", "res://assets/3d/vehicles/suv_luxo.glb", "res://assets/3d/vehicles/sedan_luxo.glb"]
    var sedan_scene := load(parked_models[index % parked_models.size()]) as PackedScene
    if sedan_scene != null:
        var sedan := sedan_scene.instantiate() as Node3D
        if sedan != null:
            car.add_child(sedan)
            return
    _box(car, Vector3(0, 0.62, 0), Vector3(1.8, 0.62, 3.5), paint)
    _box(car, Vector3(0, 1.12, 0.12), Vector3(1.42, 0.55, 1.65), Color(0.16, 0.25, 0.30))

func _make_crosswalks() -> void:
    # Faixas de pedestres nos três cruzamentos sinalizados.
    var intersections: Array[Vector3] = [
        Vector3(0, 0, 0),
        Vector3(0, 0, 38),
        Vector3(0, 0, 151)
    ]
    var stripe_color := Color(0.92, 0.92, 0.86)
    for intersection in intersections:
        # Travessias da avenida horizontal: faixas atravessam a largura da pista.
        for side in [-1.0, 1.0]:
            var cross_x: float = intersection.x + float(side) * 5.15
            for stripe_index in range(9):
                var stripe_z := intersection.z - 4.0 + float(stripe_index) * 1.0
                _box(self, Vector3(cross_x, 0.105, stripe_z), Vector3(0.58, 0.025, 0.72), stripe_color)
        # Travessias da avenida vertical.
        for side in [-1.0, 1.0]:
            var cross_z: float = intersection.z + float(side) * 5.15
            for stripe_index in range(9):
                var stripe_x := intersection.x - 4.0 + float(stripe_index) * 1.0
                _box(self, Vector3(stripe_x, 0.11, cross_z), Vector3(0.72, 0.025, 0.58), stripe_color)
        # Linhas de retenção antes das travessias.
        for side in [-1.0, 1.0]:
            _box(self, Vector3(intersection.x + side * 6.0, 0.105, intersection.z), Vector3(0.12, 0.025, 9.0), Color(0.94, 0.92, 0.84))
            _box(self, Vector3(intersection.x, 0.105, intersection.z + side * 6.0), Vector3(9.0, 0.025, 0.12), Color(0.94, 0.92, 0.84))



func _make_traffic_lights() -> void:
    # Semáforos decorativos e funcionais no cruzamento central.
    for corner in [Vector3(-8.0, 0, -8.0), Vector3(8.0, 0, -8.0), Vector3(-8.0, 0, 8.0), Vector3(8.0, 0, 8.0), Vector3(-8.0, 0, 30.0), Vector3(8.0, 0, 30.0), Vector3(-8.0, 0, 46.0), Vector3(8.0, 0, 46.0), Vector3(-8.0, 0, 143.0), Vector3(8.0, 0, 143.0), Vector3(-8.0, 0, 159.0), Vector3(8.0, 0, 159.0)]:
        _box(self, corner + Vector3(0, 2.0, 0), Vector3(0.16, 4.0, 0.16), Color(0.16, 0.17, 0.18))
        var housing := _box(self, corner + Vector3(0, 4.0, 0), Vector3(0.72, 1.85, 0.42), Color(0.08, 0.09, 0.10))
        var mats: Dictionary = {}
        for lamp_index in range(3):
            var lamp := MeshInstance3D.new()
            var lamp_mesh := SphereMesh.new()
            lamp_mesh.radius = 0.22
            lamp_mesh.height = 0.44
            lamp.mesh = lamp_mesh
            lamp.position = corner + Vector3(0, 4.62 - float(lamp_index) * 0.62, 0.24)
            var mat := StandardMaterial3D.new()
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.emission_enabled = true
            mat.emission_energy_multiplier = 1.6
            lamp.material_override = mat
            add_child(lamp)
            mats[str(lamp_index)] = mat
        traffic_signal_materials.append(mats)

        # Pequeno semáforo de pedestres com pictogramas luminosos vermelho/verde.
        var pedestrian_housing := _box(self, corner + Vector3(0.72, 2.65, 0.0), Vector3(0.48, 0.82, 0.28), Color(0.07, 0.08, 0.09))
        var pedestrian_mats: Dictionary = {}
        for pedestrian_lamp_index in range(2):
            var pedestrian_lamp := MeshInstance3D.new()
            var pedestrian_mesh := SphereMesh.new()
            pedestrian_mesh.radius = 0.13
            pedestrian_mesh.height = 0.26
            pedestrian_lamp.mesh = pedestrian_mesh
            pedestrian_lamp.position = corner + Vector3(0.72, 2.88 - float(pedestrian_lamp_index) * 0.43, 0.17)
            var pedestrian_material := StandardMaterial3D.new()
            pedestrian_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            pedestrian_material.emission_enabled = true
            pedestrian_material.emission_energy_multiplier = 1.8
            pedestrian_lamp.material_override = pedestrian_material
            add_child(pedestrian_lamp)
            pedestrian_mats[str(pedestrian_lamp_index)] = pedestrian_material
        pedestrian_signal_materials.append(pedestrian_mats)
    _refresh_traffic_signal_visuals()

func _update_traffic_lights(delta: float) -> void:
    traffic_light_timer += delta
    if traffic_light_timer >= 12.0:
        traffic_light_timer = 0.0
        traffic_horizontal_green = not traffic_horizontal_green
        _refresh_traffic_signal_visuals()

func _refresh_traffic_signal_visuals() -> void:
    for signal_index in range(traffic_signal_materials.size()):
        var mats: Dictionary = traffic_signal_materials[signal_index]
        var horizontal_signal := signal_index % 4 < 2
        var green_now := traffic_horizontal_green if horizontal_signal else not traffic_horizontal_green
        var colors := [Color(0.9, 0.06, 0.04), Color(0.95, 0.58, 0.04), Color(0.05, 0.85, 0.18)]
        var active_index := 2 if green_now else 0
        for lamp_index in range(3):
            var mat: StandardMaterial3D = mats[str(lamp_index)]
            var active := lamp_index == active_index
            mat.albedo_color = colors[lamp_index] if active else colors[lamp_index] * 0.16
            mat.emission = colors[lamp_index] if active else colors[lamp_index] * 0.08

    for signal_index in range(pedestrian_signal_materials.size()):
        var pedestrian_mats: Dictionary = pedestrian_signal_materials[signal_index]
        var horizontal_crossing := signal_index % 4 < 2
        var walk_now := (not traffic_horizontal_green) if horizontal_crossing else traffic_horizontal_green
        var pedestrian_colors := [Color(0.92, 0.08, 0.05), Color(0.08, 0.9, 0.22)]
        for lamp_index in range(2):
            var pedestrian_mat: StandardMaterial3D = pedestrian_mats[str(lamp_index)]
            var active := lamp_index == (1 if walk_now else 0)
            pedestrian_mat.albedo_color = pedestrian_colors[lamp_index] if active else pedestrian_colors[lamp_index] * 0.14
            pedestrian_mat.emission = pedestrian_colors[lamp_index] if active else pedestrian_colors[lamp_index] * 0.06

func _traffic_vehicle_must_stop(traffic: Dictionary, position: Vector3) -> bool:
    var route_index := int(traffic.get("route_index", -1))
    # Fluxos horizontais incluem os dois cruzamentos do bairro inicial e o de Nova Aurora.
    if route_index >= 0 and route_index <= 5:
        if traffic_horizontal_green:
            return false
        var moving_east := route_index % 2 == 0
        if moving_east and position.x < -7.0 and position.x > -12.0:
            return true
        if not moving_east and position.x > 7.0 and position.x < 12.0:
            return true
    # Fluxos verticais respeitam a mesma fase e param antes das faixas de cruzamento.
    elif route_index >= 6 and route_index <= 9:
        if not traffic_horizontal_green:
            return false
        var moving_positive_z := route_index == 6 or route_index == 8
        if route_index <= 7:
            if moving_positive_z and ((position.z < -7.0 and position.z > -12.0) or (position.z < 31.0 and position.z > 26.0)):
                return true
            if not moving_positive_z and ((position.z > 7.0 and position.z < 12.0) or (position.z > 45.0 and position.z < 50.0)):
                return true
        else:
            if moving_positive_z and position.z < 146.0 and position.z > 140.0:
                return true
            if not moving_positive_z and position.z > 156.0 and position.z < 162.0:
                return true
    return false

func _make_pedestrians() -> void:
    var routes: Array = [
        [Vector3(-62, 0, -7), Vector3(62, 0, -7)],
        [Vector3(62, 0, 7), Vector3(-62, 0, 7)],
        [Vector3(-62, 0, 143), Vector3(62, 0, 143)],
        [Vector3(62, 0, 159), Vector3(-62, 0, 159)],
        [Vector3(-7, 0, -55), Vector3(-7, 0, 125)],
        [Vector3(7, 0, 125), Vector3(7, 0, -55)],
        [Vector3(-55, 0, 31), Vector3(55, 0, 31)],
        [Vector3(55, 0, 45), Vector3(-55, 0, 45)]
    ]
    var clothes := [
        Color(0.20, 0.42, 0.72), Color(0.72, 0.25, 0.18),
        Color(0.22, 0.52, 0.34), Color(0.65, 0.48, 0.20),
        Color(0.48, 0.30, 0.62), Color(0.18, 0.55, 0.58),
        Color(0.68, 0.34, 0.42), Color(0.38, 0.40, 0.44)
    ]
    for index in range(routes.size()):
        _create_pedestrian(routes[index], clothes[index], 1.15 + float(index % 3) * 0.18, index)

    # Pedestres extras atravessam pelas faixas pintadas nos três cruzamentos.
    var crossing_routes: Array = [
        [Vector3(-5.15, 0, -7), Vector3(-5.15, 0, 7)],
        [Vector3(-7, 0, -5.15), Vector3(7, 0, -5.15)],
        [Vector3(-5.15, 0, 31), Vector3(-5.15, 0, 45)],
        [Vector3(-7, 0, 32.85), Vector3(7, 0, 32.85)],
        [Vector3(-5.15, 0, 143), Vector3(-5.15, 0, 159)],
        [Vector3(-7, 0, 145.85), Vector3(7, 0, 145.85)]
    ]
    var crossing_clothes := [
        Color(0.86, 0.32, 0.16), Color(0.20, 0.58, 0.72),
        Color(0.72, 0.62, 0.22), Color(0.48, 0.62, 0.34),
        Color(0.62, 0.34, 0.58), Color(0.24, 0.48, 0.58)
    ]
    for crossing_index in range(crossing_routes.size()):
        var pedestrian_index := routes.size() + crossing_index
        _create_pedestrian(crossing_routes[crossing_index], crossing_clothes[crossing_index], 1.05 + float(crossing_index % 3) * 0.12, pedestrian_index, true)

func _create_pedestrian(route: Array, shirt_color: Color, walk_speed: float, index: int, is_crossing: bool = false) -> void:
    var person := Node3D.new()
    person.name = "Pedestrian_" + str(index + 1)
    person.position = route[0]
    add_child(person)

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.28
    body_mesh.height = 1.15
    body.mesh = body_mesh
    body.position = Vector3(0, 0.88, 0)
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = shirt_color
    body.material_override = body_material
    person.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position = Vector3(0, 1.62, 0)
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.68 + float(index % 3) * 0.08, 0.48, 0.34)
    head.material_override = skin
    person.add_child(head)

    for side in [-1.0, 1.0]:
        var arm := MeshInstance3D.new()
        var arm_mesh := CapsuleMesh.new()
        arm_mesh.radius = 0.10
        arm_mesh.height = 0.72
        arm.mesh = arm_mesh
        arm.position = Vector3(side * 0.34, 0.94, 0)
        arm.rotation_degrees.z = side * -12.0
        arm.material_override = body_material
        person.add_child(arm)

        var leg := MeshInstance3D.new()
        var leg_mesh := CapsuleMesh.new()
        leg_mesh.radius = 0.12
        leg_mesh.height = 0.72
        leg.mesh = leg_mesh
        leg.position = Vector3(side * 0.14, 0.30, 0)
        var pants := StandardMaterial3D.new()
        pants.albedo_color = Color(0.12, 0.15, 0.19)
        leg.material_override = pants
        person.add_child(leg)

    var names := ["Lucas", "Marina", "Rafael", "Bianca", "João", "Camila", "Pedro", "Isabela", "Davi", "Sofia", "Miguel", "Lara", "Enzo", "Helena"]
    pedestrians.append({
        "id": index,
        "name": names[index],
        "node": person,
        "route": route,
        "target": 1,
        "speed": walk_speed,
        "crossing": is_crossing
    })

func _update_pedestrians(delta: float) -> void:
    for pedestrian in pedestrians:
        var person: Node3D = pedestrian["node"]
        var route: Array = pedestrian["route"]
        var target_index: int = int(pedestrian["target"])
        var target: Vector3 = route[target_index]
        var direction := target - person.position
        direction.y = 0.0
        if direction.length() <= 0.35:
            target_index = 0 if target_index == 1 else 1
            pedestrian["target"] = target_index
            target = route[target_index]
            direction = target - person.position
            direction.y = 0.0
        if bool(pedestrian.get("crossing", false)):
            var starting_point: Vector3 = route[0 if target_index == 1 else 1]
            if person.position.distance_to(starting_point) <= 0.4 and not _pedestrian_crossing_is_safe(person, direction):
                _face_traffic_while_waiting(person, direction)
                continue
        if direction.length() > 0.01:
            person.position += direction.normalized() * float(pedestrian["speed"]) * delta
            person.rotation.y = atan2(-direction.x, -direction.z)


func _face_traffic_while_waiting(person: Node3D, crossing_direction: Vector3) -> void:
    # Enquanto aguarda na calçada, o pedestre olha para o fluxo de trânsito.
    var nearest_car: Node3D
    var nearest_distance := 12.0
    for traffic in traffic_vehicles:
        var car: Node3D = traffic["node"]
        if not is_instance_valid(car):
            continue
        var distance := Vector2(person.global_position.x - car.global_position.x, person.global_position.z - car.global_position.z).length()
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_car = car
    var look_direction := Vector3.ZERO
    if is_instance_valid(nearest_car):
        look_direction = nearest_car.global_position - person.global_position
    elif absf(crossing_direction.x) > absf(crossing_direction.z):
        look_direction = Vector3(0, 0, 1 if person.position.z < crossing_direction.z else -1)
    else:
        look_direction = Vector3(1 if person.position.x < crossing_direction.x else -1, 0, 0)
    look_direction.y = 0.0
    if look_direction.length() > 0.01:
        person.rotation.y = atan2(-look_direction.x, -look_direction.z)


func _pedestrian_crossing_is_safe(person: Node3D, direction: Vector3) -> bool:
    # O pedestre só atravessa quando o fluxo de veículos perpendicular está no vermelho.
    var crosses_vertical_road := absf(direction.x) > absf(direction.z)
    var pedestrian_green := traffic_horizontal_green if crosses_vertical_road else not traffic_horizontal_green
    if not pedestrian_green:
        return false
    # Mesmo com sinal favorável, aguarda os carros que ainda estejam próximos da faixa.
    for traffic in traffic_vehicles:
        var car: Node3D = traffic["node"]
        if not is_instance_valid(car):
            continue
        var distance := Vector2(person.global_position.x - car.global_position.x, person.global_position.z - car.global_position.z).length()
        if distance < 5.5:
            return false
    return true


func talk_to_nearest_pedestrian(player: CharacterBody3D) -> void:
    if player.vehicle_mode or player.drone_mode:
        RPState.notification.emit("Desça do veículo para conversar com alguém.")
        return
    var nearest: Dictionary = {}
    var nearest_distance := 5.5
    for pedestrian in pedestrians:
        var person: Node3D = pedestrian["node"]
        if not is_instance_valid(person):
            continue
        var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(person.global_position.x, person.global_position.z))
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = pedestrian
    if nearest.is_empty():
        RPState.notification.emit("Chegue mais perto de um pedestre para conversar.")
        return
    var npc_id := int(nearest["id"])
    var npc_name := str(nearest["name"])
    var conversations: Array = [
        ["Bom dia! O comércio do bairro já está aberto.", "Se precisar de eletrônicos, tem uma loja ali perto.", "O trânsito fica mais tranquilo fora do horário de pico."],
        ["Você já conhece Nova Aurora? A praça é bonita.", "O banco e o posto ficam em Nova Aurora.", "Gosto de caminhar por aqui no fim da tarde."],
        ["As entregas ajudam a ganhar dinheiro e subir de carreira.", "Fique de olho no GPS para encontrar os destinos.", "Quanto mais entregas você faz, maior fica sua recompensa."],
        ["Ouvi dizer que tem uma garagem e oficina em Nova Aurora.", "Cuide bem do carro; batidas fortes danificam o veículo.", "Se o tanque ficar vazio, procure o posto."],
        ["Dizem que a casa do bairro está à venda.", "Junte dinheiro para comprar seu próprio imóvel.", "Depois de comprar, você pode entrar na sua casa."],
        ["Já comprou um celular? Ele libera os aplicativos do jogo.", "No celular você encontra mapa, banco e carreira.", "O GPS ajuda a chegar aos pontos importantes."],
        ["A praça de Nova Aurora é um bom lugar para descansar.", "Tem bastante coisa para explorar pela cidade.", "As ruas ligam o bairro até Nova Aurora."],
        ["A loja vende drones de reconhecimento.", "Você precisa comprar o drone antes de pilotar.", "Explore a cidade e descubra novos lugares."]
    ]
    var lines: Array = conversations[npc_id % conversations.size()]
    var chat_count := int(pedestrian_chat_counts.get(npc_id, 0))
    pedestrian_chat_counts[npc_id] = chat_count + 1
    var dialogue := str(lines[chat_count % lines.size()])
    RPState.notification.emit(npc_name + ": " + dialogue)


func start_pedestrian_job(player: CharacterBody3D) -> void:
    if delivery_active:
        RPState.notification.emit("Conclua ou cancele a entrega atual antes de aceitar outro trabalho.")
        return
    if npc_job_active:
        RPState.notification.emit("Você já tem um trabalho de pedestre ativo: " + npc_job_name + ".")
        return
    if player.vehicle_mode or player.drone_mode:
        RPState.notification.emit("Desça do veículo para aceitar um trabalho.")
        return
    var nearest: Dictionary = {}
    var nearest_distance := 5.5
    for pedestrian in pedestrians:
        var person: Node3D = pedestrian["node"]
        if not is_instance_valid(person):
            continue
        var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(person.global_position.x, person.global_position.z))
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = pedestrian
    if nearest.is_empty():
        RPState.notification.emit("Chegue perto de um pedestre para procurar trabalho.")
        return
    var npc_id := int(nearest["id"])
    var npc_name := str(nearest["name"])
    # Trabalhos variados da cidade. Os destinos usam pontos já existentes no mapa.
    var jobs := [
        {"name": "Levar documentos ao Centro", "target": Vector3(70, 0, 30), "reward": 600},
        {"name": "Entregar uma encomenda no Bairro Sul", "target": Vector3(-65, 0, -28), "reward": 650},
        {"name": "Levar uma peça à Zona Comercial", "target": Vector3(38, 0, 48), "reward": 700},
        {"name": "Entregar suprimentos no Bairro Norte", "target": Vector3(-38, 0, 48), "reward": 650},
        {"name": "Levar uma caixa ao Distrito Oeste", "target": Vector3(-60, 0, 151), "reward": 800},
        {"name": "Entregar um pacote no Distrito Leste", "target": Vector3(60, 0, 174), "reward": 850},
        {"name": "Fazer entrega expressa de comida no Centro", "target": Vector3(70, 0, 30), "reward": 720},
        {"name": "Levar medicamentos ao posto do Bairro Sul", "target": Vector3(-65, 0, -28), "reward": 900},
        {"name": "Transportar ferramentas para a oficina", "target": Vector3(38, 0, 48), "reward": 880},
        {"name": "Entregar material escolar no Bairro Norte", "target": Vector3(-38, 0, 48), "reward": 760},
        {"name": "Levar móveis ao Distrito Oeste", "target": Vector3(-60, 0, 151), "reward": 1050},
        {"name": "Serviço urgente no Distrito Leste", "target": Vector3(60, 0, 174), "reward": 1100}
    ]
    var job: Dictionary = jobs[npc_id % jobs.size()]
    npc_job_active = true
    npc_job_index = npc_id % jobs.size()
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_job_start(npc_job_index)
    npc_job_name = str(job["name"])
    npc_job_target = job["target"]
    npc_job_reward = int(job["reward"])
    if not is_instance_valid(npc_job_marker):
        npc_job_marker = MeshInstance3D.new()
        npc_job_marker.name = "PedestrianJobMarker"
        var marker_mesh := CylinderMesh.new()
        marker_mesh.top_radius = 0.55
        marker_mesh.bottom_radius = 0.8
        marker_mesh.height = 0.2
        npc_job_marker.mesh = marker_mesh
        var marker_material := StandardMaterial3D.new()
        marker_material.albedo_color = Color(0.15, 0.55, 1.0)
        marker_material.emission_enabled = true
        marker_material.emission = Color(0.08, 0.3, 0.9)
        npc_job_marker.material_override = marker_material
        add_child(npc_job_marker)
    npc_job_marker.position = npc_job_target + Vector3(0, 0.22, 0)
    npc_job_marker.visible = true
    set_navigation_target(npc_job_name, npc_job_target)
    RPState.notification.emit(npc_name + ": " + npc_job_name + ". Pagamento: R$ " + str(npc_job_reward) + ". Siga o marcador azul!")

func _update_pedestrian_job(player: CharacterBody3D) -> void:
    if not npc_job_active:
        return
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    var target_flat := Vector2(npc_job_target.x, npc_job_target.z)
    if player_flat.distance_to(target_flat) <= 4.0:
        npc_job_active = false
        if is_instance_valid(npc_job_marker):
            npc_job_marker.visible = false
        if multiplayer.multiplayer_peer != null:
            RPNetwork.request_job_claim(npc_job_index)
        else:
            var career_status := RPState.complete_pedestrian_job(npc_job_reward)
            RPState.notification.emit("Trabalho concluído: " + npc_job_name + "! Você recebeu R$ " + str(npc_job_reward) + ". Carreira: " + career_status + ".")
        if navigation_active and navigation_target_name == npc_job_name:
            clear_navigation_target()

func _city_prop(scene_path: String, pos: Vector3, model_scale: float, yaw: float = 0.0) -> void:
    var asset_scene := load(scene_path) as PackedScene
    if asset_scene == null:
        push_warning("Asset urbano ausente: " + scene_path)
        return
    var prop := asset_scene.instantiate() as Node3D
    if prop == null:
        return
    prop.position = pos
    prop.scale = Vector3.ONE * model_scale
    prop.rotation.y = yaw
    add_child(prop)
    _make_model_matte(prop)

func _city_asset(scene_path: String, pos: Vector3, model_scale: float, collision_size: Vector3, front_sign: float = 1.0) -> void:
    var asset_scene := load(scene_path) as PackedScene
    if asset_scene == null:
        push_warning("Asset de cidade ausente: " + scene_path)
        return
    var building := StaticBody3D.new()
    building.position = pos
    add_child(building)
    var model := asset_scene.instantiate() as Node3D
    if model == null:
        building.queue_free()
        return
    if front_sign < 0.0:
        model.rotation.y = PI
    building.add_child(model)
    _fit_building_model(model, collision_size, model_scale)
    var actual_collision_size := _building_collision_dimensions(model, collision_size, model_scale)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = actual_collision_size
    collision.shape = shape
    collision.position.y = actual_collision_size.y * 0.5
    building.add_child(collision)

func _get_model_visual_bounds(model: Node3D) -> AABB:
    # Mede todas as malhas no espaço local do nó raiz, sem depender do tamanho da colisão.
    var combined_bounds := AABB()
    var has_bounds := false
    var pending: Array[Node] = [model]
    while not pending.is_empty():
        var current: Node = pending.pop_back()
        if current is VisualInstance3D:
            var visual := current as VisualInstance3D
            var local_bounds: AABB = model.global_transform.affine_inverse() * visual.global_transform * visual.get_aabb()
            if not has_bounds:
                combined_bounds = local_bounds
                has_bounds = true
            else:
                combined_bounds = combined_bounds.merge(local_bounds)
        for child in current.get_children():
            pending.append(child)
    return combined_bounds if has_bounds else AABB()

func _fit_building_model(model: Node3D, target_size: Vector3, requested_scale: float = 1.0) -> void:
    # IMPORTANTE: target_size serve apenas como referência para colisão/lote.
    # Nunca usamos o tamanho da colisão para reduzir visualmente o modelo.
    # A escala explícita do catálogo é preservada para impedir casas, lojas e hospitais minúsculos.
    var combined_bounds := _get_model_visual_bounds(model)
    if minf(combined_bounds.size.x, minf(combined_bounds.size.y, combined_bounds.size.z)) <= 0.001:
        push_warning("Não foi possível medir o modelo de construção: " + model.name)
        return
    var preserved_scale := maxf(requested_scale, 0.001)
    model.scale = Vector3.ONE * preserved_scale
    model.position = Vector3(
        -combined_bounds.get_center().x * preserved_scale,
        -combined_bounds.position.y * preserved_scale,
        -combined_bounds.get_center().z * preserved_scale
    )

func _building_collision_dimensions(model: Node3D, requested_size: Vector3, requested_scale: float) -> Vector3:
    # A colisão acompanha a dimensão real do modelo; ela não determina a escala visual.
    var bounds := _get_model_visual_bounds(model)
    var scale_value := maxf(requested_scale, 0.001)
    return Vector3(
        maxf(requested_size.x, bounds.size.x * scale_value),
        maxf(requested_size.y, bounds.size.y * scale_value),
        maxf(requested_size.z, bounds.size.z * scale_value)
    )


func _building(pos: Vector3, size: Vector3, color: Color, front_sign: float) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    add_child(body)
    var facade := _box(body, Vector3.ZERO, size, color)
    facade.material_override = _make_facade_material()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

    # Fachada com molduras, varandas, pilares e platibanda para quebrar o visual de caixa lisa.
    var front_z := front_sign * (size.z * 0.5 + 0.08)
    var floors := maxi(1, int(size.y / 3.0))
    var windows_per_floor := maxi(2, int(size.x / 3.2))
    var frame_color := Color(0.88, 0.85, 0.77)
    var shadow_color := Color(0.12, 0.18, 0.21)
    for floor_index in range(floors):
        var y := -size.y * 0.5 + 1.65 + float(floor_index) * 2.7
        for window_index in range(windows_per_floor):
            var x := -size.x * 0.5 + 1.7 + float(window_index) * ((size.x - 3.4) / maxf(1.0, float(windows_per_floor - 1)))
            _box(body, Vector3(x, y, front_z), Vector3(1.35, 1.25, 0.10), WINDOW)
            _box(body, Vector3(x - 0.72, y, front_z + front_sign * 0.08), Vector3(0.09, 1.48, 0.12), frame_color)
            _box(body, Vector3(x + 0.72, y, front_z + front_sign * 0.08), Vector3(0.09, 1.48, 0.12), frame_color)
            _box(body, Vector3(x, y + 0.72, front_z + front_sign * 0.08), Vector3(1.52, 0.09, 0.12), frame_color)
            _box(body, Vector3(x, y - 0.72, front_z + front_sign * 0.08), Vector3(1.52, 0.09, 0.12), frame_color)
            # Peitoril/pequena sacada em cada janela.
            _box(body, Vector3(x, y - 0.82, front_z + front_sign * 0.48), Vector3(1.75, 0.12, 0.92), Color(0.66, 0.64, 0.58))
            _box(body, Vector3(x, y - 0.42, front_z + front_sign * 0.88), Vector3(1.75, 0.08, 0.08), shadow_color)
            for rail_x in [-0.78, -0.26, 0.26, 0.78]:
                _box(body, Vector3(x + rail_x, y - 0.62, front_z + front_sign * 0.88), Vector3(0.045, 0.38, 0.045), frame_color)
    # Entrada, marquise e pilares laterais.
    _box(body, Vector3(0, -size.y * 0.5 + 1.05, front_z), Vector3(1.35, 2.1, 0.16), Color(0.25, 0.16, 0.10))
    _box(body, Vector3(0, -size.y * 0.5 + 2.15, front_z + front_sign * 0.24), Vector3(2.1, 0.16, 1.1), Color(0.24, 0.29, 0.31))
    for side in [-1.0, 1.0]:
        _box(body, Vector3(side * (size.x * 0.5 - 0.28), 0, front_z - front_sign * 0.04), Vector3(0.34, size.y, 0.28), color.darkened(0.16))
    # Platibanda e cobertura com acabamento.
    _box(body, Vector3(0, size.y * 0.5 + 0.12, 0), Vector3(size.x + 0.7, 0.24, size.z + 0.7), Color(0.30, 0.31, 0.30))
    _box(body, Vector3(0, size.y * 0.5 + 0.28, 0), Vector3(size.x + 0.25, 0.08, size.z + 0.25), color.lightened(0.12))
func _tree(pos: Vector3) -> void:
    var tree_scene := load("res://assets/3d/nature/tree-detailed.glb") as PackedScene
    if tree_scene != null:
        var tree := tree_scene.instantiate() as Node3D
        if tree != null:
            tree.position = pos
            tree.scale = Vector3(2.2, 2.2, 2.2)
            add_child(tree)
            _make_model_matte(tree)
            return
    var fallback := Node3D.new()
    fallback.position = pos
    add_child(fallback)
    _cylinder(fallback, Vector3(0, 1.25, 0), 0.22, 2.5, TRUNK)
    _sphere(fallback, Vector3(0, 3.1, 0), Vector3(1.65, 1.7, 1.55), LEAF)

func _streetlight(pos: Vector3) -> void:
    var lamp := Node3D.new()
    lamp.position = pos
    add_child(lamp)
    _cylinder(lamp, Vector3(0, 3.0, 0), 0.10, 6.0, Color(0.19, 0.20, 0.21))
    _box(lamp, Vector3(0.55, 5.85, 0), Vector3(1.2, 0.12, 0.12), Color(0.19, 0.20, 0.21))
    _sphere(lamp, Vector3(1.05, 5.75, 0), Vector3(0.38, 0.2, 0.32), Color(1.0, 0.91, 0.65))
    var glow := OmniLight3D.new()
    glow.position = Vector3(1.05, 5.55, 0)
    glow.light_color = Color(1.0, 0.78, 0.48)
    glow.light_energy = 0.0
    glow.omni_range = 13.0
    glow.shadow_enabled = false
    lamp.add_child(glow)
    street_lamps.append(glow)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    if color.is_equal_approx(ROAD_DARK):
        instance.material_override = _make_asphalt_material()
    elif color.is_equal_approx(SIDEWALK):
        instance.material_override = _make_sidewalk_material()
    else:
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

func _make_shop_interior() -> void:
    var center := Vector3(82, 0, 78)
    _interior_light(center + Vector3(-4.5, 3.1, 0.0))
    _interior_light(center + Vector3(4.5, 3.1, 0.0))
    _solid_box(self, center + Vector3(0, -0.15, 0), Vector3(18, 0.3, 18), Color(0.48, 0.45, 0.39))
    _solid_box(self, center + Vector3(-8.8, 2.0, 0), Vector3(0.4, 4.0, 18), Color(0.78, 0.75, 0.68))
    _solid_box(self, center + Vector3(8.8, 2.0, 0), Vector3(0.4, 4.0, 18), Color(0.78, 0.75, 0.68))
    _solid_box(self, center + Vector3(0, 2.0, 8.8), Vector3(18, 4.0, 0.4), Color(0.78, 0.75, 0.68))
    _solid_box(self, center + Vector3(-5.1, 2.0, -8.8), Vector3(7.8, 4.0, 0.4), Color(0.78, 0.75, 0.68))
    _solid_box(self, center + Vector3(5.1, 2.0, -8.8), Vector3(7.8, 4.0, 0.4), Color(0.78, 0.75, 0.68))
    _box(self, center + Vector3(0, 4.05, 0), Vector3(18, 0.25, 18), Color(0.34, 0.35, 0.36))
    _box(self, center + Vector3(0, 0.025, 0), Vector3(17.5, 0.05, 17.5), Color(0.62, 0.58, 0.49))
    _box(self, center + Vector3(0, 3.65, -8.55), Vector3(3.0, 0.5, 0.12), Color(0.12, 0.23, 0.31))
    _label(self, center + Vector3(0, 3.65, -8.42), "RP ELETRÔNICOS", 30, Color(0.95, 0.83, 0.48))
    _solid_box(self, center + Vector3(0, 0.65, -2.5), Vector3(7.5, 1.3, 1.5), Color(0.36, 0.22, 0.13))
    _box(self, center + Vector3(0, 1.34, -2.5), Vector3(7.8, 0.12, 1.7), Color(0.20, 0.20, 0.21))
    _label(self, center + Vector3(0, 2.0, -2.5), "ATENDIMENTO", 22, Color(1, 1, 1))
    for shelf_x in [-6.2, 6.2]:
        _solid_box(self, center + Vector3(shelf_x, 1.2, 1.2), Vector3(1.0, 2.4, 7.0), Color(0.34, 0.25, 0.18))
        for shelf_y in [0.55, 1.25, 1.95]:
            _box(self, center + Vector3(shelf_x, shelf_y, 1.2), Vector3(1.2, 0.10, 7.2), Color(0.20, 0.17, 0.14))
        for item_z in [-1.2, 0.7, 2.6, 4.1]:
            _box(self, center + Vector3(shelf_x, 1.65, item_z), Vector3(0.55, 0.55, 0.65), Color(0.17, 0.39, 0.55))
    for display_x in [-3.0, 0.0, 3.0]:
        _solid_box(self, center + Vector3(display_x, 0.55, 4.8), Vector3(2.0, 1.1, 1.4), Color(0.30, 0.31, 0.32))
        _box(self, center + Vector3(display_x, 1.15, 4.8), Vector3(1.9, 0.12, 1.3), Color(0.13, 0.14, 0.16))
        _box(self, center + Vector3(display_x, 1.65, 4.8), Vector3(0.7, 0.85, 0.12), Color(0.10, 0.34, 0.53))
    _label(self, center + Vector3(0, 2.7, 7.5), "CELULARES • SOM • DRONES", 20, Color(0.14, 0.18, 0.20))
    _box(self, center + Vector3(-3.8, 3.2, 0), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.9, 0.65))
    _box(self, center + Vector3(3.8, 3.2, 0), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.9, 0.65))

func _solid_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    _box(body, Vector3.ZERO, size, color)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

func _label(parent: Node3D, pos: Vector3, caption: String, font_size: int, color: Color) -> void:
    var label := Label3D.new()
    label.text = caption
    label.position = pos
    label.font_size = font_size
    label.modulate = color
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)

var player_shop_return := Vector3.ZERO
var player_is_inside_shop := false

func toggle_shop(player: CharacterBody3D) -> void:
    if player_is_inside_shop:
        player.global_position = player_shop_return
        player.velocity = Vector3.ZERO
        player_is_inside_shop = false
        notification_shop("Você saiu da loja.")
    else:
        player_shop_return = player.global_position
        player.global_position = Vector3(82, 1.0, 68)
        player.velocity = Vector3.ZERO
        player_is_inside_shop = true
        notification_shop("Bem-vindo à loja de eletrônicos.")

func notification_shop(message: String) -> void:
    RPState.notification.emit(message)


var player_building_return := Vector3.ZERO
var active_building := ""

func toggle_nearby_building(player: CharacterBody3D) -> void:
    if active_building != "":
        player.global_position = player_building_return
        player.velocity = Vector3.ZERO
        var exited := active_building
        active_building = ""
        RPState.notification.emit("Você saiu de " + exited + ".")
        return
    var shop_door := Vector3(82, 0, 68)
    var house_door := Vector3(-82, 0, 68)
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    if player_flat.distance_to(Vector2(shop_door.x, shop_door.z)) <= 7.0:
        player_building_return = player.global_position
        player.global_position = Vector3(82, 1.0, 72)
        active_building = "a loja de eletrônicos"
        player.velocity = Vector3.ZERO
        RPState.notification.emit("Bem-vindo à loja de eletrônicos.")
    elif player_flat.distance_to(Vector2(82.0, 130.0)) <= 18.0:
        player_building_return = player.global_position
        player.global_position = Vector3(82, 1.0, 132)
        active_building = "a concessionária"
        player.velocity = Vector3.ZERO
        RPState.notification.emit("Bem-vindo à concessionária. Abra VEÍCULOS para comprar.")
    elif player_flat.distance_to(Vector2(82.0, 190.0)) <= 18.0:
        player_building_return = player.global_position
        player.global_position = Vector3(82, 1.0, 192)
        active_building = "a loja de motos e mobilidade"
        player.velocity = Vector3.ZERO
        RPState.notification.emit("Bem-vindo à loja de motos e mobilidade. Abra LOJA DE MOTOS para comprar.")
    elif player_flat.distance_to(Vector2(house_door.x, house_door.z)) <= 7.0:
        if not RPState.owns_home:
            RPState.notification.emit("Esta casa está à venda por R$ 12.000. Use COMPRAR CASA para adquirir.")
            return
        player_building_return = player.global_position
        player.global_position = Vector3(-82, 1.0, 72)
        active_building = "a casa"
        player.velocity = Vector3.ZERO
        RPState.notification.emit("Você entrou em casa.")
    else:
        RPState.notification.emit("Chegue perto da porta de uma loja ou da casa para entrar.")

func buy_home(player: CharacterBody3D) -> void:
    if RPState.owns_home:
        RPState.notification.emit("Você já é proprietário desta casa.")
        return
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    if player_flat.distance_to(Vector2(-82.0, 68.0)) > 7.0:
        RPState.notification.emit("Vá até a porta da casa no bairro inicial para comprar o imóvel.")
        return
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_home_purchase()
        return
    if RPState.spend_money(12000):
        RPState.owns_home = true
        RPState.save_game()
        RPState.notification.emit("Parabéns! Você comprou sua casa por R$ 12.000. A propriedade foi salva.")

func _make_house_interior() -> void:
    var center := Vector3(-82, 0, 78)
    _interior_light(center + Vector3(-4.5, 3.1, -3.5))
    _interior_light(center + Vector3(4.5, 3.1, -3.5))
    _interior_light(center + Vector3(4.5, 3.1, 4.5))
    _interior_light(center + Vector3(-4.5, 3.1, 4.5))
    var wall := Color(0.82, 0.78, 0.68)
    var floor := Color(0.56, 0.48, 0.37)
    _solid_box(self, center + Vector3(0, -0.15, 0), Vector3(18, 0.3, 18), floor)
    _solid_box(self, center + Vector3(-8.8, 2.0, 0), Vector3(0.4, 4.0, 18), wall)
    _solid_box(self, center + Vector3(8.8, 2.0, 0), Vector3(0.4, 4.0, 18), wall)
    _solid_box(self, center + Vector3(0, 2.0, 8.8), Vector3(18, 4.0, 0.4), wall)
    _solid_box(self, center + Vector3(-5.1, 2.0, -8.8), Vector3(7.8, 4.0, 0.4), wall)
    _solid_box(self, center + Vector3(5.1, 2.0, -8.8), Vector3(7.8, 4.0, 0.4), wall)
    _box(self, center + Vector3(0, 4.05, 0), Vector3(18, 0.25, 18), Color(0.35, 0.34, 0.31))
    _box(self, center + Vector3(0, 0.025, 0), Vector3(17.5, 0.05, 17.5), Color(0.66, 0.58, 0.45))
    _label(self, center + Vector3(0, 3.45, -8.5), "CASA RP", 30, Color(0.28, 0.19, 0.12))
    # Sala: sofá, mesa de centro e televisão.
    _solid_box(self, center + Vector3(-4.7, 0.65, -3.0), Vector3(3.8, 1.3, 1.3), Color(0.34, 0.22, 0.16))
    _solid_box(self, center + Vector3(-2.0, 0.45, 0.0), Vector3(2.0, 0.9, 1.2), Color(0.42, 0.27, 0.16))
    _box(self, center + Vector3(-7.6, 1.8, -3.0), Vector3(0.15, 1.4, 2.2), Color(0.08, 0.09, 0.10))
    # Cozinha: bancada, pia e armários.
    _solid_box(self, center + Vector3(4.7, 0.65, -4.8), Vector3(5.0, 1.3, 1.1), Color(0.42, 0.40, 0.36))
    _box(self, center + Vector3(4.7, 1.34, -4.8), Vector3(5.1, 0.12, 1.2), Color(0.72, 0.72, 0.68))
    _solid_box(self, center + Vector3(4.8, 1.9, -7.2), Vector3(4.8, 0.8, 0.55), Color(0.55, 0.36, 0.22))
    # Quarto: cama e criado-mudo.
    _solid_box(self, center + Vector3(4.8, 0.45, 2.4), Vector3(3.6, 0.9, 4.0), Color(0.36, 0.39, 0.53))
    _box(self, center + Vector3(4.8, 0.96, 2.4), Vector3(3.5, 0.16, 3.9), Color(0.84, 0.82, 0.75))
    _solid_box(self, center + Vector3(7.0, 0.5, 5.2), Vector3(1.0, 1.0, 1.0), Color(0.39, 0.25, 0.15))
    # Banheiro: box do chuveiro, pia e vaso.
    _solid_box(self, center + Vector3(-5.2, 0.55, 5.5), Vector3(3.2, 1.1, 3.0), Color(0.72, 0.77, 0.78))
    _solid_box(self, center + Vector3(-7.0, 0.45, 2.8), Vector3(1.0, 0.9, 1.0), Color(0.88, 0.88, 0.84))
    _solid_box(self, center + Vector3(-3.4, 0.55, 6.7), Vector3(1.2, 1.1, 0.8), Color(0.91, 0.91, 0.87))
    _label(self, center + Vector3(-4.5, 2.3, -1.0), "SALA", 18, Color(0.25, 0.20, 0.16))
    _label(self, center + Vector3(4.7, 2.3, -6.2), "COZINHA", 18, Color(0.25, 0.20, 0.16))
    _label(self, center + Vector3(4.8, 2.3, 4.8), "QUARTO", 18, Color(0.25, 0.20, 0.16))
    _label(self, center + Vector3(-5.2, 2.3, 6.8), "BANHEIRO", 18, Color(0.25, 0.20, 0.16))


var car_position: Vector3 = RPState.parked_car_position
var car_in_use := false
const GARAGE_POSITION := Vector3(75, 0, 112)

func _make_garage() -> void:
    _box(self, GARAGE_POSITION + Vector3(0, 0.06, 0), Vector3(18, 0.12, 22), Color(0.34, 0.35, 0.36))
    _box(self, GARAGE_POSITION + Vector3(0, 3.0, -7.0), Vector3(13, 0.35, 0.5), Color(0.16, 0.20, 0.24))
    _box(self, GARAGE_POSITION + Vector3(-6.2, 2.0, 0), Vector3(0.45, 4.0, 14), Color(0.62, 0.64, 0.65))
    _box(self, GARAGE_POSITION + Vector3(6.2, 2.0, 0), Vector3(0.45, 4.0, 14), Color(0.62, 0.64, 0.65))
    _box(self, GARAGE_POSITION + Vector3(0, 4.0, 0), Vector3(13, 0.35, 14), Color(0.22, 0.25, 0.28))
    _box(self, GARAGE_POSITION + Vector3(0, 1.45, -6.7), Vector3(10, 2.9, 0.18), Color(0.20, 0.32, 0.40))
    _label(self, GARAGE_POSITION + Vector3(0, 4.6, -7.2), "GARAGEM RP", 26, Color(1.0, 0.86, 0.48))


func _make_parked_car() -> void:
    var car := Node3D.new()
    car.name = "ParkedCar"
    car.position = car_position
    car.visible = not RPState.garage_car_stored
    add_child(car)
    var sedan_scene := load(_get_owned_vehicle_model_path()) as PackedScene
    if sedan_scene == null:
        sedan_scene = load("res://assets/3d/vehicles/sedan.glb") as PackedScene
    if sedan_scene != null:
        var sedan := sedan_scene.instantiate() as Node3D
        if sedan != null:
            car.add_child(sedan)
            _label(car, Vector3(0, 2.2, 0), "MEU VEÍCULO", 18, Color(1, 1, 1))
            return
    _box(car, Vector3(0, 0.75, 0), Vector3(2.0, 0.75, 4.0), Color(0.12, 0.30, 0.62))
    _box(car, Vector3(0, 1.35, -0.25), Vector3(1.55, 0.75, 2.0), Color(0.28, 0.48, 0.61))

func toggle_garage(player: CharacterBody3D) -> void:
    if car_in_use or player.vehicle_mode:
        RPState.notification.emit("Estacione e saia do carro antes de usar a garagem.")
        return
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    if player_flat.distance_to(Vector2(GARAGE_POSITION.x, GARAGE_POSITION.z)) > 13.0:
        RPState.notification.emit("A garagem fica em Nova Aurora. Aproxime-se da entrada.")
        return
    var parked_car := get_node_or_null("ParkedCar") as Node3D
    if RPState.garage_car_stored:
        car_position = GARAGE_POSITION + Vector3(0, 0, 8.0)
        RPState.parked_car_position = car_position
        if is_instance_valid(parked_car):
            parked_car.position = car_position
            parked_car.visible = true
        RPState.garage_car_stored = false
        RPState.save_game()
        RPState.notification.emit("Carro retirado da garagem. Ele está estacionado na saída.")
    else:
        if is_instance_valid(parked_car):
            parked_car.visible = false
        RPState.garage_car_stored = true
        RPState.save_game()
        RPState.notification.emit("Carro guardado na garagem. Use GARAGEM novamente para retirar.")

func toggle_car(player: CharacterBody3D) -> void:
    if RPState.garage_car_stored:
        RPState.notification.emit("Seu carro está guardado. Vá até a garagem para retirá-lo.")
        return
    var parked_car := get_node_or_null("ParkedCar")
    if car_in_use:
        car_position = player.global_position
        RPState.parked_car_position = car_position
        RPState.save_game()
        if parked_car:
            parked_car.position = car_position
            parked_car.visible = true
        player.vehicle_mode = false
        player.global_position = car_position + Vector3(3.0, 1.0, 0.0)
        player.velocity = Vector3.ZERO
        car_in_use = false
        RPState.notification.emit("Você saiu do carro.")
        return
    var flat_player := Vector2(player.global_position.x, player.global_position.z)
    if flat_player.distance_to(Vector2(car_position.x, car_position.z)) > 5.5:
        RPState.notification.emit("Chegue perto do carro para entrar.")
        return
    player.global_position = car_position + Vector3(0, 1.0, 0)
    player.velocity = Vector3.ZERO
    player.vehicle_mode = true
    car_in_use = true
    if parked_car: parked_car.visible = false
    RPState.notification.emit("Você entrou no carro. Use o direcional para dirigir.")

func _interior_light(pos: Vector3) -> void:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = Color(1.0, 0.88, 0.68)
    light.light_energy = 1.35
    light.omni_range = 10.0
    light.shadow_enabled = true
    add_child(light)

var delivery_active := false
var delivery_targets: Array[Vector3] = [
    Vector3(70, 0.0, 30),
    Vector3(-65, 0.0, -28),
    Vector3(38, 0.0, 48),
    Vector3(-38, 0.0, 48),
    Vector3(-60, 0.0, 151),
    Vector3(60, 0.0, 174)
]
var delivery_index := 0
var delivery_target := Vector3(70, 0.0, 30)
var delivery_marker: MeshInstance3D

func _make_delivery_marker() -> void:
    delivery_marker = MeshInstance3D.new()
    delivery_marker.name = "DeliveryTarget"
    var marker_mesh := CylinderMesh.new()
    marker_mesh.top_radius = 0.65
    marker_mesh.bottom_radius = 0.9
    marker_mesh.height = 0.18
    delivery_marker.mesh = marker_mesh
    delivery_marker.position = delivery_target + Vector3(0, 0.18, 0)
    var marker_material := StandardMaterial3D.new()
    marker_material.albedo_color = Color(0.15, 0.8, 0.35)
    marker_material.emission_enabled = true
    marker_material.emission = Color(0.08, 0.65, 0.2)
    delivery_marker.material_override = marker_material
    delivery_marker.visible = false
    add_child(delivery_marker)

func start_delivery() -> void:
    if delivery_active:
        delivery_active = false
        if multiplayer.multiplayer_peer != null:
            RPNetwork.request_delivery_cancel()
        if is_instance_valid(delivery_marker):
            delivery_marker.visible = false
        RPState.notification.emit("Entrega cancelada. Nenhuma recompensa foi recebida.")
        return
    delivery_target = delivery_targets[delivery_index]
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_delivery_start()
        # A atribuição oficial (índice e destino) chega do servidor.
        return
    if is_instance_valid(delivery_marker):
        delivery_marker.position = delivery_target + Vector3(0, 0.18, 0)
    delivery_active = true
    if is_instance_valid(delivery_marker):
        delivery_marker.visible = true
    RPState.notification.emit("Entrega para " + _delivery_destination_name(delivery_index) + " aceita! Siga o marcador verde. Recompensa: R$ " + str(RPState.get_delivery_reward()) + ".")

func apply_network_delivery_assignment(index: int, target: Vector3) -> void:
    if index < 0 or index >= delivery_targets.size():
        return
    delivery_index = index
    delivery_target = target
    delivery_active = true
    if is_instance_valid(delivery_marker):
        delivery_marker.position = delivery_target + Vector3(0, 0.18, 0)
        delivery_marker.visible = true
    RPState.notification.emit("Entrega para " + _delivery_destination_name(delivery_index) + " aceita! Siga o marcador verde.")


func set_navigation_target(target_name: String, target_position: Vector3) -> void:
    navigation_target_name = target_name
    navigation_target = target_position
    navigation_active = true
    RPState.notification.emit("GPS definido para: " + target_name + ".")

func clear_navigation_target() -> void:
    navigation_active = false
    navigation_target_name = ""
    RPState.notification.emit("Destino personalizado do GPS removido.")

func get_delivery_destination_name() -> String:
    return _delivery_destination_name(delivery_index)

func _delivery_destination_name(index: int) -> String:
    match index:
        0:
            return "Centro"
        1:
            return "Bairro Sul"
        2:
            return "Zona Comercial"
        3:
            return "Bairro Norte"
        4:
            return "Nova Aurora — Distrito Oeste"
        5:
            return "Nova Aurora — Distrito Leste"
        _:
            return "destino desconhecido"

func _make_territory_war_marker() -> void:
    territory_war_marker = Node3D.new()
    territory_war_marker.name = "TerritoryWarMarker"
    territory_war_marker.visible = false
    add_child(territory_war_marker)
    var ring := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 22.0
    mesh.bottom_radius = 22.0
    mesh.height = 0.12
    ring.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.12, 0.12, 0.28)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.emission_enabled = true
    material.emission = Color(1.0, 0.04, 0.04)
    ring.material_override = material
    territory_war_marker.add_child(ring)
    var label := Label3D.new()
    label.name = "WarLabel"
    label.position = Vector3(0, 3.0, 0)
    label.text = "GUERRA DE FAMÍLIAS"
    label.font_size = 32
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    territory_war_marker.add_child(label)

func _update_territory_war_marker(data: Dictionary) -> void:
    if not is_instance_valid(territory_war_marker):
        return
    territory_war_marker.visible = bool(data.get("active", false))
    if territory_war_marker.visible:
        var p: Vector3 = data.get("position", Vector3.ZERO)
        territory_war_marker.position = p + Vector3(0, 0.10, 0)
        var label := territory_war_marker.get_node_or_null("WarLabel") as Label3D
        if label != null:
            label.text = "GUERRA: " + str(data.get("name", "TERRITÓRIO")) + "\nÁREA DE DISPUTA"

func _process(delta: float) -> void:
    regional_city_stream_timer += delta
    if regional_city_stream_timer >= 1.0:
        regional_city_stream_timer = 0.0
        _update_capital_district_streaming()
        _update_regional_city_streaming()
    territory_war_blink += delta
    if is_instance_valid(territory_war_marker) and territory_war_marker.visible:
        var pulse := 0.55 + 0.45 * absf(sin(territory_war_blink * 3.0))
        territory_war_marker.scale = Vector3.ONE * pulse
    _update_day_night(delta)
    _update_pedestrians(delta)
    _update_traffic_lights(delta)
    _update_traffic(delta)
    var current_player := get_node_or_null("Player")
    if current_player != null and current_player.has_method("set_vehicle_headlight_strength"):
        var daylight := clampf(sin((game_minutes / 1440.0) * TAU - PI * 0.5), 0.0, 1.0)
        current_player.call("set_vehicle_headlight_strength", 1.0 - daylight)
    progress_save_timer += delta
    if progress_save_timer >= 5.0:
        progress_save_timer = 0.0
        _save_player_checkpoint()
    var player := get_node_or_null("Player") as CharacterBody3D
    if player == null:
        return
    _update_pedestrian_job(player)
    if not delivery_active:
        return
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    var target_flat := Vector2(delivery_target.x, delivery_target.z)
    if player_flat.distance_to(target_flat) <= 4.0:
        delivery_active = false
        if is_instance_valid(delivery_marker):
            delivery_marker.visible = false
        var completed_destination := _delivery_destination_name(delivery_index)
        if multiplayer.multiplayer_peer != null:
            RPNetwork.request_delivery_claim()
            delivery_index = (delivery_index + 1) % delivery_targets.size()
        else:
            var reward: int = RPState.complete_delivery()
            delivery_index = (delivery_index + 1) % delivery_targets.size()
            RPState.notification.emit("Entrega em " + completed_destination + " concluída! Você recebeu R$ " + str(reward) + ".")


func _save_player_checkpoint() -> void:
    var player := get_node_or_null("Player") as CharacterBody3D
    if player == null or player.drone_mode or player.vehicle_mode:
        return
    if active_building != "" or player_is_inside_shop:
        return
    RPState.player_position = player.global_position
    RPState.save_game()

func _make_residential_homes() -> void:
    var lots := [
        Vector3(-68, 0, -68), Vector3(-45, 0, -68), Vector3(0, 0, -68),
        Vector3(45, 0, -68), Vector3(68, 0, -68),
        Vector3(-45, 0, 68), Vector3(45, 0, 68),
        Vector3(-55, 0, -84), Vector3(-30, 0, -84),
        Vector3(0, 0, -84), Vector3(30, 0, -84), Vector3(55, 0, -84),
        Vector3(-55, 0, 84), Vector3(-30, 0, 84),
        Vector3(0, 0, 84), Vector3(30, 0, 84), Vector3(55, 0, 84)
    ]
    var colors := [
        Color(0.78, 0.68, 0.54), Color(0.66, 0.72, 0.74),
        Color(0.78, 0.73, 0.62), Color(0.72, 0.58, 0.48)
    ]
    for i in range(lots.size()):
        _make_residential_home(lots[i], colors[i % colors.size()], i)

func _make_residential_home(pos: Vector3, wall_color: Color, variant: int) -> void:
    var home := StaticBody3D.new()
    home.name = "ResidentialHome_" + str(variant + 1)
    home.position = pos
    add_child(home)

    # Usa o modelo 3D CC0 em todos os lotes, sem deixar a antiga caixa visível por baixo.
    var house_scene := load("res://assets/3d/buildings/suburban-house-a.glb") as PackedScene
    if house_scene != null:
        var imported_house := house_scene.instantiate() as Node3D
        if imported_house != null:
            home.add_child(imported_house)
            # Mede a malha inteira (incluindo telhado/caixa-d'água) e encosta
            # o ponto mais baixo no piso. O modelo antigo usava escala fixa 2.5
            # sem corrigir a origem do GLB, deixando algumas casas enterradas.
            var house_size := Vector3(14.0, 8.0, 12.0)
            _fit_building_model(imported_house, house_size, 2.5)
            imported_house.position.y += 0.04
            var actual_house_collision_size := _building_collision_dimensions(imported_house, house_size, 2.5)
            var imported_collision := CollisionShape3D.new()
            var imported_shape := BoxShape3D.new()
            imported_shape.size = actual_house_collision_size
            imported_collision.shape = imported_shape
            imported_collision.position = Vector3(0, actual_house_collision_size.y * 0.5, 0)
            home.add_child(imported_collision)
            _label(home, Vector3(0, 8.8, -6.0), "RESIDÊNCIA " + str(variant + 1), 16, Color(1, 0.93, 0.78))
            return

    # Reserva visual caso o arquivo externo não esteja disponível.
    var width := 12.0 if variant % 2 == 0 else 10.0
    var depth := 9.0
    var height := 5.2
    var residential_facade := _box(home, Vector3(0, height * 0.5, 0), Vector3(width, height, depth), wall_color)
    residential_facade.material_override = _make_facade_material()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(width, height, depth)
    collision.shape = shape
    collision.position = Vector3(0, height * 0.5, 0)
    home.add_child(collision)
    _box(home, Vector3(0, height + 0.18, 0), Vector3(width + 0.8, 0.36, depth + 0.8), Color(0.30, 0.20, 0.16))
    var front := -depth * 0.5 - 0.07
    _box(home, Vector3(0, 1.15, front), Vector3(1.35, 2.3, 0.16), Color(0.25, 0.15, 0.10))
    for side in [-1.0, 1.0]:
        _box(home, Vector3(side * width * 0.29, 2.75, front), Vector3(1.8, 1.35, 0.12), WINDOW)
    _label(home, Vector3(0, 4.25, front - 0.18), "RESIDÊNCIA " + str(variant + 1), 16, Color(1, 0.93, 0.78))

func _make_bank_atm() -> void:
    _building(Vector3(52, 5, 120), Vector3(18, 10, 14), Color(0.35, 0.48, 0.57), -1.0)
    _label(self, Vector3(52, 10.8, 112.8), "BANCO NOVA AURORA", 22, Color(0.96, 0.88, 0.68))
    _box(self, Vector3(43.0, 1.15, 112.6), Vector3(2.0, 2.3, 0.45), Color(0.18, 0.22, 0.25))
    _box(self, Vector3(43.0, 1.65, 112.32), Vector3(1.35, 0.75, 0.08), Color(0.12, 0.48, 0.55))
    _label(self, Vector3(43.0, 2.35, 112.2), "ATM", 18, Color(1, 1, 1))

func is_near_gas_station(player: CharacterBody3D) -> bool:
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    return player_flat.distance_to(Vector2(-49.0, 116.0)) <= 10.0

func refuel_vehicle(player: CharacterBody3D) -> void:
    if not is_near_gas_station(player):
        RPState.notification.emit("Vá até o posto de combustível de Nova Aurora.")
        return
    if player.vehicle_fuel >= 99.5:
        RPState.notification.emit("O tanque já está cheio.")
        return
    var missing_fuel: float = 100.0 - float(player.vehicle_fuel)
    var price := maxi(1, ceili(missing_fuel * 3.0))
    if RPState.spend_money(price):
        player.refill_vehicle_fuel()
        RPState.notification.emit("Tanque abastecido! " + str(roundi(missing_fuel)) + "% adicionados por R$ " + str(price) + ".")

func repair_vehicle(player: CharacterBody3D) -> void:
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    if player_flat.distance_to(Vector2(GARAGE_POSITION.x, GARAGE_POSITION.z)) > 13.0:
        RPState.notification.emit("A oficina fica junto à garagem de Nova Aurora.")
        return
    if player.vehicle_mode or car_in_use:
        RPState.notification.emit("Saia do carro para realizar o reparo.")
        return
    if RPState.vehicle_health >= 99.5:
        RPState.notification.emit("Seu carro já está em ótimo estado.")
        return
    var missing_health: float = 100.0 - float(RPState.vehicle_health)
    var price := maxi(1, ceili(missing_health * 12.0))
    if RPState.spend_money(price):
        player.repair_vehicle()
        RPState.notification.emit("Carro reparado! Condição restaurada para 100% por R$ " + str(price) + ".")

func is_near_bank(player: CharacterBody3D) -> bool:
    var player_flat := Vector2(player.global_position.x, player.global_position.z)
    return player_flat.distance_to(Vector2(43.0, 112.6)) <= 5.0

func bank_deposit(player: CharacterBody3D) -> void:
    if is_near_bank(player):
        RPState.deposit_money(500)
    else:
        RPState.notification.emit("Vá até o caixa eletrônico de Nova Aurora.")

func bank_withdraw(player: CharacterBody3D) -> void:
    if is_near_bank(player):
        RPState.withdraw_money(500)
    else:
        RPState.notification.emit("Vá até o caixa eletrônico de Nova Aurora.")

func _update_day_night(delta: float) -> void:
    game_minutes = fposmod(game_minutes + delta, 1440.0)
    var day_angle := (game_minutes / 1440.0) * TAU
    var daylight := clampf(sin(day_angle - PI * 0.5), 0.0, 1.0)
    var night_strength := 1.0 - daylight
    for lamp in street_lamps:
        if is_instance_valid(lamp):
            lamp.light_energy = night_strength * 1.35
    if is_instance_valid(sun_light):
        sun_light.rotation_degrees.x = (game_minutes / 1440.0) * 360.0 - 90.0
        sun_light.rotation_degrees.y = -28.0
        sun_light.light_energy = lerpf(0.06, 1.25, daylight)
    if is_instance_valid(world_environment) and world_environment.environment != null:
        var env := world_environment.environment
        env.ambient_light_energy = lerpf(0.16, 0.65, daylight)
        env.ambient_light_color = Color(0.12, 0.16, 0.28).lerp(Color(0.62, 0.68, 0.76), daylight)
        var sky_material := env.sky.sky_material as ProceduralSkyMaterial
        if sky_material != null:
            sky_material.sky_top_color = Color(0.015, 0.025, 0.09).lerp(Color(0.18, 0.42, 0.72), daylight)
            sky_material.sky_horizon_color = Color(0.08, 0.09, 0.19).lerp(Color(0.68, 0.78, 0.88), daylight)

func get_clock_text() -> String:
    var total_minutes := int(game_minutes)
    var hours := total_minutes / 60
    var minutes := total_minutes % 60
    return "%02d:%02d" % [hours, minutes]

func _make_model_matte(root: Node) -> void:
    if root is MeshInstance3D:
        var mesh_instance := root as MeshInstance3D
        if mesh_instance.mesh != null:
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var source_material := mesh_instance.get_active_material(surface_index)
                if source_material is StandardMaterial3D:
                    var matte_material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
                    matte_material.roughness = 1.0
                    matte_material.metallic = 0.0
                    matte_material.emission_enabled = false
                    matte_material.emission = Color.BLACK
                    matte_material.clearcoat = 0.0
                    mesh_instance.set_surface_override_material(surface_index, matte_material)
    for child in root.get_children():
        _make_model_matte(child)


# Mundo regional: 35 km x 35 km. Cada cidade ocupa uma área de 14 km x 14 km.
# A capital fica no centro e as quatro cidades regionais nos cantos do mapa.
const REGIONAL_MAP_HALF_SIZE := 17500.0
const REGIONAL_CITY_OFFSET := 12000.0
var regional_asset_cache: Dictionary = {}
var regional_city_definitions: Array[Dictionary] = []
var regional_city_roots: Dictionary = {}
var regional_city_stream_timer := 0.0
var capital_district_definitions: Array[Dictionary] = []
var capital_district_roots: Dictionary = {}
const CAPITAL_DISTRICT_LOAD_DISTANCE := 4500.0
const CAPITAL_DISTRICT_UNLOAD_DISTANCE := 6000.0
const REGIONAL_CITY_LOAD_DISTANCE := 8500.0
const REGIONAL_CITY_UNLOAD_DISTANCE := 11000.0

func _make_regional_world() -> void:
    # Terreno modular para evitar uma única malha colossal e permitir expansão por regiões.
    var tile_size := 10000.0
    var regional_ground_material := _make_ground_shader()
    # Grade 7x7 de 10 km: cobertura regional de 70 km x 70 km.
    for tile_x in range(-3, 4):
        for tile_z in range(-3, 4):
            var tile := StaticBody3D.new()
            tile.name = "Terrain_%d_%d" % [tile_x, tile_z]
            tile.position = Vector3(float(tile_x) * tile_size, -0.45, float(tile_z) * tile_size)
            add_child(tile)
            var terrain_mesh := _box(tile, Vector3.ZERO, Vector3(tile_size, 0.8, tile_size), Color(0.20, 0.34, 0.18))
            terrain_mesh.material_override = regional_ground_material
            var collision := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = Vector3(tile_size, 0.8, tile_size)
            collision.shape = shape
            tile.add_child(collision)

    # Quatro cidades principais: capital central e três municípios conectados por rodovias.
    var city_centers: Array[Vector3] = [
        Vector3(0, 0, 0),
        Vector3(0, 0, -REGIONAL_CITY_OFFSET),
        Vector3(REGIONAL_CITY_OFFSET, 0, 0),
        Vector3(0, 0, REGIONAL_CITY_OFFSET)
    ]
    var city_names: Array[String] = [
        "RIO RISE — CAPITAL",
        "SANTA LUZIA",
        "VALE VERDE",
        "PORTO DOURADO"
    ]

    for index in range(city_centers.size()):
        if index == 0:
            _expand_capital_district(city_centers[index])
            _make_capital_neighborhood_roads(city_centers[index])
        else:
            # Cidades regionais são criadas somente quando o jogador se aproxima.
            # Isso evita carregar centenas de prédios e colisões das quatro cidades ao iniciar.
            regional_city_definitions.append({
                "center": city_centers[index],
                "name": city_names[index],
                "index": index
            })

    _make_regional_highways(city_centers)

func _update_regional_city_streaming() -> void:
    var player := get_node_or_null("Player") as Node3D
    if player == null:
        return
    var player_position := Vector2(player.global_position.x, player.global_position.z)
    for definition in regional_city_definitions:
        var city_index := int(definition["index"])
        var center: Vector3 = definition["center"]
        var distance := player_position.distance_to(Vector2(center.x, center.z))
        var loaded_city := regional_city_roots.get(city_index) as Node3D
        if is_instance_valid(loaded_city):
            if distance > REGIONAL_CITY_UNLOAD_DISTANCE:
                regional_city_roots.erase(city_index)
                loaded_city.queue_free()
        elif distance <= REGIONAL_CITY_LOAD_DISTANCE:
            var city_root := _make_regional_city(center, str(definition["name"]), city_index)
            if city_root != null:
                regional_city_roots[city_index] = city_root

func _expand_capital_district(center: Vector3) -> void:
    # Quadras da capital com modelos 3D variados, sem alterar ruas ou terreno.
    var residential_assets: Array[String] = [
        "res://assets/3d/city_kit/residencial/casa_media.glb",
        "res://assets/3d/city_kit/residencial/casa_alto_padrao.glb",
        "res://assets/3d/city_kit/residencial/casa_sobrado.glb",
        "res://assets/3d/city_kit/residencial/casas_geminadas.glb",
        "res://assets/3d/city_kit/residencial/predio_economico.glb",
        "res://assets/3d/city_kit/residencial/predio_alto.glb"
    ]
    var commercial_assets: Array[String] = [
        "res://assets/3d/city_kit/comercial/escritorio.glb",
        "res://assets/3d/city_kit/comercial/galeria_salas.glb",
        "res://assets/3d/city_kit/comercial/loja_simples.glb",
        "res://assets/3d/city_kit/comercial/hotel.glb"
    ]
    for block_x in range(-4, 5):
        for block_z in range(-4, 5):
            if abs(block_x) < 2 and abs(block_z) < 2:
                continue
            var p := center + Vector3(float(block_x) * 240.0, 0, float(block_z) * 240.0)
            var asset_path: String
            if abs(block_x) <= 2 or abs(block_z) <= 2:
                asset_path = commercial_assets[absi(block_x * 3 + block_z * 5) % commercial_assets.size()]
            else:
                asset_path = residential_assets[absi(block_x * 7 + block_z * 3) % residential_assets.size()]
            capital_district_definitions.append({
                "id": "%d_%d" % [block_x, block_z],
                "position": p,
                "asset": asset_path
            })

func _update_capital_district_streaming() -> void:
    var player := get_node_or_null("Player") as Node3D
    if player == null:
        return
    var player_position := Vector2(player.global_position.x, player.global_position.z)
    for definition in capital_district_definitions:
        var district_id := str(definition["id"])
        var district_position: Vector3 = definition["position"]
        var distance := player_position.distance_to(Vector2(district_position.x, district_position.z))
        var loaded_district := capital_district_roots.get(district_id) as Node3D
        if is_instance_valid(loaded_district):
            if distance > CAPITAL_DISTRICT_UNLOAD_DISTANCE:
                capital_district_roots.erase(district_id)
                loaded_district.queue_free()
        elif distance <= CAPITAL_DISTRICT_LOAD_DISTANCE:
            var district_root := Node3D.new()
            district_root.name = "CapitalBlock_" + district_id
            district_root.position = district_position
            add_child(district_root)
            _regional_asset(district_root, str(definition["asset"]), Vector3.ZERO, 4.0, Vector3(54, 28, 46))
            capital_district_roots[district_id] = district_root

func _make_capital_neighborhood_roads(center: Vector3) -> void:
    # A capital recebe uma malha de ruas locais entre os quarteirões de edifícios.
    for offset in [-960.0, -720.0, -480.0, -240.0, 240.0, 480.0, 720.0, 960.0]:
        _road_surface(self, center + Vector3(0, 0.055, offset), Vector3(2200, 0.14, 18))
        _road_surface(self, center + Vector3(offset, 0.055, 0), Vector3(18, 0.14, 2200))
        _sidewalk_surface(self, center + Vector3(0, 0.14, offset - 11.0), Vector3(2200, 0.20, 2.5))
        _sidewalk_surface(self, center + Vector3(0, 0.14, offset + 11.0), Vector3(2200, 0.20, 2.5))
        _sidewalk_surface(self, center + Vector3(offset - 11.0, 0.14, 0), Vector3(2.5, 0.20, 2200))
        _sidewalk_surface(self, center + Vector3(offset + 11.0, 0.14, 0), Vector3(2.5, 0.20, 2200))

    # Bairros com identidade própria na capital, não apenas pontos cardeais.
    _regional_district_sign(self, center + Vector3(0, 0, -720), "JARDIM IMPERIAL — RESIDENCIAL")
    _regional_district_sign(self, center + Vector3(0, 0, 720), "CENTRO COMERCIAL — SERVIÇOS")
    _regional_district_sign(self, center + Vector3(720, 0, 0), "VILA NOVA — EXPANSÃO URBANA")
    _regional_district_sign(self, center + Vector3(-720, 0, 0), "DISTRITO INDUSTRIAL")

func _make_regional_neighborhood_roads(city_root: Node3D, city_index: int) -> void:
    # Quatro bairros conectados ao centro por ruas coletoras e vias locais.
    for offset in [-960.0, -720.0, -480.0, -240.0, 240.0, 480.0, 720.0, 960.0]:
        _road_surface(city_root, Vector3(0, 0.055, offset), Vector3(2200, 0.14, 18))
        _road_surface(city_root, Vector3(offset, 0.055, 0), Vector3(18, 0.14, 2200))
        _sidewalk_surface(city_root, Vector3(0, 0.14, offset - 11.0), Vector3(2200, 0.20, 2.5))
        _sidewalk_surface(city_root, Vector3(0, 0.14, offset + 11.0), Vector3(2200, 0.20, 2.5))
        _sidewalk_surface(city_root, Vector3(offset - 11.0, 0.14, 0), Vector3(2.5, 0.20, 2200))
        _sidewalk_surface(city_root, Vector3(offset + 11.0, 0.14, 0), Vector3(2.5, 0.20, 2200))

    # Cada município recebe bairros próprios, com identidade urbana distinta.
    var district_names: Array[String] = []
    match city_index:
        1: # Santa Luzia
            district_names = ["JARDIM DAS FLORES", "VILA OPERÁRIA", "PARQUE INDUSTRIAL", "CENTRO HISTÓRICO"]
        2: # Vale Verde
            district_names = ["BOSQUE VERDE", "JARDIM RURAL", "BAIRRO DA ESTAÇÃO", "CENTRO DE VALE VERDE"]
        3: # Porto Dourado
            district_names = ["CENTRO PORTUÁRIO", "VILA DOS PESCADORES", "MARINA", "BAIRRO DOS ARMAZÉNS"]
        4: # Serra Azul
            district_names = ["ALTO DA SERRA", "VISTA DO VALE", "DISTRITO INDUSTRIAL", "CENTRO DE SERRA AZUL"]
        _:
            district_names = ["BAIRRO NORTE", "BAIRRO SUL", "BAIRRO LESTE", "BAIRRO OESTE"]
    _regional_district_sign(city_root, Vector3(0, 0, -720), district_names[0])
    _regional_district_sign(city_root, Vector3(0, 0, 720), district_names[1])
    _regional_district_sign(city_root, Vector3(720, 0, 0), district_names[2])
    _regional_district_sign(city_root, Vector3(-720, 0, 0), district_names[3])

    # Praças de bairro compactas, posicionadas entre quadras urbanas.
    for park_pos in [Vector3(-360, 0, -360), Vector3(360, 0, -360), Vector3(-360, 0, 360), Vector3(360, 0, 360)]:
        _box(city_root, park_pos, Vector3(46, 0.18, 46), Color(0.25, 0.40, 0.24))
        for tree_offset in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-14, 0, 14), Vector3(14, 0, 14)]:
            _regional_park_tree(city_root, park_pos + tree_offset)

func _regional_district_sign(parent: Node3D, pos: Vector3, text_value: String) -> void:
    var sign := Label3D.new()
    sign.position = pos + Vector3(0, 34, 0)
    sign.text = text_value
    sign.font_size = 28
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sign.modulate = Color(1.0, 0.91, 0.72)
    parent.add_child(sign)

func _regional_park_tree(parent: Node3D, pos: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.8
    trunk_mesh.bottom_radius = 1.2
    trunk_mesh.height = 8.0
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, 4.0, 0)
    var trunk_material := StandardMaterial3D.new()
    trunk_material.albedo_color = TRUNK
    trunk.material_override = trunk_material
    parent.add_child(trunk)

    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 5.0
    crown_mesh.height = 10.0
    crown.mesh = crown_mesh
    crown.position = pos + Vector3(0, 10.0, 0)
    var crown_material := StandardMaterial3D.new()
    crown_material.albedo_color = LEAF
    crown.material_override = crown_material
    parent.add_child(crown)

func _make_regional_city(center: Vector3, city_name: String, city_index: int) -> Node3D:
    var city_root := Node3D.new()
    city_root.name = "RegionalCity_%d_%s" % [city_index + 1, city_name.replace(" ", "_")]
    city_root.position = center
    add_child(city_root)

    # Núcleo urbano compacto de 2,2 km x 2,2 km: ruas conectadas e quadras caminháveis.
    _road_surface(city_root, Vector3(0, 0.06, 0), Vector3(2200, 0.16, 34))
    _road_surface(city_root, Vector3(0, 0.06, 0), Vector3(34, 0.16, 2200))
    _sidewalk_surface(city_root, Vector3(0, 0.14, 21), Vector3(2200, 0.22, 3.2))
    _sidewalk_surface(city_root, Vector3(21, 0.14, 0), Vector3(3.2, 0.22, 2200))
    # Peças modulares CC0 aplicadas no centro urbano de cada uma das cinco cidades.
    _regional_prop(city_root, "res://assets/3d/city_kit/extra/asfalto_cruzamento.glb", Vector3(0, 0.16, 0), 20.0)
    _regional_prop(city_root, "res://assets/3d/city_kit/extra/avenida_canteiro.glb", Vector3(0, 0.18, 620), 12.0)
    _regional_prop(city_root, "res://assets/3d/city_kit/extra/calcada.glb", Vector3(0, 0.18, 38), 8.0)
    _regional_prop(city_root, "res://assets/3d/city_kit/extra/calcada.glb", Vector3(38, 0.18, 0), 8.0, PI * 0.5)

    var colors: Array[Color] = [
        Color(0.55, 0.60, 0.64), Color(0.70, 0.66, 0.58),
        Color(0.48, 0.54, 0.59), Color(0.65, 0.61, 0.55)
    ]
    var building_index := 0
    for district_x in range(-4, 5):
        for district_z in range(-4, 5):
            var district := Vector3(float(district_x) * 240.0, 0, float(district_z) * 240.0)
            if abs(district_x) <= 1 and abs(district_z) <= 1:
                # Centro com prédios reais do kit, evitando torres em formato de cubo.
                var tower_assets: Array[String] = [
                    "res://assets/3d/city_kit/residencial/predio_alto.glb",
                    "res://assets/3d/city_kit/residencial/predio_apartamentos.glb",
                    "res://assets/3d/city_kit/comercial/escritorio.glb"
                ]
                var tower_path: String = tower_assets[absi(building_index + city_index) % tower_assets.size()]
                _regional_asset(city_root, tower_path, district + Vector3(42, 0, 34), 4.0, Vector3(58, 42, 48))
                if building_index % 2 == 0:
                    _regional_asset(city_root, "res://assets/3d/city_kit/comercial/galeria_salas.glb", district + Vector3(-48, 0, -38), 4.0, Vector3(48, 26, 40))
            else:
                # Bairros externos usam casas, sobrados, lojas e prédios GLB do kit CC0.
                var neighborhood_assets: Array[String] = [
                    "res://assets/3d/city_kit/residencial/casa_media.glb",
                    "res://assets/3d/city_kit/residencial/casa_sobrado.glb",
                    "res://assets/3d/city_kit/residencial/casas_geminadas.glb",
                    "res://assets/3d/city_kit/residencial/predio_economico.glb",
                    "res://assets/3d/city_kit/residencial/predio_alto.glb",
                    "res://assets/3d/city_kit/comercial/loja_simples.glb",
                    "res://assets/3d/city_kit/comercial/galeria_salas.glb",
                    "res://assets/3d/city_kit/comercial/escritorio.glb",
                    "res://assets/3d/city_kit/industrial/oficina.glb"
                ]
                if district_x == -3 and district_z == 2:
                    _regional_asset(city_root, "res://assets/3d/city_kit/extra/predio_misto.glb", district, 4.0, Vector3(56, 28, 46))
                elif district_x == 3 and district_z == -2:
                    _regional_asset(city_root, "res://assets/3d/city_kit/extra/casa_encosta.glb", district, 4.0, Vector3(42, 22, 38))
                else:
                    var selected_asset: String = neighborhood_assets[absi(district_x * 7 + district_z * 11 + city_index) % neighborhood_assets.size()]
                    _regional_asset(city_root, selected_asset, district, 4.0, Vector3(54, 28, 46))
                if (district_x + district_z + city_index) % 2 == 0:
                    var secondary_assets: Array[String] = [
                        "res://assets/3d/city_kit/residencial/casa_simples_precario.glb",
                        "res://assets/3d/city_kit/comercial/loja_simples.glb",
                        "res://assets/3d/city_kit/residencial/casas_geminadas.glb"
                    ]
                    var secondary_asset: String = secondary_assets[absi(district_x + district_z + city_index) % secondary_assets.size()]
                    _regional_asset(city_root, secondary_asset, district + Vector3(66, 0, 62), 3.5, Vector3(34, 20, 30))
            building_index += 1

    _make_regional_neighborhood_roads(city_root, city_index)

    # Equipamentos urbanos distribuídos no entorno do centro.
    var public_assets: Array[String] = [
        "res://assets/3d/city_kit/publicos/hospital.glb",
        "res://assets/3d/city_kit/publicos/policia.glb",
        "res://assets/3d/city_kit/publicos/escola.glb",
        "res://assets/3d/city_kit/publicos/bombeiros.glb",
        "res://assets/3d/city_kit/publicos/biblioteca.glb",
        "res://assets/3d/city_kit/publicos/prefeitura.glb",
        "res://assets/3d/city_kit/publicos/posto_saude.glb"
    ]
    for i in range(public_assets.size()):
        _regional_asset(city_root, public_assets[i], Vector3(-660.0 + float(i) * 220.0, 0, 620.0), 4.0, Vector3(58, 32, 48))

    var commercial_assets: Array[String] = [
        "res://assets/3d/city_kit/comercial/banco.glb",
        "res://assets/3d/city_kit/comercial/mercado.glb",
        "res://assets/3d/city_kit/comercial/restaurante.glb",
        "res://assets/3d/city_kit/comercial/loja_esquina.glb",
        "res://assets/3d/city_kit/comercial/escritorio.glb",
        "res://assets/3d/city_kit/comercial/feira_livre.glb",
        "res://assets/3d/city_kit/comercial/galeria_salas.glb",
        "res://assets/3d/city_kit/comercial/hotel.glb",
        "res://assets/3d/city_kit/comercial/loja_simples.glb",
        "res://assets/3d/city_kit/comercial/posto_combustivel.glb"
    ]
    for i in range(commercial_assets.size()):
        _regional_asset(city_root, commercial_assets[i], Vector3(-720.0 + float(i) * 160.0, 0, -620.0), 4.0, Vector3(48, 28, 40))

    var industrial_assets: Array[String] = [
        "res://assets/3d/city_kit/industrial/fabrica.glb",
        "res://assets/3d/city_kit/industrial/galpao.glb",
        "res://assets/3d/city_kit/industrial/oficina.glb"
    ]
    for i in range(industrial_assets.size()):
        _regional_asset(city_root, industrial_assets[i], Vector3(-240.0 + float(i) * 240.0, 0, 900.0), 4.0, Vector3(72, 30, 58))

    var sign := Label3D.new()
    sign.name = "CityName"
    sign.position = Vector3(0, 95, -1450)
    sign.text = city_name
    sign.font_size = 64
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    city_root.add_child(sign)
    return city_root

func _regional_building(parent: Node3D, pos: Vector3, size: Vector3, color: Color, floors: int) -> void:
    var body := StaticBody3D.new()
    body.position = pos + Vector3(0, size.y * 0.5, 0)
    parent.add_child(body)
    var facade := _box(body, Vector3.ZERO, size, color)
    facade.material_override = _make_facade_material()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

    # Agrupa todas as janelas em uma única MultiMesh por edifício.
    # A versão anterior criava um Node3D/MeshInstance para cada janela:
    # milhares de nós durante _ready() atrasavam ou travavam a inicialização
    # em celulares Android com memória e CPU limitadas.
    var window_rows := mini(floors, 18)
    var window_positions: Array[Vector3] = []
    for floor_index in range(window_rows):
        var y := -size.y * 0.5 + 2.2 + float(floor_index) * 3.1
        if y > size.y * 0.5 - 1.0:
            break
        for window_index in range(5):
            var x := -size.x * 0.5 + 9.0 + float(window_index) * ((size.x - 18.0) / 4.0)
            window_positions.append(Vector3(x, y, -size.z * 0.5 - 0.06))

    if not window_positions.is_empty():
        var window_mesh := BoxMesh.new()
        window_mesh.size = Vector3(7.0, 1.7, 0.12)
        var windows := MultiMesh.new()
        windows.transform_format = MultiMesh.TRANSFORM_3D
        windows.mesh = window_mesh
        windows.instance_count = window_positions.size()
        for window_index in range(window_positions.size()):
            windows.set_instance_transform(window_index, Transform3D(Basis.IDENTITY, window_positions[window_index]))
        var window_visual := MultiMeshInstance3D.new()
        window_visual.name = "FacadeWindows"
        window_visual.multimesh = windows
        var window_material := StandardMaterial3D.new()
        window_material.albedo_color = Color(0.12, 0.25, 0.34)
        window_visual.material_override = window_material
        body.add_child(window_visual)

func _regional_asset(parent: Node3D, scene_path: String, pos: Vector3, model_scale: float, collision_size: Vector3) -> void:
    var packed: PackedScene = regional_asset_cache.get(scene_path)
    if packed == null:
        packed = load(scene_path) as PackedScene
        if packed == null:
            push_warning("Asset regional ausente: " + scene_path)
            return
        regional_asset_cache[scene_path] = packed
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var model := packed.instantiate() as Node3D
    if model == null:
        body.queue_free()
        return
    body.add_child(model)
    _fit_building_model(model, collision_size, model_scale)
    var actual_collision_size := _building_collision_dimensions(model, collision_size, model_scale)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = actual_collision_size
    collision.shape = shape
    collision.position.y = actual_collision_size.y * 0.5
    body.add_child(collision)

func _regional_prop(parent: Node3D, scene_path: String, pos: Vector3, model_scale: float, yaw: float = 0.0) -> void:
    var packed: PackedScene = regional_asset_cache.get(scene_path)
    if packed == null:
        packed = load(scene_path) as PackedScene
        if packed == null:
            push_warning("Peça urbana ausente: " + scene_path)
            return
        regional_asset_cache[scene_path] = packed
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    model.position = pos
    model.scale = Vector3.ONE * model_scale
    model.rotation.y = yaw
    parent.add_child(model)
    _make_model_matte(model)

func _make_regional_highways(city_centers: Array[Vector3]) -> void:
    # Rodovias largas ligam os cinco centros. A malha de asfalto é segmentada para renderização.
    var links: Array[Array] = [
        [0, 1], [0, 2], [0, 3]
    ]
    for link in links:
        var a: Vector3 = city_centers[int(link[0])]
        var b: Vector3 = city_centers[int(link[1])]
        var midpoint := (a + b) * 0.5
        var delta := b - a
        var road := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(34, 0.18, delta.length())
        road.mesh = mesh
        road.position = midpoint + Vector3(0, 0.08, 0)
        road.rotation.y = atan2(-delta.x, -delta.z)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.075, 0.08, 0.085)
        material.roughness = 1.0
        road.material_override = _make_highway_material()
        add_child(road)
        for side in [-1.0, 1.0]:
            var barrier := MeshInstance3D.new()
            var barrier_mesh := BoxMesh.new()
            barrier_mesh.size = Vector3(0.7, 1.2, delta.length())
            barrier.mesh = barrier_mesh
            var road_side := Vector3(delta.z, 0, -delta.x).normalized()
            barrier.position = midpoint + road_side * side * 18.0 + Vector3(0, 0.65, 0)
            barrier.rotation.y = road.rotation.y
            var barrier_material := StandardMaterial3D.new()
            barrier_material.albedo_color = Color(0.48, 0.49, 0.47)
            barrier.material_override = barrier_material
            add_child(barrier)


func _get_owned_vehicle_model_path() -> String:
    var owned_item_ids: Array = RPState.inventory.keys()
    owned_item_ids.reverse()
    for item_id in owned_item_ids:
        var product: Dictionary = RPState.CATALOG.get(item_id, {})
        if bool(product.get("vehicle", false)) and int(RPState.inventory.get(item_id, 0)) > 0:
            return "res://assets/3d/vehicles/" + str(product.get("model", "sedan_medio")) + ".glb"
    return "res://assets/3d/vehicles/sedan_medio.glb"


func is_near_vehicle_dealership(player: CharacterBody3D) -> bool:
    return Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(82.0, 130.0)) <= 22.0


func is_near_mobility_shop(player: CharacterBody3D) -> bool:
    return Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(82.0, 190.0)) <= 22.0


func _fit_vehicle_display_model(model: Node3D, target_length: float, target_width: float, target_height: float) -> void:
    # Normaliza carros e motos de exposição para dimensões físicas, preservando a proporção.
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
        push_warning("Não foi possível medir o veículo de exposição: " + model.name)
        return
    var horizontal_max := maxf(bounds.size.x, bounds.size.z)
    var horizontal_min := minf(bounds.size.x, bounds.size.z)
    var fit_length := target_length / horizontal_max
    var fit_width := target_width / horizontal_min
    var fit_height := target_height / bounds.size.y
    var uniform_scale := minf(fit_length, minf(fit_width, fit_height))
    model.scale = Vector3.ONE * uniform_scale
    model.position = Vector3(
        -bounds.get_center().x * uniform_scale,
        -bounds.position.y * uniform_scale,
        -bounds.get_center().z * uniform_scale
    )

func _spawn_vehicle_display(asset_path: String, position: Vector3, scale_factor: float = 1.0) -> void:
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_warning("Modelo de exposição não encontrado: " + asset_path)
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    var display_root := Node3D.new()
    display_root.position = position
    add_child(display_root)
    display_root.add_child(model)
    var is_motorcycle := asset_path.contains("moto_")
    var target_length := 2.4 if is_motorcycle else 4.6
    var target_width := 1.0 if is_motorcycle else 1.95
    var target_height := 1.65 if is_motorcycle else 1.75
    _fit_vehicle_display_model(model, target_length * scale_factor, target_width * scale_factor, target_height * scale_factor)


func _make_vehicle_dealerships() -> void:
    # Exibe os quatro carros GLB realistas da garagem; os dois GLBs de motos ficam na loja ao lado.
    # Concessionária: estrutura comercial e veículos expostos em escala de rua.
    _city_asset("res://assets/3d/city_kit/comercial/loja_simples.glb", Vector3(82, 0, 130), 6.0, Vector3(30, 20, 24), -1.0)
    _box(self, Vector3(82, 0.07, 130), Vector3(30, 0.14, 26), Color(0.28, 0.30, 0.32))
    _box(self, Vector3(82, 0.18, 130), Vector3(26, 0.08, 22), Color(0.16, 0.18, 0.20))
    _label(self, Vector3(82, 6.0, 116), "CONCESSIONÁRIA RIO RISE", 30, Color(0.95, 0.84, 0.58))
    # Exposição com modelos GLB realistas e texturas PBR incorporadas.
    for i in range(4):
        var x := 70.0 + float(i) * 7.5
        _box(self, Vector3(x, 0.22, 134), Vector3(6.5, 0.18, 7.0), Color(0.40, 0.42, 0.44))
    _spawn_vehicle_display("res://assets/3d/vehicles/hatchback_popular.glb", Vector3(70, 0.32, 134))
    _spawn_vehicle_display("res://assets/3d/vehicles/sedan_medio.glb", Vector3(77.5, 0.32, 134))
    _spawn_vehicle_display("res://assets/3d/vehicles/suv_luxo.glb", Vector3(85, 0.32, 134))
    _spawn_vehicle_display("res://assets/3d/vehicles/sedan_luxo.glb", Vector3(92.5, 0.32, 134))

    # Loja de motos: exposição exclusiva de motocicletas.
    _city_asset("res://assets/3d/city_kit/comercial/loja_simples.glb", Vector3(82, 0, 190), 6.0, Vector3(30, 20, 24), -1.0)
    _box(self, Vector3(82, 0.07, 190), Vector3(30, 0.14, 26), Color(0.30, 0.31, 0.32))
    _label(self, Vector3(82, 6.0, 176), "LOJA DE MOTOS", 28, Color(0.95, 0.84, 0.58))
    _spawn_vehicle_display("res://assets/3d/vehicles/moto_esportiva.glb", Vector3(72, 0.15, 193))
    _spawn_vehicle_display("res://assets/3d/vehicles/moto_urbana.glb", Vector3(82, 0.15, 193))
