extends Node
# Stands in for Cartouche's autoload: main.gd names it, so it doesn't load
# without one.

class Panel:
	extends Node
	var made = []

	func CreateLabel(text):
		pass

	func CreateCheckButton(text, key, on):
		var button = CheckButton.new()
		button.pressed = on
		add_child(button)
		made.append([key, on])
		return button

var panel = null


func CreateModTool(mod, id, title, icon):
	return panel
