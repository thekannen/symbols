extends Reference
# Whether a symbol lies on a path: a road, a border, anything drawn with the
# path tool. Goes by the line as it is drawn, with its curves, wobble and width.

const CHUNK = 16  # so many pieces of a line are ruled out together
const GROUP = 12  # and so many chunks

# How much more than the path itself must stay clear on each side, in map pixels.
var margin = 0.0

var _paths = []  # what refresh() found
var _known = {}  # path's instance id: its entry in _paths


# Reads the paths that can be seen. Call before asking about new symbols: a path
# that hasn't changed since costs next to nothing.
func refresh(paths):
	var known = {}
	_paths = []
	if paths != null:
		for path in paths.get_children():
			var line = path.get("line")  # gd30-ok: Object.get
			if line == null or not path.is_visible_in_tree() or line.points.size() < 2:
				continue
			var points = line.points
			var state = [hash(points), line.start_width, path.position]
			var id = path.get_instance_id()
			var entry = _known[id] if _known.has(id) else null
			if entry == null or entry.state != state:
				entry = {state = state, points = points, half = line.start_width * 0.5,
					at = path.position, chunks = [], groups = [], bounds = null}
				_measure(entry)
			known[id] = entry
			_paths.append(entry)
	_known = known


func _measure(entry):
	var points = entry.points
	for first in range(0, points.size() - 1, CHUNK):
		var box = Rect2(points[first], Vector2())
		for i in range(first + 1, min(first + CHUNK, points.size() - 1) + 1):
			box = box.expand(points[i])
		if entry.chunks.size() % GROUP == 0:
			entry.groups.append(box)
		else:
			entry.groups[-1] = entry.groups[-1].merge(box)
		entry.chunks.append(box)
		entry.bounds = box if entry.bounds == null else entry.bounds.merge(box)


# `area` is the part of a symbol that must stay clear, before `on_map` turns,
# sizes and places it.
func covers(area, on_map):
	var box = on_map.xform(area)
	var to_area = on_map.affine_inverse()
	var size = on_map.get_scale().x
	for entry in _paths:
		var reach = entry.half + margin
		var near = Rect2(box.position - entry.at, box.size).grow(reach)
		if not near.intersects(entry.bounds.grow(1)):
			continue
		for g in range(entry.groups.size()):
			if near.intersects(entry.groups[g].grow(1)) and _in_group(entry, g, near, area, reach / size, to_area):
				return true
	return false


func _in_group(entry, g, near, area, reach, to_area):
	var wide = area.grow(reach)
	for c in range(g * GROUP, min((g + 1) * GROUP, entry.chunks.size())):
		if not near.intersects(entry.chunks[c].grow(1)):
			continue
		var first = c * CHUNK
		for i in range(first, min(first + CHUNK, entry.points.size() - 1)):
			var a = to_area.xform(entry.points[i] + entry.at)
			var b = to_area.xform(entry.points[i + 1] + entry.at)
			if _crosses(wide, a, b) and _within(area, a, b, reach):
				return true
	return false


# Whether the piece from a to b comes within `reach` of the box. Past a corner the
# grown box alone would reach further than beside an edge.
func _within(box, a, b, reach):
	if _crosses(box, a, b):
		return true
	for p in [a, b]:
		var nearest = Vector2(clamp(p.x, box.position.x, box.end.x), clamp(p.y, box.position.y, box.end.y))
		if p.distance_to(nearest) <= reach:
			return true
	for corner in [box.position, box.end, Vector2(box.position.x, box.end.y), Vector2(box.end.x, box.position.y)]:
		if corner.distance_to(Geometry.get_closest_point_to_segment_2d(corner, a, b)) <= reach:
			return true
	return false


# Whether any of the piece from a to b is inside the box.
func _crosses(box, a, b):
	var enters = 0.0
	var leaves = 1.0
	for axis in ["x", "y"]:
		var from = box.position[axis] - a[axis]
		var to = box.end[axis] - a[axis]
		var along = b[axis] - a[axis]
		if abs(along) < 0.0001:
			if from > 0 or to < 0:
				return false
			continue
		enters = max(enters, min(from / along, to / along))
		leaves = min(leaves, max(from / along, to / along))
	return enters <= leaves
