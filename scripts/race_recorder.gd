class_name RaceRecorder
extends Node
## Writes every race the player drives to a file, every ship from the start until some seconds
## after the player is home, for the Replays page (see Replays) and for television. A race is
## kept as soon as the player is done with it, and once more with the seconds after that, also
## if they leave or begin again before those are over. One they leave is kept from its first
## full lap on.
## What the hall's big screen shows is a RaceTape, which is only in memory.

const FOLDER := "user://tapes"
## Physics ticks between two notes. 6 of them is 20 notes a second.
const EVERY := 6
## Numbers in a note of one ship: where it is, how it is turned, how far along its road, and
## what it is up to: 1 alive, 2 boosting, 4 home, 8 there to see, and 16 times the number of the
## road it is on, from 1 on (see TrackLayout.roads). Tapes from before 0.28 have only the first three.
const SIZE := 9
const ALIVE := 1
const BOOSTING := 2
const HOME := 4
const SEEN := 8
const ROAD := 16
## Seconds that go on after the player is over the line, or out.
const AFTER := 12.0
## Laps without end aren't noted for longer than this (s).
const LONGEST := 3600.0

var race: Node
## The player's own ship, and what it looked like at the start.
var _own: Ship
var _look := {}
var _ships: Array[Ship] = []
var _roads: Array[TrackLayout] = []
var _notes := PackedFloat32Array()
var _ticks := 0
var _after := 0.0
## Seconds into the race when it was first noted: online somebody may come late.
var _from := 0.0
var _laps: Array[float] = []
var _crashes := 0
## The file this race is in. Empty until the player is done.
var _path := ""
var _on := ""
## Whether the seconds after the finish are in it too.
var _is_whole := false
var _task := -1
## Whether the player is still to be told that it is saved.
var _tells := false


static func is_wanted() -> bool:
	return not TrackLayout.from_editor and not Net.watching and (Settings.of("replays") or Career.racing())


func _ready() -> void:
	_own = race.racers.own() if race.racers else race.ship
	_roads = _own.layout.lap().roads()
	_own.lap_line_crossed.connect(_on_line)
	_own.died.connect(func(_speed: Vector3) -> void: _crashes += 1)


func _on_line() -> void:
	# The race has worked out by now how long that lap took. The last one goes on after the finish.
	if _own.lap >= 2 and not _is_whole and _path == "" and _ticks:
		_laps.append(race.last_lap)


func _physics_process(delta: float) -> void:
	var racers: Racers = race.racers
	if _is_whole or not (racers.running if racers else not _own.held):
		return
	if _ships.is_empty():
		_ships.assign(racers.everybody() if racers else [_own] as Array[Ship])
		_look = (_own.look if _own.look else ShipBuild.load_choice()).duplicate(true)
		_from = racers.clock if racers else 0.0
	if _ticks % EVERY == 0 and _ticks < LONGEST * Engine.physics_ticks_per_second:
		for ship in _ships:
			var there := ship.seen_at()
			var turned := there.basis.get_rotation_quaternion()
			var what := ALIVE * int(ship.alive) + BOOSTING * int(ship.boosting) + HOME * int(ship.finished) + SEEN * int(ship.visible) + ROAD * (_roads.find(ship.layout) + 1)
			_notes.append_array([there.origin.x, there.origin.y, there.origin.z, turned.x, turned.y, turned.z, turned.w, ship.s, float(what)])
	_ticks += 1
	if _path == "":
		if _own.finished or racers and racers.outs.has(_own):
			_name_it()
			_write()
			_tells = racers and not Net.racing and not Career.racing()
		return
	if _tells and WorkerThreadPool.is_task_completed(_task):
		_tells = false
		# It isn't where there is no room for it.
		if FileAccess.file_exists(_path):
			race.hud.show_under("Race saved in Replays")
	_after += delta
	if _after >= AFTER:
		_is_whole = true
		_write()


func _exit_tree() -> void:
	end()
	_wait()


## The race is over, or begins again: writes it once more, with all that came after the finish.
func end() -> void:
	if not _is_whole and _ticks and (_path or _laps):
		_name_it()
		_is_whole = true
		_write()
	_ships.clear()
	_notes = PackedFloat32Array()
	_laps.clear()
	_ticks = 0
	_after = 0.0
	_crashes = 0
	_path = ""
	_tells = false
	_is_whole = false


func _name_it() -> void:
	if _path == "":
		_on = Time.get_datetime_string_from_system().replace(":", "-")
		_path = "%s/%s %s.tape" % [FOLDER if Settings.of("replays") else Replays.TEMPORARY, _track(), _on]


func _track() -> String:
	return TrackLayout.current_path.get_file().get_basename()


## What is said about it. Replays lists them by this alone.
func _describe() -> Dictionary:
	var racers: Racers = race.racers
	var ships := []
	for ship in _ships:
		ships.append({"id": ship.racer, "name": racers.name_of(ship) if racers else Net.my_name(), "look": _look if ship == _own else ship.look, "time": racers.times.get(ship, 0.0) if racers else 0.0, "player": ship == _own})
	var three: bool = race.three
	var time: float = racers.times.get(_own, 0.0) if racers else race.lap_time if three and _own.finished else 0.0
	return {
		"track": _track(), "shape": _own.layout.lap().shape(), "on": _on, "every": EVERY, "size": SIZE, "ships": ships,
		"hazards": racers.hazards.record(0.0) if racers and racers.hazards else [],
		"kind": "career" if Career.racing() else "online" if Net.racing else "race" if racers else "3 laps" if three else "best lap",
		"event": str(Career.race.get("name", "")) if Career.racing() else "", "career": int(Career.now.get("began", 0)) if Career.racing() else -1,
		"path": TrackLayout.current_path, "map": _own.layout.lap().track_name, "file": _map_file(),
		"result": "finished" if _own.finished or not racers and not three else "wrecked" if not racers and not _own.alive or racers and racers.outs.has(_own) else "left",
		"place": _own.place if racers else 0, "of": _ships.size() if racers else 0,
		"time": time, "laps": _laps.duplicate(), "best": _laps.min() if _laps else 0.0,
		"crashes": _crashes, "harm": _own.harmed / _own.stats.max_energy,
		"difficulty": Settings.of("difficulty") if racers and not Net.racing else "",
		"game": Updater.version() if Updater.version() else Ghost.PROJECT, "from": _from, "long": _ticks / float(Engine.physics_ticks_per_second),
	}


## The map as it was, so that the race can be shown when the map has changed or is gone.
func _map_file() -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TrackLayout.current_path))
	if data is Dictionary:
		data.big = _own.layout.lap().big
		return JSON.stringify(data)
	return ""


## On another thread, as this takes longer than a frame.
func _write() -> void:
	_wait()
	_task = WorkerThreadPool.add_task(_save.bind(_path, _describe(), _notes.duplicate(), _is_whole))


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Beside the old one first, so that a race is never lost halfway.
static func _save(path: String, about: Dictionary, notes: PackedFloat32Array, is_whole: bool) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var part := path + ".part"
	var file := FileAccess.open_compressed(part, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		push_warning("The replay couldn't be written")
		return
	file.store_var(about)
	file.store_var(notes)
	var fine := file.get_error() == OK
	file.close()
	# The race was written once before, as the player came home.
	var more := FileAccess.get_size(part) - (FileAccess.get_size(path) if FileAccess.file_exists(path) else 0)
	if fine and not Replays.make_room(more, path):
		DirAccess.remove_absolute(part)
	elif not fine or DirAccess.rename_absolute(part, path) != OK:
		DirAccess.remove_absolute(part)
		push_warning("The replay couldn't be written")
	elif is_whole:
		Replays.tidy()


## What is said about a race, without the race itself. Empty if it isn't one.
static func head_of(path: String) -> Dictionary:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var tape: Variant = file.get_var() if file else null
	return tape if tape is Dictionary and tape.get("ships") is Array else {}


## Such a race again: what is said about it, and "notes" with the numbers. Empty if it isn't one.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return {}
	var tape: Variant = file.get_var()
	var notes: Variant = file.get_var()
	if tape is not Dictionary or notes is not PackedFloat32Array:
		return {}
	return (tape as Dictionary).merged({"notes": notes})
