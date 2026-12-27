extends Racers
## Racers driving time trials for tools/medal_runs.gd, all with the same daring. They are on
## the road at the same time because that is quicker, but nobody is there for anybody else:
## no bumps and no wakes. The rules are those the player has in race.gd.

## Laps in a row when a single one counts, each of them a try.
const LAPS_EACH := 3
## Somebody below this speed, in m/s, for this many seconds is stuck. After TOO_LONG seconds
## everybody is called off.
const STUCK := Vector2(15.0, 4.0)
const TOO_LONG := 400.0
## Alone against the clock a racer shares its boost out over the way that is left, and lets
## go of it where it hardly gets any faster. How much it holds back to begin with, as a
## share of the bar, and up to which share of its top speed with boost it goes on: somewhere
## between these two, anew in every try.
const HOLDS := Vector2(0.2, 1.05)
const UP_TO := Vector2(0.8, 1.0)
## What Racers.LEVELS calls saves. Here it is only the room between letting go of the boost
## and starting again.
const SAVES := 0.25

## Every run that got to the end: {racer, time, notes}, the last as Ghost has them.
var runs: Array[Dictionary] = []
## How many are still driving.
var left := 0
var _three := false
## By ship: the tick its clock began on, its notes, how long it has been slow, and how it goes
## about its boost.
var _now := {}
var _tick := 0


func start(road: TrackLayout, line: RaceLine, ids: Array, three: bool, how: Dictionary) -> void:
	lap = road
	level = how.merged({saves = SAVES, ease = 0.0})
	weather = road.weather
	_three = three
	_line = line
	for id: String in ids:
		var ship := Ship.new()
		ship.racer = id
		ship.look = {"ship": id, "name": Fleet.all()[id].name}
		ship.layout = road
		ship.boost_at_once = not three
		ship.pilot = Pilot.new(ship, line, self, Pilot.file().ships.get(id, {}))
		# Without what only makes sense with others around.
		ship.pilot.traits.merge({unseen = 0.0, all_in = 0.0, boost_from = 2.0 if three else 1.0}, true)
		add_child(ship)
		ship.lap_line_crossed.connect(_on_line.bind(ship))
		_now[ship] = {slow = 0.0}
		if three:
			ship.reset(lap.length - TrackLayout.GRID_FIRST, lap.grid_place(1).y)
		else:
			ship.reset(lap.flying_place(200.0))
			ship.velocity = Vector2(140.0, 0.0)
		ship.pilot.get_ready()
		_set_clock(_now[ship], three)
	left = _now.size()


## This one is done, or didn't make it.
func _call_off(ship: Ship) -> void:
	ship.set_physics_process(false)
	_now.erase(ship)
	left = _now.size()


## Starts the clock, or leaves it standing until the line.
func _set_clock(now: Dictionary, runs_now: bool) -> void:
	now.from = _tick if runs_now else -1
	now.notes = PackedFloat32Array()
	now.holds = randf_range(HOLDS.x, HOLDS.y)
	now.up_to = randf_range(UP_TO.x, UP_TO.y)


## This comes before the ships move, so what is noted is where the tick before left them.
func _physics_process(delta: float) -> void:
	for ship: Ship in _now.keys():
		var now: Dictionary = _now[ship]
		now.slow = now.slow + delta if ship.speed() < STUCK.x else 0.0
		if not ship.alive or now.slow > STUCK.y or _tick * delta > TOO_LONG:
			_call_off(ship)
			continue
		_share_boost(ship, now)
		if now.from >= 0 and (_tick - now.from) % Medals.EVERY == 0:
			_note(ship, now.notes)
	_tick += 1


## Tells a racer how much of its bar to keep right now.
func _share_boost(ship: Ship, now: Dictionary) -> void:
	# In three laps there is no boost before the second.
	var done := clampf((ship.raced() / lap.length - 1.0) / (LAPS - 1.0), 0.0, 1.0) if _three else ship.lap_s() / lap.length
	var keep: float = now.holds * (1.0 - done)
	if ship.velocity.x > ship.stats.balance_speed * now.up_to:
		keep = 2.0
	# As Pilot._wants_boost works it out, backwards.
	ship.pilot.traits.keep = keep / SAVES / (0.5 if ship.lap >= LAPS else 1.0)


func _note(ship: Ship, notes: PackedFloat32Array) -> void:
	var there := ship.seen_at()
	var turned := there.basis.get_rotation_quaternion()
	notes.append_array([there.origin.x, there.origin.y, there.origin.z, turned.x, turned.y, turned.z, turned.w])


func _on_line(ship: Ship) -> void:
	var now: Dictionary = _now[ship]
	if ship.lap > (LAPS if _three else 1):
		_note(ship, now.notes)
		runs.append({racer = ship.racer, time = (_tick - now.from) / float(Engine.physics_ticks_per_second), notes = now.notes})
	if ship.lap > (LAPS if _three else LAPS_EACH):
		_call_off.call_deferred(ship)
	elif not _three:
		if ship.lap > 1:
			ship.refill()
		_set_clock(now, true)


# --- Nobody else is there ---

func near(_ship: Ship, _sight: float) -> Array[Dictionary]:
	return []


func ease(_ship: Ship) -> float:
	return 0.0
