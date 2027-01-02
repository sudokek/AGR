class_name MotherTree
extends FarThing
## What the weather "Scarlet morning" puts up: the mother tree, a tree as high as a mountain. It
## stands past the far end of the lap with the sun behind its crown, and the light comes through its
## red leaves. Her daughter stands past the other end, so that one of them is ahead on most of a lap.
## Only to look at.

const PAINT := preload("res://shaders/mother_tree.gdshader")
## How far it stands past the end of the lap that is nearest to it (m).
const AWAY := 7600.0
## How high the top of its crown is, and how wide the crown is, from the middle (m).
const HIGH := 10200.0
const WIDE := 6700.0
## The trunk: how high each ring of it is, how thick there, and how far it leans to the side and
## back (m).
const TRUNK: Array[Vector4] = [Vector4(-700, 2300, 0, 0), Vector4(300, 1500, 0, 0), Vector4(1000, 1020, 60, 0), Vector4(2000, 740, 150, 50), Vector4(3200, 600, 120, 90), Vector4(4400, 560, -90, 60), Vector4(5500, 420, -250, 0), Vector4(6700, 280, -190, -60), Vector4(8200, 120, 50, -90)]
const SIDES := 14
## Its limbs: where each leaves the trunk (m up), which way (degrees), how far out it ends, how high
## there, and how thick it begins (m).
const LIMBS: Array[Array] = [
	[3000, 2, 5400, 4700, 300], [3600, 183, 5600, 5600, 340], [3900, 95, 3900, 6300, 270], [4200, 268, 4000, 6200, 270],
	[4500, 38, 4500, 7000, 260], [4700, 145, 4300, 7200, 260], [4900, 318, 4200, 7200, 240], [5000, 218, 4200, 7300, 240],
	[5600, 75, 2700, 8200, 190], [5800, 170, 2300, 8500, 190], [5900, 350, 2300, 8600, 190],
]
## The crown, in rings from its edge to its top: how far out each is as a share of its width, how high
## as a share of the tree, how many clouds of leaves it has, and how large those are (m).
const RINGS: Array[Vector4] = [Vector4(0.95, 0.54, 17, 760), Vector4(0.8, 0.64, 17, 900), Vector4(0.6, 0.75, 15, 980), Vector4(0.38, 0.85, 11, 980), Vector4(0.14, 0.93, 6, 900), Vector4(0.68, 0.57, 12, 680), Vector4(0.44, 0.67, 9, 700)]
## Clouds of leaves that hang lower, each at the end of a limb: which way, how far out, how high, how large.
const LOWER: Array[Vector4] = [Vector4(2, 5500, 4700, 900), Vector4(10, 4700, 4500, 640), Vector4(-6, 6300, 4950, 620), Vector4(183, 5700, 5600, 820), Vector4(190, 6700, 5700, 560)]
## How flat a cloud of leaves is over its middle and under it, and how flat the crown is from front to
## back, so that it does not hang over those who look at it.
const FLAT := Vector2(0.62, 0.3)
const SHALLOW := 0.55
## Her daughter at the other end of the lap, in full morning light: how large she is next to the mother
## tree, and how far she is turned round, so that they don't look the same (degrees).
const DAUGHTER := 0.85
const TURNED := 205.0
## The red leaves that drift over the lap: how many, and how large they are (m), as they come from a
## tree of that size. None is in a tunnel.
const LEAVES := 220
const LEAF := preload("res://shaders/red_leaves.gdshader")
## The forest at the end of the land, all round: how many trees in each of its two rows.
const FOREST := preload("res://shaders/far_forest.gdshader")
const ROW := 150
## How much the lanterns of the forest shine. At full light they are white spots in such a bright day.
const LAMPS := 0.5

var _paint := ShaderMaterial.new()
var _trees: Array[MeshInstance3D] = []
var _leaf := ShaderMaterial.new()
var _forest := ShaderMaterial.new()
var _leaves: MultiMeshInstance3D
var _woods: MeshInstance3D
## What the land and all on it is painted with.
var _land: Array[ShaderMaterial] = []
## A round ball of 80 faces, which every cloud of leaves is made of: its points, and three for each face.
var _ball := PackedVector3Array()
var _faces := PackedInt32Array()
## How much of the sky is over the camera, 0 in a tunnel.
var _open := 1.0


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	_paint.shader = PAINT
	_paint.set_shader_parameter("sun", sun)
	var tree := _tree()
	for size: float in [1.0, DAUGHTER]:
		var node := add_far(tree, _paint, 0)
		node.position = _place(lap, sun if size == 1.0 else -sun)
		if size < 1.0:
			node.basis = Basis(Vector3.UP, deg_to_rad(TURNED)).scaled(Vector3.ONE * size)
		_trees.append(node)
	_forest.shader = FOREST
	_woods = add_far(_far_forest(), _forest, 0)
	_add_leaves(sun)
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		_land.append_array(land.paints())


func begin() -> void:
	_open = 1.0
	_leaf.set_shader_parameter("open", _open)
	_leaves.visible = true


func _process(delta: float) -> void:
	# The ship that Weather follows, as a replay and the track editor have none of their own.
	var ship := weather._ship
	var goal := 0.0 if ship.layout.piece_at(ship.s).get("tunnel", false) else 1.0
	if _open != goal:
		_open = move_toward(_open, goal, delta * 4.0)
		_leaf.set_shader_parameter("open", _open)
		_leaves.visible = _open > 0.0


func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_woods.visible = there > 0.02
	for tree in _trees:
		tree.visible = there > 0.02
	for paint: ShaderMaterial in [_paint, _forest]:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)
		paint.set_shader_parameter("sky_top", sky.sky_top_color)
		paint.set_shader_parameter("sky_low", sky.sky_horizon_color)
		paint.set_shader_parameter("curve", sky.sky_curve)
	for paint in _land:
		paint.set_shader_parameter("lamps", lerpf(1.0, LAMPS, there))


func _add_leaves(sun: Vector3) -> void:
	_leaf.shader = LEAF
	_leaf.set_shader_parameter("sun", sun)
	# Folded along its middle, so that its two halves are never equally light.
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for spot: Vector3 in [Vector3(0, 0, -1), Vector3(0.52 * side, 0.26, 0.12), Vector3(0, 0, 1)]:
			to.set_normal(Vector3(-0.45 * side, 0.9, 0.0).normalized())
			to.add_vertex(spot)
	var places: Array[Transform3D] = []
	places.resize(LEAVES)
	places.fill(Transform3D())
	_leaves = MultiMeshInstance3D.new()
	ToCard.place(_leaves, to.commit(), places)
	_leaves.material_override = _leaf
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaves.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(_leaves)


## Two rows of trees round the camera, far off, only as flat shapes: each a trunk and a few plates of
## leaves, as those beside the road. COLOR.r: 1 for the nearer row, g: how high it is there.
func _far_forest() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for near in 2:
		var away := 7600.0 - 700.0 * near
		for i in ROW:
			var turn := 360.0 * (i + rng.randf_range(-0.9, 0.9)) / ROW
			var way := way_to(turn)
			var side := way.cross(Vector3.UP)
			# They stand in groves, high in the middle and low at the edges.
			var grove := 0.5 + 0.3 * sin(deg_to_rad(turn * 7.0) + near * 2.0) + 0.2 * sin(deg_to_rad(turn * 17.0) + near)
			var tall := lerpf(420.0, 1150.0, grove) * rng.randf_range(0.6, 1.25) * (0.8 if near else 1.25)
			var thick := tall * rng.randf_range(0.045, 0.08)
			var flat := func(points: Array[Vector2]) -> void:
				for k in points.size() - 2:
					for spot: Vector2 in [points[0], points[k + 1], points[k + 2]]:
						to.set_color(Color(near, clampf(spot.y / 1000.0, 0.0, 1.0), 0.0))
						to.add_vertex(way * away + side * spot.x + Vector3.UP * spot.y)
			flat.call([Vector2(-thick * 2.0, -50), Vector2(thick * 2.0, -50), Vector2(thick, tall * 0.35), Vector2(thick * 0.6, tall * 0.95), Vector2(-thick * 0.6, tall * 0.95), Vector2(-thick, tall * 0.35)] as Array[Vector2])
			for k in rng.randi_range(3, 5):
				var high := tall * (1.0 - 0.17 * k + rng.randf_range(-0.03, 0.03))
				var wide := tall * rng.randf_range(0.16, 0.3) * (1.0 + 0.12 * k)
				var off := 0.0 if k == 0 else wide * rng.randf_range(-0.8, 0.8)
				var thin := tall * rng.randf_range(0.03, 0.05)
				flat.call([Vector2(off - wide, high), Vector2(off - wide * 0.3, high - thin), Vector2(off + wide * 0.4, high - thin), Vector2(off + wide, high + thin * 0.3), Vector2(off + wide * 0.45, high + thin * 1.3), Vector2(off - wide * 0.4, high + thin * 1.5)] as Array[Vector2])
	return to.commit()


## Past the piece of road that is furthest that way.
static func _place(lap: TrackLayout, to: Vector3) -> Vector3:
	var way := (to * Vector3(1, 0, 1)).normalized()
	var last := lap.point(0.0, 0.0, 0.0)
	var low := last.y
	for i in int(lap.length / 50.0):
		var at := lap.point(i * 50.0, 0.0, 0.0)
		low = minf(low, at.y)
		if at.dot(way) > last.dot(way):
			last = at
	return Vector3(last.x, low, last.z) + way * AWAY


## All of it in one mesh of flat faces. COLOR.r: 1 for leaves, 0 for bark. g: how much light gets
## through. b: a little chance. a: how light it is there, less deep inside the crown.
func _tree() -> ArrayMesh:
	_make_ball()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := PackedVector3Array()
	var thick := PackedFloat32Array()
	for ring in TRUNK:
		middle.append(Vector3(ring.z, ring.x, ring.w))
		thick.append(ring.y)
	_tube(to, rng, middle, thick, SIDES, 0.3)
	for limb: Array in LIMBS:
		_limb(to, rng, limb)
	for ring in RINGS:
		for i in int(ring.z):
			var turn := TAU * (i + rng.randf_range(-0.3, 0.3)) / ring.z + ring.x * 9.0
			var out := WIDE * ring.x * rng.randf_range(0.86, 1.1)
			var at := Vector3(cos(turn) * out, HIGH * (ring.y + rng.randf_range(-0.05, 0.05)), sin(turn) * out * SHALLOW)
			_cloud(to, rng, at, ring.w * rng.randf_range(0.65, 1.3), smoothstep(0.1, 0.95, ring.x))
	for one in LOWER:
		var turn := deg_to_rad(one.x)
		_cloud(to, rng, Vector3(cos(turn) * one.y, one.z, sin(turn) * one.y), one.w, 1.0)
	return to.commit()


## A limb that leaves the trunk flat and bends up, with two thinner ones off it and leaves at the
## end of each.
func _limb(to: SurfaceTool, rng: RandomNumberGenerator, limb: Array) -> void:
	var way := Vector3(cos(deg_to_rad(limb[1])), 0.0, sin(deg_to_rad(limb[1])))
	var side := way.cross(Vector3.UP)
	var middle := PackedVector3Array()
	var thick := PackedFloat32Array()
	for k in 7:
		var t := k / 6.0
		var swing: float = sin(t * PI * 1.3) * limb[2] * (0.07 if int(limb[0]) % 200 else -0.07)
		middle.append(way * limb[2] * t + side * swing + Vector3.UP * lerpf(limb[0], limb[3], lerpf(t, t * t, 0.45)))
		thick.append(limb[4] * lerpf(1.0, 0.2, pow(t, 0.8)))
	_tube(to, rng, middle, thick, 6, 0.12)
	for k: int in [3, 4]:
		var from := middle[k]
		var turned := way.rotated(Vector3.UP, 0.75 if k == 3 else -0.8)
		var long: float = limb[2] * 0.42
		var twig := PackedVector3Array([from, from + turned * long * 0.5 + Vector3.UP * long * 0.22, from + turned * long + Vector3.UP * long * 0.4])
		_tube(to, rng, twig, PackedFloat32Array([thick[k] * 0.65, thick[k] * 0.45, thick[k] * 0.18]), 5, 0.1)


## A tube of flat faces along a line. `rough`: how uneven its sides are, as the roots of the trunk.
func _tube(to: SurfaceTool, rng: RandomNumberGenerator, middle: PackedVector3Array, thick: PackedFloat32Array, sides: int, rough: float) -> void:
	var out := PackedFloat32Array()
	for i in sides:
		out.append(1.0 + rough * (0.5 if i % 2 else -0.5) + rng.randf_range(-0.5, 0.5) * rough)
	var rows: Array[PackedVector3Array] = []
	for k in middle.size():
		var way := (middle[mini(k + 1, middle.size() - 1)] - middle[maxi(k - 1, 0)]).normalized()
		var across := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
		var other := way.cross(across)
		var row := PackedVector3Array()
		for i in sides:
			var turn := TAU * i / sides + k * 0.05
			row.append(middle[k] + (across * cos(turn) + other * sin(turn)) * thick[k] * out[i])
		rows.append(row)
	for k in rows.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var hue := Color(0.0, 0.0, rng.randf(), 1.0)
			_face(to, rows[k][i], rows[k + 1][i], rows[k + 1][j], hue, (middle[k] + middle[k + 1]) * 0.5)
			_face(to, rows[k][i], rows[k + 1][j], rows[k][j], hue, (middle[k] + middle[k + 1]) * 0.5)


## One cloud of leaves: a ball of flat faces, uneven and pressed flat, most of all from below.
## `edge`: how near to the edge of the crown it is, 0 to 1.
func _cloud(to: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, size: float, edge: float) -> void:
	var turned := Basis(Vector3.UP, rng.randf() * TAU)
	var chance := rng.randf()
	var lit := lerpf(0.45, 1.0, edge)
	var spots := PackedVector3Array()
	for spot in _ball:
		var out := turned * spot * size * rng.randf_range(0.82, 1.16)
		out.y *= FLAT.x if out.y > 0.0 else FLAT.y
		spots.append(at + out)
	for i in range(0, _faces.size(), 3):
		_face(to, spots[_faces[i]], spots[_faces[i + 1]], spots[_faces[i + 2]], Color(1.0, lit, clampf(chance * 0.5 + rng.randf() * 0.5, 0.0, 1.0), lit), at)


func _make_ball() -> void:
	var long := (1.0 + sqrt(5.0)) * 0.5
	var spots := PackedVector3Array()
	for one: Vector3 in [Vector3(-1, long, 0), Vector3(1, long, 0), Vector3(-1, -long, 0), Vector3(1, -long, 0), Vector3(0, -1, long), Vector3(0, 1, long), Vector3(0, -1, -long), Vector3(0, 1, -long), Vector3(long, 0, -1), Vector3(long, 0, 1), Vector3(-long, 0, -1), Vector3(-long, 0, 1)]:
		spots.append(one.normalized())
	var coarse: PackedInt32Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var fine := PackedInt32Array()
	var halves := {}
	for i in range(0, coarse.size(), 3):
		var mid := PackedInt32Array()
		for k in 3:
			var a := coarse[i + k]
			var b := coarse[i + (k + 1) % 3]
			var id := Vector2i(mini(a, b), maxi(a, b))
			if not halves.has(id):
				halves[id] = spots.size()
				spots.append((spots[a] + spots[b]).normalized())
			mid.append(halves[id])
		fine.append_array([coarse[i], mid[0], mid[2], coarse[i + 1], mid[1], mid[0], coarse[i + 2], mid[2], mid[1], mid[0], mid[1], mid[2]])
	_ball = spots
	_faces = fine


## One flat face that looks away from `inside`.
func _face(to: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hue: Color, inside: Vector3) -> void:
	var out := (b - a).cross(c - a).normalized()
	if out.dot((a + b + c) / 3.0 - inside) < 0.0:
		out = -out
	for spot: Vector3 in [a, b, c]:
		to.set_color(hue)
		to.set_normal(out)
		to.add_vertex(spot)
