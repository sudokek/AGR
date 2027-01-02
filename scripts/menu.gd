extends Control
## The main menu, and Arcade's list of tracks. Exporting from the track editor
## adds to that list.

const EDITOR_SCENE := "res://scenes/track_editor.tscn"
const LOGOS_SCENE := "res://scenes/logo_designer.tscn"
const GARAGE_SCENE := "res://scenes/garage.tscn"
const SETTINGS_SCENE := "res://scenes/settings.tscn"
const SMALL_PRINT := "All trademarks and music belong to their respective owners"
const PRE_ALPHA := "The campaign is pre-alpha.\nIt's a working proof of concept."
## How wide the strips are on pages with nothing wider.
const WIDE := 430.0

## The button last used, so coming back lands on it.
static var _last := "Arcade"
static var _in_arcade := false
## Whether a replay was watched, which leads back to their page.
static var _in_replays := false
## Whether the ghosts were opened from the main page, and not from Time Trial.
static var _ghosts_in_main := true
## What was raced last in Arcade.
static var _last_track := ""
## Whether the ships are open over the maps, at which one, and the map that is raced once one is
## picked, if there is one. The garage leads back to them.
static var _picks_ship := false
static var _ship_at := ""
static var _then := ""

var _first: Control
var _show: MenuShow
## Which song plays, on the main page.
var _song: PickRow
## Where the back button goes, if anywhere.
var _back := Callable()
## What L1 and R1 do on this page, told -1 or 1, if anything.
var _shoulders := Callable()
var _ships: ShipSelect
## The game's name over a page's title, or null on the main page, which has a larger one.
var _over: GameName
var _bottom := VBoxContainer.new()
## Which buttons do what on this page, always at the same height.
var _hints := ButtonHints.new()
var _fold := MenuFold.new()
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	add_child(_fold)
	move_child(_fold, 0)
	resized.connect(_settle)
	_list.minimum_size_changed.connect(_settle)
	Weekly.flown = ""
	Weekly.current()
	Ghost.move_old()
	Ghost.clear_old()
	Loader.resume()
	# The opening ends its song itself.
	if not Opening.on:
		Music.play("menu")
	Music.started.connect(_on_song.unbind(2))
	if MenuShow.running:
		_show = MenuShow.running
		MenuShow.running = null
	else:
		_show = MenuShow.new()
		add_child(_show)
	var small := Hud._label(UploadLine.FONT, HORIZONTAL_ALIGNMENT_LEFT)
	small.text = SMALL_PRINT
	small.modulate.a = 0.7
	var print_box := VBoxContainer.new()
	print_box.add_theme_constant_override("separation", 0)
	print_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	print_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over where the small print starts.
	print_box.add_child(VersionLine.new())
	print_box.add_child(small)
	var update := UpdateLine.new()
	update.wanted.connect(func() -> void:
		Updater.go_now = true
		_go(Net.SCREEN))
	var bottom := _bottom
	bottom.add_theme_constant_override("separation", 0)
	# The pages reach down to it, and their lowest button has to be there for the mouse.
	bottom.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bottom)
	var loads := LoadLine.new()
	loads.page = _list
	for line: Control in [loads, update, UploadLine.new(), _hints, print_box]:
		bottom.add_child(line)
		if line.has_signal("let_go"):
			line.connect("let_go", func() -> void: _first.grab_focus())
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 10)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hints.minimum_size_changed.connect(_settle)
	if _in_replays:
		show_replays()
	elif _in_arcade:
		show_arcade()
		if _picks_ship:
			show_ships(_then)
	else:
		show_main()


func _exit_tree() -> void:
	Weekly.pause()
	if MenuShow.running == _show:
		return
	if _show.get_parent() != self:
		_show.stop()
		_show.queue_free()


func show_main() -> void:
	_clear("")
	var name_there := GameName.new(true)
	name_there.make(GameName.MAIN, 22.0)
	_list.add_child(name_there)
	_in_arcade = false
	_in_replays = false
	_back = Callable()
	for entry in [["Campaign", _open_campaign], ["Arcade", show_modes], ["Garage", _go.bind(GARAGE_SCENE)], ["Multiplayer", _go.bind(Net.SCREEN)], ["Ghosts", _open_ghosts.bind(true)], ["Track Editor", _go.bind(EDITOR_SCENE)], ["Logo Designer", _go.bind(LOGOS_SCENE)], ["Settings", _go.bind(SETTINGS_SCENE)], ["Exit", _ask_exit]]:
		var button := MenuKit.button(_list, entry[0], func() -> void:
			_last = entry[0]
			entry[1].call())
		if entry[0] == _last or _first == null:
			_first = button
	_song = PickRow.new("Music", 110.0)
	_song.make(44.0, 220.0)
	_song.stepped.connect(Music.skip)
	_list.add_child(_song)
	_on_song()
	_finish([["select", "Select"]])


func _open_campaign() -> void:
	AskBox.ask(self, PRE_ALPHA, [["Continue", _go.bind(Career.SCREEN)], ["Back", func() -> void: pass]], 0)


func show_modes() -> void:
	_clear("ARCADE")
	_in_arcade = false
	_back = show_main
	for entry in [["Time Trial", false], ["Race", true]]:
		var button := MenuKit.button(_list, entry[0], func() -> void:
			Racers.wanted = entry[1]
			if entry[1]:
				show_arcade()
			else:
				show_trials())
		if _first == null or Racers.wanted == entry[1]:
			_first = button
	MenuKit.button(_list, "Back", show_main)
	_finish([["select", "Select"], ["back", "Back"]])


func show_trials() -> void:
	_clear("TIME TRIAL")
	_in_arcade = false
	_back = show_modes
	for entry in [["3 lap", true], ["Best lap", false]]:
		var button := MenuKit.button(_list, entry[0], func() -> void:
			Racers.three_laps = entry[1]
			show_arcade())
		if _first == null or Racers.three_laps == entry[1]:
			_first = button
	MenuKit.button(_list, "Leaderboard", show_ghosts.bind(true))
	MenuKit.button(_list, "Ghosts", _open_ghosts.bind(false))
	MenuKit.button(_list, "Back", show_modes)
	_finish([["select", "Select"], ["back", "Back"]])


func _open_ghosts(from_main: bool) -> void:
	_ghosts_in_main = from_main
	show_ghosts(false)


## On this computer, or the fastest of all.
func show_ghosts(best: bool) -> void:
	_clear("LEADERBOARD" if best else "GHOSTS")
	_in_replays = false
	_back = show_main if _ghosts_in_main and not best else show_trials
	var page := GhostPage.new(_last_track.get_file().get_basename(), Racers.three_laps, best)
	page.raced.connect(func(path: String) -> void:
		_in_arcade = true
		_start(path))
	_list.add_child(page)
	_first = page.first()
	if best:
		MenuKit.button(_list, "Back", _back)
	else:
		_add_line([["Replays", show_replays], ["Settings", show_ghost_settings.bind(show_ghosts.bind(false))], ["Back", _back]])
	_finish([["select", "Select"], ["back", "Back"]])


## Buttons side by side.
func _add_line(entries: Array) -> void:
	var line := HBoxContainer.new()
	_list.add_child(line)
	for entry: Array in entries:
		var button := MenuKit.button(line, entry[0], entry[1])
		button.custom_minimum_size.x = 0.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## What the Game page of the settings has about ghosts and replays. `from` is the page to go back to.
func show_ghost_settings(from: Callable) -> void:
	_clear("GHOST SETTINGS")
	var limit: Variant = Settings.of("replay_space")
	_back = func() -> void: Replays.ask_to_fit(self, limit, from)
	for option: Array in Settings.PAGES.Game:
		if option[0] in Settings.GHOST_OPTIONS:
			var row := PickRow.new(option[1], 400.0)
			row.value.text = Settings.text(option[0])
			row.stepped.connect(func(by: int) -> void:
				Settings.step(option[0], by)
				row.value.text = Settings.text(option[0]))
			_list.add_child(row)
			if _first == null:
				_first = row.value
	MenuKit.button(_list, "Back", _back)
	_finish([["change", "Change"], ["back", "Back"]])


## Every race that was driven here. They are a kind of ghosts too.
func show_replays() -> void:
	_clear("REPLAYS")
	_in_arcade = false
	var page := ReplayPage.new()
	_back = show_ghosts.bind(false)
	page.watched.connect(func(path: String, map: String) -> void:
		_in_replays = true
		ReplayScreen.wanted = path
		TrackLayout.current_path = map
		Loader.to_race(func() -> void:
			_show.stop()
			_show.set_process(false), Loader.REPLAY))
	_list.add_child(page)
	_first = page.first()
	_add_line([["Settings", show_ghost_settings.bind(show_replays)], ["Back", _back]])
	_finish([["select", "Select"], ["back", "Back"]])


func show_arcade() -> void:
	_clear("RACE" if Racers.wanted else "3 LAP" if Racers.three_laps else "BEST LAP")
	_in_arcade = true
	_back = show_modes if Racers.wanted else show_trials
	var week: WeeklyCard = null
	if not Racers.wanted:
		week = WeeklyCard.new()
		week.picked.connect(_start)
		_list.add_child(week)
	var sort := PickRow.new("Sort maps", 120.0)
	sort.value.text = Settings.text("map_order")
	var pictures := ShipPictures.new()
	_list.add_child(pictures)
	pictures.hurry([ShipBuild.flying()])
	var ship := ShipCard.new(pictures)
	ship.pressed.connect(show_ships)
	# What there is to set is on the left, and the ship on the right.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Racers.wanted:
		_add_levels(rows)
	rows.add_child(sort)
	top.add_child(rows)
	top.add_child(ship)
	_list.add_child(top)
	var maps := VBoxContainer.new()
	_list.add_child(maps)
	var shown := {}
	var fill := func() -> void:
		_first = null
		# Sorted anew, the same map stays picked.
		var picked := ""
		for id: String in shown:
			if shown[id].has_focus():
				picked = id
		shown.clear()
		for old in maps.get_children():
			maps.remove_child(old)
			old.queue_free()
		var buttons := {}
		if Settings.of("map_order") == "planet":
			buttons = MapList.by_planet(maps, func(map: Dictionary) -> void: _start(map.path))
		else:
			# Side by side, so that they all fit on the screen.
			var grid := GridContainer.new()
			grid.columns = 4
			maps.add_child(grid)
			for map in MapList.all():
				buttons[map.id] = MapList.button(grid, map, _start.bind(map.path))
		if buttons:
			_first = buttons.get(_last_track.get_file().get_basename(), buttons.values()[0])
		shown.merge(buttons)
		if picked in shown:
			shown[picked].grab_focus()
	fill.call()
	if week and (_last_track == "" or Weekly.is_file(_last_track)):
		_first = week
	sort.stepped.connect(func(by: int) -> void:
		Settings.step("map_order", by)
		sort.value.text = Settings.text("map_order")
		fill.call())
	_shoulders = sort.stepped.emit
	var back := MenuKit.button(_list, "Back", _back)
	if _first == null:
		_first = back
	_finish([["select", "Select"], ["tabs", "Sort maps"], ["back", "Back"]])


## All ships over the maps, to pick one. With a map, picking one starts the race there.
func show_ships(then := "") -> void:
	_picks_ship = true
	_then = then
	_ships = ShipSelect.new(_ship_at)
	_ships.named = true
	if then:
		_ships.pick_words = "Race"
	_ships.picked.connect(func(id: String) -> void:
		ShipBuild.fly(id)
		_close_ships()
		if then:
			_race(then)
		else:
			show_arcade())
	_ships.left.connect(func() -> void:
		_close_ships()
		show_arcade())
	_ships.garage.connect(func(id: String) -> void:
		_ship_at = id
		if id == GarageShips.NEW:
			Garage.make_new = true
		else:
			ShipBuild.fly(id)
		Garage.from_select = true
		_go(GARAGE_SCENE))
	$Center.hide()
	_bottom.hide()
	add_child(_ships)


func _close_ships() -> void:
	_picks_ship = false
	_ship_at = ""
	_then = ""
	remove_child(_ships)
	_ships.queue_free()
	_ships = null
	$Center.show()
	_bottom.show()


func _on_song() -> void:
	if is_instance_valid(_song):
		_song.value.text = Music.title()


## How good the others are.
func _add_levels(list: Node) -> void:
	var row := PickRow.new("Difficulty", 120.0)
	row.value.text = Settings.text("difficulty")
	row.stepped.connect(func(by: int) -> void:
		Settings.step("difficulty", by)
		row.value.text = Settings.text("difficulty"))
	list.add_child(row)


func _clear(title: String) -> void:
	_first = null
	_shoulders = Callable()
	for old in _list.get_children():
		if old.name != "Title":
			_list.remove_child(old)
			old.queue_free()
	$Center/List/Title.text = title
	$Center/List/Title.visible = title != ""
	_list.custom_minimum_size.x = WIDE
	_over = GameName.beside($Center/List/Title) if title else null


func _finish(hints: Array) -> void:
	_hints.hints = hints
	_hints._draw_hints()
	if _over:
		# What a page needs is only known once everything in it is there.
		_make_room.call_deferred(_over)
	_first.grab_focus()
	MenuLook.come_in(_list)
	_settle.call_deferred()


## The fold is as wide as the page.
func _settle() -> void:
	_fold.go_to(MenuLook.put($Center, _list, MenuLook.DOWN, _low()))
	_bottom.offset_left = $Center.get_theme_constant("margin_left") * $Center.scale.x


## How much of the screen the hints and what is under them take up.
func _low() -> float:
	return size.y - _hints.get_global_rect().position.y


func _make_room(over: GameName) -> void:
	if is_instance_valid(over) and over == _over:
		over.give(_list.get_combined_minimum_size().y - size.y + _low() + MenuLook.SPARE, $Center/List/Title)


func _ask_exit() -> void:
	AskBox.ask(self, "Are you sure?", [["Exit", get_tree().quit], ["Stay", func() -> void: pass]])


func _go(scene: String) -> void:
	if scene == SETTINGS_SCENE:
		# The flight goes on behind the settings, and back here after them.
		if _show.get_parent() == self:
			_show.reparent(get_tree().root)
		MenuShow.running = _show
		get_tree().change_scene_to_file(scene)
		return
	Loader.go(scene, func() -> void:
		_show.stop()
		_show.set_process(false))


## Whoever never picked a ship does so on the way. On the track of the week it is given.
func _start(path: String) -> void:
	if GarageShips.last_used() == GarageShips.NEW and Weekly.ship_for(path) == "":
		_last_track = path
		show_ships(path)
	else:
		_race(path)


func _race(path: String) -> void:
	_last_track = path
	TrackLayout.current_path = path
	Weekly.flown = Weekly.ship_for(path)
	Loader.to_race(func() -> void:
		_show.stop()
		_show.set_process(false))


func _input(event: InputEvent) -> void:
	if _ships == null:
		MenuKit.rescue(event, self, _first)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _back.is_valid():
		_back.call()
		return
	var by := 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.physical_keycode == KEY_E) - int(event.physical_keycode == KEY_Q)
	if by and _shoulders.is_valid():
		_shoulders.call(by)
