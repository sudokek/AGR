extends Node
## Gets the game ready, in this order: what Opening and the main menu need, the garages with the
## ships, the pilots, and then the maps, one after the other. Opening can be left as soon as the
## garages are there, and everything after that goes on behind the menus. WarmUp draws it all once
## out of sight. A race on a map that isn't ready goes through the loading screen, see to_race().
## After a race its map is kept for the next one.

const MAPS := "res://tracks/game"
## What the menus and the garages need, and what only the maps do, which comes after the pilots.
const FOLDERS: Array[String] = ["res://assets/ships", "res://assets/parts", "res://assets/prompts/keys", "res://assets/prompts/ps4", "res://assets/prompts/ps5", "res://assets/prompts/xbox", "res://assets/audio"]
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
var _first_key := ""


func _ready() -> void:
	for file in DirAccess.get_files_at(DataPack.on_disk(MAPS)):
		if file.ends_with(".json"):
			_to_build.append(MAPS.path_join(file))
	# A different one behind the menu each time.
	_to_build.shuffle()
	if not _is_seen():
		_first_key = _seen_key()
		_pick_first()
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
	if _first and _first_left() == 0:
		# Not if the graphics settings were changed meanwhile.
		if _first_key == _seen_key():
			_remember()
		_lock.lock()
		_first.clear()
		_lock.unlock()


## What the graphics card gets ready depends on the game, on the card with its driver, and on
## how the picture is put together.
func _seen_key() -> String:
	var window := get_window()
	return str([_shaders(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_driver_name(), OS.get_video_adapter_driver_info(), window.msaa_3d, window.scaling_3d_mode, window.use_taa, window.use_hdr_2d])


## All shaders as one short text. An update that changes none of them needs no long start.
func _shaders() -> String:
	var all := PackedStringArray()
	for file in ResourceLoader.list_directory("res://shaders"):
		if file.ends_with(".gdshader"):
			all.append(FileAccess.get_md5("res://shaders".path_join(file)))
	all.sort()
	return Updater.version() if all.is_empty() or "" in all else "".join(all).md5_text()


func _is_seen() -> bool:
	var file := ConfigFile.new()
	return file.load(SEEN) == OK and _seen_key() in file.get_value("drawn", "for", [])


func _remember() -> void:
	var file := ConfigFile.new()
	file.load(SEEN)
	var all: Array = file.get_value("drawn", "for", [])
	all.erase(_seen_key())
	all.append(_seen_key())
	file.set_value("drawn", "for", all.slice(-SEEN_MOST))
	file.save(SEEN)


## One map of every world comes before the others.
func _pick_first() -> void:
	var worlds := {}
	for path in _to_build:
		var planet: String = MapList.one(path.get_file().get_basename()).get("planet", "")
		if not worlds.has(planet):
			worlds[planet] = path
	_first.assign(worlds.values())
	for path in _first:
		_to_build.erase(path)
	_to_build = _first + _to_build


## How many maps and garages of a first start still have to be drawn.
func _first_left() -> int:
	return _warm_up.places_left() + _first.filter(func(path: String) -> bool: return not _warm_up.has_drawn(path) and not has_failed(path)).size()


## Whether this is a first start that isn't done with what comes first.
func is_first() -> bool:
	return not _first.is_empty()


## Whether the game is starting, behind its loading screen, and not on the way to a race.
func at_start() -> bool:
	var scene := get_tree().current_scene
	return _only == "" and (scene == null or scene.scene_file_path == LOADING or Opening.dark)


## Gets this map and these ships ready first, and then nothing until go_on().
func lead(path: String, ships: Array) -> void:
	hurry(path)
	_lead = path
	_lead_ships.assign(ships.filter(func(id: String) -> bool: return Fleet.has(id)))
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
	return not _halls_made or not _warm_up.has_places() or is_first() and _warm_up.places_left() > 0 or _warm_up.drawn() < 1 and _failed.size() < _total.z


## How far along it is, 0 to 1, going by how long each part takes.
func progress() -> float:
	var left := _left()
	var done := Vector3.ONE - Vector3(left) / Vector3(_total.max(Vector3i.ONE))
	if _first:
		return done.x * FIRST_FILES + done.y * FIRST_SHIPS + (1.0 - FIRST_FILES - FIRST_SHIPS) * (1.0 - _first_left() / float(_first_all()))
	return done.x * PART_FILES + done.y * PART_SHIPS + (PART_MAP if left.z < _total.z and not building() else 0.0) + _warm_up.share() * PART_DRAWN


## What it is busy with, in words.
func doing() -> String:
	if _lead != "" or _holds:
		return "Loading the main menu"
	if not _halls_made or _warm_up.wants_place():
		return "Loading the garages"
	return "Loading the maps" if _pilots_made else "Loading the pilots"


func _first_all() -> int:
	return _first.size() + WarmUp.PLACES_ALL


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


func _work() -> void:
	if _lead != "" and not map_ready(_lead):
		for id in _lead_ships:
			ShipBuild.make_ahead(id)
		_build_one(0)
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
