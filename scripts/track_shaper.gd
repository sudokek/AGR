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

var segments: Array
var _turn_goal := 0.0
## Where the end has to be on the map: back at the start for a lap.
var _goal := Vector2.ZERO
var _is_path := false
var _loose := false
var _spans: Array[Vector2] = []


## For a path of a split, `goal` is where it has to end, as (x, z, turn in radians).
func _init(from: Array, goal := Vector3.INF, loose := false) -> void:
	segments = from.duplicate(true)
	_loose = loose
	if goal != Vector3.INF:
		_goal = Vector2(goal.x, goal.y)
		_turn_goal = goal.z
		_is_path = true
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
	return _solve(-1, [], Vector2.ZERO)


## Moves the joint at the start of a piece (the middle of two, if given) to a
## place on the map, given as (x, z).
func pull(joints: Array, to: Vector2) -> bool:
	if _loose:
		return _bend(joints[-1] - 1, to)
	# Joints on the start straight can only slide along it.
	var before := range(0, joints[0])
	var after := range(joints[-1], segments.size())
	for side: Array in [before, after]:
		if side.all(func(i: int) -> bool: return segments[i].get("turn", 0.0) == 0.0 and segments[i].get("type", "") != "loop"):
			to.x = 0.0 if side == before else _goal.x
	return _solve(-1, joints, to)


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
		if not _solve(index, [], Vector2.ZERO):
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
	for key in ["hill", "rise", "bank", "drift", "rolls", "size", "launch", "land", "paths"]:
		seg.erase(key)
	seg["type"] = "straight"
	if not reshape(index, 1.0, 0.0):
		return false
	segments.remove_at(index)
	return _solve(-1, [], Vector2.ZERO)


# --- The sums ---

## Where a piece ends, seen from its start: (metres right, metres forward).
## Follows TrackLayout._integrate.
static func _span(seg: Dictionary, length: float, turn: float) -> Vector2:
	if seg.has("paths"):
		var end := walk(seg.paths[0])
		return Vector2(end.x, -end.y)
	var loop: bool = seg.get("type", "") == "loop"
	if turn == 0.0 and not TrackLayout.keeps_shape(seg) and seg.get("hill", 0.0) == 0.0 and seg.get("rise", 0.0) == 0.0:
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


static func _mirrored(seg: Dictionary) -> Dictionary:
	seg = seg.duplicate()
	if seg.get("turn", 0.0) == 0.0 and seg.has("bank"):
		seg["bank"] = -seg.bank
	for key in ["turn", "drift", "rolls"]:
		if seg.has(key):
			seg[key] = -seg[key]
	if seg.has("recharge"):
		seg["recharge"] = "right" if seg.recharge == "left" else "left"
	return seg


static func is_blocked(made: Dictionary) -> bool:
	var alone := TrackLayout.new()
	alone.segments = [made, {"type": "straight", "length": 300.0}]
	alone.rebuild()
	return alone.is_blocked(0, Track.CLEARANCE)


## How far off the lap is: the gap at the end, the missing turn, and the gap
## between the pulled joints and where they should be.
func _misses(turns: PackedFloat64Array, joints: Array, to: Vector2) -> PackedFloat64Array:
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
	return miss


## The least road a piece needs, turns aside.
static func _shortest(seg: Dictionary) -> float:
	return maxf(MIN_LENGTH, maxf(absf(seg.get("hill", 0.0)) * 6.0, absf(seg.get("rise", 0.0)) * 4.0))


## Newton's method, taking the smallest change that closes every gap. The piece
## at `fixed` is left alone. Changes segments only if it works.
func _solve(fixed: int, joints: Array, to: Vector2) -> bool:
	if _loose:
		return true
	if _is_path:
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
		tightest.append(minf(TIGHTEST, lengths[-1] / absf(turns[-1])) if turns[-1] != 0.0 else 0.0)
		_spans.append(_span(seg, lengths[-1], turns[-1]))
	# What may give: [piece, is it the turn, how easily].
	var parts := []
	var middle: int = fixed if fixed >= 0 else (joints[0] if not joints.is_empty() else -1)
	for i in n:
		if i == fixed or TrackLayout.keeps_shape(segments[i]):
			continue
		var ease := 1.0
		if middle >= 0:
			var away := absi(i - middle)
			# A joint has a piece on both sides of it, equally close.
			if not joints.is_empty() and i < middle:
				away -= 1
			ease = maxf(pow(0.65, mini(away, n - away)), 0.08)
		parts.append([i, false, ease * LENGTH_GIVE])
		if turns[i] != 0.0:
			parts.append([i, true, ease * TURN_GIVE])

	for attempt in TRIES:
		var miss := _misses(turns, joints, to)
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
			if part[1]:
				turns[i] += nudge
			_spans[i] = _span(segments[i], lengths[i] + (0.0 if part[1] else nudge), turns[i])
			var moved := _misses(turns, joints, to)
			for m in moved.size():
				moved[m] = (moved[m] - miss[m]) / nudge * part[2]
			effect.append(moved)
			_spans[i] = kept
			turns[i] = old_turn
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
			if parts[p][1]:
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
			if i != fixed and not TrackLayout.keeps_shape(segments[i]):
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
		if turns[i] != 0.0:
			segments[i]["turn"] = snappedf(rad_to_deg(turns[i]), 0.0001)
