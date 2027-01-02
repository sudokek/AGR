extends Node
## Knows which device the player is using, and which icon each control has on it.
## Autoloaded as Prompts.

signal device_changed

const DIR := "res://assets/prompts/"
const SONY := 0x054c
const PS4_PADS := [0x05c4, 0x09cc, 0x0ba0]
## What each hint stands for: controls the player can change, by action name.
const HINTS := {
	"accelerate": ["accelerate"],
	"brake": ["brake"],
	"steer": ["steer_left", "steer_right"],
	"airbrakes": ["airbrake_left", "airbrake_right"],
	"drift": ["drift"],
	"answer": ["answer"],
	"nose": ["nose_up", "nose_down"],
	"boost": ["boost"],
	"view": ["change_view"],
	"map": ["change_map"],
	"pause": ["pause"],
}
## Fixed ones, as icons: on a controller, then on the keyboard.
const FIXED := {
	"look": [["rstick"], []],
	"select": [["south"], ["enter"]],
	"back": [["east"], ["esc"]],
	"change": [["stick"], ["a", "d"]],
	"tabs": [["lb", "rb"], ["q", "e"]],
	"stats": [["west"], ["tab"]],
	"advanced": [["north"], []],
	"third": [["north"], ["e"]],
	"song": [["lb", "rb"], ["m"]],
	"group": [["lb", "rb"], ["g"]],
	"camera": [["l3"], ["f"]],
	"zoom": [["lt", "rt"], ["minus", "plus"]],
	"delete": [["north"], ["del"]],
	"new": [["north"], ["n"]],
	"random": [["r3"], ["r"]],
	"undo": [["west"], ["ctrl", "z"]],
	"more": [["r3"], ["shift"]],
	"turn": [["rstick"], ["q", "e"]],
	"stretch": [["dpad_up", "dpad_right"], []],
}
const BUTTONS := ["south", "east", "west", "north", "view", "", "menu", "l3", "r3", "lb", "rb", "dpad_up", "dpad_down", "dpad_left", "dpad_right"]
const AXES := ["stick", "stick", "rstick", "rstick", "lt", "rt"]
const PUSHES := ["Left", "Right", "Up", "Down"]
const KEYS := {KEY_ESCAPE: "esc", KEY_CTRL: "ctrl"}

## "keys", "ps5", "ps4" or "xbox": the folder the icons come from.
var style := "keys"
## The controller icons to show, also while the keyboard is in use.
var pad_icons := "xbox"
## The controller last used, which is the one that vibrates.
var pad := 0


func _ready() -> void:
	# Godot gives menus no controller buttons for select and back.
	_add_button("ui_accept", JOY_BUTTON_A)
	_add_button("ui_cancel", JOY_BUTTON_B)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		_use_pad(pads[0])
	Settings.changed.connect(_on_settings_changed)


func _add_button(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_use_pad(event.device)
	# A worn stick drifts a little, so only a firm push counts.
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		_use_pad(event.device)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_use("keys")
	if event is InputEventKey and event.pressed:
		_type_at_once(event)


## Typing goes into the text box that is highlighted, without opening it first.
func _type_at_once(event: InputEventKey) -> void:
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	if not field or not field.editable or field.is_editing():
		return
	var letter := event.unicode >= 32 and not event.is_command_or_control_pressed() and not event.alt_pressed
	if letter or event.keycode in [KEY_BACKSPACE, KEY_DELETE]:
		field.edit()
		field.caret_column = field.text.length()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		_use_pad(device)
	elif Input.get_connected_joypads().is_empty():
		_use("keys")


func _use(new_style: String) -> void:
	if style != new_style:
		style = new_style
		device_changed.emit()


func _use_pad(device: int) -> void:
	pad = device
	pad_icons = pad_style(device)
	_use(pad_icons)


func _on_settings_changed(id: String) -> void:
	if id == "icons":
		pad_icons = pad_style(pad)
		if style != "keys":
			style = pad_icons
	if id in ["icons", "controls"]:
		device_changed.emit()


## weak and strong are the two motors, 0 to 1.
func rumble(weak: float, strong: float, seconds: float) -> void:
	var most := Settings.share("vibration")
	if style != "keys" and most > 0.0:
		Input.start_joy_vibration(pad, minf(weak, 1.0) * most, minf(strong, 1.0) * most, seconds)


func pad_style(device: int) -> String:
	if Settings.of("icons") != "auto":
		return Settings.of("icons")
	return style_for(Input.get_joy_name(device), Input.get_joy_info(device))


## Anything that isn't a PlayStation pad gets the Xbox icons, the usual layout on PC.
static func style_for(pad_name: String, info: Dictionary) -> String:
	var lower := pad_name.to_lower()
	if lower.contains("ps4") or lower.contains("dualshock"):
		return "ps4"
	if lower.contains("ps5") or lower.contains("dualsense"):
		return "ps5"
	if int(info.get("vendor_id", 0)) == SONY:
		return "ps4" if int(info.get("product_id", 0)) in PS4_PADS else "ps5"
	if lower.contains("playstation") or lower.contains("sony"):
		return "ps5"
	return "xbox"


## The icons of a hint for the device in use. A key without an icon comes as text, and
## a "+" stands between two that are held together.
func icons(hint: String) -> Array:
	if FIXED.has(hint):
		return FIXED[hint][1 if style == "keys" else 0].map(_file.bind(style))
	if hint == "drift" and Settings.device_codes("drift", style == "keys").is_empty():
		# Without a button of its own it is both strafes at once.
		var both := icons("airbrakes")
		return [both[0], "+", both[1]] if both.size() == 2 else both
	var found := []
	for action: String in HINTS[hint]:
		var used := Settings.device_codes(action, style == "keys")
		if not used.is_empty():
			var shown = picture(used[0])
			if shown not in found:
				found.append(shown)
	return found


## The icon of one key or button, given as in Settings.codes, or its name.
func picture(code: String) -> Variant:
	var number := int(code.substr(1).trim_suffix("+").trim_suffix("-"))
	if code[0] == "k":
		return _file(KEYS.get(number, OS.get_keycode_string(number).to_lower()), "keys")
	var names: Array = BUTTONS if code[0] == "b" else AXES
	var icon: String = names[number] if number < names.size() else ""
	return _file(icon, pad_icons) if icon else "Button %d" % number


## Which way a stick is pushed, as the icon alone doesn't say.
func push_name(code: String) -> String:
	if code[0] != "a" or int(code.substr(1, 1)) > 3:
		return ""
	return PUSHES[int(code.substr(1, 1)) % 2 * 2 + int(code.ends_with("+"))]


func _file(icon: String, folder: String) -> Variant:
	for ending in [".png", ".svg"]:
		if ResourceLoader.exists(DIR + folder + "/" + icon + ending):
			return load(DIR + folder + "/" + icon + ending)
	return icon.capitalize()
