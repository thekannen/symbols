extends Reference
# Tests for symbols/grid_snap.gd, and for snapping in symbols/land_lock.gd,
# against grids laid out the way Wonderdraft draws them.

const GridSnap = preload("res://symbols/grid_snap.gd")
const LandLock = preload("res://symbols/land_lock.gd")
const Main = preload("res://tests/test_main.gd")


class FakeGrid:
	extends Reference
	var grid = Node2D.new()
	var half_width = 500.0
	var half_height = 400.0
	var pattern = 0
	var size = 100
	var hex_size = 100 / sqrt(3)

	# On the screen, as Wonderdraft's is.
	func _init():
		Engine.get_main_loop().get_root().add_child(grid)


func _grid(pattern, offset = Vector2()):
	var g = FakeGrid.new()
	g.pattern = pattern
	g.grid.position = offset
	return g


func _near(a, b, far = 0.05):
	return a != null and a.distance_to(b) < far


func test_no_grid(t):
	var s = GridSnap.new()
	t.eq(s.middle(null, Vector2()), null, "no tool")
	t.eq(s.middle(_grid(0), Vector2()), null, "grid switched off")
	var g = _grid(1)
	g.half_width = null
	t.eq(s.middle(g, Vector2()), null, "not ready yet")
	g = _grid(1)
	g.grid.visible = false
	t.eq(s.middle(g, Vector2(501, 399)), null, "grid hidden")
	g.grid = null
	t.eq(s.middle(g, Vector2(501, 399)), null, "no lines")


func test_middle_off_the_map(t):
	var s = GridSnap.new()
	var g = _grid(1, Vector2(40, 40))  # the map is 1000 x 800; cells end at 40
	t.eq(s.middle(g, Vector2(500, 10)), null, "past the top")
	t.eq(s.middle(g, Vector2(10, 400)), null, "past the left")
	t.ok(_near(s.middle(g, Vector2(60, 60)), Vector2(90, 90)), "the first whole cell")
	g = _grid(1, Vector2(-40, -40))
	t.eq(s.middle(g, Vector2(990, 400)), null, "past the right")
	t.eq(s.middle(g, Vector2(500, 790)), null, "past the bottom")


func test_square(t):
	var s = GridSnap.new()
	t.ok(_near(s.middle(_grid(1), Vector2(501, 399)), Vector2(550, 350)), "beside the map's middle")
	t.ok(_near(s.middle(_grid(1), Vector2(12, 7)), Vector2(50, 50)), "far corner")
	t.ok(_near(s.middle(_grid(1, Vector2(30, -20)), Vector2(501, 399)), Vector2(480, 430)), "grid dragged")


# Every line of a hex grid is a side. The middles on its two sides must be the
# same distance from both its ends: one side's length.
func test_hex_middles_match_the_lines(t):
	var s = GridSnap.new()
	var side = 100 / sqrt(3)
	for pattern in [2, 3]:
		# Three lines a third of a turn apart: one to the right, or one up.
		var ends = []
		for turn in range(3):
			var angle = turn * TAU / 3 - (PI / 2 if pattern == 3 else 0.0)
			ends.append(Vector2(cos(angle), sin(angle)))
		for offset in [Vector2(), Vector2(17, -31)]:
			var g = _grid(pattern, offset)
			for step in [Vector2(), Vector2(1, 1), Vector2(-3, 1), Vector2(3, -1)]:
				# points where three lines meet, by whole hexes from the first
				var lattice = step.x * Vector2(1.5, sqrt(3) / 2) + step.y * Vector2(0, sqrt(3))
				if pattern == 3:
					lattice = Vector2(lattice.y, lattice.x)
				var from = Vector2(500, 400) + offset + lattice * side
				for e in ends:
					var to = from + e * side
					var across = Vector2(-e.y, e.x) * 5
					for d in [across, -across]:
						var m = s.middle(g, (from + to) * 0.5 + d)
						t.ok(abs(m.distance_to(from) - side) < 0.05 and abs(m.distance_to(to) - side) < 0.05,
							"pattern %d, side at %s" % [pattern, str(from)])
						t.ok(_near(s.middle(g, m), m), "the middle stays put")


func _setup(pattern = 1):
	var main = Main.new()
	var c = main._canvas()
	c.grid_tool = _grid(pattern)
	c.grid_tool.half_width = 10.0
	c.grid_tool.half_height = 5.0
	c.grid_tool.size = 4
	var l = main._lock(c)
	l.snap = true
	return [c, l]


func test_snaps_symbols_and_their_undo_copy(t):
	var s = _setup()
	var c = s[0]
	var node = c.paint_sprite.paint(Vector2(3, 6), 1)
	node.sample = Color(1, 0, 0)
	s[1].check(c)
	t.eq(node.position, Vector2(4, 7), "in the middle")
	var entry = c.paint_sprite.serialization_list[0]
	t.eq(entry.position, Vector2(4, 7), "redo puts it there too")
	t.eq(entry.grid_buckets, [Vector2(4, 7)], "and can be found there")
	t.eq(entry.sample, Color(0, 0, 1), "tinted for its new place")
	t.eq(node.sample, entry.sample, "on the map as well")


func test_one_to_a_cell_in_each_stroke(t):
	var s = _setup()
	var c = s[0]
	c.paint_sprite.paint(Vector2(3, 6), 1)
	c.paint_sprite.paint(Vector2(4, 7), 1)
	t.eq(s[1].check(c), 1, "same cell, same frame")
	t.ok(c.paint_sprite.sprite_lookup.has(0), "the first one stays")
	c.paint_sprite.paint(Vector2(5, 7), 1)
	c.paint_sprite.paint(Vector2(7, 7), 1)
	t.eq(s[1].check(c), 1, "same cell, a later frame")
	t.eq(c.on_map(), 2, "one in each cell")
	c.release()
	c.paint_sprite.paint(Vector2(3, 6), 1)
	t.eq(s[1].check(c), 0, "a new stroke may add another")


func test_water_is_judged_after_snapping(t):
	var s = _setup()
	var c = s[0]
	# Land ends at x = 10. Cells: 6 to 10 and 10 to 14.
	c.paint_sprite.paint(Vector2(9.5, 7), 2)
	t.eq(s[1].check(c), 0, "middle on land")
	c.paint_sprite.paint(Vector2(10.5, 7), 2)
	t.eq(s[1].check(c), 1, "middle in the sea")


func test_off_or_no_grid_moves_nothing(t):
	var s = _setup(0)
	var c = s[0]
	var node = c.paint_sprite.paint(Vector2(3, 6), 1)
	s[1].check(c)
	t.eq(node.position, Vector2(3, 6), "no grid on the map")
	c.grid_tool.pattern = 1
	s[1].snap = false
	node = c.paint_sprite.paint(Vector2(3, 6), 1)
	s[1].check(c)
	t.eq(node.position, Vector2(3, 6), "switch off")
	s[1].snap = true
	s[1].set_switches(false, false, false)
	node = c.paint_sprite.paint(Vector2(3, 6), 2)
	s[1].check(c)
	t.eq(node.position, Vector2(4, 7), "works with the land switches off")


func test_the_visible_middle_goes_there(t):
	var s = _setup()
	var c = s[0]
	var image = Image.new()
	image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.lock()
	for y in range(10):
		for x in range(20):
			image.set_pixel(x, y, Color(1, 1, 1, 1))  # shows at the top left only
	image.unlock()
	var node = c.paint_sprite.paint(Vector2(3, 6), 1, Main.new()._texture(image))
	node.scale = Vector2(0.5, 0.5)
	s[1].check(c)
	t.ok(_near(s[1]._middle(node), Vector2(4, 7)), "what shows is centred: %s" % str(s[1]._middle(node)))
	t.ok(_near(node.position, Vector2(9, 14.5)), "so the picture is not: %s" % str(node.position))


class FakePointer:
	extends Node2D
	var sprite = Sprite.new()

	func _init():
		add_child(sprite)


func test_preview(t):
	var s = _setup()
	var c = s[0]
	var l = s[1]
	var image = Image.new()
	image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.lock()
	for y in range(10):
		for x in range(20):
			image.set_pixel(x, y, Color(1, 1, 1, 1))
	image.unlock()
	var p = FakePointer.new()
	c.paint_sprite.cursor = p
	p.position = Vector2(3, 6)
	p.sprite.texture = Main.new()._texture(image)
	p.sprite.scale = Vector2(0.5, 0.5)
	p.sprite.rotation = PI / 2
	p.sprite.offset = Vector2(4, 2)
	p.sprite.flip_h = true
	l.preview(c, true)
	var node = c.paint_sprite.paint(p.position, 1, p.sprite.texture)
	node.scale = p.sprite.scale
	node.rotation = p.sprite.rotation
	node.sprite.offset = p.sprite.offset
	node.sprite.flip_h = true
	l.check(c)
	t.ok(_near(p.position + p.sprite.position, node.position), "shown where the click puts it")
	t.eq(p.position, Vector2(3, 6), "the pointer itself stays at the mouse")
	l.preview(c, true)
	t.ok(_near(p.position + p.sprite.position, node.position), "the same a frame later")
	for off in ["switch", "snap", "tool", "grid"]:
		l.snap = off != "snap"
		c.current_tool = null if off == "tool" else c.paint_sprite
		c.grid_tool.pattern = 0 if off == "grid" else 1
		l.preview(c, off != "switch")
		t.eq(p.sprite.position, Vector2(), "back at the mouse: " + off)
		l.snap = true
		c.current_tool = c.paint_sprite
		c.grid_tool.pattern = 1
		l.preview(c, true)
		t.ok(p.sprite.position != Vector2(), "and in the cell again")
	p.sprite.position = Vector2(-5, 0)  # another tool places it
	c.current_tool = null
	l.preview(c, true)
	t.eq(p.sprite.position, Vector2(-5, 0), "another tool's place is kept")
	c.paint_sprite.cursor = FakePointer.new()
	l.preview(c, true)
	t.eq(c.paint_sprite.cursor.sprite.position, Vector2(), "a new map's pointer")


func test_no_tint_is_added(t):
	var s = _setup()
	var c = s[0]
	var node = c.paint_sprite.paint(Vector2(3, 6), 1)
	s[1].check(c)
	t.eq(node.position, Vector2(4, 7), "moved")
	t.eq(node.sample, null, "still no tint")
	t.eq(c.paint_sprite.serialization_list[0].sample, null, "nor in the undo step")


func test_middle_of_other_pictures(t):
	var l = LandLock.new()
	var main = Main.new()
	var small = main._texture(main._picture())  # shows from y = 5 to 30
	t.ok(_near(l._middle_of(small), Vector2(0, -2.5)), "as it is")
	small = main._texture(main._picture())
	small.set_size_override(Vector2(80, 80))
	t.ok(_near(l._middle_of(small), Vector2(0, -5)), "shown at another size")
	var empty = Image.new()
	empty.create(40, 40, false, Image.FORMAT_RGBA8)
	t.eq(l._middle_of(main._texture(empty)), Vector2(), "an empty one")


func test_a_cell_is_filled_only_by_what_stays(t):
	var s = _setup()
	var c = s[0]
	c.paint_sprite.paint(Vector2(11, 7), 2)
	t.eq(s[1].check(c), 1, "a tree on water, taken back")
	c.paint_sprite.paint(Vector2(3, 7), 1)
	c.paint_sprite.paint(Vector2(11, 7), 1)
	t.eq(s[1].check(c), 0, "a symbol may have that cell")


func test_one_gone_already_does_not_stop_the_rest(t):
	var s = _setup()
	var c = s[0]
	c.paint_sprite.paint(Vector2(3, 6), 1)
	var node = c.paint_sprite.paint(Vector2(7, 6), 1)
	c.paint_sprite.delete_sprite(0)
	s[1].check(c)
	t.eq(node.position, Vector2(8, 7), "the next one is snapped")


func test_cells_are_forgotten_with_snapping_off(t):
	var s = _setup()
	var c = s[0]
	var l = s[1]
	l.set_switches(false, false, false)
	c.paint_sprite.paint(Vector2(3, 6), 1)
	l.check(c)
	c.release()
	l.snap = false
	c.paint_sprite.paint(Vector2(7, 6), 1)
	l.check(c)
	l.snap = true
	c.paint_sprite.paint(Vector2(3, 6), 1)
	t.eq(l.check(c), 0, "switched on in the middle of a later stroke")


func test_strokes_on_hexes(t):
	for pattern in [2, 3]:
		var s = _setup(pattern)
		var c = s[0]
		c.grid_tool.hex_size = 2.0
		var node = c.paint_sprite.paint(Vector2(8.4, 5.2), 1)
		c.paint_sprite.paint(node.position + Vector2(0.1, 0.1), 1)
		t.eq(s[1].check(c), 1, "one to a hex")
		var m = s[1]._grid.middle(c.grid_tool, Vector2(8.4, 5.2))
		t.ok(_near(node.position, m), "in its middle")


func test_preview_with_nothing_to_show(t):
	var s = _setup()
	s[1].preview(s[0], true)
	var p = FakePointer.new()
	p.position = Vector2(3, 6)
	s[0].paint_sprite.cursor = p
	s[1].preview(s[0], true)
	t.eq(p.sprite.position, Vector2(), "no picture yet")
