extends Node3D
## A time trial alone against your own best, or a race against the other 31. A time
## trial is either laps without end for the best one, with boost from the start, or
## three laps with the rules of a race.

## Seconds into the countdown sound when its first beep comes.
const FIRST_BEEP := 0.15
## The numbers wait this many seconds for a sound that lags, and no longer, so that a
## sound card that hangs can't keep the race from starting.
const MOST_WAIT := 0.25
## Best lap begins with a flying start, so that the first lap is as good as any other: at
## GO! the ship is off this many metres before the line, and this fast at once, in m/s.
## 140 is 1109 km/h.
const FLYING_FROM := 200.0
const FLYING_SPEED := 140.0
## Seconds between the ship being destroyed and the menu.
const WRECK_PAUSE := 2.6
## In Best lap it is shorter, and then the picture blends into the next flying start.
const FLYING_PAUSE := 1.0
const BLEND := 0.45
## The share of speed lost in a landing that sounds and shakes as hard as it gets.
const ROUGHEST := 0.35
## Below this share of the energy bar the slow alarm starts.
const ALARM_ENERGY := 0.1
## From further away than this, nobody notices a ship blow up.
const SEEN_FROM := 700.0
## How far away a bang beside the road is heard (m).
const BANG_FROM := 350.0
## Seconds until what is left of another ship is cleared away.
const RACER_WRECK := 8.0
const TIMES_PATH := "user://best_laps.cfg"
const EDITOR_SCENE := "res://scenes/track_editor.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"

@onready var track: Track = $Track
@onready var ship: Ship = $Ship
@onready var camera: ChaseCamera = $ChaseCamera
@onready var hud: Hud = $Hud
var ship_sound := ShipSound.new()
var sounds := RaceSounds.new()
@onready var hit_sound: AudioStreamPlayer = $HitSound

var pause_menu := PauseMenu.new()
var weather := Weather.new()
var results: Results
## What is on the screen between the player's finish and the results.
var _after: AfterFinish
## Everybody in the race, or null in a time trial.
var racers: Racers
## The best lap of a time trial, driving along.
var ghost: Ghost
## Online the one above is for the whole race, and this one for its laps.
var _lap_ghost: Ghost
var _wreck: ShipWreck
var _wreck_goes_on := false
var _alarm := _sound("res://assets/audio/alarm.wav", -6.0)
var _alarm_slow := _sound("res://assets/audio/alarm_slow.wav", -6.0)
## The critical alarm's own double beep, played once.
var _warning := _sound("res://assets/audio/alarm.wav", -6.0)
var _was_low := false
## The whole countdown: a voice and a beep for each of 3, 2, 1 and GO!, a second apart.
var count_sound := _sound("res://assets/audio/countdown.wav", -3.0)
var _explosion := _sound("res://assets/audio/explosion.ogg", 0.0)
var _explosion_low := _sound("res://assets/audio/explosion_low.ogg", 2.0)
## A bang beside the road, which gets quieter as the ship flies on: how loud, and where.
var _bang := _sound("res://assets/audio/explosion.ogg", 0.0)
var _bang_size := 0.0
var _bang_at := Vector3.ZERO

var lap_time := 0.0
var last_lap := 0.0
## In three laps: all of them together.
var best_lap := 0.0
## Whether this is a time trial of three laps.
var three := false
## When the lap under way began, in three laps.
var _split_from := 0.0
var _done := ""
## The time of each of them.
var _splits: Array[float] = []
## What the race paid and how it went, for the results.
var _billed := ""
var _told := ""
var timing := false
var _countdown := 0.0
## Seconds the numbers are waiting for the sound by now.
var _waited := 0.0
var _was_boosting := false
var _message_left := 0.0
var _over_left := 0.0
var _blend := ScreenBlend.new()
## Whose ghost the last run beat, or that it was the best lap, and what that run is
## called and where it is now, in words.
var _news := ""
var _run := "Run"
var _saved := ""
## Whether it has asked for newer versions since this race was over.
var _has_looked := false
## The medal the last run brought, as Medals.won says it.
var _won := {}
## Whether the player isn't in this race and only watches. `ship` is then the one they
## are looking at.
var _watching := false
## Whether another computer flew the player's ship in this race, or in this lap.
var _was_flown := false
var _lap_was_flown := false
## The player has lost a life in this race, and in this lap.
var _was_wrecked := false
var _lap_was_wrecked := false
## Whether the player knows that the race is about to end for those who aren't home.
var _told_time := false
var _seen_road: TrackLayout
## Seconds since the ship they are looking at was lost.
var _lost_for := 0.0
## Whether the screen has flashed for the fall the ship is in.
var _warned := false
## In the career: what the race came to for the player, once it has. See Career.bill.
var _result := {}
## The lessons of a learning race.
var _school: RuntSchool
## What is seen only at the start.
var _start := RaceStart.new()
## The broadcast's beginning, while it is on.
var _intro: RaceIntro
## What the others say in a race of the career.
var _radio: Radio
## Notes the race down for the Replays page.
var _recorder: RaceRecorder


func _ready() -> void:
	var ready_made: Track = Loader.take(TrackLayout.current_path)
	var layout := ready_made.layout if ready_made else TrackLayout.load_file(TrackLayout.current_path)
	if not layout.errors.is_empty():
		push_error("Track can't be raced: " + layout.errors[0])
		Career.leave_race()
		leave.call_deferred()
		return
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	$Sun.directional_shadow_max_distance = Settings.of("shadow_far")
	if ready_made:
		track.free()
		track = ready_made
		add_child(track)
	else:
		track.build(layout)
	ship.layout = layout
	add_child(_start)
	add_child(weather)
	weather.start(Weather.plan_of(layout), $WorldEnvironment, $Sun, camera, ship, track.outside, layout.look())
	camera.ship = ship
	ship.lap_line_crossed.connect(_on_lap_line_crossed)
	ship.hit_wall.connect(_on_hit)
	ship.hit_ship.connect(_on_hit)
	ship.died.connect(_on_died)
	ship.took_off.connect(Prompts.rumble.bind(0.2, 0.1, 0.15))
	ship.landed.connect(_on_landed)
	ship.dropped.connect(_on_dropped)
	ship.went_over_edge.connect(Prompts.rumble.bind(0.8, 0.6, 0.3))
	ship.went_onto_strip.connect(Prompts.rumble.bind(0.5, 0.3, 0.3))
	ship.comes_short.connect(_warn_of_fall)
	ship.started_falling.connect(_on_started_falling)
	ship.ground = track.ground_at
	track.set_target(func() -> Ship: return ship)
	track.set_screen(_on_the_screen)
	ship.changed_road.connect(camera.change_road)
	add_child(pause_menu)
	for sound in [_alarm, _alarm_slow, _warning, count_sound, _explosion, _explosion_low, _bang]:
		add_child(sound)
	for sound in [hit_sound, count_sound, _explosion, _explosion_low, _bang]:
		sound.bus = "Effects"
	for sound in [_alarm, _alarm_slow, _warning]:
		sound.bus = "Alarm"
	_explosion.max_polyphony = 6
	_explosion_low.max_polyphony = 3
	pause_menu.restart_pressed.connect(restart)
	add_child(_blend)
	pause_menu.visibility_changed.connect(func() -> void:
		if not pause_menu.visible and _wreck_goes_on:
			_let_wreck_go_on(false))
	pause_menu.leave_pressed.connect(leave)
	three = Racers.three_laps and not Racers.wanted and not TrackLayout.from_editor
	ship.boost_at_once = not three and not Racers.wanted and not TrackLayout.from_editor
	best_lap = _load_best()
	Settings.changed.connect(_on_setting_changed)
	Net.uploaded.connect(_on_uploaded)
	if Racers.wanted and not TrackLayout.from_editor:
		_add_racers(layout)
	elif Practice.needed(layout):
		# On a track the racers don't know yet, a few learn it meanwhile, unseen.
		var practice := Practice.new()
		add_child(practice)
		practice.start(layout, track.ground_at)
	if RaceRecorder.is_wanted():
		_recorder = RaceRecorder.new()
		_recorder.race = self
		add_child(_recorder)
	# Upgrades and better parts would make the career's laps unfair, so a ship with any leaves no
	# ghosts or best times.
	if not TrackLayout.from_editor and (not Career.racing() or Career.is_plain()):
		ghost = Ghost.new()
		add_child(ghost)
		ghost.start(ship, TrackLayout.current_path.get_file().get_basename(), _shape(), Ghost.ONLINE if Net.racing else three, racers == null, best_lap)
		ghost.hazards = racers.hazards if racers else null
		if Net.racing:
			_lap_ghost = Ghost.new()
			add_child(_lap_ghost)
			_lap_ghost.start(ship, TrackLayout.current_path.get_file().get_basename(), _shape(), false, false)
			_lap_ghost.hazards = ghost.hazards
		if not racers:
			pause_menu.offer_ghosts(TrackLayout.current_path.get_file().get_basename(), three, _shape())
			pause_menu.ghost_picked.connect(func(path: String) -> void:
				ghost.race(path)
				restart())
	if three:
		results = Results.new()
		add_child(results)
		results.visibility_changed.connect(_on_results_shown)
		results.restart_pressed.connect(restart)
		results.leave_pressed.connect(func() -> void:
			results.close()
			leave())
	if track.coaster:
		track.coaster.follow(ship, racers)
	hud.map.start(ship, racers, null if racers else ghost)
	if Settings.to_learn and not Net.racing and not Career.racing() and not TrackLayout.from_editor:
		hud.teach(ship)
	if racers:
		add_child(SeeThrough.new(camera, racers))
	add_child(sounds)
	sounds.start(camera, track, racers)
	add_child(ship_sound)
	ship_sound.start()
	# Test laps are short, so there the last song goes on.
	Music.suit(track.layout.lap().difficulty)
	if RaceIntro.wanted():
		# What played in the hall goes on until it is over.
		_intro = RaceIntro.new()
	else:
		Music.play("race", not TrackLayout.from_editor, Net.race_song())
	restart()
	if _intro:
		hud.visible = false
		add_child(_intro)
		_intro.start(self, camera, racers, layout)
		_intro.over.connect(_on_intro_over)


func _on_intro_over() -> void:
	_intro = null
	hud.visible = true
	Music.play("race", true)
	# From wherever they flew for the cameras back to the grid.
	restart()


## What was set up when the race began goes along with a change in the settings.
## The difficulty waits for a restart.
func _on_setting_changed(id: String) -> void:
	match id:
		"shadows":
			$Sun.shadow_enabled = Settings.of(id) > 0
		"shadow_far":
			$Sun.directional_shadow_max_distance = Settings.of(id)
		"glow", "fog", "brightness", "reflections", "occlusion", "bounce", "shafts", "color", "contrast":
			weather.follow_settings()
		"weather":
			weather.change_plan(Weather.plan_of(ship.layout.lap()), ship.lap)
		"view":
			camera.view = Settings.of(id)
		"hints":
			hud.show_hints(Settings.of(id))
		"times":
			best_lap = _load_best()
			if ghost and ghost.medal:
				ghost.medal.learn(best_lap)


func _add_racers(layout: TrackLayout) -> void:
	racers = OnlineRacers.new() if Net.racing else Racers.new()
	racers.name = "Racers"
	racers.weather = Weather.like(layout.weather)
	add_child(racers)
	racers.set_up(ship, layout, track.ground_at)
	var wakes := Wakes.new()
	wakes.racers = racers
	add_child(wakes)
	# Not while somebody still learns to drive, and online only if the host wants them.
	if not (Career.racing() and Career.race.teaches) and not (Net.racing and not Net.race.get("hazards", true)) and not track.layout.lap().no_hazards:
		racers.hazards = Hazards.new()
		add_child(racers.hazards)
		racers.hazards.set_up(racers, track)
		racers.hazards.shook.connect(_on_shook)
		if Net.racing:
			racers.share_hazards()
		ship.died.connect(func(_speed: Vector3) -> void: _leave_wreck(ship))
	if Net.racing:
		Net.race_is_up()
	if Net.watching:
		_watch_only()
	racers.over.connect(_on_racer_over)
	racers.came_back.connect(_on_came_back)
	for other in racers.everybody():
		if other != ship:
			other.died.connect(_on_racer_died.bind(other))
			if racers.hazards:
				other.died.connect(func(_speed: Vector3) -> void: _leave_wreck(other))
	results = Results.new()
	results.racers = racers
	add_child(results)
	results.visibility_changed.connect(_on_results_shown)
	_after = AfterFinish.new()
	_after.racers = racers
	add_child(_after)
	_after.wanted.connect(func() -> void:
		_after.close()
		results.open())
	results.leave_pressed.connect(leave)
	if Career.racing():
		# For the big screen in the hall.
		add_child(RaceTape.Recorder.new(racers))
		pause_menu.can_restart = Career.race.kind == "small"
		if Career.race.teaches:
			_school = RuntSchool.new()
			_school.start(self, Career.race.teaches)
			add_child(_school)
		if Career.race.kind != "small":
			_radio = Radio.new()
			_radio.start(racers, Career.race.get("racer", Career.rival()), hud)
			add_child(_radio)
	if not Net.racing:
		results.restart_pressed.connect(restart)
		return
	results.restart_pressed.connect(_back_to_lobby)
	pause_menu.start_pressed.connect(racers.start_now)
	racers.only_watching.connect(_watch_only)
	Net.hurried.connect(racers.start_now)
	racers.starts_in.connect(func(seconds: float) -> void:
		_countdown = seconds
		say(""))
	racers.taken.connect(_on_taken)
	Net.lost.connect(func() -> void: say("CONNECTION LOST\nGetting back in", 0.0))
	Net.is_back.connect(func() -> void: say("BACK IN", 1.5))
	Net.race_over.connect(_go_to_lobby)
	Net.closed.connect(func(_why: String) -> void: _go_to_lobby())


## Somebody else flies the player's ship, or doesn't any more. A race that wasn't all theirs
## is no ghost, and a lap that wasn't has no time.
func _on_taken(on: bool) -> void:
	_was_flown = true
	_lap_was_flown = true
	_stop_ghosts()
	say("AUTOPILOT" if on else "YOU HAVE THE SHIP", 0.0 if on else 1.5)


## The player isn't in this race, or not any more, so they look at those who are.
func _watch_only() -> void:
	if not _watching:
		_watching = true
		camera.seats = CrowdSeats.new(track)
		ship.visible = false
		ship.alive = false
		ship.set_physics_process(false)
	_look_at(racers.to_watch(0))


func _look_at(who: Ship) -> void:
	ship = who
	racers.player = who
	camera.ship = who
	camera.snap()
	camera.reset_physics_interpolation.call_deferred()
	hud.map.start(who, racers, null)
	hud.show_watched(racers.name_of(who))
	_seen_road = who.layout
	_lost_for = 0.0


## Goes with the ship they look at, and on to another when that one is lost.
func _keep_watching(delta: float) -> void:
	weather.look_at_ship(ship)
	if ship.layout != _seen_road:
		_seen_road = ship.layout
		camera.settle()
	_lost_for = 0.0 if ship.alive or racers.is_waiting(ship) else _lost_for + delta
	if _lost_for > WRECK_PAUSE:
		_look_at(racers.to_watch(0))


## The player is done here. The others race on, unless this is the host.
func _back_to_lobby() -> void:
	Net.say({"e": "gone"})
	Net.back_to_lobby()
	_go_to_lobby()


## The map goes back to Loader, for the menu or the next race. It may not ask this race for its
## ship or its pictures any more: they are gone soon.
func _give_back_track() -> void:
	track.set_target(Callable())
	track.set_screen(Callable())
	Loader.give_back(TrackLayout.current_path, track)


func _go_to_lobby() -> void:
	_give_back_track()
	get_tree().paused = false
	get_tree().change_scene_to_file(Net.SCREEN)


## With `at_once` there is no countdown: the ship already flies at the line, and the song and the
## sound of the engine go on. That is only for Best lap.
func restart(at_once := false) -> void:
	if _recorder:
		_recorder.end()
	_over_left = 0.0
	sounds.again()
	if not at_once:
		ship_sound.again()
	if _intro == null and not at_once:
		Music.again()
	_warned = false
	_has_looked = false
	_done = ""
	_news = ""
	_saved = ""
	_won = {}
	_billed = ""
	_told = ""
	_splits.clear()
	_split_from = 0.0
	_was_wrecked = false
	_lap_was_wrecked = false
	_result = {}
	get_tree().call_group("wrecks", "queue_free")
	_wreck = null
	pause_menu.close()
	timing = false
	lap_time = 0.0
	weather.restart()
	_stop_ghosts()
	if results:
		results.close()
	if _after:
		_after.close()
	if racers:
		if _school:
			_school.again()
		racers.line_up()
		if racers.hazards:
			racers.hazards.begin(Net.race.luck if Net.racing else randi())
		if Career.racing():
			ship.energy = ship.stats.max_energy * Career.energy()
		if _radio and _intro == null:
			_radio.greet()
		_countdown = 0.0 if Net.racing else Racers.COUNTDOWN
	else:
		var lap := ship.layout.lap()
		if _is_flying():
			ship.reset(lap.flying_place(FLYING_FROM * lap.big))
		else:
			ship.reset(lap.length - TrackLayout.GRID_FIRST, lap.grid_place(1).y)
		# Test laps from the editor go at once.
		ship.held = not TrackLayout.from_editor and not at_once
		_countdown = Racers.COUNTDOWN if ship.held else 0.0
		if at_once:
			ship.velocity = Vector2(FLYING_SPEED, 0.0)
		elif not ship.held:
			_start_clock()
	# A flying start has none of it, nor has a test lap from the editor. The broadcast comes first.
	var starters: Array[Ship] = []
	if racers and _intro == null:
		starters = racers.order
	elif ship.held and three:
		starters = [ship]
	_start.again(starters, ship)
	hud.show_count("")
	count_sound.stop()
	camera.snap(at_once)
	ship.reset_physics_interpolation()
	camera.reset_physics_interpolation.call_deferred()
	say("F5 goes back to the editor" if TrackLayout.from_editor else ("WAITING FOR THE OTHERS\nThe menu has \"Start now\"" if Net.can_host() else "WAITING FOR THE OTHERS") if Net.racing else "", 3.0 if not Net.racing else 0.0)


static func _sound(path: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume
	return player


func say(text: String, seconds := 0.0, small := false, change := NAN) -> void:
	# The list of who came in where is up by then.
	if racers and ship.finished and text:
		return
	hud.show_message(text, small, change)
	_message_left = seconds


func leave() -> void:
	if Career.racing():
		if _result.is_empty() and Career.race.kind != "small":
			get_tree().paused = true
			AskBox.ask(pause_menu, "Leave the race? You get no points and no prize for it." if Career.race.kind == "cup" else "Leave the duel? You lose your %s credits." % Career.count(Career.race.stake), [["Leave", _to_career], ["Keep racing", func() -> void: get_tree().paused = false]])
		else:
			_to_career()
		return
	if Net.racing:
		Net.leave()
		_go_to_lobby()
		return
	Loader.go(EDITOR_SCENE if TrackLayout.from_editor and ResourceLoader.exists(EDITOR_SCENE) else MENU_SCENE, _give_back_track)


## Settles what the race came to and goes back to the career's own screen.
func _to_career() -> void:
	if _result:
		_settle()
	else:
		Career.give_up()
	Loader.go(Career.SCREEN, func() -> void:
		_give_back_track()
		get_tree().paused = false)


func _settle() -> void:
	var order := []
	for who in racers.order:
		if not racers.outs.has(who):
			order.append(Career.YOU if who == ship else who.racer)
	Career.settle(_result, order, racers.order.map(func(who: Ship) -> String: return Career.YOU if who == ship else who.racer))
	_result = {}


## The player is done with a race of the career, one way or the other.
func _close_books() -> void:
	var wrecked := not ship.alive
	var quickest: float = racers.quickest.get(ship, INF)
	var rival := "" if wrecked else Career.rival()
	_result = {
		"place": ship.place, "wrecked": wrecked, "harm": ship.harmed / ship.stats.max_energy * 100.0, "clean": ship.harmed < Ship.EMPTY, "taken_out": racers.taken_out,
		"fastest": not wrecked and racers.quickest.values().all(func(time: float) -> bool: return time >= quickest),
		"beat_rival": not wrecked and racers.order.all(func(who: Ship) -> bool: return who.racer != rival or who.place > ship.place),
	}
	_billed = "\n".join([Career.race.name, Career.words(Career.bill(_result))])
	_note_results()


## Under the table: what it paid, how the laps went, and what was saved.
func _note_results() -> void:
	results.note("\n".join([_billed, _told, _run_notes()].filter(func(text: String) -> bool: return text != "")))


func _unhandled_input(event: InputEvent) -> void:
	if _watching and not pause_menu.visible and (event.is_action_pressed("airbrake_left") or event.is_action_pressed("airbrake_right")):
		_look_at(racers.to_watch(-1 if event.is_action_pressed("airbrake_left") else 1))
	elif _done and _over_left > 0.0 and AfterFinish.opens(event, Music.FINISH_INTRO - _over_left):
		get_viewport().set_input_as_handled()
		_go_on()
	elif event.is_action_pressed("pause") and not (results and results.visible) and (_watching or not ship.finished) and not pause_menu.visible:
		get_viewport().set_input_as_handled()
		_open_menu()
	elif event.is_action_pressed("change_map"):
		Settings.step("map", 1)
		say("Track map: " + Settings.text("map"), 1.5, true)
	elif TrackLayout.from_editor and event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_F5:
		# Still held from the editor, it doesn't go straight back there.
		leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.of("pause_away") and not Net.racing and is_node_ready() and not get_tree().paused and (ship.alive or _has_lives() or _starts_over()) and not ship.finished and not pause_menu.visible:
		_open_menu()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and _result:
		# Closing the game on the results doesn't undo the race.
		_settle()
		Career.leave_race()


func _physics_process(delta: float) -> void:
	if Net.racing:
		# The race goes on behind the menu.
		ship.controls_enabled = not pause_menu.visible and not ChatBox.typing
	if _countdown > 0.0 and _intro == null:
		var was := ceili(_countdown)
		_countdown -= delta
		_follow_beeps(was)
		_start.count(_countdown)
		if _countdown <= 0.0:
			if racers:
				racers.go()
			_start.go(racers.clock if racers else 0.0)
			ship.held = false
			if _is_flying():
				ship.velocity = Vector2(FLYING_SPEED, 0.0)
			else:
				_start_clock()
			# Whoever comes later just sees the race.
			if not _watching or racers.clock < 1.0:
				hud.show_count("GO!")
		elif ceili(_countdown) < was:
			hud.show_count(str(ceili(_countdown)))
	if timing and ship.alive:
		lap_time += delta


## Whether the clock waits for the start line, with the ship at full speed by then.
func _is_flying() -> bool:
	return racers == null and not three and not TrackLayout.from_editor


## The clock of three laps starts on the tick in which the ship can first move, like that
## of a race. So the first lap is timed from GO! and not from the start line.
func _start_clock() -> void:
	if ghost and not _watching:
		ghost.next_lap(0.0)
	if racers:
		return
	timing = true
	lap_time = 0.0


## Starts the sound so that its first beep is heard as the 3 appears. From then on the
## numbers go by what is heard, also when the game hangs for a moment.
## `shown` is the number on screen, which never goes back up.
func _follow_beeps(shown: int) -> void:
	var late := AudioServer.get_output_latency()
	var first := FIRST_BEEP + 3.0
	if count_sound.playing:
		var heard := count_sound.get_playback_position() + AudioServer.get_time_since_last_mix() - late
		var own := minf(_countdown - _waited, first - heard)
		_countdown = minf(minf(first - heard, own + MOST_WAIT), shown)
		_waited = _countdown - own
	elif _countdown <= first + late and (not _watching or _countdown > 0.2):
		_waited = 0.0
		count_sound.play(maxf(first + late - _countdown, 0.0))


func _process(delta: float) -> void:
	if _watching:
		_keep_watching(delta)
	hud.show_ship(ship)
	if racers:
		hud.show_race(racers)
	elif three:
		hud.show_three(ship.lap, lap_time, last_lap, best_lap)
	else:
		hud.show_times(lap_time, last_lap, best_lap)
	if ghost and not racers:
		hud.show_gap(ghost.gap() if not ship.finished else NAN)
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			hud.show_message("")
	if _over_left > 0.0:
		_over_left -= delta
		if _over_left <= 0.0:
			_go_on()
	if racers is OnlineRacers and not _told_time and not is_nan(racers.time_left()):
		_told_time = true
		say("%d SECONDS LEFT" % roundi(racers.time_left()), 2.0)
	_update_sound(delta)
	_update_alarm()


## What comes after a wreck.
func _go_on() -> void:
	_over_left = 0.0
	if Net.racing and racers.people_racing():
		_watch_only()
	elif Net.racing or Career.racing():
		results.open()
	elif _done:
		say("")
		results.open_laps(_done, _splits)
	elif _starts_over():
		if _is_flying():
			_blend.from_here(BLEND)
			restart(true)
		else:
			restart()
	else:
		_open_menu()


## Nothing of the race is to show through behind the results.
func _on_results_shown() -> void:
	hud.visible = not results.visible
	if _radio:
		_radio.visible = hud.visible


## The menu, at any time in a race. Without others in it the race stops, but a ship that is
## blowing up or falling goes on doing that behind the menu.
func _open_menu() -> void:
	var gone := not ship.alive and not _watching
	pause_menu.can_start = racers is OnlineRacers and racers.can_start_now()
	if Career.racing():
		# Starting again after a wreck would save the repairs.
		pause_menu.can_restart = Career.race.kind == "small" and not gone
	if gone and _is_wreck_all():
		pause_menu.open("WRECKED", false)
	else:
		pause_menu.open("MENU" if Net.racing else "PAUSED", true)
	if gone and not Net.racing:
		_let_wreck_go_on(true)


## What there is to see and hear of the player's wreck moves on while all else is paused, or
## stops with the rest again.
func _let_wreck_go_on(on: bool) -> void:
	_wreck_goes_on = on
	for node: Node in [ship, camera, _explosion, _explosion_low, _wreck]:
		if is_instance_valid(node):
			node.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
	if on:
		# The pieces fall by it, and a pause turns it off.
		PhysicsServer3D.set_active(true)


## Whether nothing but the menu comes after a wreck, and no results.
func _is_wreck_all() -> bool:
	return not Net.racing and not Career.racing() and _done == "" and not _has_lives() and not _starts_over()


## Whether a wreck leads back to the start by itself: alone on the road, other than on a test
## lap from the editor.
func _starts_over() -> bool:
	return racers == null and not TrackLayout.from_editor and not ship.finished


## Whether a wreck isn't the end of the race. The life it costs is only taken once the ship
## blows up, so while it still spins or falls there has to be more than one.
func _has_lives() -> bool:
	return racers and (racers.is_waiting(ship) or racers.lives_of(ship) > 1)


func _update_sound(delta: float) -> void:
	hud.from_crowd = camera.in_crowd()
	ship_sound.follow(ship, _watching, delta, hud.from_crowd)
	if _bang.playing:
		_fade_bang()
	if ship.finished:
		Music.finish()
	elif ship.lap >= Racers.LAPS and not _is_flying() and not TrackLayout.from_editor:
		Music.reach(true)
	elif racers is OnlineRacers and racers.is_final():
		Music.reach()
	if ship.boosting and not _was_boosting and not _watching:
		camera.add_shake(0.35)
		Prompts.rumble(0.4, 0.2, 0.3)
	_was_boosting = ship.boosting
	# A slide can be felt.
	var sliding := ship.sliding() if ship.alive and not _watching else 0.0
	if sliding > 0.0:
		camera.add_shake(sliding * 2.4 * delta)
		Prompts.rumble(0.25 + sliding * 0.6, sliding * 0.5, 0.1)


## Beeps at half speed when energy is nearly gone, and at full speed when the
## next crash is fatal. Not once the race is over for the ship, as nothing can
## happen to it then.
func _update_alarm() -> void:
	var at_risk := ship.alive and not ship.finished and not _watching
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


func _on_lap_line_crossed() -> void:
	weather.reach_lap(ship.lap)
	if racers:
		# The racers hear of the finish after this, so that lap still counts. Those after it are
		# the autopilot's.
		if Net.racing and not _watching and not _was_flown and ship.lap > 1 and not ship.finished:
			Net.tell_lap(ship.lap - 1, racers.clock - _split_from)
		if not _watching:
			_end_race_lap()
		elif ship.lap == Racers.LAPS:
			say("FINAL LAP", 2.0)
		elif ship.lap == 2:
			say("BOOST READY", 2.0)
		return
	# Off the grid and over the line: the first lap goes on, its clock is already running.
	if ship.lap == 1:
		if _is_flying():
			_start_clock()
		return
	# Best lap: a finished lap fills the bar again.
	if ship.boost_at_once:
		ship.refill()
	if three:
		_end_split()
		return
	var best := best_lap <= 0.0 or lap_time < best_lap
	_end_run(lap_time)
	var change := lap_time - last_lap if ship.lap > 2 else NAN
	last_lap = lap_time
	var news := "\nBOOST READY" if ship.lap == 2 and not ship.boost_at_once else ""
	if best:
		best_lap = lap_time
		_save_best()
		say("BEST LAP  " + Hud.format_time(last_lap) + news, 2.5, false, change)
	else:
		say(Hud.format_time(last_lap) + news, 2.5, false, change)
	_send()
	lap_time = 0.0


## Hands a timed run to the ghosts.
func _end_run(time: float) -> void:
	var by := _lap_ghost if _lap_ghost else ghost
	_news = by.beaten(time) if by else ""
	_won = Medals.won(TrackLayout.current_path.get_file().get_basename(), _shape(), three, best_lap, time)
	if by:
		by.next_lap(time)
	_saved = _run + " saved" if by and by.is_kept else ""


func _stop_ghosts() -> void:
	for one: Ghost in [ghost, _lap_ghost]:
		if one:
			one.stop()


## Says that the run was saved, and sends it off at once. Online that waits for the finish, so
## that nothing gets in the way of the race.
func _send() -> void:
	hud.show_under(_run_notes())
	if _saved and Settings.of("upload") and Net.to_upload().ghosts and (not Net.racing or ship.lap > Racers.LAPS):
		Net.upload()


func _on_uploaded(worked: bool) -> void:
	if _saved == "":
		return
	_saved = _run + (" saved and uploaded" if worked else " saved, couldn't upload it")
	if hud.has_under():
		hud.show_under(_run_notes())
	if results:
		_note_results()


func _run_notes() -> String:
	# After three laps the medal has a line of its own, with the face of whoever set its time.
	var medal := "" if three or _won.is_empty() else "%s!  %s" % [Medals.title(_won), Medals.beaten(_won)]
	return "\n".join([medal, _news, _saved].filter(func(text: String) -> bool: return text != ""))


## Over the line in a race against others: how long that lap took, against the one before.
## It counts as a best lap too, from the second on: the first begins on the grid. Not in a race
## in which the autopilot had the ship.
func _end_race_lap() -> void:
	if ship.lap < 2 or ship.lap > Racers.LAPS + 1:
		return
	last_lap = racers.clock - _split_from
	_split_from = racers.clock
	if _lap_was_flown:
		_lap_was_flown = false
		_splits.clear()
		if ship.lap <= Racers.LAPS and not ship.remote:
			say("FINAL LAP" if ship.lap == Racers.LAPS else "BOOST READY", 2.0)
		return
	_splits.append(last_lap)
	var best := false
	if ghost and not (Net.racing and _was_flown):
		if ship.lap == 2 or _lap_was_wrecked:
			_lap_was_wrecked = false
			(_lap_ghost if _lap_ghost else ghost).next_lap(0.0)
		else:
			_run = "Lap %d" % (ship.lap - 1)
			_end_run(last_lap)
			best = best_lap <= 0.0 or last_lap < best_lap
			if best:
				best_lap = last_lap
				_save_best()
	if ship.lap > Racers.LAPS:
		if best:
			_news = "Best lap  " + Hud.format_time(last_lap)
		_note_results()
		_send()
		return
	say(("BEST LAP  " if best else "") + Hud.format_time(last_lap) + ("\nFINAL LAP" if ship.lap == Racers.LAPS else "\nBOOST READY"), 2.5, false, _last_change())
	_send()


## How much longer the last lap took than the one before, or NAN after the first.
func _last_change() -> float:
	return _splits[-1] - _splits[-2] if _splits.size() > 1 else NAN


## Over the line in three laps: into the next one, or done.
func _end_split() -> void:
	last_lap = lap_time - _split_from
	_split_from = lap_time
	_splits.append(last_lap)
	if ship.lap <= Racers.LAPS:
		say(Hud.format_time(last_lap) + ("\nFINAL LAP" if ship.lap == Racers.LAPS else "\nBOOST READY"), 2.5, false, _last_change())
		return
	timing = false
	ship.finished = true
	var best := best_lap <= 0.0 or lap_time < best_lap
	_end_run(lap_time)
	if ghost:
		ghost.stop()
	if best:
		best_lap = lap_time
		_save_best()
	_done = "%s  %s" % ["NEW BEST" if best else "3 LAPS", Hud.format_time(lap_time)]
	say(_done)
	_over_left = Music.FINISH_INTRO
	results.note(_run_notes())
	results.show_medal(_won)
	_send()
	_look_for_newer()


func _exit_tree() -> void:
	if not _has_looked or ghost and ghost.saved or _lap_ghost and _lap_ghost.saved:
		_look_for_newer()


func _on_hit(strength: float) -> void:
	# Nothing can happen to a ship that has finished, so it says nothing either.
	if ship.finished:
		return
	hit_sound.volume_db = linear_to_db(clampf(strength / 50.0, 0.15, 1.0))
	hit_sound.play()
	hud.flash(clampf(strength / 30.0, 0.35, 1.0))
	camera.add_shake(clampf(strength / 40.0, 0.15, 0.9))
	Prompts.rumble(0.3, clampf(strength / 40.0, 0.2, 1.0), 0.2)


func _on_landed(lost: float) -> void:
	var rough := minf(lost / ROUGHEST, 1.0)
	say("PERFECT LANDING" if lost == 0.0 else "ROUGH LANDING" if rough >= 0.3 else "GOOD LANDING", 1.2, true)
	hit_sound.volume_db = linear_to_db(0.12 + rough * 0.6)
	hit_sound.play()
	camera.add_shake(0.15 + rough * 0.6)
	Prompts.rumble(0.4, 0.2 + rough * 0.8, 0.2)


## One of some stairs: a thump and nothing more.
func _on_dropped() -> void:
	hit_sound.volume_db = linear_to_db(0.2)
	hit_sound.play()
	camera.add_shake(0.3)
	Prompts.rumble(0.3, 0.4, 0.12)


func _on_started_falling(clear: bool) -> void:
	track.make_solid(ship.position, ship.fall_velocity * Ship.RUSH)
	if clear and not _warned:
		_warn_of_fall()
	Prompts.rumble(0.8, 0.6, 0.3)


func _warn_of_fall() -> void:
	_warned = true
	hud.flash(1.0)


func _on_died(speed: Vector3) -> void:
	if ship.fell and not _warned:
		hud.flash(1.0)
	_wreck = _blow_up(ship, speed, _on_blast)
	# The racers hear of it after this, so that life still counts.
	if racers and racers.lives_of(ship) > 1:
		_on_life_lost(racers.lives_of(ship) - 1)
		return
	_over_left = FLYING_PAUSE if _is_flying() and _starts_over() else WRECK_PAUSE
	if _wreck_goes_on:
		_let_wreck_go_on(true)
	if Career.racing():
		_close_books()
	if Net.racing:
		get_tree().create_timer(RACER_WRECK).timeout.connect(_wreck.queue_free)


## There are more, so the race goes on once the ship is back.
func _on_life_lost(left: int) -> void:
	say("%d LIVES LEFT" % left if left > 1 else "LAST LIFE", Racers.BACK_IN)
	_clear_later(_wreck)
	if _wreck_goes_on:
		_let_wreck_go_on(true)
	# A ghost can't show a ship that is gone for a while.
	_was_wrecked = true
	_lap_was_wrecked = true
	_stop_ghosts()


func _on_came_back(who: Ship) -> void:
	who.reset_physics_interpolation()
	if who != ship:
		return
	_warned = false
	_wreck = null
	camera.snap()
	camera.reset_physics_interpolation.call_deferred()


## What is left of a ship lies on the road only once it is out. Before that it comes back
## there itself.
func _leave_wreck(who: Ship) -> void:
	if racers.outs.has(who):
		racers.hazards.leave_wreck(who)


## The race may be over and gone before the wreck is due to go.
func _clear_later(wreck: ShipWreck) -> void:
	var one: WeakRef = weakref(wreck)
	get_tree().create_timer(RACER_WRECK, false).timeout.connect(func() -> void:
		var left: ShipWreck = one.get_ref()
		if left:
			left.queue_free())


func _blow_up(who: Ship, speed: Vector3, on_blast: Callable) -> ShipWreck:
	var wreck := ShipWreck.new()
	wreck.add_to_group("wrecks")
	wreck.blast.connect(on_blast)
	track.make_solid(who.position, speed)
	add_child(wreck)
	wreck.explode(who.body(), who.parts, who.layout, who.s, speed, "", who == ship)
	return wreck


## What the crowd sees on the big screen: the first three of the race, or the time to beat.
func _on_the_screen() -> Dictionary:
	var shows := {"title": ship.layout.lap().track_name.to_upper()}
	if racers:
		shows.note = "LAP %d/%d" % [clampi(racers.order[0].lap, 1, Racers.LAPS), Racers.LAPS]
		shows.lines = racers.order.slice(0, 3).map(func(who: Ship) -> Dictionary: return {"face": racers.portrait_of(who), "name": racers.name_of(who)})
		# How many watch takes turns with the name of the map.
		if Career.racing() and fmod(racers.clock, 12.0) > 6.0:
			shows.title = PlaceScreen.watching(RaceIntro.viewers()).trim_suffix(" WATCHING") + " WATCH"
	elif best_lap > 0.0:
		shows.note = "TIME TRIAL"
		shows.lines = [{"place": "", "face": Portraits.mine(), "name": "BEST  " + Hud.format_time(best_lap)}]
	else:
		shows.note = "TIME TRIAL"
	return shows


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


## Something big happened on or beside the road.
func _on_shook(size: float, at: Vector3) -> void:
	var closeness := 1.0 - at.distance_to(camera.position) / BANG_FROM
	if closeness <= 0.0:
		return
	camera.add_shake(size * closeness * closeness)
	if closeness > 0.5:
		Prompts.rumble(size * closeness, size * closeness, 0.35)
	_bang_size = clampf(size, 0.35, 1.0)
	_bang_at = at
	_bang.pitch_scale = clampf(1.5 - size * 0.5, 0.8, 1.4)
	_fade_bang()
	_bang.play()


func _fade_bang() -> void:
	_bang.volume_db = linear_to_db(maxf(_bang_size * (1.0 - _bang_at.distance_to(camera.position) / BANG_FROM), 0.0001))


func _on_racer_died(speed: Vector3, who: Ship) -> void:
	var closeness := 1.0 - who.position.distance_to(camera.position) / SEEN_FROM
	if closeness > 0.0:
		_clear_later(_blow_up(who, speed, _on_blast.bind(closeness)))


func _on_racer_over(who: Ship) -> void:
	if who == ship and ship.finished and not _watching:
		if ghost:
			if Net.racing and not _was_flown and not _was_wrecked and racers.times.has(ship):
				ghost.next_lap(racers.times[ship])
			_stop_ghosts()
		say("")
		_told = RaceStory.of(racers, _splits)
		if Career.racing():
			_close_books()
		else:
			_note_results()
		racers.take_over()
		if ship.place <= AfterFinish.BEST:
			_after.open()
		else:
			results.open(AfterFinish.DEAF)
		_look_for_newer()
	elif _watching and racers.own() and not racers.people_racing() and not results.visible and _over_left <= 0.0:
		# Those who were wrecked have nobody left to watch, so they get to see how it went.
		_over_left = WRECK_PAUSE


## After every race, whichever way it ends. If there is a newer version in which this map is
## another one, the ghosts of this run go.
func _look_for_newer() -> void:
	_has_looked = true
	var saved := PackedStringArray()
	for one: Ghost in [ghost, _lap_ghost]:
		if one:
			saved.append_array(one.saved)
			one.saved = PackedStringArray()
	UpdateWatch.after_race(TrackLayout.current_path, saved)


## Drafts and exported tracks keep separate best times, and changing a track's
## shape starts a fresh one.
func _best_key() -> String:
	return "%s#%s" % [TrackLayout.current_path, _shape()]


func _shape() -> String:
	return track.layout.shape()


func _load_best() -> float:
	var config := ConfigFile.new()
	config.load(TIMES_PATH)
	return config.get_value(Ghost.KINDS[three][0], _best_key(), 0.0)


func _save_best() -> void:
	var config := ConfigFile.new()
	config.load(TIMES_PATH)
	config.set_value(Ghost.KINDS[three][0], _best_key(), best_lap)
	config.save(TIMES_PATH)
	if ghost and TrackLayout.current_path.get_base_dir() == Net.TRACKS:
		# The times from before the ships got so quick are kept apart from these.
		Net.send_time(TrackLayout.current_path.get_file().get_basename() + (" 3 laps" if three else ""), _shape() + "-3", best_lap)
