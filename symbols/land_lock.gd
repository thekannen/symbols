extends Reference
# Looks at each symbol the brush has just painted: moves it to the middle of its
# grid cell, if asked, and takes it back if it then stands on water or lies on a
# path.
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

const GridSnap = preload("grid_snap.gd")
const OffPaths = preload("off_paths.gd")

const SYMBOL = 1
const TREE = 2
const MOUNTAIN = 4

# The lowest part of a picture, as a share of its height, that counts as its foot.
const FOOT_BAND = 0.1
# How solid a pixel must be to stand on: soft shadows don't count.
const SOLID = 0.5

# What the lock applies to: a sum of the types above.
var types = TREE + MOUNTAIN
# The same for keeping off paths.
var path_types = 0
# Gives the colour of the sea at a place (water_color.gd), or null: then symbols
# that take their colour from the map keep the land's.
var sea_color = null
# Rivers and lakes count as water.
var inland_water = true
# How much river or lake counts as water, from 0 to 1. Seen on a map, rivers
# are faint at 0.1 and plain at 0.3.
var inland_level = 0.25
# Put symbols in the middle of the grid's squares or hexes, one to a cell in each
# stroke.
var snap = false

var _brush_id = 0  # instance id of the brush seen last: each map has its own
var _next_id = 0  # symbols from this id on are new
var _feet = {}  # texture: where its foot is, in pixels from its middle
var _shown = {}  # texture: the same for the box around what shows
var _cells = {}  # the cells this stroke has filled
var _grid = GridSnap.new()
var _off_paths = OffPaths.new()
var _pointer_id = 0  # instance id of the pointer whose picture is moved
var _home = Vector2()  # where that picture was
var _moved = Vector2()  # and where it was put


func set_switches(trees_and_mountains, symbols, inland):
	types = _types(trees_and_mountains, symbols)
	inland_water = inland


# `margin`: how far from a path they must stay, in map pixels.
func set_path_switches(trees_and_mountains, symbols, margin):
	path_types = _types(trees_and_mountains, symbols)
	_off_paths.margin = margin


func _types(trees_and_mountains, symbols):
	return (TREE + MOUNTAIN if trees_and_mountains else 0) + (SYMBOL if symbols else 0)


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
		_shown = {}
		_cells = {}
	if not snap:
		_cells = {}
	var removed = 0
	if brush.sprite_id > _next_id and (types + path_types != 0 or snap or sea_color != null) and canvas.current_tool == brush:
		if path_types != 0:
			_off_paths.refresh(canvas.get("paths"))  # gd30-ok: Object.get
		removed = _filter(brush.serialization_list, brush, land, canvas.get("grid_tool"))  # gd30-ok: Object.get
	_next_id = brush.sprite_id
	return removed


# Goes through the new symbols of a stroke, oldest first. New ones are last.
func _filter(sprites, brush, land, grid):
	var removed = 0
	var i = sprites.size()
	while i > 0 and sprites[i - 1].id >= _next_id:
		i -= 1
	if i == 0:
		_cells = {}  # nothing from before: a new stroke
	while i < sprites.size():
		var id = sprites[i].id
		if not brush.sprite_lookup.has(id):
			i += 1
			continue
		var node = brush.sprite_lookup[id]
		var cell = _grid.middle(grid, node.position) if snap else null
		var keep = cell == null or not _cells.has(cell.round())
		if keep and cell != null:
			_move(brush, node, sprites[i], cell)
		if keep and node.layer & types:
			keep = is_land(land, foot(node))
		if keep and node.layer & path_types:
			keep = not _off_paths.covers(_area(node), node.transform)
		if keep and sea_color != null and node.sample != null:
			_color_from_sea(land, node, sprites[i])
		if keep:
			if cell != null:
				_cells[cell.round()] = true
			i += 1
		else:
			brush.delete_sprite(id)
			sprites.remove(i)
			removed += 1
	return removed


# Puts the middle of what shows of a symbol at `to`. The undo step holds a copy
# of the symbol, made when it was painted: redo must bring it back here too.
func _move(brush, node, entry, to):
	brush.set_sprite_position(entry.id, node.position + to - _middle(node))
	entry.position = node.position
	entry.grid_buckets = node.grid_buckets
	if node.sample != null:  # tinted with the ground's colour
		node.set_sample(brush.sample(node.position))
		entry.sample = node.sample


# Only on the sea: rivers and lakes are drawn with the land.
func _color_from_sea(land, node, entry):
	var at = foot(node)
	if _pixel(land, at).a > land.water_level:
		return
	var color = sea_color.color_at(at)
	if color != null:
		node.set_sample(color)
		entry.sample = color


func _middle(node):
	var picture = node.sprite
	if picture == null or picture.texture == null:
		return node.position
	return _on_map(node, _middle_of(picture.texture))


func _middle_of(texture):
	var box = _shown_of(texture)
	return box.position + box.size * 0.5


func _shown_of(texture):
	if not _shown.has(texture):
		_shown[texture] = _find_shown(texture)
	return _shown[texture]


# The part of a symbol that must be clear of paths, before it is turned, sized
# and placed. The corners of a picture are mostly empty, so not quite all of it, but
# down to its foot.
func _area(node):
	var picture = node.sprite
	if picture == null or picture.texture == null:
		return Rect2()
	var box = _shown_of(picture.texture)
	var area = _box(_middle_of(picture.texture), box.size * 0.7)
	area = area.merge(_box(_foot_of(picture.texture), box.size * Vector2(0.3, 0.1)))
	if picture.flip_h:
		area.position.x = -area.end.x
	area.position += picture.offset
	return area


func _box(middle, size):
	return Rect2(middle - size * 0.5, size)


# Call once a frame, after Wonderdraft has moved the pointer. Shows the picture
# under the pointer where a click would put it, or, when off, back at the
# pointer. Only the picture moves: painting goes by the mouse.
func preview(canvas, on):
	var brush = canvas.get("paint_sprite")  # gd30-ok: Object.get
	var pointer = brush.get("cursor") if brush != null else null  # gd30-ok: Object.get
	if pointer == null or pointer.sprite == null:
		return
	var picture = pointer.sprite
	if pointer.get_instance_id() != _pointer_id or picture.position != _moved:
		# Another map's pointer, or another tool has placed the picture itself.
		_pointer_id = pointer.get_instance_id()
		_home = picture.position
	var to = _home
	if on and snap and canvas.current_tool == brush and picture.texture != null:
		var cell = _grid.middle(canvas.get("grid_tool"), pointer.position)  # gd30-ok: Object.get
		if cell != null:
			var at = _in_picture(picture, _middle_of(picture.texture))
			to = cell - pointer.position - picture.transform.basis_xform(at)
	picture.position = to
	_moved = picture.position


func _find_shown(texture):
	var image = _image(texture)
	if image == null:
		return Rect2()
	var used = image.get_used_rect()
	var size = texture.get_size()
	var by = size / image.get_size()
	return Rect2(used.position * by - size * 0.5, used.size * by)


# Where a symbol on the map stands: the middle of the lowest part of its
# picture, with its size, turn and mirroring.
func foot(node):
	var picture = node.sprite
	if picture == null or picture.texture == null:
		return node.position
	return _on_map(node, _foot_of(picture.texture))


func _foot_of(texture):
	if not _feet.has(texture):
		_feet[texture] = _find_foot(texture)
	return _feet[texture]


func _on_map(node, at):
	return node.transform.xform(_in_picture(node.sprite, at))


func _in_picture(picture, at):
	if picture.flip_h:
		at.x = -at.x
	return picture.offset + at


# The texture's picture, or null when it can't be read or is empty.
func _image(texture):
	var image = texture.get_data()
	if image == null or image.is_empty():
		return null
	if image.is_compressed() and image.decompress() != OK:
		return null
	return null if image.get_used_rect().has_no_area() else image


func _find_foot(texture):
	var size = texture.get_size()
	var fallback = Vector2(0, size.y * 0.5)
	var image = _image(texture)
	if image == null:
		return fallback
	var used = image.get_used_rect()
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
	var c = _pixel(land, pos)
	if c.a <= land.water_level:
		return false
	return not (inland_water and c.r >= inland_level)


func _pixel(land, pos):
	var size = land.mask.get_size()
	var x = int(clamp(pos.x, 0, size.x - 1))
	var y = int(clamp(pos.y, 0, size.y - 1))
	# One pixel copied out: locking the mask itself can copy all of it.
	var pixel = land.mask.get_rect(Rect2(x, y, 1, 1))
	pixel.lock()
	var c = pixel.get_pixel(0, 0)
	pixel.unlock()
	return c
