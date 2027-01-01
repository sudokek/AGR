class_name SeaWall
extends FarThing
## What the weather "Bright gale" puts up: one gigantic white breakwater in a wide bow round the sea
## that the race is flown over, with a lighthouse at each end, and surf of the ocean behind it that
## bursts over its rim. It stands where the road looks at it the most, and far from all of it. A third
## lighthouse stands alone out at sea, for the road that leads away from the wall. Only to look at. It
## is two meshes, and no more.

const WALL := preload("res://shaders/sea_wall.gdshader")
const SURF := preload("res://shaders/sea_surf.gdshader")
## How high the rim is over the sea, half the way from end to end, and how far the middle of the bow
## lies behind that line (m).
const HIGH := 1300.0
const HALF := 4800.0
const SAG := 1326.0
## How far from the middle of any road it stays (m), and how low the sea is where there is none.
const CLEAR := 1080.0
const LOW := 105.0
## It is built of so many blocks, this far apart (m), with a rib in front of every second joint.
const BLOCKS := 33
const JOINT := 16.0
## Added to how far along the bow a spot is, so that it is above 0 all over the wall (m).
const MARK := 20000.0
const RIB := 62.0
## The outlines of a block and of a rib from the side: how far out toward the road, and how high as a
## share of HIGH. SHADE: how much light there is on each face of a block, from its foot up.
const SIDE: Array[Vector2] = [Vector2(172, 0.0), Vector2(150, 0.055), Vector2(98, 0.06), Vector2(84, 0.17), Vector2(40, 0.6), Vector2(20, 0.606), Vector2(10, 0.81), Vector2(8, 0.865), Vector2(54, 0.925), Vector2(58, 1.0), Vector2(8, 1.0), Vector2(8, 0.97), Vector2(-180, 0.97)]
const SHADE: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.55, 0.3, 1.0, 1.0, 0.4, 1.0]
const RIB_SIDE: Array[Vector2] = [Vector2(262, 0.0), Vector2(246, 0.052), Vector2(196, 0.057), Vector2(84, 0.72), Vector2(-24, 0.83)]
## Chalk white, what the tide leaves on it, and the colors of the lighthouse.
const CHALK: Array[Color] = [Color("f2efe6"), Color("e2dfd4"), Color("faf6ec"), Color("c9cbc8")]
const TIDE: Array[Color] = [Color("2f7568"), Color("3d8574")]
const RED := Color("d2352b")
const NAVY := Color("26335a")
const LAMP := Color("ffdc92")
## The ends are round and wider than the wall, with a lighthouse on each: how high its shaft is (m).
const HEAD := 300.0
const TOWER := 800.0
## How far the one out at sea is from any road (m), how high its foot is next to the wall, and how many
## times as large as the others it is.
const ALONE := 2600.0
const FOOT := 0.3
const LARGE := 1.6
## The surf: how many places it bursts at, how often (s), and how high it is thrown (m).
const BURSTS := 13
const AGAIN := 31.0
const THROWN := 860.0
## It is blobs of spray, thrown up in this many jets beside each other.
const JETS := 9

var _paints: Array[ShaderMaterial] = []
var _parts: Array[MeshInstance3D] = []
var _round := (HALF * HALF + SAG * SAG) / (2.0 * SAG)
## The way to the sun as seen from the wall: along it, up, and out toward the road.
var _sun := Vector3.ZERO


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	var place := _place(lap, sun)
	var base := Basis(place.right, Vector3.UP, place.faces)
	_sun = base.transposed() * sun.normalized()
	var alone: Vector3 = base.transposed() * (place.alone - place.at)
	for part: Array in [[_wall(alone), WALL], [_surf(), SURF]]:
		var paint := ShaderMaterial.new()
		paint.shader = part[1]
		paint.set_shader_parameter("sun", sun.normalized())
		paint.set_shader_parameter("sea", place.at.y)
		paint.set_shader_parameter("again", AGAIN)
		_paints.append(paint)
		# The surf lets light through, and is behind all else that does.
		var node := add_far(part[0], paint, 0 if part[1] == WALL else -80)
		node.transform = Transform3D(base, place.at)
		_parts.append(node)


func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint in _paints:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist.lerp(sky.sky_horizon_color, 0.5))
	for node in _parts:
		node.visible = there > 0.01


## Where it stands: {at, right, faces, alone}. Every way round the lap is tried, and the one wins where
## those who race see the most of it ahead. alone: the lighthouse out at sea, where the most of the
## road leads that doesn't look at the wall.
func _place(lap: TrackLayout, sun: Vector3) -> Dictionary:
	var road := PackedVector2Array()
	var ways := PackedVector2Array()
	var low := INF
	for i in maxi(int(lap.length / 400.0), 1):
		var frame := lap.frame_at(i * 400.0)
		road.append(Vector2(frame.origin.x, frame.origin.z))
		ways.append(Vector2(-frame.basis.z.x, -frame.basis.z.z).normalized())
		low = minf(low, frame.origin.y)
	var middle := Vector2.ZERO
	for p in road:
		middle += p / road.size()
	var best := {}
	var most := -1.0
	for turn in range(0, 360, 12):
		var way := Vector2(sin(deg_to_rad(turn)), -cos(deg_to_rad(turn)))
		var right := Vector2(-way.y, way.x)
		# It is at its best in the sun.
		var lit := 0.6 - 0.4 * way.dot(Vector2(sun.x, sun.z).normalized())
		for shift in range(-2400, 2401, 600):
			var out := -INF
			for p in road:
				var off := p - middle
				for k in range(-4, 5):
					var aside := off.dot(right) - shift - k * HALF / 4.0
					if absf(aside) < CLEAR:
						out = maxf(out, off.dot(way) + sqrt(CLEAR * CLEAR - aside * aside) + SAG * (k * k / 16.0 - 1.0))
			if out == -INF:
				continue
			var at := middle + way * (out + SAG) + right * shift
			var score := 0.0
			for i in road.size():
				for k in range(-2, 3):
					var to := at + right * k * HALF * 0.48 - way * SAG * k * k / 4.0 - road[i]
					var ahead := to.normalized().dot(ways[i])
					if ahead > 0.3:
						# At the start there is time to look at it.
						score += ahead * ahead * clampf(1.0 - to.length() / 9000.0, 0.0, 1.0) * (3.0 if i * 400.0 < lap.length * 0.08 else 1.0)
			if score * lit > most:
				most = score * lit
				best = {"at": Vector3(at.x, 0.0, at.y), "right": Vector3(right.x, 0.0, right.y), "faces": Vector3(-way.x, 0.0, -way.y)}
	most = -1.0
	for turn in range(0, 360, 12):
		var way := Vector2(sin(deg_to_rad(turn)), -cos(deg_to_rad(turn)))
		if way.dot(Vector2(best.faces.x, best.faces.z)) < 0.2:
			continue
		for shift in range(-3000, 3001, 1000):
			var out := 0.0
			for p in road:
				var aside := (p - middle).dot(Vector2(-way.y, way.x)) - shift
				if absf(aside) < ALONE:
					out = maxf(out, (p - middle).dot(way) + sqrt(ALONE * ALONE - aside * aside))
			var at := middle + way * out + Vector2(-way.y, way.x) * shift
			var score := 0.0
			for i in road.size():
				var to := at - road[i]
				# A little beside the road ahead, and not right behind it.
				var beside := absf(to.angle_to(ways[i]))
				score += maxf(1.0 - absf(beside - 0.22) * 2.5, 0.0) * clampf(1.0 - to.length() / 13000.0, 0.0, 1.0)
			if score > most:
				most = score
				best.alone = Vector3(at.x, 0.0, at.y)
	best.at.y = low - LOW
	if lap.ground.is_valid():
		best.at.y = INF
		for k in range(-4, 5):
			var there: Vector3 = best.at + best.right * k * HALF / 4.0
			best.at.y = minf(best.at.y, lap.ground.call(there.x, there.z))
	best.alone.y = best.at.y
	return best


## A spot on the bow: how far along it, how high, and how far out of it toward the road (m).
func _on_bow(along: float, up: float, out: float) -> Vector3:
	var turn := along / _round
	return Vector3(sin(turn) * (_round - out), up, _round - cos(turn) * (_round - out))


func _wall(alone: Vector3) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var long := _round * asin(HALF / _round)
	var wide := long * 2.0 / BLOCKS
	# What shows through the joints.
	for k in BLOCKS * 2:
		var from := -long + k * wide * 0.5
		_add_quad(to, [_on_bow(from, 0.0, -26.0), _on_bow(from + wide * 0.5, 0.0, -26.0), _on_bow(from + wide * 0.5, HIGH * 0.96, -26.0), _on_bow(from, HIGH * 0.96, -26.0)], CHALK[1], Vector3.BACK, 0.25)
	for k in BLOCKS:
		var from := -long + k * wide
		_add_block(to, rng, from + JOINT * 0.5, from + wide - JOINT * 0.5, rng.randf_range(-16.0, 16.0), rng.randf_range(-34.0, 34.0), rng.randf_range(-0.012, 0.012))
		if k % 2 == 1:
			_add_rib(to, rng, from)
		if k % 2 == 0 and k > 0:
			_add_rib_shadow(to, from - wide, from, wide)
	_add_rubble(to, rng, long)
	for end: float in [-1.0, 1.0]:
		var foot := _on_bow(end * (long + HEAD * 0.4), 0.0, 0.0)
		_add_head(to, rng, foot, 1.0)
		_add_tower(to, rng, foot + Vector3.UP * HIGH, TOWER)
	var other := SurfaceTool.new()
	other.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_head(other, rng, Vector3.ZERO, FOOT)
	_add_tower(other, rng, Vector3.UP * HIGH * FOOT, TOWER)
	to.append_from(other.commit(), 0, Transform3D(Basis.from_scale(Vector3.ONE * LARGE), alone))
	return to.commit()


## `out`: how far it stands out of the line, and `turned`: how much more of it at its far end, so that
## no two beside each other catch the same light.
func _add_block(to: SurfaceTool, rng: RandomNumberGenerator, from: float, till: float, out: float, turned: float, higher: float) -> void:
	for i in SIDE.size() - 1:
		var a := Vector2(SIDE[i].x + out, (SIDE[i].y + higher * smoothstep(0.1, 0.6, SIDE[i].y)) * HIGH)
		var b := Vector2(SIDE[i + 1].x + out, (SIDE[i + 1].y + higher * smoothstep(0.1, 0.6, SIDE[i + 1].y)) * HIGH)
		var color: Color = TIDE[rng.randi() % TIDE.size()] if i == 0 or i == 2 else CHALK[rng.randi() % CHALK.size()]
		if i == 2:
			# Weed grows up to another height on every block, or its edge would look like the horizon.
			var till_here := a.lerp(b, rng.randf_range(0.15, 0.75))
			_add_face(to, from, till, a, till_here, turned, color, SHADE[i])
			a = till_here
			color = CHALK[rng.randi() % CHALK.size()]
		_add_face(to, from, till, a, b, turned, color, SHADE[i])


## One face of a block over its whole width, and the two at its ends.
func _add_face(to: SurfaceTool, from: float, till: float, a: Vector2, b: Vector2, turned: float, color: Color, light: float) -> void:
	_add_quad(to, [_on_bow(from, a.y, a.x - turned), _on_bow(till, a.y, a.x + turned), _on_bow(till, b.y, b.x + turned), _on_bow(from, b.y, b.x - turned)], color, Vector3(0.0, a.x - b.x, b.y - a.y), light, Vector2(from, till))
	for end: float in [from, till]:
		var more := turned * signf(end * 2.0 - from - till)
		_add_quad(to, [_on_bow(end, a.y, a.x + more), _on_bow(end, b.y, b.x + more), _on_bow(end, b.y, -60.0), _on_bow(end, a.y, -60.0)], color, Vector3.RIGHT * signf(end * 2.0 - from - till), 1.0)


func _add_rib(to: SurfaceTool, rng: RandomNumberGenerator, at: float) -> void:
	for i in RIB_SIDE.size() - 1:
		var a := RIB_SIDE[i] * Vector2(1.0, HIGH)
		var b := RIB_SIDE[i + 1] * Vector2(1.0, HIGH)
		var color: Color = TIDE[0] if i == 0 else CHALK[rng.randi() % CHALK.size()]
		_add_quad(to, [_on_bow(at - RIB * 0.5, a.y, a.x), _on_bow(at + RIB * 0.5, a.y, a.x), _on_bow(at + RIB * 0.5, b.y, b.x), _on_bow(at - RIB * 0.5, b.y, b.x)], color, Vector3(0.0, a.x - b.x, b.y - a.y), 1.0)
		for side: float in [-1.0, 1.0]:
			var end := at + side * RIB * 0.5
			_add_quad(to, [_on_bow(end, a.y, a.x), _on_bow(end, b.y, b.x), _on_bow(end, b.y, -40.0), _on_bow(end, a.y, -40.0)], color, Vector3.RIGHT * side, 1.0)


## The shadow a rib throws on the block beside it, from its foot to its top.
func _add_rib_shadow(to: SurfaceTool, at: float, till: float, wide: float) -> void:
	if _sun.z < 0.15 or absf(_sun.x) < 0.03:
		return
	var side := -signf(_sun.x)
	var last := []
	for step in 13:
		var up := lerpf(0.06, 0.83, step / 12.0)
		var wall := _out_at(SIDE, up)
		var long := minf(maxf(_out_at(RIB_SIDE, up) - wall, 0.0) * absf(_sun.x) / _sun.z, wide * 0.8)
		var edge := at + side * RIB * 0.5
		var now := [_on_bow(edge, up * HIGH, wall + 12.0), _on_bow(edge + side * long, up * HIGH, wall + 12.0)]
		if last:
			_add_quad(to, [last[0], last[1], now[1], now[0]], CHALK[1], Vector3(0.0, 0.1, 1.0), 0.22)
		last = now


static func _out_at(side: Array[Vector2], up: float) -> float:
	for i in side.size() - 1:
		if up <= side[i + 1].y and side[i + 1].y > side[i].y:
			return lerpf(side[i].x, side[i + 1].x, clampf(inverse_lerp(side[i].y, side[i + 1].y, up), 0.0, 1.0))
	return side[-1].x


## Blocks as large as a house is high, thrown down along its foot against the waves.
func _add_rubble(to: SurfaceTool, rng: RandomNumberGenerator, long: float) -> void:
	for i in 170:
		var along := -long + long * 2.0 * (i + rng.randf()) / 170.0
		var size := rng.randf_range(46.0, 88.0)
		var middle := _on_bow(along, rng.randf_range(-8.0, 34.0), rng.randf_range(190.0, 330.0))
		_add_cube(to, middle, Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), size, CHALK[rng.randi() % CHALK.size()].darkened(rng.randf_range(0.0, 0.12)))


func _add_cube(to: SurfaceTool, middle: Vector3, turned: Basis, size: float, color: Color) -> void:
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out := turned[axis] * side
			var a := turned[(axis + 1) % 3]
			var b := turned[(axis + 2) % 3]
			_add_quad(to, [middle + (out - a - b) * size * 0.5, middle + (out + a - b) * size * 0.5, middle + (out + a + b) * size * 0.5, middle + (out - a + b) * size * 0.5], color, out, 1.0)


## The round end of the wall, with the same rim, so many times as high.
func _add_head(to: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, high: float) -> void:
	var outline: Array[Vector2] = []
	for p in SIDE:
		if p.x >= 8.0:
			outline.append(Vector2(HEAD * 0.82 + p.x * 0.8, p.y * HIGH * high))
	outline.append(Vector2(0.0, HIGH * high * 0.97))
	_add_round(to, rng, foot, outline, 16, func(i: int) -> Color: return TIDE[rng.randi() % TIDE.size()] if i == 0 or i == 2 else CHALK[rng.randi() % CHALK.size()], SHADE)
	for i in 30:
		var around := rng.randf() * TAU
		_add_cube(to, foot + Vector3(cos(around), 0.0, sin(around)) * rng.randf_range(HEAD * 1.3, HEAD * 1.65) + Vector3.UP * rng.randf_range(-8.0, 34.0), Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), rng.randf_range(46.0, 88.0), CHALK[rng.randi() % CHALK.size()])


## A lighthouse with a shaft as high as a mountain.
func _add_tower(to: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, shaft: float) -> void:
	_add_round(to, rng, foot, [Vector2(190, 0), Vector2(180, 74), Vector2(146, 78)], 10, func(_i: int) -> Color: return CHALK[1], [1.0, 1.0])
	for i in 4:
		var a := i / 4.0
		var b := (i + 1) / 4.0
		_add_round(to, rng, foot + Vector3.UP * 78.0, [Vector2(lerpf(146, 96, a), a * shaft), Vector2(lerpf(146, 96, b), b * shaft)], 10, func(_i: int) -> Color: return RED if i % 2 == 0 else CHALK[2], [1.0])
	var top := foot + Vector3.UP * (78.0 + shaft)
	_add_round(to, rng, top, [Vector2(96, 0), Vector2(128, 24), Vector2(128, 50), Vector2(80, 52)], 10, func(_i: int) -> Color: return NAVY, [0.5, 1.0, 1.0])
	_add_round(to, rng, top + Vector3.UP * 52.0, [Vector2(80, 0), Vector2(80, 150)], 10, func(_i: int) -> Color: return LAMP, [2.0])
	_add_round(to, rng, top + Vector3.UP * 202.0, [Vector2(80, -2), Vector2(112, 0), Vector2(36, 84), Vector2(0, 150)], 10, func(_i: int) -> Color: return RED, [0.4, 1.0, 1.0])
	# Windows, so small that one sees how large it is.
	for i in 7:
		var around := PI * 0.5 + (0.35 if i % 2 else -0.28)
		var up := shaft * (0.1 + 0.125 * i)
		var out := Vector3(cos(around), 0.0, sin(around))
		var side := Vector3(-out.z, 0.0, out.x) * 7.0
		var at := foot + Vector3.UP * (78.0 + up) + out * (lerpf(146, 96, up / shaft) + 1.0)
		_add_quad(to, [at - side, at + side, at + side + Vector3.UP * 30.0, at - side + Vector3.UP * 30.0], NAVY, out, 1.0)


## Turned round its middle: how far out and how high (m), from its foot up.
func _add_round(to: SurfaceTool, _rng: RandomNumberGenerator, foot: Vector3, outline: Array[Vector2], sides: int, color_of: Callable, shade: Array[float]) -> void:
	for k in sides:
		var a := Vector3(cos((k + 0.5) * TAU / sides), 0.0, sin((k + 0.5) * TAU / sides))
		var b := Vector3(cos((k + 1.5) * TAU / sides), 0.0, sin((k + 1.5) * TAU / sides))
		for i in outline.size() - 1:
			var p := outline[i]
			var q := outline[i + 1]
			_add_quad(to, [foot + a * p.x + Vector3.UP * p.y, foot + b * p.x + Vector3.UP * p.y, foot + b * q.x + Vector3.UP * q.y, foot + a * q.x + Vector3.UP * q.y], color_of.call(i), (a + b).normalized() * (q.y - p.y) + Vector3.UP * (p.x - q.x), shade[i])


## One flat face. `out`: which way it looks, roughly. `light`: how much of the sun gets to it, and at
## 2 it glows. `along`: from where to where on the bow it goes, for one of the wall itself, which has
## courses and a row of openings.
func _add_quad(to: SurfaceTool, corners: Array, color: Color, out: Vector3, light: float, along := Vector2.ZERO) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[3] - corners[1]).normalized()
	if normal.dot(out) < 0.0:
		normal = -normal
	to.set_normal(normal)
	to.set_color(color.srgb_to_linear())
	for i: int in [0, 1, 2, 0, 2, 3]:
		to.set_uv(Vector2(light, 0.0 if along == Vector2.ZERO else MARK + (along.x if i == 0 or i == 3 else along.y)))
		to.add_vertex(corners[i])


## The surf that is thrown up behind the rim at a few places, and falls again. It is blobs with flat
## faces, and its shader throws them. CUSTOM0: where its burst is, and when in its round that starts.
## UV: how high the blob is thrown (m), and how fast it goes along the wall (m/s). UV2: how long it
## waits (s), and how fast the wind takes it over the rim (m/s).
func _surf() -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	to.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var long := _round * asin(HALF / _round)
	for i in BURSTS:
		var foot := _on_bow(long * (-0.92 + 1.84 * (i + rng.randf_range(0.25, 0.75)) / BURSTS), HIGH * 0.95, -70.0)
		var large := rng.randf_range(0.65, 1.1)
		# Never two beside each other at once.
		var starts := fposmod(0.1 + i * 0.382, 1.0)
		for jet in JETS:
			var side := (jet + rng.randf_range(0.2, 0.8)) / JETS * 2.0 - 1.0
			to.set_custom(0, Color(foot.x + side * 90.0 * large, foot.y, foot.z, starts))
			var high := THROWN * large * (1.0 - 0.6 * side * side) * rng.randf_range(0.7, 1.0)
			for k in 6:
				var up := 0.2 + 0.8 * k / 5.0
				_add_blob(to, rng, lerpf(104.0, 48.0, k / 5.0) * large * rng.randf_range(0.8, 1.15), high * up, side * 19.0 * (0.4 + 0.6 * up) * large, 0.0)
			# Drops that fly off on their own.
			for k in 4:
				_add_blob(to, rng, rng.randf_range(5.0, 10.0), high * rng.randf_range(0.75, 1.3), side * rng.randf_range(14.0, 30.0) + rng.randf_range(-4.0, 4.0), rng.randf_range(0.0, 1.0))
	return to.commit()


## A ball of spray with 20 faces, a little higher than wide.
func _add_blob(to: SurfaceTool, rng: RandomNumberGenerator, size: float, high: float, along: float, wait: float) -> void:
	to.set_uv(Vector2(high, along))
	to.set_uv2(Vector2(wait, rng.randf_range(7.0, 11.0)))
	var turned := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
	var points: Array[Vector3] = []
	for i in 12:
		var ring := Vector3.UP if i == 0 else Vector3.DOWN
		if i > 0 and i < 11:
			var turn := i * TAU / 5.0 + (TAU / 10.0 if i > 5 else 0.0)
			ring = Vector3(cos(turn) * 0.894, 0.447 if i <= 5 else -0.447, sin(turn) * 0.894)
		points.append(turned * ring * rng.randf_range(0.9, 1.06) * size * Vector3(1.0, 1.25, 1.0))
	for i in 5:
		var a := 1 + i
		var b := 1 + (i + 1) % 5
		for face: Array in [[0, a, b], [a, b, a + 5], [b, b + 5, a + 5], [a + 5, b + 5, 11]]:
			var corners: Array[Vector3] = [points[face[0]], points[face[1]], points[face[2]]]
			var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
			# Only its outside is drawn, and that goes round like a clock.
			if normal.dot(corners[0]) > 0.0:
				corners.reverse()
			else:
				normal = -normal
			to.set_normal(normal)
			for corner in corners:
				to.add_vertex(corner)
