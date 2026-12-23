extends Node
# Symbols: puts trees, mountains and symbols in the right place while you paint
# them: on land, off paths, in the middle of the grid's cells. And some help with
# their colours.

const LandLock = preload("land_lock.gd")
const WaterColor = preload("water_color.gd")
const ColorRow = preload("color_row.gd")
const InvertList = preload("invert_list.gd")

var _lock = LandLock.new()
var _water = null
var _color_row = ColorRow.new()
var _invert_list = InvertList.new()
var _trees = null
var _symbols = null
var _inland = null
var _path_trees = null
var _path_symbols = null
var _margin = null
var _margin_label = null
var _snap = null
var _preview = null
var _sea = null
var _invert = null


func _cartouche_init(info):
	var panel = Cartouche.CreateModTool(self, "settings", "Symbols", null)
	if panel == null:
		return
	_header(panel, "Keep on land")
	_trees = panel.CreateCheckButton("Trees and mountains", "land_trees", true)
	_symbols = panel.CreateCheckButton("Other symbols", "land_symbols", false)
	_inland = panel.CreateCheckButton("Keep off rivers and lakes too", "land_inland", true)
	_gap(panel)
	_header(panel, "Keep off paths")
	_path_trees = panel.CreateCheckButton("Trees and mountains", "path_trees", false)
	_path_symbols = panel.CreateCheckButton("Other symbols", "path_symbols", false)
	_margin_label = panel.CreateLabel("")
	_margin = panel.CreateSlider("path_margin", 0, 0, 200, 5, false)
	_gap(panel)
	_header(panel, "Grid")
	_snap = panel.CreateCheckButton("Snap to the middle of a square or hex", "grid_snap", false)
	_preview = panel.CreateCheckButton("    Snap the preview too", "grid_preview", true)
	# Wonderdraft's own colour for this can hardly be read on its dark panels.
	_preview.add_color_override("font_color_disabled", Color(1, 1, 1, 0.4))
	_gap(panel)
	_header(panel, "Colors")
	_sea = panel.CreateCheckButton("Tint symbols on the sea with its color", "sea_color", false)
	_invert = panel.CreateCheckButton("Invert the pictures in the symbol list", "invert_list", false)


func _gap(panel):
	panel.CreateSeparator().add_constant_override("separation", 20)


func _header(panel, text):
	panel.CreateLabel(text).add_color_override("font_color", Color(0.93, 0.76, 0.45))


func _ready():
	if not has_node("/root/global"):
		print("symbols: Wonderdraft's globals are missing; not starting")
		set_process(false)
		set_process_input(false)
		return
	_water = WaterColor.new()
	add_child(_water)


# A mod sees input before Wonderdraft does: this is the last look at a stroke
# before the brush makes its undo step.
func _input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_check()


# Deferred, so it runs after the brush's own work in this frame and before
# the frame is drawn: a symbol that is taken back is never seen.
func _process(delta):
	call_deferred("_check")
	_update_panel()


func _check():
	# Only of use while snapping is on. It keeps its own setting.
	if _preview != null and _preview.disabled == _on(_snap):
		_preview.disabled = not _on(_snap)
	_show_margin()
	var canvas = get_node("/root/global").get("canvas")  # gd30-ok: Object.get
	if canvas == null:
		return
	_lock.set_switches(_on(_trees), _on(_symbols), _on(_inland))
	_lock.set_path_switches(_on(_path_trees), _on(_path_symbols), _margin.value if _margin != null else 0.0)
	_lock.snap = _on(_snap)
	_lock.sea_color = _water if _on(_sea) else null
	_lock.check(canvas)
	_lock.preview(canvas, _on(_preview))


# The slider shows no number of its own. Of use only with a switch above it on.
func _show_margin():
	if _margin == null or _margin_label == null:
		return
	var text = "Space beside paths: %d px" % _margin.value
	if _margin_label.text != text:
		_margin_label.text = text
	var used = _on(_path_trees) or _on(_path_symbols)
	if _margin.editable != used:
		_margin.editable = used
		_margin.modulate.a = 1.0 if used else 0.4
		_margin_label.modulate.a = 1.0 if used else 0.4


# Wonderdraft's own panel of the symbol, tree and mountain brushes.
func _update_panel():
	var g = get_node("/root/global")
	var canvas = g.get("canvas")  # gd30-ok: Object.get
	if canvas == null:
		return
	if _on(_sea) and canvas.get("current_tool") == canvas.get("paint_sprite"):  # gd30-ok: Object.get
		_water.look(canvas)
	else:
		_water.forget()
	var editor = g.get("editor")  # gd30-ok: Object.get
	var side = null if editor == null else editor.get("context_panel")  # gd30-ok: Object.get
	var panel = null if side == null else side.get("sprite_panel")  # gd30-ok: Object.get
	if panel == null:
		return
	var theme = g.get("map_theme")  # gd30-ok: Object.get
	_color_row.update(panel, theme.symbol_custom_colors if theme != null and theme.has("symbol_custom_colors") else null)
	_invert_list.update(panel, _on(_invert))


func _on(control):
	return control != null and control.pressed
