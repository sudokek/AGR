class_name Pilot
extends RefCounted
## One of the racers at the controls. It holds the same buttons as the player, and
## its ship obeys the same rules. How it drives comes from data/drivers.json: its
## driving tags shift the numbers in PLAIN, and its habits are its own.
## docs/STATS.md says what each of them does.

const FILE := "res://data/drivers.json"
## Seconds between two decisions. The hands never leave the controls.
const THINK := 1.0 / 15.0
## How far it can see other ships, in metres.
const SIGHT := 140.0
## What Racers.ease means to a driver's will.
const EASED := 3.5
## How much of its will somebody is left without who isn't paying attention.
const DREAMING := 0.6
## How much slower somebody takes a corner without a wall for each ship close by, and at
## the most.
const CROWDED := 0.03
const MOST_CROWDED := 0.12
## Share of the energy bar below which the timid and the daring look after their ship: they
## start no fights and leave others this many metres more room.
const LOOKS_AFTER := Vector2(0.45, 0.15)
const MORE_ROOM := 1.5
## Seconds before an energy strip that a racer who needs one steers for it, and with less than
## this share of the energy bar left. A strip goes by in under a second.
const LINES_UP := Vector2(1.4, 2.4)
const HURT := 0.5
## What goes wrong, always on the way into a corner, with the odds of each for the most careful
## and for the most daring: braking too soon, braking and turning in too late, taking it too wide
## and boosting until next to nothing is left for it. Nobody ever aims for a wall. One that is
## touched comes from that.
const SLIPS := {
	"early": Vector2(0.45, 0.1), "late": Vector2(0.15, 0.4),
	"wide": Vector2(0.35, 0.25), "greedy": Vector2(0.05, 0.25),
}
## How much of the speed for the corner it then goes for.
const SLIP_SPEED := {"early": 0.84, "late": 1.2, "wide": 1.08, "greedy": 1.0}
## On a lap without a single corner that needs the brakes, the bends count as corners, from this
## much on (1/radius). Braking too soon is then doing it for one that needs none.
const SLIGHT := 0.002
## Turning in too late: by how many seconds, and how long it then pulls to make up.
const TOO_LATE := 0.6
const SCRAMBLE := 0.9
## Too wide: by how many metres at the least and at the most.
const TOO_WIDE := Vector2(6.0, 12.0)
## Too much boost: for how many seconds at the most, and the share of the energy bar it stops at.
const GREEDY_FOR := 7.0
const GREEDY_UNTIL := 0.06
## How many seconds ahead the worst and the best see something lying on the road, and how
## often they see it at all.
const LOOKS_OUT := Vector2(1.1, 2.4)
const SPOTS := Vector2(0.8, 0.985)
## How much a racer goes by the path of a player instead of the worked out line, 0 to 1:
## half as much for the worst and half as much again for the best, and give or take
## DRAWN_LUCK each lap.
const DRAWN := 0.35
const DRAWN_LUCK := 0.15
## How far ahead it sees a jump, in metres, and with how much more speed than that asks for
## it wants to get there. Below that it does all it can.
const JUMP_SIGHT := 1200.0
const JUMP_SPARE := 1.12
## m/s. A racer that would leave the ramp with less than this to spare stays out of fights
## until it is across, as one good hit costs about that much.
const HIT_COSTS := 20.0
## With the nose down for speed it only drives where the road bends less than this (1/radius).
const NEARLY_STRAIGHT := 0.0012
## From this much `push` on it rams others for no reason at all. Whoever has less needs one: a
## rival, somebody it is angry with, or one it can finish off. The others also leave each other
## so much more room (m).
const RAMS := 0.3
const KEEPS_OFF := 1.0
## On the first lap they are all still packed together: then even those who ram do it so much
## less, and the others leave this much room on top.
const FIRST_LAP := 0.4
const FIRST_ROOM := 1.0
## What is left of a racer's own luck from one race to the next.
const LUCK := 0.5
## How much better or worse a track can be for somebody, as skill. By their driving tags: what they
## like about one. See Racers.asks_of.
const TASTE := 0.12
const TASTES := {
	"nimble": {bends = 1.0, straights = -0.6}, "precise": {bends = 0.6, edges = 0.4},
	"booster": {straights = 1.0, bends = -0.6}, "showoff": {straights = 0.5}, "gambler": {straights = 0.3},
	"daredevil": {jumps = 1.0, edges = 0.4}, "reckless": {jumps = 0.5, bends = -0.5},
	"careful": {edges = -0.8, jumps = -0.6}, "consistent": {bends = 0.3, edges = 0.2},
	"patient": {bends = 0.3, straights = -0.3}, "ruthless": {edges = 0.5}, "sneaky": {bends = 0.4},
	"blocker": {bends = 0.5, straights = -0.5}, "fast starter": {straights = 0.3},
}
## Nobody judges every corner right: how far off the speed for it the worst and the best are, as a
## share of it, and the most that can be to the slow and to the fast side.
const JUDGES := Vector2(0.03, 0.01)
const JUDGES_MOST := Vector2(-0.05, 0.025)
## Seconds until the worst and the best catch a ship that lets go.
const REACTS := Vector2(0.14, 0.04)
## What makes the greenest slow: seconds it turns in too late, give or take, how much it lifts in a
## corner and how much slower it goes into one, and how much more of its energy it won't boost away.
const GREEN_LATE := 0.6
const GREEN_LATE_BY := Vector2(0.2, 1.8)
const GREEN_LIFTS := 0.3
## The same in any bend, where no corner asks for more.
const GREEN_LIFTS_IN_BENDS := 0.6
const GREEN_CORNERS := 0.12
const GREEN_KEEPS := 0.6
## Running wide it sees the wall coming, from and up to these shares of the way out there: it pulls
## round as hard as anybody would by then, and lifts by this much.
const GREEN_WAKES := Vector2(0.55, 0.95)
const GREEN_SCARED := 0.7
## How much worse thick air makes their eyes, and the least that is left of them.
const HAZE := 70.0
const LEAST_SIGHT := 0.6
## Somebody is on its tail from this close (m). After so many seconds of that it starts to tell on
## those who crack, and fully so many later.
const ON_TAIL := 90.0
const HOLDS_OUT := 2.0
const CRACKS_IN := 4.0
## The share of its mistakes it makes with nobody behind and with somebody there, and how much more
## one who cracks makes then.
const ALONE := 0.4
const CHASED := 0.75
const PRESSED := 1.8
## They come about as often as they should, not by pure luck: after this much of the usual wait.
const SLIPS_AFTER := Vector2(0.6, 1.4)
## From this much of that it also gives way now and then: how often a second, for how long, and by
## how many metres.
const TIMID := 0.5
const GIVES_WAY := 0.12
const GIVES_WAY_FOR := 2.0
const GIVES_WAY_BY := 7.0
## Ships that have just been hit are seen from further off and get this much more room.
const REELING_ROOM := 2.0
## Seconds before it would be on a slower ship that it starts to go round it, and how much earlier
## the faster it comes up (m/s for one more second). The same for braking when it is still in the
## way. A lot slower is seen from a lot further off.
const ROUND := 1.3
const ROUND_BY := 55.0
const LIFTS := 0.45
const LIFTS_BY := 110.0
## At a flat crossing only the few with the habit `looks_across` look out, the rest just fly through.
## How many seconds before it the worst and the best look over to the other road,
## by about how many seconds they misjudge who will be there first, how many they want between
## themselves and the other one, and the least share of their speed they ever lift to for it.
const LOOKS_ACROSS := Vector2(1.1, 1.9)
const MISJUDGES := Vector2(0.06, 0.02)
const CROSS_GAP := 0.1
const CROSS_LEAST := 0.8
const REELING_SOON := 0.4
## Two who can't stand each other, and a player who rammed somebody so often and at least this
## hard (m/s).
const FEUD := 0.6
const FEUD_WILL := 0.04
const FEUD_AFTER := 2
const FEUD_FROM := 7.0
## Pushing far too hard: for how many seconds, and how much faster than it should it takes every
## corner: as long as there is energy to boost with, and then, below this share of the bar, to make
## up for that. By then it also turns in too late everywhere.
const OVERDOES := 35.0
const OVERDOES_BY := Vector2(1.15, 1.35)
const OVERDONE := 0.25
const STRIP_X := (Track.ENERGY.x + Track.ENERGY.y) * 0.5
## Where the road does something odd, hardly anybody holds still: every so many seconds they
## correct their line for no reason, the unsteady and the steady with these odds, and the worst
## and the best by about so many metres.
const ODD := ["loop", "corkscrew", "flip", "drop", "stairs"]
const FIDGET_EVERY := Vector2(0.35, 0.9)
const FIDGETS := Vector2(0.95, 0.5)
const FIDGET_BY := Vector2(7.0, 3.0)
## A driver nobody has written anything about.
const PLAIN := {
	skill = 0.6, steady = 0.6, nerve = 0.5, luck = 0.03,
	push = 0.12, grudge = 0.0, block = 0.0, tail = 0.0, room = 2.0,
	boost_from = 2.0, keep = 0.4, start = 0.0, finish = 0.0, flair = 0.0,
	# Habits that belong to somebody in particular.
	crowd = 0.0, ahead = 0.0, behind = 0.0, shaken = 0.0, hates_passing = 0.0, rattled = 0.0,
	# Its line: seconds it turns in late, and how much more of the road it uses.
	late = 0.0, wide = 0.0,
	daydream = 0.0, unseen = 0.0, cares = 0.0, finisher = 0.0, edges_only = 0.0, trap = 0.0,
	# Nothing gets to it: it never cracks, and no track and no day is a bad one.
	cold = 0.0,
	# Looks over to the other road where the lap crosses itself. Most don't.
	looks_across = 0.0,
	stubborn = 0.0, respect = 0.0, hunts = 0.0, studies = 0.0, all_in = 0.0, wild = 0.0, show_jumps = 0.0, long_jumps = 0.0,
	weather = {}, friends = [], rivals = [],
}

static var _file := {}

var ship: Ship
var traits := {}
var _line: RaceLine
var _race: Racers

# What it decided last.
var _want_x := 0.0
## How closely it can hold to the racing line, 0 to 1, and how near it is to it now.
var _commit := 0.0
var _on_line := 0.0
## A drift costs speed and gives most of it back once it is let go of, so it only pays in a bend
## that asks for about all the steering there is, as a share of that: from here on, and already
## from there for a showoff.
const DRIFTS_FROM := Vector2(0.95, 0.7)
## Less of a bend than this is no reason to drift, unless there is no other way to get round.
const DRIFTS_IN := 0.35
const DRIFTS_ANYWAY := 1.2
## It lets go once the bend asks for less than this, now and so many seconds ahead, and not sooner
## than after so many seconds.
const DRIFTS_UNTIL := 0.6
const DRIFTS_LOOKS := 0.25
const DRIFTS_FOR := 0.2
## Nor does it on a straight this many seconds before a jump, which asks for all its speed.
const DRIFTS_NO_JUMP := 3.0
## How far it lets the ship slide in a corner before it strafes to catch it.
var _catch := 0.5
## Its own version of the racing line: how many seconds early (below 0) or late it
## turns in, how much of the road it uses, and how far to one side it keeps. Each lap
## comes out a little different, less so for the steady ones.
var _own := Vector3(0.0, 1.0, 0.0)
var _this_lap := Vector3(0.0, 1.0, 0.0)
## Seconds behind the corner it is, when it has misjudged one.
var _behind := 0.0
## And by how much of that it steers too late.
var _steers_late := 0.0
var _lap_of_it := -1
## How far to the side there is road to use here.
var _edge := RaceLine.ROOM
## In practice: says how much of the speed worked out for a corner to try.
var tries := Callable()
var _throttle := 1.0
var _boost := false
## It keeps to this speed, behind somebody.
var _match := INF
## Whether that one is so close that half the brakes won't do.
var _brakes_hard := false
## The flat crossing it is coming to, as the place on the lap and the lap it is on, whether it looks
## out there, by how many seconds it is wrong about the others, and how fast it came.
var _crossing := Vector2(-1.0, -1.0)
var _looks_across := false
var _across_off := 0.0
var _across_from := 0.0
## Whether it lifts for somebody there. That takes the brakes, as letting go of the gas alone
## hardly slows a ship down.
var _lets_through := false
## Strafing over instead of steering, as there is no time.
var _quick := false
var _margin := 1.0
## Which path by a player it goes by in this lap, or -1, and how much, 0 to 1.
var _path := -1
var _drawn := 0.0

# Moods, mostly in seconds left.
var _think_in := 0.0
static var _turns := 0
var _skill := 0.6
## How new somebody is to it, 0 to 1. It costs them time as it does any player who starts out: they
## turn in late, lift, and hardly dare to boost.
var green := 0.0
## Seconds it turns in too late just now, being green.
var _tardy := 0.0
var _nervous := 0.0
## Seconds left in which it is still gathering itself after a hit.
var _dazed := 0.0
var _slip := ""
var _slip_left := 0.0
## A mistake waiting for the next corner, and how far out one that is too wide takes the ship.
var _slip_due := false
## How much of the wait for the next one is left.
var _slips_in := 1.0
var _slip_x := 0.0
## How fast it was when that began, and whether this lap has nothing but bends.
var _slip_from := 0.0
var _only_bends := false
var _wander := 0.0
var _wander_left := 0.0
var _foe: Ship
var _foe_left := 0.0
var _calm := 0.0
## Who has it coming, and for how much longer.
var _angry := {}
var _spared := {}
var _hit_before := {}
var _prey: Ship
var _tail_left := 0.0
var _tail_rest := 0.0
var _cover_x := 0.0
var _cover_wait := 0.0
var _way := 0
var _fork := -1
var _nose_off := 0.0
## Metres to the end of the next ramp, or INF. What that jump asks for, and whether it
## has to hurry to get there with that.
var _jump_in := INF
var _jump_asks := 0.0
var _hurries := false
## Whether a hit on the way there could cost it the jump.
var _wary := false
var _big_lap := 2
var _spent := false
var _steer := 0.0
var _last_place := 0
var _near: Array[Dictionary] = []
## What lies on the road, by its name: whether it has seen it.
var _seen := {}
## How many ships are close by.
var _crowd := 0
## How good its eyes are in this weather, 0 to 1.
var _sight := 1.0
## What it got wrong about the corner it is coming to, as a share of the speed.
var _judged := 0.0
var _judged_at := -1
## How long the ship has been letting go.
var _slides := 0.0
## Seconds it has been drifting, 0 if it isn't.
var _drifting := 0.0
## How long somebody has been right behind, and where that one is across the road.
var _chased := 0.0
var _chaser_x := 0.0
var _gives_way := 0.0
## How often each player has rammed it, and who of them it has a score to settle with for that,
## for the rest of the race.
var _rams := {}
var _feuds := {}
## Seconds left of pushing far too hard.
var _overdoes := 0.0
## A deal over the radio: with whom, and until when on the race's clock. See Radio.
var guards: Ship
var guards_until := 0.0


func _init(flown: Ship, line: RaceLine, race: Racers, driver: Dictionary) -> void:
	ship = flown
	_line = line
	_race = race
	traits = traits_of(driver)
	_own = _own_line(flown.racer)
	ship.took_off.connect(_on_took_off)
	ship.hit_wall.connect(func(_strength: float) -> void: _slip_left = 0.0)


static func file() -> Dictionary:
	if _file.is_empty():
		_file = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _file


## The numbers a driver's tags and habits add up to.
static func traits_of(driver: Dictionary) -> Dictionary:
	var sum := PLAIN.duplicate()
	for tag: String in driver.get("driving", []):
		var shifts: Dictionary = file().what_driving_tags_do.get(tag, {})
		for key: String in shifts:
			sum[key] += shifts[key]
	sum.merge(driver.get("habits", {}), true)
	sum.steady = clampf(sum.steady, 0.0, 1.0)
	sum.nerve = clampf(sum.nerve, 0.0, 1.0)
	return sum


## Always the same for the same racer. Its driving tags say how it takes a corner, and
## the less steady it is, the more it has ways of its own on top.
func _own_line(racer: String) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(racer + "'s line")
	var loose: float = lerpf(1.0, 0.35, traits.steady)
	var late: float = traits.late + rng.randf_range(-0.1, 0.1) * loose
	var wide: float = 0.95 + traits.wide + rng.randf_range(-0.15, 0.15) * loose
	return Vector3(late, wide, rng.randf_range(-5.0, 5.0) * loose)


## How much a track suits a driver, as skill: by their tags, and a bit of their own about each track.
static func taste_for(driver: Dictionary, racer: String, road: TrackLayout) -> float:
	var asks := Racers.asks_of(road)
	var likes := 0.0
	for tag: String in driver.get("driving", []):
		var taste: Dictionary = TASTES.get(tag, {})
		for what: String in taste:
			likes += taste[what] * asks[what]
	var habits: Dictionary = driver.get("habits", {})
	if habits.has("show_jumps") or habits.has("long_jumps"):
		likes += asks.jumps * 0.5
	if habits.has("edges_only"):
		likes += asks.edges * 0.8
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(racer + road.track_name)
	likes = clampf(likes * 0.6 + rng.randf_range(-0.6, 0.6), -1.0, 1.0) * TASTE
	return maxf(likes, 0.0) if habits.has("cold") else likes


## Where across the road its own line goes.
func _my_line(road: TrackLayout, s: float) -> float:
	var x := _line.best_x(road, s - (_this_lap.x + _steers_late) * ship.velocity.x * road.big, _commit, _path, _drawn)
	return clampf(x * _this_lap.y + _this_lap.z + (_slip_x if _slip == "wide" else 0.0), -_edge, _edge)


## The most speed it takes a spot at: what practice has shown the corner to allow, and
## how much of that it dares.
func _most(road: TrackLayout, s: float) -> float:
	if not road.parent and not tries.is_valid():
		# All of it at once, and the same as below.
		return _line.most_on_lap(s, _on_line * _commit, _path, _drawn, ship.stats.drift_steer_rate, ShipTune.BASE.drift_steer_rate, 1.0 + _judged, 1.0 - minf(_crowd * CROWDED, MOST_CROWDED) if _crowd > 0.0 else 1.0, _margin)
	# A ship that turns quicker takes a corner faster.
	var most := _line.fastest_at(road, s, _on_line * _commit, _path, _drawn) * ship.stats.drift_steer_rate / ShipTune.BASE.drift_steer_rate
	if tries.is_valid():
		return most * tries.call(road, s)
	most *= 1.0 + _judged
	# Where others can push it over an edge it leaves itself something to answer with.
	if _crowd > 0.0 and _line.open_corner(road, s):
		most *= 1.0 - minf(_crowd * CROWDED, MOST_CROWDED)
	return most * lerpf(1.0, _line.lesson_at(road, s), _on_line * _commit) * _margin


## A clean slate for a new race.
func get_ready() -> void:
	_skill = traits.skill + _race.level.skill + randfn(0.0, traits.luck * LUCK) + traits.weather.get(_race.weather, 0.0)
	if ship.racer:
		_skill += taste_for(file().ships.get(ship.racer, {}), ship.racer, _race.lap) + _race.day_of(ship)
	_sight = clampf(1.0 - Weather.kind_of(_race.weather).get("haze", 0.0) * HAZE, LEAST_SIGHT, 1.0) if Settings.of("weather") else 1.0
	green = _race.greens.get(ship, 0.0)
	_tardy = 0.0
	_judged = 0.0
	_judged_at = -1
	_slides = 0.0
	_drifting = 0.0
	_chased = 0.0
	_gives_way = 0.0
	_overdoes = 0.0
	guards = null
	if _race.clock <= 0.0:
		_slips_in = randf_range(0.0, SLIPS_AFTER.y)
		# Who rammed it is remembered after a wreck, but not in the next race.
		_rams.clear()
		_feuds.clear()
	_commit = clampf(_skill, 0.0, 1.0)
	_catch = lerpf(1.0, 0.1, clampf(_skill * 0.6 + traits.steady * 0.4, 0.0, 1.0))
	_on_line = 0.0
	_lap_of_it = -1
	# They take turns, so that never many of them think in the same tick.
	_turns += 1
	_think_in = fposmod(_turns * 0.618034, 1.0) * THINK
	_nervous = 0.0
	_dazed = 0.0
	_slip = ""
	_slip_left = 0.0
	_slip_due = false
	_only_bends = not _line.has_corners(_race.lap)
	_crossing = Vector2(-1.0, -1.0)
	_wander = 0.0
	_foe = null
	_calm = randf_range(5.0, 9.0)
	_angry.clear()
	_spared.clear()
	_hit_before.clear()
	_seen.clear()
	_prey = null
	_tail_left = 0.0
	_tail_rest = randf_range(6.0, 14.0)
	_cover_x = 0.0
	_fork = -1
	_big_lap = randi_range(2, Racers.LAPS)
	_spent = false
	_steer = 0.0
	_boost = false
	_last_place = 0
	_want_x = ship.x


# --- Hands on the controls ---

func fly(delta: float) -> void:
	_think_in -= delta
	if _think_in <= 0.0:
		_think_in += THINK
		_think()
	var hold := ship.controls
	var road := ship.layout
	var v := maxf(ship.velocity.x, 1.0)
	var scared := 0.0
	if green > 0.0 and not ship.airborne:
		scared = smoothstep(GREEN_WAKES.x, GREEN_WAKES.y, -ship.x * signf(road.turn_curve(ship.s)) / _edge)
	_behind = move_toward(_behind, TOO_LATE if _slip == "late" and _slip_left > SCRAMBLE else _tardy * (1.0 - scared), delta * 3.0)
	_steers_late = _behind
	if green > 0.0 and _behind > 0.0 and _slip != "late":
		# Late into a bend, but it sees where it ends: out of it, it is on time.
		var there := road.turn_curve(ship.s + v * ship.layout.big * 0.15)
		var late := road.turn_curve(ship.s + v * ship.layout.big * (0.15 - _behind))
		if there * late < 0.0 or absf(there) < absf(late):
			_steers_late = 0.0
	var ahead := ship.s + v * ship.layout.big * (0.15 - _steers_late)
	var bend := road.turn_curve(ahead) * road.big
	_dazed = maxf(_dazed - delta, 0.0)
	var off := 0.0 if _dazed > 0.0 else _want_x - ship.x
	# The nose points a bit into a corner, as the ship slides out of it.
	# It makes up for what a strafe does, and goes along with the racing line.
	var aim := clampf(off * 0.02, -0.25, 0.25) + bend * v / ship.stats.grip - ship._strafe / v
	if _on_line > 0.0 and _dazed <= 0.0:
		aim += _on_line * (_my_line(road, ahead + 16.0 * road.big) - _my_line(road, ahead - 16.0 * road.big)) / 32.0
	var turn := bend * v + wrapf(aim - ship.heading, -PI, PI) * 6.0
	hold.drift = _drifts(road, v, absf(turn) / ship.stats.steer_rate, bend * v / ship.stats.steer_rate, delta)
	# Someone who isn't paying attention holds the stick where it was.
	if _slip != "asleep":
		_steer = clampf(turn / ship.turning(), -1.0, 1.0)
	hold.steer = _steer
	var strafe := clampf(off / 4.0, -1.0, 1.0) if _quick and absf(off) > 1.0 and not ship.airborne else 0.0
	_slides = _slides + delta if ship.strain > _catch else 0.0
	if strafe == 0.0 and _slip != "late" and _dazed <= 0.0 and _slides > lerpf(REACTS.x, REACTS.y, _commit) / _sight:
		# The ship is letting go in a corner, and strafing into it is what holds it.
		strafe = signf(ship._yaw_rate)
	hold.right = maxf(strafe, 0.0)
	hold.left = maxf(-strafe, 0.0)
	var fastest := _most(road, ship.s + v * ship.layout.big * 0.05)
	if _overdoes > 0.0:
		fastest *= OVERDOES_BY.y if ship.energy < ship.stats.max_energy * OVERDONE else OVERDOES_BY.x
	else:
		fastest *= SLIP_SPEED.get(_slip, 1.0)
		if _only_bends and _slip == "early":
			fastest = minf(fastest, _slip_from * SLIP_SPEED.early)
	hold.brake = 1.0 if v > fastest else (1.0 if _brakes_hard else 0.5) if v > _match + (3.0 if _lets_through else 12.0) else 0.0
	hold.throttle = 0.0 if hold.brake > 0.0 or v > _match or _dazed > 0.0 and not _hurries else _throttle
	if green > 0.0:
		var lifts := GREEN_LIFTS if _line.in_corner(road, ahead) else 0.0
		if _only_bends and absf(bend) > SLIGHT:
			lifts = GREEN_LIFTS_IN_BENDS
		if scared > 0.0:
			lifts = lerpf(lifts, maxf(lifts, GREEN_SCARED), scared)
		hold.throttle = minf(hold.throttle, 1.0 - green * lifts)
	hold.boost = _boost and hold.brake == 0.0 and _dazed <= 0.0 and scared * green < 0.5
	if ship.airborne:
		hold.tilt = _tilt(road)
		# Whoever lets go of the throttle in the air may not get across.
		hold.throttle = 1.0
	else:
		# With the nose down a ship is a little faster, but it turns wider.
		hold.tilt = -1.0 if _hurries and _jump_in > v * 0.4 and absf(bend) < NEARLY_STRAIGHT else 0.0


## Whether to drift now. `asks` is how much steering it wants, as a share of what there is without
## a drift, and `bends` how much of that the road asks for, to either side.
func _drifts(road: TrackLayout, v: float, asks: float, bends: float, delta: float) -> bool:
	if absf(bends) < DRIFTS_IN and _jump_in < v * DRIFTS_NO_JUMP:
		_drifting = 0.0
		return false
	var on := asks > lerpf(DRIFTS_FROM.x, DRIFTS_FROM.y, traits.flair) and absf(bends) > DRIFTS_IN or asks > DRIFTS_ANYWAY
	if _drifting > 0.0 and not on:
		# Right through to the end of the bend, and then let go once, for all the push at a time.
		var soon := road.turn_curve(ship.s + v * road.big * DRIFTS_LOOKS) * road.big * v / ship.stats.steer_rate
		on = _drifting < DRIFTS_FOR or bends * soon > 0.0 and maxf(asks, absf(soon)) > DRIFTS_UNTIL
	_drifting = _drifting + delta if on else 0.0
	return on


## Brings the nose to the slope of the landing, give or take, but never so far down that
## it would go into the edge.
func _tilt(road: TrackLayout) -> float:
	var gap := road.gap_at(ship.s)
	var slope := ship._climb_ahead() if gap == Vector2.ZERO else road.climb_at(gap.y + 2.0)
	if gap != Vector2.ZERO and ship.velocity.x > _jump_asks * JUMP_SPARE:
		var done := inverse_lerp(gap.x, gap.y, ship.s)
		if traits.show_jumps > 0.0 and done < 0.55:
			return 0.8
		if traits.long_jumps > 0.0 and done < 0.8:
			return 0.35
	return clampf((slope + maxf(_nose_off, -Ship.LINED_UP * 0.6) - ship.nose) * 6.0, -1.0, 1.0)


## Nobody judges every landing right.
func _on_took_off() -> void:
	_nose_off = deg_to_rad(randfn(0.0, lerpf(16.0, 3.0, traits.steady) * _race.level.slips))


# --- Making up its mind ---

func _think() -> void:
	var road := ship.layout
	var v := maxf(ship.velocity.x, 1.0)
	_near = _race.near(ship, SIGHT)
	_decide(v)
	if _race.hazards and not (_slip == "dreaming" or _slip == "asleep"):
		_want_x = _dodge(_want_x, v)


## Where to go, and how fast.
func _decide(v: float) -> void:
	var road := ship.layout
	_edge = _line.room_at(road, ship.s + v * ship.layout.big * 0.3, traits.nerve)
	_match = INF
	_lets_through = false
	_brakes_hard = false
	_quick = false
	_feel(road)
	_judge(road, v)
	_find_jump(road, v)
	_throttle = 1.0
	_margin = lerpf(0.88, 1.04, clampf(traits.nerve * 0.4 + _will() * 0.6, 0.0, 1.0)) * _race.level.corners * (1.0 - GREEN_CORNERS * green)
	var want := _line_x(road, v)
	if _fork < 0:
		# In a crowd everybody keeps to their own lane.
		want = lerpf(want, ship.x, minf(_crowd * 0.15, 0.9))
	if ship.finished:
		_want_x = _lane(want, v)
		_boost = false
		return
	if ship.lap != _lap_of_it:
		_lap_of_it = ship.lap
		var loose: float = lerpf(1.0, 0.25, traits.steady)
		_this_lap = _own + Vector3(randfn(0.0, 0.06), randfn(0.0, 0.08), randfn(0.0, 2.0)) * loose
		# Another player's path to go by each lap. The better ones keep closer to it.
		_path = randi() % _line.paths() if _line.paths() else -1
		_drawn = clampf(DRAWN * lerpf(0.5, 1.5, _commit) + randfn(0.0, DRAWN_LUCK), 0.0, 1.0)
	if _wary:
		_foe = null
	else:
		_pick_fight(road)
	if _foe:
		# Nobody follows another over the edge of a road without walls.
		var reach := _edge + (0.0 if road.open_at(ship.s + v * ship.layout.big * 0.3) else 3.0)
		_want_x = clampf(_attack(), -reach, reach)
	else:
		want = _follow(_tuck_in(want, road, v))
		want = _cover(want)
		_want_x = _lane(want, v)
		_match = minf(_match, _in_front(road, v))
		var lets := _across(road, v)
		_lets_through = lets < _match
		_match = minf(_match, lets)
		if _hurries:
			# Better into somebody than into the gap.
			_match = maxf(_match, _jump_asks * JUMP_SPARE)
	# Pushed off the racing line, it can't take a corner as fast as on it.
	var best := _line.best_x(road, ship.s, _commit, _path, _drawn)
	_on_line = 0.0 if _fork >= 0 or _foe or _slip == "dreaming" else clampf(1.5 - absf(ship.x - best) / 10.0, 0.0, 1.0)
	_boost = _wants_boost(road, v)
	_last_place = ship.place


## Every corner is judged once, on the way there.
func _judge(road: TrackLayout, v: float) -> void:
	if tries.is_valid() or _line.in_corner(road, ship.s):
		return
	var corner := _line.corner_at(road, ship.s + v * ship.layout.big * 0.8)
	if corner == _judged_at:
		return
	_judged_at = corner
	var off := lerpf(JUDGES.x, JUDGES.y, clampf(_commit * 0.5 + traits.steady * 0.5, 0.0, 1.0)) / _sight
	# The daring would rather be too fast.
	_judged = clampf(randfn((traits.nerve - 0.5) * 0.3 * off, off), JUDGES_MOST.x, JUDGES_MOST.y)


## How easily somebody right behind gets to it, 0 to 1 and a bit.
func cracks() -> float:
	if traits.cold > 0.0:
		return 0.0
	return clampf((0.75 - traits.nerve) / 0.5, 0.0, 1.0) * lerpf(1.3, 0.7, traits.steady) + (0.4 if traits.rattled > 0.0 else 0.0)


## Keeps track of who is on its tail.
func _look_back(road: TrackLayout) -> void:
	var chaser := {}
	for other in _near:
		if other.gap < 0.0 and other.gap > -ON_TAIL and not other.ship.finished:
			chaser = other
			break
	_gives_way -= THINK
	if chaser.is_empty():
		_chased = maxf(_chased - THINK * 2.0, 0.0)
		return
	_chased = minf(_chased + THINK, HOLDS_OUT + CRACKS_IN)
	_chaser_x = chaser.x
	# They don't let somebody past whom they can't stand.
	if _gives_way <= 0.0 and _chased > HOLDS_OUT and traits.block <= 0.0 and cracks() >= TIMID and not _has_feud(chaser.ship) and not road.open_at(ship.s) and randf() < GIVES_WAY * _race.known(chaser.ship) * THINK:
		_gives_way = GIVES_WAY_FOR
		_nervous = maxf(_nervous, GIVES_WAY_FOR)


## Pushes far too hard from here on: all the energy into the boost, past every strip, and too fast
## into the corners. What becomes of it is up to the corners.
func overdo() -> void:
	_overdoes = OVERDOES


## Looks for the next jump, and whether it gets there fast enough the way it is going.
func _find_jump(road: TrackLayout, v: float) -> void:
	_hurries = false
	_wary = false
	if ship.airborne:
		return
	_jump_in = INF
	_jump_asks = 0.0
	var i := road.piece_index(ship.s)
	while i < road.pieces.size() and road.piece_start[i] - ship.s < JUMP_SIGHT * road.big:
		var lip := road.gap_of(i).x
		if lip > ship.s and road.pieces[i].get("size", "") != "step":
			_jump_in = (lip - ship.s) / road.big
			_jump_asks = road.jump_speed(lip)
			var stats := ship.stats
			var gains := stats.air_drag * (pow(stats.balance_speed, 3.0) / v - v * v) * _jump_in
			gains -= stats.gravity * (road.frame_at(lip).origin.y - road.frame_at(ship.s).origin.y) / road.big
			var comes := v * v + 2.0 * gains
			_hurries = comes < pow(_jump_asks * JUMP_SPARE, 2.0)
			_wary = comes < pow(_jump_asks + HIT_COSTS, 2.0)
			return
		i += 1


## Passing moods and mistakes.
func _feel(road: TrackLayout) -> void:
	_nervous -= THINK
	_calm -= THINK
	_tail_rest -= THINK
	_slip_left -= THINK
	for who: Ship in _angry.keys():
		_angry[who] -= THINK
		if _angry[who] <= 0.0 or not who.alive:
			_angry.erase(who)
	if _last_place > 0 and ship.place > _last_place:
		_passed()
	_look_back(road)
	_overdoes -= THINK
	if _slip_left <= 0.0:
		_slip = ""
		var a_minute: float = lerpf(2.8, 0.2, traits.steady) * _race.level.slips
		if ship.energy < ship.stats.max_energy * 0.45:
			# Close to dying, all but the daring take more care.
			a_minute *= lerpf(0.15, 0.8, traits.nerve)
		if _nervous > 0.0:
			a_minute *= 2.0
		# With somebody right behind, things go wrong more easily. Alone they drive well.
		a_minute *= CHASED + cracks() * PRESSED * clampf((_chased - HOLDS_OUT) / CRACKS_IN, 0.0, 1.0) if _chased > 0.0 else ALONE
		if ship.lap >= 1:
			_slips_in -= a_minute / 60.0 * THINK
		if _slips_in <= 0.0:
			_slips_in = randf_range(SLIPS_AFTER.x, SLIPS_AFTER.y)
			_slip_due = true
		if _overdoes > 0.0 and ship.energy < ship.stats.max_energy * OVERDONE:
			_slip_due = true
		if _slip_due and _corner_comes(road):
			_slip_due = false
			_slip = "late" if _overdoes > 0.0 else _what_goes_wrong()
			_slip_left = GREEDY_FOR if _slip == "greedy" else randf_range(1.6, 2.2)
			_slip_from = ship.velocity.x
			if _slip == "wide":
				_slip_x = -signf(_bend_ahead(road)) * randf_range(TOO_WIDE.x, TOO_WIDE.y)
		elif randf() < traits.daydream / 60.0 * THINK and ship.lap > 1:
			_slip = "dreaming"
			_slip_left = randf_range(0.8, 2.0)
	_wander_left -= THINK
	if green > 0.0 and _wander_left <= 0.0:
		_tardy = GREEN_LATE * green * randf_range(GREEN_LATE_BY.x, GREEN_LATE_BY.y)
	if road.piece_at(ship.s).get("type", "") in ODD:
		_wander_left = minf(_wander_left, FIDGET_EVERY.y)
		if _wander_left <= 0.0:
			_wander_left = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
			if randf() < lerpf(FIDGETS.x, FIDGETS.y, traits.steady):
				_wander = randfn(0.0, lerpf(FIDGET_BY.x, FIDGET_BY.y, _skill))
	elif _wander_left <= 0.0:
		_wander_left = randf_range(1.0, 3.0)
		_wander = randf_range(-20.0, 20.0) if traits.wild > 0.0 else randfn(0.0, lerpf(6.0, 1.0, _skill))


## Which mistake it makes.
func _what_goes_wrong() -> String:
	var odds := {}
	for what: String in SLIPS:
		odds[what] = lerpf(SLIPS[what].x, SLIPS[what].y, traits.nerve)
	if not ship.boost_ready or ship.energy < ship.stats.max_energy * HURT:
		odds.erase("greedy")
	var draw: float = randf() * odds.values().reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	for what: String in odds:
		draw -= odds[what]
		if draw <= 0.0:
			return what
	return "early"


## The way the corner that is about to start bends (1/radius).
func _bend_ahead(road: TrackLayout) -> float:
	var most := 0.0
	for i in 8:
		var bend := road.turn_curve(ship.s + ship.velocity.x * road.big * (0.6 + i * 0.15)) * road.big
		if absf(bend) > absf(most):
			most = bend
	return most


## Whether a corner is about to start. One without a wall is nothing anybody gets wrong: they
## know what it costs.
func _corner_comes(road: TrackLayout) -> bool:
	var v := maxf(ship.velocity.x, 1.0)
	var there := ship.s + v * ship.layout.big * 0.7
	if _only_bends:
		return not ship.airborne and absf(road.turn_curve(ship.s) * road.big) < SLIGHT and absf(_bend_ahead(road)) > SLIGHT and not road.open_at(there)
	return not ship.airborne and not _line.in_corner(road, ship.s) and _line.in_corner(road, there) and not road.open_at(there)


func _passed() -> void:
	if traits.rattled > 0.0:
		_nervous = maxf(_nervous, traits.rattled)
	if traits.hates_passing > 0.0:
		for other in _near:
			if other.gap > 0.0 and other.gap < 40.0 and _dislikes(other.ship):
				_angry[other.ship] = traits.hates_passing


## Another ship and this one have hit each other, at `impact` m/s. `went_in` if it
## was this one that went into the other, and `rammed` if it was the other way round.
func bumped(other: Ship, impact: float, went_in: bool, rammed := false) -> void:
	if rammed and impact > FEUD_FROM and other.pilot == null:
		_rams[other] = _rams.get(other, 0) + 1
		if _rams[other] >= FEUD_AFTER and traits.cold <= 0.0:
			_feuds[other] = true
	_nervous = maxf(_nervous, traits.shaken)
	# A hit throws it off for a moment: until that passes it neither steers back to
	# its line nor pushes on. Whoever went in was ready for it.
	var daze: float = clampf(0.2 + impact * 0.04, 0.25, 0.8) * lerpf(1.4, 0.7, traits.steady) * sqrt(_race.level.slips)
	_dazed = maxf(_dazed, daze * (0.5 if went_in or other == _foe else 1.0))
	if other == _foe:
		# That was on purpose.
		_hit_before[other] = true
		_foe = null
		_calm = randf_range(3.0, 8.0)
		return
	if traits.respect > 0.0 and _hit_before.has(other):
		_spared[other] = true
		_angry.erase(other)
	elif traits.grudge > 0.0 and _dislikes(other):
		_angry[other] = traits.grudge


## How hard it tries right now, which shows in the corners. The throttle is always down.
func _will() -> float:
	var will := _skill
	if ship.lap <= 1:
		will += traits.start
	elif ship.lap >= Racers.LAPS:
		will += traits.finish
	_crowd = 0
	for other in _near:
		if _has_feud(other.ship):
			will += FEUD_WILL
		if absf(other.gap) < 45.0:
			_crowd += 1
			if traits.cares > 0.0 and other.ship.energy < other.ship.stats.max_energy * 0.2:
				will -= traits.cares
	if _crowd >= 3:
		will += traits.crowd
	will += traits.ahead if ship.place <= 3 else traits.behind
	if traits.unseen < 0.0 and absf(_race.player.raced() - ship.raced()) > 200.0 * ship.layout.big:
		will += traits.unseen
	if _nervous > 0.0:
		will -= 0.12
	if _slip == "dreaming":
		will -= DREAMING
	return will - _race.ease(ship) * EASED


func _line_x(road: TrackLayout, v: float) -> float:
	var fork := _line.fork_at(road, ship.s)
	if fork != _fork:
		_fork = fork
		if fork >= 0 and not road.parent and ship.s < _race.lap.seg_start[fork]:
			_way = _line.pick_way(fork)
	if fork >= 0:
		return _line.fork_x(fork, road.way if road.parent else mini(_way, _race.lap.splits[fork].size() - 1))
	if ship.energy < ship.stats.max_energy * lerpf(0.7, 0.97, _commit) and _overdoes <= 0.0:
		var far := (LINES_UP.y if ship.energy < ship.stats.max_energy * HURT else LINES_UP.x) * _sight
		var seconds := 0.3
		while seconds <= far:
			var strip := road.recharge_side(ship.s + v * ship.layout.big * seconds)
			if strip:
				return strip * STRIP_X
			seconds += 0.35
	var x := _my_line(road, ship.s + v * ship.layout.big * 0.2) + _wander
	if _gives_way > 0.0:
		x += GIVES_WAY_BY * (1.0 if x > _chaser_x else -1.0)
	return x


# --- Everybody else ---

## Nobody goes for a ship that has finished: nothing can happen to it any more.
func _dislikes(other: Ship) -> bool:
	return other.alive and not other.finished and not _spared.has(other) and other.racer not in traits.friends


## Whether the two can't stand each other: from before, or since a player rammed it twice.
func _has_feud(other: Ship) -> bool:
	return _feuds.has(other) or other.racer in traits.rivals and other.pilot != null and ship.racer in other.pilot.traits.rivals


func _spot(who: Ship) -> Dictionary:
	for other in _near:
		if other.ship == who:
			return other
	return {}


## Whether it has too little energy left to risk a hit.
func _is_careful() -> bool:
	return ship.energy < ship.stats.max_energy * lerpf(LOOKS_AFTER.x, LOOKS_AFTER.y, clampf(traits.nerve, 0.0, 1.0))


## Looks for somebody to run into, if it is the type.
func _pick_fight(road: TrackLayout) -> void:
	_foe_left -= THINK
	if _foe and (_foe_left <= 0.0 or not _foe.alive or _foe.finished or _spot(_foe).is_empty()):
		_foe = null
		_calm = randf_range(2.0, 5.0)
	if _foe or _calm > 0.0 or _is_careful():
		return
	for other in _near:
		# Nobody kicks somebody who has just been hit.
		if not _dislikes(other.ship) or _race.reels(other.ship):
			continue
		if _keeps_off(other.ship):
			if other.ship != guards and absf(other.gap) < _long(other.ship) * 1.5 and absf(other.x - ship.x) < 14.0 and randf() < 2.0 * THINK:
				_foe = other.ship
				_foe_left = 1.6
				return
			continue
		if _angry.has(other.ship) and absf(other.gap) < 60.0:
			_foe = other.ship
			_foe_left = 5.0
			return
		if absf(other.gap) > _long(other.ship) * 1.3 or absf(other.x - ship.x) > 14.0:
			continue
		var keen: float = traits.push if traits.push >= RAMS else 0.0
		keen *= _race.known(other.ship)
		if _has_feud(other.ship):
			# The polite ones only don't let them past.
			keen += FEUD if traits.push > 0.0 else 0.0
		elif other.ship.racer in traits.rivals:
			keen += 0.3
		if other.ship.energy < other.ship.stats.max_energy * 0.35:
			keen += traits.finisher
		if traits.edges_only > 0.0:
			keen *= 2.0 if road.open_at(ship.s) else 0.4
		if ship.lap <= 1:
			keen *= FIRST_LAP
		if randf() < keen * 0.7 * THINK:
			_foe = other.ship
			_foe_left = 1.6
			return


## With a deal on it leaves the other one alone, and goes for whoever gets close to them.
func _keeps_off(other: Ship) -> bool:
	if guards == null:
		return false
	if _race.clock > guards_until or not guards.alive or guards.finished:
		guards = null
		return false
	return other == guards or absf(other.raced() - guards.raced()) < 60.0 * ship.layout.big


## How far the middles of this ship and another one are apart when they touch, side by side and
## one behind the other (m).
func _wide(other: Ship) -> float:
	return ship.half_wide + other.half_wide


func _long(other: Ship) -> float:
	return ((ship.long + other.long) * 0.5 + absf(ship.middle - other.middle)) / ship.layout.big


## Pulls up beside the other one, then goes sideways into them. From a little
## ahead that hurts them more (see Racers.AHEAD_BONUS), so the cool-headed hold off
## until they are, for as long as there is time.
func _attack() -> float:
	var there := _spot(_foe)
	var ahead: bool = there.gap < -Racers.AHEAD_BY / ship.layout.big
	if absf(there.gap) < _long(_foe) * 0.8 and (ahead or _foe_left < 0.8 or traits.steady < 0.5):
		_quick = true
		return there.x
	return there.x + (_wide(_foe) + 1.5) * (1.0 if ship.x > there.x else -1.0)


## Some sit behind a ship for a while before they pass it. A hunter picks one and
## stays there until the last lap.
func _follow(want: float) -> float:
	var last := ship.lap >= Racers.LAPS
	if traits.hunts > 0.0 and _prey == null and ship.lap >= 1:
		for other in _near:
			if other.gap > 0.0:
				_prey = other.ship
	if (traits.hunts > 0.0 or traits.studies > 0.0) and last:
		return want
	var follows: Ship = null
	if traits.hunts > 0.0:
		follows = _prey if _prey and _prey.alive else null
	elif traits.tail > 0.0 or traits.studies > 0.0:
		if _tail_left > 0.0:
			_tail_left -= THINK
			follows = _prey
			if _tail_left <= 0.0:
				_tail_rest = randf_range(8.0, 16.0)
		elif _tail_rest <= 0.0:
			for other in _near:
				if other.gap > 8.0 and other.gap < 45.0:
					_prey = other.ship
					_tail_left = randf_range(4.0, 9.0) * (traits.tail + traits.studies)
	if follows == null:
		return want
	var there := _spot(follows)
	if there.is_empty() or there.gap < 0.0:
		return want
	if there.gap < 26.0:
		_match = maxf(follows.velocity.x + (there.gap - 18.0) * 0.6, 30.0)
	return there.x if there.gap < 60.0 else want


## On a straight, those who know what they do get into the wake of a ship not far ahead,
## and leave it for the way past in _lane(), once they are close.
func _tuck_in(want: float, road: TrackLayout, v: float) -> float:
	if _fork >= 0 or _line.in_corner(road, ship.s) or _line.in_corner(road, ship.s + v * ship.layout.big * 0.8):
		return want
	if ship.feel == "sand" and road.ground_at(ship.s + v * ship.layout.big * 0.3) > 0.5:
		# There is only dust to get there.
		return want
	for other in _near:
		if other.gap > _long(other.ship) * 2.5 and other.gap < ship.stats.tow_far and absf(other.x - want) < 10.0 and other.ship.velocity.x > v - 12.0:
			return lerpf(want, other.x, _commit)
	return want


## Moves over in front of whoever comes up from behind.
func _cover(want: float) -> float:
	if traits.block <= 0.0 and _feuds.is_empty() and traits.rivals.is_empty():
		return want
	_cover_wait -= THINK
	if _cover_wait > 0.0:
		return _cover_x if _cover_x != INF else want
	_cover_wait = randf_range(0.35, 0.8)
	_cover_x = INF
	for other in _near:
		var near := -8.0 if traits.trap > 0.0 else -10.0
		var far := -24.0 if traits.trap > 0.0 else -75.0
		var blocks: float = maxf(traits.block, 0.8 if _has_feud(other.ship) else 0.0)
		if blocks > 0.0 and other.gap < near and other.gap > far and other.ship.velocity.x > ship.velocity.x - 3.0 and _dislikes(other.ship) and other.ship != guards and randf() < _race.known(other.ship):
			_cover_x = clampf(lerpf(want, other.x, minf(blocks, 1.0)), -_edge, _edge)
			break
	return _cover_x if _cover_x != INF else want


## The nearest way past everybody to where it wants to be. If there is none it
## stays behind.
func _lane(want: float, v: float) -> float:
	want = clampf(want, -_edge, _edge)
	if traits.stubborn > 0.0:
		return want
	var more: float = maxf(traits.room, 0.4) + (2.0 if _nervous > 0.0 else MORE_ROOM if _is_careful() else 0.0)
	if traits.push < RAMS:
		more += KEEPS_OFF + (FIRST_ROOM if ship.lap <= 1 else 0.0)
	var from := -_edge
	var to := _edge
	var taken: Array[Vector2] = []
	var slowest := INF
	for other in _near:
		var long := _long(other.ship)
		if other.gap < -long * 1.2 or not other.ship.alive:
			continue
		var reels := _race.reels(other.ship)
		var room := _wide(other.ship) + more + (REELING_ROOM if reels else 0.0)
		if other.gap < long * 1.3:
			# Right beside it, so there is no crossing over.
			if other.x > ship.x:
				to = minf(to, other.x - room)
			else:
				from = maxf(from, other.x + room)
			continue
		var closing: float = v - other.ship.velocity.x
		if other.gap < long * 2.5 or closing > 0.0 and (other.gap - long) / closing < (ROUND + closing / ROUND_BY + (REELING_SOON if reels else 0.0)) * _sight:
			taken.append(Vector2(other.x - room, other.x + room))
			if absf(other.x - ship.x) < _wide(other.ship) + 0.5:
				slowest = minf(slowest, other.ship.velocity.x)
	if from > to:
		# Squeezed from both sides.
		return (from + to) * 0.5
	want = clampf(want, from, to)
	var spots: Array[float] = [want]
	for block in taken:
		spots.append(block.x)
		spots.append(block.y)
	var best := INF
	var cost := INF
	for spot in spots:
		if spot < from or spot > to:
			continue
		if taken.any(func(block: Vector2) -> bool: return spot > block.x + 0.01 and spot < block.y - 0.01):
			continue
		var price := absf(spot - want) + absf(spot - ship.x) * 0.6
		if price < cost:
			cost = price
			best = spot
	if best == INF:
		_match = slowest
		return clampf(ship.x, from, to)
	if slowest < INF:
		_quick = v - slowest > 25.0
	return best


## Past what lies on the road, on the side that is nearer to where it is and wants to be.
func _dodge(want: float, v: float) -> float:
	var skill := clampf(_skill, 0.0, 1.0)
	var taken: Array[Vector2] = []
	var soon := INF
	for block in _race.hazards.ahead_of(ship, v, lerpf(LOOKS_OUT.x, LOOKS_OUT.y, skill) * _sight):
		if not _seen.has(block.id):
			_seen[block.id] = randf() < lerpf(SPOTS.x, SPOTS.y, skill)
		if not _seen[block.id]:
			continue
		taken.append(Vector2(block.from - ship.half_wide - 1.5, block.to + ship.half_wide + 1.5))
		if ship.x > taken[-1].x and ship.x < taken[-1].y:
			soon = minf(soon, block.gap / v)
	if taken.is_empty():
		return want
	var spots: Array[float] = [clampf(want, -_edge, _edge)]
	for block in taken:
		spots.append(block.x)
		spots.append(block.y)
	var best := want
	var cost := INF
	for spot in spots:
		if absf(spot) > maxf(_edge, 25.0) or taken.any(func(block: Vector2) -> bool: return spot > block.x + 0.01 and spot < block.y - 0.01):
			continue
		var price := absf(spot - want) * 0.5 + absf(spot - ship.x)
		if price < cost:
			cost = price
			best = spot
	_quick = _quick or soon < 1.2
	_boost = _boost and soon == INF
	return best


## The speed to keep to for a slower ship right in front that it would be on too soon
## to still steer round it, or INF. Not where lifting
## could drop it short on a jump, and not for the one who moves for nobody.
func _in_front(road: TrackLayout, v: float) -> float:
	if traits.stubborn > 0.0 or ship.airborne or road.piece_at(ship.s + v * ship.layout.big * 0.8).get("type", "") == "jump":
		return INF
	for other in _near:
		var closing: float = v - other.ship.velocity.x
		if other.gap > 0.0 and closing > 0.0 and absf(other.x - ship.x) < _wide(other.ship) + 0.5 and (other.gap - _long(other.ship)) / closing < LIFTS + closing / LIFTS_BY + (REELING_SOON if _race.reels(other.ship) else 0.0):
			_brakes_hard = closing * closing / ship.stats.brake_force > other.gap - _long(other.ship)
			return maxf(other.ship.velocity.x, 10.0)
	return INF


## The speed to keep to so that somebody on the other road of a flat crossing is through there
## first, or INF. Whoever would get there later lifts a bit. For a player, who can't look over
## while racing, they also do it when they would be there only just before them.
func _across(road: TrackLayout, v: float) -> float:
	if traits.looks_across <= 0.0 or road.flats.is_empty() or road != _race.lap or ship.airborne:
		return INF
	var skill := clampf(_skill, 0.0, 1.0)
	var keep := INF
	for flat in road.flats:
		for mine: bool in [true, false]:
			var here: float = flat.a if mine else flat.b
			var there: float = flat.b if mine else flat.a
			var turn: float = flat.turn if mine else -flat.turn
			var left := wrapf(here - ship.s, -road.length * 0.5, road.length * 0.5)
			if left <= 0.0 or left / (v * road.big) > lerpf(LOOKS_ACROSS.x, LOOKS_ACROSS.y, skill) * _sight:
				continue
			if _crossing != Vector2(here, ship.lap):
				_crossing = Vector2(here, ship.lap)
				_looks_across = randf() < lerpf(SPOTS.x, SPOTS.y, skill) and _slip != "dreaming" and _slip != "asleep"
				_across_off = randfn(0.0, lerpf(MISJUDGES.x, MISJUDGES.y, skill))
				_across_from = v
			if not _looks_across:
				continue
			for other in _race.order:
				if other == ship or not other.alive or other.layout != road or other.velocity.x < 20.0:
					continue
				var to := wrapf(there - other.s, -road.length * 0.5, road.length * 0.5)
				if to <= 0.0:
					continue
				# Where their two lines meet, as both are somewhere across their road.
				var along := (ship.x * cos(turn) - other.x) / sin(turn)
				var theirs := (to + ship.x * sin(turn) + along * cos(turn)) / (other.velocity.x * road.big) + _across_off
				var behind := (left + along) / (v * road.big) - theirs
				var person := other.pilot == null or other == _race.player
				if behind < CROSS_GAP and behind > (-CROSS_GAP * 0.6 if person else 0.0):
					keep = minf(keep, (left + along) / (maxf(theirs, 0.0) + CROSS_GAP) / road.big)
	return maxf(keep, _across_from * CROSS_LEAST)


func _wants_boost(road: TrackLayout, v: float) -> bool:
	if not ship.boost_ready:
		return false
	var left := ship.energy / ship.stats.max_energy
	if _hurries:
		return true
	if _overdoes > 0.0:
		return left > 0.02
	if _slip == "greedy":
		return left > GREEDY_UNTIL
	if _slip == "early" or _slip == "wide":
		return false
	if _nervous > 0.0 or _match < INF:
		return false
	# Not into a corner that it would have to brake for.
	if _most(road, ship.s + v * ship.layout.big * 1.2) < v + 35.0:
		return false
	if traits.all_in > 0.0:
		if _boost:
			_spent = left < 0.05
			return not _spent
		return not _spent and ship.lap >= _big_lap and left > 0.9
	if ship.lap < traits.boost_from:
		return false
	# Energy is also what a hit costs, so only somebody with clear road spends deep.
	var saves: float = _race.level.saves if _crowd == 0 else 1.0
	var keep: float = traits.keep * saves * (0.5 if ship.lap >= Racers.LAPS else 1.0)
	keep += GREEN_KEEPS * green
	return left > (keep if _boost else keep + 0.2 * saves)
