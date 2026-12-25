class_name Ghost
extends Node3D
## The best lap of a time trial, driven again by a see-through copy of the ship that
## drove it. It notes down where the player is all the time, and keeps that when a lap
## is the best one yet.

const DIR := "user://ghosts"
const VERSION := 1
## Physics ticks between two notes. 4 of them is 30 notes a second.
const EVERY := 4
## Numbers in a note: where the ship is, and how it is turned.
const SIZE := 7
const COLOR := Color(0.5, 0.85, 1.0, 0.3)

var ship: Ship
## Where this track's ghost is kept.
var _path := ""
var _best := PackedFloat32Array()
var _notes := PackedFloat32Array()
var _ticks := 0
## Seconds since the ghost crossed the line, or below 0 while there is no lap.
var _clock := -1.0
var _model: Node3D


## `best` is the best time of the track named `key`. A ghost of any other time is an
## old one.
func start(player: Ship, key: String, best: float) -> void:
	ship = player
	_path = DIR.path_join("%d.ghost" % key.hash())
	visible = false
	_best.clear()
	if best <= 0.0 or not FileAccess.file_exists(_path):
		return
	var file := FileAccess.open_compressed(_path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var kept: Variant = file.get_var() if file else null
	if not kept is Dictionary or kept.get("version") != VERSION or absf(kept.time - best) > 0.0005:
		return
	_best = kept.notes
	_dress(kept.look)


## Off the grid again, or out of it: no lap is under way.
func stop() -> void:
	_clock = -1.0
	_notes.clear()
	visible = false


## Over the line, into a new lap. If `best`, the one just driven is the new ghost.
func next_lap(best: bool, time: float) -> void:
	if best and _notes.size() >= SIZE * 4:
		_note()
		_best = _notes.duplicate()
		var look := ShipBuild.load_choice()
		_dress(look)
		DirAccess.make_dir_recursive_absolute(DIR)
		var file := FileAccess.open_compressed(_path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if file:
			file.store_var({"version": VERSION, "time": time, "look": look, "notes": _best})
	_notes.clear()
	_ticks = 0
	_clock = 0.0
	_show()
	reset_physics_interpolation()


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


## Puts the ghost where the best lap was by now.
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
