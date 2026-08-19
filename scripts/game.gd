extends Node2D
class_name Game
## Main gameplay controller: waves, enemy spawning, upgrades, effects, pause.

const ARENA_RECT := Rect2(-1200, -800, 2400, 1600)
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CORE_SCENE := preload("res://scenes/xp_core.tscn")
const GAME_OVER_SCENE := "res://scenes/game_over.tscn"

const UPGRADES := {
	"rapid_fire": {"name": "RAPID FIRE", "desc": "Fire rate +18%", "color": Color(0.4, 0.85, 1.0), "max": 8},
	"power": {"name": "POWER CORE", "desc": "Damage +22%", "color": Color(1.0, 0.5, 0.3), "max": 8},
	"multishot": {"name": "MULTI-SHOT", "desc": "+1 bullet per volley", "color": Color(1.0, 0.8, 0.2), "max": 5},
	"pierce": {"name": "PIERCING ROUNDS", "desc": "Bullets pierce 1 extra enemy", "color": Color(0.9, 0.9, 0.5), "max": 4},
	"homing": {"name": "HOMING ROUNDS", "desc": "Bullets chase enemies", "color": Color(1.0, 0.4, 0.8), "max": 1},
	"speed": {"name": "THRUSTERS", "desc": "Move speed +8%", "color": Color(0.4, 1.0, 0.6), "max": 6},
	"vitality": {"name": "NANITE REPAIR", "desc": "+25 max HP and heal", "color": Color(0.6, 1.0, 0.4), "max": 6},
	"crit": {"name": "OVERCLOCK", "desc": "+10% critical chance (2x dmg)", "color": Color(1.0, 0.6, 0.9), "max": 6},
	"magnet": {"name": "GRAVITY WELL", "desc": "Pickup radius +35%", "color": Color(0.5, 0.6, 1.0), "max": 4},
	"shield": {"name": "SHIELD ARRAY", "desc": "+1 shield charge", "color": Color(0.7, 0.85, 1.0), "max": 3},
}

var player: Player
var _enemies: Node2D
var _bullets: Node2D
var _cores: Node2D
var _effects: Node2D
var _camera: Camera2D
var _hud: Hud
var _upgrade_panel: UpgradePanel
var _pause_panel: PausePanel
var _starfield: Starfield
var _glow_tex: GradientTexture2D

var wave := 0
var _wave_active := false
var _spawn_budget := 0
var _alive := 0
var _spawn_timer := 0.0
var _spawn_interval := 1.5
var _between_waves := 0.0
var _shake := 0.0
var _smoke := false
var _upgrade_stacks: Dictionary = {}
var _game_over_pending := false
var _game_over_timer := 0.0


func _ready() -> void:
	_smoke = "--smoke" in OS.get_cmdline_user_args()
	GameState.reset_run()
	_glow_tex = _make_glow_texture()

	_starfield = Starfield.new()
	add_child(_starfield)

	_enemies = Node2D.new()
	_enemies.name = "Enemies"
	add_child(_enemies)
	_bullets = Node2D.new()
	_bullets.name = "Bullets"
	add_child(_bullets)
	_cores = Node2D.new()
	_cores.name = "Cores"
	add_child(_cores)
	_effects = Node2D.new()
	_effects.name = "Effects"
	add_child(_effects)

	_camera = Camera2D.new()
	_camera.limit_left = -1200
	_camera.limit_top = -800
	_camera.limit_right = 1200
	_camera.limit_bottom = 800
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 9.0
	add_child(_camera)
	_camera.make_current()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	_hud = Hud.new()
	hud_layer.add_child(_hud)
	_hud.set_best(GameState.high_score)
	GameState.score_changed.connect(_on_score_changed)

	_upgrade_panel = UpgradePanel.new()
	add_child(_upgrade_panel)
	_upgrade_panel.picked.connect(_apply_upgrade)

	_pause_panel = PausePanel.new()
	add_child(_pause_panel)
	_pause_panel.resumed.connect(func() -> void: pass)
	_pause_panel.restarted.connect(_restart)
	_pause_panel.quit_to_menu.connect(_to_menu)

	player = PLAYER_SCENE.instantiate()
	player.position = Vector2.ZERO
	player.died.connect(_on_player_died)
	player.hp_changed.connect(func(c: int, m: int) -> void: _hud.set_hp(c, m))
	player.shield_changed.connect(func(c: int) -> void: _hud.set_shield(c))
	player.xp_changed.connect(func(x: int, n: int) -> void: _hud.set_xp(x, n))
	player.level_up.connect(_on_level_up)
	player.shake_requested.connect(shake)
	add_child(player)

	SFX.play_music()
	_start_wave(1)
	if _smoke:
		player.damage = 999.0
		player.fire_rate = 24.0
		player.speed = 520.0
		player.homing = true
		player.pierce = 3
		player.magnet_radius = 99999.0
		player.add_xp(250)
		_smoke_parse_check()


func _smoke_parse_check() -> void:
	# Load every .gd in the project to surface parse errors (autoloads are active here).
	var failed := 0
	var checked := 0
	for path in _collect_gd("res://scripts"):
		checked += 1
		if load(path) == null:
			failed += 1
			push_error("PARSE FAILED: " + path)
	for path in _collect_gd("res://tests"):
		checked += 1
		if load(path) == null:
			failed += 1
			push_error("PARSE FAILED: " + path)
	print("SMOKE_PARSE: %d failed of %d scripts" % [failed, checked])


func _collect_gd(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not f.begins_with("."):
			var full := dir_path + "/" + f
			if d.current_is_dir():
				out.append_array(_collect_gd(full))
			elif f.ends_with(".gd"):
				out.append(full)
		f = d.get_next()
	return out


func _process(delta: float) -> void:
	GameState.time_survived += delta

	if _shake > 0.0:
		_shake = maxf(_shake - delta * 26.0, 0.0)
		_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	else:
		_camera.offset = Vector2.ZERO

	if is_instance_valid(player):
		_camera.global_position = player.global_position

	if _game_over_pending:
		_game_over_timer -= delta
		if _game_over_timer <= 0.0:
			GameState.save()
			get_tree().change_scene_to_file(GAME_OVER_SCENE)
		return

	if _wave_active:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and _spawn_budget > 0:
			_spawn_timer = _spawn_interval
			spawn_enemy(_pick_type(), _edge_pos(), 1.0)
	elif _between_waves > 0.0:
		_between_waves -= delta
		if _between_waves <= 0.0:
			_start_wave(wave + 1)


func _unhandled_input(event: InputEvent) -> void:
	if _game_over_pending:
		return
	if event.is_action_pressed("pause") and not _upgrade_panel.visible:
		_pause_panel.open()
	elif event.is_action_pressed("mute"):
		GameState.toggle_mute()
		_pause_panel.refresh_mute()


func _start_wave(n: int) -> void:
	wave = n
	GameState.wave = n
	_wave_active = true
	_between_waves = 0.0
	_hud.set_wave(n)
	if n % 5 == 0:
		_spawn_budget = 4 + n / 2
		_spawn_interval = 1.1
		_hud.show_banner("⚠ BOSS WAVE %d ⚠" % n, Color(0.95, 0.4, 1.0), "a boss is coming — focus it down")
		SFX.play("boss_warn", -3.0)
		shake(9.0)
		get_tree().create_timer(1.2).timeout.connect(_spawn_boss)
	else:
		_spawn_budget = mini(6 + n * 2, 34)
		_spawn_interval = clampf(1.7 - n * 0.07, 0.4, 1.7)
		_hud.show_banner("WAVE %d" % n, Color(0.5, 0.9, 1.0), "survive the swarm")


func _spawn_boss() -> void:
	if _game_over_pending:
		return
	spawn_enemy("boss", Vector2(randf_range(-320.0, 320.0), -760.0), 1.0)


func _pick_type() -> String:
	var pool: Array[String] = ["drone", "drone"]
	if wave >= 2:
		pool.append("spitter")
	if wave >= 3:
		pool.append("brute")
	if wave >= 4:
		pool.append("splitter")
		pool.append("splitter")
	if wave >= 6:
		pool.append("brute")
	if wave >= 8:
		pool.append("spitter")
		pool.append("spitter")
	return pool[randi_range(0, pool.size() - 1)]


func _edge_pos() -> Vector2:
	var edge := randi_range(0, 3)
	var t := randf_range(0.0, 1.0)
	match edge:
		0:
			return Vector2(lerpf(-1200.0, 1200.0, t), -850.0)
		1:
			return Vector2(lerpf(-1200.0, 1200.0, t), 850.0)
		2:
			return Vector2(-1250.0, lerpf(-800.0, 800.0, t))
		_:
			return Vector2(1250.0, lerpf(-800.0, 800.0, t))


func _hp_mult() -> float:
	return 1.0 + (wave - 1) * 0.22 + pow(maxf(wave - 5, 0.0), 1.4) * 0.06


func _speed_mult() -> float:
	return minf(1.0 + (wave - 1) * 0.03, 1.7)


func _dmg_mult() -> float:
	return 1.0 + (wave - 1) * 0.09


func spawn_enemy(type_name: String, pos: Vector2, hp_scale: float) -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.setup(type_name, _hp_mult() * hp_scale, _speed_mult(), _dmg_mult())
	e.global_position = pos
	e.dead.connect(_on_enemy_dead)
	_enemies.add_child.call_deferred(e)
	_alive += 1
	_hud.set_enemies(_alive)


func _on_enemy_dead(_e: Enemy) -> void:
	_alive = maxi(_alive - 1, 0)
	_hud.set_enemies(_alive)
	if _wave_active and _spawn_budget <= 0 and _alive <= 0:
		_wave_cleared()


func _wave_cleared() -> void:
	_wave_active = false
	var bonus := 50 + wave * 25
	GameState.add_score(bonus)
	_hud.show_banner("WAVE %d CLEARED   +%d" % [wave, bonus], Color(0.4, 1.0, 0.75), "next wave incoming")
	SFX.play("wave_clear", -4.0)
	if is_instance_valid(player):
		player.heal(4)
	_between_waves = 2.4


func add_bullet(b: Bullet) -> void:
	_bullets.add_child(b)


func spawn_core(pos: Vector2, value: int) -> void:
	var c: XpCore = CORE_SCENE.instantiate()
	c.global_position = pos
	c.value = value
	_cores.add_child.call_deferred(c)


func core_burst(pos: Vector2) -> void:
	explosion(pos, 16.0, Color(0.4, 1.0, 0.75), 0.5)


func add_damage_text(pos: Vector2, text: String, is_crit: bool) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15 if not is_crit else 22)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4) if is_crit else Color(0.95, 0.97, 1.0))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	l.position = pos - Vector2(text.length() * 4.0, 0)
	l.z_index = 40
	_effects.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 38.0, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func explosion(pos: Vector2, size: float, color: Color, big := 1.0) -> void:
	var p := CPUParticles2D.new()
	p.amount = int(16 * big) + 8
	p.lifetime = 0.55 * big
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 40.0 * big
	p.initial_velocity_max = 300.0 * big
	p.gravity = Vector2(0, 60.0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.6 * big
	p.color = color
	p.texture = _glow_tex
	p.position = pos
	p.emitting = true
	_effects.add_child(p)

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var fl := Sprite2D.new()
	fl.texture = _glow_tex
	fl.position = pos
	fl.modulate = color
	fl.scale = Vector2.ONE * size / 26.0
	fl.material = mat
	_effects.add_child(fl)
	var tw := create_tween()
	tw.tween_property(fl, "scale", Vector2.ONE * size * 1.6 / 26.0, 0.28).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fl, "modulate:a", 0.0, 0.34)
	tw.chain().tween_callback(fl.queue_free)

	var tw2 := create_tween()
	tw2.tween_interval(1.2 * big + 0.2)
	tw2.tween_callback(p.queue_free)


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _on_score_changed(s: int) -> void:
	_hud.set_score(s)
	_hud.set_best(GameState.high_score)
	if _smoke and s > 0:
		print("SMOKE_SCORE: %d (kills %d)" % [s, GameState.kills])


func _on_level_up(level: int) -> void:
	_hud.set_level(level)
	GameState.level = level
	SFX.play("levelup", -4.0)
	if _smoke:
		print("SMOKE_LEVEL_UP: reached level %d" % level)
	if _smoke:
		# Exercise the real upgrade panel: show it, then auto-pick after a moment.
		_show_upgrades()
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if _upgrade_panel.visible:
				_upgrade_panel.pick_by_index(0)
		)
	else:
		_show_upgrades()


func _roll_upgrades() -> Array[String]:
	var pool: Array[String] = []
	for id: String in UPGRADES:
		if _upgrade_stacks.get(id, 0) < UPGRADES[id]["max"]:
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, 3)


func _show_upgrades() -> void:
	var picks := _roll_upgrades()
	if picks.is_empty():
		if is_instance_valid(player):
			player.heal(30)
		_hud.show_banner("ALL UPGRADES MAXED", Color(0.9, 0.9, 0.6), "+30 repair")
		return
	_upgrade_panel.show_upgrades(picks, _upgrade_stacks, UPGRADES)


func _apply_upgrade(id: String) -> void:
	if not UPGRADES.has(id) or not is_instance_valid(player):
		return
	_upgrade_stacks[id] = _upgrade_stacks.get(id, 0) + 1
	match id:
		"rapid_fire":
			player.fire_rate *= 1.18
		"power":
			player.damage *= 1.22
		"multishot":
			player.bullet_count += 1
			player.bullet_spread += 0.05
		"pierce":
			player.pierce += 1
		"homing":
			player.homing = true
		"speed":
			player.speed *= 1.08
		"vitality":
			player.add_max_hp(25)
		"crit":
			player.crit_chance += 0.10
		"magnet":
			player.magnet_radius *= 1.35
		"shield":
			player.add_shield(1)
	SFX.play("upgrade", -4.0)


func _on_player_died() -> void:
	_game_over_pending = true
	_game_over_timer = 1.7
	_hud.show_banner("SHIP DESTROYED", Color(1.0, 0.3, 0.35), "")
	SFX.stop_music()


func _restart() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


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


func _draw() -> void:
	var r := ARENA_RECT
	draw_rect(r, Color(0.1, 0.16, 0.3, 0.06))
	var gcol := Color(0.4, 0.6, 1.0, 0.05)
	var x := -1200.0
	while x <= 1201.0:
		draw_line(Vector2(x, -800), Vector2(x, 800), gcol, 1.0)
		x += 200.0
	var y := -800.0
	while y <= 801.0:
		draw_line(Vector2(-1200, y), Vector2(1200, y), gcol, 1.0)
		y += 200.0
	var border := Color(0.35, 0.7, 1.0, 0.35)
	draw_rect(r, border, false, 2.0)
	draw_rect(r.grow(3.0), Color(0.35, 0.7, 1.0, 0.12), false, 3.0)
	var c := Color(0.55, 0.9, 1.0, 0.95)
	var s := 44.0
	draw_line(Vector2(-1200, -800), Vector2(-1200 + s, -800), c, 5.0)
	draw_line(Vector2(-1200, -800), Vector2(-1200, -800 + s), c, 5.0)
	draw_line(Vector2(1200, -800), Vector2(1200 - s, -800), c, 5.0)
	draw_line(Vector2(1200, -800), Vector2(1200, -800 + s), c, 5.0)
	draw_line(Vector2(-1200, 800), Vector2(-1200 + s, 800), c, 5.0)
	draw_line(Vector2(-1200, 800), Vector2(-1200, 800 - s), c, 5.0)
	draw_line(Vector2(1200, 800), Vector2(1200 - s, 800), c, 5.0)
	draw_line(Vector2(1200, 800), Vector2(1200, 800 - s), c, 5.0)
