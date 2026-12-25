class_name Hud
extends CanvasLayer
## Speed, energy and lap times.

## Purely for show: the real speed stays manageable and the dial flatters it.
const SPEED_SHOWN := 3.6 * 2.2
const MILES := 0.6214
## Below this share of the bar the warnings start.
const LOW_ENERGY := 0.3
## How many racers the list shows: the player and those right around them.
const AROUND := 5
## Seconds the name of a song shows.
const SONG_TIME := 6.0

var _speed := _label(64, HORIZONTAL_ALIGNMENT_RIGHT)
var _energy := ProgressBar.new()
var _energy_fill := StyleBoxFlat.new()
var _energy_back := StyleBoxFlat.new()
var _times := _label(24, HORIZONTAL_ALIGNMENT_LEFT)
var _place := _label(64, HORIZONTAL_ALIGNMENT_LEFT)
var _around := VBoxContainer.new()
## The lines of that list: a face and a name each.
var _faces: Array[TextureRect] = []
var _names: Array[Label] = []
## The song that has just begun, and the seconds it still shows.
var _song := _label(20, HORIZONTAL_ALIGNMENT_CENTER)
var _song_left := 0.0
var _message := _label(44, HORIZONTAL_ALIGNMENT_CENTER)
var _count := _label(170, HORIZONTAL_ALIGNMENT_CENTER)
var _count_tween: Tween
var _wrong_way := _label(52, HORIZONTAL_ALIGNMENT_CENTER)
var _hints := ButtonHints.new()
## Who the player is looking at, when they aren't in the race themselves.
var _watched := VBoxContainer.new()
var _watched_name := _label(30, HORIZONTAL_ALIGNMENT_CENTER)
var _lines := ColorRect.new()
var _edges := ColorRect.new()
var _energy_label := _label(20, HORIZONTAL_ALIGNMENT_RIGHT)
var _flash := 0.0
## Where everybody is on the lap.
var map := TrackMap.new()


func _ready() -> void:
	_add_overlay(_lines, preload("res://shaders/speed_lines.gdshader"))
	_add_overlay(_edges, preload("res://shaders/danger_edges.gdshader"))

	add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_times, Control.PRESET_TOP_LEFT, Rect2(28, 20, 500, 120))
	_put(_place, Control.PRESET_TOP_LEFT, Rect2(28, 8, 500, 90))
	_put(_around, Control.PRESET_TOP_LEFT, Rect2(28, 172, 400, 160))
	_around.add_theme_constant_override("separation", 2)
	_around.visible = false
	for i in AROUND:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_around.add_child(line)
		_faces.append(Portraits.frame(28))
		_names.append(_label(20, HORIZONTAL_ALIGNMENT_LEFT))
		line.add_child(_faces[i])
		line.add_child(_names[i])
	_put(_song, Control.PRESET_CENTER_TOP, Rect2(-400, 22, 800, 30))
	_song.modulate.a = 0.0
	_put(_message, Control.PRESET_CENTER, Rect2(-500, -170, 1000, 80))
	_put(_count, Control.PRESET_CENTER, Rect2(-400, -330, 800, 240))
	_count.pivot_offset = Vector2(400, 120)
	_put(_wrong_way, Control.PRESET_CENTER, Rect2(-500, -260, 1000, 80))
	_wrong_way.text = "WRONG WAY"
	_wrong_way.modulate = Color(1.0, 0.3, 0.25)
	_wrong_way.visible = false
	_put(_speed, Control.PRESET_BOTTOM_RIGHT, Rect2(-460, -176, 430, 80))
	_put(_energy, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -58, 440, 32))
	_put(_watched, Control.PRESET_CENTER_BOTTOM, Rect2(-300, -150, 600, 0))
	_watched.visible = false
	_watched_name.modulate = Results.YOU
	_watched.add_child(_watched_name)
	var next_race := _label(20, HORIZONTAL_ALIGNMENT_CENTER)
	next_race.text = "You're in the next race"
	_watched.add_child(next_race)
	var switch := ButtonHints.new()
	switch.alignment = FlowContainer.ALIGNMENT_CENTER
	switch.hints = [["airbrakes", "Watch somebody else"]]
	_watched.add_child(switch)
	_hints.visible = Settings.of("hints")
	_hints.hints = [["accelerate", "Accelerate"], ["brake", "Brake"], ["steer", "Steer"], ["drift", "Drift"],
			["airbrakes", "Strafe, hold both to brake"], ["boost", "Boost (from lap 2, uses energy)"],
			["nose", "Tilt nose"], ["look", "Look"], ["view", "Change view"], ["map", "Change map"], ["pause", "Pause"]]
	# Up from the bottom edge for as many lines as it takes, clear of the energy bar.
	_put(_hints, Control.PRESET_BOTTOM_WIDE, Rect2(28, -20, -528, 0))
	_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_put(_energy_label, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -92, 440, 30))
	_energy.show_percentage = false
	_energy.add_theme_stylebox_override("background", _energy_back)
	_energy.add_theme_stylebox_override("fill", _energy_fill)


func show_hints(on: bool) -> void:
	_hints.visible = on and not _watched.visible


func _add_overlay(rect: ColorRect, shader: Shader) -> void:
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Lights up the screen edges when the ship takes a hit.
func flash(amount: float) -> void:
	_flash = maxf(_flash, amount)


static func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.horizontal_alignment = align
	return label


func _put(control: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	add_child(control)
	control.set_anchors_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func show_ship(ship: Ship) -> void:
	var units: String = Settings.of("units")
	_speed.text = "%d %s" % [roundi(ship.speed() * SPEED_SHOWN * (MILES if units == "mph" else 1.0)), units]
	_energy.max_value = ship.stats.max_energy
	_energy.value = ship.energy
	if ship.recharging:
		_energy_fill.bg_color = Color(0.2, 1.0, 0.5)
	elif ship.energy < ship.stats.max_energy * LOW_ENERGY and not ship.finished:
		_energy_fill.bg_color = Color(1.0, 0.25, 0.2)
	else:
		_energy_fill.bg_color = Color(0.25, 0.75, 1.0)
	_show_danger(ship)
	# Not for the moment it takes to drift out of a crossing and back in.
	_wrong_way.visible = ship.strayed_for > 0.4 and ship.alive and Time.get_ticks_msec() % 700 < 500
	var rush := clampf((ship.speed() - ship.stats.fast_speed * 0.4) / (ship.stats.fast_speed * 0.7), 0.0, 1.0)
	(_lines.material as ShaderMaterial).set_shader_parameter("strength", rush * 0.9 * Settings.share("lines"))


func _show_danger(ship: Ship) -> void:
	# Nothing can happen to a ship that has finished, so it gets no warnings.
	var at_risk := ship.alive and not ship.finished and not ship.remote
	var critical := ship.critical and at_risk
	var low := at_risk and ship.energy < ship.stats.max_energy * LOW_ENERGY
	var blink := Time.get_ticks_msec() % 500 < 300
	_energy_label.text = "LOW ENERGY" if low else "ENERGY"
	_energy_label.modulate = Color(1.0, 0.35, 0.3) if low else Color.WHITE
	_energy_back.bg_color = Color(1.0, 0.1, 0.1, 0.9) if critical and blink else Color(0, 0, 0, 0.55)
	_flash = maxf(_flash - get_process_delta_time() * 2.5, 0.0)
	var glow := _flash
	if critical:
		glow = maxf(glow, 0.65 + 0.3 * sin(Time.get_ticks_msec() * 0.012))
	elif low:
		glow = maxf(glow, 0.25)
	(_edges.material as ShaderMaterial).set_shader_parameter("strength", glow * Settings.share("flash"))


func show_times(lap: float, last: float, best: float) -> void:
	_times.text = "LAP   %s\nLAST  %s\nBEST  %s" % [format_time(lap), format_time(last), format_time(best)]


## Where the player is in the race, and who is right around them.
func show_race(racers: Racers) -> void:
	var ship := racers.player
	_place.text = "%d / %d" % [ship.place, racers.order.size()]
	_times.offset_top = 96.0
	_times.text = "LAP   %d / %d\nTIME  %s" % [clampi(ship.lap, 1, Racers.LAPS), Racers.LAPS, format_time(racers.clock)]
	var from := clampi(ship.place - 3, 0, maxi(racers.order.size() - AROUND, 0))
	for k in AROUND:
		var line: Control = _names[k].get_parent()
		line.visible = from + k < racers.order.size()
		if not line.visible:
			continue
		var other := racers.order[from + k]
		_faces[k].texture = racers.portrait_of(other)
		_names[k].text = "%s %d  %s%s" % [">" if other == ship else "  ", from + k + 1, racers.name_of(other), "  OUT" if racers.outs.has(other) else ""]
	var shown := not ship.finished or ship.remote
	_place.visible = shown
	_times.visible = shown
	_around.visible = shown


## 1st, 2nd, 3rd, 4th...
static func nth(number: int) -> String:
	var ending: String = "th" if number % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(number % 10, "th")
	return str(number) + ending


func _process(delta: float) -> void:
	_song_left -= delta
	_song.modulate.a = move_toward(_song.modulate.a, 0.85 if _song_left > 0.0 else 0.0, delta * 2.0)


func show_song(title: String, artist: String) -> void:
	_song.text = "%s, by %s" % [title, artist]
	_song_left = SONG_TIME


## A number of the countdown, or GO!, which drops in large and fades.
func show_count(text: String) -> void:
	if _count_tween:
		_count_tween.kill()
	_count.text = text
	_count.modulate = Results.YOU if text == "GO!" else Color.WHITE
	_count.scale = Vector2.ONE * 1.6
	if text == "":
		return
	_count_tween = create_tween()
	_count_tween.tween_property(_count, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_count_tween.tween_interval(0.45)
	_count_tween.tween_property(_count, "modulate:a", 0.0, 0.3)


func show_watched(who: String) -> void:
	_watched.visible = true
	_watched_name.text = "WATCHING  " + who
	# Those are for flying.
	_hints.visible = false


func show_message(text: String, small := false) -> void:
	_message.text = text
	_message.add_theme_font_size_override("font_size", 24 if small else 44)


static func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "-:--.---"
	var ms := roundi(seconds * 1000.0)
	return "%d:%02d.%03d" % [ms / 60000, ms / 1000 % 60, ms % 1000]
