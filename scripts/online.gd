extends Control
## Multiplayer: open a room or join one with its code, see who is there, and start.

const MENU_SCENE := "res://scenes/menu.tscn"
const FACE := 40
## Players in a column of the room.
const COLUMN := 8
const WAITING := Color(1.0, 0.75, 0.35)
const READY := Color(0.45, 1.0, 0.55)

var _first: Control
var _note: Label
var _name: LineEdit
var _code: LineEdit
## Whether the room is drawn, or the page before it.
var _shows_room := false
var _stale := false
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("menu")
	Net.changed.connect(_refresh)
	Net.closed.connect(_on_closed)
	if Net.in_room():
		_show_room()
	else:
		_show_door()


func _on_closed(_why: String) -> void:
	_show_door()


## Draws the room again, once however much changed in this frame.
func _refresh() -> void:
	if _stale:
		return
	_stale = true
	(func() -> void:
		_stale = false
		# The race may have begun by now.
		if is_inside_tree() and Net.in_room():
			_show_room()).call_deferred()


# --- Before the room ---

func _show_door() -> void:
	_shows_room = false
	_clear("MULTIPLAYER")
	_name = _field("Your name", Net.my_name(), Net.NAME_LENGTH)
	_name.text_changed.connect(Net.set_my_name)
	_first = MenuKit.button(_list, "Open a room", func() -> void:
		_wait_for("Opening a room...")
		Net.host_room())
	_code = _field("Room code", "", 4)
	_code.placeholder_text = "ABCD"
	_code.text_changed.connect(func(text: String) -> void:
		var at := _code.caret_column
		_code.text = text.to_upper()
		_code.caret_column = at)
	_code.text_submitted.connect(func(_text: String) -> void: _join())
	MenuKit.button(_list, "Join", _join)
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.text = Net.news
	Net.news = ""
	_note.modulate = WAITING
	_list.add_child(_note)
	MenuKit.button(_list, "Back", _back)
	_finish()


func _field(title: String, text: String, longest: int) -> LineEdit:
	var row := HBoxContainer.new()
	var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = title
	label.custom_minimum_size.x = 130
	row.add_child(label)
	var field := LineEdit.new()
	field.text = text
	field.max_length = longest
	field.custom_minimum_size = Vector2(210, 44)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	_list.add_child(row)
	return field


func _join() -> void:
	if _code.text.strip_edges().length() < 4:
		_note.text = "A room code has 4 letters."
		return
	_wait_for("Joining %s..." % _code.text)
	Net.join_room(_code.text)


func _wait_for(what: String) -> void:
	_note.text = what


# --- In the room ---

func _show_room() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var had: String = focus.get_meta("id", "") if focus and _shows_room else ""
	_shows_room = true
	_clear("ROOM  %s" % Net.code)
	var hint := Hud._label(18, HORIZONTAL_ALIGNMENT_CENTER)
	hint.text = "Friends join with this code.  %d / %d" % [Net.players.size(), Net.MOST_PLAYERS]
	_list.add_child(hint)
	var table := GridContainer.new()
	var ids := Net.players.keys()
	ids.sort()
	table.columns = ceili(ids.size() / float(COLUMN))
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table.add_theme_constant_override("h_separation", 20)
	table.add_theme_constant_override("v_separation", 3)
	_list.add_child(table)
	for id: int in ids:
		var player: Dictionary = Net.players[id]
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 10)
		table.add_child(cell)
		var face := Portraits.frame(FACE)
		face.texture = Portraits.of(player.look.ship)
		cell.add_child(face)
		var both := VBoxContainer.new()
		both.add_theme_constant_override("separation", -4)
		cell.add_child(both)
		for line: Array in [[player.name + ("  (host)" if id == Net.HOST else ""), 18, 1.0], [player.look.name + ("  -  ready" if player.ready else ""), 13, 1.0 if player.ready else 0.7]]:
			var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
			label.text = line[0]
			label.custom_minimum_size.x = 235
			label.modulate = Color(READY if player.ready and line[1] == 13 else Results.YOU if id == Net.me else Color.WHITE, line[2])
			both.add_child(label)
	if Net.is_host():
		var tracks := Net.tracks()
		_row("Track", Net.name_of_track(Net.settings.track), func(by: int) -> void:
			var at := tracks.find_custom(func(track: Array) -> bool: return track[0] == Net.settings.track)
			Net.change("track", tracks[posmod(at + by, tracks.size())][0]))
		_row("Add bots", "On" if Net.settings.bots else "Off", func(_by: int) -> void:
			Net.change("bots", not Net.settings.bots))
		var levels := Racers.LEVELS.keys()
		if Net.settings.bots:
			_row("Bot difficulty", str(Net.settings.difficulty).capitalize(), func(by: int) -> void:
				Net.change("difficulty", levels[posmod(levels.find(Net.settings.difficulty) + by, levels.size())]))
	else:
		var plan := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
		plan.text = "%s, %d laps, %s bots" % [Net.name_of_track(Net.settings.track), Racers.LAPS, Net.settings.difficulty if Net.settings.bots else "no"]
		_list.add_child(plan)
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.modulate = WAITING
	_list.add_child(_note)
	var without := Net.without_track()
	if not Net.race.is_empty():
		_note.text = "The others are still racing."
	elif not without.is_empty():
		_note.text = "On another version of this track, so they stay in the room: " + ", ".join(without.slice(0, 4)) + (" and %d more" % (without.size() - 4) if without.size() > 4 else "")
	elif not Net.is_host():
		_note.text = "Waiting for the host to start."
	elif Net.players.size() == 1:
		_note.text = "Nobody else is here yet."
	if Net.is_host():
		var others := ids.filter(func(id: int) -> bool: return id != Net.me).map(func(id: int) -> Dictionary: return Net.players[id])
		var ready_now := others.filter(func(player: Dictionary) -> bool: return player.ready).size()
		_first = MenuKit.button(_list, "Start race" if ready_now == others.size() else "Start without waiting (%d of %d ready)" % [ready_now, others.size()], Net.start_race)
		_first.set_meta("id", "start")
	else:
		_first = MenuKit.button(_list, "Not ready after all" if Net.is_ready else "Ready", func() -> void: Net.set_ready(not Net.is_ready))
		_first.set_meta("id", "ready")
	var leave := MenuKit.button(_list, "Leave the room", _back)
	leave.set_meta("id", "leave")
	_finish(had)


func _row(title: String, value: String, stepped: Callable) -> void:
	var row := PickRow.new(title, 170.0)
	row.value.text = value
	row.value.set_meta("id", title)
	row.stepped.connect(stepped)
	_list.add_child(row)


# --- Both ---

func _clear(title: String) -> void:
	_first = null
	for old in _list.get_children():
		if old.name != "Title":
			_list.remove_child(old)
			old.queue_free()
	$Center/List/Title.text = title


## The highlight goes back to where it was before the page was drawn again.
func _finish(had := "") -> void:
	var line := ButtonHints.new()
	line.hints = [["select", "Select"], ["back", "Back"]]
	_list.add_child(line)
	var to := _first
	if had:
		for button: Control in _list.find_children("*", "Button", true, false):
			if button.get_meta("id", "") == had:
				to = button
	to.grab_focus()


func _back() -> void:
	if Net.link:
		Net.leave()
		_show_door()
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _first)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
