extends Reference
# Tests for the colours: of the sea, in the tree and mountain panels, and of the
# pictures in the symbol list.

const WaterColor = preload("res://symbols/water_color.gd")
const ColorRow = preload("res://symbols/color_row.gd")
const InvertList = preload("res://symbols/invert_list.gd")
const Main = preload("res://tests/test_main.gd")


class FakeSea:
	extends Reference
	var color = Color(0.1, 0.2, 0.3)
	var asked = []

	func color_at(pos):
		asked.append(pos)
		return color


class FakeWater:
	extends Sprite
	var h = 0.0
	var s = 0.0
	var v = 0.0
	var stain = 0.0
	var texture_offset = Vector2()


class FakeHistory:
	extends Reference
	var undone_count = 0


class FakeCanvas:
	extends Reference
	var size = Vector2(4096, 2048)
	var water = FakeWater.new()
	var history = FakeHistory.new()


class FakeButton:
	extends TextureButton
	var custom_color_mode = 0


class FakePanel:
	extends VBoxContainer
	var single_only = VBoxContainer.new()
	var multi_only = VBoxContainer.new()
	var container = GridContainer.new()
	var color_picker_r = ColorPickerButton.new()
	var color_picker_g = ColorPickerButton.new()
	var color_picker_b = ColorPickerButton.new()
	var current_type = "trees"
	var type_buttons_lookup = {symbols = [], trees = [], mountains = []}

	func _init():
		for n in [single_only, multi_only, container, color_picker_r, color_picker_g, color_picker_b]:
			add_child(n)
		for type in type_buttons_lookup:
			var button = FakeButton.new()
			container.add_child(button)
			type_buttons_lookup[type].append(button)

	func reset_custom_colors(three):
		var pickers = [color_picker_r, color_picker_g, color_picker_b]
		for i in range(pickers.size()):
			pickers[i].color = three[i]


# As test_main.gd's map: land up to x = 10, a river at x = 5, then sea.
func test_sea_color(t):
	var main = Main.new()
	var c = main._canvas()
	var l = main._lock(c)
	l.set_switches(false, false, true)
	var sea = FakeSea.new()
	var was = Color(1, 0, 0)
	var nodes = []
	for x in [15, 2, 5]:
		nodes.append(c.paint_sprite.paint(Vector2(x, 5), 4))
		nodes[-1].sample = was
	nodes.append(c.paint_sprite.paint(Vector2(15, 5), 4))
	l.sea_color = sea
	t.eq(l.check(c), 0, "nothing is taken back")
	t.eq(nodes[0].sample, sea.color, "on the sea: its colour")
	t.eq(c.paint_sprite.serialization_list[0].sample, sea.color, "in the undo step too")
	t.eq(nodes[1].sample, was, "on land: the land's")
	t.eq(nodes[2].sample, was, "on a river: the land's")
	t.eq(nodes[3].sample, null, "one that takes no colour keeps none")
	t.eq(sea.asked, [Vector2(15, 5)], "asked once, at the foot")
	sea.color = null
	nodes = [c.paint_sprite.paint(Vector2(15, 5), 4)]
	nodes[0].sample = was
	l.check(c)
	t.eq(nodes[0].sample, was, "the water isn't known yet")
	l.sea_color = null
	nodes = [c.paint_sprite.paint(Vector2(15, 5), 4)]
	nodes[0].sample = was
	l.check(c)
	t.eq(nodes[0].sample, was, "switched off")


# The picture's foot is at its lower right (test_main.gd): 8 right, 9 down.
func test_sea_color_goes_by_the_foot(t):
	var main = Main.new()
	var c = main._canvas()
	var l = main._lock(c)
	l.set_switches(false, false, true)
	l.sea_color = FakeSea.new()
	var node = c.paint_sprite.paint(Vector2(7, -5), 4, main._texture(main._picture()))
	node.sample = Color(1, 0, 0)
	l.check(c)
	t.eq(node.sample, l.sea_color.color, "painted on land, stands in the sea")
	t.eq(node.told, 1, "told by its own function: that is what draws it")
	c.landmass.water_level = -1.0
	node = c.paint_sprite.paint(Vector2(15, 5), 4)
	node.sample = Color(1, 0, 0)
	l.check(c)
	t.eq(node.sample, Color(1, 0, 0), "by the map's own sea level")


class FakeGlobal:
	extends Node
	var canvas
	var editor
	var map_theme = {symbol_custom_colors = [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)]}


class FakeEditor:
	extends Reference
	var context_panel


class FakeSide:
	extends Reference
	var sprite_panel


class FullCanvas:
	extends FakeCanvas
	var paint_sprite = Reference.new()
	var current_tool = null


# That main.gd keeps all three up to date.
func test_wired_up(t):
	var root = Engine.get_main_loop().get_root()
	var old = root.get_node("global") if root.has_node("global") else null
	if old != null:
		root.remove_child(old)
	var g = FakeGlobal.new()
	g.name = "global"
	g.canvas = FullCanvas.new()
	g.canvas.water.texture = Main.new()._texture(Main.new()._picture())
	g.editor = FakeEditor.new()
	g.editor.context_panel = FakeSide.new()
	var panel = FakePanel.new()
	panel.type_buttons_lookup.trees[0].custom_color_mode = 1
	g.editor.context_panel.sprite_panel = panel
	root.add_child(g)
	root.add_child(panel)
	root.get_node("Cartouche").panel = root.get_node("Cartouche").Panel.new()
	var main = preload("res://symbols/main.gd").new()
	main._cartouche_init({})
	root.add_child(main)
	t.ok(main._water.is_inside_tree(), "the water's picture can be drawn")
	main._sea.pressed = true
	main._invert.pressed = true
	main._process(0.0)
	t.eq(main._water._drawn, null, "another tool in use: the water isn't looked at")
	t.ok(main._color_row._row.is_visible_in_tree(), "the colour row")
	t.ok(panel.container.get_child(0).material != null, "the inverted list")
	g.canvas.current_tool = g.canvas.paint_sprite
	main._process(0.0)
	t.ok(main._water._drawn != null, "with the brush: the water is looked at")
	g.canvas.current_tool = null
	main._process(0.0)
	t.eq(main._water._drawn, null, "forgotten with the next tool")
	g.map_theme = {}
	main._invert.pressed = false
	main._process(0.0)
	t.ok(panel.container.get_child(0).material == null, "goes on with a theme without colours")
	g.editor = null
	main._process(0.0)
	root.remove_child(main)
	main.free()
	panel.free()
	root.remove_child(g)
	g.free()
	if old != null:
		root.add_child(old)


func test_water_is_drawn_when_it_changed(t):
	var w = WaterColor.new()
	var c = FakeCanvas.new()
	c.water.texture = Main.new()._texture(Main.new()._picture())
	w.look(c)
	t.ok(w._asked >= 0, "at first")
	t.eq(w.size, Vector2(1024, 512), "small, in the map's shape")
	t.eq(w.color_at(Vector2()), null, "not known yet")
	w._asked = -1
	w.look(c)
	t.eq(w._asked, -1, "not again while nothing changes")
	var other_texture = Main.new()._texture(Main.new()._picture())
	var changes = {h = 0.2, s = 0.1, v = 0.1, stain = 0.5, texture_offset = Vector2(0.1, 0),
		flip_h = true, flip_v = true, texture = other_texture}
	for key in changes:
		c.water.set(key, changes[key])
		w.look(c)
		t.ok(w._asked >= 0, "changed: %s" % key)
		w._asked = -1
	t.eq([w._copy.flip_h, w._copy.flip_v, w._copy.texture], [true, true, other_texture], "copied")
	c.size = Vector2(2048, 2048)
	c.water.region_rect = Rect2(0, 0, 2048, 2048)
	c.water.material = ShaderMaterial.new()
	w.look(c)
	t.ok(w._asked >= 0, "the map's size")
	t.eq([w.size, w._copy.scale, w._copy.region_rect, w._copy.material, w.render_target_update_mode],
		[Vector2(1024, 1024), Vector2(0.5, 0.5), Rect2(0, 0, 2048, 2048), c.water.material, Viewport.UPDATE_ONCE],
		"the whole water, once")
	t.ok(w.gui_disable_input and not w._copy.centered and w._copy.region_enabled, "set up")
	w.look(c)
	t.ok(w._asked >= 0, "waits until frames were drawn")
	w._take()  # nothing is drawn in these tests: the live ones do that
	t.ok(w._copy.texture == null and w._copy.material == null, "taken: lets go of the map's pictures")
	c.size = Vector2(4096, 2048)
	w.look(c)
	w._asked = -1
	w._asked = -1
	c.history.undone_count = 1
	w.look(c)
	t.ok(w._asked >= 0, "an undo")
	w._asked = -1
	w.forget()
	w.look(c)
	t.ok(w._asked >= 0, "back from another tool")
	w._asked = -1
	w._image = Image.new()
	w._image.create(128, 64, false, Image.FORMAT_RGB8)
	w._image.fill(Color(0, 0, 1))
	var part = Image.new()
	part.create(3, 3, false, Image.FORMAT_RGB8)
	part.fill(Color(0, 1, 0))
	w._image.blit_rect(part, Rect2(0, 0, 3, 3), Vector2(9, 19))
	part.fill(Color(1, 0, 0))
	w._image.blit_rect(part, Rect2(0, 0, 3, 3), Vector2(126, 62))
	t.eq(w.color_at(Vector2(10 * 32 + 5, 20 * 32 + 5)), Color(0, 1, 0), "a thirty-second of the map's size")
	t.ok(w.color_at(Vector2(8 * 32, 20 * 32)).b > 0.6, "evened out with its neighbours")
	t.eq(w.color_at(Vector2(9000, 9000)), Color(1, 0, 0), "off the map: the nearest")
	t.eq(w.color_at(Vector2(-9, -9)), Color(0, 0, 1), "on the other side too")
	w.look(FakeCanvas.new())  # its water has no texture
	t.eq(w.color_at(Vector2()), null, "another map, without a texture")
	var other = FakeCanvas.new()
	other.water.texture = c.water.texture
	w.look(other)
	t.eq(w.color_at(Vector2()), null, "another map: not known yet")
	w.free()


func test_color_row(t):
	var panel = FakePanel.new()
	Engine.get_main_loop().get_root().add_child(panel)
	var r = ColorRow.new()
	var theme = [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)]
	r.update(null, theme)
	r.update(panel, theme)
	t.ok(not r._row.visible, "no trees that take colours: no row")
	panel.type_buttons_lookup.mountains[0].custom_color_mode = 2
	panel.current_type = "mountains"
	panel.reset_custom_colors([Color(0.1, 0, 0), Color(0.2, 0, 0), Color(0.3, 0, 0)])
	r.update(panel, theme)
	t.ok(r._row.is_visible_in_tree(), "mountains that do")
	t.eq(r._pickers[2].color, Color(0.3, 0, 0), "shows the symbol panel's colours")
	r._pickers[1].color = Color(0.9, 0.9, 0)
	r._pickers[1].emit_signal("color_changed", Color(0.9, 0.9, 0))
	t.eq(panel.color_picker_g.color, Color(0.9, 0.9, 0), "a new one goes there")
	t.eq(panel.color_picker_r.color, Color(0.1, 0, 0), "the others stay")
	r._row.get_child(1).get_child(3).emit_signal("pressed")
	r.update(panel, theme)
	t.eq([r._pickers[0].color, r._pickers[1].color, r._pickers[2].color], theme, "reset to the theme's")
	panel.type_buttons_lookup.symbols[0].custom_color_mode = 1
	panel.current_type = "symbols"
	r.update(panel, theme)
	t.ok(not r._row.visible, "symbols have Wonderdraft's own")
	t.eq(panel.multi_only.get_child_count(), 1, "made once")
	panel.current_type = "trees"
	panel.type_buttons_lookup.trees[0].custom_color_mode = 1
	r.update(panel, null)
	t.ok(r._row.visible, "the other kind of custom colours")
	r._reset(panel)
	t.eq(panel.color_picker_r.color, theme[0], "a theme without colours: nothing to reset to")
	panel.free()
	panel = FakePanel.new()
	panel.color_picker_r.edit_alpha = false
	Engine.get_main_loop().get_root().add_child(panel)
	r.update(panel, theme)
	t.eq(panel.multi_only.get_child_count(), 1, "one in a new panel too")
	t.eq(r._pickers[0].edit_alpha, false, "with or without alpha, as Wonderdraft's")
	panel.free()


func test_invert_list(t):
	var panel = FakePanel.new()
	var own = ShaderMaterial.new()
	var buttons = panel.container.get_children()
	buttons[1].material = own
	var i = InvertList.new()
	i.update(null, true)
	i.update(panel, false)
	t.ok(buttons[0].material == null, "off: untouched")
	i.update(panel, true)
	t.ok(buttons[0].material == i._material and buttons[2].material == i._material, "inverted")
	t.eq(buttons[1].material, own, "one with custom colours keeps its own")
	panel.container.add_child(FakeButton.new())
	i.update(panel, true)
	t.ok(panel.container.get_child(3).material == i._material, "a new one too")
	i.update(panel, false)
	t.ok(buttons[0].material == null and buttons[1].material == own and buttons[2].material == null, "and back")
	t.eq(i._material.shader.code, InvertList.CODE, "the shader has its code")
	i.update(panel, true)
	var second = FakePanel.new()
	second.container.add_child(FakeButton.new())
	i.update(second, true)
	t.ok(second.container.get_child(0).material == i._material, "a new panel, as many pictures")
	second.free()
	panel.free()
