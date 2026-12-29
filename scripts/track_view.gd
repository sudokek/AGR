class_name TrackView
extends Control
## The map part of the track editor: turns mouse work into changes. It draws the
## handles, finds what is under the mouse and says what was dragged where. The
## editor does the changing.

## Pieces are given as (split, path, place in that road's list), with -1 for the
## split if it is a piece of the lap itself.
signal piece_clicked(piece: Vector3i)
## A drag has begun, moved on or finished. kind is "joint", "piece", "raise",
## "hill", "size" or "twist". by is metres on the map, metres of height, or
## degrees, measured from where the drag began.
signal pull_started(kind: String, piece: Vector3i)
signal pulled(by: Vector3)
signal pull_ended
signal piece_dropped(piece: Dictionary, at: Vector3i, split_at: float)
## A new piece is held over a spot. An empty piece means it has left again.
signal piece_hovered(piece: Dictionary, at: Vector3i, split_at: float)
## A lap was drawn, as (x, z) places on the map.
signal drawn(line: PackedVector2Array)
## The road was double-clicked, `along` metres into a piece: a point is wanted there.
signal point_wanted(piece: Vector3i, along: float)
## A joint was clicked without being dragged. As (split, path, joint).
signal point_picked(joint: Vector3i)
## A box was dragged round these pieces of the road being worked on.
signal boxed(pieces: Array)

## Spots along a straight, in metres, that a held piece snaps to.
const NO_POINT := Vector3i(-9, 0, 0)
const SNAP := 20.0
const GRAB := 15.0
const DRAG_START := 5.0
const DIAL := 74.0
const ARROW := 118.0
## How much of the left side is under the panel.
const COVERED := 390.0
const NAMES := {
	"joint": "Drag to pull the road here", "raise": "Drag up or down to raise this joint",
	"hill": "Drag up or down for a hill or dip", "size": "Drag up or down to change its size",
	"twist": "Twist to lean the road", "piece": "Drag to move this piece",
}
const COLORS := {
	"joint": Color(1, 1, 1), "raise": Color(0.45, 0.85, 1), "hill": Color(0.45, 0.85, 1),
	"size": Color(0.45, 0.85, 1), "twist": Color(1, 0.55, 0.2),
}

var layout: TrackLayout
## The road being worked on: the lap, or a path of a split.
var road: TrackLayout
var camera: Camera3D
## The lap a half-built one would become, if there is one, to keep in view as well.
var ending: TrackLayout
## Dragging draws a line instead.
var drawing := false
var selected := 0
## Picking several pieces: a click ticks a piece, and a drag over empty ground
## draws a box round some.
var selecting := false
## The ticked pieces of the road being worked on, by their place in it.
var ticked: Array = []
## The joint that was picked, as (split, path, joint), or NO_POINT.
var point := NO_POINT
## True while a piece is picked because a drag on it has begun, not a click.
var grabbing := false
## Shown next to the mouse during a drag.
var note := ""
var pulling := ""

var _line := PackedVector2Array()
var _hover := {}
var _mouse := Vector2.ZERO
var _press := Vector2.ZERO
var _armed := {}
## The left button went down on the map. Carrying a new piece over it must not turn it.
var _pressed := false
## The box being dragged in select mode, from where the button went down.
var _boxing := false
var _from := Vector3.ZERO
var _scale := 1.0
var _last_angle := 0.0
var _twisted := 0.0
var _center := Vector2.ZERO
var _drop := {}
var _focus := Vector3.ZERO
var _angle := Vector2(0.6, 0.9)
var _zoom := 1500.0


func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	mouse_exited.connect(func() -> void:
		_hover = {}
		queue_redraw())


# --- Handles ---

## Past the last piece, this is the loose end of a half-built lap.
func _joint(index: int, on := road) -> Vector3:
	return on.point(on.seg_start[index] if index < on.segments.size() else on.length - 0.01, 0.0, 1.0)


## Whether a joint is that loose end.
func _is_end(piece: Vector3i) -> bool:
	return layout.loose and piece.x < 0 and piece.z == layout.segments.size()


func _middle(index: int, on := road) -> Vector3:
	return on.point(on.seg_start[index] + on.seg_length[index] / 2.0, 0.0, 1.0)


## Everything that can be grabbed, as {kind, index, piece, at (on screen)}. The
## start line stays put, so the first joint has no handle.
func handles() -> Array:
	var found := []
	if layout == null or layout.segments.is_empty():
		return found
	var add := func(kind: String, index: int, on: TrackLayout, world: Vector3, offset: Vector2) -> void:
		if not camera.is_position_behind(world):
			found.append({"kind": kind, "index": index, "piece": Vector3i(on.split, on.way, index), "at": camera.unproject_position(world) + offset})
	var seg: Dictionary = road.segments[selected]
	var type: String = seg.get("type", "")
	var last := road.segments.size() - 1
	# The ends of a path stay level.
	var stiff := type in ["loop", "corkscrew", "flip", "drop", "stairs"]
	if type not in ["jump", "split"] and not (road.parent and selected in [0, last]):
		add.call("size" if stiff else "hill", selected, road, _middle(selected), Vector2(0, -ARROW))
		if not stiff or type in ["loop", "corkscrew"]:
			add.call("twist", selected, road, _middle(selected), Vector2.from_angle(_dial_angle(seg)) * DIAL)
	if (selected < last or road.loose) and not (road.parent and selected in [0, last - 1]):
		add.call("raise", selected + 1, road, _joint(selected + 1), Vector2(0, -46))
	var all: Array[TrackLayout] = [layout]
	for group: Array in layout.splits.values():
		all.append_array(group)
	for on in all:
		for i in range(1, on.segments.size() + int(on.loose)):
			add.call("joint", i, on, _joint(i, on), Vector2.ZERO)
	return found


## Where the knob sits on its dial. A bank starts level and lifts the outside of
## the turn, or the left side of a straight; a loop's sideways drift and a corkscrew's roll
## start at the top.
static func _dial_angle(seg: Dictionary) -> float:
	if seg.get("type", "") == "loop":
		return -PI / 2.0 + deg_to_rad(seg.get("drift", 0.0))
	if seg.get("type", "") == "corkscrew":
		return -PI / 2.0 + TAU * seg.get("rolls", 1.0)
	var bank := deg_to_rad(seg.get("bank", 0.0))
	if seg.get("turn", 0.0) == 0.0:
		return bank
	return PI + bank if seg.turn > 0.0 else -bank


func _handle_at(at: Vector2) -> Dictionary:
	for handle: Dictionary in handles():
		if handle.at.distance_to(at) < GRAB:
			return handle
	return {}


## The place on a road under the mouse: {piece, s}, or {} if there is none. In a
## split, s is measured along the path.
func road_at(at: Vector2, slack := 8.0) -> Dictionary:
	var best := INF
	var found := {}
	for on in layout.roads():
		var steps := int(on.length / 12.0)
		for i in steps:
			var s := on.length * i / steps
			var world := on.point(s, 0.0, 0.0)
			if camera.is_position_behind(world):
				continue
			var gap := camera.unproject_position(world).distance_to(at)
			var depth := camera.global_position.distance_to(world)
			# Of the stretches under the mouse, the one nearest the camera wins.
			if gap < Track.ROAD_HALF_WIDTH / _metres_per_pixel(world) + slack and depth + gap < best:
				best = depth + gap
				var path := on.own_way(s)
				found = {"piece": on.piece_spot(s), "s": s - path.from_s if path and not on.parent else s}
	return found


func _metres_per_pixel(world: Vector3) -> float:
	var away := maxf(-(camera.global_transform.affine_inverse() * world).z, 1.0)
	return 2.0 * away * tan(deg_to_rad(camera.fov) / 2.0) / size.y


## Where the mouse points at a given height, or null above the horizon.
func _on_map(at: Vector2, height: float) -> Variant:
	return Plane(Vector3.UP, height).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))


func _draw() -> void:
	if drawing:
		var line := PackedVector2Array()
		for p in _line:
			line.append(camera.unproject_position(Vector3(p.x, 0.0, p.y)))
		if line.size() > 1:
			draw_dashed_line(line[-1], line[0], Color(1, 1, 1, 0.5), 3.0, 12.0)
			draw_polyline(line, PieceTile.GOLD, 12.0, true)
		return
	if layout == null:
		return
	var all := handles()
	all.reverse()
	var seen := Rect2(Vector2.ZERO, size).grow(200.0)
	for handle: Dictionary in all:
		var at: Vector2 = handle.at
		# Right beside the camera they end up so far off the screen that the arrows can't be filled.
		if not seen.has_point(at):
			continue
		var color: Color = COLORS[handle.kind]
		var hot: bool = handle.kind == _hover.get("kind", "") and handle.piece == _hover.piece
		var big := 10.0 if hot else 7.0
		match handle.kind:
			"joint" when _is_end(handle.piece):
				_draw_end(at, hot)
			"joint":
				var near: bool = handle.piece in [Vector3i(road.split, road.way, selected), Vector3i(road.split, road.way, selected + 1)]
				if handle.piece == point:
					draw_arc(at, big + 9.0, 0, TAU, 32, Color(0.4, 1, 0.5), 3.0, true)
				draw_circle(at, big + 2.0, Color(0, 0, 0, 0.7))
				draw_circle(at, big if near or hot else 4.5, Color(1, 0.8, 0.1) if near else color)
			"twist":
				var middle := camera.unproject_position(_middle(handle.index))
				draw_arc(middle, DIAL, 0, TAU, 64, Color(color, 0.35), 3.0, true)
				draw_line(middle, at, Color(color, 0.6), 2.0, true)
				draw_circle(at, big + 4.0, Color(0, 0, 0, 0.7))
				draw_circle(at, big + 2.0, color)
			_:
				for way in [-1, 1]:
					var tip := at + Vector2(0, way * (big + 8.0))
					draw_colored_polygon(PackedVector2Array([tip, at + Vector2(-big - 1, way * 3), at + Vector2(big + 1, way * 3)]), color)
	_draw_levels()
	if selecting:
		_draw_ticks()
	if _boxing:
		var box := Rect2(_press, _mouse - _press).abs()
		draw_rect(box, Color(1, 0.8, 0.1, 0.15))
		draw_rect(box, PieceTile.GOLD, false, 2.0)
	if not _drop.is_empty():
		var on := layout.road(_drop.piece.x, _drop.piece.y)
		var spot := camera.unproject_position(on.point(_drop.s, 0.0, 1.0))
		var left := camera.unproject_position(on.point(_drop.s, -30.0, 1.0))
		var right := camera.unproject_position(on.point(_drop.s, 30.0, 1.0))
		draw_line(left, right, Color(0.4, 1, 0.5), 6.0, true)
		draw_circle(spot, 9, Color(0.4, 1, 0.5))
	var text := note if pulling else str(NAMES.get(_hover.get("kind", ""), ""))
	if not pulling and _hover.get("kind", "") == "joint" and _is_end(_hover.piece):
		text = "Drag to pull the road along"
	if _hover.get("kind", "") == "twist" and not pulling and road.segments[selected].get("type", "") == "loop":
		text = "Twist to lean the loop's exit left or right"
	elif _hover.get("kind", "") == "twist" and not pulling and road.segments[selected].get("type", "") == "corkscrew":
		text = "Twist to roll the road further or less far"
	if text:
		var font := get_theme_default_font()
		var at := _mouse + Vector2(18, -14)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)


## The level of every piece of the road being worked on that isn't on the ground,
## or that was put on its level by hand. Those are gold.
func _draw_levels() -> void:
	var font := get_theme_default_font()
	for i in road.segments.size():
		var seg: Dictionary = road.segments[i]
		var by_hand: bool = seg.get("layer_set", false)
		# A third of the way along, clear of the handles in the middle, and apart
		# from the others where roads cross at their middles.
		var world := road.point(road.seg_start[i] + road.seg_length[i] / 3.0, 0.0, 1.0)
		if (seg.get("layer", 0) <= 0 and not by_hand) or camera.is_position_behind(world):
			continue
		var text := "Layer %d" % seg.get("layer", 0)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var at := camera.unproject_position(world) + Vector2(-wide / 2.0, -16.0)
		draw_rect(Rect2(at + Vector2(-6, -17), Vector2(wide + 12, 23)), Color(0, 0, 0, 0.75))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PieceTile.GOLD if by_hand else Color(0.6, 0.9, 1.0))


## A check box on every piece of the road being worked on.
func _draw_ticks() -> void:
	var font := get_theme_default_font()
	for i in road.segments.size():
		var world := _middle(i)
		if camera.is_position_behind(world):
			continue
		var at := camera.unproject_position(world)
		var box := Rect2(at - Vector2(11, 11), Vector2(22, 22))
		draw_rect(box.grow(2.0), Color(0, 0, 0, 0.75))
		if i in ticked:
			draw_rect(box, PieceTile.GOLD)
			draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-2, 5), at + Vector2(7, -6)]), Color.BLACK, 3.0, true)
		else:
			draw_rect(box, Color(1, 1, 1, 0.9), false, 2.0)
		# How long each piece is, next to its box.
		var text := "%d m" % roundi(road.seg_length[i])
		draw_string_outline(font, at + Vector2(17, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
		draw_string(font, at + Vector2(17, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PieceTile.GOLD if i in ticked else Color.WHITE)


## An arrow at the loose end, pointing the way the road is going.
func _draw_end(at: Vector2, hot: bool) -> void:
	var tip := layout.frame_at(layout.length - 0.01)
	var on := at + Vector2.UP
	if not camera.is_position_behind(tip * Vector3(0, 1, -40)):
		on = camera.unproject_position(tip * Vector3(0, 1, -40))
	var way := (on - at).normalized()
	# Seen exactly from behind, the road points nowhere on the screen.
	if way == Vector2.ZERO:
		return
	var side := way.orthogonal()
	var big := 20.0 if hot else 16.0
	for look: Array in [[big + 4.0, Color(0, 0, 0, 0.7)], [big, PieceTile.GOLD]]:
		var size: float = look[0]
		draw_colored_polygon(PackedVector2Array([at + way * size * 1.5, at + side * size - way * size * 0.6, at - side * size - way * size * 0.6]), look[1])


# --- Mouse ---

func _gui_input(event: InputEvent) -> void:
	if drawing:
		_draw_line(event)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pressed = event.pressed
			if event.pressed:
				_press = event.position
				_armed = _handle_at(event.position)
				var box := _box_at(event.position) if _armed.is_empty() and selecting else -1
				if box >= 0:
					# A check box is its own piece's, whichever road runs under it.
					_armed = {"kind": "piece", "index": box, "piece": Vector3i(road.split if road.parent else -1, road.way if road.parent else 0, box)}
				elif _armed.is_empty():
					var under := road_at(event.position)
					if not under.is_empty():
						_armed = {"kind": "piece", "index": under.piece.z, "piece": under.piece}
						if event.double_click:
							# A point goes in right where the road was clicked.
							var on := layout.road(under.piece.x, under.piece.y)
							_armed = {}
							_pressed = false
							point_wanted.emit(under.piece, under.s - on.seg_start[under.piece.z])
			else:
				if pulling:
					pulling = ""
					pull_ended.emit()
				elif _boxing:
					_boxing = false
					boxed.emit(_in_box(Rect2(_press, event.position - _press).abs()))
				elif _armed.get("kind", "") == "piece":
					piece_clicked.emit(_armed.piece)
				elif _armed.get("kind", "") == "joint":
					point_picked.emit(_armed.piece)
				_armed = {}
				queue_redraw()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom = clampf(_zoom * (0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14), 60.0, 8000.0)
			place_camera()
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not _pressed:
				pass
			elif _armed.is_empty() and selecting:
				_boxing = _boxing or event.position.distance_to(_press) > DRAG_START
			elif _armed.is_empty():
				_angle.x -= event.relative.x * 0.006
				_angle.y = clampf(_angle.y + event.relative.y * 0.006, 0.05, PI / 2.0)
				place_camera()
			elif pulling:
				pulled.emit(_pull_by())
			elif event.position.distance_to(_press) > DRAG_START:
				_start_pull()
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var flat := Basis(Vector3.UP, _angle.x)
			_focus -= (flat.x * event.relative.x + flat.z * event.relative.y) * _zoom * 0.0015
			place_camera()
		else:
			_hover = _handle_at(event.position)
		queue_redraw()


## The check box under the mouse, as its piece's place in the row, or -1.
func _box_at(at: Vector2) -> int:
	for i in road.segments.size():
		var world := _middle(i)
		if not camera.is_position_behind(world) and Rect2(camera.unproject_position(world) - Vector2(13, 13), Vector2(26, 26)).has_point(at):
			return i
	return -1


## The pieces of the road being worked on whose middles are inside a box on screen.
func _in_box(box: Rect2) -> Array:
	var found := []
	for i in road.segments.size():
		var world := _middle(i)
		if not camera.is_position_behind(world) and box.has_point(camera.unproject_position(world)):
			found.append(i)
	return found


## Starts a new drawing, seen from straight above.
func start_drawing() -> void:
	drawing = true
	_line.clear()
	_focus = Vector3.ZERO
	_angle = Vector2(0.0, PI / 2.0)
	_zoom = 1700.0
	place_camera()


func _draw_line(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_line.clear()
			_pressed = true
		elif _pressed:
			_pressed = false
			drawn.emit(_line)
	elif event is InputEventMouseMotion and _pressed and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var at = _on_map(event.position, 0.0)
		if at != null and (_line.is_empty() or _line[-1].distance_to(Vector2(at.x, at.z)) > 8.0):
			_line.append(Vector2(at.x, at.z))
	queue_redraw()


func _start_pull() -> void:
	var kind: String = _armed.kind
	# Moving the first or last piece would mean moving the start line, or the
	# place where a split begins or ends.
	if kind == "piece":
		grabbing = true
		piece_clicked.emit(_armed.piece)
		grabbing = false
		if not road.loose and (_armed.index == 0 or _armed.index == road.segments.size() - 1):
			_armed = {}
			return
	pulling = kind
	pull_started.emit(kind, _armed.piece)
	var world := _joint(_armed.index) if kind in ["joint", "raise"] else _middle(_armed.index)
	_from = world
	_scale = _metres_per_pixel(world)
	_center = camera.unproject_position(world)
	_last_angle = (_press - _center).angle()
	_twisted = 0.0


func _pull_by() -> Vector3:
	match pulling:
		"joint", "piece":
			var start = _on_map(_press, _from.y)
			var now = _on_map(_mouse, _from.y)
			if start == null or now == null or now.distance_to(_focus) > 20000.0:
				return Vector3.INF
			return now - start
		"twist":
			var angle := (_mouse - _center).angle()
			_twisted += rad_to_deg(angle_difference(_last_angle, angle))
			_last_angle = angle
			return Vector3(_twisted, 0, 0)
	return Vector3(0, (_press.y - _mouse.y) * _scale, 0)


# --- Dropping new pieces ---

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	var old := _drop
	_drop = _find_drop(at, data.piece) if data is Dictionary and data.has("piece") else {}
	if _drop != old:
		piece_hovered.emit(data.piece if not _drop.is_empty() else {}, _drop.get("piece", Vector3i()), _drop.get("split_at", -1.0))
		queue_redraw()
	return not _drop.is_empty()


func _find_drop(at: Vector2, held := {}) -> Dictionary:
	var under := road_at(at, 60.0)
	# Anywhere next to a half-built lap means its end.
	var end := {"piece": Vector3i(-1, 0, layout.segments.size()), "split_at": -1.0, "s": layout.length - 0.1}
	if under.is_empty():
		return end if layout.loose else {}
	var piece: Vector3i = under.piece
	var on := layout.road(piece.x, piece.y)
	var here: float = under.s
	if on.parent and held.has("paths"):
		# There are no splits inside a split, so it goes before or after this one.
		here = layout.seg_start[piece.x] + layout.seg_length[piece.x] * here / on.length
		piece = Vector3i(-1, 0, piece.x)
		on = layout
	var i := piece.z
	var along: float = here - on.seg_start[i]
	if on.loose and i == on.segments.size() - 1 and on.seg_length[i] - along < maxf(60.0, on.seg_length[i] / 2.0):
		return end
	var seg: Dictionary = on.segments[i]
	if seg.get("type", "") == "straight" and seg.get("turn", 0.0) == 0.0 and seg.get("hill", 0.0) == 0.0 and seg.get("rise", 0.0) == 0.0 and on.seg_length[i] >= 2.0 * TrackShaper.MIN_LENGTH:
		along = clampf(snappedf(along, SNAP), 1.0, on.seg_length[i] - 1.0)
		return {"piece": Vector3i(piece.x, piece.y, i + 1), "split_at": along, "s": on.seg_start[i] + along}
	# Other pieces stay whole, so it goes before or after them. Nothing goes
	# before the start line, or right at either end of a path.
	var after := (along > on.seg_length[i] / 2.0 or i == 0) and not (on.parent and i == on.segments.size() - 1)
	return {"piece": Vector3i(piece.x, piece.y, i + int(after)), "split_at": -1.0, "s": minf(on.seg_start[i] + (on.seg_length[i] if after else 0.0), on.length - 0.1)}


func _drop_data(_at: Vector2, data: Variant) -> void:
	var drop := _drop
	_drop = {}
	if not drop.is_empty():
		piece_dropped.emit(data.piece, drop.piece, drop.split_at)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_leave_drop()
	elif what == NOTIFICATION_MOUSE_EXIT and not _drop.is_empty():
		_leave_drop()


func _leave_drop() -> void:
	_drop = {}
	piece_hovered.emit({}, Vector3i(), -1.0)
	queue_redraw()


# --- Camera ---

## Where it looks from, to come back to later.
func look() -> Array:
	return [_focus, _angle, _zoom]


func look_from(kept: Array) -> void:
	_focus = kept[0]
	_angle = kept[1]
	_zoom = kept[2]
	place_camera()


## Turns the map, so that a lap comes out the way it was drawn.
func turn_to(angle: float) -> void:
	_angle = Vector2(angle, 1.1)
	frame_view()


## The part of the screen beside the panel and clear of the edges.
func _free() -> Rect2:
	return Rect2(COVERED + 70.0, 110.0, maxf(size.x - COVERED - 140.0, 100.0), maxf(size.y - 180.0, 100.0))


func _points() -> PackedVector3Array:
	var shown := ending if ending else layout
	var points := PackedVector3Array()
	for i in 120:
		points.append(shown.point(shown.length * i / 120.0, 0, 0))
	return points


## Moves back if part of the track is out of sight.
func keep_in_view() -> void:
	var free := _free().grow(50.0)
	for p in _points():
		if camera.is_position_behind(p) or not free.has_point(camera.unproject_position(p)):
			frame_view()
			return


## Shows the whole track, as large as it fits beside the panel.
func frame_view() -> void:
	var points := _points()
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	_focus = box.get_center()
	_zoom = maxf(box.size.length(), 200.0)
	place_camera()
	var free := _free()
	for attempt in 4:
		var seen := Rect2(camera.unproject_position(points[0]), Vector2.ZERO)
		for p in points:
			seen = seen.expand(camera.unproject_position(p))
		var off := (seen.get_center() - free.get_center()) * _zoom * 2.0 * tan(deg_to_rad(camera.fov) / 2.0) / size.y
		var flat := Basis(Vector3.UP, _angle.x)
		_focus += flat.x * off.x + flat.z * off.y / sin(_angle.y)
		_zoom = clampf(_zoom * maxf(seen.size.x / free.size.x, seen.size.y / free.size.y), 60.0, 8000.0)
		place_camera()


func place_camera() -> void:
	var turned := Basis(Vector3.UP, _angle.x) * Basis(Vector3.RIGHT, -_angle.y)
	camera.position = _focus + turned.z * _zoom
	camera.basis = turned
	# Shifts the view right, clear of the panel.
	camera.h_offset = -_zoom * 0.18
	queue_redraw()
