extends Control
## Main menu: title screen, buttons, high score, controls panel.

const GAME_SCENE := "res://scenes/game.tscn"

var _starfield: Starfield
var _howto_panel: Control
var _start_button: Button
var _mute_button: Button
var _quit_button: Button
var _title_label: Label
var _best_label: Label
var _time := 0.0
var _intro_t := 0.0
var _starting := false


func _ready() -> void:
	_starfield = Starfield.new()
	_starfield.bounds_rect = Rect2(0, 0, 1280, 720)
	add_child(_starfield)

	var neb1 := _make_nebula(Color(0.3, 0.15, 0.55, 0.5))
	neb1.position = Vector2(180, 140)
	neb1.scale = Vector2(7, 7)
	add_child(neb1)
	var neb2 := _make_nebula(Color(0.1, 0.35, 0.6, 0.45))
	neb2.position = Vector2(1100, 560)
	neb2.scale = Vector2(8, 8)
	add_child(neb2)

	_title_label = _mk_label("NEON SWARM", 96, Color(0.5, 0.92, 1.0), Vector2(0, 96), HORIZONTAL_ALIGNMENT_CENTER, 1280)
	_title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.2, 0.35, 1.0))
	_title_label.add_theme_constant_override("outline_size", 14)
	var subtitle := _mk_label("SURVIVE THE SWARM", 22, Color(0.75, 0.85, 0.95), Vector2(0, 214), HORIZONTAL_ALIGNMENT_CENTER, 1280)

	_best_label = _mk_label("", 16, Color(0.5, 0.65, 0.8), Vector2(24, 720 - 40), HORIZONTAL_ALIGNMENT_LEFT, 600)
	_update_best()

	var hint := _mk_label("made by AI · Godot 4", 12, Color(0.4, 0.5, 0.65), Vector2(1280 - 24 - 300, 720 - 32), HORIZONTAL_ALIGNMENT_RIGHT, 300)

	var box := VBoxContainer.new()
	box.position = Vector2(640 - 150, 330)
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	_start_button = _make_button("START MISSION", Color(0.35, 0.9, 0.55), _on_start)
	box.add_child(_start_button)
	box.add_child(_make_button("HOW TO PLAY", Color(0.4, 0.6, 0.95), _on_howto))
	_mute_button = _make_button("", Color(0.55, 0.7, 0.9), _on_mute)
	box.add_child(_mute_button)
	_update_mute_label()
	_quit_button = _make_button("QUIT", Color(0.9, 0.4, 0.5), _on_quit)
	if not OS.has_feature("web"):
		box.add_child(_quit_button)

	_build_howto_panel()

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(_title_label, "scale", Vector2.ONE, 0.7).from(Vector2(0.8, 0.8)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	SFX.play_music()

	# Headless smoke test: jump straight into the game.
	if "--smoke" in OS.get_cmdline_user_args():
		_on_start.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_intro_t += delta
	var pulse := 1.0 + sin(_time * 3.0) * 0.02
	_title_label.scale = Vector2(pulse, pulse)
	queue_redraw()


func _draw() -> void:
	# Decorative ship below the title.
	var bob := sin(_time * 2.0) * 8.0
	var pos := Vector2(640, 292 + bob)
	var rot := sin(_time * 0.9) * 0.22
	draw_set_transform(pos, rot, Vector2.ONE * 1.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(26, 0), Vector2(-8, 9), Vector2(-14, 14), Vector2(-16, 0), Vector2(-14, -14), Vector2(-8, -9),
	]), Color(0.35, 0.85, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(26, 0), Vector2(10, 6), Vector2(10, -6)]), Color(0.85, 0.97, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(-2, 4), Vector2(-6, 0), Vector2(-2, -4)]), Color(0.05, 0.2, 0.3, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _unhandled_input(event: InputEvent) -> void:
	if _howto_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_H]:
			_howto_panel.visible = false
			SFX.play("ui_click", -6.0)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		_on_start()
	elif event.is_action_pressed("mute"):
		GameState.toggle_mute()
		_update_mute_label()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		_howto_panel.visible = true
		SFX.play("ui_click", -6.0)


func _build_howto_panel() -> void:
	_howto_panel = Control.new()
	_howto_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_howto_panel.visible = false
	add_child(_howto_panel)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_howto_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_howto_panel.add_child(center)

	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.13, 0.97)
	sb.border_color = Color(0.4, 0.6, 0.95, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 30
	sb.content_margin_bottom = 30
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	_mk_label("HOW TO PLAY", 30, Color(0.5, 0.9, 1.0), Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 0, vb)
	var lines := [
		"WASD / ARROWS  — move your ship",
		"MOUSE  — aim (you auto-fire)",
		"SPACE  — dash (brief invulnerability)",
		"ESC  — pause",
		"M  — mute",
		"",
		"Destroy enemies to collect XP cores.",
		"Level up to pick 1 of 3 upgrades.",
		"A boss appears every 5th wave.",
		"Don't let the swarm reach you.",
	]
	for line in lines:
		_mk_label(line, 17, Color(0.85, 0.9, 0.95), Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 0, vb)

	_mk_label("[ ESC or H to close ]", 14, Color(0.55, 0.65, 0.8), Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 0, vb)


func _make_nebula(color: Color) -> Sprite2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([color, Color(color, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = true
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spr.material = mat
	return spr


func _mk_label(text: String, size: int, color: Color, pos: Vector2,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: int = 0,
		parent: Node = null) -> Label:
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
	if parent != null:
		parent.add_child(l)
	else:
		add_child(l)
	return l


func _make_button(text: String, color: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 54)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.95)
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover := sb.duplicate()
	sb_hover.bg_color = Color(color, 0.22)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.add_theme_stylebox_override("focus", sb_hover)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _update_mute_label() -> void:
	if _mute_button != null:
		_mute_button.text = "SOUND: %s  [M]" % ("OFF" if GameState.muted else "ON")


func _update_best() -> void:
	_best_label.text = "HIGH SCORE: %d" % GameState.high_score


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	SFX.play("ui_click", -4.0)
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_howto() -> void:
	SFX.play("ui_click", -6.0)
	_howto_panel.visible = true


func _on_mute() -> void:
	GameState.toggle_mute()
	_update_mute_label()


func _on_quit() -> void:
	SFX.play("ui_click", -6.0)
	get_tree().quit()
