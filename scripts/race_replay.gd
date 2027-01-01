class_name RaceReplay
extends RaceView
## The best seconds of somebody in the last race of the career, for the big screen in the
## hall: them and whoever was near, just as they flew (see RaceTape). Once that was on, or after
## the game was closed, it is one of the career's races from Replays: the last one, or for a
## player who gets famous one of their best. Without a race to show,
## or for somebody who wasn't in it, a run is staged on a map that is ready.

const PICTURE := Vector2i(960, 480)
## When each camera takes over, in seconds.
const CAMERAS := {"drone": 0.0, "post": 2.6, "chaser": 4.8}
## Seconds before and after now that say which way they are going.
const AROUND := 0.3
## If they come past the audience (see CrowdSeats), it is seen from there for so long before
## and after that (s), and the seat is no further away than this then (m).
const CROWD := Vector2(1.7, 0.9)
const CROWD_NEAR := 90.0

## How many of the player's best races it takes one from.
const BEST := 5
## No camera has the picture for less than this (s).
const SHORTEST := 0.6

## Who it is about, what is played, and from when on.
var _star := ""
var _tape: RaceTape
var _from := 0.0
## Everybody in the picture, and on which side of them there is more road.
var _cast: Array[String] = []
var _side := 1.0
## Every ship that was in the picture so far, as {look, node}.
var _ships := {}
## The seat it is seen from, and from when to when, if there is one.
var _seat := {}
var _seat_time := Vector2.ZERO
var _seats: CrowdSeats
## Whether the player is somebody people want to see, set before it looks for a race.
var is_known := false
## The race it plays, the search for it in Replays, and whether that is over.
var _race: RaceTape
var _task := -1
var _is_found := false


func _init() -> void:
	super()
	size = PICTURE


func is_on() -> bool:
	if _map == null and not Loader.busy():
		if not _is_found:
			_find_race()
			if not _is_found:
				return false
		_path = _pick_map()
	return super()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	super()


## The race that was just driven comes first. Any other is looked for on another thread.
func _find_race() -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_is_found = true
			if _race == null:
				_race = _last()
		return
	if _last() and not (RaceTape.was_shown and is_known):
		_race = _last()
		RaceTape.was_shown = true
		_is_found = true
		return
	_task = WorkerThreadPool.add_task(_search.bind(Loader.shown_maps(), int(Career.now.get("began", 0)), is_known))


## The newest of this career's races, or for somebody who is known one of their best. Those on a
## map that is ready come first, so that nobody waits for it.
func _search(shown: Array[String], career: int, best: bool) -> void:
	var found := Replays.all().filter(func(one: Dictionary) -> bool: return one.kind == "career" and int(one.get("career", 0)) == career)
	var on_ready := found.filter(func(one: Dictionary) -> bool: return one.path in shown)
	if on_ready:
		found = on_ready
	if best:
		found = found.filter(func(one: Dictionary) -> bool: return one.result == "finished")
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.place < b.place)
		found = found.slice(0, BEST)
		found.shuffle()
	for one: Dictionary in found:
		_race = RaceTape.from_replay(one)
		if _race:
			return


## The one of the race it plays, or else one of the cup the player is in, or any that is ready.
func _pick_map() -> String:
	if _race:
		return _race.path
	var shown: Array[String] = Loader.shown_maps()
	for cup: Dictionary in [Career.best_cup()] + Career.CUPS:
		var ready_now: Array = Career.tracks_of(cup.id).map(Career.track_path).filter(func(path: String) -> bool: return path in shown)
		if ready_now:
			return ready_now.pick_random()
	return ""


## The last race, unless it was one of another career.
static func _last() -> RaceTape:
	return RaceTape.last if Career.now.races > 0 else null


## What race the player is seen in, if it isn't the one they just drove.
func about() -> String:
	if _race == null or _race.event == "":
		return ""
	return "%s, %s" % [_race.event, Hud.nth(_race.place)] if _race.place else _race.event


func _begin() -> void:
	super()
	# Drawn the same way as in a race, so that the graphics card knows all of it already.
	msaa_3d = get_window().msaa_3d
	screen_space_aa = get_window().screen_space_aa
	_seats = CrowdSeats.new(_map)


## Gets the seconds of this one ready, with these behind them if there is nothing to replay.
## Does a little each time, so that the picture never stops for it. True once it can be drawn.
func prepare(star: String, others: Array[String]) -> bool:
	if star != _star:
		_star = star
		_set_up(others)
		return false
	for id in _cast:
		var look: Dictionary = _tape.looks[id]
		if _ships.has(id) and _ships[id].look == look:
			continue
		if _ships.has(id):
			(_ships[id].node as Node3D).queue_free()
		var ship := _add_ship(look, 2.6)
		ship.hide()
		_ships[id] = {"look": look, "node": ship}
		return false
	return true


func _set_up(others: Array[String]) -> void:
	_tape = _race
	if _tape == null or _tape.path != _path or not _tape.has(_star):
		var ids: Array[String] = [_star]
		ids.append_array(others)
		var looks: Array[Dictionary] = []
		for id in ids:
			looks.append(Career.now.ship.duplicate() if id == Career.YOU else {"ship": id, "name": Fleet.all()[id].name})
		_tape = RaceTape.staged(ids, looks, _path, _map.layout)
		_from = 0.0
	else:
		_from = _tape.best(_star)
	_cast = _tape.near(_star, _from)
	_cast.push_front(_star)
	_side = -1.0 if _tape.across_at(_star, _from + float(CAMERAS.post)) > 0.0 else 1.0
	_find_seat()
	for one: Dictionary in _ships.values():
		(one.node as Node3D).hide()


## The first seat they come past with enough time before and after.
func _find_seat() -> void:
	_seat = {}
	for i in range(roundi(CROWD.x * 10.0), roundi((RaceTape.LONG - CROWD.y) * 10.0)):
		var now := _from + i * 0.1
		if now + CROWD.y > _tape.end_of(_star):
			return
		var s := fposmod(_tape.raced_at(_star, now), _map.layout.length)
		for seat in _seats.seats:
			if absf(_seats.past(seat, s)) < 25.0 and _tape.ship_at(_star, now).origin.distance_to(seat.eye) < CROWD_NEAR:
				var before := fposmod(_tape.raced_at(_star, now - CROWD.x), _map.layout.length)
				if _seats.sees(seat, before) and _seats.sees(seat, fposmod(_tape.raced_at(_star, now + CROWD.y), _map.layout.length)):
					_seat = seat
					_seat_time = Vector2(i * 0.1 - CROWD.x, i * 0.1 + CROWD.y)
					_seat_time = Vector2(_to_cut(_seat_time.x, -1.0), _to_cut(_seat_time.y, 1.0))
					return


## Moves an end of the time from the seat to the cut that is just outside of it, or, if that
## can't be seen from there, further away from it.
func _to_cut(end: float, way: float) -> float:
	for cut: float in CAMERAS.values() + [RaceTape.LONG]:
		var out := (cut - end) * way
		if out > 0.0 and out < SHORTEST:
			var there := fposmod(_tape.raced_at(_star, _from + cut), _map.layout.length)
			return cut if _seats.sees(_seat, there) else cut - way * SHORTEST
	return end


## Draws the picture as it is `time` seconds after its start.
func draw(time: float) -> void:
	# Whoever is wrecked at the end of it is seen until then.
	var now := minf(_from + time, _tape.end_of(_star))
	for id in _cast:
		var ship: Node3D = _ships[id].node
		ship.visible = _tape.is_there(id, now)
		if ship.visible:
			ship.transform = _tape.ship_at(id, now).scaled_local(Vector3.ONE * Ship.SIZE)
	_see(time, now)
	_show(_tape.raced_at(_star, now))


## What flies along with them has its up from their road, so that it is right in a loop and in
## the air too. See RaceFilm.
func _see(time: float, now: float) -> void:
	var here := _tape.ship_at(_star, now)
	if _seat and time >= _seat_time.x and time < _seat_time.y:
		var eye: Vector3 = _seat.eye
		# Whoever films it turns a little late.
		var at := _tape.ship_at(_star, maxf(now - 0.04, 0.0)).origin
		_camera.fov = CrowdSeats.fov_at(eye.distance_to(at))
		_look(eye, at + Vector3.UP * 0.6, Vector3.UP)
		return
	var way := _tape.ship_at(_star, now + AROUND).origin - _tape.ship_at(_star, now - AROUND).origin
	var up := _tape.up_at(_star, now - AROUND) + _tape.up_at(_star, now) + _tape.up_at(_star, now + AROUND)
	if way.length() < 2.0:
		way = -here.basis.z
	if way.cross(up).length() < 0.1:
		up = here.basis.y
	var there := Transform3D(Basis.looking_at(way, up), here.origin)
	var which := "drone"
	for id: String in CAMERAS:
		if time >= CAMERAS[id]:
			which = id
	var ends: float = {"drone": CAMERAS.post, "post": CAMERAS.chaser, "chaser": RaceTape.LONG}[which]
	var road := _map.layout
	var s := fposmod(_tape.raced_at(_star, now), road.length)
	var roofed: bool = road.piece_at(s).get("tunnel", false) or road.in_pipe(s)
	if which == "post":
		# It stands where they come past in the middle of the shot.
		var half := (CAMERAS.post + CAMERAS.chaser) * 0.5
		var eye := RaceFilm.post(road, _tape.raced_at(_star, minf(_from + half, _tape.end_of(_star))), _side)
		if not roofed and not road.in_pipe(fposmod(s + 100.0, road.length)) and eye.distance_to(here.origin) < 420.0:
			_camera.fov = RaceFilm.zoom(eye.distance_to(here.origin))
			_look(eye, here.origin, Vector3.UP)
			return
	var shot := RaceFilm.beside(which != "chaser", (time - float(CAMERAS[which])) / (ends - float(CAMERAS[which])), _side, _tape.across_at(_star, now), roofed, road.in_pipe(s))
	var from: Vector3 = shot[0]
	from.z = RaceFilm.reach(road, s, from.z)
	_camera.fov = shot[2]
	_look(there * from, there * (shot[1] as Vector3), there.basis.y)
