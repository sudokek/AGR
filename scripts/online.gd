extends Control
## Multiplayer: get on the server, see who is there, and start.

const MENU_SCENE := "res://scenes/menu.tscn"
const FACE := 40
## Players in a column of the lobby.
const COLUMN := 8
const WAITING := Color(1.0, 0.75, 0.35)
const READY := Color(0.45, 1.0, 0.55)

var _first: Control
var _note: Label
var _name: LineEdit
## Whether the lobby is drawn, or the page before it.
var _shows_lobby := false
var _stale := false
## Looks for a newer version of the game, and gets it.
var _updater: Updater
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("menu")
	Net.changed.connect(_refresh)
	Net.closed.connect(_on_closed)
	if Net.is_on():
		_show_lobby()
	else:
		_show_door()


func _on_closed(_why: String) -> void:
	_show_door()


## Draws the lobby again, once however much changed in this frame.
func _refresh() -> void:
	if _stale:
		return
	_stale = true
	(func() -> void:
		_stale = false
		# The race may have begun by now.
		if is_inside_tree() and Net.is_on():
			_show_lobby()).call_deferred()


# --- Before the lobby ---

func _show_door() -> void:
	_shows_lobby = false
	_clear("MULTIPLAYER")
	_name = _field("Your name", Net.my_name(), Net.NAME_LENGTH)
	_name.text_changed.connect(Net.set_my_name)
	_name.text_submitted.connect(func(_text: String) -> void: _join())
	_first = MenuKit.button(_list, "Play online", _join)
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
	if Net.link or _updater:
		return
	if not Updater.is_wanted():
		_connect_now()
		return
	_note.text = "Looking for a newer version..."
	_updater = Updater.new()
	_updater.looked.connect(func(newer: String) -> void:
		if newer:
			_show_update()
		else:
			_drop_updater()
			_connect_now())
	add_child(_updater)
	_updater.look()


func _connect_now() -> void:
	_note.text = "Connecting..."
	Net.play()


func _drop_updater() -> void:
	if _updater:
		_updater.queue_free()
		_updater = null


# --- A newer version ---

func _show_update(problem := "") -> void:
	_clear("NEW VERSION")
	var about := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	var by_itself := problem == "" and _updater.can_fetch()
	about.text = "Version %s is out, and this is %s.\n%s" % [_updater.newest.version, Updater.version(), "Updating, so you can play online." if by_itself else "Download it to play online."]
	_list.add_child(about)
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.modulate = WAITING
	_note.text = problem
	_list.add_child(_note)
	if by_itself:
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(340, 14)
		_list.add_child(bar)
		var after := Hud._label(16, HORIZONTAL_ALIGNMENT_CENTER)
		after.text = "The game restarts by itself when it's done."
		_list.add_child(after)
		_first = MenuKit.button(_list, "Cancel", _back)
		for old in _updater.moved.get_connections() + _updater.failed.get_connections():
			old.signal.disconnect(old.callable)
		_updater.moved.connect(func(doing: String, share: float) -> void:
			_note.text = doing
			bar.value = share)
		_updater.failed.connect(func(why: String) -> void: _show_update(why))
		_updater.fetch()
	else:
		if problem:
			_first = MenuKit.button(_list, "Try again", _show_update)
		var page := MenuKit.button(_list, "Open the download page", func() -> void: OS.shell_open(Updater.PAGE))
		if not problem:
			_first = page
		MenuKit.button(_list, "Back", _back)
	_finish()


# --- In the lobby ---

func _show_lobby() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var had: String = focus.get_meta("id", "") if focus and _shows_lobby else ""
	_shows_lobby = true
	_clear("SERVER %d" % Net.number)
	var hint := Hud._label(18, HORIZONTAL_ALIGNMENT_CENTER)
	hint.text = "%d / %d players" % [Net.players.size(), Net.MOST_PLAYERS]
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
		for line: Array in [[player.name + ("  (host)" if id == Net.host else ""), 18, 1.0], [player.look.name + ("  -  ready" if player.ready else ""), 13, 1.0 if player.ready else 0.7]]:
			var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
			label.text = line[0]
			label.custom_minimum_size.x = 235
			label.modulate = Color(READY if player.ready and line[1] == 13 else Results.YOU if id == Net.me else Color.WHITE, line[2])
			both.add_child(label)
	if Net.can_host():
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
		_note.text = "On another version of this track, so they stay in the lobby: " + ", ".join(without.slice(0, 4)) + (" and %d more" % (without.size() - 4) if without.size() > 4 else "")
	elif not Net.can_host():
		_note.text = "Waiting for the host to start."
	elif Net.players.size() == 1:
		_note.text = "Nobody else is here yet."
	if Net.can_host() and not Net.race.is_empty():
		_first = MenuKit.button(_list, "End the race", Net.end_race)
		_first.set_meta("id", "end")
	elif Net.can_host():
		var others := ids.filter(func(id: int) -> bool: return id != Net.me).map(func(id: int) -> Dictionary: return Net.players[id])
		var ready_now := others.filter(func(player: Dictionary) -> bool: return player.ready).size()
		_first = MenuKit.button(_list, "Start race" if ready_now == others.size() else "Start without waiting (%d of %d ready)" % [ready_now, others.size()], Net.start_race)
		_first.set_meta("id", "start")
	else:
		_first = MenuKit.button(_list, "Not ready after all" if Net.is_ready else "Ready", func() -> void: Net.set_ready(not Net.is_ready))
		_first.set_meta("id", "ready")
	var leave := MenuKit.button(_list, "Leave the server", _back)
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
	if not ChatBox.typing:
		to.grab_focus()


func _back() -> void:
	if _updater and _updater.swapping:
		return
	if _updater and _updater.newest and $Center/List/Title.text == "NEW VERSION":
		_drop_updater()
		_show_door()
	elif Net.link:
		Net.leave()
		_show_door()
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _first)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
