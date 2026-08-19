extends Control
## Game over screen: stats, high score, restart / menu buttons.

const GAME_SCENE := "res://scenes/game.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"

var _time := 0.0
var _leaving := false


func _ready() -> void:
	var starfield := Starfield.new()
	starfield.bounds_rect = Rect2(0, 0, 1280, 720)
	add_child(starfield)

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.7)

	var title := _mk_label("MISSION FAILED", 72, Color(1.0, 0.35, 0.4), Vector2(0, 110), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	title.add_theme_color_override("font_outline_color", Color(0.3, 0.02, 0.05, 1.0))
	title.add_theme_constant_override("outline_size", 12)

	var new_best := GameState.is_new_high_score()
	if new_best:
		var badge := _mk_label("★ NEW HIGH SCORE ★", 26, Color(1.0, 0.85, 0.35), Vector2(0, 190), HORIZONTAL_ALIGNMENT_CENTER, 1280)
		badge.add_theme_color_override("font_outline_color", Color(0.35, 0.2, 0.0, 1.0))
		badge.add_theme_constant_override("outline_size", 8)

	var box := VBoxContainer.new()
	box.position = Vector2(640 - 190, 260)
	box.custom_minimum_size = Vector2(380, 0)
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	box.add_child(_stat_row("SCORE", str(GameState.score)))
	box.add_child(_stat_row("BEST", str(GameState.high_score)))
	box.add_child(_stat_row("WAVE REACHED", str(GameState.wave)))
	box.add_child(_stat_row("KILLS", str(GameState.kills)))
	box.add_child(_stat_row("SURVIVED", _fmt_time(GameState.time_survived)))

	var btn_box := VBoxContainer.new()
	btn_box.position = Vector2(640 - 150, 520)
	btn_box.custom_minimum_size = Vector2(300, 0)
	btn_box.add_theme_constant_override("separation", 12)
	add_child(btn_box)
	btn_box.add_child(_make_button("RETRY", Color(0.35, 0.9, 0.55), _on_retry))
	btn_box.add_child(_make_button("MAIN MENU", Color(0.55, 0.7, 0.9), _on_menu))

	var hint := _mk_label("R — retry   ·   ESC — main menu", 14, Color(0.55, 0.65, 0.8), Vector2(0, 650), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Faint drifting wreck particles for flavor.
	for i in 14:
		var a := TAU * i / 14.0
		var r := 120.0 + sin(_time * 0.5 + i) * 30.0
		var pos := Vector2(640 + cos(a + _time * 0.1) * r, 360 + sin(a + _time * 0.1) * r * 0.4)
		draw_circle(pos, 2.0 + (i % 3), Color(1.0, 0.4, 0.4, 0.25 + 0.2 * sin(_time * 2.0 + i)))


func _stat_row(label: String, value: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.14, 0.85)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	panel.add_child(hb)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	var v := Label.new()
	v.text = value
	v.add_theme_font_size_override("font_size", 18)
	v.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(v)
	return panel


func _make_button(text: String, color: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 50)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.95)
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover := sb.duplicate()
	sb_hover.bg_color = Color(color, 0.22)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.add_theme_stylebox_override("focus", sb_hover)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _mk_label(text: String, size: int, color: Color, pos: Vector2, align: HorizontalAlignment, width: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = align
	if width > 0:
		l.size = Vector2(width, 60)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _fmt_time(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%d:%02d" % [m, s]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_on_retry()
	elif event.is_action_pressed("ui_cancel"):
		_on_menu()
	elif event.is_action_pressed("mute"):
		GameState.toggle_mute()


func _on_retry() -> void:
	if _leaving:
		return
	_leaving = true
	SFX.play("ui_click", -4.0)
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_menu() -> void:
	if _leaving:
		return
	_leaving = true
	SFX.play("ui_click", -4.0)
	get_tree().change_scene_to_file(MENU_SCENE)
