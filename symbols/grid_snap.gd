extends Reference
# Where the middle of a grid cell is, on the grid Wonderdraft draws.
#
# Lines are drawn outwards from the middle of the map, moved by the grid's own
# offset. A square grid has a corner there. A hex grid has the point where three
# lines meet there: the middle of a hex is one side's length away from it.

const NONE = 0
const SQUARE = 1
const FLAT_HEX = 2
const POINTED_HEX = 3

const HALF_HEX = 0.8660254  # half a hex, flat side to flat side, for a side of 1


# The middle of the cell that holds `pos`. Null when the map shows no grid, and
# when that middle is off the map: a small symbol would be out of sight there.
func middle(tool_, pos):
	if tool_ == null or tool_.grid == null or tool_.half_width == null:
		return null
	if not tool_.grid.is_visible_in_tree():
		return null
	var m = _middle(tool_, pos)
	if m == null or m.x < 0 or m.y < 0 or m.x > tool_.half_width * 2 or m.y > tool_.half_height * 2:
		return null
	return m


func _middle(tool_, pos):
	var origin = Vector2(tool_.half_width, tool_.half_height) + tool_.grid.position
	var at = pos - origin
	match tool_.pattern:
		SQUARE:
			var size = float(tool_.size)
			return origin + Vector2(floor(at.x / size) + 0.5, floor(at.y / size) + 0.5) * size
		FLAT_HEX:
			return origin + _hex(at, tool_.hex_size, -tool_.hex_size)
		POINTED_HEX:
			var turned = _hex(Vector2(at.y, at.x), tool_.hex_size, tool_.hex_size)
			return origin + Vector2(turned.y, turned.x)
	return null


# Flat hexes stand in columns, every other one half a hex lower. `first` is the
# x of the column that is not. A point belongs to the hex with the nearest middle.
func _hex(at, side, first):
	var across = side * 1.5
	var down = side * HALF_HEX
	var left = int(floor((at.x - first) / across))
	var best = null
	for column in [left, left + 1]:
		var shift = down if column % 2 != 0 else 0.0
		var row = floor((at.y - shift) / (2 * down) + 0.5)
		var m = Vector2(first + column * across, shift + row * 2 * down)
		if best == null or at.distance_squared_to(m) < at.distance_squared_to(best):
			best = m
	return best
