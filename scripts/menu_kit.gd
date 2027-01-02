class_name MenuKit
## Bits every menu screen uses.


static func button(list: Node, text: String, pressed: Callable) -> StripButton:
	var made := StripButton.new()
	made.text = text
	made.calm = text == ""
	made.custom_minimum_size = Vector2(340, 48)
	made.pressed.connect(pressed)
	list.add_child(made)
	return made


## In a line of small print.
static func small_button(row: Node, text: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.flat = true
	made.add_theme_font_size_override("font_size", UploadLine.FONT)
	made.add_theme_constant_override("outline_size", 8)
	made.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	# The picked one is amber here too, which takes no more room.
	made.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		made.add_theme_color_override(state, MenuLook.AMBER[1])
	made.pressed.connect(pressed)
	row.add_child(made)
	return made


## Clicking empty space drops the highlight, which would strand a controller.
static func rescue(event: InputEvent, screen: Node, first: Control) -> void:
	if (event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey) and not AskBox.showing and screen.get_viewport().gui_get_focus_owner() == null:
		first.grab_focus()


## What the mouse is moved over is picked, as if it had been reached with the keys. A page that only
## scrolls under it changes nothing.
static func pick_by_mouse(event: InputEvent, which: Control) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and which.focus_mode == Control.FOCUS_ALL and not which.has_focus():
		which.grab_focus()
