class_name Liner
extends Node3D
## The inside of the cruise liner: a drum in space, turning so that everybody is pressed to
## its floor, with a town, parks, pools and a ballpark all the way round. The track's file gives
## it with `drum`, see TrackLayout. All of it stands towards the middle, where the lamps are.
##
## Places are given as they are on the floor laid out flat: x is how far round (m, to the right
## of the start), y how far up from the road's height, z along the drum. See `at`.

const SHADER := preload("res://shaders/liner.gdshader")
## Its light and air, as in Scenery.LOOKS. `drum` tells the weather to light it from the middle.
const LOOK := {"clear": [Color("b9cfe0"), Color("cfdbe2"), Color("c3d6e4"), Color("fff1da")], "cloudy": [Color("b9cfe0"), Color("cfdbe2"), Color("c3d6e4"), Color("fff1da")],
	"bright": 0.56, "low": Vector2(-66, 0), "posts": Color(0.25, 0.85, 1.0), "bars": Color(1.0, 0.45, 0.25), "thick": 0.000045, "fill": Color("9fb0c4"), "open": [1, 1], "drum": true}
## How fast it turns (radians a second), as the stars outside show.
const TURNING := 0.08
## How far the floor is below the road.
const FLOOR := 6.0
## The outside of the road's own wall, from its middle, and how near anything may stand.
const EDGE := 37.0
const CLEAR := 52.0
## The squares it is noted in what is taken (m).
const CELL := 20.0
## How far the drum goes on past the ends of the lap.
const MARGIN := 700.0
## And at the bow, where the road runs along the window.
const BOW := 130.0
## The town is laid out in squares this wide (m).
const LOT := 132.0
const GARDENS := 0.0
const HOUSES := 0.09
## Nothing in town is taller, so where the road is higher the town goes on under it (m).
const TALLEST := 150.0
## From this height above the floor the road stands on pillars, and how far those are apart.
const BRIDGE := 9.0
const APART := 180.0
## How far below the road its girder goes, and where what holds it passes its edge.
const GIRDER := 8.0
const PAST_EDGE := 45.0
const NEAR_ENOUGH := {"sailboat": 3500.0, "sails": 6000.0, "mast": 6000.0, "person": 900.0, "kid": 900.0, "swing": 900.0, "chair": 700.0, "umbrella": 1500.0, "rail": 900.0, "spray": 1500.0, "sheep": 900.0, "cow": 1100.0, "board": 1600.0, "balloon": 7000.0}
const HULL: Array[Color] = [Color("f3efe6"), Color("ece4d4"), Color("e3ebf0"), Color("f6e3d2"), Color("dfe7df")]
## From where to where the main street goes, along the drum.
const STREET := Vector2(-2080.0, 760.0)
const GAY: Array[Color] = [Color("e8604c"), Color("f2b63c"), Color("2aa6a0"), Color("3f7fd0"), Color("e07ab0"), Color("f7f3ea")]
const CLOTHES: Array[Color] = [Color("e8604c"), Color("f2c14e"), Color("4d9de0"), Color("e7ebf0"), Color("5fbf7f"), Color("b06ad8"), Color("2f3a56")]
const BRASS := Color("d8a648")
const WOOD := Color("c2925f")
const LAWN: Array[Color] = [Color("5a9f4a"), Color("6bb055"), Color("4f9150")]
const PATH := Color("d8c7a4")
const POOL := Color("35b8d6")
const PAVED := Color("aaa69c")

var layout: TrackLayout
## The road's height above the middle line, and once round.
var radius := 0.0
var round_it := 0.0
var from_z := 0.0
var to_z := 0.0
## In how many parts round it the things in many copies are drawn.
var slices := 8.0

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _across := 0
var _along := 0
## For each square: how far the road is, and whether something stands there.
var _away := PackedFloat32Array()
var _taken := PackedByteArray()
## The road's middle on the flat floor, every few metres of the lap.
var _road := PackedVector3Array()
var _step := 12.0
## The files with the trees and stones among them.
var _shapes: Array[String] = ["forest"]
## What stands in many copies: {what: {chunk: [places, colors, custom]}}.
var _many := {}
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _uv2s := PackedVector2Array()
var _paint := ShaderMaterial.new()
## What all of it is built of, until BouncedLight has seen it: [corners, colors, UVs, order], and
## of the models that stand about [model, places, colors].
var built: Array[Array] = []
var planted: Array[Array] = []


## Which way the light goes where up is this way: down from the lamps, a little along the drum.
static func light_at(up: Vector3) -> Basis:
	return Basis.looking_at(-(up + Vector3(0.0, 0.0, -0.45)).normalized(), Vector3.BACK)


func build(new_layout: TrackLayout) -> void:
	layout = new_layout
	radius = layout.drum_radius()
	round_it = TAU * radius
	_paint.shader = SHADER
	_paint.set_shader_parameter("radius", radius)
	_rng.seed = 5
	_noise.seed = 4
	_noise.frequency = 1.0 / 900.0
	_find_road()
	var halls := LinerHalls.new(self)
	var openings := halls.openings()
	var wide := PackedFloat32Array()
	wide.resize(openings.size())
	wide.fill(LinerHalls.OPENING)
	# A row of windows in the floor. The road runs over some of them.
	var windows := halls.floor_windows()
	for one in windows:
		if one.road:
			continue
		openings.append(Vector4((one.from + one.to) * 0.5, one.z, (one.to - one.from) * 0.5, 0.0))
		wide.append(one.half)
	for one in halls.glass_openings():
		openings.append(one)
		wide.append(LinerHalls.SHAFT + 2.5)
	_paint.set_shader_parameter("opening_count", mini(openings.size(), 24))
	openings.resize(24)
	wide.resize(24)
	_paint.set_shader_parameter("openings", openings)
	_paint.set_shader_parameter("opening_wide", wide)
	_add_shell()
	_add_banks()
	_add_street()
	_add_park()
	var last := layout.piece_start[layout.pieces.size() - 1]
	halls.add_below()
	halls.add_bow_deck(to_z)
	halls.add_floor_windows(windows)
	halls.add_glass_road()
	halls.add_grand_hall(last + 150.0, layout.length - STREET.y - 60.0)
	for i in layout.pieces.size():
		# The pool deck is where the road first runs across the drum.
		if absf(layout.pieces[i].get("turn", 0.0)) == 90.0:
			halls.add_pool_deck(layout.piece_start[i] + 200.0, layout.piece_start[i + 2] + layout.piece_length[i + 2] - 200.0)
			var diamond := _beside(layout.piece_start[i + 2] + layout.piece_length[i + 2] * 0.5, -380.0)
			var free := _room_near(Vector2(diamond.x, diamond.z), 185.0)
			_add_ballpark(free.x, free.y, 1.0)
			break
	var park := _room_near(Vector2(round_it * 0.29, -1750.0), 190.0)
	_add_ballpark(park.x, park.y, 1.0)
	park = _room_near(Vector2(round_it * 0.76, -3900.0), 160.0)
	_add_ballpark(park.x, park.y, 0.8)
	# More of the same all the way round, for whoever looks up.
	_add_theater(_at_room(round_it * 0.40, -1500.0))
	_add_playground(_at_room(round_it * 0.86, -1200.0))
	_add_pools(_at_room(round_it * 0.17, -900.0))
	_add_theater(_at_room(round_it * 0.72, 300.0))
	_add_lots()
	_add_lamps()
	_hold_road()
	halls.add_bow(to_z)
	_add_ends()
	_send(_paint)
	var outside := LinerOutside.new()
	add_child(outside)
	outside.build(self, windows)
	_plant()


## The place on the floor that is this far round, up and along, turned by yaw.
func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	var a := x / radius
	return Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, yaw), _spot(x, y, z))


func _spot(x: float, y: float, z: float) -> Vector3:
	var a := x / radius
	return Vector3(sin(a) * (radius - y), radius - cos(a) * (radius - y), z)


## Where a real place is on the flat floor.
func flat(place: Vector3) -> Vector3:
	var to := Vector2(place.x, radius - place.y)
	return Vector3(fposmod(atan2(to.x, to.y), TAU) * radius, radius - to.length(), place.z)


# --- What is taken ---

func _find_road() -> void:
	var count := int(layout.length / _step)
	_step = layout.length / count
	from_z = INF
	to_z = -INF
	for i in count:
		var spot := flat(layout.point(i * _step, 0.0, 0.0))
		_road.append(spot)
		from_z = minf(from_z, spot.z)
		to_z = maxf(to_z, spot.z)
	from_z -= MARGIN
	to_z += BOW
	_across = int(round_it / CELL)
	_along = ceili((to_z - from_z) / CELL)
	_away.resize(_across * _along)
	_away.fill(1000.0)
	_taken.resize(_across * _along)
	var wide := 6
	for spot in _road:
		# Nor is anything in its way where it runs below deck.
		if spot.y > TALLEST or spot.y < -LinerHalls.DEEP:
			continue
		var column := int(spot.x / round_it * _across)
		var row := int((spot.z - from_z) / CELL)
		for i in range(-wide, wide + 1):
			var here := posmod(column + i, _across)
			var off := absf((here + 0.5) * round_it / _across - spot.x)
			off = minf(off, round_it - off)
			for k in range(maxi(row - wide, 0), mini(row + wide + 1, _along)):
				var index := k * _across + here
				_away[index] = minf(_away[index], Vector2(off, from_z + (k + 0.5) * CELL - spot.z).length())


## Whether a rectangle on the floor is free, and far enough from the road.
func _is_free(x: float, z: float, half: Vector2, from_road := CLEAR) -> bool:
	return _squares(x, z, half).all(func(index: int) -> bool: return index >= 0 and _taken[index] == 0 and _away[index] > from_road + 6.0)


## The nearest spot to this one with so much room all round it.
func _room_near(spot: Vector2, far: float) -> Vector2:
	for out in 40:
		for i in maxi(out * 6, 1):
			var there := spot + Vector2.from_angle(TAU * i / maxf(out * 6.0, 1.0)) * out * 40.0
			if _is_free(there.x, there.y, Vector2(far, far)):
				return there
	return spot


func _at_room(x: float, z: float) -> Vector3:
	var there := _room_near(Vector2(x, z), 130.0)
	return Vector3(there.x, 0.0, there.y)


func _take(x: float, z: float, half: Vector2) -> void:
	for index in _squares(x, z, half):
		if index >= 0:
			_taken[index] = 1


func _squares(x: float, z: float, half: Vector2) -> Array[int]:
	var found: Array[int] = []
	for i in range(floori((x - half.x) / round_it * _across), floori((x + half.x) / round_it * _across) + 1):
		for k in range(floori((z - half.y - from_z) / CELL), floori((z + half.y - from_z) / CELL) + 1):
			found.append(k * _across + posmod(i, _across) if k >= 0 and k < _along else -1)
	return found


# --- Shapes that follow the curve of the floor ---

func _corner(point: Vector3, normal: Vector3, color: Color, kind: float, on: Vector2) -> void:
	_verts.append(point)
	_normals.append(normal)
	_colors.append(color)
	_uvs.append(Vector2(kind, 1.0))
	_uv2s.append(on)


## Four corners in a ring, with where they are on the face.
func _face(points: Array[Vector3], normal: Vector3, color: Color, kind: float, on: Array[Vector2]) -> void:
	# The front of a face is where its corners go round clockwise.
	var turned := (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) + (points[2] - points[0]).cross(points[3] - points[0]).dot(normal) > 0.0
	for i: int in [0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]:
		_corner(points[i], normal, color, kind, on[i])


## A piece of floor. `sides` is how far it stands out of what is below it.
func _patch(x: Vector2, z: Vector2, y: float, color: Color, kind := 1.0, sides := 0.6) -> void:
	var tone := color.srgb_to_linear()
	var parts := maxi(ceili((x.y - x.x) / 26.0), 1)
	for i in parts:
		var a := lerpf(x.x, x.y, float(i) / parts)
		var b := lerpf(x.x, x.y, float(i + 1) / parts)
		var up := at((a + b) * 0.5, 0.0, 0.0).basis.y
		_face([_spot(a, y, z.x), _spot(b, y, z.x), _spot(b, y, z.y), _spot(a, y, z.y)], up, tone, kind, [Vector2(a, z.x), Vector2(b, z.x), Vector2(b, z.y), Vector2(a, z.y)])
		if sides > 0.0:
			for end: float in [z.x, z.y]:
				_face([_spot(a, y, end), _spot(b, y, end), _spot(b, y - sides, end), _spot(a, y - sides, end)], at(0.0, 0.0, 0.0).basis.z * (1.0 if end == z.y else -1.0), tone, 1.0, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	if sides > 0.0:
		for end: float in [x.x, x.y]:
			_face([_spot(end, y, z.x), _spot(end, y, z.y), _spot(end, y - sides, z.y), _spot(end, y - sides, z.x)], at(end, 0.0, 0.0).basis.x * (1.0 if end == x.y else -1.0), tone, 1.0, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## A ring or part of one round a spot, from one edge to the other: how far out and how high.
func _ring(x: float, z: float, inner: Vector2, outer: Vector2, color: Color, kind := 1.0, turn := Vector2(0.0, TAU), wobble := 0.0) -> void:
	var tone := color.srgb_to_linear()
	var big := maxf(inner.x, outer.x)
	var parts := maxi(ceili((turn.y - turn.x) * 6.0), 6)
	var slope := inner.distance_to(outer)
	for i in parts:
		var p: Array[Vector3] = []
		var on: Array[Vector2] = []
		for corner: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a := lerpf(turn.x, turn.y, corner.x / parts)
			var edge := inner.lerp(outer, corner.y)
			var far := edge.x * (1.0 + wobble * (sin(a * 2.0 + x) * 0.6 + sin(a * 3.0 + z) * 0.4))
			p.append(_spot(x + sin(a) * far, edge.y, z - cos(a) * far))
			on.append(Vector2(a * big, corner.y * slope) if kind > 0.6 and kind < 0.72 or kind > 0.85 else Vector2(x + sin(a) * far, z - cos(a) * far))
		var normal := (p[2] - p[0]).cross(p[3] - p[1]).normalized()
		var up := at(x, 0.0, 0.0).basis.y
		var middle := lerpf(turn.x, turn.y, (i + 0.5) / parts)
		var inward := (at(x, 0.0, 0.0).basis * Vector3(-sin(middle), 0.0, cos(middle)))
		# It is seen from above, or, where it is a wall, from the side it is meant for.
		if absf(normal.dot(up)) > 0.15:
			normal *= signf(normal.dot(up))
		else:
			normal *= signf(normal.dot(inward)) * (1.0 if inner.y < outer.y else -1.0)
		_face(p, normal, tone, kind, on)


## A round piece of floor.
func _disc(x: float, z: float, far: float, y: float, color: Color, kind := 1.0, wobble := 0.0) -> void:
	var rings := maxi(ceili(far / 24.0), 1)
	for i in rings:
		_ring(x, z, Vector2(far * i / rings, y), Vector2(far * (i + 1) / rings, y), color, kind, Vector2(0.0, TAU), wobble)
	_ring(x, z, Vector2(far, y), Vector2(far + 0.2, y - 0.7), color, 1.0, Vector2(0.0, TAU), wobble)


## From where to where its floor goes along the drum, and how far from 0 its middle line is.
func along() -> Vector2:
	return Vector2(from_z, to_z)


func middle_line() -> float:
	return 0.0


func _send(paint: Material) -> void:
	built.append([_verts, _colors, _uvs, PackedInt32Array()])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2s
	var node := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	node.mesh = mesh
	node.material_override = paint
	# The floor goes all the way round: its shadow would be night for everybody.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_uvs = PackedVector2Array()
	_uv2s = PackedVector2Array()


# --- Things in many copies ---

func _put(what: String, place: Transform3D, color := Color.WHITE) -> void:
	var on := flat(place.origin)
	var chunk := int((on.z - from_z) / 900.0) * 64 + int(on.x / round_it * slices)
	var list: Array = (_many.get_or_add(what, {}) as Dictionary).get_or_add(chunk, [[], [], []])
	list[0].append(place)
	list[1].append(color.srgb_to_linear())
	list[2].append(Color(_rng.randf(), 0.0, 0.0, 0.0))


func _sized(place: Transform3D, size: Vector3) -> Transform3D:
	return place * Transform3D(Basis.from_scale(size), Vector3.ZERO)


## A building with decks and balconies: size is how wide, high and deep it is.
func _house(x: float, z: float, y: float, size: Vector3, color: Color, yaw := 0.0) -> void:
	_put("block", _sized(at(x, y, z, yaw), size), color)
	_put("box", _sized(at(x, y + size.y, z, yaw), Vector3(size.x + 1.2, 1.0, size.z + 1.2)), Color("fbf8f0"))


func _plant() -> void:
	var trees := Scenery.models_in(_shapes)
	for what: String in _many:
		var mesh: Mesh = trees[what] if trees.has(what) else _model(what)
		var paint := _paint
		if what in ["wheel", "wheel back", "piston"]:
			paint = _paint.duplicate()
			paint.set_shader_parameter("pumps" if what == "piston" else "spins", {"wheel": 0.9, "wheel back": -0.9, "piston": 8.0}[what])
		if what == "sails":
			paint = _paint.duplicate()
			paint.set_shader_parameter("spins", 1.3)
		if what == "spray":
			paint = _paint.duplicate()
			paint.set_shader_parameter("hops", 17.0)
		if what in ["person", "kid", "swing"]:
			paint = _paint.duplicate()
			paint.set_shader_parameter("swing" if what == "swing" else "hops", {"swing": 0.75, "kid": 0.9, "person": 0.25}[what])
		for chunk: int in _many[what]:
			var list: Array = _many[what][chunk]
			var node := MultiMeshInstance3D.new()
			ToCard.place(node, mesh, list[0], list[1], list[2])
			planted.append([mesh, list[0], list[1]])
			node.material_override = paint
			if NEAR_ENOUGH.has(what):
				node.visibility_range_end = NEAR_ENOUGH[what] + 500.0
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
	_many.clear()


static func _model(what: String) -> ArrayMesh:
	var one := Vector2.ONE
	match what:
		"block":
			return Life._model([[Vector3(0, 0.5, 0), one, one, 1.0, 0.9]])
		"bar":
			return Life._model([[Vector3(0, 0.5, 0), one, one, 1.0]])
		"glow":
			return Life._model([[Vector3(0, 0.5, 0), one, one, 1.0, 0.0]])
		"person":
			return Spectators.person("human")
		"kid":
			return Life._model([[Vector3(0, 0.4, 0), Vector2(0.44, 0.8), Vector2(0.44, 0.8), 0.36], [Vector3(0, 1.0, 0), Vector2(0.36, 0.38), Vector2(0.36, 0.38), 0.36, 1.0, Color(1.0, 0.8, 0.65)],
					[Vector3(-0.32, 0.85, 0), Vector2(0.13, 0.5), Vector2(0.13, 0.5), 0.13], [Vector3(0.32, 0.85, 0), Vector2(0.13, 0.5), Vector2(0.13, 0.5), 0.13]])
		"swing":
			# It hangs from 0. The child sits on it.
			return Life._model([[Vector3(-0.3, -1.5, 0), Vector2(0.05, 3.0), Vector2(0.05, 3.0), 0.05, 1.0, Color(0.3, 0.3, 0.35)], [Vector3(0.3, -1.5, 0), Vector2(0.05, 3.0), Vector2(0.05, 3.0), 0.05, 1.0, Color(0.3, 0.3, 0.35)],
					[Vector3(0, -3.0, 0), Vector2(0.8, 0.1), Vector2(0.8, 0.1), 0.4, 1.0, Color(0.9, 0.7, 0.3)], [Vector3(0, -2.6, 0), Vector2(0.44, 0.7), Vector2(0.44, 0.7), 0.36], [Vector3(0, -2.05, 0), Vector2(0.36, 0.38), Vector2(0.36, 0.38), 0.36, 1.0, Color(1.0, 0.8, 0.65)],
					[Vector3(0, -2.95, -0.5), Vector2(0.4, 0.2), Vector2(0.4, 0.2), 0.8]])
		"chair":
			return Life._model([[Vector3(0, 0.4, 0.2), Vector2(0.75, 0.12), Vector2(0.75, 0.12), 1.5], [Vector3(0, 0.7, 1.1), Vector2(0.75, 0.9), Vector2(0.75, 0.12), 0.5], [Vector3(0, 0.18, 0.2), Vector2(0.6, 0.36), Vector2(0.6, 0.36), 1.0, 1.0, Color(0.5, 0.45, 0.4)]])
		"boat":
			return Life._model([[Vector3(0, 0, 0), Vector2(3.4, 2.6), Vector2(1.2, 1.6), 5.0], [Vector3(0, 0, 4.9), Vector2(1.2, 1.6), Vector2(3.4, 2.6), 5.0], [Vector3(0, 1.4, 2.4), Vector2(2.6, 1.0), Vector2(2.6, 1.0), 6.0, 1.0, Color.WHITE],
					[Vector3(0, 2.6, 0), Vector2(0.2, 3.0), Vector2(0.2, 3.0), 0.2, 1.0, Color(0.6, 0.6, 0.6)], [Vector3(0, 2.6, 4.9), Vector2(0.2, 3.0), Vector2(0.2, 3.0), 0.2, 1.0, Color(0.6, 0.6, 0.6)]])
		"pipe":
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			_cone(to, 0.0, Vector2(0.5, 0.5), 1.0, 12)
			_cone(to, 0.999, Vector2(0.5, 0.0), 0.001, 12)
			return to.commit()
		"spray":
			return RingSea.splash()
		"sheep", "cow", "board", "balloon":
			return RingPeople.model(what)
		"mast", "sails", "sailboat", "puff":
			return _ring_model(what)
		"piston":
			return Life._model([[Vector3(0, 0.5, 0), one, one, 1.0], [Vector3(0, 1.03, 0), one * Vector2(1.5, 0.12), one * Vector2(1.5, 0.12), 1.5, 1.0, BRASS]])
		"wheel", "wheel back":
			return _wheel()
		"container":
			var parts := [[Vector3(0, 0.5, 0), Vector2(0.94, 0.97), Vector2(0.94, 0.97), 0.98]]
			for i in 4:
				parts.append([Vector3(0, 0.5, i * 0.31 - 0.465), one, one, 0.05])
			parts.append([Vector3(0, 0.5, 0.49), Vector2(0.86, 0.86), Vector2(0.86, 0.86), 0.02, 1.0, Color(0.72, 0.72, 0.72)])
			return Life._model(parts)
		"funnel":
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			_cone(to, 0.0, Vector2(1.0, 0.92), 1.0, 14)
			_cone(to, 0.999, Vector2(0.92, 0.0), 0.001, 14)
			return to.commit()
		"umbrella":
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			Life._box(to, Vector3(0, 1.8, 0), Vector2(0.12, 3.8), Vector2(0.12, 3.8), 0.12, 1.0, Color(0.8, 0.8, 0.8))
			_cone(to, 3.4, Vector2(2.0, 0.05), 0.9, 8)
			return to.commit()
		"palm":
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 4:
				Life._box(to, Vector3(0.12 * i * i, 1.6 + i * 3.2, 0), Vector2(0.75 - i * 0.1, 3.3), Vector2(0.75 - i * 0.1, 3.3), 0.75 - i * 0.1, 1.0, Color("8d6a48"))
			for i in 8:
				var way := Basis(Vector3.UP, TAU * i / 8.0)
				var top := Vector3(1.1, 13.0, 0)
				var leaf := Color("4f9a45") if i % 2 == 0 else Color("66b152")
				var a := top + way * Vector3(0, 0.9, -2.6)
				var b := top + way * Vector3(0, -1.3, -5.6)
				_leaf(to, top, a, way * Vector3(0.9, 0, 0), 0.4, 1.0, leaf)
				_leaf(to, a, b, way * Vector3(0.9, 0, 0), 1.0, 0.1, leaf)
			return to.commit()
	return Life._model([[Vector3(0, 0.5, 0), one, one, 1.0]])


## What only stands on the ring world, see RingPlaces.
static func _ring_model(what: String) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	match what:
		"mast":
			_cone(to, 0.0, Vector2(3.4, 1.7), 88.0, 10)
			Life._box(to, Vector3(0, 88.0, 0.6), Vector2(3.6, 3.6), Vector2(3.6, 3.6), 9.0, 1.0, Color.WHITE)
		"sails":
			# They turn round the axis along Z, in front of the mast.
			for i in 3:
				var way := Basis(Vector3.BACK, TAU * i / 3.0)
				for turned: float in [0.0, 1.0]:
					var p: Array[Vector3] = [Vector3(-1.9, 2.0, -5.4), Vector3(1.9, 2.0, -5.8), Vector3(0.5, 42.0, -5.6), Vector3(-0.5, 42.0, -5.6)]
					for k: int in [0, 1, 2, 0, 2, 3] if turned == 0.0 else [0, 2, 1, 0, 3, 2]:
						to.set_normal(Vector3(0.0, 0.0, 1.0 if turned == 0.0 else -1.0))
						to.set_color(Color.WHITE)
						to.set_uv(Vector2(1, 0))
						to.set_uv2(Vector2.ZERO)
						to.add_vertex(way * p[k])
			Life._box(to, Vector3(0, 0, -5.4), Vector2(4.4, 4.4), Vector2(3.0, 3.0), 2.6, 1.0, Color(0.8, 0.35, 0.25))
		"sailboat":
			# 14 m long, its sail set.
			Life._box(to, Vector3(0, 0.6, 1.0), Vector2(3.6, 2.4), Vector2(3.8, 2.4), 9.0, 1.0, Color.WHITE)
			Life._box(to, Vector3(0, 0.7, -5.2), Vector2(0.4, 1.6), Vector2(3.6, 2.4), 3.6, 1.0, Color.WHITE)
			Life._box(to, Vector3(0, 8.6, 0.2), Vector2(0.3, 15.0), Vector2(0.3, 15.0), 0.3, 1.0, Color(0.5, 0.4, 0.3))
			for turned in 2:
				var p: Array[Vector3] = [Vector3(0, 3.0, 0.5), Vector3(0, 3.0, 6.0), Vector3(0, 15.6, 0.5)]
				for k: int in [0, 1, 2] if turned else [0, 2, 1]:
					to.set_normal(Vector3(1.0 if turned else -1.0, 0, 0))
					to.set_color(Color(1.0, 0.97, 0.9))
					to.set_uv(Vector2(1, 0))
					to.set_uv2(Vector2.ZERO)
					to.add_vertex(p[k])
		"puff":
			# A lump with few faces, 1 m to each side.
			for ring in 4:
				for i in 8:
					var p: Array[Vector3] = []
					for corner: Vector2 in [Vector2(i, ring), Vector2(i + 1, ring), Vector2(i + 1, ring + 1), Vector2(i, ring + 1)]:
						var a := TAU * corner.x / 8.0
						var b := PI * corner.y / 4.0
						p.append(Vector3(cos(a) * sin(b), cos(b) * (1.0 if b < PI * 0.5 else 0.45), sin(a) * sin(b)))
					var middle := (p[0] + p[1] + p[2] + p[3]) * 0.25
					for k: int in [0, 1, 2, 0, 2, 3]:
						to.set_normal(middle.normalized())
						to.set_color(Color.WHITE)
						to.set_uv(Vector2(0.99, 0))
						to.set_uv2(Vector2.ZERO)
						to.add_vertex(p[k])
	return to.commit()


## A flywheel that stands on its edge, its axle along X: a rim, six spokes and a hub.
static func _wheel() -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(p: Array[Vector3], out: Vector3, color: Color) -> void:
		for i: int in [0, 1, 2, 0, 2, 3] if (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0.0 else [0, 2, 1, 0, 3, 2]:
			to.set_normal(out)
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(1, 0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(p[i])
	var sides := 28
	for part: Array in [[0.8, 1.0, 0.5, Color.WHITE], [0.0, 0.2, 0.62, BRASS]]:
		for i in sides:
			var a := Vector3(0.0, cos(TAU * i / sides), sin(TAU * i / sides))
			var b := Vector3(0.0, cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides))
			var wide := Vector3(part[2], 0.0, 0.0)
			# Every fourth one is darker, so that the turning can be seen.
			var tone: Color = part[3] if i % 4 else (part[3] as Color).darkened(0.35)
			quad.call([a * part[1] - wide, b * part[1] - wide, b * part[1] + wide, a * part[1] + wide] as Array[Vector3], (a + b).normalized(), tone)
			if part[0] > 0.0:
				quad.call([a * part[0] - wide, b * part[0] - wide, b * part[0] + wide, a * part[0] + wide] as Array[Vector3], -(a + b).normalized(), tone)
			for end: float in [-1.0, 1.0]:
				quad.call([a * part[0] + wide * end, a * part[1] + wide * end, b * part[1] + wide * end, b * part[0] + wide * end] as Array[Vector3], Vector3(end, 0.0, 0.0), tone)
	for i in 6:
		var way := Basis(Vector3.RIGHT, TAU * i / 6.0)
		for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var across := Vector3(0.0, 0.0, 0.06) if side.x else Vector3(0.24, 0.0, 0.0)
			var out := side * (0.24 if side.x else 0.06)
			quad.call([way * (out - across + Vector3(0, 0.18, 0)), way * (out + across + Vector3(0, 0.18, 0)), way * (out + across + Vector3(0, 0.82, 0)), way * (out - across + Vector3(0, 0.82, 0))] as Array[Vector3], way * side, Color(0.86, 0.86, 0.86))
	return to.commit()


static func _leaf(to: SurfaceTool, from: Vector3, end: Vector3, side: Vector3, wide: float, narrow: float, color: Color) -> void:
	var p: Array[Vector3] = [from - side * wide, from + side * wide, end + side * narrow, end - side * narrow]
	var normal := (p[1] - p[0]).cross(end - from).normalized()
	for i: int in [0, 1, 2, 0, 2, 3] if normal.y < 0.0 else [0, 2, 1, 0, 3, 2]:
		to.set_normal(normal * signf(normal.y))
		to.set_color(color.srgb_to_linear())
		to.set_uv(Vector2(1, 0))
		to.set_uv2(Vector2.ZERO)
		to.add_vertex(p[i])


## A roof, or a trunk, of so many sides. `wide` is how wide it is at the bottom and the top.
static func _cone(to: SurfaceTool, from: float, wide: Vector2, high: float, sides: int, kind := 1.0) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p: Array[Vector3] = [Vector3(cos(a) * wide.x, from, sin(a) * wide.x), Vector3(cos(b) * wide.x, from, sin(b) * wide.x), Vector3(cos(b) * wide.y, from + high, sin(b) * wide.y), Vector3(cos(a) * wide.y, from + high, sin(a) * wide.y)]
		var out := Vector3(cos((a + b) * 0.5), (wide.x - wide.y) / high, sin((a + b) * 0.5)).normalized()
		for k: int in [0, 1, 2, 0, 2, 3] if (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0.0 else [0, 2, 1, 0, 3, 2]:
			to.set_normal(out)
			to.set_color(Color.WHITE if i % 2 == 0 else Color(0.8, 0.8, 0.8))
			to.set_uv(Vector2(kind, 0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(p[k])


# --- The ship ---

func _add_shell() -> void:
	var parts := int(round_it / LOT) * 4
	var rows := int((to_z - from_z) / LOT) * 2
	var tones: Array[Color] = [PAVED.srgb_to_linear(), LAWN[0].srgb_to_linear(), LAWN[1].srgb_to_linear()]
	for i in parts:
		var a := round_it * i / parts
		var b := round_it * (i + 1) / parts
		var up := at((a + b) * 0.5, 0.0, 0.0).basis.y
		for k in rows:
			var z := lerpf(from_z, to_z, float(k) / rows)
			var end := lerpf(from_z, to_z, float(k + 1) / rows)
			var lot := Vector2((floorf(i / 4.0) + 0.5) * round_it * 4.0 / parts, from_z + (floorf(k / 2.0) + 0.5) * LOT)
			var tone := tones[0] if _town(lot.x, lot.y) > GARDENS else tones[1 + int(_noise.get_noise_2d(lot.x * 3.0, lot.y * 3.0) > 0.0)]
			_face([_spot(a, -FLOOR, z), _spot(b, -FLOOR, z), _spot(b, -FLOOR, end), _spot(a, -FLOOR, end)], up, tone, 0.97, [Vector2(a, z), Vector2(b, z), Vector2(b, end), Vector2(a, end)])


## Which part of town a spot is in: gardens below GARDENS, pools up to HOUSES, then houses.
func _town(x: float, z: float) -> float:
	var a := x / radius
	var here := _noise.get_noise_3d(sin(a) * radius, cos(a) * radius, z)
	# The first quarter runs through a park.
	var to_park := absf(z + 3500.0) / 1500.0 + absf(wrapf(x - 500.0, -round_it * 0.5, round_it * 0.5)) / 900.0
	return here - maxf(1.1 - to_park, 0.0)


## The sides of what the road lies on, from its edge down to the floor.
func _add_banks() -> void:
	var tone := Color("d9d4c8").srgb_to_linear()
	var strip := Color("2f4a66").srgb_to_linear()
	for side: float in [-1.0, 1.0]:
		var before: Array[Vector3] = []
		var wall_before: Array[Vector3] = []
		for i in _road.size() + 1:
			var s := i * _step
			var frame := layout.on_road(s, side * EDGE)
			var top := frame * Vector3(0.0, -0.3, 0.0)
			var under := flat(frame * Vector3(side * 5.0, 0.0, 0.0))
			var foot := _spot(under.x, minf(under.y, 0.0) - FLOOR, under.z)
			var wall: Array[Vector3] = [top, top.lerp(foot, 0.3), foot]
			var now := wall
			# Glass road has the ship's own walls under it all the way down, see LinerHalls.
			var glass := layout.glass_at(s) or layout.glass_at(s + _step) or layout.glass_at(s - _step)
			var high := under.y > BRIDGE and not glass
			if high:
				# Up here it is a girder, with a flat underside.
				now = [top, frame * Vector3(0.0, -3.0, 0.0), layout.on_road(s, 0.0) * Vector3(side * 12.0, -GIRDER, 0.0), layout.on_road(s, 0.0) * Vector3(0.0, -GIRDER, 0.0)]
			var ends := before and before.size() != now.size()
			# The bridge ends on the walls under glass road, or else on a block of its own.
			var on_walls := ends and (glass or layout.glass_at(s - _step * 2.0))
			if ends and not on_walls:
				_put("block", _sized(at(flat(layout.point(s, 0.0, 0.0)).x, -FLOOR, frame.origin.z), Vector3(26.0, FLOOR + BRIDGE - 4.0, 26.0)), HULL[2])
			elif before:
				var from := wall_before if on_walls else before
				var to := wall if on_walls else now
				var beam := high and not on_walls
				if beam:
					for k in [1, 2]:
						var below := (now[k + 1] - before[k]).cross(now[k] - before[k + 1]).normalized()
						_face([before[k], now[k], now[k + 1], before[k + 1]], below * -signf(below.dot(frame.basis.y)), tone, 1.0, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				for k in (1 if beam else 2):
					var normal := (to[k + 1] - from[k]).cross(to[k] - from[k + 1]).normalized()
					_face([from[k], to[k], to[k + 1], from[k + 1]], normal * signf(normal.dot(frame.basis.x * side)), strip if k == 0 else tone, 0.9 if (glass or on_walls) and k == 1 and under.y > BRIDGE else 1.0, [Vector2(s - _step, 0.0), Vector2(s, 0.0), Vector2(s, to[1].distance_to(to[2])), Vector2(s - _step, from[1].distance_to(from[2]))] as Array[Vector2])
			before = now
			wall_before = wall


## A wooden promenade on both sides of the start straight, high enough to be seen over the
## road's walls, and behind it houses that step back like the decks of a ship.
func _add_street() -> void:
	var z := STREET
	var up := 3.2
	for side: float in [-1.0, 1.0]:
		var edges := [side * 39.0, side * 64.0]
		edges.sort()
		_patch(Vector2(edges[0], edges[1]), z, up, WOOD, 0.5, FLOOR + up)
		_take(side * 60.0, (z.x + z.y) * 0.5, Vector2(20.0, (z.y - z.x) * 0.5))
		var here := z.x + 30.0
		var number := 0
		while here < z.y - 90.0:
			var long := _rng.randf_range(84.0, 140.0)
			var middle := here + long * 0.5
			var hull := HULL[0]
			var gay := GAY[number % 4]
			var decks := 2 + _rng.randi() % 3
			_put("box", _sized(at(side * 86.0, -FLOOR, middle), Vector3(44.0, FLOOR + up + 4.4, long)), Color("23406b"))
			for deck in decks:
				var back := 64.0 + deck * 9.0
				var low := up + 4.4 + deck * 11.4
				_house(side * (back + 109.0) * 0.5, middle, low, Vector3(109.0 - back, 10.4, long - deck * 13.0), hull)
				_put("box", _sized(at(side * (back - 0.5), low - 0.9, middle), Vector3(2.0, 1.5, long - deck * 13.0)), gay if deck == 0 else HULL[3])
				# People at the rail of every deck.
				for i in int((long - deck * 13.0) / (4.0 if deck < 2 else 8.0)):
					if deck > 0:
						_put("person", at(side * (back - _rng.randf_range(2.0, 6.0)), low, middle + (_rng.randf() - 0.5) * (long - deck * 13.0 - 6.0), side * PI * 0.5), CLOTHES[_rng.randi() % CLOTHES.size()])
			if number % 3 == 1:
				# A funnel, as on a ship, with its stripe.
				var top := at(side * 96.0, up + 4.4 + decks * 11.4, middle) * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3.ZERO)
				_put("funnel", _sized(top, Vector3(9.0, 20.0, 12.0)), GAY[0])
				_put("funnel", _sized(top * Transform3D(Basis(), Vector3(0, 13.0, 0)), Vector3(9.05, 4.0, 12.05)), Color.WHITE)
				_put("funnel", _sized(top * Transform3D(Basis(), Vector3(0, 20.0, 0)), Vector3(8.0, 3.0, 11.0)), Color("23406b"))
			# Shops: a bright band, and awnings over the promenade.
			_put("glow", _sized(at(side * 63.9, up + 0.4, middle), Vector3(0.6, 3.0, long - 6.0)), Color("c9a878"))
			var awnings := int(long / 13.0)
			for i in awnings:
				_put("box", _sized(at(side * 61.2, up + 3.7, here + (i + 0.5) * long / awnings), Vector3(5.6, 0.5, long / awnings - 2.0)), GAY[(i + number) % GAY.size()])
			if number % 2 == 0:
				# Lifeboats hang from the first deck.
				for i in int(long / 19.0):
					_put("boat", at(side * 60.5, up + 10.2, here + 10.0 + i * 19.0), Color("f07a2c"))
			_take(side * 90.0, middle, Vector2(32.0, long * 0.5))
			here += long + _rng.randf_range(8.0, 14.0)
			number += 1
		var along := z.x + 8.0
		while along < z.y - 8.0:
			# Passengers stand at the rail to watch.
			for row in 2:
				_put("person", at(side * (40.4 + row * 1.5), up, along + _rng.randf_range(-0.5, 0.5), side * PI * 0.5 + _rng.randf_range(-0.4, 0.4)), CLOTHES[_rng.randi() % CLOTHES.size()])
			if _rng.randf() < 0.3:
				_put("person", at(side * _rng.randf_range(48.0, 59.0), up, along, _rng.randf() * TAU), CLOTHES[_rng.randi() % CLOTHES.size()])
			along += _rng.randf_range(1.2, 2.6)
		_put("box", _sized(at(side * 39.3, up + 1.0, (z.x + z.y) * 0.5), Vector3(0.2, 0.2, z.y - z.x)), Color.WHITE)
		for i in int((z.y - z.x) / 46.0):
			_put("palm", at(side * 52.0, up, z.x + 20.0 + i * 46.0, _rng.randf() * TAU), Color.WHITE)
	# Bridges from one side of the street to the other.
	for here: float in [-1600.0, -620.0, 700.0]:
		_put("block", _sized(at(0.0, 34.0, here), Vector3(148.0, 7.6, 14.0)), HULL[0])
		_put("box", _sized(at(0.0, 33.0, here), Vector3(148.0, 1.4, 17.0)), GAY[0])
		_put("box", _sized(at(0.0, 41.6, here), Vector3(148.0, 1.0, 16.0)), Color("fbf8f0"))


## The spot this far along the lap (a share of it) and to the side of the road, on the flat floor.
func _beside(along: float, side: float) -> Vector3:
	return flat(layout.on_road(along, 0.0) * Vector3(side, 0.0, 0.0))


func _add_park() -> void:
	_add_theater(_beside(3117.0, 175.0))
	_add_playground(_beside(2660.0, -150.0))
	_add_pond(_beside(2036.0, 190.0))
	_add_pond(_beside(3699.0, -190.0))
	_add_pools(_beside(4904.0, -230.0))


## The open-air movie theater: a screen, and rows of people in front of it.
func _add_theater(spot: Vector3) -> void:
	var x := spot.x
	var z := spot.z
	_take(x, z + 55.0, Vector2(95.0, 145.0))
	_disc(x, z + 60.0, 118.0, -FLOOR + 0.5, LAWN[1])
	# The screen looks back along the road, so that whoever comes sees the film.
	var place := at(x, 0.0, z - 62.0)
	_put("box", _sized(place * Transform3D(Basis(), Vector3(0, -FLOOR, -5.0)), Vector3(138.0, 74.0 + FLOOR, 8.0)), Color("26344c"))
	for side: float in [-1.0, 1.0]:
		_put("block", _sized(place * Transform3D(Basis(), Vector3(side * 76.0, -FLOOR, -4.0)), Vector3(16.0, 84.0, 18.0)), HULL[0])
	var p: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-64, 10), Vector2(64, 10), Vector2(64, 70), Vector2(-64, 70)]:
		p.append(place * Vector3(corner.x, corner.y, -0.8))
	_face(p, place.basis.z, Color.BLACK, 0.8, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	for i in 3:
		_ring(x, z - 62.0, Vector2(62.0 + i * 36.0, -4.0 + i * 5.0), Vector2(94.0 + i * 36.0, i * 5.0), Color("7d5a55"), 0.7, Vector2(PI - 0.62, PI + 0.62))
		_ring(x, z - 62.0, Vector2(94.0 + i * 36.0, i * 5.0), Vector2(98.0 + i * 36.0, i * 5.0 + 0.6), PATH, 1.0, Vector2(PI - 0.62, PI + 0.62))
	_ring(x, z - 62.0, Vector2(170.0, 10.6), Vector2(170.2, -FLOOR), HULL[1], 1.0, Vector2(PI - 0.62, PI + 0.62))


## Swings, trampolines, slides and a tower to climb, all in use.
func _add_playground(spot: Vector3) -> void:
	var x := spot.x
	var z := spot.z
	var y := -FLOOR + 1.1
	_take(x, z, Vector2(80.0, 130.0))
	_disc(x, z, 92.0, -FLOOR + 0.5, LAWN[0])
	_disc(x, z, 66.0, y, Color("e7c98c"), 1.0, 0.12)
	for i in 8:
		# A frame with four swings each.
		var place := at(x + (18.0 if i % 2 == 0 else 38.0), y, z - 52.0 + i * 14.0)
		_put("box", _sized(place * Transform3D(Basis(), Vector3(0, 4.0, 0)), Vector3(9.4, 0.25, 0.25)), GAY[i % 5])
		for end: float in [-4.6, 4.6]:
			for lean: float in [-0.3, 0.3]:
				_put("box", _sized(place * Transform3D(Basis(Vector3.RIGHT, lean), Vector3(end, 0, lean * 4.2)), Vector3(0.24, 4.2, 0.24)), GAY[i % 5])
		for k in 4:
			_put("swing", place * Transform3D(Basis(), Vector3(-3.3 + k * 2.2, 3.95, 0)), CLOTHES[_rng.randi() % CLOTHES.size()])
	for i in 9:
		# Trampolines.
		var here := Vector2(x - 20.0 + (i % 3) * 11.0, z + 18.0 + floorf(i / 3.0) * 11.0)
		_ring(here.x, here.y, Vector2(3.6, y + 1.0), Vector2(4.4, y + 1.0), GAY[i % 5])
		_ring(here.x, here.y, Vector2(4.4, y + 1.0), Vector2(4.6, y), GAY[i % 5])
		_ring(here.x, here.y, Vector2(0.0, y + 0.95), Vector2(3.6, y + 0.95), Color("2b3040"))
		for k in 3:
			_put("kid", at(here.x + cos(k * 2.1) * 1.8, y + 1.0, here.y + sin(k * 2.1) * 1.8, _rng.randf() * TAU), CLOTHES[_rng.randi() % CLOTHES.size()])
	# The tower: three floors, a pointed roof, and a slide from each floor.
	var tower := at(x - 22.0, y, z - 24.0)
	for level in 4:
		_put("box", _sized(tower * Transform3D(Basis(), Vector3(0, level * 6.0, 0)), Vector3(12.0 - level, 0.6, 12.0 - level)), GAY[level])
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_put("box", _sized(tower * Transform3D(Basis(), Vector3(corner.x * (5.4 - level * 0.5), level * 6.0, corner.y * (5.4 - level * 0.5))), Vector3(0.7, 6.0, 0.7)), Color("f7f3ea"))
		if level > 0:
			var way := Basis(Vector3.UP, level * 1.9)
			var long := level * 11.0
			var fall := atan2(level * 6.0, long)
			_put("box", _sized(tower * Transform3D(way, way * Vector3(0, level * 6.0, -5.0)) * Transform3D(Basis(Vector3.RIGHT, -fall), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, -Vector2(long, level * 6.0).length() * 0.5)), Vector3(2.4, 0.4, Vector2(long, level * 6.0).length())), GAY[level + 1])
			for k in 3:
				_put("kid", tower * Transform3D(Basis(Vector3.UP, k * 2.0), Vector3(-2.5 + k * 2.5, level * 6.0 + 0.6, 1.5)), CLOTHES[_rng.randi() % CLOTHES.size()])
	_put("umbrella", _sized(tower * Transform3D(Basis(), Vector3(0, 14.0, 0)), Vector3(4.6, 3.6, 4.6)), GAY[0])
	for i in 70:
		var a := _rng.randf() * TAU
		var far := sqrt(_rng.randf()) * 60.0
		_put("kid" if i < 50 else "person", at(x + sin(a) * far, y, z - cos(a) * far, _rng.randf() * TAU), CLOTHES[_rng.randi() % CLOTHES.size()])


func _add_pond(spot: Vector3) -> void:
	if not _is_free(spot.x, spot.z, Vector2(95.0, 95.0)):
		return
	_take(spot.x, spot.z, Vector2(100.0, 100.0))
	_disc(spot.x, spot.z, 108.0, -FLOOR + 0.5, LAWN[1], 1.0, 0.05)
	_disc(spot.x, spot.z, 82.0, -FLOOR + 1.0, PATH, 1.0, 0.14)
	_disc(spot.x, spot.z, 74.0, -FLOOR + 1.4, Color("3f93b8"), 0.75, 0.14)
	for i in 16:
		var a := TAU * i / 16.0 + _rng.randf_range(-0.1, 0.1)
		_put(["round_tree", "tall_tree", "kenney_oak"][i % 3], at(spot.x + sin(a) * 100.0, -FLOOR, spot.z - cos(a) * 100.0, a) * Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.45, 0.65)), Vector3.ZERO))


## Pools in a wooden deck, with chairs, umbrellas and palms.
func _add_pools(spot: Vector3) -> void:
	var x := spot.x
	var z := spot.z
	_take(x, z, Vector2(130.0, 130.0))
	_disc(x, z, 135.0, -FLOOR + 0.8, WOOD, 0.5)
	for pool: Array in [[-50.0, -20.0, 46.0], [42.0, 38.0, 34.0], [46.0, -58.0, 26.0], [-30.0, 74.0, 20.0]]:
		_disc(x + pool[0], z + pool[1], pool[2] + 3.0, -FLOOR + 1.3, Color("f7f3ea"), 1.0, 0.12)
		_disc(x + pool[0], z + pool[1], pool[2], -FLOOR + 1.6, POOL, 0.75, 0.12)
		var count := int(pool[2] * 1.3)
		for i in count:
			var a := TAU * i / count
			var far: float = pool[2] + 10.0 + (i % 2) * 5.0
			var here := Vector2(x + pool[0] + sin(a) * far, z + pool[1] - cos(a) * far)
			_put("chair", at(here.x, -FLOOR + 0.8, here.y, -a), GAY[i % GAY.size()])
			if i % 4 == 0:
				_put("umbrella", at(here.x, -FLOOR + 0.8, here.y), GAY[(i / 4) % GAY.size()])
			if i % 9 == 0:
				_put("palm", at(here.x + 4.0, -FLOOR + 0.8, here.y, a))
			if i % 3 == 0:
				_put("person", at(here.x + 2.0, -FLOOR + 0.8, here.y + 2.0, a), CLOTHES[i % CLOTHES.size()])


## A baseball field with stands round it, open behind the outfield, where the scoreboard is.
func _add_ballpark(x: float, z: float, size: float) -> void:
	if not _is_free(x, z, Vector2(170.0, 170.0) * size):
		return
	_take(x, z, Vector2(200.0, 200.0) * size)
	var y := -FLOOR + 0.6
	var far := 112.0 * size
	# The grass is mown in rings.
	for i in 7:
		_ring(x, z, Vector2(far * i / 7.0, y), Vector2(far * (i + 1) / 7.0, y), LAWN[i % 2])
	_ring(x, z, Vector2(far, y), Vector2(far + 7.0, y), Color("b57a4a"))
	# Home is at the near end, and the diamond opens along the drum.
	var home := z + 74.0 * size
	_disc(x, home - 26.0 * size, 38.0 * size, y + 0.4, Color("b8794a"))
	var side := 21.0 * size
	var middle := home - 27.0 * size
	var grass: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		grass.append(_spot(x + corner.x * side * 0.86, y + 0.8, middle + corner.y * side * 0.86))
		_put("box", _sized(at(x + corner.x * side * 1.08, y + 0.6, middle + corner.y * side * 1.08, PI / 4.0), Vector3(2.6, 0.6, 2.6)), Color.WHITE)
		_put("person", at(x + corner.x * side * 1.2, y + 0.4, middle + corner.y * side * 1.2), Color("e7ebf0"))
	_face(grass, at(x, 0.0, 0.0).basis.y, LAWN[1].srgb_to_linear(), 1.0, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	_disc(x, middle, 3.4 * size, y + 1.1, Color("b8794a"))
	for way: float in [-1.0, 1.0]:
		var long := 105.0 * size
		_put("box", _sized(at(x + way * long * 0.36, y + 0.5, home - long * 0.36, -way * PI / 4.0), Vector3(0.9, 0.5, long)), Color.WHITE)
	# Two decks of stands, the wall behind them and a roof.
	var open := Vector2(0.52, TAU - 0.52)
	var edge := far + 7.0
	_ring(x, z, Vector2(edge, y), Vector2(edge, y + 4.0), Color("23406b"), 1.0)
	_ring(x, z, Vector2(edge, y + 4.0), Vector2(edge + 32.0 * size, y + 18.0), Color("4a5f82"), 0.7, open)
	_ring(x, z, Vector2(edge + 32.0 * size, y + 18.0), Vector2(edge + 32.0 * size, y + 25.0), HULL[0], 1.0, open)
	_ring(x, z, Vector2(edge + 30.0 * size, y + 25.0), Vector2(edge + 58.0 * size, y + 44.0), Color("4a5f82"), 0.7, open)
	_ring(x, z, Vector2(edge + 38.0 * size, y + 56.0), Vector2(edge + 64.0 * size, y + 52.0), Color("f7f3ea"), 1.0, open)
	_ring(x, z, Vector2(edge + 62.0 * size, y + 52.0), Vector2(edge + 62.0 * size, -FLOOR), HULL[0], 0.9, open)
	for i in 6:
		var a := lerpf(open.x + 0.1, open.y - 0.1, i / 5.0)
		var place := at(x + sin(a) * (edge + 66.0 * size), -FLOOR, z - cos(a) * (edge + 66.0 * size), -a)
		_put("box", _sized(place, Vector3(3.0, 88.0, 3.0)), Color("d9dde4"))
		_put("glow", _sized(place * Transform3D(Basis(), Vector3(0, 84.0, 0)), Vector3(26.0, 12.0, 2.0)), Color("fff3d0"))
	var board := at(x, -FLOOR, z - (edge + 26.0 * size))
	_put("box", _sized(board, Vector3(92.0 * size, 52.0, 6.0)), Color("1f2c44"))
	var p: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-42, 18), Vector2(42, 18), Vector2(42, 49), Vector2(-42, 49)]:
		p.append(board * Vector3(corner.x * size, corner.y, 3.4))
	_face(p, board.basis.z, Color.BLACK, 0.8, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])


## Everything else: blocks of houses, gardens and pools, in squares with streets between them.
func _add_lots() -> void:
	var columns := int(round_it / LOT)
	var rows := int((to_z - from_z) / LOT)
	for row in rows:
		for column in columns:
			var x := (column + 0.5) * round_it / columns
			var z := from_z + (row + 0.5) * LOT
			if _is_free(x, z, Vector2(50.0, 50.0)):
				_fill(x, z, 54.0)
				continue
			for part: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				if _is_free(x + part.x * 28.0, z + part.y * 28.0, Vector2(20.0, 20.0)):
					_fill(x + part.x * 28.0, z + part.y * 28.0, 25.0)


func _fill(x: float, z: float, half: float) -> void:
	_take(x, z, Vector2.ONE * (half - 6.0))
	var here := _town(x, z)
	var span := Vector2(x - half, x + half)
	var along := Vector2(z - half, z + half)
	var y := -FLOOR + 0.7
	if here < GARDENS:
		var lake := half > 40.0 and _rng.randf() < 0.09
		if lake:
			_disc(x, z, half - 5.0, y - 0.3, PATH, 1.0, 0.14)
			_disc(x, z, half - 9.0, y, Color("3f93b8"), 0.75, 0.14)
		elif half > 40.0:
			# Some rows of squares have a path that goes on from one to the next.
			var wide := round_it / int(round_it / LOT) * 0.5
			if int(x / (wide * 2.0)) % 5 == 2:
				_patch(Vector2(x - 2.5, x + 2.5), Vector2(z - LOT * 0.5, z + LOT * 0.5), y - 0.3, PATH, 1.0, 0.4)
			if int((z - from_z) / LOT) % 6 == 3:
				_patch(Vector2(x - wide, x + wide), Vector2(z - 2.5, z + 2.5), y - 0.2, PATH, 1.0, 0.5)
		# Woods, and open lawns between them.
		var thick := clampf(_noise.get_noise_3d(x * 2.6, 900.0, z * 2.6) * 2.2 + 0.55, 0.08, 1.3)
		for i in int(half * half / 190.0 * thick):
			var spot := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * (half + 8.0 if half > 40.0 else half - 6.0)
			if lake and spot.length() < half * 1.2 or absf(spot.x) < 6.0 or absf(spot.y) < 6.0:
				continue
			_put(["round_tree", "tall_tree", "kenney_oak", "round_tree", "cone_tree"][_rng.randi() % 5], at(x + spot.x, -FLOOR, z + spot.y, _rng.randf() * TAU) * Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.34, 0.7)), Vector3.ZERO), Color.from_hsv(0.0, 0.0, _rng.randf_range(0.85, 1.35)))
		return
	if here < HOUSES:
		_leisure(x, z, half)
		return
	_patch(span, along, y, Color("cfc8b8"), 1.0, 0.9)
	var hull := HULL[_rng.randi() % HULL.size()]
	var high := _rng.randf_range(16.0, 46.0) * (1.0 + maxf(here, 0.0) * 1.6)
	if half < 40.0:
		_house(x, z, y, Vector3(half * 1.6, minf(high, 34.0), half * 1.6), hull)
		return
	match _rng.randi() % 4:
		0:
			# A terrace: every few decks it steps back.
			for i in 3:
				_house(x, z, y + high * 0.45 * i, Vector3(92.0 - i * 26.0, high * 0.45, 92.0 - i * 22.0), hull)
		1:
			for side: float in [-1.0, 1.0]:
				_house(x + side * 32.0, z, y, Vector3(28.0, high * (1.0 if side > 0.0 else 0.7), 94.0), hull)
			_patch(Vector2(x - 15.0, x + 15.0), Vector2(z - 44.0, z + 44.0), y + 0.4, LAWN[1], 1.0, 0.4)
		2:
			for i in 4:
				_house(x + (24.0 if i % 2 == 0 else -24.0), z + (24.0 if i < 2 else -24.0), y, Vector3(38.0, high * _rng.randf_range(0.6, 1.3), 38.0), HULL[_rng.randi() % HULL.size()])
		3:
			_house(x, z, y, Vector3(88.0, 12.0, 88.0), hull)
			_house(x, z, y + 12.0, Vector3(34.0, high * 2.0, 34.0), hull)


## A square for games: a pool in a wooden deck, courts, or trees round a fountain.
func _leisure(x: float, z: float, half: float) -> void:
	var span := Vector2(x - half, x + half)
	var along := Vector2(z - half, z + half)
	var y := -FLOOR + 0.7
	var what := _rng.randf()
	if what < 0.4:
		_patch(span, along, y, WOOD, 0.5, 0.9)
		var off := Vector2(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.14, 0.14)) * half
		var far := half * _rng.randf_range(0.42, 0.62)
		_disc(x + off.x, z + off.y, far + 3.0, y + 0.5, Color("f7f3ea"), 1.0, 0.16)
		_disc(x + off.x, z + off.y, far, y + 0.8, POOL, 0.75, 0.16)
		for i in 14:
			var turn := TAU * i / 14.0
			_put("palm" if i % 4 == 0 else "umbrella", at(x + sin(turn) * half * 0.86, y, z - cos(turn) * half * 0.86, turn), Color.WHITE if i % 4 == 0 else GAY[i % GAY.size()])
	elif what < 0.7:
		_patch(span, along, y, LAWN[2], 1.0, 0.9)
		var tone := [Color("3f7fa8"), Color("c4694a"), Color("3f9a7c")][_rng.randi() % 3] as Color
		var count := 2 if half > 40.0 else 1
		for i in count:
			for k in count:
				var on := Vector2(x + (i - (count - 1) * 0.5) * 50.0, z + (k - (count - 1) * 0.5) * 50.0)
				_patch(Vector2(on.x - 20.0, on.x + 20.0), Vector2(on.y - 21.0, on.y + 21.0), y + 0.3, tone, 1.0, 0.3)
				for line: float in [-16.0, 16.0]:
					_patch(Vector2(on.x + line - 0.5, on.x + line + 0.5), Vector2(on.y - 18.0, on.y + 18.0), y + 0.6, Color.WHITE, 1.0, 0.0)
					_patch(Vector2(on.x - 16.0, on.x + 16.0), Vector2(on.y + line * 1.1 - 0.5, on.y + line * 1.1 + 0.5), y + 0.6, Color.WHITE, 1.0, 0.0)
				_put("box", _sized(at(on.x, y + 0.3, on.y), Vector3(34.0, 1.6, 0.4)), Color.WHITE)
	else:
		_patch(span, along, y, Color("e2d6bd"), 1.0, 0.9)
		_disc(x, z, half * 0.32, y + 0.6, Color("f7f3ea"))
		_disc(x, z, half * 0.27, y + 0.9, POOL, 0.75)
		for i in 18:
			var turn := TAU * i / 18.0
			_put("round_tree", at(x + sin(turn) * half * 0.78, y, z - cos(turn) * half * 0.78, turn) * Transform3D(Basis.from_scale(Vector3.ONE * 0.36), Vector3.ZERO))


## The lamps along the middle line, and the spokes that hold them.
func _add_lamps() -> void:
	var z := from_z + 200.0
	while z < to_z - 200.0:
		var place := Transform3D(Basis(), Vector3(0.0, radius, z))
		for i in 6:
			var way := Basis(Vector3.BACK, TAU * i / 6.0)
			_put("glow", _sized(place * Transform3D(way, way * Vector3(0, -15.0, 0)), Vector3(15.0, 2.0, 170.0)), Color("b8a588"))
		for end: float in [-92.0, 92.0]:
			for i in 6:
				var way := Basis(Vector3.BACK, TAU * i / 6.0)
				_put("box", _sized(place * Transform3D(way, way * Vector3(0, -22.0, 0) + Vector3(0, 0, end)), Vector3(26.0, 8.0, 7.0)), Color("f3efe6"))
		z += 200.0
	# The beams that the road goes round are where it needs them. Two more stand with each.
	var beams := layout.beams()
	for beam in beams:
		for i in 3:
			_beam(beam.x * radius + round_it * i / 3.0, beam.y, i > 0)
	for wheel in 5:
		var here := lerpf(from_z, to_z, (wheel + 0.5) / 5.0)
		if beams.any(func(beam: Vector3) -> bool: return absf(beam.y - here) < 1100.0):
			continue
		for i in 3:
			_beam(round_it * (i + 0.17 * wheel) / 3.0, here, true)


## One of the beams that hold the lamps, from the floor to the middle. Its foot stands where there
## is room for it, near where it should, unless it has to be just there.
func _beam(x: float, z: float, may_move: bool) -> void:
	for try in 24:
		var there := x + (try / 2) * 24.0 * (1.0 if try % 2 == 0 else -1.0)
		if may_move and (_away[_squares(there, z, Vector2.ZERO)[0]] < 88.0 or _in_the_way(_spot(there, 0.0, z), _spot(there, radius, z), 85.0)):
			continue
		_put("block", _sized(at(there, -FLOOR, z), Vector3(18.0, radius + FLOOR - 20.0, 26.0)), HULL[2])
		for edge: float in [-10.5, 10.5]:
			_put("box", _sized(at(there, -FLOOR, z) * Transform3D(Basis(), Vector3(edge, 0, 0)), Vector3(4.0, radius + FLOOR - 16.0, 30.0)), Color("f7f3ea"))
		_house(there, z, -FLOOR, Vector3(56.0, 20.0, 60.0), HULL[2])
		_take(there, z, Vector2(36.0, 38.0))
		return


## Whether the road comes nearer than this to a straight line. `but` is a stretch of road (as
## numbers in _road) that doesn't count.
func _in_the_way(from: Vector3, to: Vector3, near: float, but := Vector2i(-1, -1)) -> bool:
	for i in _road.size():
		if i >= but.x and i <= but.y:
			continue
		var place := _spot(_road[i].x, _road[i].y, _road[i].z)
		if Geometry3D.get_closest_point_to_segment(place, from, to).distance_squared_to(place) < near * near:
			return true
	return false


## A straight bar from one place to another.
func _bar(from: Vector3, to: Vector3, wide: float, deep: float, color: Color) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	_put("bar", Transform3D(Basis(x * wide, to - from, x.cross(y) * deep), from), color)


## Holds the road where it leaves the floor: pillars on the way up and down, and arms from the
## beam or the lamps where it goes round those.
func _hold_road() -> void:
	var beams := layout.beams()
	var number := 0
	for i in layout.pieces.size():
		if not layout.pieces[i].get("true_lean", false) and not layout.pieces[i].get("rise", 0.0):
			number += 1 if absf(layout.pieces[i].get("turn", 0.0)) > 300.0 else 0
			continue
		var goes_round := absf(layout.pieces[i].get("turn", 0.0)) > 300.0
		# The road only rolls over right after the climb and before the way down: pillars reach that.
		var held: bool = goes_round or layout.pieces[i].get("true_lean", false) and flat(layout.point(layout.piece_start[i] + layout.piece_length[i] * 0.5, 0.0, 0.0)).y > radius * 0.5
		var count := maxi(roundi(layout.piece_length[i] / APART), 1)
		for k in count:
			var s := layout.piece_start[i] + layout.piece_length[i] * (k + 0.5) / count
			var road := layout.frame_at(s)
			var spot := flat(road.origin)
			var own := Vector2i(roundi(s / _step) - 14, roundi(s / _step) + 14)
			if not held:
				if spot.y > BRIDGE + 4.0 and not _in_the_way(road * Vector3(0.0, -80.0, 0.0), _spot(spot.x, -FLOOR, spot.z), 60.0, own):
					for side: float in [-1.0, 1.0]:
						_bar(_spot(spot.x + side * 15.0, -FLOOR, spot.z), road * Vector3(side * 11.0, -GIRDER + 0.5, 0.0), 7.0, 10.0, HULL[0])
					_put("block", _sized(at(spot.x, -FLOOR, spot.z), Vector3(48.0, 5.0, 24.0)), HULL[2])
				continue
			# From the beam at the road's height, or from the row of lamps.
			var to := Vector3(0.0, radius, spot.z)
			if goes_round:
				to = _spot(beams[number].x * radius, spot.y, beams[number].y)
			elif road.basis.y.dot((to - road.origin).normalized()) < 0.6:
				continue
			for side: float in [-1.0, 1.0]:
				var top := road * Vector3(side * PAST_EDGE, 6.0, 0.0)
				var low := road * Vector3(side * PAST_EDGE, -GIRDER - 2.0, 0.0)
				if not _in_the_way(to, top, 50.0, own):
					_bar(to, top, 3.0, 4.0, HULL[0])
				_bar(top, low, 4.0, 6.0, HULL[0])
				_bar(low, road * Vector3(0.0, -GIRDER - 1.0, 0.0), 4.0, 6.0, HULL[0])
		number += 1 if goes_round else 0


## The far end of the drum: decks all round, and a great window to the stars in the middle. The
## other end is the bow, see LinerHalls.
func _add_ends() -> void:
	for end: float in [-1.0]:
		var z := from_z
		var steps := [radius + FLOOR, radius * 0.84, radius * 0.7, radius * 0.56, radius * 0.45]
		var tones := [HULL[0], HULL[1], HULL[2], HULL[0]]
		for i in 4:
			var deep := z + end * i * 34.0
			_end_ring(steps[i], steps[i + 1], deep, deep, tones[i], 0.9, end)
			_end_ring(steps[i + 1], steps[i + 1], deep, deep + end * 34.0, Color("2aa6a0"), 1.0, end)
		_end_ring(steps[4], 0.0, z + end * 136.0, z + end * 136.0, Color.BLACK, 0.35, end)
		for i in 12:
			var way := Basis(Vector3.BACK, TAU * i / 12.0)
			_put("box", _sized(Transform3D(way, Vector3(0, radius, z + end * 134.0)), Vector3(7.0, steps[4], 5.0)), Color("f3efe6"))


func _end_ring(out: float, inner: float, z: float, to: float, color: Color, kind: float, end: float) -> void:
	var tone := color.srgb_to_linear()
	for i in 72:
		var p: Array[Vector3] = []
		var on: Array[Vector2] = []
		for corner: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a := TAU * corner.x / 72.0
			var far := lerpf(out, inner, corner.y)
			p.append(Vector3(sin(a) * far, radius - cos(a) * far, lerpf(z, to, corner.y)))
			on.append(Vector2(a * out, out - far) if kind > 0.6 else Vector2(p[-1].x, p[-1].y))
		var normal := Vector3(0, 0, -end) if z == to else -Vector3(sin(TAU * (i + 0.5) / 72.0), -cos(TAU * (i + 0.5) / 72.0), 0.0)
		_face(p, normal, tone, kind, on)
