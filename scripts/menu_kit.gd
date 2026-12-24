class_name MenuKit
## Bits every menu screen uses.


static func button(list: Node, text: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(340, 48)
	made.pressed.connect(pressed)
	list.add_child(made)
	return made


## Clicking empty space drops the highlight, which would strand a controller.
static func rescue(event: InputEvent, screen: Node, first: Control) -> void:
	if (event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey) and not AskBox.showing and screen.get_viewport().gui_get_focus_owner() == null:
		first.grab_focus()
