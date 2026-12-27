class_name RaceReplay
extends RaceView
## The best seconds of somebody in the last race of the career, for the big screen in the
## hall: them and whoever was near, just as they flew (see RaceTape). Without a race to show,
## or for somebody who wasn't in it, a run is staged on a map that is ready.

const PICTURE := Vector2i(960, 480)
## When each camera takes over, in seconds.
const CAMERAS := {"ahead": 0.0, "beside": 2.4, "behind": 4.6}
## Seconds before and after now that say which way they are going.
const AROUND := 0.3

## Who it is about, what is played, and from when on.
var _star := ""
var _tape: RaceTape
var _from := 0.0
## Everybody in the picture, and on which side of them there is more road.
var _cast: Array[String] = []
var _side := 1.0
## Every ship that was in the picture so far, as {look, node}.
var _ships := {}


func _init() -> void:
	super()
	size = PICTURE


func is_on() -> bool:
	if _map == null and not Loader.busy():
		_path = _pick_map()
	return super()


## The one of the last race, or else one of the cup the player is in, or any that is ready.
static func _pick_map() -> String:
	if _last() and Loader.map_ready(_last().path):
		return _last().path
	for cup: Dictionary in [Career.best_cup()] + Career.CUPS:
		var ready_now: Array = cup.tracks.map(Career.track_path).filter(Loader.map_ready)
		if ready_now:
			return ready_now.pick_random()
	return ""


## The last race, unless it was one of another career.
static func _last() -> RaceTape:
	return RaceTape.last if Career.now.races > 0 else null


func _begin() -> void:
	super()
	# Drawn the same way as in a race, so that the graphics card knows all of it already.
	msaa_3d = get_window().msaa_3d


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
	_tape = _last()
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
	_side = -1.0 if _tape.across_at(_star, _from + float(CAMERAS.beside)) > 0.0 else 1.0
	for one: Dictionary in _ships.values():
		(one.node as Node3D).hide()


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


## The cameras fly along with them, and up is up from their road, so that they are right in
## a loop and in the air too.
func _see(time: float, now: float) -> void:
	var here := _tape.ship_at(_star, now)
	var way := _tape.ship_at(_star, now + AROUND).origin - _tape.ship_at(_star, now - AROUND).origin
	var up := _tape.up_at(_star, now - AROUND) + _tape.up_at(_star, now) + _tape.up_at(_star, now + AROUND)
	if way.length() < 2.0:
		way = -here.basis.z
	if way.cross(up).length() < 0.1:
		up = here.basis.y
	var there := Transform3D(Basis.looking_at(way, up), here.origin)
	var which := "ahead"
	for id: String in CAMERAS:
		if time >= CAMERAS[id]:
			which = id
	var since := time - float(CAMERAS[which])
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	match which:
		"ahead":
			_camera.fov = 46.0
			from = Vector3(_side * (4.6 - since * 0.9), 2.7, -11.5 - since * 0.7)
			to = Vector3(_side * -0.6, 0.7, 6.0)
		"beside":
			_camera.fov = 48.0
			from = Vector3(_side * (9.0 + since * 0.5), 1.7 + since * 0.2, 2.6 - since * 2.2)
			to = Vector3(0, 0.5, 0.4 - since * 0.5)
		"behind":
			_camera.fov = 56.0
			from = Vector3(_side * (2.4 - since * 0.9), 4.6 + since * 0.5, 12.0 + since * 1.2)
			to = Vector3(0, 0.4, -12.0)
	_look(there * from, there * to, there.basis.y)
