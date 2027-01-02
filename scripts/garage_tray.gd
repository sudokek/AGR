class_name GarageTray
extends Control
## Everything that can go into one place of a ship, as small pictures side by side along the
## bottom of the screen, so that a part is picked by its looks and at once. Over them are the
## places themselves. Left and right go through the pictures and up and down through the places,
## or a click goes anywhere. Whoever uses it says what is in it with show_row().
##
## A picture is a shape in 3D, a portrait, a color or a few letters. Shapes are made on another
## thread and drawn once, all of them by one small camera.

## A picture was clicked, or a place, or the wheel was turned over them.
signal picked(index: int)
signal turned_to(tab: int)
signal rolled(way: int)

## How high a picture is, what lies between two, and how wide they are at least and at most.
const TALL := 78.0
const GAP := 6.0
const WIDE := {"shape": Vector2(74, 118), "face": Vector2(54, 82), "color": Vector2(44, 74), "word": Vector2(52, 62)}
const TABS := 30.0
const WORD := 17.0
const SMALL := 13
const LESS := 12
const BACK := Color(0.03, 0.04, 0.08, 0.62)
## How each kind of part is looked at: turned and tilted (degrees).
const VIEWS := {
	"engine": Vector2(142, 24), "mount": Vector2(150, 34), "wings": Vector2(152, 40), "extra": Vector2(152, 40), "body": Vector2(38, 26), "cockpit": Vector2(38, 20), "nose": Vector2(40, 22), "head": Vector2(24, 4)}

## Room under it (px at 900 lines), and what is taken on its left.
var low := 62.0
var from_left := GarageNotes.EDGE
## What is taken over it (px), for what stands there.
var over := 0.0
## Each is {word, kind} and what its kind needs: `make`, a Callable that gives [[Mesh, Transform3D], ...]
## on any thread, with `paint` and `view`, or `picture`, or `color`, or `letters`. `less` is a
## small line under the word, in `less_color`.
var items: Array[Dictionary] = []
var at := 0
## Which one is on the ship, or -1.
var on := -1
var tabs: Array[String] = []
var tab := 0

var _key := ""
var _wide := 100.0
var _first := 0.0
var _left := 0.0
var _hover := -1
var _hover_tab := -1
var _tab_areas: Array[Rect2] = []
var _font: Font
var _box := StyleBoxFlat.new()
var _shade: GradientTexture2D
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _models := Node3D.new()
var _made := {}
var _lock := Mutex.new()
var _asked := 0
var _missing := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_box.corner_detail = 8
	_view.own_world_3d = true
	_view.transparent_bg = true
	ShipPictures.smooth(_view)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.size = 1.0
	_eye.position = Vector3(0, 0, 20)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("aab6d0")
	air.ambient_light_energy = 0.75
	_eye.environment = air
	_view.add_child(_eye)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-48, -32, 0)
	lamp.light_energy = 1.5
	_view.add_child(lamp)
	_view.add_child(_models)
	_shade = GarageNotes._fade([Color(GarageNotes.DARK, 0.0), Color(GarageNotes.DARK, 0.62), Color(GarageNotes.DARK, 0.8)], [0.0, 0.4, 1.0])
	_shade.fill_to = Vector2(0, 1)


func _ready() -> void:
	_font = get_theme_default_font()
	_eye.make_current()


# --- What is in it ---

## Shows these. As long as `key` is the same, the pictures are too, and only what is said about
## them has changed.
func show_row(key: String, new_items: Array[Dictionary], now: int, fitted: int) -> void:
	items = new_items
	at = now
	on = fitted
	_hover = -1
	if key != _key:
		_key = key
		_make_shapes()
	if not visible:
		modulate.a = 0.0
		show()
	_fit()


func show_tabs(names: Array[String], now: int) -> void:
	tabs = names
	tab = now
	queue_redraw()


## How much of the screen it takes from below, or nothing.
func room() -> float:
	return get_parent_area_size().y - position.y + 10.0 + over if visible else 0.0


func _high() -> float:
	return TABS + GAP + (TALL + WORD + (WORD - 2.0 if _says_less() else 0.0) if items else 0.0)


func _says_less() -> bool:
	return items.any(func(one: Dictionary) -> bool: return one.get("less", "") != "")


## The shapes of a row are asked for on another thread, the one that is picked and those beside
## it first. An earlier row that isn't done yet is dropped.
func _make_shapes() -> void:
	_asked += 1
	_made.clear()
	_missing = 0
	for old in _models.get_children():
		_models.remove_child(old)
		old.queue_free()
	var order := range(items.size())
	order.sort_custom(func(a: int, b: int) -> bool: return absi(a - at) < absi(b - at))
	var jobs := []
	for i: int in order:
		if items[i].has("make"):
			jobs.append([i, items[i].make])
	_missing = jobs.size()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if jobs.is_empty():
		return
	var mine := _asked
	WorkerThreadPool.add_task(func() -> void:
		for job: Array in jobs:
			if mine != _asked:
				return
			var pieces: Array = (job[1] as Callable).call()
			_lock.lock()
			if mine == _asked:
				_made[job[0]] = pieces
			_lock.unlock(), false, "Pictures of parts")


func _process(delta: float) -> void:
	if not visible:
		return
	modulate.a = minf(modulate.a + delta * 6.0, 1.0)
	_fit()
	if _missing == 0:
		return
	_lock.lock()
	var ready := _made.duplicate()
	_made.clear()
	_lock.unlock()
	for i: int in ready:
		_missing -= 1
		if i < items.size():
			_add_shape(i, ready[i])
	if ready:
		_place_shapes()
		queue_redraw()


func _add_shape(i: int, pieces: Array) -> void:
	var holder := Node3D.new()
	var view: Vector2 = VIEWS.get(items[i].get("view", ""), Vector2(35, 25))
	var turn := Basis(Vector3.RIGHT, deg_to_rad(view.y)) * Basis(Vector3.UP, deg_to_rad(view.x + 180.0))
	var box := AABB()
	for piece: Array in pieces:
		var mesh: Mesh = piece[0]
		if mesh == null:
			continue
		var made := MeshInstance3D.new()
		made.mesh = mesh
		made.material_override = items[i].paint
		made.transform = Transform3D(turn) * (piece[1] as Transform3D)
		holder.add_child(made)
		var around := made.transform * mesh.get_aabb()
		box = around if box.size == Vector3.ZERO else box.merge(around)
	for made: Node3D in holder.get_children():
		made.position -= box.get_center()
	holder.set_meta("size", box.size)
	holder.set_meta("index", i)
	_models.add_child(holder)


## One unit of its little world is as high as a picture.
func _place_shapes() -> void:
	for holder: Node3D in _models.get_children():
		var size: Vector3 = holder.get_meta("size")
		var i: int = holder.get_meta("index")
		var fits := minf(_wide / TALL * 1.0 / maxf(size.x, 0.01), 1.0 / maxf(size.y, 0.01)) * 0.98
		holder.scale = Vector3.ONE * minf(fits, 9.0)
		holder.position = Vector3((_first + i * (_wide + GAP) + _wide * 0.5 - _room_wide() * 0.5) / TALL, 0, 0)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _room_wide() -> float:
	return size.x


# --- Where everything is ---

## Its place on the screen, and the pictures' in it. Where they don't all fit, the one that is
## picked stays in the middle.
func _fit() -> void:
	var full := get_parent_area_size()
	var wide := full.x - from_left - GarageNotes.EDGE
	var high := _high()
	var new_size := Vector2(wide, high)
	var new_at := Vector2(from_left, full.y - low - high)
	var limits: Vector2 = WIDE[items[0].kind] if items else Vector2(74, 118)
	var n := maxi(items.size(), 1)
	var each := clampf((wide + GAP) / n - GAP, limits.x, limits.y)
	var whole := n * (each + GAP) - GAP
	var first := (wide - whole) * 0.5
	if whole > wide:
		first = clampf(wide * 0.5 - (at + 0.5) * (each + GAP), wide - whole, 0.0)
	if new_size == size and new_at == position and each == _wide and first == _first:
		return
	size = new_size
	position = new_at
	_wide = each
	_first = first
	var px := get_viewport().get_stretch_transform().get_scale().x if is_inside_tree() else 1.0
	_view.size = Vector2i((Vector2(wide, TALL) * px).ceil().max(Vector2(2, 2)))
	_place_shapes()
	queue_redraw()


func _area(i: int) -> Rect2:
	return Rect2(_first + i * (_wide + GAP), TABS + GAP, _wide, high_of_one())


func high_of_one() -> float:
	return _high() - TABS - GAP


# --- Drawing ---

func _draw() -> void:
	var full := get_parent_area_size()
	draw_texture_rect(_shade, Rect2(-position.x, -46 - over, full.x, full.y - position.y + 46 + over), false)
	_draw_tabs()
	for i in items.size():
		var area := _area(i)
		if area.end.x < 0.5 or area.position.x > size.x - 0.5:
			continue
		var lit := i == at or i == _hover
		_draw_box(area, Color(BACK.lightened(0.14 if i == at else 0.07 if lit else 0.0), 0.86 if lit else BACK.a), GarageNotes.YOU if i == at else Color(1, 1, 1, 0.3 if lit else 0.12), 2.0 if i == at else 1.0)
	if _models.get_child_count() > 0:
		draw_texture_rect(_view.get_texture(), Rect2(0, TABS + GAP, size.x, TALL), false)
	for i in items.size():
		var area := _area(i)
		if area.end.x > 0.5 and area.position.x < size.x - 0.5:
			_draw_one(i, area)


func _draw_one(i: int, area: Rect2) -> void:
	var one := items[i]
	var middle := area.position + Vector2(_wide, TALL) * 0.5
	match one.kind:
		"face":
			var wide := minf(_wide - 6.0, TALL - 6.0)
			draw_texture_rect(one.picture, Rect2(middle - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
		"color":
			draw_circle(middle, minf(_wide, TALL) * 0.32, one.color, true, -1.0, true)
			draw_circle(middle, minf(_wide, TALL) * 0.32, Color(1, 1, 1, 0.35), false, 1.0, true)
		"word":
			_write(one.letters, middle + Vector2(0, 10), 28, _wide - 8.0, Color.WHITE if i == at else Color(1, 1, 1, 0.8))
	if i == on:
		# What is on the ship has a tick in its corner.
		var tick := area.position + Vector2(area.size.x - 13.0, 13.0)
		draw_circle(tick, 8.0, GarageNotes.GOOD, true, -1.0, true)
		draw_polyline([tick + Vector2(-4, 0), tick + Vector2(-1, 3), tick + Vector2(4, -3)], GarageNotes.DARK, 2.0, true)
	_write(one.get("word", ""), Vector2(middle.x, area.position.y + TALL + 11), SMALL, _wide - 8.0, Color.WHITE if i == at else Color(1, 1, 1, 0.78))
	if one.get("less", ""):
		_write(one.less, Vector2(middle.x, area.position.y + TALL + 11 + WORD - 2.0), LESS, _wide - 8.0, one.get("less_color", GarageNotes.SOFT))


## A word round a point, as small as it takes to fit.
func _write(words: String, middle: Vector2, high: int, most: float, color: Color) -> void:
	if words == "":
		return
	var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	while wide > most and high > 8:
		high -= 1
		wide = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	draw_string(_font, middle - Vector2(wide * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, high, color)


## The places in one line, with the two keys that go through them at its ends.
func _draw_tabs() -> void:
	_tab_areas.clear()
	if tabs.is_empty():
		return
	var high := 18
	var pad := 13.0
	var whole := INF
	while whole > size.x - 70.0 and high > 10:
		whole = 0.0
		for one in tabs:
			whole += _font.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x + pad * 2.0
		if whole > size.x - 70.0:
			high -= 1
			pad -= 1.0
	var x := (size.x - whole) * 0.5
	_draw_key(Vector2(x - 20.0, TABS * 0.5), Vector2.UP)
	for i in tabs.size():
		var wide := _font.get_string_size(tabs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, high).x + pad * 2.0
		var area := Rect2(x, 0, wide, TABS)
		_tab_areas.append(area)
		if i == tab:
			_draw_box(area, Color(GarageNotes.YOU, 0.95), Color.TRANSPARENT, 0.0)
		elif i == _hover_tab:
			_draw_box(area, Color(1, 1, 1, 0.14), Color.TRANSPARENT, 0.0)
		draw_string(_font, Vector2(x + pad, TABS * 0.5 + high * 0.36), tabs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, high, GarageNotes.DARK if i == tab else Color(1, 1, 1, 0.9))
		x += wide
	_draw_key(Vector2(x + 20.0, TABS * 0.5), Vector2.DOWN)


func _draw_key(middle: Vector2, way: Vector2) -> void:
	_draw_box(Rect2(middle - Vector2(11, 11), Vector2(22, 22)), Color(0.93, 0.94, 0.97), Color.TRANSPARENT, 0.0)
	var wide := way.orthogonal() * 5.5
	draw_colored_polygon([middle + way * 4.0, middle - way * 3.5 + wide, middle - way * 3.5 - wide], GarageNotes.DARK)


func _draw_box(area: Rect2, color: Color, edge: Color, wide: float) -> void:
	_box.bg_color = color
	_box.border_color = edge
	_box.set_border_width_all(roundi(wide))
	_box.set_corner_radius_all(6)
	draw_style_box(_box, area)


# --- The mouse ---

func _has_point(point: Vector2) -> bool:
	return _one_at(point) >= 0 or _tab_at(point) != -1


func _one_at(point: Vector2) -> int:
	for i in items.size():
		if _area(i).has_point(point):
			return i
	return -1


## The place under a point. The keys at the ends are the ones before and after.
func _tab_at(point: Vector2) -> int:
	for i in _tab_areas.size():
		if _tab_areas[i].has_point(point):
			return i
	if _tab_areas and point.y >= 0.0 and point.y <= TABS:
		if point.x > _tab_areas[0].position.x - 34.0 and point.x < _tab_areas[0].position.x:
			return posmod(tab - 1, tabs.size())
		if point.x < _tab_areas[-1].end.x + 34.0 and point.x > _tab_areas[-1].end.x:
			return posmod(tab + 1, tabs.size())
	return -1


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var one := _one_at(mouse.position)
	var place := _tab_at(mouse.position) if one < 0 else -1
	if one != _hover or place != _hover_tab:
		_hover = one
		_hover_tab = place
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		queue_redraw()
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			if one >= 0:
				picked.emit(one)
			elif place >= 0:
				turned_to.emit(place)
			accept_event()
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			rolled.emit(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1
		_hover_tab = -1
		queue_redraw()


# --- The parts of a ship ---

## The picture of one part, for this ship. An engine position is a whole ship with its engines
## there, as it has no shape of its own.
static func part(slot: String, id: String, ship: Dictionary, paint: Material) -> Dictionary:
	if slot == "extra" and id == ShipBuild.NO_EXTRA:
		return {"kind": "word", "letters": "-", "word": GarageShop.word(slot, id)}
	var made := {"kind": "shape", "word": GarageShop.word(slot, id), "view": slot, "paint": paint}
	if slot == "mount":
		made.make = _ship_with.bind(ship.merged({"mount": id}, true))
	else:
		made.make = func() -> Array: return [[GarageShip.part("%s_%s" % [slot, id]), Transform3D.IDENTITY]]
	return made


static func _ship_with(ship: Dictionary) -> Array:
	var seat := Transform3D(Basis.IDENTITY, ShipBuild.BODIES[ship.body].seat)
	var pieces := [[GarageShip.part("nose_" + str(ship.nose)), Transform3D.IDENTITY], [GarageShip.part("body_" + str(ship.body)), Transform3D.IDENTITY], [GarageShip.part("cockpit_" + str(ship.cockpit)), seat]]
	for engine: Array in ShipBuild._engines(ship):
		var wide: float = engine[4] / ShipBuild.MODEL_RADIUS
		var long: float = engine[3] / ShipBuild.MODEL_LENGTH
		pieces.append([GarageShip.part("engine_" + str(ship.engine)), Transform3D(Basis.from_scale(Vector3(wide, wide, long)), Vector3(engine[0], engine[1], engine[2] + engine[3] * 0.5))])
	var arms := GarageShip._arms(ship)
	if arms:
		pieces.append([arms, Transform3D(Basis.IDENTITY, Vector3(0, ShipBuild.BODIES[ship.body].back if ship.mount == "on_its_back" else 0.0, 0))])
	return pieces
