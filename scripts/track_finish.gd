class_name TrackFinish
extends RefCounted
## Auto-complete for the track editor. Finds roads that lead from the loose end of
## a half-built lap back to its start, best one first. What was built already
## stays as it is, apart from what keeps crossing roads apart, and a road that is tilted
## rolls back upright first, see TrackUpright. Editor only.
##
## Each way back is a straight, a turn, a straight or another turn, one more turn
## and a straight up to the start line. They are drawn with plain circles first,
## which is quick, and TrackShaper then fits the real pieces.

## Metres of road per radian of turn. The first is preferred.
const TURNS := [260.0, 190.0, 380.0]
## Straight road right after the loose end, and before the start line.
const LEADS := [60.0, 350.0, 800.0]
const TAILS := [160.0, 500.0, 1000.0]
## What crossing a road counts for, in metres of detour.
const CROSSING := 700.0
## Ways that are this close to each other halfway count as the same.
const SAME := 150.0
const SAMPLE := 20.0
## The size of the squares that are marked as built on.
const SQUARE := 50.0
## Climbs are at least this many times as long as they are high.
const GENTLE := 6.0
## The end is close enough to the start to just pull them together.
const NEARLY := 250.0
## Longer straights come in several pieces, so there is something to grab.
const LONGEST := 900.0
## One look for a way back stops after the idea that takes it past this many
## milliseconds. The next look carries on from there.
const PATIENCE := 500

var _built: Array
## Where a roll was put into what was built, and the one that the way back begins with, or {}.
var _added: Array
var _roll := {}
## What the track does where roads cross: one of TrackLayout.CROSSINGS.
var _how: String
var _end: Vector3
var _height := 0.0
var _taken := {}
## Ways still to be tried: {cost, turns, straights, middle}, best first.
var _ideas := []
var _shown := PackedVector2Array()
## The two built pieces that ran into each other when a way back last came to
## nothing because of them, each as (split, path, place in that row), or [].
var blocked := []


func _init(pieces: Array, how := "stack") -> void:
	var upright := TrackUpright.mended(pieces, false)
	_built = upright.pieces
	_added = upright.added
	var over := TrackUpright.tilt(TrackUpright.rolls_in(_built))
	if over:
		_roll = TrackUpright.roll_back(over)
	_how = how
	_end = TrackShaper.walk(_built, false)
	for seg: Dictionary in _built:
		for piece: Dictionary in seg.paths[0] if seg.has("paths") else [seg]:
			_height += piece.get("rise", 0.0)
	_mark_built()
	for lead: float in LEADS:
		for tail: float in TAILS:
			for size: float in TURNS:
				_think(maxf(lead, _roll.length + TrackShaper.MIN_LENGTH) if _roll else lead, tail, size)
	_ideas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	var off := absf(angle_difference(_end.z, 0.0))
	if Vector2(_end.x, _end.y).length() < NEARLY and off < 0.6 and TrackShaper.length_of(_built) > 1000.0:
		_ideas.push_front({"middle": Vector2.INF})


## Where the way back starts, in metres along the lap.
func begins() -> float:
	return TrackShaper.length_of(_built)


## Whether the road is tilted somewhere that it mustn't be, so that the lap gets a roll for it.
func rolls_back() -> bool:
	return not _roll.is_empty() or not _added.is_empty()


## The next best whole lap, or [] when there are no more or none came up in
## time: `more` says which.
func next() -> Array:
	var began := Time.get_ticks_msec()
	blocked = []
	while not _ideas.is_empty():
		var idea: Dictionary = _ideas.pop_front()
		if Array(_shown).any(func(spot: Vector2) -> bool: return spot.distance_to(idea.middle) < SAME):
			continue
		var lap := _fit(idea)
		if not lap.is_empty():
			var made := TrackLayers.tried(lap, _how)
			lap = made.pieces if made.solved else []
			# The way back comes after what was built, in the lap's own row.
			if not made.stuck.is_empty() and made.stuck.all(func(at: Vector3i) -> bool: return (at.x if at.x >= 0 else at.z) < _built.size()):
				blocked = made.stuck.map(_as_built)
		if not lap.is_empty():
			_shown.append(idea.middle)
			return lap
		if Time.get_ticks_msec() - began > PATIENCE:
			break
	return []


## A piece's place before any roll was put in.
func _as_built(at: Vector3i) -> Vector3i:
	var place := at.x if at.x >= 0 else at.z
	place -= _added.filter(func(i: int) -> bool: return i <= place).size()
	return Vector3i(place, at.y, at.z) if at.x >= 0 else Vector3i(at.x, at.y, place)


## Whether there are ways back that haven't been tried yet.
func more() -> bool:
	return not _ideas.is_empty()


## Marks the squares of the map that have road on or next to them.
func _mark_built() -> void:
	var layout := TrackLayout.new()
	layout.segments = _built
	layout.rebuild()
	for road in layout.roads():
		for i in int(road.length / SAMPLE):
			var at := road.point(i * SAMPLE, 0.0, 0.0)
			var square := Vector2i((Vector2(at.x, at.z) / SQUARE).round())
			for x in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					_taken[square + Vector2i(x, z)] = true


static func _ahead(yaw: float) -> Vector2:
	return Vector2(sin(yaw), -cos(yaw))


static func _heading(way: Vector2) -> float:
	return atan2(way.x, -way.y)


## The turn from one heading to another, going round one way (1 is right).
static func _swing(from: float, to: float, way: float) -> float:
	var turn := fposmod((to - from) * way, TAU)
	return 0.0 if turn > TAU - 0.02 else turn * way


## Every way round with circles of one size, by which way each turn goes.
func _think(lead: float, tail: float, size: float) -> void:
	var from := Vector2(_end.x, _end.y) + _ahead(_end.z) * lead
	var to := -_ahead(0.0) * tail
	for first: float in [1.0, -1.0]:
		for last: float in [1.0, -1.0]:
			# A turn, a straight and a turn.
			var gap := to + _ahead(PI / 2.0) * last * size - from - _ahead(_end.z + PI / 2.0) * first * size
			var side := (last - first) * size
			if gap.length() <= absf(side):
				continue
			var straight := sqrt(gap.length_squared() - side * side)
			var yaw := _heading(gap) - atan2(side, straight)
			_note([_swing(_end.z, yaw, first), 0.0, _swing(yaw, 0.0, last)], [lead, straight, tail], size)
		# Three turns, the middle one the other way.
		var span := to + _ahead(PI / 2.0) * first * size - from - _ahead(_end.z + PI / 2.0) * first * size
		if span.length() >= 4.0 * size or span.length() < 1.0:
			continue
		for bend: float in [1.0, -1.0]:
			var out := _heading(span) + bend * acos(span.length() / (4.0 * size))
			var back := _heading(_ahead(out) * 2.0 * size - span)
			var one := out + first * PI / 2.0
			var two := back + first * PI / 2.0
			_note([_swing(_end.z, one, first), _swing(one, two, -first), _swing(two, 0.0, first)], [lead, 0.0, tail], size)


func _note(turns: Array, straights: Array, size: float) -> void:
	var length: float = straights[0] + straights[1] + straights[2]
	for turn: float in turns:
		length += absf(turn) * size
	if length - straights[0] - straights[2] < absf(_height) * GENTLE:
		return
	# Follows the way, to count the roads it crosses and to see where it goes.
	var at := Vector2(_end.x, _end.y)
	var yaw := _end.z
	var gone := 0.0
	var middle := Vector2.INF
	var crossed := 0
	var was_on := true
	for part: Array in [[straights[0], 0.0], [absf(turns[0]) * size, turns[0]], [straights[1], 0.0], [absf(turns[1]) * size, turns[1]], [absf(turns[2]) * size, turns[2]], [straights[2], 0.0]]:
		var steps := ceili(part[0] / SAMPLE)
		for i in steps:
			yaw += part[1] / steps / 2.0
			at += _ahead(yaw) * part[0] / steps
			yaw += part[1] / steps / 2.0
			gone += part[0] / steps
			if middle == Vector2.INF and gone >= length / 2.0:
				middle = at
			var on: bool = _taken.has(Vector2i((at / SQUARE).round())) and gone > 130.0 and length - gone > 130.0
			crossed += int(on and not was_on)
			was_on = on
	var bends := absf(turns[0]) + absf(turns[1]) + absf(turns[2])
	var cost := length + crossed * CROSSING + bends * 60.0 + TURNS.find(size) * 80.0
	_ideas.append({"cost": cost, "turns": turns, "straights": straights, "size": size, "middle": middle})


## The whole lap, with real pieces for a way back, or [] if they won't go.
func _fit(idea: Dictionary) -> Array:
	if not idea.has("turns"):
		var closer := TrackShaper.new(TrackUpright.mended(_built, true).pieces)
		return closer.segments if closer.join() else []
	var pieces := [_roll.duplicate(), _straight(idea.straights[0] - _roll.length)] if _roll else [_straight(idea.straights[0])]
	var ahead := pieces.size()
	var total := 0.0
	for i in 3:
		var turn: float = idea.turns[i]
		total += turn
		if absf(turn) > 0.06:
			var parts := ceili(absf(turn) / 3.3)
			for k in parts:
				var length: float = absf(turn) / parts * idea.size
				pieces.append({"type": "turn", "length": length, "turn": rad_to_deg(turn / parts), "bank": TrackShaper.lean_for(turn / parts, length)})
		if i == 0 and idea.straights[1] > TrackShaper.MIN_LENGTH:
			var count := ceili(idea.straights[1] / LONGEST)
			for k in count:
				pieces.append(_straight(idea.straights[1] / count))
	pieces.append(_straight(idea.straights[2]))
	# Back down, or up, to the height of the start.
	var room: float = TrackShaper.length_of(pieces.slice(ahead, -1))
	for i in range(ahead, pieces.size() - 1):
		if _height != 0.0:
			pieces[i]["rise"] = snappedf(-_height * pieces[i].length / room, 0.01)
	var goal := (-Vector2(_end.x, _end.y)).rotated(-_end.z)
	var shaper := TrackShaper.new(pieces, Vector3(goal.x, goal.y, total))
	if not shaper.join():
		return []
	return _built.duplicate(true) + shaper.segments


static func _straight(length: float) -> Dictionary:
	return {"type": "straight", "length": length}
