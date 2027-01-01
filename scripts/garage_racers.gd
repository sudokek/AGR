class_name GarageRacers
extends Node3D
## The other racers in the campaign's race hall, in person: each of the great teams' racers is
## up on their stand with their own ship, at one of their GarageHabits, and leaves the ship to
## somebody of their crew or works on it if they know how. Now and then one of them walks out through a door in the wall and comes back a while later, and
## after a race one may just be on their way in. They are made on another thread and appear
## one by one.

## Where on the stand they are, seen from its middle: how far to the side of the lane, how high
## and how far towards the player (m). In front of the stairs and clear of the crane's feet.
const BESIDE := Vector3(4.75, 0.78, 2.3)
## Where they lean on the wall of the stand, and where they lie down (m).
const WALL := 4.14
const LIES := 4.65
## How often somebody else sees to the ship while its racer takes it easy, for how many ships at
## once, and how high the top of a stand is (m).
const HELPED := 0.6
## How often one of two friends is at the other one's ship, if both are in the hall.
const VISITS := 0.5
const MOST_HELPED := 3
const TOP := 2.25
## Those with few people around them, by how many they are: they do it alone, they can't pay
## for more, or nobody stays with them for long.
const CREWS := {"hephaestus": 1, "aeolus_01": 1, "shoggoth_01": 1, "boreas_01": 2, "triton_01": 2, "pan_01": 2, "fenrir_01": 2, "selene_01": 2, "hecate_01": 2, "demeter_01": 3, "nemesis_01": 3, "icarus_01": 3, "azathoth_01": 3}
## The way out in hall meters: beside the lane and past the stands, how far from the middle.
const BY_THE_LANE := 24.5
const PAST_STANDS := 41.0
## The way down from a stand: where it starts and ends, from the stand's middle.
const RAMP := Vector2(5.65, 7.2)
## How many visits somebody leaves on, how many after a race somebody comes in on, how long
## it takes until they go, and how long they stay away (s).
const LEAVES := 0.3
const COMES_IN := 0.35
const UNTIL := Vector2(30.0, 150.0)
const AWAY := Vector2(35.0, 90.0)
## How many visits somebody who smokes gets to work on their ship on, how long it takes until then
## (s), and how often they take the smoke along. Everybody else does one thing for the whole visit.
const GETS_TO_WORK := 0.4
const SMOKES := Vector2(40.0, 120.0)
const TAKES_ALONG := 0.5
## Who is down on the floor or on their back stays there for the whole visit.
const LOW: Array[String] = ["lounge", "nap", "ground", "cross", "crouch", "kneel"]
## Beside the stairs up to a ship, and at their top: how far from the stand's middle (m).
const STAIRS := Vector2(5.5, 3.65)
## How far from the middle of the stand there still is something to stand on at the top (m).
const ROOM := 3.4

var _place: GaragePlace
var _spots: Array[Dictionary] = []
var _task := -1
var _stop: Array[bool] = [false]
var _rng := RandomNumberGenerator.new()
## Everybody who could go for a walk, and who does.
var _free: Array[Dictionary] = []
var _walker := {}
var _wait := INF
## Who gets to work later on, and when.
var _worker := {}
var _smokes := INF
## Who talks with whom, and when one of them moves next.
var _talks: Array[Dictionary] = []
var _pacers: Array[Dictionary] = []
var _helped := 0

## How many races had been raced on the last visit, to tell when the player is back from one.
static var _races := -1


static func make(place: GaragePlace) -> GarageRacers:
	var made := GarageRacers.new()
	made._place = place
	return made


func _ready() -> void:
	_rng.randomize()
	var hall := _place.hall
	var teams := hall.team_spots()
	# The nearest to the player first.
	teams.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.length() < b.at.length())
	var kit := PlaceKit.new()
	var ids := teams.map(func(team: Dictionary) -> String: return team.racer)
	var pairs := GarageHabits.FRIENDS.filter(func(two: Array) -> bool: return two[0] in ids and two[1] in ids and Career.grounded() not in two)
	var visit: Array = pairs[_rng.randi() % pairs.size()] if not pairs.is_empty() and _rng.randf() < VISITS else ["", ""]
	for team in teams:
		if team.racer == Career.grounded() or not RacerLooks.has(team.racer):
			continue
		var at: Vector3 = team.at
		var side := -signf(hall.to_hall(at).x)
		var near := 1.0 if at.z < 0.0 else -1.0
		var way := _way_out(team, side, near, kit)
		if team.racer == visit[1]:
			continue
		var hosts: bool = team.racer == visit[0]
		var one := _busy_with(GarageHabits.of_row([1, "talk"]) if hosts else GarageHabits.pick(team.racer, _rng), team, side, near)
		if hosts:
			one.mate = {"racer": visit[1], "covered": false}
		elif one.has("watches"):
			var others := teams.filter(func(other: Dictionary) -> bool: return other.racer != team.racer and signf(hall.to_hall(other.at).x) != -side)
			if not others.is_empty():
				one.at = (others[_rng.randi() % others.size()].at as Vector3) + Vector3(0, BESIDE.y + 1.6, 0)
		one.way = way
		_spots.append(one)
	if _spots.is_empty():
		set_process(false)
		return
	GarageKit.put(kit, self, false)
	_task = WorkerThreadPool.add_task(_dress.bind(_spots.map(func(one: Dictionary) -> String: return one.racer), _spots.filter(func(one: Dictionary) -> bool: return one.has("mate") or one.has("helper")).map(func(one: Dictionary) -> Dictionary: return one.get("mate", one.get("helper"))), _stop), false, "Racers for the race hall")


## Who does what where, for one of GarageHabits: {racer, stand, at or yaw, act, hands, prop, seat},
## with "mate" for whoever they talk to and "ship" for those who work on it.
func _busy_with(habit: Dictionary, team: Dictionary, side: float, near: float) -> Dictionary:
	var at: Vector3 = team.at
	var stand := at + Vector3(side * BESIDE.x, BESIDE.y, BESIDE.z * near)
	var out := Vector3(side, 0, 0).rotated(Vector3.UP, _rng.randf_range(-1.1, 1.1))
	var one := {"racer": team.racer, "stand": stand, "act": habit.body, "hands": habit.hands, "prop": habit.prop, "seat": habit.seat, "at": PilotPerson.FAR_AWAY, "out": out, "side": side, "middle": at, "own": team.ship}
	match habit.body:
		"easy":
			one.act = "stand"
		"work":
			one.act = "folded"
			one.at = at + Vector3(0, 3.6, 0)
			one.ship = team.ship
			one.on_top = _rng.randf() < 0.4
		"touch", "under":
			one.job = "touch" if habit.body == "touch" else "crouch"
			one.act = "folded"
			one.at = at + Vector3(0, 3.6, 0)
			one.ship = team.ship
			one.on_top = false
		"watch":
			one.act = "stand"
			one.watches = true
		"ship":
			one.act = "stand" if habit.hands else ["folded", "stand"][_rng.randi() % 2]
			one.at = at + Vector3(0, 3.6, 0)
		"talk":
			one.act = "stand"
			if not habit.hands:
				one.hands = "talk"
			one.mate = {"crew": GarageHall.team_color(team.racer), "woman": _rng.randf() < 0.5, "seed": int(team.number) + 3}
			one.mate_stand = at + Vector3(side * (BESIDE.x - 0.25), BESIDE.y, (BESIDE.z + 1.05) * near)
			one.at = one.mate_stand + Vector3(0, 1.6, 0)
		"pace":
			one.act = "stand"
			one.pace = [stand + Vector3(0, 0, -0.8 * near), stand + Vector3(0, 0, 1.2 * near)]
		"tablet", "stretch":
			one.act = "stand"
			one.hands = habit.body
		"lean":
			one.stand.x = at.x + side * WALL
			one.out = Vector3(side, 0, 0)
		"nap":
			one.stand.x = at.x + side * LIES
			one.out = Vector3(0, 0, -near)
		"lounge", "sit", "floor":
			one.stand.x = at.x + side * (LIES - 0.1)
			one.out = Vector3(side, 0, 0).rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
	if habit.body == "floor":
		# Whoever has something to do there, or sits there to get calm, has their legs crossed.
		one.act = "cross" if habit.hands or team.racer == "kanthaka_01" else "ground"
	if habit.prop == "wine":
		# Along the stand, for a good view of the men at work.
		one.stand.x = at.x + side * LIES
		one.out = Vector3(0, 0, -near)
		one.ship = team.ship
		one.on_top = false
		one.watched = at + Vector3(side * 2.2, TOP + 1.2, 0)
		one.helper = {"crew": GarageHall.team_color(team.racer), "woman": false, "seed": int(team.number) + 5}
		one.second = {"crew": GarageHall.team_color(team.racer), "woman": false, "seed": int(team.number) + 11}
	elif habit.body in GarageHabits.IDLE and int(CREWS.get(team.racer, 9)) > 1 and _helped < MOST_HELPED and _rng.randf() < HELPED:
		_helped += 1
		one.helper = {"crew": GarageHall.team_color(team.racer), "woman": _rng.randf() < 0.5, "seed": int(team.number) + 5}
		one.ship = team.ship
		one.on_top = _rng.randf() < 0.4
	return one


static func _dress(ids: Array, mates: Array, stop: Array[bool]) -> void:
	var crew: Array[Dictionary] = []
	crew.assign(mates.filter(func(mate: Dictionary) -> bool: return mate.has("crew")))
	ids = ids + mates.filter(func(mate: Dictionary) -> bool: return mate.has("racer")).map(func(mate: Dictionary) -> String: return mate.racer)
	PilotFigure.make_ahead(crew)
	PilotPerson.make_ahead(crew)
	for id: String in ids:
		if stop[0]:
			return
		GarageHabits.make_ahead(id)
		PilotPerson.make_ahead([{"racer": id}])


# --- The way out ---

## From the stand down the ramp, along the lane and between two stands to a door. The ramp is
## where the team's crew isn't in the way. Empty where the player's own place is in between.
func _way_out(team: Dictionary, side: float, near: float, kit: PlaceKit) -> Array[Vector3]:
	var hall := _place.hall
	var at: Vector3 = hall.to_hall(team.at)
	var best := 1.6
	var most := -1.0
	for k in 7:
		var z := 1.6 + k * 0.28
		var free := INF
		for crew: Vector3 in team.crew:
			var there := (crew - at) * Vector3(side, 1, near)
			free = minf(free, Geometry3D.get_closest_point_to_segment(there, Vector3(RAMP.x, 0, z), Vector3(absf(at.x) - BY_THE_LANE, 0, z)).distance_to(there))
		if free > most:
			most = free
			best = z
	var top := at + Vector3(side * RAMP.x, BESIDE.y, best * near)
	var foot := at + Vector3(side * RAMP.y, 0, best * near)
	var along := (foot - top).normalized()
	var up := along.cross(Vector3.BACK * side).normalized()
	kit.box(hall.from_hall((top + foot) * 0.5 - up * 0.05), Vector3(top.distance_to(foot), 0.1, 1.1), GarageKit.STEEL.darkened(0.2), PlaceKit.SATIN, Basis(along * side, up, (along * side).cross(up)))
	var way: Array[Vector3] = []
	if most < 0.6 or _place.kind == "middle" and at.z > 45.0 and at.z < 80.0:
		return way
	var door := GarageHall.DOORS[0]
	for z in GarageHall.DOORS:
		if absf(z - at.z) < absf(door - at.z):
			door = z
	var past := door - 3.0 * signf(door - at.z)
	for spot: Vector3 in [top, foot, Vector3(-side * BY_THE_LANE, 0, foot.z), Vector3(-side * BY_THE_LANE, 0, past), Vector3(-side * PAST_STANDS, 0, door), Vector3(-side * (GarageHall.WIDE + 5.9), 0, door), Vector3(-side * (GarageHall.WIDE + 5.9), 0, door + 2.6)]:
		way.append(hall.from_hall(spot))
	return way


# --- At work on the ship ---

## Where they can work on their ship: on top of it, or beside it on the stand. False if there
## is no good place, and then they only look at it.
func _find_work(one: Dictionary) -> bool:
	var body: MeshInstance3D = one.ship
	var to := global_transform.affine_inverse() * body.global_transform
	var hull := TriangleMesh.new()
	if not hull.create_from_faces(to * body.mesh.get_faces()):
		return false
	var middle: Vector3 = one.middle
	if one.on_top:
		var ahead := (to.basis * Vector3.FORWARD * Vector3(1, 0, 1)).normalized()
		var across := ahead.cross(Vector3.UP)
		for back: float in [0.3, 0.6, 0.0, 0.9, -0.3, 1.2, 1.5]:
			for aside: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
				var spot := middle - ahead * back + across * aside
				var feet := _top_at(hull, spot)
				var hands := maxf(_top_at(hull, spot + ahead * 0.5), maxf(_top_at(hull, spot + ahead * 0.5 + across * 0.17), _top_at(hull, spot + ahead * 0.5 - across * 0.17)))
				var knee := _top_at(hull, spot - ahead * 0.35)
				if minf(feet, minf(hands, knee)) > TOP + 0.4 and maxf(absf(feet - hands), absf(feet - knee)) < 0.09 and GarageWork.fits(hull, Vector3(spot.x, maxf(feet, knee) + 0.08, spot.z), GarageWork.KNEELING):
					one.stand = Vector3(spot.x, maxf(feet, knee), spot.z)
					one.at = Vector3(spot.x, hands, spot.z) + ahead * 0.5
					one.act = "kneel"
					return true
	# Right beside it on the side of the lane if they can, and nobody stands in a wing for it.
	for along: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, 2.8, -2.8]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var out := Vector3(one.side, 0, 0).rotated(Vector3.UP, turn)
			for high: float in [1.05, 1.25, 0.9]:
				var from := middle + Vector3(0, TOP + high, 0) + out * 3.4 + Vector3(0, 0, along)
				var hit := hull.intersect_segment(from, from - out * 3.4)
				if hit.is_empty():
					continue
				for far: float in [0.6, 0.72]:
					var stand := Vector3(hit.position.x, middle.y + TOP, hit.position.z) + out * far
					if _can_work(hull, stand, hit.position, middle) and (not one.get("walks", false) or _can_get_to(hull, stand, middle, one.side)):
						one.at = hit.position
						one.stand = stand
						one.act = one.get("job", "wrench" if _rng.randf() < 0.5 else "wipe")
						return true
	return false


## Whether there is room for all of them there, and for their arms.
static func _can_work(hull: TriangleMesh, stand: Vector3, at: Vector3, middle: Vector3) -> bool:
	if Vector2(stand.x - middle.x, stand.z - middle.z).length() > ROOM or not GarageWork.fits(hull, stand, GarageWork.TALL):
		return false
	var chest := Vector3(stand.x, clampf(at.y, stand.y + 1.0, stand.y + 1.45), stand.z)
	return hull.intersect_segment(chest, at + (chest - at).normalized() * 0.07).is_empty()


## Whether they can get there from the foot of the stairs without walking through the ship.
static func _can_get_to(hull: TriangleMesh, stand: Vector3, middle: Vector3, side: float) -> bool:
	var top := Vector3(middle.x + side * STAIRS.y, middle.y + TOP, middle.z)
	for leg: Array in [[Vector3(middle.x + side * STAIRS.x, 0, middle.z), top], [top, stand]]:
		for k in 13:
			var at := (leg[0] as Vector3).lerp(leg[1], k / 12.0)
			at.y = _tread(at, middle, side)
			if not GarageWork.fits(hull, at, GarageWork.TALL):
				return false
	return true


static func _top_at(hull: TriangleMesh, spot: Vector3) -> float:
	var hit := hull.intersect_segment(Vector3(spot.x, 9.0, spot.z), Vector3(spot.x, 0.0, spot.z))
	return -INF if hit.is_empty() else (hit.position as Vector3).y


# --- Who is there ---

func _process(delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_plan()
	if not _spots.is_empty():
		_add(_spots.pop_front())
		return
	for talk in _talks:
		if _walker.is_empty() or _walker.figure != talk.who[0]:
			GaragePerson.take_turns(talk, delta)
	for one in _pacers:
		one.left -= delta
		if one.left <= 0.0 and one != _walker:
			one.left = _rng.randf_range(18.0, 45.0)
			one.turn = 1 - int(one.turn)
			one.figure.go([one.pace[one.turn]] as Array[Vector3], _yaw(one.out))
	_smokes -= delta
	if _smokes <= 0.0:
		_smokes = INF
		_get_to_work(_worker)
	_wait -= delta
	if _wait <= 0.0:
		_wait = INF
		if _walker.is_empty():
			if not _free.is_empty():
				_leave(_free[_rng.randi() % _free.size()])
		else:
			_come_in(0)


## Whether anybody goes anywhere this time.
func _plan() -> void:
	_free.assign(_spots.filter(func(one: Dictionary) -> bool: return not one.way.is_empty() and not one.act in LOW and (not one.has("ship") or one.has("helper"))))
	var races := int(Career.now.get("races", 0))
	var back := _races >= 0 and races > _races
	_races = races
	var smokers := _spots.filter(func(one: Dictionary) -> bool: return one.hands in ["smoke", "pipe"] and not one.has("helper") and GarageHabits.works(one.racer))
	if not smokers.is_empty() and _rng.randf() < GETS_TO_WORK:
		_worker = smokers[_rng.randi() % smokers.size()]
		_smokes = _rng.randf_range(SMOKES.x, SMOKES.y)
		_free.erase(_worker)
	if _free.is_empty():
		return
	if back and _rng.randf() < COMES_IN:
		_walker = _free[_rng.randi() % _free.size()]
	elif _rng.randf() < LEAVES:
		_wait = _rng.randf_range(UNTIL.x, UNTIL.y)


func _add(one: Dictionary) -> void:
	if one.has("helper"):
		var job := one.duplicate()
		if _find_work(job):
			_put(one.helper, job.stand, job.act, job.at)
		if one.has("second"):
			job = one.duplicate()
			job.on_top = true
			if _find_work(job) and job.act == "kneel":
				_put(one.second, job.stand, job.act, job.at)
	elif one.has("ship"):
		_find_work(one)
	if one.seat:
		var seat := PlaceKit.show(self, PilotProps.mesh(one.seat), GarageKit.paint(), false)
		seat.position = one.stand
		seat.rotation.y = _yaw(one.out)
	one.figure = _put({"racer": one.racer, "covered": false}, one.stand, one.act, one.at, _faces(one))
	_settle(one)
	if one.has("pace"):
		one.turn = 0
		one.left = _rng.randf_range(0.5, 5.0)
		_pacers.append(one)
	if one.has("mate"):
		var mate := _put(one.mate, one.mate_stand, "stand", one.stand + Vector3(0, 1.6, 0))
		mate.use("talk")
		mate.led = true
		one.figure.led = true
		_talks.append({"who": [one.figure, mate], "left": _rng.randf_range(0.5, 5.0), "next": _rng.randi() % 2})
	if one == _walker:
		# Some way in already, or the player would be gone before they are seen.
		_come_in(_rng.randi_range(2, 3))


static func _yaw(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


## Goes about what they do here, once they are at their spot.
func _settle(one: Dictionary) -> void:
	var figure: GaragePerson = one.figure
	var lips: bool = one.hands == "lips"
	if one.hands == "point":
		(figure.hands as GarageHands).shows = (one.middle as Vector3) + Vector3(0, 3.2, 0)
	figure.begin(one.act, one.at if one.at != PilotPerson.FAR_AWAY else one.get("watched", PilotPerson.FAR_AWAY), Vector3.ZERO, "" if lips else one.hands, "" if lips else one.prop)
	if lips:
		(figure.hands as GarageHands).light_up(PilotProps.mesh(one.prop))
	_in_the_dark(figure)


## Which way somebody looks there.
func _faces(one: Dictionary) -> float:
	return _yaw(one.out) if one.at == PilotPerson.FAR_AWAY else _yaw(one.at - one.stand)


func _put(who: Dictionary, stand: Vector3, what: String, at: Vector3, yaw := INF) -> GaragePerson:
	var figure := GaragePerson.of(who)
	figure.begin(what, at)
	figure.be_at(stand, yaw if yaw != INF else _yaw(at - stand))
	add_child(figure)
	_in_the_dark(figure)
	return figure


## Nobody can make out their shadows from the player's place.
func _in_the_dark(figure: GaragePerson) -> void:
	for part: GeometryInstance3D in figure.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Up the stairs to their ship, with the smoke between their lips or without it. They stay there.
func _get_to_work(one: Dictionary) -> void:
	var job := one.duplicate()
	job.ship = one.own
	job.on_top = false
	job.walks = true
	if not _find_work(job):
		return
	var figure: GaragePerson = one.figure
	var middle: Vector3 = one.middle
	var stand: Vector3 = one.stand
	figure.act("stand")
	figure.hold("")
	if _rng.randf() < TAKES_ALONG:
		(figure.hands as GarageHands).light_up(PilotProps.mesh(one.prop))
	var foot := middle.x + float(one.side) * STAIRS.x
	var way: Array[Vector3] = [Vector3(foot, stand.y, stand.z), Vector3(foot, stand.y, middle.z), Vector3(middle.x + float(one.side) * STAIRS.y, middle.y + TOP, middle.z), job.stand]
	figure.treads = _tread.bind(middle, float(one.side))
	figure.go(way, _yaw(job.at - job.stand), 1.0, figure.begin.bind(job.act, job.at))


## How high the steps of the stairs to a ship are at a spot, see GarageHall._draw_stand().
static func _tread(spot: Vector3, middle: Vector3, side: float) -> float:
	var out := (spot.x - middle.x) * side / GarageHall.TEAM_SIZE
	var high := BESIDE.y
	if out < 6.0:
		high = TOP
	elif out < 9.05:
		high = (1.45 + 0.38 * clampf(floorf((9.05 - out) / 0.45), 0.0, 5.0)) * GarageHall.TEAM_SIZE
	return middle.y + high


func _leave(one: Dictionary) -> void:
	_walker = one
	one.figure.act("stand")
	one.figure.hold("")
	one.figure.go(one.way, INF, 1.0, func() -> void:
		one.figure.hide()
		_wait = _rng.randf_range(AWAY.x, AWAY.y))


## Back in and to their ship. `from` is how many corners of the way are behind them.
func _come_in(from: int) -> void:
	var one := _walker
	var way: Array[Vector3] = one.way.duplicate()
	way.reverse()
	way.append(one.stand)
	one.figure.act("stand")
	one.figure.hold("")
	one.figure.be_at(way[from], _yaw(way[from + 1] - way[from]))
	one.figure.show()
	one.figure.go(way.slice(from + 1), _faces(one), 1.0, func() -> void:
		_settle(one)
		_walker = {})


func _exit_tree() -> void:
	_stop[0] = true
	if _task >= 0:
		# What dresses them needs this thread for a moment now and then, so it can't just wait.
		while not WorkerThreadPool.is_task_completed(_task):
			RenderingServer.force_sync()
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
