class_name MotherLode
extends Node3D
## What the weather "Gold dust" brings along: the mother lode. One cluster of golden crystals, as
## high as a mountain, stands straight ahead of the longest straight of the lap and lights up all
## that is round it. In a cave it gets a hall of its own, which opens wider and higher all along
## that straight, so that it is seen from the beginning. Only to look at, and never near a road.

const PAINT := preload("res://shaders/mother_lode.gdshader")
const HALO := preload("res://shaders/mother_lode_halo.gdshader")
## How far out its feet reach, and how far from the middle of any road they stay (m).
const REACH := 430.0
const CLEAR := 320.0
## How far past the end of the straight it may stand at most (m), and how short a straight may be.
const FAR := 1500.0
const SHORTEST := 1200.0
## The hall: half as wide at the beginning of the straight and round the lode, and as high (m). Most
## of the room is at its end, by FLARE, so that no wall hides a part of it from the road. It
## begins this far along the straight, which is before it, on the way down to it.
const WIDE := Vector2(300.0, 950.0)
const HIGH := Vector2(430.0, 2600.0)
const FLARE := 2.2
## How far under the road its floor is (m), and from which share of its length on.
const DEEP := 30.0
const LANDS := 0.08
const BEGINS := -430.0
## The sides of the hall lean in: this much further out, as a share, its ceiling has come down.
const VAULT := 1.42
## The dark ridge it stands on, which keeps its light away from behind the signs of the bend: how high
## it is, where it ends and how far from the middle its top is (m).
const MOUND := 230.0
const MOUND_OUT := 720.0
const RIM := 500.0
## Its light: the color, how strong, how far it reaches (m) and how high up it is.
const GOLD := Color("ffb52e")
const LIGHT := 420.0
const LIGHT_FAR := 4200.0
const LIGHT_UP := 360.0
## The pillars of rock that hold up the hall, on both sides of the roads: how many pairs, how far
## beside its middle line as a share of how wide it is there, how thick they are (m), and how far
## they stay from the middle of any road.
const PILLARS := 7
const SIDES := 11
const BESIDE := Vector2(0.5, 0.72)
const THICK := Vector2(52.0, 100.0)
const PILLAR_CLEAR := 125.0
const ROCK: Array[Color] = [Color("343963"), Color("3d4470"), Color("2c3056"), Color("484f7c")]
## The mine's own things in the hall: how far from any road they are (m), and the share of them there is.
const ROOMY := 150.0
const FEW := 0.16
## How far off the ore in the rock begins to turn into gold (m).
const TURNS_GOLD := 3400.0
## The large crystals as the road sees them: where the foot is (to the right, and towards the road),
## how far each leans to the right and towards the road (degrees), how long and how thick it is (m).
const CRYSTALS: Array[Array] = [
	[10, 0, -5, 0, 2150, 190], [-180, 30, -21, 4, 1560, 140], [200, 20, 14, 3, 1790, 152],
	[-310, 60, -39, 8, 1180, 112], [340, 40, 34, 6, 1340, 122], [90, 190, 8, 16, 1020, 116],
	[-120, 210, -13, 19, 820, 98], [-400, 60, -58, 6, 800, 86], [430, 50, 56, 5, 900, 92],
	[250, 210, 29, 22, 680, 84], [-270, 220, -33, 22, 600, 76], [0, -170, 5, -14, 1480, 150],
	[-250, -130, -29, -10, 1390, 128], [290, -140, 25, -10, 1520, 132], [20, 290, -3, 34, 470, 68],
	[-380, -60, -47, -6, 1010, 96], [420, -70, 46, -6, 1120, 102],
]
## And small ones round its foot.
const SMALL := 16
## Thicker air than this hides it, as a fog bank does (how thick, as in an Environment).
const CLEAR_AIR := 0.0009

var _paint := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _haze := Color.BLACK
var _mist := 0.0


## Where it stands on a lap: {at, way}, the middle of its foot at the height of the road, and the way
## the straight goes that leads up to it. from and to are where its hall begins and ends. Empty if
## there is no room.
static func place_of(lap: TrackLayout) -> Dictionary:
	var best := -1
	var long := SHORTEST
	for i in lap.pieces.size():
		var piece: Dictionary = lap.pieces[i]
		if piece.get("type", "") == "straight" and not piece.get("tunnel", false) and piece.get("rise", 0.0) == 0.0 and lap.piece_length[i] > long:
			long = lap.piece_length[i]
			best = i
	if best < 0:
		return {}
	var from := lap.frame_at(lap.piece_start[best] + BEGINS).origin
	var end := lap.frame_at(lap.piece_start[best] + long - 1.0)
	var way := (-end.basis.z * Vector3(1, 0, 1)).normalized()
	var road := PackedVector3Array()
	for one: TrackLayout in lap.roads():
		for i in int(one.length / 40.0):
			road.append(one.point(i * 40.0, 0.0, 0.0))
	var away := REACH
	while away < FAR:
		var at := end.origin + way * away
		var free := true
		for p in road:
			if Vector2(p.x - at.x, p.z - at.z).length_squared() < (REACH + CLEAR) * (REACH + CLEAR):
				free = false
				break
		if free:
			var lode := {"at": at, "way": way, "from": from, "to": at}
			lode.pillars = _pillars_of(lode, road)
			return lode
		away += 20.0
	return {}


## How far inside its hall a spot is from the walls (m), or less than 0 outside.
static func room(lode: Dictionary, x: float, z: float) -> float:
	var there := _along(lode, x, z)
	return _wide(there.x) - there.y


static func _wide(share: float) -> float:
	return lerpf(WIDE.x, WIDE.y, pow(share, FLARE))


## How high the ceiling of the hall is over a spot, or far down where the hall doesn't reach.
static func roof(lode: Dictionary, x: float, z: float) -> float:
	var there := _along(lode, x, z)
	var out := there.y / (_wide(there.x) * VAULT)
	return lode.at.y + lerpf(HIGH.x, HIGH.y, there.x) * sqrt(1.0 - out * out) if out < 1.0 else -INF


## How high the land of the hall is at a spot: a floor as low as the road, with the ridge on it, and
## walls that go up steeply all round. `rough` is from -1 to 1.
static func ground(lode: Dictionary, x: float, z: float, rough: float) -> float:
	var there := _along(lode, x, z)
	# Where the road comes down into it, the floor does too.
	var high := lerpf(lode.from.y, lode.at.y, smoothstep(0.0, LANDS, there.x)) - DEEP + rough * 9.0
	var out := Vector2(x - lode.at.x, z - lode.at.z).length()
	high += MOUND * smoothstep(MOUND_OUT, RIM, out) * (0.55 + 0.45 * smoothstep(200.0, RIM, out)) * (1.0 + 0.3 * rough)
	return high + maxf(there.y - _wide(there.x), 0.0) * 2.6


## How far along the middle line of the hall a spot is, 0 to 1, and how far beside it (m).
static func _along(lode: Dictionary, x: float, z: float) -> Vector2:
	var from := Vector2(lode.from.x, lode.from.z)
	var line := Vector2(lode.to.x, lode.to.z) - from
	var off := Vector2(x, z) - from
	var share := clampf(off.dot(line) / line.length_squared(), 0.0, 1.0)
	return Vector2(share, off.distance_to(line * share))


## Whether something that wants to stand in its hall may: only few do, and none close to the road, so
## that one sees the hall itself. `away` is how far from any road it is (m), `dice` from 0 to 1.
static func may_stand(lode: Dictionary, x: float, z: float, away: float, dice: float) -> bool:
	return room(lode, x, z) < 0.0 or away > ROOMY and dice < FEW


## Whether a spot of the lap looks at it along the straight, where nothing is to hang in between.
static func is_ahead(lode: Dictionary, at: Vector3) -> bool:
	var there := _along(lode, at.x, at.z)
	return there.y < 30.0 and there.x > 0.16 and there.x < 1.0


## Where the pillars stand: the place, and how thick each is as its height.
static func _pillars_of(lode: Dictionary, road: PackedVector3Array) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var found := PackedVector3Array()
	var line: Vector3 = lode.to - lode.from
	var right: Vector3 = lode.way.cross(Vector3.UP)
	for k in PILLARS * 2:
		var share := 0.14 + 0.68 * (k / 2 + 0.5 * (k % 2) + rng.randf_range(-0.12, 0.12)) / PILLARS
		var thick := lerpf(THICK.x, THICK.y, share) * rng.randf_range(0.85, 1.15)
		var beside := maxf(_wide(share) * rng.randf_range(BESIDE.x, BESIDE.y), thick * 1.7 + PILLAR_CLEAR)
		for attempt in 30:
			var out := beside + attempt * 15.0
			var at: Vector3 = lode.from + line * share + right * out * (1.0 if k % 2 else -1.0)
			var free := true
			for p in road:
				if Vector2(p.x - at.x, p.z - at.z).length() < thick * 1.7 + PILLAR_CLEAR:
					free = false
					break
			if free and out < _wide(share) * 1.1:
				found.append(Vector3(at.x, thick, at.z))
				break
	return found


## The pillars, from the ground to the ceiling: thick at both ends and thin in the middle.
static func _rock(lode: Dictionary) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Vector3 in lode.pillars:
		var low: float = lode.at.y - 70.0
		var high := roof(lode, one.x, one.z) + 90.0
		var rows: Array[PackedVector3Array] = []
		var turned := rng.randf() * TAU
		var lean := Vector2.from_angle(rng.randf() * TAU) * one.y * 0.5
		var steps := clampi(roundi((high - low) / 105.0), 6, 16)
		for j in steps + 1:
			var up := float(j) / steps
			var thick := one.y * (0.62 + 1.15 * pow(absf(up - 0.55) * 1.9, 2.6)) * rng.randf_range(0.9, 1.1)
			var row := PackedVector3Array()
			for k in SIDES:
				var turn := turned + TAU * (k + 0.5 * (j % 2)) / SIDES
				var out := Vector2.from_angle(turn) * thick * rng.randf_range(0.86, 1.14) + lean * sin(up * PI)
				row.append(Vector3(one.x + out.x, lerpf(low, high, up) + (rng.randf_range(-16.0, 16.0) if j > 0 and j < steps else 0.0), one.z + out.y))
			rows.append(row)
		for j in steps:
			for k in SIDES:
				var n := (k + 1) % SIDES
				var a := rows[j]
				var b := rows[j + 1]
				if j % 2:
					_face(to, [a[k], a[n], b[n]], rng, one)
					_face(to, [a[k], b[n], b[k]], rng, one)
				else:
					_face(to, [a[k], a[n], b[k]], rng, one)
					_face(to, [a[n], b[n], b[k]], rng, one)
	return to.commit()


static func _face(to: SurfaceTool, corners: Array[Vector3], rng: RandomNumberGenerator, middle: Vector3) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if normal.dot((corners[0] - middle) * Vector3(1, 0, 1)) < 0.0:
		normal = -normal
		corners.reverse()
	var color := ROCK[rng.randi() % ROCK.size()].srgb_to_linear()
	for corner in corners:
		to.set_normal(normal)
		to.set_color(color)
		to.set_uv(Vector2(1.0, 0.0))
		to.add_vertex(corner)


func build(lode: Dictionary, haze: Color, rock: Material) -> void:
	var right: Vector3 = lode.way.cross(Vector3.UP)
	transform = Transform3D(Basis(right, Vector3.UP, -lode.way), lode.at)
	_haze = haze
	_paint.shader = PAINT
	_paint.set_shader_parameter("haze", haze)
	_add(_cluster(), _paint)
	if lode.pillars:
		var pillars := _add(_rock(lode), rock)
		pillars.top_level = true
		pillars.transform = Transform3D.IDENTITY
	_halo.shader = HALO
	_halo.render_priority = -60
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	var round_it := _add(quad, _halo)
	round_it.position.y = 760.0
	round_it.extra_cull_margin = 4000.0
	var light := OmniLight3D.new()
	light.light_color = GOLD
	light.light_energy = LIGHT
	light.light_specular = 1.2
	light.light_volumetric_fog_energy = 0.0
	light.omni_range = LIGHT_FAR
	light.omni_attenuation = 1.0
	light.position = Vector3(0.0, LIGHT_UP, 0.0)
	add_child(light)


## Its shaders leave the haze of the world out, or one would never see it from far off. So they are told
## when the air gets thick.
func _process(_delta: float) -> void:
	var air := get_world_3d().environment
	var mist := maxf(air.fog_density - CLEAR_AIR, 0.0) if air and air.fog_enabled else 0.0
	if mist == _mist:
		return
	_mist = mist
	_paint.set_shader_parameter("haze", _haze.lerp(air.fog_light_color, clampf(mist / CLEAR_AIR, 0.0, 1.0)) if air else _haze)
	_paint.set_shader_parameter("mist", mist)
	_halo.set_shader_parameter("mist", mist)


func _add(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return node


static func _cluster() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one in CRYSTALS:
		# Those behind are darker, so that they stand out from each other.
		_crystal(to, rng, Vector3(one[0], MOUND * 0.35, one[1]), _leaning(one[2], one[3]), one[4], one[5], clampf(remap(one[1], -170.0, 200.0, 0.0, 1.0), 0.0, 1.0))
	for i in SMALL:
		var turn := TAU * (i + rng.randf_range(-0.35, 0.35)) / SMALL
		var out := Vector3(sin(turn), 0.0, cos(turn))
		var lean := rng.randf_range(0.5, 1.15)
		_crystal(to, rng, out * rng.randf_range(300.0, 400.0) + Vector3.UP * MOUND * 0.5, (out * sin(lean) + Vector3.UP * cos(lean)).normalized(), rng.randf_range(230.0, 430.0), rng.randf_range(34.0, 54.0), 0.8 if out.z > 0.0 else 0.2)
	return to.commit()


static func _leaning(right: float, near: float) -> Vector3:
	return Vector3(tan(deg_to_rad(right)) * cos(deg_to_rad(near)), 1.0, tan(deg_to_rad(near))).normalized()


## One crystal: six sides that widen a little on their way up, and a point that isn't quite in the
## middle. UV is across each face, from -1 to 1, and along the whole crystal, from 0 to 1. The red of
## COLOR is how bright the face is, green is 1 on the point, and blue is how far in front it stands.
static func _crystal(to: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, way: Vector3, long: float, thick: float, near: float) -> void:
	var side := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := way.cross(side)
	var turned := rng.randf() * TAU
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var tall := PackedFloat32Array()
	for k in 6:
		var turn := turned + TAU * (k + rng.randf_range(-0.16, 0.16)) / 6.0
		var out := side * cos(turn) + other * sin(turn)
		tall.append(1.0 - thick * rng.randf_range(2.0, 3.1) / long)
		low.append(foot + out * thick * 0.78)
		high.append(foot + way * long * tall[k] + out * thick)
	var lean := rng.randf() * TAU
	var tip := foot + way * long + (side * cos(lean) + other * sin(lean)) * thick * 0.3
	for k in 6:
		var n := (k + 1) % 6
		var normal := (high[n] - low[k]).cross(high[k] - low[n]).normalized()
		if normal.dot((low[k] + low[n]) * 0.5 - foot) < 0.0:
			normal = -normal
		var bright := Color(rng.randf(), 0.0, near)
		for corner: Array in [[low[k], -1.0, 0.0], [high[k], -1.0, tall[k]], [high[n], 1.0, tall[n]], [low[k], -1.0, 0.0], [high[n], 1.0, tall[n]], [low[n], 1.0, 0.0]]:
			_point(to, corner[0], normal, bright, Vector2(corner[1], corner[2]))
		normal = (high[n] - high[k]).cross(tip - high[k]).normalized()
		if normal.dot(way) < 0.0:
			normal = -normal
		bright = Color(rng.randf(), 1.0, near)
		for corner: Array in [[high[k], -1.0, tall[k]], [tip, 0.0, 1.0], [high[n], 1.0, tall[n]]]:
			_point(to, corner[0], normal, bright, Vector2(corner[1], corner[2]))


static func _point(to: SurfaceTool, at: Vector3, normal: Vector3, color: Color, uv: Vector2) -> void:
	to.set_normal(normal)
	to.set_color(color)
	to.set_uv(uv)
	to.add_vertex(at)
