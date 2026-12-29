class_name ReplayScreen
extends Node3D
## A race that was driven, shown again (see RaceRecorder and Replays): every ship just as it
## flew, with the weather, the hazards and the wrecks. It can be stopped, moved to any moment and
## slowed down, seen by several cameras, and any ship can be followed. ReplayBar is what there
## is to press.

const MENU_SCENE := "res://scenes/menu.tscn"
## The cameras, in their order.
const CAMERAS: Array[String] = ["TV", "Behind", "Beside the road", "Drone", "Nose", "From above"]
const SPEEDS: Array[float] = [0.1, 0.25, 0.5, 1.0, 2.0, 4.0]
## TV has each of these for so long (s), one after another.
const SHOTS: Array[String] = ["Beside the road", "Drone", "Behind", "Beside the road", "Chaser"]
const SHOT := 5.0
## A camera beside the road has the ship for so long (s), and never from further away than this (m).
const POST := 2.5
const POST_NEAR := 350.0
## It stands this much higher than in the films of the career, to see over what is beside the road (m).
const POST_HIGH := 6.0
## Behind the ship and above it (m), the angle, and how quickly it turns after it.
const BEHIND := Vector2(10.5, 3.4)
const WIDE := 88.0
const ABOVE := 95.0
const TURNS := 10.0
## Seconds before and after now that say which way a ship is going.
const AROUND := 0.05

## The file to show, for the next time this opens.
static var wanted := ""

var is_playing := true
## Which of SPEEDS and of CAMERAS.
var pace := 3
var view := 0
## Seconds since the first note, and how many there are.
var time := 0.0
var long := 0.0
var track: Track
## The ship that is followed, as its number in the file.
var star := 0
var about := {}

var _notes := PackedFloat32Array()
var _count := 0
## How many ships there are.
var _many := 0
## Seconds between two notes.
var _every := 0.05
var _from := 0.0
var _ships: Array[Ship] = []
var _roads: Array[TrackLayout] = []
## By ship: how far it had raced at each note (m), and the note from which on it was home.
var _raced: Array[PackedFloat32Array] = []
var _home: Array[int] = []
var _seen: Array[bool] = []
var _weather := Weather.new()
var _hazards: Hazards
var _hazards_at := 0.0
var _sound := ShipSound.new()
var _bang := AudioStreamPlayer.new()
var _wrecks: Array[ShipWreck] = []
var _way := Vector3.ZERO
var _up := Vector3.UP
var _last_shot := ""
var _path := ""
@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	_path = TrackLayout.current_path
	track = Loader.take(_path)
	about = RaceRecorder.read(wanted)
	if track == null:
		var layout := TrackLayout.load_file(_path)
		if layout.errors.is_empty():
			track = Track.new()
			track.build(layout)
	if track:
		add_child(track)
	if track == null or not _is_sound():
		push_warning("This replay can't be shown: " + wanted)
		about = {}
		leave.call_deferred()
		return
	_read()
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	$Sun.directional_shadow_max_distance = Settings.of("shadow_far")
	add_child(_weather)
	_weather.start(Weather.plan_of(track.layout), $WorldEnvironment, $Sun, _camera, _ships[star], track.outside, track.layout.look())
	track.set_target(func() -> Ship: return _ships[star])
	_begin_hazards()
	add_child(_sound)
	_sound.start()
	_bang.stream = load("res://assets/audio/explosion.ogg")
	_bang.bus = "Effects"
	_bang.max_polyphony = 6
	add_child(_bang)
	Music.suit(track.layout.difficulty)
	Music.play("race", true)
	var bar := ReplayBar.new()
	bar.screen = self
	add_child(bar)
	_show(0.0)


## It can be somebody else's file, or a broken one.
func _is_sound() -> bool:
	if not about.get("ships") is Array or about.ships.is_empty() or about.get("size") != RaceRecorder.SIZE or int(about.get("every", 0)) < 1:
		return false
	return about.notes.size() >= about.ships.size() * RaceRecorder.SIZE * 2


func _read() -> void:
	_notes = about.notes
	about.erase("notes")
	_every = float(about.every) / Engine.physics_ticks_per_second
	_from = float(about.get("from", 0.0))
	_many = about.ships.size()
	_count = _notes.size() / (_many * RaceRecorder.SIZE)
	long = (_count - 1) * _every
	_roads = track.layout.roads()
	for k in _many:
		var one: Dictionary = about.ships[k]
		if one.get("player", false):
			star = k
		var ship := Ship.new()
		# Nobody flies it.
		ship.remote = true
		ship.racer = str(one.get("id", ""))
		ship.look = one.look
		ship.layout = track.layout
		add_child(ship)
		ship.set_physics_process(false)
		_ships.append(ship)
		_seen.append(true)
		_measure(k)


## How far a ship had raced at each note, all laps together, by whichever road.
func _measure(k: int) -> void:
	var lap := track.layout.length
	var far := PackedFloat32Array()
	far.resize(_count)
	var home := _count
	var last := 0.0
	for i in _count:
		var at := _note(k, i)
		var road := _road_of(int(_notes[at + 8]))
		var s := _notes[at + 7]
		if road.parent:
			s = lerpf(road.from_s, road.to_s, s / road.length)
		if i == 0:
			# On the grid, which is before the line on most maps.
			last = s - lap if s > lap * 0.5 and _from < 5.0 else s
		else:
			last += wrapf(s - last, -lap * 0.5, lap * 0.5)
		far[i] = last
		if home == _count and int(_notes[at + 8]) & RaceRecorder.HOME:
			home = i
	_raced.append(far)
	_home.append(home)


func _note(k: int, i: int) -> int:
	return (i * _many + k) * RaceRecorder.SIZE


## The road a ship is on, or the lap where the file doesn't say.
func _road_of(what: int) -> TrackLayout:
	var which := what / RaceRecorder.ROAD - 1
	return _roads[which] if which >= 0 and which < _roads.size() else track.layout


func _spot(k: int, i: int) -> Vector3:
	var at := _note(k, clampi(i, 0, _count - 1))
	return Vector3(_notes[at], _notes[at + 1], _notes[at + 2])


func _turn(k: int, i: int) -> Quaternion:
	var at := _note(k, clampi(i, 0, _count - 1)) + 3
	return Quaternion(_notes[at], _notes[at + 1], _notes[at + 2], _notes[at + 3]).normalized()


func _index(when: float) -> int:
	return clampi(int(when / _every), 0, _count - 2)


func _what(k: int, when: float) -> int:
	return int(_notes[_note(k, clampi(int(when / _every), 0, _count - 1)) + 8])


func _spot_at(k: int, when: float) -> Vector3:
	var i := _index(when)
	return _spot(k, i).cubic_interpolate(_spot(k, i + 1), _spot(k, i - 1), _spot(k, i + 2), clampf(when / _every - i, 0.0, 1.0))


func _turn_at(k: int, when: float) -> Quaternion:
	var i := _index(when)
	return _turn(k, i).slerp(_turn(k, i + 1), clampf(when / _every - i, 0.0, 1.0))


func _raced_at(k: int, when: float) -> float:
	var i := _index(when)
	return lerpf(_raced[k][i], _raced[k][i + 1], clampf(when / _every - i, 0.0, 1.0))


func _process(delta: float) -> void:
	if about.is_empty():
		return
	var step := delta * SPEEDS[pace] if is_playing else 0.0
	var next := minf(time + step, long)
	if next >= long:
		is_playing = false
	time = next
	_show(step)


## To another moment, forward or back.
func go_to(when: float) -> void:
	time = clampf(when, 0.0, long)
	for wreck in _wrecks:
		if is_instance_valid(wreck):
			wreck.queue_free()
	_wrecks.clear()
	for k in _ships.size():
		_seen[k] = _is_seen(_what(k, time))
	if _hazards and _from + time < _hazards_at:
		_begin_hazards()
	_way = Vector3.ZERO


func play(on: bool) -> void:
	if on and time >= long:
		go_to(0.0)
	is_playing = on
	for wreck in _wrecks:
		if is_instance_valid(wreck):
			wreck.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func change_view(by: int) -> void:
	view = posmod(view + by, CAMERAS.size())
	_way = Vector3.ZERO


## Another ship, by who is next to this one in the race.
func change_star(by: int) -> void:
	var list := order()
	star = list[posmod(list.find(star) + by, list.size())]
	_way = Vector3.ZERO


## The numbers of the ships, first to last, as they are now.
func order() -> Array[int]:
	var worth := {}
	var i := roundi(time / _every)
	for k in _ships.size():
		var done: float = about.ships[k].get("time", 0.0)
		worth[k] = 1e9 - (done if done > 0.0 else float(_home[k])) if i >= _home[k] else _raced[k][clampi(i, 0, _count - 1)]
	var list: Array[int] = []
	list.assign(worth.keys())
	list.sort_custom(func(a: int, b: int) -> bool: return worth[a] > worth[b])
	return list


func lap_of(k: int) -> int:
	return maxi(floori(_raced_at(k, time) / track.layout.length) + 1, 1)


## Over the ground (m/s).
func speed_of(k: int) -> float:
	var from := maxf(time - AROUND, 0.0)
	var to := minf(time + AROUND, long)
	return _spot_at(k, from).distance_to(_spot_at(k, to)) / maxf(to - from, 0.001) if _is_seen(_what(k, time)) else 0.0


## What the race screen says it is for the ship that is followed (km/h).
func speed_shown() -> float:
	return _ships[star].real_speed() * Hud.SPEED_SHOWN


func name_of(k: int) -> String:
	var one: Dictionary = about.ships[k]
	if str(one.get("name", "")):
		return str(one.name)
	return "You" if one.get("player", false) else str(one.look.get("name", ""))


## Tapes from before they said it only know who is alive.
func _is_seen(what: int) -> bool:
	return what & RaceRecorder.SEEN != 0 if what >= RaceRecorder.SEEN else what & RaceRecorder.ALIVE != 0


## Puts everything where it was at this time. `step` is how far it has moved on (s).
func _show(step: float) -> void:
	for k in _ships.size():
		var ship := _ships[k]
		var what := _what(k, time)
		var is_there := _is_seen(what)
		ship.visible = is_there
		var spot := _spot_at(k, time)
		if is_there:
			ship.transform = Transform3D(Basis(_turn_at(k, time)), spot)
		ship.alive = what & RaceRecorder.ALIVE != 0
		ship.boosting = what & RaceRecorder.BOOSTING != 0 and ship.alive
		ship.layout = _road_of(what)
		ship.s = clampf(_notes[_note(k, _index(time)) + 7], 0.0, ship.layout.length - 0.01)
		ship.lap = lap_of(k) if k == star else 1
		ship.velocity = Vector2(speed_of(k) / (Ship.RUSH * track.layout.big), 0.0)
		ship.controls.throttle = float(ship.alive)
		if step > 0.0:
			if _seen[k] and not is_there:
				_blow_up(k)
			ship._animate_flames(ship.controls.throttle, step)
			ship._kick_up()
		_seen[k] = is_there
	_weather.look_at_ship(_ships[star])
	if _hazards:
		_hazards_at = _from + time
		_hazards.show_at(_hazards_at)
	_film(step)
	for player: AudioStreamPlayer in _sound.get_children():
		player.stream_paused = not is_playing
	if step > 0.0:
		_sound.follow(_ships[star], true, step)


func _begin_hazards() -> void:
	if _hazards:
		remove_child(_hazards)
		_hazards.queue_free()
		_hazards = null
	if Hazards.is_sound(about.get("hazards")):
		_hazards = Hazards.new()
		add_child(_hazards)
		_hazards.play_back(track, about.hazards)


func _blow_up(k: int) -> void:
	var ship := _ships[k]
	var last := maxf(time - _every * 2.0, 0.0)
	var speed := (_spot_at(k, last) - _spot_at(k, maxf(last - AROUND, 0.0))) / AROUND
	ship.position = _spot_at(k, last)
	var away := ship.position.distance_to(_camera.position)
	if away > 1500.0:
		return
	var wreck := ShipWreck.new()
	wreck.blast.connect(func(size: float) -> void:
		_bang.volume_db = linear_to_db(clampf(size * (1.0 - away / 1500.0), 0.001, 1.0))
		_bang.play())
	track.make_solid(ship.position, speed)
	add_child(wreck)
	wreck.explode(ship.body(), ship.parts, ship.layout, ship.s, speed, "", k == star)
	_wrecks.append(wreck)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		if is_instance_valid(wreck):
			_wrecks.erase(wreck)
			wreck.queue_free())


# --- The cameras ---

func _film(step: float) -> void:
	var shot := CAMERAS[view]
	var share := 0.5
	if shot == "TV":
		var at := time / SHOT
		shot = SHOTS[int(at) % SHOTS.size()]
		share = fposmod(at, 1.0)
	elif shot == "Drone":
		share = 0.5 + 0.35 * sin(time * 0.7)
	if shot != _last_shot:
		_way = Vector3.ZERO
		_last_shot = shot
	var road := _ships[star].layout
	var here := _spot_at(star, time)
	var spot := road.locate(here, _ships[star].s)
	var frame := road.on_road(clampf(spot.x, 0.0, road.length - 0.01), spot.y)
	var way := _spot_at(star, minf(time + AROUND, long)) - _spot_at(star, maxf(time - AROUND, 0.0))
	if way.length() < 0.5:
		way = -frame.basis.z
	var up := frame.basis.y
	if way.cross(up).length() < 0.1 * way.length():
		up = _ships[star].basis.y
	# As the notes are only so close together, both are smoothed. Another camera begins afresh.
	var firm := 1.0 if _way == Vector3.ZERO or step <= 0.0 and not is_playing else 1.0 - exp(-TURNS * maxf(step, get_process_delta_time() * 0.2))
	_way = _way.lerp(way.normalized(), firm).normalized()
	_up = _up.lerp(up, firm).normalized()
	var there := Transform3D(Basis.looking_at(_way, _up), here)
	var piece: Dictionary = road.piece_at(spot.x)
	var tube := road.in_pipe(spot.x)
	var roofed: bool = piece.get("tunnel", false) or tube
	match shot:
		"Behind":
			var back := RaceFilm.reach(road, spot.x, BEHIND.x)
			_see(there * Vector3(0.0, BEHIND.y, back), there * Vector3(0.0, 1.0, -20.0), there.basis.y, WIDE)
		"Nose":
			var ship := _ships[star]
			_see(ship.transform * Vector3(0.0, 1.1, -1.4), ship.transform * Vector3(0.0, 0.9, -20.0), ship.basis.y, WIDE + 10.0)
		"From above":
			var high := 5.0 if roofed else ABOVE
			_see(here + there.basis.y * high + there.basis.z * (12.0 if roofed else 30.0), here - there.basis.z * 14.0, there.basis.y if roofed else -there.basis.z, 58.0)
		"Beside the road":
			if not _from_beside(road, spot.x, here, roofed):
				_beside(false, share, spot, road, there, roofed, tube)
		_:
			_beside(shot == "Drone", share, spot, road, there, roofed, tube)
	# The player's own ship would hide the road from its nose.
	_ships[star].visible = _ships[star].visible and shot != "Nose"


func _beside(drone: bool, share: float, spot: Vector2, road: TrackLayout, there: Transform3D, roofed: bool, tube: bool) -> void:
	var side := -1.0 if spot.y > 0.0 else 1.0
	var film := RaceFilm.beside(drone, share, side, spot.y, roofed, tube)
	var from: Vector3 = film[0]
	from.z = RaceFilm.reach(road, spot.x, from.z)
	_see(there * from, there * (film[1] as Vector3), there.basis.y, film[2])


## From where it comes past in the middle of this shot. False if there is nothing to see from there.
func _from_beside(road: TrackLayout, s: float, here: Vector3, roofed: bool) -> bool:
	if roofed:
		return false
	var middle := clampf((floorf(time / POST) + 0.5) * POST, 0.0, long)
	var i := _index(middle)
	var then := _road_of(int(_notes[_note(star, i) + 8]))
	var past := _notes[_note(star, i) + 7]
	if then.in_pipe(past) or then.piece_at(past).get("tunnel", false):
		return false
	var side := -1.0 if int(time / POST) % 2 else 1.0
	# Over the edge of the road, inside of what stands along it.
	var ground := then.on_road(clampf(past, 0.0, then.length - 0.01), 0.0).basis
	var eye := RaceFilm.post(then, past, side) + ground.y * POST_HIGH - ground.x * side * (RaceFilm.POST.x - Track.ROAD_HALF_WIDTH + 1.0)
	var away := eye.distance_to(here)
	if away > POST_NEAR or then != road or _is_hidden(road, past, eye, s, here):
		return false
	_see(eye, here, Vector3.UP, RaceFilm.zoom(away))
	return true


## Whether the road itself is between a camera beside it and a ship, as over a rise.
func _is_hidden(road: TrackLayout, from: float, eye: Vector3, to: float, here: Vector3) -> bool:
	var way := wrapf(to - from, -road.length * 0.5, road.length * 0.5) if road == track.layout else to - from
	for i in range(1, 12):
		var share := i / 12.0
		var ground := road.on_road(fposmod(from + way * share, road.length), 0.0)
		if (eye.lerp(here, share) - ground.origin).dot(ground.basis.y) < 0.3:
			return true
	return false


func _see(eye: Vector3, at: Vector3, up: Vector3, angle: float) -> void:
	_camera.fov = angle
	if (at - eye).cross(up).length() < 0.01:
		up = _camera.basis.y
	_camera.look_at_from_position(eye, at, up)


func leave() -> void:
	set_process(false)
	Loader.go(MENU_SCENE, func() -> void:
		if track:
			track.set_target(Callable())
			Loader.give_back(_path, track))
