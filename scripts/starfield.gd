extends Node2D
class_name Starfield
## Procedural parallax starfield background. Lives in world space.

const STAR_COUNT := 150

var bounds_rect := Rect2(-1200, -800, 2400, 1600)

var _stars: Array[Dictionary] = []


func _ready() -> void:
	for i in STAR_COUNT:
		_stars.append({
			"pos": Vector2(
				randf_range(bounds_rect.position.x, bounds_rect.end.x),
				randf_range(bounds_rect.position.y, bounds_rect.end.y)
			),
			"depth": randf_range(0.2, 1.0),
			"size": randf_range(0.5, 1.8),
			"tw": randf_range(0.0, TAU),
		})
	queue_redraw()


func _process(delta: float) -> void:
	var drift := Vector2(-18.0, 12.0) * delta
	for s in _stars:
		var p: Vector2 = s["pos"]
		var d: float = s["depth"]
		p += drift * d
		if p.x < bounds_rect.position.x:
			p.x += bounds_rect.size.x
		elif p.x > bounds_rect.end.x:
			p.x -= bounds_rect.size.x
		if p.y < bounds_rect.position.y:
			p.y += bounds_rect.size.y
		elif p.y > bounds_rect.end.y:
			p.y -= bounds_rect.size.y
		s["pos"] = p
		s["tw"] += delta * (1.5 + d)
	queue_redraw()


func _draw() -> void:
	for s in _stars:
		var tw: float = s["tw"]
		var d: float = s["depth"]
		var a := 0.2 + 0.6 * (0.5 + 0.5 * sin(tw))
		var col := Color(0.55, 0.75, 1.0, a * d)
		draw_circle(s["pos"], s["size"] * d, col)
