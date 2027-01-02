class_name WeeklyCard
extends Button
## The track of the week in Time Trial: its name, its planet and world, the ship everybody
## flies, how long it is still there, and its three fastest. Those come from the server, and
## without it there are none.

signal picked(path: String)

const SIZE := Vector2(1092, 84)
const GLOBE := 74.0
const GLOBE_AT := 32.0
const GOLD := Color(1.0, 0.78, 0.3)
const SOFT := Color(1, 1, 1, 0.55)
## Where the text and the times start.
const TEXT_AT := 120.0
const SHIP_AT := 470.0
const TIMES_AT := 760.0
const PLACES := 3
## Seconds before it asks the server, as the player may be on the way to somewhere else.
const WAIT := 0.3

var _map := {}
var _link: NetLink
var _ask_in := WAIT
var _left: Label


func _init() -> void:
	custom_minimum_size = SIZE
	MenuLook.dress(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(func() -> void:
		if _map:
			picked.emit(_map.path))


func _ready() -> void:
	_map = Weekly.current()
	if _map:
		_fill()
	else:
		_say("TRACK OF THE WEEK", 13, Vector2(TEXT_AT, 10), GOLD)
		_say("Getting it ready...", 22, Vector2(TEXT_AT, 32), SOFT)


func _exit_tree() -> void:
	if _link:
		_link.close()


func _process(delta: float) -> void:
	if _map.is_empty():
		_map = Weekly.current()
		if _map:
			_clear()
			_fill()
		elif Weekly.is_missing():
			hide()
		return
	_left.text = Weekly.time_left()
	if _link:
		_link.poll(delta)
	elif _ask_in > 0.0:
		_ask_in -= delta
		if _ask_in <= 0.0:
			_ask()


func _fill() -> void:
	var globe := MapList.globe(_map.planet)
	globe.position = Vector2(GLOBE_AT, (SIZE.y - GLOBE) / 2.0)
	globe.size = Vector2(GLOBE, GLOBE)
	add_child(globe)
	_say("TRACK OF THE WEEK", 13, Vector2(TEXT_AT, 8), GOLD)
	_say(_map.name, 24, Vector2(TEXT_AT, 24), Color.WHITE)
	_say("%s, %s" % [_map.planet, _map.world], 13, Vector2(TEXT_AT, 57), SOFT)
	_left = _say("", 13, Vector2(SHIP_AT, 8), GOLD)
	_say(Fleet.all()[_map.ship].name, 20, Vector2(SHIP_AT, 27), Color.WHITE)
	_say("The ship everybody flies", 13, Vector2(SHIP_AT, 57), SOFT)


func _clear() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()


func _say(text_of_it: String, font_size: int, at: Vector2, color: Color) -> Label:
	var label := Hud._label(font_size, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = text_of_it
	label.position = at
	label.modulate = color
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## Whoever can't reach the server sees no times and no word about it.
func _ask() -> void:
	var server := Net.address()
	if server.is_empty():
		return
	_link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_link.closed.connect(func(_why: String) -> void: _link = null)
	_link.topped.connect(func(runs: Array) -> void:
		_link = null
		_show_times(runs))
	_link.ask_top(Ghost.KINDS[Racers.three_laps][2], _map.id, TrackLayout.load_file(_map.path).shape())


func _show_times(runs: Array) -> void:
	if runs.is_empty():
		_say("Nobody has sent in a time yet", 15, Vector2(TIMES_AT, 30), SOFT)
	for i in mini(runs.size(), PLACES):
		var y := 6.0 + 24.0 * i
		_say(str(i + 1), 16, Vector2(TIMES_AT, y), GOLD)
		_say(Hud.format_time(float(runs[i].get("time", 0.0))), 16, Vector2(TIMES_AT + 28.0, y), Color.WHITE)
		var who := _say(str(runs[i].get("by", "")), 16, Vector2(TIMES_AT + 130.0, y), SOFT)
		who.clip_text = true
		who.size.x = SIZE.x - TIMES_AT - 140.0
