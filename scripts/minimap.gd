extends Control

var player: Node3D
var world: Node
var map_size := Vector2(176, 176)
var world_half := 160.0

func _ready() -> void:
    custom_minimum_size = map_size
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    var rect := Rect2(Vector2.ZERO, size)
    draw_rect(rect, Color(0.07, 0.09, 0.10, 0.88), true)
    draw_rect(rect, Color(0.75, 0.78, 0.78), false, 2.0)
    var center := size * 0.5
    var scale_factor := minf(size.x, size.y) / (world_half * 2.0)
    # Vias principais e ruas transversais.
    draw_rect(Rect2(Vector2(0, center.y - 5.0 * scale_factor), Vector2(size.x, 10.0 * scale_factor)), Color(0.34, 0.36, 0.38))
    draw_rect(Rect2(Vector2(center.x - 4.5 * scale_factor, 0), Vector2(9.0 * scale_factor, size.y)), Color(0.34, 0.36, 0.38))
    for road_z in [-38.0, 38.0]:
        var y: float = center.y + float(road_z) * scale_factor
        draw_rect(Rect2(Vector2(0, y - 4.5 * scale_factor), Vector2(size.x, 9.0 * scale_factor)), Color(0.29, 0.31, 0.33))
    # Acesso rodoviário e avenida de Nova Aurora.
    draw_rect(Rect2(Vector2(center.x - 5.0 * scale_factor, center.y + 75.0 * scale_factor), Vector2(10.0 * scale_factor, 76.0 * scale_factor)), Color(0.34, 0.36, 0.38))
    var nova_y := center.y + 151.0 * scale_factor
    draw_rect(Rect2(Vector2(0, nova_y - 5.0 * scale_factor), Vector2(size.x, 10.0 * scale_factor)), Color(0.29, 0.31, 0.33))
    draw_rect(Rect2(center + Vector2(61.0, 151.0) * scale_factor - Vector2(17.0, 17.0) * scale_factor, Vector2(34.0, 34.0) * scale_factor), Color(0.48, 0.53, 0.39))
    _dot(center + Vector2(61.0, 151.0) * scale_factor, Color(0.95, 0.78, 0.28))
    if is_instance_valid(player):
        var px := center.x + player.global_position.x * scale_factor
        var py := center.y + player.global_position.z * scale_factor
        draw_circle(Vector2(px, py), 5.0, Color(0.25, 0.85, 1.0))
        draw_line(Vector2(px, py), Vector2(px, py - 10.0), Color.WHITE, 2.0)
    # Pontos de referência: loja, casa, banco e praça de Nova Aurora.
    _dot(center + Vector2(82.0, 78.0) * scale_factor, Color(1.0, 0.72, 0.18))
    _dot(center + Vector2(-82.0, 78.0) * scale_factor, Color(0.35, 0.85, 0.45))
    _dot(center + Vector2(43.0, 112.6) * scale_factor, Color(0.25, 0.85, 1.0))
    _dot(center + Vector2(-49.0, 116.0) * scale_factor, Color(1.0, 0.38, 0.18))
    _dot(center + Vector2(75.0, 112.0) * scale_factor, Color(1.0, 0.86, 0.35))
    # Seis pontos possíveis de entrega; o destino ativo recebe destaque maior.
    var delivery_points := [Vector2(70, 30), Vector2(-65, -28), Vector2(38, 48), Vector2(-38, 48), Vector2(-60, 151), Vector2(60, 174)]
    for point in delivery_points:
        _dot(center + point * scale_factor, Color(0.22, 0.58, 0.30))
    # Residências disponíveis no bairro.
    var homes := [
        Vector2(-68, -68), Vector2(-45, -68), Vector2(0, -68),
        Vector2(45, -68), Vector2(68, -68), Vector2(-45, 68),
        Vector2(45, 68), Vector2(-55, -84), Vector2(-30, -84),
        Vector2(0, -84), Vector2(30, -84), Vector2(55, -84),
        Vector2(-55, 84), Vector2(-30, 84), Vector2(0, 84),
        Vector2(30, 84), Vector2(55, 84)
    ]
    for home_pos in homes:
        _dot(center + home_pos * scale_factor, Color(0.45, 0.72, 1.0))
    var war_data := RPNetwork.get_territory_war_state()
    if bool(war_data.get("active", false)):
        var war_pos: Vector3 = war_data.get("position", Vector3.ZERO)
        var war_dot := center + Vector2(war_pos.x, war_pos.z) * scale_factor
        draw_circle(war_dot, 9.0 + 2.0 * absf(sin(Time.get_ticks_msec() / 250.0)), Color(1.0, 0.12, 0.12), false, 3.0)
        draw_string(ThemeDB.fallback_font, war_dot + Vector2(10, -8), "GUERRA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.3, 0.3))
    # GPS personalizado tem prioridade; sem ele, mostra a rota da entrega ativa.
    if is_instance_valid(world):
        var has_route := false
        var route_target := Vector3.ZERO
        var route_color := Color(0.25, 1.0, 0.35)
        if bool(world.get("navigation_active")):
            has_route = true
            route_target = world.get("navigation_target")
            route_color = Color(0.25, 0.82, 1.0)
        elif bool(world.get("delivery_active")):
            has_route = true
            route_target = world.get("delivery_target")
        if has_route:
            var active_point := center + Vector2(route_target.x, route_target.z) * scale_factor
            if is_instance_valid(player):
                var player_point := center + Vector2(player.global_position.x, player.global_position.z) * scale_factor
                draw_line(player_point, active_point, route_color, 2.2)
            draw_circle(active_point, 6.0, route_color)
            draw_circle(active_point, 9.0, Color(route_color.r, route_color.g, route_color.b, 0.35), false, 1.5)

func _dot(point: Vector2, color: Color) -> void:
    draw_circle(point, 3.5, color)
