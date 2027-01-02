class_name PauseMenu
extends CanvasLayer
## Pauses the race with Resume, Restart, Pick ghost, Settings and Leave. Also shown, without
## Resume, when the ship is destroyed.

signal restart_pressed
signal leave_pressed
signal start_pressed
signal ghost_picked(path: String)

## How dark the race gets behind the menu, and behind the settings with their small print.
const SHADE := 0.45
const SETTINGS_SHADE := 0.6

## How wide its strips are, how large what it says over them is, and how far down that is.
const WIDE := 430.0
const TITLE := 100
const DOWN := 190.0

var _shade := ColorRect.new()
var _fold := MenuFold.new()
var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_LEFT)
var _resume := StripButton.new()
var _start := StripButton.new()
var _restart := StripButton.new()
var _settings := StripButton.new()
var _pick := StripButton.new()
var _center := MarginContainer.new()
var _list := VBoxContainer.new()
## Whether the host can start the race without waiting for the others.
var can_start := false
## Whether the race may be started again. In a cup it may not.
var can_restart := true
## The Settings screen, while it is open.
var _screen: SettingsMenu
## The list of ghosts, while that is open, and what it is for: track, three laps, version.
var _ghosts: MarginContainer
var _trial := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	_shade.color = Color(0, 0, 0, SHADE)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fold)
	_fold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := _list
	_put(_center, list)
	MenuLook.title(_title, TITLE)
	list.add_child(_title)
	var leave := StripButton.new()
	for entry in [[_resume, "Resume", close], [_start, "Start now", _start_now], [_restart, "Restart", restart_pressed.emit], [_pick, "Pick ghost", _open_ghosts], [_settings, "Settings", _open_settings], [leave, "Back to the editor" if TrackLayout.from_editor else "Leave race", _leave]]:
		var button: Button = entry[0]
		button.text = entry[1]
		button.custom_minimum_size = Vector2(WIDE, 48)
		button.pressed.connect(entry[2])
		list.add_child(button)
	var hints := ButtonHints.new()
	hints.hints = [["select", "Select"]]
	list.add_child(hints)


## A page on the left, which begins as far down as those of the main menu.
func _put(box: MarginContainer, list: VBoxContainer) -> void:
	list.add_theme_constant_override("separation", 9)
	list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(list)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for changed: Signal in [list.minimum_size_changed, box.resized]:
		changed.connect(_settle.bind(box, list))


func _settle(box: MarginContainer, list: VBoxContainer) -> void:
	if not box.is_visible_in_tree():
		return
	_fold.go_to(MenuLook.put(box, list, DOWN))


func open(title: String, can_resume: bool) -> void:
	_title.text = title
	_resume.visible = can_resume
	# With other people in the race it can't stop, or start again.
	_restart.visible = not Net.racing and can_restart
	_start.visible = can_start
	_pick.visible = _trial != []
	visible = true
	get_tree().paused = not Net.racing
	_first().grab_focus()
	_settle(_center, _list)
	MenuLook.come_in(_list)


func close() -> void:
	_close_settings()
	_close_ghosts()
	visible = false
	get_tree().paused = false


func _start_now() -> void:
	close()
	start_pressed.emit()


func _first() -> Button:
	return _start if _start.visible else _resume if _resume.visible else _restart if _restart.visible else _settings


## The same screen as from the main menu, over the race.
func _open_settings() -> void:
	_screen = load("res://scenes/settings.tscn").instantiate()
	_screen.in_race = true
	_screen.closed.connect(_close_settings)
	_center.hide()
	_fold.hide()
	_shade.color.a = SETTINGS_SHADE
	add_child(_screen)


func _close_settings() -> void:
	if _screen == null:
		return
	remove_child(_screen)
	_screen.queue_free()
	_screen = null
	_center.show()
	_fold.show()
	_settle(_center, _list)
	_shade.color.a = SHADE
	_settings.grab_focus()


## In a time trial there are ghosts to pick from.
func offer_ghosts(track: String, three: bool, shape: String) -> void:
	_trial = [track, three, shape]


func _open_ghosts() -> void:
	_ghosts = MarginContainer.new()
	var list := VBoxContainer.new()
	var title := Hud._label(56, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = "PICK GHOST"
	MenuLook.title(title)
	list.add_child(title)
	var page := GhostPage.new(_trial[0], _trial[1], false, _trial[2])
	page.picked.connect(ghost_picked.emit)
	list.add_child(page)
	var back := MenuKit.button(list, "Back", _close_ghosts)
	_center.hide()
	_shade.color.a = SETTINGS_SHADE
	_put(_ghosts, list)
	_settle(_ghosts, list)
	MenuLook.come_in(list)
	var first := page.first()
	(first if first else back).grab_focus()


func _close_ghosts() -> void:
	if _ghosts == null:
		return
	remove_child(_ghosts)
	_ghosts.queue_free()
	_ghosts = null
	_center.show()
	_settle(_center, _list)
	_shade.color.a = SHADE
	_pick.grab_focus()


func _leave() -> void:
	close()
	leave_pressed.emit()


## Clicking empty space drops the highlight, which would strand a controller.
func _input(event: InputEvent) -> void:
	if visible and _screen == null and not AskBox.showing and (event is InputEventJoypadButton or event is InputEventJoypadMotion) and get_viewport().gui_get_focus_owner() == null:
		(_ghosts.find_next_valid_focus() if _ghosts else _first()).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _ghosts and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_close_ghosts()
		return
	if visible and _screen == null and _resume.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		# Handled here, or the race would see the same press and pause again.
		get_viewport().set_input_as_handled()
		close()
