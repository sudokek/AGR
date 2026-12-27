class_name RaceSounds
extends Node3D
## What a race sounds like round the ship that is looked at: a rush of air for whatever
## passes close by, the engines of the nearest other ships, the boom of the sound barrier,
## an echo in tunnels, and music that gets thin in the air.

const SMALL := preload("res://assets/audio/pass_small.wav")
const MEDIUM := preload("res://assets/audio/pass.wav")
const LARGE := preload("res://assets/audio/pass_large.wav")
const COIL := preload("res://assets/audio/coil_other.wav")
## How long each takes until it is loudest (s): so much earlier it has to start.
const PEAKS := [0.09, 0.17, 0.47]
## Below the first speed (m/s) nothing rushes past, from the second on it is as loud as it gets.
const HEARD := Vector2(45.0, 135.0)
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

var camera: ChaseCamera
var barrier := SoundBarrier.new()

var _racers: Racers
var _roads := {}
var _passing: Array[AudioStreamPlayer3D] = []
var _engines: Array[AudioStreamPlayer3D] = []
## Whose engine each of those is.
var _whose: Array[Ship] = [null, null, null]
var _boom := AudioStreamPlayer.new()
var _seen: Ship
var _seen_road: TrackLayout
var _reached := [0.0, 0.0, 0.0]
var _airborne := 0.0
var _echo := 0.0
var _thin := 0.0
## What this has put on the buses: [bus, effect].
var _put: Array[Array] = []
var _thinner := AudioEffectHighPassFilter.new()
var _echoes: Array[AudioEffectReverb] = []
var _hushes: Array[AudioEffectAmplify] = []


func start(new_camera: ChaseCamera, track: Track, racers: Racers) -> void:
	camera = new_camera
	_racers = racers
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_roads[track.layout.lap()] = track.passes()
	for stream: AudioStream in [SMALL, MEDIUM, LARGE]:
		_passing.append(_player(stream))
	for i in SHIPS:
		var player := _player(COIL)
		player.volume_db = -80.0
		_engines.append(player)
	_boom.stream = preload("res://assets/audio/barrier.wav")
	_boom.bus = "Effects"
	add_child(_boom)
	add_child(barrier)
	barrier.broken.connect(func() -> void:
		_boom.play()
		camera.add_shake(0.5)
		if _seen == camera.ship:
			Prompts.rumble(0.7, 0.5, 0.35))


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
	for bus: String in ["Music", "Engine", "Wind", "Passing"]:
		var hush := AudioEffectAmplify.new()
		_put_on(bus, hush)
		_hushes.append(hush)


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
	_hushes.clear()


## The music of the pause menu is as it always is.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_thinner.cutoff_hz = 20.0
		for hush in _hushes:
			hush.volume_db = 0.0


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
	barrier.watch(ship, delta, ship != _seen)
	for hush in _hushes:
		hush.volume_db = linear_to_db(barrier.loudness())
	_airborne = _airborne + delta if ship.airborne and ship.alive else 0.0
	_thin = move_toward(_thin, 1.0 if _airborne > THIN_AFTER else 0.0, delta * (1.6 if _airborne > 0.0 else 4.0))
	_thinner.cutoff_hz = 20.0 * pow(THIN / 20.0, smoothstep(0.0, 1.0, _thin))
	var road := ship.layout
	var s := fposmod(ship.s, road.length)
	var roofed: bool = road.piece_at(s).get("tunnel", false) or road.in_pipe(s)
	_echo = move_toward(_echo, 1.0 if roofed else 0.0, delta * 3.5)
	for echo in _echoes:
		echo.wet = ECHO * _echo
	_pass_by(ship, s, delta)
	_hear_ships(ship)
	_seen = ship
	_seen_road = road


## Everything has to be heard loudest just as it goes past the camera, so it starts before.
func _pass_by(ship: Ship, s: float, delta: float) -> void:
	var road := ship.layout
	var speed := ship.speed() if ship.alive else 0.0
	var loud := smoothstep(HEARD.x, HEARD.y, speed)
	var pitch := lerpf(0.8, 1.15, minf(speed / 200.0, 1.0))
	var things: Array = _roads.get(road, [])
	for size in 3:
		var to: float = s + speed * PEAKS[size] / pitch
		var from: float = _reached[size]
		_reached[size] = to
		# Nothing on the first look at a road or after a jump along it. A new lap is no jump.
		if from - to > road.length * 0.5:
			from -= road.length
		if ship != _seen or road != _seen_road or loud <= 0.0 or to <= from or to - from > maxf(speed * delta * 4.0, 30.0):
			continue
		for thing: Vector3 in things:
			var at := thing.x
			if int(thing.z) == size and (at > from and at <= to or at + road.length > from and at + road.length <= to or at - road.length > from and at - road.length <= to):
				var player := _passing[size]
				player.position = Vector3(thing.y * 1.4, 0.4, -0.5)
				player.pitch_scale = pitch * randf_range(0.93, 1.07)
				player.volume_db = linear_to_db(loud)
				player.play()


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
		player.volume_db = linear_to_db(maxf(0.95 * (0.3 + 0.7 * minf(pace, 1.0)) * 9.0 / Vector2(apart, 9.0).length() * pow(maxf(1.0 - apart / FAR, 0.0), 1.5), 0.0001))
		player.position = to_local(global_position + way).normalized() * 1.5 if apart > 0.5 else Vector3.ZERO
		if not player.playing:
			player.play(randf() * player.stream.get_length())
