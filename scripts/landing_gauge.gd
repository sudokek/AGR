class_name LandingGauge
extends Control
## Shown on a jump's ramp and in the air: the ship from the side, over a wedge
## for the slope it will land on. Turn the ship into the wedge.

const RADIUS := 78.0
const MATCHED := Color(0.25, 1.0, 0.5)
const OFF := Color(1.0, 0.65, 0.15)

var _nose := 0.0
var _landing := 0.0
var _left := 0.0
var _margin := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func show_ship(ship: Ship) -> void:
	var gap := ship.layout.gap_of(ship.layout.piece_index(ship.s))
	visible = ship.alive and gap != Vector2.ZERO and ship.s < gap.y
	if not visible:
		return
	_nose = ship.nose if ship.airborne else ship.layout.climb_at(ship.s)
	_landing = ship.layout.climb_at(gap.y + 1.0)
	_left = clampf((gap.y - ship.s) / (gap.y - gap.x), 0.0, 1.0)
	_margin = deg_to_rad(ship.stats.perfect_angle)
	queue_redraw()


func _draw() -> void:
	var middle := Vector2.ONE * RADIUS
	var color := MATCHED if absf(_nose - _landing) <= _margin else OFF
	draw_circle(middle, RADIUS, Color(0, 0, 0, 0.45))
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
