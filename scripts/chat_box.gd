class_name ChatBox
extends CanvasLayer
## What is said on the server, in the lower left corner of the lobby and of a race. T
## opens a line to type in, and so does / for a command. What a command does is up to
## the server, which knows who may use it.

const WIDTH := 330.0
const HEIGHT := 340.0
const SIDE := 20.0
## How high it is while something lies under it.
const LIFTED := 170.0
## Clear of the controls, while the race screen shows those.
const OVER_HINTS := 130.0
const LONGEST := 200
const KEPT := 200
## Seconds a line shows in a race while nobody types.
const SHOWN := 12.0
const SERVER := Color(1.0, 0.75, 0.35)
const OTHERS := Color(0.55, 0.85, 1.0)
const NOTE := Color(0.72, 0.78, 0.85)

## Whether the player is typing, so that the ship and the menus leave the keys alone.
static var typing := false

## What lies along the bottom of the screen takes this much of it.
var over := 0.0
## By line: {who, color, text, at}.
var _lines: Array[Dictionary] = []
var _from := 0
var _box := VBoxContainer.new()
var _shade := ColorRect.new()
var _log := RichTextLabel.new()
var _field := LineEdit.new()
var _hint := Hud._label(16, HORIZONTAL_ALIGNMENT_LEFT)
## What had the highlight before the player began to type.
var _before: Control


func _ready() -> void:
	layer = 12
	add_child(_shade)
	_shade.color = Color(0, 0, 0, 0.55)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.custom_minimum_size.x = WIDTH
	_box.offset_left = SIDE
	_log.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	_log.scroll_following = true
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_log.add_theme_font_size_override("normal_font_size", 16)
	_log.add_theme_constant_override("outline_size", 6)
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_box.add_child(_log)
	_field.max_length = LONGEST
	_field.placeholder_text = "Say something, or /help"
	_field.keep_editing_on_text_submit = true
	for side: String in ["left", "right", "top", "bottom"]:
		_field.set("focus_neighbor_" + side, NodePath("."))
	_field.focus_next = NodePath(".")
	_field.focus_previous = NodePath(".")
	_field.text_submitted.connect(_send)
	_field.focus_exited.connect(_close.bind(false))
	_box.add_child(_field)
	_hint.modulate.a = 0.7
	_box.add_child(_hint)
	_field.hide()
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	typing = false


## `from` is a player's number, or 0 for whoever runs the server.
func hear(from: int, text: String) -> void:
	var who: String = "SERVER" if from == 0 else Net.players[from].name if Net.players.has(from) else "?"
	_add(who, SERVER if from == 0 else Results.YOU if from == Net.me else OTHERS, text)


## Something nobody said: the answer to a command, or that somebody was sent away.
func note(text: String) -> void:
	_add("", NOTE, text)


func _add(who: String, color: Color, text: String) -> void:
	_lines.append({"who": who, "color": color, "text": text, "at": Time.get_ticks_msec()})
	if _lines.size() > KEPT:
		_lines.pop_front()
	_draw_lines()


func _draw_lines() -> void:
	_log.clear()
	_from = _first_shown()
	for i in range(_from, _lines.size()):
		var line := _lines[i]
		if i > _from:
			_log.newline()
		if line.who:
			_log.push_color(line.color)
			_log.add_text(line.who + ": ")
			_log.pop()
			_log.add_text(line.text)
		else:
			_log.push_color(line.color)
			_log.add_text(line.text)
			_log.pop()


## In a race old lines go away, unless the player is typing.
func _first_shown() -> int:
	if typing or not Net.racing:
		return 0
	var now := Time.get_ticks_msec()
	var first := _lines.size()
	while first > 0 and now - _lines[first - 1].at < SHOWN * 1000.0:
		first -= 1
	return first


func _process(_delta: float) -> void:
	if _first_shown() != _from:
		_draw_lines()
	_hint.visible = not typing and not Net.racing
	_box.offset_bottom = -OVER_HINTS if Net.racing and Settings.of("hints") else -maxf(over, SIDE)
	_log.custom_minimum_size.y = LIFTED if over > 0.0 and not Net.racing else HEIGHT
	# It takes the height it needs, upwards.
	_box.offset_top = _box.offset_bottom
	_hint.text = "[%s]  Chat and commands" % Settings.key_name("chat")
	_shade.visible = typing
	_shade.position = _box.position - Vector2.ONE * 8.0
	_shade.size = _box.size + Vector2.ONE * 16.0


func _open(text: String) -> void:
	_before = get_viewport().gui_get_focus_owner()
	typing = true
	_log.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.show()
	_field.text = text
	_field.grab_focus()
	_field.edit()
	_field.caret_column = text.length()
	_draw_lines()


## `back` puts the highlight where it was.
func _close(back := true) -> void:
	if not typing:
		return
	typing = false
	var before := _before
	_before = null
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.hide()
	if back and is_instance_valid(before) and before.is_visible_in_tree():
		before.grab_focus()
	elif back and not Net.racing:
		# The lobby was drawn again meanwhile. Now it can have the highlight back.
		Net.changed.emit()
	_draw_lines()


## In a race the player wants to get on. In the lobby there may be more to say.
func _send(text: String) -> void:
	text = text.strip_edges()
	_field.clear()
	if text:
		Net.chat(text)
	if text == "" or Net.racing:
		_close()


func _input(event: InputEvent) -> void:
	if typing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _unhandled_key_input(event: InputEvent) -> void:
	if typing or AskBox.showing or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("chat"):
		_open("")
	elif event is InputEventKey and event.unicode == 47:
		_open("/")
	else:
		return
	get_viewport().set_input_as_handled()
