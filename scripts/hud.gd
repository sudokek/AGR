class_name Hud
extends CanvasLayer
## Speed, energy and lap times.

## Purely for show: the real speed stays manageable and the dial flatters it.
const SPEED_SHOWN := 3.6 * 2.2
const MILES := 0.6214
## Below this share of the bar the warnings start.
const LOW_ENERGY := 0.3

var _speed := _label(64, HORIZONTAL_ALIGNMENT_RIGHT)
var _energy := ProgressBar.new()
var _energy_fill := StyleBoxFlat.new()
var _energy_back := StyleBoxFlat.new()
var _times := _label(24, HORIZONTAL_ALIGNMENT_LEFT)
var _message := _label(44, HORIZONTAL_ALIGNMENT_CENTER)
var _hints := ButtonHints.new()
var _lines := ColorRect.new()
var _edges := ColorRect.new()
var _energy_label := _label(20, HORIZONTAL_ALIGNMENT_RIGHT)
var _flash := 0.0
var _gauge := LandingGauge.new()


func _ready() -> void:
	_add_overlay(_lines, preload("res://shaders/speed_lines.gdshader"))
	_add_overlay(_edges, preload("res://shaders/danger_edges.gdshader"))

	_place(_times, Control.PRESET_TOP_LEFT, Rect2(28, 20, 500, 120))
	_place(_message, Control.PRESET_CENTER, Rect2(-500, -170, 1000, 80))
	_place(_speed, Control.PRESET_BOTTOM_RIGHT, Rect2(-460, -176, 430, 80))
	_place(_energy, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -58, 440, 32))
	add_child(_gauge)
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hints.visible = Settings.of("hints")
	_hints.hints = [["accelerate", "Accelerate"], ["brake", "Brake"], ["steer", "Steer"], ["drift", "Drift"],
			["airbrakes", "Strafe, hold both to brake"], ["boost", "Boost (from lap 2, uses energy)"],
			["nose", "Tilt nose in the air"], ["look", "Look"], ["view", "Change view"], ["pause", "Pause"]]
	# Up from the bottom edge for as many lines as it takes, clear of the energy bar.
	_place(_hints, Control.PRESET_BOTTOM_WIDE, Rect2(28, -20, -528, 0))
	_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_place(_energy_label, Control.PRESET_BOTTOM_RIGHT, Rect2(-470, -92, 440, 30))
	_energy.show_percentage = false
	_energy.add_theme_stylebox_override("background", _energy_back)
	_energy.add_theme_stylebox_override("fill", _energy_fill)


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


func _place(control: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	add_child(control)
	control.set_anchors_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func show_ship(ship: Ship) -> void:
	_speed.text = speed_text(ship.speed())
	_energy.max_value = ship.stats.max_energy
	_energy.value = ship.energy
	if ship.recharging:
		_energy_fill.bg_color = Color(0.2, 1.0, 0.5)
	elif ship.energy < ship.stats.max_energy * LOW_ENERGY:
		_energy_fill.bg_color = Color(1.0, 0.25, 0.2)
	else:
		_energy_fill.bg_color = Color(0.25, 0.75, 1.0)
	_gauge.show_ship(ship)
	_show_danger(ship)
	var rush := clampf((ship.speed() - ship.stats.top_speed * 0.4) / (ship.stats.top_speed * 0.7), 0.0, 1.0)
	(_lines.material as ShaderMaterial).set_shader_parameter("strength", rush * 0.9 * Settings.share("lines"))


static func speed_text(speed: float) -> String:
	var units: String = Settings.of("units")
	return "%d %s" % [roundi(speed * SPEED_SHOWN * (MILES if units == "mph" else 1.0)), units]


func _show_danger(ship: Ship) -> void:
	var critical := ship.critical and ship.alive
	var low := ship.alive and ship.energy < ship.stats.max_energy * LOW_ENERGY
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


func show_message(text: String) -> void:
	_message.text = text


static func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "-:--.---"
	var ms := roundi(seconds * 1000.0)
	return "%d:%02d.%03d" % [ms / 60000, ms / 1000 % 60, ms % 1000]
