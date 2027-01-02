class_name GarageGroups
extends Control
## Ships and parts by what they are good at, in one line to pick from, so that there is less to go
## through: with "Tank" only those with a lot of armor are left, the best first.

signal picked(group: String)

## The stats as groups, by their ids in ShipTune.STATS. "" is everything.
const GROUPS := {"": "All", "speed": "Speed", "accel": "Acceleration", "boost": "Boost", "handling": "Handling", "strafe": "Strafe", "armor": "Tank"}
## A ship is in a group with this many points there, or if it is best at it.
const GOOD_AT := 3
## Fewer things than this are seen at once anyway.
const WORTH_IT := 11
const TALL := 28.0
const GAP := 6.0
const SIZE := 16
const PAD := 12.0
## What it takes over the pictures of parts.
const OVER := TALL + 10.0

var group := ""
var _hover := ""
var _areas := {}
## Kept, as a picture nobody holds is gone before it is drawn.
var _icons := []
var _box := StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box.set_corner_radius_all(14)
	_box.corner_detail = 8
	hide()


func _ready() -> void:
	Prompts.device_changed.connect(queue_redraw)


## The ids of a list that are in a group, the best first. `points` is a Callable (id) that gives the
## points of one, and `least` how many it takes. What is best at it is in it with fewer too.
static func of(ids: Array, in_group: String, points: Callable, least := GOOD_AT) -> Array:
	if in_group == "":
		return ids
	var good := {}
	for id: Variant in ids:
		var has: Dictionary = points.call(id)
		var here: int = has.get(in_group, 0)
		if here >= least or here > 0 and here == has.values().max():
			good[id] = here
	var found := good.keys()
	found.sort_custom(func(a: Variant, b: Variant) -> bool: return good[a] > good[b] or good[a] == good[b] and ids.find(a) < ids.find(b))
	return found


## The group after this one, or before it.
static func next(now: String, by: int) -> String:
	var all := GROUPS.keys()
	return all[posmod(all.find(now) + by, all.size())]


## Shows the line with its left end here, or with its middle there.
func show_at(now: String, at: Vector2, by_middle := false) -> void:
	group = now
	var font := get_theme_default_font()
	_areas.clear()
	var x := 0.0
	for one: String in GROUPS:
		var wide := font.get_string_size(GROUPS[one], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + PAD * 2.0
		_areas[one] = Rect2(x, 0, wide, TALL)
		x += wide + GAP
	size = Vector2(x - GAP, TALL)
	position = (at - Vector2(size.x * 0.5 if by_middle else 0.0, 0.0)).round()
	show()
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for one: String in _areas:
		var area: Rect2 = _areas[one]
		_box.bg_color = Color.WHITE if one == group else Color(1, 1, 1, 0.16) if one == _hover else Color(GarageNotes.DARK, 0.6)
		_box.border_color = Color(1, 1, 1, 0.0 if one == group else 0.3)
		_box.set_border_width_all(1)
		draw_style_box(_box, area)
		draw_string(font, area.position + Vector2(PAD, TALL * 0.5 + SIZE * 0.36), GROUPS[one], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, GarageNotes.DARK if one == group else Color(1, 1, 1, 0.9))
	# The key that goes through them, or the two of a pad, at the ends.
	_icons = Prompts.icons("group")
	for i in _icons.size():
		if _icons[i] is Texture2D:
			draw_texture_rect(_icons[i], Rect2(-32.0 if i == 0 else size.x + 4.0, 0, TALL, TALL), false)


func _group_at(point: Vector2) -> String:
	for one: String in _areas:
		if (_areas[one] as Rect2).has_point(point):
			return one
	return "-"


func _has_point(point: Vector2) -> bool:
	return _group_at(point) != "-"


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var one := _group_at(mouse.position)
	if one != _hover:
		_hover = one
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		queue_redraw()
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and one != "-":
		picked.emit(one)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = "-"
		queue_redraw()
