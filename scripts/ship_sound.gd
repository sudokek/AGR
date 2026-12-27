class_name ShipSound
extends Node
## The player's own ship, as heard from behind it: coils that hum, whine and hiss, a surge
## when the gas comes on, and gusts of wind that hit it now and then. No sound here is of a car: these ships fly.
## Volumes are shares, and the loops are all equally loud to begin with.

const COIL := preload("res://assets/audio/coil.wav")
const HIGH := preload("res://assets/audio/coil_high.wav")
const AIR := preload("res://assets/audio/coil_air.wav")
const GUSTS := preload("res://assets/audio/gusts.wav")
## Pitch of the hum, the whine and the hiss, at a standstill and at `fast_speed`.
const HUM := Vector2(0.55, 2.1)
const WHINE := Vector2(0.4, 1.9)
const HISS := Vector2(0.7, 1.3)
## How loud each is at a standstill, at speed, and with the gas let go.
const HUM_LOUD := Vector3(0.39, 0.65, 0.7)
const WHINE_LOUD := Vector3(0.035, 0.177, 0.8)
const HISS_LOUD := Vector3(0.01, 0.206, 0.25)
const SURGE := 0.82
const SURGE_AIR := 0.33
## Seconds a surge takes to come, to go when the gas is let go, and to give way to the engine
## at a standstill and at speed.
const COMES := 0.10
const GOES := 0.28
const LASTS := Vector2(3.0, 0.9)
## The wind: how loud a gust is at `fast_speed`, and the share of that between two of them.
const GUSTS_LOUD := 0.72
const CALM := 0.3
## Seconds between two gusts, how long one holds, and how quickly it comes and goes.
const GUST_EVERY := Vector2(1.4, 4.5)
const GUST_HOLDS := Vector2(0.25, 1.1)
const GUST_COMES := 0.14
const GUST_GOES := 0.7
const OFF := 0.0001

var _players := {}
var _pace := 0.0
var _load := 0.0
var _surge := 0.0
var _kick := 0.0
var _gas_was := 0.0
var _held_was := false
## How hard the gust of now blows, how hard it means to, and seconds until that changes.
var _gust := CALM
var _gust_wants := CALM
var _gust_left := 1.0


func _init() -> void:
	for one: Array in [["hum", COIL], ["whine", HIGH], ["hiss", AIR], ["surge", COIL], ["surge_air", AIR], ["gusts", GUSTS]]:
		var player := AudioStreamPlayer.new()
		player.stream = one[1]
		player.bus = "Wind" if one[0] == "gusts" else "Engine"
		player.volume_db = -80.0
		_players[one[0]] = player
		add_child(player)


func start() -> void:
	for id: String in _players:
		_players[id].play()


## How far a pitch has got from the one at a standstill towards the one at speed.
static func bend(pace: float) -> float:
	return pow(clampf(pace, 0.0, 1.35), 0.85)


## The pitch of any ship's hum. `load` is 0 without gas, 1 with it and 1.45 in a boost.
static func hum_at(pace: float, load: float) -> float:
	return lerpf(HUM.x, HUM.y, bend(pace)) + 0.06 * HUM.y * load


func again() -> void:
	_pace = 0.0
	_load = 0.0
	_surge = 0.0
	_kick = 0.0
	_gas_was = 0.0
	_held_was = false


func follow(ship: Ship, watching: bool, delta: float) -> void:
	# On the grid the ship itself listens to nobody yet, but it may be revved.
	var gas := Input.get_action_strength("accelerate") if ship.held and not watching else ship.controls.throttle * (1.0 - 0.8 * ship.controls.brake)
	if not ship.alive:
		gas = 0.0
	_pace = lerpf(_pace, ship.speed() / ship.stats.fast_speed, 1.0 - exp(-10.0 * delta))
	# Standing on the grid nothing pulls at the engine, it only revs.
	var pulls := 0.0 if ship.held else (1.45 if ship.boosting else gas)
	_load = lerpf(_load, pulls, 1.0 - exp(-12.0 * delta))
	if gas > 0.5 and _gas_was <= 0.5 or _held_was and not ship.held and gas > 0.5:
		_kick = 1.0 - 0.45 * minf(_pace, 1.0)
	elif gas <= 0.5:
		_kick = 0.0
	elif not ship.held:
		_kick *= exp(-delta / lerpf(LASTS.x, LASTS.y, minf(_pace, 1.0)))
	_gas_was = gas
	_held_was = ship.held
	_surge = lerpf(_surge, _kick, 1.0 - exp(-delta / (COMES if _kick > _surge else GOES)))
	var loud := 1.0 if ship.alive else 0.0
	var fast := minf(_pace * 1.15, 1.0)
	var works := minf(_load, 1.45) if _pace > 0.02 else 1.0
	_hear("hum", hum_at(_pace, _load) + 0.12 * _surge, loud * _loud(HUM_LOUD, fast, works))
	_hear("whine", lerpf(WHINE.x, WHINE.y, bend(_pace)) + 0.06 * WHINE.y * _load, loud * _loud(WHINE_LOUD, fast, works))
	_hear("hiss", lerpf(HISS.x, HISS.y, bend(_pace)) + 0.06 * HISS.y * _load, loud * _loud(HISS_LOUD, fast, works))
	_hear("surge", 0.5 + 1.7 * _surge + 0.6 * minf(_pace, 1.0), loud * SURGE * _surge)
	_hear("surge_air", 1.4, loud * SURGE_AIR * _surge * _surge)
	_blow(delta)
	_hear("gusts", 0.72 + 0.5 * _pace + 0.12 * _gust, GUSTS_LOUD * pow(minf(_pace, 1.35), 2.0) * _gust)


func _blow(delta: float) -> void:
	_gust_left -= delta
	if _gust_left <= 0.0:
		var calm := _gust_wants > CALM
		_gust_wants = CALM if calm else randf_range(0.7, 1.1)
		_gust_left = randf_range(GUST_EVERY.x, GUST_EVERY.y) if calm else randf_range(GUST_HOLDS.x, GUST_HOLDS.y)
	_gust = lerpf(_gust, _gust_wants, 1.0 - exp(-delta / (GUST_COMES if _gust_wants > _gust else GUST_GOES)))


static func _loud(how: Vector3, fast: float, works: float) -> float:
	return lerpf(how.x, how.y, fast) * lerpf(how.z, 1.0, works)


func _hear(id: String, pitch: float, share: float) -> void:
	var player: AudioStreamPlayer = _players[id]
	player.pitch_scale = maxf(pitch, 0.05)
	player.volume_db = linear_to_db(maxf(share, OFF))
