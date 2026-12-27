class_name Medals
## Bronze, silver and gold in Time Trial. For every map of the game three of the racers
## drove each, over one lap and over three, and whoever is quicker than one of them has that
## medal. tools/medal_runs.gd has them driven and writes a file for each map: a line of JSON
## that says who drove what in which time, and then the runs themselves. They belong to the
## game and not to the player, so they are in no list of ghosts, and never uploaded, counted
## or deleted.

const DIR := "res://data/medals"
## Goes up when the files are written in another way.
const VERSION := 1
const NAMES: Array[String] = ["Bronze", "Silver", "Gold"]
const COLORS: Array[Color] = [Color(0.86, 0.46, 0.2), Color(0.8, 0.85, 0.92), Color(1.0, 0.77, 0.16)]
## What the two kinds of runs are called in the files, true for three laps.
const KINDS := {false: "lap", true: "3lap"}
## Physics ticks between two notes of a run. 6 of them is 20 notes a second.
const EVERY := 6
## How finely a run is written down: steps in a metre, and in a whole number of a turn.
const FINE := 200.0
const TURN := 32000.0

## What the first line of each map's file says, so that a menu doesn't read them twice.
static var _heads := {}


## The runs to beat on this version of a map, bronze first, as {racer, time, at, size}. Empty
## if there are none, as on a track that somebody built.
static func of(map: String, shape: String, three: bool) -> Array:
	var head := _head_of(map)
	return head.get(KINDS[three], []) if head.get("shape") == shape else []


static func _head_of(map: String) -> Dictionary:
	if not _heads.has(map):
		var file := FileAccess.open(_path_of(map), FileAccess.READ)
		var head: Variant = JSON.parse_string(file.get_line()) if file else null
		_heads[map] = head if head is Dictionary and head.get("version") == VERSION else {}
	return _heads[map]


static func _path_of(map: String) -> String:
	return DIR.path_join(map + ".medals")


## The best medal a time is worth against these runs: 0 for bronze, 2 for gold, -1 for none.
static func earned(runs: Array, time: float) -> int:
	for i in range(runs.size() - 1, -1, -1):
		if time > 0.0 and time < runs[i].time:
			return i
	return -1


## What this time brings that the one before it, 0 for none, hadn't brought yet, as
## {medal, racer, time}. Empty if that is nothing.
static func won(map: String, shape: String, three: bool, before: float, time: float) -> Dictionary:
	var runs := of(map, shape, three)
	var medal := earned(runs, time)
	return {"medal": medal, "racer": runs[medal].racer, "time": runs[medal].time} if medal > earned(runs, before) else {}


## The best medal the player has on a map by their saved best time, -1 for none.
static func mine(map: String, path: String, three: bool) -> int:
	var head := _head_of(map)
	if head.is_empty():
		return -1
	var times := ConfigFile.new()
	times.load("user://best_laps.cfg")
	return earned(head[KINDS[three]], times.get_value(Ghost.KINDS[three][0], "%s#%s" % [path, head.shape], 0.0))


static func title(won_one: Dictionary) -> String:
	return NAMES[won_one.medal] + " medal"


## Whose time that was.
static func beaten(won_one: Dictionary) -> String:
	return "You beat %s's %s" % [name_of(won_one.racer), Hud.format_time(won_one.time)]


static func name_of(racer: String) -> String:
	var driver: String = Pilot.file().ships.get(racer, {}).get("driver", "")
	return driver if driver else str(Fleet.all()[racer].name)


## A small round medal for a button or a line of text.
static func mark(medal: int, across: float) -> Control:
	var made := Control.new()
	made.custom_minimum_size = Vector2(across, across)
	made.size = made.custom_minimum_size
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.draw.connect(func() -> void:
		var middle := made.size * 0.5
		made.draw_circle(middle, across * 0.5, COLORS[medal].darkened(0.45), true, -1.0, true)
		made.draw_circle(middle, across * 0.36, COLORS[medal], true, -1.0, true))
	return made


# --- The runs themselves ---

## A run as Ghost has them: where the ship was and how it was turned, Ghost.SIZE numbers for
## each note. Empty if there is none.
static func notes_of(map: String, run: Dictionary) -> PackedFloat32Array:
	var file := FileAccess.open(_path_of(map), FileAccess.READ)
	if file == null:
		return PackedFloat32Array()
	file.get_line()
	file.seek(file.get_position() + int(run.at))
	return unpack(file.get_buffer(int(run.size)), int(run.notes))


## Every number one after the other, each as the step from the note before, which takes the
## least room.
static func pack(run: PackedFloat32Array) -> PackedByteArray:
	var notes := run.duplicate()
	var count := notes.size() / Ghost.SIZE
	# The same turn can be written in two ways. Always the one that is near the last keeps
	# the steps small.
	for i in range(Ghost.SIZE, notes.size(), Ghost.SIZE):
		var along := 0.0
		for part in range(3, Ghost.SIZE):
			along += notes[i + part] * notes[i + part - Ghost.SIZE]
		if along < 0.0:
			for part in range(3, Ghost.SIZE):
				notes[i + part] = -notes[i + part]
	var bytes := PackedByteArray()
	bytes.resize(Ghost.SIZE * (4 + count * 2))
	for part in Ghost.SIZE:
		var from := part * (4 + count * 2)
		var fine := FINE if part < 3 else TURN
		var last := roundi(notes[part] * fine)
		bytes.encode_s32(from, last)
		for i in count:
			var here := roundi(notes[i * Ghost.SIZE + part] * fine)
			bytes.encode_s16(from + 4 + i * 2, here - last)
			last = here
	return bytes.compress(FileAccess.COMPRESSION_ZSTD)


static func unpack(packed: PackedByteArray, count: int) -> PackedFloat32Array:
	var notes := PackedFloat32Array()
	var bytes := packed.decompress(Ghost.SIZE * (4 + count * 2), FileAccess.COMPRESSION_ZSTD)
	if bytes.is_empty():
		return notes
	notes.resize(count * Ghost.SIZE)
	for part in Ghost.SIZE:
		var from := part * (4 + count * 2)
		var fine := FINE if part < 3 else TURN
		var last := bytes.decode_s32(from)
		for i in count:
			last += bytes.decode_s16(from + 4 + i * 2)
			notes[i * Ghost.SIZE + part] = last / fine
	return notes


## Writes a map's file. `found` has the runs of each kind, bronze first, as {racer, time, notes}.
static func write(map: String, shape: String, found: Dictionary) -> void:
	var head := {"version": VERSION, "map": map, "shape": shape}
	var all := PackedByteArray()
	for three: bool in found:
		var runs := []
		for run: Dictionary in found[three]:
			var bytes := pack(run.notes)
			runs.append({"racer": run.racer, "time": snappedf(run.time, 0.001), "at": all.size(), "size": bytes.size(), "notes": run.notes.size() / Ghost.SIZE})
			all.append_array(bytes)
		head[KINDS[three]] = runs
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open(_path_of(map), FileAccess.WRITE)
	file.store_line(JSON.stringify(head))
	file.store_buffer(all)
