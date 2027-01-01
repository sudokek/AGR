class_name HazardHand
extends Control
## Placing hazards by hand in the track editor, the way SceneryHand places scenery. It lies over
## the map while that is on: a click picks a hazard, a drag moves it along and across the road,
## and what it doesn't need it passes on to the map underneath.

## The layout's hazards were changed.
signal changed
## Something else is picked, or nothing.
signal picked

const GROW := 1.1
const UNDO_STEPS := 60
const DRAG_START := 4.0
## Metres between the places of the road that are looked at to find the mouse, and how far beside
## the road it may be.
const STEP := 6.0
const BESIDE := 160.0
## How near the name of one a click has to be to pick it (pixels).
const NEAR := 26.0
const GOLD := Color(1.0, 0.8, 0.2)
const PLAIN := Color(1.0, 0.45, 0.1)
const WRONG := Color(1.0, 0.12, 0.1)

var view: TrackView
var track: Track
## The picked one's place in the list, or -1.
var chosen := -1
## What takes the panel's place meanwhile.
var box := VBoxContainer.new()

var _list: Array[Dictionary] = []
var _undo := []
## A kind waiting to be put down with a click.
var _carried := ""
var _press := Vector2.ZERO
var _held := false
var _moving := false
var _passing := false
## What the picked one was like, and how far from it the mouse took hold of it.
var _hold := Vector2.ZERO
var _road: Array[Transform3D] = []
## What stands beside the road for them, as in a race, and where each is marked.
var _shown: Hazards
var _marks := Node3D.new()
## The lap's pieces as they were when the hazards were last right for them.
var _pieces := []

var _title := Label.new()
var _about := Label.new()
var _own := Label.new()
var _kinds := ItemList.new()
var _tools: Array[Button] = []
## Whether the picked one comes in every race, and so will the next ones put down.
var _sure := CheckBox.new()


func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	add_child(_marks)
	box.size_flags_vertical = SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", PieceTile.GOLD)
	box.add_child(_title)
	for label: Label in [_title, _about, _own]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_about)
	for pair: Array in [["Smaller", grow.bind(1.0 / GROW), "Bigger", grow.bind(GROW)], ["Other side", turn, "Copy", copy, "Delete", remove]]:
		var row := HBoxContainer.new()
		box.add_child(row)
		for i in range(0, pair.size(), 2):
			_tools.append(_button(row, pair[i], pair[i + 1]))
	_sure.text = "Once in every race"
	_sure.tooltip_text = "Off: only in some races, about every other one"
	_sure.button_pressed = true
	_sure.focus_mode = FOCUS_NONE
	_sure.toggled.connect(_make_sure)
	box.add_child(_sure)
	box.add_child(HSeparator.new())
	var add := Label.new()
	add.text = "Add a hazard"
	box.add_child(add)
	for kind: String in PlacedHazards.KINDS:
		_kinds.add_item(PlacedHazards.KINDS[kind].name)
		_kinds.set_item_metadata(-1, kind)
		_kinds.set_item_tooltip(-1, PlacedHazards.KINDS[kind].says)
	_kinds.size_flags_vertical = SIZE_EXPAND_FILL
	_kinds.item_selected.connect(func(index: int) -> void: carry(_kinds.get_item_metadata(index)))
	box.add_child(_kinds)
	box.add_child(_own)
	_button(box, "Undo", undo)
	box.hide()
	hide()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func begin() -> void:
	show()
	box.show()
	_undo.clear()
	chosen = -1
	refresh()


func finish() -> void:
	_carried = ""
	chosen = -1
	box.hide()
	hide()
	_clear()


func _clear() -> void:
	if _shown:
		_shown.queue_free()
		_shown = null
	for mark in _marks.get_children():
		mark.queue_free()


## Another track, or other hazards that go with the pieces as they are now.
func know(layout: TrackLayout) -> void:
	_pieces = layout.segments.duplicate(true)


## The road was changed, and the hazards on it stay with their pieces.
func follow(layout: TrackLayout) -> void:
	if layout.hazards and _pieces:
		layout.hazards = PlacedHazards.keep_up(layout.hazards, _pieces, layout.segments)
	know(layout)


## Takes up the layout's hazards and shows them.
func refresh() -> void:
	_list.clear()
	var texts: Variant = track.layout.hazards
	for text: String in texts if texts != null else []:
		_list.append(PlacedHazards.from_text(text))
	if chosen >= _list.size():
		chosen = -1
	_road.clear()
	for i in ceili(track.layout.length / STEP):
		_road.append(track.layout.frame_at(i * STEP))
	_clear()
	if track.scenery():
		_shown = Hazards.new()
		add_child(_shown)
		_shown.show_standing(track)
	for i in _list.size():
		_mark(i)
	_tell()


func is_carrying() -> bool:
	return _carried != ""


## The next click puts one of these down.
func carry(kind: String) -> void:
	_carried = kind
	_sure.set_pressed_no_signal(true)
	pick(-1)


func pick(index: int) -> void:
	chosen = index
	for mark in _marks.get_children():
		mark.queue_free()
	for i in _list.size():
		_mark(i)
	_tell()


## Why the picked one won't be there in a race, or nothing.
func trouble() -> String:
	return _shown.left_out.get(chosen, "") if chosen >= 0 and _shown else ""


func _tell() -> void:
	var kind: String = _carried if _carried else _list[chosen].kind if chosen >= 0 else ""
	_title.text = PlacedHazards.KINDS[kind].name if kind else "Click a hazard to pick it"
	_about.text = PlacedHazards.KINDS[kind].says if kind else "Pick one below and click the road to put it down."
	for i in _tools.size():
		_tools[i].disabled = chosen < 0 or i < 2 and _sizes(kind).x == _sizes(kind).y
	_sure.disabled = not kind
	if chosen >= 0:
		_sure.set_pressed_no_signal(_list[chosen].sure)
	if not _carried:
		_kinds.deselect_all()
	if track.layout.hazards == null:
		_own.text = "This is one of the game's maps, where hazards come by themselves. Once you place one, there are only yours."
	else:
		_own.text = "%d of %d hazards. Each comes at another moment every time. Without any, this track has none." % [_list.size(), TrackLayout.MOST_HAZARDS]
		if track.layout.no_hazards:
			_own.text += "\n\"No hazards\" is ticked for this track, so none of these come."
	picked.emit()


static func _sizes(kind: String) -> Vector2:
	return PlacedHazards.KINDS[kind].size if kind else Vector2.ONE


## What to tell at the top of the map.
func tip() -> String:
	if is_carrying():
		return "Click the road to put it down. Hold Shift to put down more than one. Escape cancels."
	if trouble():
		return trouble() + (" As it is, it may be missing in a race." if trouble().begins_with("There is no room") else " It won't be there in a race.")
	return "Drag hazards along the road to move them. Q and E swap the side they come from, + and - resize, Delete removes, Ctrl+D copies, Ctrl+Z goes back.\nDrag empty space to look around. The wheel zooms, the right button moves the map."


# --- Changes ---

func _keep() -> void:
	_undo.append(track.layout.hazards.duplicate() if track.layout.hazards != null else null)
	if _undo.size() > UNDO_STEPS:
		_undo.pop_front()


func undo() -> void:
	if _undo.is_empty():
		return
	chosen = -1
	track.layout.hazards = _undo.pop_back()
	refresh()
	changed.emit()


func _done() -> void:
	track.layout.hazards = _list.map(PlacedHazards.as_text)
	refresh()
	changed.emit()


func grow(by: float) -> void:
	if chosen < 0:
		return
	var sizes := _sizes(_list[chosen].kind)
	var size := clampf(snappedf(_list[chosen].size * by, 0.01), sizes.x, sizes.y)
	if size != _list[chosen].size:
		_keep()
		_list[chosen].size = size
		_done()


## Has it come once in every race, or only in some.
func _make_sure(sure: bool) -> void:
	if chosen >= 0 and _list[chosen].sure != sure:
		_keep()
		_list[chosen].sure = sure
		_done()


## Has it come from the other side.
func turn() -> void:
	if chosen >= 0:
		_keep()
		_list[chosen].x = -_list[chosen].x if absf(_list[chosen].x) >= 1.0 else -1.0
		_done()


func remove() -> void:
	if chosen >= 0:
		_keep()
		_list.remove_at(chosen)
		chosen = -1
		_done()


## Another one a little further along.
func copy() -> void:
	if chosen >= 0 and _has_room():
		_keep()
		var one := _list[chosen].duplicate()
		PlacedHazards.put(track.layout, one, PlacedHazards.where(track.layout, one) + maxf(_half(one).x * 2.0, 20.0))
		_list.append(one)
		chosen = _list.size() - 1
		_done()


func _has_room() -> bool:
	return _list.size() < TrackLayout.MOST_HAZARDS


# --- Mouse and keys ---

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_held = false
			_moving = false
			_passing = false
			if is_carrying():
				_put_down(event.position)
				return
			var found := hazard_at(event.position)
			if found >= 0:
				if found != chosen:
					pick(found)
				_held = true
				var spot := road_under(event.position)
				_hold = Vector2.ZERO if spot == Vector2.INF else Vector2(_from(chosen, spot.x), _list[chosen].x - spot.y)
				# Taken by its name, it comes to the mouse.
				if absf(_hold.x) > _half(_list[chosen]).x + 10.0 or absf(_hold.y) > 40.0:
					_hold = Vector2.ZERO
				return
			_passing = true
		else:
			if _moving:
				_done()
			elif _passing and event.position.distance_to(_press) < DRAG_START:
				pick(-1)
			_held = false
			_moving = false
	elif event is InputEventMouseMotion and _held and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not _moving and event.position.distance_to(_press) > DRAG_START:
			_keep()
			_moving = true
		if _moving:
			var spot := road_under(event.position)
			if spot != Vector2.INF:
				_set_down(_list[chosen], spot + _hold)
				pick(chosen)
		return
	view._gui_input(event)


## How far one is behind this place of the lap.
func _from(index: int, s: float) -> float:
	var long := track.layout.length
	return wrapf(PlacedHazards.where(track.layout, _list[index]) - s, -long * 0.5, long * 0.5)


func _set_down(one: Dictionary, spot: Vector2) -> void:
	PlacedHazards.put(track.layout, one, spot.x)
	one.x = roundf(clampf(spot.y, -PlacedHazards.WIDEST, PlacedHazards.WIDEST))


func _put_down(at: Vector2) -> void:
	var spot := road_under(at)
	if spot == Vector2.INF or not _has_room():
		return
	_keep()
	var one := {"kind": _carried, "size": 1.0, "sure": _sure.button_pressed}
	_set_down(one, spot)
	_list.append(one)
	chosen = _list.size() - 1
	if not Input.is_key_pressed(KEY_SHIFT):
		_carried = ""
	_done()


## True if the key was one of these.
func press(event: InputEventKey) -> bool:
	if event.ctrl_pressed and event.keycode == KEY_Z:
		undo()
	elif event.ctrl_pressed and event.keycode == KEY_D:
		copy()
	elif event.ctrl_pressed:
		return false
	elif event.keycode == KEY_ESCAPE and is_carrying():
		carry("")
	elif event.keycode == KEY_DELETE:
		remove()
	elif event.keycode in [KEY_Q, KEY_E]:
		turn()
	elif event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]:
		grow(GROW)
	elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		grow(1.0 / GROW)
	else:
		return false
	return true


# --- What is under the mouse ---

## The hazard whose name or patch of road is under a place on the screen, or -1.
func hazard_at(at: Vector2) -> int:
	var best := NEAR
	var found := -1
	for i in _list.size():
		var name_at := _name_at(i)
		if name_at != Vector3.INF and not view.camera.is_position_behind(name_at):
			var far := view.camera.unproject_position(name_at).distance_to(at)
			if far < best:
				best = far
				found = i
	if found >= 0:
		return found
	var spot := road_under(at, 0.0)
	if spot == Vector2.INF:
		return -1
	var nearest := INF
	for i in _list.size():
		var half := _half(_list[i])
		var off := absf(_from(i, spot.x))
		if off < half.x and absf(_middle(_list[i]) - spot.y) < half.y and off < nearest:
			nearest = off
			found = i
	return found


## Where on the lap a place on the screen is, as (how far along, how far across), or INF.
func road_under(at: Vector2, beside := BESIDE) -> Vector2:
	var eye := view.camera.project_ray_origin(at)
	var way := view.camera.project_ray_normal(at)
	var found := Vector2.INF
	# On the road the nearest to the eye, and beside it the nearest to a road.
	var best := INF
	var off := beside
	for i in _road.size():
		var back := _road[i].affine_inverse()
		var from := back * eye
		var along := back.basis * way
		if absf(along.y) < 0.001 or -from.y / along.y <= 0.0:
			continue
		var far := -from.y / along.y
		var spot := from + along * far
		if absf(spot.z) > STEP * 0.75:
			continue
		var out := maxf(absf(spot.x) - Track.ROAD_HALF_WIDTH, 0.0)
		if out < off or out == 0.0 and far < best:
			off = out
			best = far
			found = Vector2(i * STEP - spot.z, spot.x)
	return found


# --- How they are marked ---

## Half of the road one takes up, along and across. A race makes the road longer, but not the
## hazards on it, so here they are that much shorter.
static func _half(one: Dictionary) -> Vector2:
	var takes: Vector2 = PlacedHazards.KINDS[one.kind].takes
	var long := takes.x if one.kind == "wind" else takes.x / TrackLayout.LONGER
	return Vector2(maxf(long * one.size, 4.0), takes.y)


static func _middle(one: Dictionary) -> float:
	return one.x if one.kind == "slide" else (-1.0 if one.x < 0.0 else 1.0) * PlacedHazards.SIDED[one.kind]


func _name_at(index: int) -> Vector3:
	var s := PlacedHazards.where(track.layout, _list[index])
	if s < 0.0:
		return Vector3.INF
	# Higher for each one before it that is right there too, so that every name can be read.
	var under := 0
	for i in index:
		under += int(absf(_from(i, s)) < 14.0)
	return track.layout.point(s, _middle(_list[index]), 16.0 + 14.0 * under)


## The patch of road it takes up, an arrow from the side it comes from, and its name.
func _mark(index: int) -> void:
	var one := _list[index]
	var s := PlacedHazards.where(track.layout, one)
	if s < 0.0:
		return
	var wrong: bool = _shown and _shown.left_out.has(index) and not (_moving and index == chosen)
	var color := WRONG if wrong else GOLD if index == chosen else PLAIN
	var half := _half(one)
	var middle := _middle(one)
	var road := track.layout
	var faces := ImmediateMesh.new()
	faces.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(ceili(half.x / 4.0), 1)
	var strip := func(from: float, to: float, thin: Color, ends: float) -> void:
		for i in steps:
			var a := s + lerpf(-half.x, half.x, float(i) / steps) * ends
			var b := s + lerpf(-half.x, half.x, float(i + 1) / steps) * ends
			_quad(faces, thin, road.point(a, from, 0.6), road.point(a, to, 0.6), road.point(b, to, 0.6), road.point(b, from, 0.6))
	var left := maxf(middle - half.y, -Track.ROAD_HALF_WIDTH)
	var right := minf(middle + half.y, Track.ROAD_HALF_WIDTH)
	strip.call(left, right, Color(color, 0.34 if index == chosen or wrong else 0.13), 1.0)
	strip.call(left, left + 1.2, color, 1.0)
	strip.call(right - 1.2, right, color, 1.0)
	for end: float in [-1.0, 1.0]:
		var a := s + end * half.x
		var b := a - end * 1.2
		_quad(faces, color, road.point(a, left, 0.6), road.point(a, right, 0.6), road.point(b, right, 0.6), road.point(b, left, 0.6))
	if one.kind != "lightning":
		# From outside the road inwards.
		var side := _shown.side_of(index) if _shown and not (_moving and index == chosen) else -1.0 if one.x < 0.0 else 1.0
		var long := 3.0
		_quad(faces, color, road.point(s - long * 0.4, side * 52.0, 3.0), road.point(s + long * 0.4, side * 52.0, 3.0), road.point(s + long * 0.4, side * 40.0, 3.0), road.point(s - long * 0.4, side * 40.0, 3.0))
		for corner: Vector3 in [road.point(s - long * 1.6, side * 40.0, 3.0), road.point(s + long * 1.6, side * 40.0, 3.0), road.point(s, side * 32.0, 3.0)]:
			faces.surface_set_color(color)
			faces.surface_add_vertex(corner)
	faces.surface_end()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	paint.disable_fog = true
	paint.render_priority = 9
	var patch := MeshInstance3D.new()
	patch.mesh = faces
	patch.material_override = paint
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.add_child(patch)
	var label := Label3D.new()
	label.text = PlacedHazards.KINDS[one.kind].name + ("" if one.sure else " (some races)")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.render_priority = 11
	label.outline_render_priority = 10
	label.font_size = 60
	label.outline_size = 22
	label.outline_modulate = Color(0.05, 0.04, 0.06)
	label.pixel_size = 0.0005
	label.modulate = color if index == chosen or wrong else Color.WHITE
	_marks.add_child(label)
	label.global_position = _name_at(index)


static func _quad(to: ImmediateMesh, color: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		to.surface_set_color(color)
		to.surface_add_vertex(corner)
