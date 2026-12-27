class_name GarageCrane
extends Node3D
## What holds a part up over the ship while the player thinks about it: an arm with a trolley
## that runs along its beam, or, where there is no room for one, a lifter that flies in. It
## stands in the same spot as the GarageShip it works on.

## What there is, by name. foot: where its post stands. beam: from where to where the trolley
## runs. thick: how thick the steel is.
const KINDS := {
	"old": {"high": 4.9, "foot": Vector3(-3.6, 0, -1.6), "beam": Vector2(-3.6, 3.6), "thick": 0.2, "lamps": false, "color": Color("9f733a")},
	"yellow": {"high": 6.4, "foot": Vector3(-5.2, 0, 0.4), "beam": Vector2(-4.6, 5.0), "thick": 0.42, "lamps": true, "color": Color("d8a030")},
	"white": {"high": 7.6, "foot": Vector3(-5.6, 0, 0.4), "beam": Vector2(-4.6, 5.0), "thick": 0.46, "lamps": true, "color": Color("dfe3ea")},
	"flying": {"high": 5.6, "flies": true},
}
const STRAP := Color("f0a020")
## How thick the straps are, and the one from the trolley (m).
const THICK := 0.075
const MAIN := 0.1

var kind := {}
var _hook := Node3D.new()
var _knot := MeshInstance3D.new()
var _bars: Array[MeshInstance3D] = []
## One where each strap grips the part.
var _clamps: Array[MeshInstance3D] = []
var _top := 0.0
var _busy := false
## The ship it holds a part of, and how that part stood when it was last looked at.
var _on: GarageShip
var _stood := Transform3D.IDENTITY
var _away := 1.0
var _rest_z := 0.0

static var _bar: BoxMesh


static func make(which: String) -> GarageCrane:
	var made := GarageCrane.new()
	made.kind = KINDS[which]
	return made


func _ready() -> void:
	# After the ship has turned.
	process_priority = 10
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var high: float = kind.high
	add_child(_hook)
	if kind.has("flies"):
		_top = high
		_add_flyer()
	else:
		_top = high - 0.86
		_add_arm(high)
	var knot := PlaceKit.new()
	knot.box(Vector3.ZERO, Vector3(0.3, 0.34, 0.3), GarageKit.AMBER)
	_knot.mesh = knot.mesh()
	_knot.material_override = GarageKit.paint()
	add_child(_knot)
	for i in 5:
		_bars.append(_add_bar())
	var clamp_kit := PlaceKit.new()
	clamp_kit.box(Vector3(0, 0.03, 0), Vector3(0.46, 0.14, 0.46), GarageKit.IRON)
	clamp_kit.box(Vector3(0, 0.16, 0), Vector3(0.22, 0.16, 0.22), GarageKit.AMBER)
	var clamp_mesh := clamp_kit.mesh()
	for i in 4:
		var made := MeshInstance3D.new()
		made.mesh = clamp_mesh
		made.material_override = GarageKit.paint()
		made.hide()
		add_child(made)
		_clamps.append(made)
	pull_up()


func _add_bar() -> MeshInstance3D:
	if _bar == null:
		_bar = BoxMesh.new()
		var iron := StandardMaterial3D.new()
		iron.albedo_color = STRAP
		iron.roughness = 0.6
		_bar.material = iron
	var made := MeshInstance3D.new()
	made.mesh = _bar
	add_child(made)
	return made


func _add_arm(high: float) -> void:
	var kit := PlaceKit.new()
	var foot: Vector3 = kind.foot
	var thick: float = kind.thick
	var color: Color = kind.color
	var beam: Vector2 = kind.beam
	kit.box(foot + Vector3(0, 0.15, 0), Vector3(1.0 + 0.5 * thick, 0.3, 1.0 + 0.5 * thick), GarageKit.IRON, PlaceKit.MATTE, Basis.IDENTITY, 0.06)
	kit.bar(foot, foot + Vector3(0, high, 0), thick, color, PlaceKit.SATIN)
	kit.bar(foot + Vector3(0, high - 0.1, 0), Vector3(0.2, high - 0.1, foot.z), thick * 0.8, color, PlaceKit.SATIN, thick)
	kit.bar(foot + Vector3(0, high - 1.7, 0), foot + Vector3(1.9, high - 0.2, 0), thick * 0.45, color.darkened(0.2))
	kit.bar(Vector3(0, high - 0.36, beam.x), Vector3(0, high - 0.36, beam.y), thick * 0.6, color.darkened(0.1), PlaceKit.SATIN, thick * 0.8)
	if kind.lamps:
		for z: float in [-3.4, 0.2, 3.8]:
			kit.box(Vector3(0, high - 0.66, z), Vector3(0.7, 0.12, 1.3), GarageKit.WARM, PlaceKit.glow(3.2))
	else:
		kit.cable(foot + Vector3(0.3, high, 0), foot + Vector3(-0.6, 0.4, 0.9), 0.5, 0.05, Color("1c1d20"))
	GarageKit.put(kit, self)
	var trolley := PlaceKit.new()
	trolley.box(Vector3(0, high - 0.72, 0), Vector3(0.5, 0.3, 0.7), GarageKit.IRON, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	GarageKit.put(trolley, _hook)


## A body with four rotors in rings, as wide as the parts it carries.
func _add_flyer() -> void:
	var kit := PlaceKit.new()
	kit.box(Vector3(0, _top + 0.22, 0), Vector3(1.0, 0.36, 1.3), Color("dfe3ea"), PlaceKit.SATIN, Basis.IDENTITY, 0.1)
	kit.box(Vector3(0, _top + 0.03, 0), Vector3(0.4, 0.1, 0.5), GarageKit.IRON, PlaceKit.SATIN)
	kit.box(Vector3(0, _top + 0.02, 0.45), Vector3(0.5, 0.05, 0.2), GarageKit.WARM, PlaceKit.glow(3.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var middle := Vector3(x * 1.15, _top + 0.3, z * 1.15)
			kit.bar(Vector3(x * 0.4, _top + 0.24, z * 0.5), middle, 0.12, GarageKit.PANEL)
			kit.tube(middle + Vector3(0, -0.05, 0), middle + Vector3(0, 0.05, 0), 0.5, 14, GarageKit.IRON)
			kit.tube(middle + Vector3(0, 0.05, 0), middle + Vector3(0, 0.09, 0), 0.12, 8, GarageKit.AMBER)
	GarageKit.put(kit, _hook)


## Hangs what the ship holds up (GarageShip.held_slot) from the trolley, lifted this far.
func hang(ship: GarageShip, lift: float) -> void:
	ship.lift = lift
	_on = ship
	_stood = ship.held_at()
	var ends := ship.holds()
	if ends.is_empty():
		pull_up()
		return
	_busy = true
	var turned := (global_transform.affine_inverse() * _stood).basis.orthonormalized()
	var middle := Vector3.ZERO
	for i in ends.size():
		ends[i] = to_local(ends[i])
		middle += ends[i] / ends.size()
	var beam: Vector2 = kind.get("beam", Vector2(-6, 6))
	_hook.position.z = clampf(middle.z, beam.x + 0.4, beam.y - 0.4)
	_rest_z = _hook.position.z
	if kind.has("flies"):
		_hook.position.x = middle.x
	var from := Vector3(_hook.position.x, _top + _hook.position.y, _hook.position.z)
	var knot := Vector3(from.x, minf(from.y - 0.5, middle.y + 1.5), from.z)
	_knot.position = knot
	_stretch(_bars[0], from, knot, MAIN)
	for i in 4:
		_bars[i + 1].visible = i < ends.size()
		if i < ends.size():
			_stretch(_bars[i + 1], knot, ends[i], THICK)
			_clamps[i].transform = Transform3D(turned, ends[i])
		_clamps[i].visible = i < ends.size()


## How high something may reach under it (m).
func room() -> float:
	return INF if kind.has("flies") else kind.high - (0.75 if kind.lamps else 0.35)


## The trolley runs to the end of its beam while the ship is tilted, 0 to 1.
func make_room(share: float) -> void:
	if not _busy and not kind.has("flies"):
		_hook.position.z = lerpf(_rest_z, kind.beam.x + 0.4, share)
		_rest()


## Nothing hangs there any more.
func pull_up() -> void:
	_busy = false
	for i in range(1, _bars.size()):
		_bars[i].hide()
		_clamps[i - 1].hide()
	_rest()


func _rest() -> void:
	var from := Vector3(_hook.position.x, _top + _hook.position.y, _hook.position.z)
	_knot.position = from + Vector3(0, -0.78, 0)
	_stretch(_bars[0], from, _knot.position, THICK)


static func _stretch(bar: MeshInstance3D, from: Vector3, till: Vector3, thick: float) -> void:
	var way := till - from
	if way.length() < 0.01:
		return
	var turn := Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)
	bar.transform = Transform3D(turn.scaled_local(Vector3(thick, thick, way.length())), (from + till) * 0.5)


## The chains stay on the part while the player turns and tilts the ship. The flying one
## leaves when nothing hangs from it.
func _process(delta: float) -> void:
	if _busy and is_instance_valid(_on) and not _on.held_at().is_equal_approx(_stood):
		hang(_on, _on.lift)
	if not kind.has("flies"):
		return
	_away = move_toward(_away, 0.0 if _busy else 1.0, delta * 4.0)
	_hook.position.y = _away * _away * 9.0 + sin(Time.get_ticks_msec() * 0.003) * 0.03
	visible = _away < 0.99
	if not _busy:
		_rest()
