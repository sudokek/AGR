class_name Replays
## Every race the player drove, as RaceRecorder wrote it down. Those they want to keep for good
## are in a folder of their own. The player can set a limit for the room they and the ghosts take
## together, which is never passed: the worst go before a new one is saved.

const KEPT := RaceRecorder.FOLDER + "/kept"
## Where the campaign's races go while replay ghosts are off: the hall's big screen needs some.
const TEMPORARY := RaceRecorder.FOLDER + "/campaign"
## A map that has changed since, or is gone, as it was in the race that is shown.
const MAPS := "user://replay_maps"
## What each kind is called.
const KINDS := {"race": "Arcade", "career": "Career", "online": "Online", "3 laps": "3 laps", "best lap": "Best lap"}
const MB := 1000000.0
## How bad a race was: what the last place counts, what MOST_CRASHES wrecks count, and what a
## time counts that is SLOW (as a share) behind the player's best on that map.
const LAST := 1.0
const CRASHED := 0.6
const MOST_CRASHES := 3.0
const TOO_SLOW := 0.6
const SLOW := 0.3

## What was read already, by path. A race takes a moment to open, and there may be thousands.
static var _known := {}
## A race is saved on another thread, maybe while the list of them is open.
static var _lock := Mutex.new()


## All of them, the newest first, each as its file describes it, with its "file_at", its
## "bytes" and whether it is "kept" for good.
static func all() -> Array[Dictionary]:
	_lock.lock()
	var found: Array[Dictionary] = []
	for folder: String in [RaceRecorder.FOLDER, TEMPORARY, KEPT]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tape"):
				var one := _one(folder.path_join(file))
				if one:
					found.append(one)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.on > b.on)
	_lock.unlock()
	return found


static func _one(path: String) -> Dictionary:
	var when := FileAccess.get_modified_time(path)
	if _known.has(path) and _known[path].when == when:
		return _known[path]
	var one := RaceRecorder.head_of(path)
	if one.is_empty():
		return {}
	var mine := {}
	for ship: Dictionary in one.ships:
		if ship.get("player", false):
			mine = ship
	# Tapes from before this page say less about themselves.
	one.merge({"kind": "race", "map": str(one.get("track", "")).capitalize(), "on": "", "path": "res://tracks/game/%s.json" % one.get("track", ""), "best": 0.0, "crashes": 0, "harm": 0.0, "result": "finished", "time": float(mine.get("time", 0.0)), "of": one.ships.size(), "is_old": not one.has("kind")})
	if not one.has("place"):
		one.place = 1 + one.ships.filter(func(ship: Dictionary) -> bool: return ship.time > 0.0 and ship.time < one.time).size()
	one.ship = str((mine.get("look", {}) as Dictionary).get("name", ""))
	one.merge({"file_at": path, "bytes": FileAccess.get_size(path), "kept": path.begins_with(KEPT), "is_temporary": path.begins_with(TEMPORARY), "when": when}, true)
	# Only the list is kept in memory.
	for part: String in ["ships", "hazards", "file"]:
		one.erase(part)
	_known[path] = one
	return one


static func is_race(one: Dictionary) -> bool:
	return one.of > 0


## Marks one to be kept for good, or not any more. Says whether that worked.
static func keep(one: Dictionary, on: bool) -> bool:
	DirAccess.make_dir_recursive_absolute(KEPT)
	var to: String = (KEPT if on else RaceRecorder.FOLDER).path_join(str(one.file_at).get_file())
	return not FileAccess.file_exists(to) and DirAccess.rename_absolute(one.file_at, to) == OK


static func delete(one: Dictionary) -> bool:
	_known.erase(one.file_at)
	return DirAccess.remove_absolute(one.file_at) == OK


## The room all of them take (bytes).
static func size_of(list: Array[Dictionary]) -> int:
	return list.reduce(func(sum: int, one: Dictionary) -> int: return sum + int(one.bytes), 0)


static func in_words(bytes: float) -> String:
	if bytes < MB:
		return "%d KB" % ceili(bytes / 1000.0)
	return "%.1f GB" % (bytes / MB / 1000.0) if bytes >= 1000.0 * MB else "%.1f MB" % (bytes / MB)


## How many ghosts there are, and the room they take (bytes).
static func ghosts(folder := Ghost.DIR) -> Vector2i:
	var sum := Vector2i.ZERO
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			sum += Vector2i(1, FileAccess.get_size(folder.path_join(file)))
		for inner in DirAccess.get_directories_at(folder):
			sum += ghosts(folder.path_join(inner))
	return sum


## The limit (bytes), or 0 for none.
static func most() -> int:
	return int(Settings.of("replay_space")) * int(MB)


## By how much they and the ghosts would be over the limit with `need` more bytes.
static func too_much(list: Array[Dictionary], need := 0) -> int:
	return maxi(size_of(list) + ghosts().y + need - most(), 0) if most() > 0 else 0


## Those that have to go for `need` more bytes, never the one at `spared`.
static func to_go(list: Array[Dictionary], need := 0, spared := "") -> Array[Dictionary]:
	var over := too_much(list, need)
	var going: Array[Dictionary] = []
	for one in worst_first(list):
		if over <= 0:
			break
		if one.file_at != spared:
			going.append(one)
			over -= int(one.bytes)
	return going


## Deletes the worst until `need` more bytes fit under the limit, and says whether they do now.
## They don't where the ghosts and those kept for good fill it. Then none goes for nothing.
static func make_room(need := 0, spared := "") -> bool:
	_lock.lock()
	var list := all()
	var over := too_much(list, need)
	var going := to_go(list, need, spared)
	var fits := size_of(going) >= over
	if not fits and need > 0:
		going = to_go(list)
	for one in going:
		if not delete(one):
			fits = false
	_lock.unlock()
	return fits


## Of the temporary ones only those stay that the big screen may show: the last race and the best
## of this career. Once replay ghosts are on again they are replays like any other.
static func tidy() -> void:
	_lock.lock()
	var list := all().filter(func(one: Dictionary) -> bool: return one.is_temporary)
	if Settings.of("replays"):
		for one in list:
			DirAccess.rename_absolute(one.file_at, RaceRecorder.FOLDER.path_join(str(one.file_at).get_file()))
	elif list:
		var best := list.filter(func(one: Dictionary) -> bool: return one.result == "finished" and one.get("career") == list[0].get("career"))
		best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.place < b.place if a.place != b.place else a.on > b.on)
		best = best.slice(0, RaceReplay.BEST)
		for one in list.slice(1):
			if one not in best:
				delete(one)
	_lock.unlock()


## Before a page is left on which the limit was set: asks if some have to go for it, and goes
## back to the limit `before` if they shouldn't. Then goes on with `then`.
static func ask_to_fit(page: Control, before: Variant, then: Callable) -> void:
	var going := to_go(all()) if Settings.of("replay_space") != before else ([] as Array[Dictionary])
	if going.is_empty():
		then.call()
		return
	AskBox.ask(page, "Delete the %s to fit into %s?" % ["worst %d replays" % going.size() if going.size() > 1 else "worst replay", Settings.text("replay_space")], [
		["Delete", func() -> void:
			make_room()
			then.call()],
		["Undo the limit", func() -> void:
			Settings.set_value("replay_space", before)
			then.call()]])


## Those that may go, in that order: low places, wrecks and slow times first, and of two just
## as bad the older one. Time trials come last, as they take next to no room.
static func worst_first(list: Array[Dictionary]) -> Array[Dictionary]:
	var quickest := {}
	for one in list:
		if one.best > 0.0:
			quickest[one.track] = minf(quickest.get(one.track, INF), one.best)
	# One from before this page may be meant for television, so it only goes by hand.
	var going := list.filter(func(one: Dictionary) -> bool: return not one.kept and not one.is_old)
	var bad := {}
	for one in going:
		bad[one.file_at] = badness(one, quickest.get(one.track, 0.0)) + (10.0 if is_race(one) else 0.0)
	going.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var by: float = bad[a.file_at] - bad[b.file_at]
		return by > 0.0 if absf(by) > 0.0001 else a.on < b.on)
	return going


## `quickest` is the player's best lap on that map in all of them.
static func badness(one: Dictionary, quickest: float) -> float:
	var sum := 0.0
	if is_race(one):
		sum += LAST * (1.0 if one.result != "finished" else (one.place - 1.0) / maxf(one.of - 1.0, 1.0))
	sum += CRASHED * minf(one.crashes / MOST_CRASHES, 1.0)
	sum += TOO_SLOW * (clampf((one.best / quickest - 1.0) / SLOW, 0.0, 1.0) if one.best > 0.0 and quickest > 0.0 else 1.0)
	return sum


## The file of the map to show it on: the map itself, or if that isn't the same any more the
## one that came with the race. Empty if there is neither.
static func map_for(one: Dictionary) -> String:
	if FileAccess.file_exists(one.path) and TrackLayout.load_file(one.path).shape() == one.get("shape"):
		return one.path
	var text := str(RaceRecorder.head_of(one.file_at).get("file", ""))
	if text == "":
		return ""
	DirAccess.make_dir_recursive_absolute(MAPS)
	var path := MAPS.path_join(str(one.track).validate_filename() + ".json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(text)
	file.close()
	return path if TrackLayout.load_file(path).errors.is_empty() else ""
