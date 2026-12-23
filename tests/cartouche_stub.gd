extends Node
# Stands in for Cartouche's autoload: main.gd names it, so it doesn't load
# without one.

class Panel:
	extends Node
	var made = []
	var refuses_sliders = false

	func CreateLabel(text):
		var label = Label.new()
		add_child(label)
		return label

	func CreateSeparator():
		var line = HSeparator.new()
		add_child(line)
		return line

	func CreateCheckButton(text, key, on):
		var button = CheckButton.new()
		button.pressed = on
		add_child(button)
		made.append([key, on])
		return button

	func CreateSlider(key, value, low, high, step, allow_lesser):
		if refuses_sliders:
			return null
		var slider = HSlider.new()
		slider.min_value = low
		slider.max_value = high
		slider.step = step
		slider.value = value
		add_child(slider)
		made.append([key, value, low, high, step])
		return slider

var panel = null


func CreateModTool(mod, id, title, icon):
	return panel
