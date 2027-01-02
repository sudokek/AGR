class_name Opening
extends Control
## What the game starts with, in time with a song: black, the word that it plays best with a controller,
## the game's name, which goes to where it stands on the main menu, and as the song drops the
## end of the grand final out of the champion's cockpit, see FinalLap and LastLap. That is no film,
## it happens right there. The race always comes as the song drops, never later: as long as it isn't
## loaded, the song goes round in its quiet start (Music.linger).
## The rest of the game is loaded while it goes on. He is over the line where the song lifts
## again, and it plays on into the menu. The view leaves his cockpit and becomes the flight behind the main menu,
## which has been there all along, unseen. Once enough is loaded, SKIPS or any button of a controller
## go there at once.

const MENU_SCENE := "res://scenes/menu.tscn"
const CONTROLLER := preload("res://assets/loading/controller.svg")
const SONG := "race_tracks/viridian_full.ogg"
## The same for races, which says where its beats are.
const BEATS := "race_tracks/viridian.ogg"
## How many times eight bars of it the final gets. It gets more if the game is late, so that there
## are always about LEAST seconds of it.
const PHRASES := 6
const LEAST := 50.0
## When the words begin to show and are there, and how long before the song drops they begin to
## go and are gone, when the name comes, and when the first of the race can be seen (s).
const WORDS := [0.25, 1.75, 5.0, 3.0]
## The keys that skip it. No other one does, so that nobody does it by mistake, with Alt+Tab or the
## volume for example.
const SKIPS: Array[Key] = [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_BACKSPACE]
## Until this second of the song the race has to be loaded. If it isn't, the song waits for it.
const WAITS := 4.4
const NAME_COMES := 3.0
const BEGINS := 1.1
## How long the name takes to its place, and stays there once the race is on.
const MOVES := 1.6
const NAME_STAYS := 3.0
## Seconds after the line until the view leaves the cockpit. After that the menu comes, when and for
## how long.
const STANDS := 1.4
const MENU_COMES := 1.1
const MENU_TAKES := 1.2
## The name in the middle of the picture: how wide, and how far down as a share of its height.
const NAME_WIDE := 1080.0
const NAME_AT := 0.4
## How far the loading is, in the middle at the bottom: how wide its bar is, and how far up.
const BAR := Vector2(460, 8)
const BAR_UP := 44

## Whether this is on, over everything.
static var on := false
## Whether nothing moves on it yet, so that it doesn't matter if the picture stops.
static var dark := false

## When the song's first beat is, and how long eight bars of it are (s).
var _beat: float = Music.beat_of(BEATS).x
var _phrase: float = Music.beat_of(BEATS).y * 8.0
## The song drops a bar before that.
var _drop := _beat - _phrase / 8.0
## Seconds into the song, and at which of them he is over the line.
var _clock := 0.0
var _line := 0.0
var _left := 100.0
var _show: MenuShow
## Whether the race is being got ready, is ready, and is on.
var _asked := false
var _is_set := false
var _begun := false
## Seconds since the end began, or -1, and how long the view stays in the cockpit then.
var _over := -1.0
var _stands := STANDS
var _turning := false
var _named := false
var _mouse := Input.mouse_mode
## The game's own streaks of air, for when he is pushed.
var _lines := ColorRect.new()
var _flown := 0.0
var _cover := ColorRect.new()
var _words := VBoxContainer.new()
var _state := VBoxContainer.new()
var _doing := Hud._label(22, HORIZONTAL_ALIGNMENT_CENTER)
var _bar := LoadingScreen.bar()
var _skip := Hud._label(22, HORIZONTAL_ALIGNMENT_CENTER)
var _name := TextureRect.new()
var _loops := {}


## Puts it over everything, where it stays while the main menu opens under it.
static func begin() -> void:
	on = true
	dark = true
	Loader.lead(Career.track_path(FinalLap.TRACK), [FinalLap.CHAMPION] + FinalLap.RIVALS)
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.add_child(Opening.new())
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(layer)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var streaks := ShaderMaterial.new()
	streaks.shader = preload("res://shaders/speed_lines.gdshader")
	_lines.material = streaks
	_lines.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_lines)
	_lines.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cover.color = Color.BLACK
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_state.modulate.a = 0.0
	_state.add_theme_constant_override("separation", 8)
	_bar.custom_minimum_size = BAR
	_bar.size_flags_horizontal = SIZE_SHRINK_CENTER
	for part: Control in [_skip, _doing, _bar]:
		_state.add_child(part)
	add_child(_state)
	_state.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, BAR_UP)
	_state.grow_horizontal = GROW_DIRECTION_BOTH
	_state.grow_vertical = GROW_DIRECTION_BEGIN
	_add_words()
	_name.texture = GameName.LETTERS
	_name.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_name.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_name.modulate.a = 0.0
	add_child(_name)
	for loop: Array in [["engine", ShipSound.REACTOR, 0.3], ["air", ShipSound.AIR, 0.1], ["wind", ShipSound.GUSTS, 0.16]]:
		var one := AudioStreamPlayer.new()
		one.stream = loop[1]
		one.bus = "Effects"
		one.volume_db = -60.0
		add_child(one)
		_loops[one] = loop[2]
	# It is one of the menu's own, so it simply goes on there until it is over.
	Music.play("menu", true, SONG)


func _exit_tree() -> void:
	on = false
	dark = false
	Engine.time_scale = 1.0
	Input.mouse_mode = _mouse


## "Best played with a controller" under a picture of one.
func _add_words() -> void:
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 0)
	_words.modulate.a = 0.0
	var picture := TextureRect.new()
	picture.texture = CONTROLLER
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(340, 340)
	_words.add_child(picture)
	var line := Hud._label(34, HORIZONTAL_ALIGNMENT_CENTER)
	line.text = "Best played with a controller"
	_words.add_child(line)
	add_child(_words)
	_words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(delta: float) -> void:
	delta /= Engine.time_scale
	_tell_time(delta)
	_words.modulate.a = smoothstep(WORDS[0], WORDS[1], _clock) * (1.0 - smoothstep(_drop - WORDS[2], _drop - WORDS[3], _clock))
	if not _asked and Loader.lead_is_set():
		_get_ready()
	if not _named and _clock >= _drop - NAME_COMES:
		_show_name()
	if not _begun and _is_set and _clock >= _drop - BEGINS:
		_begin_race()
	_say_how_far(delta)
	if not _begun:
		return
	_left = FinalLap.left_at(_line - _clock)
	Engine.time_scale = FinalLap.pace(_left)
	if _show:
		_show.fly_lap(_left, delta)
	_sound(_left + delta * Engine.time_scale, _left)
	var push := FinalLap.thrust(_left) if _over < 0.0 else 0.0
	# As the ones in a race.
	var fast := smoothstep(FinalLap.SURGE + 1.0, FinalLap.SURGE, _left) * (1.0 - smoothstep(0.0, 1.0, _over))
	_flown += delta * Engine.time_scale * (2.5 + 1.5 * fast)
	var streaks := _lines.material as ShaderMaterial
	streaks.set_shader_parameter("strength", (fast * 0.9 + push * 0.5) * Settings.share("lines"))
	streaks.set_shader_parameter("beyond", fast + 0.15 * push)
	streaks.set_shader_parameter("flown", _flown)
	if _over < 0.0 and _left <= 0.0:
		_end(STANDS)
	elif _over >= 0.0:
		_over += delta
		if _over > _stands and not _turning:
			_turn()


## The song says what time it is. Without it, it is just the time.
func _tell_time(delta: float) -> void:
	var before := _clock
	_clock += delta
	if _is_set:
		Music.move_on()
	elif _clock >= WAITS:
		Music.linger(SONG)
	var heard := Music.at(SONG)
	if Music.lingers():
		_clock = heard
	elif heard < 0.0 and not _is_set:
		_clock = minf(_clock, WAITS)
	elif heard >= 0.0:
		var off := heard - _clock
		_clock = maxf(before, heard if absf(off) > 0.15 else _clock + off * minf(delta * 3.0, 1.0))


## The race, and the main menu, which is there from now on without being seen. That holds up the
## picture for a moment, which nobody notices in a still one.
func _get_ready() -> void:
	_asked = true
	var path := Career.track_path(FinalLap.TRACK)
	if Loader.map_ready(path):
		_show = MenuShow.new()
		get_tree().root.add_child(_show)
		await _show.set_lap(path)
		MenuShow.running = _show
	get_tree().change_scene_to_file(MENU_SCENE)
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != MENU_SCENE:
		await get_tree().process_frame
	_dim_menu(0.0)
	_is_set = true
	# The rest of the game. What holds up the picture comes first, and is mostly done before the
	# race is on.
	Loader.go_on()


func _begin_race() -> void:
	_begun = true
	_line = _beat + _phrase * PHRASES
	while _line - maxf(_clock, _beat) < LEAST:
		_line += _phrase
	for one: AudioStreamPlayer in _loops:
		one.play()
	create_tween().tween_property(_cover, "color:a", 0.0, maxf(_drop - _clock, 0.9)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	create_tween().tween_property(_name, "modulate:a", 0.0, 1.2).set_delay(maxf(_drop - _clock, 0.0) + NAME_STAYS)


## What is being loaded and how far that is, and that this can be skipped once that is possible.
func _say_how_far(delta: float) -> void:
	_state.modulate.a = move_toward(_state.modulate.a, 0.9 if _over < 0.0 and _clock > WORDS[0] else 0.0, delta)
	var done := Loader.whole()
	_bar.value = done
	_doing.text = "%s  %d%%" % [Loader.doing(), floori(done * 100.0)]
	_doing.visible = done < 1.0
	_bar.visible = done < 1.0
	_skip.text = "" if not _can_skip() else "Press %s to skip" % {"keys": "Enter", "xbox": "A"}.get(Prompts.style, "X")


func _can_skip() -> bool:
	return _begun and _clock >= _drop and not Loader.busy()


## The name in the middle, and from there to its place.
func _show_name() -> void:
	_named = true
	dark = false
	var wide := minf(NAME_WIDE, size.x * 0.8)
	_name.size = Vector2(wide, wide * GameName.LETTERS.get_height() / GameName.LETTERS.get_width())
	_name.position = Vector2((size.x - wide) * 0.5, size.y * NAME_AT - _name.size.y * 0.5)
	create_tween().tween_property(_name, "modulate:a", 1.0, 0.3)
	_bring_name(MOVES, maxf(_drop - MOVES - _clock, 0.3))


func _bring_name(seconds: float, after := 0.0) -> void:
	var place := _spot()
	var comes := create_tween().set_parallel().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	comes.tween_property(_name, "position", place.position, seconds).set_delay(after)
	comes.tween_property(_name, "size", place.size, seconds).set_delay(after)


## Where the name stands on the main menu.
func _spot() -> Rect2:
	var there := _name_of(get_tree().current_scene)
	var high := there._high if there else size.y * 0.08
	var wide := high * GameName.LETTERS.get_width() / GameName.LETTERS.get_height()
	return Rect2(there.global_position + Vector2((there.size.x - wide) * 0.5, 0.0) if there else Vector2((size.x - wide) * 0.5, size.y * 0.18), Vector2(wide, high))


func _end(stands: float) -> void:
	_over = 0.0
	_stands = stands


## The view leaves the cockpit, and the menu comes up around the name.
func _turn() -> void:
	_turning = true
	if _show:
		_show.let_go()
	var place := _spot()
	_name.position = place.position
	_name.size = place.size
	var turns := create_tween().set_parallel()
	turns.tween_property(_name, "modulate:a", 1.0, 0.6)
	turns.tween_method(_dim_menu, 0.0, 1.0, MENU_TAKES).set_delay(MENU_COMES)
	await turns.finished
	var there := _name_of(get_tree().current_scene)
	if there:
		there.self_modulate.a = 1.0
	get_parent().queue_free()


## Everything on the menu but its name, which is this one until the two are at the same place.
func _dim_menu(share: float) -> void:
	var scene := get_tree().current_scene
	if scene is CanvasItem:
		(scene as CanvasItem).modulate.a = share
		var there := _name_of(scene)
		if there:
			there.self_modulate.a = 0.0


func _name_of(node: Node) -> GameName:
	if node is GameName:
		return node
	for child in node.get_children() if node else []:
		var found := _name_of(child)
		if found:
			return found
	return null


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventMouseButton):
		return
	# The menu under this is not to be used before it can be seen.
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton:
		Prompts._use_pad(event.device)
	else:
		Prompts._use("keys")
		if not event is InputEventKey or event.keycode not in SKIPS or event.alt_pressed or event.is_command_or_control_pressed():
			return
	if _can_skip() and _over < 0.0:
		_end(0.0)


## Everything heard between two moments of the lap.
func _sound(from: float, to: float) -> void:
	var pace := FinalLap.pace(to)
	var push := FinalLap.thrust(to)
	var fades := smoothstep(_drop - BEGINS, _drop, _clock) * (1.0 - smoothstep(0.0, 2.6, _over))
	for one: AudioStreamPlayer in _loops:
		one.pitch_scale = lerpf(0.72, 1.0, pace) * (1.0 + push * 0.12)
		one.volume_db = linear_to_db(maxf(_loops[one] * (1.0 + push * 0.5) * fades, 0.001))
	if _over > 1.0:
		return
	for hit: Dictionary in FinalLap.hits():
		if hit.when < from and hit.when >= to:
			var far := maxf(FinalLap.at(hit.one, hit.when).x - FinalLap.at(FinalLap.CHAMPION, hit.when).x, 0.0)
			_once(preload("res://assets/audio/hit.wav"), 0.5 * float(hit.size) / (1.0 + far / 22.0), 1.0)
	for one: Dictionary in FinalLap.passes():
		var level: float = one.when + 0.25
		if level < from and level >= to:
			_once(preload("res://assets/audio/pass_large.wav"), 2.6 / maxf(float(one.wide), 5.0), 1.0)
	for id: String in FinalLap.OUTS:
		if FinalLap.OUTS[id] < from and FinalLap.OUTS[id] >= to:
			_once(preload("res://assets/audio/explosion.ogg"), 0.6, 0.85)
			_once(preload("res://assets/audio/explosion_low.ogg"), 0.6, 0.85)
	# The boom on the drop, and his boosts.
	if from > FinalLap.SURGE and to <= FinalLap.SURGE:
		_once(preload("res://assets/audio/barrier.wav"), 1.0, 1.0)
	if from > FinalLap.BOOST and to <= FinalLap.BOOST or from > FinalLap.LAST_BOOST and to <= FinalLap.LAST_BOOST:
		_once(preload("res://assets/audio/boost.wav"), 0.55, 1.0)
		_once(preload("res://assets/audio/pass_large.wav"), 0.9, 1.15)
	if from > 0.0 and to <= 0.0:
		_once(preload("res://assets/audio/barrier.wav"), 0.6, 1.0)


func _once(sound: AudioStream, loud: float, pitch: float) -> void:
	if loud < 0.02:
		return
	var one := AudioStreamPlayer.new()
	one.stream = sound
	one.bus = "Effects"
	one.volume_db = linear_to_db(minf(loud, 1.0))
	one.pitch_scale = pitch
	add_child(one)
	one.play()
	one.finished.connect(one.queue_free)
