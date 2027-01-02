class_name TurnBoards
extends Node3D
## Glowing arrows along the outside of the super tight turns (see TrackLayout.marked_turns),
## which point the way the turn goes. Each hangs on a mast on the outer wall, or at the edge of
## a road without one, high enough to look over the lit posts, and faces those who are coming.
## They are only there to be seen: nothing can hit them.
##
## In a tunnel they are small and hang from the roof near the outer wall. A pipe has none, as
## all of it is road. One that would stand in something else, or in another road's way, is
## left out.

const SHADER := preload("res://shaders/turn_board.gdshader")
const COLOR := Color(1.0, 0.5, 0.05)
const PLATE := Color(0.045, 0.05, 0.065)

## Metres from one to the next, at least so many in a turn, and the share of the turn at either
## end that has none.
const APART := 85.0
const FEWEST := 4
const ENDS := 0.1
## And these stand before the turn, so many metres, about half a second and a quarter. Not in
## another super tight turn.
const BEFORE: Array[float] = [360.0, 180.0]
## Never this close to the one before (m).
const CLOSEST := 50.0
## Where something else stands, an arrow tries these places along the road instead (m).
const TRIES: Array[float] = [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0]
## How far back along the road the spot is that they face (m).
const FACES := 300.0
## How high an arrow's middle is over the road, how large its plate is, and how far that is
## moved out from the mast (m).
const MIDDLE := 27.5
const SIZE := Vector2(23.4, 28.8)
const OUT := 6.5
## How large the arrow is on it, 1 being the size its shape is given in.
const ARROW := 1.8
## From the middle of the road to the mast: on the outer wall, and at the edge without one.
const ON_WALL := 36.2
const ON_EDGE := 30.9
## In a big tunnel they are this much smaller, and further in.
const SMALLER := 0.33
const IN_HULL := 35.4
## In a usual tunnel: how much smaller, from the middle of the road to the arrow, and how high.
const TINY := 0.14
const IN_TUNNEL := 24.5
const UNDER_ROOF := 7.0
## Where an arrow stands nothing else may be, and better not this far before and behind it either
## (m), the most important first.
const CLEAR: Array[float] = [0.0, 9.0, 18.0, -7.0]
## They keep this far from the lit frames over the road (m).
const FRAME := 14.0

enum Kind { WALL, EDGE, HULL, TUNNEL }

var _layout: TrackLayout
var _scenery: Scenery
## The whole road, every 30 m, to keep out of its way: [place, which road, metres along it].
var _road: Array[Array] = []


func _ready() -> void:
	visible = Settings.of("turn_boards")
	Settings.changed.connect(_on_setting_changed)


func _on_setting_changed(id: String) -> void:
	if id == "turn_boards":
		visible = Settings.of(id)


func build(lap: TrackLayout, scenery: Scenery) -> void:
	_scenery = scenery
	var spots := {}
	for road in lap.roads():
		_layout = road
		for turn in road.marked_turns():
			if _road.is_empty():
				_note_road(lap)
			_line_up(turn, spots)
	_road.clear()
	for look: Vector2i in spots:
		Scenery.scatter(self, _model(look.x, look.y as Kind), spots[look])
	_scenery = null


func _note_road(lap: TrackLayout) -> void:
	for road in lap.roads():
		for i in int(road.length / 30.0):
			_road.append([road.point(i * 30.0, 0.0, 0.0), road, i * 30.0])


## The arrows of one turn, sorted by the way they point and what they hang on.
func _line_up(turn: Dictionary, spots: Dictionary) -> void:
	var long: float = turn.to - turn.from
	var count := maxi(roundi(long * (1.0 - ENDS * 2.0) / APART), FEWEST)
	var last := -INF
	var places := PackedFloat64Array()
	for far in BEFORE:
		var s: float = turn.from - far
		if (s > 0.0 or not _layout.parent) and not _in_tight_turn(s):
			places.append(s)
	for i in count:
		places.append(turn.from + long * lerpf(ENDS, 1.0 - ENDS, (i + 0.5) / count))
	for s in places:
		var found := {}
		for off in TRIES:
			var at := _clear_of_lights(s + off)
			var kind := _kind_at(at, -turn.way)
			if kind < 0 or at - last < CLOSEST:
				continue
			var spot := _spot(at, turn.way, kind as Kind)
			var room := CLEAR.size() if kind == Kind.TUNNEL else _room_at(at, turn.way, kind as Kind, spot)
			if room > int(found.get("room", 0)):
				found = {"room": room, "at": at, "kind": kind, "spot": spot}
			if room == CLEAR.size():
				break
		if found:
			last = found.at
			spots.get_or_add(Vector2i(turn.way, found.kind), [] as Array[Transform3D]).append(found.spot)


func _in_tight_turn(s: float) -> bool:
	return _layout.tight_turns().any(func(turn: Dictionary) -> bool: return fposmod(s - turn.from, _layout.length) < turn.to - turn.from + CLOSEST)


## The nearest spot half way between two lit posts, and away from the lit frames.
func _clear_of_lights(s: float) -> float:
	var post := _layout.length / int(_layout.length / Track.POST_SPACING)
	var frame := _layout.length / int(_layout.length / Track.GANTRY_SPACING)
	s = roundf(s / post) * post
	var off := fposmod(s, frame) - frame * 0.5
	if absf(off) < FRAME:
		s += post * (1.0 if off >= 0.0 else -1.0)
	return s


## What an arrow hangs on at a spot, or -1 where there can't be one.
func _kind_at(s: float, side: int) -> int:
	if not _layout.parent:
		s = fposmod(s, _layout.length)
	if _layout.in_pipe(s) or _layout.gap_at(s) != Vector2.ZERO:
		return -1
	# Where a split's paths part or two roads cross there is no outside.
	if _layout.seam_at(s, side) < TrackLayout.FAR - 1.0 or not _layout.flats.is_empty() and _layout.flat_through(s, side):
		return -1
	if _layout.big_at(s):
		return Kind.HULL
	if _layout.piece_at(s).get("tunnel", false):
		return Kind.TUNNEL
	return Kind.EDGE if _layout.open_at(s) else Kind.WALL


func _spot(s: float, way: int, kind: Kind) -> Transform3D:
	var frame := _layout.frame_at(s)
	var x: float = {Kind.WALL: ON_WALL, Kind.EDGE: ON_EDGE, Kind.HULL: IN_HULL, Kind.TUNNEL: IN_TUNNEL}[kind]
	var place := frame * Vector3(-way * x, 0.0, 0.0)
	var to := _layout.point(s - FACES, 0.0, 0.0) - place
	var up := frame.basis.y
	var back := (to - up * to.dot(up)).normalized()
	var basis := Basis(up.cross(back), up, back)
	return Transform3D(basis, place)


## 0 if something else is there, and more the freer it is all around, up to all of CLEAR.
func _room_at(s: float, way: int, kind: Kind, spot: Transform3D) -> int:
	var heart := spot * Vector3(-way * OUT, MIDDLE, 0.0)
	for other: Array in _road:
		var off: Vector3 = other[0] - heart
		if off.length_squared() > 85.0 * 85.0:
			continue
		if other[1] == _layout:
			var apart := absf(float(other[2]) - fposmod(s, _layout.length))
			if minf(apart, _layout.length - apart) < 200.0:
				continue
		var there: Vector3 = (other[1] as TrackLayout).frame_at(other[2]).affine_inverse() * heart
		if absf(there.x) < Track.ROAD_HALF_WIDTH + 21.0 and there.y > -18.0 and there.y < 42.0:
			return 0
	if _scenery == null or kind == Kind.HULL:
		return CLEAR.size()
	# The plate has to be clear of the ground, and under the roof of a cave.
	var low := spot * Vector3(-way * OUT, MIDDLE - SIZE.y * 0.5, 0.0)
	if minf(low.y, heart.y) < _scenery.ground_at(heart.x, heart.z) + 2.0 or heart.y + SIZE.y * 0.5 > _scenery.roof_at(heart.x, heart.z):
		return 0
	if _layout.parent == null:
		# People on the walls, their flags, and the screen over the road.
		var here := fposmod(s, _layout.length)
		if (_scenery.camps + _scenery.decks).any(func(camp: Vector2) -> bool: return int(camp.y) == -way and absf(camp.x - here) < 30.0):
			return 0
		if _scenery.flags.any(func(flag: Vector2) -> bool: return int(flag.y) == -way and absf(flag.x - here) < 18.0):
			return 0
		if _scenery.screen >= 0.0 and absf(_scenery.screen - here) < 24.0:
			return 0
	if _scenery.stands.any(func(stand: Transform3D) -> bool: return stand.origin.distance_to(heart) < 62.0):
		return 0
	# One that stands free may still be half hidden by a lamp post right before it.
	var fill := Scenery._fill_of(_model(way, kind))
	for i in CLEAR.size():
		if _scenery._stands_in(fill, spot.translated_local(Vector3(0.0, 0.0, CLEAR[i]))):
			return i
	return CLEAR.size()


# --- What they look like ---

static var _models := {}
static var _lock := Mutex.new()


## An arrow for a turn that goes `way`, with its foot at 0 and its face to +Z.
static func _model(way: int, kind: Kind) -> ArrayMesh:
	var key := Vector2i(way, kind)
	_lock.lock()
	if not _models.has(key):
		_models[key] = _make(way, kind)
	var model: ArrayMesh = _models[key]
	_lock.unlock()
	return model


static func _make(way: int, kind: Kind) -> ArrayMesh:
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var light := SurfaceTool.new()
	light.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := {Kind.HULL: SMALLER, Kind.TUNNEL: TINY}.get(kind, 1.0) as float
	var middle := Vector3(-way * OUT, MIDDLE, 0.0) * size
	if kind == Kind.TUNNEL:
		middle = Vector3(0.0, UNDER_ROOF, 0.0)
		for x: float in [-0.7, 0.7]:
			_box(dark, Vector3(x, UNDER_ROOF + 2.1, -0.15), Vector3(0.18, 1.0, 0.18))
	else:
		var foot := 2.0 if kind != Kind.EDGE else -1.6
		_box(dark, Vector3(0.0, foot + 0.6, 0.0), Vector3(3.0, 1.2, 3.0) * maxf(size, 0.6))
		var top := middle.y + SIZE.y * 0.3 * size
		_box(dark, Vector3(0.0, (foot + top) * 0.5, -1.4 * size), Vector3(1.6 * size, top - foot, 1.6 * size))
	_plate(dark, middle, SIZE * 0.5 * size, 0.7 * size)
	_arrow(light, middle + Vector3(0.0, 0.0, 0.8 * size), way, ARROW * size)
	var mesh := ArrayMesh.new()
	dark.generate_normals()
	light.generate_normals()
	dark.commit(mesh)
	light.commit(mesh)
	var plate := StandardMaterial3D.new()
	plate.albedo_color = PLATE
	plate.roughness = 0.6
	plate.metallic = 0.3
	mesh.surface_set_material(0, plate)
	var glow := ShaderMaterial.new()
	glow.shader = SHADER
	glow.set_shader_parameter("color", COLOR)
	mesh.surface_set_material(1, glow)
	return mesh


static func _box(to: SurfaceTool, middle: Vector3, size: Vector3) -> void:
	var half := size * 0.5
	_slab(to, middle, PackedVector2Array([Vector2(-half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y)]), half.z, 1.0)


## A plate with its corners cut off.
static func _plate(to: SurfaceTool, middle: Vector3, half: Vector2, deep: float) -> void:
	var cut := half.x * 0.28
	_slab(to, middle, PackedVector2Array([Vector2(-half.x, -half.y + cut), Vector2(-half.x, half.y - cut), Vector2(-half.x + cut, half.y), Vector2(half.x - cut, half.y), Vector2(half.x, half.y - cut), Vector2(half.x, -half.y + cut), Vector2(half.x - cut, -half.y), Vector2(-half.x + cut, -half.y)]), deep, 0.93)


## The bent bar of the arrow, a little raised.
static func _arrow(to: SurfaceTool, middle: Vector3, way: int, size: float) -> void:
	for up: float in [1.0, -1.0]:
		var part := PackedVector2Array([Vector2(-4.3, 6.2 * up), Vector2(0.5, 6.2 * up), Vector2(4.6, 0.0), Vector2(-0.2, 0.0)])
		for i in part.size():
			part[i] *= Vector2(way, 1.0) * size
		if (up > 0.0) == (way < 0):
			part.reverse()
		_slab(to, middle, part, 0.3 * size, 1.0)


## A flat shape, clockwise as seen from the front, with a front, a back and sides. The front is
## a little smaller, by `slant`.
static func _slab(to: SurfaceTool, middle: Vector3, shape: PackedVector2Array, half_deep: float, slant: float) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var heart := Vector2.ZERO
	for point in shape:
		heart += point / shape.size()
	for point in shape:
		var on := heart + (point - heart) * slant
		front.append(middle + Vector3(on.x, on.y, half_deep))
		back.append(middle + Vector3(point.x, point.y, -half_deep))
	to.set_smooth_group(-1)
	for i in shape.size():
		var next := (i + 1) % shape.size()
		if i > 0 and next > 0:
			for point: Vector3 in [front[0], front[i], front[next], back[0], back[next], back[i]]:
				to.add_vertex(point)
		for point: Vector3 in [front[i], back[i], front[next], front[next], back[i], back[next]]:
			to.add_vertex(point)
