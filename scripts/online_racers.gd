class_name OnlineRacers
extends Racers
## A race against other people. Each player's own computer flies their ship, and the
## host's flies the racers too. Everybody tells the others where the ships they fly
## are, many times a second, and in between each ship is taken to carry on as it was
## (see Ship.follow). A computer only ever moves, hurts or destroys the ships it flies.

## Everybody is there, and the race starts after so many seconds.
signal starts_in(seconds: float)
## The player isn't in this race and watches the others.
signal only_watching
## Another computer flies the player's ship on, as theirs couldn't be reached, or no longer.
signal taken(on: bool)

## Physics ticks between two reports: 4 is 30 a second. The racers take turns, half of
## them each time.
const EVERY := 4
## Seconds the host waits for somebody who is still loading.
const PATIENCE := 45.0
## Seconds without a word from a player after which the host's computer flies their ship on,
## and how slow it may get before that (m/s).
const COAST := 2.0
const SLOWEST := 60.0
## Once so many are home, everybody else has this many seconds. With no more than that many
## in the race it goes by the first.
const FIRST_HOME := 3
const TIME_LEFT := 45.0
## Numbers in a report are for the last this many seconds at most. Older ones came
## round the long way.
const OLDEST := 1.0
## A clock may be this many seconds off the host's before it is put right.
const CLOCK_OFF := 0.15
const ALIVE := 1
const BOOSTING := 2
const AIRBORNE := 4
const RECHARGING := 8
const CRITICAL := 16
const STRAYED := 32
const DRIFTING := 64
const SLIDING := 128
const THROTTLE := 256
const SPINNING := 512
const BRAKE_CHECKING := 1024
## Letters in the name of something on the road, and how many of them somebody who comes
## later gets to know about.
const LONGEST_ID := 40
const MOST_SENT := 100
## How far above a ship its driver's name floats.
const NAME_HEIGHT := 3.2
## Names further away than this aren't shown, or 31 of them would cover the road.
const NAME_REACH := 160.0

## The ships as numbered on the grid, and who flies each: see Net.race.
var crew: Array[Ship] = []
## Whether the player only watches, as they weren't there when it started. `player` is
## then the ship they look at.
var watching := false
## The ship the player races. None if they only watch.
var _own: Ship
var _grid: Array = []
var _ticks := 0
var _turn := 0
## Who has loaded the track, for the host.
var _here := {}
## The players who had when it started. Nobody else is in the race.
var _there := []
var _waited := 0.0
var _off := false
## When the countdown began, on the host's clock, in milliseconds.
var _went := 0
## The same on this computer's clock, in seconds, once that is known.
var _began := NAN
## Whether this computer has skipped the rest of the countdown, as it is long over.
var _rushed := false
## Seconds the others had been racing when this computer had loaded.
var _missed := 0.0
## By player: how much later than theirs this computer's clock is, at the least.
var _apart := {}
## By player: when the newest report came from, on their clock.
var _newest := {}


## By place on the grid: the ships of players that the host flies now.
var _flown := {}
## By place on the grid: seconds since their player was heard, for the host.
var _quiet := {}
## When the race is over for all who aren't home by then, on the race's clock.
var _ends_at := NAN
## Those it was over for.
var late := {}


## In the order of the grid, so that it comes out the same for everybody.
func _picked_numbers() -> Dictionary:
	var picked := {}
	for ship in crew:
		if ship == _own:
			picked[ship] = ShipBuild.number()
		elif ship.has_meta("number"):
			picked[ship] = ship.get_meta("number")
	return picked


## The grid of the next race goes by how this one ended.
func _exit_tree() -> void:
	if clock > 0.0:
		Net.last_order = order.map(func(ship: Ship) -> String: return Net.key_of(_grid[crew.find(ship)]))


func set_up(player_ship: Ship, road: TrackLayout, ground: Callable) -> void:
	player = player_ship
	lap = road
	_line = RaceLine.new(road)
	_grid = Net.race.grid
	watching = Net.watching
	for entry: Dictionary in _grid:
		if entry.get("p") == Net.me and not watching:
			crew.append(player)
			_own = player
			continue
		var ship := Ship.new()
		ship.layout = road
		ship.ground = ground
		if entry.has("ai"):
			ship.racer = entry.ai
			ship.look = {"ship": entry.ai, "name": Fleet.all()[entry.ai].name}
		else:
			# Somebody who has left by now is taken off again when the host says how it stands.
			var who: Dictionary = Net.players.get(entry.p, Net.away.get(entry.p, {"name": "", "look": ShipBuild.clean(null)}))
			ship.look = who.look
			ship.set_meta("name", who.name)
			ship.set_meta("number", who.get("number", ShipBuild.NUMBER))
			ship.add_child(_name_tag(who.name))
		ship.remote = not _flies(entry)
		if not ship.remote:
			ship.pilot = _pilot_for(ship)
		add_child(ship)
		crew.append(ship)
	if watching:
		player = crew[0]
	_watch()
	for ship in crew:
		_speak_for(ship)
	if Net.is_returning and _own:
		# Somebody else flies it until this computer has caught up.
		_flown[crew.find(_own)] = true
		_own.remote = true
	Net.is_back.connect(_on_back)
	Net.player_back.connect(func(id: int) -> void:
		# Their clock may have begun again.
		_newest.erase(id)
		_apart.erase(id))
	Net.heard.connect(_on_heard)
	Net.packet.connect(_on_packet)
	Net.player_left.connect(_on_player_left)
	Net.host_changed.connect(_on_host_changed)
	Net.say({"e": "here"}, Net.host)
	_catch_up.call_deferred()


func everybody() -> Array[Ship]:
	return crew


## The others get to know what happens to a ship this computer flies.
func _speak_for(ship: Ship) -> void:
	ship.died.connect(func(speed: Vector3) -> void:
		if not ship.remote:
			_tell_all("out", ship, speed, _loss_of(ship)))
	ship.started_falling.connect(func(clear: bool) -> void:
		if not ship.remote:
			_tell_all("falls", ship, ship.fall_velocity, {"clear": clear}))


# --- Lives ---

## What the others get to know about a wreck: where, how far that was, and the lives left.
func _loss_of(ship: Ship) -> Dictionary:
	return {"at": ship.lost_at(), "far": ship.raced(), "left": lives_of(ship)}


## A ship flown somewhere else may blow up here first. What that cost it is for whoever flies
## it to say. Flown on for a player whose connection is gone it costs nothing, as that wasn't them.
func _lose(ship: Ship) -> void:
	if ship.remote:
		return
	if ship != _own and _flown.has(crew.find(ship)) and not times.has(ship):
		lives[ship] = lives_of(ship) + 1
	super(ship)


func _on_lost_there(ship: Ship, speed: Vector3, what: Dictionary) -> void:
	var loss := _numbers([what.get("at"), what.get("far"), what.get("left")], 3)
	if not loss or outs.has(ship):
		return
	lives[ship] = clampi(int(loss[2]), 0, LIVES) + 1
	ship.end_there(speed)
	ship.lose_there(fposmod(loss[0], lap.length), loss[1])
	super._lose(ship)


func _put_back(ship: Ship, at: float) -> void:
	super(ship, at)
	_tell_all("back", ship, Vector3.ZERO, {"at": at, "left": lives_of(ship)})


func _on_back_there(ship: Ship, what: Dictionary) -> void:
	var back := _numbers([what.get("at"), what.get("left")], 2)
	if not back or outs.has(ship) or ship.finished:
		return
	lives[ship] = clampi(int(back[1]), 1, LIVES)
	# It said nothing while it was gone.
	_quiet.erase(crew.find(ship))
	if not ship.alive:
		super._put_back(ship, fposmod(back[0], lap.length))
	_waits.erase(ship)


## For whoever flies a ship on that is gone, when nobody has said what became of it.
func _settle_loss(ship: Ship) -> void:
	if ship.alive or _waits.has(ship) or outs.has(ship):
		return
	super._lose(ship)
	_tell_all("out", ship, Vector3.ZERO, _loss_of(ship))


# --- Whose connection is lost ---

## For the host: flies the ships on whose players can't be heard. Each rolls on for a moment
## first, as most are back by then.
func _look_after(delta: float) -> void:
	for i in crew.size():
		var ship := crew[i]
		if not _grid[i].has("p") or _grid[i].p == Net.me or not ship.remote or ship.finished or outs.has(ship) or ship not in order:
			continue
		# A frame of this computer's that took long says nothing about the others.
		_quiet[i] = _quiet.get(i, 0.0) + minf(delta, 0.05)
		if not ship.alive:
			# Nobody says anything about a wreck until it is back, or out.
			if clock > _waits[ship] + COAST if _waits.has(ship) else _quiet[i] > COAST + Ship.LONGEST_FALL:
				_fly_for(i)
				_settle_loss(ship)
			continue
		if _quiet[i] > COAST or _quiet[i] > COAST * 0.5 and ship.velocity.x < SLOWEST and ship.lap > 0:
			_fly_for(i)


func _fly_for(number: int) -> void:
	var ship := crew[number]
	_flown[number] = true
	_quiet.erase(number)
	ship.take_over()
	ship.pilot = _pilot_for(ship)
	ship.pilot.get_ready()
	Net.say({"e": "flown", "n": number, "on": true})


## The player is there again and wants their ship.
func _hand_back(number: int) -> void:
	if not _flown.has(number):
		return
	_flown.erase(number)
	var ship := crew[number]
	if not outs.has(ship) and not ship.finished:
		ship.pilot = null
		ship.remote = true
	Net.say({"e": "flown", "n": number, "on": false})


func _on_flown(number: int, on: bool) -> void:
	if number < 0 or number >= crew.size() or not _grid[number].has("p"):
		return
	var ship := crew[number]
	if on:
		_flown[number] = true
	else:
		_flown.erase(number)
	if ship != _own or ship.finished or outs.has(ship):
		return
	if on:
		if not ship.alive:
			# The host has it on the road, or says so once it is.
			super._put_back(ship, ship.lost_at())
		ship.pilot = null
		ship.remote = true
		taken.emit(true)
		Net.say({"e": "mine", "n": number}, Net.host)
	elif ship.remote:
		ship.take_over()
		taken.emit(false)


## This computer can be reached again. The others say how it stands, and this one what
## became of the player's ship meanwhile.
func _on_back() -> void:
	_on_host_changed()
	if Net.is_host():
		return
	if _own and _own in outs and not late.has(_own):
		_tell_all("out", _own, Vector3.ZERO, _loss_of(_own))
	elif _own and times.has(_own):
		_tell_all("done", _own, Vector3.ZERO, {"time": times[_own]})
	Net.say({"e": "here"}, Net.host)


# --- When it ends ---

## For the host. Nobody has to wait for the last ones for long.
func _watch_the_time() -> void:
	var going := crew.filter(func(ship: Ship) -> bool: return (ship.alive or _waits.has(ship)) and not times.has(ship) and not outs.has(ship) and ship in order)
	if is_nan(_ends_at):
		if times.size() >= (FIRST_HOME if times.size() + going.size() > FIRST_HOME else 1) and going:
			_ends_at = clock + TIME_LEFT
			Net.say({"e": "ends", "at": _ends_at})
	elif clock >= _ends_at:
		for ship: Ship in going:
			Net.say({"e": "late", "n": crew.find(ship)})
			_end_for(ship)


## Too late. Whoever got further is placed better.
func _end_for(ship: Ship) -> void:
	if times.has(ship) or outs.has(ship):
		return
	late[ship] = true
	outs[ship] = ship.raced()
	_waits.erase(ship)
	ship.finished = true
	_rank()
	over.emit(ship)


## Seconds the player has left to get home, or NAN while there is no hurry.
func time_left() -> float:
	return maxf(_ends_at - clock, 0.0) if _own and (_own.alive or _waits.has(_own)) and not _own.finished else NAN


# --- The start ---

## Whether this computer flies the ship in a place on the grid.
func _flies(entry: Dictionary) -> bool:
	return entry.get("p") == Net.me or entry.has("ai") and Net.is_host()


func _pilot_for(ship: Ship) -> Pilot:
	return Pilot.new(ship, _line, self, Pilot.file().ships.get(ship.racer, {}))


## Takes in what was said while the track loaded.
func _catch_up() -> void:
	var said := Net.early.duplicate()
	Net.early.clear()
	for one: Array in said:
		if one[1].get("e") == "go":
			one[1].late = float(one[1].get("late", 0.0)) + (Time.get_ticks_msec() - one[2]) / 1000.0
		_on_heard(one[0], one[1])


func go() -> void:
	super()
	clock = _missed
	if _own and _flown.has(crew.find(_own)):
		_on_flown.call_deferred(crew.find(_own), true)


static func _name_tag(text: String) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font_size = 26
	tag.outline_size = 10
	tag.modulate = Results.YOU
	tag.position.y = NAME_HEIGHT
	tag.visibility_range_end = NAME_REACH
	return tag


func line_up() -> void:
	# Without racers it is only for those who lose their connection, and nobody picked one.
	level = LEVELS[Net.race.difficulty if _grid.any(func(entry: Dictionary) -> bool: return entry.has("ai")) else "hard"]
	_to_grid(crew.duplicate())


func _process(delta: float) -> void:
	if _off or not Net.is_host():
		return
	_waited += delta
	var missing := _grid.filter(func(entry: Dictionary) -> bool: return entry.has("p") and entry.p != Net.me and Net.players.has(entry.p) and not _here.has(entry.p))
	if missing.is_empty() or _waited > PATIENCE:
		start_now()


## Whether somebody is still being waited for, and the player can say not to.
func can_start_now() -> bool:
	return Net.can_host() and not _off


## Starts with those who have loaded. Whoever hasn't watches this one.
func start_now() -> void:
	if not can_start_now():
		return
	if not Net.is_host():
		# The start is the host's computer's to give.
		Net.hurry()
		return
	_off = true
	_went = Time.get_ticks_msec()
	_began = _went / 1000.0
	_there = _here.keys().filter(func(id: int) -> bool: return Net.players.has(id)) + [Net.me]
	_leave_out(_there)
	_say_go()
	starts_in.emit(COUNTDOWN)


## Tells everybody, or one who comes later, that it has started and how it stands.
func _say_go(id := 0) -> void:
	var stands := {"done": {}, "lost": {}, "lives": {}}
	for ship: Ship in times:
		stands.done[crew.find(ship)] = times[ship]
	for ship: Ship in outs:
		stands.lost[crew.find(ship)] = outs[ship]
	for ship: Ship in lives:
		stands.lives[crew.find(ship)] = lives[ship]
	if id and hazards:
		stands.broke = hazards.broken_so_far()
		stands.wrecks = hazards.wrecks().map(func(wreck: Dictionary) -> Array: return [crew.find(wreck.ship), wreck.spot.x, wreck.spot.y, wreck.spot.z, wreck.at])
	if id:
		stands.flown = _flown.keys()
		stands.late = late.keys().map(func(ship: Ship) -> int: return crew.find(ship))
		if not is_nan(_ends_at):
			stands.ends = _ends_at
	Net.say({"e": "go", "at": _went, "late": Net.delay() + (Time.get_ticks_msec() - _went) / 1000.0, "in": _there}.merged(stands), id)


func _on_go(what: Dictionary) -> void:
	if not _off:
		_off = true
		var left := COUNTDOWN - maxf(float(what.get("late", 0.0)), 0.0) - Net.delay()
		_missed = maxf(-left, 0.0)
		_went = int(what.get("at", 0))
		starts_in.emit(maxf(left, 0.05))
	_there = what.get("in", []).map(func(id: Variant) -> int: return int(id))
	_leave_out(_there)
	# Whether the player still races, as far as this computer knows.
	var is_going := _own != null and not times.has(_own) and not outs.has(_own)
	for number: String in what.get("done", {}):
		var ship := _remote(int(number))
		if ship:
			times[ship] = float(what.done[number])
			ship.finished = true
	for number: String in what.get("lost", {}):
		var ship := _remote(int(number))
		if ship:
			_take_off(ship)
			outs[ship] = float(what.lost[number])
	for number: String in what.get("lives", {}):
		if int(number) >= 0 and int(number) < crew.size():
			var ship := crew[int(number)]
			lives[ship] = mini(lives_of(ship), clampi(int(what.lives[number]), 0, LIVES))
	for number: Variant in _list(what.get("late")):
		var ship := _remote(int(number))
		if ship:
			late[ship] = true
	if is_going:
		_settle_own(what)
	if what.has("ends"):
		_ends_at = float(what.ends)
	if hazards:
		for id: Variant in _list(what.get("broke")):
			hazards.break_up(str(id).left(LONGEST_ID))
		for wreck: Variant in _list(what.get("wrecks")):
			var spot := _numbers(wreck, 5)
			if spot and spot[0] >= 0.0 and spot[0] < crew.size():
				_put_wreck(crew[int(spot[0])], spot.slice(1, 4), clampf(spot[4], 0.0, 3600.0))
	for entry: Dictionary in _grid:
		if entry.has("p") and not Net.players.has(entry.p) and not Net.away.has(entry.p):
			_on_player_left(entry.p)
	_rank()
	# Once the race runs here, as whoever flies the ship has to know where it is.
	if what.has("flown"):
		var there := _list(what.flown).map(func(number: Variant) -> int: return int(number))
		for number: int in _flown.keys().filter(func(one: int) -> bool: return one not in there):
			_on_flown(number, false)
	for number: Variant in _list(what.get("flown")):
		if crew.find(_own) != int(number) or running:
			_on_flown(int(number), true)
	if watching:
		only_watching.emit()


## The player's ship may have got home or run out of time while this computer couldn't be
## reached, or be out since before the game was started again. Then they get the results.
func _settle_own(what: Dictionary) -> void:
	var number := crew.find(_own)
	var done: Dictionary = what.get("done", {})
	if done.has(str(number)):
		if not _own.alive:
			super._put_back(_own, _own.lost_at())
		times[_own] = float(done[str(number)])
	elif _list(what.get("late")).any(func(one: Variant) -> bool: return int(one) == number):
		late[_own] = true
		# As far as it got for the others, so that it has the same place here.
		outs[_own] = float(what.get("lost", {}).get(str(number), _own.raced()))
		_waits.erase(_own)
	elif not outs.has(_own):
		return
	_own.finished = true
	# Not all of the race was theirs, so it is no ghost.
	taken.emit(true)
	over.emit.call_deferred(_own)


## The host has left. Whoever is it now flies the bots on from where they are, and
## everybody keeps the race's clock as they had it.
func _on_host_changed() -> void:
	if not Net.is_host():
		_went = 0
		for i in crew.size():
			# Only after a while without a connection: somebody else flies these by now.
			if crew[i] != _own and not crew[i].remote and not outs.has(crew[i]):
				crew[i].pilot = null
				crew[i].remote = true
		if not _off:
			# The new one doesn't know yet who has loaded.
			Net.say({"e": "here"}, Net.host)
		return
	_waited = 0.0
	_quiet.clear()
	if _off:
		_went = int(_began * 1000.0) if not is_nan(_began) else Time.get_ticks_msec() - int((clock + COUNTDOWN) * 1000.0)
	for i in crew.size():
		var ship := crew[i]
		if ship == _own:
			if _flown.has(i):
				_on_flown(i, false)
				Net.say({"e": "flown", "n": i, "on": false})
			continue
		if not (_grid[i].has("ai") or _flown.has(i)) or not ship.remote or outs.has(ship):
			continue
		ship.take_over()
		ship.pilot = _pilot_for(ship)
		ship.pilot.get_ready()
		_settle_loss(ship)


func _take_off(ship: Ship) -> void:
	ship.visible = false
	ship.alive = false
	ship.set_physics_process(false)


## Whoever hadn't loaded when it started isn't in it. Their places stay empty.
func _leave_out(there: Array) -> void:
	for i in _grid.size():
		if not _grid[i].has("p") or _grid[i].p in there:
			continue
		_take_off(crew[i])
		order.erase(crew[i])
		_ring.erase(crew[i])
		outs.erase(crew[i])
		if _grid[i].p == Net.me:
			watching = true
			_own = null
	_rank()


## Who to look at next: the one `by` places further down who is still going. With 0,
## whoever is best placed, people first, and those who are home already last.
func to_watch(by: int) -> Ship:
	var going := order.filter(func(ship: Ship) -> bool: return ship.alive or ship == player and by != 0)
	if by:
		return going[posmod(going.find(player) + by, going.size())]
	for wanted: Callable in [func(ship: Ship) -> bool: return _is_person(ship) and not ship.finished, func(ship: Ship) -> bool: return not ship.finished, _is_person]:
		var found := going.filter(wanted)
		if found:
			return found[0]
	return player


func _physics_process(delta: float) -> void:
	super(delta)
	_keep_time()
	_ticks += 1
	if _ticks % EVERY == 0:
		_report()
	if running and Net.is_host():
		_look_after(delta)
		_watch_the_time()


## A computer that hangs for a moment falls behind. So the race clock goes by when the
## race began for the host, and a race that began without this computer begins now.
func _keep_time() -> void:
	var now := Time.get_ticks_msec() / 1000.0 - _began - COUNTDOWN
	if is_nan(now) or now < CLOCK_OFF or absf(now - clock) < CLOCK_OFF:
		return
	if running:
		clock = now
	elif not _rushed:
		_rushed = true
		_missed = now
		starts_in.emit(0.01)


# --- Who is who ---

func _entry(ship: Ship) -> Dictionary:
	return _grid[crew.find(ship)]


func _is_person(ship: Ship) -> bool:
	return _entry(ship).has("p")


func portrait_of(ship: Ship) -> Texture2D:
	if ship != _own:
		return Portraits.in_ship(ship.look)
	if not _player_face:
		_player_face = Portraits.mine()
	return _player_face


func name_of(ship: Ship) -> String:
	if ship == _own:
		return player_name()
	return ship.get_meta("name") if _is_person(ship) else _driver_of(ship)


func own() -> Ship:
	return _own


## Whether one of the players is in the final lap, or through it. The music is the same for
## everybody then.
func is_final() -> bool:
	return everybody().any(func(ship: Ship) -> bool: return ship.lap >= LAPS and _is_person(ship))


## Whether anybody who isn't a bot is still on the way.
func people_racing() -> bool:
	return order.any(func(ship: Ship) -> bool: return _is_person(ship) and not times.has(ship) and not outs.has(ship))


## Nobody waits for anybody here.
func ease(ship: Ship) -> float:
	return 0.1 if ship.finished else 0.0


## People are even with each other, and have their edge over the racers.
func _share(ship: Ship, other: Ship) -> float:
	if _is_person(ship) == _is_person(other):
		return 1.0
	return 1.0 - PLAYER_EDGE if _is_person(ship) else 1.0 + PLAYER_EDGE


# --- What the others are told for certain ---

func _tell_all(what: String, ship: Ship, speed := Vector3.ZERO, more := {}) -> void:
	_say_for(ship, {"e": what, "n": crew.find(ship), "v": [speed.x, speed.y, speed.z]}.merged(more))


func _say_for(_ship: Ship, what: Dictionary) -> void:
	Net.say(what)


func _on_lap(ship: Ship) -> void:
	if ship.remote:
		return
	var before := times.has(ship)
	super(ship)
	if times.has(ship) and not before:
		_tell_all("done", ship, Vector3.ZERO, {"time": times[ship]})


func _on_heard(from: int, what: Dictionary) -> void:
	match what.get("e"):
		"here":
			if not _off:
				_here[from] = true
			elif Net.is_host():
				_say_go(from)
			return
		"gone":
			_on_player_left(from)
			return
		"go":
			if from == Net.host and not Net.is_host():
				_on_go(what)
			return
		"flown", "ends", "late":
			if from == Net.host and not Net.is_host():
				var numbers := _numbers([what.get("n", 0)], 1)
				if what.e == "ends":
					_ends_at = float(what.get("at", INF))
				elif numbers and what.e == "flown":
					_on_flown(int(numbers[0]), bool(what.get("on", true)))
				elif numbers and numbers[0] >= 0.0 and numbers[0] < crew.size():
					_end_for(crew[int(numbers[0])])
			return
		"mine":
			var numbers := _numbers([what.get("n")], 1)
			if Net.is_host() and numbers and numbers[0] >= 0.0 and numbers[0] < crew.size() and _grid[int(numbers[0])].get("p") == from:
				_hand_back(int(numbers[0]))
			return
	var number := _numbers([what.get("n")], 1)
	var ship := _spoken_for(from, int(number[0])) if number else null
	if ship == null:
		return
	var v := _numbers(what.get("v"), 3)
	var speed := Vector3(v[0], v[1], v[2]).limit_length(600.0) if v else Vector3.ZERO
	match what.get("e"):
		"done":
			var time := maxf(float(what.get("time", clock)), 0.0)
			if outs.has(ship) and _grid[int(number[0])].get("p") == from and not (late.has(ship) and time > _ends_at):
				# They got home while they couldn't be heard, whatever became of their ship here.
				outs.erase(ship)
				late.erase(ship)
			if not times.has(ship) and not outs.has(ship):
				_let_go(ship)
				if not ship.alive:
					ship.set_physics_process(true)
					super._put_back(ship, ship.lost_at())
				times[ship] = time
				ship.finished = true
				_rank()
				over.emit(ship)
		"falls":
			_let_go(ship)
			ship.fall_there(speed, bool(what.get("clear", true)))
		"out":
			_let_go(ship)
			_on_lost_there(ship, speed, what)
		"back":
			_on_back_there(ship, what)
		"broke":
			if hazards:
				hazards.break_up(str(what.get("id", "")).left(LONGEST_ID))
		"wreck":
			var spot := _numbers(what.get("spot"), 4)
			if hazards and spot:
				_put_wreck(ship, spot, clampf(spot[3], clock - 5.0, clock + 1.0))


func _remote(number: int) -> Ship:
	return crew[number] if number >= 0 and number < crew.size() and crew[number].remote else null


## A ship by its number, if whoever says something about it is the one flying it.
func _theirs(from: int, number: int) -> Ship:
	if number < 0 or number >= crew.size() or not crew[number].remote:
		return null
	return crew[number] if from == (Net.host if _flown.has(number) else int(_grid[number].get("p", Net.host))) else null


## The same for what became of it, which its own player may say too while the host flies it:
## it happened to them before they got through again.
func _spoken_for(from: int, number: int) -> Ship:
	if number >= 0 and number < crew.size() and _grid[number].get("p") == from:
		return crew[number]
	return _theirs(from, number)


## The host doesn't have to fly it any more.
func _let_go(ship: Ship) -> void:
	if not ship.remote and ship != _own:
		ship.pilot = null
		ship.remote = true
	_flown.erase(crew.find(ship))


## What a ship flown here breaks or leaves on the road is so for everybody.
func share_hazards() -> void:
	hazards.broken.connect(func(ship: Ship, id: String) -> void: _tell_all("broke", ship, Vector3.ZERO, {"id": id}))
	hazards.wreck_left.connect(func(ship: Ship, spot: Vector3, at: float) -> void: _tell_all("wreck", ship, Vector3.ZERO, {"spot": [spot.x, spot.y, spot.z, at]}))


func _put_wreck(ship: Ship, spot: Array[float], at: float) -> void:
	hazards.put_wreck(ship, Vector3(fposmod(spot[0], lap.length), clampf(spot[1], -24.0, 24.0), spot[2]), at)


## So many numbers as somebody sent them, or none if that isn't what came.
static func _numbers(sent: Variant, count: int) -> Array[float]:
	var found: Array[float] = []
	if sent is Array and sent.size() == count and sent.all(func(one: Variant) -> bool: return (one is float or one is int) and is_finite(one)):
		found.assign(sent)
	return found


static func _list(sent: Variant) -> Array:
	return sent.slice(0, MOST_SENT) if sent is Array else []


## Whoever leaves is out, unless they had finished.
func _on_player_left(id: int) -> void:
	for i in _grid.size():
		if _grid[i].get("p") != id:
			continue
		var ship := crew[i]
		ship.visible = false
		ship.set_physics_process(false)
		_waits.erase(ship)
		if ship in order and not times.has(ship) and not outs.has(ship):
			_on_out(ship)
		# Also if it is home, or the others would still run into it.
		ship.alive = false


# --- Where the ships are ---

func _report() -> void:
	var mine: Array[int] = []
	_turn = 1 - _turn
	for i in crew.size():
		var ship := crew[i]
		if not ship.remote and ship.alive and (ship == player or i % 2 == _turn):
			mine.append(i)
	if not mine.is_empty():
		Net.send(_pack(mine, Net.delay()))


## What the others get to know about some of the ships, by number.
func _pack(mine: Array[int], delay: float) -> PackedByteArray:
	var data := StreamPeerBuffer.new()
	data.put_u32(Time.get_ticks_msec())
	data.put_u16(int(delay * 1000.0))
	data.put_u8(mine.size())
	var roads := lap.roads()
	for i in mine:
		_write(data, i, roads)
	return data.data_array


func _write(data: StreamPeerBuffer, number: int, roads: Array[TrackLayout]) -> void:
	var ship := crew[number]
	var flags := 0
	for flag: Array in [[ALIVE, ship.alive], [BOOSTING, ship.boosting], [AIRBORNE, ship.airborne], [RECHARGING, ship.recharging], [CRITICAL, ship.critical], [STRAYED, ship.strayed], [DRIFTING, ship._drift > 0.5], [SLIDING, ship.sliding() > 0.0], [THROTTLE, ship.controls.throttle > 0.5], [SPINNING, ship._loose > 0.0], [BRAKE_CHECKING, _ticking - _braked.get(ship, -INF) < 0.05]]:
		if flag[1]:
			flags |= flag[0]
	data.put_u8(number)
	data.put_u16(flags)
	data.put_u8(maxi(roads.find(ship.layout), 0))
	data.put_u8(clampi(ship.lap, 0, 255))
	data.put_float(ship.s)
	data.put_float(ship.raced())
	for value: float in [ship.x, ship.h + ship.lift, ship.heading, ship.velocity.x, ship.velocity.y + ship._aside(), ship.nose_tilt]:
		data.put_half(value)
	data.put_u8(int(clampf(ship.energy / ship.stats.max_energy, 0.0, 1.0) * 255.0))
	data.put_8(int(ship.turn_input * 127.0))
	data.put_8(int(clampf(ship._strafe / ship.stats.strafe_speed, -1.0, 1.0) * 127.0))


func _on_packet(from: int, waited: float, packed: PackedByteArray) -> void:
	var data := StreamPeerBuffer.new()
	data.data_array = packed
	if packed.size() < 7:
		return
	var sent := data.get_u32()
	var trip := data.get_u16() / 1000.0
	var count := data.get_u8()
	# How old it is: how much later than the quickest one it came, and what that one took.
	var apart := (Time.get_ticks_msec() - sent) / 1000.0 - waited
	# Two clocks never run quite alike, so that gets a little longer all the time.
	_apart[from] = minf(_apart.get(from, INF) + 0.00002, apart)
	if sent < _newest.get(from, 0):
		return
	_newest[from] = sent
	if from == Net.host and _went:
		_began = _went / 1000.0 + _apart[from] - trip - Net.delay()
	var age: float = apart - _apart[from] + waited + trip + Net.delay()
	if age > OLDEST:
		return
	var roads := lap.roads()
	for k in count:
		if data.get_available_bytes() < 28:
			return
		var ship := _theirs(from, data.get_u8())
		var there := {"flags": data.get_u16(), "road": data.get_u8(), "lap": data.get_u8(), "s": data.get_float(), "raced": data.get_float()}
		for value: String in ["x", "h", "heading", "along", "across", "tilt"]:
			there[value] = data.get_half()
		there.energy = data.get_u8() / 255.0
		there.turn = data.get_8() / 127.0
		there.strafe = data.get_8() / 127.0
		if ship:
			_quiet.erase(crew.find(ship))
		if ship and ship.alive and there.road < roads.size() and there.values().all(func(value: float) -> bool: return is_finite(value)):
			there.road = roads[there.road]
			ship.follow(there, age)
			if there.flags & BRAKE_CHECKING:
				_braked[ship] = _ticking
