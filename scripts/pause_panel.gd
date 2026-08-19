extends CanvasLayer
class_name PausePanel
## Pause menu. Pauses the game while visible.

signal resumed
signal restarted
signal quit_to_menu
signal toggled_mute

var _dim: ColorRect
var _mute_button: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("outline_size", 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	box.add_child(_make_button("RESUME", Color(0.35, 0.9, 0.55), _on_resume_pressed))
	box.add_child(_make_button("RESTART", Color(1.0, 0.75, 0.3), _on_restart_pressed))
	box.add_child(_make_button("MAIN MENU", Color(0.9, 0.4, 0.5), _on_quit_pressed))
	_mute_button = _make_button("", Color(0.6, 0.7, 0.9), _on_mute_pressed)
	box.add_child(_mute_button)
	_update_mute_label()

	var hints := Label.new()
	hints.text = "ESC resume   ·   R restart   ·   M mute"
	hints.add_theme_font_size_override("font_size", 13)
	hints.add_theme_color_override("font_color", Color(0.55, 0.65, 0.8))
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hints)


func _make_button(text: String, color: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.95)
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	b.add_theme_stylebox_override("normal", sb)
	var sb_hover := sb.duplicate()
	sb_hover.bg_color = Color(color, 0.25)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_hover)
	b.add_theme_stylebox_override("focus", sb_hover)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _update_mute_label() -> void:
	if _mute_button != null:
		_mute_button.text = "SOUND: %s  [M]" % ("OFF" if GameState.muted else "ON")


func refresh_mute() -> void:
	_update_mute_label()


func open() -> void:
	_update_mute_label()
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	SFX.play("ui_click", -6.0)
	close()
	resumed.emit()


func _on_restart_pressed() -> void:
	SFX.play("ui_click", -6.0)
	get_tree().paused = false
	restarted.emit()


func _on_quit_pressed() -> void:
	SFX.play("ui_click", -6.0)
	get_tree().paused = false
	quit_to_menu.emit()


func _on_mute_pressed() -> void:
	GameState.toggle_mute()
	_update_mute_label()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				close()
				resumed.emit()
			KEY_R:
				get_tree().paused = false
				restarted.emit()
			KEY_M:
				GameState.toggle_mute()
				_update_mute_label()
			KEY_Q:
				get_tree().paused = false
				quit_to_menu.emit()
