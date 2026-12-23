extends Viewport
# The colour of a map's water as it is drawn: its texture, the sliders of the
# water panel and what was painted on it. Draws the water once into a small
# picture and reads colours from that.

const SIDE = 1024  # the picture's longer side as drawn, in pixels
const HALVINGS = 3  # then made smaller, which evens out the water's texture
const FRAMES = 2  # so many must be drawn before the picture is surely there

var _copy = Sprite.new()
var _drawn = null  # what the picture was made from
var _map = 0  # instance id of the map it shows
var _asked = -1  # frames drawn when the picture was asked for; -1: it is there
var _image = null
var _scale = 1.0  # of the finished picture to the map


func _init():
	usage = USAGE_2D
	render_target_update_mode = UPDATE_DISABLED
	gui_disable_input = true
	_copy.centered = false
	_copy.region_enabled = true
	add_child(_copy)


# Call once a frame while symbols may be painted. Draws anew when the water may
# have changed: other settings, an undo or redo.
func look(canvas):
	if _map != canvas.get_instance_id():
		_map = canvas.get_instance_id()
		_image = null
		_drawn = null
		_asked = -1  # that would be the other map's
	var water = canvas.get("water")  # gd30-ok: Object.get
	if water == null or water.texture == null:
		return
	# Wonderdraft doesn't draw every frame, and none while its window is hidden.
	if _asked >= 0 and Engine.get_frames_drawn() >= _asked + FRAMES:
		_asked = -1
		_take()
	var now = [_map, canvas.size, water.texture.get_instance_id(), water.h, water.s, water.v,
		water.stain, water.texture_offset, water.flip_h, water.flip_v, canvas.history.undone_count]
	if now != _drawn:
		_drawn = now
		_draw_water(canvas, water)


# Call when another tool is in use: it may be the one that paints water.
func forget():
	_drawn = null


func _draw_water(canvas, water):
	var by = SIDE / max(canvas.size.x, canvas.size.y)
	size = (canvas.size * by).ceil()
	_scale = by / pow(2, HALVINGS)
	_copy.texture = water.texture
	_copy.region_rect = water.region_rect
	_copy.flip_h = water.flip_h
	_copy.flip_v = water.flip_v
	_copy.material = water.material
	_copy.scale = Vector2(by, by)
	render_target_update_mode = UPDATE_ONCE
	_asked = Engine.get_frames_drawn()


func _take():
	var image = get_texture().get_data()
	# Let go of the water's own: they hold a picture as large as the map.
	_copy.texture = null
	_copy.material = null
	if image == null or image.is_empty():
		_drawn = null  # ask again
		return
	image.flip_y()
	image.convert(Image.FORMAT_RGB8)
	for i in range(HALVINGS):
		image.shrink_x2()
	_image = image


# Null while there is no picture yet.
func color_at(pos):
	if _image == null:
		return null
	var x = int(clamp(pos.x * _scale, 0, _image.get_width() - 1))
	var y = int(clamp(pos.y * _scale, 0, _image.get_height() - 1))
	# With its neighbours: one spot of the texture says little.
	var around = Rect2(x - 1, y - 1, 3, 3).clip(Rect2(Vector2(), _image.get_size()))
	var total = Vector3()
	_image.lock()
	for i in range(around.position.x, around.end.x):
		for j in range(around.position.y, around.end.y):
			var c = _image.get_pixel(i, j)
			total += Vector3(c.r, c.g, c.b)
	_image.unlock()
	total /= around.get_area()
	return Color(total.x, total.y, total.z)
