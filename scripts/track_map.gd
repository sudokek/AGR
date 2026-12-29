class_name TrackMap
extends Control
## Where everybody is on the lap, shown in one of three ways: a map of the course, a
## bar for the lap, or a loop around the edge of the screen. One button goes through
## them (see Settings, "map").

## The map's place in the top right corner, and the bar's.
const MAP := Rect2(-268, 44, 240, 240)
const BAR := Rect2(-60, 60, 12, 440)
## How far the loop stays from the edge of the screen.
const RIM := 11.0
const STEP := 24.0
## How many pieces a green stretch has in the loop, so that it goes around the corners.
const PAD_STEPS := 12
const FACE := 30.0
const YOU := Color(1.0, 0.85, 0.3)
const GHOST := Color(0.5, 0.85, 1.0)
const ROAD := Color(1, 1, 1, 0.75)
const SHADE := Color(0, 0, 0, 0.5)
## Where the green strips are that fill the energy bar.
const PADS := Color(0.2, 1.0, 0.45)

var ship: Ship
var racers: Racers
var ghost: Ghost
var _face: Texture2D
var _lap: TrackLayout
## The roads as lines, seen from above, before they are fitted into the map.
var _roads: Array[PackedVector2Array] = []
## The stretches with green strips as lines in the same way, and those of the main road as shares
## of the lap, from and to.
var _pads: Array[PackedVector2Array] = []
var _pad_shares: Array[Vector2] = []
var _area := Rect2()
## By ship: the color of its dot.
var _colors := {}
## By size: a dot as a shape, white. Circles would be made anew for every ship in every frame.
static var _dots := {}
## The course itself, which stays the same through a race: it is drawn once, behind the dots.
var _course := Control.new()


func _init() -> void:
	_course.show_behind_parent = true
	_course.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_course.set_anchors_preset(Control.PRESET_FULL_RECT)
	_course.draw.connect(_draw_course)
	add_child(_course)


func start(player: Ship, others: Racers, best: Ghost) -> void:
	ship = player
	racers = others
	ghost = best
	_lap = ship.layout.lap()
	_face = racers.portrait_of(ship) if racers else Portraits.mine()
	_roads.clear()
	_pads.clear()
	_pad_shares.clear()
	for road in _lap.roads():
		_find_pads(road)
		var line := PackedVector2Array()
		for i in ceili(road.length / STEP) + 1:
			line.append(_flat(road.point(minf(i * STEP, road.length - 0.01), 0.0, 0.0)))
		if road.parent == null:
			line.append(line[0])
		_roads.append(line)
	_area = Rect2(_roads[0][0], Vector2.ZERO)
	for line in _roads:
		for spot in line:
			_area = _area.expand(spot)
	_course.queue_redraw()


func _find_pads(road: TrackLayout) -> void:
	var from := -1.0
	for i in ceili(road.length / STEP) + 1:
		var s := i * STEP
		var here := s < road.length and (road.recharge_side(s) != 0 or road.on_roof_strip(s, PI * TrackLayout.PIPE, 0.0))
		if here and from < 0.0:
			from = s
			_pads.append(PackedVector2Array())
		if here:
			_pads[-1].append(_flat(road.point(s, 0.0, 0.0)))
		elif from >= 0.0:
			if road.parent == null:
				_pad_shares.append(Vector2(from, minf(s, road.length)) / road.length)
			from = -1.0


## A ring world is seen from its side when the lap goes round it: what lies to the right is nearer
## the middle. A lap that stays on one part of it is laid out flat.
func _flat(place: Vector3) -> Vector2:
	if not _lap.on_ring():
		return Vector2(place.x, place.z)
	var wide := _lap.drum_radius()
	var round := atan2(-place.z, wide - place.y)
	if _lap.drum.turns == 0.0:
		return Vector2(place.x, -round * wide)
	return Vector2(-sin(round), cos(round)) * (wide - place.x)


func _process(_delta: float) -> void:
	if ship:
		visible = Settings.of("map") != "off" and (not ship.finished or ship.remote)
		_course.visible = Settings.of("map") == "map"
		queue_redraw()


func _draw() -> void:
	if ship == null or _roads.is_empty():
		return
	match Settings.of("map"):
		"map":
			_draw_map()
		"bar":
			_draw_bar()
		"loop":
			_draw_loop()


## Everybody but the player who is still going, the last first, so that the leaders
## are on top.
func _others() -> Array[Ship]:
	var found: Array[Ship] = []
	if racers:
		for other in racers.order:
			if other != ship and other.alive:
				found.push_front(other)
	return found


func _color(who: Ship) -> Color:
	if not _colors.has(who):
		_colors[who] = ShipPaint.main_of(who.look)
	return _colors[who]


func _dot(at: Vector2, color: Color, size := 4.0) -> void:
	draw_mesh(_disc(size + 1.5), null, Transform2D(0.0, at), Color(0, 0, 0, 0.8))
	draw_mesh(_disc(size), null, Transform2D(0.0, at), color)


## A round spot with the same soft edge that draw_circle gives it.
static func _disc(wide: float) -> ArrayMesh:
	if _dots.has(wide):
		return _dots[wide]
	var corners := PackedVector3Array([Vector3.ZERO])
	var colors := PackedColorArray([Color.WHITE])
	var faces := PackedInt32Array()
	for i in 65:
		var way := Vector2.from_angle(TAU * i / 64.0)
		for edge: Vector2 in [Vector2(-0.3125, 1.0), Vector2(0.9375, 0.0)]:
			corners.append(Vector3(way.x, way.y, 0.0) * (wide + edge.x))
			colors.append(Color(1.0, 1.0, 1.0, edge.y))
		if i < 64:
			var a := 1 + i * 2
			faces.append_array([0, a, a + 2, a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_dots[wide] = made
	return made


# --- The course from above ---

func _on_map(place: Vector2) -> Vector2:
	var box := Rect2(Vector2(size.x, 0) + MAP.position, MAP.size)
	var fit := minf(box.size.x / _area.size.x, box.size.y / _area.size.y)
	return box.get_center() + (place - _area.get_center()) * fit


func _draw_course() -> void:
	if ship == null or _roads.is_empty():
		return
	for pass_by: Array in [[Color(0, 0, 0, 0.55), 8.0], [ROAD, 3.0]]:
		for line in _roads:
			var shown := PackedVector2Array()
			for spot in line:
				shown.append(_on_map(spot))
			_course.draw_polyline(shown, pass_by[0], pass_by[1], true)
	for line in _pads:
		var shown := PackedVector2Array()
		for spot in line:
			shown.append(_on_map(spot))
		if shown.size() > 1:
			_course.draw_polyline(shown, PADS, 5.0, true)
	var start := _on_map(_flat(_lap.point(0.0, 0.0, 0.0)))
	var across := (_on_map(_flat(_lap.point(0.0, 100.0, 0.0))) - start).normalized() * 8.0
	_course.draw_line(start - across, start + across, Color.WHITE, 3.0, true)


func _draw_map() -> void:
	for other in _others():
		_dot(_on_map(_flat(other.position)), _color(other))
	if ghost and ghost.visible:
		_dot(_on_map(_flat(ghost.position)), GHOST)
	var nose := (_flat(ship.position - ship.basis.z * 20.0) - _flat(ship.position)).normalized()
	var at := _on_map(_flat(ship.position))
	var side := nose.orthogonal()
	draw_colored_polygon([at + nose * 14.0, at - nose * 9.0 + side * 10.0, at - nose * 9.0 - side * 10.0], Color(0, 0, 0, 0.85))
	draw_colored_polygon([at + nose * 10.0, at - nose * 6.5 + side * 6.5, at - nose * 6.5 - side * 6.5], YOU)


# --- The lap as a bar, from the start at the bottom to the line at the top ---

func _draw_bar() -> void:
	var box := Rect2(Vector2(size.x, 0) + BAR.position, BAR.size)
	draw_rect(box.grow(3.0), SHADE)
	draw_rect(box, Color(1, 1, 1, 0.22))
	for k in range(0, 5):
		var y := lerpf(box.end.y, box.position.y, k / 4.0)
		draw_line(Vector2(box.position.x - 5.0, y), Vector2(box.end.x + 5.0, y), Color(1, 1, 1, 0.9 if k % 4 == 0 else 0.4), 2.0)
	var spot := func(share: float) -> Vector2: return Vector2(box.get_center().x, lerpf(box.end.y, box.position.y, share))
	for pad in _pad_shares:
		draw_line(spot.call(pad.x), spot.call(pad.y), PADS, box.size.x)
	for other in _others():
		_dot(spot.call(_share(other.lap_s())), _color(other), 5.0)
	if ghost and ghost.visible:
		_dot(spot.call(_share(_nearest(ghost.position))), GHOST, 5.0)
	_put_face(spot.call(_share(ship.lap_s())) - Vector2(BAR.size.x + FACE, 0.0), Vector2.RIGHT)


# --- The lap around the screen, clockwise from the middle of the bottom ---

func _draw_loop() -> void:
	var box := Rect2(Vector2.ZERO, size).grow(-RIM)
	draw_rect(box, Color(0, 0, 0, 0.35), false, 7.0)
	draw_rect(box, Color(1, 1, 1, 0.45), false, 2.0)
	for pad in _pad_shares:
		var line := PackedVector2Array()
		for i in PAD_STEPS + 1:
			line.append(_around(box, lerpf(pad.x, pad.y, float(i) / PAD_STEPS)))
		draw_polyline(line, PADS, 5.0)
	var start := _around(box, 0.0)
	draw_line(start - Vector2(0, 8), start + Vector2(0, 8), Color.WHITE, 4.0)
	for other in _others():
		_dot(_around(box, _share(other.lap_s())), _color(other), 5.0)
	if ghost and ghost.visible:
		_dot(_around(box, _share(_nearest(ghost.position))), GHOST, 5.0)
	var at := _around(box, _share(ship.lap_s()))
	var inward := Vector2.ZERO
	if at.x <= box.position.x + 0.5 or at.x >= box.end.x - 0.5:
		inward.x = signf(size.x * 0.5 - at.x)
	else:
		inward.y = signf(size.y * 0.5 - at.y)
	_put_face(at + inward * (FACE * 0.5 + 12.0), -inward)


static func _around(box: Rect2, share: float) -> Vector2:
	var left := share * (box.size.x + box.size.y) * 2.0
	var corners := [Vector2(box.get_center().x, box.end.y), Vector2(box.position.x, box.end.y), box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.get_center().x, box.end.y)]
	for i in corners.size() - 1:
		var side: float = corners[i].distance_to(corners[i + 1])
		if left <= side:
			return corners[i].move_toward(corners[i + 1], left)
		left -= side
	return corners[0]


# --- Both ---

func _share(s: float) -> float:
	return fposmod(s, _lap.length) / _lap.length


## The player's face in a frame, with a point towards the lap.
func _put_face(at: Vector2, toward: Vector2) -> void:
	var tip := at + toward * (FACE * 0.5 + 11.0)
	var side := toward.orthogonal() * 7.0
	draw_colored_polygon([tip, at + toward * FACE * 0.5 + side, at + toward * FACE * 0.5 - side], YOU)
	var frame := Rect2(at - Vector2.ONE * FACE * 0.5, Vector2.ONE * FACE)
	draw_rect(frame.grow(2.0), YOU)
	draw_texture_rect(_face, frame, false)


## How far round the lap a place is, by the nearest point of the line.
func _nearest(place: Vector3) -> float:
	var there := _flat(place)
	var best := 0
	for i in _roads[0].size():
		if _roads[0][i].distance_squared_to(there) < _roads[0][best].distance_squared_to(there):
			best = i
	return best * STEP
