extends Node3D
## A time trial, which is endless laps alone to beat your own best, or a race
## against the other 31.

## Seconds between the ship being destroyed and the menu.
const WRECK_PAUSE := 2.6
## Below this share of the energy bar the slow alarm starts.
const ALARM_ENERGY := 0.1
## Seconds from the grid to GO.
const COUNTDOWN := 3.5
## From further away than this, nobody notices a ship blow up.
const SEEN_FROM := 700.0
## Seconds until what is left of another ship is cleared away.
const RACER_WRECK := 8.0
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
var results: Results
## Everybody in the race, or null in a time trial.
var racers: Racers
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
var _countdown := 0.0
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
	weather.start(Weather.plan_of(layout), $WorldEnvironment, $Sun, camera, ship, track.outside, Scenery.look_of(layout.scenery))
	camera.ship = ship
	ship.lap_line_crossed.connect(_on_lap_line_crossed)
	ship.hit_wall.connect(_on_hit)
	ship.hit_ship.connect(_on_hit)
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
	Settings.changed.connect(_on_setting_changed)
	if Racers.wanted and not TrackLayout.from_editor:
		_add_racers(layout)
	elif Practice.needed(layout):
		# On a track the racers don't know yet, a few learn it meanwhile, unseen.
		var practice := Practice.new()
		add_child(practice)
		practice.start(layout, track.ground_at)
	engine_sound.play()
	wind_sound.play()
	Music.started.connect(hud.show_song)
	# Test laps are short, so there the last song goes on.
	Music.play("race", not TrackLayout.from_editor)
	restart()


## What was set up when the race began goes along with a change in the settings.
## How good the racers are waits for a restart.
func _on_setting_changed(id: String) -> void:
	match id:
		"shadows":
			$Sun.shadow_enabled = Settings.of(id) > 0
		"glow", "fog", "brightness", "reflections":
			weather.follow_settings()
		"weather":
			weather.change_plan(Weather.plan_of(ship.layout.lap()), ship.lap)
		"view":
			camera.view = Settings.of(id)
		"hints":
			hud.show_hints(Settings.of(id))
		"times":
			best_lap = _load_best()


func _add_racers(layout: TrackLayout) -> void:
	racers = Racers.new()
	racers.name = "Racers"
	racers.weather = layout.weather
	add_child(racers)
	racers.set_up(ship, layout, track.ground_at)
	racers.over.connect(_on_racer_over)
	for other in racers.everybody():
		if other != ship:
			other.died.connect(_on_racer_died.bind(other))
	results = Results.new()
	results.racers = racers
	add_child(results)
	results.restart_pressed.connect(restart)
	results.leave_pressed.connect(leave)


func restart() -> void:
	_over_left = 0.0
	get_tree().call_group("wrecks", "queue_free")
	_wreck = null
	pause_menu.close()
	timing = false
	lap_time = 0.0
	weather.restart()
	if racers:
		results.close()
		racers.line_up()
		_countdown = COUNTDOWN
	else:
		var lap := ship.layout.lap()
		ship.reset(lap.length - TrackLayout.GRID_FIRST, lap.grid_place(1).y)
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
	# The list of who came in where is up by then.
	if racers and ship.finished and text:
		return
	hud.show_message(text, small)
	_message_left = seconds


func leave() -> void:
	Loader.give_back(TrackLayout.current_path, track)
	if TrackLayout.from_editor and ResourceLoader.exists(EDITOR_SCENE):
		get_tree().change_scene_to_file(EDITOR_SCENE)
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and ship.alive and not ship.finished:
		pause_menu.open("PAUSED", true)
	elif TrackLayout.from_editor and event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.of("pause_away") and is_node_ready() and ship.alive and not ship.finished and not pause_menu.visible:
		pause_menu.open("PAUSED", true)


func _physics_process(delta: float) -> void:
	if timing and ship.alive:
		lap_time += delta
	if _countdown > 0.0:
		var was := ceili(_countdown)
		_countdown -= delta
		if _countdown <= 0.0:
			racers.go()
			say("GO!", 1.0)
		elif ceili(_countdown) < was:
			say(str(ceili(_countdown)))


func _process(delta: float) -> void:
	hud.show_ship(ship)
	if racers:
		hud.show_race(racers)
	else:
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
	# A slide can be felt.
	var sliding := ship.sliding() if ship.alive else 0.0
	if sliding > 0.0:
		camera.add_shake(sliding * 2.4 * delta)
		Prompts.rumble(0.25 + sliding * 0.6, sliding * 0.5, 0.1)


## Beeps at half speed when energy is nearly gone, and at full speed when the
## next crash is fatal. Not once the race is over for the ship, as nothing can
## happen to it then.
func _update_alarm() -> void:
	var at_risk := ship.alive and not ship.finished
	var fast := at_risk and ship.critical
	var slow := at_risk and not fast and ship.energy < ship.stats.max_energy * ALARM_ENERGY
	for alarm in [[_alarm, fast], [_alarm_slow, slow]]:
		var player: AudioStreamPlayer = alarm[0]
		if alarm[1] and not player.playing:
			player.play()
		elif not alarm[1] and player.playing:
			player.stop()
	var low := at_risk and ship.energy < ship.stats.max_energy * Hud.LOW_ENERGY
	if low and not _was_low and not slow and not fast:
		_warning.play()
	_was_low = low


func _end_boost_sound() -> void:
	if not ship.boosting:
		boost_sound.stop()
	boost_sound.volume_db = -8.0


func _on_lap_line_crossed() -> void:
	weather.reach_lap(ship.lap)
	if racers:
		if ship.lap == Racers.LAPS:
			say("FINAL LAP", 2.0)
		elif ship.lap == 2:
			say("BOOST READY", 2.0)
		return
	if timing:
		last_lap = lap_time
		var news := "\nBOOST READY" if ship.lap == 2 else ""
		if best_lap <= 0.0 or lap_time < best_lap:
			best_lap = lap_time
			_save_best()
			say("BEST LAP  " + Hud.format_time(last_lap) + news, 2.5)
		else:
			say(Hud.format_time(last_lap) + news, 2.0)
	timing = true
	lap_time = 0.0


func _on_hit(strength: float) -> void:
	# Nothing can happen to a ship that has finished, so it says nothing either.
	if ship.finished:
		return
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
	_wreck = _blow_up(ship, speed, _on_blast)
	_over_left = WRECK_PAUSE


func _blow_up(who: Ship, speed: Vector3, on_blast: Callable) -> ShipWreck:
	var wreck := ShipWreck.new()
	wreck.add_to_group("wrecks")
	wreck.blast.connect(on_blast)
	track.make_solid(who.position, speed)
	add_child(wreck)
	wreck.explode(who.body(), who.parts, who.layout, who.s, speed, "", who == ship)
	return wreck


## Smaller bangs are quieter, higher and shake less, and so are those further away.
func _on_blast(size: float, closeness := 1.0) -> void:
	camera.add_shake(size * closeness * closeness)
	if closeness > 0.5:
		Prompts.rumble(size * closeness, size * closeness, 0.35)
	_explosion.pitch_scale = clampf(1.5 - size * 0.5, 0.8, 1.4)
	_explosion.volume_db = linear_to_db(clampf(size, 0.35, 1.0) * closeness)
	_explosion.play()
	if size > 0.6 and closeness > 0.8:
		_explosion_low.play()


func _on_racer_died(speed: Vector3, who: Ship) -> void:
	var closeness := 1.0 - who.position.distance_to(camera.position) / SEEN_FROM
	if closeness > 0.0:
		# The race may be over and gone before the wreck is due to go.
		var wreck: WeakRef = weakref(_blow_up(who, speed, _on_blast.bind(closeness)))
		get_tree().create_timer(RACER_WRECK, false).timeout.connect(func() -> void:
			var left: ShipWreck = wreck.get_ref()
			if left:
				left.queue_free())


func _on_racer_over(who: Ship) -> void:
	if who == ship and ship.finished:
		say("")
		racers.take_over()
		results.open()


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
