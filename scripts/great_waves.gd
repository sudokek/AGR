class_name GreatWaves
extends FarThing
## What the weather "Hurricane" puts up: waves as high as mountains along the whole horizon, and the
## greatest of them where the clouds tear open and the light shines through its crest. They curl
## over the way the wind blows, with foam on their lips and spray flying off. Only to look at, and
## always as far away. All waves are one mesh of flat faces, colored here, so they cost next to nothing.

const SHADER := preload("res://shaders/great_waves.gdshader")
const SKY := preload("res://shaders/torn_sky.gdshader")
## How far away they stand (m).
const FAR := 6300.0
## Each wave: where its highest point is (compass), how high (share of FAR, so 1 is 45 degrees), how
## wide to its left and its right (degrees), which way it curls over (-1 left, 1 right), and how far.
## It is steep on that side and long on the other, or it would look like a mountain.
const WAVES := [
	[177.0, 1.36, 12.0, 42.0, -1.0, 0.56], [72.0, 0.5, 24.0, 11.0, 1.0, 0.55], [292.0, 0.66, 30.0, 10.0, 1.0, 0.6], [350.0, 0.42, 24.0, 9.0, 1.0, 0.6],
	[244.0, 0.36, 9.0, 20.0, -1.0, 0.6], [28.0, 0.24, 6.0, 14.0, -1.0, 0.65],
]
## The lower ones in front of them.
const NEAR := [[104.0, 0.13, 14.0, 5.0, 1.0, 0.65], [207.0, 0.18, 6.0, 16.0, -1.0, 0.65], [44.0, 0.1, 12.0, 4.0, 1.0, 0.65], [264.0, 0.11, 4.0, 14.0, -1.0, 0.65], [312.0, 0.11, 14.0, 4.0, 1.0, 0.65], [336.0, 0.1, 14.0, 4.0, 1.0, 0.65]]
## Where the light comes from: compass and degrees above the horizon.
const LIGHT := Vector2(126.0, 15.0)
## A wave cut across: how far out over its foot and how high, as shares of its height. From the
## water in front of it up the hollow, along the inside of the lip to its tip, over the top and down
## its back. BREAKS is a wave that curls over and ROLLS one that is too low for it.
const BREAKS: Array[Vector2] = [
	Vector2(1.5, -0.02), Vector2(0.98, 0.05), Vector2(0.55, 0.15), Vector2(0.24, 0.3), Vector2(0.07, 0.48), Vector2(0.06, 0.66), Vector2(0.2, 0.81),
	Vector2(0.44, 0.87), Vector2(0.7, 0.79), Vector2(0.9, 0.56), Vector2(0.94, 0.74), Vector2(0.76, 0.94), Vector2(0.4, 1.03), Vector2(-0.05, 0.93),
	Vector2(-0.6, 0.64), Vector2(-1.3, 0.28), Vector2(-2.0, -0.02)]
const ROLLS: Array[Vector2] = [
	Vector2(1.5, -0.02), Vector2(1.1, 0.07), Vector2(0.8, 0.18), Vector2(0.56, 0.33), Vector2(0.38, 0.5), Vector2(0.24, 0.66), Vector2(0.14, 0.8),
	Vector2(0.08, 0.9), Vector2(0.05, 0.95), Vector2(0.03, 0.97), Vector2(0.0, 1.0), Vector2(-0.05, 0.99), Vector2(-0.15, 0.93), Vector2(-0.35, 0.78),
	Vector2(-0.7, 0.52), Vector2(-1.2, 0.25), Vector2(-2.0, -0.02)]
## The tip of the lip is this one of them.
const TIP := 9
## How much of that goes toward who looks: as it is drawn, where nobody can tell, and as the light
## falls on it.
const TOWARD := 0.12
const SOLID := 0.7
## Degrees between two cuts, close to the greatest one and elsewhere.
const STEP := Vector2(1.3, 1.8)

## Bits of foam in the air, and what stands for a face that is nothing but foam.
const SPRAY := 520
const ALL_FOAM := 9.0

const DEEP := Color("0b2529")
const WATER := Color("14494a")
const JADE := Color("49d6b4")
const GOLD := Color("f2c46a")

var _waves := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _verts := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _places := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _light := Vector3.ZERO


func build(_lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	_rng.seed = 12
	_light = way_to(LIGHT.x, LIGHT.y)
	_add_ring(WAVES, FAR, 1.0)
	_add_ring(NEAR, FAR * 0.72, 0.5)
	_add_spray()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_waves.shader = SHADER
	add_far(mesh, _waves, 0)
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_sky.shader = SKY
	_sky.set_shader_parameter("tear", _light)
	add_far(box, _sky, 0)


func begin() -> void:
	flash(0.0)


func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	var air := get_viewport().find_world_3d().environment if is_inside_tree() else null
	for paint: ShaderMaterial in [_waves, _sky]:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)
		paint.set_shader_parameter("top", sky.sky_top_color)
		paint.set_shader_parameter("horizon", sky.sky_horizon_color)
		paint.set_shader_parameter("veil", air.fog_sky_affect if air else 0.0)
	_sky.set_shader_parameter("land", sky.ground_horizon_color)


func flash(bright: float) -> void:
	_waves.set_shader_parameter("flash", bright)
	_sky.set_shader_parameter("flash", bright)


## How high the water stands at a place, which way it curls over there, how much it does, and how far.
static func _at(waves: Array, compass: float) -> Dictionary:
	var high := 0.045
	var here := {"way": 1.0, "breaks": 0.0, "aside": 0.8}
	var most := 0.0
	for wave: Array in waves:
		var off := wrapf(compass - wave[0], -180.0, 180.0)
		var tall: float = wave[1] * exp(-pow(absf(off) / (wave[2] if off < 0.0 else wave[3]), 1.9))
		if tall > most:
			most = tall
			here = {"way": wave[4], "breaks": smoothstep(0.35, 0.75, tall / wave[1]), "aside": wave[5]}
		high = maxf(high, tall) + minf(high, tall) * 0.25
	here.tall = high
	return here


## The way to a place in a cut across a wave that stands at `compass`.
static func _out(here: Dictionary, compass: float, cut: Vector2) -> Vector3:
	return way_to(compass + rad_to_deg(cut.x * here.tall * here.aside * here.way * here.breaks))


## One ring of them. `lit`: how much of the light gets through.
func _add_ring(waves: Array, away: float, lit: float) -> void:
	var rows := BREAKS.size()
	var cuts: Array[Dictionary] = []
	var compass := 0.0
	var along := 0.0
	while compass < 359.0:
		var step := STEP.x if waves == WAVES and absf(wrapf(compass - waves[0][0], -180.0, 180.0)) < 60.0 else STEP.y
		var here := _at(waves, compass + _rng.randf_range(-0.25, 0.25) * step)
		here.tall *= _rng.randf_range(0.96, 1.04)
		# Light and dark stripes run up the hollow, as the water is drawn up in it.
		var one := {"tall": here.tall, "stripe": _rng.randf(), "breaks": here.breaks, "along": along, "at": PackedVector3Array(), "solid": PackedVector3Array()}
		for row in rows:
			var cut: Vector2 = ROLLS[row].lerp(BREAKS[row], here.breaks)
			if row > 0 and row < rows - 1:
				cut += Vector2(_rng.randf_range(-0.03, 0.03), _rng.randf_range(-0.02, 0.02))
			if row == TIP:
				cut.y -= _rng.randf_range(0.0, 0.1) * here.breaks
			var way := _out(here, compass, cut)
			one.at.append((way * (1.0 - cut.x * here.tall * TOWARD) + Vector3.UP * cut.y * here.tall) * away)
			one.solid.append((way * (1.0 - cut.x * here.tall * SOLID) + Vector3.UP * cut.y * here.tall) * away)
		cuts.append(one)
		compass += step
		# How far along the wave it is, as the foam has to be finer on a small one.
		along += step / (1.5 + 5.0 * here.tall)
	# The first one again, as far along as the last one ends, to close the ring.
	cuts.append(cuts[0].merged({"along": along}, true))
	for i in cuts.size() - 1:
		var one := cuts[i]
		var next := cuts[i + 1]
		for row in rows - 1:
			for corners: Array in [[[one, row], [next, row], [next, row + 1]], [[one, row], [next, row + 1], [one, row + 1]]]:
				var three: Array[Vector3] = []
				var solid: Array[Vector3] = []
				# For the foam, which the shader draws: along the wave and along the cut, and how much of it.
				var places: Array[Vector2] = []
				var foams: Array[float] = []
				for corner: Array in corners:
					three.append(corner[0].at[corner[1]])
					solid.append(corner[0].solid[corner[1]])
					places.append(Vector2(corner[0].along, corner[1]))
					foams.append(corner[0].breaks)
				_add_face(three, _color_of(solid, row, one, lit, away), places, foams, lit, away)
		_add_claws(one, next, lit, away)


## The tip of the lip is torn: foam falls from it in drops of all sizes, blown forward a little.
func _add_claws(one: Dictionary, next: Dictionary, lit: float, away: float) -> void:
	if one.breaks < 0.4 or one.tall < 0.2:
		return
	var out: Vector3 = (one.at[TIP] - one.at[TIP - 1]).normalized()
	var wide: float = one.at[TIP].distance_to(next.at[TIP])
	for k in 3:
		var from: Vector3 = one.at[TIP].lerp(next.at[TIP], (k + _rng.randf_range(-0.3, 0.3)) / 3.0)
		var to: Vector3 = from + (next.at[TIP] - one.at[TIP]).normalized() * minf(wide * _rng.randf_range(0.3, 0.6), 260.0)
		var long: float = (0.01 + 0.085 * pow(_rng.randf(), 2.0)) * one.tall * away * one.breaks
		var tip: Vector3 = to + (out * _rng.randf_range(0.5, 1.5) + Vector3.DOWN * _rng.randf_range(0.0, 1.0)).normalized() * long
		var place := Vector2(one.along, TIP)
		_add_face([from + Vector3.UP * 30.0, to + Vector3.UP * 30.0, tip], Color.WHITE, [place, place, place], [ALL_FOAM, ALL_FOAM, ALL_FOAM], lit, away)


## How close a place is to the light along the horizon, 0 to 1.
func _near_light(place: Vector3) -> float:
	return pow(maxf((place * Vector3(1, 0, 1)).normalized().dot((_light * Vector3(1, 0, 1)).normalized()), 0.0), 1.5)


## What a face looks like without foam. `three`: its corners as the light falls on it.
func _color_of(three: Array[Vector3], row: int, cut: Dictionary, lit: float, away: float) -> Color:
	var middle: Vector3 = (three[0] + three[1] + three[2]) / 3.0
	var flat := (middle * Vector3(1, 0, 1)).normalized()
	var normal: Vector3 = (three[1] - three[0]).cross(three[2] - three[0]).normalized()
	if normal.dot(flat) > 0.0:
		normal = -normal
	var share := clampf(middle.y / away / maxf(cut.tall, 0.01), 0.0, 1.0)
	var near := _near_light(middle)
	var inside := row < TIP
	# Light comes through where the water is thin, and most where the sky is open behind it.
	var through := smoothstep(0.2, 0.8, share) * (0.12 + 1.1 * near) * smoothstep(0.1, 0.45, cut.tall) * lit
	var color := DEEP.lerp(WATER, clampf(0.2 + 0.5 * cut.stripe + 0.35 * normal.y, 0.0, 1.0))
	color = color.lerp(JADE, minf(through * (0.45 + 0.65 * cut.stripe if inside else 0.15 + 0.45 * cut.stripe), 1.0))
	color *= 0.86 + 0.28 * _rng.randf()
	# Those that turn to the light get some of its gold.
	color = color.lerp(GOLD, 0.4 * maxf(normal.dot(_light), 0.0) * near * lit)
	return color


## `places`: where its corners lie along the wave and along the cut. `foams`: how much foam there is at each.
func _add_face(three: Array, color: Color, places: Array, foams: Array, lit: float, away: float) -> void:
	color = color.srgb_to_linear()
	for k in 3:
		_verts.append(three[k])
		_colors.append(Color(color, foams[k] / ALL_FOAM))
		_uvs.append(Vector2(three[k].y / away, _near_light(three[k]) * lit))
		_places.append(places[k])


## Bits of foam that the wind tears off the lip of the greatest wave and carries away.
func _add_spray() -> void:
	for i in SPRAY:
		var compass: float = WAVES[0][0] + _rng.randf_range(-12.0, 22.0)
		var here := _at(WAVES, compass)
		var cut := BREAKS[TIP + 1].lerp(BREAKS[TIP + 3], _rng.randf())
		var from: Vector3 = (_out(here, compass, cut) * (1.0 - cut.x * here.tall * TOWARD - 0.01) + Vector3.UP * cut.y * here.tall) * FAR
		# Few large ones and many small ones.
		var big := lerpf(30.0, 125.0, pow(_rng.randf(), 2.5))
		var turn := _rng.randf() * TAU
		var starts := _rng.randf()
		for k in 3:
			var angle := turn + k * TAU / 3.0 + _rng.randf_range(-0.6, 0.6)
			_verts.append(from)
			_colors.append(Color(1.0, 1.0, 1.0, 1.0))
			_uvs.append(Vector2(from.y / FAR, 2.0 + starts))
			_places.append(Vector2(cos(angle), sin(angle)) * big)
