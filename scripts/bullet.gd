extends Area2D
class_name Bullet
## Projectile. Friendly (player) bullets hit enemies; enemy bullets hit the player.

const SCENE := preload("res://scenes/bullet.tscn")
const ARENA_RECT := Rect2(-1200, -800, 2400, 1600)

var velocity := Vector2.ZERO
var damage := 10.0
var pierce_left := 0
var homing := false
var crit_chance := 0.0
var crit_mult := 2.0
var friendly := true
var life := 1.6

var _hit: Array[Area2D] = []
var _trail: CPUParticles2D


static func create(pos: Vector2, dir: Vector2, p_damage: float, p_pierce: int, p_homing: bool,
		p_crit_chance: float, p_crit_mult: float, p_friendly: bool) -> Bullet:
	var b: Bullet = SCENE.instantiate()
	b.global_position = pos
	b.damage = p_damage
	b.pierce_left = p_pierce
	b.homing = p_homing
	b.crit_chance = p_crit_chance
	b.crit_mult = p_crit_mult
	b.friendly = p_friendly
	b.velocity = dir * (920.0 if p_friendly else 280.0)
	return b


func _ready() -> void:
	if not friendly:
		collision_layer = 8
		collision_mask = 1
	area_entered.connect(_on_area_entered)
	_trail = CPUParticles2D.new()
	_trail.amount = 6
	_trail.lifetime = 0.22
	_trail.one_shot = false
	_trail.local_coords = true
	_trail.direction = Vector2(-1, 0)
	_trail.spread = 20.0
	_trail.initial_velocity_min = 10.0
	_trail.initial_velocity_max = 30.0
	_trail.gravity = Vector2.ZERO
	_trail.scale_amount_min = 1.0
	_trail.scale_amount_max = 2.2
	_trail.emitting = true
	_trail.texture = _make_glow_texture()
	if friendly:
		_trail.color = Color(0.35, 0.85, 1.0, 0.9)
		_trail.modulate = Color(1, 1, 1, 0.8)
	else:
		_trail.color = Color(1.0, 0.45, 0.15, 0.9)
	add_child(_trail)


func _physics_process(delta: float) -> void:
	if _trail != null:
		_trail.rotation = velocity.angle()
	if homing and friendly:
		var target := _nearest_enemy(650.0)
		if target != null:
			var desired := (target.global_position - global_position).angle()
			var cur := velocity.angle()
			velocity = velocity.rotated(angle_difference(cur, desired) * clampf(delta * 9.0, 0.0, 0.4))
	position += velocity * delta
	life -= delta
	if life <= 0.0 or not ARENA_RECT.has_point(position):
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if friendly:
		var enemy := area as Enemy
		if enemy != null and not _hit.has(area):
			_hit.append(area)
			var is_crit := randf() < crit_chance
			var dmg := damage * (crit_mult if is_crit else 1.0)
			enemy.take_damage(dmg, global_position, is_crit)
			SFX.play("enemy_hit", -11.0, randf_range(0.85, 1.15))
			if pierce_left > 0:
				pierce_left -= 1
			else:
				queue_free()
	else:
		var player := area as Player
		if player != null:
			player.take_damage(damage, global_position)
			queue_free()


func _nearest_enemy(max_dist: float) -> Area2D:
	var best: Area2D = null
	var best_d := max_dist * max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _make_glow_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 16
	tex.height = 16
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex
