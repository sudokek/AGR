class_name TurnSign
extends Control
## One arrow on the screen just before a super tight turn (see TrackLayout.tight_turns), on the
## side it goes to. It comes a set time ahead, at the speed the ship really has, but never while
## the ship still has another bend before it, and is gone again once the ship is in the turn.

## Seconds before the turn that it comes.
const AHEAD := 2.0
## Below this speed (m/s) there is time enough to see the turn itself.
const SLOWEST := 45.0
## Seconds it takes to come and to go.
const COMES := 0.1
const GOES := 0.15
## Right behind another bend it comes late, and then stays at least this long (s).
const STAYS := 0.5
## Where it is from the middle of the screen, and how large.
const PLACE := Vector2(250.0, -128.0)
const SIZE := 88.0
const COLOR := Color(1.0, 0.62, 0.12)
## Half of the arrow that points right, from its tip over the top, for a size of 1.
const SHAPE: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.02, -0.46), Vector2(0.02, -0.19), Vector2(-0.5, -0.19)]

var _way := 0
var _shown := 0.0
var _since := 0.0


func show_for(ship: Ship, from_crowd: bool) -> void:
	var way := 0 if from_crowd or not Settings.of("turn_sign") else coming(ship)
	var delta := get_process_delta_time()
	_since += delta
	if way != 0:
		if _shown == 0.0 or way != _way:
			_since = 0.0
		_way = way
	elif _shown > 0.0 and _since < STAYS and ship.alive and not from_crowd:
		way = _way
	var was := _shown
	_shown = move_toward(_shown, float(way != 0), delta / (COMES if way else GOES))
	visible = _shown > 0.0
	if _shown != was or way:
		queue_redraw()


## Which way the super tight turn goes that the ship is about to come to: 1 right, -1 left, or
## 0 if there is none.
static func coming(ship: Ship) -> int:
	if ship.layout == null or not ship.alive or ship.fell or ship.finished and not ship.remote or ship.velocity.x < SLOWEST:
		return 0
	var road := ship.layout
	var far := ship.velocity.x * Ship.RUSH * road.big * AHEAD
	var way := _next(road, ship.s, far)
	if way == 0 and road.parent and ship.s + far > road.length and not _bend_within(road, ship.s, road.length - ship.s):
		# The path runs back into the lap before then.
		way = _next(road.parent, road.to_s + ship.s - road.length, far, road.to_s)
	return way


## `from` is where the ship's own way begins on this road, if it isn't there yet.
static func _next(road: TrackLayout, s: float, far: float, from := -INF) -> int:
	var nearest := far
	var way := 0
	for turn in road.tight_turns():
		var left: float = turn.from - s
		if not road.parent:
			left = fposmod(left, road.length)
		if left <= 0.0 or left >= nearest:
			continue
		# The lap goes by the first path of a split, which the ship may not take.
		var path: TrackLayout = null if road.parent else road.own_way(turn.from)
		if path and road.own_way(s) != path:
			continue
		nearest = left
		way = turn.way
	return 0 if way and _bend_within(road, s, nearest, from) else way


## Whether the ship still has to come out of a bend in the next so many metres.
static func _bend_within(road: TrackLayout, s: float, far: float, from := -INF) -> bool:
	return road.bends().any(func(bend: Dictionary) -> bool:
		var left: float = bend.to - s
		if not road.parent:
			left = fposmod(left, road.length)
		return bend.to > from and left > 0.0 and left <= far)


func _draw() -> void:
	var middle := size * 0.5 + Vector2(PLACE.x * _way, PLACE.y)
	var points := PackedVector2Array()
	for point in SHAPE:
		points.append(middle + point * SIZE * Vector2(_way, 1.0))
	for i in range(SHAPE.size() - 1, 0, -1):
		points.append(middle + SHAPE[i] * SIZE * Vector2(_way, -1.0))
	var edge := points.duplicate()
	edge.append(points[0])
	edge.append(points[1])
	draw_polyline(edge, Color(0.0, 0.0, 0.0, 0.75 * _shown), 12.0, true)
	draw_colored_polygon(points, Color(COLOR, _shown))
