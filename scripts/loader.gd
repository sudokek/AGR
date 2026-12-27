extends Node
## Gets the game ready in the background while the loading screen shows. Every file a race
## needs stays loaded, each map is built ahead, and WarmUp draws everything once
## out of sight. After a race its map is kept for the next one.

const MAPS := "res://tracks/game"
## What a race looks like comes first, as WarmUp needs it.
const FOLDERS: Array[String] = ["res://assets/track", "res://assets/scenery", "res://assets/ships", "res://assets/parts", "res://assets/audio", "res://assets/prompts/keys", "res://assets/prompts/ps4", "res://assets/prompts/ps5", "res://assets/prompts/xbox"]
const SCENES: Array[String] = ["res://scenes/race.tscn", "res://scenes/garage.tscn", "res://scenes/career.tscn", "res://scenes/career_shed.tscn", "res://scenes/settings.tscn"]

## How much of the wait each part is.
const PART_FILES := 0.04
const PART_SHIPS := 0.08
const PART_MAPS := 0.46
const PART_DRAWN := 0.42
## How many maps are built at the same time, on a processor with cores to spare.
const MAPS_AT_ONCE := 6

var _warm_up: WarmUp
var _task := -1
## Everything below is shared with the background thread, under the lock.
var _lock := Mutex.new()
var _files: Array[Resource] = []
var _to_load: Array[String] = []
var _to_make: Array[String] = []
var _to_build: Array[String] = []
## Finished maps by their path, and the text of the file each was built from.
var _maps := {}
var _made_from := {}
var _pause := false
## How many files, ships and maps there were to begin with.
var _total := Vector3i.ZERO


func _ready() -> void:
	for file in DirAccess.get_files_at(DataPack.on_disk(MAPS)):
		if file.ends_with(".json"):
			_to_build.append(MAPS.path_join(file))
	_to_load.assign(SCENES)
	for folder in FOLDERS:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with("/") or file.ends_with(".txt"):
				continue
			_to_load.append(folder.path_join(file))
	# The player's ship first, in case they are quick to start.
	_to_make.assign(Fleet.all().keys())
	var ship := ShipBuild.flying()
	if Fleet.has(ship):
		_to_make.erase(ship)
		_to_make.push_front(ship)
	_total = Vector3i(_to_load.size(), _to_make.size(), _to_build.size())
	_warm_up = WarmUp.new()
	add_child(_warm_up)


func _exit_tree() -> void:
	_stop()
	for map: Track in _maps.values():
		map.free()
	_maps.clear()


## Carries on where it left off. The menus call this.
func resume() -> void:
	if _task < 0 and not (_to_load.is_empty() and _to_make.is_empty() and _to_build.is_empty()):
		_pause = false
		_task = WorkerThreadPool.add_task(_work)
	_warm_up.resume()


## Whether files, ships or maps are being got ready right now, on other threads.
func building() -> bool:
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


## Whether there is still something to get ready.
func busy() -> bool:
	if building():
		return true
	return not _to_build.is_empty() or _warm_up.drawn() < _made_from.size()


## How far along it is, 0 to 1, going by how long each part takes.
func progress() -> float:
	_lock.lock()
	var left := Vector3i(_to_load.size(), _to_make.size(), _to_build.size())
	_lock.unlock()
	var done := Vector3.ONE - Vector3(left) / Vector3(_total.max(Vector3i.ONE))
	return done.x * PART_FILES + done.y * PART_SHIPS + done.z * PART_MAPS + float(_warm_up.drawn()) / maxi(_total.z, 1) * PART_DRAWN


## What it is busy with, in words.
func doing() -> String:
	_lock.lock()
	var text := "Loading models and sounds" if _to_load else "Building the ships" if _to_make else "Building the tracks" if _to_build else "Getting the graphics ready"
	_lock.unlock()
	return text


## The finished map for a track file, or null if it has to be built on the spot.
## The rest waits, so that nothing gets in the way of the race.
func take(path: String) -> Track:
	_warm_up.pause()
	_stop()
	if not _maps.has(path):
		return null
	var map: Track = _maps[path]
	_maps.erase(path)
	if _made_from[path] != FileAccess.get_file_as_string(path):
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
	while true:
		var path := _next(_to_load)
		if path == "":
			break
		# A ship model with its ShipShape written down is never needed itself.
		if path.ends_with(".glb") and ResourceLoader.exists(ShipShape.path_for(path)) and ShipBuild.has_shape(path):
			continue
		var file := load(path)
		_lock.lock()
		_files.append(file)
		_lock.unlock()
	while true:
		var ship := _next(_to_make)
		if ship == "":
			break
		ShipBuild.make_ahead(ship)
	# The halls the menus stand in, which are kept from the first time on.
	_lock.lock()
	var halls := not _pause
	_lock.unlock()
	if halls:
		PlaceHall.make_ahead()
		GaragePlace.make_ahead()
		CareerShedPlace.make_ahead()
		CareerShedTrip.make_ahead()
	# Maps have nothing to do with each other, so several are built at once.
	_lock.lock()
	var count := 0 if _pause else _to_build.size()
	_lock.unlock()
	if count:
		# At high priority: this task holds a low one's place, and small processors have only one.
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_build_one, count, clampi(OS.get_processor_count() / 2 - 1, 1, MAPS_AT_ONCE), true))


func _build_one(_index: int) -> void:
	var path := _next(_to_build)
	if path == "":
		return
	var text := FileAccess.get_file_as_string(path)
	var layout := TrackLayout.load_file(path)
	if not layout.errors.is_empty():
		return
	var map := Track.new()
	map.name = "Track"
	map.build(layout)
	_lock.lock()
	_maps[path] = map
	_made_from[path] = text
	_lock.unlock()
