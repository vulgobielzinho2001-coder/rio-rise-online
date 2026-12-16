extends Control

var direction := Vector2.ZERO

func _draw() -> void:
    draw_circle(Vector2(80, 80), 76.0, Color(0.05, 0.05, 0.05, 0.38))
    draw_arc(Vector2(80, 80), 76.0, 0.0, TAU, 48, Color(0.85, 0.85, 0.85, 0.5), 3.0)
    draw_circle(Vector2(80, 80) + direction * 76.0, 30.0, Color(0.88, 0.89, 0.91, 0.82))
