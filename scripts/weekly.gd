class_name Weekly
extends RefCounted
## The track of the week: one track and one ship for everybody, from Monday 00:00 UTC to the
## next. No server hands it out. Every computer makes the same one from the number of the week,
## see WeeklyMaker, and keeps it in a file of its own, so that best times and ghosts work
## as on any other map.

const DIR := "user://weekly"
const NAME := "week_"
const DAY := 86400
const WEEK := 7 * DAY
## 1 January 1970 was a Thursday, so a Monday is this many days off.
const MONDAY := 3 * DAY
## From this week on it can also be the ship of one of the twelve new racers. Before that it is one
## of the first 32, so that a week that has begun keeps its ship. It is the week of 4 January 2027.
const ALL_FROM := 2975

## The ship of the week while the race is on that track, which the player flies then. Their own
## choice stays as it is.
static var flown := ""
static var _task := -1
## The week it is making.
static var _making := 0
## Tells the background thread to leave it for now.
static var _stop := false
## Weeks that nothing came of, so that it isn't tried over and over.
static var _gave_up := {}
## What the menus show of a week, by its number.
static var _known := {}


static func number() -> int:
	return floori((Time.get_unix_time_from_system() + MONDAY) / WEEK)


## How long the week still goes, in words.
static func time_left() -> String:
	var left := (number() + 1) * WEEK - MONDAY - Time.get_unix_time_from_system()
	var many := ceili(left / DAY) if left > DAY else maxi(ceili(left / 3600.0), 1)
	return "%d %s%s left" % [many, "day" if left > DAY else "hour", "" if many == 1 else "s"]


## What its files and ghosts are called, like the ids of the other maps.
static func id(week := number()) -> String:
	return NAME + str(week)


static func owns(track: String) -> bool:
	return track.begins_with(NAME) and track.trim_prefix(NAME).is_valid_int()


static func path_of(track: String) -> String:
	return DIR.path_join(track + ".json")


## Whether that is the file of a week.
static func is_file(path: String) -> bool:
	return path.get_base_dir() == DIR


## This week's as {id, name, path, planet, world, hard, ship}, like MapList has the others.
## Empty until it is made, which this starts, on another thread.
static func current() -> Dictionary:
	var week := number()
	var found := _read(week)
	if not found.is_empty() or _gave_up.has(week):
		return found
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return {}
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _making == week and not _stop:
			_gave_up[week] = true
			return {}
	_stop = false
	_making = week
	_task = WorkerThreadPool.add_task(_make.bind(week))
	return {}


## Whether there is none this week, as it couldn't be made or written down.
static func is_missing() -> bool:
	return _gave_up.has(number())


## The ship for a race on this track, or none if it is any other track.
static func ship_for(path: String) -> String:
	return _read(path.get_file().get_basename().trim_prefix(NAME).to_int()).get("ship", "") if is_file(path) else ""


## Leaves it until the next time somebody wants it, so that nothing gets in the way of a race.
static func pause() -> void:
	_stop = true


static func _read(week: int) -> Dictionary:
	if not _known.has(week):
		var path := path_of(id(week))
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		# One from before the game made them in another way isn't the one that others have.
		if not data is Dictionary or data.get("maker") != float(WeeklyMaker.VERSION):
			return {}
		var ships := Fleet.racers().filter(func(ship: String) -> bool: return week >= ALL_FROM or not ship in Fleet.NEWEST)
		ships.sort()
		_known[week] = {"id": id(week), "name": str(data.name), "path": path, "planet": MapList.planet_of(data.scenery),
			"world": Scenery.KINDS[data.scenery[0]].name, "hard": 0.0, "ship": ships[WeeklyMaker.pick(ships.size(), week, "ship")]}
	return _known[week]


static func _make(week: int) -> void:
	var made := WeeklyMaker.make(week, func() -> bool: return _stop)
	if made.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	# Under another name first, so that nobody reads half of it.
	var path := path_of(id(week))
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(made, "\t"))
		file.close()
		DirAccess.rename_absolute(path + ".new", path)
