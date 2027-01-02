class_name AcidPools
extends FarThing
## What the weather "Sulphur rain" brings along: black mountains of old mineral, each a stack of round
## basins full of acid that spill over into the next. One stands ahead wherever the road comes up to
## a bend, where there is room. Only to look at, and never near a road. They stay with the weather
## turned off.

const PAINT := preload("res://shaders/acid_pools.gdshader")
## How high one is and how far its foot reaches from its middle (m), and how much smaller or larger
## it may be.
const HIGH := 1250.0
const FOOT := 820.0
const SIZES := Vector2(0.6, 1.5)
## How far its foot stays from the middle of any road (m), two of them from each other, and how many
## there are at the most.
const CLEAR := 430.0
const APART := 2600.0
const MOST := 7
## No more bends than this are tried, as a very long track has hundreds.
const TRIES := 24
## Bends that turn at least this much (degrees) have one ahead of them, so far behind their start.
const BENDS := 50.0
const AHEAD := Vector2(700.0, 3600.0)
## A bend that has one this close (m) and no further to the side than this (degrees) needs no other.
const SEEN := Vector2(4200.0, 24.0)
const STEP := 100.0
const LOOKS: Array[float] = [0.0, 6.0, -6.0, 12.0, -12.0, 20.0, -20.0]
## The basins: how many rows of them, and how wide they are at the foot and on top (m).
const ROWS := 10
const WIDE := Vector2(180.0, 118.0)
const CORNERS := 14
## The acid from the foot to the top, and the mineral from the rim of a basin down.
const ACID: Array[Color] = [Color("62a00c"), Color("78bc0c"), Color("8cd40e"), Color("a0e614"), Color("b2ee22"), Color("c2f030")]
const ROCK: Array[Color] = [Color("8a7f2e"), Color("54481f"), Color("2f2716"), Color("17140d")]
## What is between the basins.
const CORE := Color("14130b")
## What marks acid that only hangs there, so that not all of them glitter.
const HANGS := 0.75
## How many different ones there are. The rest are turned and stretched.
const KINDS := 2
## The land it takes up is kept clear in squares of this size (m).
const PART := 200.0

var _paint := ShaderMaterial.new()


## Where they stand round a lap, each as {at, big, turn}: its middle from above.
static func places(lap: TrackLayout) -> Array[Dictionary]:
	var road := PackedVector2Array()
	for way in lap.roads():
		for i in int(way.length / 90.0):
			var p := way.point(i * 90.0, 0.0, 0.0)
			road.append(Vector2(p.x, p.z))
	# The bends at the end of the longest ways straight ahead come first: [how long that is, the piece].
	var bends: Array[Vector2] = []
	var straight := 0.0
	for i in lap.pieces.size() * 2:
		var piece: Dictionary = lap.pieces[i % lap.pieces.size()]
		if piece.get("type", "") != "turn":
			straight += lap.piece_length[i % lap.pieces.size()]
			continue
		if i >= lap.pieces.size() and absf(piece.get("turn", 0.0)) >= BENDS:
			bends.append(Vector2(straight, i - lap.pieces.size()))
		straight = 0.0
	bends.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x > b.x)
	var found: Array[Dictionary] = []
	for bend in bends.slice(0, TRIES):
		if found.size() == MOST:
			break
		var from := lap.frame_at(lap.piece_start[int(bend.y)])
		var at := Vector2(from.origin.x, from.origin.z)
		var ahead := Vector2(-from.basis.z.x, -from.basis.z.z).normalized()
		if found.any(func(one: Dictionary) -> bool: return one.at.distance_to(at) < SEEN.x and absf(ahead.angle_to(one.at - at)) < deg_to_rad(SEEN.y)):
			continue
		var best := {}
		var most := 0.0
		for k in int((AHEAD.y - AHEAD.x) / STEP):
			for looks in LOOKS:
				var far := AHEAD.x + k * STEP
				var spot := at + ahead.rotated(deg_to_rad(looks)) * far
				var big := _room(spot, road, found)
				var worth := pow(big, 1.4) / far * (1.0 - absf(looks) / 45.0)
				if worth > most:
					most = worth
					best = {"at": spot, "big": big, "turn": at.angle_to_point(spot)}
		if best:
			found.append(best)
	return found


## How large one can be at a spot, and 0 if there is no room.
static func _room(at: Vector2, road: PackedVector2Array, others: Array[Dictionary]) -> float:
	for other in others:
		if at.distance_to(other.at) < APART:
			return 0.0
	var near := INF
	for p in road:
		near = minf(near, p.distance_squared_to(at))
	var big := (sqrt(near) - CLEAR - WIDE.x) / FOOT
	return 0.0 if big < SIZES.x else minf(big, SIZES.y)


## The middles of the squares that one takes up.
static func ground_of(one: Dictionary) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var wide: float = FOOT * one.big + WIDE.x
	var many := int(wide / PART)
	for x in range(-many, many + 1):
		for z in range(-many, many + 1):
			if Vector2(x, z).length() * PART < wide:
				spots.append(one.at + Vector2(x, z) * PART)
	return spots


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	_paint.shader = PAINT
	_paint.set_shader_parameter("sun", sun)
	_paint.set_shader_parameter("high", HIGH)
	var meshes: Array[ArrayMesh] = []
	for i in KINDS:
		meshes.append(_mountain(i + 3))
	var all := lap.pools()
	for i in all.size():
		var one := all[i]
		var node := MeshInstance3D.new()
		node.mesh = meshes[i % KINDS]
		node.material_override = _paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var low: float = lap.ground.call(one.at.x, one.at.y) if lap.ground.is_valid() else -40.0
		node.transform = Transform3D(Basis(Vector3.UP, one.turn).scaled(Vector3.ONE * one.big), Vector3(one.at.x, low, one.at.y))
		add_child(node)


func begin() -> void:
	_paint.set_shader_parameter("sun", weather._sun.basis.z)


func show_sky(there: float, _sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("mist", mist)


## One of them: rows of basins round its middle, each row higher and closer to it. Each basin is a
## column that goes down behind the rims of the row below.
static func _mountain(dice: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := HIGH / (ROWS - 1)
	var lean := Vector2.from_angle(rng.randf() * TAU) * 90.0
	# What is seen between the basins: a plain cone, a little way in.
	var before := PackedVector3Array()
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var wide := FOOT * pow(1.0 - t, 1.25) * 0.92 + 30.0
		var ring := PackedVector3Array()
		for i in 18:
			var at := Vector2.from_angle(i / 18.0 * TAU) * wide + lean * sin(t * PI)
			ring.append(Vector3(at.x, HIGH * t - 30.0, at.y))
		for i in 18 if before else 0:
			_add_four(to, ring[i], ring[(i + 1) % 18], before[(i + 1) % 18], before[i], CORE.lerp(_acid(t), 0.12), 0.0)
		before = ring
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var ring := FOOT * pow(1.0 - t, 1.25)
		var wide := lerpf(WIDE.x, WIDE.y, t)
		var many := 1 if ring < wide * 0.4 else maxi(roundi(TAU * ring / (wide * 1.45)), 3)
		for i in many:
			var turn := (i + 0.5 * (row % 2) + rng.randf_range(-0.2, 0.2)) / many * TAU
			var out := Vector2.from_angle(turn)
			var middle := out * ring * rng.randf_range(0.93, 1.07) + lean * sin(t * PI)
			var up := 20.0 + HIGH * t + rng.randf_range(-0.45, 0.45) * step
			_add_basin(to, rng, Vector3(middle.x, up, middle.y), wide * rng.randf_range(0.72, 1.3), step, out if many > 1 else Vector2.ZERO, t)
	return to.commit()


## The color of the acid, by how high up it is.
static func _acid(t: float) -> Color:
	var at := clampf(t, 0.0, 1.0) * (ACID.size() - 1)
	var i := mini(int(at), ACID.size() - 2)
	return ACID[i].lerp(ACID[i + 1], at - i)


## A bowl full of acid. `out` is the way out of the mountain: behind it nobody sees a wall.
static func _add_basin(to: SurfaceTool, rng: RandomNumberGenerator, middle: Vector3, wide: float, step: float, out: Vector2, t: float) -> void:
	# How far out (as a share) and up (m) its corners are: two for the pool, its rim, and its wall.
	const SHAPE: Array[Vector2] = [Vector2(0.55, -2.0), Vector2(0.9, -2.0), Vector2(0.95, 5.0), Vector2(1.03, 0.0), Vector2(1.02, -22.0), Vector2(0.9, -66.0), Vector2(0.66, -120.0)]
	var ways := PackedVector2Array()
	var wave := rng.randf() * TAU
	for i in CORNERS:
		var turn := (i + rng.randf_range(-0.15, 0.15)) / CORNERS * TAU
		ways.append(Vector2.from_angle(turn) * wide * (1.0 + 0.05 * sin(turn * 3.0 + wave) + rng.randf_range(-0.02, 0.02)))
	var rows: Array[PackedVector3Array] = []
	for shape in SHAPE:
		var row := PackedVector3Array()
		for way in ways:
			# The layers of the mineral are uneven.
			var down := shape.y * step / 120.0 * rng.randf_range(0.85, 1.2) if shape.y < -5.0 else shape.y
			row.append(middle + Vector3(way.x * shape.x, down, way.y * shape.x))
		rows.append(row)
	var acid := _acid(t + rng.randf_range(-0.07, 0.07))
	var next := _acid(t - 1.0 / (ROWS - 1))
	# The wall, lit by its own acid from above and by the pool under it from below.
	var walls: Array[Color] = [ROCK[0].lerp(acid, 0.25), ROCK[1], ROCK[2], ROCK[3].lerp(next.darkened(0.6), 0.6)]
	# It spills over at a few places, on the way out the most.
	var spills := out.rotated(rng.randf_range(-0.6, 0.6))
	for i in CORNERS:
		var n := (i + 1) % CORNERS
		_add_face(to, [middle + Vector3.DOWN * 2.0, rows[0][n], rows[0][i]], acid, 1.0)
		_add_four(to, rows[0][i], rows[0][n], rows[1][n], rows[1][i], acid.lerp(Color.WHITE, 0.08), 1.0)
		var faces := (ways[i] + ways[n]).normalized()
		if out and faces.dot(out) < -0.35:
			continue
		# It stands a little higher than the rim and runs over all of it.
		var bright := acid.lerp(Color.WHITE, 0.12)
		_add_four(to, rows[1][i], rows[1][n], rows[2][n], rows[2][i], bright, 1.0)
		_add_four(to, rows[2][i], rows[2][n], rows[3][n], rows[3][i], bright, 1.0)
		var half := rows[3][i].lerp(rows[4][i], 0.5)
		var half_next := rows[3][n].lerp(rows[4][n], 0.5)
		_add_four(to, rows[3][i], rows[3][n], half_next, half, acid, HANGS, 8.0)
		_add_four(to, half, half_next, rows[4][n], rows[4][i], walls[0], 0.0)
		for k in range(4, 6):
			_add_four(to, rows[k][i], rows[k][n], rows[k + 1][n], rows[k + 1][i], walls[k - 2], 0.0)
		var off := Vector3(faces.x, 0.0, faces.y) * 3.0
		if out and faces.dot(spills) > 0.94 or rng.randf() < 0.16:
			_add_spill(to, rng, rows[3][i] + off, rows[3][n] + off, step * 1.25, acid, acid.lerp(next, 0.6))
			continue
		# Elsewhere it only drips, and the mineral has grown down where it did before.
		for k in 2:
			var a := rows[3][i].lerp(rows[3][n], 0.5 * k + rng.randf_range(0.02, 0.12)) + off
			var b := rows[3][i].lerp(rows[3][n], 0.5 * k + rng.randf_range(0.34, 0.48)) + off
			var wet := rng.randf() < 0.85
			_add_face(to, [a, b, a.lerp(b, rng.randf_range(0.3, 0.7)) + Vector3.DOWN * step * rng.randf_range(0.2, 0.55)], acid if wet else walls[0], HANGS if wet else 0.0, 20.0)


## A stream that runs over the rim between two of its corners and down into the basin below.
static func _add_spill(to: SurfaceTool, rng: RandomNumberGenerator, left: Vector3, right: Vector3, long: float, color: Color, below: Color) -> void:
	# It gets thinner on its way, and a little wider again at the end: from where to where, and how far down.
	var at := rng.randf_range(0.4, 0.6)
	var run := 0.0
	var before: Array[Vector3] = [left.lerp(right, at - 0.36), left.lerp(right, at + 0.36)]
	for part: Array in [[0.22, 0.25, color], [0.14, 0.62, color], [0.2, 1.0, below]]:
		at += rng.randf_range(-0.05, 0.05)
		var down: Vector3 = Vector3.DOWN * long * part[1]
		var now: Array[Vector3] = [left.lerp(right, at - part[0]) + down, left.lerp(right, at + part[0]) + down]
		_add_four(to, before[0], before[1], now[1], now[0], part[2], 1.0, 20.0 + run)
		before = now
		run = long * part[1]


static func _add_four(to: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, wet: float, run := 0.0) -> void:
	_add_face(to, [a, b, c], color, wet, run)
	_add_face(to, [a, c, d], color, wet, run)


## UV: whether it is acid (1, or HANGS), and how far down it has run (m).
static func _add_face(to: SurfaceTool, corners: Array[Vector3], color: Color, wet: float, run := 0.0) -> void:
	to.set_normal((corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized())
	to.set_color(color.srgb_to_linear())
	var top := maxf(corners[0].y, maxf(corners[1].y, corners[2].y))
	for corner in corners:
		to.set_uv(Vector2(wet, run + top - corner.y))
		to.add_vertex(corner)
