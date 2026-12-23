extends Reference
# Tests for symbols/land_lock.gd against stand-ins for Wonderdraft's objects.
# As in Wonderdraft, a stroke's list holds records, apart from the nodes on the
# map, and deleting a symbol frees its node.
# The map is 20 x 10: land on the left half, with a river at x = 5.

const LandLock = preload("res://symbols/land_lock.gd")


class FakeNode:
	extends Node2D
	var layer
	var sprite = Sprite.new()
	var sample = null
	var grid_buckets = []

	func _init():
		add_child(sprite)

	var told = 0

	func set_sample(value):
		sample = value
		told += 1


class FakeEntry:
	extends Reference
	var id
	var position
	var sample
	var grid_buckets


class FakeLand:
	extends Reference
	var mask = Image.new()
	var water_level = 0.5


class FakeBrush:
	extends Reference
	var serialization_list = []
	var sprite_lookup = {}
	var sprite_id = 0
	var cursor = null

	func paint(pos, layer, texture = null):
		var node = FakeNode.new()
		node.position = pos
		node.layer = layer
		node.sprite.texture = texture
		sprite_lookup[sprite_id] = node
		var entry = FakeEntry.new()
		entry.id = sprite_id
		entry.position = pos
		serialization_list.append(entry)
		sprite_id += 1
		return node

	func set_sprite_position(id, pos):
		sprite_lookup[id].position = pos
		sprite_lookup[id].grid_buckets = [pos]

	func sample(pos):
		return Color(0, 0, 1)

	func delete_sprite(id):
		sprite_lookup[id].free()
		sprite_lookup.erase(id)


class FakeRecord:
	extends Reference
	var sprites


class FakeHistory:
	extends Reference
	var records = []
	var undone_count = 0
	var max_undos = 20

	# Keeps the newest steps, without the undone ones.
	func add(record):
		var kept = []
		for i in range(records.size() - undone_count):
			kept.append(records[i])
		kept.append(record)
		while kept.size() > max_undos:
			kept.remove(0)
		records = kept
		undone_count = 0


class FakeCanvas:
	extends Reference
	var paint_sprite = FakeBrush.new()
	var history = FakeHistory.new()
	var landmass = FakeLand.new()
	var grid_tool = null
	var paths = null
	var current_tool = null

	# The brush's own work when the button comes up. The mod has its look just
	# before this.
	func release():
		if paint_sprite.serialization_list.size() > 0:
			record(paint_sprite.serialization_list)
			paint_sprite.serialization_list = []

	func record(sprites):
		var r = FakeRecord.new()
		r.sprites = sprites
		history.add(r)

	func on_map():
		return paint_sprite.sprite_lookup.size()


const LAND = Vector2(2, 5)
const RIVER = Vector2(5, 5)
const SEA = Vector2(15, 5)


func _canvas():
	var c = FakeCanvas.new()
	c.current_tool = c.paint_sprite
	var m = c.landmass.mask
	m.create(20, 10, false, Image.FORMAT_RGBA8)
	m.lock()
	for y in range(10):
		for x in range(10):
			m.set_pixel(x, y, Color(1 if x == 5 else 0, 0, 0, 1))
	m.unlock()
	return c


# A lock that has already seen the canvas.
func _lock(c):
	var l = LandLock.new()
	l.check(c)
	return l


func test_stroke_keeps_only_land(t):
	var c = _canvas()
	var l = _lock(c)
	c.paint_sprite.paint(LAND, 2)
	c.paint_sprite.paint(SEA, 2)
	c.paint_sprite.paint(RIVER, 4)
	t.eq(l.check(c), 2, "two removed")
	t.eq(c.on_map(), 1, "one left on the map")
	c.paint_sprite.paint(SEA, 2)
	c.paint_sprite.paint(LAND, 2)
	t.eq(l.check(c), 1, "one more, painted just before the release")
	c.release()
	t.eq(c.history.records.size(), 1, "one undo step")
	var ids = []
	for entry in c.history.records[0].sprites:
		ids.append(entry.id)
	t.eq(ids, [0, 4], "with the symbols that are left")
	t.eq(c.paint_sprite.sprite_lookup.keys(), [0, 4], "the same as on the map")


func test_nothing_left_changes_no_undo_or_redo(t):
	var c = _canvas()
	var l = _lock(c)
	c.history.max_undos = 3
	for i in range(3):
		c.paint_sprite.paint(LAND, 2)
		l.check(c)
		c.release()
	c.history.undone_count = 1
	var before = c.history.records.duplicate()
	for i in range(2):
		c.paint_sprite.paint(SEA, 2)
		t.eq(l.check(c), 1, "quick click %d on water removed" % i)
		c.release()
	t.eq(l.check(c), 0, "nothing more to do")
	t.eq(c.history.records, before, "no step added, the oldest kept")
	t.eq(c.history.undone_count, 1, "redo kept")


func test_switches(t):
	var c = _canvas()
	var l = _lock(c)
	c.paint_sprite.paint(SEA, 1)
	t.eq(l.check(c), 0, "plain symbols are left alone by default")
	l.set_switches(false, true, true)
	t.eq(l.types, LandLock.SYMBOL, "symbols only")
	c.paint_sprite.paint(SEA, 1)
	c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 1, "the symbol removed, not the tree")
	l.set_switches(true, false, false)
	t.eq(l.types, LandLock.TREE + LandLock.MOUNTAIN, "trees and mountains")
	c.paint_sprite.paint(RIVER, 2)
	t.eq(l.check(c), 0, "rivers allowed")
	l.set_switches(false, false, false)
	c.paint_sprite.paint(SEA, 2)
	c.paint_sprite.paint(SEA, 1)
	t.eq(l.check(c), 0, "all off")


# Wonderdraft's map generator paints with the brush too, and its symbols stay
# in the brush's list. So does a stroke cut short by changing tool.
func test_older_symbols_in_the_list_are_left_alone(t):
	var c = _canvas()
	c.current_tool = null
	var l = _lock(c)
	c.paint_sprite.paint(SEA, 2)
	var gone = c.paint_sprite.paint(LAND, 2)
	l.check(c)
	gone.free()  # freed elsewhere, as by a second run of the generator
	c.current_tool = c.paint_sprite
	t.eq(l.check(c), 0, "brush picked up")
	c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 1, "only the new one is judged")
	t.ok(c.paint_sprite.sprite_lookup.has(0), "the older one stays")


func test_symbol_moved_onto_water_stays(t):
	var c = _canvas()
	var l = _lock(c)
	var node = c.paint_sprite.paint(LAND, 2)
	l.check(c)
	node.position = SEA
	t.eq(l.check(c), 0, "still in the stroke's list")


func test_new_map_is_left_alone(t):
	var l = _lock(_canvas())
	var c = _canvas()
	for i in range(5):
		c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 0, "symbols of the map just opened")
	c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 1, "then it works")


# Another mod may add symbols when its button is clicked, with an undo step like
# the brush's. They are not in the brush's list.
func test_symbols_not_painted_are_left_alone(t):
	var c = _canvas()
	var l = _lock(c)
	c.paint_sprite.paint(SEA, 2)
	c.record(c.paint_sprite.serialization_list)
	c.paint_sprite.serialization_list = []
	t.eq(l.check(c), 0, "added by another mod")
	t.eq(c.on_map(), 1, "still there")
	c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 1, "painted next")


func test_only_while_the_brush_is_in_use(t):
	var c = _canvas()
	var l = _lock(c)
	c.current_tool = null
	c.paint_sprite.paint(SEA, 2)
	t.eq(l.check(c), 0, "another tool in use")
	c.current_tool = c.paint_sprite
	t.eq(l.check(c), 0, "not judged later either")


func test_missing_parts_and_symbols(t):
	var c = _canvas()
	var l = _lock(c)
	c.paint_sprite.paint(SEA, 2)
	c.paint_sprite.delete_sprite(0)
	t.eq(l.check(c), 0, "a symbol already gone")
	for part in ["paint_sprite", "landmass", "mask"]:
		c = _canvas()
		l = _lock(c)
		c.paint_sprite.paint(SEA, 2)
		if part == "mask":
			c.landmass.mask = null
		else:
			c.set(part, null)
		t.eq(l.check(c), 0, "no " + part)


func test_water_level_and_rivers(t):
	var c = _canvas()
	var l = LandLock.new()
	t.ok(l.is_land(c.landmass, LAND), "land")
	t.ok(not l.is_land(c.landmass, SEA), "sea")
	t.ok(not l.is_land(c.landmass, RIVER), "river")
	l.inland_water = false
	t.ok(l.is_land(c.landmass, RIVER), "river allowed")
	l.inland_water = true
	for p in [Vector2(-50, 5), Vector2(2, -50), Vector2(2, 50)]:
		t.ok(l.is_land(c.landmass, p), "off the map by land: %s" % str(p))
	t.ok(not l.is_land(c.landmass, Vector2(50, 5)), "off the map by sea")
	var all_land = FakeLand.new()
	all_land.mask.create(20, 10, false, Image.FORMAT_RGBA8)
	all_land.mask.fill(Color(0, 0, 0, 1))
	t.ok(l.is_land(all_land, Vector2(50, 50)), "off the far corner by land")
	var m = c.landmass.mask
	m.lock()
	m.set_pixel(0, 0, Color(0.24, 0, 0, 1))
	m.set_pixel(1, 0, Color(0.26, 0, 0, 1))
	m.unlock()
	t.ok(l.is_land(c.landmass, Vector2(0, 0)), "faint river edge")
	t.ok(not l.is_land(c.landmass, Vector2(1, 0)), "plain river")
	c.landmass.water_level = 1.0
	t.ok(not l.is_land(c.landmass, LAND), "sea level raised")


# A picture 40 x 40, times `k`: a wide crown on top, a trunk 4 wide around
# x = 28 down to y = 30, and nothing below that but, if asked, a faint shadow.
func _picture(k = 1, shadow = false, solid = 1.0):
	var image = Image.new()
	image.create(40 * k, 40 * k, false, Image.FORMAT_RGBA8)
	image.lock()
	for y in range(5 * k, 40 * k):
		for x in range(40 * k):
			if y < 20 * k or (y < 30 * k and x >= 26 * k and x < 30 * k):
				image.set_pixel(x, y, Color(1, 1, 1, solid))
			elif shadow and y >= 36 * k and x < 20 * k:
				image.set_pixel(x, y, Color(0, 0, 0, 0.2))
	image.unlock()
	return image


func _texture(image):
	var texture = ImageTexture.new()
	texture.create_from_image(image, 0)
	return texture


func _near(a, b, far = 0.01):
	return a.distance_to(b) < far


func test_foot_is_the_trunk(t):
	var l = LandLock.new()
	var s = FakeBrush.new().paint(Vector2(100, 100), 2, _texture(_picture()))
	t.ok(_near(l.foot(s), Vector2(108, 109)), "trunk, above the empty margin: %s" % str(l.foot(s)))
	s.sprite.flip_h = true
	t.ok(_near(l.foot(s), Vector2(92, 109)), "mirrored: %s" % str(l.foot(s)))
	s.sprite.flip_h = false
	s.sprite.offset = Vector2(0, -9)
	t.ok(_near(l.foot(s), Vector2(108, 100)), "offset: %s" % str(l.foot(s)))
	s.sprite.offset = Vector2()
	s.rotation = PI
	s.scale = Vector2(2, 2)
	t.ok(_near(l.foot(s), Vector2(84, 82)), "upside down, twice the size: %s" % str(l.foot(s)))


func test_foot_of_other_pictures(t):
	var l = LandLock.new()
	var at = l._find_foot(_texture(_picture(1, true)))
	t.ok(_near(at, Vector2(8, 9)), "a soft shadow is ignored: %s" % str(at))
	at = l._find_foot(_texture(_picture(16)))
	t.ok(_near(at, Vector2(128, 140), 2), "a large picture, read in steps: %s" % str(at))
	var small = _texture(_picture())
	small.set_size_override(Vector2(80, 80))
	at = l._find_foot(small)
	t.ok(_near(at, Vector2(16, 18)), "shown at another size: %s" % str(at))
	at = l._find_foot(_texture(_picture(1, false, 0.4)))
	t.ok(_near(at, Vector2(0, 10)), "a faint picture: the bottom of what shows: %s" % str(at))
	var image = _picture()
	image.compress(Image.COMPRESS_S3TC, 0, 1.0)
	t.ok(image.is_compressed(), "compressed")
	at = l._find_foot(_texture(image))
	t.ok(_near(at, Vector2(8, 9), 1), "a compressed picture: %s" % str(at))
	image = Image.new()
	image.create(40, 40, false, Image.FORMAT_RGBA8)
	at = l._find_foot(_texture(image))
	t.ok(_near(at, Vector2(0, 20)), "empty: the bottom: %s" % str(at))


func test_foot_decides(t):
	var c = _canvas()
	var l = _lock(c)
	var texture = _texture(_picture())
	# The trunk is 8 to the right of the middle, so at 11, 17 and 1.
	for item in [[3, 1], [9, 1], [-7, 0]]:
		c.paint_sprite.paint(Vector2(item[0], 0), 2, texture)
		t.eq(l.check(c), item[1], "middle at %d" % item[0])
