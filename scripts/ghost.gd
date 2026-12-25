class_name Ghost
extends Node3D
## The fastest lap of a time trial, driven again by a see-through copy of the ship that
## drove it. It notes down where the player is all the time, and keeps the best laps of
## each map as files. Those also say what the player did, so that the racers can learn
## from them one day.

const DIR := "user://ghosts"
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

var ship: Ship
## Where this map's laps are kept, and which version of the map it is.
var _folder := ""
var _shape := ""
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


func start(player: Ship, track: String, shape: String) -> void:
	ship = player
	_folder = DIR.path_join(track.validate_filename())
	_shape = shape
	_roads = ship.layout.lap().roads()
	visible = false
	for file in _laps():
		var kept := read(_folder.path_join(file))
		if not kept.is_empty():
			_best = kept.notes
			_best_time = kept.time
			_dress(kept.look)
			return


## A lap that was kept, or empty if it is of no use any more.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var kept: Variant = file.get_var() if file else null
	return kept if kept is Dictionary and kept.get("version") == VERSION else {}


## The files of this version of the map, fastest first, as each begins with its time.
func _laps() -> Array[String]:
	var found: Array[String] = []
	if DirAccess.dir_exists_absolute(_folder):
		for file in DirAccess.get_files_at(_folder):
			if file.ends_with(" %s.ghost" % _shape):
				found.append(file)
	found.sort()
	return found


## Off the grid again, or out of it: no lap is under way.
func stop() -> void:
	_clock = -1.0
	_notes.clear()
	_drive.clear()
	visible = false


## Into a new lap, at GO! or over the line. `time` is that of the one just driven, or 0.
func next_lap(time: float) -> void:
	if time > 0.0 and _notes.size() >= SIZE * 4:
		_note()
		_keep(time)
	_notes.clear()
	_drive.clear()
	_ticks = 0
	_clock = 0.0
	_show()
	reset_physics_interpolation()


func _keep(time: float) -> void:
	var look := ShipBuild.load_choice()
	var on := Time.get_datetime_string_from_system(false, true)
	DirAccess.make_dir_recursive_absolute(_folder)
	var file := FileAccess.open_compressed(_folder.path_join("%02d.%06.3f %s %s.ghost" % [int(time / 60.0), fmod(time, 60.0), on.replace(":", "."), _shape]), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file:
		file.store_var({"version": VERSION, "time": time, "on": on, "look": look, "every": EVERY, "notes": _notes, "drives": DRIVE, "drive": _drive})
		file.close()
	if _best_time <= 0.0 or time < _best_time:
		_best_time = time
		_best = _notes.duplicate()
		_dress(look)
	var most: int = Settings.of("laps_kept")
	if most > 0:
		for slow in _laps().slice(most):
			DirAccess.remove_absolute(_folder.path_join(slow))


func _physics_process(delta: float) -> void:
	if _clock < 0.0:
		return
	if ship.alive:
		if _ticks % EVERY == 0:
			_note()
		_ticks += 1
	_clock += delta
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
	var at := _clock * Engine.physics_ticks_per_second / EVERY
	visible = _model != null and at < count - 1 and Settings.of("ghost")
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
	_model = ShipBuild.model(look)
	_model.scale = Vector3.ONE * Ship.SIZE
	var glass := StandardMaterial3D.new()
	glass.albedo_color = COLOR
	glass.emission_enabled = true
	glass.emission = Color(COLOR, 1.0) * 0.35
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	# It gets out of the way of the camera.
	glass.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	glass.distance_fade_min_distance = 2.0
	glass.distance_fade_max_distance = 9.0
	var body: MeshInstance3D = _model.get_child(0)
	body.set_surface_override_material(0, glass)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_model)
