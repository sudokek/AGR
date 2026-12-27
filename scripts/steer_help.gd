class_name SteerHelp
extends RefCounted
## A light hand on the wheel in the career's learning races. When the player's ship is about
## to touch a wall or go over an edge, it turns the ship a bit back towards the middle of the
## road. All it does is move the stick, so it is no autopilot, and it never brakes. It lets go
## while they drive cleanly, and each of these races has less of it than the one before.

## How far it moves the stick at the most, 1 being all the way: in the first, the second and
## the third race.
const MOST := [0.6, 0.4, 0.2]
## How many seconds before the ship would touch the wall it begins, and when it does all it can.
const BEGINS := 1.0
const ALL_OF_IT := 0.4
## Seconds of driving without a wall until it has let go altogether, and how many of them each
## wall takes back.
const LETS_GO := 100.0
const WALL_COSTS := 12.0
## With the stick this far the other way, it leaves the player to it.
const OTHER_WAY := 0.15
## Metres from the wall that already count as touching it.
const KEEP_OFF := 2.5
## Below this many m/s there is time enough without help.
const SLOWEST := 50.0
## In how many steps it looks ahead.
const LOOKS := 8

var _ship: Ship
var _most := 0.0
var _clean := 0.0


## `number` is which of the learning races it is, 0 for the first.
func _init(ship: Ship, number: int) -> void:
	_ship = ship
	_most = MOST[mini(number, MOST.size() - 1)]
	ship.hit_wall.connect(_on_hit_wall)


## All of it again, for a restart.
func again() -> void:
	_clean = 0.0


func _on_hit_wall(_strength: float) -> void:
	_clean = maxf(_clean - WALL_COSTS, 0.0)


## Where the player's stick is with this hand on it. On top of a full stick it can turn the
## ship as quickly as a drift does, but at a speed where that makes a ship slide it adds nothing.
func stick(delta: float) -> float:
	var held := clampf(_ship.controls.steer, -1.0, 1.0)
	if _ship.pilot or _ship.held or _ship.finished or _ship.airborne or _ship._loose > 0.0 or _ship.velocity.x < SLOWEST or not Settings.of("steer_help"):
		return held
	_clean = minf(_clean + delta, LETS_GO)
	var push := _push() * _most * (1.0 - _clean / LETS_GO)
	var way := signf(push)
	push *= clampf(1.0 + held * way / OTHER_WAY, 0.0, 1.0)
	var stats := _ship.stats
	var slides := _ship.speed() > stats.balance_speed * stats.slide_above
	var furthest := stats.safe_steer if slides else stats.drift_steer_rate / lerpf(stats.steer_rate, stats.drift_steer_rate, _ship._drift)
	return held + way * minf(absf(push), maxf(furthest - held * way, 0.0))


## Which way to turn and how much, -1 to 1: none as long as the ship stays clear of the walls
## with the stick kept as it is, and more the sooner it wouldn't. Strafing isn't looked at, as
## that is the player going there on purpose.
func _push() -> float:
	var road := _ship.layout
	var limit := Ship.WALL_X - KEEP_OFF
	var step := BEGINS / LOOKS
	var s := _ship.s
	var x := _ship.x
	var heading := _ship.heading
	var along := _ship.velocity.x
	var across := _ship.velocity.y
	var grip := 1.0 - exp(-_ship.stats.grip * step)
	for i in LOOKS:
		# There is no wall in a pipe, and nothing to help with over a gap.
		if road.in_pipe(s) or road.gap_at(s) != Vector2.ZERO:
			return 0.0
		var bend := road.bend_at(s, x)
		var turned := bend.x * road.big * along * step
		heading += _ship._yaw_rate * step - turned
		across = lerpf(across - turned * along, along * tan(clampf(heading, -1.0, 1.0)), grip)
		var was := absf(x)
		x += across * step
		s += along * road.big / maxf(bend.y, 0.3) * step
		if absf(x) > limit and absf(x) > was:
			var left := (i + clampf(inverse_lerp(was, absf(x), limit), 0.0, 1.0)) * step
			return -signf(x) * (1.0 - smoothstep(ALL_OF_IT, BEGINS, left))
	return 0.0
