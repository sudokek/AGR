class_name StormCloud
extends FarThing
## The one big thing of the weather "Thunderhead": a single storm cloud in the west, as high as it is
## far away, with an anvil that spreads over the sky, the last sun on one side of it and rain under
## it. Lightning lights it up from inside. It lies in the sea too: on the stretch that is flown upside
## down, the sea overhead shows it. Across from the sun a rose band of dusk stands over the horizon.
## Only to look at.

const CLOUD := preload("res://assets/scenery/storm_cloud.res")
const PICTURE := preload("res://assets/scenery/storm_cloud_mirror.res")
const CLOUD_SHADER := preload("res://shaders/storm_cloud.gdshader")
const RAIN_SHADER := preload("res://shaders/storm_rain.gdshader")
const DUSK_SHADER := preload("res://shaders/storm_dusk.gdshader")
const SEA_SHADER := preload("res://shaders/storm_sea.gdshader")
const ROAD_SHADER := preload("res://shaders/wet_road.gdshader")
## The last sun in the wet road. Its own spot would be white and blind.
const SUN_ON_ROAD := Color("d98050")
## Which way its middle stands, and from how low to how high up lightning lights it (degrees).
const MIDDLE := 270.0
const SPOTS := Vector2(12.0, 30.0)
## The rose band across from the sun: which way its middle lies, how wide it is, and how far off.
const DUSK := Vector3(48.0, 172.0, 6000.0)

var _cloud := ShaderMaterial.new()
var _rain := ShaderMaterial.new()
var _dusk := ShaderMaterial.new()
var _sea := ShaderMaterial.new()
var _road := ShaderMaterial.new()
## What lies over the land with the sea, and over the roads: [node, material].
var _over: Array[Array] = []
var _was := 0.0


func build(_lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	_cloud.shader = CLOUD_SHADER
	add_far(CLOUD, _cloud, 0).rotation_degrees.y = -MIDDLE
	_rain.shader = RAIN_SHADER
	add_far(bow(MIDDLE, 100.0, 5900.0, 0.0, 1050.0, 40), _rain)
	_dusk.shader = DUSK_SHADER
	_dusk.set_shader_parameter("away", DUSK.z)
	_dusk.set_shader_parameter("half_wide", deg_to_rad(DUSK.y * 0.5) * DUSK.z)
	add_far(bow(DUSK.x, DUSK.y, DUSK.z, 0.0, DUSK.z * 0.85, 40), _dusk, -91)
	_sea.shader = SEA_SHADER
	_sea.set_shader_parameter("cloud", PICTURE)
	_sea.set_shader_parameter("middle", MIDDLE)
	_sea.set_shader_parameter("sun", sun.normalized())
	# Before the rain and the flames over it.
	_sea.render_priority = -80
	_road.shader = ROAD_SHADER
	_road.set_shader_parameter("sun", sun.normalized())
	_road.set_shader_parameter("gold", SUN_ON_ROAD)
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var on := node.mesh.surface_get_material(0) as ShaderMaterial if node.mesh and node.mesh.get_surface_count() > 0 else null
		if on and on.shader == Scenery.SHADER and on.get_shader_parameter("waves") == 1:
			_over.append([node, _sea])
		elif on and on.shader == Track.SURFACE_SHADER:
			_over.append([node, _road])


func begin() -> void:
	flash(0.0)


func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint: ShaderMaterial in [_cloud, _rain, _dusk, _sea, _road]:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)
	for paint: ShaderMaterial in [_cloud, _sea]:
		paint.set_shader_parameter("top", sky.sky_top_color)
		paint.set_shader_parameter("horizon", sky.sky_horizon_color)
	_cloud.set_shader_parameter("curve", sky.sky_curve)
	for node: Node3D in get_children():
		node.visible = there > 0.0
	_mirror(there > 0.0)


## Each strike is somewhere else in it, right over the bolt.
func flash(bright: float) -> void:
	if bright > 0.0 and _was == 0.0:
		var spot := way_to(struck, randf_range(SPOTS.x, SPOTS.y))
		for paint: ShaderMaterial in [_cloud, _sea]:
			paint.set_shader_parameter("spot", spot)
	if bright != _was:
		for paint: ShaderMaterial in [_cloud, _rain, _sea]:
			paint.set_shader_parameter("flash", bright)
	_was = bright


func _mirror(shown: bool) -> void:
	for one in _over:
		if is_instance_valid(one[0]):
			one[0].material_overlay = one[1] if shown else null


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_mirror(false)
