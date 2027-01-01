class_name HaloSky
extends FarThing
## The sky of the weather "Ice halo": a low white sun in air full of ice crystals, with a giant ring of
## light round it, a mock sun on each side, and a pale band round the whole sky, so that there is some
## of it ahead on every stretch. A bank of fog on the road hides it, until the road comes out on top.
## Only to look at.

const SHADER := preload("res://shaders/halo_sky.gdshader")

var _paint := ShaderMaterial.new()


func build(_lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_paint.shader = SHADER
	_paint.set_shader_parameter("sun", sun.normalized())
	add_far(box, _paint, 0)


## How much of it there is, 0 to 1. At 0 it looks like the plain sky behind it, with as much fog over it.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("top", sky.sky_top_color)
	_paint.set_shader_parameter("horizon", sky.sky_horizon_color)
	_paint.set_shader_parameter("land", sky.ground_horizon_color)
	_paint.set_shader_parameter("curve", sky.sky_curve)
	_paint.set_shader_parameter("mist", mist)
	var air := get_viewport().find_world_3d().environment if is_inside_tree() else null
	if air:
		_paint.set_shader_parameter("veil", air.fog_sky_affect)
