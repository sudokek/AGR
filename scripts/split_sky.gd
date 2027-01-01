class_name SplitSky
extends FarThing
## The sky of the weather "Split sky": two skies at once. The east burns, the west is a clear night of
## ice, and the clouds boil up in the seam between them, which lies over the start line. It never
## changes: the lap turns from one side to the other. The land takes the light and the haze of the side
## it lies on, see shaders/split_light.gdshaderinc. Only to look at.

const SKY := preload("res://shaders/split_sky.gdshader")
const CLOUDS := preload("res://shaders/split_clouds.gdshader")
## The clouds' colors go by where they are, so that the wall is cold on one side and hot on the other.
## How wide they are to each side of the seam, by how high up (degrees): [height, width].
const WIDE: Array[Vector2] = [Vector2(0, 30), Vector2(10, 25), Vector2(20, 20), Vector2(32, 17), Vector2(45, 15), Vector2(58, 9), Vector2(72, 3)]
const LUMPS := 130
## How many small ones sit along each of its two edges, or it would look like a cliff of ice.
const PUFFS := 46
## The smoke that drifts over the fire: compass, height, how long and how thick each is (degrees).
const SMOKE: Array[Vector4] = [Vector4(64, 13, 44, 1.6), Vector4(82, 20, 52, 2.2), Vector4(98, 9, 40, 1.1), Vector4(122, 15, 46, 1.7), Vector4(112, 29, 50, 2.6), Vector4(66, 34, 40, 2.6), Vector4(143, 24, 30, 2.0)]
## The moon over the ice, across from the red sun: compass, height, and how wide it is (degrees).
const MOON := Vector3(321, 35, 17)
const STARS := 420

var _sky := ShaderMaterial.new()
var _clouds := ShaderMaterial.new()
## What the land and all on it is painted with.
var _paints: Array[ShaderMaterial] = []


func build(_lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_sky.shader = SKY
	add_far(box, _sky, 0)
	_clouds.shader = CLOUDS
	_clouds.set_shader_parameter("moon", way_to(MOON.x, MOON.y) * 1.2)
	add_far(_build_clouds(), _clouds, 0)
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		_paints.append_array(land.paints())
	_light_up(1.0)


## Both ends of the seam and the stars, all in one mesh, as far off as 1.
func _build_clouds() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var ball := _ball()
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for end: float in [0.0, 180.0]:
		for i in LUMPS:
			# More of them low down, and the large ones too.
			var up := 72.0 * pow(float(i) / LUMPS, 1.2)
			var aside := rng.randf_range(-1.0, 1.0)
			_add_cloud(to, rng, ball, end, up, aside, lerpf(11.0, 4.5, up / 72.0) * rng.randf_range(0.65, 1.2) * (1.0 - 0.3 * absf(aside)))
		for i in PUFFS * 2:
			var up := 2.0 + 66.0 * pow(float(i) / PUFFS * 0.5, 1.1)
			_add_cloud(to, rng, ball, end, up, (1.0 if i % 2 else -1.0) * rng.randf_range(0.95, 1.2), lerpf(4.6, 2.2, up / 72.0) * rng.randf_range(0.6, 1.3))
	for cloud in SMOKE:
		var count := 9
		for i in count:
			var along := (i + 0.5) / count * 2.0 - 1.0
			var thick := cloud.w * (1.0 - 0.7 * absf(along)) * rng.randf_range(0.8, 1.2)
			var at := way_to(cloud.x + along * cloud.z * 0.5 / cos(deg_to_rad(cloud.y)), cloud.y + rng.randf_range(-0.5, 0.5) * cloud.w)
			var lies := Basis(Vector3.UP, -deg_to_rad(cloud.x + along * cloud.z * 0.5))
			_add_lump(to, rng, ball, 0.5, 1.0, at, lies * Basis.from_scale(Vector3(cloud.z * 0.13, thick, cloud.w * 2.0) * deg_to_rad(1.0)))
	_add_lump(to, rng, _ball(2), 0.75, -1.0, way_to(MOON.x, MOON.y) * 1.2, Basis.from_scale(Vector3.ONE * 1.2 * tan(deg_to_rad(MOON.z * 0.5))), 0.0)
	for i in STARS:
		var way := Vector3(-pow(rng.randf(), 0.7), rng.randf_range(0.12, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		if way.x > -0.2 or way.y < 0.16:
			continue
		var light := pow(rng.randf(), 4.0)
		var flat_to := Basis.looking_at(way, Vector3.UP if way.y < 0.95 else Vector3.RIGHT).scaled(Vector3.ONE * lerpf(0.0007, 0.0019, light))
		to.set_uv(Vector2(1, 0))
		to.set_normal(-way)
		to.set_color(Color(0.8, 0.95, 1.2) * lerpf(0.3, 1.2, light))
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			to.add_vertex(way * 1.25 + flat_to * Vector3(c.x, c.y, 0.0))
	return to.commit()


## One lump of the seam: which end of it, how high up, how far to its side (-1 to 1 is as wide as it is
## there), and how large it is, all in degrees.
func _add_cloud(to: SurfaceTool, rng: RandomNumberGenerator, ball: PackedVector3Array, end: float, up: float, aside: float, size: float) -> void:
	var half := 0.0
	for k in WIDE.size() - 1:
		if up >= WIDE[k].x:
			half = remap(up, WIDE[k].x, WIDE[k + 1].x, WIDE[k].y, WIDE[k + 1].y)
	var east := 1.0 if end == 0.0 else -1.0
	var swing := 4.0 * sin(up * 0.11 + end)
	var way := way_to(end + (aside * half - swing * east) / maxf(cos(deg_to_rad(up)), 0.35), up)
	var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
	_add_lump(to, rng, ball, 0.0, clampf(aside * east, -1.0, 1.0), way * (1.0 + 0.1 * absf(aside) + rng.randf_range(-0.03, 0.03)), turn.scaled(Vector3(1.0, 0.85, 1.0) * deg_to_rad(size)), 0.55)


## The corners of a round lump, three for each face: a shape of twenty even faces, cut up into four
## each so many times.
static func _ball(cuts := 1) -> PackedVector3Array:
	var ends: Array[Vector3] = []
	var long := (1.0 + sqrt(5.0)) * 0.5
	for side: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		ends.append(Vector3(side.x, side.y * long, 0.0).normalized())
	for side: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		ends.append(Vector3(0.0, side.x, side.y * long).normalized())
	for side: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(-1, 1)]:
		ends.append(Vector3(side.x * long, 0.0, side.y).normalized())
	var faces := PackedVector3Array()
	for a in 12:
		for b in range(a + 1, 12):
			for c in range(b + 1, 12):
				if ends[a].distance_to(ends[b]) < 1.1 and ends[b].distance_to(ends[c]) < 1.1 and ends[a].distance_to(ends[c]) < 1.1:
					faces.append_array([ends[a], ends[b], ends[c]])
	for cut in cuts:
		var finer := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var ab := ((faces[i] + faces[i + 1]) * 0.5).normalized()
			var bc := ((faces[i + 1] + faces[i + 2]) * 0.5).normalized()
			var ca := ((faces[i + 2] + faces[i]) * 0.5).normalized()
			finer.append_array([faces[i], ab, ca, ab, faces[i + 1], bc, ca, bc, faces[i + 2], ab, bc, ca])
		faces = finer
	return faces


## `what` is what the shader goes by: 0 a cloud in the seam, 0.5 smoke, 0.75 the moon. `side`: which
## side of the seam it is on, -1 to 1.
func _add_lump(to: SurfaceTool, rng: RandomNumberGenerator, ball: PackedVector3Array, what: float, side: float, at: Vector3, size: Basis, uneven := 1.0) -> void:
	to.set_uv(Vector2(what, 0.0))
	var shade := rng.randf()
	var bumps := Vector3(rng.randf(), rng.randf(), rng.randf()) * 9.0
	for i in range(0, ball.size(), 3):
		var corners: Array[Vector3] = []
		for k in 3:
			var spot := ball[i + k]
			corners.append(at + size * (spot * (1.0 + uneven * (0.16 * sin(spot.x * 4.0 + bumps.x) * sin(spot.y * 5.0 + bumps.y) + 0.1 * sin(spot.z * 6.0 + bumps.z)))))
		var out := (corners[1] - corners[0]).cross(corners[2] - corners[0])
		if out.length_squared() < 1e-14:
			continue
		if out.dot((corners[0] + corners[1] + corners[2]) / 3.0 - at) < 0.0:
			out = -out
		# What looks away is never seen.
		if out.normalized().dot(at.normalized()) > 0.35:
			continue
		to.set_normal(out.normalized())
		to.set_color(Color(clampf(shade + rng.randf_range(-0.12, 0.12), 0.0, 1.0), side * 0.5 + 0.5, 0.0))
		for spot in corners:
			to.add_vertex(spot)


## How much of it there is, 0 to 1. At 0 it looks like the plain sky behind it.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_sky.set_shader_parameter("there", there)
	_sky.set_shader_parameter("top", sky.sky_top_color)
	_sky.set_shader_parameter("horizon", sky.sky_horizon_color)
	_sky.set_shader_parameter("land", sky.ground_horizon_color)
	_sky.set_shader_parameter("curve", sky.sky_curve)
	_clouds.set_shader_parameter("there", there)
	var air := get_viewport().find_world_3d().environment if is_inside_tree() else null
	for paint: ShaderMaterial in [_sky, _clouds]:
		paint.set_shader_parameter("mist", mist)
		paint.set_shader_parameter("veil", air.fog_sky_affect if air else 0.0)
	var haze := mist.srgb_to_linear()
	for paint in _paints:
		paint.set_shader_parameter("split", there)
		paint.set_shader_parameter("split_air", Vector4(haze.r, haze.g, haze.b, air.fog_density if air else 0.0))


func _light_up(much: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter("split", much)


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_light_up(0.0)
