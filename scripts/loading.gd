class_name LoadingScreen
extends Control
## The first thing the game shows: that it plays best with a controller, for a moment,
## and then a picture of one of its maps, a tip, and how far along Loader is, until the menus are ready. It also comes up before a race
## on a map that Loader hasn't got to yet. tools/loading_pictures.gd takes the pictures.

const PICTURES := "res://assets/loading"
const MENU_SCENE := "res://scenes/menu.tscn"
const DARK := Color(0.02, 0.02, 0.05)
const BLUE := Color(0.25, 0.75, 1.0)
const EDGE := 64
## Seconds a tip stays, and the fades at both ends.
const TIP_TIME := 6.0
const FADE := 0.35
## Seconds the word about controllers stays, while the game already loads behind it.
const SPLASH_TIME := 2.4
## How large the planet of the map in the picture is, and how far from its name.
const GLOBE := 132.0
const GLOBE_GAP := 18
const CONTROLLER := preload("res://assets/loading/controller.svg")
## Seconds without getting any further before it goes on to the menu regardless.
const STUCK := 30.0
## Before a race it stays at least this long, so that it never just flashes by (s).
const LEAST := 1.8
## How many frames of the main menu's flight it draws behind its picture before it leaves.
const FIRST_FRAMES := 8
## The map of the race that it comes before, or "" when the game starts.
static var wants := ""
const TIPS := [
	"Turning hard at speed makes your ship slide. Strafe into the turn to hold it.",
	"Boost unlocks on lap 2. It burns the same energy that keeps you alive.",
	"Fly over the green strips to get energy back.",
	"Point your nose along the slope as you land a jump and you keep more speed.",
	"Drift in a tight corner, with the drift button or both strafes at once: you turn much sharper, but you lose speed.",
	"Go sideways into another ship and it takes more damage than you do.",
	"Don't brake in front of somebody for no reason. The crash hurts you twice as much.",
	"Too slow into a jump and you won't reach the other side.",
	"Strafing costs a little speed. Turning costs less.",
	"Some roads have no walls. Go over the edge and you're gone.",
]

var _picture := TextureRect.new()
## The map in the picture.
var _map := ""
var _tip := Hud._label(26, HORIZONTAL_ALIGNMENT_LEFT)
var _doing := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
var _percent := Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT)
var _bar := ProgressBar.new()
var _black := ColorRect.new()
var _tips := TIPS.duplicate()
var _tip_left := 0.0
var _shown := 0.0
var _known := 0.0
var _waited := 0.0
var _leaving := false
var _splash_left := 0.0
var _race := ""
var _online := false
var _here := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(DARK)
	_add_picture()
	var low := VBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	add_child(low)
	low.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, EDGE)
	low.grow_vertical = GROW_DIRECTION_BEGIN
	var title := GameName.new(true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.size_flags_vertical = SIZE_SHRINK_CENTER
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", GLOBE_GAP)
	top.add_child(title)
	_add_map(top)
	low.add_child(top)
	low.add_child(_tip)
	_add_bar(low)
	var words := HBoxContainer.new()
	low.add_child(words)
	_doing.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_child(_doing)
	words.add_child(_percent)
	_black.color = DARK
	_black.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_black)
	_black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_tips.shuffle()
	_next_tip()
	if wants:
		_race = wants
		wants = ""
		create_tween().tween_property(_black, "modulate:a", 0.0, FADE)
		Loader.want(_race)
		_online = Net.racing
		if _online:
			Net.race_over.connect(_leave_for_lobby)
			Net.closed.connect(_leave_for_lobby.unbind(1))
		return
	_add_splash()
	Loader.resume()
	Music.play("menu")


## "Best played with a controller" under a picture of one, on black. The loading screen
## comes up behind it once it has gone.
func _add_splash() -> void:
	var splash := VBoxContainer.new()
	splash.alignment = BoxContainer.ALIGNMENT_CENTER
	splash.add_theme_constant_override("separation", 0)
	splash.modulate.a = 0.0
	add_child(splash)
	splash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = CONTROLLER
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(340, 340)
	splash.add_child(picture)
	var words := Hud._label(34, HORIZONTAL_ALIGNMENT_CENTER)
	words.text = "Best played with a controller"
	splash.add_child(words)
	_splash_left = SPLASH_TIME
	var show_it := create_tween()
	show_it.tween_property(splash, "modulate:a", 1.0, FADE)
	show_it.tween_interval(SPLASH_TIME - FADE * 2.0)
	show_it.tween_property(splash, "modulate:a", 0.0, FADE)
	show_it.tween_callback(splash.queue_free)
	show_it.tween_property(_black, "modulate:a", 0.0, FADE)


func _add_picture() -> void:
	var files := Array(ResourceLoader.list_directory(PICTURES)).filter(func(file: String) -> bool: return file.ends_with(".webp"))
	if files:
		var file: String = files.pick_random()
		if wants and wants.get_file().get_basename() + ".webp" in files:
			file = wants.get_file().get_basename() + ".webp"
		# There is no picture of a track of the player's own, and no name under another's.
		_picture.texture = load(PICTURES.path_join(file))
		if wants and file.get_basename() != wants.get_file().get_basename():
			_picture.modulate = Color(0.45, 0.45, 0.45)
			file = ""
		_map = file.get_basename()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Dark towards the bottom, for the words.
	var shade := Gradient.new()
	shade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	shade.colors = PackedColorArray([Color(DARK, 0.15), Color(DARK, 0.1), Color(DARK, 0.95)])
	var paint := GradientTexture2D.new()
	paint.gradient = shade
	paint.fill_to = Vector2(0, 1)
	var cover := TextureRect.new()
	cover.texture = paint
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## Which map the picture is of, and its planet, across from the game's name.
func _add_map(row: Control) -> void:
	var map := MapList.one(_map)
	if not map:
		return
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	for line: Array in [[map.name, 30, 1.0], [map.planet, 20, 0.7]]:
		var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_RIGHT)
		label.text = line[0]
		label.modulate.a = line[2]
		words.add_child(label)
	row.add_child(words)
	var planet := MapList.globe(map.planet)
	planet.custom_minimum_size = Vector2.ONE * GLOBE
	planet.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(planet)


func _add_bar(low: Control) -> void:
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 8
	for part: Array in [["background", Color(1, 1, 1, 0.16)], ["fill", BLUE]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(4)
		_bar.add_theme_stylebox_override(part[0], box)
	low.add_child(_bar)


func _process(delta: float) -> void:
	# The picture drifts closer, so a slow moment never looks frozen.
	_picture.pivot_offset = _picture.size / 2.0
	_picture.scale += Vector2.ONE * delta * 0.004
	# A long frame while files come in must not eat the splash.
	_splash_left -= minf(delta, 0.1)
	if _splash_left <= 0.0:
		_tip_left -= delta
	if _tip_left <= 0.0:
		_next_tip()
	if _race:
		_wait_for_race(delta)
		return
	var ready_now := not Loader.busy()
	var now := 1.0 if ready_now else Loader.progress()
	_waited = 0.0 if now > _known else _waited + minf(delta, 0.1)
	_known = maxf(_known, now)
	_shown = move_toward(lerpf(_shown, _known, 1.0 - exp(-7.0 * delta)), _known, delta * 0.05)
	_bar.value = _shown
	_percent.text = "%d%%" % floori(_shown * 100.0)
	_doing.text = "Ready" if ready_now else Loader.doing()
	if not _leaving and _splash_left <= -FADE and (ready_now and _shown > 0.995 or _waited > STUCK):
		_leave()


## The bar can't know how long one map takes, so it goes on slower and slower until it is there.
func _wait_for_race(delta: float) -> void:
	_here += minf(delta, 0.1)
	var is_ready: bool = Loader.is_set(_race) or Loader.has_failed(_race) or _here > STUCK
	_shown = move_toward(_shown, 1.0, delta * 2.5) if is_ready and _here > LEAST - FADE else lerpf(_shown, 0.9, 1.0 - exp(-0.8 * delta))
	_bar.value = _shown
	_percent.text = "%d%%" % floori(_shown * 100.0)
	_doing.text = "Ready" if is_ready else "Building the track"
	if is_ready and _shown >= 1.0 and not _leaving:
		_leaving = true
		var fade := create_tween()
		fade.tween_property(_black, "modulate:a", 1.0, FADE)
		fade.tween_callback(func() -> void: get_tree().change_scene_to_file(Loader.race_screen if Net.racing or not _online else Net.SCREEN))


## The race online is over before it was there.
func _leave_for_lobby() -> void:
	if not _leaving:
		_leaving = true
		Loader.settle()
		get_tree().change_scene_to_file(Net.SCREEN)


func _next_tip() -> void:
	_tip_left = TIP_TIME
	_tip.text = _tips.pop_front()
	_tips.append(_tip.text)


func _leave() -> void:
	_leaving = true
	# What the menu has behind it is drawn here first, under the picture, as the game stands
	# still when the graphics card sees it on the whole screen for the first time.
	var show_first := MenuShow.new()
	add_child(show_first)
	for i in FIRST_FRAMES:
		await get_tree().process_frame
	show_first.stop()
	var fade := create_tween()
	fade.tween_property(_black, "modulate:a", 1.0, FADE)
	fade.tween_callback(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
