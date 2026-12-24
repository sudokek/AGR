class_name Racers
extends Node3D
## Everybody in a race: puts them on the grid, keeps count of who is where, and
## has them bump into each other. The other 31 are children of this.

signal over(ship: Ship)

const LAPS := 3
## Where the player starts: the middle of the grid.
const PLAYER_PLACE := 16
## How the racers change with the difficulty: what is added to their skill, how
## often they make mistakes, and how much a leader eases off when the player is far
## behind. Nobody is ever given more speed than their ship has.
const LEVELS := {
	"easy": {skill = -0.45, slips = 1.5, ease = 0.1},
	"medium": {skill = -0.2, slips = 1.0, ease = 0.06},
	"hard": {skill = 0.1, slips = 0.5, ease = 0.0},
}
## Metres ahead of the player from where a leader starts to ease off, and where it
## does so the most.
const EASE_FROM := 150.0
const EASE_FULL := 900.0
const LENGTH := Ship.LENGTH * 0.95
const WIDTH := Ship.HALF_WIDTH * 2.0 - Ship.WING_GRACE
const HEIGHT := 2.2

## Whether the next race is against the others.
static var wanted := false

var level: Dictionary = LEVELS[Settings.of("difficulty")]
var player: Ship
var lap: TrackLayout
## What the weather is like, for those who care.
var weather := "clear"
## Everybody, first to last. Those who are out come after all the others.
var order: Array[Ship] = []
## Seconds since the start.
var clock := 0.0
## By ship: when it finished, or when it was destroyed.
var times := {}
var outs := {}
var running := false
## The same ships in the order they are around the lap, whatever lap they are on.
var _ring: Array[Ship] = []
var _at := {}
var _line: RaceLine
var _sort_wait := 0.0


## Makes the others. Whichever of the 32 the player flies stays out of it, or a
## random one if the player built their own.
func set_up(player_ship: Ship, road: TrackLayout, ground: Callable) -> void:
	player = player_ship
	lap = road
	_line = RaceLine.new(road)
	var ids: Array = Fleet.all().keys()
	var own: String = ShipBuild.flying()
	ids.erase(own if own in ids else ids.pick_random())
	for id: String in ids:
		var ship := Ship.new()
		ship.racer = id
		ship.look = {"ship": id, "name": Fleet.all()[id].name}
		ship.layout = road
		ship.ground = ground
		ship.pilot = Pilot.new(ship, _line, self, Pilot.file().ships.get(id, {}))
		add_child(ship)
	for ship in everybody():
		ship.lap_line_crossed.connect(_on_lap.bind(ship))
		ship.died.connect(func(_speed: Vector3) -> void: _on_out(ship))


func everybody() -> Array[Ship]:
	var all: Array[Ship] = [player]
	all.assign(all + get_children().filter(func(child: Node) -> bool: return child is Ship))
	return all


## Everybody to the grid. The better ones tend to start further up.
func line_up() -> void:
	running = false
	clock = 0.0
	times.clear()
	outs.clear()
	var others := everybody()
	others.erase(player)
	var chance := {}
	for ship in others:
		chance[ship] = ship.pilot.traits.skill + randfn(0.0, 0.2)
	others.sort_custom(func(a: Ship, b: Ship) -> bool: return chance[a] > chance[b])
	others.insert(PLAYER_PLACE - 1, player)
	order = others
	_ring = others.duplicate()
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


func go() -> void:
	running = true
	for ship in order:
		ship.held = false


func _physics_process(delta: float) -> void:
	if order.is_empty():
		return
	if running:
		clock += delta
	_circle()
	_bump()
	_sort_wait -= delta
	if _sort_wait <= 0.0:
		_sort_wait = 0.1
		_rank()


# --- Who is where ---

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
	if ship.lap <= LAPS or times.has(ship):
		return
	times[ship] = clock
	ship.finished = true
	_rank()
	over.emit(ship)


func _on_out(ship: Ship) -> void:
	outs[ship] = clock
	if ship != player:
		ship.set_physics_process(false)
	_rank()
	over.emit(ship)


## The player is done, so somebody else brings the ship home.
func take_over() -> void:
	player.pilot = Pilot.new(player, _line, self, {})
	player.pilot.get_ready()


## Names what a ship is called in lists.
func name_of(ship: Ship) -> String:
	if ship == player:
		return "YOU"
	var driver: String = Pilot.file().ships.get(ship.racer, {}).get("driver", "")
	return driver if driver else str(ship.look.name)


## How much throttle a leader gives away, so that the player can catch up.
func ease(ship: Ship) -> float:
	if ship.finished:
		return 0.1
	if not player.alive or player.finished:
		return 0.0
	return level.ease * smoothstep(EASE_FROM, EASE_FULL, ship.raced() - player.raced())


# --- Neighbours ---

## Ships hardly ever swap places, so putting them back in order is quick.
func _circle() -> void:
	_at.clear()
	for ship in _ring:
		_at[ship] = ship.lap_s()
	for i in range(1, _ring.size()):
		var ship := _ring[i]
		var k := i - 1
		while k >= 0 and _at[_ring[k]] > _at[ship]:
			_ring[k + 1] = _ring[k]
			k -= 1
		_ring[k + 1] = ship


## The living ships within sight, as {ship, gap, x}: metres ahead of this one (below
## 0 is behind), and where that is across its road. Nearest first on each side.
func near(ship: Ship, sight: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here := _ring.find(ship)
	for way: int in [1, -1]:
		var seen := 0
		for step in range(1, _ring.size()):
			var other := _ring[posmod(here + step * way, _ring.size())]
			var gap: float = wrapf(_at[other] - _at[ship], -lap.length * 0.5, lap.length * 0.5)
			if gap * way < 0.0 or absf(gap) > sight or seen >= 7:
				break
			if not other.alive:
				continue
			var x := other.x
			if other.layout != ship.layout:
				# On another path. Only near where the two run together does it matter.
				var offset := other.position - ship.position
				if offset.length() > 60.0:
					continue
				x = ship.x + offset.dot(ship.layout.frame_at(ship.s).basis.x)
			seen += 1
			found.append({ship = other, gap = gap, x = x})
	return found


func _bump() -> void:
	var count := _ring.size()
	for i in count:
		var ship := _ring[i]
		if not ship.alive:
			continue
		for step in range(1, count):
			var other := _ring[(i + step) % count]
			if fposmod(_at[other] - _at[ship], lap.length) > LENGTH + 6.0:
				break
			if other.alive and other != ship:
				_touch(ship, other)


## Lets two ships collide if they overlap. They weigh the same.
func _touch(a: Ship, b: Ship) -> void:
	var road := a.layout.frame_at(a.s).basis
	var offset := b.position - a.position
	var side := offset.dot(road.x)
	var ahead := -offset.dot(road.z)
	var across := WIDTH - absf(side)
	var along := LENGTH - absf(ahead)
	if across <= 0.0 or along <= 0.0 or absf(offset.dot(road.y)) > HEIGHT:
		return
	if across / WIDTH < along / LENGTH:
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
		a.bump_side(way, closing, across * 0.5, middle - apart)
		b.bump_side(-way, closing, across * 0.5, middle + apart)
		_tell(a, b, closing)
		return
	var behind := a if ahead >= 0.0 else b
	var front := b if ahead >= 0.0 else a
	var closing := behind.velocity.x - front.velocity.x
	if closing <= 0.0:
		return
	var middle := (behind.velocity.x + front.velocity.x) * 0.5
	var apart := maxf(closing * a.stats.ship_bounce * 0.5, 1.5)
	behind.bump_along(middle - apart, closing)
	front.bump_along(middle + apart, closing)
	_tell(a, b, closing)


func _tell(a: Ship, b: Ship, impact: float) -> void:
	if impact < 2.0:
		return
	if a.pilot:
		a.pilot.bumped(b)
	if b.pilot:
		b.pilot.bumped(a)
