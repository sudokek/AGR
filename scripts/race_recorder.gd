class_name RaceRecorder
extends Node
## Writes a whole race against the racers to a file, every ship from the start until some
## seconds after the player is home, so that television can show it again. Only on a computer
## that has a folder for them beside its saves. A race is kept once the player finishes it.
## What the hall's big screen shows is a RaceTape, which is only in memory.

const FOLDER := "user://tapes"
## Physics ticks between two notes. 6 of them is 20 notes a second.
const EVERY := 6
## Numbers in a note of one ship: where it is, how it is turned, how far along the road, and
## what it is up to: 1 alive, 2 boosting, 4 home.
const SIZE := 9
## Seconds that go on after the player is over the line.
const AFTER := 12.0

var race: Node
var _ships: Array[Ship] = []
var _notes := PackedFloat32Array()
var _ticks := 0
var _last := 0.0
var _after := 0.0
var _is_kept := false


static func is_wanted() -> bool:
	return DirAccess.dir_exists_absolute(FOLDER) and not Net.racing and not Career.racing()


func _physics_process(delta: float) -> void:
	var racers: Racers = race.racers
	if not racers.running or racers.clock < _last:
		# Begun again.
		_notes.clear()
		_ticks = 0
		_after = 0.0
		_is_kept = false
	_last = racers.clock
	if not racers.running or _is_kept:
		return
	if _ships.is_empty():
		_ships.assign(racers.everybody())
	if _ticks % EVERY == 0:
		for ship in _ships:
			var there := ship.seen_at()
			var turned := there.basis.get_rotation_quaternion()
			_notes.append_array([there.origin.x, there.origin.y, there.origin.z, turned.x, turned.y, turned.z, turned.w, ship.s, float(int(ship.alive) + 2 * int(ship.boosting) + 4 * int(ship.finished))])
	_ticks += 1
	if race.ship.finished:
		_after += delta
		if _after >= AFTER:
			_keep()


func _exit_tree() -> void:
	if race.ship.finished and not _is_kept and not _notes.is_empty():
		_keep()


func _keep() -> void:
	_is_kept = true
	var racers: Racers = race.racers
	var ships := []
	for ship in _ships:
		ships.append({"id": ship.racer, "look": ShipBuild.load_choice() if ship == race.ship else ship.look, "time": racers.times.get(ship, 0.0), "player": ship == race.ship})
	var track := TrackLayout.current_path.get_file().get_basename()
	var on := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "%s/%s %s.tape" % [FOLDER, track, on]
	var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return
	file.store_var({"track": track, "shape": race.ship.layout.lap().shape(), "on": on, "every": EVERY, "size": SIZE, "ships": ships, "hazards": racers.hazards.record(0.0) if racers.hazards else []})
	file.store_var(_notes)
	file.close()
	race.hud.show_under("Race recorded for TV")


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
