extends Control
class_name Hud
## In-game HUD: HP/XP bars, shield pips, score/wave readouts, banners.

var hp_cur := 100
var hp_max := 100
var shield_cur := 0
var xp_cur := 0
var xp_next := 1
var level := 1
var score := 0
var best := 0
var wave := 1
var enemies := 0

var _score_label: Label
var _wave_label: Label
var _enemy_label: Label
var _best_label: Label
var _level_label: Label
var _banner: Label
var _banner_sub: Label
var _hint: Label
var _score_anim := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_score_label = _mk_label("0", 34, Color(0.55, 0.9, 1.0), Vector2(1280 - 16 - 300, 14), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_best_label = _mk_label("BEST 0", 14, Color(0.4, 0.55, 0.7), Vector2(1280 - 16 - 300, 52), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_wave_label = _mk_label("WAVE 1", 20, Color(1.0, 0.75, 0.3), Vector2(1280 - 16 - 300, 78), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_enemy_label = _mk_label("HOSTILES 0", 14, Color(1.0, 0.4, 0.5), Vector2(1280 - 16 - 300, 104), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_level_label = _mk_label("LV 1", 18, Color(0.6, 1.0, 0.6), Vector2(16, 14))

	_banner = _mk_label("", 52, Color(0.5, 0.9, 1.0), Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 1280)
	_banner.position.y = 220
	_banner.visible = false
	_banner_sub = _mk_label("", 18, Color(0.7, 0.8, 0.9), Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 1280)
	_banner_sub.position.y = 286
	_banner_sub.visible = false

	_hint = _mk_label("WASD / arrows: move   mouse: aim (auto-fire)   SPACE: dash   ESC: pause", 14,
			Color(0.6, 0.7, 0.8, 0.85), Vector2(0, 720 - 40), HORIZONTAL_ALIGNMENT_CENTER, 1280)

	# Auto-hide hint after a while.
	var tw := create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 1.2)


func _mk_label(text: String, size: int, color: Color, pos: Vector2,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = align
	l.size = Vector2(width if width > 0 else 160, 40)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func set_hp(cur: int, maximum: int) -> void:
	if hp_cur != cur or hp_max != maximum:
		hp_cur = cur
		hp_max = maximum
		queue_redraw()


func set_shield(cur: int) -> void:
	if shield_cur != cur:
		shield_cur = cur
		queue_redraw()


func set_xp(cur: int, next: int) -> void:
	if xp_cur != cur or xp_next != next:
		xp_cur = cur
		xp_next = next
		queue_redraw()


func set_level(lv: int) -> void:
	level = lv
	_level_label.text = "LV %d" % lv


func set_score(sc: int) -> void:
	score = sc
	_score_label.text = str(sc)
	_score_anim = 1.0
	var s := 34.0 + _score_anim * 8.0
	_score_label.add_theme_font_size_override("font_size", int(s))
	queue_redraw()


func set_best(b: int) -> void:
	best = b
	_best_label.text = "BEST %d" % b


func set_wave(w: int) -> void:
	wave = w
	_wave_label.text = "WAVE %d" % w


func set_enemies(n: int) -> void:
	enemies = n
	_enemy_label.text = "HOSTILES %d" % n


func show_banner(text: String, color: Color, sub := "") -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.visible = true
	_banner.modulate = Color(1, 1, 1, 0)
	_banner.scale = Vector2(0.7, 0.7)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_banner_sub.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner_sub, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.4)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)
	tw.parallel().tween_property(_banner_sub, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		_banner.visible = false
		_banner_sub.visible = false
	)


func _process(delta: float) -> void:
	if _score_anim > 0.0:
		_score_anim = maxf(_score_anim - delta * 3.0, 0.0)
		_score_label.add_theme_font_size_override("font_size", int(34.0 + _score_anim * 8.0))


func _draw() -> void:
	# --- HP bar ---
	var hp_pos := Vector2(16, 44)
	var hp_size := Vector2(300, 20)
	_draw_bar(hp_pos, hp_size, float(hp_cur) / float(maxi(hp_max, 1)), _hp_color())
	# --- Shield pips ---
	var pip := Vector2(16, 72)
	for i in shield_cur:
		draw_rect(Rect2(pip, Vector2(10, 10)), Color(0.6, 0.85, 1.0, 0.95))
		pip.x += 15
	if shield_cur > 0:
		draw_string(ThemeDB.fallback_font, Vector2(pip.x + 4, 82), "shield", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 0.85, 1.0, 0.8))
	# --- XP bar ---
	var xp_pos := Vector2(16, 96)
	var xp_size := Vector2(300, 8)
	_draw_bar(xp_pos, xp_size, float(xp_cur) / float(maxi(xp_next, 1)), Color(0.55, 0.45, 1.0))


func _hp_color() -> Color:
	var f := float(hp_cur) / float(maxi(hp_max, 1))
	if f > 0.5:
		return Color(0.35, 1.0, 0.45)
	elif f > 0.25:
		return Color(1.0, 0.8, 0.25)
	return Color(1.0, 0.3, 0.3)


func _draw_bar(pos: Vector2, size: Vector2, frac: float, fill: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.12, 0.85)
	sb.border_color = Color(0.35, 0.55, 0.8, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	draw_style_box(sb, Rect2(pos, size))
	var inner := Rect2(pos + Vector2(3, 3), Vector2((size.x - 6) * clampf(frac, 0.0, 1.0), size.y - 6))
	if inner.size.x > 1.0:
		draw_rect(inner, fill)
