extends Area2D
class_name Enemy
## Enemy ship. Types: drone, spitter, brute, splitter, boss.

signal dead(which: Enemy)

const ARENA_RECT := Rect2(-1200, -800, 2400, 1600)
const PLAYER_RADIUS := 13.0

const TYPES := {
	"drone": {
		"hp": 22.0, "speed": 155.0, "damage": 8.0, "radius": 12.0,
		"color": Color(1.0, 0.35, 0.75), "glow": Color(1.0, 0.35, 0.8, 0.45),
		"score": 10, "xp": 1,
	},
	"spitter": {
		"hp": 46.0, "speed": 92.0, "damage": 10.0, "radius": 16.0,
		"color": Color(1.0, 0.62, 0.12), "glow": Color(1.0, 0.6, 0.15, 0.45),
		"score": 20, "xp": 2,
	},
	"brute": {
		"hp": 150.0, "speed": 62.0, "damage": 24.0, "radius": 25.0,
		"color": Color(1.0, 0.16, 0.22), "glow": Color(1.0, 0.15, 0.2, 0.5),
		"score": 40, "xp": 3,
	},
	"splitter": {
		"hp": 32.0, "speed": 135.0, "damage": 8.0, "radius": 13.0,
		"color": Color(0.45, 1.0, 0.35), "glow": Color(0.4, 1.0, 0.3, 0.45),
		"score": 25, "xp": 2,
	},
	"boss": {
		"hp": 1900.0, "speed": 52.0, "damage": 32.0, "radius": 46.0,
		"color": Color(0.9, 0.3, 1.0), "glow": Color(0.85, 0.3, 1.0, 0.6),
		"score": 600, "xp": 4,
	},
}

var type := "drone"
var hp := 22.0
var max_hp := 22.0
var speed := 150.0
var contact_damage := 8.0
var radius := 12.0
var score_value := 10
var xp_value := 1
var is_boss := false

var _color := Color.WHITE
var _glow := Color.WHITE
var _flash := 0.0
var _contact_cd := 0.0
var _shoot_cd := 1.4
var _boss_action_cd := 2.2
var _boss_minion_cd := 3.5
var _boss_minions := 0
var _phase := 0.0
var _knock := Vector2.ZERO


func _ready() -> void:
	add_to_group("enemies")
	_apply_visuals()


func setup(p_type: String, hp_mult: float, speed_mult: float, dmg_mult: float) -> void:
	type = p_type
	var t: Dictionary = TYPES[type]
	max_hp = t["hp"] * hp_mult
	hp = max_hp
	speed = t["speed"] * speed_mult
	contact_damage = t["damage"] * dmg_mult
	radius = t["radius"]
	score_value = t["score"]
	xp_value = t["xp"]
	is_boss = type == "boss"
	_color = t["color"]
	_glow = t["glow"]
	$CollisionShape2D.shape.radius = radius
	_apply_visuals()
	queue_redraw()


func take_damage(amount: float, _from: Vector2, is_crit: bool) -> void:
	hp -= amount
	_flash = 0.08
	_knock = (global_position - _from).normalized() * 60.0
	var game := get_tree().current_scene
	if game != null and game.has_method("add_damage_text"):
		game.add_damage_text(global_position + Vector2(0, -radius - 8), str(int(amount)), is_crit)
	if hp <= 0.0:
		_die()
	else:
		queue_redraw()


func _die() -> void:
	if is_queued_for_deletion():
		return
	GameState.add_score(score_value)
	GameState.kills += 1
	var game := get_tree().current_scene
	if game != null:
		if is_boss:
			game.explosion(global_position, 130.0, _color, 1.6)
			SFX.play("big_explosion", -2.0)
			game.shake(14.0)
			for i in 6:
				game.spawn_core(global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)), xp_value)
		else:
			game.explosion(global_position, 40.0 + radius, _color, 0.9)
			SFX.play("explosion", -6.0, randf_range(0.85, 1.15))
			game.shake(3.5 + radius * 0.12)
			game.spawn_core(global_position, xp_value)
		if type == "splitter":
			for i in 2:
				game.spawn_enemy("drone", global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0.5)
	dead.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_contact_cd = maxf(_contact_cd - delta, 0.0)
	_shoot_cd -= delta
	_boss_action_cd -= delta
	_phase += delta

	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()

	if is_boss:
		_boss_behavior(delta, player, to_player, dist)
	elif type == "spitter":
		if dist > 340.0:
			position += to_player.normalized() * speed * delta
		elif dist < 230.0:
			position -= to_player.normalized() * speed * 0.8 * delta
		else:
			position += to_player.orthogonal().normalized() * speed * 0.45 * sin(_phase * 1.7) * delta
		if _shoot_cd <= 0.0:
			_shoot_cd = 2.0
			_fire_enemy_burst(3)
	else:
		position += to_player.normalized() * speed * delta

	position += _knock
	_knock = _knock.lerp(Vector2.ZERO, 0.2)

	var clamped := position
	clamped.x = clampf(clamped.x, ARENA_RECT.position.x + 20, ARENA_RECT.end.x - 20)
	clamped.y = clampf(clamped.y, ARENA_RECT.position.y + 20, ARENA_RECT.end.y - 20)
	position = clamped

	# Contact damage
	if dist < radius + PLAYER_RADIUS and _contact_cd <= 0.0:
		_contact_cd = 0.8
		player.take_damage(contact_damage, global_position)
	queue_redraw()


func _boss_behavior(_delta: float, player: Node2D, to_player: Vector2, dist: float) -> void:
	# Slow approach, keep some range
	if dist > 420.0:
		position += to_player.normalized() * speed * _delta
	elif dist < 260.0:
		position -= to_player.normalized() * speed * 0.6 * _delta
	# Radial burst
	if _boss_action_cd <= 0.0:
		_boss_action_cd = 2.6 - minf(GameState.wave * 0.05, 1.0)
		_fire_radial(10 + GameState.wave)
		# aimed volley
		_fire_enemy_burst(3)
		SFX.play("enemy_hit", -8.0)
	# Spawn minions
	_boss_minion_cd -= _delta
	if _boss_minion_cd <= 0.0 and _boss_minions < 4:
		_boss_minion_cd = 4.0
		var game := get_tree().current_scene
		if game != null:
			game.spawn_enemy("drone", global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40)), 0.8)
			_boss_minions += 1


func _fire_radial(count: int) -> void:
	var base := _phase * 1.3
	for i in count:
		var a := base + TAU * i / float(count)
		_spawn_enemy_bullet(global_position, Vector2(cos(a), sin(a)))


func _fire_enemy_burst(count: int) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var base := (player.global_position - global_position).angle()
	var spread := 0.22
	for i in count:
		var a := base + lerpf(-spread, spread, i / float(maxf(count - 1, 1)))
		_spawn_enemy_bullet(global_position + Vector2(cos(a), sin(a)) * (radius + 8.0), Vector2(cos(a), sin(a)))


func _spawn_enemy_bullet(pos: Vector2, dir: Vector2) -> void:
	var b := Bullet.create(pos, dir, 6.0 + GameState.wave * 0.6, 0, false, 0.0, 1.0, false)
	var game := get_tree().current_scene
	if game != null and game.has_method("add_bullet"):
		game.add_bullet(b)


func _apply_visuals() -> void:
	for child in get_children():
		if child is Sprite2D or child is Line2D:
			child.queue_free()
	queue_redraw()


func _draw() -> void:
	if _flash > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 1.08)
	var c := Color.WHITE if _flash > 0.0 else _color
	match type:
		"drone":
			var pts := PackedVector2Array([
				Vector2(radius, 0), Vector2(-radius * 0.6, radius * 0.8),
				Vector2(-radius * 0.2, 0), Vector2(-radius * 0.6, -radius * 0.8),
			])
			draw_colored_polygon(pts, c)
		"splitter":
			var pts := PackedVector2Array([
				Vector2(radius, 0), Vector2(-radius * 0.7, radius * 0.7),
				Vector2(-radius * 0.25, 0), Vector2(-radius * 0.7, -radius * 0.7),
			])
			draw_colored_polygon(pts, c)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, 0), Vector2(-radius * 0.4, radius * 0.3), Vector2(-radius * 0.4, -radius * 0.3),
			]), Color(c, 0.5))
		"spitter":
			var pts := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0
				var r := radius * (1.35 if i % 2 == 0 else 0.8)
				pts.append(Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, c)
			draw_circle(Vector2.ZERO, radius * 0.45, Color(1.0, 1.0, 1.0, 0.85 if _flash > 0.0 else 0.25))
		"brute":
			var pts := PackedVector2Array()
			for i in 6:
				var a := TAU * i / 6.0
				pts.append(Vector2(cos(a), sin(a)) * radius)
			draw_colored_polygon(pts, c)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(c, 0.4), 3.0)
			draw_circle(Vector2.ZERO, radius * 0.35, Color(1.0, 0.7, 0.7, 0.8))
		"boss":
			var pts := PackedVector2Array()
			for i in 8:
				var a := _phase * 0.4 + TAU * i / 8.0
				pts.append(Vector2(cos(a), sin(a)) * radius)
			draw_colored_polygon(pts, c)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1.0, 1.0, 1.0, 0.5), 3.0)
			var inner := PackedVector2Array()
			for i in 8:
				var a := -_phase * 0.6 + TAU * i / 8.0
				inner.append(Vector2(cos(a), sin(a)) * radius * 0.55)
			draw_colored_polygon(inner, Color(0.25, 0.05, 0.35))
			draw_circle(Vector2.ZERO, radius * 0.28, Color(1.0, 0.55, 1.0, 0.9 if _flash > 0.0 else 0.6))
			# hp bar
			var w := radius * 2.0
			var bar_y := -radius - 16.0
			draw_rect(Rect2(-w / 2.0, bar_y, w, 6.0), Color(0.1, 0.1, 0.15, 0.9))
			var frac := clampf(hp / max_hp, 0.0, 1.0)
			draw_rect(Rect2(-w / 2.0, bar_y, w * frac, 6.0), Color(1.0, 0.35, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
