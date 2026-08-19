extends CanvasLayer
class_name UpgradePanel
## Level-up upgrade selection panel. Pauses the game while visible.

signal picked(upgrade_id: String)

const KEY_1 := 49
const KEY_2 := 50
const KEY_3 := 51

var _picks: Array[String] = []
var _cards: Array[PanelContainer] = []
var _upgrade_data: Dictionary = {}
var _stacks: Dictionary = {}
var _dim: ColorRect
var _hbox: HBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)

	var title := Label.new()
	title.text = "LEVEL UP — CHOOSE AN UPGRADE"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("outline_size", 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var hint := Label.new()
	hint.text = "click a card, or press 1 / 2 / 3"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	_hbox = HBoxContainer.new()
	_hbox.add_theme_constant_override("separation", 24)
	_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_hbox)


func show_upgrades(picks: Array[String], stacks: Dictionary, upgrade_data: Dictionary) -> void:
	_picks = picks
	_upgrade_data = upgrade_data
	_stacks = stacks
	for c in _cards:
		c.queue_free()
	_cards.clear()
	for i in picks.size():
		_cards.append(_build_card(i, picks[i]))
	visible = true
	get_tree().paused = true


func pick_by_index(i: int) -> void:
	if i < 0 or i >= _picks.size():
		return
	var id: String = _picks[i]
	visible = false
	get_tree().paused = false
	picked.emit(id)


func _build_card(index: int, id: String) -> PanelContainer:
	var data: Dictionary = _upgrade_data[id]
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.13, 0.96)
	sb.border_color = data["color"]
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(250, 180)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var num := Label.new()
	num.text = "[%d]" % (index + 1)
	num.add_theme_font_size_override("font_size", 13)
	num.add_theme_color_override("font_color", Color(0.5, 0.6, 0.75))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(num)

	var name := Label.new()
	name.text = data["name"]
	name.add_theme_font_size_override("font_size", 22)
	name.add_theme_color_override("font_color", data["color"])
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	name.add_theme_constant_override("outline_size", 4)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name)

	var desc := Label.new()
	desc.text = data["desc"]
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95))
	desc.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	desc.add_theme_constant_override("outline_size", 3)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(desc)

	var lvl := Label.new()
	var cur: int = _stacks.get(id, 0)
	lvl.text = "LV %d / %d" % [cur + 1, data["max"]]
	lvl.add_theme_font_size_override("font_size", 13)
	lvl.add_theme_color_override("font_color", Color(0.55, 0.65, 0.8))
	lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lvl)

	card.gui_input.connect(_on_card_gui_input.bind(index))
	card.mouse_entered.connect(_on_hover.bind(index, true))
	card.mouse_exited.connect(_on_hover.bind(index, false))
	_hbox.add_child(card)
	return card


func _on_card_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		SFX.play("ui_click", -6.0)
		pick_by_index(index)


func _on_hover(index: int, on: bool) -> void:
	if index < _cards.size():
		_cards[index].modulate = Color(1.25, 1.25, 1.25) if on else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				SFX.play("ui_click", -6.0)
				pick_by_index(0)
			KEY_2:
				SFX.play("ui_click", -6.0)
				pick_by_index(1)
			KEY_3:
				SFX.play("ui_click", -6.0)
				pick_by_index(2)
