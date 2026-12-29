class_name GarageCrane
extends Node3D
## What holds a part up over the ship while the player thinks about it: an arm with a trolley
## that runs along its beam, or, where there is no room for one, a lifter that flies in. It
## stands in the same spot as the GarageShip it works on.

## What there is, by name. foot: where its post stands. beam: from where to where the trolley
## runs. thick: how thick the steel is.
const KINDS := {
	"old": {"high": 5.6, "foot": Vector3(-3.6, 0, -1.6), "beam": Vector2(-3.6, 3.6), "thick": 0.2, "lamps": false, "color": Color("9f733a")},
	"yellow": {"high": 6.4, "foot": Vector3(-5.2, 0, 0.4), "beam": Vector2(-4.6, 5.0), "thick": 0.42, "lamps": true, "color": Color("d8a030")},
	"white": {"high": 7.6, "foot": Vector3(-5.6, 0, 0.4), "beam": Vector2(-4.6, 5.0), "thick": 0.46, "lamps": true, "color": Color("dfe3ea")},
	"flying": {"high": 5.6, "flies": true},
}
const STRAP := Color("ffc21a")
const STEEL := Color("b4bac4")
## How wide and how thick the slings are, how thick each of the two ropes from the trolley is and
## how far they are apart (m).
const SLING := Vector2(0.1, 0.05)
const ROPE := 0.045
const APART := 0.17
## How far below the middle of the hook's block the slings hang in it (m).
const EYE := 0.56
## How high the slings are between the part and the hook at least, and how short the ropes get (m).
const LEAST := 0.4
const SHORT := 0.4
## How far the beam can go along its own way (m).
const SLIDES := 1.9

var kind := {}
var _hook := Node3D.new()
## The block with the hook, and the two ropes that hold it.
var _knot := MeshInstance3D.new()
var _ropes: Array[MeshInstance3D] = []
## What goes from the hook to the part, two for each sling, and what goes round the part.
var _legs: Array[MeshInstance3D] = []
var _round := MeshInstance3D.new()
var _round_of := []
var _top := 0.0
var _busy := false
## The ship it holds a part of, and how that part stood when it was last looked at.
var _on: GarageShip
var _wants := 0.0
var _stood := Transform3D.IDENTITY
var _away := 1.0
var _rest_z := 0.0
## The beam with its lamps, and the two arms inside the big one that push it out to the side.
var _beam := Node3D.new()
var _arms: Array[Node3D] = []

static var _paint: StandardMaterial3D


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
	_add_hook()
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color("3a3e46")
	rope.metallic = 0.4
	rope.roughness = 0.5
	for i in 2:
		_ropes.append(_add_bar(rope))
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_color = STRAP
		_paint.roughness = 0.6
	_round.material_override = _paint
	add_child(_round)
	pull_up()


## A block with a wheel for the rope in it, and a steel hook under it.
func _add_hook() -> void:
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 0.02, 0), Vector3(0.2, 0.42, 0.36), GarageKit.AMBER, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(0, -0.12, 0), Vector3(0.21, 0.07, 0.37), GarageKit.IRON)
	kit.tube(Vector3(-0.125, 0.07, 0), Vector3(0.125, 0.07, 0), 0.11, 14, GarageKit.IRON, PlaceKit.METAL)
	kit.tube(Vector3(0, -0.18, 0), Vector3(0, -0.31, 0), 0.05, 8, STEEL, PlaceKit.METAL)
	# From its shank round the back and the bottom to its tip, thinner towards that.
	var last := Vector3(0, -0.3, 0)
	for i in range(1, 11):
		var turn := deg_to_rad(25.0 * i)
		var next := Vector3(0, -0.46 + cos(turn) * 0.16, sin(turn) * 0.16)
		kit.bar(last, next + (next - last) * 0.12, lerpf(0.085, 0.05, i / 10.0), STEEL, PlaceKit.METAL)
		last = next
	_knot.mesh = kit.mesh()
	_knot.material_override = GarageKit.paint()
	add_child(_knot)


func _add_bar(paint: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = BoxMesh.new()
	made.material_override = paint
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
	if not kind.lamps:
		kit.cable(foot + Vector3(0.3, high, 0), foot + Vector3(-0.6, 0.4, 0.9), 0.5, 0.05, Color("1c1d20"))
	GarageKit.put(kit, self)
	add_child(_beam)
	var hung := PlaceKit.new()
	hung.bar(Vector3(0, high - 0.36, beam.x), Vector3(0, high - 0.36, beam.y), thick * 0.6, color.darkened(0.1), PlaceKit.SATIN, thick * 0.8)
	if kind.lamps:
		for z: float in [-3.4, 0.2, 3.8]:
			hung.box(Vector3(0, high - 0.66, z), Vector3(0.7, 0.12, 1.3), GarageKit.WARM, PlaceKit.glow(3.2))
	GarageKit.put(hung, _beam)
	for i in 2:
		var arm := Node3D.new()
		add_child(arm)
		var inner := PlaceKit.new()
		var size: float = thick * [0.64, 0.5][i]
		inner.bar(Vector3(foot.x + 0.05, high - 0.1, foot.z), Vector3(0.18, high - 0.1, foot.z), size, color.darkened(0.12 * (i + 1)), PlaceKit.SATIN, size * 1.25)
		GarageKit.put(inner, arm)
		_arms.append(arm)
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


## Hangs what the ship holds up (GarageShip.held_slot) from the hook, lifted this far.
func hang(ship: GarageShip, lift: float) -> void:
	ship.lift = lift
	_on = ship
	_wants = lift
	var slings := ship.slings()
	if slings.is_empty():
		pull_up()
		_stood = ship.held_at()
		return
	_busy = true
	var into := global_transform.affine_inverse() * ship.held_at()
	var found := _middle_of(slings, into)
	var middle: Vector3 = found[0]
	var top: float = found[1]
	# A tall part hangs lower where the crane isn't high enough for it.
	var over := top + LEAST + EYE + SHORT - _top
	var up := ship.lifts_by()
	if over > 0.0 and lift <= 1.0 and up > 0.0:
		ship.lift = maxf(lift - over / up, minf(lift, 0.25))
		var down := (lift - ship.lift) * up
		middle.y -= down
		top -= down
		into = global_transform.affine_inverse() * ship.held_at()
	_stood = ship.held_at()
	var beam: Vector2 = kind.get("beam", Vector2(-6, 6))
	_hook.position.z = clampf(middle.z, beam.x + 0.4, beam.y - 0.4)
	_rest_z = _hook.position.z
	if kind.has("flies"):
		_hook.position.x = middle.x
	var from := _trolley()
	_hold_hook(from, Vector3(from.x, minf(from.y - SHORT, top + 1.45), from.z))
	_tie(slings, into)


## The middle of what hangs in these slings, and how high its top is.
static func _middle_of(slings: Array[Dictionary], into: Transform3D) -> Array:
	var middle := Vector3.ZERO
	var top := -INF
	var points := 0
	for sling in slings:
		for point: Vector3 in sling.loop:
			middle += into * point
			top = maxf(top, (into * point).y)
			points += 1
	return [middle / maxi(points, 1), top]


## Draws the slings from the hook round the part.
func _tie(slings: Array[Dictionary], into: Transform3D) -> void:
	var eye := _knot.position + Vector3(0, -EYE, 0)
	var ends: Array[Vector2i] = []
	for i in slings.size():
		var loop: PackedVector3Array = slings[i].loop
		var two := _ends_of(loop, slings[i].across, into.affine_inverse() * eye)
		ends.append(two)
		for k in 2:
			if _legs.size() <= i * 2 + k:
				_legs.append(_add_bar(_paint))
			_stretch_flat(_legs[i * 2 + k], eye, into * loop[two[k]], into.basis * (slings[i].across as Vector3))
	for i in _legs.size():
		_legs[i].visible = i < slings.size() * 2
	if _round_of != [slings, ends]:
		_round_of = [slings.duplicate(), ends]
		_round.mesh = _wrap(slings, ends, 1.0 / into.basis.get_scale().y)
	_round.transform = into
	_round.show()


## How high the top of something can hang at most (m).
func tops() -> float:
	return _top - LEAST - EYE - SHORT


## How far along the hall it can carry something (m).
func end() -> float:
	return INF if kind.has("flies") else kind.beam.y - 0.4 + SLIDES


## Carries something that isn't held up by the ship, anywhere round it: the whole beam goes along
## to where the trolley can't. `at` is where it is in the world. `near` is how far the hook has
## come from where it rests, 0 to 1, and with `tied` the slings are on.
func carry(slings: Array[Dictionary], at: Transform3D, near: float, tied: bool) -> void:
	_on = null
	_busy = true
	var into := global_transform.affine_inverse() * at
	var found := _middle_of(slings, into)
	var middle: Vector3 = found[0]
	_hook.position.x = middle.x if kind.has("flies") else middle.x * near
	_hook.position.z = lerpf(_rest_z, middle.z, near)
	_slide()
	var from := _trolley()
	_hold_hook(from, Vector3(from.x, lerpf(from.y - 0.6, minf(from.y - SHORT, float(found[1]) + 1.45), near), from.z))
	if tied:
		_tie(slings, into)
		return
	for leg in _legs:
		leg.hide()
	_round.hide()


## Has the beam where the trolley is, and the arms after it.
func _slide() -> void:
	if kind.has("flies"):
		return
	var beam: Vector2 = kind.beam
	var out := _hook.position.x
	_beam.position = Vector3(out, 0, maxf(_hook.position.z - (beam.y - 0.4), 0.0) + minf(_hook.position.z - (beam.x + 0.4), 0.0))
	for i in _arms.size():
		_arms[i].position.x = out * (i + 1) * 0.5


## Which corners of a loop the sling leaves for the hook at: the outermost ones on both sides, as
## seen from the hook.
static func _ends_of(loop: PackedVector3Array, across: Vector3, eye: Vector3) -> Vector2i:
	var side := across.cross(Vector3.UP)
	var found := Vector2i.ZERO
	var least := INF
	var most := -INF
	for i in loop.size():
		var way := loop[i] - eye
		var turn := atan2(way.dot(side), -way.y)
		if turn < least:
			least = turn
			found.x = i
		if turn > most:
			most = turn
			found.y = i
	return found


## The slings where they lie on the part: from one end to the other, under it.
static func _wrap(slings: Array[Dictionary], ends: Array[Vector2i], size: float) -> Mesh:
	var kit := PlaceKit.new()
	for i in slings.size():
		var loop: PackedVector3Array = slings[i].loop
		var across: Vector3 = slings[i].across
		var under := PackedVector3Array()
		var low := INF
		# Both ways round, and the one that goes deeper is the one.
		for step: int in [1, -1]:
			var way := PackedVector3Array([loop[ends[i].x]])
			var high := 0.0
			var k := ends[i].x
			while k != ends[i].y:
				k = posmod(k + step, loop.size())
				way.append(loop[k])
				high += loop[k].y
			high /= maxf(way.size() - 1, 1)
			if high < low or high == low and way.size() > under.size():
				low = high
				under = way
		for k in under.size() - 1:
			var way := under[k + 1] - under[k]
			var out := way.normalized().cross(across)
			kit.box((under[k] + under[k + 1]) * 0.5, Vector3(SLING.x * size, SLING.y * size, way.length() + SLING.y * size), STRAP, PlaceKit.MATTE, Basis(across, out, way.normalized()))
	return kit.mesh()


## Where the ropes come out of the trolley.
func _trolley() -> Vector3:
	return Vector3(_hook.position.x, _top + _hook.position.y, _hook.position.z)


func _hold_hook(from: Vector3, at: Vector3) -> void:
	_knot.position = at
	for i in 2:
		var side := Vector3(0, 0, APART * (i - 0.5))
		_stretch(_ropes[i], from + side, at + side + Vector3(0, 0.18, 0), ROPE)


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
	for leg in _legs:
		leg.hide()
	_round.hide()
	if not kind.has("flies") and _hook.position.x != 0.0:
		_hook.position = Vector3(0, _hook.position.y, _rest_z)
		_slide()
	_rest()


func _rest() -> void:
	var from := _trolley()
	_hold_hook(from, from + Vector3(0, -0.6, 0))


## A sling from one point to another, its flat side as it lies on the part.
static func _stretch_flat(leg: MeshInstance3D, from: Vector3, till: Vector3, across: Vector3) -> void:
	var way := till - from
	if way.length() < 0.01:
		return
	var on := way.normalized()
	var out := on.cross(across).normalized()
	leg.transform = Transform3D(Basis(out.cross(on), out, on).scaled_local(Vector3(SLING.x, SLING.y, way.length() + SLING.y)), (from + till) * 0.5)


static func _stretch(bar: MeshInstance3D, from: Vector3, till: Vector3, thick: float) -> void:
	var way := till - from
	if way.length() < 0.01:
		return
	var turn := Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)
	bar.transform = Transform3D(turn.scaled_local(Vector3(thick, thick, way.length())), (from + till) * 0.5)


## The slings stay on the part while the player turns and tilts the ship. The flying one
## leaves when nothing hangs from it.
func _process(delta: float) -> void:
	if _busy and is_instance_valid(_on) and not _on.held_at().is_equal_approx(_stood):
		hang(_on, _wants)
	if not kind.has("flies"):
		return
	_away = move_toward(_away, 0.0 if _busy else 1.0, delta * 4.0)
	_hook.position.y = _away * _away * 9.0 + sin(Time.get_ticks_msec() * 0.003) * 0.03
	visible = _away < 0.99
	if not _busy:
		_rest()
