class_name StormSlit
extends FarThing
## The sky of the weather "Sulphur rain": dirty smog in layers under a nearly black sky, with a dull
## glow along the horizon. It hangs round whoever looks, behind all that stands on the land. The
## acid that the road runs through shines, and the chimneys are black with soot. The gas on the land
## is a thing of its own, see PoisonGas. Only to look at.

const SHADER := preload("res://shaders/storm_slit.gdshader")
const ACID := preload("res://shaders/acid_road.gdshader")
const SOOT := preload("res://shaders/soot.gdshader")
## The models that soot lies on.
const SOOTY: Array[String] = ["rust_stacks"]

var _paint := ShaderMaterial.new()
## What lies over things of the land, and over which: [node, material].
var _acid := ShaderMaterial.new()
var _soot := ShaderMaterial.new()
var _covered: Array[Array] = []
## The gas over the land, and all that rises from it.
var _gas := PoisonGas.new()


func build(lap: TrackLayout, kind: Dictionary, sun: Vector3) -> void:
	# A plain box: the shader goes by the way each pixel looks.
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.flip_faces = true
	_paint.shader = SHADER
	_paint.set_shader_parameter("sun", sun.normalized())
	add_far(box, _paint, 0)
	_gas.scene = scene
	add_child(_gas)
	_gas.build(lap, kind, sun)
	_acid.shader = ACID
	_soot.shader = SOOT
	_soot.set_shader_parameter("sun", sun.normalized())
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var on := node.mesh.surface_get_material(0) if node.mesh and node.mesh.get_surface_count() > 0 else null
		if on is ShaderMaterial and on.shader == Scenery.GROUND_SHADER and on.get_shader_parameter("glow"):
			_covered.append([node, _acid])
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		for one in land.props:
			if one.model.get_slice("/", 1) in SOOTY:
				_covered.append([one.node, _soot])


## At 0 it looks like the plain sky behind it, so it fades in and out with the weather.
func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	_paint.set_shader_parameter("there", there)
	_paint.set_shader_parameter("top", sky.sky_top_color)
	_paint.set_shader_parameter("horizon", sky.sky_horizon_color)
	_paint.set_shader_parameter("land", sky.ground_horizon_color)
	_paint.set_shader_parameter("mist", mist)
	_acid.set_shader_parameter("there", there)
	_soot.set_shader_parameter("there", there)
	_gas.show_sky(there, sky, mist)
	_cover(there > 0.0)


func _cover(yes: bool) -> void:
	for one in _covered:
		if is_instance_valid(one[0]):
			one[0].material_overlay = one[1] if yes else null


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cover(false)
