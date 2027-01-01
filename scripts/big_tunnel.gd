class_name BigTunnel
extends RefCounted
## The shell of a big tunnel. What it is depends on the scenery it runs through: the hull
## of a ship, a hollow trunk, rock or steel. The road and its walls inside are the usual ones.

## Metres between its frames, which rush past at an even beat, and between the rows of points.
const FRAMES := 48.0
const ROWS := 12.0
## Rows that go into one mesh.
const PER_MESH := 16
## The inside from the left foot over the top to the right one (m), by shape.
const INSIDE := {
	"hull": [Vector2(-40, -1.6), Vector2(-45, 7), Vector2(-45, 18), Vector2(-39, 28), Vector2(-25, 35), Vector2(-9, 38), Vector2(9, 38), Vector2(25, 35), Vector2(39, 28), Vector2(45, 18), Vector2(45, 7), Vector2(40, -1.6)],
	"trunk": [Vector2(-39, -1.6), Vector2(-43, 6), Vector2(-43, 16), Vector2(-38, 26), Vector2(-27, 33), Vector2(-10, 37), Vector2(10, 37), Vector2(27, 33), Vector2(38, 26), Vector2(43, 16), Vector2(43, 6), Vector2(39, -1.6)],
	"rock": [Vector2(-40, -1.6), Vector2(-43, 7), Vector2(-42, 17), Vector2(-36, 26), Vector2(-25, 32), Vector2(-9, 35), Vector2(9, 35), Vector2(25, 32), Vector2(36, 26), Vector2(42, 17), Vector2(43, 7), Vector2(40, -1.6)],
	"steel": [Vector2(-41, -1.6), Vector2(-41, 8), Vector2(-41, 21), Vector2(-33, 30), Vector2(-20, 32), Vector2(-7, 32), Vector2(7, 32), Vector2(20, 32), Vector2(33, 30), Vector2(41, 21), Vector2(41, 8), Vector2(41, -1.6)],
}
## How thick the shell is (m), how rough its inside and its outside are, how far its ends are
## torn, and which share of its upper plates is missing.
const MADE := {
	"hull": [4.0, 0.0, 0.5, 9.0, 0.17],
	"trunk": [8.0, 1.1, 2.2, 7.0, 0.05],
	"rock": [8.0, 2.4, 4.0, 5.0, 0.0],
	"steel": [2.5, 0.0, 0.0, 0.0, 0.22],
}
## By kind of scenery: the shape, two colors of the inside, two of the outside, the frames
## and the lights. Every other kind has the last one.
const SKINS := {
	"wrecks": ["hull", "4a5566", "3a4352", "8fa3b8", "a8452f", "b5482e", "5fe8ff"],
	"wrecks_tide": ["hull", "43505a", "343f48", "5f7f86", "b8b0a0", "c8963c", "ffb45a"],
	"station": ["hull", "5a6478", "474f60", "e6ebf2", "b8c2d0", "e2a93a", "38e4ff"],
	"clouds": ["hull", "7a6a5a", "655648", "f2ead8", "d8c8b0", "c8803c", "ffd890"],
	"moon": ["rock", "5e5e60", "4a4a4c", "8a8a8a", "6e6e70", "d8a030", "ffd070"],
	"canopy": ["trunk", "a8683c", "8c5230", "5e2c34", "7a3a30", "d89a50", "8affc8"],
	"canopy_floor": ["trunk", "8a5a3e", "70462f", "46302c", "3f5a34", "b8784a", "ffc85a"],
	"forest": ["trunk", "9a6a40", "805634", "5a4630", "48643a", "c89058", "e8ff8a"],
	"swamp": ["trunk", "5a4a36", "48392a", "3a3426", "46522a", "7a6a44", "c8ff4a"],
	"glow": ["trunk", "3a3468", "2c2752", "2a2a5e", "1f4a5a", "5a4a9a", "5af0ff"],
	"asteroid": ["rock", "485080", "3a406a", "363b62", "2a2e50", "e0a82a", "ffc870"],
	"asteroid_pit": ["rock", "6e4a42", "573a36", "7c5548", "5e4038", "e0a82a", "bff4ff"],
	"canyon": ["rock", "8f4527", "a85a30", "b05c30", "c97a42", "6a4a34", "ffb45a"],
	"dunes": ["rock", "b08048", "98693a", "d0a060", "b88a50", "7a5432", "2ff0d8"],
	"gorge": ["rock", "5a4a72", "473a5c", "66708c", "6a2a5a", "c25c86", "40f0c8"],
	"peaks": ["rock", "6e88ac", "586f92", "dfe9f6", "8fa4c0", "4f6484", "8fd8ff"],
	"icemoon": ["rock", "6fa8cc", "5488ae", "d8ecf8", "9cc8e0", "3f6f94", "5af8e8"],
	"volcano": ["rock", "3a3036", "2c242a", "2f2a31", "1f1b22", "5a3a34", "ff6a1a"],
	"crystal": ["rock", "46386a", "382c56", "332c50", "241f38", "8a4ab8", "5affc0"],
	"reef": ["rock", "3f7f86", "31666e", "d06a7a", "4f9a94", "e8a05a", "8cf5e4"],
	"rigs": ["steel", "5a4a42", "473a35", "8a4a2c", "6e3a26", "d8a838", "ffe0a0"],
	"rigs_ice": ["steel", "4f5a62", "3f484f", "7a8c96", "a04a2e", "d8a838", "ffd890"],
	"park": ["steel", "2c1c44", "231638", "4a3468", "3a2852", "7a4aa8", "7dff5a"],
	"neon": ["steel", "2a2440", "211c34", "342c50", "28223e", "ff2fa8", "30f0e0"],
	"": ["steel", "4d5462", "3e4450", "6a7280", "565d6a", "d0902e", "ffd890"],
}

var _layout: TrackLayout
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()


## The meshes of all the big tunnels of a track.
static func meshes(layout: TrackLayout) -> Array[ArrayMesh]:
	var maker := BigTunnel.new()
	maker._layout = layout
	var found: Array[ArrayMesh] = []
	for part in layout.bigs():
		var rows := maxi(roundi((part.y - part.x) / ROWS), 2)
		for first in range(0, rows, PER_MESH):
			maker._build(part, first, mini(first + PER_MESH, rows), rows)
			found.append(maker._finish())
	return found


## Whether it is under the ground there. Its last row reaches past the end of the piece.
static func _is_closed(layout: TrackLayout, s: float) -> bool:
	return layout.piece_at(clampf(s - ROWS * 0.5, 0.0, layout.length - 0.1)).get("under", false)


static func skin_at(layout: TrackLayout, s: float) -> Array:
	if _is_closed(layout, s):
		return SKINS[""]
	return SKINS.get(Scenery.kind_on(layout, s), SKINS[""])


static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


func _build(part: Vector2, first: int, last: int, rows: int) -> void:
	for row in range(first, last):
		var s := lerpf(part.x, part.y, float(row) / rows)
		var next := lerpf(part.x, part.y, (row + 1.0) / rows)
		var skin := skin_at(_layout, (s + next) * 0.5)
		var made: Array = MADE[skin[0]]
		# There is no sky under the ground.
		var closed := _is_closed(_layout, (s + next) * 0.5)
		var near := _ring(s, row, skin[0], row == 0, false)
		var far := _ring(next, row + 1, skin[0], false, row + 1 == rows)
		var middle := _layout.frame_at((s + next) * 0.5)
		var heart := middle * Vector3(0.0, 14.0, 0.0)
		var count: int = near[0].size()
		for k in count - 1:
			var color := Color(skin[1] as String).lerp(Color(skin[2] as String), 1.0 if (row + k) % 2 else 0.0)
			color = color.darkened(0.12 * _hash(row, k + 40.0))
			var cover := Color(skin[3] as String).lerp(Color(skin[4] as String), clampf(1.0 if skin[0] == "hull" and k in [3, 7] else _hash(floorf(row / 3.0), k) if skin[0] != "hull" else 0.15 * _hash(row, k), 0.0, 1.0))
			# Some plates of the upper half are gone, and the sky shows.
			if not closed and k > 2 and k < count - 4 and _hash(row * 3.1, k * 1.7) < made[4] and row > 0 and row + 1 < rows:
				for edge: Array in [[near[0][k], near[0][k + 1], near[1][k], near[1][k + 1]], [far[0][k], far[0][k + 1], far[1][k], far[1][k + 1]], [near[0][k], far[0][k], near[1][k], far[1][k]], [near[0][k + 1], far[0][k + 1], near[1][k + 1], far[1][k + 1]]]:
					_quad(edge[0], edge[1], edge[2], edge[3], color.darkened(0.3), (near[0][k] + near[0][k + 1] + far[0][k] + far[0][k + 1]) * 0.25, true)
				continue
			_quad(near[0][k], near[0][k + 1], far[0][k], far[0][k + 1], color, heart, true)
			_quad(near[1][k], near[1][k + 1], far[1][k], far[1][k + 1], cover, heart, false)
		# The floor beside the road's walls, the feet of the shell and its underside.
		for side: int in [-1, 1]:
			var k: int = 0 if side < 0 else count - 1
			var wall := [_layout.point(s, side * 34.0, -1.6), _layout.point(next, side * 34.0, -1.6)]
			_quad(near[0][k], wall[0], far[0][k], wall[1], Color(skin[2] as String).darkened(0.2), heart, true)
		_quad(near[1][0], near[1][count - 1], far[1][0], far[1][count - 1], Color(skin[4] as String).darkened(0.35), heart, false)
		if row == 0 or row + 1 == rows:
			var end: Array = near if row == 0 else far
			var face := middle.origin + middle.basis.z * (-400.0 if row == 0 else 400.0)
			for k in count - 1:
				_quad(end[0][k], end[0][k + 1], end[1][k], end[1][k + 1], Color(skin[5] as String) if skin[0] in ["hull", "steel"] else Color(skin[1] as String).lightened(0.12), face, false)
		if row % int(FRAMES / ROWS) == 0:
			_frame(s, skin, row)
		_dashes((s + next) * 0.5, skin)


## The points of the shell at one spot: [inside, outside].
func _ring(s: float, row: int, shape: String, starts: bool, ends: bool) -> Array:
	var frame := _layout.frame_at(clampf(s, 0.0, _layout.length))
	var made: Array = MADE[shape]
	var inside := PackedVector3Array()
	var outside := PackedVector3Array()
	var line: Array = INSIDE[shape]
	for k in line.size():
		var p: Vector2 = line[k]
		var out := (p - Vector2(0.0, 10.0)).normalized()
		var torn: float = (made[3] * (_hash(k * 2.3, s) * 1.4 - 0.4)) * (1.0 if starts else -1.0 if ends else 0.0)
		# Rough only outwards, so that the room inside stays.
		var a: Vector2 = p + out * float(made[1]) * _hash(row, k * 3.7) * (0.0 if k in [0, line.size() - 1] else 2.0)
		var b: Vector2 = p + out * (float(made[0]) + float(made[2]) * (_hash(row * 1.9, k + 7.0) * 2.0 - 1.0) + float(made[1]) * 2.0)
		if k in [0, line.size() - 1]:
			b = Vector2(signf(p.x) * (absf(p.x) + float(made[0])), -7.0)
		inside.append(frame * Vector3(a.x, a.y, torn))
		outside.append(frame * Vector3(b.x, b.y, torn))
	return [inside, outside]


## A frame that stands into the tunnel, with lights on the side a racer sees.
func _frame(s: float, skin: Array, row: int) -> void:
	var line: Array = INSIDE[skin[0]]
	var frame := _layout.frame_at(s)
	var deep: float = {"hull": 2.6, "trunk": 2.2, "rock": 2.8, "steel": 2.0}[skin[0]]
	var long := 1.7 if skin[0] != "trunk" else 2.6
	var color := Color(skin[5] as String)
	var light := Color(skin[6] as String)
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var b: Vector2 = line[k + 1]
		var in_a := a - (a - Vector2(0.0, 10.0)).normalized() * deep
		var in_b := b - (b - Vector2(0.0, 10.0)).normalized() * deep
		if k == 0:
			in_a.y = a.y
		if k == line.size() - 2:
			in_b.y = b.y
		# Hazard bands on steel, and rock is held up by beams with lamps in the corners.
		var paint := color if skin[0] != "steel" or k % 2 == 0 else Color("20242c")
		var at := func(p: Vector2, z: float) -> Vector3: return frame * Vector3(p.x, p.y, z)
		var heart := frame * Vector3(0.0, 14.0, 0.0)
		_quad(at.call(in_a, long), at.call(in_b, long), at.call(in_a, -long), at.call(in_b, -long), paint.darkened(0.15), heart, true)
		_quad(at.call(a, long), at.call(b, long), at.call(in_a, long), at.call(in_b, long), paint, frame * Vector3(0.0, 10.0, 300.0), true)
		_quad(at.call(a, -long), at.call(b, -long), at.call(in_a, -long), at.call(in_b, -long), paint.darkened(0.3), frame * Vector3(0.0, 10.0, -300.0), true)
		var lit: bool = k in [2, 8] if skin[0] in ["rock", "trunk"] else k in [1, 2, 5, 8, 9] if (row / 4) % 2 == 0 else k in [2, 8]
		if lit:
			var u := in_a.lerp(a, 0.25).lerp(in_b.lerp(b, 0.25), 0.15)
			var v := in_a.lerp(a, 0.25).lerp(in_b.lerp(b, 0.25), 0.85)
			var w := in_a.lerp(a, 0.7).lerp(in_b.lerp(b, 0.7), 0.15)
			var x := in_a.lerp(a, 0.7).lerp(in_b.lerp(b, 0.7), 0.85)
			_quad(at.call(u, long + 0.15), at.call(v, long + 0.15), at.call(w, long + 0.15), at.call(x, long + 0.15), light, frame * Vector3(0.0, 10.0, 300.0), true, 0.0)


## Short lights along both sides, at an even beat.
func _dashes(s: float, skin: Array) -> void:
	var frame := _layout.frame_at(s)
	for side: float in [-1.0, 1.0]:
		var x := side * (39.4 if skin[0] != "steel" else 40.4)
		var a := frame * Vector3(x, 12.0, 2.6)
		var b := frame * Vector3(x, 12.0, -2.6)
		var up := frame.basis.y * 0.7
		_quad(a, b, a + up, b + up, Color(skin[6] as String), frame * Vector3(0.0, 12.0, 0.0), true, 0.0)


## Two triangles between two edges, a-b and c-d, that face a point or face away from it.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, point: Vector3, facing: bool, shine := 1.0) -> void:
	for three: Array in [[a, b, c], [b, d, c]]:
		var normal: Vector3 = (three[2] - three[0]).cross(three[1] - three[0])
		if normal.length_squared() < 0.0001:
			continue
		normal = normal.normalized()
		var to: Vector3 = point - (three[0] + three[1] + three[2]) / 3.0
		if (normal.dot(to) > 0.0) != facing:
			normal = -normal
			three.reverse()
		var paint := color.srgb_to_linear()
		for corner: Vector3 in three:
			_verts.append(corner)
			_normals.append(normal)
			_colors.append(paint)
			_uvs.append(Vector2(shine, 0.0))


func _finish() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_uvs = PackedVector2Array()
	return mesh
