class_name HazardLooks
## What the trouble on the road looks like, see Hazards: rocks, vents, wind socks, cranes,
## doors, bolts and the edge of broken road. All of it is flat faces, most of it in the
## scenery's own paint (shaders/scenery.gdshader), so that weather lies on it too. There a
## face is PLAIN, or it SHINES softly, or it GLOWS.

const PLAIN := 1.0
const SHINES := 0.25
const GLOWS := 0.0

## What comes down in a slide, by scenery: the shape, its colors, and the color of the cracks
## that glow in it, and how wide those are. The rest use the first.
const ROCKS := {
	"": ["boulder", ["6f6a68", "57524f", "8a8480"]],
	"asteroid": ["boulder", ["4c5280", "363a62", "5c6394"], "24d8bc", 0.05],
	"asteroid_pit": ["boulder", ["8a5342", "5c394a", "a0664a"], "24d8bc", 0.04],
	"canopy": ["nut", ["8a3a34", "5c2338", "d89a50"]],
	"canopy_floor": ["nut", ["7a3430", "4f2034", "c98a48"]],
	"canyon": ["boulder", ["b5652f", "8f4527", "d08a50"]],
	"crystal": ["shard", ["e050f0", "9a5cff", "6f86ff"]],
	"glow": ["puffball", ["a8ec28", "7cc022", "f2ffd8"]],
	"gorge": ["boulder", ["6a7390", "7d3a5e", "58607c"]],
	"icemoon": ["block", ["bfe2f6", "7fb8e0", "eef8ff"]],
	"moon": ["boulder", ["8a8a8a", "626262", "b0b0b0"]],
	"peaks": ["block", ["66708c", "4c546c", "f0f6ff"]],
	"rigs_ice": ["block", ["b8dcf4", "5f9cd6", "f0f8ff"]],
	"ruins": ["block", ["8d8973", "716d5c", "64804c"]],
	"volcano": ["boulder", ["332c34", "221e26", "443a40"], "ff7a18", 0.05],
	"wrecks": ["plate", ["5a7da0", "e6e0d8", "a8452f"]],
	"wrecks_tide": ["plate", ["5f7f86", "b8b0a0", "8a4a34"]],
}
## The same for the lumps that vents throw.
const LUMPS := {
	"glow": ["boulder", ["2a6a78", "1f4a66", "357f84"], "6af4ff", 0.07],
	"icemoon": ["block", ["bfe2f6", "7fb8e0", "eef8ff"]],
	"moon": ["boulder", ["8a8a8a", "626262", "b0b0b0"]],
	"reef": ["boulder", ["2f4a56", "20343f", "3f5f68"], "ff8a40", 0.05],
	"refinery": ["boulder", ["3a3132", "262022", "4a3c38"], "ffa02a", 0.09],
	"swamp": ["boulder", ["b09a62", "8a764a", "c8b684"], "c4ff5a", 0.12],
	"toxic": ["boulder", ["54501f", "39381a", "6b6428"], "a6f02c", 0.07],
	"volcano": ["boulder", ["332c34", "221e26", "443a40"], "ff6a14", 0.09],
}
## The dust each scenery makes.
const DUST := {
	"asteroid": "5c6394", "asteroid_pit": "9a6652", "canopy": "d8e6cc", "canopy_floor": "5c523c", "canyon": "d29a66",
	"city": "9a8f8c", "clouds": "fff4ea", "crystal": "7a64a4", "dunes": "e2c890", "forest": "a0a078", "glow": "4a6c7c",
	"gorge": "9a96b0", "icemoon": "b8def6", "moon": "a8a8a8", "neon": "6a5a80", "peaks": "b4d8f2", "reef": "6faaa6",
	"refinery": "8a6a56", "rigs": "a8bcb6", "rigs_ice": "b4d6f0", "ruins": "9a9a78", "sea": "cfe6ec", "station": "a8b0c0",
	"swamp": "d2d6a6", "towers": "b0b5ba", "toxic": "82824a", "volcano": "4a3e44", "wrecks": "c4b6d0", "wrecks_tide": "7a5a6a",
}


# --- Putting faces together ---

static func start() -> SurfaceTool:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	return to


## One triangle, seen from the side that `out` points to.
static func tri(to: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color, kind := PLAIN) -> void:
	var normal := (c - a).cross(b - a)
	if normal.dot(out) < 0.0:
		var other := b
		b = c
		c = other
		normal = -normal
	normal = normal.normalized()
	color = color.srgb_to_linear()
	for corner: Vector3 in [a, b, c]:
		to.set_normal(normal)
		to.set_color(color)
		to.set_uv(Vector2(kind, 0.0))
		to.add_vertex(corner)


static func quad(to: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color, kind := PLAIN) -> void:
	tri(to, a, b, c, out, color, kind)
	tri(to, a, c, d, out, color, kind)


## A box of this size round the middle of `at`.
static func box(to: SurfaceTool, at: Transform3D, size: Vector3, color: Color, kind := PLAIN) -> void:
	var half := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			var middle := out * half[axis]
			quad(to, at * (middle - u - v), at * (middle + u - v), at * (middle + u + v), at * (middle - u + v), at.basis * out, color, kind)


## A bar from one point to another.
static func bar(to: SurfaceTool, from: Vector3, end: Vector3, thick: float, color: Color, kind := PLAIN) -> void:
	var way := (end - from).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	box(to, Transform3D(Basis(side, way, side.cross(way)), (from + end) * 0.5), Vector3(thick, from.distance_to(end), thick), color, kind)


## Rings round the up axis, each as [height, radius], joined to a hull with this many sides.
## `paint` gives [color, kind] for a ring and a side.
static func hull(to: SurfaceTool, rings: Array, sides: int, rough: float, paint: Callable, made: RandomNumberGenerator) -> void:
	var before := PackedVector3Array()
	for r in rings.size():
		var ring := PackedVector3Array()
		for i in sides:
			var way := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
			ring.append(way * rings[r][1] * made.randf_range(1.0 - rough, 1.0 + rough) + Vector3.UP * (rings[r][0] + made.randf_range(-rough, rough) * 2.0))
		if r:
			for i in sides:
				var next := (i + 1) % sides
				var look: Array = paint.call(r - 1, i)
				var middle := (before[i] + ring[next]) * 0.5
				var out := Vector3(middle.x, 0.0, middle.z)
				# Down in the crater it is seen from within.
				if rings[r][0] < rings[r - 1][0]:
					out = Vector3.UP
				quad(to, before[i], before[next], ring[next], ring[i], out, look[0], look[1])
		before = ring


static func _ball(rough: float, made: RandomNumberGenerator) -> Array:
	var corners := PackedVector3Array()
	var g := (1.0 + sqrt(5.0)) / 2.0
	for a: float in [-1.0, 1.0]:
		for b: float in [-g, g]:
			corners.append_array([Vector3(0.0, a, b).normalized(), Vector3(a, b, 0.0).normalized(), Vector3(b, 0.0, a).normalized()])
	var faces := []
	for i in 12:
		for k in range(i + 1, 12):
			for m in range(k + 1, 12):
				if corners[i].distance_to(corners[k]) < 1.1 and corners[k].distance_to(corners[m]) < 1.1 and corners[i].distance_to(corners[m]) < 1.1:
					faces.append([corners[i], corners[k], corners[m]])
	# Each face into four, and every corner in or out by its own amount.
	var far := {}
	var moved := func(at: Vector3) -> Vector3:
		var key := at.snapped(Vector3.ONE * 0.01)
		if not far.has(key):
			far[key] = made.randf_range(1.0 - rough, 1.0 + rough * 0.6)
		return at * far[key]
	var small := []
	for face: Array in faces:
		var ab: Vector3 = (face[0] + face[1]).normalized()
		var bc: Vector3 = (face[1] + face[2]).normalized()
		var ca: Vector3 = (face[2] + face[0]).normalized()
		for part: Array in [[face[0], ab, ca], [ab, face[1], bc], [ca, bc, face[2]], [ab, bc, ca]]:
			small.append([moved.call(part[0]), moved.call(part[1]), moved.call(part[2])])
	return small


## One rock, about 1 in every direction from its middle.
static func rock(look: Array, number: int) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = hash([look[0], number])
	var to := start()
	var colors: Array[Color] = []
	for color: String in look[1]:
		colors.append(Color(color))
	match look[0]:
		"boulder", "nut", "puffball":
			var shape := Vector3(made.randf_range(0.9, 1.12), made.randf_range(0.68, 0.85), made.randf_range(0.8, 1.0))
			var rough := 0.24
			if look[0] == "nut":
				shape = Vector3(1.15, 0.78, 0.78)
				rough = 0.05
			elif look[0] == "puffball":
				shape = Vector3(1.0, 0.9, 1.0)
				rough = 0.06
			# What glows in it shows in a few cracks round it.
			var veins: Array[Vector4] = []
			for i in 3:
				var way := Vector3(made.randf_range(-1.0, 1.0), made.randf_range(-1.0, 1.0), made.randf_range(-1.0, 1.0)).normalized()
				veins.append(Vector4(way.x, way.y, way.z, made.randf_range(-0.6, 0.6)))
			for face: Array in _ball(rough, made):
				var a: Vector3 = face[0] * shape
				var b: Vector3 = face[1] * shape
				var c: Vector3 = face[2] * shape
				var middle := (a + b + c) / 3.0
				var color := colors[0] if made.randf() < 0.6 else colors[1]
				var kind := PLAIN
				if look[0] == "nut":
					color = colors[2] if absf(middle.z) < 0.16 else colors[0] if middle.y > -0.1 else colors[1]
				elif look[0] == "puffball":
					color = colors[2] if middle.y > 0.45 else colors[0] if middle.y > -0.3 else colors[1]
					kind = SHINES
				elif middle.normalized().y > 0.6:
					color = colors[2]
				var out := middle.normalized()
				if look.size() > 2 and veins.any(func(vein: Vector4) -> bool: return absf(out.x * vein.x + out.y * vein.y + out.z * vein.z - vein.w) < look[3]):
					color = Color(look[2] as String)
					kind = GLOWS
				tri(to, a, b, c, middle, color, kind)
		"block":
			# One large one, and a smaller one frozen or mortared to it.
			for part in 2:
				var size := Vector3(made.randf_range(0.8, 1.0), made.randf_range(0.5, 0.7), made.randf_range(0.6, 0.85)) * (1.0 if part == 0 else 0.55)
				var at := Transform3D(Basis.from_euler(Vector3(made.randf_range(-0.15, 0.15), made.randf_range(-1.0, 1.0), made.randf_range(-0.2, 0.2))), Vector3.ZERO if part == 0 else Vector3(made.randf_range(-0.7, 0.7), -0.12, 0.7 if made.randf() < 0.5 else -0.7))
				var c: Array[Vector3] = []
				for i in 8:
					var corner := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0) * size
					corner *= made.randf_range(0.82, 1.08)
					c.append(at * corner)
				var middle := at.origin
				for side: Array in [[2, 3, 7, 6, 2], [0, 1, 5, 4, 1], [0, 1, 3, 2, 0], [4, 5, 7, 6, 0], [0, 2, 6, 4, 1], [1, 3, 7, 5, 1]]:
					quad(to, c[side[0]], c[side[1]], c[side[2]], c[side[3]], (c[side[0]] + c[side[2]]) * 0.5 - middle, colors[side[4]])
		"shard":
			for part in 3:
				var long := 1.0 if part == 0 else made.randf_range(0.5, 0.75)
				var wide := 0.34 if part == 0 else made.randf_range(0.18, 0.26)
				var at := Transform3D(Basis(Vector3.UP, 0.0 if part == 0 else made.randf_range(-0.9, 0.9)) * Basis(Vector3.RIGHT, PI * 0.5 + made.randf_range(-0.12, 0.12)), Vector3(0.0 if part == 0 else (part - 1.5) * 0.7, 0.0, made.randf_range(-0.2, 0.2)))
				var ring := PackedVector3Array()
				for i in 6:
					ring.append(Vector3(cos(TAU * i / 6.0) * wide, 0.0, sin(TAU * i / 6.0) * wide))
				for i in 6:
					var next := (i + 1) % 6
					var out := at.basis * (ring[i] + ring[next])
					var up := Vector3.UP * long
					quad(to, at * (ring[i] - up * 0.7), at * (ring[next] - up * 0.7), at * (ring[next] + up * 0.6), at * (ring[i] + up * 0.6), out, colors[(part + i % 2) % 3], SHINES)
					tri(to, at * (ring[i] + up * 0.6), at * (ring[next] + up * 0.6), at * (up * 1.05), out, colors[part].lightened(0.25), SHINES)
					tri(to, at * (ring[i] - up * 0.7), at * (ring[next] - up * 0.7), at * (up * -0.95), out, colors[part].darkened(0.3), SHINES)
		"plate":
			# A piece of a hull: bent plates over ribs, torn at both ends, where it still glows.
			var bend := made.randf_range(0.8, 1.05)
			var line := PackedVector2Array()
			for i in 7:
				var t := i / 6.0 * 2.0 - 1.0
				line.append(Vector2(t, cos(t * 1.5) * bend - 0.35))
			for i in 6:
				var from := line[i]
				var end := line[i + 1]
				var deep := [-made.randf_range(0.55, 0.95), made.randf_range(0.55, 0.95)]
				var color := colors[[0, 0, 1, 1, 2, 0][i]]
				var out := Vector3((from.x + end.x) * 0.5, 0.6, 0.0)
				var inner := [from * 0.84, end * 0.84]
				quad(to, Vector3(from.x, from.y, deep[0]), Vector3(end.x, end.y, deep[0]), Vector3(end.x, end.y, deep[1]), Vector3(from.x, from.y, deep[1]), out, color)
				quad(to, Vector3(inner[0].x, inner[0].y, deep[0]), Vector3(inner[1].x, inner[1].y, deep[0]), Vector3(inner[1].x, inner[1].y, deep[1]), Vector3(inner[0].x, inner[0].y, deep[1]), -out, colors[0].darkened(0.5))
				for side in 2:
					quad(to, Vector3(from.x, from.y, deep[side]), Vector3(end.x, end.y, deep[side]), Vector3(inner[1].x, inner[1].y, deep[side]), Vector3(inner[0].x, inner[0].y, deep[side]), Vector3(0.0, 0.0, side - 0.5), Color("ff7a1e"), GLOWS)
				for z: float in [-0.4, 0.4]:
					bar(to, Vector3(inner[0].x, inner[0].y, z) * 0.96, Vector3(inner[1].x, inner[1].y, z) * 0.96, 0.14, colors[2])
			for side: float in [-1.0, 1.0]:
				bar(to, Vector3(side * 0.9, line[0].y - 0.05, -0.3), Vector3(side * 1.2, line[0].y + 0.75, -0.45), 0.1, colors[0].darkened(0.4))
	return to.commit()


# --- Where eruptions come from ---

## A cone with a crater, its foot at 0: height, colors from the foot up, and what glows in it.
static func cone(tall: float, wide: float, colors: Array, hot: Color, number: int) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = number
	var to := start()
	var mouth := wide * 0.26
	var run := made.randi() % 9
	var paint := func(ring: int, side: int) -> Array:
		if ring == 5:
			return [hot, GLOWS]
		if side == run and ring > 0 or side == (run + 4) % 9 and ring == 4:
			return [hot, SHINES if ring < 3 else GLOWS]
		return [Color(colors[mini(ring, colors.size() - 1)] as String).darkened(0.12 if side % 2 else 0.0), PLAIN]
	hull(to, [[-6.0, wide * 1.08], [tall * 0.2, wide * 0.84], [tall * 0.45, wide * 0.6], [tall * 0.75, wide * 0.4], [tall, mouth], [tall - 3.0, mouth * 0.7], [tall - 3.2, 0.01]], 9, 0.07, paint, made)
	return to.commit()


## A pipe out of the ground that burns gas off, with its foot at 0.
static func well(tall: float) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = 5
	var to := start()
	var rust := [Color("7a4a34"), Color("633a2c")]
	box(to, Transform3D(Basis(), Vector3(0.0, 0.0, 0.0)), Vector3(16.0, 6.0, 16.0), Color("6b6a6c"))
	hull(to, [[0.0, 3.2], [tall - 6.0, 2.6], [tall - 5.0, 4.0], [tall - 1.0, 4.4], [tall - 4.0, 2.4], [tall - 4.2, 0.01]], 8, 0.0, func(ring: int, side: int) -> Array:
		return [Color("ff9a2a"), GLOWS] if ring == 4 else [Color("d9a02a") if ring == 1 else Color("2f2a2c") if ring == 2 else rust[side % 2], PLAIN], made)
	for up in range(10, int(tall) - 8, 12):
		hull(to, [[up - 0.7, 3.1], [up - 0.7, 4.0], [up + 0.7, 4.0], [up + 0.7, 3.1]], 8, 0.0, func(_ring: int, _side: int) -> Array: return [Color("d9a02a"), PLAIN], made)
	# Three stays hold it, and a smaller pipe leads into it.
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0 + 0.4), 0.0, sin(TAU * i / 3.0 + 0.4))
		bar(to, out * tall * 0.34, out * 2.6 + Vector3.UP * tall * 0.68, 0.7, Color("565b66"))
	bar(to, Vector3(-9.0, 7.0, 0.0), Vector3(0.0, 7.0, 0.0), 1.8, rust[0])
	bar(to, Vector3(-9.0, 0.0, 0.0), Vector3(-9.0, 7.9, 0.0), 1.8, rust[1])
	return to.commit()


# --- Wind ---

## A pole on the wall, its foot at 0.
static func pole(tall: float) -> ArrayMesh:
	var to := start()
	box(to, Transform3D(Basis(), Vector3(0.0, tall * 0.5, 0.0)), Vector3(0.45, tall, 0.45), Color("dfe4ea"))
	box(to, Transform3D(Basis(), Vector3(0.0, 0.4, 0.0)), Vector3(1.3, 0.8, 1.3), Color("4a505c"))
	return to.commit()


## A wind sock that hangs from 0 along +X, in rings of orange and white.
static func sock() -> ArrayMesh:
	var to := start()
	var sides := 6
	for i in 5:
		for side in sides:
			var way := [Vector3(0.0, cos(TAU * side / sides), sin(TAU * side / sides)), Vector3(0.0, cos(TAU * (side + 1) / sides), sin(TAU * (side + 1) / sides))]
			var near := lerpf(1.55, 0.75, i / 5.0)
			var far := lerpf(1.55, 0.75, (i + 1) / 5.0)
			var color := Color("ff6a1f") if i % 2 == 0 else Color("f6f3ee")
			var c := [way[0] * near + Vector3.RIGHT * i * 1.8, way[1] * near + Vector3.RIGHT * i * 1.8, way[1] * far + Vector3.RIGHT * (i + 1) * 1.8, way[0] * far + Vector3.RIGHT * (i + 1) * 1.8]
			for out: float in [1.0, -1.0]:
				quad(to, c[0], c[1], c[2], c[3], (way[0] + way[1]) * out, color.darkened(0.0 if out > 0.0 else 0.35), SHINES if out > 0.0 else PLAIN)
	return to.commit()


# --- Cranes ---

## A lattice from one point to another: four rails and the bars between them.
static func lattice(to: SurfaceTool, from: Vector3, end: Vector3, wide: float, rail: float, color: Color) -> void:
	var way := (end - from).normalized()
	var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK).normalized() * wide * 0.5
	var v := way.cross(u.normalized()) * wide * 0.5
	var ends: Array[Vector3] = [u + v, u - v, -u - v, -u + v]
	for corner in ends:
		bar(to, from + corner, end + corner, rail, color)
	var count := maxi(roundi(from.distance_to(end) / wide / 1.1), 1)
	for i in count:
		var here := from.lerp(end, float(i) / count)
		var next := from.lerp(end, (i + 1.0) / count)
		for side in 4:
			var a := ends[side]
			var b := ends[(side + 1) % 4]
			bar(to, here + (a if i % 2 else b), next + (b if i % 2 else a), rail * 0.55, color.darkened(0.18))
			bar(to, next + a, next + b, rail * 0.5, color.darkened(0.18))


## A tower crane. It stands `off` m beside the middle of the road (0) on a foot `deep` m
## below, and its arm reaches over the road at `tall` m. If it is `hung`, that is on beams
## that come out from under the road.
static func crane(off: float, deep: float, tall: float, paint: Color, dark: Color, hung: bool) -> ArrayMesh:
	var to := start()
	var side := signf(off)
	var foot := Vector3(off, -deep, 0.0)
	if hung:
		box(to, Transform3D(Basis(), foot), Vector3(14.0, 1.6, 15.0), Color("6f747e"))
		for z: float in [-5.4, 5.4]:
			bar(to, Vector3(side * 24.0, -deep + 0.2, z), Vector3(off + side * 7.0, -deep + 0.2, z), 1.5, dark)
			bar(to, Vector3(side * 30.0, -deep - 11.0, z), Vector3(off + side * 5.0, -deep - 0.6, z), 1.0, dark)
			bar(to, Vector3(side * 30.0, -1.6, z), Vector3(side * 30.0, -deep - 11.4, z), 1.2, dark)
	else:
		box(to, Transform3D(Basis(), foot + Vector3.UP * 1.5), Vector3(15.0, 7.0, 15.0), Color("8b8a88"))
	var base := foot + Vector3.UP * (1.4 if hung else 5.6)
	box(to, Transform3D(Basis(), base), Vector3(10.0, 1.4, 10.0), dark)
	lattice(to, base, Vector3(off, tall - 4.0, 0.0), 5.6, 0.9, paint)
	# Where it turns, the cab, and the peak that the arm hangs from.
	box(to, Transform3D(Basis(), Vector3(off, tall - 3.0, 0.0)), Vector3(8.4, 2.4, 8.4), dark)
	box(to, Transform3D(Basis(), Vector3(off - side * 5.6, tall - 3.2, 5.6)), Vector3(5.0, 5.0, 4.4), paint.lightened(0.15))
	box(to, Transform3D(Basis(), Vector3(off - side * 7.0, tall - 2.6, 5.6)), Vector3(2.6, 2.6, 4.7), Color("ffe6a8"), GLOWS)
	var peak := Vector3(off, tall + 15.0, 0.0)
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.6, 2.6]:
			bar(to, Vector3(off + x, tall - 2.0, z), peak + Vector3(x, 0.0, z) * 0.2, 0.8, paint)
	box(to, Transform3D(Basis(), peak + Vector3.UP * 0.9), Vector3(1.3, 1.6, 1.3), Color("ff3a22"), GLOWS)
	var tip := Vector3(off - side * 82.0, tall, 0.0)
	var back := Vector3(off + side * 27.0, tall, 0.0)
	lattice(to, Vector3(off, tall, 0.0), tip, 3.4, 0.6, paint)
	lattice(to, Vector3(off, tall, 0.0), back, 3.4, 0.6, paint)
	box(to, Transform3D(Basis(), tip), Vector3(1.4, 4.2, 4.2), paint)
	box(to, Transform3D(Basis(), tip + Vector3.UP * 2.8), Vector3(1.2, 1.2, 1.2), Color("ff3a22"), GLOWS)
	for i in 3:
		box(to, Transform3D(Basis(), back + Vector3(-side * (2.5 + i * 3.4), -3.0, 0.0)), Vector3(3.0, 8.0 - i, 5.4), Color("6f7278").darkened(0.12 * i))
	for reach: float in [0.36, 0.78]:
		bar(to, peak, Vector3(off - side * 82.0 * reach, tall + 1.7, 0.0), 0.35, dark)
	bar(to, peak, back + Vector3(-side * 6.0, 1.7, 0.0), 0.45, dark)
	return to.commit()


## What hangs on a crane, with its top middle at `size.y`: a container, pipes or a hull plate.
static func load_of(what: String, size: Vector3, color: Color) -> ArrayMesh:
	var to := start()
	var dark := Color("23262e")
	match what:
		"pipes":
			var made := RandomNumberGenerator.new()
			for row in 3:
				for i in 4 - row:
					var at := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((i - (3 - row) * 0.5) * 2.7, 1.4 + row * 2.0, 0.0))
					var pipe := start()
					hull(pipe, [[-size.z * 0.62, 1.32], [size.z * 0.62, 1.32], [size.z * 0.62, 0.9], [size.z * 0.6, 0.01]], 7, 0.0, func(ring: int, n: int) -> Array: return [color.darkened(0.14 * (n % 2)) if ring == 0 else color.lightened(0.2) if ring == 1 else dark, PLAIN], made)
					hull(pipe, [[-size.z * 0.62, 1.32], [-size.z * 0.62, 0.01]], 7, 0.0, func(_ring: int, _n: int) -> Array: return [dark, PLAIN], made)
					to.append_from(pipe.commit(), 0, at)
			for z: float in [-3.2, 3.2]:
				box(to, Transform3D(Basis(), Vector3(0.0, 3.1, z)), Vector3(11.4, 6.3, 0.5), dark)
		"plate":
			for i in 5:
				var x := (i - 2.0) * 2.4
				box(to, Transform3D(Basis(Vector3.BACK, (i - 2.0) * -0.16), Vector3(x, size.y * 0.5 - absf(i - 2.0) * 0.35, 0.0)), Vector3(2.6, size.y, size.z * 0.35), [color, color.lightened(0.55), color, Color("a8452f"), color][i])
			for y: float in [1.4, size.y - 1.4]:
				box(to, Transform3D(Basis(), Vector3(0.0, y, size.z * 0.24)), Vector3(size.x, 0.7, 0.9), dark)
		_:
			box(to, Transform3D(Basis(), Vector3(0.0, size.y * 0.5, 0.0)), size, color)
			for i in 9:
				for z: float in [-1.0, 1.0]:
					box(to, Transform3D(Basis(), Vector3((i - 4.0) * size.x * 0.115, size.y * 0.5, z * size.z * 0.5)), Vector3(0.55, size.y - 1.4, 0.5), color.darkened(0.22))
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					box(to, Transform3D(Basis(), Vector3(x * size.x * 0.48, size.y * 0.5, z * size.z * 0.48)), Vector3(0.9, size.y + 0.3, 0.9), dark)
				for y: float in [0.25, size.y - 0.25]:
					box(to, Transform3D(Basis(), Vector3(x * size.x * 0.48, y, 0.0)), Vector3(0.9, 0.8, size.z), dark)
			for z: float in [-1.0, 1.0]:
				for y: float in [0.25, size.y - 0.25]:
					box(to, Transform3D(Basis(), Vector3(0.0, y, z * size.z * 0.48)), Vector3(size.x, 0.8, 0.9), dark)
	# Lights along its lower edges, for the night.
	for z: float in [-1.0, 1.0]:
		box(to, Transform3D(Basis(), Vector3(0.0, 0.55, z * size.z * (0.52 if what != "plate" else 0.19))), Vector3(size.x * 0.72, 0.4, 0.3), Color("ffb21e"), GLOWS)
	# The slings, up to the hook.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			bar(to, Vector3(x * size.x * 0.42, size.y, z * size.z * 0.38 if what != "plate" else z * 0.8), Vector3(0.0, size.y + 6.0, 0.0), 0.28, dark)
	box(to, Transform3D(Basis(), Vector3(0.0, size.y + 6.6, 0.0)), Vector3(2.0, 2.6, 1.6), Color("e0a92e"))
	return to.commit()


# --- Doors ---

## The frame of a sliding door that fills a tunnel round an opening. `line` is the inside of
## the tunnel from the left foot over the top to the right one, and `gap` half the width and
## the height of the opening.
static func door_frame(line: PackedVector2Array, gap: Vector2, deep: float, paint: Color, dark: Color) -> ArrayMesh:
	var to := start()
	var z := deep * 0.5
	# The opening, with its upper corners cut off, at the same share of the way round.
	var inner := PackedVector2Array([Vector2(-gap.x, 0.0), Vector2(-gap.x, gap.y - 3.0), Vector2(-gap.x + 4.0, gap.y), Vector2(gap.x - 4.0, gap.y), Vector2(gap.x, gap.y - 3.0), Vector2(gap.x, 0.0)])
	var outer := PackedVector2Array()
	for p in inner:
		outer.append(_out_to(line, p))
	for i in inner.size() - 1:
		var a := inner[i]
		var b := inner[i + 1]
		# Every point of the shell between the two rays belongs to this part.
		var rim: Array[Vector2] = [outer[i]]
		for p in line:
			if _turn(p) < _turn(a) - 0.01 and _turn(p) > _turn(b) + 0.01:
				rim.append(p)
		rim.append(outer[i + 1])
		for side: float in [-1.0, 1.0]:
			var out := Vector3(0.0, 0.0, side)
			for k in rim.size() - 1:
				var t := float(k) / (rim.size() - 1)
				var next := (k + 1.0) / (rim.size() - 1)
				var p := a.lerp(b, t)
				var q := a.lerp(b, next)
				quad(to, Vector3(p.x, p.y, side * z), Vector3(q.x, q.y, side * z), Vector3(rim[k + 1].x, rim[k + 1].y, side * z), Vector3(rim[k].x, rim[k].y, side * z), out, dark.lightened(0.05 * (k % 2)))
		var in_way := Vector3(-(a.x + b.x), gap.y - a.y - b.y, 0.0)
		quad(to, Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), in_way, paint)
		# A painted lip round the opening, in black and yellow.
		var steps := maxi(roundi(a.distance_to(b) / 2.4), 1)
		for side: float in [-1.0, 1.0]:
			for k in steps:
				var p := a.lerp(b, float(k) / steps)
				var q := a.lerp(b, (k + 1.0) / steps)
				var up := Vector2(0.0, 6.0)
				var p_out := p + (p - up).normalized() * 1.3
				var q_out := q + (q - up).normalized() * 1.3
				quad(to, Vector3(p.x, p.y, side * (z + 0.12)), Vector3(q.x, q.y, side * (z + 0.12)), Vector3(q_out.x, q_out.y, side * (z + 0.12)), Vector3(p_out.x, p_out.y, side * (z + 0.12)), Vector3(0.0, 0.0, side), Color("f0a81e") if k % 2 == 0 else Color("16171c"))
	return to.commit()


## The same in a low tunnel, where the door fills it: a ring along the roof and the walls.
static func door_ring(line: PackedVector2Array, deep: float, paint: Color) -> ArrayMesh:
	var to := start()
	var rim: Array[Vector2] = [Vector2(line[0].x - 0.6, 0.0)]
	rim.append_array(line)
	rim.append(Vector2(line[-1].x + 0.6, 0.0))
	var number := 0
	for i in rim.size() - 1:
		var steps := maxi(roundi(rim[i].distance_to(rim[i + 1]) / 2.4), 1)
		for k in steps:
			var a := rim[i].lerp(rim[i + 1], float(k) / steps)
			var b := rim[i].lerp(rim[i + 1], (k + 1.0) / steps)
			var in_a := a + (Vector2(0.0, 5.0) - a).normalized() * 0.55
			var in_b := b + (Vector2(0.0, 5.0) - b).normalized() * 0.55
			var color := paint if number % 2 else Color("16171c")
			number += 1
			for side: float in [-0.5, 0.5]:
				quad(to, Vector3(a.x, a.y, side * deep), Vector3(b.x, b.y, side * deep), Vector3(in_b.x, in_b.y, side * deep), Vector3(in_a.x, in_a.y, side * deep), Vector3(0.0, 0.0, side), color)
			quad(to, Vector3(in_a.x, in_a.y, -deep * 0.5), Vector3(in_b.x, in_b.y, -deep * 0.5), Vector3(in_b.x, in_b.y, deep * 0.5), Vector3(in_a.x, in_a.y, deep * 0.5), Vector3(-a.x, 5.0 - a.y, 0.0), color)
	return to.commit()


static func _turn(p: Vector2) -> float:
	return atan2(p.y - 4.0, p.x)


## Where the way from the middle of the road through `p` meets the tunnel's inside.
static func _out_to(line: PackedVector2Array, p: Vector2) -> Vector2:
	var from := Vector2(0.0, 4.0)
	var far := from + (p - from).normalized() * 120.0
	for i in line.size() - 1:
		var hit: Variant = Geometry2D.segment_intersects_segment(from, far, line[i], line[i + 1])
		if hit != null:
			return hit
	return p + (p - from).normalized() * 2.0


## One of the planks a door is made of, `wide` across, with its foot at 0, in slanted
## stripes that go on from plank to plank.
static func plank(wide: float, tall: float, number: int, dark: Color, last: bool) -> ArrayMesh:
	var to := start()
	box(to, Transform3D(Basis(), Vector3(0.0, tall * 0.5, 0.0)), Vector3(wide, tall, 1.4), dark)
	for side: float in [-1.0, 1.0]:
		# The stripes run up at the same slope everywhere.
		var y := -fposmod(number * wide * 1.6, 8.0)
		while y < tall:
			var low := [clampf(y, 0.0, tall), clampf(y + wide * 1.6, 0.0, tall)]
			var high := [clampf(y + 3.6, 0.0, tall), clampf(y + 3.6 + wide * 1.6, 0.0, tall)]
			if high[0] > low[0] or high[1] > low[1]:
				quad(to, Vector3(-wide * 0.5, low[0], side * 0.78), Vector3(wide * 0.5, low[1], side * 0.78), Vector3(wide * 0.5, high[1], side * 0.78), Vector3(-wide * 0.5, high[0], side * 0.78), Vector3(0.0, 0.0, side), Color("e0a01e"))
			y += 8.0
	if last:
		box(to, Transform3D(Basis(), Vector3(0.0, tall * 0.5, 0.0)), Vector3(wide * 0.42, tall, 1.9), Color("ff9a1a"), GLOWS)
	return to.commit()


# --- Broken road ---

## Everything round a hole: how thick the road is, broken plates and bent beams. `rim` is its
## edge as (across, along), and `place` gives where such a point and a height are.
static func broken_edge(rim: PackedVector2Array, place: Callable, thick: float, made: RandomNumberGenerator) -> ArrayMesh:
	var to := start()
	var middle := Vector2.ZERO
	for p in rim:
		middle += p / rim.size()
	var heart: Vector3 = place.call(middle, -thick * 0.5)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var top := [place.call(a, 0.09), place.call(b, 0.09)]
		var seam := [place.call(a, -0.35), place.call(b, -0.35)]
		var rib := [place.call(a, -thick * 0.6), place.call(b, -thick * 0.6)]
		var foot := [place.call(a, -thick), place.call(b, -thick)]
		var out: Vector3 = heart - (top[0] + foot[1]) * 0.5
		quad(to, top[0], top[1], seam[1], seam[0], out, Color("ff7a1e"), GLOWS)
		quad(to, seam[0], seam[1], rib[1], rib[0], out, Color("9aa2b2"))
		quad(to, rib[0], rib[1], foot[1], foot[0], out, Color("5a6070"))
	for i in rim.size():
		var a := rim[i].lerp(rim[(i + 1) % rim.size()], 0.5)
		var inward := (middle - a).normalized()
		var along := (rim[(i + 1) % rim.size()] - rim[i])
		# Only at the two ends, which are what a racer comes to, stand plates on end.
		var end := absf(inward.y) > 0.45
		if made.randf() < (0.85 if end else 0.5):
			var long := made.randf_range(3.0, 6.0)
			var wide := minf(along.length() * 0.9, 5.5)
			var side := along.normalized() * wide * 0.5
			var hinge := a - inward * 0.6
			var up := made.randf_range(1.2, 3.0) if end and made.randf() < 0.6 else -made.randf_range(1.5, long * 0.8)
			var tip := hinge + inward * long * 0.8
			var c := [hinge - side, hinge + side, tip + side * made.randf_range(0.4, 1.0), tip - side * made.randf_range(0.4, 1.0)]
			var tops := [place.call(c[0], 0.12), place.call(c[1], 0.12), place.call(c[2], up + 0.1), place.call(c[3], up + 0.1)]
			var under := [place.call(c[0], -0.7), place.call(c[1], -0.7), place.call(c[2], up - 0.7), place.call(c[3], up - 0.7)]
			var up_way: Vector3 = place.call(a, 1.0) - place.call(a, 0.0)
			quad(to, tops[0], tops[1], tops[2], tops[3], up_way, Color("3c4254"))
			quad(to, under[0], under[1], under[2], under[3], -up_way, Color("262a36"))
			var heart_of: Vector3 = (tops[0] + tops[2] + under[0] + under[2]) * 0.25
			for k: int in [1, 2, 3]:
				var n := (k + 1) % 4
				quad(to, tops[k], tops[n], under[n], under[k], (tops[k] + under[n]) * 0.5 - heart_of, Color("ff7a1e") if k == 2 else Color("9aa2b2"), GLOWS if k == 2 else PLAIN)
		# Beams that held it, bent up or down.
		for beam in made.randi_range(0, 2):
			var from := rim[i].lerp(rim[(i + 1) % rim.size()], made.randf_range(0.15, 0.85)) - inward * 0.5
			var way := inward.rotated(made.randf_range(-0.4, 0.4))
			var bends := made.randf_range(-1.6, 1.4) if not end else made.randf_range(0.5, 1.9)
			var at: Vector3 = place.call(from, -0.9)
			var high := -0.9
			var step := made.randf_range(1.2, 2.2)
			for k in 3:
				from += way * step
				high += bends * k * 0.9
				var next: Vector3 = place.call(from, high)
				bar(to, at, next, 0.55 - k * 0.1, Color("8a5236") if k < 2 else Color("ff8a2a"), PLAIN if k < 2 else GLOWS)
				at = next
	return to.commit()


## A few slabs of road with torn edges, about 8 m wide.
static func slabs(made: RandomNumberGenerator) -> Array[ArrayMesh]:
	var all: Array[ArrayMesh] = []
	for number in 4:
		var to := start()
		var ring := PackedVector2Array()
		for i in 7:
			ring.append(Vector2.from_angle(TAU * i / 7.0 + made.randf_range(-0.3, 0.3)) * made.randf_range(3.6, 6.4))
		for i in 7:
			var a := ring[i]
			var b := ring[(i + 1) % 7]
			tri(to, Vector3(0.0, 0.7, 0.0), Vector3(a.x, 0.7, a.y), Vector3(b.x, 0.7, b.y), Vector3.UP, Color("3c4254"))
			tri(to, Vector3(0.0, -0.7, 0.0), Vector3(a.x, -0.7, a.y), Vector3(b.x, -0.7, b.y), Vector3.DOWN, Color("262a36"))
			quad(to, Vector3(a.x, 0.7, a.y), Vector3(b.x, 0.7, b.y), Vector3(b.x, -0.7, b.y), Vector3(a.x, -0.7, a.y), Vector3(a.x + b.x, 0.0, a.y + b.y), Color("ff7a1e") if i % 3 == 0 else Color("8a92a2"), GLOWS if i % 3 == 0 else PLAIN)
		all.append(to.commit())
	return all


# --- Lightning ---

## Arcs of electricity over a spot of road, `reach` m round 0.
static func arcs(reach: float, number: int) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = number
	var to := start()
	for i in 9:
		var way := Vector3(cos(TAU * i / 9.0 + made.randf()), 0.0, sin(TAU * i / 9.0 + made.randf()))
		var at := way * reach * made.randf_range(0.1, 0.4) + Vector3.UP * 0.4
		for k in 5:
			var next := way * reach * lerpf(0.35, 1.0, (k + 1) / 5.0) + Vector3(made.randf_range(-1.3, 1.3), 0.4 + made.randf_range(0.0, 3.4) * (1.0 - k / 5.0), made.randf_range(-1.3, 1.3))
			_stroke(to, at, next, 0.13)
			at = next
	for i in 3:
		var at := Vector3(made.randf_range(-2.0, 2.0), 0.3, made.randf_range(-2.0, 2.0))
		for k in 5:
			var next := at + Vector3(made.randf_range(-1.6, 1.6), made.randf_range(1.6, 3.6), made.randf_range(-1.6, 1.6))
			_stroke(to, at, next, 0.16 - k * 0.022)
			at = next
	return to.commit()


## A bolt from high up down to 0, with branches. It is this much wider than its core.
static func bolt(more: float, number: int) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = number
	var to := start()
	var at := Vector3(made.randf_range(-60.0, 60.0), 520.0, made.randf_range(-60.0, 60.0))
	while at.y > 0.5:
		var next := at + Vector3.DOWN * made.randf_range(16.0, 40.0)
		var off := minf(next.y, 90.0) / 90.0 * 13.0
		next = Vector3(at.x * clampf(next.y / at.y, 0.0, 1.0) + made.randf_range(-off, off), maxf(next.y, 0.0), at.z * clampf(next.y / at.y, 0.0, 1.0) + made.randf_range(-off, off))
		if next.y < 1.0:
			next = Vector3.ZERO
		_stroke(to, at, next, 0.5 * more)
		if made.randf() < 0.4 and next.y > 30.0:
			var way := Vector3(made.randf_range(-1.0, 1.0), -0.7, made.randf_range(-1.0, 1.0)).normalized()
			var tip := next
			for i in 4:
				var on := tip + way * made.randf_range(9.0, 20.0) + Vector3(made.randf_range(-5.0, 5.0), made.randf_range(-6.0, 2.0), made.randf_range(-5.0, 5.0))
				_stroke(to, tip, on, (0.3 - i * 0.06) * more)
				tip = on
		at = next
	return to.commit()


static func _stroke(to: SurfaceTool, from: Vector3, end: Vector3, half: float) -> void:
	var way := (end - from).normalized()
	var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * half
	var v := way.cross(u.normalized()) * half
	for wide: Vector3 in [u, v]:
		for corner: Vector3 in [from - wide, from + wide, end + wide, from - wide, end + wide, end - wide]:
			to.set_normal(Vector3.UP)
			to.add_vertex(corner)


# --- Dust and the like ---

static func dust_of(id: String) -> Color:
	return Color(DUST.get(id, "8a8480") as String)


## A cloud of dust of the kind the player picked for smoke.
static func cloud(color: Color, amount: int, life: float, size: float, once := false) -> CPUParticles3D:
	var bits := Smoke.dust(color)
	bits.emitting = false
	bits.amount = amount
	bits.lifetime = life
	bits.one_shot = once
	bits.explosiveness = 0.9 if once else 0.0
	if bits.mesh is QuadMesh:
		(bits.mesh as QuadMesh).size = Vector2.ONE * size
		(bits.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("near", Vector2(5.0, 18.0))
	else:
		(bits.mesh as BoxMesh).size = Vector3.ONE * size * 0.2
	bits.spread = 180.0
	return bits


## A wisp of dust or snow that the wind draws out along Y, thin at its edges.
static func wisp(color: Color) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LONG := 9
	for flat: Array in [[Vector3.RIGHT, 1.9], [Vector3.BACK, 1.1]]:
		var lines: Array[PackedVector3Array] = []
		for edge: float in [-1.0, 0.0, 1.0]:
			var line := PackedVector3Array()
			for i in LONG:
				var t := i / (LONG - 1.0)
				line.append(Vector3(sin(t * 5.0) * 0.5, (t - 0.5) * 19.0, cos(t * 4.0) * 0.3) + flat[0] * flat[1] * edge * (0.55 + 0.45 * sin(t * 9.0 + edge)))
			lines.append(line)
		for side: int in [0, 2]:
			for i in LONG - 1:
				for corner: Array in [[1, i], [side, i], [side, i + 1], [1, i], [side, i + 1], [1, i + 1]]:
					var t: float = corner[1] / (LONG - 1.0)
					to.set_color(Color(color.srgb_to_linear(), sin(t * PI) * color.a if corner[0] == 1 else 0.0))
					to.add_vertex(lines[corner[0]][corner[1]])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 6.0
	paint.distance_fade_max_distance = 24.0
	to.set_material(paint)
	return to.commit()


## Bits that fly: sparks, drops, chips and leaves.
static func bits(color: Color, amount: int, life: float, size: Vector3, slow: float, fast: float, once: bool) -> CPUParticles3D:
	var made := ShipWreck._particles(color, amount, life, 1.0, slow, fast, once)
	made.emitting = false
	(made.mesh as BoxMesh).size = size
	return made


## Steam or flames that always rise from 0, as life.gd makes them: how many puffs, how big,
## how far they rise and in how long. See shaders/puff.gdshader for the rest.
static func steam(count: int, size: float, rise: float, seconds: float, look: Dictionary) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var paint := ShaderMaterial.new()
	paint.shader = Life.PUFF
	for key: String in look:
		paint.set_shader_parameter(key, look[key])
	quad.material = paint
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = count
	for i in count:
		multi.set_instance_transform(i, Transform3D())
		multi.set_instance_custom_data(i, Color((i + 0.5 * fposmod(i * 0.618, 1.0)) / count, size, rise, seconds))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-rise, -size, -rise), Vector3(rise * 2.0, rise * 1.5 + size * 4.0, rise * 2.0))
	return node


## A dark spot on the road, 1 m round 0: a scorch mark if it is ragged, or a shadow.
static func spot(ragged: float, number: int, dark: float) -> ArrayMesh:
	var made := RandomNumberGenerator.new()
	made.seed = number
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, dark], [0.55, dark * 0.9], [1.0, 0.0]]
	var points: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for i in 18:
		var far := made.randf_range(1.0 - ragged, 1.0)
		for ring in 3:
			points[ring].append(Vector3(cos(TAU * i / 18.0), 0.0, sin(TAU * i / 18.0)) * rings[ring][0] * far)
	for ring in 2:
		for i in 18:
			var next := (i + 1) % 18
			for corner: Array in [[ring, i], [ring + 1, i], [ring + 1, next], [ring, i], [ring + 1, next], [ring, next]]:
				to.set_color(Color(0.012, 0.012, 0.016, rings[corner[0]][1]))
				to.set_normal(Vector3.UP)
				to.add_vertex(points[corner[0]][corner[1]])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = -1
	to.set_material(paint)
	return to.commit()
