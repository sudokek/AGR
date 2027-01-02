class_name RaceLine
extends RefCounted
## What every racer knows about a track: how much of the road there is to use, the
## racing line, how fast each spot can be taken on it and away from it, which side
## leads to which path, and what practice laps have taught them (see Practice). All of
## it is made from the track's pieces, so any track has it without any work. The game's
## own also have the paths that players took, where there are any.

const STEP := 8.0
## How fast a drifting ship can keep turning, in radians per second.
const TURNING := 1.28
## m/s². The pull to the side that it counts on where the ground holds a ship less.
const HOLD := 59.0
## m/s². What a racer counts on when it brakes for a corner.
const BRAKING := 70.0
## How far to the inside of a corner the best line goes, in metres.
const INSIDE := 16.0
## The line looks this many steps ahead and back, so it swings over in good time.
const SMOOTH := 9
## How far to the side a racer goes by itself: on a road with walls, on one without,
## and around a gap. The boldest go this much further out where there is no wall.
const ROOM := Track.ROAD_HALF_WIDTH - 5.0
const ROOM_OPEN := 17.0
const ROOM_GAP := 14.0
const BOLD := 5.0
## How quickly the road to use gets narrower towards such a place, in metres per metre.
const FUNNEL := 0.15
## The racing line stays this far inside of that.
const LINE_ROOM := 4.0
## Below this speed (m/s) on the racing line a bend is a corner to learn. Two bends
## with less than this many metres between them are one.
const CORNER_BELOW := 230.0
const CORNER_APART := 60.0
## A corner without a wall is taken at this share of what it allows: too fast there is a
## fall and not a scrape.
const OPEN_CARE := 0.82
## The line is worked out in steps this long, in metres, the longest first, and gone
## over this often each time.
const LINE_STEPS := [64.0, 32.0, 16.0]
const LINE_ROUNDS := 60
## How far to the side to be when a road splits, and for how long.
const FORK_X := 9.0
const FORK_BEFORE := 150.0
const FORK_AFTER := 60.0

## The paths that players took round a track, made from their ghosts by
## tools/learn_paths.gd. One file for each, named like the lessons.
const PATHS := "res://data/paths"

var _lap: TrackLayout
## Metres of road between two spots. All that is worked out goes by the road as ships read it,
## which is `big` times shorter.
var _step := STEP
var _big := 1.0
## By road: the lap itself, and each other path through a split.
var _fastest := {}
var _best := {}
## The same for the racing line: how fast it can be taken, and where it goes.
var _line_fastest := {}
var _line_x := {}
## For each path a player took, by road, the same two again: {fastest, x}.
var _paths: Array[Dictionary] = []
## By road: how far to the side there is road to use.
var _room := {}
## By road: which corner each spot is in or comes before, whether it is in it, and how
## much more or less speed than worked out it takes, from practice.
var _corner := {}
var _bends := {}
var _lesson := {}
var _care := {}
## The same lists for the lap itself, as nearly everything that is asked is about it. All are
## equally long, so a spot only has to be looked up once.
var _lap_fastest := PackedFloat32Array()
var _lap_best := PackedFloat32Array()
var _lap_line_fastest := PackedFloat32Array()
var _lap_line_x := PackedFloat32Array()
var _lap_corner := PackedInt32Array()
var _lap_care := PackedFloat32Array()
var _lap_lesson := PackedFloat32Array()
var _lap_paths_fastest: Array[PackedFloat32Array] = []
var _lap_paths_x: Array[PackedFloat32Array] = []
var _lap_last := 0
var _lap_length := 1.0
## By split: where across the road each of its paths starts and ends.
var _forks := {}


func is_on(lap: TrackLayout) -> bool:
	return _lap == lap


func _init(lap: TrackLayout) -> void:
	_lap = lap
	_big = lap.big
	_step = STEP * _big
	for road in lap.roads():
		_survey(road)
	learn(Practice.tallies_of(lap))
	_take_paths(lap)
	_keep_lap()
	for split: int in lap.splits:
		_forks[split] = _sort_paths(lap.splits[split])


func _keep_lap() -> void:
	_lap_fastest = _fastest[_lap]
	_lap_best = _best[_lap]
	_lap_line_fastest = _line_fastest[_lap]
	_lap_line_x = _line_x[_lap]
	_lap_corner = _corner[_lap]
	_lap_care = _care[_lap]
	_lap_lesson = _lesson[_lap]
	_lap_paths_fastest.clear()
	_lap_paths_x.clear()
	for path in _paths:
		_lap_paths_fastest.append(path.fastest[_lap])
		_lap_paths_x.append(path.x[_lap])
	_lap_last = _lap_fastest.size() - 1
	_lap_length = _lap.length


func _survey(road: TrackLayout) -> void:
	var n := maxi(ceili(road.length / _step), 2)
	var curve := PackedFloat32Array()
	for i in n:
		curve.append(road.turn_curve(i * _step) * _big)
	var best := PackedFloat32Array()
	var fastest := PackedFloat32Array()
	for i in n:
		var sum := 0.0
		for k in range(-SMOOTH, SMOOTH + 1):
			sum += curve[clampi(i + k, 0, n - 1) if road.parent else posmod(i + k, n)]
		best.append(clampf(sum / (SMOOTH * 2 + 1) * 3500.0, -1.0, 1.0) * INSIDE)
		# The inside is the tighter way round.
		var tight := absf(curve[i]) / maxf(1.0 - curve[i] * best[i], 0.3)
		fastest.append(minf(TURNING / maxf(tight, 0.0001), _held_at(road, i * _step, tight)))
	_leave_room_to_brake(road, fastest, _fastest)
	_fastest[road] = fastest
	_best[road] = best
	_room[road] = _measure_room(road, n)
	# What is left of the bend for a ship on the racing line.
	var line := _straightest(road, curve)
	var line_fastest := _speeds_on(road, curve, line)
	_number_corners(road, line_fastest)
	_leave_room_to_brake(road, line_fastest, _line_fastest)
	_line_fastest[road] = line_fastest
	_line_x[road] = line


## How fast each spot of a line allows, by how much of a bend is left on it.
func _speeds_on(road: TrackLayout, curve: PackedFloat32Array, line: PackedFloat32Array) -> PackedFloat32Array:
	var n := line.size()
	var fastest := PackedFloat32Array()
	for i in n:
		var before := line[maxi(i - 2, 0) if road.parent else posmod(i - 2, n)]
		var after := line[mini(i + 2, n - 1) if road.parent else (i + 2) % n]
		var bend := absf(curve[i] / maxf(1.0 - curve[i] * line[i], 0.3) + (before - 2.0 * line[i] + after) / pow(2.0 * STEP, 2.0))
		fastest.append(minf(TURNING / maxf(bend, 0.0001), _held_at(road, i * _step, bend)))
	return fastest


## Ground holds a ship less than road does, so a corner on it allows less speed.
func _held_at(road: TrackLayout, s: float, bend: float) -> float:
	var share := road.ground_at(s)
	if share <= 0.0:
		return 500.0
	var feel := Scenery.feel_of(Scenery.kind_on(road.lap(), s))
	var traction: float = lerpf(1.0, ShipTune.BASE.get(feel + "_traction"), share) if feel else 1.0
	if traction >= 1.0:
		return 500.0
	bend = maxf(bend, 0.0001)
	return minf(maxf(TURNING * traction / bend, sqrt(HOLD * traction / bend)), 500.0)


## Reads how far to the side players went, every STEP metres and in tenths of a metre.
## Where nobody did, such as on the other path of a split, the racing line stays.
func _take_paths(lap: TrackLayout) -> void:
	var path := PATHS.path_join(Practice.file_of(lap))
	var known: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not known is Dictionary or known.get("step") != STEP:
		return
	var roads := lap.roads()
	for taken: Dictionary in known.paths:
		var ways := {"fastest": {}, "x": {}}
		for r in range(roads.size() - 1, -1, -1):
			var road := roads[r]
			var x: PackedFloat32Array = _line_x[road].duplicate()
			var there: Array = taken.roads[r] if r < taken.roads.size() and taken.roads[r] else []
			for i in mini(x.size(), there.size()):
				if there[i] != null:
					x[i] = clampf(there[i] / 10.0, -_room[road][i], _room[road][i])
			ways.x[road] = x
		for road in roads:
			var curve := PackedFloat32Array()
			for i in ways.x[road].size():
				curve.append(road.turn_curve(i * _step) * _big)
			var fastest := _speeds_on(road, curve, ways.x[road])
			_leave_room_to_brake(road, fastest, ways.fastest)
			ways.fastest[road] = fastest
		_paths.append(ways)


## How many paths by players there are.
func paths() -> int:
	return _paths.size()


## Goes from the far end back, so that there is always time to brake. The lap needs
## a second round, as its end leads into its start.
func _leave_room_to_brake(road: TrackLayout, fastest: PackedFloat32Array, known: Dictionary) -> void:
	var n := fastest.size()
	if road.parent:
		fastest[-1] = minf(fastest[-1], _value(known, _lap, road.to_s))
	for i in range(n - 2 if road.parent else n * 2 - 1, -1, -1):
		var next := fastest[(i + 1) % n]
		fastest[i % n] = minf(fastest[i % n], sqrt(next * next + 2.0 * BRAKING * STEP))


## How far to the side there is road to use all along it, narrowing in good time.
func _measure_room(road: TrackLayout, n: int) -> PackedFloat32Array:
	var room := PackedFloat32Array()
	for i in n:
		var s := i * _step
		room.append(ROOM_GAP if road.gap_at(s) != Vector2.ZERO else ROOM_OPEN if road.open_at(s) else ROOM)
	for way: int in [1, -1]:
		for k in n * (1 if road.parent else 2):
			var i := k % n if way > 0 else n - 1 - k % n
			if road.parent and (i - way < 0 or i - way >= n):
				continue
			room[i] = minf(room[i], room[posmod(i - way, n)] + STEP * FUNNEL)
	return room


func _number_corners(road: TrackLayout, fastest: PackedFloat32Array) -> void:
	var n := fastest.size()
	var bends := PackedByteArray()
	var last := -INF
	for i in n:
		bends.append(int(fastest[i] < CORNER_BELOW))
		if bends[i]:
			if (i - last) * STEP < CORNER_APART:
				for k in range(int(last), i):
					bends[k] = 1
			last = i
	var corner := PackedInt32Array()
	corner.resize(n)
	var count := 0
	for i in n:
		if bends[i] and (i == 0 or not bends[i - 1]):
			count += 1
		corner[i] = count - 1 if bends[i] else count
	for i in n:
		# After the last corner comes the first one again.
		corner[i] = corner[i] % maxi(count, 1)
	_corner[road] = corner
	_bends[road] = bends
	var care := PackedFloat32Array()
	care.resize(count)
	care.fill(1.0)
	for i in n:
		if bends[i] and road.open_at(i * _step):
			care[corner[i]] = OPEN_CARE
	_care[road] = care
	_lesson[road] = care.duplicate()


## Takes in what practice says about each corner.
func learn(tallies: Array) -> void:
	var roads := _lap.roads()
	for r in mini(roads.size(), tallies.size()):
		var lesson: PackedFloat32Array = _lesson[roads[r]]
		for corner in mini(lesson.size(), tallies[r].size()):
			lesson[corner] = Practice.lesson_from(tallies[r][corner]) * _care[roads[r]][corner]
		_lesson[roads[r]] = lesson
	_lap_lesson = _lesson[_lap]


func corners(road: TrackLayout) -> int:
	return _lesson[road].size()


## The corner a spot is in, or else the next one.
func corner_at(road: TrackLayout, s: float) -> int:
	return int(_value(_corner, road, s))


func in_corner(road: TrackLayout, s: float) -> bool:
	return _value(_bends, road, s) > 0.0


## Whether there is any corner at all. On a fast and wide lap there may be none.
func has_corners(road: TrackLayout) -> bool:
	return 1 in (_bends[road] as PackedByteArray)


## Whether the corner a spot is in, or the next one, has no wall somewhere.
func open_corner(road: TrackLayout, s: float) -> bool:
	if road.parent and s >= road.length:
		s = road.to_s + s - road.length
		road = road.parent
	var care: PackedFloat32Array = _care[road]
	return care.size() > 0 and care[corner_at(road, s)] < 1.0


## How much of the speed worked out for a corner it can really be taken at.
func lesson_at(road: TrackLayout, s: float) -> float:
	if road.parent and s >= road.length:
		s = road.to_s + s - road.length
		road = road.parent
	var lesson: PackedFloat32Array = _lesson[road]
	return lesson[corner_at(road, s)] if lesson else 1.0


## How far to the side there is road to use for somebody this bold, 0 to 1.
func room_at(road: TrackLayout, s: float, nerve: float) -> float:
	return minf(_value(_room, road, s) + BOLD * nerve, ROOM)


## The way along a road that bends the least: wide into a corner, over to the inside
## and wide again. Every point is moved to where the line round it is smoothest,
## first in long steps for the whole of it, then in shorter ones.
func _straightest(road: TrackLayout, curve: PackedFloat32Array) -> PackedFloat32Array:
	var around := road.parent == null
	var line := PackedFloat32Array([0.0, 0.0])
	for step: float in LINE_STEPS:
		var n := maxi(roundi(road.length / _big / step), 8)
		var long := road.length / _big / n
		var bend := PackedFloat32Array()
		var most := PackedFloat32Array()
		var next := PackedFloat32Array()
		for i in n:
			var sum := 0.0
			var share := maxi(roundi(long / STEP), 1)
			for k in share:
				sum += curve[mini(int((i + (k + 0.5) / share - 0.5) * long / STEP) if i > 0 else 0, curve.size() - 1)]
			bend.append(sum / share * long * long)
			most.append(_value(_room, road, i * long * _big) - LINE_ROOM)
			next.append(_between(line, float(i) / n, around))
		line = next
		for round in LINE_ROUNDS:
			for i in n:
				if not around and (i < 2 or i > n - 3):
					continue
				var a := line[(i - 2 + n) % n]
				var b := line[(i - 1 + n) % n]
				var c := line[i]
				var d := line[(i + 1) % n]
				var e := line[(i + 2) % n]
				var off := (bend[(i - 1 + n) % n] + a - 2.0 * b + c) - 2.0 * (bend[i] + b - 2.0 * c + d) + (bend[(i + 1) % n] + c - 2.0 * d + e)
				line[i] = clampf(c - off / 6.0 * 1.5, -most[i], most[i])
	var fine := PackedFloat32Array()
	for i in curve.size():
		fine.append(_between(line, float(i) / curve.size(), around))
	return fine


## A value from a list, by how far along it is, 0 to 1.
static func _between(values: PackedFloat32Array, share: float, around: bool) -> float:
	var n := values.size()
	var at := share * n
	var i := int(at)
	return lerpf(values[mini(i, n - 1)], values[(i + 1) % n if around else mini(i + 1, n - 1)], at - i)


func _sort_paths(paths: Array) -> Array[float]:
	var frame := _lap.frame_at(paths[0].from_s)
	var sides := []
	for path: TrackLayout in paths:
		sides.append((path.point(minf(90.0 * _big, path.length * 0.5), 0.0, 0.0) - frame.origin).dot(frame.basis.x))
	var places: Array[float] = []
	for side: float in sides:
		var left_of := sides.filter(func(other: float) -> bool: return other < side).size()
		places.append(lerpf(-FORK_X, FORK_X, float(left_of) / maxi(paths.size() - 1, 1)))
	return places


## The most speed a spot can be taken at, with the corners after it in mind: for a
## ship that stays where it is on the road, up to one right on the racing line (1).
## That line can be drawn towards a player's path: which one, and by how much, 0 to 1.
func fastest_at(road: TrackLayout, s: float, on_line := 0.0, path := -1, drawn := 0.0) -> float:
	if not road.parent:
		# The same as below, with the spot looked up once.
		var i := mini(int(fposmod(s, _lap_length) / _step), _lap_last)
		var quickest := _lap_line_fastest[i]
		if path >= 0:
			quickest = 1.0 / lerpf(1.0 / maxf(quickest, 1.0), 1.0 / maxf(_lap_paths_fastest[path][i], 1.0), drawn)
		return lerpf(_lap_fastest[i], quickest, on_line)
	var fastest := _value(_line_fastest, road, s)
	if path >= 0:
		# Between two lines the bend is in between as well.
		fastest = 1.0 / lerpf(1.0 / maxf(fastest, 1.0), 1.0 / maxf(_value(_paths[path].fastest, road, s), 1.0), drawn)
	return lerpf(_value(_fastest, road, s), fastest, on_line)


## Where across the road to go: just to the inside of the corners, up to the racing
## line (1).
func best_x(road: TrackLayout, s: float, on_line := 0.0, path := -1, drawn := 0.0) -> float:
	if not road.parent:
		var i := mini(int(fposmod(s, _lap_length) / _step), _lap_last)
		var to := _lap_line_x[i]
		if path >= 0:
			to = lerpf(to, _lap_paths_x[path][i], drawn)
		return lerpf(_lap_best[i] * 0.5, to, on_line)
	var x := _value(_line_x, road, s)
	if path >= 0:
		x = lerpf(x, _value(_paths[path].x, road, s), drawn)
	return lerpf(_value(_best, road, s) * 0.5, x, on_line)


## What a racer makes of fastest_at(), open_corner() and lesson_at() at one spot of the lap, looked
## up once: `turns` and `than` are how quickly it turns next to a plain ship, and the rest is as
## in Pilot._most().
func most_on_lap(s: float, on_line: float, path: int, drawn: float, turns: float, than: float, judged: float, crowded: float, margin: float) -> float:
	var i := mini(int(fposmod(s, _lap_length) / _step), _lap_last)
	var quickest := _lap_line_fastest[i]
	if path >= 0:
		quickest = 1.0 / lerpf(1.0 / maxf(quickest, 1.0), 1.0 / maxf(_lap_paths_fastest[path][i], 1.0), drawn)
	var most := lerpf(_lap_fastest[i], quickest, on_line) * turns / than
	most *= judged
	if _lap_lesson.is_empty():
		return most * lerpf(1.0, 1.0, on_line) * margin
	var corner := _lap_corner[i]
	if crowded != 1.0 and _lap_care[corner] < 1.0:
		most *= crowded
	return most * lerpf(1.0, _lap_lesson[corner], on_line) * margin


func _value(of: Dictionary, road: TrackLayout, s: float) -> float:
	if road.parent and (s < 0.0 or s >= road.length):
		s = road.from_s + s if s < 0.0 else road.to_s + s - road.length
		road = road.parent
	var values: Variant = of[road]
	return values[mini(int((s if road.parent else fposmod(s, road.length)) / _step), values.size() - 1)]


## The split that is just ahead or being left, or -1.
func fork_at(road: TrackLayout, s: float) -> int:
	if road.parent:
		return road.split if s < FORK_AFTER * _big or s > road.length - FORK_AFTER * _big else -1
	for split: int in _lap.splits:
		var from: float = _lap.seg_start[split]
		var to: float = from + _lap.seg_length[split]
		if s > from - FORK_BEFORE * _big and s < from + FORK_AFTER * _big or s > to - FORK_AFTER * _big and s < to:
			return split
	return -1


func fork_x(split: int, way: int) -> float:
	return _forks[split][way]


## Any path of a split that can be driven.
func pick_way(split: int) -> int:
	var open := range(_forks[split].size()).filter(func(way: int) -> bool: return not _lap.splits[split][way].blocked)
	return open.pick_random() if open else 0
