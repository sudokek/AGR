class_name Practice
extends Racers
## Racers learning a track. Each drives alone and takes every corner at another speed,
## to find out what it allows. What went well and what didn't is counted for each
## corner and kept with the track's shape, so a changed track is learned afresh.
##
## The game's own tracks have been practised by tools/teach_racers.gd. On any other
## track a few that nobody sees practise while the player drives a time trial or a
## test lap.

## What came with the game, and what has been learned on this computer. One file for
## each track, named after its shape.
const GIVEN := "res://data/lessons"
const LEARNED := "user://lessons"
## How many drive along unseen.
const CREW := 8
## The speeds they try, as shares of what was worked out for a corner, and how finely
## those are told apart.
const SLOWEST := 0.8
const FASTEST := 1.6
const STEP := 0.05
## A corner is too fast from where this much more of the tries went wrong than do at
## a crawl: SLOW is how many of the lowest speeds count as that.
const TOO_OFTEN := 0.12
const SLOW := 3
## Fewer tries than this say nothing.
const ENOUGH := 4
## Seconds of practice after which they know a track.
const DONE := 300.0
## A mishap up to this long after a corner is still that corner's, in seconds.
const AFTER := 0.5

## Goes up when the ships drive differently, as what was learned before is wrong then.
const HANDLING := 3

## Whether to write down what was learned when it is over.
var keep := true
var _tallies := []
## Seconds that were practised here before.
var _before := 0.0
## By ship: {road, corner, used, bad, upset, factor, wait, stuck}. Upset is one that
## came to the corner in no shape to take it, which says nothing about the corner.
var _now := {}
## Corners left a moment ago, by ship: {road, corner, used, bad, until}.
var _left := {}


## What is known about a track: for each of its roads, for each corner, for each speed
## tried, how often that went well and how often it didn't.
static func tallies_of(road: TrackLayout) -> Array:
	return _known(road).get("roads", [])


static func _known(road: TrackLayout) -> Dictionary:
	for folder: String in [LEARNED, GIVEN]:
		var path := folder.path_join(file_of(road))
		if FileAccess.file_exists(path):
			var known: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if known is Dictionary and known.get("handling") == HANDLING:
				return known
	return {}


static func file_of(road: TrackLayout) -> String:
	return "%d.json" % JSON.stringify(road.segments).hash()


## The share of the worked out speed that a corner allows: 1 if nobody knows.
static func lesson_from(tally: Array) -> float:
	var lesson := 0.0
	var anyway := 0.0
	var slow := 0.0
	for i in SLOW:
		anyway += tally[i][1]
		slow += tally[i][0] + tally[i][1]
	anyway = minf(anyway / maxf(slow, 1.0), 0.4)
	for i in tally.size():
		# Together with the speeds next to it, as one try says little.
		var good := 0.0
		var bad := 0.0
		for k in range(maxi(i - 1, 0), mini(i + 2, tally.size())):
			good += tally[k][0]
			bad += tally[k][1]
		if good + bad < ENOUGH:
			continue
		if bad / (good + bad) > anyway + TOO_OFTEN:
			return maxf(lesson, SLOWEST)
		lesson = SLOWEST + (i + 0.5) * STEP
	return lesson if lesson > 0.0 else 1.0


## Whether a track still has to be learned.
static func needed(road: TrackLayout) -> bool:
	return _known(road).get("seconds", 0.0) < DONE


func start(road: TrackLayout, ground: Callable, count := CREW) -> void:
	lap = road
	level = {skill = 0.0, corners = 1.0, saves = 1.0, slips = 0.0, ease = 0.0}
	_line = RaceLine.new(road)
	_tallies = tallies_of(road).duplicate(true)
	_before = _known(road).get("seconds", 0.0)
	var roads := road.roads()
	_tallies.resize(roads.size())
	for r in roads.size():
		if _tallies[r] == null:
			_tallies[r] = []
		while _tallies[r].size() < _line.corners(roads[r]):
			_tallies[r].append(range(roundi((FASTEST - SLOWEST) / STEP)).map(func(_i: int) -> Array: return [0, 0]))
	var ids: Array = Fleet.racers()
	for i in count:
		var ship := Ship.new()
		ship.racer = ids[i % ids.size()]
		ship.look = {"ship": ship.racer, "name": Fleet.all()[ship.racer].name}
		# What they find out is for the plain ship. The others go by how they differ.
		ship.tuned = false
		ship.layout = road
		ship.ground = ground
		ship.pilot = Pilot.new(ship, _line, self, {"habits": {"skill": 1.0, "steady": 0.8, "luck": 0.0, "keep": 0.0, "boost_from": 1.0}})
		ship.pilot.tries = _try.bind(ship)
		add_child(ship)
		ship.hit_wall.connect(func(_strength: float) -> void: _went_wrong(ship))
		ship.went_onto_strip.connect(func() -> void: _went_wrong(ship))
		ship.started_falling.connect(func(_clear: bool) -> void: _went_wrong(ship))
		_send_off(ship, i * 0.8)


func _send_off(ship: Ship, wait := 0.0) -> void:
	var spot := lap.grid_place(1)
	ship.reset(spot.x, 0.0)
	ship.lap = 1
	ship.hide()
	ship.held = wait > 0.0
	ship.pilot.get_ready()
	_now[ship] = {road = null, corner = -1, used = 0.0, bad = false, upset = true, factor = 1.0, wait = wait, stuck = 0.0}
	_left.erase(ship)


## How much of a corner's speed this ship tries this time.
func _try(_road: TrackLayout, _s: float, ship: Ship) -> float:
	return _now[ship].factor


func _physics_process(delta: float) -> void:
	clock += delta
	for ship: Ship in _now:
		var now: Dictionary = _now[ship]
		if ship.held:
			now.wait -= delta
			ship.held = now.wait > 0.0
			continue
		now.stuck = now.stuck + delta if ship.speed() < 20.0 else 0.0
		if not ship.alive or now.stuck > 3.0:
			_count(_left.get(ship, {}))
			_send_off(ship, 0.5)
			continue
		# Never short of energy, so that every corner is met at every speed.
		ship.energy = ship.stats.max_energy
		ship.critical = false
		ship.boost_ready = true
		var corner := _line.corner_at(ship.layout, ship.s)
		if _left.has(ship) and clock > _left[ship].until:
			_count(_left[ship])
			_left.erase(ship)
		if corner != now.corner or ship.layout != now.road:
			_count(_left.get(ship, {}))
			_left[ship] = {road = now.road, corner = now.corner, used = now.used, bad = now.bad, upset = now.upset, until = clock + AFTER}
			now.road = ship.layout
			now.corner = corner
			now.used = 0.0
			now.bad = false
			now.upset = false
			now.factor = randf_range(SLOWEST, FASTEST)
		elif _line.in_corner(ship.layout, ship.s) and ship.pilot._on_line > 0.5 and not ship.airborne:
			now.used = maxf(now.used, ship.velocity.x / _line.fastest_at(ship.layout, ship.s, 1.0, ship.pilot._path, ship.pilot._drawn))


func _went_wrong(ship: Ship) -> void:
	if ship.fell and ship.layout.piece_at(ship.s).get("type", "") == "jump":
		# That was the jump, and no corner.
		return
	# Straight after a corner it is that one's doing.
	if _line.in_corner(ship.layout, ship.s) and not _left.has(ship):
		_now[ship].bad = true
		return
	if _left.has(ship):
		_left[ship].bad = true
	_now[ship].upset = true


func _count(turn: Dictionary) -> void:
	if turn.is_empty() or turn.road == null or turn.upset or turn.used < SLOWEST:
		return
	var tally: Array = _tallies[lap.roads().find(turn.road)]
	if turn.corner < tally.size():
		var speeds: Array = tally[turn.corner]
		speeds[clampi(int((turn.used - SLOWEST) / STEP), 0, speeds.size() - 1)][int(turn.bad)] += 1


## Writes down what was learned.
func save(folder := LEARNED) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(file_of(lap)), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"handling": HANDLING, "seconds": roundf(_before + clock), "roads": _tallies}))


func _exit_tree() -> void:
	if keep and lap:
		save()


# --- Nobody else is there ---

func near(_ship: Ship, _sight: float) -> Array[Dictionary]:
	return []


func ease(_ship: Ship) -> float:
	return 0.0
