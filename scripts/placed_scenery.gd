class_name PlacedScenery
extends RefCounted
## Takes what was put up by hand along to the longer road that is raced on (see
## TrackLayout.LONGER). Everything keeps its size, its place beside the road and its height
## above the ground. A row of the same thing gets more of them, so that it is as close as before.

## How near to the road's middle something made to stand right behind the wall goes by that (m).
const AT_THE_WALL := 80.0
## The same thing at least so many times on one side, each no further than this from the next
## one (m), is a row. Those over the road may be further apart.
const ROW := 4
const APART := 80.0
const APART_OVER := 250.0

var _new: Scenery
var _old: Scenery
var _new_roads: Array[TrackLayout] = []
var _old_roads: Array[TrackLayout] = []


## The same things, as {model, at}, for `scenery`, whose road is the longer one.
static func moved(things: Array[Dictionary], scenery: Scenery) -> Array[Dictionary]:
	var mover := PlacedScenery.new()
	mover._new = scenery
	mover._old = Scenery.land_of(scenery.layout.as_drawn())
	mover._new_roads = scenery.layout.roads()
	mover._old_roads = mover._old.layout.roads()
	var found := mover._move(things)
	mover._old.free()
	return found


func _move(things: Array[Dictionary]) -> Array[Dictionary]:
	var points := PackedVector3Array()
	var whose: Array[Vector2] = []
	for i in _old_roads.size():
		for k in int(_old_roads[i].length / 15.0):
			points.append(_old_roads[i].point(k * 15.0, 0.0, 0.0))
			whose.append(Vector2(i, k * 15.0))
	var found: Array[Dictionary] = []
	var rows := {}
	for thing in things:
		var note := _note(thing, points, whose)
		found.append({"model": thing.model, "at": _place(note)})
		var row := [note.model, note.how, note.road, note.side]
		if not rows.has(row):
			rows[row] = [] as Array[Dictionary]
		rows[row].append(note)
	for row: Array in rows:
		found.append_array(_between(rows[row], APART_OVER if row[1] == "over" else APART))
	return found


## Where something is, told by the road: how far along it, and where from there.
func _note(thing: Dictionary, points: PackedVector3Array, whose: Array[Vector2]) -> Dictionary:
	var at: Transform3D = thing.at
	var nearest := INF
	var road := 0
	var s := 0.0
	var how := "over" if Scenery.is_for(thing.model, "over") else "edge" if Scenery.is_for(thing.model, "edge") else "hang" if Scenery.is_for(thing.model, "hang") else "ground"
	for i in points.size():
		# Those two only know the lap itself.
		if whose[i].x > 0.0 and (how == "over" or how == "edge"):
			break
		var away := points[i].distance_squared_to(at.origin)
		if away < nearest:
			nearest = away
			road = int(whose[i].x)
			s = whose[i].y
	if how == "edge" and nearest > AT_THE_WALL * AT_THE_WALL:
		how = "ground"
	var from := _old_roads[road]
	var frame := from.frame_at(s)
	s = clampf(s - (at.origin - frame.origin).dot(frame.basis.z), 0.0, from.length - 0.01)
	var side := 0 if how == "over" else 1 if from.frame_at(s).basis.x.dot(at.origin - from.frame_at(s).origin) > 0.0 else -1
	var note := {"model": thing.model, "how": how, "road": road, "side": side, "s": s, "high": 0.0}
	note.off = _base(_old, from, s, how, side).affine_inverse() * at
	if how == "ground" or how == "hang":
		note.high = at.origin.y - _level(_old, how, at.origin)
	return note


## What a place is told from.
func _base(land: Scenery, road: TrackLayout, s: float, how: String, side: int) -> Transform3D:
	if how == "edge":
		return land.beside(s, side)
	if how == "over":
		return land.across(s)
	var frame := road.frame_at(s)
	var right := Vector3(frame.basis.x.x, 0.0, frame.basis.x.z)
	# On its side in a corkscrew it has no right that is level.
	if land.floats() or right.length() < 0.1:
		return frame
	right = right.normalized()
	return Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), frame.origin)


## The height that something's own is told from: the ground, or the ceiling it hangs from.
func _level(land: Scenery, how: String, at: Vector3) -> float:
	var roof := land.roof_at(at.x, at.z) if how == "hang" else INF
	return roof if roof < INF else land.ground_at(at.x, at.z)


func _place(note: Dictionary) -> Transform3D:
	var road := _new_roads[note.road]
	var s: float = note.s / _old_roads[note.road].length * road.length
	var at: Transform3D = _base(_new, road, s, note.how, note.side) * (note.off as Transform3D)
	if (note.how == "ground" or note.how == "hang") and not _new.floats():
		at.origin.y = _level(_new, note.how, at.origin) + float(note.high)
	return at


## What goes in between the things of each row.
func _between(notes: Array[Dictionary], apart: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var more := roundi(_new.layout.big) - 1
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s)
	var first := 0
	for i in range(1, notes.size() + 1):
		if i < notes.size() and notes[i].s - notes[i - 1].s <= apart:
			continue
		if i - first >= ROW:
			for k in range(first, i - 1):
				for n in more:
					var part := (n + 1.0) / (more + 1.0)
					var one := notes[k].duplicate()
					one.s = lerpf(notes[k].s, notes[k + 1].s, part)
					one.high = lerpf(notes[k].high, notes[k + 1].high, part)
					var off: Transform3D = notes[k].off
					one.off = Transform3D(off.basis, off.origin.lerp((notes[k + 1].off as Transform3D).origin, part))
					found.append({"model": one.model, "at": _place(one)})
		first = i
	return found
