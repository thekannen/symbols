extends Node
# Stands in for Cartouche's autoload: main.gd names it, so it doesn't load
# without one.

class Panel:
	extends Node
	var made = []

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

var panel = null


func CreateModTool(mod, id, title, icon):
	return panel
