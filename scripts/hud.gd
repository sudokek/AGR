class_name Hud
extends CanvasLayer
## Speed, energy and lap times.

## Purely for show: the real speed stays manageable and the dial flatters it.
const SPEED_SHOWN := 3.6 * 2.2
const MILES := 0.6214
## Below this share of the bar the warnings start.
const LOW_ENERGY := 0.3
## The colour of the energy bar's edge, sparks and warning while weather eats at it.
const WEAR := Color(1.0, 0.5, 0.1)
## How many racers the list shows: the player and those right around them.
const AROUND := 5
const AHEAD := Color(0.35, 1.0, 0.5)
const BEHIND := Color(1.0, 0.35, 0.3)
## How many lines of lap and times there are at most.
const LINES := 4

var _speed := _label(64, HORIZONTAL_ALIGNMENT_RIGHT)
var _energy := ProgressBar.new()
var _energy_fill := StyleBoxFlat.new()
var _energy_back := StyleBoxFlat.new()
## The top left corner: the place, the lap and times in two columns, and who is around.
var _corner := VBoxContainer.new()
var _place := _label(34, HORIZONTAL_ALIGNMENT_LEFT)
var _times := GridContainer.new()
var _words: Array[Label] = []
var _values: Array[Label] = []
var _around := VBoxContainer.new()
## The lines of that list: a face, a place, a name and the seconds to the player each.
var _faces: Array[TextureRect] = []
var _numbers: Array[Label] = []
var _names: Array[Label] = []
var _apart: Array[Label] = []
var _message := _label(44, HORIZONTAL_ALIGNMENT_CENTER)
## Under that: a lap against the one before, what else there is to say, and small print.
var _change := _label(34, HORIZONTAL_ALIGNMENT_CENTER)
var _more := _label(44, HORIZONTAL_ALIGNMENT_CENTER)
var _under := _label(26, HORIZONTAL_ALIGNMENT_CENTER)
var _count := _label(170, HORIZONTAL_ALIGNMENT_CENTER)
var _count_tween: Tween
var _wrong_way := _label(52, HORIZONTAL_ALIGNMENT_CENTER)
var _hints := ButtonHints.new()
## Whether the ship is seen from the audience: nothing rushes past there.
var from_crowd := false
## Who the player is looking at, when they aren't in the race themselves.
var _watched := VBoxContainer.new()
var _watched_name := _label(30, HORIZONTAL_ALIGNMENT_CENTER)
var _lines := ColorRect.new()
## How far the lines at the edges have flown.
var _flown := 0.0
var _edges := ColorRect.new()
var _dust := ColorRect.new()
var _energy_label := _label(20, HORIZONTAL_ALIGNMENT_RIGHT)
## While the weather eats at the ship's energy: its name over the bar, and sparks that
## come off the end of the bar.
var _wear_label := _label(20, HORIZONTAL_ALIGNMENT_LEFT)
var _sparks := CPUParticles2D.new()
var _flash := 0.0
## Where everybody is on the lap.
var map := TrackMap.new()
## Which way the super tight turn just ahead goes.
var _turn := TurnSign.new()


func _ready() -> void:
	_add_overlay(_dust, preload("res://shaders/dust_veil.gdshader"))
	_add_overlay(_lines, preload("res://shaders/speed_lines.gdshader"))
	_add_overlay(_edges, preload("res://shaders/danger_edges.gdshader"))

	add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_turn)
	_turn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_turn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(_corner, Control.PRESET_TOP_LEFT, Rect2(24, 14, 0, 0))
	_corner.add_theme_constant_override("separation", 3)
	_corner.add_child(_place)
	_place.visible = false
	_corner.add_child(_times)
	_times.columns = 2
	_times.add_theme_constant_override("h_separation", 10)
	_times.add_theme_constant_override("v_separation", -2)
	# The last of these is the gap to the ghost.
	for i in LINES + 1:
		_words.append(_label(16, HORIZONTAL_ALIGNMENT_LEFT))
		_words[i].self_modulate.a = 0.7
		_values.append(_label(16, HORIZONTAL_ALIGNMENT_LEFT))
		_times.add_child(_words[i])
		_times.add_child(_values[i])
	_words[LINES].text = "GAP"
	show_gap(NAN)
	_corner.add_child(_around)
	_around.add_theme_constant_override("separation", 0)
	_around.visible = false
	for i in AROUND:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		_around.add_child(line)
		_faces.append(Portraits.frame(20))
		_numbers.append(_label(14, HORIZONTAL_ALIGNMENT_RIGHT))
		_numbers[i].custom_minimum_size.x = 18.0
		_names.append(_label(14, HORIZONTAL_ALIGNMENT_LEFT))
		# Room for the longest name of a driver, so that the seconds are in one column.
		_names[i].custom_minimum_size.x = 86.0
		_apart.append(_label(14, HORIZONTAL_ALIGNMENT_LEFT))
		for part: Control in [_faces[i], _numbers[i], _names[i], _apart[i]]:
			line.add_child(part)
	var said := VBoxContainer.new()
	said.add_theme_constant_override("separation", 0)
	_put(said, Control.PRESET_CENTER, Rect2(-500, -170, 1000, 80))
	for label: Label in [_message, _change, _more, _under]:
		said.add_child(label)
	show_message("")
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
	switch.hints = [["airbrakes", "Watch somebody else"], ["view", "Change view"]]
	_watched.add_child(switch)
	_hints.visible = Settings.of("hints")
	_hints.hints = [["accelerate", "Accelerate"], ["brake", "Brake"], ["steer", "Steer"], ["drift", "Drift"],
			["airbrakes", "Strafe"], ["boost", "Boost (from lap 2, uses energy)"],
			["nose", "Tilt nose"], ["look", "Look"], ["view", "Change view"], ["map", "Change map"], ["pause", "Pause"]]
	# Up from the bottom edge for as many lines as it takes, clear of the energy bar.
	_put(_hints, Control.PRESET_BOTTOM_WIDE, Rect2(28, -20, -528, 0))
	_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_put(_energy_label, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -92, 440, 30))
	_energy.show_percentage = false
	_energy.add_theme_stylebox_override("background", _energy_back)
	_energy.add_theme_stylebox_override("fill", _energy_fill)
	_put(_wear_label, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -92, 440, 30))
	_wear_label.visible = false
	_energy_back.border_color = WEAR
	_sparks.emitting = false
	_sparks.amount = 36
	_sparks.lifetime = 0.7
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(3, 14)
	_sparks.direction = Vector2(0.25, -1)
	_sparks.spread = 40.0
	_sparks.gravity = Vector2(0, -90)
	_sparks.initial_velocity_min = 30.0
	_sparks.initial_velocity_max = 120.0
	_sparks.scale_amount_min = 2.5
	_sparks.scale_amount_max = 5.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.35))
	fade.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	_sparks.color_ramp = fade
	_energy.add_child(_sparks)


func show_hints(on: bool) -> void:
	_hints.visible = on and not _watched.visible


## How far up from the bottom edge the controls reach, if they are shown.
func hints_top() -> float:
	return _hints.size.y - _hints.offset_bottom if _hints.visible else 0.0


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
	_speed.text = "%d %s" % [roundi(ship.real_speed() * SPEED_SHOWN * (MILES if units == "mph" else 1.0)), units]
	_energy.max_value = ship.stats.max_energy
	_energy.value = ship.energy
	if ship.recharging:
		_energy_fill.bg_color = Color(0.2, 1.0, 0.5)
	elif ship.energy < ship.stats.max_energy * LOW_ENERGY and not ship.finished:
		_energy_fill.bg_color = Color(1.0, 0.25, 0.2)
	else:
		_energy_fill.bg_color = Color(0.25, 0.75, 1.0)
	_show_wear(ship)
	_show_danger(ship)
	_turn.show_for(ship, from_crowd)
	# Not for the moment it takes to drift out of a crossing and back in.
	_wrong_way.visible = ship.strayed_for > 0.4 and ship.alive and Time.get_ticks_msec() % 700 < 500
	var rush := pow(clampf((ship.speed() - ship.stats.fast_speed * 0.25) / (ship.stats.fast_speed * 0.7), 0.0, 1.0), 0.6)
	if from_crowd:
		rush = 0.0
	var past := 0.0 if from_crowd else SpeedFeel.beyond(ship)
	_flown = fposmod(_flown + get_process_delta_time() * (2.5 + 1.5 * past), 1000.0)
	(_lines.material as ShaderMaterial).set_shader_parameter("beyond", past)
	(_lines.material as ShaderMaterial).set_shader_parameter("flown", _flown)
	(_lines.material as ShaderMaterial).set_shader_parameter("strength", (rush * 0.9 + (0.0 if from_crowd else ship.helped()) * 0.5) * Settings.share("lines"))
	var dusty := ship.dusty() if ship.alive and not from_crowd else 0.0
	_dust.visible = dusty > 0.0
	if _dust.visible:
		var paint: ShaderMaterial = _dust.material
		paint.set_shader_parameter("strength", dusty)
		paint.set_shader_parameter("dust", ship.dust_color())


## Weather that costs the ship energy shows on the bar itself: the bar flickers like
## fire inside a glowing edge, sparks come off its end, and the weather's name stands
## over it.
func _show_wear(ship: Ship) -> void:
	var over := ship.layout.zone_at(ship.s) if ship.layout and ship.alive and not ship.finished else ""
	var wearing := Weather.wears(over)
	_wear_label.visible = wearing
	_sparks.emitting = wearing
	_energy_back.set_border_width_all(3 if wearing else 0)
	if not wearing:
		return
	var now := Time.get_ticks_msec() * 0.001
	var flicker := 0.5 + 0.3 * sin(now * 19.0) + 0.2 * sin(now * 47.0 + 1.3)
	_wear_label.text = Weather.kind_of(over).name.to_upper()
	_wear_label.modulate = WEAR.lerp(Color(1.0, 0.9, 0.5), flicker * 0.6)
	_energy_fill.bg_color = _energy_fill.bg_color.lerp(WEAR, 0.35 + 0.4 * flicker)
	_energy_back.border_color = WEAR.lerp(Color(1.0, 0.85, 0.3), flicker)
	_sparks.position = Vector2(_energy.size.x * ship.energy / ship.stats.max_energy, _energy.size.y * 0.5)


func _show_danger(ship: Ship) -> void:
	# Nothing can happen to a ship that has finished, so it gets no warnings.
	var at_risk := ship.alive and not ship.finished and not ship.remote and not _watched.visible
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
	_show_lines([["LAP", format_time(lap)], ["LAST", format_time(last)], ["BEST", format_time(best)]])


func show_three(lap: int, time: float, last: float, best: float) -> void:
	_show_lines([["LAP", _lap_of(lap)], ["TIME", format_time(time)], ["LAST", format_time(last)], ["BEST", format_time(best)]])


static func _lap_of(lap: int) -> String:
	return "%d / %d" % [clampi(lap, 1, Racers.LAPS), Racers.LAPS]


func _show_lines(lines: Array) -> void:
	for i in LINES:
		_words[i].visible = i < lines.size()
		_values[i].visible = _words[i].visible
		if _words[i].visible:
			_words[i].text = lines[i][0]
			_values[i].text = lines[i][1]


## Where the player is in the race, and who is right around them.
func show_race(racers: Racers) -> void:
	var ship := racers.player
	_place.text = "%d / %d" % [ship.place, racers.order.size()]
	var lines := [["LAP", _lap_of(ship.lap)], ["TIME", format_time(racers.clock)]]
	if not Career.racing():
		lines.insert(1, ["LIVES", str(racers.lives_of(ship))])
	if racers is OnlineRacers and not is_nan(racers.time_left()):
		lines.append(["LEFT", format_time(racers.time_left())])
	_show_lines(lines)
	var shown := not ship.finished or ship.remote
	var from := clampi(ship.place - 3, 0, maxi(racers.order.size() - AROUND, 0))
	for k in AROUND:
		var line: Control = _names[k].get_parent()
		line.visible = from + k < racers.order.size()
		if not line.visible:
			continue
		var other := racers.order[from + k]
		_faces[k].texture = racers.portrait_of(other)
		_numbers[k].text = "–" if racers.outs.has(other) else str(from + k + 1)
		_names[k].text = racers.name_of(other)
		for label: Label in [_numbers[k], _names[k]]:
			label.modulate = Results.YOU if other == ship else Color.WHITE
		show_change(_apart[k], racers.gap_to(other) if shown else NAN)
		if racers.outs.has(other):
			_apart[k].visible = true
			_apart[k].text = "OUT"
			_apart[k].modulate = Color(1, 1, 1, 0.6)
	_place.visible = shown
	_times.visible = shown
	_around.visible = shown
	# Where they are, the finish has its own.
	show_hints(shown and Settings.of("hints"))


## 1st, 2nd, 3rd, 4th...
static func nth(number: int) -> String:
	var ending: String = "th" if number % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(number % 10, "th")
	return str(number) + ending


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


## `change` is how much longer a lap took than the one before, if there was one.
func show_message(text: String, small := false, change := NAN) -> void:
	# It belongs to the first line, which is the time.
	_more.visible = not is_nan(change) and "\n" in text
	_message.text = text.get_slice("\n", 0) if _more.visible else text
	_more.text = text.trim_prefix(_message.text + "\n")
	_message.add_theme_font_size_override("font_size", 24 if small else 44)
	show_change(_change, change)
	show_under("")


## Small print under the message.
func show_under(text: String) -> void:
	_under.text = text
	_under.visible = text != ""


func has_under() -> bool:
	return _under.visible


static func show_change(label: Label, change: float) -> void:
	label.visible = not is_nan(change)
	if label.visible:
		label.text = "%+.3f" % change
		label.modulate = BEHIND if change > 0.0 else AHEAD


## How many seconds the player is behind the ghost, below 0 if ahead of it. NAN hides it.
func show_gap(seconds: float) -> void:
	show_change(_values[LINES], seconds)
	_words[LINES].visible = _values[LINES].visible


static func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "-:--.---"
	var ms := roundi(seconds * 1000.0)
	return "%d:%02d.%03d" % [ms / 60000, ms / 1000 % 60, ms % 1000]
