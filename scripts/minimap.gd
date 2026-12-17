extends Control

signal close_requested

var player: Node3D
var world: Node
var map_size := Vector2(176, 176)
var world_half := 17500.0
var full_map_mode := false
var zoom := 1.0
var center_world := Vector2.ZERO
var drag_start := Vector2.ZERO
var last_pointer := Vector2.ZERO
var pointer_down := false
var moved_pointer := false
var map_marks: Array[Dictionary] = []
const MARKS_PATH := "user://rio_rise_map_marks.cfg"

func _ready() -> void:
    custom_minimum_size = map_size
    mouse_filter = Control.MOUSE_FILTER_STOP if full_map_mode else Control.MOUSE_FILTER_IGNORE
    if full_map_mode:
        center_world = Vector2.ZERO
        _load_marks()

func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    var rect := Rect2(Vector2.ZERO, size)
    draw_rect(rect, Color(0.035, 0.055, 0.065, 0.97), true)
    draw_rect(rect, Color(0.48, 0.67, 0.73), false, 2.0)
    var center := size * 0.5
    var half := world_half / zoom if full_map_mode else 160.0
    var scale_factor := minf(size.x, size.y) / (half * 2.0)
    var map_center := center_world if full_map_mode else Vector2.ZERO
    if full_map_mode:
        # Grade cartográfica leve para orientação e escala.
        for km in range(-15, 16, 5):
            var gx := center.x + (float(km) * 1000.0 - map_center.x) * scale_factor
            var gy := center.y + (float(km) * 1000.0 - map_center.y) * scale_factor
            draw_line(Vector2(gx, 0), Vector2(gx, size.y), Color(0.24, 0.31, 0.32, 0.38), 1.0)
            draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(0.24, 0.31, 0.32, 0.38), 1.0)
        var city_centers := [Vector2(0,0), Vector2(10500,10500), Vector2(-10500,10500), Vector2(10500,-10500), Vector2(-10500,-10500)]
        var city_names := ["RIO RISE", "SANTA LUZIA", "VALE VERDE", "PORTO DOURADO", "SERRA AZUL"]
        for i in range(city_centers.size()):
            var c: Vector2 = city_centers[i]
            var p := _world_to_screen(c, center, scale_factor, map_center)
            var city_radius := 7000.0 * scale_factor
            draw_circle(p, city_radius, Color(0.18, 0.32, 0.35, 0.22))
            draw_arc(p, city_radius, 0.0, TAU, 64, Color(0.42, 0.67, 0.68, 0.9), 2.0)
            draw_string(ThemeDB.fallback_font, p + Vector2(-42, -city_radius - 8), city_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.94, 0.84))
        # Rodovias regionais ligam os cinco municípios à capital.
        for c in [Vector2(10500,10500), Vector2(-10500,10500), Vector2(10500,-10500), Vector2(-10500,-10500)]:
            draw_line(_world_to_screen(Vector2.ZERO, center, scale_factor, map_center), _world_to_screen(c, center, scale_factor, map_center), Color(0.68,0.62,0.42,0.9), maxf(2.0, 9.0 * scale_factor))
        # Avenidas e bairros simplificados em cada cidade.
        for c in city_centers:
            var p := _world_to_screen(c, center, scale_factor, map_center)
            for offset in [-6000.0, -4500.0, -3000.0, -1500.0, 1500.0, 3000.0, 4500.0, 6000.0]:
                var x1 := _world_to_screen(c + Vector2(-7000, offset), center, scale_factor, map_center)
                var x2 := _world_to_screen(c + Vector2(7000, offset), center, scale_factor, map_center)
                var z1 := _world_to_screen(c + Vector2(offset, -7000), center, scale_factor, map_center)
                var z2 := _world_to_screen(c + Vector2(offset, 7000), center, scale_factor, map_center)
                draw_line(x1, x2, Color(0.52,0.55,0.56,0.7), maxf(1.0, 4.0 * scale_factor))
                draw_line(z1, z2, Color(0.52,0.55,0.56,0.7), maxf(1.0, 4.0 * scale_factor))
            draw_circle(p, maxf(4.0, 22.0 * scale_factor), Color(0.95,0.75,0.32))
    else:
        # Minimapa local: vias, pontos de interesse e residências próximas.
        draw_rect(Rect2(Vector2(0, center.y - 5.0 * scale_factor), Vector2(size.x, 10.0 * scale_factor)), Color(0.34, 0.36, 0.38))
        draw_rect(Rect2(Vector2(center.x - 4.5 * scale_factor, 0), Vector2(9.0 * scale_factor, size.y)), Color(0.34, 0.36, 0.38))
        for road_z in [-38.0, 38.0]:
            var y: float = center.y + float(road_z) * scale_factor
            draw_rect(Rect2(Vector2(0, y - 4.5 * scale_factor), Vector2(size.x, 9.0 * scale_factor)), Color(0.29, 0.31, 0.33))
        draw_rect(Rect2(center + Vector2(61.0, 151.0) * scale_factor - Vector2(17.0, 17.0) * scale_factor, Vector2(34.0, 34.0) * scale_factor), Color(0.48, 0.53, 0.39))
        for point in [Vector2(82,78), Vector2(-82,78), Vector2(43,112.6), Vector2(-49,116), Vector2(75,112)]:
            _dot(center + point * scale_factor, Color(1.0,0.72,0.18))
        for point in [Vector2(-68,-68),Vector2(-45,-68),Vector2(0,-68),Vector2(45,-68),Vector2(68,-68),Vector2(-45,68),Vector2(45,68)]:
            _dot(center + point * scale_factor, Color(0.45,0.72,1.0))
    # Marcadores pessoais aparecem nos dois mapas.
    for mark in map_marks:
        var mark_pos := _world_to_screen(Vector2(float(mark.get("x",0.0)), float(mark.get("z",0.0))), center, scale_factor, map_center) if full_map_mode else center + Vector2(float(mark.get("x",0.0)),float(mark.get("z",0.0))) * scale_factor
        if rect.has_point(mark_pos):
            draw_circle(mark_pos, 6.0 if full_map_mode else 4.5, Color(1.0,0.32,0.72))
            draw_circle(mark_pos, 9.0 if full_map_mode else 7.0, Color(1.0,0.32,0.72,0.55), false, 1.5)
    if is_instance_valid(player):
        var player_world := Vector2(player.global_position.x, player.global_position.z)
        var player_point := _world_to_screen(player_world, center, scale_factor, map_center) if full_map_mode else center + player_world * scale_factor
        draw_circle(player_point, 6.0 if full_map_mode else 5.0, Color(0.25,0.85,1.0))
        draw_line(player_point, player_point + Vector2(0,-12), Color.WHITE, 2.0)
    if is_instance_valid(world):
        var has_route := bool(world.get("navigation_active")) or bool(world.get("delivery_active"))
        if has_route:
            var target: Vector3 = world.get("navigation_target") if bool(world.get("navigation_active")) else world.get("delivery_target")
            var target_world := Vector2(target.x,target.z)
            var target_point := _world_to_screen(target_world,center,scale_factor,map_center) if full_map_mode else center + target_world * scale_factor
            if is_instance_valid(player):
                var pp := _world_to_screen(Vector2(player.global_position.x,player.global_position.z),center,scale_factor,map_center) if full_map_mode else center + Vector2(player.global_position.x,player.global_position.z)*scale_factor
                draw_line(pp,target_point,Color(0.20,0.95,0.55),3.0)
            draw_circle(target_point,7.0,Color(0.20,0.95,0.55))
    if full_map_mode:
        draw_string(ThemeDB.fallback_font, Vector2(14, size.y - 16), "TOQUE NO MAPA PARA MARCAR DESTINO  •  ARRASTE PARA MOVER", HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 13, Color(0.88,0.92,0.91))

func _world_to_screen(point: Vector2, screen_center: Vector2, scale_factor: float, map_center: Vector2) -> Vector2:
    return screen_center + (point - map_center) * scale_factor

func _gui_input(event: InputEvent) -> void:
    if not full_map_mode:
        return
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            _change_zoom(1.25)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            _change_zoom(0.8)
        elif event.button_index == MOUSE_BUTTON_LEFT:
            pointer_down = event.pressed
            if event.pressed:
                drag_start = event.position
                last_pointer = event.position
                moved_pointer = false
            elif not moved_pointer:
                _mark_from_screen(event.position)
    elif event is InputEventMouseMotion and pointer_down:
        if event.position.distance_to(drag_start) > 12.0:
            moved_pointer = true
        _pan(event.position - last_pointer)
        last_pointer = event.position
    elif event is InputEventScreenTouch:
        if event.pressed:
            pointer_down = true
            drag_start = event.position
            last_pointer = event.position
            moved_pointer = false
        else:
            pointer_down = false
            if not moved_pointer:
                _mark_from_screen(event.position)
    elif event is InputEventScreenDrag and pointer_down:
        if event.position.distance_to(drag_start) > 12.0:
            moved_pointer = true
        _pan(event.position - last_pointer)
        last_pointer = event.position

func _pan(delta: Vector2) -> void:
    var scale_factor := minf(size.x,size.y) / ((world_half / zoom) * 2.0)
    if scale_factor > 0.0:
        center_world -= delta / scale_factor
        queue_redraw()

func _change_zoom(factor: float) -> void:
    zoom = clampf(zoom * factor, 0.5, 8.0)
    queue_redraw()

func zoom_in() -> void:
    _change_zoom(1.5)

func zoom_out() -> void:
    _change_zoom(1.0 / 1.5)

func center_on_player() -> void:
    if is_instance_valid(player):
        center_world = Vector2(player.global_position.x,player.global_position.z)
        zoom = maxf(zoom,2.0)
        queue_redraw()

func _mark_from_screen(point: Vector2) -> void:
    var center := size * 0.5
    var scale_factor := minf(size.x,size.y) / ((world_half / zoom) * 2.0)
    var world_point := center_world + (point - center) / scale_factor
    world_point.x = clampf(world_point.x,-24900.0,24900.0)
    world_point.y = clampf(world_point.y,-24900.0,24900.0)
    var mark_name := "Ponto marcado %02d" % (map_marks.size()+1)
    var mark := {"name":mark_name,"x":world_point.x,"z":world_point.y}
    map_marks.append(mark)
    _save_marks()
    if is_instance_valid(world) and world.has_method("set_navigation_target"):
        world.call("set_navigation_target",mark_name,Vector3(world_point.x,0,world_point.y))
    queue_redraw()

func _load_marks() -> void:
    var config := ConfigFile.new()
    if config.load(MARKS_PATH) != OK:
        return
    var stored: Variant = config.get_value("map","marks",[])
    map_marks.clear()
    if stored is Array:
        for entry in stored:
            if entry is Dictionary and entry.has("x") and entry.has("z"):
                map_marks.append({
                    "name": str(entry.get("name", "Ponto marcado")),
                    "x": float(entry.get("x", 0.0)),
                    "z": float(entry.get("z", 0.0))
                })

func _save_marks() -> void:
    var config := ConfigFile.new()
    config.set_value("map","marks",map_marks)
    config.save(MARKS_PATH)

func _dot(point: Vector2, color: Color) -> void:
    draw_circle(point, 3.5, color)
