class_name GreatSun
extends FarThing
## The sky of the weather "Giant sunset": a giant sun that goes down in hot air, in a sky of flat
## rings from gold to wine red. It hangs round whoever looks, behind all that stands on the land.
## Toward it the haze over the land glows gold, away from it it stays red. Only to look at.

const SHADER := preload("res://shaders/great_sun.gdshader")
## How wide it is, and how high its middle stands (degrees). Its foot is below the horizon. The light
## comes from its middle, or the road would lie in shadow all the way.
const WIDE := 67.0
const HIGH := 22.0
## How much of its light the haze takes on right in front of it, see Environment.fog_sun_scatter.
## Much more, and the far end of the road is lost in it.
const GLARE := 0.3

var _paint := ShaderMaterial.new()
var _glare := Vector3.ZERO


func build(_lap: TrackLayout, kind: Dictionary, sun: Vector3) -> void:
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_paint.shader = SHADER
	_paint.set_shader_parameter("sun", way_to(rad_to_deg(atan2(sun.x, -sun.z)), HIGH))
	_paint.set_shader_parameter("radius", WIDE * 0.5)
	_paint.set_shader_parameter("light", sun.normalized())
	var shines: Color = (kind.sky[3] as Color).srgb_to_linear()
	_glare = Vector3(shines.r, shines.g, shines.b) * float(kind.sun) * GLARE
	add_far(box, _paint, 0)


## How much of it there is, 0 to 1. At 0 it looks like the plain sky behind it, so it fades in and
## out with the weather.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("top", sky.sky_top_color)
	_paint.set_shader_parameter("horizon", sky.sky_horizon_color)
	_paint.set_shader_parameter("land", sky.ground_horizon_color)
	_paint.set_shader_parameter("curve", sky.sky_curve)
	_paint.set_shader_parameter("mist", mist)
	_paint.set_shader_parameter("glare", _glare * there)
	var air := get_viewport().find_world_3d().environment if is_inside_tree() else null
	if air:
		air.fog_sun_scatter = GLARE * there
		_paint.set_shader_parameter("veil", air.fog_sky_affect)
