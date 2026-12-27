class_name SceneryHand
extends Control
## Placing scenery by hand in the track editor. It lies over the map while that is on:
## a click picks a thing, a drag moves it over the ground, and what it doesn't need it
## passes on to the map underneath, so looking around works as ever.

## Something was moved, added or taken away: these are the layout's props now.
signal changed(props: Array)
## Something else is picked, or nothing.
signal picked

## Degrees and shares that one press of a key turns and grows a thing by.
const TURN := 15.0
const GROW := 1.1
const SMALLEST := 0.2
const LARGEST := 6.0
const UNDO_STEPS := 60
const DRAG_START := 4.0

var view: TrackView
var track: Track
## The picked thing's place in the scenery's own list, or -1.
var chosen := -1
## The picked thing stands in the road, so races leave it out.
var in_the_way := false

var _box := MeshInstance3D.new()
var _press := Vector2.ZERO
var _held := false
var _moving := false
## The map underneath has the mouse until the button comes up.
var _passing := false
var _from := Transform3D()
var _hit := Vector3.ZERO
var _undo := []
## A model waiting to be put down with a click, as "file/name".
var _carried := ""


func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = PieceTile.GOLD
	material.no_depth_test = true
	material.render_priority = 10
	_box.material_override = material
	add_child(_box)
	hide()


func _scenery() -> Scenery:
	return track.scenery()


func begin() -> void:
	show()
	pick(-1)
	_undo.clear()


func finish() -> void:
	_carried = ""
	pick(-1)
	hide()


func thing() -> Dictionary:
	return _scenery().props[chosen] if chosen >= 0 and _scenery() else {}


func pick(index: int) -> void:
	chosen = index
	_draw_box()
	picked.emit()


## The next click puts one of these down.
func carry(model: String) -> void:
	_carried = model
	pick(-1)


func is_carrying() -> bool:
	return _carried != ""


# --- Changes ---

func _keep() -> void:
	_undo.append(_scenery().props_as_text())
	if _undo.size() > UNDO_STEPS:
		_undo.pop_front()


func undo() -> void:
	if not _undo.is_empty():
		pick(-1)
		changed.emit(_undo.pop_back())


func _done() -> void:
	_draw_box()
	changed.emit(_scenery().props_as_text())
	picked.emit()


func turn(by: float) -> void:
	_reshape(func(at: Transform3D) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(by)) * at.basis, at.origin))


func grow(by: float) -> void:
	_reshape(func(at: Transform3D) -> Transform3D:
		var size := at.basis.get_scale().x
		return Transform3D(at.basis.scaled_local(Vector3.ONE * clampf(size * by, SMALLEST, LARGEST) / size), at.origin))


func raise(by: float) -> void:
	_reshape(func(at: Transform3D) -> Transform3D: return at.translated(Vector3.UP * by))


func _reshape(change: Callable) -> void:
	if chosen < 0:
		return
	_keep()
	_scenery().move_prop(chosen, change.call(thing().at))
	_done()


func remove() -> void:
	if chosen < 0:
		return
	_keep()
	_scenery().remove_prop(chosen)
	chosen = -1
	_done()


## Another one right beside it.
func copy() -> void:
	if chosen < 0:
		return
	_keep()
	var one := thing()
	var aside: Vector3 = one.at.basis.x.normalized() * (_scenery().size_of(one.model).size.x * one.at.basis.get_scale().x * 1.15 + 4.0)
	chosen = _scenery().add_prop(one.model, _scenery().settle(one.model, one.at, one.at.origin + aside))
	_done()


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
			var found := prop_at(event.position)
			if found >= 0:
				if found != chosen:
					pick(found)
				_held = true
				_from = thing().at
				_hit = _ground_under(event.position)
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
			var now := _ground_under(event.position)
			if now != Vector3.INF and _hit != Vector3.INF:
				_scenery().move_prop(chosen, _scenery().settle(thing().model, _from, _from.origin + now - _hit))
				_draw_box()
		return
	view._gui_input(event)


func _put_down(at: Vector2) -> void:
	var spot := _ground_under(at)
	if spot == Vector3.INF:
		return
	_keep()
	chosen = _scenery().add_prop(_carried, _scenery().settle(_carried, Transform3D(Basis.from_scale(Vector3.ONE * Scenery.first_size(_carried)), spot), spot))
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
		turn(TURN if event.keycode == KEY_Q else -TURN)
	elif event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]:
		grow(GROW)
	elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		grow(1.0 / GROW)
	elif event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		raise(5.0 if event.keycode == KEY_PAGEUP else -5.0)
	else:
		return false
	return true


# --- What is under the mouse ---

## The thing under a place on the screen, as its place in the list, or -1.
func prop_at(at: Vector2) -> int:
	var eye := view.camera.project_ray_origin(at)
	var way := view.camera.project_ray_normal(at)
	var best := INF
	var found := -1
	var land := _ground_under(at)
	var most := eye.distance_to(land) + 30.0 if land != Vector3.INF else INF
	for i in _scenery().props.size():
		var one: Dictionary = _scenery().props[i]
		if one.gone:
			continue
		var back: Transform3D = one.at.affine_inverse()
		var from := back * eye
		var along := back.basis * way
		if not _scenery().size_of(one.model).intersects_ray(from, along):
			continue
		var faces := _scenery().faces_of(one.model)
		for k in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, along, faces[k], faces[k + 1], faces[k + 2])
			if hit != null:
				var far := eye.distance_to(one.at * (hit as Vector3))
				if far < best and far < most:
					best = far
					found = i
	return found


## Where the land is under a place on the screen, or INF above the horizon.
func _ground_under(at: Vector2) -> Vector3:
	var eye := view.camera.project_ray_origin(at)
	var way := view.camera.project_ray_normal(at)
	var scenery := _scenery()
	var step := 12.0
	var far := 0.0
	while far < 9000.0:
		var next := far + step
		var spot := eye + way * next
		if spot.y <= scenery.ground_at(spot.x, spot.z):
			for i in 12:
				var middle := (far + next) / 2.0
				spot = eye + way * middle
				if spot.y <= scenery.ground_at(spot.x, spot.z):
					next = middle
				else:
					far = middle
			return eye + way * next
		far = next
		step = maxf(12.0, far * 0.02)
	return Vector3.INF


func _draw_box() -> void:
	in_the_way = false
	if chosen < 0 or not _scenery():
		_box.mesh = null
		return
	var one := thing()
	in_the_way = not _scenery().may_stand(one.model, one.at)
	(_box.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.2, 0.15) if in_the_way else PieceTile.GOLD
	var size := _scenery().size_of(one.model)
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for edge: Array in [[0, 1], [0, 2], [0, 4], [1, 3], [1, 5], [2, 3], [2, 6], [3, 7], [4, 5], [4, 6], [5, 7], [6, 7]]:
		for corner: int in edge:
			lines.surface_add_vertex(one.at * size.get_endpoint(corner))
	lines.surface_end()
	_box.mesh = lines
