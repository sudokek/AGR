class_name TrackShaper
extends RefCounted
## Keeps a lap joined up while the track editor changes it. When one piece is
## changed or a joint is pulled, the pieces around it stretch and bend by as
## little as possible to make up for it. While a lap is still being built its end
## is loose, and then whatever comes after a change just moves along. Editor only.

const SPAN_STEPS := 40
const TRIES := 30
const CLOSE_ENOUGH := 0.02
const MIN_LENGTH := 40.0
const MAX_LENGTH := 3000.0
## The tightest a turn is squeezed: metres of road per radian.
const TIGHTEST := 100.0
const MIN_TURN := 0.09
const MAX_TURN := 4.7
## How far a piece may give in one try.
const LENGTH_GIVE := 150.0
const TURN_GIVE := 0.35
## The most a loose piece bends, and the least before it counts as straight, in radians.
const MOST_BEND := 3.6
const LEAST_BEND := 0.07
## Counts a radian of missing turn as this many metres of gap.
const TURN_WORTH := 200.0
## A point that is pulled bends this many pieces on either side of it, and the
## pieces are made this long if they are part of a straight, in metres.
const REACH := 2
const NEAR_POINT := 110.0
## A road alongside another: how far apart their middles are, how much road it
## takes to swing out that far, and the shortest stretch that has room for both
## swings, in metres.
const ALONGSIDE_APART := 95.0
const ALONGSIDE_SWING := 320.0
const ALONGSIDE_LEAST := 520.0

var segments: Array
var _turn_goal := 0.0
## Where the end has to be on the map: back at the start for a lap.
var _goal := Vector2.ZERO
var _is_path := false
## The ends of a split's path stay level.
var _level_ends := false
var _loose := false
## Every piece may bend to make things fit, straights too.
var _free := false
## How long the road has to be in all, or 0 if any length will do.
var _long := 0.0
var _spans: Array[Vector2] = []


## For a path of a split, `goal` is where it has to end, as (x, z, turn in radians).
func _init(from: Array, goal := Vector3.INF, loose := false) -> void:
	segments = from.duplicate(true)
	_loose = loose
	if goal != Vector3.INF:
		_goal = Vector2(goal.x, goal.y)
		_turn_goal = goal.z
		_is_path = true
		_level_ends = true
		return
	var total := 0.0
	for seg: Dictionary in segments:
		total += seg.get("turn", 0.0)
	_turn_goal = deg_to_rad(roundf(total / 360.0) * 360.0)


## Joins up a lap that has come apart. True if it worked.
func join() -> bool:
	# A figure 8 turns as much one way as the other. Without enough road for one,
	# the lap goes round once.
	var bends := 0.0
	for seg: Dictionary in segments:
		bends += absf(seg.get("turn", 0.0))
	if _turn_goal == 0.0 and _goal == Vector2.ZERO and bends < 420.0:
		_turn_goal = TAU
	return _solve([], [], Vector2.ZERO)


## Moves the joint at the start of a piece (the middle of two, if given) to a
## place on the map, given as (x, z).
func pull(joints: Array, to: Vector2) -> bool:
	if _loose:
		return _bend(joints[-1] - 1, to)
	# Joints on the start straight can only slide along it.
	var before := range(0, joints[0])
	var after := range(joints[-1], segments.size())
	for side: Array in [] if _free else [before, after]:
		if side.all(func(i: int) -> bool: return segments[i].get("turn", 0.0) == 0.0 and segments[i].get("type", "") != "loop"):
			to.x = 0.0 if side == before else _goal.x
	return _solve([], joints, to)


# --- Points: joints that move without the rest of the road ---

## A shaper for just the pieces from one joint to another, which stay in place.
func _stretch(first: int, last: int) -> TrackShaper:
	var run := segments.slice(first, last)
	var part := TrackShaper.new(run, walk(run, false))
	part._level_ends = false
	part._free = true
	return part


func _put_back(first: int, last: int, part: TrackShaper) -> void:
	segments = segments.slice(0, first) + part.segments + segments.slice(last)


## Whether a second road can leave on a piece or come back on it. Roads part
## and meet on level road, so the piece lies flat afterwards: its lean, hill and
## tunnel go. A climb can't go like that, as the lap would no longer add up.
static func can_fork(seg: Dictionary) -> bool:
	return not TrackLayout.keeps_shape(seg) and is_zero_approx(seg.get("rise", 0.0))


## Whether a piece has something that goes when roads part or meet on it.
static func fork_flattens(seg: Dictionary) -> bool:
	return seg.get("tunnel", false) or ["hill", "bank"].any(func(key: String) -> bool: return seg.get(key, 0.0) != 0.0)


## Straight road with nothing on it that can't be cut in two anywhere.
static func is_plain(seg: Dictionary) -> bool:
	return not TrackLayout.keeps_shape(seg) and not ["turn", "hill", "rise", "climb"].any(func(key: String) -> bool: return seg.get(key, 0.0) != 0.0)


## The pieces that may bend when a joint is pulled, as (first, one past the last).
func _reach_of(joint: int) -> Vector2i:
	var first := joint
	while first > 1 and joint - first < REACH and not TrackLayout.keeps_shape(segments[first - 1]):
		first -= 1
	var last := joint
	while last < segments.size() - int(_is_path) and last - joint < REACH and not TrackLayout.keeps_shape(segments[last]):
		last += 1
	return Vector2i(first, last)


## Cuts the straights next to a joint so that only their near ends bend. Gives
## back where the joint is now.
func _make_room(joint: int) -> int:
	var before: Dictionary = segments[joint - 1]
	if is_plain(before):
		var kept := 60.0 if joint == 1 else MIN_LENGTH
		if before.length >= kept + NEAR_POINT * 2.0:
			joint += _cut(joint - 1, [before.length - NEAR_POINT * 2.0, NEAR_POINT, NEAR_POINT], [1, 2])
		elif joint == 1:
			if before.length >= kept + MIN_LENGTH * 2.0:
				var half: float = (before.length - kept) / 2.0
				joint += _cut(0, [kept, half, half], [1, 2])
		elif before.length >= MIN_LENGTH * 2.0:
			joint += _cut(joint - 1, [before.length / 2.0, before.length / 2.0], [0, 1])
	elif joint > 2 and is_plain(segments[joint - 2]) and segments[joint - 2].length >= MIN_LENGTH + NEAR_POINT:
		joint += _cut(joint - 2, [segments[joint - 2].length - NEAR_POINT, NEAR_POINT], [1])
	var after: Dictionary = segments[joint]
	if is_plain(after):
		if after.length >= MIN_LENGTH + NEAR_POINT * 2.0:
			_cut(joint, [NEAR_POINT, NEAR_POINT, after.length - NEAR_POINT * 2.0], [0, 1])
		elif after.length >= MIN_LENGTH * 2.0:
			_cut(joint, [after.length / 2.0, after.length / 2.0], [0, 1])
	elif joint < segments.size() - 1 and is_plain(segments[joint + 1]) and segments[joint + 1].length >= MIN_LENGTH + NEAR_POINT:
		_cut(joint + 1, [NEAR_POINT, segments[joint + 1].length - NEAR_POINT], [0])
	return joint


## Swaps a plain straight for several that are as long together. Gives back how
## many pieces that added. Those among `near` are marked as cut off for a point.
func _cut(index: int, lengths: Array, near := []) -> int:
	var from: Dictionary = segments.pop_at(index)
	for i in lengths.size():
		var part := from.merged({"length": snappedf(lengths[i], 0.001)}, true)
		if i in near:
			part["near"] = true
		segments.insert(index + i, part)
	return lengths.size() - 1


## Moves one joint to a place on the map and bends just the road next to it. Gives
## back where in the row the joint is now, or -1 if it can't get there.
func nudge(joint: int, to: Vector2) -> int:
	if joint < 1 or joint >= segments.size():
		return -1
	joint = _make_room(joint)
	var reach := _reach_of(joint)
	if reach.x == joint or reach.y == joint or reach.y - reach.x < 3:
		return -1
	var start := walk(segments.slice(0, reach.x), false)
	var here := walk(segments.slice(0, joint), false)
	var from := Vector2(here.x, here.y)
	var part := _stretch(reach.x, reach.y)
	# A long way goes in steps, so that it can follow.
	var steps := maxi(ceili(from.distance_to(to) / 40.0), 1)
	for i in range(1, steps + 1):
		var place := (from.lerp(to, float(i) / steps) - Vector2(start.x, start.y)).rotated(-start.z)
		if not part.pull([joint - reach.x], place):
			return -1
	_put_back(reach.x, reach.y, part)
	return joint


## Cuts a piece in two, so there is a joint to grab. The road stays where it is.
func add_point(index: int, along: float) -> bool:
	var seg: Dictionary = segments[index]
	# A hill is cut at its top: two climbs that meet there have its shape.
	var humps := TrackLayout.humps_of(seg) if seg.get("hill", 0.0) != 0.0 else 1
	if humps > 1:
		# Between two of its humps.
		along = seg.length * clampi(roundi(along / seg.length * humps), 1, humps - 1) / humps
	elif seg.get("hill", 0.0) != 0.0:
		along = seg.length / 2.0
	if TrackLayout.keeps_shape(seg) or along < MIN_LENGTH or seg.length - along < MIN_LENGTH:
		return false
	# What takes the road over or under a crossing is worked out again afterwards.
	for key: String in ["hop", "dip"]:
		seg.erase(key)
	var original := seg.duplicate(true)
	var second := seg.duplicate(true)
	var t: float = along / seg.length
	seg["length"] = snappedf(along, 0.001)
	second["length"] = snappedf(second.length - along, 0.001)
	for key: String in ["rise", "climb"]:
		if second.get(key, 0.0) != 0.0 or key == "rise" and seg.has("hill"):
			var whole: float = second.get(key, 0.0)
			var up := whole * t * t * t * (10.0 - 15.0 * t + 6.0 * t * t)
			if key == "rise":
				up += seg.get("hill", 0.0) * 16.0 * t * t * (1.0 - t) * (1.0 - t) if humps == 1 else 0.0
			seg[key] = snappedf(up, 0.01)
			second[key] = snappedf(whole - up, 0.01)
	if humps > 1:
		seg["humps"] = roundi(t * humps)
		second["humps"] = humps - roundi(t * humps)
	for half: Dictionary in [seg, second] if humps == 1 else []:
		if half.erase("hill"):
			half.erase("bridge")
			if half.type == "hill":
				half["type"] = "straight"
	var turn: float = seg.get("turn", 0.0)
	if turn == 0.0:
		# Two climbs cover a little more or less of the map than the one piece did.
		# Both get as much longer or shorter as it takes to end where it ended.
		var reach := _span(original, original.length, 0.0).y
		for i in 4:
			var now := _span(seg, seg.length, 0.0).y + _span(second, second.length, 0.0).y
			if absf(now - reach) < 0.005:
				break
			for half: Dictionary in [seg, second]:
				half["length"] = snappedf(half.length * reach / now, 0.001)
		segments.insert(index + 1, second)
		return true
	# A turn winds on and off inside each piece, so two halves don't make the curve
	# the one piece did. They are bent until they end where it did: on their own if
	# they can, or else with the pieces next to them.
	seg["turn"] = snappedf(turn * TrackLayout._ease(t), 0.0001)
	second["turn"] = snappedf(turn - seg.turn, 0.0001)
	segments.insert(index + 1, second)
	for reach: Vector2i in [Vector2i(index, index + 2), _reach_of(index + 1)]:
		var goal := walk(segments.slice(reach.x, index) + [original] + segments.slice(index + 2, reach.y), false)
		var part := _stretch(reach.x, reach.y)
		part._goal = Vector2(goal.x, goal.y)
		part._turn_goal = goal.z
		if part.join():
			_put_back(reach.x, reach.y, part)
			return true
	return false


## Takes a joint away, making one piece of the two next to it. A dent that was
## pulled out of a straight becomes straight again.
func drop_point(joint: int) -> bool:
	if joint < 1 or joint >= segments.size():
		return false
	var one: Dictionary = segments[joint - 1]
	var two: Dictionary = segments[joint]
	if TrackLayout.keeps_shape(one) or TrackLayout.keeps_shape(two):
		return false
	for reach in [1, REACH]:
		var first: int = joint - reach
		var last: int = joint + reach
		if first < 0 or last > segments.size():
			continue
		var run := segments.slice(first, last)
		if run.any(func(seg: Dictionary) -> bool: return TrackLayout.keeps_shape(seg) or seg.has("hill") or seg.has("rise") or seg.has("climb")):
			continue
		# Further out, only what was cut off a straight to let a point move: a
		# chicane somebody built stays.
		if reach > 1 and not run.all(func(seg: Dictionary) -> bool: return seg.get("near", false)):
			continue
		var end := walk(run, false)
		if absf(end.x) > 2.0 or absf(end.z) > 0.02 or end.y >= 0.0:
			continue
		var length := -end.y
		if reach > 1:
			# The rest of the straight it was part of.
			for side: int in [first - 1, last]:
				if side >= 0 and side < segments.size() and is_plain(segments[side]):
					length += segments[side].length
					first = mini(first, side)
					last = maxi(last, side + 1)
		var whole := one.duplicate()
		if whole.has("turn"):
			whole.erase("turn")
			whole.erase("bank")
		whole.merge({"type": "straight", "length": snappedf(length, 0.001)}, true)
		whole.erase("near")
		segments = segments.slice(0, first) + [whole] + segments.slice(last)
		return _solve([], [], Vector2.ZERO)
	var reach := _reach_of(joint)
	var run := segments.slice(reach.x, reach.y)
	var goal := walk(run, false)
	var both := walk([one, two], false)
	one["length"] = one.length + two.length
	for key: String in ["turn", "rise", "climb"]:
		if one.has(key) or two.has(key):
			one[key] = one.get(key, 0.0) + two.get(key, 0.0)
	if absf(one.get("turn", 0.0)) >= 1.0:
		one["type"] = "turn"
		if not one.has("bank"):
			one["bank"] = two.get("bank", lean_for(deg_to_rad(one.turn), one.length))
	elif one.has("turn"):
		# A left and a right that cancel out, or as good as, leave plain road, which
		# doesn't lean. What little is left of the turn is seen to below.
		one.erase("turn")
		one.erase("bank")
		if one.get("type", "") == "turn":
			one["type"] = "straight"
	one.erase("near")
	segments.remove_at(joint)
	# One piece that ends as far away as the two did. If they were cut from one, that
	# is the piece they were.
	var far := Vector2(both.x, both.y).length()
	for i in 6:
		var now := _span(one, one.length, deg_to_rad(one.get("turn", 0.0))).length()
		one["length"] = snappedf(maxf(one.length * far / maxf(now, 1.0), _shortest(one)), 0.001)
	var after := walk([one], false)
	if Vector2(after.x, after.y).distance_to(Vector2(both.x, both.y)) < 0.3:
		return true
	var part := _stretch(reach.x, reach.y - 1)
	part._goal = Vector2(goal.x, goal.y)
	part._turn_goal = goal.z
	if part.join():
		_put_back(reach.x, reach.y - 1, part)
		return true
	return _solve([], [], Vector2.ZERO)


# --- Several pieces at once ---

## Gives every one of these pieces the same length.
func equalize(indexes: Array, length: float) -> bool:
	var old := indexes.map(func(i: int) -> float: return segments[i].length)
	var most := 0.0
	for each: float in old:
		most = maxf(most, absf(each - length))
	var steps := maxi(ceili(most / 100.0), 1)
	for step in range(1, steps + 1):
		for k in indexes.size():
			var seg: Dictionary = segments[indexes[k]]
			seg["length"] = snappedf(lerpf(old[k], maxf(length, _shortest(seg)), float(step) / steps), 0.001)
		if not _solve(indexes, [], Vector2.ZERO):
			return false
	return true


## Turns these pieces left to right.
func flip(indexes: Array) -> bool:
	for i: int in indexes:
		segments[i] = _mirrored(segments[i])
	var total := 0.0
	for seg: Dictionary in segments:
		total += seg.get("turn", 0.0)
	if not _is_path:
		_turn_goal = deg_to_rad(roundf(total / 360.0) * 360.0)
	return _solve([], [], Vector2.ZERO)


## Turns a stretch into a split with a second road beside it, which swings out,
## runs along it and comes back in. Gives every way that could be done, best
## first, for the editor to try on the lap. None if the stretch is too short.
static func alongside(run: Array) -> Array:
	run = run.duplicate(true)
	# No split goes inside a split, and a split has one level for all its roads.
	if run.any(func(seg: Dictionary) -> bool: return seg.has("paths") or seg.get("layer_set", false)):
		return []
	for i: int in [0, -1]:
		if not can_fork(run[i]):
			return []
		run[i] = TrackLayout.level(run[i])
	if length_of(run) < ALONGSIDE_LEAST:
		return []
	var road := TrackLayout.new()
	road.segments = run
	road.rebuild()
	var goal := walk(run)
	var from := {"type": "split", "length": length_of(run), "paths": [run]}
	if absf(goal.z) > 0.0005:
		from["turn"] = snappedf(rad_to_deg(goal.z), 0.0001)
	var up := road.point(road.length - 0.01, 0.0, 0.0).y - road.point(0.0, 0.0, 0.0).y
	# The outside of a bend has the room.
	var outside := -1.0 if goal.z > 0.0 else 1.0
	var found := []
	for side: float in [outside, -outside]:
		for apart: float in [ALONGSIDE_APART, ALONGSIDE_APART * 1.35]:
			var line := PackedVector2Array()
			var swing := minf(ALONGSIDE_SWING, road.length * 0.45)
			var count := maxi(roundi(road.length / 15.0), 8)
			var right := Vector2.RIGHT
			for i in count + 1:
				var s := minf(road.length * i / count, road.length - 0.01)
				var out := side * apart * smoothstep(0.0, swing, s) * (1.0 - smoothstep(road.length - swing, road.length, s))
				var frame := road.frame_at(s)
				# To the side on the map, however the road leans or climbs there.
				var ahead := Vector2(-frame.basis.z.x, -frame.basis.z.z)
				if ahead.length() > 0.3:
					right = Vector2(-ahead.y, ahead.x).normalized()
				line.append(Vector2(frame.origin.x, frame.origin.z) + right * out)
			var pieces := _pieces_along(line)
			if pieces.size() < 3:
				continue
			if absf(up) > 0.5:
				# It has to end as high as the road it runs beside.
				var longest := 1
				for i in range(1, pieces.size() - 1):
					if pieces[i].length > pieces[longest].length:
						longest = i
				pieces[longest]["rise"] = snappedf(up, 0.01)
			var shaper := TrackShaper.new(pieces, goal)
			shaper._free = true
			if shaper.join():
				var made := from.duplicate(true)
				made.paths.append(shaper.segments)
				found.append(made)
	return found


## Road pieces that follow a line on the map from its first point to its last.
static func _pieces_along(line: PackedVector2Array) -> Array:
	var runs := []
	for i in line.size() - 1:
		var here := line[i + 1] - line[i]
		var bend := here.angle_to(line[i + 2] - line[i + 1]) if i < line.size() - 2 else 0.0
		# On the map z points down, which makes a turn to the right positive.
		var way := 0.0 if absf(bend) < 0.0011 * here.length() else signf(bend)
		if runs.is_empty() or runs[-1].way != way:
			runs.append({"way": way, "length": 0.0, "turn": 0.0})
		runs[-1].length += here.length()
		runs[-1].turn += bend
	var pieces := []
	for run: Dictionary in TrackSketch._merge(runs):
		if run.way == 0.0:
			pieces.append({"type": "straight", "length": snappedf(maxf(run.length, MIN_LENGTH), 0.001)})
			continue
		var parts := ceili(absf(run.turn) / 2.2)
		for i in parts:
			var length := maxf(run.length / parts, absf(run.turn) / parts * TIGHTEST)
			# Level, as the two roads share their surface where they part.
			pieces.append({"type": "turn", "length": snappedf(length, 0.001), "turn": snappedf(rad_to_deg(run.turn) / parts, 0.0001)})
	return pieces


## Makes every path of a split as long as asked, or as close as it gets.
static func same_length(from: Dictionary, length: float) -> Dictionary:
	var made := from.duplicate(true)
	for i in made.paths.size():
		var best := []
		var now := length_of(from.paths[i])
		# Halfway back, and again, until it fits.
		var want := length
		for attempt in 7:
			var found := _stretched(made, i, want)
			if not found.is_empty():
				best = found
				if want == length:
					break
				now = want
				want = (want + length) / 2.0
			else:
				want = (now + want) / 2.0
			if absf(want - now) < 5.0:
				break
		if not best.is_empty():
			made.paths[i] = best
	made["length"] = length_of(made.paths[0])
	return made


## One path of a split at another length, or [].
static func _stretched(split_piece: Dictionary, way: int, length: float) -> Array:
	var path: Array = split_piece.paths[way]
	var goal := walk(path)
	var bends := path.any(func(seg: Dictionary) -> bool: return absf(seg.get("turn", 0.0)) > 3.0)
	# As it is first. If that gets nowhere, with a bulge to one side or the other:
	# straight road has to be told which way to give.
	for side: float in [0.0, 1.0, -1.0] if bends else [1.0, -1.0]:
		var shaper := TrackShaper.new(path, goal)
		shaper._free = true
		for end: int in [0, -1]:
			shaper.segments[end] = TrackLayout.level(shaper.segments[end])
		# More pieces give it more ways to get longer.
		for again in 4:
			var longest := -1
			for k in shaper.segments.size():
				var seg: Dictionary = shaper.segments[k]
				if not TrackLayout.keeps_shape(seg) and seg.length >= 160.0 and (longest < 0 or seg.length > shaper.segments[longest].length):
					longest = k
			if shaper.segments.size() >= 6 or longest < 0 or not shaper.add_point(longest, shaper.segments[longest].length / 2.0):
				break
		if side != 0.0:
			var bendy := range(shaper.segments.size()).filter(func(k: int) -> bool: return not TrackLayout.keeps_shape(shaper.segments[k]))
			if bendy.size() < 4:
				continue
			var first := (bendy.size() - 4) / 2
			for q in 4:
				var seg: Dictionary = shaper.segments[bendy[first + q]]
				_bend_to(seg, deg_to_rad(seg.get("turn", 0.0) + 12.0 * side * (1.0 if q in [0, 3] else -1.0)))
			if not shaper.join():
				continue
		var start := length_of(shaper.segments)
		var steps := maxi(ceili(absf(length - start) / 60.0), 1)
		var fits := true
		for step in range(1, steps + 1):
			shaper._long = lerpf(start, length, float(step) / steps)
			fits = shaper.join()
			if not fits:
				break
		if fits:
			var made := split_piece.duplicate(true)
			made.paths[way] = shaper.segments
			if not is_blocked(made):
				return shaper.segments
	return []


## Bends one piece of a loose road so that it ends at a place on the map.
func _bend(index: int, to: Vector2) -> bool:
	var seg: Dictionary = segments[index]
	if TrackLayout.keeps_shape(seg):
		return false
	var from := walk(segments.slice(0, index), false)
	var ahead := (to - Vector2(from.x, from.y)).rotated(-from.z)
	# A turn ends up half its angle to the side. The start line stays on straight road.
	var turn := clampf(2.0 * atan2(ahead.x, -ahead.y), -MOST_BEND, MOST_BEND)
	if index == 0:
		ahead = Vector2(0.0, minf(ahead.y, 0.0))
	if index == 0 or absf(turn) < LEAST_BEND:
		turn = 0.0
	var length := MIN_LENGTH
	for i in 4:
		length *= ahead.length() / maxf(_span(seg, length, turn).length(), 1.0)
		length = clampf(length, maxf(_shortest(seg), absf(turn) * TIGHTEST), MAX_LENGTH)
	if turn == 0.0:
		if seg.has("turn"):
			seg.erase("bank")
		seg.erase("turn")
		seg["type"] = "hill" if seg.has("hill") else "straight"
	else:
		if not seg.has("turn"):
			seg["bank"] = seg.bank * signf(turn) if seg.has("bank") else lean_for(turn, length)
		seg["turn"] = snappedf(rad_to_deg(turn), 0.0001)
		seg["type"] = "turn"
	seg["length"] = snappedf(length, 0.001)
	return true


## A bank that looks right for a turn, in degrees.
static func lean_for(turn: float, length: float) -> float:
	return roundf(clampf(absf(rad_to_deg(turn)) / length * 90.0, 6.0, 32.0))


## Gives a piece a new length and turn, a bit at a time so the rest can follow.
func reshape(index: int, length: float, turn: float) -> bool:
	var seg: Dictionary = segments[index]
	var old_length: float = seg.get("length", 100.0)
	var old_turn: float = seg.get("turn", 0.0)
	var steps := maxi(ceili(maxf(absf(turn - old_turn) / 15.0, absf(length - old_length) / 150.0)), 1)
	for i in range(1, steps + 1):
		seg["length"] = lerpf(old_length, length, float(i) / steps)
		seg["turn"] = lerpf(old_turn, turn, float(i) / steps)
		if not _solve([index], [], Vector2.ZERO):
			return false
	if turn == 0.0:
		seg.erase("turn")
	return true


## Puts a new piece in at an index. If it goes into the middle of a straight,
## split_at is how far along that straight, which is the one before the index.
func insert(index: int, piece: Dictionary, split_at := -1.0) -> bool:
	piece = piece.duplicate(true)
	var length: float = piece.length
	var turn: float = piece.get("turn", 0.0)
	var across := _span(piece, length, 0.0).y
	if split_at >= 0.0:
		# Swapping road for the same distance of new road leaves the lap joined.
		var before: Dictionary = segments[index - 1]
		var left: float = before.length - across
		if left >= MIN_LENGTH * 2.0:
			var after := before.duplicate()
			before["length"] = clampf(split_at - across / 2.0, MIN_LENGTH, left - MIN_LENGTH)
			after["length"] = left - before.length
			segments.insert(index, after)
		else:
			var after := before.duplicate()
			before["length"] = before.length / 2.0
			after["length"] = before.length
			segments.insert(index, after)
	piece["turn"] = 0.0
	segments.insert(index, piece)
	return reshape(index, length, turn)


## Takes a piece out, shrinking it away first.
func remove(index: int) -> bool:
	var seg: Dictionary = segments[index]
	var across := _span(seg, seg.length, deg_to_rad(seg.get("turn", 0.0))).y
	if seg.get("turn", 0.0) == 0.0:
		seg["length"] = across
	for key in ["hill", "humps", "rise", "climb", "layer", "bank", "drift", "rolls", "size", "launch", "land", "paths", "fall", "steep", "steps", "tunnel", "big", "under", "pipe", "glass", "ground"]:
		seg.erase(key)
	seg["type"] = "straight"
	if not reshape(index, 1.0, 0.0):
		return false
	segments.remove_at(index)
	return _solve([], [], Vector2.ZERO)


# --- The sums ---

## Where a piece ends, seen from its start: (metres right, metres forward).
## Follows TrackLayout._integrate.
static func _span(seg: Dictionary, length: float, turn: float) -> Vector2:
	if seg.has("paths"):
		var end := walk(seg.paths[0])
		return Vector2(end.x, -end.y)
	if seg.get("type", "") == "stairs":
		var steps := clampi(int(seg.get("steps", 4)), 1, 40)
		var step := {"type": "jump", "size": "step", "fall": seg.get("fall", 40.0) / steps, "length": length / steps}
		return _span(step, length / steps, 0.0) * steps
	if seg.get("type", "") == "flip":
		var along := 0.0
		for part in TrackLayout.flip_parts(seg, length):
			along += _span(part, part.length, 0.0).y
		return Vector2(0.0, along)
	var loop: bool = seg.get("type", "") == "loop"
	if seg.get("type", "") == "straight" and seg.get("hop", -1.0) >= 0.0:
		# The jump in it covers a little less ground than it is long.
		var over := TrackLayout.hop_piece()
		if seg.hop + over.length <= length + 0.5:
			var plain := seg.duplicate()
			plain.erase("hop")
			return Vector2(0.0, _span(plain, length - over.length, 0.0).y + _span(over, over.length, 0.0).y)
	if turn == 0.0 and not TrackLayout.keeps_shape(seg) and not seg.has("dip") and not ["hill", "rise", "climb"].any(func(key: String) -> bool: return seg.get(key, 0.0) != 0.0):
		return Vector2(0.0, length)
	var at := Vector2.ZERO
	if seg.get("type", "") == "corkscrew":
		for i in SPAN_STEPS:
			var along := TrackLayout._winding(seg, (i + 0.5) / SPAN_STEPS, length)
			at += Vector2(along.x, along.z)
		return at * length / SPAN_STEPS
	for i in SPAN_STEPS:
		var t := (i + 0.5) / SPAN_STEPS
		var ease := TrackLayout._ease(t)
		var pitch := TrackLayout._slope(seg, t, length)
		var side := 0.0
		if loop:
			pitch += TAU * ease
			side = seg.get("drift", 0.0) * 30.0 * t * t * (1.0 - t) * (1.0 - t) / length
		var yaw := turn * ease
		at.x += cos(pitch) * sin(yaw) + side * cos(yaw)
		at.y += cos(pitch) * cos(yaw) - side * sin(yaw)
	return at * length / SPAN_STEPS


## Where a path of a split ends, as (x, z, turn in radians). Or, if it isn't one,
## any row of pieces.
static func walk(path: Array, is_path := true) -> Vector3:
	var at := Vector2.ZERO
	var yaw := 0.0
	for i in path.size():
		var seg: Dictionary = TrackLayout.level(path[i]) if is_path and i in [0, path.size() - 1] else path[i]
		var turn := deg_to_rad(seg.get("turn", 0.0))
		var span := _span(seg, seg.get("length", 100.0), turn)
		at += span.x * Vector2(cos(yaw), sin(yaw)) + span.y * Vector2(sin(yaw), -cos(yaw))
		yaw += turn
	return Vector3(at.x, at.y, yaw)


static func length_of(path: Array) -> float:
	var sum := 0.0
	for seg: Dictionary in path:
		sum += seg.length
	return sum


## A split into two paths of the same length, one the mirror of the other.
static func split() -> Dictionary:
	# All level, as three paths still share their surface where the inner turns start.
	var paths := []
	for way: float in [-1.0, 1.0]:
		paths.append([
			{"type": "turn", "length": 180.0, "turn": 26.0 * way},
			{"type": "turn", "length": 180.0, "turn": -26.0 * way},
			{"type": "straight", "length": 160.0},
			{"type": "turn", "length": 180.0, "turn": -26.0 * way},
			{"type": "turn", "length": 180.0, "turn": 26.0 * way},
		])
	return {"type": "split", "length": length_of(paths[0]), "paths": paths}


## A split with a long way round on the left, and a way straight on that saves
## `saved` metres but has a jump and no walls.
static func shortcut(saved := 190.0) -> Dictionary:
	var jump := TrackLayout.jump("small")
	var least := 0.0
	var most := 800.0
	var paths := []
	# The longer the straights of the long way round, the more it loses.
	for i in 40:
		var side := (least + most) / 2.0
		paths = [[
			{"type": "turn", "length": 200.0, "turn": -50.0},
			{"type": "straight", "length": MIN_LENGTH + side},
			{"type": "turn", "length": 380.0, "turn": 100.0, "bank": 25.0},
			{"type": "straight", "length": MIN_LENGTH + side},
			{"type": "turn", "length": 200.0, "turn": -50.0},
		], [{"type": "straight", "length": 100.0, "open": true}, jump.merged({"open": true}), {"type": "straight", "length": 100.0, "open": true}]]
		var ahead := -walk(paths[0]).y - _span(jump, jump.length, 0.0).y
		for end: int in [0, 2]:
			paths[1][end].length = snappedf(ahead / 2.0, 0.001)
		if length_of(paths[0]) - length_of(paths[1]) < saved:
			least = side
		else:
			most = side
	for seg: Dictionary in paths[0]:
		seg.length = snappedf(seg.length, 0.001)
	return {"type": "split", "length": length_of(paths[0]), "paths": paths}


## A split with one of its paths changed by `change`, which gets a shaper for it.
## With `grow`, the whole split is made longer if that is what it takes. {} if it
## doesn't fit.
static func change_path(from: Dictionary, way: int, change: Callable, grow := true) -> Dictionary:
	var goal := walk(from.paths[way])
	var longer := [0.0, 120.0, 250.0, 450.0, 700.0, 1000.0, 1400.0] if grow else [0.0]
	for more: float in longer:
		var paths := []
		for i in from.paths.size():
			var shaper := TrackShaper.new(from.paths[i], goal - Vector3(0.0, more, 0.0))
			if change.call(shaper) if i == way else shaper.join():
				paths.append(shaper.segments)
		if paths.size() == from.paths.size():
			var made := from.merged({"paths": paths, "length": length_of(paths[0])}, true)
			if not is_blocked(made):
				return made
	return {}


## A split with one more path: straight through if that is free, or else the
## mirror of one that is there. {} if there is no room.
static func add_path(from: Dictionary) -> Dictionary:
	var half := -walk(from.paths[0]).y / 2.0
	var ideas := [[{"type": "straight", "length": half}, {"type": "straight", "length": half}]]
	for path: Array in from.paths:
		ideas.append(path.map(_mirrored))
	for path: Array in ideas:
		var made := from.duplicate(true)
		made.paths.append(path)
		if not is_blocked(made):
			return made
	return {}


## A piece turned left to right.
static func mirrored(seg: Dictionary) -> Dictionary:
	return _mirrored(seg.duplicate(true))


static func _mirrored(seg: Dictionary) -> Dictionary:
	seg = seg.duplicate()
	if seg.get("turn", 0.0) == 0.0 and seg.has("bank"):
		seg["bank"] = -seg.bank
	for key in ["turn", "drift", "rolls"]:
		if seg.has(key):
			seg[key] = -seg[key]
	if seg.has("recharge"):
		seg["recharge"] = "right" if seg.recharge == "left" else "left"
	for what: String in Venue.SETTINGS:
		if seg.get(what, "") in ["left", "right"]:
			seg[what] = "right" if seg[what] == "left" else "left"
	if seg.has("paths"):
		seg["paths"] = seg.paths.map(func(path: Array) -> Array: return path.map(_mirrored))
	return seg


static func is_blocked(made: Dictionary) -> bool:
	var alone := TrackLayout.new()
	alone.segments = [made, {"type": "straight", "length": 300.0}]
	alone.rebuild()
	return alone.is_blocked(0, Track.CLEARANCE)


## How far off the lap is: the gap at the end, the missing turn, and the gap
## between the pulled joints and where they should be.
func _misses(lengths: PackedFloat64Array, turns: PackedFloat64Array, joints: Array, to: Vector2) -> PackedFloat64Array:
	var at := Vector2.ZERO
	var yaw := 0.0
	var pulled := Vector2.ZERO
	for i in segments.size():
		if i in joints:
			pulled += at
		at += _spans[i].x * Vector2(cos(yaw), sin(yaw)) + _spans[i].y * Vector2(sin(yaw), -cos(yaw))
		yaw += turns[i]
	var miss := PackedFloat64Array([at.x - _goal.x, at.y - _goal.y, (yaw - _turn_goal) * TURN_WORTH])
	if not joints.is_empty():
		pulled = pulled / joints.size() - to
		miss.append(pulled.x)
		miss.append(pulled.y)
	if _long > 0.0:
		var sum := -_long
		for length in lengths:
			sum += length
		miss.append(sum)
	return miss


## The least road a piece needs, turns aside.
static func _shortest(seg: Dictionary) -> float:
	var least := maxf(MIN_LENGTH, maxf(absf(seg.get("hill", 0.0)) * 6.0 * TrackLayout.humps_of(seg), absf(seg.get("rise", 0.0) + seg.get("climb", 0.0)) * 4.0))
	# A jump over a crossing road, or a hollow under one, has to stay on the piece.
	if seg.get("hop", -1.0) >= 0.0:
		least = maxf(least, seg.hop + TrackLayout.hop_piece().length)
	if seg.has("dip"):
		least = maxf(least, seg.dip[0] + seg.dip[2] / 2.0)
	return least


## Newton's method, taking the smallest change that closes every gap. The piece
## Pieces that are `fixed` are left alone. Changes segments only if it works.
func _solve(fixed: Array, joints: Array, to: Vector2) -> bool:
	if _loose:
		return true
	if _level_ends:
		for i: int in [0, -1]:
			segments[i] = TrackLayout.level(segments[i])
	var n := segments.size()
	var lengths := PackedFloat64Array()
	var turns := PackedFloat64Array()
	var shortest := PackedFloat64Array()
	var tightest := PackedFloat64Array()
	_spans.clear()
	for seg: Dictionary in segments:
		lengths.append(seg.get("length", 100.0))
		turns.append(deg_to_rad(seg.get("turn", 0.0)))
		# A piece already past a limit may stay there, but gets no worse.
		shortest.append(minf(_shortest(seg), lengths[-1]))
		tightest.append(minf(TIGHTEST, lengths[-1] / absf(turns[-1])) if turns[-1] != 0.0 else TIGHTEST)
		_spans.append(_span(seg, lengths[-1], turns[-1]))
	# What may give: [piece, is it the turn, how easily].
	var parts := []
	var middle: int = fixed[0] if not fixed.is_empty() else (joints[0] if not joints.is_empty() else -1)
	for i in n:
		if i in fixed or TrackLayout.keeps_shape(segments[i]):
			continue
		var ease := 1.0
		if middle >= 0:
			var away := absi(i - middle)
			# A joint has a piece on both sides of it, equally close.
			if not joints.is_empty() and i < middle:
				away -= 1
			ease = maxf(pow(0.65, mini(away, n - away)), 0.08)
		parts.append([i, false, ease * LENGTH_GIVE])
		if turns[i] != 0.0 or _free:
			parts.append([i, true, ease * TURN_GIVE])

	for attempt in TRIES:
		var miss := _misses(lengths, turns, joints, to)
		var worst := 0.0
		for m in miss:
			worst = maxf(worst, absf(m))
		if worst < CLOSE_ENOUGH:
			_write(lengths, turns)
			return true
		# How each part moves each gap.
		var effect := []
		for part: Array in parts:
			var i: int = part[0]
			var kept := _spans[i]
			var nudge := 0.001 if part[1] else 0.5
			var old_turn := turns[i]
			var old_length := lengths[i]
			if part[1]:
				turns[i] += nudge
			else:
				lengths[i] += nudge
			_spans[i] = _span(segments[i], lengths[i], turns[i])
			var moved := _misses(lengths, turns, joints, to)
			for m in moved.size():
				moved[m] = (moved[m] - miss[m]) / nudge * part[2]
			effect.append(moved)
			_spans[i] = kept
			turns[i] = old_turn
			lengths[i] = old_length
		var change := _least_change(effect, miss)
		if change.is_empty():
			return false
		var biggest := 1.0
		for c in change:
			biggest = maxf(biggest, absf(c))
		var stuck := []
		for p in parts.size():
			var i: int = parts[p][0]
			var by: float = change[p] / biggest * parts[p][2]
			if parts[p][1] and _free:
				var wanted := turns[i] + by
				turns[i] = clampf(wanted, -MAX_TURN, MAX_TURN)
				if turns[i] != wanted:
					stuck.append(p)
			elif parts[p][1]:
				var way := signf(turns[i])
				var size := (turns[i] + by) * way
				turns[i] = clampf(size, minf(MIN_TURN, turns[i] * way), maxf(MAX_TURN, turns[i] * way)) * way
				if not is_equal_approx(turns[i] * way, size):
					stuck.append(p)
			else:
				var least := maxf(shortest[i], absf(turns[i]) * tightest[i])
				var wanted := lengths[i] + by
				lengths[i] = clampf(wanted, least, maxf(MAX_LENGTH, lengths[i]))
				if not is_equal_approx(lengths[i], wanted):
					stuck.append(p)
		for i in n:
			if i not in fixed and not TrackLayout.keeps_shape(segments[i]):
				lengths[i] = maxf(lengths[i], absf(turns[i]) * tightest[i])
				_spans[i] = _span(segments[i], lengths[i], turns[i])
		# Parts at their limit give no more, so the others have to.
		stuck.reverse()
		for p: int in stuck:
			parts.remove_at(p)
	return false


## The smallest set of changes that cancels every miss, or [] if there is none.
static func _least_change(effect: Array, miss: PackedFloat64Array) -> PackedFloat64Array:
	var n := miss.size()
	var rows := []
	for r in n:
		var row := PackedFloat64Array()
		for c in n:
			var sum := 0.0
			for e: PackedFloat64Array in effect:
				sum += e[r] * e[c]
			row.append(sum)
		row.append(-miss[r])
		rows.append(row)
	for r in n:
		var best := r
		for other in range(r + 1, n):
			if absf(rows[other][r]) > absf(rows[best][r]):
				best = other
		if absf(rows[best][r]) < 0.01:
			# Nothing can move this one, which is fine if it is in place already.
			if absf(miss[r]) > CLOSE_ENOUGH:
				return PackedFloat64Array()
			rows[r][n] = 0.0
			rows[r][r] = 1.0
			continue
		var swap = rows[r]
		rows[r] = rows[best]
		rows[best] = swap
		for other in n:
			if other != r:
				var share: float = rows[other][r] / rows[r][r]
				for c in range(r, n + 1):
					rows[other][c] -= rows[r][c] * share
	var change := PackedFloat64Array()
	for e: PackedFloat64Array in effect:
		var sum := 0.0
		for r in n:
			sum += e[r] * rows[r][n] / rows[r][r]
		change.append(sum)
	return change


func _write(lengths: PackedFloat64Array, turns: PackedFloat64Array) -> void:
	for i in segments.size():
		segments[i]["length"] = snappedf(lengths[i], 0.001)
		segments[i].erase("auto")
		if _free and not TrackLayout.keeps_shape(segments[i]):
			_bend_to(segments[i], turns[i])
		elif turns[i] != 0.0:
			segments[i]["turn"] = snappedf(rad_to_deg(turns[i]), 0.0001)


## Gives a piece that may have been straight a turn, or the other way round.
static func _bend_to(seg: Dictionary, turn: float) -> void:
	var was: float = seg.get("turn", 0.0)
	if absf(turn) < 0.0005:
		seg.erase("turn")
		if was != 0.0:
			seg.erase("bank")
			seg["type"] = "hill" if seg.has("hill") else "straight"
		return
	seg["turn"] = snappedf(rad_to_deg(turn), 0.0001)
	seg["type"] = "turn"
	if was == 0.0 and not seg.has("bank") and absf(turn) > 0.07:
		seg["bank"] = lean_for(turn, seg.length)
