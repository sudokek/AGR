extends Node
## Every option the player can change: what it can be set to, saving it, and
## putting it into effect. Autoloaded as Settings. The Settings screen is drawn
## from PAGES, so a new option is a line there and, if needed, a case in _apply.

signal changed(id: String)

## How many ghosts of a map are kept, the fastest ones, and 0 is all of them. There is no way to
## keep none, as the best one always is.
const GHOSTS := [[1, "1"], [2, "2"], [3, "3"], [4, "4"], [5, "5"], [6, "6"], [7, "7"], [8, "8"], [9, "9"], [10, "10"], [20, "20"], [30, "30"], [40, "40"], [50, "50"], [60, "60"], [70, "70"], [80, "80"], [90, "90"], [100, "100"], [0, "Unlimited"]]
## How much room the replays and ghosts may take together (MB). 0 is no limit.
const REPLAY_SPACE := [[0, "No limit"], [250, "250 MB"], [500, "500 MB"], [1000, "1 GB"], [2000, "2 GB"], [5000, "5 GB"], [10000, "10 GB"], [20000, "20 GB"], [50000, "50 GB"], [100000, "100 GB"]]
const PATH := "user://settings.cfg"
## Any of these is there once somebody has played.
const PLAYED := [PATH, "user://garage.cfg", "user://online.cfg", "user://best_laps.cfg", "user://career.json"]
## The sky, glow and haze every scene shares.
var world: Environment = preload("res://scenes/dusk.tres")
const ON_OFF := [[true, "On"], [false, "Off"]]
## Each option: id, name, default, then either its choices as [value, name] or a
## range as {from, to, step, unit}.
const PAGES := {
	"Display": [
		["window", "Window", "windowed", [["windowed", "Windowed"], ["borderless", "Borderless fullscreen"], ["exclusive", "Fullscreen"]]],
		["size", "Window size", Vector2i(1600, 900), [[Vector2i(1280, 720), "1280 x 720"], [Vector2i(1600, 900), "1600 x 900"], [Vector2i(1920, 1080), "1920 x 1080"], [Vector2i(2560, 1440), "2560 x 1440"], [Vector2i(3440, 1440), "3440 x 1440"], [Vector2i(3840, 2160), "3840 x 2160"]]],
		["monitor", "Monitor", -1, []],
		["vsync", "V-Sync", 1, [[0, "Off"], [1, "On"], [2, "Adaptive"]]],
		["max_fps", "Frame rate limit", -1, [[-1, "Same as monitor"], [0, "None"], [30, "30"], [60, "60"], [75, "75"], [90, "90"], [120, "120"], [144, "144"], [165, "165"], [240, "240"], [360, "360"]]],
		["brightness", "Brightness", 100, {from = 50, to = 150, step = 5, unit = "%"}],
		["ui_auto", "Menu and HUD size", true, [[true, "Automatic"], [false, "Set by hand"]]],
		["ui_size", "Size", 100, {from = 50, to = 150, step = 5, unit = "%"}],
		["show_fps", "Show frame rate", false, ON_OFF],
	],
	"Graphics": [
		["preset", "Quality", "high", [["low", "Low"], ["medium", "Medium"], ["high", "High"], ["ultra", "Ultra"], ["cinematic", "Cinematic"]]],
		["render", "Render scale", 100, {from = 50, to = 150, step = 10, unit = "%"}],
		["smoothing", "Anti-aliasing", "msaa4", [["off", "Off"], ["fxaa", "FXAA"], ["smaa", "SMAA"], ["msaa2", "MSAA 2x"], ["msaa4", "MSAA 4x"], ["msaa8", "MSAA 8x"]]],
		["shadows", "Shadows", 4096, [[0, "Off"], [1024, "Low"], [2048, "Medium"], [4096, "High"], [8192, "Ultra"], [16384, "Cinematic"]]],
		["shadow_far", "Shadow distance", 250, [[150, "Near"], [250, "Normal"], [500, "Far"], [1000, "Very far"], [2000, "Farthest"]]],
		["soft", "Shadow edges", 2, [[0, "Hard"], [2, "Soft"], [4, "Very soft"], [5, "Softest"]]],
		["occlusion", "Shading in corners", true, ON_OFF],
		["bounce", "Bounced light", "high", [["off", "Off"], ["high", "High"], ["ultra", "Ultra"]]],
		["shafts", "Light in the air", false, ON_OFF],
		["glow", "Glow", true, ON_OFF],
		["fog", "Distance haze", true, ON_OFF],
		["weather", "Weather effects", true, ON_OFF],
		["reflections", "Reflections", true, ON_OFF],
		["fine", "Fine detail", "normal", [["normal", "Normal"], ["cinematic", "Cinematic"]]],
		["smoke", "Smoke", "normal", [["low", "Low"], ["normal", "Normal"], ["volumetric", "Volumetric"]]],
		["blur", "Speed blur", "high", [["off", "Off"], ["low", "Low"], ["medium", "Medium"], ["high", "High"], ["ultra", "Ultra"], ["cinematic", "Cinematic"]]],
		["upscale", "Upscaling", "fsr1", [["off", "Off"], ["fsr1", "AMD FSR 1"], ["fsr2", "AMD FSR 2"]]],
		["color", "Color", 100, {from = 50, to = 150, step = 5, unit = "%"}],
		["contrast", "Contrast", 100, {from = 80, to = 130, step = 5, unit = "%"}],
	],
	"Sound": [
		["Master", "Everything", 50, {from = 0, to = 100, step = 5, unit = "%"}],
		["Music", "Music", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Engine", "Engine", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Wind", "Wind", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Effects", "Boost, crashes and explosions", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Alarm", "Low energy alarm", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Passing", "Ships and things going by", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Weather", "Rain and thunder", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["mute_away", "Mute when in another window", false, ON_OFF],
	],
	"Camera": [
		["view", "Starting view", 1, [[0, "1st person"], [4, "3rd person, near"], [1, "3rd person"], [2, "3rd person, far"]]],
		["wider", "Field of view", 0, {from = -30, to = 10, step = 1, unit = "°"}],
		["widening", "Widening with speed", 100, {from = 0, to = 100, step = 10, unit = "%"}],
		["shake", "Screen shake", 100, {from = 0, to = 100, step = 10, unit = "%"}],
		["lines", "Speed lines", 100, {from = 0, to = 100, step = 10, unit = "%"}],
		["flash", "Screen flashes", 100, {from = 0, to = 100, step = 10, unit = "%"}],
		["look_flip_x", "Flip look left and right", false, ON_OFF],
		["look_flip_y", "Flip look up and down", false, ON_OFF],
	],
	"Controls": [
		["vibration", "Vibration", 100, {from = 0, to = 100, step = 10, unit = "%"}],
		["dead_zone", "Stick dead zone", 15, {from = 5, to = 40, step = 5, unit = "%"}],
		["invert_y", "Invert Y axis (pull back to lift the nose)", true, ON_OFF],
		["auto_throttle", "Accelerate by itself", false, ON_OFF],
		["icons", "Controller icons", "auto", [["auto", "Automatic"], ["ps5", "PS5"], ["ps4", "PS4"], ["xbox", "Xbox"]]],
	],
	"Game": [
		["difficulty", "Difficulty", "medium", [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]]],
		["map_order", "Order of the maps", "planet", [["planet", "By planet"], ["hard", "Easy to hard"], ["name", "A to Z"]]],
		["map", "Track map", "map", [["map", "Course map"], ["bar", "Lap bar"], ["loop", "Around the screen"], ["off", "Off"]]],
		["turn_boards", "Turn arrows beside the road", true, ON_OFF],
		["turn_sign", "Turn arrow on the screen", true, ON_OFF],
		["ghost", "Ghost of your best run in Time Trial", true, ON_OFF],
		["lap_ghosts", "Best lap ghosts per map", 20, GHOSTS],
		["three_ghosts", "Three lap ghosts per map", 5, GHOSTS],
		["replays", "Replay ghosts", true, ON_OFF],
		["replay_space", "Space limit for all ghosts", 0, REPLAY_SPACE],
		["garage_spin", "Ship spins in the garage", true, ON_OFF],
		["upload", "Send laps, ghosts and crash logs to the server", true, ON_OFF],
		["steam_name", "Use my Steam name until I type one", true, ON_OFF],
		["others_logos", "Other players' logos", true, ON_OFF],
		["menu_show", "Behind the main menu", "all", [["all", "Tracks and my ghosts"], ["ghosts", "Only my ghosts"], ["tracks", "Tracks"], ["off", "Nothing"]]],
		["units", "Speed shown in", "km/h", [["km/h", "km/h"], ["mph", "mph"]]],
		["hints", "Show controls on the race screen", false, ON_OFF],
		["steer_help", "Steering help", false, ON_OFF],
		["pause_away", "Pause when in another window", true, ON_OFF],
	],
}
const PRESETS := {
	"low": {render = 70, smoothing = "off", shadows = 0, glow = false, reflections = false, shadow_far = 150, soft = 0, occlusion = false, bounce = "off", shafts = false, smoke = "low", blur = "low", fine = "normal", upscale = "fsr1"},
	"medium": {render = 100, smoothing = "fxaa", shadows = 2048, glow = true, reflections = false, shadow_far = 250, soft = 2, occlusion = false, bounce = "off", shafts = false, smoke = "normal", blur = "medium", fine = "normal", upscale = "fsr1"},
	"high": {render = 100, smoothing = "msaa4", shadows = 4096, glow = true, reflections = true, shadow_far = 250, soft = 2, occlusion = true, bounce = "high", shafts = false, smoke = "normal", blur = "high", fine = "normal", upscale = "fsr1"},
	"ultra": {render = 100, smoothing = "msaa8", shadows = 8192, glow = true, reflections = true, shadow_far = 1000, soft = 4, occlusion = true, bounce = "ultra", shafts = true, smoke = "volumetric", blur = "ultra", fine = "normal", upscale = "fsr1"},
	"cinematic": {render = 100, smoothing = "msaa8", shadows = 8192, glow = true, reflections = true, shadow_far = 2000, soft = 2, occlusion = true, bounce = "ultra", shafts = true, smoke = "volumetric", blur = "cinematic", fine = "cinematic", upscale = "off"},
}
## Cinematic as it was in the first 0.26. Whoever saved that gets the one above, which looks
## nearly the same and runs more than twice as fast.
const OLD_CINEMATIC := {render = 150, soft = 5, shadows = 16384}
## Bends the slider for all of it to what an ear hears: 50% is half as loud as 100%, 10 dB less.
## It starts at 50%, and 100% is as loud as the game was up to 0.30.3.
const BY_EAR := 1.661
const BUSES := ["Music", "Engine", "Wind", "Effects", "Alarm", "Weather", "Passing"]
## Those on the Game page that are about ghosts and replays.
const GHOST_OPTIONS := ["ghost", "lap_ghosts", "three_ghosts", "replays", "replay_space"]
## These touch the window, so they are left alone until they are changed.
const WINDOW_OPTIONS := ["window", "size", "monitor", "vsync"]
## The stick axes that go up and down. "invert_y" is about these.
const UP_DOWN_AXES := [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]
## The controls that can be changed, in the order they are shown.
const ACTIONS := {
	"accelerate": "Accelerate", "brake": "Brake", "steer_left": "Steer left", "steer_right": "Steer right",
	"drift": "Drift", "airbrake_left": "Strafe left", "airbrake_right": "Strafe right", "boost": "Boost",
	"nose_up": "Nose up (in the air)", "nose_down": "Nose down (in the air)", "change_view": "Change view",
	"change_map": "Change track map", "chat": "Chat in multiplayer", "answer": "Say yes on the radio", "pause": "Pause",
}

var _options := {}
var _values := {}
var _default_controls := {}
## The controls that somebody new hasn't used in a race yet, see FirstKeys.
var to_learn: Array = []
var _fps := Label.new()
var _fps_wait := 0.0
## The songs that the track editor's player leaves out, by their files.
var unheard := []
## The monitor the frame rate limit was last taken from.
var _screen := -1


func _init() -> void:
	for page: String in PAGES:
		for option: Array in PAGES[page]:
			_options[option[0]] = option


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in BUSES:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	# Boom, boost and a pack of ships at once must not crackle.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	layer.add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.add_theme_constant_override("outline_size", 6)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	for action: String in ACTIONS:
		_default_controls[action] = codes(action)
	_meet()
	_load()
	get_window().size_changed.connect(_fit_ui)


## Finds out whether this is somebody new, and remembers it.
func _meet() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	var is_new := not PLAYED.any(func(file: String) -> bool: return FileAccess.file_exists(file))
	var left: Variant = config.get_value("new", "to_learn", FirstKeys.SHOWN.keys() if is_new else [])
	to_learn = left if left is Array else []
	if is_new:
		config.set_value("new", "to_learn", to_learn)
		config.save(PATH)


## Somebody new has used these for the first time.
func learned(ids: Array) -> void:
	if to_learn:
		to_learn = to_learn.filter(func(id: String) -> bool: return id not in ids)
		save()


## What an option is set to.
func of(id: String) -> Variant:
	if id == "preset":
		for preset: String in PRESETS:
			if PRESETS[preset].keys().all(func(part: String) -> bool: return of(part) == PRESETS[preset][part]):
				return preset
		return "custom"
	if id == "invert_y":
		# Not kept by itself: it says how the stick is set up to tip the nose.
		for action: String in ["nose_up", "nose_down"]:
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadMotion and event.axis in UP_DOWN_AXES:
					return (event.axis_value > 0.0) == (action == "nose_up")
	if id == "ui_size" and of("ui_auto"):
		return snappedi(roundi(_auto_size() * 100.0), 5)
	return _values.get(id, _options[id][2])


## A percentage option as a share, 1 being 100%.
func share(id: String) -> float:
	return of(id) / 100.0


func set_value(id: String, value: Variant) -> void:
	if id == "preset":
		for part: String in PRESETS[value]:
			set_value(part, PRESETS[value][part])
	elif id == "invert_y":
		_point_nose(value)
		save()
		changed.emit("controls")
	else:
		if id == "ui_auto" and not value:
			# It stays as big as it was.
			_values.ui_size = of("ui_size")
		elif id == "ui_size":
			_values.ui_auto = false
		_values[id] = value
		_apply(id)
		save()
	changed.emit(id)


## All an option can be, as [value, name].
func choices(id: String) -> Array:
	if id == "monitor":
		var found := [[-1, "Automatic"]]
		for i in DisplayServer.get_screen_count():
			found.append([i, str(i + 1)])
		return found
	var kinds = _options[id][3]
	if id == "max_fps":
		var rate := _refresh_rate()
		return [[-1, "Same as monitor (%d)" % rate if rate > 0 else "Same as monitor"]] + kinds.slice(1)
	if kinds is Array:
		return kinds
	return range(kinds.from, kinds.to + 1, kinds.step).map(func(n: int) -> Array: return [n, "%s%d%s" % ["+" if n > 0 and kinds.from < 0 else "", n, kinds.unit]])


## Where an option with a range is on the way through it, 0 to 1, or -1 for another kind.
func place_of(id: String) -> float:
	var kinds = _options[id][3]
	return inverse_lerp(kinds.from, kinds.to, of(id)) if kinds is Dictionary else -1.0


## The value of an option with a range at a share of the way through it.
func value_at(id: String, share_of_it: float) -> int:
	var kinds: Dictionary = _options[id][3]
	return kinds.from + roundi((kinds.to - kinds.from) * share_of_it / kinds.step) * kinds.step


func text(id: String) -> String:
	for choice: Array in choices(id):
		if choice[0] == of(id):
			return choice[1]
	return "Custom"


## Moves to the next or previous choice. Ranges stop at their ends, lists go round.
func step(id: String, by: int) -> void:
	var all := choices(id)
	var at := all.find_custom(func(choice: Array) -> bool: return choice[0] == of(id))
	var next := at + by
	if at < 0:
		next = 0 if by > 0 else all.size() - 1
	elif _options[id][3] is Dictionary:
		next = clampi(next, 0, all.size() - 1)
	set_value(id, all[posmod(next, all.size())][0])


func reset_page(page: String) -> void:
	for option: Array in PAGES[page]:
		# The size of the menus goes back to automatic, which sets the rest of it.
		if option[0] not in ["preset", "ui_size"] and of(option[0]) != option[2]:
			set_value(option[0], option[2])
	if page == "Controls":
		for action: String in ACTIONS:
			_set_controls(action, _default_controls[action])
		save()
		changed.emit("controls")


func _apply(id: String) -> void:
	var value = of(id)
	var window := get_window()
	match id:
		"window":
			var modes := {"windowed": DisplayServer.WINDOW_MODE_WINDOWED, "borderless": DisplayServer.WINDOW_MODE_FULLSCREEN, "exclusive": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN}
			DisplayServer.window_set_mode(modes[value])
			if value == "windowed":
				_apply("size")
		"size":
			if of("window") == "windowed":
				window.size = value
				window.move_to_center()
		"monitor":
			if value >= 0 and value < DisplayServer.get_screen_count():
				window.current_screen = value
		"vsync":
			DisplayServer.window_set_vsync_mode(value)
		"max_fps":
			_screen = window.current_screen
			Engine.max_fps = _refresh_rate() if value < 0 else value
		"brightness":
			_adjust()
		"color", "contrast":
			_adjust()
		"ui_auto", "ui_size":
			_fit_ui()
		"show_fps":
			_fps.visible = value
		"render":
			window.scaling_3d_scale = share(id)
			_apply("upscale")
		"upscale":
			# The first makes a smaller picture sharper. The second puts it together from the last few
			# pictures, and at full size it smooths the edges.
			var full: bool = of("render") >= 100
			window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if value == "fsr2" and of("render") <= 100 else Viewport.SCALING_3D_MODE_FSR if value == "fsr1" and not full else Viewport.SCALING_3D_MODE_BILINEAR
		"smoothing":
			# MSAA mixes the edges before the picture is brought down to what a screen can show, so a
			# bright edge before something dark keeps its steps. SMAA goes over those at the very end.
			window.screen_space_aa = {"fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "smaa": Viewport.SCREEN_SPACE_AA_SMAA, "msaa4": Viewport.SCREEN_SPACE_AA_SMAA, "msaa8": Viewport.SCREEN_SPACE_AA_SMAA}.get(value, Viewport.SCREEN_SPACE_AA_DISABLED)
			window.msaa_3d = {"msaa2": Viewport.MSAA_2X, "msaa4": Viewport.MSAA_4X, "msaa8": Viewport.MSAA_8X}.get(value, Viewport.MSAA_DISABLED)
			# What is got ready ahead is made for what this says, and not for what the window has.
			ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", window.msaa_3d)
		"shadows":
			if value > 0:
				RenderingServer.directional_shadow_atlas_set_size(value, true)
		"soft":
			RenderingServer.directional_soft_shadow_filter_set_quality(value)
		"fine":
			_refine(value == "cinematic")
		"occlusion":
			world.ssao_enabled = value
		"bounce":
			# From High on the colors of the world, see BouncedLight. The light between things that
			# stand close together comes on top of that, and costs far more.
			world.ssil_enabled = value == "ultra"
		"shafts":
			world.volumetric_fog_enabled = value
		"glow":
			world.glow_enabled = value
		"fog":
			world.fog_enabled = value
		"Master", "Music", "Engine", "Wind", "Effects", "Alarm", "Weather", "Passing":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index(id), linear_to_db(maxf(share(id), 0.0001)) * (BY_EAR if id == "Master" else 1.0))
		"dead_zone":
			for action in ["steer_left", "steer_right", "look_left", "look_right", "look_up", "look_down", "nose_up", "nose_down"]:
				# Steering shares its stick with the nose, so tilting takes a clearer push.
				InputMap.action_set_deadzone(action, share(id) * (2.0 if action in ["nose_up", "nose_down"] else 1.0))


## How finely everything that has a quality of its own is worked out: as the project has it, or as
## finely as the engine can. That goes for the shading in corners, bounced light, light in the air,
## the shadows of lamps, the glow, textures seen at a slant, and models far away. The first two
## are worked out at half the size even then: it can't be seen, and saves a lot.
func _refine(most: bool) -> void:
	var ask := func(what: String) -> Variant: return ProjectSettings.get_setting_with_override("rendering/" + what)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA if most else ask.call("environment/ssao/quality"), most or ask.call("environment/ssao/half_size"), 1.0 if most else ask.call("environment/ssao/adaptive_target"), ask.call("environment/ssao/blur_passes"), ask.call("environment/ssao/fadeout_from"), ask.call("environment/ssao/fadeout_to"))
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA if most else ask.call("environment/ssil/quality"), most or ask.call("environment/ssil/half_size"), 1.0 if most else ask.call("environment/ssil/adaptive_target"), ask.call("environment/ssil/blur_passes"), ask.call("environment/ssil/fadeout_from"), ask.call("environment/ssil/fadeout_to"))
	RenderingServer.environment_set_volumetric_fog_volume_size(160 if most else ask.call("environment/volumetric_fog/volume_size"), 128 if most else ask.call("environment/volumetric_fog/volume_depth"))
	RenderingServer.environment_set_volumetric_fog_filter_active(most or ask.call("environment/volumetric_fog/use_filter") > 0)
	RenderingServer.environment_glow_set_use_bicubic_upscale(most or ask.call("environment/glow/upscale_mode") > 0)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if most else ask.call("lights_and_shadows/positional_shadow/soft_shadow_filter_quality"))
	var window := get_window()
	window.positional_shadow_atlas_size = 8192 if most else ask.call("lights_and_shadows/positional_shadow/atlas_size")
	window.anisotropic_filtering_level = Viewport.ANISOTROPY_16X if most else ask.call("textures/default_filters/anisotropic_filtering_level")
	window.mesh_lod_threshold = 0.0 if most else ask.call("mesh_lod/lod_change/threshold_pixels")


func _adjust() -> void:
	world.adjustment_enabled = of("brightness") != 100 or of("color") != 100 or of("contrast") != 100
	world.adjustment_brightness = share("brightness")
	world.adjustment_saturation = share("color")
	world.adjustment_contrast = share("contrast")


func _fit_ui() -> void:
	var factor := _auto_size() if of("ui_auto") else share("ui_size")
	if not is_equal_approx(get_window().content_scale_factor, factor):
		get_window().content_scale_factor = factor


## How big the menus and the HUD are by themselves, 1 being as big as they get by growing
## along with the window. On a big screen they grow less than that, which leaves more
## room, but never less than Windows itself is set to.
func _auto_size() -> float:
	var window := get_window()
	var base := Vector2(window.content_scale_size)
	var grown := minf(window.size.x / base.x, window.size.y / base.y)
	if grown <= 1.0:
		return 1.0
	var windows := DisplayServer.screen_get_dpi(window.current_screen) / 96.0
	return minf(maxf(pow(grown, 0.6), windows), grown) / grown


func _process(delta: float) -> void:
	_fps_wait -= delta
	if _fps_wait > 0.0:
		return
	_fps_wait = 0.25
	if _fps.visible:
		_fps.text = "%d fps" % roundi(Engine.get_frames_per_second())
	# The limit goes along when the window moves to another monitor.
	if of("max_fps") < 0 and get_window().current_screen != _screen:
		_apply("max_fps")
		changed.emit("max_fps")


## How many pictures a second the monitor the game is on shows, or 0 if it won't say.
func _refresh_rate() -> int:
	var rate := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	return roundi(rate) if rate > 0.0 else 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and of("mute_away"):
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)


# --- Controls ---

## Sets which way the stick tips the nose: pulled back to lift it if `inverted`, as
## in a plane, or pushed forward to lift it. Keys and buttons stay as they are.
func _point_nose(inverted: bool) -> void:
	var found: Array[InputEventJoypadMotion] = []
	for action: String in ["nose_up", "nose_down"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion and event.axis in UP_DOWN_AXES:
				found.append(event)
				InputMap.action_erase_event(action, event)
	for event in found:
		InputMap.action_add_event("nose_up" if (event.axis_value > 0.0) == inverted else "nose_down", event)


## An action's keys and buttons in short: "k87" is a key, "b0" a controller
## button, "a5+" a stick or trigger with the way it is pushed.
func codes(action: String) -> Array:
	return InputMap.action_get_events(action).map(code_of).filter(func(code: String) -> bool: return code != "")


static func code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return "k%d" % (event.physical_keycode if event.physical_keycode else event.keycode)
	if event is InputEventJoypadButton:
		return "b%d" % event.button_index
	if event is InputEventJoypadMotion:
		return "a%d%s" % [event.axis, "+" if event.axis_value > 0.0 else "-"]
	return ""


static func event_of(code: String) -> InputEvent:
	var event: InputEvent
	match code[0]:
		"k":
			event = InputEventKey.new()
			event.physical_keycode = int(code.substr(1))
		"b":
			event = InputEventJoypadButton.new()
			event.button_index = int(code.substr(1))
		_:
			event = InputEventJoypadMotion.new()
			event.axis = int(code.substr(1, code.length() - 2))
			event.axis_value = 1.0 if code.ends_with("+") else -1.0
	event.device = -1
	return event


## The first key of an action, by name.
func key_name(action: String) -> String:
	var keys := device_codes(action, true)
	return OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(int(keys[0].substr(1)))) if keys else "None"


## The keys, or the controller buttons, of an action.
func device_codes(action: String, keys: bool) -> Array:
	return codes(action).filter(func(code: String) -> bool: return (code[0] == "k") == keys)


## Puts an action on a new key or button. If another action was using it, that
## one gets this action's old key, so nothing is ever left without one.
func rebind(action: String, code: String) -> void:
	var keys := code[0] == "k"
	var old := device_codes(action, keys)
	for other: String in ACTIONS:
		if other == action or code not in codes(other):
			continue
		var left := codes(other).filter(func(used: String) -> bool: return used != code)
		if not left.any(func(used: String) -> bool: return (used[0] == "k") == keys) and not old.is_empty():
			left.append(old[0])
		_set_controls(other, left)
	_set_controls(action, device_codes(action, not keys) + [code])
	save()
	changed.emit("controls")


func _set_controls(action: String, new_codes: Array) -> void:
	InputMap.action_erase_events(action)
	for code: String in new_codes:
		InputMap.action_add_event(action, event_of(code))


# --- Saving ---

func save() -> void:
	var config := ConfigFile.new()
	for id: String in _values:
		config.set_value("options", id, _values[id])
	for action: String in ACTIONS:
		if codes(action) != _default_controls[action]:
			config.set_value("controls", action, codes(action))
	if unheard:
		config.set_value("music", "unheard", unheard)
	if to_learn:
		config.set_value("new", "to_learn", to_learn)
	config.save(PATH)


func _load() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	# First of all, as some of what follows saves already.
	var left_out: Variant = config.get_value("music", "unheard", [])
	unheard = left_out.filter(func(file: Variant) -> bool: return file is String) if left_out is Array else []
	for id: String in _options:
		var saved = config.get_value("options", id) if config.has_section_key("options", id) else null
		if saved != null and choices(id).any(func(choice: Array) -> bool: return typeof(choice[0]) == typeof(saved) and choice[0] == saved):
			_values[id] = saved
		# The nose's way comes with the controls, below.
		if id not in ["preset", "invert_y"] and (id not in WINDOW_OPTIONS or of(id) != _options[id][2]):
			_apply(id)
	# Up to 0.27.2 the usual view was 15 on this scale. Whoever has set it goes on seeing the same.
	var fov: Variant = config.get_value("options", "fov", NAN)
	if fov is int and not config.has_section_key("options", "wider"):
		_values["wider"] = clampi(fov - 15, _options.wider[3].from, _options.wider[3].to)
	# Bounced light was on or off up to 0.27.2. High didn't have it then.
	var bounce: Variant = config.get_value("options", "bounce", "")
	if bounce is bool:
		var high: bool = PRESETS.high.keys().all(func(part: String) -> bool: return part in ["bounce", "blur", "upscale"] or of(part) == PRESETS.high[part])
		_values["bounce"] = "ultra" if bounce else "high" if high else "off"
		_apply("bounce")
	# Upscaling was on or off before there were two kinds.
	if not config.has_section_key("options", "upscale") and config.get_value("options", "sharp", true) == false:
		set_value("upscale", "off")
	# Whoever picked a quality before there was a speed blur gets the blur that goes with it.
	if not config.has_section_key("options", "blur"):
		for preset: String in PRESETS:
			if PRESETS[preset].keys().all(func(part: String) -> bool: return part in ["blur", "upscale"] or of(part) == PRESETS[preset][part]):
				_values["blur"] = PRESETS[preset].blur
	if PRESETS.cinematic.keys().all(func(part: String) -> bool: return part == "upscale" or of(part) == OLD_CINEMATIC.get(part, PRESETS.cinematic[part])):
		set_value("preset", "cinematic")
	for action: String in ACTIONS:
		var saved = config.get_value("controls", action) if config.has_section_key("controls", action) else null
		if saved is Array and not saved.is_empty() and saved.all(func(code: Variant) -> bool: return code is String and code.length() > 1 and code[0] in "kba"):
			_set_controls(action, saved)
			# A button that somebody picked for this one is no longer what another has it for.
			for other: String in ACTIONS:
				if other != action and not config.has_section_key("controls", other):
					_set_controls(other, codes(other).filter(func(code: String) -> bool: return code not in saved))
