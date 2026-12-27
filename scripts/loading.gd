extends Control
## The first thing the game shows: that it plays best with a controller, for a moment,
## and then a picture of one of its maps, a tip, and how far along Loader is. The menu comes up once everything is ready, so that no race has
## to wait for anything. tools/loading_pictures.gd takes the pictures.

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
const TIPS := [
	"Turning hard at speed makes your ship slide. Strafe into the turn to hold it.",
	"Boost unlocks on lap 2. It burns the same energy that keeps you alive.",
	"Fly over the green strips to get energy back.",
	"Point your nose along the slope as you land a jump and you keep more speed.",
	"Hold both strafes in a corner to drift: you turn much sharper, but you lose speed.",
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


func _ready() -> void:
	RenderingServer.set_default_clear_color(DARK)
	_add_picture()
	var low := VBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	add_child(low)
	low.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, EDGE)
	low.grow_vertical = GROW_DIRECTION_BEGIN
	var title := Hud._label(120, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = "SCRAMJET"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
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
	_add_splash()
	_tips.shuffle()
	_next_tip()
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
		_map = file.get_basename()
		_picture.texture = load(PICTURES.path_join(file))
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


func _next_tip() -> void:
	_tip_left = TIP_TIME
	_tip.text = _tips.pop_front()
	_tips.append(_tip.text)


func _leave() -> void:
	_leaving = true
	var fade := create_tween()
	fade.tween_property(_black, "modulate:a", 1.0, FADE)
	fade.tween_callback(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
