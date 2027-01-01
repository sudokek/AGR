class_name Moonrise
extends MeshInstance3D
## The big low moon of the weather "Moonrise", with the light round it and thin clouds in front of
## it. It is one flat picture at the end of what the camera sees, painted by its shader. What the
## moon does to the land and the water is in shaders/moonlit.gdshaderinc.

const PAINT := preload("res://shaders/moonrise.gdshader")
## How many times as wide as the moon the picture is, for its light and the clouds.
const ROOM := 5.0

var _paint := ShaderMaterial.new()


## `wide`: of the moon, in degrees. `way`: where it stands, seen from anywhere.
func build(wide: float, way: Vector3) -> void:
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 2.0
	mesh = square
	_paint.shader = PAINT
	_paint.set_shader_parameter("way", way.normalized())
	_paint.set_shader_parameter("reach", tan(deg_to_rad(wide * 0.5)) * ROOM)
	_paint.set_shader_parameter("room", ROOM)
	# Before everything else that lets light through.
	_paint.render_priority = -90
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader keeps it round the camera.
	custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	_paint.set_shader_parameter("away", camera.far * SkyBodies.AWAY)
	var air := get_viewport().find_world_3d().environment
	if air:
		# A fog bank hides it.
		_paint.set_shader_parameter("hidden", clampf(air.fog_sky_affect, 0.0, 1.0))
