class_name RaceSounds
extends Node3D
## What a race sounds like round the ship that is looked at: a rush of air for what hangs
## low over the road and for tunnel mouths, the engines of the nearest other ships, the boom of the sound barrier,
## an echo in tunnels, and music that gets thin in the air.

const RUSH := preload("res://assets/audio/pass_large.wav")
const REACTOR := preload("res://assets/audio/reactor.wav")
## How long it takes until it is loudest (s): so much earlier it has to start.
const PEAK := 0.47
## Which of Track.passes() rush by: only the largest. How loud, and the seconds between two.
const LARGE := 2
const LOUD := 0.55
const RUSH_APART := 1.5
## Below the first speed (m/s) nothing rushes past, from the second on it is as loud as it gets.
const HEARD := Vector2(45.0, 135.0)
## By SpeedFeel.TO: how much shorter and higher that rush is, how much louder as a share, and the
## seconds between two.
const FAST_PITCH := 0.3
const FAST_LOUD := 0.2
const FAST_APART := 1.0
## So many seconds into a race nobody breaks the sound barrier to see or hear.
const NO_BOOMS := 60.0
## How many other ships are heard, and how far away (m).
const SHIPS := 3
const FAR := 150.0
## How much the engine of a ship going by falls in pitch, and how much quicker or slower than
## the player it has to be for all of it (m/s).
const FALLS := 0.24
const QUICK := 40.0
## Seconds in the air until the music starts to thin, and what is then cut from below (Hz).
const THIN_AFTER := 0.25
const THIN := 520.0
const ECHO := 0.32
## From the audience: how far away ships are heard (m), how near they are as loud as they get,
## and how much their pitch can change as they go by. Whoever is faster than sound isn't heard
## until they are past, and then with the two bangs of nose and tail, never sooner after one
## another than this (s).
const CROWD_FAR := 430.0
const CROWD_NEAR := 45.0
const CROWD_PITCH := Vector2(0.62, 1.45)
const BANGS_APART := 0.45

var camera: ChaseCamera
var barrier := SoundBarrier.new()

var _racers: Racers
var _roads := {}
var _passing: AudioStreamPlayer3D
var _since_rush := 100.0
var _engines: Array[AudioStreamPlayer3D] = []
## Whose engine each of those is.
var _whose: Array[Ship] = [null, null, null]
var _boom := AudioStreamPlayer.new()
var _bang: AudioStreamPlayer3D
var _since_bang := 100.0
## Whether each ship could be heard at the seat a moment ago.
var _heard := {}
var _seat_at := Vector3.INF
var _seen: Ship
var _seen_road: TrackLayout
var _reached := 0.0
var _airborne := 0.0
var _echo := 0.0
var _thin := 0.0
## What this has put on the buses: [bus, effect].
var _put: Array[Array] = []
var _thinner := AudioEffectHighPassFilter.new()
var _echoes: Array[AudioEffectReverb] = []


func start(new_camera: ChaseCamera, track: Track, racers: Racers) -> void:
	camera = new_camera
	camera.feel.racers = racers
	_racers = racers
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_roads[track.layout.lap()] = track.passes().filter(func(thing: Vector3) -> bool: return int(thing.z) == LARGE)
	_passing = _player(RUSH)
	for i in SHIPS:
		var player := _player(REACTOR)
		player.volume_db = -80.0
		_engines.append(player)
	_boom.stream = preload("res://assets/audio/barrier.wav")
	_boom.bus = "Effects"
	_boom.max_polyphony = 2
	_bang = _player(preload("res://assets/audio/double_boom.wav"))
	_bang.bus = "Effects"
	add_child(_boom)
	add_child(barrier)
	barrier.broken.connect(func(size: float) -> void:
		if camera.in_crowd():
			return
		_boom.volume_db = linear_to_db(size)
		_boom.play()
		camera.add_shake(0.5 * size)
		if _seen == camera.ship:
			Prompts.rumble(minf(0.7 * size, 1.0), 0.5 * size, 0.35))


## It sits right by the ear, so that only the side it comes from counts.
func _player(stream: AudioStream) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "Passing"
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	player.attenuation_filter_cutoff_hz = 20500.0
	player.max_polyphony = 4
	player.panning_strength = 1.0
	add_child(player)
	return player


func _enter_tree() -> void:
	_thinner.cutoff_hz = 20.0
	_put_on("Music", _thinner)
	for bus: String in ["Engine", "Effects", "Passing"]:
		var echo := AudioEffectReverb.new()
		echo.room_size = 0.72
		echo.damping = 0.35
		echo.predelay_msec = 45.0
		echo.wet = 0.0
		_put_on(bus, echo)
		_echoes.append(echo)


func _put_on(bus: String, effect: AudioEffect) -> void:
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), effect)
	_put.append([bus, effect])


func _exit_tree() -> void:
	for one in _put:
		var bus := AudioServer.get_bus_index(one[0])
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == one[1]:
				AudioServer.remove_bus_effect(bus, i)
	_put.clear()
	_echoes.clear()


## The music of the pause menu is as it always is.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_thinner.cutoff_hz = 20.0


func again() -> void:
	barrier.clear()
	_boom.stop()
	_seen = null
	_airborne = 0.0


func _process(delta: float) -> void:
	var ship := camera.ship
	if ship == null or ship.layout == null:
		return
	global_transform = camera.get_global_transform_interpolated()
	# Off the grid 32 ships go through every Mach at once, so nobody's shows for a while.
	barrier.watch(ship, delta, ship != _seen or _racers != null and _racers.clock < NO_BOOMS)
	_airborne = _airborne + delta if ship.airborne and ship.alive and not camera.in_crowd() else 0.0
	_thin = move_toward(_thin, 1.0 if _airborne > THIN_AFTER else 0.0, delta * (1.6 if _airborne > 0.0 else 4.0))
	_thinner.cutoff_hz = 20.0 * pow(THIN / 20.0, smoothstep(0.0, 1.0, _thin))
	var road := ship.layout
	var s := fposmod(ship.s, road.length)
	var crowd := camera.in_crowd()
	var roofed: bool = road.piece_at(s).get("tunnel", false) or road.in_pipe(s)
	_echo = move_toward(_echo, 1.0 if roofed and not crowd else 0.0, delta * 3.5)
	for echo in _echoes:
		echo.wet = ECHO * _echo
	if crowd:
		_hear_from_crowd(delta)
	else:
		_heard.clear()
		_seat_at = Vector3.INF
		_pass_by(ship, s, delta)
		_hear_ships(ship)
	_seen = ship
	_seen_road = road


## Everything has to be heard loudest just as it goes past the camera, so it starts before.
func _pass_by(ship: Ship, s: float, delta: float) -> void:
	var road := ship.layout
	var speed := ship.speed() if ship.alive else 0.0
	var loud := smoothstep(HEARD.x, HEARD.y, speed)
	var past := SpeedFeel.beyond(ship) if ship.alive else 0.0
	var pitch := lerpf(0.8, 1.15, minf(speed / 200.0, 1.0)) + FAST_PITCH * past
	var over := Ship.RUSH * road.big
	var to := s + speed * over * PEAK / pitch
	var from := _reached
	_reached = to
	_since_rush += delta
	# Nothing on the first look at a road or after a jump along it. A new lap is no jump.
	if from - to > road.length * 0.5:
		from -= road.length
	if ship != _seen or road != _seen_road or loud <= 0.0 or to <= from or to - from > maxf(speed * over * delta * 4.0, 30.0) or _since_rush < lerpf(RUSH_APART, FAST_APART, minf(past, 1.0)):
		return
	for thing: Vector3 in _roads.get(road, []):
		var at := thing.x
		if at > from and at <= to or at + road.length > from and at + road.length <= to or at - road.length > from and at - road.length <= to:
			_since_rush = 0.0
			_passing.position = Vector3(thing.y * 1.4, 0.4, -0.5)
			_passing.pitch_scale = pitch * randf_range(0.93, 1.07)
			_passing.volume_db = linear_to_db(loud * LOUD * (1.0 + FAST_LOUD * past))
			_passing.play()
			return


## Ships as somebody beside the road hears them: what is heard now left them a moment ago, when
## they were somewhere else.
func _hear_from_crowd(delta: float) -> void:
	_since_bang += delta
	if _racers == null:
		return
	if camera.global_position.distance_squared_to(_seat_at) > 1.0:
		_heard.clear()
		_seat_at = camera.global_position
	var near: Array[Dictionary] = []
	for other in _racers.order:
		if not other.alive or not other.visible or other.global_position.distance_squared_to(_seat_at) > CROWD_FAR * CROWD_FAR:
			_heard.erase(other)
			continue
		var way := -other.global_basis.z * other.real_speed() - (camera.film_moves if camera.filmed else Vector3.ZERO)
		var sound := sound_from(other.global_position - _seat_at, way)
		if sound and _heard.get(other, true) == false and _since_bang > BANGS_APART:
			_since_bang = 0.0
			_place(_bang, sound.from)
			_bang.volume_db = linear_to_db(clampf(CROWD_NEAR * 1.6 / maxf(sound.away, 1.0), 0.05, 1.0))
			_bang.pitch_scale = randf_range(0.94, 1.06)
			_bang.play()
		_heard[other] = not sound.is_empty()
		if sound:
			sound.ship = other
			near.append(sound)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.away < b.away)
	near.resize(mini(near.size(), SHIPS))
	for i in SHIPS:
		if not near.any(func(sound: Dictionary) -> bool: return sound.ship == _whose[i]):
			_whose[i] = null
	for sound in near:
		if not _whose.has(sound.ship):
			_whose[_whose.find(null)] = sound.ship
	for i in SHIPS:
		var player := _engines[i]
		if _whose[i] == null:
			if player.playing:
				player.stop()
			continue
		var other := _whose[i]
		var sound: Dictionary = near[near.find_custom(func(one: Dictionary) -> bool: return one.ship == other)]
		var pace := other.speed() / other.stats.fast_speed
		var own := 0.91 + 0.18 * float(hash(other.get_index()) % 100) / 100.0
		player.pitch_scale = maxf(ShipSound.hum_at(pace, 1.45 if other.boosting else 1.0) * own * float(sound.pitch), 0.1)
		player.volume_db = linear_to_db(maxf(1.3 * (0.3 + 0.7 * minf(pace, 1.0)) * CROWD_NEAR / Vector2(sound.away, CROWD_NEAR).length() * pow(maxf(1.0 - sound.away / (CROWD_FAR * 1.6), 0.0), 1.2), 0.0001))
		_place(player, sound.from)
		if not player.playing:
			player.play(randf() * player.stream.get_length())


## Puts a sound right by the ear, on the side this is on, as seen from the ear.
func _place(player: AudioStreamPlayer3D, from: Vector3) -> void:
	player.position = to_local(global_position + from).normalized() * 1.5 if from.length() > 0.5 else Vector3.ZERO


## What is heard now of something that is at `at` from the ear and goes this way (m/s):
## {from: where it was then, away: how far that is, pitch}, or nothing if its sound is still
## on the way.
static func sound_from(at: Vector3, way: Vector3) -> Dictionary:
	# After t seconds sound has come as far as the ship was away then: |at - way t| = SPEED t.
	var a := way.length_squared() - SoundBarrier.SPEED * SoundBarrier.SPEED
	var b := -2.0 * at.dot(way)
	var c := at.length_squared()
	var t := -1.0
	if absf(a) < 1.0:
		t = -c / b if b < 0.0 else -1.0
	else:
		var root := b * b - 4.0 * a * c
		if root >= 0.0:
			var one := (-b - sqrt(root)) / (2.0 * a)
			var two := (-b + sqrt(root)) / (2.0 * a)
			t = minf(one, two) if minf(one, two) > 0.0 else maxf(one, two)
	if t <= 0.0:
		return {}
	var from := at - way * t
	var away := maxf(from.length(), 0.1)
	# How fast it came nearer then.
	var nears := -from.dot(way) / away
	return {"from": from, "away": away, "pitch": clampf(1.0 / maxf(absf(1.0 - nears / SoundBarrier.SPEED), 0.01), CROWD_PITCH.x, CROWD_PITCH.y)}


## The nearest few, each with its own voice: louder the nearer, and lower once it is past.
func _hear_ships(ship: Ship) -> void:
	if _racers == null:
		return
	var near: Array[Ship] = []
	for other in _racers.order:
		if other != ship and other.alive and other.visible and other.global_position.distance_squared_to(ship.global_position) < FAR * FAR:
			near.append(other)
	near.sort_custom(func(a: Ship, b: Ship) -> bool: return a.global_position.distance_squared_to(ship.global_position) < b.global_position.distance_squared_to(ship.global_position))
	near.resize(mini(near.size(), SHIPS))
	for i in SHIPS:
		if not near.has(_whose[i]):
			_whose[i] = null
	for other in near:
		if not _whose.has(other):
			_whose[_whose.find(null)] = other
	var forward := -ship.global_basis.z
	for i in SHIPS:
		var other := _whose[i]
		var player := _engines[i]
		if other == null:
			if player.playing:
				player.stop()
			continue
		var way := other.global_position - ship.global_position
		var ahead := way.dot(forward)
		var apart := way.length()
		var quicker := other.speed() - ship.speed()
		var going := ahead / Vector2(ahead, 14.0).length() * clampf(quicker / QUICK, -1.0, 1.0)
		var pace := other.speed() / other.stats.fast_speed
		var own := 0.91 + 0.18 * float(hash(other.get_index()) % 100) / 100.0
		player.pitch_scale = maxf(ShipSound.hum_at(pace, 1.45 if other.boosting else 1.0) * own * (1.0 - FALLS * going), 0.1)
		player.volume_db = linear_to_db(maxf(1.3 * (0.3 + 0.7 * minf(pace, 1.0)) * 9.0 / Vector2(apart, 9.0).length() * pow(maxf(1.0 - apart / FAR, 0.0), 1.5), 0.0001))
		player.position = to_local(global_position + way).normalized() * 1.5 if apart > 0.5 else Vector3.ZERO
		if not player.playing:
			player.play(randf() * player.stream.get_length())
