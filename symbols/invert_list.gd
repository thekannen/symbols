extends Reference
# Inverts the pictures in the symbol list, so black ones show on the dark panel.
# Dark becomes light and light dark; hues stay. The map is not touched.

const CODE = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float high = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	COLOR = vec4(c.rgb + vec3(1.0 - high - low), c.a);
}
"""

var _material = ShaderMaterial.new()
var _done = null  # the list and setting last seen


func _init():
	_material.shader = Shader.new()
	_material.shader.code = CODE


# Call once a frame: does something only when the setting or the list changed.
func update(panel, on):
	if panel == null or panel.container == null:
		return
	var now = [panel.get_instance_id(), panel.container.get_child_count(), on]
	if now == _done:
		return
	_done = now
	for button in panel.container.get_children():
		if on and button.material == null:
			button.material = _material  # those with custom colours have their own
		elif not on and button.material == _material:
			button.material = null
