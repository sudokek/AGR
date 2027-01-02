class_name ReplayBar
extends CanvasLayer
## What there is to press while a replay plays: the time as a line to drag along, play, back and
## forward, the speed, the camera and the ship, with who that is over it. It goes away while
## nobody touches anything, so that only the race is left.

const JUMP := 5.0
const FAR := 15.0
## Seconds until it goes.
const STAYS := 3.5
const EDGE := 40

var screen: ReplayScreen
var _root := Control.new()
var _line := Control.new()
var _clock := Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT)
var _who := Hud._label(30, HORIZONTAL_ALIGNMENT_LEFT)
var _how := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
var _play: Button
var _speed: Button
var _view: Button
var _star: Button
var _left := STAYS
var _drags := false


func _ready() -> void:
	layer = 5
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top)
	_who.add_theme_font_override("font", MenuLook.LETTERS)
	top.position = Vector2(EDGE, EDGE * 0.6)
	top.add_child(_who)
	top.add_child(_how)
	var low := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = MenuFold.DARK
	back.set_content_margin_all(16)
	low.add_theme_stylebox_override("panel", back)
	_root.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	low.add_child(list)
	var first := HBoxContainer.new()
	first.add_theme_constant_override("separation", 16)
	list.add_child(first)
	_line.custom_minimum_size.y = 26
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.focus_mode = Control.FOCUS_ALL
	_line.draw.connect(_draw_line)
	_line.gui_input.connect(_on_line)
	first.add_child(_line)
	_clock.custom_minimum_size.x = 170
	first.add_child(_clock)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	_button(row, "- %d s" % FAR, 90, func() -> void: screen.go_to(screen.time - FAR))
	_play = _button(row, "", 120, func() -> void: screen.play(not screen.is_playing))
	_button(row, "+ %d s" % FAR, 90, func() -> void: screen.go_to(screen.time + FAR))
	_speed = _button(row, "", 130, func() -> void: screen.pace = posmod(screen.pace + 1, ReplayScreen.SPEEDS.size()))
	_view = _button(row, "", 250, func() -> void: screen.change_view(1))
	_button(row, "<", 44, func() -> void: screen.change_star(-1))
	_star = _button(row, "", 260, func() -> void: screen.change_star(1))
	_button(row, ">", 44, func() -> void: screen.change_star(1))
	_button(row, "Leave", 110, screen.leave)
	_line.grab_focus()


func _button(row: Node, text: String, wide: float, pressed: Callable) -> Button:
	var made := MenuKit.button(row, text, pressed)
	made.custom_minimum_size = Vector2(wide, 44)
	made.clip_text = true
	made.tighten()
	return made


func _process(delta: float) -> void:
	_left = STAYS if not screen.is_playing or _drags else _left - delta
	_root.modulate.a = move_toward(_root.modulate.a, 1.0 if _left > 0.0 else 0.0, delta * 4.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _left > 0.0 else Input.MOUSE_MODE_HIDDEN
	var k := screen.star
	var words: Array[String] = [str(screen.about.get("map", screen.track.layout.track_name))]
	if screen.about.ships.size() > 1:
		words.append("%d of %d" % [screen.order().find(k) + 1, screen.about.ships.size()])
	if screen.about.get("kind") != "best lap":
		words.append("Lap %d/%d" % [mini(screen.lap_of(k), Racers.LAPS), Racers.LAPS])
	else:
		words.append("Lap %d" % screen.lap_of(k))
	words.append(_speed_of(screen.speed_shown()))
	_who.text = screen.name_of(k)
	_how.text = "     ".join(words)
	_play.text = "Pause" if screen.is_playing else "Play"
	_speed.text = "Speed %sx" % str(ReplayScreen.SPEEDS[screen.pace]).trim_suffix(".0")
	_view.text = "Camera: " + ReplayScreen.CAMERAS[screen.view]
	_star.text = screen.name_of(k)
	_clock.text = "%s / %s" % [_short(screen.time), _short(screen.long)]
	_line.queue_redraw()


static func _short(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


static func _speed_of(kmh: float) -> String:
	return "%d mph" % roundi(kmh * 0.621371) if Settings.of("units") == "mph" else "%d km/h" % roundi(kmh)


func _draw_line() -> void:
	var wide := _line.size.x
	var middle := _line.size.y * 0.5
	var at := wide * screen.time / maxf(screen.long, 0.001)
	var on := _line.get_canvas_item()
	var high := 10.0
	MenuLook.face(on, MenuLook.leaning(Rect2(0, middle - high * 0.5, wide, high)), Color(1, 1, 1, 0.2))
	if at > high:
		MenuLook.face(on, MenuLook.leaning(Rect2(0, middle - high * 0.5, at, high)), MenuLook.AMBER[1])
	var knob := Vector2(15, 26) if _line.has_focus() else Vector2(11, 20)
	MenuLook.face(on, MenuLook.leaning(Rect2(Vector2(at, middle) - knob * 0.5, knob)), Color.WHITE)


func _on_line(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_drags = click.pressed
	if _drags and (click or event is InputEventMouseMotion):
		screen.go_to(clampf((event as InputEventMouse).position.x / _line.size.x, 0.0, 1.0) * screen.long)
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		screen.go_to(screen.time + (JUMP if event.is_action_pressed("ui_right", true) else -JUMP))
		_line.accept_event()
	elif event.is_action_pressed("ui_accept"):
		screen.play(not screen.is_playing)
		_line.accept_event()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and absf(event.axis_value) < 0.3:
		return
	if event is InputEventMouseMotion and event.relative.length() < 2.0:
		return
	_left = STAYS
	MenuKit.rescue(event, self, _line)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		screen.leave()
	elif event.is_action_pressed("change_view"):
		screen.change_view(1)
	elif event.is_action_pressed("airbrake_left"):
		screen.change_star(-1)
	elif event.is_action_pressed("airbrake_right"):
		screen.change_star(1)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
