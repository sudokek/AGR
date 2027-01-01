class_name SeaLight
extends FarThing
## What the weather "Sunlit sea" puts up: the surface of the sea high above the reef, seen from below,
## with the sun on it. It hangs over whoever looks, behind all that stands on the sea bed. Only to
## look at.

const SHADER := preload("res://shaders/sea_light.gdshader")
const GIANT := preload("res://shaders/sea_giant.gdshader")
## How far over the highest piece of road the surface is (m). Much lower, and its bright and dark faces
## would flash by at race speed.
const OVER := 1600.0
## The giant of the reef once more, far off and far bigger. It keeps its place in the sky, so that it
## is a dark shape before the light on many stretches: its way by compass and up, which way it swims
## (degrees), how far away it is (m) and how many times as big. Never are two of them in sight.
const GIANTS: Array[Dictionary] = [
	{"at": Vector2(4, 27), "swims": 95.0, "away": 1100.0, "size": 4.0},
	{"at": Vector2(230, 29), "swims": 130.0, "away": 1100.0, "size": 4.0},
]

var _paint := ShaderMaterial.new()
var _giant := ShaderMaterial.new()


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	var highest := 0.0
	for i in int(lap.length / 40.0):
		highest = maxf(highest, lap.point(i * 40.0, 0.0, 0.0).y)
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_paint.shader = SHADER
	_paint.set_shader_parameter("level", highest + OVER)
	_paint.set_shader_parameter("sun", sun.normalized())
	add_far(box, _paint, 0)
	var parts: Dictionary = Creatures.PARTS.reef_giant
	_giant.shader = GIANT
	_giant.set_shader_parameter("tail", parts.tail)
	_giant.set_shader_parameter("wing", parts.wing)
	_giant.set_shader_parameter("body_long", parts.length)
	for one in GIANTS:
		var giant := add_far(Scenery.models_in(["giants"])["reef_giant"], _giant, 0)
		giant.transform = Transform3D(Basis.looking_at(way_to(one.swims)).scaled(Vector3.ONE * float(one.size)), way_to(one.at.x, one.at.y) * float(one.away))


## How much of it there is, 0 to 1. At 0 it looks like the plain sky behind it.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint: ShaderMaterial in [_paint, _giant]:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("top", sky.sky_top_color)
		paint.set_shader_parameter("horizon", sky.sky_horizon_color)
		paint.set_shader_parameter("curve", sky.sky_curve)
	_paint.set_shader_parameter("land", sky.ground_horizon_color)
	_paint.set_shader_parameter("mist", mist)
