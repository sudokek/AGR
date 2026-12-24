class_name LandingGauge
extends Control
## Helps with landing a jump. Shortly before take-off a dial comes up that shows
## the ship from the side, over a wedge for the slope it will land on. It says how
## far the nose has to go, or that the ship is too slow to get across. In the air
## there is also a ring straight ahead: put the nose's marker in it.

const RADIUS := 78.0
## The dial's middle, from the middle of the bottom edge. It sits to the side, so
## that the ring never ends up under it.
const DIAL := Vector2(-370, -130)
## How far down the screen the words are.
const WORDS := 0.24
## Seconds before take-off that the dial comes up.
const WARNING := 2.0
## How far ahead of the ship the ring and the marker are, in metres.
const AIM := 60.0
const MATCHED := Color(0.25, 1.0, 0.5)
const OFF := Color(1.0, 0.65, 0.15)
const SLOW := Color(1.0, 0.3, 0.25)
const SHADE := Color(0, 0, 0, 0.55)

var _nose := 0.0
var _landing := 0.0
## Share of the flight that is left.
var _left := 0.0
var _margin := 0.0
var _flying := false
## The speed the jump takes, while the ship is slower than that.
var _needed := 0.0
## Where the ring and the nose's marker are on the screen, and the ring's size.
var _ring := Vector2.ZERO
var _marker := Vector2.ZERO
var _ring_size := 0.0
var _shown := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func show_ship(ship: Ship) -> void:
	var layout := ship.layout
	var gap := layout.gap_ahead(ship.s, maxf(ship.speed(), 60.0) * WARNING) if ship.alive else Vector2.ZERO
	visible = gap != Vector2.ZERO
	if not visible:
		_shown = 0.0
		return
	_shown = move_toward(_shown, 1.0, get_process_delta_time() * 5.0)
	_flying = ship.airborne
	# Before take-off, the nose is where the ramp will leave it.
	_nose = ship.nose if _flying else layout.climb_at(gap.x - 1.0)
	_landing = layout.climb_at(gap.y + 1.0)
	var needed := layout.jump_speed(gap.x)
	_needed = 0.0 if _flying or ship.velocity.x >= needed else needed
	_left = clampf((gap.y - ship.s) / (gap.y - gap.x), 0.0, 1.0)
	_margin = deg_to_rad(ship.stats.perfect_angle)
	var camera := get_viewport().get_camera_3d()
	if _flying and camera:
		var level := Vector3(-ship.global_basis.z.x, 0.0, -ship.global_basis.z.z).normalized()
		_ring = _on_screen(camera, ship, level, _landing)
		_marker = _on_screen(camera, ship, level, _nose)
		# Never off the screen, however steep it gets.
		var edge := Rect2(Vector2.ZERO, size).grow(-60.0)
		_ring = _ring.clamp(edge.position, edge.end)
		_marker = _marker.clamp(edge.position, edge.end)
		_ring_size = maxf(_on_screen(camera, ship, level, _landing + _margin).distance_to(_on_screen(camera, ship, level, _landing)), 20.0)
	queue_redraw()


static func _on_screen(camera: Camera3D, ship: Ship, level: Vector3, angle: float) -> Vector2:
	return camera.unproject_position(ship.global_position + (level * cos(angle) + Vector3.UP * sin(angle)) * AIM)


func _draw() -> void:
	modulate.a = _shown
	var off := rad_to_deg(_nose - _landing)
	var matched := absf(off) <= rad_to_deg(_margin)
	var color := MATCHED if matched else OFF
	var middle := Vector2(size.x / 2.0, size.y) + DIAL
	draw_circle(middle, RADIUS, SHADE)
	# Runs down to nothing at the moment of landing.
	draw_arc(middle, RADIUS - 3.0, -PI / 2.0, -PI / 2.0 + TAU * _left, 48, Color(1, 1, 1, 0.8), 4.0, true)
	for way: float in [0.0, PI]:
		var wedge := PackedVector2Array([middle])
		for i in 7:
			wedge.append(middle + Vector2.from_angle(way - _landing + lerpf(-_margin, _margin, i / 6.0)) * (RADIUS - 8.0))
		draw_colored_polygon(wedge, Color(MATCHED, 0.55))
	draw_set_transform(middle, -_nose)
	draw_colored_polygon(PackedVector2Array([Vector2(50, 4), Vector2(8, -9), Vector2(-30, -9), Vector2(-44, -24), Vector2(-46, 6), Vector2(-10, 10)]), color)
	draw_set_transform(Vector2.ZERO)
	var text := "HOLD IT" if matched else "NOSE %s  %d°" % ["DOWN" if off > 0.0 else "UP", roundi(absf(off))]
	_write(Vector2(size.x / 2.0, size.y * WORDS), text if _flying else "JUMP:  " + text, 30, color)
	if _needed > 0.0:
		_write(Vector2(size.x / 2.0, size.y * WORDS - 44.0), "TOO SLOW!  NEEDS %s" % Hud.speed_text(_needed), 40, SLOW)
	if _flying:
		_draw_aim(color, matched)


func _draw_aim(color: Color, matched: bool) -> void:
	# A row of arrows from the nose to the ring.
	var gap := _ring - _marker
	var room := gap.length() - _ring_size - 24.0
	var way := gap.normalized()
	if not matched:
		for i in int(room / 22.0):
			var at := _marker + way * (30.0 + i * 22.0)
			var side := way.orthogonal() * 9.0
			draw_polyline(PackedVector2Array([at - side - way * 7.0, at, at + side - way * 7.0]), Color(color, 0.85), 4.0, true)
	draw_arc(_ring, _ring_size, 0.0, TAU, 40, SHADE, 10.0, true)
	draw_arc(_ring, _ring_size, 0.0, TAU, 40, MATCHED, 5.0, true)
	# The nose: a pair of wings with a dot between them.
	for look: Array in [[SHADE, 10.0, 9.0], [color, 5.0, 6.0]]:
		for side: float in [-1.0, 1.0]:
			draw_line(_marker + Vector2(side * 14.0, 0), _marker + Vector2(side * 40.0, 0), look[0], look[1], true)
		draw_circle(_marker, look[2], look[0])


func _write(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var from := at - Vector2(300, 0)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 600, font_size, 8, Color(0, 0, 0, 0.7))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 600, font_size, color)
