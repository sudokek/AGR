class_name CareerShedSpots
extends RefCounted
## Where somebody can stand at the ship in the shed, what their hands reach from there, and the
## way from one place to the next. All of it is worked out on the real shapes, as every part has
## another one, and nobody may stand in a wing. Places are in the space of the ship's table, so
## they stay right when the ship is turned. A place is a Dictionary:
##   at    where they stand, on the floor
##   way   which way is out from the ship there
##   hold  what they take hold of while the part hangs, or null
##   fix   where they work once it is on

## The heights at which a person could bump into something: legs of the trestles, then the ship.
const HEIGHTS: Array[float] = [0.3, 0.75, 1.1, 1.3, 1.45, 1.6, 1.75, 1.85]
## Half as wide as somebody who works, how far they are from what is before them at least, how
## near to their work they stand at most, and how far away a place can be and still be good (m).
const WIDE := 0.25
const DEEP := 0.3
const CLOSE := 0.52
const GOOD := 0.95
const LONG := 3.6
## The heights at which there is something to do, the best first.
const HANDS: Array[float] = [1.45, 1.35, 1.55, 1.25, 1.65, 1.75, 1.85, 1.93]
const SHOULDERS := 1.42
## How far the way round the ship stays from it (m).
const LANE := 0.4

var _shapes: Array[TriangleMesh] = []
var _at: Array[Transform3D] = []
var _in: Array[Transform3D] = []
## What each shape is: a slot, "held" for the part that hangs, or "" for what isn't of the ship.
var _slots: Array[String] = []
var _boxes: Array[AABB] = []
## The ground the ship covers, with the lane round it.
var _lane := Rect2()


## Looks at the ship as it stands now. `hangs` is the slot whose part is up on the crane: it
## counts where it hangs and where it will be.
func read(ship: CareerShedShip, hangs := "") -> void:
	for list: Array in [_shapes, _at, _in, _slots, _boxes]:
		list.clear()
	var stands := Transform3D(Basis.from_scale(Vector3.ONE * GarageShip.SIZE), Vector3(0, ship.high - ship._low * GarageShip.SIZE, 0))
	_add("", ship.trestles, Transform3D.IDENTITY)
	for slot: String in ship._bones:
		var bones: MeshInstance3D = ship._bones[slot]
		if bones.visible:
			_add("", bones, stands)
	var up: Array = GarageShip.TOGETHER.get(hangs, [hangs])
	for slot: String in ship._slots:
		for piece: MeshInstance3D in ship._slots[slot]:
			if not piece.visible:
				continue
			_add(slot, piece, stands * piece.transform)
			if slot in up:
				_add("held", piece, stands * Transform3D(Basis.IDENTITY, ship._way_up(hangs)) * piece.transform)
	var ground := AABB(Vector3(-1.0, 0, -2.2), Vector3(2.0, 1, 4.4))
	for i in _boxes.size():
		if _boxes[i].position.y < 1.9:
			ground = ground.merge(_boxes[i])
	_lane = Rect2(ground.position.x, ground.position.z, ground.size.x, ground.size.z).grow(LANE)


func _add(slot: String, piece: MeshInstance3D, at: Transform3D) -> void:
	_shapes.append(piece.mesh.generate_triangle_mesh())
	_at.append(at)
	_in.append(at.affine_inverse())
	_slots.append(slot)
	_boxes.append(at * piece.mesh.get_aabb())


## The first thing between two points, or INF if there is nothing. With `only` just that slot's.
func _hit(from: Vector3, to: Vector3, only := "") -> Vector3:
	var best := Vector3.INF
	var near := INF
	for i in _shapes.size():
		if only and _slots[i] != only:
			continue
		var found := _shapes[i].intersect_segment(_in[i] * from, _in[i] * to)
		if found.is_empty():
			continue
		var there: Vector3 = found.position
		there = _at[i] * there
		var far := from.distance_squared_to(there)
		if far < near:
			near = far
			best = there
	return best


## How far from a spot somebody has to stay who comes from `way`.
func _room(spot: Vector3, way: Vector3) -> float:
	var across := Vector3(way.z, 0, -way.x) * WIDE
	var most := 0.0
	for high in HEIGHTS:
		for side: float in [-1.0, 0.0, 1.0]:
			var end := Vector3(spot.x, high, spot.z) + across * side
			var hit := _hit(end + way * LONG, end)
			if hit != Vector3.INF:
				most = maxf(most, (hit - end).dot(way))
	return most + DEEP


# --- Places to work ---

## Where to stand for a slot's part. read() has to have seen the ship with it.
func work(slot: String) -> Dictionary:
	var best := {}
	var least := INF
	for one: Array in _choices(slot):
		var spot: Vector3 = one[0]
		var way: Vector3 = (one[1] as Vector3).normalized()
		var far := maxf(_room(spot, way), CLOSE)
		if far < least:
			least = far
			best = {"at": Vector3(spot.x, 0, spot.z) + way * far, "way": way}
		if far < GOOD:
			break
	return reach(best.at, best.way, slot)


## The place where somebody already is, with what they reach from there.
func reach(at: Vector3, way: Vector3, slot: String) -> Dictionary:
	var place := {"at": at, "way": way}
	place.hold = _hold(place)
	place.fix = _fix(place, slot)
	return place


## Whether somebody can stand there without anything of the ship being in them.
func is_free(at: Vector3, way: Vector3) -> bool:
	return _room(at - way * (DEEP - 0.06), way) < DEEP + 0.02


## The spots of a part that somebody could work at, and from which side, the best first. Nobody
## stands between the part and the camera, which looks at it from -x.
func _choices(slot: String) -> Array:
	var box := _box(slot)
	var back := box.end.z
	var front := box.position.z
	var side := box.position.x
	var middle := box.get_center()
	match slot:
		"body":
			return [[Vector3(0, 0, back), Vector3.BACK], [Vector3(side * 0.7, 0, back), Vector3.BACK], [Vector3(side * 0.8, 0, back - 0.2), Vector3(-1, 0, 0.5)]]
		"engine":
			return [[Vector3(middle.x - 0.12, 0, back), Vector3.BACK], [Vector3(middle.x, 0, front), Vector3.FORWARD], [Vector3(side, 0, back - 0.3), Vector3(-1, 0, 0.4)]]
		"mount":
			var inner := middle.x * 0.5 if absf(middle.x) > 0.3 else side * 0.6
			return [[Vector3(inner, 0, back), Vector3.BACK], [Vector3(middle.x, 0, back), Vector3.BACK], [Vector3(middle.x, 0, front), Vector3.FORWARD]]
		"wings":
			return _wing_edges(box)
		"cockpit":
			return [[Vector3(side * 0.9, 0, back + 0.2), Vector3(-1, 0, 0.25)], [Vector3(side * 0.9, 0, front), Vector3(-1, 0, -0.35)], [Vector3(side, 0, middle.z), Vector3.LEFT]]
		"nose":
			return [[Vector3(side * 0.9, 0, back - 0.12), Vector3(-1, 0, -0.1)], [Vector3(0, 0, front), Vector3.FORWARD]]
	return [[Vector3(-0.5, 0, 0), Vector3.LEFT]]


## The box of a slot's part, of the near one where there is one on each side. What holds the
## engines is worked on where they are, as not all of them have arms.
func _box(slot: String) -> AABB:
	var best := AABB(Vector3(-0.5, 1.3, -0.5), Vector3(1, 0.8, 1))
	var near := INF
	for i in _slots.size():
		if _slots[i] == ("engine" if slot == "mount" else slot) and _boxes[i].get_center().x < near - 0.05:
			near = _boxes[i].get_center().x
			best = _boxes[i]
	return best


## The rear edge of the near wing, looked for from above, and then its front edge.
func _wing_edges(box: AABB) -> Array:
	var found := []
	for back: bool in [true, false]:
		for share: float in [0.82, 0.62, 0.45]:
			var x := box.position.x * share
			for i in 40:
				var z := lerpf(box.end.z, box.position.z, i / 39.0) if back else lerpf(box.position.z, box.end.z, i / 39.0)
				if _hit(Vector3(x, box.end.y + 0.1, z), Vector3(x, box.position.y - 0.1, z), "wings") != Vector3.INF:
					found.append([Vector3(x, 0, z), Vector3.BACK if back else Vector3.FORWARD])
					break
	return found if found else [[Vector3(box.position.x, 0, box.end.z), Vector3.BACK]]


## The nearest bit of what hangs there, or null if nothing does.
func _hold(place: Dictionary) -> Variant:
	var from: Vector3 = place.at + Vector3.UP * SHOULDERS
	var best: Variant = null
	var near := INF
	for yaw: float in [0.0, 0.4, -0.4, 0.8, -0.8]:
		var way := (-(place.way as Vector3)).rotated(Vector3.UP, yaw)
		var across := way.cross(Vector3.UP)
		for i in 9:
			var hit := _hit(from, from + way.rotated(across, i * 0.16) * 2.4, "held")
			if hit != Vector3.INF and from.distance_to(hit) < near - 0.05:
				near = from.distance_to(hit)
				best = hit
	return best


## Where they work on it: on the part itself if they get there, or else on what it sits on.
func _fix(place: Dictionary, slot: String) -> Vector3:
	var at: Vector3 = place.at
	for only: String in [slot, ""]:
		for high in HANDS:
			for yaw: float in [0.0, 0.3, -0.3]:
				var from := at + Vector3.UP * high
				var hit := _hit(from, from + (-(place.way as Vector3)).rotated(Vector3.UP, yaw) * 1.25, only)
				if hit != Vector3.INF:
					return hit
	return at + Vector3.UP * HANDS[0] - (place.way as Vector3) * 0.6


## Which way the ship faces at a spot, seen from there, or ZERO if it isn't there.
func faces(from: Vector3, at: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var near := INF
	var till := at + (at - from).normalized() * 0.15
	for i in _shapes.size():
		var found := _shapes[i].intersect_segment(_in[i] * from, _in[i] * till)
		if found.is_empty():
			continue
		var far := from.distance_squared_to(_at[i] * (found.position as Vector3))
		if far < near:
			near = far
			best = (_in[i].basis.transposed() * (found.normal as Vector3)).normalized()
	return -best if best.dot(from - at) < 0.0 else best


## Where the near side of the hull can be reached best, to wipe it or to climb in.
func beside() -> Dictionary:
	var best := {}
	var least := INF
	for z: float in [-0.5, -0.9, -0.1, -1.3, 0.3, -2.6]:
		var spot := Vector3(-0.35, 0, z)
		var far := _room(spot, Vector3.LEFT)
		if far < least - 0.2:
			least = far
			best = {"at": spot + Vector3.LEFT * maxf(far, CLOSE), "way": Vector3.LEFT}
	best.hold = null
	best.fix = _fix(best, "body")
	return best


## A place to look at the ship as a whole from, so far from what sticks out there if there is
## room. It is the first of these spots along the ship, unless a wing is in the way.
func away(spots: Array[float], far: float) -> Dictionary:
	var z := spots[0]
	var room := _room(Vector3(-0.5, 0, z), Vector3.LEFT)
	for other in spots:
		var there := _room(Vector3(-0.5, 0, other), Vector3.LEFT)
		if there < room - 0.7:
			room = there
			z = other
	return {"at": Vector3(minf(-0.8 - room, maxf(-0.5 - room - far, -2.3)), 0, z), "way": Vector3.LEFT, "hold": null, "fix": Vector3(0, 1.55, lerpf(z, -0.4, 0.5))}


# --- The way there ---

func _is_clear(from: Vector3, to: Vector3) -> bool:
	var way := to - from
	way.y = 0.0
	if way.length() < 0.05:
		return true
	var across := Vector3(way.z, 0, -way.x).normalized() * WIDE * 0.9
	for high: float in [0.3, 1.0, 1.35, 1.6, 1.8]:
		for side: float in [-1.0, 0.0, 1.0]:
			var by := across * side + Vector3.UP * high
			if _hit(Vector3(from.x, 0, from.z) + by, Vector3(to.x, 0, to.z) + by) != Vector3.INF:
				return false
	return true


## The corners of the way from one place to another, round the ship and not through it. The ways
## out of both places are where they can be left without bumping into anything.
func route(from: Vector3, out: Vector3, to: Vector3, back: Vector3) -> Array[Vector3]:
	if _is_clear(from, to):
		return [to]
	var a := _to_lane(from, out)
	var b := _to_lane(to, back)
	var all: Array[Vector3] = [from, a]
	all.append_array(_round(a, b))
	all.append(b)
	all.append(to)
	# Corners that can be cut are cut.
	var way: Array[Vector3] = []
	var i := 0
	while i < all.size() - 1:
		var next := i + 1
		for k in range(all.size() - 1, i + 1, -1):
			if _is_clear(all[i], all[k]):
				next = k
				break
		way.append(all[next])
		i = next
	return way


## Straight out to the lane, or onto it from outside.
func _to_lane(from: Vector3, way: Vector3) -> Vector3:
	var at := Vector2(from.x, from.z)
	if not _lane.has_point(at):
		var on := at.clamp(_lane.position, _lane.end)
		return Vector3(on.x, 0, on.y)
	var far := INF
	if absf(way.x) > 0.01:
		far = minf(far, ((_lane.end.x if way.x > 0.0 else _lane.position.x) - at.x) / way.x)
	if absf(way.z) > 0.01:
		far = minf(far, ((_lane.end.y if way.z > 0.0 else _lane.position.y) - at.y) / way.z)
	return Vector3(at.x, 0, at.y) + Vector3(way.x, 0, way.z) * far


## The corners of the lane between two points on it, the shorter way round.
func _round(a: Vector3, b: Vector3) -> Array[Vector3]:
	var whole := (_lane.size.x + _lane.size.y) * 2.0
	var from := _along(a)
	var till := _along(b)
	var ahead := fposmod(till - from, whole)
	var forward := ahead <= whole * 0.5
	var corners := {0.0: _lane.position, _lane.size.y: Vector2(_lane.position.x, _lane.end.y), _lane.size.y + _lane.size.x: _lane.end, _lane.size.y * 2.0 + _lane.size.x: Vector2(_lane.end.x, _lane.position.y)}
	var passed: Array[Array] = []
	for there: float in corners:
		var far := fposmod(there - from if forward else from - there, whole)
		if far < (ahead if forward else whole - ahead):
			passed.append([far, corners[there]])
	passed.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var found: Array[Vector3] = []
	for one: Array in passed:
		var corner: Vector2 = one[1]
		found.append(Vector3(corner.x, 0, corner.y))
	return found


## How far along the lane a point on it is: down the left side, behind, up the right side.
func _along(at: Vector3) -> float:
	var wide := _lane.size.x
	var long := _lane.size.y
	var near := {at.z - _lane.position.y: absf(at.x - _lane.position.x), long + at.x - _lane.position.x: absf(at.z - _lane.end.y),
		long + wide + _lane.end.y - at.z: absf(at.x - _lane.end.x), long * 2.0 + wide + _lane.end.x - at.x: absf(at.z - _lane.position.y)}
	var best := 0.0
	var least := INF
	for there: float in near:
		if near[there] < least:
			least = near[there]
			best = there
	return best
