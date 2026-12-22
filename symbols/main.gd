extends Node
# Symbols: keeps trees, mountains and symbols on land while you paint them.

const LandLock = preload("land_lock.gd")

var _lock = LandLock.new()
var _trees = null
var _symbols = null
var _inland = null


func _cartouche_init(info):
	var panel = Cartouche.CreateModTool(self, "settings", "Symbols", null)
	if panel == null:
		return
	panel.CreateLabel("Keep on land")
	_trees = panel.CreateCheckButton("Trees and mountains", "land_trees", true)
	_symbols = panel.CreateCheckButton("Symbols", "land_symbols", false)
	_inland = panel.CreateCheckButton("Keep off rivers and lakes too", "land_inland", true)


func _ready():
	if not has_node("/root/global"):
		print("symbols: Wonderdraft's globals are missing; not starting")
		set_process(false)
		set_process_input(false)


# A mod sees input before Wonderdraft does: this is the last look at a stroke
# before the brush makes its undo step.
func _input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_check()


# Deferred, so it runs after the brush's own work in this frame and before
# the frame is drawn: a symbol that is taken back is never seen.
func _process(delta):
	call_deferred("_check")


func _check():
	var canvas = get_node("/root/global").get("canvas")  # gd30-ok: Object.get
	if canvas == null:
		return
	_lock.set_switches(_on(_trees), _on(_symbols), _on(_inland))
	_lock.check(canvas)


func _on(control):
	return control != null and control.pressed
