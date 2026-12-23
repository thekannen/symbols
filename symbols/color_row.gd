extends Reference
# The three custom colours in the panel of the tree and mountain brushes. They are
# the same three as in the symbol brush's panel, which hides them for these.

var _panel = 0  # instance id of the symbol panel the row is in
var _type = null
var _row = null
var _pickers = []
var _theme_colors = null


# Call once a frame. `theme_colors` are what the reset button goes back to.
func update(panel, theme_colors):
	if panel == null or panel.multi_only == null:
		return
	_theme_colors = theme_colors
	if _panel != panel.get_instance_id():
		_panel = panel.get_instance_id()
		_type = null
		_build(panel)
	if _type != panel.current_type:
		_type = panel.current_type
		_row.visible = _any_custom(panel)
	if not _row.is_visible_in_tree():
		return
	var now = _colors_of(panel)
	for i in range(3):
		if _pickers[i].color != now[i]:
			_pickers[i].color = now[i]


# Most trees and mountains take no colours: then the row would do nothing.
func _any_custom(panel):
	if _type == "symbols" or not panel.type_buttons_lookup.has(_type):
		return false
	for button in panel.type_buttons_lookup[_type]:
		if button.custom_color_mode > 0:
			return true
	return false


func _colors_of(panel):
	return [panel.color_picker_r.color, panel.color_picker_g.color, panel.color_picker_b.color]


func _build(panel):
	_row = VBoxContainer.new()
	_row.name = "Symbols_Mod_Colors"
	var label = Label.new()
	label.text = "Custom Colors"
	_row.add_child(label)
	var line = HBoxContainer.new()
	_row.add_child(line)
	_pickers = []
	for i in range(3):
		var picker = ColorPickerButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.rect_min_size = Vector2(0, 40)
		picker.edit_alpha = panel.color_picker_r.edit_alpha
		picker.connect("color_changed", self, "_changed", [panel])
		line.add_child(picker)
		_pickers.append(picker)
	var reset = Button.new()
	reset.hint_tooltip = "Reset colors"
	reset.rect_min_size = Vector2(40, 40)
	var theirs = panel.single_only.find_node("Reset_Colors_Button", true, false)
	if theirs != null and theirs.icon != null:
		reset.icon = theirs.icon
		reset.flat = theirs.flat
	else:
		reset.text = "Reset"
	reset.connect("pressed", self, "_reset", [panel])
	line.add_child(reset)
	panel.multi_only.add_child(_row)


func _changed(color, panel):
	var colors = []
	for picker in _pickers:
		colors.append(picker.color)
	panel.reset_custom_colors(colors)


func _reset(panel):
	if _theme_colors != null:
		panel.reset_custom_colors(_theme_colors)
