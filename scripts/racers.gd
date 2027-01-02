class_name Racers
extends Node3D
## Everybody in a race: puts them on the grid, keeps count of who is where, and
## has them bump into each other. The other 31 are children of this.

signal over(ship: Ship)
## The player and another ship hit each other, and whether the player went into them.
signal touched(who: Ship, impact: float, by_player: bool)
## The player's hit was the last one for somebody.
signal finished_off(who: Ship)
## On the road again after a wreck.
signal came_back(ship: Ship)

const LAPS := 3
## Ships on a full grid.
const PLACES := 32
## How many wrecks it takes until a ship is out, in Arcade and online. In the career it is one.
const LIVES := 3
## Seconds after a wreck until the ship is back on the road.
const BACK_IN := 2.5
## Seconds from the grid to GO.
const COUNTDOWN := 3.5
## Where the player starts: the middle of the grid.
const PLAYER_PLACE := 16
## How much luck is in the grid of a single race, next to skill.
const GRID_LUCK := 0.12
## How well the racers drive on each difficulty. The throttle is always down. What is added
## to their skill, the share of the speed a corner allows that they take it at, how much
## of the energy they like to keep they do keep when nobody is close, how often they
## make mistakes, how much less somebody tries who has nobody close behind, and how green
## the last of the field are, 0 to 1 (see Pilot.green).
## Nobody is ever given more speed than their ship has.
const LEVELS := {
	"easy": {skill = -0.45, corners = 0.84, saves = 1.2, slips = 1.5, ease = 0.1, green = 0.0},
	"medium": {skill = -0.2, corners = 0.9, saves = 1.0, slips = 1.0, ease = 0.06, green = 1.0},
	"hard": {skill = 0.3, corners = 1.0, saves = 0.4, slips = 0.5, ease = 0.0, green = 0.0},
}
## The share of the field, from the best one down, in which nobody is green.
const SEASONED := 0.3
## Metres of clear road behind it from where a racer starts to look after the ship, and where it
## does so the most. Who that is behind makes no difference.
const EASE_FROM := 150.0
const EASE_FULL := 900.0
## By how much of that the timid do it, and the daring, and how much more those who like a show.
const EASES := Vector2(1.3, 0.4)
const EASES_FOR_SHOW := 0.5
## How hard a ship has to be hit to reel, in m/s, by another one and by a wall, and for how many
## seconds the others leave it alone then.
const REELS_FROM := 4.0
const REELS_FROM_WALL := 20.0
const REELS := 4.0
## In the career: how much the others care about a player nobody knows, and about a famous one.
const CARES := Vector2(0.25, 1.5)
## How often somebody up front pushes far too hard, and when: in laps.
const OVERDOES := 0.25
const OVERDOES_ON := Vector2(1.35, 2.75)
## What the 36 tracks ask for on average and how far they are apart: degrees of bends in 1000 m,
## jumps, the share without walls, and the share of long straights.
const ASKS := {"bends": Vector2(101.8, 18.3), "jumps": Vector2(0.94, 0.62), "edges": Vector2(0.135, 0.108), "straights": Vector2(0.194, 0.083)}
const LONG_STRAIGHT := 500.0
## How much less a hit with another ship costs the player than it costs that ship:
## in speed, in energy and in how far it is shoved.
const PLAYER_EDGE := 0.15
## The share of the speed two ships come together with that one of them has to
## bring for it to count as ramming the other.
const RAMMED_FROM := 0.65
## A ship that is rammed from the side takes this much more damage than the hit
## would do by itself.
const RAM_BONUS := 0.5
## And this much more again if the one that rammed it was ahead of it.
const AHEAD_BONUS := 0.5
## How far ahead, in metres, that one's middle has to be for that.
const AHEAD_BY := Ship.LENGTH * 0.2
## A ship that is run into from behind takes this much more damage.
const REAR_BONUS := 0.5
## Unless it braked for nothing right in front of the other one. Then it takes this
## much more, and the one that ran into it this much less.
const BRAKE_CHECK_BONUS := 1.0
const BRAKE_CHECK_RELIEF := 0.5
## It is also knocked aside, in m/s, and the one that ran into it loses this much less
## speed. For so many seconds the two can't hit each other again, or the one behind would
## be held up all the same.
const BRAKE_CHECK_ASIDE := 46.0
const BRAKE_CHECK_SPARED := 0.2
const BRAKE_CHECK_AGAIN := 0.5
## Letting go of the brakes right before the hit is still a brake check for so many seconds.
const BRAKE_CHECK_LASTS := 0.5
## Running into somebody's thrusters on boost is a ram. It costs the one behind this much
## less speed than running into them without, and nudges the one in front aside, in m/s.
const BOOST_RAM_SPARED := 0.6
const BOOST_RAM_ASIDE := 24.0
## Braking is for nothing below this share of the speed the road ahead allows.
const NO_NEED := 0.8
## At a crossing: how much of the speed two ships come together with is passed on, the
## most it pushes one to the side, in m/s, and the seconds until they can hit again.
const CROSS_PUSH := 0.5
const CROSS_ASIDE := 32.0
const CROSS_AGAIN := 1.0
## Shares of flat-out speed from which a ship drags air along, and does so fully.
const WAKE_FROM := 0.5
const WAKE_FULL := 0.9
## Ticks between two looks at who is in whose wake. The ships take turns.
const TOW_EVERY := 4
## Metres from the camera, with a field of view of 90 degrees, from where nobody can see whether
## the flames of a ship flicker at every step.
const FAR_AWAY := 300.0
## The share of its length that counts when a ship touches another one.
const LONG := 0.95
const HEIGHT := 2.2

## Whether the next race is against the others.
static var wanted := false
## Who is in the next race, and their ships by id where those are made already, see make_ahead().
static var _field: Array[String] = []
static var _ahead := {}
## Their way around it, if the map was there already.
static var _line_ahead: RaceLine
const AT_ONCE := 4
## Without them, whether the time trial is three laps driven like a race, and not laps
## without end for the best one.
static var three_laps := false

var level: Dictionary = LEVELS[Settings.of("difficulty")]
## By ship: how green whoever flies it is in this race, 0 to 1. Who isn't in here isn't.
var greens := {}
var player: Ship
## What can go wrong on the road, or null: only in races.
var hazards: Hazards
## The player's own face, looked up once for each race.
var _player_face: Texture2D
var _player_name := ""
var lap: TrackLayout
## What the weather is like, for those who care.
var weather := "clear"
## Everybody, first to last. Those who are out come after all the others.
var order: Array[Ship] = []
## The grid of the next start, once, if somebody has already shown it. Empty for a new draw.
var next_grid: Array[Ship] = []
## Seconds since the start.
var clock := 0.0
## By ship: when it finished, or how far it got before it was out.
var times := {}
var outs := {}
## By ship: how many lives it has left, once it has lost one, and when it is back after that.
var lives := {}
var _waits := {}
## By ship: its quickest lap from line to line, and when it began the one under way.
var quickest := {}
var _lap_from := {}
## How many the player's own hits have finished off.
var taken_out := 0
var running := false
## The same ships in the order they are around the lap, whatever lap they are on.
var _ring: Array[Ship] = []
var _line: RaceLine
var _sort_wait := 0.0
## Seconds on the clock when two ships last met on a crossing.
var _crossed := {}
## The same for brake checks and boosted rams: the one behind and the one in front.
var _checked := {}
## By ship: when it last braked for nothing.
var _braked := {}
var _ticking := 0.0
var _tow_turn := 0
## By ship: when it was where.
var _paces := {}
## By ship: its racing number.
var numbers := {}
## By ship: until when it reels from a hit, on the clock.
var _reels := {}
## How much the others care about the player.
var _cares := 1.0
## When somebody pushes too hard, in laps of the leader, or INF.
var _overdoes_at := INF
static var _asks := {}


## Makes the others. Whoever's ship the player flies stays out of it, and so does
## everybody there is no room for: others in every race, and in the career as it says there.
func set_up(player_ship: Ship, road: TrackLayout, ground: Callable) -> void:
	player = player_ship
	lap = road
	_line = _line_ahead if _line_ahead and _line_ahead.is_on(road) else RaceLine.new(road)
	_line_ahead = null
	for id in _draw_field():
		var ship := _take_ahead(id)
		ship.layout = road
		ship.ground = ground
		ship.pilot = Pilot.new(ship, _line, self, Pilot.file().ships.get(id, {}))
		add_child(ship)
	drop_ahead()
	_watch()


## Who is in the next race.
static func _draw_field() -> Array[String]:
	if _ahead:
		return _field
	var ids: Array = Fleet.racers()
	var out: Array = Career.race.out if Career.racing() else [ShipBuild.flying()]
	ids = ids.filter(func(id: String) -> bool: return not id in out)
	ids.shuffle()
	ids = ids.slice(0, PLACES - 1)
	if Career.racing() and Career.race.kind == "duel":
		ids = [Career.race.racer]
	_field.assign(ids)
	return _field


## Makes the ships of the next race while the screen is black, a few in each picture. All of them at
## once would stop the picture for 150 ms. They wait in `holder`, unseen. `road` is null if the map
## isn't ready.
static func make_ahead(holder: Node, road: TrackLayout) -> void:
	drop_ahead()
	if road:
		_line_ahead = RaceLine.new(road)
		await holder.get_tree().process_frame
	var made := {}
	for id in _draw_field():
		var ship := _make(id)
		ship.visible = false
		ship.process_mode = Node.PROCESS_MODE_DISABLED
		holder.add_child(ship)
		Portraits.of(id)
		made[id] = ship
		if made.size() % AT_ONCE == 0:
			await holder.get_tree().process_frame
	_ahead = made


static func _make(id: String) -> Ship:
	var ship := Ship.new()
	ship.racer = id
	ship.look = {"ship": id, "name": Fleet.all()[id].name}
	ship.is_rival = true
	return ship


static func _take_ahead(id: String) -> Ship:
	if not _ahead.has(id):
		return _make(id)
	var ship: Ship = _ahead[id]
	_ahead.erase(id)
	ship.get_parent().remove_child(ship)
	ship.visible = true
	ship.process_mode = Node.PROCESS_MODE_INHERIT
	return ship


## For when the race isn't coming after all.
static func drop_ahead() -> void:
	for ship: Ship in _ahead.values():
		ship.queue_free()
	_ahead = {}
	_line_ahead = null


## The racing numbers of the racers, by id: from 1 on in the order of the garage. Whoever would
## have one that a player took gets the next one, and so does everybody after them. Who of
## them is in a race makes no difference.
static func numbers_beside(taken: Array) -> Dictionary:
	var found := {}
	var next := 1
	for id: String in Fleet.all():
		while next in taken:
			next += 1
		found[id] = next
		next += 1
	return found


## The players in this race and the racing numbers they picked.
func _picked_numbers() -> Dictionary:
	return {player: ShipBuild.number()}


func _give_numbers() -> void:
	numbers = _picked_numbers()
	var taken := []
	for ship: Ship in numbers:
		# Of two players with the same one, the later gets the next that is free.
		while numbers[ship] in taken:
			numbers[ship] = (numbers[ship] + 1) % ShipBuild.NUMBERS
		taken.append(numbers[ship])
	var theirs := numbers_beside(taken)
	for ship in everybody():
		if not numbers.has(ship):
			numbers[ship] = theirs.get(ship.racer, 0)


## Keeps track of what happens to everybody.
func _watch() -> void:
	_give_numbers()
	for ship in everybody():
		ship.lap_line_crossed.connect(_on_lap.bind(ship))
		ship.died.connect(func(_speed: Vector3) -> void: _lose(ship))
		ship.hit_wall.connect(func(strength: float) -> void:
			if strength > REELS_FROM_WALL:
				_reels[ship] = clock + REELS)
		# Every face is fetched now, so that none has to be in the middle of the race.
		portrait_of(ship)


func everybody() -> Array[Ship]:
	var all: Array[Ship] = [player]
	all.assign(all + get_children().filter(func(child: Node) -> bool: return child is Ship))
	return all


## Everybody to the grid. The better ones tend to start further up.
func line_up() -> void:
	# It may have been changed since the last start.
	level = LEVELS[Settings.of("difficulty")]
	if next_grid:
		var given := next_grid
		next_grid = []
		_to_grid(given)
		return
	var others := everybody()
	if Career.racing() and Career.race.get("grid", []):
		# In a cup whoever came in first in the last race starts last.
		var by_id := {}
		for ship in others:
			by_id[Career.YOU if ship == player else ship.racer] = ship
		var given: Array[Ship] = []
		given.assign(turned(Career.race.grid, by_id.keys()).map(func(id: String) -> Ship: return by_id[id]))
		_to_grid(given)
		return
	others.erase(player)
	var chance := {}
	for ship in others:
		chance[ship] = ship.pilot.traits.skill + randfn(0.0, GRID_LUCK)
	others.sort_custom(func(a: Ship, b: Ship) -> bool: return chance[a] > chance[b])
	others.insert(mini(PLAYER_PLACE - 1, others.size()), player)
	_to_grid(others)


## The grid for the race after one that ended like `last`, first to last: the other way round.
## Those who weren't in it come into the middle, in the order they are in.
static func turned(last: Array, going: Array) -> Array:
	var grid := last.filter(func(id: Variant) -> bool: return id in going)
	grid.reverse()
	var fresh := going.filter(func(id: Variant) -> bool: return not id in last)
	var middle := grid.size() / 2
	return grid.slice(0, middle) + fresh + grid.slice(middle)


## Clears the last race and puts the ships in their places, first to last.
func _to_grid(ships: Array[Ship]) -> void:
	running = false
	clock = 0.0
	times.clear()
	outs.clear()
	lives.clear()
	_waits.clear()
	quickest.clear()
	_lap_from.clear()
	taken_out = 0
	_paces.clear()
	_braked.clear()
	_reels.clear()
	_cares = lerpf(CARES.x, CARES.y, clampf(Announcers.fame_of(Career.YOU) / Announcers.FAMOUS, 0.0, 1.0)) if Career.racing() and Career.race.kind != "duel" else 1.0
	_overdoes_at = randf_range(OVERDOES_ON.x, OVERDOES_ON.y) if randf() < OVERDOES else INF
	greens.clear()
	order = ships
	_ring = ships.duplicate()
	player.pilot = null
	for i in order.size():
		var ship := order[i]
		var spot := lap.grid_place(i + 1)
		ship.reset(spot.x, spot.y)
		if spot.x < lap.length / 2.0:
			# This grid is past the start line, so the first lap has begun.
			ship.lap = 1
		ship.place = i + 1
		ship.held = true
		ship.set_physics_process(true)
		ship.reset_physics_interpolation()
		if ship.pilot:
			ship.pilot.get_ready()
	_find_green()


## From the seasoned ones on down to the last of the field, each racer is a little greener than
## the one before. Who that is goes by how good each is on this track today, and never is it the
## champion.
func _find_green() -> void:
	if level.green <= 0.0:
		return
	var skill := {}
	for ship in order:
		var habits: Dictionary = Pilot.file().ships.get(ship.racer, {}).get("habits", {})
		if ship.racer and not habits.has("cold"):
			# Online somebody else may fly it. Should they leave, it goes on about as green as it was.
			skill[ship] = ship.pilot._skill if ship.pilot else habits.get("skill", Pilot.PLAIN.skill)
	var best_first := skill.keys()
	best_first.sort_custom(func(a: Ship, b: Ship) -> bool: return skill[a] > skill[b])
	for i in best_first.size():
		var ship: Ship = best_first[i]
		greens[ship] = level.green * clampf(inverse_lerp(SEASONED, 1.0, i / maxf(best_first.size() - 1.0, 1.0)), 0.0, 1.0)
		if ship.pilot:
			ship.pilot.green = greens[ship]


func go() -> void:
	running = true
	for ship in order:
		ship.held = false


func _physics_process(delta: float) -> void:
	if order.is_empty():
		return
	if running:
		clock += delta
		_bring_back()
		_time(delta)
	# The ships' own seconds, like all they do to each other.
	_ticking += delta * Ship.RUSH
	_circle()
	_note_brakes()
	_bump()
	_cross()
	_draft(delta * Ship.RUSH)
	_sort_wait -= delta
	if _sort_wait <= 0.0:
		_sort_wait = 0.1
		_rank()
		if running and order[0].raced() > _overdoes_at * lap.length:
			_overdoes_at = INF
			_overdo()


# --- Who is where ---

## Those in here only move after this, so where they are is from a tick ago.
func _time(delta: float) -> void:
	for ship in order:
		if ship.alive:
			var pace: Pace = _paces.get(ship)
			if not pace:
				pace = Pace.new()
				_paces[ship] = pace
			pace.note(ship.raced(), clock - delta if ship.get_parent() == self else clock)


## Seconds one ship was behind another one at the end of a lap. NAN when nobody can say.
func behind_at(ship: Ship, other: Ship, after: int) -> float:
	if not _paces.has(ship) or not _paces.has(other):
		return NAN
	# The last mark before the line, as nobody is timed beyond the last one.
	var at := after * lap.length - Pace.STEP * 2.0
	return _paces[ship].when(at) - _paces[other].when(at)


## Seconds the player is behind this ship, below 0 if ahead of it. NAN when nobody can say.
func gap_to(other: Ship) -> float:
	if not running or other == player or outs.has(player) or outs.has(other) or not _paces.has(player) or not _paces.has(other):
		return NAN
	if other.place < player.place:
		return maxf(clock - _paces[other].when(player.raced()), 0.0)
	return -maxf(clock - _paces[player].when(other.raced()), 0.0)


func _rank() -> void:
	var worth := {}
	for ship in order:
		if times.has(ship):
			worth[ship] = 1e9 - times[ship]
		elif outs.has(ship):
			worth[ship] = -1e9 + outs[ship]
		else:
			worth[ship] = ship.raced()
	order.sort_custom(func(a: Ship, b: Ship) -> bool: return worth[a] > worth[b])
	for i in order.size():
		order[i].place = i + 1


func _on_lap(ship: Ship) -> void:
	if not times.has(ship):
		if _lap_from.has(ship):
			quickest[ship] = minf(quickest.get(ship, INF), clock - _lap_from[ship])
		_lap_from[ship] = clock
	if ship.lap <= LAPS or times.has(ship):
		return
	times[ship] = clock
	ship.finished = true
	_rank()
	over.emit(ship)


## A wreck costs a life, and with none left the ship is out.
func _lose(ship: Ship) -> void:
	if times.has(ship):
		# It is home, whatever happens to it after that.
		return
	lives[ship] = lives_of(ship) - 1
	if lives[ship] > 0:
		_waits[ship] = clock + BACK_IN
	else:
		_on_out(ship)


## How many a ship has left.
func lives_of(ship: Ship) -> int:
	return lives.get(ship, 1 if Career.racing() else LIVES)


## Whether it was wrecked and will be back.
func is_waiting(ship: Ship) -> bool:
	return _waits.has(ship)


func _bring_back() -> void:
	for ship: Ship in _waits.keys():
		if clock >= _waits[ship] and not ship.remote:
			_put_back(ship, hazards.beside_holes(ship.lost_at()) if hazards else ship.lost_at())


func _put_back(ship: Ship, at: float) -> void:
	_waits.erase(ship)
	ship.come_back(at)
	if ship.pilot:
		ship.pilot.get_ready()
	came_back.emit(ship)


## Those who are out are placed by how far they got.
func _on_out(ship: Ship) -> void:
	outs[ship] = ship.raced()
	if ship != player:
		ship.set_physics_process(false)
	_rank()
	over.emit(ship)


## The ship the player raced, also while they look at another one.
func own() -> Ship:
	return player


## The player is done, so somebody else brings the ship home.
func take_over() -> void:
	player.pilot = Pilot.new(player, _line, self, {})
	player.pilot.get_ready()


## The face of whoever flies a ship. The player has their own pilot, whichever ship they took.
func portrait_of(ship: Ship) -> Texture2D:
	if ship != player:
		return Portraits.of(ship.racer)
	if not _player_face:
		_player_face = Portraits.mine()
	return _player_face


## Found out once, as lists ask for it all the time.
func player_name() -> String:
	if _player_name == "":
		_player_name = Net.racing_name()
	return _player_name


## Names what a ship is called in lists.
func name_of(ship: Ship) -> String:
	if ship == player:
		return player_name()
	return _driver_of(ship)


static func _driver_of(ship: Ship) -> String:
	var driver: String = Pilot.file().ships.get(ship.racer, {}).get("driver", "")
	return driver if driver else str(ship.look.name)


## How much a racer holds back. Whoever has nobody close behind has no reason to risk the ship,
## whoever it is that is behind.
func ease(ship: Ship) -> float:
	if ship.finished:
		return 0.1
	var next: Ship = order[ship.place] if ship.place < order.size() else null
	if next == null or outs.has(next) or ship.pilot.traits.cold > 0.0:
		return 0.0
	var much: float = lerpf(EASES.x, EASES.y, ship.pilot.traits.nerve) + (EASES_FOR_SHOW if ship.pilot.traits.flair > 0.0 else 0.0)
	return level.ease * much * smoothstep(EASE_FROM, EASE_FULL, (ship.raced() - next.raced()) / lap.big)


## Whether a ship has just been hit hard and is still gathering itself.
func reels(ship: Ship) -> bool:
	return clock < _reels.get(ship, -INF)


## How much the others care who that is. In the career nobody knows the player at first, and
## later everybody wants to beat them.
func known(ship: Ship) -> float:
	return _cares if ship == player else 1.0


## Some have a good or a bad day in a race of a cup, as skill.
func day_of(ship: Ship) -> float:
	return Career.race.get("days", {}).get(ship.racer, 0.0) if Career.racing() else 0.0


## One of the first three wants too much. The more easily they crack, the likelier it is them.
func _overdo() -> void:
	var worth := {}
	for ship: Ship in order.slice(0, 3):
		if ship.pilot and ship.alive and not ship.finished and not ship.remote and ship.pilot.traits.cold <= 0.0:
			worth[ship] = 0.3 + ship.pilot.cracks()
	var draw: float = randf() * worth.values().reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	for ship: Ship in worth:
		draw -= worth[ship]
		if draw <= 0.0:
			ship.pilot.overdo()
			return


## What a track asks for, each from -1.5 to 1.5: how much more or less than most of them.
static func asks_of(road: TrackLayout) -> Dictionary:
	if _asks.has(road):
		return _asks[road]
	var sums := {"bends": 0.0, "jumps": 0.0, "edges": 0.0, "straights": 0.0}
	var long := 0.0
	for piece: Dictionary in road.segments:
		var much: float = piece.get("length", 0.0)
		long += much
		if piece.type == "turn":
			sums.bends += absf(piece.get("turn", 0.0)) * 1000.0
		elif piece.type == "jump" and piece.get("size", "") != "step":
			sums.jumps += 1.0
		elif piece.type == "straight" and much >= LONG_STRAIGHT:
			sums.straights += much
		if piece.get("open", false):
			sums.edges += much
	var asks := {}
	for what: String in sums:
		asks[what] = clampf((sums[what] / (1.0 if what == "jumps" else maxf(long, 1.0)) - ASKS[what].x) / ASKS[what].y, -1.5, 1.5)
	# Only the road that is raced on now is kept.
	_asks = {road: asks}
	return asks


# --- Neighbours ---

## Ships hardly ever swap places, so putting them back in order is quick.
func _circle() -> void:
	for ship in _ring:
		ship.around = ship.lap_s() if ship.layout.parent else ship.s
	for i in range(1, _ring.size()):
		var ship := _ring[i]
		var k := i - 1
		while k >= 0 and _ring[k].around > ship.around:
			_ring[k + 1] = _ring[k]
			k -= 1
		_ring[k + 1] = ship


## The living ships within sight, as {ship, gap, x}: metres ahead of this one, as the ships read
## the road (below 0 is behind), and where that is across its road. Nearest first on each side.
func near(ship: Ship, sight: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here := _ring.find(ship)
	# Before the first step of a race nobody has a place on the lap yet.
	if here < 0 or is_nan(ship.around):
		return found
	var count := _ring.size()
	var flat := ship.layout.is_flat()
	var mine := ship.layout
	# In a closed pipe the shorter way to somebody may be over its roof, as in TrackLayout.across().
	var goes_round := not flat and mine.goes_round(ship.s)
	var around := ship.around
	var half := lap.length * 0.5
	var big := lap.big
	for way: int in [1, -1]:
		var seen := 0
		for step in range(1, count):
			# Counted from the end of the list, this goes round by itself behind the ship.
			var at := here + step * way
			var other := _ring[at - count if at >= count else at]
			var gap := wrapf(other.around - around, -half, half) / big
			if gap * way < 0.0 or absf(gap) > sight or seen >= 7:
				break
			if not other.alive:
				continue
			var x := ship.x + (wrapf(other.x - ship.x, -PI * TrackLayout.PIPE, PI * TrackLayout.PIPE) if goes_round else other.x - ship.x)
			if other.layout != mine:
				# On another path. Only near where the two run together does it matter.
				var offset := other.position - ship.position
				if offset.length() > 60.0:
					continue
				x = ship.x + offset.dot(ship.layout.on_road(ship.s, ship.x).basis.x)
			seen += 1
			found.append({ship = other, gap = gap, x = x})
	return found


## The visible ones nearest to a place, this many at most and none further than that, the nearest
## first. Wrecks count too, unless it asks for those that still go.
func nearest(to: Vector3, but: Ship, far: float, most: int, going := false) -> Array[Ship]:
	var found: Array[Ship] = []
	var apart := PackedFloat32Array()
	for other in order:
		if other == but or not other.visible or going and not other.alive:
			continue
		var off := other.global_position.distance_squared_to(to)
		if off >= far * far or found.size() == most and off >= apart[-1]:
			continue
		var at := found.size()
		while at > 0 and apart[at - 1] > off:
			at -= 1
		found.insert(at, other)
		apart.insert(at, off)
		if found.size() > most:
			found.resize(most)
			apart.resize(most)
	return found


## Notes who brakes for nothing. The ships take turns, as it is a long look ahead.
func _note_brakes() -> void:
	for i in range(_tow_turn, _ring.size(), TOW_EVERY):
		if brakes_for_nothing(_ring[i]):
			_braked[_ring[i]] = _ticking


func _bump() -> void:
	var count := _ring.size()
	for i in count:
		var ship := _ring[i]
		if not ship.alive:
			continue
		for step in range(1, count):
			var other := _ring[(i + step) % count]
			if fposmod(other.around - ship.around, lap.length) > Ship.BOX_LONG.y + 6.0:
				break
			if other.alive and other != ship:
				_touch(ship, other)


## Lets two ships collide if they overlap. How far each is thrown is up to both ships' armor.
func _touch(a: Ship, b: Ship) -> void:
	var offset := b.position - a.position
	# Too far apart, whichever way they point.
	if offset.length_squared() > pow(a.half_wide + b.half_wide, 2.0) + pow((a.long + b.long) * 0.5 + absf(a.middle) + absf(b.middle), 2.0) + HEIGHT * HEIGHT + 1.0:
		return
	var road := a.layout.on_road(a.s, a.x).basis
	var side := offset.dot(road.x)
	var ahead := -offset.dot(road.z)
	# The middle of a ship is a little ahead of where it is.
	var from_middle := ahead + b.middle * cos(b.heading) - a.middle * cos(a.heading)
	var wide := a.half_wide + b.half_wide - Ship.WING_GRACE
	var long := (a.long + b.long) * 0.5 * LONG
	var across := wide - absf(side)
	var along := long - absf(from_middle)
	if across <= 0.0 or along <= 0.0 or absf(offset.dot(road.y)) > HEIGHT:
		return
	if _ticking - maxf(_checked.get([a, b], -INF), _checked.get([b, a], -INF)) < BRAKE_CHECK_AGAIN:
		return
	if across / wide < along / long:
		var way := 1.0 if side >= 0.0 else -1.0
		var speed_a := a.velocity.y + a._aside()
		var speed_b := b.velocity.y + b._aside()
		var closing := (speed_a - speed_b) * way
		if closing <= 0.0:
			# Already coming apart.
			a.x -= way * across * 0.25
			b.x += way * across * 0.25
			return
		var middle := (speed_a + speed_b) * 0.5
		var apart := way * closing * a.stats.ship_bounce * 0.5
		# Whoever brought most of that speed rammed the other one, which hurts the
		# other one more: the most from a little ahead of it.
		var from_a := speed_a * way / closing
		var harm_a := 1.0
		var harm_b := 1.0
		var rammer: Ship = null
		if from_a >= RAMMED_FROM:
			rammer = a
			harm_b += RAM_BONUS + (AHEAD_BONUS if ahead < -AHEAD_BY else 0.0)
		elif from_a <= 1.0 - RAMMED_FROM:
			rammer = b
			harm_a += RAM_BONUS + (AHEAD_BONUS if ahead > AHEAD_BY else 0.0)
		var share_a := _share(a, b)
		var share_b := _share(b, a)
		a.bump_side(way, closing * share_a, across * 0.5, lerpf(speed_a, middle - apart, share_a * _thrown(a, b)), harm_a, share_a, rammer != null)
		b.bump_side(-way, closing * share_b, across * 0.5, lerpf(speed_b, middle + apart, share_b * _thrown(b, a)), harm_b, share_b, rammer != null)
		_tell(a, b, closing, rammer)
		_credit(a, b)
		return
	var behind := a if from_middle >= 0.0 else b
	var front := b if from_middle >= 0.0 else a
	var closing := behind.velocity.x - front.velocity.x
	if closing <= 0.0:
		return
	var middle := (behind.velocity.x + front.velocity.x) * 0.5
	var apart := maxf(closing * a.stats.ship_bounce * 0.5, 1.5)
	# Being run into hurts the ship in front more, unless it asked for it.
	var checked := checks_brakes(front)
	var share := _share(behind, front)
	var share_front := _share(front, behind)
	# On boost, or by braking right in front of somebody, it is done on purpose.
	var ram := checked or behind.boosting
	var knock := 0.0
	var lost := share
	if ram:
		_checked[[behind, front]] = _ticking
		lost *= 1.0 - (BOOST_RAM_SPARED if behind.boosting else BRAKE_CHECK_SPARED)
		# Off to the side it is on already, or to where there is more room.
		var way := signf(front.x - behind.x) if absf(front.x - behind.x) > 0.5 else -signf(front.x)
		if way == 0.0 or Ship.WALL_X - front.x * way < 6.0:
			way = -signf(front.x) if front.x else 1.0
		knock = way * (BRAKE_CHECK_ASIDE if checked else BOOST_RAM_ASIDE) * share_front
	behind.bump_along(lerpf(behind.velocity.x, middle - apart, lost * _thrown(behind, front)), closing * share, 1.0 - BRAKE_CHECK_RELIEF if checked else 1.0, share, 0.0, ram)
	front.bump_along(lerpf(front.velocity.x, middle + apart, _thrown(front, behind)), closing * share_front, 1.0 + (BRAKE_CHECK_BONUS if checked else REAR_BONUS), share_front, knock * _thrown(front, behind), ram)
	_tell(a, b, closing, front if checked else behind)
	_credit(a, b)


## Finds the best wake for each ship to be in.
func _draft(delta: float) -> void:
	_tow_turn = (_tow_turn + 1) % TOW_EVERY
	var camera := get_viewport().get_camera_3d()
	var count := _ring.size()
	for i in range(_tow_turn, count, TOW_EVERY):
		var ship := _ring[i]
		# The more it is zoomed in, the further away that is.
		ship.far_away = camera != null and ship.position.distance_to(camera.global_position) * tan(deg_to_rad(camera.fov * 0.5)) > FAR_AWAY
		var most := 0.0
		var by: Ship = null
		var flat := ship.layout.is_flat()
		var goes_round := not flat and ship.layout.goes_round(ship.s)
		for step in range(1, count):
			var other := _ring[(i + step) % count]
			var gap := (fposmod(other.around - ship.around, lap.length) - (ship.long + other.long) * 0.5) / lap.big
			if gap > ship.stats.tow_far or not ship.alive:
				break
			# Most are not in front of it at all.
			if gap < 0.0 or not goes_round and other.layout == ship.layout and absf(other.x - ship.x) >= ship.stats.tow_side:
				continue
			var gives := tow_from(other, ship, gap, most)
			if gives > most:
				most = gives
				by = other
		if by:
			ship.towed_by = by
		var lasts := ship.stats.tow_build_time if most > ship.tow else ship.stats.tow_keep_time
		ship.tow = move_toward(ship.tow, most, delta * TOW_EVERY / lasts)


## How much of a tow a ship gets from the one ahead, 0 to 1, with `gap` metres of road
## between them.
func tow_from(other: Ship, ship: Ship, gap: float, than := -1.0) -> float:
	if gap < 0.0 or not other.alive or absf(ship.heading) > PI * 0.25:
		return 0.0
	# Its wake alone is the most it can give.
	var wake := wake_of(other)
	if wake <= than:
		return 0.0
	var side := ship.layout.across(ship.s, ship.x, other.x)
	if other.layout == ship.layout and absf(side) >= ship.stats.tow_side:
		return 0.0
	var above := other.h + other.lift - ship.h - ship.lift
	if other.layout != ship.layout:
		# On another path, near where the two run together.
		var offset := other.position - ship.position
		if offset.length() > gap * lap.big + Ship.LENGTH * 2.0:
			return 0.0
		var road := ship.layout.on_road(ship.s, ship.x).basis
		side = offset.dot(road.x)
		above = offset.dot(road.y)
	return wake * (1.0 - smoothstep(ship.stats.tow_near, ship.stats.tow_far, gap)) * (1.0 - smoothstep(other.half_wide, ship.stats.tow_side, absf(side))) * (1.0 - smoothstep(2.0, 5.0, absf(above)))


## How much air a ship drags along, 0 to 1.
static func wake_of(ship: Ship) -> float:
	if not ship.alive or absf(ship.heading) > PI * 0.25:
		return 0.0
	return smoothstep(WAKE_FROM, WAKE_FULL, ship.velocity.x / ship.stats.fast_speed)


## Where the lap crosses itself on the flat, ships on the two roads can hit each other.
func _cross() -> void:
	for flat: Dictionary in lap.flats:
		var one: Array[Ship] = []
		var two: Array[Ship] = []
		for ship in _ring:
			if not ship.alive or ship.layout != lap or ship.airborne:
				continue
			if absf(ship.s - flat.a) < flat.reach:
				one.append(ship)
			elif absf(ship.s - flat.b) < flat.reach:
				two.append(ship)
		for a in one:
			for b in two:
				if a.alive and b.alive and a.position.distance_squared_to(b.position) < Ship.BOX_LONG.y * Ship.BOX_LONG.y * 1.3:
					_clash(a, b)


## Two boxes seen from above. They are pushed apart the shortest way.
func _clash(a: Ship, b: Ship) -> void:
	var pair := [a, b]
	if _ticking - _crossed.get(pair, -INF) < CROSS_AGAIN:
		return
	var offset := b.position - a.position - b.basis.z * b.middle + a.basis.z * a.middle
	var least := INF
	var way := Vector3.ZERO
	for axis: Vector3 in [a.basis.x, a.basis.z, b.basis.x, b.basis.z]:
		var reach := 0.0
		for ship: Ship in pair:
			reach += absf(axis.dot(ship.basis.x)) * (ship.half_wide - Ship.WING_GRACE * 0.5) + absf(axis.dot(ship.basis.z)) * ship.long * LONG * 0.5
		var over := reach - absf(offset.dot(axis))
		if over <= 0.0:
			return
		if over < least:
			least = over
			way = axis * signf(offset.dot(axis))
	var speeds: Array[Vector3] = []
	for ship: Ship in pair:
		var road := ship.layout.on_road(ship.s, ship.x).basis
		speeds.append(road.x * (ship.velocity.y + ship._aside()) - road.z * ship.velocity.x)
	var closing := (speeds[0] - speeds[1]).dot(way)
	if closing <= 0.0:
		return
	_crossed[pair] = _ticking
	for i in 2:
		var ship: Ship = pair[i]
		var share := _share(ship, pair[1 - i])
		var push := way * closing * CROSS_PUSH * share * _thrown(ship, pair[1 - i]) * (-1.0 if i == 0 else 1.0)
		var road := ship.layout.on_road(ship.s, ship.x).basis
		ship.bump_across(Vector2(-push.dot(road.z), clampf(push.dot(road.x), -CROSS_ASIDE, CROSS_ASIDE)), closing * share, share)
	_tell(a, b, closing, null)
	_credit(a, b)


## How far a hit with `other` throws this ship, next to two plain ships.
func _thrown(ship: Ship, other: Ship) -> float:
	return ship.stats.shoved * other.stats.shoves


## How much of a hit with `other` this ship gets: the player a little less than
## whoever they hit, and that one a little more.
func _share(ship: Ship, other: Ship) -> float:
	if ship == player:
		return 1.0 - PLAYER_EDGE
	return 1.0 + PLAYER_EDGE if other == player else 1.0


## Whether a ship brakes for nothing, or did a moment ago.
func checks_brakes(ship: Ship) -> bool:
	return _ticking - _braked.get(ship, -INF) < BRAKE_CHECK_LASTS


## Whether a ship is on the brakes with nothing to slow down for. Something to slow
## down for is, within the road a gentle stop would take: a corner it couldn't take
## at this speed without drifting, a jump it would fly too far over, or a slower
## ship in its way.
func brakes_for_nothing(ship: Ship) -> bool:
	var hold := ship.controls
	var v := ship.velocity.x
	# A ship that stands still, as on the grid, isn't braking either.
	if ship.airborne or v < 1.0 or maxf(hold.brake, minf(hold.left, hold.right)) < 0.5:
		return false
	var reach := maxf(v * v / 100.0, 60.0)
	for step in range(0, int(reach), 8):
		var road := ship.layout
		var at := ship.s + step * road.big
		if road.parent and at > road.length:
			# Past the end of a path, which is back on the lap.
			at += road.to_s - road.length
			road = road.parent
		if v > ship.stats.overshoot_speed * NO_NEED and road.gap_at(at) != Vector2.ZERO:
			return false
		# The inside is the tighter way round, as in RaceLine.
		var bend := absf(road.turn_curve(at)) * road.big
		if bend / maxf(1.0 - bend * RaceLine.INSIDE, 0.3) * v > ship.stats.steer_rate * NO_NEED:
			return false
	for other in near(ship, reach):
		if other.gap > 0.0 and absf(other.x - ship.x) < ship.half_wide + other.ship.half_wide + 0.75 and other.ship.velocity.x < v:
			return false
	return true


## Both were alive before this hit, so whoever isn't now was finished off by the other.
func _credit(a: Ship, b: Ship) -> void:
	if player.alive and not player.finished and (a == player and not b.alive or b == player and not a.alive):
		taken_out += 1
		finished_off.emit(b if a == player else a)


## `rammer` is the one that went into the other, if either did.
func _tell(a: Ship, b: Ship, impact: float, rammer: Ship) -> void:
	if impact < 2.0:
		return
	if impact > REELS_FROM and rammer:
		_reels[b if rammer == a else a] = clock + REELS
	if a == player or b == player:
		touched.emit(b if a == player else a, impact, rammer == player)
	if a.pilot:
		a.pilot.bumped(b, impact, rammer == a, rammer == b)
	if b.pilot:
		b.pilot.bumped(a, impact, rammer == b, rammer == a)
