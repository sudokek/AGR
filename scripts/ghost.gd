class_name Ghost
extends Node3D
## The fastest run of a time trial, driven again by a see-through copy of the ship that
## drove it: a lap, or all three of them. It notes down where the player is all the time,
## and keeps the best runs of each map as files, those of online races too. Those also say what the player did, and
## the racers learn paths from them (tools/learn_paths.gd). A file is a line of JSON that
## says whose run it is, on which map and how long it took, and then the run itself.

const DIR := "user://ghosts"
## For each kind of run, which is true for three laps and false for one: where its best
## times are, the option for how many runs are kept, and their folder.
const KINDS := {false: ["best lap", "lap_ghosts", "best lap"], true: ["3 laps", "three_ghosts", "3lap"], ONLINE: ["", "three_ghosts", "online"]}
## Three laps against others. Nobody races against one of those, as they had help from bots
## and other players' wakes.
const ONLINE := "online"
## Those that somebody shared and that came with a code. They are apart from the runs of
## those who play here: shared/<player>/<3lap or lap>/<map>, the same on the server.
const SHARED := "shared"
const SHARED_KINDS := {false: "lap", true: "3lap"}
## What one from the leaderboard has in its name for a code.
const TOP := "top"
## The codes of those that were shared from here.
const CODES := "user://ghosts.cfg"
## The ships are far quicker since this version of the game, so nobody races against a run
## from before.
const FAIR_SINCE := "0.26"
## The first start of this version or a newer one deletes the runs and the best times from
## before it, once.
const CLEARED := "0.26"
const TIMES := "user://best_laps.cfg"
## What a run from the project itself has for the version of the game.
const PROJECT := "dev"
## The most bytes a run can take up. Whatever says it has more is no ghost.
const LONGEST := 16000000
## Goes up when a lap from before would leave the road, as that is built differently now.
const VERSION := 2
## Physics ticks between two notes. 4 of them is 30 notes a second.
const EVERY := 4
## Numbers in a note: where the ship is, and how it is turned.
const SIZE := 7
const COLOR := Color(0.5, 0.85, 1.0, 0.3)
## What is noted about the drive with each of those, in this order. See Ghost in
## docs/STATS.md.
const DRIVE: Array[String] = ["road", "s", "x", "h", "heading", "along", "across", "throttle", "brake", "steer", "left", "right", "tilt", "boost", "drift", "energy"]

## The one to race in the time trial that starts next, if the player picked one.
static var wanted := ""

var ship: Ship
## The map, and which version of it this is.
var _track := ""
var _shape := ""
## The files of the runs driven since the race asked for newer versions, see Race._look_for_newer().
var saved := PackedStringArray()
## The seconds of the lap it drives, or 0 without one.
var _best_time := 0.0
var _best := PackedFloat32Array()
var _notes := PackedFloat32Array()
var _drive := PackedFloat32Array()
var _roads: Array[TrackLayout] = []
var _ticks := 0
## Seconds since the ghost began its lap, or below 0 while there is no lap.
var _clock := -1.0
var _model: Node3D
## Whether it only drives a lap for the main menu to look at.
var _is_replay := false
## Whether the player picked it for this time trial, and whether it is their fastest, whose
## place a better run takes.
var _is_picked := false
var _is_fastest := true
## Who drove it, and when it was where.
var _by := ""
var _pace: Pace
## Whether the run that was driven last is on this computer now.
var is_kept := false
## In a time trial, the next medal's ghost beside this one.
var medal: MedalGhost
## What goes wrong on the road in the race the player is in, or in a replay what went wrong
## when it was driven. Null without any.
var hazards: Hazards
## Seconds into the race when the lap that is under way began.
var _began := 0.0
var _kind: Variant = false
var _every := EVERY
var _color := COLOR


## `alone` is false in a race, where laps are only noted down. `best` is the player's best
## time as the screen shows it. Without one there is no ghost, unless they picked it, and
## runs from before the best times were cleared stay out of it.
func start(player: Ship, track: String, shape: String, kind: Variant, alone := true, best := 0.0) -> void:
	ship = player
	_kind = kind
	_track = track
	_shape = shape
	_roads = ship.layout.lap().roads()
	visible = false
	var path := wanted
	wanted = ""
	_is_fastest = alone
	if alone:
		medal = MedalGhost.new()
		add_sibling(medal)
		medal.chase(self, Medals.of(track, shape, kind), best)
	if not alone or path and race(path) or best <= 0.0 or is_off(kind):
		return
	for run in runs_of(track, shape, kind):
		if run.time > best - 0.002 and _take_on(run.path):
			return


## Whether the player wants none of that kind.
static func is_off(kind: Variant) -> bool:
	return Settings.of(KINDS[kind][1]) == Settings.OFF


## Races this one until the player leaves. Says whether that works.
func race(path: String) -> bool:
	if head_of(path).get("shape") != _shape or not _take_on(path):
		return false
	var runs := runs_of(_track, _shape, _kind)
	_is_picked = true
	_is_fastest = not runs.is_empty() and runs[0].path == path
	return true


func _take_on(path: String) -> bool:
	var kept := read(path)
	if kept.is_empty():
		return false
	_best = kept.notes
	_best_time = kept.time
	_by = str(kept.get("by", ""))
	_time(kept.drive if kept.get("drives") == DRIVE and kept.get("drive") is PackedFloat32Array else PackedFloat32Array())
	_dress(kept.look)
	return true


## Notes down when the ghost is where, or that nobody knows.
func _time(drive: PackedFloat32Array) -> void:
	_pace = Pace.new()
	var lap := ship.layout.lap().length
	var last := 0.0
	var count := drive.size() / DRIVE.size()
	for i in count:
		var road := int(drive[i * DRIVE.size()])
		var s := drive[i * DRIVE.size() + 1]
		if road < 0 or road >= _roads.size() or not is_finite(s):
			_pace = null
			return
		var here := _roads[road]
		var at := lerpf(here.from_s, here.to_s, s / here.length) if here.parent else s
		# On from the note before, over the line too.
		last += wrapf(at - last, -lap * 0.5, lap * 0.5)
		_pace.note(last, minf(i * EVERY / float(Engine.physics_ticks_per_second), _best_time))


## Seconds the player is behind the ghost, below 0 if ahead of it. NAN without one.
func gap() -> float:
	if _clock < 0.0 or _pace == null or not ship.alive or not (_is_picked or Settings.of("ghost")):
		return NAN
	var then := _pace.when(ship.raced() - (0.0 if _kind else (ship.lap - 1) * ship.layout.lap().length))
	return _clock - then if is_finite(then) else NAN


## Whose ghost that was, if it is one the player picked and this time beats it.
func beaten(time: float) -> String:
	return ("You beat your ghost" if _by == Net.my_name() else "You beat %s's ghost" % _by) if not _is_fastest and time < _best_time else ""


## Drives a lap for the main menu, from this second on, with the hazards it was driven with.
func replay(kept: Dictionary, from: float, track: Track) -> void:
	_is_replay = true
	_best = kept.notes
	_drive = kept.drive
	_dress(kept.look)
	_clock = from
	if Hazards.is_sound(kept.get("hazards")):
		_began = kept.hazards.from
		hazards = Hazards.new()
		# Not in here, as this one moves.
		add_sibling(hazards)
		hazards.play_back(track, kept.hazards)
		hazards.show_at(_began + _clock)
	_show()
	reset_physics_interpolation()


## How far along its road the ghost is, in a replay.
func along() -> float:
	return _drive[mini(int(_clock * Engine.physics_ticks_per_second / EVERY) * DRIVE.size() + 1, _drive.size() - 1)]


## ghosts/3lap/<player>/<map>, the same on the server.
static func folder_of(track: String, kind: Variant, who: String) -> String:
	return DIR.path_join(KINDS[kind][2]).path_join(as_folder(who)).path_join(as_folder(track))


static func as_folder(text: String) -> String:
	var fit := text.validate_filename().strip_edges().rstrip(".")
	return fit if fit else "Player"


## What the first line of a run says, or empty if it is of no use any more.
static func head_of(path: String) -> Dictionary:
	return _head_in(FileAccess.open(path, FileAccess.READ))


static func _head_in(file: FileAccess) -> Dictionary:
	# Those from before the first line said anything begin with something else.
	if file == null or file.get_length() == 0 or file.get_8() != 123:
		return {}
	file.seek(0)
	var head: Variant = JSON.parse_string(file.get_line())
	return head if head is Dictionary and head.get("version") == VERSION else {}


## A run that was kept, or empty.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	var head := _head_in(file)
	if int(head.get("size", 0)) not in range(1, LONGEST):
		return {}
	var bytes := file.get_buffer(file.get_length() - file.get_position()).decompress(int(head.size), FileAccess.COMPRESSION_ZSTD)
	var kept: Variant = bytes_to_var(bytes) if bytes else null
	return head.merged(kept, true) if kept is Dictionary else {}


## The runs on this version of a map by anybody who plays here, as {path, time},
## fastest first.
static func runs_of(track: String, shape: String, kind: Variant) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var players := DIR.path_join(KINDS[kind][2])
	if DirAccess.dir_exists_absolute(players):
		for who in DirAccess.get_directories_at(players):
			found.append_array(_runs_in(folder_of(track, kind, who), shape))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return found


static func _runs_in(folder: String, shape: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			var head := head_of(folder.path_join(file)) if file.ends_with(".ghost") else {}
			if head.get("shape") == shape and (head.get("game") == PROJECT or not Updater.is_newer(FAIR_SINCE, str(head.get("game", "")))):
				found.append({"path": folder.path_join(file), "time": float(head.get("time", INF))})
	return found


## Every run on a map that is on this computer: what its first line says, with its path and
## its code, fastest first.
static func all_of(track: String, three: bool) -> Array[Dictionary]:
	var folders: Array[String] = []
	for kind: Variant in ([true, ONLINE] if three else [false]):
		var players := DIR.path_join(KINDS[kind][2])
		if DirAccess.dir_exists_absolute(players):
			for who in DirAccess.get_directories_at(players):
				folders.append(folder_of(track, kind, who))
	var givers := DIR.path_join(SHARED)
	if DirAccess.dir_exists_absolute(givers):
		for who in DirAccess.get_directories_at(givers):
			folders.append(_shared_folder(track, three, who))
	var codes := _codes()
	var found: Array[Dictionary] = []
	for folder in folders:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			var head := head_of(path) if file.ends_with(".ghost") else {}
			if head:
				var code: String = file.get_slice(" ", 0).trim_prefix(TOP) if folder.begins_with(givers) else codes.get_value("codes", path, "")
				found.append(head.merged({"path": path, "bytes": FileAccess.get_size(path), "code": code, "time": float(head.get("time", 0.0))}, true))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return found


static func _shared_folder(track: String, three: bool, who: String) -> String:
	return DIR.path_join(SHARED).path_join(as_folder(who)).path_join(SHARED_KINDS[three]).path_join(as_folder(track))


## Keeps a ghost that came with a code, or from the leaderboard. Returns what its first line says, with its path and
## whether it is of three laps, or nothing if it is no good.
static func take(bytes: PackedByteArray, code: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(DIR)
	var new := DIR.path_join("new.ghost")
	var file := FileAccess.open(new, FileAccess.WRITE)
	if not file:
		return {}
	file.store_buffer(bytes)
	file.close()
	var run := read(new)
	if not _is_sound(run):
		DirAccess.remove_absolute(new)
		return {}
	var three: bool = run.kind != KINDS[false][2]
	var folder := _shared_folder(run.map, three, run.by)
	var path := folder.path_join("%s [%d.%06.3f].ghost" % [code, int(run.time / 60.0), fmod(run.time, 60.0)])
	DirAccess.make_dir_recursive_absolute(folder)
	if DirAccess.rename_absolute(new, path) != OK:
		return {}
	return {"map": run.map, "by": run.by, "time": run.time, "path": path, "three": three}


## Whether everything is in it that it takes to show it.
static func _is_sound(run: Dictionary) -> bool:
	for part: String in ["kind", "map", "by", "shape", "game", "on"]:
		if not run.get(part) is String:
			return false
	if not run.get("time") is float or not run.get("look") is Dictionary or run.get("every") != EVERY:
		return false
	if not run.get("notes") is PackedFloat32Array or run.notes.size() < SIZE * 4 or run.notes.size() % SIZE != 0:
		return false
	for number: float in run.notes:
		if not is_finite(number):
			return false
	return KINDS.values().any(func(kind: Array) -> bool: return kind[2] == run.kind)


static func _codes() -> ConfigFile:
	var codes := ConfigFile.new()
	codes.load(CODES)
	return codes


static func keep_code(path: String, code: String) -> void:
	var codes := _codes()
	codes.set_value("codes", path, code)
	codes.save(CODES)


## Writes a run down as the next one in its folder: "ghost3 [0.49.650] 0.17.ghost".
## Returns where, or nothing if that didn't work.
static func write(track: String, shape: String, kind: Variant, who: String, time: float, on: String, game: String, run: Dictionary) -> String:
	var folder := folder_of(track, kind, who)
	DirAccess.make_dir_recursive_absolute(folder)
	var number := 1
	for file in DirAccess.get_files_at(folder):
		number = maxi(number, int(file.get_slice(" ", 0).trim_prefix("ghost")) + 1)
	var path := folder.path_join("ghost%d [%d.%06.3f] %s.ghost" % [number, int(time / 60.0), fmod(time, 60.0), as_folder(game)])
	var bytes := var_to_bytes(run)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return ""
	file.store_line(JSON.stringify({"version": VERSION, "kind": KINDS[kind][2], "map": track, "shape": shape, "by": who, "time": snappedf(time, 0.001), "on": on, "game": game, "size": bytes.size()}))
	file.store_buffer(bytes.compress(FileAccess.COMPRESSION_ZSTD))
	return path if file.get_error() == OK else ""


## Puts the runs from before the folders were as they are now where they belong.
static func move_old() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for track in DirAccess.get_directories_at(DIR):
		if track == SHARED or KINDS.values().any(func(kind: Array) -> bool: return kind[2] == track):
			continue
		var old := DIR.path_join(track)
		for from: Array in [["", false, "0.16"], [KINDS[false][0], false, "0.17"], [KINDS[true][0], true, "0.17"]]:
			var folder := old.path_join(from[0]) if from[0] else old
			if not DirAccess.dir_exists_absolute(folder):
				continue
			for file in DirAccess.get_files_at(folder):
				var opened := FileAccess.open_compressed(folder.path_join(file), FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if file.ends_with(".ghost") else null
				var kept: Variant = opened.get_var() if opened else null
				opened = null
				if not kept is Dictionary or kept.get("version") != VERSION or not kept.has("drive"):
					continue
				var path := write(track, file.get_basename().get_slice(" ", 3), from[1], Net.my_name(), kept.time, kept.on, from[2], {"look": kept.look, "every": kept.every, "notes": kept.notes, "drives": kept.drives, "drive": kept.drive})
				if path:
					DirAccess.remove_absolute(folder.path_join(file))
					Net.send_ghost(track, path)
			# Only goes if it is empty.
			if from[0]:
				DirAccess.remove_absolute(folder)
		DirAccess.remove_absolute(old)


## Deletes the runs and the best times from before CLEARED, on this computer and only once. The
## runs from the project itself stay, as those don't say how old they are.
static func clear_old(version := Updater.version()) -> void:
	var codes := _codes()
	if not version or Updater.is_newer(CLEARED, version) or codes.get_value("cleared", CLEARED, false):
		return
	codes.set_value("cleared", CLEARED, true)
	# Not without a note that it was done, or it would be done again.
	if codes.save(CODES) != OK:
		return
	if FileAccess.file_exists(TIMES):
		DirAccess.remove_absolute(TIMES)
	if DirAccess.dir_exists_absolute(DIR):
		_clear(DIR)


static func _clear(folder: String) -> void:
	for inner in DirAccess.get_directories_at(folder):
		_clear(folder.path_join(inner))
		# Only goes if it is empty.
		DirAccess.remove_absolute(folder.path_join(inner))
	for file in DirAccess.get_files_at(folder):
		var game: String = str(head_of(folder.path_join(file)).get("game", "")) if file.ends_with(".ghost") else ""
		if game and game != PROJECT and Updater.is_newer(CLEARED, game):
			DirAccess.remove_absolute(folder.path_join(file))


## Off the grid again, or out of it: no lap is under way.
func stop() -> void:
	_clock = -1.0
	_notes.clear()
	_drive.clear()
	visible = false
	if medal:
		medal.stop()


## Into a new lap, at GO! or over the line. `time` is that of the one just driven, or 0.
func next_lap(time: float) -> void:
	is_kept = false
	if time > 0.0 and _notes.size() >= SIZE * 4:
		_note()
		_keep(time)
	_notes.clear()
	_drive.clear()
	_ticks = 0
	_clock = 0.0
	_began = hazards.racers.clock if hazards else 0.0
	_show()
	reset_physics_interpolation()
	if medal:
		medal.next_lap(time)


func _keep(time: float) -> void:
	if is_off(_kind):
		return
	var look := ShipBuild.load_choice()
	var on := Time.get_datetime_string_from_system(false, true)
	var who := Net.my_name()
	var path := write(_track, _shape, _kind, who, time, on, Updater.version() if Updater.version() else PROJECT, {"look": look, "every": EVERY, "notes": _notes, "drives": DRIVE, "drive": _drive}.merged({"hazards": hazards.record(_began)} if hazards else {}))
	if _is_fastest and (_best_time <= 0.0 or time < _best_time):
		_best_time = time
		_best = _notes.duplicate()
		_time(_drive)
		_dress(look)
	var most: int = Settings.of(KINDS[_kind][1])
	if most > 0:
		var runs := _runs_in(folder_of(_track, _kind, who), _shape)
		runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
		for slow in runs.slice(most):
			DirAccess.remove_absolute(slow.path)
	# Not if there were enough faster ones.
	is_kept = path != "" and FileAccess.file_exists(path)
	if is_kept:
		saved.append(path)
	if path and (TrackLayout.current_path.get_base_dir() == Net.TRACKS or Weekly.is_file(TrackLayout.current_path)):
		Net.send_ghost(_track, path)


func _physics_process(delta: float) -> void:
	if _clock < 0.0:
		return
	if ship and ship.alive:
		if _ticks % EVERY == 0:
			_note()
		_ticks += 1
	_clock += delta
	if _is_replay and hazards:
		hazards.show_at(_began + _clock)
	_show()


func _note() -> void:
	var there := ship.seen_at()
	var turned := there.basis.get_rotation_quaternion()
	_notes.append_array([there.origin.x, there.origin.y, there.origin.z, turned.x, turned.y, turned.z, turned.w])
	var held := ship.controls
	_drive.append_array([_roads.find(ship.layout), ship.s, ship.x, ship.h, ship.heading, ship.velocity.x, ship.velocity.y, held.throttle, held.brake, held.steer, held.left, held.right, held.tilt, float(ship.boosting), float(held.drift), ship.energy])


## Puts the ghost where the fastest lap was by now.
func _show() -> void:
	var count := _best.size() / SIZE
	var at := _clock * Engine.physics_ticks_per_second / _every
	visible = _model != null and at < count - 1 and (_is_replay or _is_picked or Settings.of("ghost"))
	if not visible:
		return
	var i := int(at)
	var from := _spot(i)
	var to := _spot(i + 1)
	position = from.cubic_interpolate(to, _spot(maxi(i - 1, 0)), _spot(mini(i + 2, count - 1)), at - i)
	basis = Basis(_turn(i).slerp(_turn(i + 1), at - i))


func _spot(i: int) -> Vector3:
	return Vector3(_best[i * SIZE], _best[i * SIZE + 1], _best[i * SIZE + 2])


func _turn(i: int) -> Quaternion:
	return Quaternion(_best[i * SIZE + 3], _best[i * SIZE + 4], _best[i * SIZE + 5], _best[i * SIZE + 6]).normalized()


func _dress(look: Dictionary) -> void:
	if _model:
		remove_child(_model)
		_model.queue_free()
	look = ShipBuild.clean(look)
	_model = ShipBuild.model(look)
	_model.scale = Vector3.ONE * Ship.SIZE
	if _is_replay:
		# Nothing to tell it apart from, so it is the ship as it was.
		for flame in ShipBuild.flames(look):
			flame.scale.y = 2.6
			_model.add_child(flame)
		add_child(_model)
		return
	var glass := StandardMaterial3D.new()
	glass.albedo_color = _color
	glass.emission_enabled = true
	glass.emission = Color(_color, 1.0) * 0.35
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	# It gets out of the way of the camera.
	glass.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	glass.distance_fade_min_distance = 2.0
	glass.distance_fade_max_distance = 9.0
	var body: MeshInstance3D = _model.get_child(0)
	body.set_surface_override_material(0, glass)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_model)
