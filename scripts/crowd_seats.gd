class_name CrowdSeats
extends RefCounted
## The best seats of a map: on the decks beside the road and in the stands at the start, in
## the middle of the people. Whoever only watches a race can see it from there (ChaseCamera),
## and so does the big screen in the hall (RaceReplay).

## Where a camera is on a deck and in a stand (m): in the last rows, over the heads of all others.
## On a deck it is the end that ships come from, so that no post is in front of them.
const ON_DECK := Vector3(10.6, 13.0, 12.5)
const IN_STAND := Vector3(16.0, 19.3, 0.0)
## A ship is watched from so far before a seat to so far behind it (m), if nothing is in the way.
const COMING := 430.0
const GOING := 250.0
## How finely the road is looked at for that, and the way there.
const STEP := 16.0
const RAY := 9.0
## Whatever is thinner than this (m) hides nobody for long, such as posts and flags.
const THIN := 3.0
## The picture is about so high at the ship (m), within these angles.
const HIGH := 34.0
const FOV := Vector2(11.0, 64.0)

## Each as {s, eye, from, to}: from and to, along the road from the seat, are only there once
## somebody asked for them.
var seats: Array[Dictionary] = []

var _layout: TrackLayout
var _scenery: Scenery


## The row it is in at a race track, and one camera for so much road there (m).
const IN_ROW := 6
const VENUE_EACH := 620.0


func _init(track: Track) -> void:
	_layout = track.layout
	_scenery = track.scenery()
	if _scenery == null:
		return
	for deck in _scenery.decks:
		seats.append({"s": deck.x, "eye": _scenery.beside(deck.x, int(deck.y)) * (ON_DECK * Vector3(1.0, 1.0, signf(deck.y)))})
	for stand in _scenery.stands:
		# They stand level at the start, on one spot of the road each.
		var nearest := 0.0
		for s: float in [36.0, 98.0, 160.0, _layout.length - 36.0, _layout.length - 98.0]:
			if _layout.point(s, 0.0, 0.0).distance_squared_to(stand.origin) < _layout.point(nearest, 0.0, 0.0).distance_squared_to(stand.origin):
				nearest = s
		seats.append({"s": nearest, "eye": stand * IN_STAND})
	var plan := _layout.venue()
	if plan.is_empty():
		return
	var side := 1
	var number := maxi(roundi(_layout.length / VENUE_EACH), 1)
	for k in number:
		var i := int((k + 0.5) * plan.count / number)
		# From both sides in turn, and always from the end that ships come from.
		side = -side
		var here: Dictionary = plan.sides[side][i]
		if not here.get("crowd", false):
			continue
		seats.append({"s": i * float(plan.long), "eye": Venue.seat(_layout, i, side, IN_ROW, 3.4)})


## How far past a seat a spot of the road is, the shorter way round the lap.
func past(seat: Dictionary, s: float) -> float:
	return wrapf(s - float(seat.s), -_layout.length * 0.5, _layout.length * 0.5)


func sees(seat: Dictionary, s: float) -> bool:
	var there := past(seat, s)
	if there < -COMING or there > GOING:
		return false
	if not seat.has("from"):
		_look_round(seat)
	return there >= seat.from and there <= seat.to


## The seat for somebody at s with this speed (m/s): the one they are in front of longest, and
## none if that is only for a moment.
func best(s: float, speed: float) -> Dictionary:
	var found := {}
	var longest := maxf(speed, 30.0) * 1.3
	for seat in seats:
		if sees(seat, s) and past(seat, s) < 0.0:
			var left: float = seat.to - past(seat, s)
			if left > longest:
				longest = left
				found = seat
	return found


## The angle at which a ship this far away is large enough.
static func fov_at(away: float) -> float:
	return clampf(rad_to_deg(2.0 * atan(HIGH * 0.5 / maxf(away, 1.0))), FOV.x, FOV.y)


## How far the road is seen from there to both sides.
func _look_round(seat: Dictionary) -> void:
	var eye: Vector3 = seat.eye
	var things := _scenery.solid_near(eye, COMING, THIN)
	for side: int in [-1, 1]:
		var reach := COMING if side < 0 else GOING
		var clear := 0.0
		# Both edges of the road on the way there, which hide it where it climbs or leans.
		var edges := PackedVector3Array()
		while clear + STEP <= reach and _is_clear(eye, fposmod(float(seat.s) + side * (clear + STEP), _layout.length), things, edges):
			clear += STEP
		seat["from" if side < 0 else "to"] = clear * side


func _is_clear(eye: Vector3, s: float, things: Array[Array], edges: PackedVector3Array) -> bool:
	if _layout.piece_at(s).get("tunnel", false) or _layout.in_pipe(s):
		return false
	var at := _layout.point(s, 0.0, 1.5)
	var away := eye.distance_to(at)
	var steps := int(away / RAY)
	for i in range(3, steps):
		var here := eye.lerp(at, i / float(steps))
		if here.y < _scenery.ground_at(here.x, here.z):
			return false
	var flat := Vector2(at.x - eye.x, at.z - eye.z)
	for edge in edges:
		var off := Vector2(edge.x - eye.x, edge.z - eye.z)
		var share := off.dot(flat) / maxf(flat.length_squared(), 1.0)
		if share > 0.1 and share < 0.97 and off.distance_to(flat * share) < STEP * 0.5 and lerpf(eye.y, at.y, share) < edge.y:
			return false
	for side: float in [-1.0, 1.0]:
		edges.append(_layout.point(s, side * Track.ROAD_HALF_WIDTH, 1.0))
	for thing in things:
		var into: Transform3D = thing[1]
		if (thing[0] as AABB).intersects_segment(into * eye, into * at):
			return false
	return true
