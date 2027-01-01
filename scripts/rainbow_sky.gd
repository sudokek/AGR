class_name RainbowSky
extends FarThing
## The sky of the weather "Rainbow": a low sun in clear air on one side, the shower it has just left
## on the other, and a double rainbow on that. It hangs round whoever looks, behind all that stands
## on the land and behind Sylva's ring. The road is wet: gold toward the sun, and puddles where it is
## bare ground. Only to look at.

const SHADER := preload("res://shaders/rainbow_sky.gdshader")

## What lies over the road and over the bare ground that is the road, by what they are drawn with.
const WET := {
	Track.SURFACE_SHADER: preload("res://shaders/wet_road.gdshader"),
	Scenery.GROUND_SHADER: preload("res://shaders/wet_ground.gdshader"),
}

var _paint := ShaderMaterial.new()
## The roads, and the wet on each: [node, material].
var _roads: Array[Array] = []


func build(_lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_paint.shader = SHADER
	_paint.set_shader_parameter("sun", sun.normalized())
	add_far(box, _paint, 0)
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var on := node.mesh.surface_get_material(0) if node.mesh and node.mesh.get_surface_count() > 0 else null
		if on is ShaderMaterial and WET.has(on.shader):
			var wet := ShaderMaterial.new()
			wet.shader = WET[on.shader]
			wet.set_shader_parameter("sun", sun.normalized())
			_roads.append([node, wet])


## How much of it there is, 0 to 1. At 0 it looks like the plain sky behind it, so it fades in and
## out with the weather.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("top", sky.sky_top_color)
	_paint.set_shader_parameter("horizon", sky.sky_horizon_color)
	_paint.set_shader_parameter("land", sky.ground_horizon_color)
	_paint.set_shader_parameter("mist", mist)
	for road in _roads:
		road[1].set_shader_parameter("there", there)
	_wet_roads(there > 0.0)


func _wet_roads(wet: bool) -> void:
	for road in _roads:
		if is_instance_valid(road[0]):
			road[0].material_overlay = road[1] if wet else null


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_wet_roads(false)
