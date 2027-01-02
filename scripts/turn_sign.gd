class_name TurnSign
extends Control
## One arrow on the screen just before a super tight turn (see TrackLayout.marked_turns), on the
## side it goes to. It means "turn now", so it only comes once whoever turns at the sight of it
## gets into the turn and not into the wall before it, and not before it is time to brake. It
## never comes while the ship still has another bend, a loop or a corkscrew before it, and goes
## again shortly after the ship is in the turn.

## Seconds before the turn that it comes at the earliest.
const AHEAD := 2.0
## Seconds that a person takes to react to it.
const REFLEX := 0.25
## Somebody quicker than that, who mustn't end in the wall before the turn either.
const QUICK := 0.15
## How finely the ship's way into the turn is worked out (s), and for how long at most.
const STEP := 0.03
const LOOKS := 3.0
## Below this speed (m/s) there is time enough to see the turn itself.
const SLOWEST := 45.0
## Seconds it takes to come and to go.
const COMES := 0.1
const GOES := 0.15
## When it comes late it stays at least this long (s). And where a ship is too slow to need its
## brakes, it comes this long before the turn.
const STAYS := 0.5
## Seconds that it stays once the ship is in the turn, but never longer than the turn goes on.
const INTO := 0.35
## Where it is from the middle of the screen, and how large.
const PLACE := Vector2(250.0, -128.0)
const SIZE := 88.0
const COLOR := Color(1.0, 0.62, 0.12)
## Half of the arrow that points right, from its tip over the top, for a size of 1.
const SHAPE: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.02, -0.46), Vector2(0.02, -0.19), Vector2(-0.5, -0.19)]

var _way := 0
## The turn it has come for, the road that is on, and for how long the ship has been in it. Once it
## is there, it stays until then.
var _for := {}
var _on: TrackLayout
var _in := 0.0
var _shown := 0.0
var _since := 0.0


func show_for(ship: Ship, from_crowd: bool) -> void:
	var delta := get_process_delta_time()
	var off: bool = from_crowd or not Settings.of("turn_sign")
	var next := {} if off else coming(ship)
	if next and (is_same(next.turn, _for) or is_time(ship, next)):
		_for = next.turn
		_on = next.road
		_in = 0.0
	elif _for:
		_in += delta
		if off or not ship.alive or _in > INTO or not _is_in_it(ship):
			_for = {}
	var way: int = _for.get("way", 0)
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


## Whether the ship is in the turn it has come for, with enough of it left to fade before the next bend.
func _is_in_it(ship: Ship) -> bool:
	if ship.layout != _on:
		return false
	var gone: float = ship.s - _for.from
	if not _on.parent:
		gone = fposmod(gone, _on.length)
	return gone >= 0.0 and gone < _for.to - _for.from - ship.velocity.x * Ship.RUSH * _on.big * GOES


## The super tight turn that the ship is about to come to, as {turn, road, s, left}: the road it is
## on, where the ship is on that, and how many metres are left. Empty if there is none.
static func coming(ship: Ship) -> Dictionary:
	if ship.layout == null or not ship.alive or ship.fell or ship.finished and not ship.remote or ship.velocity.x < SLOWEST:
		return {}
	var road := ship.layout
	var far := ship.velocity.x * Ship.RUSH * road.big * AHEAD
	var next := _next(road, ship.s, far)
	if next.is_empty() and road.parent and ship.s + far > road.length and not _bend_within(road, ship.s, road.length - ship.s):
		# The path runs back into the lap before then.
		next = _next(road.parent, road.to_s + ship.s - road.length, far, road.to_s)
	return next


## Whether the arrow for it comes now: neither so early that turning at once ends in the wall, nor
## before it is time to brake.
static func is_time(ship: Ship, next: Dictionary) -> bool:
	var big: float = next.road.big
	var v := ship.velocity.x
	var brakes: bool = v * v > next.turn.entry * next.turn.entry + 2.0 * RaceLine.BRAKING * next.left / big
	var seconds: float = next.left / (v * Ship.RUSH * big)
	# So close, whoever sees it only gets to turn once the road does.
	return seconds <= REFLEX or (brakes or seconds <= STAYS) and not _cuts(ship, next, REFLEX) and not _cuts(ship, next, QUICK, true)


## Whether the ship ends in the wall on the inside if it turns at the sight of the arrow: on along the
## road for as long as a person takes to react, then the stick all the way over and the brake, until
## the road turns as much as the ship. Worked out the way Ship moves, but for its slides, which only make it go wider.
static func _cuts(ship: Ship, next: Dictionary, reflex: float, only_before := false) -> bool:
	var road: TrackLayout = next.road
	var way: int = next.turn.way
	var v := ship.velocity.length()
	var stats := ship.stats
	# Where the nose points and where the ship goes, both towards the inside of the turn.
	var goes := ship.velocity.angle() * way
	var points := goes
	var x := ship.x * way
	var wall := ship.layout.edge_at(ship.s, x * way) - ship.half_wide + Ship.WING_GRACE
	var nose := maxf(ship.long * 0.5 - ship.half_wide, 0.0)
	var left: float = next.left
	var turns := 0.0
	var yaw := 0.0
	var time := 0.0
	# What it gets round with without a drift.
	var slowest: float = next.turn.entry * stats.steer_rate / RaceLine.TURNING
	while time < LOOKS:
		time += STEP
		var bend := road.turn_curve(_wrapped(road, next.turn.from - left)) * way
		var step := v * cos(goes) * road.big / maxf(1.0 - bend * x, 0.3) * STEP
		if time > reflex * Ship.RUSH:
			v = maxf(v - stats.brake_force * STEP, minf(v, slowest))
			turns = minf(turns + STEP / stats.turn_build_time, 1.0)
			var rate := stats.steer_rate * (1.0 + stats.slow_turn * (1.0 - smoothstep(stats.pivot_below, stats.fast_speed, v)))
			yaw = lerpf(yaw, turns * rate, 1.0 - exp(-stats.steer_response * STEP))
			points += yaw * STEP - bend * step
			goes = lerpf(goes - bend * step, points, 1.0 - exp(-stats.grip * STEP))
			if left < 0.0 and points <= 0.0:
				return false
		x += v * sin(goes) * STEP
		left -= step
		if only_before and left <= 0.0:
			return false
		if x >= wall - nose * smoothstep(0.6, 1.0, absf(sin(points))):
			return true
	return false


static func _wrapped(road: TrackLayout, s: float) -> float:
	return clampf(s, 0.0, road.length) if road.parent else fposmod(s, road.length)


## `from` is where the ship's own way begins on this road, if it isn't there yet.
static func _next(road: TrackLayout, s: float, far: float, from := -INF) -> Dictionary:
	var nearest := far
	var found := {}
	for turn in road.marked_turns():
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
		found = {"turn": turn, "road": road, "s": s, "left": left}
	return {} if found and _bend_within(road, s, nearest, from) else found


## Whether the ship still has to come out of a bend, a loop or a corkscrew in the next so many metres.
static func _bend_within(road: TrackLayout, s: float, far: float, from := -INF) -> bool:
	var is_ahead := func(to: float) -> bool:
		var left := to - s
		if not road.parent:
			left = fposmod(left, road.length)
		return to > from and left > 0.0 and left <= far
	return road.bends().any(func(bend: Dictionary) -> bool: return is_ahead.call(bend.to)) or road.rolls().any(func(roll: Vector2) -> bool: return is_ahead.call(roll.y))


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
