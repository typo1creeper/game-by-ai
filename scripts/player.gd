extends Area2D
class_name Player
## Player ship: movement, dash, auto-fire, health, upgrades.

signal died
signal hp_changed(current: int, maximum: int)
signal shield_changed(current: int)
signal xp_changed(xp: int, xp_next: int)
signal level_up(level: int)
signal shake_requested(strength: float)
signal shot_fired(count: int)

const ARENA_RECT := Rect2(-1200, -800, 2400, 1600)
const BASE_SPEED := 340.0
const DASH_SPEED := 1050.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 1.1

var max_hp := 100
var hp := 100
var speed := BASE_SPEED
var damage := 10.0
var fire_rate := 4.0
var bullet_count := 1
var bullet_spread := 0.12
var pierce := 0
var homing := false
var crit_chance := 0.0
var crit_mult := 2.0
var magnet_radius := 130.0
var shield_max := 0
var shield := 0

var level := 1
var xp := 0

var _velocity := Vector2.ZERO
var _dash_vel := Vector2.ZERO
var _dash_time := 0.0
var _dash_cd := 0.0
var _invuln := 0.0
var _fire_cd := 0.0
var _flash := 0.0
var _dead := false

var _glow: Sprite2D
var _engine: CPUParticles2D


func _ready() -> void:
	add_to_group("player")
	_collision_layer = 1
	_collision_mask = 8
	_build_visuals()
	hp_changed.emit(hp, max_hp)
	shield_changed.emit(shield)


func _build_visuals() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_glow = Sprite2D.new()
	_glow.texture = _make_glow_texture()
	_glow.scale = Vector2(3.4, 3.4)
	_glow.modulate = Color(0.3, 0.75, 1.0, 0.55)
	_glow.material = mat
	_glow.z_index = -1
	add_child(_glow)

	_engine = CPUParticles2D.new()
	_engine.amount = 24
	_engine.lifetime = 0.3
	_engine.local_coords = true
	_engine.direction = Vector2(-1, 0)
	_engine.spread = 26.0
	_engine.initial_velocity_min = 90.0
	_engine.initial_velocity_max = 160.0
	_engine.gravity = Vector2.ZERO
	_engine.scale_amount_min = 1.2
	_engine.scale_amount_max = 2.6
	_engine.color = Color(0.5, 0.9, 1.0, 0.9)
	_engine.texture = _make_glow_texture()
	_engine.position = Vector2(-14, 0)
	add_child(_engine)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_velocity = dir * speed
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_fire_cd -= delta

	if _dash_time > 0.0:
		_dash_time -= delta
		position += _dash_vel * delta
	else:
		position += _velocity * delta

	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0 and _dash_time <= 0.0:
		_start_dash(dir)

	position.x = clampf(position.x, ARENA_RECT.position.x + 24, ARENA_RECT.end.x - 24)
	position.y = clampf(position.y, ARENA_RECT.position.y + 24, ARENA_RECT.end.y - 24)

	# Aim at mouse, fire automatically
	var mouse := get_global_mouse_position()
	rotation = lerp_angle(rotation, (mouse - position).angle(), 0.4)
	if _fire_cd <= 0.0:
		_fire_cd = 1.0 / fire_rate
		_shoot()

	_engine.emitting = dir.length() > 0.15
	if _dash_time > 0.0:
		_engine.emitting = true
		_engine.color = Color(0.8, 0.95, 1.0, 1.0)
	else:
		_engine.color = Color(0.5, 0.9, 1.0, 0.9)
	queue_redraw()


func _start_dash(dir: Vector2) -> void:
	var d := dir
	if d.length_squared() < 0.01:
		d = Vector2(cos(rotation), sin(rotation))
	_dash_vel = d.normalized() * DASH_SPEED
	_dash_time = DASH_TIME
	_dash_cd = DASH_COOLDOWN
	_invuln = maxf(_invuln, DASH_TIME + 0.18)
	SFX.play("dash", -7.0)
	shake_requested.emit(3.0)


func _shoot() -> void:
	var aim := Vector2(cos(rotation), sin(rotation))
	for i in bullet_count:
		var off := 0.0
		if bullet_count > 1:
			off = lerpf(-bullet_spread, bullet_spread, i / float(bullet_count - 1))
		var b := Bullet.create(global_position + aim * 26.0, aim.rotated(off), damage, pierce, homing, crit_chance, crit_mult, true)
		var game := get_tree().current_scene
		if game != null and game.has_method("add_bullet"):
			game.add_bullet(b)
	SFX.play("shoot", -13.0, 1.0 + bullet_count * 0.02)
	shot_fired.emit(bullet_count)


func take_damage(amount: float, from_pos := Vector2.ZERO) -> void:
	if _dead or _invuln > 0.0:
		return
	if shield > 0:
		shield -= 1
		shield_changed.emit(shield)
		_invuln = 0.5
		_flash = 0.12
		SFX.play("player_hit", -6.0)
		shake_requested.emit(5.0)
		return
	hp = int(maxf(hp - amount, 0))
	_flash = 0.16
	_invuln = 0.45
	hp_changed.emit(hp, max_hp)
	SFX.play("player_hit", -3.0)
	shake_requested.emit(9.0)
	if from_pos != Vector2.ZERO:
		position += (global_position - from_pos).normalized() * 26.0
	if hp <= 0:
		_die()


func _die() -> void:
	if _dead:
		return
	_dead = true
	set_deferred("monitoring", false)
	var game := get_tree().current_scene
	if game != null:
		game.explosion(global_position, 90.0, Color(0.4, 0.85, 1.0), 1.4)
		game.shake(18.0)
	SFX.play("big_explosion", -2.0)
	died.emit()
	queue_free()


func add_xp(amount: int) -> void:
	if _dead:
		return
	xp += amount
	var next := xp_to_next()
	if xp >= next:
		xp -= next
		level += 1
		level_up.emit(level)
	xp_changed.emit(xp, xp_to_next())


func xp_to_next() -> int:
	return 10 + level * 6


func heal(amount: int) -> void:
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func add_max_hp(amount: int) -> void:
	max_hp += amount
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func add_shield(amount: int) -> void:
	shield_max += amount
	shield += amount
	shield_changed.emit(shield)


func _draw() -> void:
	# Facing +X; drawn in local space.
	var body_col := Color(0.35, 0.85, 1.0) if _flash <= 0.0 else Color(1.0, 1.0, 1.0)
	var hull := PackedVector2Array([
		Vector2(26, 0), Vector2(-8, 9), Vector2(-14, 14), Vector2(-16, 0), Vector2(-14, -14), Vector2(-8, -9),
	])
	draw_colored_polygon(hull, body_col)
	var nose := PackedVector2Array([Vector2(26, 0), Vector2(10, 6), Vector2(10, -6)])
	draw_colored_polygon(nose, Color(0.85, 0.97, 1.0))
	var cockpit := PackedVector2Array([Vector2(8, 0), Vector2(-2, 4), Vector2(-6, 0), Vector2(-2, -4)])
	draw_colored_polygon(cockpit, Color(0.05, 0.2, 0.3, 0.9))
	# wing glow lines
	var wing_l := PackedVector2Array([Vector2(4, 6), Vector2(-14, 14)])
	var wing_r := PackedVector2Array([Vector2(4, -6), Vector2(-14, -14)])
	draw_polyline(wing_l, Color(body_col, 0.8), 2.0)
	draw_polyline(wing_r, Color(body_col, 0.8), 2.0)
	if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0:
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 24, Color(1, 1, 1, 0.6), 1.5)


func _make_glow_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex
