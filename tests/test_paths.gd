extends Reference
# Tests for symbols/off_paths.gd, and for keeping off paths in land_lock.gd.

const OffPaths = preload("res://symbols/off_paths.gd")
const LandLock = preload("res://symbols/land_lock.gd")
const Main = preload("res://tests/test_main.gd")


class FakeLine:
	extends Node2D
	var points = PoolVector2Array()
	var start_width = 2.0


class FakePath:
	extends Node2D
	var line = FakeLine.new()


# On the screen, as Wonderdraft's paths are.
func _paths(lines):
	var parent = Node2D.new()
	Engine.get_main_loop().get_root().add_child(parent)
	for points in lines:
		var path = FakePath.new()
		path.line.points = PoolVector2Array(points)
		parent.add_child(path)
	return parent


func _covers(paths, box, on_map = Transform2D()):
	var o = OffPaths.new()
	o.refresh(paths)
	return o.covers(box, on_map)


const BOX = Rect2(0, 0, 10, 10)


func test_line_and_box(t):
	for item in [
			[[Vector2(-5, 5), Vector2(15, 5)], true, "straight through"],
			[[Vector2(5, -5), Vector2(5, 15)], true, "from top to bottom"],
			[[Vector2(4, 4), Vector2(6, 6)], true, "all inside"],
			[[Vector2(-5, 11.5), Vector2(15, 11.5)], false, "past the edge"],
			[[Vector2(-5, 10.5), Vector2(15, 10.5)], true, "its width reaches in"],
			[[Vector2(-20, 5), Vector2(-2, 5)], false, "stops short"],
			[[Vector2(-8, 8), Vector2(8, 24)], false, "slants past a corner"],
			[[Vector2(-3, 5), Vector2(5, 13)], true, "slants through a corner"],
			[[Vector2(50, 50), Vector2(60, 50), Vector2(60, 5), Vector2(5, 5)], true, "a later piece"]]:
		t.eq(_covers(_paths([item[0]]), BOX), item[1], item[2])
	t.eq(_covers(null, BOX), false, "no paths layer")
	t.eq(_covers(_paths([]), BOX), false, "no paths")
	t.eq(_covers(_paths([[Vector2(5, 5)]]), BOX), false, "a single point")


func test_margin(t):
	# The path is 2 wide, so with a margin of 7 it reaches 8.
	for item in [
			[[Vector2(-50, 17.5), Vector2(50, 17.5)], true, "beside an edge"],
			[[Vector2(-50, 18.5), Vector2(50, 18.5)], false, "past the margin"],
			[[Vector2(-50, -7.5), Vector2(50, -7.5)], true, "on the other side"],
			[[Vector2(-30, 5), Vector2(-7.5, 5)], true, "past its end"],
			[[Vector2(-30, 5), Vector2(-8.5, 5)], false, "further from its end"],
			[[Vector2(-7.5, 5), Vector2(-30, 5)], true, "past its start"],
			[[Vector2(-8.5, 5), Vector2(-30, 5)], false, "further from its start"],
			[[Vector2(10, 21), Vector2(21, 10)], true, "slanting by a corner, 7.8 away"],
			[[Vector2(10, 22), Vector2(22, 10)], false, "8.5 away, though within 8 each way"],
			[[Vector2(15, 15), Vector2(30, 30)], true, "its end near a corner, 7.1 away"],
			[[Vector2(16, 16), Vector2(30, 30)], false, "8.5 away"]]:
		var o = OffPaths.new()
		o.refresh(_paths([item[0]]))
		o.margin = 7.0
		t.eq(o.covers(BOX, Transform2D()), item[1], item[2])
		o.margin = 0.0
		t.eq(o.covers(BOX, Transform2D()), false, item[2] + ", no margin")
	# The same at every corner and from both ends.
	for turn in range(4):
		var turned = Transform2D(PI / 2 * turn, Vector2())
		for item in [
				[Vector2(5, 16), Vector2(16, 5), true, "slanting, 7.8 away"],
				[Vector2(5, 17), Vector2(17, 5), false, "slanting, 8.5 away"],
				[Vector2(10, 10), Vector2(25, 25), true, "an end, 7.1 away"],
				[Vector2(11, 11), Vector2(25, 25), false, "an end, 8.5 away"]]:
			for ends in [[item[0], item[1]], [item[1], item[0]]]:
				var o = OffPaths.new()
				o.refresh(_paths([[turned.xform(ends[0]), turned.xform(ends[1])]]))
				o.margin = 7.0
				t.eq(o.covers(Rect2(-5, -5, 10, 10), Transform2D()), item[2], "corner %d: %s" % [turn, item[3]])
	# In map pixels, whatever the symbol's size and turn.
	var o = OffPaths.new()
	o.refresh(_paths([[Vector2(-50, 0), Vector2(50, 0)]]))
	o.margin = 7.0
	for size in [0.25, 1.0, 3.0]:
		var spot = Transform2D(PI / 2, Vector2()).scaled(Vector2(size, size))
		spot.origin = Vector2(0, 7.5)
		t.eq(o.covers(BOX, spot), true, "size %s, near" % size)
		spot.origin = Vector2(0, 8.5)
		t.eq(o.covers(BOX, spot), false, "size %s, clear" % size)


func test_margin_in_strokes(t):
	var main = Main.new()
	var c = main._canvas()
	c.paths = _paths([[Vector2(0, 5), Vector2(20, 5)]])
	c.paths.get_child(0).line.start_width = 1.0
	var l = main._lock(c)
	l.set_switches(false, false, false)
	l.set_path_switches(true, false, 0.0)
	c.paint_sprite.paint(Vector2(2, 9), 2)
	t.eq(l.check(c), 0, "beside the path")
	l.set_path_switches(true, false, 4.0)
	c.paint_sprite.paint(Vector2(2, 9), 2)
	t.eq(l.check(c), 1, "too near with a margin")


func test_two_paths(t):
	var paths = _paths([[Vector2(-5, 5), Vector2(15, 5)], [Vector2(-5, 105), Vector2(15, 105)]])
	var o = OffPaths.new()
	var second = Transform2D(0, Vector2(0, 100))
	o.refresh(paths)
	for on_map in [second, Transform2D(), second, second]:
		t.eq(o.covers(BOX, on_map), true, "found, whichever came before")
	t.eq(o.covers(BOX, Transform2D(0, Vector2(0, 50))), false, "between them")
	paths.get_child(1).visible = false
	o.refresh(paths)
	t.eq(o.covers(BOX, second), false, "one hidden")
	t.eq(o.covers(BOX, Transform2D()), true, "the other still counts")


func test_long_line(t):
	var points = []
	for i in range(500):  # over several groups of chunks
		points.append(Vector2(i * 10, 0))
	var paths = _paths([points])
	var o = OffPaths.new()
	o.refresh(paths)
	for x in range(0, 4990, 7):
		t.ok(o.covers(Rect2(x, -1, 2, 2), Transform2D()), "found at %d" % x)
		t.ok(not o.covers(Rect2(x, 3, 2, 2), Transform2D()), "clear below %d" % x)


func test_moved_turned_and_sized(t):
	var paths = _paths([[Vector2(-5, 5), Vector2(15, 5)]])
	var path = paths.get_child(0)
	path.position = Vector2(100, 0)
	t.eq(_covers(paths, BOX), false, "the path was moved away")
	t.eq(_covers(paths, BOX, Transform2D(0, Vector2(100, 0))), true, "the symbol is there too")
	paths.get_child(0).line.points = PoolVector2Array([Vector2(-5, 5), Vector2(15, 5)])
	t.eq(_covers(paths, Rect2(108, 0, 20, 10)), true, "its end is there")
	t.eq(_covers(paths, Rect2(118, 0, 20, 10)), false, "and no further")
	path.position = Vector2()
	# 40 wide and 2 high at (0, 25), turned upright: from y = 5 to 45.
	var upright = Transform2D(PI / 2, Vector2(0, 25))
	t.eq(_covers(paths, Rect2(-20, -1, 40, 2)), false, "lying at 0: above the path")
	t.eq(_covers(paths, Rect2(-20, -1, 40, 2), upright), true, "turned: reaches it")
	var half = Transform2D(Vector2(0.5, 0), Vector2(0, 0.5), Vector2(0, 6.4))
	t.eq(_covers(paths, BOX, half), false, "half the size: the path's width is not halved or doubled")
	half.origin.y = 5.9
	t.eq(_covers(paths, BOX, half), true, "a little nearer")


func test_only_paths_that_show_and_as_they_are_now(t):
	var paths = _paths([[Vector2(-5, 5), Vector2(15, 5)]])
	var path = paths.get_child(0)
	var o = OffPaths.new()
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), true, "there")
	paths.visible = false
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), false, "paths hidden")
	paths.visible = true
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), true, "shown again")
	var entry = o._paths[0]
	o.refresh(paths)
	t.ok(entry.points.size() == 2 and o._known.size() == 1, "known")
	entry.seen = true
	t.ok(o._paths[0].has("seen"), "not measured again while it stays the same")
	path.position = Vector2(0, 40)
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), false, "moved")
	path.position = Vector2()
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), true, "moved back")
	path.line.points = PoolVector2Array([Vector2(-5, 50), Vector2(15, 50)])
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), false, "changed")
	path.line.start_width = 90.0
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), true, "wider")
	path.free()
	o.refresh(paths)
	t.eq(o.covers(BOX, Transform2D()), false, "deleted")


func test_strokes(t):
	var main = Main.new()
	var c = main._canvas()
	c.paths = _paths([[Vector2(0, 5), Vector2(20, 5)]])
	c.paths.get_child(0).line.start_width = 1.0
	var l = main._lock(c)
	c.paint_sprite.paint(Vector2(2, 5), 2)
	t.eq(l.check(c), 0, "off at first")
	l.set_path_switches(true, false, 0.0)
	c.paint_sprite.paint(Vector2(2, 5), 2)
	c.paint_sprite.paint(Vector2(2, 8), 4)
	c.paint_sprite.paint(Vector2(2, 5), 1)
	t.eq(l.check(c), 1, "only the tree on the path")
	l.set_switches(false, false, false)
	l.set_path_switches(false, true, 0.0)
	c.paint_sprite.paint(Vector2(2, 5), 2)
	c.paint_sprite.paint(Vector2(2, 5), 1)
	t.eq(l.check(c), 1, "other symbols, with the land switches off")


func test_turned_and_sized_symbols(t):
	var main = Main.new()
	var c = main._canvas()
	# What shows of the picture is wider than high: 28 x 21.5 count, around it.
	c.paths = _paths([[Vector2(5, -100), Vector2(5, 100)]])
	c.paths.get_child(0).line.start_width = 0.1
	var l = main._lock(c)
	l.set_switches(false, false, false)
	l.set_path_switches(true, false, 0.0)
	var texture = main._texture(main._picture())
	c.paint_sprite.paint(Vector2(-8, 0), 2, texture)
	t.eq(l.check(c), 1, "reaches the path")
	c.paint_sprite.paint(Vector2(-8, 0), 2, texture).scale = Vector2(0.5, 0.5)
	t.eq(l.check(c), 0, "half the size doesn't")
	c.paint_sprite.paint(Vector2(-7, 0), 2, texture).rotation = PI / 2
	t.eq(l.check(c), 0, "nor on its side")


func test_judged_after_snapping(t):
	var grid = preload("res://tests/test_grid.gd").new()
	var s = grid._setup()
	var c = s[0]
	c.paths = _paths([[Vector2(0, 7), Vector2(20, 7)]])
	c.paths.get_child(0).line.start_width = 0.5
	s[1].set_path_switches(false, true, 0.0)
	c.paint_sprite.paint(Vector2(3, 5.6), 1)
	t.eq(s[1].check(c), 1, "the middle of its cell is on the path")
	s[1].snap = false
	c.paint_sprite.paint(Vector2(3, 5.6), 1)
	t.eq(s[1].check(c), 0, "beside the path where it was painted")


func test_area(t):
	var main = Main.new()
	var l = LandLock.new()
	# Shows from (0, 5) to (40, 30) of 40 x 40, so about its middle from
	# (-20, -15) to (20, 10); the trunk is at (8, 9).
	var node = main.FakeBrush.new().paint(Vector2(), 2, main._texture(main._picture()))
	var area = l._area(node)
	t.ok(area.position.distance_to(Vector2(-14, -11.25)) < 0.01 and area.end.distance_to(Vector2(14, 10.25)) < 0.01,
		"most of what shows, down to the foot: %s" % str(area))
	node.sprite.flip_h = true
	node.sprite.offset = Vector2(0, 100)
	area = l._area(node)
	t.ok(area.position.distance_to(Vector2(-14, 88.75)) < 0.01 and area.end.distance_to(Vector2(14, 110.25)) < 0.01,
		"with the picture's offset: %s" % str(area))
	# A trunk past the crown's middle part, so that mirroring shows.
	l._feet[node.sprite.texture] = Vector2(18, 9)
	area = l._area(node)
	t.ok(area.position.distance_to(Vector2(-24, 88.75)) < 0.01 and abs(area.end.x - 14) < 0.01,
		"mirrored: %s" % str(area))
