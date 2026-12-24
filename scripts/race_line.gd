class_name RaceLine
extends RefCounted
## What every racer knows about a track: how fast each spot can be taken, which
## side of the road is the short way round, and which side leads to which path.

const STEP := 8.0
## How fast a drifting ship can keep turning, in radians per second.
const TURNING := 1.55
## m/s². What a racer counts on when it brakes for a corner.
const BRAKING := 70.0
## How far to the inside of a corner the best line goes, in metres.
const INSIDE := 16.0
## The line looks this many steps ahead and back, so it swings over in good time.
const SMOOTH := 9
## How far to the side to be when a road splits, and for how long.
const FORK_X := 9.0
const FORK_BEFORE := 150.0
const FORK_AFTER := 60.0

var _lap: TrackLayout
## By road: the lap itself, and each other path through a split.
var _fastest := {}
var _best := {}
## By split: where across the road each of its paths starts and ends.
var _forks := {}


func _init(lap: TrackLayout) -> void:
	_lap = lap
	for road in lap.roads():
		_survey(road)
	for split: int in lap.splits:
		_forks[split] = _sort_paths(lap.splits[split])


func _survey(road: TrackLayout) -> void:
	var n := maxi(ceili(road.length / STEP), 2)
	var curve := PackedFloat32Array()
	for i in n:
		curve.append(road.turn_curve(i * STEP))
	var best := PackedFloat32Array()
	var fastest := PackedFloat32Array()
	for i in n:
		var sum := 0.0
		for k in range(-SMOOTH, SMOOTH + 1):
			sum += curve[clampi(i + k, 0, n - 1) if road.parent else posmod(i + k, n)]
		best.append(clampf(sum / (SMOOTH * 2 + 1) * 3500.0, -1.0, 1.0) * INSIDE)
		# The inside is the tighter way round.
		var tight := absf(curve[i]) / maxf(1.0 - curve[i] * best[i], 0.3)
		fastest.append(minf(TURNING / maxf(tight, 0.0001), 500.0))
	# From the far end back, so that there is always time to brake. The lap needs a
	# second round, as its end leads into its start.
	if road.parent:
		fastest[-1] = minf(fastest[-1], fastest_at(_lap, road.to_s))
	for i in range(n - 2 if road.parent else n * 2 - 1, -1, -1):
		var next := fastest[(i + 1) % n]
		fastest[i % n] = minf(fastest[i % n], sqrt(next * next + 2.0 * BRAKING * STEP))
	_fastest[road] = fastest
	_best[road] = best


func _sort_paths(paths: Array) -> Array[float]:
	var frame := _lap.frame_at(paths[0].from_s)
	var sides := []
	for path: TrackLayout in paths:
		sides.append((path.point(minf(90.0, path.length * 0.5), 0.0, 0.0) - frame.origin).dot(frame.basis.x))
	var places: Array[float] = []
	for side: float in sides:
		var left_of := sides.filter(func(other: float) -> bool: return other < side).size()
		places.append(lerpf(-FORK_X, FORK_X, float(left_of) / maxi(paths.size() - 1, 1)))
	return places


## The most speed a spot can be taken at, with the corners after it in mind.
func fastest_at(road: TrackLayout, s: float) -> float:
	return _value(_fastest, road, s)


## Where across the road the quickest way round goes.
func best_x(road: TrackLayout, s: float) -> float:
	return _value(_best, road, s)


func _value(of: Dictionary, road: TrackLayout, s: float) -> float:
	if road.parent and (s < 0.0 or s >= road.length):
		s = road.from_s + s if s < 0.0 else road.to_s + s - road.length
		road = road.parent
	var values: PackedFloat32Array = of[road]
	return values[mini(int((s if road.parent else fposmod(s, road.length)) / STEP), values.size() - 1)]


## The split that is just ahead or being left, or -1.
func fork_at(road: TrackLayout, s: float) -> int:
	if road.parent:
		return road.split if s < FORK_AFTER or s > road.length - FORK_AFTER else -1
	for split: int in _lap.splits:
		var from: float = _lap.seg_start[split]
		var to: float = from + _lap.seg_length[split]
		if s > from - FORK_BEFORE and s < from + FORK_AFTER or s > to - FORK_AFTER and s < to:
			return split
	return -1


func fork_x(split: int, way: int) -> float:
	return _forks[split][way]


## Any path of a split that can be driven.
func pick_way(split: int) -> int:
	var open := range(_forks[split].size()).filter(func(way: int) -> bool: return not _lap.splits[split][way].blocked)
	return open.pick_random() if open else 0
