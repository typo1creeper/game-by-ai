extends Area2D
class_name XpCore
## Collectible XP shard. Flies to the player when close enough.

const SCENE := preload("res://scenes/xp_core.tscn")

var value := 1
var _tw := 0.0
var _picked := false


static func create(pos: Vector2, p_value: int) -> XpCore:
	var c: XpCore = SCENE.instantiate()
	c.global_position = pos
	c.value = p_value
	return c


func _ready() -> void:
	_tw = randf_range(0.0, TAU)
	add_to_group("cores")


func _physics_process(delta: float) -> void:
	_tw += delta * 5.0
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		position.y += 30.0 * delta
		return
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	if dist < player.magnet_radius:
		global_position += to_p.normalized() * clampf((player.magnet_radius - dist) * 8.0, 0.0, 900.0) * delta
	if dist < 20.0:
		_collect(player)


func _collect(player: Node2D) -> void:
	if _picked:
		return
	_picked = true
	player.add_xp(value)
	SFX.play("pickup", -8.0, 1.0 + minf(value, 4) * 0.05)
	var game := get_tree().current_scene
	if game != null and game.has_method("core_burst"):
		game.core_burst(global_position)
	queue_free()


func _draw() -> void:
	var s := 5.0 + value * 0.8
	var bob := sin(_tw) * 0.6
	var col := Color(0.4, 1.0, 0.75)
	var pts := PackedVector2Array([
		Vector2(0, -s), Vector2(s * 0.6, 0), Vector2(0, s), Vector2(-s * 0.6, 0),
	])
	draw_colored_polygon(pts, col)
	var pts2 := PackedVector2Array([
		Vector2(0, -s * 0.5), Vector2(s * 0.3, 0), Vector2(0, s * 0.5), Vector2(-s * 0.3, 0),
	])
	draw_colored_polygon(pts2, Color(1, 1, 1, 0.8))
	queue_redraw()
