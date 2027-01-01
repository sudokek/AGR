class_name NightFlower
extends FarThing
## What the weather "Still night" puts up: one night flower as high as a mountain, which stands open
## behind the forest, straight ahead of the start, and breathes slowly. It is the one bright thing in
## a blue night: its light lies on all that faces it, and the small lights of the forest are calmer,
## see shaders/flower_light.gdshaderinc. Only to look at, and never near a road.

const PAINT := preload("res://shaders/night_flower.gdshader")
const HALO := preload("res://shaders/night_flower_halo.gdshader")
## Where it stands, seen from the start line: how far ahead and how far to the right (m). A little
## beside the end of the road, so that the two are told apart. And how far from any road its foot is.
const AHEAD := 4600.0
const BESIDE := -600.0
const CLEAR := 1900.0
## How much larger all of it is than its numbers below.
const SIZE := 1.18
## The middle of the blossom over its foot: how high, and how far toward the start line it hangs (m).
const HIGH := 1320.0
const HANGS := 320.0
## How far the blossom is tipped over toward the start line (degrees). At 0 it looks straight up.
const TIPPED := 75.0
## Its rings of petals from the outside in: how many, how long and how wide they are, how far from the
## middle and how high up they begin (m). How each opens is in the shader.
const PETALS: Array[Array] = [
	[11, 2050.0, 210.0, 190.0, -60.0], [10, 1800.0, 390.0, 170.0, 0.0], [8, 1400.0, 345.0, 130.0, 50.0], [7, 900.0, 220.0, 90.0, 90.0],
]
## The outline of a petal: how far along, and how wide it is there.
const OUTLINE: Array[Vector2] = [Vector2(0, 0.3), Vector2(0.14, 0.55), Vector2(0.3, 0.84), Vector2(0.46, 1.0), Vector2(0.62, 0.89), Vector2(0.77, 0.6), Vector2(0.9, 0.27), Vector2(1, 0.0)]
## The threads in its heart: how many, and how long (m).
const THREADS := 80
const THREAD := Vector2(300.0, 470.0)
## The stem: how thick at the foot and under the blossom (m).
const STEM := Vector2(150.0, 74.0)
## Its leaves: the way each goes (degrees, 0 is away from the start line), how long and how wide (m).
const LEAVES: Array[Vector3] = [Vector3(78, 2100, 330), Vector3(-96, 1750, 300), Vector3(150, 1200, 230)]
## It is seen from the straight before the start line and after it: how far that counts (m), and how
## far apart the spots are that are asked. How wide the blossom is from its middle, for what hides it.
const SEEN := 3000.0
const EYES := 200.0
const WIDE := 1500.0
## What is this high beside the line to its middle hides nothing of it, as a share of that.
const LOW := 0.45

var _paint := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
## What the land and all on it is painted with.
var _paints: Array[ShaderMaterial] = []


func build(lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	var here := place_of(lap)
	var at: Vector3 = here.at
	var way: Vector3 = here.way
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_stem(to)
	_add_blossom(to)
	_paint.shader = PAINT
	_halo.shader = HALO
	# -z of the flower is away from the start line, as the road goes.
	var stands := Transform3D(Basis.looking_at(way).scaled(Vector3.ONE * SIZE), at)
	var blossom := stands * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TIPPED)), Vector3(0, HIGH, HANGS))
	_paint.set_shader_parameter("blossom", blossom)
	_paint.set_shader_parameter("foot", stands)
	_halo.set_shader_parameter("middle", blossom.origin)
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 2.0
	add_far(square, _halo, -91)
	add_far(to.commit(), _paint, 0)
	if scene:
		for land: Scenery in scene.find_children("*", "Scenery", true, false):
			_paints.append_array(land.paints())
	for paint in _paints:
		paint.set_shader_parameter("flower", blossom.origin + blossom.basis.y * 450.0)


## Where it stands: {at, way, eyes}, its foot, the way the road goes at the start line, and the spots on
## that straight it is looked at from. Further off if a road of a player's own track runs there.
static func place_of(lap: TrackLayout) -> Dictionary:
	var start := lap.frame_at(0.0)
	var way := (-start.basis.z * Vector3(1, 0, 1)).normalized()
	var road := PackedVector2Array()
	for one: TrackLayout in lap.roads():
		for i in int(one.length / 60.0):
			var spot := one.point(i * 60.0, 0.0, 0.0)
			road.append(Vector2(spot.x, spot.z))
	var at := start.origin + way * AHEAD + way.cross(Vector3.UP) * BESIDE
	for step in 40:
		var flat := Vector2(at.x, at.z)
		var free := true
		for spot in road:
			if spot.distance_squared_to(flat) < CLEAR * CLEAR:
				free = false
				break
		if free:
			break
		at += way * 250.0
	var eyes := PackedVector3Array()
	for side: int in [-1, 1]:
		for i in int(SEEN / EYES):
			var frame := lap.frame_at(fposmod((i * side + (side - 1) / 2) * EYES, lap.length))
			if -frame.basis.z.dot(way) < 0.9:
				break
			eyes.append(frame.origin)
	return {"at": at, "way": way, "eyes": eyes}


## Whether something that reaches so far round a spot and so high up would stand in front of it.
static func hidden_by(here: Dictionary, at: Vector2, around: float, top: float) -> bool:
	var flower := Vector2(here.at.x, here.at.z)
	for eye: Vector3 in here.eyes:
		var from := Vector2(eye.x, eye.z)
		var to := flower - from
		var far := to.length()
		var off := at - from
		var ahead := off.dot(to / far)
		if ahead <= 0.0 or ahead > far or (top - eye.y) / ahead < LOW * HIGH * SIZE / far:
			continue
		if absf(off.cross(to / far)) - around < WIDE * ahead / far:
			return true
	return false


func show_sky(there: float, _sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("mist", mist)
	_halo.set_shader_parameter("there", there)
	for paint in _paints:
		paint.set_shader_parameter("flowered", there)


func _exit_tree() -> void:
	for paint in _paints:
		paint.set_shader_parameter("flowered", 0.0)


## The petals are laid out flat, and the shader opens them: VERTEX is how far along a petal, how far
## across (m) and its length, UV which way it goes and which ring it is in, UV2 where it begins, and
## COLOR how far across (-1 to 1) and a number of its own.
func _add_blossom(to: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for ring in PETALS.size():
		var one: Array = PETALS[ring]
		for i: int in one[0]:
			var turn: float = TAU * (i + 0.5 * (ring % 2) + rng.randf_range(-0.04, 0.04)) / one[0] + ring * 0.2
			var long: float = one[1] * rng.randf_range(0.93, 1.06)
			var own := rng.randf()
			for k in OUTLINE.size() - 1:
				for side in [-1.0, 0.0]:
					var a := OUTLINE[k]
					var b := OUTLINE[k + 1]
					for c: Vector2 in [Vector2(0, side), Vector2(0, side + 1.0), Vector2(1, side + 1.0), Vector2(0, side), Vector2(1, side + 1.0), Vector2(1, side)]:
						var row := b if c.x > 0.5 else a
						to.set_uv(Vector2(turn, ring))
						to.set_uv2(Vector2(one[3], one[4]))
						to.set_color(Color(c.y * 0.5 + 0.5, own, row.x))
						to.set_normal(Vector3.UP)
						to.add_vertex(Vector3(row.x, c.y * row.y * one[2], long))
	for i in THREADS:
		# They spread like the seeds of a sunflower, so that no two lie in one line.
		var share := sqrt((i + 0.5) / THREADS)
		var turn := i * 2.39996
		var long := lerpf(THREAD.y, THREAD.x, share * 0.6 + rng.randf() * 0.4)
		var own := rng.randf()
		for side in 3:
			for c: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				to.set_uv(Vector2(turn, 4))
				to.set_uv2(Vector2(share, TAU * (side + c.y) / 3.0))
				to.set_color(Color(0.5, own, c.x))
				to.set_normal(Vector3.UP)
				to.add_vertex(Vector3(c.x, 0.0, long))


## Where the middle of the stem is, from its foot (0) to the blossom (1).
static func _stem(t: float) -> Vector3:
	var a := Vector3(0, -260, 0)
	var b := Vector3(-260, 500, -520)
	var c := Vector3(60, 1250, -420)
	var d := Vector3(0, HIGH, HANGS) - Vector3(0, cos(deg_to_rad(TIPPED)), sin(deg_to_rad(TIPPED))) * 60.0
	return a.bezier_interpolate(b, c, d, t)


## The stem and its leaves are as they stand: VERTEX is where, from the foot, and UV.y 5 for the stem and 6 for a leaf.
func _add_stem(to: SurfaceTool) -> void:
	const STEPS := 14
	const SIDES := 7
	for i in STEPS:
		for k in SIDES:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var t := float(i + c.x) / STEPS
				var along := (_stem(minf(t + 0.02, 1.0)) - _stem(t - 0.02)).normalized()
				var side := along.cross(Vector3.RIGHT).normalized()
				var turn := TAU * (k + c.y) / SIDES
				# The cup under the blossom is wider again.
				var thick := lerpf(STEM.x, STEM.y, minf(t * 1.6, 1.0)) * (1.0 + 2.2 * smoothstep(0.86, 1.0, t))
				_add_point(to, _stem(t) + (side * cos(turn) + side.cross(along) * sin(turn)) * thick, 5, t)
	for leaf in LEAVES:
		var from := _stem(0.18)
		var out := Vector3(sin(deg_to_rad(leaf.x)), 0, -cos(deg_to_rad(leaf.x)))
		var across := out.cross(Vector3.UP)
		for i in 8:
			for side in [-1.0, 0.0]:
				for c: Vector2 in [Vector2(0, side), Vector2(0, side + 1.0), Vector2(1, side + 1.0), Vector2(0, side), Vector2(1, side + 1.0), Vector2(1, side)]:
					var t := (i + c.x) / 8.0
					var wide := leaf.z * sin(PI * pow(t, 0.75)) * (1.0 if t < 1.0 else 0.0)
					var up := leaf.y * (0.62 * sin(t * 2.5) - 0.1 * t * t)
					_add_point(to, from + out * leaf.y * 0.85 * t + across * wide * c.y + Vector3.UP * (up + absf(c.y) * wide * 0.35), 6, t)


func _add_point(to: SurfaceTool, at: Vector3, what: int, t: float) -> void:
	to.set_uv(Vector2(0, what))
	to.set_uv2(Vector2.ZERO)
	to.set_color(Color(0.5, 0.5, t))
	to.set_normal(Vector3.UP)
	to.add_vertex(at)
