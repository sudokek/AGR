class_name PilotWalk
extends RefCounted
## How somebody gets from one place to another, planned before the first step: a turn on the spot
## if they look the other way, a start, as many steps as it takes, and a stop right where they want
## to be. All of it is recorded moves one after another. The steps are made a little longer or
## shorter for it, and corners are rounded.

## More than this they turn round on the spot for, before they walk and once they are there (rad).
const TURNS := 0.9
const TURNS_THERE := 0.5
## How round corners are (m), and how far apart the points of the way are.
const ROUND := 0.6
const FINE := 0.05
## How fast they turn on their way at most (rad each meter).
const TIGHT := 3.6
## Over how many meters somebody who has started looks where they go, and looks where they will
## work before they stop.
const LOOKS := 0.55
## What is steeper than this is stairs.
const STEEP := 0.65
## How long steps are on stairs, beside those on a flat floor.
const SHORT := 0.56
const LOOKS_THERE := 0.8


## Some time of a recorded move.
class Bit:
	var id := ""
	var move: Animation
	var mirrored := false
	var from := 0.0
	var till := 0.0
	var rate := 1.0
	## For a walk: how far along the way it begins (m), and how long the steps are, 1.0 as recorded.
	var along := -1.0
	var stretch := 1.0
	## For a turn: how far they turn (rad), and which way they look before.
	var turn := 0.0
	var looked := 0.0
	## Where they are if it isn't along the way.
	var at := Vector3.ZERO

	func long() -> float:
		return (till - from) / rate

	## Whether it is steps that go round and round.
	func goes_on() -> bool:
		return move.loop_mode != Animation.LOOP_NONE


var bits: Array[Bit] = []
var now := 0
var time := 0.0
## How long a leg is (m), which everything recorded is measured in.
var leg := 0.8
## The way itself, every FINE meters, which way it goes there, and how long it is.
var line := PackedVector3Array()
var yaws := PackedFloat32Array()
var length := 0.0
var end_yaw := 0.0
## What is behind the names of their moves, by how they walk.
var _kind := ""
## How much faster than usual they are.
var _hurries := 1.0
## Whether the way goes up or down anywhere, and how far along it the body is (m).
var climbs := false
var _far_on := 0.0
## How high the floor is at the points of the way, with its edges as sharp as they are.
var _floor := PackedFloat32Array()
## How much shorter steps are there, because it is steep.
var _short := PackedFloat32Array()
## Tells how high the step of some stairs is at a spot, for whoever goes up any.
var treads := Callable()


## `route` are the corners of the way, `face` which way they look in the end, or INF, `hurry` how
## much faster than usual they are, and `seated` whether they have to get up first. Who is walking
## already goes on with their steps: `steps` is where in the walk they are and whether it is mirrored.
func _init(from: Vector3, yaw: float, route: Array[Vector3], face: float, legs: float, hurry := 1.0, seated := false, steps: Array = [], gait := "") -> void:
	leg = legs
	_hurries = hurry
	_kind = "_" + gait if gait else ""
	if steps and route:
		var first := route[0] - from
		var off := absf(angle_difference(yaw, atan2(-first.x, -first.z)))
		if off > 2.1 or first.length() < 1.2 and route.size() == 1:
			# They have to stop for that.
			steps = []
		elif off > 0.35:
			# Nobody turns on their heel while they walk. They go round a bend.
			route = route.duplicate()
			route.push_front(from + Vector3(-sin(yaw), 0.0, -cos(yaw)) * 0.45)
	if seated:
		var up := _add("rise")
		up.at = from
		up.looked = yaw
		var far: Vector3 = up.move.get_meta("goes") * leg
		from += Basis(Vector3.UP, yaw) * Vector3(far.x, 0.0, far.z)
	_lay(from, route)
	if length > 0.15:
		var first := yaws[0]
		var off := angle_difference(yaw, first)
		if absf(off) > TURNS:
			_turn(from, yaw, off, true)
			yaw = first
		if steps:
			_go_on(steps, hurry)
		else:
			_step(hurry)
		var last := yaws[-1]
		end_yaw = face if face != INF else last
		# They look where they go soon, and then where they will work.
		for i in yaws.size():
			var at := i * FINE
			yaws[i] += angle_difference(first, yaw) * (1.0 - smoothstep(0.0, minf(LOOKS, length * 0.5), at))
		var more := angle_difference(last, end_yaw)
		var early := clampf(more, -0.7, 0.7)
		for i in yaws.size():
			yaws[i] += early * smoothstep(length - LOOKS_THERE, length, i * FINE)
		yaw = last + early
		from = line[-1]
	else:
		end_yaw = face if face != INF else yaw
	var left := angle_difference(yaw, end_yaw)
	if absf(left) > TURNS_THERE:
		_turn(from, yaw, left, false)


func _add(id: String) -> Bit:
	var bit := Bit.new()
	bit.id = id
	bit.move = PilotMoves.of(id)
	bit.till = bit.move.length
	bits.append(bit)
	return bit


func _turn(at: Vector3, yaw: float, much: float, goes_on: bool) -> void:
	var bit := _add(("turn_l" if much > 0.0 else "turn_r") + ("_far" if absf(much) > 2.3 else ""))
	bit.at = at
	bit.looked = yaw
	bit.turn = much
	if goes_on:
		# The rest of it is only standing still again.
		bit.till = bit.move.length * (0.78 if absf(much) <= 2.3 else 0.72)
	bit.rate = (1.12 if absf(much) <= 2.3 else 1.25) * maxf(_hurries / 1.4, 1.0)


# --- The way ---

func _lay(from: Vector3, route: Array[Vector3]) -> void:
	var corners: Array[Vector3] = [from]
	for corner in route:
		if corner.distance_to(corners[-1]) > 0.04:
			corners.append(corner)
	var bends := PackedVector3Array([corners[0]])
	for i in range(1, corners.size() - 1):
		var before := corners[i - 1] - corners[i]
		var after := corners[i + 1] - corners[i]
		var r := minf(ROUND, minf(before.length(), after.length()) * 0.48)
		var a := corners[i] + before.normalized() * r
		var b := corners[i] + after.normalized() * r
		for k in 9:
			var t := k / 8.0
			bends.append(a.lerp(corners[i], t).lerp(corners[i].lerp(b, t), t))
	if corners.size() > 1:
		bends.append(corners[-1])
	length = 0.0
	for i in bends.size() - 1:
		length += bends[i].distance_to(bends[i + 1])
	# The same way with its points evenly apart.
	line = PackedVector3Array()
	var part := 0
	var done := 0.0
	var count := maxi(roundi(length / FINE), 1)
	for i in count + 1:
		var want := length * i / count
		while part < bends.size() - 2 and done + bends[part].distance_to(bends[part + 1]) < want:
			done += bends[part].distance_to(bends[part + 1])
			part += 1
		if bends.size() < 2:
			line.append(from)
			continue
		var long := maxf(bends[part].distance_to(bends[part + 1]), 0.0001)
		line.append(bends[part].lerp(bends[part + 1], clampf((want - done) / long, 0.0, 1.0)))
	climbs = false
	_floor = PackedFloat32Array()
	for point in line:
		climbs = climbs or absf(point.y - line[0].y) > 0.02
		_floor.append(point.y)
	if climbs:
		var on := 0
		for i in line.size():
			# The way is rounded off at the corners, but the floor isn't.
			var flat := line[i] * Vector3(1.0, 0.0, 1.0)
			var least := INF
			for k in range(on, mini(on + 2, corners.size() - 1)):
				var a := corners[k] * Vector3(1.0, 0.0, 1.0)
				var b := corners[k + 1] * Vector3(1.0, 0.0, 1.0)
				var near := Geometry3D.get_closest_point_to_segment(flat, a, b)
				if near.distance_to(flat) < least - 0.0001:
					least = near.distance_to(flat)
					_floor[i] = lerpf(corners[k].y, corners[k + 1].y, near.distance_to(a) / maxf(a.distance_to(b), 0.001))
					on = k
		_shorten()
	yaws = PackedFloat32Array()
	for i in line.size():
		var way := line[mini(i + 3, line.size() - 1)] - line[maxi(i - 3, 0)]
		var yaw := atan2(-way.x, -way.z) if way.length() > 0.001 else 0.0
		yaws.append(yaw if i == 0 else yaws[-1] + angle_difference(yaws[-1], yaw))
	_ease_corners()


## Nobody whirls round a corner that is tighter than their steps: they begin to turn before it and
## are done after it.
func _ease_corners() -> void:
	for go in 60:
		var most := 0.0
		for i in yaws.size() - 1:
			most = maxf(most, absf(yaws[i + 1] - yaws[i]))
		if most < TIGHT * FINE:
			return
		var before := yaws[0]
		for i in range(1, yaws.size() - 1):
			var here := yaws[i]
			yaws[i] = (before + 2.0 * here + yaws[i + 1]) * 0.25
			before = here


## Nobody takes long steps up or down something steep. The way counts as longer there, so that it
## takes more of them.
func _shorten() -> void:
	var raw := PackedFloat32Array()
	for i in line.size():
		var a := maxi(i - 2, 0)
		var b := mini(i + 2, line.size() - 1)
		var flat := Vector2(line[b].x - line[a].x, line[b].z - line[a].z).length()
		raw.append(lerpf(1.0, SHORT, smoothstep(0.15, 0.75, absf(_floor[b] - _floor[a]) / maxf(flat, 0.01))))
	var even := PackedFloat32Array()
	var felt := PackedFloat32Array()
	for i in raw.size():
		var all := 0.0
		for k in range(i - 7, i + 8):
			all += raw[clampi(k, 0, raw.size() - 1)]
		even.append(all / 15.0)
		felt.append(0.0 if i == 0 else felt[-1] + line[i].distance_to(line[i - 1]) * 2.0 / (even[i] + even[i - 1]))
	length = felt[-1]
	var count := maxi(roundi(length / FINE), 1)
	var new_line := PackedVector3Array()
	var new_floor := PackedFloat32Array()
	_short = PackedFloat32Array()
	var at := 0
	for i in count + 1:
		var want := length * i / count
		while at < felt.size() - 2 and felt[at + 1] < want:
			at += 1
		var t := clampf((want - felt[at]) / maxf(felt[at + 1] - felt[at], 0.0001), 0.0, 1.0)
		new_line.append(line[at].lerp(line[at + 1], t))
		new_floor.append(lerpf(_floor[at], _floor[at + 1], t))
		_short.append(lerpf(even[at], even[at + 1], t))
	line = new_line
	_floor = new_floor


## How long steps are where the body is now, 1.0 where it is flat.
func short() -> float:
	return _short[clampi(roundi(_far_on / maxf(length, 0.001) * (_short.size() - 1)), 0, _short.size() - 1)] if climbs else 1.0


## Where the body is once it has gone so far, and which way it looks.
func place(far: float) -> Transform3D:
	var at := clampf(far / maxf(length, 0.001), 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(at), line.size() - 2) if line.size() > 1 else 0
	if line.size() < 2:
		return Transform3D(Basis(Vector3.UP, yaws[0]), line[0])
	var t := at - i
	return Transform3D(Basis(Vector3.UP, lerpf(yaws[i], yaws[i + 1], t)), line[i].lerp(line[i + 1], t))


## How high the floor is that far ahead of the body (m), how a foot is tilted on it (rad), and 1 on
## stairs. Those are what is steeper than any ramp.
func ground(ahead: float) -> Vector3:
	var far := _far_on + ahead / short()
	var near := place(far + 0.1).origin
	var back := place(far - 0.1).origin
	var slope := (_floor_at(far + 0.1) - _floor_at(far - 0.1)) / maxf(Vector2(near.x - back.x, near.z - back.z).length(), 0.01)
	if absf(slope) < STEEP:
		return Vector3(_floor_at(far), atan(slope), 0.0)
	return Vector3(treads.call(place(far).origin) if treads.is_valid() else _floor_at(far), 0.0, 1.0)


func _floor_at(far: float) -> float:
	var at := clampf(far / maxf(length, 0.001), 0.0, 1.0) * (_floor.size() - 1)
	var i := mini(int(at), _floor.size() - 1)
	return lerpf(_floor[i], _floor[mini(i + 1, _floor.size() - 1)], at - i)


# --- The steps ---

func _far(move: Animation, from: float, till: float) -> float:
	return (move.position_track_interpolate(PilotMoves.GOES, from).z - move.position_track_interpolate(PilotMoves.GOES, till).z) * leg


## Picks the start, the steps and the stop that fit best.
func _step(hurry: float) -> void:
	var start := PilotMoves.of("start" + _kind)
	var walk := PilotMoves.of("walk" + _kind)
	var stop := PilotMoves.of("stop" + _kind)
	var cycle := _far(walk, 0.0, walk.length)
	var best: Array = []
	var least := INF
	# Nobody takes more than a step or two for a short way.
	for one: Array in start.get_meta("short"):
		var far := _far(start, 0.0, one[1]) + _far(stop, one[2], stop.length)
		var cost: float = one[0] + _odd(length / far)
		if cost < least:
			least = cost
			best = [one[1], one[2], one[3], length / far]
	for i in 2:
		for k in 2:
			var goes_on: Array = start.get_meta("joins")[i]
			var ends: Array = stop.get_meta("joins")[k]
			# In the time of the walk as it is or mirrored, half a cycle is the same the other way round.
			var between := fposmod(ends[2] - goes_on[2], walk.length) / walk.length * cycle
			var far := _far(start, 0.0, goes_on[1]) + _far(stop, ends[1], stop.length) + between
			var rounds := maxi(roundi((length - far) / cycle), 0)
			far += rounds * cycle
			var cost: float = goes_on[0] + ends[0] + _odd(length / far)
			if cost < least:
				least = cost
				best = [goes_on, ends, i == 1, k == 1, rounds, length / far]
	var along := 0.0
	if best.size() == 4:
		along = _walk_bit("start" + _kind, false, 0.0, best[0], along, best[3], hurry)
		_get_going()
		_walk_bit("stop" + _kind, best[2], best[1], stop.length, along, best[3], hurry)
		return
	var stretch: float = best[5]
	var mirrored: bool = best[2]
	along = _walk_bit("start" + _kind, false, 0.0, best[0][1], along, stretch, hurry)
	_get_going()
	var from: float = best[0][2]
	var till: float = best[1][2] + walk.length * (best[4] + (1 if best[1][2] < from else 0))
	along = _walk_bit("walk" + _kind, mirrored, from, till, along, stretch, hurry)
	_walk_bit("stop" + _kind, mirrored != best[3], best[1][1], stop.length, along, stretch, hurry)


## Goes on with the steps they are taking, up to the stop that fits best.
func _go_on(steps: Array, hurry: float) -> void:
	var walk := PilotMoves.of("walk" + _kind)
	var stop := PilotMoves.of("stop" + _kind)
	var cycle := _far(walk, 0.0, walk.length)
	var best: Array = []
	var least := INF
	for k in 2:
		var ends: Array = stop.get_meta("joins")[k]
		var far := _far(stop, ends[1], stop.length) + fposmod(ends[2] - steps[0], walk.length) / walk.length * cycle
		for rounds in [maxi(floori((length - far) / cycle), 0), maxi(ceili((length - far) / cycle), 0)]:
			var whole: float = far + rounds * cycle
			var cost: float = ends[0] + _odd(length / whole)
			if cost < least:
				least = cost
				best = [ends, k == 1, rounds, length / whole]
	var till: float = best[0][2] + walk.length * (best[2] + (1 if best[0][2] < steps[0] else 0))
	var along := _walk_bit("walk" + _kind, steps[1], steps[0], till, 0.0, best[3], hurry)
	_walk_bit("stop" + _kind, steps[1] != best[1], best[0][1], stop.length, along, best[3], hurry)


## How odd steps look that are so many times as long as recorded. Shorter ones are fine, but longer
## ones are soon a lunge.
static func _odd(stretch: float) -> float:
	return log(stretch) * 7.0 if stretch > 1.0 else -log(stretch) * 1.4


## Who has just got up or turned round doesn't stand about first, but walks right on.
func _get_going() -> void:
	if bits.size() > 1:
		var start := bits[-1]
		start.along += _far(start.move, 0.0, 0.3) * start.stretch
		start.from = 0.3


func _walk_bit(id: String, mirrored: bool, from: float, till: float, along: float, stretch: float, hurry: float) -> float:
	var bit := _add(id)
	bit.mirrored = mirrored
	bit.from = from
	bit.till = till
	bit.along = along
	bit.stretch = stretch
	bit.rate = hurry
	var whole := 0.0
	if bit.goes_on():
		var long := bit.move.length
		whole = _far(bit.move, 0.0, long) * (floorf(till / long) - floorf(from / long)) + _far(bit.move, 0.0, fposmod(till, long)) - _far(bit.move, 0.0, fposmod(from, long))
	else:
		whole = _far(bit.move, from, till)
	return along + whole * stretch


# --- Going ---

## Goes on by this many seconds. Returns false once they are there.
func advance(delta: float) -> bool:
	time += delta
	while now < bits.size() and time >= bits[now].long():
		time -= bits[now].long()
		now += 1
	return now < bits.size()


## How long all of it takes.
func long() -> float:
	var all := 0.0
	for one in bits:
		all += one.long()
	return all


## How long it takes until they are there, without the moment in which they come to rest.
func arrives() -> float:
	var last := bits[-1]
	var whole := _far(last.move, 0.0, last.till)
	var t := last.till
	while last.id.begins_with("stop") and t > last.from and whole - _far(last.move, 0.0, t) < 0.05 * leg:
		t -= 1.0 / 30.0
	return long() - (last.till - t) / last.rate


func bit() -> Bit:
	return bits[mini(now, bits.size() - 1)]


## The time in the move of the bit they are at.
func at() -> float:
	return bit().from + time * bit().rate


## Where the body has got to in the move since it began, whole rounds too, in legs.
func gone() -> Vector3:
	var one := bit()
	var t := at()
	var long := one.move.length
	if one.goes_on():
		var round_ := floorf(t / long)
		return PilotMoves.gone(one.move, t - round_ * long, one.mirrored) + PilotMoves.gone(one.move, long, one.mirrored) * round_
	return PilotMoves.gone(one.move, t, one.mirrored)


## Where the body is now.
func root() -> Transform3D:
	var one := bit()
	if one.along < 0.0:
		var yaw := one.looked
		if one.turn != 0.0:
			var whole := PilotMoves.gone(one.move, one.move.length, false).y
			var till := PilotMoves.gone(one.move, one.till, false).y
			# It is turned all the way by the time the move is left.
			yaw += one.turn * (gone().y / (till if one.till < one.move.length - 0.01 else whole))
		return Transform3D(Basis(Vector3.UP, yaw), one.at)
	var start := gone().z
	var first := -_far(one.move, 0.0, one.from if not one.goes_on() else fposmod(one.from, one.move.length)) / leg
	if one.goes_on():
		first += PilotMoves.gone(one.move, one.move.length, false).z * floorf(one.from / one.move.length)
	_far_on = one.along + (first - start) * leg * one.stretch
	return place(_far_on)


## Where they end up.
func goal() -> Vector3:
	return line[-1]
