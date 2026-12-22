extends Reference
# Land lock: takes back symbols the brush has just painted on water.
#
# The brush adds each symbol of a stroke to its list, and makes the undo step
# from that same list when the mouse button is released. So this looks at the
# list every frame, and once more just before the brush gets the release. A
# symbol it removes is taken out of the list too, so undo and redo never meet a
# missing symbol, and a stroke with nothing left makes no undo step. Symbols
# that are not in the list were not painted and are never touched.
#
# Each symbol is judged once, at the first look after it was made. The list can
# hold symbols from long before, which may have been moved or deleted since:
# those must not be touched.

const SYMBOL = 1
const TREE = 2
const MOUNTAIN = 4

# The lowest part of a picture, as a share of its height, that counts as its foot.
const FOOT_BAND = 0.1
# How solid a pixel must be to stand on: soft shadows don't count.
const SOLID = 0.5

# What the lock applies to: a sum of the types above.
var types = TREE + MOUNTAIN
# Rivers and lakes count as water.
var inland_water = true
# How much river or lake counts as water, from 0 to 1. Seen on a map, rivers
# are faint at 0.1 and plain at 0.3.
var inland_level = 0.25

var _brush_id = 0  # instance id of the brush seen last: each map has its own
var _next_id = 0  # symbols from this id on are new
var _feet = {}  # texture: where its foot is, in pixels from its middle


func set_switches(trees_and_mountains, symbols, inland):
	types = 0
	if trees_and_mountains:
		types += TREE + MOUNTAIN
	if symbols:
		types += SYMBOL
	inland_water = inland


# Call once a frame, after Wonderdraft has handled the frame's input, and at
# each release of the left mouse button, before the brush handles it.
# Returns how many symbols were removed.
func check(canvas):
	var brush = canvas.get("paint_sprite")  # gd30-ok: Object.get
	var land = canvas.get("landmass")  # gd30-ok: Object.get
	if brush == null or land == null or land.mask == null:
		return 0
	if brush.get_instance_id() != _brush_id:
		_brush_id = brush.get_instance_id()
		_next_id = brush.sprite_id
		_feet = {}
	var removed = 0
	if brush.sprite_id > _next_id and types != 0 and canvas.current_tool == brush:
		removed = _filter(brush.serialization_list, brush, land)
	_next_id = brush.sprite_id
	return removed


# Removes the new symbols of a stroke that stand on water. New ones are last.
func _filter(sprites, brush, land):
	var removed = 0
	for i in range(sprites.size() - 1, -1, -1):
		var id = sprites[i].id
		if id < _next_id:
			break
		if not brush.sprite_lookup.has(id):
			continue
		var node = brush.sprite_lookup[id]
		if not (node.layer & types) or is_land(land, foot(node)):
			continue
		brush.delete_sprite(id)
		sprites.remove(i)
		removed += 1
	return removed


# Where a symbol on the map stands: the middle of the lowest part of its
# picture, with its size, turn and mirroring.
func foot(node):
	var picture = node.sprite
	if picture == null or picture.texture == null:
		return node.position
	if not _feet.has(picture.texture):
		_feet[picture.texture] = _find_foot(picture.texture)
	var at = _feet[picture.texture]
	if picture.flip_h:
		at.x = -at.x
	return node.transform.xform(picture.offset + at)


func _find_foot(texture):
	var size = texture.get_size()
	var fallback = Vector2(0, size.y * 0.5)
	var image = texture.get_data()
	if image == null or image.is_empty():
		return fallback
	if image.is_compressed() and image.decompress() != OK:
		return fallback
	var used = image.get_used_rect()
	if used.has_no_area():
		return fallback
	var left = int(used.position.x)
	var right = int(used.end.x)
	var top = int(used.position.y)
	# Large pictures are read in steps: this runs while the user paints.
	var step = int(max(1, ceil(max(used.size.x, used.size.y) / 256)))
	var bottom = -1  # the lowest row with a solid pixel
	var band_top = 0
	var total = 0.0
	var count = 0
	image.lock()
	for y in range(int(used.end.y) - 1, top - 1, -step):
		if bottom >= 0 and y < band_top:
			break
		for x in range(left, right, step):
			if image.get_pixel(x, y).a > SOLID:
				if bottom < 0:
					bottom = y
					band_top = y + 1 - max(1, int((y + 1 - top) * FOOT_BAND))
				total += x + 0.5
				count += 1
	image.unlock()
	var at = Vector2(used.position.x + used.size.x * 0.5, used.end.y)  # a faint picture
	if count > 0:
		at = Vector2(total / count, (band_top + bottom + 1) * 0.5)
	return at * (size / image.get_size()) - size * 0.5


# A point off the map counts as the nearest point on it.
func is_land(land, pos):
	var size = land.mask.get_size()
	var x = int(clamp(pos.x, 0, size.x - 1))
	var y = int(clamp(pos.y, 0, size.y - 1))
	# One pixel copied out: locking the mask itself can copy all of it.
	var pixel = land.mask.get_rect(Rect2(x, y, 1, 1))
	pixel.lock()
	var c = pixel.get_pixel(0, 0)
	pixel.unlock()
	if c.a <= land.water_level:
		return false
	return not (inland_water and c.r >= inland_level)
