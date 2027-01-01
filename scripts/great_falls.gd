class_name GreatFalls
extends Node3D
## What the weather "Great falls" brings along: cliffs taller than any other, each with a river
## that falls off it in two steps. One stands straight ahead wherever the road comes up to a bend,
## so that it grows at the end of every straight and the road swings away in front of it. Only to
## look at, and never near a road. The land and all that grows on it keep clear of them.

const WATER := preload("res://shaders/great_falls.gdshader")
const SPRAY := preload("res://shaders/falls_spray.gdshader")
const MIST := preload("res://shaders/valley_mist.gdshader")
## How high a cliff is (m). Then what it takes up: half as wide as it is beside its water, how far
## it reaches out in front of that, and the same for the mountain behind it. And how far from the
## middle of any road it stays.
const HIGH := Vector2(1080.0, 1280.0)
const HALF := 350.0
const FRONT := 165.0
const BEHIND := -60.0
const HALF_BACK := 560.0
const BACK := -460.0
const CLEAR := 125.0
## Where there is no room for the mountain, this much of it is left. It has to be so much closer for it (m).
const SLIM := 0.625
const SLIM_COST := 400.0
## One that stands further ahead than this (m) is larger, up to so many times.
const FAR := 1300.0
const LARGEST := 1.6
## Bends that turn at least this much (degrees) have one ahead of them, so far behind their start.
const BENDS := 30.0
const AHEAD := Vector2(450.0, 3300.0)
const STEP := 70.0
## It may look past the road by this much (degrees), for so many metres closer a degree. Far off
## it only looks back along the road, as its shoulder would hide the water.
const LOOKS: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0]
const LOOKS_COST := 6.0
## Wide bends, from this radius on (m), have more all along their outside, so many degrees apart.
const WIDE := 600.0
const BESIDE := 50.0
const APART := 850.0
## How wide the water is (m), and how high the ledge in the middle of its way down is, as a share.
const RIVER := 250.0
const LEDGE := 0.38
## In front of each the land is taken away down to this far below the road (m), until this close
## to the road and at the most so far, and so is what would hide it from the road that leads up to
## it. PART: the squares it is kept clear in.
const BELOW := 34.0
const TO_ROAD := 46.0
const DEEPEST := 620.0
const PART := 110.0
## The mist in the valleys: how far below the road (m), in squares of this size, and how many of
## them it goes out to both sides.
const MIST_BELOW := 25.0
const MIST_PART := 84.0
const MIST_WIDE := 6
## The colors of the cliffs: grey rock, the red bands in it, what grows on it and what is wet.
const ROCK: Array[Color] = [Color("5f6694"), Color("747cab"), Color("9098c0"), Color("505684")]
const BANDS: Array[Color] = [Color("c25c85"), Color("9a3562"), Color("a84874")]
const GROWN: Array[Color] = [Color("22c4a7"), Color("2fb39c"), Color("168980")]
const WET: Array[Color] = [Color("3c4a78"), Color("2f5f7c"), Color("424962")]


## Where they stand along a lap, each as {at, faces, side, big, back, high, low, deep, from, seed}: the
## foot of its water from above, which way the water looks, and the way across it. back is SLIM or 1. from is where
## the road that leads up to it begins to turn away.
static func places(lap: TrackLayout) -> Array[Dictionary]:
	var road := PackedVector2Array()
	var heights := PackedFloat32Array()
	for way in lap.roads():
		for i in int(way.length / 45.0):
			var p := way.point(i * 45.0, 0.0, 0.0)
			road.append(Vector2(p.x, p.z))
			heights.append(p.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([lap.shape(), "falls"])
	var found: Array[Dictionary] = []
	for i in lap.pieces.size():
		var turn := deg_to_rad(lap.pieces[i].get("turn", 0.0))
		if lap.pieces[i].get("type", "") != "turn" or absf(turn) < deg_to_rad(BENDS) or lap.pieces[i].get("tunnel", false):
			continue
		var from := lap.frame_at(lap.piece_start[i])
		var at := Vector2(from.origin.x, from.origin.z)
		var ahead := Vector2(-from.basis.z.x, -from.basis.z.z).normalized()
		var first := _best(at, ahead, road, found)
		if first.is_empty():
			continue
		first.from = at
		_add_place(found, first, road, heights, rng)
		var radius: float = lap.piece_length[i] / absf(turn)
		if radius < WIDE:
			continue
		var middle := at + ahead.rotated(signf(turn) * PI / 2.0) * radius
		var out := (at - middle).normalized()
		var begins: float = absf(out.angle_to(first.at - middle))
		var away := radius + CLEAR + FRONT + 20.0
		for k in range(1, 4):
			var round := begins + deg_to_rad(BESIDE) * k
			var spot := out.rotated(signf(turn) * round)
			if round < absf(turn) + 0.3 and _is_free(middle + spot * away, -spot, 1.0, 1.0, road, found):
				_add_place(found, {"at": middle + spot * away, "faces": -spot, "big": 1.0, "back": 1.0, "from": middle + spot * away}, road, heights, rng)
	return found


## The best place on the line ahead: the closer the better, and looking back along it.
static func _best(at: Vector2, ahead: Vector2, road: PackedVector2Array, others: Array[Dictionary]) -> Dictionary:
	var best := {}
	var least := INF
	for k in int((AHEAD.y - AHEAD.x) / STEP):
		var far := AHEAD.x + k * STEP
		if far >= least:
			break
		var big := clampf(far / FAR, 1.0, LARGEST)
		for back: float in [1.0, SLIM]:
			for looks in LOOKS:
				var cost := far + absf(looks) * LOOKS_COST + (SLIM_COST if back < 1.0 else 0.0)
				if far > FAR and absf(looks) > 15.0:
					continue
				if cost < least and _is_free(at + ahead * far, (-ahead).rotated(deg_to_rad(looks)), big, back, road, others):
					least = cost
					best = {"at": at + ahead * far, "faces": (-ahead).rotated(deg_to_rad(looks)), "big": big, "back": back}
	return best


static func _is_free(at: Vector2, faces: Vector2, big: float, back: float, road: PackedVector2Array, others: Array[Dictionary]) -> bool:
	for other in others:
		if at.distance_squared_to(other.at) < APART * APART:
			return false
	var side := Vector2(-faces.y, faces.x)
	for p in road:
		var off := p - at
		if absf(off.x) > 860.0 * big or absf(off.y) > 860.0 * big:
			continue
		var out := off.dot(faces)
		var across := absf(off.dot(side))
		if _outside(across, out, HALF * big, BEHIND * big, FRONT * big + CLEAR * (big - 1.0)) < CLEAR or _outside(across, out, HALF_BACK * back * big, BACK * back * big, BEHIND * big) < CLEAR:
			return false
	return true


## How far outside of a box a spot is, which reaches so far to both sides and out from `a` to `b`.
static func _outside(across: float, out: float, half: float, a: float, b: float) -> float:
	return Vector2(maxf(across - half, 0.0), maxf(maxf(out - b, a - out), 0.0)).length()


static func _add_place(found: Array[Dictionary], place: Dictionary, road: PackedVector2Array, heights: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var at: Vector2 = place.at
	var faces: Vector2 = place.faces
	place.side = Vector2(-faces.y, faces.x)
	place.high = rng.randf_range(HIGH.x, HIGH.y) * place.big
	place.seed = rng.randi()
	var low := INF
	var deep := DEEPEST
	for i in road.size():
		var off := road[i] - at
		if off.length_squared() < 1400.0 * 1400.0:
			low = minf(low, heights[i])
		if off.dot(faces) > 0.0 and absf(off.dot(place.side)) < RIVER * 0.7 * place.big:
			deep = minf(deep, off.dot(faces) - TO_ROAD)
	place.low = low - BELOW
	place.deep = deep
	found.append(place)


## The middles of the squares that one and the open land in front of it take up.
static func ground_of(fall: Dictionary) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var out: float = BACK * fall.back * fall.big + PART * 0.5
	while out < fall.deep:
		var half: float = (HALF_BACK * fall.back if out < BEHIND * fall.big else HALF if out < FRONT * fall.big else RIVER * 0.6) * fall.big
		for i in range(-9, 10):
			if absf(i * PART) <= half:
				spots.append(fall.at + fall.faces * out + fall.side * i * PART)
		out += PART
	var way: Vector2 = fall.from - fall.at
	for k in int(way.length() / PART):
		for i in range(-1, 2):
			spots.append(fall.at + way.normalized() * k * PART + way.normalized().orthogonal() * i * PART * 0.9)
	return spots


## How high the land may be at a place: as low as the foot of the water in front of it, and up
## steeply from there.
static func basin(fall: Dictionary, x: float, z: float) -> float:
	var at := Vector2(x, z)
	var off: Vector2 = at - fall.at
	var past := _outside(absf(off.dot(fall.side)), off.dot(fall.faces), RIVER * 0.7 * fall.big, BEHIND, fall.deep)
	past = minf(past, at.distance_to(Geometry2D.get_closest_point_to_segment(at, fall.at, fall.from)) - RIVER * 0.5)
	return fall.low + maxf(past, 0.0) * 1.5


func build(lap: TrackLayout, rock: Material) -> void:
	var water := ShaderMaterial.new()
	water.shader = WATER
	var spray := ShaderMaterial.new()
	spray.shader = SPRAY
	for fall in lap.falls():
		var rng := RandomNumberGenerator.new()
		rng.seed = fall.seed
		var node := Node3D.new()
		add_child(node)
		node.transform = Transform3D(Basis(Vector3(-fall.side.x, 0.0, -fall.side.y), Vector3.UP, Vector3(fall.faces.x, 0.0, fall.faces.y)), Vector3(fall.at.x, fall.low, fall.at.y)).scaled_local(Vector3(fall.big, 1.0, fall.big))
		# One shoulder is higher than the other.
		var taller := rng.randf_range(0.0, 0.08)
		for part: Array in [[_cliff(rng, fall.high, fall.back, taller), rock], [_river(rng, fall.high, taller), water], [_spray(rng, fall.high), spray]]:
			var one := MeshInstance3D.new()
			one.mesh = part[0]
			one.material_override = part[1]
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(one)
			ToCard.sent(one.mesh.surface_get_array_len(0) * 36)


## The cliff, with its water at z 0 and looking along z: shoulders on both sides of a hollow, where
## the rim is lower, and the ledge that the water lands on.
static func _cliff(rng: RandomNumberGenerator, high: float, back: float, taller: float) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Across, how far out at the foot, and how high the rim is there.
	var outline: Array[Vector3] = []
	for p: Vector3 in [Vector3(-460, -85, 0.77), Vector3(-345, 5, 0.91 + taller), Vector3(-300, 85, 0.945 + taller), Vector3(-240, 140, 0.95 + taller), Vector3(-190, 130, 0.945 + taller), Vector3(-150, 40, 0.92),
			Vector3(-110, -14, 0.865), Vector3(-55, -22, 0.86), Vector3(0, -26, 0.86), Vector3(55, -22, 0.86), Vector3(110, -14, 0.865),
			Vector3(150, 40, 0.93), Vector3(190, 120, 1.01 - taller), Vector3(245, 145, 1.02 - taller), Vector3(300, 75, 1.01 - taller), Vector3(345, 0, 0.97 - taller), Vector3(470, -90, 0.79),
			Vector3(545, -230, 0.58), Vector3(420, -400, 0.66), Vector3(200, -445, 0.8), Vector3(-40, -450, 0.82), Vector3(-260, -430, 0.78), Vector3(-460, -370, 0.62), Vector3(-550, -210, 0.55)]:
		var inner := absf(p.x) < 120.0 and p.y > -100.0
		if p.y < -80.0:
			# What is left of the mountain is higher.
			p = Vector3(p.x * back, p.y * back, lerpf(0.9, p.z, inverse_lerp(SLIM * 0.8, 1.0, back)))
		outline.append(p + Vector3(0.0 if inner else rng.randf_range(-12.0, 12.0), 0.0 if inner else rng.randf_range(-14.0, 14.0), 0.0 if inner else rng.randf_range(-0.01, 0.01)))
	_add_rock(to, rng, outline, high, Vector3(0.0, 0.855, -130.0), 0.15)
	var ledge: Array[Vector3] = []
	for p: Vector3 in [Vector3(-178, 20, LEDGE + 0.04), Vector3(-150, 66, LEDGE + 0.02), Vector3(-90, 80, LEDGE), Vector3(0, 86, LEDGE - 0.004), Vector3(90, 80, LEDGE), Vector3(150, 62, LEDGE + 0.015),
			Vector3(178, 15, LEDGE + 0.05), Vector3(120, -60, LEDGE + 0.03), Vector3(-120, -60, LEDGE + 0.03)]:
		ledge.append(p + Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(-5.0, 5.0), 0.0))
	_add_rock(to, rng, ledge, high, Vector3(0.0, LEDGE + 0.004, 0.0), 0.05)
	return to.commit()


## Rock in layers, thick grey ones and thin red ones that stick out a little. `outline` is its
## foot from above, with how high it is there as a share of `high`.
static func _add_rock(to: SurfaceTool, rng: RandomNumberGenerator, outline: Array[Vector3], high: float, top: Vector3, taper: float) -> void:
	var count := outline.size()
	var layers := PackedFloat32Array([0.0])
	while layers[-1] < high * 1.2:
		layers.append(layers[-1] + (rng.randf_range(64.0, 128.0) if layers.size() % 2 else rng.randf_range(22.0, 38.0)))
	# The two edges of each layer, one above the other, all the way round.
	var rows: Array[PackedVector3Array] = []
	var wave := rng.randf() * TAU
	for j in layers.size() - 1:
		var shift := PackedFloat32Array()
		for i in count:
			shift.append((rng.randf_range(-15.0, 15.0) if j % 2 == 0 else -9.0) * (0.35 if absf(outline[i].x) < 120.0 else 1.0))
		for edge in 2:
			var row := PackedVector3Array()
			for i in count:
				var up := minf(layers[j + edge] + 9.0 * sin(i * 1.3 + wave) * signf(j + edge), outline[i].z * high)
				var foot := Vector2(outline[i].x, outline[i].y)
				var inward := Vector2(top.x, top.z) - foot
				foot += inward * taper * pow(up / high, 1.3) + inward.normalized() * shift[i]
				row.append(Vector3(foot.x, up, foot.y))
			rows.append(row)
	for k in rows.size() - 1:
		for i in count:
			var n := (i + 1) % count
			var corners: Array[Vector3] = [rows[k][i], rows[k][n], rows[k + 1][n], rows[k + 1][i]]
			if corners[2].y - corners[1].y < 0.1 and corners[3].y - corners[0].y < 0.1 and (k % 2 == 0 or corners[0].y >= outline[i].z * high - 0.1 and corners[1].y >= outline[n].z * high - 0.1):
				continue
			var near := absf(outline[i].x + outline[n].x) * 0.5
			var color: Color
			if (k / 2) % 2 == 1:
				color = BANDS[rng.randi() % BANDS.size()]
			elif near < 130.0 and outline[i].y > -100.0:
				color = WET[rng.randi() % WET.size()]
			elif rng.randf() < (0.34 if near < 200.0 else 0.12):
				color = GROWN[rng.randi() % GROWN.size()]
			else:
				color = ROCK[rng.randi() % ROCK.size()]
			_add_face(to, [corners[0], corners[2], corners[1]], color)
			_add_face(to, [corners[0], corners[3], corners[2]], color)
	var peak := Vector3(top.x, top.y * high, top.z)
	for i in count:
		_add_face(to, [rows[-1][i], peak, rows[-1][(i + 1) % count]], GROWN[rng.randi() % GROWN.size()])


static func _add_face(to: SurfaceTool, corners: Array[Vector3], color: Color) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	to.set_normal(normal)
	to.set_color(color.srgb_to_linear())
	to.set_uv(Vector2(1.0, 0.0))
	for corner in corners:
		to.add_vertex(corner)


## The water: over the rim and down to the ledge, from there to the foot, and a thin one at the
## side. UV is in metres across and down its way, UV2 across it and down it from 0 to 1.
static func _river(rng: RandomNumberGenerator, high: float, taller: float) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_sheet(to, rng, 0.0, RIVER * 0.86, [Vector2(-90, 0.867), Vector2(-26, 0.866), Vector2(2, 0.855), Vector2(14, 0.82), Vector2(21, 0.74), Vector2(25, 0.6), Vector2(27, LEDGE)], high, 0.0)
	_add_sheet(to, rng, 0.0, RIVER, [Vector2(16, LEDGE + 0.008), Vector2(84, LEDGE + 0.006), Vector2(98, LEDGE - 0.02), Vector2(107, LEDGE - 0.1), Vector2(112, LEDGE * 0.4), Vector2(115, -0.02)], high, 620.0)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var rim := 0.995 - taller if side > 0.0 else 0.93 + taller
	_add_sheet(to, rng, side * 206.0, 42.0, [Vector2(50, rim), Vector2(100, rim - 0.005), Vector2(122, rim - 0.03), Vector2(134, rim - 0.1), Vector2(150, 0.5), Vector2(163, -0.02)], high, 300.0)
	return to.commit()


static func _add_sheet(to: SurfaceTool, rng: RandomNumberGenerator, x: float, wide: float, way: Array[Vector2], high: float, run: float) -> void:
	var strands := maxi(int(wide / 18.0), 3)
	var out := PackedFloat32Array()
	for i in strands + 1:
		out.append(rng.randf_range(-7.0, 7.0) if strands > 3 else 0.0)
	var long := PackedFloat32Array([0.0])
	for k in way.size() - 1:
		long.append(long[-1] + Vector2(way[k].x, way[k].y * high).distance_to(Vector2(way[k + 1].x, way[k + 1].y * high)))
	for k in way.size() - 1:
		for i in strands:
			var corners: Array[Array] = []
			for c: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var across := float(c.x) / strands
				var loose := smoothstep(0.0, 2.0, float(c.y))
				corners.append([Vector3(x + (across - 0.5) * wide, way[c.y].y * high, way[c.y].x + out[c.x] * loose), Vector2(across * wide + x, long[c.y] + run), Vector2(across, long[c.y] / long[-1])])
			for half: Array in [[0, 2, 1], [0, 3, 2]]:
				var normal: Vector3 = (corners[half[2]][0] - corners[half[0]][0]).cross(corners[half[1]][0] - corners[half[0]][0]).normalized()
				for c: int in half:
					to.set_normal(normal)
					to.set_uv(corners[c][1])
					to.set_uv2(corners[c][2])
					to.add_vertex(corners[c][0])


## Clouds of spray that roll away from where the water comes down. The shader moves them: UV and
## UV2.x are where each comes from, and UV2.y is when.
static func _spray(rng: RandomNumberGenerator, high: float) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var upper := i < 8
		var from := Vector3(rng.randf_range(-0.5, 0.5) * RIVER, high * LEDGE - 12.0, 84.0) if upper else Vector3(rng.randf_range(-0.66, 0.66) * RIVER, rng.randf_range(-20.0, 10.0), rng.randf_range(95.0, 125.0))
		var wide := rng.randf_range(36.0, 60.0) if upper else rng.randf_range(56.0, 92.0)
		var phase := (i + rng.randf()) / 26.0 * 3.0
		for v: Vector3 in DustDevils._ball(rng):
			to.set_uv(Vector2(from.x, from.y))
			to.set_uv2(Vector2(from.z, phase))
			to.set_normal(v.normalized())
			to.add_vertex(v * wide)
	var mesh := to.commit()
	# The corners themselves all lie round the middle.
	mesh.custom_aabb = AABB(Vector3(-340.0, -80.0, -60.0), Vector3(680.0, high * 0.6 + 80.0, 440.0))
	return mesh


## The top of the mist that fills the valleys, for the weather. It lies where the road goes along a
## wall or high up, so that there is something to look down on: elsewhere the haze is enough.
## `ground` tells how high the land is at a place, and air and thick are the color and the thickness
## of the haze.
static func mist_over(lap: TrackLayout, ground: Callable, air: Color, thick: float) -> MeshInstance3D:
	# How low the road is round each corner of the squares.
	var lows := {}
	var seen := {}
	for way in lap.roads():
		for i in int(way.length / 60.0):
			var p := way.point(i * 60.0, 0.0, 0.0)
			var here := Vector2i(roundi(p.x / MIST_PART), roundi(p.z / MIST_PART))
			var leans := absf(way.frame_at(i * 60.0).basis.x.y) > 0.6
			for x in range(-MIST_WIDE, MIST_WIDE + 1):
				for z in range(-MIST_WIDE, MIST_WIDE + 1):
					var corner := here + Vector2i(x, z)
					lows[corner] = minf(lows.get(corner, INF), p.y - MIST_BELOW)
					if leans:
						seen[corner] = true
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var land := {}
	for corner: Vector2i in lows:
		land[corner] = ground.call(corner.x * MIST_PART, corner.y * MIST_PART) if ground.is_valid() else -INF
	for corner: Vector2i in lows:
		var square: Array[Vector2i] = [corner, corner + Vector2i(1, 0), corner + Vector2i(1, 1), corner + Vector2i(0, 1)]
		if not square.all(func(c: Vector2i) -> bool: return seen.has(c)) or square.all(func(c: Vector2i) -> bool: return land[c] > lows[c] + 8.0):
			continue
		for i: int in [0, 1, 2, 0, 2, 3]:
			to.add_vertex(Vector3(square[i].x * MIST_PART, lows[square[i]], square[i].y * MIST_PART))
	var paint := ShaderMaterial.new()
	paint.shader = MIST
	paint.set_shader_parameter("air", air)
	paint.set_shader_parameter("thick", thick)
	var node := MeshInstance3D.new()
	node.mesh = to.commit()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
