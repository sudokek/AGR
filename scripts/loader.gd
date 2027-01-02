extends Node
## Gets the game ready, in this order: what Opening and the main menu need, the garages with the
## ships, the pilots, and then the maps, one after the other. Opening can be left as soon as the
## garages are there, and everything after that goes on behind the menus. WarmUp draws it all once
## out of sight. A race on a map that isn't ready goes through the loading screen, see to_race().
## After a race its map is kept for the next one.

const MAPS := "res://tracks/game"
## What the menus and the garages need, and what only the maps do, which comes after the pilots.
const FOLDERS: Array[String] = ["res://assets/ships", "res://assets/parts", "res://assets/prompts/keys", "res://assets/prompts/ps4", "res://assets/prompts/ps5", "res://assets/prompts/xbox", "res://assets/planets", "res://assets/audio"]
const MAP_FOLDERS: Array[String] = ["res://assets/track", "res://assets/scenery"]
const SCENES: Array[String] = ["res://scenes/garage.tscn", "res://scenes/career.tscn", "res://scenes/career_shed.tscn", "res://scenes/settings.tscn", "res://scenes/race.tscn"]

const RACE := "res://scenes/race.tscn"
const REPLAY := "res://scenes/replay.tscn"
const LOADING := "res://scenes/loading.tscn"
## Seconds a race may wait for what is being built at that moment, without a loading screen.
## Seconds until it is black between two screens, and until the next one is seen.
const DIP := Vector2(0.12, 0.25)
const MOMENT := 0.7

## The very first start, and the first with new shaders or another graphics card, takes longer, as
## everything stops the picture the first time a graphics card sees it: Opening waits for all
## garages then, and one map of every world comes before the others. This file says for which
## that has been done.
const SEEN := "user://drawn.cfg"
## How many of those it remembers, and how many maps it builds at the same time meanwhile.
const SEEN_MOST := 8
const FIRST_AT_ONCE := 4
## How much of that wait the files and the ships are.
const FIRST_FILES := 0.12
const FIRST_SHIPS := 0.08

## How much of the wait for the menu each part is.
const PART_FILES := 0.17
const PART_SHIPS := 0.12
const PART_MAP := 0.36
const PART_DRAWN := 0.35
## How many maps are built at the same time while a menu shows. With two of them the menu
## stops for up to 58 ms now and then, with one for no longer than when nothing is built.
const MAPS_AT_ONCE := 1

## The game's own shaders, which are translated before anything needs them: whoever needs one that
## isn't done has to wait for it, with the picture standing still.
## First the kinds of the engine's own paint that models, halls, garages and the signs in them have,
## by what sets them apart. Anything that isn't in here only costs a longer picture.
const PAINTS: Array[Dictionary] = [
	{}, {"vertex_color_use_as_albedo": true}, {"shading_mode": 0}, {"emission_enabled": true}, {"cull_mode": 2},
	{"cull_mode": 2, "emission_enabled": true}, {"cull_mode": 2, "emission_enabled": true, "emission_operator": 1},
	{"transparency": 1, "shading_mode": 0}, {"transparency": 1, "cull_mode": 2}, {"transparency": 1, "shading_mode": 0, "disable_fog": true},
	{"texture_filter": 2, "texture_repeat": false}, {"texture_filter": 5, "texture_repeat": false}, {"shading_mode": 0, "texture_filter": 5, "texture_repeat": false},
	{"transparency": 4, "texture_filter": 5, "texture_repeat": false, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
	{"transparency": 4, "shading_mode": 0, "texture_filter": 5, "texture_repeat": false, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
	{"transparency": 1, "shading_mode": 0, "cull_mode": 2, "texture_filter": 0, "texture_repeat": false, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
]
## What the final that the game opens with has in it. These come next, and the rest after go_on(),
## as it would only be in the way.
const SOON: Array[String] = ["drift_air", "engine_fire", "flag", "life", "scenery", "ship_paint", "smoke", "speed_air", "speed_blur", "speed_lines", "streets", "track_surface", "track_wall", "turn_board", "vapor_ring", "wake"]
var _paints_left := PAINTS.size()
var _to_translate: Array[String] = []
var _in_line := -1
var _later := 0

var _warm_up: WarmUp
var _task := -1
## Everything below is shared with the background thread, under the lock.
var _lock := Mutex.new()
var _files: Array[Resource] = []
var _to_load: Array[String] = []
var _to_load_for_maps: Array[String] = []
var _to_make: Array[String] = []
var _to_build: Array[String] = []
## Finished maps by their path, and the text of the file each was built from.
var _maps := {}
var _made_from := {}
var _pause := false
## Those being built right now.
var _doing := {}
## The threads that are at it.
var _threads := {}
## How many there are for everything.
var threads := 1
## Those that can't be built.
var _failed := {}
## Whether a race is about to start, see to_race().
var _going := false
## What opens once the map is there: the race, or one that is shown again.
var race_screen := RACE
## The black between two screens, see go(), and whether it is on its way there.
var _black: ColorRect
var _dips := false
## Whether the next screen is being opened, and the one it wants to go on to instead, if any.
var _opens := false
var _then := ""
## The one map that is wanted now, before anything else.
var _only := ""
## Whether the halls of the menus are made, and the pilots.
var _halls_made := false
var _pilots_made := false
## Whether the maps are next, as all garages are drawn.
var _maps_too := false
## How many files, ships and maps there were to begin with.
var _total := Vector3i.ZERO
## What the game opens with comes before everything else: a map, until it is drawn, and ships. The
## rest waits until go_on().
var _lead := ""
var _lead_ships: Array[String] = []
var _holds := false
## The maps that come before the others on a first start, and what it is the first one for. Empty
## on any other.
var _first: Array[String] = []
## The same for the halls and the garages, by what WarmUp calls them.
var _first_places: Array[String] = []
var _first_most := 0
## What was drawn before on this graphics card with these settings, and the shaders of each.
var _seen := {}
var _seen_for := ""
var _shaders_now := {}


func _ready() -> void:
	_count_threads()
	for file in DirAccess.get_files_at(DataPack.on_disk(MAPS)):
		if file.ends_with(".json"):
			_to_build.append(MAPS.path_join(file))
	# A different one behind the menu each time.
	_to_build.shuffle()
	_pick_first()
	for file in ResourceLoader.list_directory("res://shaders"):
		if file.ends_with(".gdshader"):
			_to_translate.append("res://shaders".path_join(file))
	# From the back.
	var soon := _to_translate.filter(func(path: String) -> bool: return path.get_file().get_basename() in SOON)
	_later = _to_translate.size() - soon.size()
	_to_translate.assign(_to_translate.filter(func(path: String) -> bool: return path not in soon) + soon)
	_to_load.assign(SCENES)
	_to_load.append_array(_files_in(FOLDERS))
	_to_load_for_maps = _files_in(MAP_FOLDERS)
	# The player's ship first, in case they are quick to start.
	_to_make.assign(Fleet.all().keys())
	var ship := ShipBuild.flying()
	if Fleet.has(ship):
		_to_make.erase(ship)
		_to_make.push_front(ship)
	_total = _left()
	_warm_up = WarmUp.new()
	add_child(_warm_up)


## The engine doesn't say, so every one of them says that it is there, while none has anything to do.
func _count_threads() -> void:
	var there := {}
	var all := OS.get_processor_count() * 2
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(_i: int) -> void:
		_lock.lock()
		there[OS.get_thread_caller_id()] = true
		_lock.unlock()
		OS.delay_usec(500), all, all, true))
	threads = there.size()


func _files_in(folders: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for folder in folders:
		for file in ResourceLoader.list_directory(folder):
			if not file.ends_with("/") and not file.ends_with(".txt"):
				found.append(folder.path_join(file))
	return found


## How many files, ships and maps nobody has begun with yet.
func _left() -> Vector3i:
	_lock.lock()
	var left := Vector3i(_to_load.size() + _to_load_for_maps.size(), _to_make.size(), _to_build.size())
	_lock.unlock()
	return left


## While a menu shows, the maps' models go to the graphics card a few in each frame.
func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	ToCard.be_gentle(not _pause and scene != null and scene.scene_file_path != LOADING and not Opening.dark)
	ToCard.next_frame()
	_translate()
	if is_first() and _first_left() == 0:
		_lock.lock()
		_first.clear()
		_lock.unlock()
		_first_places.clear()


## One shader in each frame, and only once the threads have begun with all before it, as the picture
## needs them too.
func _translate() -> void:
	if _in_line >= 0:
		if not WorkerThreadPool.is_task_completed(_in_line):
			return
		WorkerThreadPool.wait_for_task_completion(_in_line)
		_in_line = -1
	if _paints_left == 0 and _to_translate.size() <= (_later if _holds else 0):
		return
	var one: Resource
	if _paints_left > 0:
		_paints_left -= 1
		one = StandardMaterial3D.new()
		for what: String in PAINTS[_paints_left]:
			one.set(what, PAINTS[_paints_left][what])
		# Nothing is ever painted with it. It only keeps its shader for all others of its kind, and
		# without one of its own the picture doesn't wait for that to be done.
		RenderingServer.material_set_shader(one.get_rid(), RID())
	else:
		one = load(_to_translate.pop_back())
		one.get_rid()
	_lock.lock()
	_files.append(one)
	_lock.unlock()
	_in_line = WorkerThreadPool.add_task(func() -> void: pass, true)


## Whether those that are needed next aren't done yet.
func translates() -> bool:
	return _paints_left > 0 or _to_translate.size() > (_later if _holds else 0) or _in_line >= 0


## Whatever was just added to the scene is drawn without the picture stopping after this, as long as
## nothing is to be seen meanwhile.
func settle_view(eye: Camera3D) -> void:
	await _warm_up.settle_view(eye)


## What the graphics card gets ready depends on the card with its driver, and on how the picture is
## put together. And on the shaders, which are written down for each piece, see note().
func _seen_key() -> String:
	var window := get_window()
	return str([RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_driver_name(), OS.get_video_adapter_driver_info(), window.msaa_3d, window.scaling_3d_mode, window.use_taa, window.use_hdr_2d])


## All shaders as one short text. An update that changes none of them needs no long start.
## Every shader by its name, and what tells whether an update has changed it. Reading them all holds
## up the picture, so it is done only once, before there is one.
func _shaders() -> Dictionary:
	if _shaders_now.is_empty():
		for file in ResourceLoader.list_directory("res://shaders"):
			if file.ends_with(".gdshader"):
				var mark := FileAccess.get_md5("res://shaders".path_join(file)).left(12)
				_shaders_now[file.get_basename()] = mark if mark else Updater.version()
	return _shaders_now


func _read_seen() -> void:
	_seen_for = _seen_key()
	var file := ConfigFile.new()
	file.load(SEEN)
	_seen = (file.get_value("drawn", "pieces", {}) as Dictionary).get(_seen_for, {})


## Whether this was drawn before, and no update has changed anything in it since.
func _is_seen(piece: String) -> bool:
	var was: Variant = _seen.get(piece)
	return was is Dictionary and was.keys().all(func(shader: String) -> bool: return was[shader] == _shaders().get(shader))


## Writes down at once that this is drawn: a hall, a garage or a world. So whoever leaves early, or
## starts a race, only has the rest before them the next time.
func note(piece: String, shaders: Array) -> void:
	var marks := {}
	for shader: String in shaders:
		if _shaders().has(shader):
			marks[shader] = _shaders()[shader]
	# The graphics settings may have been changed meanwhile.
	if _seen_for != _seen_key():
		_read_seen()
	if _seen.get(piece) == marks:
		return
	_seen[piece] = marks
	var file := ConfigFile.new()
	file.load(SEEN)
	var all: Dictionary = file.get_value("drawn", "pieces", {})
	# The newest is the last one.
	all.erase(_seen_for)
	all[_seen_for] = _seen
	while all.size() > SEEN_MOST:
		all.erase(all.keys()[0])
	file.clear()
	file.set_value("drawn", "pieces", all)
	file.save(SEEN)


static func world_of(path: String) -> String:
	return "world " + str(MapList.one(path.get_file().get_basename()).get("planet", ""))


## What was never drawn here comes before the rest: the halls, the garages and one map of every world.
func _pick_first() -> void:
	_read_seen()
	_first_places.assign(WarmUp.all_places().filter(func(place: String) -> bool: return not _is_seen(place)))
	var worlds := {}
	for path in _to_build:
		var world := world_of(path)
		if not worlds.has(world) and not _is_seen(world):
			worlds[world] = path
	_first.assign(worlds.values())
	_first_most = _first.size() + _first_places.size()
	for path in _first:
		_to_build.erase(path)
	_to_build = _first + _to_build


## How many maps and garages of a first start still have to be drawn.
func _first_left() -> int:
	return _places_left() + _first.filter(func(path: String) -> bool: return not _warm_up.has_drawn(path) and not has_failed(path)).size()


func _places_left() -> int:
	return _first_places.filter(func(place: String) -> bool: return not _warm_up.has_place(place)).size()


## Whether this is a first start that isn't done with what comes first.
func is_first() -> bool:
	return not _first.is_empty() or not _first_places.is_empty()


## Whether the game is starting, behind its loading screen, and not on the way to a race.
func at_start() -> bool:
	var scene := get_tree().current_scene
	return _only == "" and (scene == null or scene.scene_file_path == LOADING or Opening.dark)


## Gets this map and these ships ready first, and then nothing until go_on().
func lead(path: String, ships: Array) -> void:
	hurry(path)
	_lead = path
	# The player's own is the one that WarmUp draws everything with.
	_lead_ships.assign((ships + [ShipBuild.flying()]).filter(func(id: String) -> bool: return Fleet.has(id)))
	_holds = true
	_lock.lock()
	for id in _lead_ships:
		_to_make.erase(id)
	_lock.unlock()


## The map that comes first, as long as it isn't drawn.
func leads() -> String:
	return _lead


func lead_is_set() -> bool:
	return _lead == ""


func lead_drawn() -> void:
	_lead = ""


## Whether everything else still has to wait.
func holds() -> bool:
	return _holds


func go_on() -> void:
	_holds = false
	more()


## How far it is with the whole game, all maps included, 0 to 1.
func whole() -> float:
	var done := Vector3.ONE - Vector3(_left() + Vector3i(0, 0, _doing.size())) / Vector3(_total.max(Vector3i.ONE))
	var far := done.x * 0.1 + done.y * 0.1 + done.z * 0.7 + (0.1 if _halls_made and _warm_up.has_places() else 0.0)
	# The parts don't add up to exactly one.
	return 1.0 if far > 0.9999 else maxf(far, 0.0)


func halls_made() -> bool:
	return _halls_made


func _exit_tree() -> void:
	_stop()
	for map: Track in _maps.values():
		map.free()
	_maps.clear()


## Carries on where it left off. The menus call this.
func resume() -> void:
	_pause = false
	more()
	_warm_up.resume()


## Goes on with what is left, if it isn't at it already. WarmUp calls it when it has drawn
## all there is, as building and drawing get in each other's way.
func more() -> void:
	if _only and (map_ready(_only) or has_failed(_only)):
		return
	if _holds and _lead == "":
		return
	if building() or _pause:
		return
	_maps_too = _only != "" or not _warm_up.wants_place()
	if _to_load.is_empty() and _to_make.is_empty() and _halls_made and (not _maps_too or _to_load_for_maps.is_empty() and _to_build.is_empty()):
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = WorkerThreadPool.add_task(_work)


## Whether a map can be raced without any wait.
func is_set(path: String) -> bool:
	return _is_made(path) and not building()


func _is_made(path: String) -> bool:
	return map_ready(path) and _made_from[path] == FileAccess.get_file_as_string(path) and _warm_up.has_drawn(path)


func has_failed(path: String) -> bool:
	_lock.lock()
	var failed := _failed.has(path)
	_lock.unlock()
	return failed


## Has a map come before all others that are left.
func hurry(path: String) -> void:
	if path == "":
		return
	_lock.lock()
	# A track of the player's own may have changed since.
	if _maps.has(path) and _made_from[path] != FileAccess.get_file_as_string(path):
		_maps[path].queue_free()
		_maps.erase(path)
		_made_from.erase(path)
	if not _maps.has(path) and not _failed.has(path) and not _doing.has(path) and (path in _to_build or not _made_from.has(path)):
		_to_build.erase(path)
		_to_build.push_front(path)
	_lock.unlock()


## Gets just this map ready, until settle() or a race.
func want(path: String) -> void:
	# It may have been mended since.
	_lock.lock()
	_failed.erase(path)
	_lock.unlock()
	hurry(path)
	_only = path
	resume()


func settle() -> void:
	_only = ""


func wanted() -> String:
	return _only


## Goes to another screen through a short moment of black, which is where it is built, so that
## nobody sees the picture stop. `before` is done in the dark too. A screen that sends the player
## on to another one while it opens, as the campaign does without a career, stays dark until then.
func go(scene: String, before := Callable()) -> void:
	if _dips:
		if _opens:
			_then = scene
		return
	await _darken()
	if before.is_valid():
		before.call()
	_open(scene)


func _darken() -> void:
	_dips = true
	if _black == null:
		var over := CanvasLayer.new()
		over.layer = 120
		add_child(over)
		_black = ColorRect.new()
		_black.color = Color.BLACK
		over.add_child(_black)
		_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.gui_disable_input = true
	_black.show()
	_black.modulate.a = 0.0
	await _dip_to(1.0, DIP.x)


func _open(scene: String) -> void:
	_opens = true
	_then = scene
	while _then:
		var to := _then
		_then = ""
		if to == RACE and Racers.wanted and not Net.racing and not TrackLayout.from_editor:
			await Racers.make_ahead(self, layout_of(TrackLayout.current_path) if map_ready(TrackLayout.current_path) else null)
		if not _then and to in [RACE, REPLAY]:
			await _warm_up.finish()
		if _then:
			Racers.drop_ahead()
			continue
		if to == RACE:
			# What was there goes first, so that one picture doesn't have to do both.
			get_tree().unload_current_scene()
			await get_tree().process_frame
		get_tree().change_scene_to_file(to)
		for i in 4:
			await get_tree().process_frame
	_opens = false
	get_tree().root.gui_disable_input = false
	_dips = false
	await _dip_to(0.0, DIP.y)
	if not _dips:
		_black.hide()


func _dip_to(dark: float, seconds: float) -> void:
	var dip := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	dip.tween_property(_black, "modulate:a", dark, seconds)
	await dip.finished
	# One picture that is all black, before anything is built.
	if dark == 1.0:
		await get_tree().process_frame
		await get_tree().process_frame


## Goes to the race on TrackLayout.current_path, over the loading screen if its map isn't ready.
## `before` is done in the dark, see go().
func to_race(before := Callable(), screen := RACE) -> void:
	if _going:
		return
	_going = true
	race_screen = screen
	var online := Net.racing
	# Another screen may still be opening, as when a race online starts right then.
	while _dips:
		await get_tree().process_frame
	await _darken()
	if before.is_valid():
		before.call()
	var began := Time.get_ticks_msec()
	if _is_made(TrackLayout.current_path):
		_pause = true
		while building() and Time.get_ticks_msec() - began < MOMENT * 1000.0:
			await get_tree().process_frame
	_going = false
	if online and not Net.racing:
		# It is over already.
		_open(Net.SCREEN)
	elif is_set(TrackLayout.current_path):
		_open(race_screen)
	else:
		LoadingScreen.wants = TrackLayout.current_path
		_open(LOADING)


## Every map that is ready.
func ready_maps() -> Array[String]:
	var all: Array[String] = []
	_lock.lock()
	all.assign(_maps.keys())
	_lock.unlock()
	return all


## Those that can be shown without the picture stopping for it.
func shown_maps() -> Array[String]:
	return ready_maps().filter(_warm_up.has_drawn)


## Whether files, ships or maps are being got ready right now, on other threads.
func building() -> bool:
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


## Whether there is still something to get ready before Opening can be left: the garages, and the
## map behind the main menu.
func busy() -> bool:
	return not _halls_made or not _warm_up.has_places() or _places_left() > 0 or _warm_up.drawn() < 1 and _failed.size() < _total.z


## How far along it is, 0 to 1, going by how long each part takes.
func progress() -> float:
	var left := _left()
	var done := Vector3.ONE - Vector3(left) / Vector3(_total.max(Vector3i.ONE))
	if is_first():
		return done.x * FIRST_FILES + done.y * FIRST_SHIPS + (1.0 - FIRST_FILES - FIRST_SHIPS) * (1.0 - _first_left() / float(_first_most))
	return done.x * PART_FILES + done.y * PART_SHIPS + (PART_MAP if left.z < _total.z and not building() else 0.0) + _warm_up.share() * PART_DRAWN


## What it is busy with, in words.
func doing() -> String:
	if _lead != "" or _holds:
		return "Loading the main menu"
	if not _halls_made or _warm_up.wants_place():
		return "Loading the garages"
	return "Loading the maps" if _pilots_made else "Loading the pilots"


## The finished map for a track file, or null if it has to be built on the spot.
## The rest waits, so that nothing gets in the way of the race.
func take(path: String) -> Track:
	_warm_up.pause()
	_stop()
	_only = ""
	if not _maps.has(path):
		return null
	var map: Track = _maps[path]
	_maps.erase(path)
	if _made_from[path] != FileAccess.get_file_as_string(path):
		_made_from.erase(path)
		map.free()
		return null
	return map


## Keeps a map that is done with for now.
func give_back(path: String, map: Track) -> void:
	if not _made_from.has(path) or map_ready(path):
		return
	if map.get_parent():
		map.get_parent().remove_child(map)
	_lock.lock()
	_maps[path] = map
	_lock.unlock()


func map_ready(path: String) -> bool:
	_lock.lock()
	var found := _maps.has(path)
	_lock.unlock()
	return found


## The road of a finished map.
func layout_of(path: String) -> TrackLayout:
	_lock.lock()
	var layout: TrackLayout = _maps[path].layout
	_lock.unlock()
	return layout


## Lends a map to WarmUp or the main menu, which give it back by themselves.
func lend(path: String) -> Track:
	_lock.lock()
	var map: Track = _maps[path]
	_maps.erase(path)
	_lock.unlock()
	return map


## Lets the background thread finish the one thing it is doing.
func _stop() -> void:
	if _task < 0:
		return
	_lock.lock()
	_pause = true
	_lock.unlock()
	ToCard.be_gentle(false)
	# It may itself be waiting for the graphics card's queue, which this thread runs.
	while not WorkerThreadPool.is_task_completed(_task):
		RenderingServer.force_sync()
		OS.delay_usec(200)
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _next(list: Array[String]) -> String:
	_lock.lock()
	var path: String = "" if _pause or list.is_empty() else list.pop_front()
	_lock.unlock()
	return path


## The threads that files, ships and maps are being got ready on.
func busy_threads() -> Array:
	_lock.lock()
	var all := _threads.keys()
	_lock.unlock()
	return all


func _is_on(busy: bool) -> void:
	_lock.lock()
	if busy:
		_threads[OS.get_thread_caller_id()] = true
	else:
		_threads.erase(OS.get_thread_caller_id())
	_lock.unlock()


func _work() -> void:
	_is_on(true)
	_work_on()
	_is_on(false)


func _work_on() -> void:
	if _lead != "" and not map_ready(_lead):
		for id in _lead_ships:
			ShipBuild.make_ahead(id)
		_build_one(0)
		var menu := load(WarmUp.MENU)
		_lock.lock()
		_files.append(menu)
		_lock.unlock()
		return
	_load_all(_to_load)
	while true:
		var ship := _next(_to_make)
		if ship == "":
			break
		ShipBuild.make_ahead(ship)
	# A race that waits needs neither garages nor pilots.
	if _only == "":
		_make_garages()
	if not _maps_too:
		return
	_load_all(_to_load_for_maps)
	# Maps have nothing to do with each other, so several are built at once.
	_lock.lock()
	var firsts := _to_build.filter(func(path: String) -> bool: return path in _first).size() if _only == "" and Opening.on else 0
	# No more than that in one go, as the menu may be there before they are done.
	var count := 0 if _pause else mini(firsts, FIRST_AT_ONCE) if firsts else mini(_to_build.size(), 1 if _only or _made_from.is_empty() else MAPS_AT_ONCE)
	_lock.unlock()
	if count:
		# At high priority: this task holds a low one's place, and small processors have only one.
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_build_one, count, clampi(OS.get_processor_count() / 2 - 1, 1, count), true))


func _load_all(list: Array[String]) -> void:
	while true:
		var path := _next(list)
		if path == "":
			break
		# A ship model with its ShipShape written down is never needed itself.
		if path.ends_with(".glb") and ResourceLoader.exists(ShipShape.path_for(path)) and ShipBuild.has_shape(path):
			continue
		var file := load(path)
		_lock.lock()
		_files.append(file)
		_lock.unlock()


func _is_paused() -> bool:
	_lock.lock()
	var paused := _pause
	_lock.unlock()
	return paused


## The halls the menus stand in, which are kept from the first time on, and the racers who will
## be in the race hall, one at a time.
func _make_garages() -> void:
	if _is_paused():
		return
	if not _halls_made:
		PlaceHall.make_ahead()
		GaragePlace.make_ahead()
		CareerShedPlace.make_ahead()
		CareerShedTrip.make_ahead()
		_halls_made = true
	if not Career.now.is_empty():
		GarageWork.make_ahead()
		for id in GarageCareer.first_racers():
			if _is_paused():
				return
			RacerLooks.outfit(id)
			GarageHabits.make_ahead(id)
	_pilots_made = true


func _build_one(_index: int) -> void:
	# The first one is often built on the thread that hands them out.
	var known := OS.get_thread_caller_id() in busy_threads()
	_is_on(true)
	_build_next()
	if not known:
		_is_on(false)


func _build_next() -> void:
	_lock.lock()
	var path: String = "" if _pause or _to_build.is_empty() else _to_build.pop_front()
	_doing[path] = true
	_lock.unlock()
	if path == "":
		return
	var text := FileAccess.get_file_as_string(path)
	var layout := TrackLayout.load_file(path)
	if not layout.errors.is_empty():
		_lock.lock()
		_failed[path] = true
		_doing.erase(path)
		_lock.unlock()
		return
	var map := Track.new()
	map.name = "Track"
	map.build(layout)
	_lock.lock()
	_maps[path] = map
	_made_from[path] = text
	_doing.erase(path)
	_lock.unlock()
