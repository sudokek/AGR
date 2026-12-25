extends Node
## Every option the player can change: what it can be set to, saving it, and
## putting it into effect. Autoloaded as Settings. The Settings screen is drawn
## from PAGES, so a new option is a line there and, if needed, a case in _apply.

signal changed(id: String)

const PATH := "user://settings.cfg"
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
		["ui_size", "Menu and HUD size", 100, {from = 70, to = 130, step = 5, unit = "%"}],
		["show_fps", "Show frame rate", false, ON_OFF],
	],
	"Graphics": [
		["preset", "Quality", "high", [["low", "Low"], ["medium", "Medium"], ["high", "High"], ["ultra", "Ultra"]]],
		["render", "Render scale", 100, {from = 50, to = 150, step = 10, unit = "%"}],
		["smoothing", "Anti-aliasing", "msaa4", [["off", "Off"], ["fxaa", "FXAA"], ["msaa2", "MSAA 2x"], ["msaa4", "MSAA 4x"], ["msaa8", "MSAA 8x"]]],
		["shadows", "Shadows", 4096, [[0, "Off"], [1024, "Low"], [2048, "Medium"], [4096, "High"], [8192, "Ultra"]]],
		["glow", "Glow", true, ON_OFF],
		["fog", "Distance haze", true, ON_OFF],
		["weather", "Weather effects", true, ON_OFF],
		["reflections", "Wet road reflections", true, ON_OFF],
	],
	"Sound": [
		["Master", "Everything", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Music", "Music", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Engine", "Engine", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Wind", "Wind", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Effects", "Boost, crashes and explosions", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Alarm", "Low energy alarm", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["Weather", "Rain and thunder", 100, {from = 0, to = 100, step = 5, unit = "%"}],
		["mute_away", "Mute when in another window", false, ON_OFF],
	],
	"Camera": [
		["view", "Starting view", 1, [[0, "1st person"], [1, "3rd person"], [2, "3rd person, far"]]],
		["fov", "Field of view", 0, {from = -15, to = 15, step = 1, unit = "°"}],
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
		["map", "Track map", "map", [["map", "Course map"], ["bar", "Lap bar"], ["loop", "Around the screen"], ["off", "Off"]]],
		["ghost", "Ghost of your best lap in Time Trial", true, ON_OFF],
		["laps_kept", "Time Trial laps kept for each map", 20, [[1, "Best one"], [3, "Best 3"], [5, "Best 5"], [10, "Best 10"], [20, "Best 20"], [30, "Best 30"], [40, "Best 40"], [50, "Best 50"], [60, "Best 60"], [70, "Best 70"], [80, "Best 80"], [90, "Best 90"], [100, "Best 100"], [0, "Unlimited"]]],
		["upload", "Send my best laps to the server", true, ON_OFF],
		["steam_name", "Use my Steam name until I type one", true, ON_OFF],
		["units", "Speed shown in", "km/h", [["km/h", "km/h"], ["mph", "mph"]]],
		["hints", "Show controls on the race screen", false, ON_OFF],
		["pause_away", "Pause when in another window", true, ON_OFF],
	],
}
const PRESETS := {
	"low": {render = 70, smoothing = "off", shadows = 0, glow = false, reflections = false},
	"medium": {render = 100, smoothing = "fxaa", shadows = 2048, glow = true, reflections = false},
	"high": {render = 100, smoothing = "msaa4", shadows = 4096, glow = true, reflections = true},
	"ultra": {render = 100, smoothing = "msaa8", shadows = 8192, glow = true, reflections = true},
}
const BUSES := ["Music", "Engine", "Wind", "Effects", "Alarm", "Weather"]
## These touch the window, so they are left alone until they are changed.
const WINDOW_OPTIONS := ["window", "size", "monitor", "vsync"]
## The stick axes that go up and down. "invert_y" is about these.
const UP_DOWN_AXES := [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]
## The controls that can be changed, in the order they are shown.
const ACTIONS := {
	"accelerate": "Accelerate", "brake": "Brake", "steer_left": "Steer left", "steer_right": "Steer right",
	"drift": "Drift", "airbrake_left": "Strafe left", "airbrake_right": "Strafe right", "boost": "Boost",
	"nose_up": "Nose up (in the air)", "nose_down": "Nose down (in the air)", "change_view": "Change view",
	"change_map": "Change track map", "chat": "Chat in multiplayer", "pause": "Pause",
}

var _options := {}
var _values := {}
var _default_controls := {}
var _fps := Label.new()
var _fps_wait := 0.0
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
	_load()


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
		if option[0] != "preset" and of(option[0]) != option[2]:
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
			world.adjustment_enabled = value != 100
			world.adjustment_brightness = share(id)
		"ui_size":
			window.content_scale_factor = share(id)
		"show_fps":
			_fps.visible = value
		"render":
			window.scaling_3d_scale = share(id)
		"smoothing":
			window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if value == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
			window.msaa_3d = {"msaa2": Viewport.MSAA_2X, "msaa4": Viewport.MSAA_4X, "msaa8": Viewport.MSAA_8X}.get(value, Viewport.MSAA_DISABLED)
		"shadows":
			if value > 0:
				RenderingServer.directional_shadow_atlas_set_size(value, true)
		"glow":
			world.glow_enabled = value
		"fog":
			world.fog_enabled = value
		"Master", "Music", "Engine", "Wind", "Effects", "Alarm", "Weather":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index(id), linear_to_db(maxf(share(id), 0.0001)))
		"dead_zone":
			for action in ["steer_left", "steer_right", "look_left", "look_right", "look_up", "look_down", "nose_up", "nose_down"]:
				# Steering shares its stick with the nose, so tilting takes a clearer push.
				InputMap.action_set_deadzone(action, share(id) * (2.0 if action in ["nose_up", "nose_down"] else 1.0))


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
	config.save(PATH)


func _load() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	for id: String in _options:
		var saved = config.get_value("options", id) if config.has_section_key("options", id) else null
		if saved != null and choices(id).any(func(choice: Array) -> bool: return typeof(choice[0]) == typeof(saved) and choice[0] == saved):
			_values[id] = saved
		# The nose's way comes with the controls, below.
		if id not in ["preset", "invert_y"] and (id not in WINDOW_OPTIONS or of(id) != _options[id][2]):
			_apply(id)
	for action: String in ACTIONS:
		var saved = config.get_value("controls", action) if config.has_section_key("controls", action) else null
		if saved is Array and not saved.is_empty() and saved.all(func(code: Variant) -> bool: return code is String and code.length() > 1 and code[0] in "kba"):
			_set_controls(action, saved)
