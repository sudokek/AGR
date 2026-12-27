extends Control
## Multiplayer: get on the server, see who is there, and start.

const MENU_SCENE := "res://scenes/menu.tscn"
const FACE := 40
## Players in a column of the lobby.
const COLUMN := 8
## Up to this many below each other there is room to spare.
const ROOMY := 5
const GAP := 10
const WAITING := Color(1.0, 0.75, 0.35)
const READY := Color(0.45, 1.0, 0.55)
## Pressing Start this often starts without those who aren't ready, with at most so many
## seconds from one press to the next.
const FORCE_PRESSES := 3
const FORCE_WITHIN := 0.6

var _first: Control
var _note: Label
var _name: LineEdit
## Whether the lobby is drawn, or the page before it.
var _shows_lobby := false
var _stale := false
var _presses := 0
var _pressed_at := 0
## Looks for a newer version of the game, and gets it.
var _updater: Updater
## Out of the way in a corner of the lobby: whether hosts may send their own tracks.
var _custom: Button
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("menu")
	Net.changed.connect(_refresh)
	Net.closed.connect(_on_closed)
	if Net.is_on():
		_show_lobby()
	elif Updater.go_now:
		Updater.go_now = false
		_updater = Updater.new()
		add_child(_updater)
		_get_update()
	else:
		_show_door()
		_ask_after_refusal()


func _on_closed(_why: String) -> void:
	_show_door()
	_ask_after_refusal()


## The server only lets in the newest version, so the player is asked right away.
func _ask_after_refusal() -> void:
	if Net.needs_newest and Updater.is_wanted():
		_look(true)
	Net.needs_newest = false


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
	MenuKit.button(_list, "Garage", _to_garage)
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
	if Updater.is_wanted():
		_look(false)
	else:
		_connect_now()


## Goes online if there is no newer version. Not if that is what the server just refused.
func _look(was_refused: bool) -> void:
	var before := _note.text
	_note.text = "Looking for a newer version..."
	_updater = Updater.new()
	_updater.looked.connect(func(newer: String) -> void:
		if newer or was_refused and Updater.is_changed():
			_show_update()
			return
		_drop_updater()
		if was_refused:
			_note.text = before
		else:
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

## Asks first. Without it there is no going online, as only the same version can race.
func _show_update(problem := "") -> void:
	var odd := PackedStringArray() if Updater.newer() else Updater.strangers(Updater.home())
	if odd:
		# Those might be something the player wants to keep, so that is up to them.
		_start_update_page("%s%s\nTo play online, take them out of its folder." % [", ".join(odd.slice(0, 3)), " and %d more" % (odd.size() - 3) if odd.size() > 3 else ""], "These files aren't part of the game:\n")
		_first = MenuKit.button(_list, "Back", _back)
		_finish()
		return
	_start_update_page("You need it to play online." if Updater.newer() else "To play online, they have to be like in version %s again." % Updater.version())
	_note.text = problem
	if problem or _updater.can_fetch():
		_first = MenuKit.button(_list, "Try again" if problem else "Update now" if Updater.newer() else "Put them back", _get_update)
	if problem or _first == null:
		var page := MenuKit.button(_list, "Open the download page", func() -> void: OS.shell_open(Updater.PAGE))
		if _first == null:
			_first = page
	MenuKit.button(_list, "Not now", _back)
	_finish()


func _start_update_page(more: String, changed := "Some files of this game were changed.\n") -> void:
	_clear("NEW VERSION" if Updater.newer() else "CHANGED FILES")
	var about := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	about.text = ("Version %s is out, and this is %s.\n" % [Updater.newer(), Updater.version()] if Updater.newer() else changed) + more
	_list.add_child(about)
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.modulate = WAITING
	_list.add_child(_note)


func _get_update() -> void:
	if not _updater.can_fetch():
		_show_update("It can't be put in place by itself here.")
		return
	_start_update_page("The game restarts by itself when it's done.")
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(340, 14)
	_list.add_child(bar)
	_first = MenuKit.button(_list, "Cancel", _back)
	for old in _updater.moved.get_connections() + _updater.failed.get_connections():
		old.signal.disconnect(old.callable)
	_updater.moved.connect(func(doing: String, share: float) -> void:
		_note.text = doing
		bar.value = share)
	_updater.failed.connect(func(why: String) -> void: _show_update(why))
	_updater.fetch()
	_finish()


# --- In the lobby ---

func _show_lobby() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var had: String = focus.get_meta("id", "") if focus and _shows_lobby else ""
	_shows_lobby = true
	# The lobby has no heading: the players are what it shows.
	_clear("")
	var hint := Hud._label(18, HORIZONTAL_ALIGNMENT_CENTER)
	hint.text = "%d / %d players" % [Net.players.size(), Net.MOST_PLAYERS]
	_list.add_child(hint)
	var table := GridContainer.new()
	var ids := Net.players.keys()
	ids.sort()
	table.columns = ceili(ids.size() / float(COLUMN))
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table.add_theme_constant_override("h_separation", 20)
	# With this many below each other the page is only just as high as the screen.
	var is_full := ceili(ids.size() / float(table.columns)) > ROOMY
	table.add_theme_constant_override("v_separation", 0 if is_full else 3)
	_list.add_theme_constant_override("separation", 3 if is_full else GAP)
	_list.add_child(table)
	for id: int in ids:
		var player: Dictionary = Net.players[id]
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 10)
		table.add_child(cell)
		var face := Portraits.frame(FACE)
		face.texture = Portraits.in_ship(player.look)
		cell.add_child(face)
		var both := VBoxContainer.new()
		both.add_theme_constant_override("separation", -4)
		cell.add_child(both)
		for line: Array in [["%s  %s%s" % [ShipBuild.plate(player.number), player.name, "  (host)" if id == Net.host else ""], 18, 1.0], [player.look.name + ("  -  ready" if player.ready else "") + ("" if player.takes else "  -  no custom tracks"), 13, 1.0 if player.ready else 0.7]]:
			var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
			label.text = line[0]
			label.custom_minimum_size.x = 235
			label.modulate = Color(READY if player.ready and line[1] == 13 else Results.YOU if id == Net.me else Color.WHITE, line[2])
			both.add_child(label)
	if Net.can_host():
		var tracks := Net.tracks()
		_row("Track", _track(), func(by: int) -> void:
			var at := tracks.find_custom(func(track: Array) -> bool: return track[0] == Net.settings.track)
			Net.change("track", tracks[posmod(at + by, tracks.size())][0]))
		_row("Add bots", "On" if Net.settings.bots else "Off", func(_by: int) -> void:
			Net.change("bots", not Net.settings.bots))
		_row("Sync music", "On" if Net.syncs_music() else "Off", func(_by: int) -> void:
			Net.set_syncs_music(not Net.syncs_music()))
		if Net.music_from():
			var songs := [""] + Music.LISTS.race.map(func(song: Array) -> String: return song[0])
			var picked := Music.name_of("race", Net.settings.song)
			_row("Song", picked if picked else "Random", func(by: int) -> void:
				Net.change("song", songs[posmod(songs.find(Net.settings.song) + by, songs.size())]))
		var levels := Racers.LEVELS.keys()
		if Net.settings.bots:
			_row("Bot difficulty", str(Net.settings.difficulty).capitalize(), func(by: int) -> void:
				Net.change("difficulty", levels[posmod(levels.find(Net.settings.difficulty) + by, levels.size())]))
		_row("Ships past +5 and -5", "Allowed" if Net.settings.get("wild", false) else "Not allowed", func(_by: int) -> void:
			Net.change("wild", not Net.settings.get("wild", false)))
	else:
		var plan := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
		plan.text = "%s, %d laps, %s bots" % [_track(), Racers.LAPS, Net.settings.difficulty if Net.settings.bots else "no"]
		if Net.settings.get("wild", false):
			plan.text += ", ships past +5 and -5 allowed"
		_list.add_child(plan)
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.modulate = WAITING
	_list.add_child(_note)
	var without := Net.without_track()
	if not Net.race.is_empty():
		_note.text = "The others are still racing."
	elif not without.is_empty():
		var off := without.filter(func(player: Dictionary) -> bool: return not player.takes)
		var names := (off if off else without).map(func(player: Dictionary) -> String: return player.name)
		_note.text = ("Custom tracks are off, so they stay in the lobby: " if off else "The track is on its way to ") + ", ".join(names.slice(0, 4)) + (" and %d more" % (names.size() - 4) if names.size() > 4 else "")
	elif not Net.can_host():
		_note.text = "Waiting for the host to start."
	elif Net.players.size() == 1:
		_note.text = "Nobody else is here yet."
	if Net.can_host() and not Net.race.is_empty():
		_first = MenuKit.button(_list, "End the race", Net.end_race)
		_first.set_meta("id", "end")
	else:
		_first = MenuKit.button(_list, "Not ready after all" if Net.is_ready else "Ready", func() -> void: Net.set_ready(not Net.is_ready))
		_first.set_meta("id", "ready")
	if Net.can_host() and Net.race.is_empty():
		var ready_now := Net.players.values().filter(func(player: Dictionary) -> bool: return player.ready).size()
		var start := MenuKit.button(_list, "Start race" if _all_ready() else "Start race (%d of %d ready)" % [ready_now, Net.players.size()], _press_start)
		start.set_meta("id", "start")
	if Net.can_claim():
		var claim := MenuKit.button(_list, "Claim host", Net.claim_host)
		claim.set_meta("id", "claim")
	# Side by side, as the page is only just as high as the screen when the server is full.
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 8)
	_list.add_child(both)
	var garage := MenuKit.button(both, "Garage", _to_garage)
	garage.set_meta("id", "garage")
	var leave := MenuKit.button(both, "Leave the server", _back)
	leave.set_meta("id", "leave")
	for button: Button in [garage, leave]:
		button.custom_minimum_size.x = 120
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom = MenuKit.small_button(self, "Custom tracks from hosts: %s" % ("on" if Net.takes_tracks() else "off"), func() -> void: Net.set_takes_tracks(not Net.takes_tracks()))
	_custom.set_meta("id", "custom")
	_custom.modulate.a = 0.7
	_custom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_finish(had)


## Nobody has to wait for themselves.
func _all_ready() -> bool:
	return Net.players.size() == 1 or Net.players.values().all(func(player: Dictionary) -> bool: return player.ready)


## Everybody has to be ready, unless it is pressed three times in a row.
func _press_start() -> void:
	var now := Time.get_ticks_msec()
	_presses = _presses + 1 if now - _pressed_at < FORCE_WITHIN * 1000.0 else 1
	_pressed_at = now
	if _all_ready() or _presses >= FORCE_PRESSES:
		_presses = 0
		Net.start_race()
	else:
		_note.text = "Not everybody is ready. Press Start 3 times quickly to start anyway."


## What the track is called where it was picked.
func _track() -> String:
	return Net.settings.name if Net.settings.get("name") else Net.name_of_track(Net.settings.track)


func _row(title: String, value: String, stepped: Callable) -> void:
	var row := PickRow.new(title, 170.0)
	row.value.text = value
	row.hold_step = PickRow.SLOW_STEP
	row.value.set_meta("id", title)
	row.stepped.connect(stepped)
	_list.add_child(row)


# --- Both ---

func _clear(title: String) -> void:
	_first = null
	if _custom:
		remove_child(_custom)
		_custom.queue_free()
		_custom = null
	for old in _list.get_children():
		if old.name != "Title":
			_list.remove_child(old)
			old.queue_free()
	$Center/List/Title.text = title
	$Center/List/Title.visible = title != ""
	_list.add_theme_constant_override("separation", GAP)


## The highlight goes back to where it was before the page was drawn again.
func _finish(had := "") -> void:
	var line := ButtonHints.new()
	line.hints = [["select", "Select"], ["back", "Back"]]
	_list.add_child(line)
	var to := _first
	if had:
		for button: Control in find_children("*", "Button", true, false):
			if button.get_meta("id", "") == had:
				to = button
	if not ChatBox.typing:
		to.grab_focus()


## To the garage, and back here from it. Nobody is ready while they pick a ship.
func _to_garage() -> void:
	if Net.is_on() and Net.is_ready:
		Net.set_ready(false)
	Garage.back_to = Net.SCREEN
	get_tree().change_scene_to_file(Garage.SCENE)


func _back() -> void:
	if _updater and _updater.swapping:
		return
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
