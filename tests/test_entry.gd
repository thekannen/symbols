extends Reference
# Tests for symbols/main.gd: its switches, and when it looks.

const Main = preload("res://symbols/main.gd")


class FakeLock:
	extends Reference
	var looks = 0
	var switches = null

	func set_switches(trees_and_mountains, symbols, inland):
		switches = [trees_and_mountains, symbols, inland]

	func check(canvas):
		looks += 1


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
	t.eq(panel.made, [["land_trees", true], ["land_symbols", false], ["land_inland", true]],
			"the switches, their keys and defaults")
	var lock = FakeLock.new()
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
	main._process(0.0)
	t.eq(lock.looks, 1, "the one of the frame waits until the brush is done")
	main._check()
	t.eq(lock.looks, 2, "then it looks")
	global.canvas = null
	main._check()
	t.eq(lock.looks, 2, "no map open")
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
