extends Control
## Multiplayer: get on the server, see who is there, and start. The lists stand on the right,
## in front of the hall where everybody comes in, see Stage.

const MENU_SCENE := "res://scenes/menu.tscn"
const FACE := 40
const FACE_SMALL := 34
## Players in a column of the lobby.
const COLUMN := 8
const MOST_COLUMNS := 3
## Up to this many below each other there is room to spare.
const ROOMY := 5
const GAP := 10
## How wide the list is at least, how much of the screen it may take up, how far it stays off
## the edges, and what it leaves free under it for the button in the corner.
const WIDE := 440.0
## How high the game's name is over it, so that it is no wider.
const NAME := 62.0
const MOST_WIDE := 0.56
const EDGE := 28.0
const CORNER := 40.0
## What stays free under the large ship of ShipSelect, where the chat is.
const SHIPS_OVER_CHAT := 270.0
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
## Whether the player pressed Play, so that they go online once nothing newer is found.
var _joins := false
## Out of the way in a corner of the lobby: whether hosts may send their own tracks.
var _custom: Button
var _stage := Stage.new()
## Picking a ship out of all of them, or null while the lists are there.
var _ships: ShipSelect
## Changing one on the player's own pad, or null.
var _garage: GarageLobby
## Whether the player was ready before they went to pick a ship.
var _was_ready := false
## Whether they were asked for a ship on this server. Somebody who never picked one is, once.
static var _asked := false
## Whether the mouse was used last, as it also points at something while it isn't.
var _by_mouse := false
## How big the list was when it was last put in its place.
var _placed := Vector2.ZERO
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("garage")
	add_child(_stage)
	move_child(_stage, 0)
	_stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_place_list)
	$Center.theme = _bright_buttons()
	Net.changed.connect(_refresh)
	Net.closed.connect(_on_closed)
	if Net.is_on():
		_show_lobby()
	elif Updater.go_now:
		Updater.go_now = false
		if Updater.quiet:
			_updater = Updater.quiet
		else:
			_updater = Updater.new()
			add_child(_updater)
		_get_update()
	else:
		# From the menu there is never any news.
		var is_from_menu := Net.news == ""
		_show_door()
		_ask_after_refusal()
		if is_from_menu and Updater.is_wanted():
			_look(false)


func _on_closed(_why: String) -> void:
	if _garage:
		_garage.close()
	if _ships:
		_close_ships()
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
		if not is_inside_tree() or not Net.is_on():
			return
		if _garage or _ships:
			# The lists are drawn once the player is back.
			_stage.meet_all()
		else:
			_show_lobby()).call_deferred()


# --- Before the lobby ---

func _show_door() -> void:
	_shows_lobby = false
	_asked = false
	_joins = false
	_clear("MULTIPLAYER")
	_name = _field("Your name", Net.my_name(), Net.NAME_LENGTH)
	_name.text_changed.connect(Net.set_my_name)
	_name.text_submitted.connect(func(_text: String) -> void: _join())
	_first = MenuKit.button(_list, "Play online", _join)
	_add_note(Net.news)
	Net.news = ""
	MenuKit.button(_list, "Select your ship", _to_ships).set_meta("id", "ships")
	MenuKit.button(_list, "Back", _back)
	_finish()
	_stage.wait_alone()


## The line that says what is going on, however long that is.
func _add_note(text := "") -> void:
	_note = Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = text
	_note.modulate = WAITING
	_list.add_child(_note)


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
	_joins = true
	if Net.link or _updater:
		return
	if Updater.is_wanted():
		_look(false)
	else:
		_connect_now()


## Looks for a newer version, which everybody needs. If there is none and the player pressed Play,
## it goes online. Not if that is what the server just refused.
func _look(was_refused: bool) -> void:
	var before := _note.text
	_note.text = "Looking for a newer version..."
	_updater = Updater.new()
	_updater.looked.connect(func(newer: String) -> void:
		# Whoever is at the ships by now stays there. Play looks again.
		var is_away := _ships != null or _garage != null
		if not is_away and (newer or was_refused and Updater.is_changed()):
			_show_update()
			return
		_drop_updater()
		if _joins and not was_refused and not newer:
			_connect_now()
		else:
			_note.text = before)
	add_child(_updater)
	_updater.look()


func _connect_now() -> void:
	_note.text = "Connecting..."
	Net.play()


## The one that gets it by itself goes on doing that.
func _drop_updater() -> void:
	if not _updater:
		return
	if _updater == Updater.quiet:
		_updater.waits = true
		for own: Signal in [_updater.moved, _updater.failed]:
			for mine: Dictionary in own.get_connections():
				if mine.callable.get_object() == self:
					own.disconnect(mine.callable)
	else:
		_updater.queue_free()
	_updater = null


# --- A newer version ---

## Asks first. Without it there is no going online, as only the same version can race.
func _show_update(problem := "") -> void:
	if Updater.quiet and _updater != Updater.quiet:
		_drop_updater()
		_updater = Updater.quiet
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
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.text = ("Version %s is out, and this is %s.\n" % [Updater.newer(), Updater.version()] if Updater.newer() else changed) + more
	_list.add_child(about)
	_add_note()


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
	_updater.waits = false
	if _updater.is_ready:
		_updater.put_in()
	elif _updater != Updater.quiet or _updater.has_failed:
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
	table.columns = mini(ceili(ids.size() / float(COLUMN)), MOST_COLUMNS)
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# With this many below each other the page is only just as high as the screen.
	var rows := ceili(ids.size() / float(table.columns))
	var is_full := rows > ROOMY
	var is_packed := table.columns == MOST_COLUMNS
	table.add_theme_constant_override("h_separation", 6 if is_packed else 14)
	table.add_theme_constant_override("v_separation", 0 if is_full else 3)
	_list.add_theme_constant_override("separation", 3 if is_full else GAP)
	_list.add_child(table)
	for id: int in ids:
		var player: Dictionary = Net.players[id]
		# Picking somebody shows their ship.
		var cell := Button.new()
		cell.flat = true
		cell.set_meta("id", "player %d" % id)
		cell.set_meta("player", id)
		table.add_child(cell)
		var line_up := HBoxContainer.new()
		line_up.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line_up.add_theme_constant_override("separation", 10)
		cell.add_child(line_up)
		var face := Portraits.frame(FACE if rows <= COLUMN else FACE_SMALL)
		face.texture = Portraits.in_ship(player.look)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line_up.add_child(face)
		var both := VBoxContainer.new()
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_theme_constant_override("separation", -4)
		line_up.add_child(both)
		for line: Array in [["%s  %s%s" % [ShipBuild.plate(player.number), player.name, "  (host)" if id == Net.host else ""], 18, 1.0], [player.look.name + ("  -  ready" if player.ready else "") + ("" if player.takes else "  -  no custom tracks"), 13, 1.0 if player.ready else 0.7]]:
			var label := Hud._label(line[1] - (2 if is_packed else 0), HORIZONTAL_ALIGNMENT_LEFT)
			label.text = line[0]
			label.custom_minimum_size.x = 170 if is_packed else 235
			label.modulate = Color(READY if player.ready and line[1] == 13 else Results.YOU if id == Net.me else Color.WHITE, line[2])
			both.add_child(label)
		if Net.can_host() and id != Net.me and player.look.get("logos", []):
			var hidden: bool = id in Net.hidden_logos()
			var hide := Button.new()
			hide.text = "Show logos" if hidden else "Hide logos"
			hide.add_theme_font_size_override("font_size", 13)
			hide.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hide.set_meta("id", "logos %d" % id)
			hide.pressed.connect(func() -> void: Net.hide_logos(id, not hidden))
			line_up.add_child(hide)
		cell.custom_minimum_size = line_up.get_combined_minimum_size() + Vector2(8, 0)
		line_up.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		line_up.offset_left = 4
	if Net.can_host():
		var tracks := Net.tracks()
		var worlds := MapList.worlds()
		var here := MapList.world_at(worlds, Net.settings.track)
		var world := _row("World", "Custom", func(by: int) -> void:
			Net.change("track", worlds[posmod(maxi(here, 0) + by, worlds.size())].maps[0].id))
		if here >= 0:
			MapList.show_world(world, worlds[here])
		_row("Track", _track(), func(by: int) -> void:
			var at := tracks.find_custom(func(track: Array) -> bool: return track[0] == Net.settings.track)
			Net.change("track", tracks[posmod(at + by, tracks.size())][0]))
		_row("Add bots", "On" if Net.settings.bots else "Off", func(_by: int) -> void:
			Net.change("bots", not Net.settings.bots))
		_row("Hazards", "On" if Net.settings.get("hazards", true) else "Off", func(_by: int) -> void:
			Net.change("hazards", not Net.settings.get("hazards", true)))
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
		plan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plan.text = "%s, %d laps, %s bots" % [_track(), Racers.LAPS, Net.settings.difficulty if Net.settings.bots else "no"]
		if not Net.settings.get("hazards", true):
			plan.text += ", no hazards"
		if Net.settings.get("wild", false):
			plan.text += ", ships past +5 and -5 allowed"
		_list.add_child(plan)
	_add_note()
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
	var ships := MenuKit.button(both, "Select your ship", _to_ships)
	ships.set_meta("id", "ships")
	var leave := MenuKit.button(both, "Leave the server", _back)
	leave.set_meta("id", "leave")
	for button: Button in [ships, leave]:
		button.custom_minimum_size.x = 120
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom = MenuKit.small_button(self, "Custom tracks from hosts: %s" % ("on" if Net.takes_tracks() else "off"), func() -> void: Net.set_takes_tracks(not Net.takes_tracks()))
	_custom.set_meta("id", "custom")
	_custom.modulate.a = 0.7
	_custom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_finish(had)
	_stage.meet_all()
	if not _asked and Net.players.has(Net.me):
		_asked = true
		if GarageShips.last_used() == GarageShips.NEW:
			_to_ships()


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
		_stage.set_off()
		Net.start_race()
	else:
		_note.text = "Not everybody is ready. Press Start 3 times quickly to start anyway."


## What the track is called where it was picked.
func _track() -> String:
	return Net.settings.name if Net.settings.get("name") else Net.name_of_track(Net.settings.track)


func _row(title: String, value: String, stepped: Callable) -> PickRow:
	var row := PickRow.new(title, 170.0)
	row.value.text = value
	row.hold_step = PickRow.SLOW_STEP
	row.value.set_meta("id", title)
	row.stepped.connect(stepped)
	_list.add_child(row)
	return row


# --- Both ---

## The usual buttons are too dark to be seen in front of the dark behind the list.
static func _bright_buttons() -> Theme:
	var bright := Theme.new()
	for one: Array in [["Button", "normal", 0.1], ["Button", "hover", 0.2], ["Button", "pressed", 0.05], ["LineEdit", "normal", 0.1]]:
		var box: StyleBoxFlat = ThemeDB.get_default_theme().get_stylebox(one[1], one[0]).duplicate()
		box.bg_color = Color(0.75, 0.85, 1.0, one[2])
		bright.set_stylebox(one[1], one[0], box)
	return bright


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
	if title:
		GameName.over($Center/List/Title, NAME)
	_list.custom_minimum_size.x = WIDE
	_list.add_theme_constant_override("separation", GAP)


## The highlight goes back to where it was before the page was drawn again.
func _finish(had := "") -> void:
	var line := ButtonHints.new()
	line.hints = [["select", "Select"], ["back", "Back"]]
	_list.add_child(line)
	_highlight(had)
	_place_list()


## The button with this id, or the first one.
func _highlight(id: String) -> void:
	var to := _first
	if id:
		for button: Control in find_children("*", "Button", true, false):
			if button.get_meta("id", "") == id:
				to = button
	if not ChatBox.typing:
		to.grab_focus()


## On the right, as high as it is. Where that is too much for the screen it gets smaller.
func _place_list() -> void:
	var box: Control = $Center
	var under := CORNER if _shows_lobby else EDGE
	var whole := box.get_combined_minimum_size()
	for line in _list.get_children():
		if line is Label and line.autowrap_mode != TextServer.AUTOWRAP_OFF:
			# How high it is depends on how wide it is.
			line.size.x = maxf(whole.x, WIDE)
			line.update_minimum_size()
	whole = box.get_combined_minimum_size()
	_placed = whole
	var small := minf(minf(size.x * MOST_WIDE / whole.x, (size.y - EDGE * 0.5 - under) / whole.y), 1.0)
	box.size = whole
	box.scale = Vector2.ONE * small
	box.position = Vector2(size.x - EDGE - whole.x * small, clampf((size.y - whole.y * small) * 0.5, EDGE * 0.5, maxf(size.y - under - whole.y * small, EDGE * 0.5)))
	_stage.free = Rect2(0.0, 0.0, box.position.x - EDGE * 2.0, size.y)


## All ships over the hall. The lobby goes on meanwhile, without its lists. Nobody is ready while
## they pick a ship, and whoever has picked one is.
func _to_ships() -> void:
	_was_ready = Net.is_on() and Net.is_ready
	if _was_ready:
		Net.set_ready(false)
	_open_ships("")


func _open_ships(at: String) -> void:
	get_viewport().gui_release_focus()
	_show_lists(false)
	_ships = ShipSelect.new(at)
	_ships.under = SHIPS_OVER_CHAT
	if Net.is_on():
		_ships.pick_words = "Select and be ready"
	_ships.picked.connect(func(id: String) -> void:
		ShipBuild.fly(id)
		_tell_ship()
		_from_ships(true))
	_ships.left.connect(func() -> void: _from_ships(_was_ready))
	_ships.garage.connect(_to_garage)
	add_child(_ships)


func _close_ships() -> void:
	remove_child(_ships)
	_ships.queue_free()
	_ships = null
	_show_lists(true)


func _from_ships(is_ready: bool) -> void:
	_close_ships()
	if Net.is_on():
		if is_ready:
			Net.set_ready(true)
		# Much may have changed.
		_show_lobby()
		_highlight("start" if Net.can_host() and _all_ready() else "")
	else:
		_highlight("")


## To this ship on the player's own pad, or to a new one.
func _to_garage(id: String) -> void:
	_close_ships()
	get_viewport().gui_release_focus()
	_show_lists(false)
	_garage = GarageLobby.new()
	_garage.first = id
	_garage.make_new = id == GarageShips.NEW
	_garage.changed.connect(_tell_ship)
	_garage.done.connect(_from_garage)
	add_child(_garage)
	_stage.lend_pad(_garage)


func _from_garage() -> void:
	_garage = null
	_stage.take_back_pad()
	_open_ships(GarageShips.last_used())


func _show_lists(shown: bool) -> void:
	$Center.visible = shown
	if _custom:
		_custom.visible = shown


## The player picked another ship. The others see it right away.
func _tell_ship() -> void:
	if Net.is_on():
		Net.tell_look()
	else:
		_stage.wait_alone()


func _back() -> void:
	if _updater and _updater.swapping:
		return
	if Net.link:
		Net.leave()
		_show_door()
	else:
		_drop_updater()
		Loader.go(MENU_SCENE)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_by_mouse = true
	elif event.is_pressed():
		_by_mouse = false
	if _garage == null and _ships == null:
		MenuKit.rescue(event, self, _first)


func _process(_delta: float) -> void:
	_stage.watched = _picked()
	# Some lines only know how high they are once they have been drawn.
	if not _placed.is_equal_approx($Center.get_combined_minimum_size()):
		_place_list()


## Whose row is lit up or under the mouse, or -1.
func _picked() -> int:
	for at: Control in [get_viewport().gui_get_hovered_control() if _by_mouse else null, get_viewport().gui_get_focus_owner()]:
		if at and at.has_meta("player"):
			return at.get_meta("player")
	return -1


func _exit_tree() -> void:
	if Net.racing:
		# Taking the hall apart takes a moment, which the race mustn't wait for.
		remove_child(_stage)
		get_tree().root.add_child.call_deferred(Doors.new(_stage))


func _unhandled_input(event: InputEvent) -> void:
	if _garage == null and _ships == null and event.is_action_pressed("ui_cancel"):
		_back()


## The hall behind the lists. Everybody's ship stands on a pad of its own with their name over
## it, the player's in the middle of the front. The big screen shows what is raced, and the
## more players there are, the more people come to watch.
class Stage extends Control:
	const PICTURES := "res://assets/loading/%s.webp"
	const NOBODY := -1
	const DIM := Color("c89a4a")
	const INK := Color(0.03, 0.035, 0.05)
	## How dark it is behind the list, and how wide the edge of that is.
	const SHADE := 0.84
	const TALK_SHADE := 0.6
	const SOFT := 150.0
	## Letters of a name, and with many of them where there is this much room beside the list.
	const LETTERS := 17
	const LETTERS_MANY := 13
	const MANY := 12
	const MANY_ROOM := 860.0
	## How many names fit next to each other. What is longer than that is cut, as the list has
	## all of it.
	const ABREAST := 5.0
	const ABREAST_MANY := 8.0
	## Ships only make way for the chat where this much is left for them.
	const LEAST_ROOM := Vector2(480.0, 380.0)
	## How high the top of a pad is, and how far over it a ship floats, not ready and ready (m).
	const OVER := 0.4
	const LOW := 0.4
	const HIGH := 1.5
	const FLAME := 1.7
	## How far a ship is turned aside from whoever looks.
	const TURN := -0.2
	## How far up a ship comes in from (m), and how long that takes, and how long one that
	## leaves can be seen (s).
	const DROP := 20.0
	const DROP_TIME := 1.3
	const LEAVE_TIME := 3.6
	## A pad is only given to somebody else once the ship that left it is out of the way.
	const PAD_WAIT := 1.6
	## Seconds the camera looks at somebody who came or got ready, and then at everybody
	## before the next one. Who came longer ago than LATE isn't looked at any more.
	const LOOK_TIME := 2.4
	const LOOK_APART := 1.6
	const LATE := 1.2
	## How long the camera takes to come back from the garage (s).
	const BACK_PACE := 0.6
	## How long the ships right beside the player's take to make room for that camera, and to be
	## there again (s).
	const ROOM_TIME := 0.25
	## The share of the seats that is taken with one player, and seconds until they are.
	const FEWEST := 0.3
	const FILL_TIME := 2.5
	## Which way the camera looks: from the right, where the list is, and from higher up the
	## more steps are taken.
	const FROM_RIGHT: Array[float] = [0.16, 0.2, 0.03, 0.0]
	const FROM_ABOVE: Array[float] = [0.06, 0.14, 0.07, 0.07]
	## How wide it sees at least, the more steps are taken.
	const SEES: Array[float] = [60.0, 54.0, 50.0, 47.0]
	## How far back the camera can go before it is in a wall, and how high before lamps hang in
	## front of the big screen (m).
	const ROOM := Vector2(58.0, 16.0)
	const LOWEST := 12.0
	## From further to the side a cloth would hang in front of the big screen (m).
	const ASIDE := 30.0

	## Meshes and paint of the ships made so far, by what they look like. Another thread makes
	## them, one after the other, as one out of parts takes long.
	static var _made := {}
	static var _making := false
	## The planet of each of the game's own tracks.
	static var _planets := {}

	## Where no list is.
	var free := Rect2():
		set(to):
			if not free.is_equal_approx(to):
				free = to
				_moved = true
	## Whose ship to look at, by the number of the player, or NOBODY.
	var watched := NOBODY
	## What lies over ships that aren't ready.
	var _shadow := StandardMaterial3D.new()
	var _hall := PlaceHall.make(PlaceHall.ARRIVAL)
	var _camera := PlaceCamera.new()
	var _show := PlaceScreen.new()
	## By player.
	var _guests := {}
	var _leaving: Array[Guest] = []
	## Whether the names show, which is not before the player is on a server.
	var _is_open := false
	var _track := ""
	var _pages: Array[Dictionary] = []
	## Where something was said.
	var _said := Rect2()
	## Whether the camera has to be sent somewhere again, and who it looks at.
	var _moved := true
	var _seen := NOBODY
	## Who it is about to look at by itself, since when, and how long until it goes on.
	var _news := NOBODY
	var _news_at := 0.0
	var _look_left := 0.0
	var _off_left := 0.0
	var _time := 0.0
	## The people in the stands: their meshes, and how far from the middle each seat is.
	var _crowds: Array[MultiMesh] = []
	var _seats: Array[PackedFloat32Array] = []
	var _filled := 0.0
	var _fill := FEWEST
	## Whether the player's own pad and the camera are lent to the garage, and what stands on
	## the pad from there.
	var _is_lent := false
	var _lent_stand: Node3D
	## How far the ships beside it are gone, 0 to 1.
	var _made_room := 0.0


	## One player's ship.
	class Guest:
		var id := 0
		var pad := 0
		var name := ""
		## The name as far as it fits, and into what.
		var short := ""
		var fits := []
		var is_host := false
		var is_ready := false
		var look := {}
		var node := Node3D.new()
		var flames: Array[MeshInstance3D] = []
		var beam: MeshInstance3D
		## The lowest and the highest point of the ship.
		var box := Vector2.ZERO
		## How far it still is from its place when it comes in, 1 to 0, and how ready, 0 to 1.
		var fall := 0.0
		var up := 0.0
		## Seconds since it left, and how far its name is moved up out of the way of others (px).
		var gone := 0.0
		var lift := 0.0


	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow.albedo_color = Color(INK, 0.4)


	func _ready() -> void:
		add_child(_hall)
		add_child(_camera)
		_camera.make_current()
		_hall.add_child(_show)
		_hall.show_on_screen(_show.get_texture())
		_sort_crowd()
		resized.connect(func() -> void: _moved = true)


	# --- Who is there ---

	## Before the player is on a server: only their own ship.
	func wait_alone() -> void:
		var was_open := _is_open
		_is_open = false
		for guest: Guest in _guests.values():
			if guest.pad != 0:
				_drop(guest)
				continue
			_guests.erase(guest.id)
			guest.id = 0
			_guests[0] = guest
		_meet(0, {"look": ShipBuild.load_choice(), "name": "", "ready": false})
		_fill = FEWEST
		_news = NOBODY
		_look_left = 0.0
		if was_open or _pages.is_empty():
			_show_tracks()
		_moved = true


	## Everybody on the server, as Net knows them, and what they are going to race.
	func meet_all() -> void:
		var was_open := _is_open
		_is_open = true
		if _guests.has(0):
			# The ship that was there before is the player's own.
			var mine: Guest = _guests[0]
			_guests.erase(0)
			mine.id = Net.me
			_guests[Net.me] = mine
		for id: int in _guests.keys():
			if not Net.players.has(id):
				_send_off(id)
		var ids := Net.players.keys()
		ids.sort()
		for id: int in ids:
			_meet(id, Net.players[id], was_open)
		_fill = lerpf(FEWEST, 1.0, sqrt((ids.size() - 1.0) / (Net.MOST_PLAYERS - 1.0)))
		_show_race()


	func _meet(id: int, about: Dictionary, is_news := false) -> void:
		var guest: Guest = _guests.get(id)
		if guest == null:
			guest = Guest.new()
			guest.id = id
			guest.pad = 0 if id == Net.me or id == 0 else _free_pad()
			# Whoever is there from the start just stands there.
			guest.fall = 1.0 if _time > 0.0 else 0.0
			guest.node.transform = PlaceHall.pad(guest.pad)
			_hall.add_child(guest.node)
			_guests[id] = guest
			_moved = true
			if is_news:
				_tell(id)
		elif about.ready and not guest.is_ready and is_news:
			_tell(id)
		guest.name = "" if about.name == "" else "%s  %s" % [ShipBuild.plate(about.number), about.name]
		guest.is_host = id == Net.host and id != 0
		guest.is_ready = about.ready
		if guest.look.hash() != about.look.hash():
			guest.look = about.look
			_undress(guest)
		_hall.light_pad(guest.pad, READY if guest.is_ready else DIM, 1.0 if guest.is_ready else 0.4)


	## The camera is to look at somebody, unless it is busy.
	func _tell(id: int) -> void:
		_news = id
		_news_at = _time


	## The first pad that is free, from the front to the back. The first one is the player's.
	func _free_pad() -> int:
		var taken := {0: true}
		for guest: Guest in _guests.values():
			taken[guest.pad] = true
		for guest in _leaving:
			if guest.gone < PAD_WAIT:
				taken[guest.pad] = true
		for i in PlaceHall.pad_count():
			if not taken.has(i):
				return i
		# Everything was taken a moment ago.
		var left := range(1, PlaceHall.pad_count()).filter(func(i: int) -> bool: return not _guests.values().any(func(guest: Guest) -> bool: return guest.pad == i))
		return left[0] if left else 0


	## Off through the door.
	func _send_off(id: int) -> void:
		var guest: Guest = _guests[id]
		_guests.erase(id)
		_hall.free_pad(guest.pad)
		_moved = true
		if guest.flames.is_empty():
			guest.node.queue_free()
			return
		if guest.beam:
			guest.beam.hide()
		_leaving.append(guest)


	func _drop(guest: Guest) -> void:
		_guests.erase(guest.id)
		_hall.free_pad(guest.pad)
		guest.node.queue_free()


	# --- The garage on the player's own pad ---

	func lend_pad(garage: GarageLobby) -> void:
		if _lent_stand:
			_lent_stand.queue_free()
		_lent_stand = garage.stand
		_is_lent = true
		_seen = NOBODY
		_hall.keep_off(0, true)
		garage.open(_hall, PlaceHall.pad(0), _camera, OVER + LOW, TURN)


	## The camera goes back to everybody from where the garage left it.
	func take_back_pad() -> void:
		_is_lent = false
		_hall.keep_off(0, false)
		var eye := _camera.global_position
		_camera.go(eye, eye - _camera.global_basis.z * 14.0, _camera.fov, 0.0, true)
		_news = NOBODY
		_look_left = 0.0
		_moved = true
		_guide(0.0)
		_camera.pace = BACK_PACE


	## The garage's ship stands in for the player's own, and is only cleared away once that is
	## made and can take its place.
	func _share_pad() -> void:
		if _lent_stand == null:
			return
		for guest: Guest in _guests.values():
			if guest.pad != 0:
				continue
			guest.node.visible = not _is_lent and not guest.flames.is_empty()
			if guest.node.visible:
				_lent_stand.queue_free()
				_lent_stand = null
			return


	## From so close, the ships on the pads next door would stand in the picture.
	func _make_room(delta: float) -> void:
		var was := _made_room
		_made_room = move_toward(_made_room, 1.0 if _is_lent else 0.0, delta / ROOM_TIME)
		if was == 0.0 and _made_room == 0.0:
			return
		for guest: Guest in _guests.values():
			if not guest.pad in [1, 2]:
				continue
			guest.node.visible = _made_room < 1.0
			for part: Node in guest.node.find_children("*", "GeometryInstance3D", true, false):
				(part as GeometryInstance3D).transparency = _made_room


	# --- Their ships ---

	func _undress(guest: Guest) -> void:
		for old in guest.node.get_children():
			old.queue_free()
		guest.flames.clear()
		guest.beam = null


	## Puts the ships that are made on their pads, one with every frame, and has the next one made.
	func _dress() -> void:
		var next: Guest
		for guest: Guest in _guests.values():
			if not guest.flames.is_empty():
				continue
			if _made.has(guest.look.hash()):
				_dress_one(guest)
				return
			if next == null or guest.pad < next.pad:
				next = guest
		if next and not _making:
			_making = true
			var look := next.look
			var task := [0]
			task[0] = WorkerThreadPool.add_task(func() -> void:
				var model := ShipBuild.model(look)
				var body := model.get_child(0) as MeshInstance3D
				var made := [body.mesh, body.get_surface_override_material(0)]
				model.free()
				(func() -> void:
					WorkerThreadPool.wait_for_task_completion(task[0])
					# Whoever tries on one ship after the other leaves many behind.
					if _made.size() > 4 * Net.MOST_PLAYERS:
						_made.clear()
					_made[look.hash()] = made
					_making = false).call_deferred(), true)


	func _dress_one(guest: Guest) -> void:
		var body := MeshInstance3D.new()
		body.mesh = _made[guest.look.hash()][0]
		body.set_surface_override_material(0, _made[guest.look.hash()][1])
		var box := body.mesh.get_aabb()
		body.position.z = -box.get_center().z
		guest.box = Vector2(box.position.y, box.end.y)
		guest.node.add_child(body)
		guest.flames = ShipBuild.flames(guest.look)
		for flame in guest.flames:
			body.add_child(flame)
		guest.beam = _hall.beam(guest.node.position + Vector3.UP * 0.4, guest.node.position + Vector3.UP * 9.0, READY, 11.0, 17.0, 0.0)
		guest.beam.reparent(guest.node)
		_stand(guest, 0.0)


	## Where a ship is on its pad: a little over it, higher when it is ready, and on its way
	## down when it has just come in.
	func _stand(guest: Guest, delta: float) -> void:
		guest.fall = move_toward(guest.fall, 0.0, delta / DROP_TIME)
		guest.up = lerpf(guest.up, 1.0 if guest.is_ready else 0.0, 1.0 - exp(-4.0 * delta))
		var body := guest.node.get_child(0) as MeshInstance3D
		body.material_overlay = null if guest.up > 0.5 else _shadow
		var sway := sin(_time * 1.3 + guest.pad * 2.1) * 0.08 * guest.up
		var fall := guest.fall * guest.fall
		body.basis = Basis.from_euler(Vector3(-0.2 * fall, TURN - 0.9 * fall, -0.25 * fall))
		body.position.y = OVER - guest.box.x + lerpf(LOW, HIGH, guest.up) + sway + DROP * fall
		var power := maxf(guest.up * 0.6, guest.fall * 1.4)
		for flame in guest.flames:
			flame.visible = power > 0.03
			flame.scale.y = FLAME * (0.4 + power)
			ShipBuild.fire_up(flame, power)
		# Right in front of the camera it would only be in the way.
		guest.beam.visible = guest.up > 0.03 and (_seen == NOBODY or _seen == guest.id)
		guest.beam.set_instance_shader_parameter("strength", 0.2 * guest.up)


	## Straight up, round towards the door, and out. False once it can't be seen any more.
	func _fly_off(guest: Guest, delta: float) -> bool:
		guest.gone += delta
		var body: Node3D = guest.node.get_child(0)
		var pad := PlaceHall.pad(guest.pad)
		var from := pad * Vector3(0.0, 0.4 - guest.box.x + LOW, 0.0)
		var over := from + Vector3.UP * 13.0
		var out := Vector3(from.x * 0.45, 19.0, PlaceHall.ARRIVAL.back - 14.0)
		var rise := smoothstep(0.0, 1.5, guest.gone)
		var go := maxf(guest.gone - 0.7, 0.0)
		var along := 0.32 * go * go * go
		var at := from.lerp(over, rise) + (out - over) * along
		var turn := smoothstep(0.35, 1.7, guest.gone)
		var stood := pad.basis * Basis(Vector3.UP, TURN)
		var flying := Basis.looking_at(out - over, Vector3.UP)
		body.global_basis = Basis(Quaternion(stood).slerp(Quaternion(flying), turn)) * Basis(Vector3.BACK, sin(turn * PI) * 0.5)
		body.global_position = at + body.global_basis * Vector3(0.0, 0.0, -(body as MeshInstance3D).mesh.get_aabb().get_center().z)
		for flame in guest.flames:
			flame.show()
			flame.scale.y = FLAME * (1.0 + go)
			ShipBuild.fire_up(flame, 1.0 + minf(go, 1.0))
		return guest.gone < LEAVE_TIME


	# --- The big screen and the crowd ---

	static func _planet_of(track: String) -> String:
		if _planets.is_empty():
			for map in MapList.all():
				_planets[map.id] = map.planet
		return _planets.get(track, "")


	static func _has_picture(track: String) -> bool:
		return ResourceLoader.exists(PICTURES % track)


	## Shows these pages, each of a map if it says which. Their pictures come in while nothing
	## waits for them.
	func _show_pages(pages: Array[Dictionary]) -> void:
		for page in pages:
			for old in _pages:
				if old.get("map") == page.get("map") and old.has("picture"):
					page.picture = old.picture
		_pages = pages
		_show.show_pages(pages)


	func _get_pictures() -> void:
		for page in _pages:
			if not page.has("map") or page.has("picture"):
				continue
			var file: String = PICTURES % page.map
			if not page.get("asked", false):
				page.asked = ResourceLoader.load_threaded_request(file) == OK
			elif ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				page.picture = ResourceLoader.load_threaded_get(file)
			return


	func _show_race() -> void:
		var track: String = Net.settings.track
		var title: String = Net.settings.name if Net.settings.get("name") else Net.name_of_track(track)
		var planet := _planet_of(track)
		if _track != "" and title != _track:
			# The screen is what counts now.
			_news = NOBODY
			_look_left = 0.0
		_track = title
		var laps := "%d laps" % Racers.LAPS
		var pages: Array[Dictionary] = [{"title": title, "note": "%s, %s" % [planet, laps] if planet else laps}]
		if _has_picture(track):
			pages[0].map = track
		_show_pages(pages)
		_show.band[0] = "FROM %s" % planet.to_upper() if planet else "RACE NEXT"
		_show.band[1] = "%d PLAYER%s" % [Net.players.size(), "" if Net.players.size() == 1 else "S"]


	## Before the player is on a server: where races go.
	func _show_tracks() -> void:
		_track = ""
		var pages: Array[Dictionary] = []
		var maps := MapList.all().filter(func(map: Dictionary) -> bool: return _has_picture(map.id))
		maps.shuffle()
		for map: Dictionary in maps.slice(0, 4):
			pages.append({"title": map.name, "note": map.planet, "map": map.id})
		_show_pages(pages)
		_show.band[0] = "MULTIPLAYER"
		_show.band[1] = ""


	## Puts everybody in the stands in the order the seats fill up: from the middle outwards,
	## with an edge that isn't straight.
	func _sort_crowd() -> void:
		for life in _hall.people.get_children():
			if not life is Life:
				continue
			for node: MultiMeshInstance3D in life.get_children():
				var crowd := node.multimesh
				var data := crowd.buffer
				if data.is_empty():
					continue
				var each := data.size() / crowd.instance_count
				var order := PackedVector2Array()
				for i in crowd.instance_count:
					var at := Vector3(data[i * each + 3], data[i * each + 7], data[i * each + 11])
					order.append(Vector2(absf(at.z + 14.0) + at.y * 1.1 + 7.0 * sin(at.z * 0.55 + at.y * 1.7) + 4.0 * sin(at.z * 1.3 + at.x), i))
				order.sort()
				var sorted := PackedFloat32Array()
				var seats := PackedFloat32Array()
				for one in order:
					sorted.append_array(data.slice(int(one.y) * each, (int(one.y) + 1) * each))
					seats.append(one.x)
				crowd.buffer = sorted
				_crowds.append(crowd)
				_seats.append(seats)


	func _fill_stands(delta: float) -> void:
		if is_equal_approx(_filled, _fill) or _seats.is_empty():
			return
		_filled = _fill if _time <= delta else move_toward(_filled, _fill, delta / FILL_TIME)
		# The first kind is the most common one, and stands for how all of them are spread.
		var till := _seats[0][int(_filled * (_seats[0].size() - 1))]
		for i in _crowds.size():
			_crowds[i].visible_instance_count = _seats[i].size() if _filled >= 1.0 else _seats[i].bsearch(till)


	# --- The camera ---

	## The race was started from here: the camera goes for the door until it is there.
	func set_off() -> void:
		_off_left = 1.0
		for guest: Guest in _guests.values():
			guest.is_ready = true


	func _process(delta: float) -> void:
		_time += delta
		_fill_stands(delta)
		_get_pictures()
		_dress()
		for guest: Guest in _guests.values():
			if not guest.flames.is_empty():
				_stand(guest, delta)
		_share_pad()
		_make_room(delta)
		for guest: Guest in _leaving.duplicate():
			if not _fly_off(guest, delta):
				_leaving.erase(guest)
				guest.node.queue_free()
		_show.band[2] = PlaceScreen.watching(38.0)
		var said := _talk()
		_moved = _moved or said != _said
		_said = said
		_guide(delta)
		queue_redraw()


	## Who the camera looks at: whoever is picked in the list, somebody there is news of, or all.
	func _guide(delta: float) -> void:
		if _is_lent:
			return
		var was_off := _off_left > 0.0
		_off_left -= delta
		if _off_left > 0.0:
			_camera.pace = 0.5
			_camera.go(Vector3(0.0, 15.0, 2.0), Vector3(0.0, 18.0, -72.0), 62.0)
			return
		if was_off and _is_open:
			# There was no race, so everybody is as ready as they were.
			meet_all()
		_look_left -= delta
		if _news != NOBODY and _look_left <= -LOOK_APART and _news != watched:
			if _time - _news_at < LATE and _guests.has(_news) and _guests.size() > 1:
				_look_left = LOOK_TIME
			else:
				_news = NOBODY
		elif _look_left <= 0.0 and _look_left > -LOOK_APART and _seen == _news:
			_news = NOBODY
		var who := watched if _guests.has(watched) else _news if _look_left > 0.0 and _guests.has(_news) else NOBODY
		if who == _seen and not _moved and not was_off:
			return
		_seen = who
		_moved = false
		_camera.pace = 0.9
		var view := _close_to(_guests[who]) if who != NOBODY else _overview()
		_camera.go(view[0], view[1], view[2], view[3], _time <= delta)


	## One ship, from so close that the one in front of it isn't in the way.
	func _close_to(guest: Guest) -> Array:
		var pad := PlaceHall.pad(guest.pad)
		var middle := pad.origin + Vector3.UP * 2.6
		var away := pad.basis * Vector3(-6.6, 5.4, -10.6) * maxf(1.12 * size.y / free.size.x, 1.0)
		return [middle + away, middle, 54.0, (size.x * 0.5 - free.get_center().x) / size.y]


	## Every ship and the big screen, where the list isn't.
	func _overview() -> Array:
		var points := PackedVector3Array([Vector3(-19.0, 52.5, -66.0), Vector3(19.0, 52.5, -66.0)])
		var middle := Vector3.ZERO
		var last := 0
		for guest: Guest in _guests.values():
			var at := PlaceHall.pad(guest.pad).origin
			middle += at / _guests.size()
			last = maxi(last, guest.pad)
			var ship := PlaceHall.pad(guest.pad).basis * Basis(Vector3.UP, TURN)
			for corner: Vector3 in [Vector3(-3.5, 0, 0), Vector3(3.5, 0, 0), Vector3(0, 0, -6.5), Vector3(0, 0, 6.5)]:
				points.append(at + ship * corner)
				points.append(at + ship * corner + Vector3.UP * 5.0)
		var row := 0
		while row < PlaceHall.FAN_PADS.size() - 1 and last >= PlaceHall.FAN_PADS[row]:
			last -= PlaceHall.FAN_PADS[row]
			row += 1
		var best := []
		var nearest := INF
		for room in _rooms():
			var view := _fit(points, FROM_RIGHT[row], FROM_ABOVE[row], middle, SEES[row], room)
			var far: float = (view[0] - middle).length() * tan(deg_to_rad(view[2] * 0.5))
			if far < nearest:
				nearest = far
				best = view
		return best


	## Where ships can be: beside the list, and over or beside the chat.
	func _rooms() -> Array[Rect2]:
		var all := free.grow_individual(-36.0, -26.0, -16.0, -size.y * 0.12)
		if not _said.has_area():
			return [all]
		var rooms: Array[Rect2] = []
		var over := all
		over.end.y = minf(all.end.y, _said.position.y - 20.0)
		if over.size.y >= LEAST_ROOM.y:
			rooms.append(over)
		var beside := all.grow_side(SIDE_LEFT, all.position.x - _said.end.x - 20.0)
		if beside.size.x >= LEAST_ROOM.x:
			rooms.append(beside)
		return rooms if rooms else [all] as Array[Rect2]


	## Where the camera has to stand to see all of `points` in `room`: from where, what it looks
	## at, how wide it sees and how far to the side. It turns where it would be under the floor
	## or too far aside, and sees wider where there is a wall in its way.
	func _fit(points: PackedVector3Array, aside: float, above: float, middle: Vector3, wide: float, room: Rect2) -> Array:
		var half := size * 0.5
		var from := (room.position - half) / half.y
		var till := (room.end - half) / half.y
		var eye := Vector3.ZERO
		var way := Basis.IDENTITY
		while true:
			way = Basis.from_euler(Vector3(-above, aside, 0.0))
			var lens := tan(deg_to_rad(wide * 0.5))
			var right := -INF
			var left := INF
			var top := -INF
			var low := INF
			for point in points:
				var at := point * way
				right = maxf(right, at.x + till.x * lens * at.z)
				left = minf(left, at.x + from.x * lens * at.z)
				top = maxf(top, at.y - from.y * lens * at.z)
				low = minf(low, at.y - till.y * lens * at.z)
			var far := maxf((right - left) / ((till.x - from.x) * lens), (top - low) / ((till.y - from.y) * lens))
			var is_last := wide >= 78.0
			# Twice, as how far back the wall is depends on where along it that is.
			for i in 2:
				# As high up as possible, but not in the lamps.
				var highest := minf(low + till.y * lens * far, (ROOM.y - way.z.y * far) / way.y.y)
				var lowest := top + from.y * lens * far
				eye = way * Vector3((right + left - (till.x + from.x) * lens * far) * 0.5, maxf(lerpf(lowest, highest, 0.85), lowest), far)
				if eye.z > ROOM.x and is_last:
					# There is no seeing all of it from in here.
					far -= (eye.z - ROOM.x) / way.z.z
			if eye.y < LOWEST and above < 0.6:
				above += 0.02
				continue
			if eye.x > ASIDE and aside > -0.4:
				aside -= 0.03
				continue
			if eye.z <= ROOM.x + 0.5 or is_last:
				break
			wide += 3.0
		return [eye, eye - way.z * maxf((eye - middle).dot(way.z), 5.0), wide, 0.0]


	# --- Names, and the dark behind the list and the chat ---

	## What the chat takes up. It grows in two steps, so that the camera isn't always on its way.
	func _talk() -> Rect2:
		var high := Net.chat_box._log.get_content_height() if _is_open and Net.chat_box else 0
		if high == 0:
			return Rect2()
		var lines := ChatBox.HEIGHT if high > 120 else 120.0
		return Rect2(0.0, size.y - lines - 60.0, ChatBox.SIDE + ChatBox.WIDTH, lines + 60.0)


	func _draw() -> void:
		if _is_open and not _is_lent:
			_draw_names()
		var clear := Color(INK, 0.0)
		if not _is_lent:
			var till := free.end.x + EDGE * 1.5
			var dark := Color(INK, SHADE)
			draw_polygon([Vector2(till - SOFT, 0.0), Vector2(till, 0.0), Vector2(till, size.y), Vector2(till - SOFT, size.y)], [clear, dark, dark, clear])
			draw_rect(Rect2(till, 0.0, size.x - till, size.y), dark)
		if _said.has_area():
			var talk := _said
			var shade := Color(INK, TALK_SHADE)
			var out := Vector2(talk.end.x + SOFT, talk.position.y - SOFT * 0.4)
			draw_rect(talk, shade)
			draw_polygon([Vector2(talk.end.x, talk.position.y), Vector2(out.x, talk.position.y), Vector2(out.x, talk.end.y), talk.end], [shade, clear, clear, shade])
			draw_polygon([Vector2(0.0, out.y), Vector2(talk.end.x, out.y), Vector2(talk.end.x, talk.position.y), talk.position], [clear, clear, shade, shade])
			draw_polygon([Vector2(talk.end.x, out.y), Vector2(out.x, talk.position.y), Vector2(talk.end.x, talk.position.y)], [clear, clear, shade])


	func _draw_names() -> void:
		var font := ThemeDB.fallback_font
		var is_many := _guests.size() > MANY
		var letters := roundi((LETTERS_MANY if is_many else LETTERS) * clampf(free.size.x / MANY_ROOM, 0.65, 1.0))
		var edge := 6.0 if is_many else 10.0
		var most := free.size.x / (ABREAST_MANY if is_many else ABREAST)
		var room := Rect2(free.position, free.size).grow(-6.0)
		var there := []
		for guest: Guest in _guests.values():
			if guest.flames.is_empty() or guest.name == "" or _seen != NOBODY and guest.id != _seen:
				continue
			var body: Node3D = guest.node.get_child(0)
			var over := body.global_position + Vector3.UP * (guest.box.y + 0.5)
			if not _camera.is_position_behind(over):
				there.append([_camera.unproject_position(over), guest])
		# The front ones stay where they are, and the others make room.
		there.sort_custom(func(a: Array, b: Array) -> bool: return a[1].pad < b[1].pad)
		var taken: Array[Rect2] = []
		var plates := []
		for one: Array in there:
			var at: Vector2 = one[0]
			var guest: Guest = one[1]
			var is_mine := guest.id == Net.me
			var high := letters + (3 if is_mine else 0)
			var fits := [guest.name, high, INF if is_mine or _seen != NOBODY else most]
			if guest.fits != fits:
				guest.fits = fits
				guest.short = _cut(font, guest.name, high, fits[2])
			var text := guest.short + ("  HOST" if guest.is_host else "")
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x + edge * 2.0 - 4.0
			var plate := Rect2(at.x - wide * 0.5, at.y - high - edge - 8.0, wide, high + edge - 2.0)
			var up := 0.0
			var is_clear := false
			while not is_clear:
				is_clear = true
				for other in taken:
					if other.intersects(Rect2(plate.position - Vector2(2.0, up + 1.0), plate.size + Vector2(4.0, 2.0))):
						up = plate.end.y - other.position.y + 2.0
						is_clear = false
			guest.lift = lerpf(guest.lift, up, 1.0 - exp(-8.0 * get_process_delta_time()))
			var there_to := plate
			there_to.position.y -= up
			taken.append(there_to)
			plate.position.y -= guest.lift
			if not room.encloses(plate):
				continue
			var color := Results.YOU if is_mine else READY if guest.is_ready else Color(1, 1, 1, 0.45)
			draw_line(Vector2(at.x, plate.end.y), at, Color(color, 0.7), 2.0)
			plates.append([plate, guest, high])
		# Over all of the lines.
		for one: Array in plates:
			var plate: Rect2 = one[0]
			var guest: Guest = one[1]
			var high: int = one[2]
			var is_mine := guest.id == Net.me
			draw_rect(plate, Results.YOU if is_mine else Color(INK, 0.78))
			draw_rect(Rect2(plate.position, Vector2(4.0, plate.size.y)), READY if guest.is_ready else Color(1, 1, 1, 0.3))
			var line := plate.position + Vector2(edge, high + edge * 0.5 - 4.0)
			draw_string(font, line, guest.short, HORIZONTAL_ALIGNMENT_LEFT, -1, high, INK if is_mine else Color(1, 1, 1, 1.0 if guest.is_ready else 0.8))
			if guest.is_host:
				line.x += font.get_string_size(guest.short + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
				draw_string(font, line, "HOST", HORIZONTAL_ALIGNMENT_LEFT, -1, high, INK if is_mine else WAITING)


	static func _cut(font: Font, text: String, letters: int, most: float) -> String:
		var short := text
		while short.length() > 6 and font.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > most:
			short = short.trim_suffix("...").left(-1).strip_edges() + "..."
		return short


## Two halves of a door that slide apart over the first moment of a race. The race goes on
## behind them and never waits for them. What is `behind` them goes once they are open.
class Doors extends CanvasLayer:
	const TIME := 0.45
	var _left := TIME
	var _behind: Node
	var _sheet := Control.new()


	func _init(behind: Node) -> void:
		_behind = behind
		layer = 20
		process_mode = PROCESS_MODE_ALWAYS
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.draw.connect(_draw_halves)
		add_child(_sheet)
		_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


	func _process(delta: float) -> void:
		# The first pictures of a race take longer, and that mustn't be all of it.
		_left -= minf(delta, 0.1)
		if _left <= 0.0:
			_behind.free()
			queue_free()
		_sheet.queue_redraw()


	func _draw_halves() -> void:
		var all := _sheet.size
		var open := ease(1.0 - maxf(_left, 0.0) / TIME, 2.2) * (all.x * 0.5 + 30.0)
		for side: float in [-1.0, 1.0]:
			var edge := all.x * 0.5 + side * open
			var plate := Rect2(Vector2(edge if side > 0.0 else edge - all.x, 0.0), all)
			_sheet.draw_rect(plate, Color("15171c"))
			for i in 5:
				_sheet.draw_rect(Rect2(plate.position.x, all.y * (0.1 + 0.2 * i), all.x, 3.0), Color("262a34"))
			_sheet.draw_rect(Rect2(edge - 5.0 + side * 5.0, 0.0, 10.0, all.y), Color("ffd9a0"))
