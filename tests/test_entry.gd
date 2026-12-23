extends Reference
# Tests for symbols/main.gd: its switches, and when it looks.

const Main = preload("res://symbols/main.gd")


class FakeLock:
	extends Reference
	var looks = 0
	var switches = null
	var snap = null
	var sea_color = null
	var paths = null
	var shown = null

	func set_switches(trees_and_mountains, symbols, inland):
		switches = [trees_and_mountains, symbols, inland]

	func set_path_switches(trees_and_mountains, symbols, margin):
		paths = [trees_and_mountains, symbols, margin]

	func check(canvas):
		looks += 1

	func preview(canvas, on):
		shown = on


class FakeGlobal:
	extends Node
	var canvas = Reference.new()


func _button(index, pressed):
	var e = InputEventMouseButton.new()
	e.button_index = index
	e.pressed = pressed
	return e


func test_switches_and_looks(t):
	var root = Engine.get_main_loop().get_root()
	var cartouche = root.get_node("Cartouche")
	var panel = cartouche.Panel.new()
	cartouche.panel = panel
	var global = FakeGlobal.new()
	global.name = "global"
	root.add_child(global)
	var main = Main.new()
	main._cartouche_init({})
	t.eq(panel.made, [["land_trees", true], ["land_symbols", false], ["land_inland", true],
			["path_trees", false], ["path_symbols", false], ["path_margin", 0, 0, 200, 5],
			["grid_snap", false], ["grid_preview", true],
			["sea_color", false], ["invert_list", false]],
			"the switches, their keys and defaults")
	var lock = FakeLock.new()
	var looked = 0
	main._lock = lock
	root.add_child(main)
	t.ok(main.is_processing() and main.is_processing_input(), "started")
	main._input(_button(BUTTON_LEFT, true))
	main._input(_button(BUTTON_RIGHT, false))
	main._input(InputEventMouseMotion.new())
	t.eq(lock.looks, 0, "no look at other input")
	main._input(_button(BUTTON_LEFT, false))
	t.eq(lock.looks, 1, "one at the release, at once: before the brush's undo step")
	t.eq(lock.switches, [true, false, true], "with the switches in order")
	t.eq(lock.shown, true, "the preview snaps when snapping does")
	t.eq(lock.snap, false, "snapping is off until asked for")
	main._process(0.0)
	t.eq(lock.looks, 1, "the one of the frame waits until the brush is done")
	main._check()
	t.eq(lock.looks, 2, "then it looks")
	t.ok(main._preview.disabled, "no use for the preview switch while snapping is off")
	t.ok(main._preview.pressed, "it keeps its setting")
	main._snap.pressed = true
	main._check()
	t.ok(not main._preview.disabled, "in use with snapping")
	t.eq(lock.snap, true, "the snap switch reaches the lock")
	main._preview.pressed = false
	main._check()
	t.eq(lock.sea_color, null, "no colour from the sea until asked for")
	main._sea.pressed = true
	t.ok(not main._margin.editable, "no use for the space while nothing keeps off paths")
	t.eq(main._margin_label.text, "Space beside paths: 0 px", "none at first")
	main._margin.value = 25
	main._path_symbols.pressed = true
	main._check()
	t.eq(lock.paths, [false, true, 25.0], "and the ones for paths, in order, with their space")
	t.ok(main._margin.editable, "in use with one of them")
	t.ok(main._margin.modulate.a == 1 and main._margin_label.modulate.a == 1, "and looks it")
	main._path_symbols.pressed = false
	main._check()
	t.ok(not main._margin.editable, "with neither: not")
	t.ok(main._margin.modulate.a < 1 and main._margin_label.modulate.a < 1, "grayed out")
	main._path_trees.pressed = true
	main._check()
	t.ok(main._margin.editable, "in use with the other one alone")
	main._path_trees.pressed = false
	t.eq(main._margin_label.text, "Space beside paths: 25 px", "in words")
	t.eq(lock.sea_color, main._water, "the one for the sea's colour")
	t.eq(lock.shown, false, "and so does the preview switch")
	main._snap.pressed = false
	looked = lock.looks
	global.canvas = null
	main._check()
	t.eq(lock.looks, looked, "no map open")
	t.ok(main._preview.disabled, "the switches follow each other without a map too")
	t.ok(not main._margin.editable, "the slider too")
	main._path_trees.pressed = true
	main._margin.value = 60
	main._check()
	t.ok(main._margin.editable and main._margin_label.text == "Space beside paths: 60 px", "both ways")
	main.free()
	global.free()
	cartouche.panel = null
	panel.free()


func test_without_a_slider(t):
	var root = Engine.get_main_loop().get_root()
	var cartouche = root.get_node("Cartouche")
	var panel = cartouche.Panel.new()
	panel.refuses_sliders = true
	cartouche.panel = panel
	var global = FakeGlobal.new()
	global.name = "global"
	root.add_child(global)
	var main = Main.new()
	main._cartouche_init({})
	main._lock = FakeLock.new()
	root.add_child(main)
	main._path_trees.pressed = true
	main._check()
	t.eq(main._lock.paths, [true, false, 0.0], "works on, with no space")
	main.free()
	global.free()
	cartouche.panel = null
	panel.free()


func test_stays_off_without_wonderdraft(t):
	var main = Main.new()
	Engine.get_main_loop().get_root().add_child(main)
	t.ok(not main.is_processing() and not main.is_processing_input(), "no frames, no input")
	main._cartouche_init({})
	t.eq(main._trees, null, "and no panel is fine")
	main.free()
