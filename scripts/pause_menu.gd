class_name PauseMenu
extends CanvasLayer
## Pauses the race with Resume, Restart and Leave. Also shown, without Resume,
## when the ship is destroyed.

signal restart_pressed
signal leave_pressed

var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_CENTER)
var _resume := Button.new()
var _restart := Button.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	center.add_child(list)
	list.add_child(_title)
	var leave := Button.new()
	for entry in [[_resume, "Resume", close], [_restart, "Restart", restart_pressed.emit], [leave, "Back to the editor" if TrackLayout.from_editor else "Leave race", _leave]]:
		var button: Button = entry[0]
		button.text = entry[1]
		button.custom_minimum_size = Vector2(340, 48)
		button.pressed.connect(entry[2])
		list.add_child(button)
	var hints := ButtonHints.new()
	hints.hints = [["select", "Select"]]
	list.add_child(hints)


func open(title: String, can_resume: bool) -> void:
	_title.text = title
	_resume.visible = can_resume
	visible = true
	get_tree().paused = true
	_first().grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _first() -> Button:
	return _resume if _resume.visible else _restart


func _leave() -> void:
	close()
	leave_pressed.emit()


## Clicking empty space drops the highlight, which would strand a controller.
func _input(event: InputEvent) -> void:
	if visible and (event is InputEventJoypadButton or event is InputEventJoypadMotion) and get_viewport().gui_get_focus_owner() == null:
		_first().grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _resume.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		# Handled here, or the race would see the same press and pause again.
		get_viewport().set_input_as_handled()
		close()
