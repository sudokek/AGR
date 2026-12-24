extends Node3D
## Time trial: one ship, endless laps, beat your own best.

## Seconds between the ship being destroyed and the menu.
const WRECK_PAUSE := 2.6
## Below this share of the energy bar the slow alarm starts.
const ALARM_ENERGY := 0.1
const TIMES_PATH := "user://best_laps.cfg"
const EDITOR_SCENE := "res://scenes/track_editor.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"

@onready var track: Track = $Track
@onready var ship: Ship = $Ship
@onready var camera: ChaseCamera = $ChaseCamera
@onready var hud: Hud = $Hud
@onready var engine_sound: AudioStreamPlayer = $EngineSound
@onready var wind_sound: AudioStreamPlayer = $WindSound
@onready var boost_sound: AudioStreamPlayer = $BoostSound
@onready var hit_sound: AudioStreamPlayer = $HitSound

var pause_menu := PauseMenu.new()
var weather := Weather.new()
var _wreck: ShipWreck
var _alarm := _sound("res://assets/audio/alarm.wav", -6.0)
var _alarm_slow := _sound("res://assets/audio/alarm_slow.wav", -6.0)
## The critical alarm's own double beep, played once.
var _warning := _sound("res://assets/audio/alarm.wav", -6.0)
var _was_low := false
var _explosion := _sound("res://assets/audio/explosion.ogg", 0.0)
var _explosion_low := _sound("res://assets/audio/explosion_low.ogg", 2.0)

var lap_time := 0.0
var last_lap := 0.0
var best_lap := 0.0
var timing := false
## The lap the ship is on. 0 before the start line.
var lap := 0
var _was_boosting := false
var _message_left := 0.0
var _over_left := 0.0
## Whether the screen has flashed for the fall the ship is in.
var _warned := false


func _ready() -> void:
	var ready_made: Track = Loader.take(TrackLayout.current_path)
	var layout := ready_made.layout if ready_made else TrackLayout.load_file(TrackLayout.current_path)
	if not layout.errors.is_empty():
		push_error("Track can't be raced: " + layout.errors[0])
		leave.call_deferred()
		return
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	if ready_made:
		track.free()
		track = ready_made
		add_child(track)
	else:
		track.build(layout)
	ship.layout = layout
	add_child(weather)
	weather.start(Weather.plan_of(layout), $WorldEnvironment, $Sun, camera, ship, track.outside)
	camera.ship = ship
	ship.lap_line_crossed.connect(_on_lap_line_crossed)
	ship.hit_wall.connect(_on_hit_wall)
	ship.died.connect(_on_died)
	ship.took_off.connect(Prompts.rumble.bind(0.2, 0.1, 0.15))
	ship.landed.connect(_on_landed)
	ship.went_over_edge.connect(Prompts.rumble.bind(0.8, 0.6, 0.3))
	ship.started_falling.connect(_on_started_falling)
	ship.ground = track.ground_at
	ship.changed_road.connect(camera.change_road)
	add_child(pause_menu)
	for sound in [_alarm, _alarm_slow, _warning, _explosion, _explosion_low]:
		add_child(sound)
	engine_sound.bus = "Engine"
	wind_sound.bus = "Wind"
	for sound in [boost_sound, hit_sound, _explosion, _explosion_low]:
		sound.bus = "Effects"
	for sound in [_alarm, _alarm_slow, _warning]:
		sound.bus = "Alarm"
	_explosion.max_polyphony = 6
	_explosion_low.max_polyphony = 3
	pause_menu.restart_pressed.connect(restart)
	pause_menu.leave_pressed.connect(leave)
	best_lap = _load_best()
	engine_sound.play()
	wind_sound.play()
	restart()


func restart() -> void:
	_over_left = 0.0
	if _wreck:
		_wreck.queue_free()
		_wreck = null
	pause_menu.close()
	timing = false
	lap = 0
	lap_time = 0.0
	weather.restart()
	var place := ship.layout.lap().grid_place(1)
	ship.reset(place.x, place.y)
	camera.snap()
	ship.reset_physics_interpolation()
	camera.reset_physics_interpolation.call_deferred()
	say("F5 goes back to the editor" if TrackLayout.from_editor else "", 3.0)


static func _sound(path: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume
	return player


func say(text: String, seconds := 0.0, small := false) -> void:
	hud.show_message(text, small)
	_message_left = seconds


func leave() -> void:
	Loader.give_back(TrackLayout.current_path, track)
	if TrackLayout.from_editor and ResourceLoader.exists(EDITOR_SCENE):
		get_tree().change_scene_to_file(EDITOR_SCENE)
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and ship.alive:
		pause_menu.open("PAUSED", true)
	elif TrackLayout.from_editor and event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.of("pause_away") and is_node_ready() and ship.alive and not pause_menu.visible:
		pause_menu.open("PAUSED", true)


func _physics_process(delta: float) -> void:
	if timing and ship.alive:
		lap_time += delta


func _process(delta: float) -> void:
	hud.show_ship(ship)
	hud.show_times(lap_time, last_lap, best_lap)
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			hud.show_message("")
	if _over_left > 0.0:
		_over_left -= delta
		if _over_left <= 0.0:
			pause_menu.open("WRECKED", false)
	_update_sound(delta)
	_update_alarm()


func _update_sound(delta: float) -> void:
	var pace := ship.speed() / ship.stats.fast_speed
	var pitch := 0.6 + pace * 0.9 + (0.25 if ship.boosting else 0.0)
	engine_sound.pitch_scale = lerpf(engine_sound.pitch_scale, pitch, 1.0 - exp(-6.0 * delta))
	engine_sound.volume_db = linear_to_db(0.25 + 0.3 * minf(pace, 1.0)) if ship.alive else -60.0
	wind_sound.volume_db = linear_to_db(clampf(pace * pace * 0.4, 0.001, 0.8))
	wind_sound.pitch_scale = 0.8 + pace * 0.5
	if ship.boosting and not _was_boosting:
		boost_sound.play()
		camera.add_shake(0.35)
		Prompts.rumble(0.4, 0.2, 0.3)
	elif not ship.boosting and boost_sound.playing and _was_boosting:
		create_tween().tween_property(boost_sound, "volume_db", -40.0, 0.4).finished.connect(_end_boost_sound)
	_was_boosting = ship.boosting


## Beeps at half speed when energy is nearly gone, and at full speed when the
## next crash is fatal.
func _update_alarm() -> void:
	var fast := ship.alive and ship.critical
	var slow := ship.alive and not fast and ship.energy < ship.stats.max_energy * ALARM_ENERGY
	for alarm in [[_alarm, fast], [_alarm_slow, slow]]:
		var player: AudioStreamPlayer = alarm[0]
		if alarm[1] and not player.playing:
			player.play()
		elif not alarm[1] and player.playing:
			player.stop()
	var low := ship.alive and ship.energy < ship.stats.max_energy * Hud.LOW_ENERGY
	if low and not _was_low and not slow and not fast:
		_warning.play()
	_was_low = low


func _end_boost_sound() -> void:
	if not ship.boosting:
		boost_sound.stop()
	boost_sound.volume_db = -8.0


func _on_lap_line_crossed() -> void:
	if timing:
		last_lap = lap_time
		var news := "" if ship.boost_ready else "\nBOOST READY"
		ship.boost_ready = true
		if best_lap <= 0.0 or lap_time < best_lap:
			best_lap = lap_time
			_save_best()
			say("BEST LAP  " + Hud.format_time(last_lap) + news, 2.5)
		else:
			say(Hud.format_time(last_lap) + news, 2.0)
	timing = true
	lap_time = 0.0
	lap += 1
	weather.reach_lap(lap)


func _on_hit_wall(strength: float) -> void:
	hit_sound.volume_db = linear_to_db(clampf(strength / 50.0, 0.15, 1.0))
	hit_sound.play()
	hud.flash(clampf(strength / 30.0, 0.35, 1.0))
	camera.add_shake(clampf(strength / 40.0, 0.15, 0.9))
	Prompts.rumble(0.3, clampf(strength / 40.0, 0.2, 1.0), 0.2)


func _on_landed(lost: float, long: bool) -> void:
	var rough := minf(lost / ship.stats.landing_loss, 1.0)
	if lost == 0.0:
		say("PERFECT LANDING", 1.2, true)
	else:
		var how := "ROUGH" if rough >= 0.3 else "LONG" if long else "GOOD"
		say("%s LANDING  -%d%%" % [how, ceili(lost * 100.0)], 1.2, true)
	hit_sound.volume_db = linear_to_db(0.12 + rough * 0.6)
	hit_sound.play()
	camera.add_shake(0.15 + rough * 0.6)
	Prompts.rumble(0.4, 0.2 + rough * 0.8, 0.2)


func _on_started_falling(clear: bool) -> void:
	track.make_solid(ship.position, ship.fall_velocity)
	_warned = clear
	if clear:
		hud.flash(1.0)
	Prompts.rumble(0.8, 0.6, 0.3)


func _on_died(speed: Vector3) -> void:
	if ship.fell and not _warned:
		hud.flash(1.0)
	_wreck = ShipWreck.new()
	_wreck.blast.connect(_on_blast)
	track.make_solid(ship.position, speed)
	add_child(_wreck)
	_wreck.explode(ship.body(), ship.parts, ship.layout, ship.s, speed)
	_over_left = WRECK_PAUSE


## Smaller bangs are quieter, higher and shake less.
func _on_blast(size: float) -> void:
	camera.add_shake(size)
	Prompts.rumble(size, size, 0.35)
	_explosion.pitch_scale = clampf(1.5 - size * 0.5, 0.8, 1.4)
	_explosion.volume_db = linear_to_db(clampf(size, 0.35, 1.0))
	_explosion.play()
	if size > 0.6:
		_explosion_low.play()


## Drafts and exported tracks keep separate best times, and changing a track's
## shape starts a fresh one.
func _best_key() -> String:
	return "%s#%d" % [TrackLayout.current_path, JSON.stringify(track.layout.segments).hash()]


func _load_best() -> float:
	var config := ConfigFile.new()
	config.load(TIMES_PATH)
	return config.get_value("best", _best_key(), 0.0)


func _save_best() -> void:
	var config := ConfigFile.new()
	config.load(TIMES_PATH)
	config.set_value("best", _best_key(), best_lap)
	config.save(TIMES_PATH)
