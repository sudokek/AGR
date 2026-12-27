class_name SkyBodies
extends Node3D
## What hangs in the sky of a world: planets, moons, a far sun. They are models from
## assets/scenery/sky.glb, kept at one distance from whoever looks, so that they never
## come closer, and they fade into the sky when the weather closes it. Stars too.

const SHADER := preload("res://shaders/sky_body.gdshader")
## The globes of the planets people race on, by name, as wide as this without their rings (m).
const GLOBE := "res://assets/scenery/flagship_%s.glb"
const GLOBE_WIDE := 120.0
## How wide the other models are (m), and how flat they are drawn along the line of sight, so
## that a big one still fits in front of the farthest thing the camera draws.
const MODELLED := 200.0
const SQUASH := 0.25
## How far away they are drawn, as a share of how far the camera draws at all.
const AWAY := 0.8
## How closed the sky has to be for them to be gone: Environment.fog_sky_affect.
const GONE := 0.45
## dusk: how much more of it is night than the sun's place says. haze: the air round it.
const AIR := {"Ochre": {"dusk": 0.35, "haze": Color(1.0, 0.78, 0.55, 0.85)}}

var _bodies: Array[MeshInstance3D] = []
## For each: which way it lies, and the tangent of half the angle it takes up.
var _ways: Array[Vector3] = []
var _spans: PackedFloat32Array = []
var _wides: PackedFloat32Array = []
var _paint := ShaderMaterial.new()
var _stars: MultiMeshInstance3D


## bodies: [model or planet, degrees across, degrees above the horizon, compass direction] each, and
## how faint it is, from 0 to 1, for one that should stay in the background.
## low: how high the sun stands and where, as in Scenery.LOOKS.
## stars: how many stars there are.
func build(bodies: Array, low: Vector2, stars := 0) -> void:
	_paint.shader = SHADER
	_paint.set_shader_parameter("squash", SQUASH)
	_paint.set_shader_parameter("sun", Basis.from_euler(Vector3(deg_to_rad(low.x), deg_to_rad(low.y), 0.0)).z)
	if stars > 0:
		_add_stars(stars)
	if bodies.is_empty():
		return
	var scene: Node = (load("res://assets/scenery/sky.glb") as PackedScene).instantiate()
	var models := {}
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		models[String(node.name)] = node.mesh
	scene.free()
	for body: Array in bodies:
		var id: String = body[0]
		var globe := ResourceLoader.exists(GLOBE % id.to_lower())
		if not globe and not models.has(id):
			continue
		var node := MeshInstance3D.new()
		node.mesh = Scenery.models_in(["flagship_" + id.to_lower()])[id.to_lower()] if globe else models[id]
		if globe:
			# With fewer corners its colors would jump.
			node.lod_bias = 100.0
		node.material_override = _paint
		node.set_instance_shader_parameter("faint", body[4] if body.size() > 4 else 0.0)
		for key: String in AIR.get(body[0], {}):
			node.set_instance_shader_parameter(key, AIR[body[0]][key])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up := deg_to_rad(body[2])
		var turn := deg_to_rad(body[3])
		var way := Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))
		node.basis = Basis.looking_at(way, Vector3.UP)
		add_child(node)
		_bodies.append(node)
		_ways.append(way)
		_spans.append(tan(deg_to_rad(body[1]) * 0.5))
		_wides.append(GLOBE_WIDE if globe else MODELLED)


## Small squares at a distance of 1, which _process() moves out to where the sky is.
func _add_stars(count: int) -> void:
	var square := QuadMesh.new()
	square.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = square
	many.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in count:
		var up := rng.randf_range(-0.35, 1.0)
		var way := Vector3(sqrt(1.0 - up * up), up, 0.0).rotated(Vector3.UP, rng.randf() * TAU)
		# Most are faint, few are bright.
		var light := pow(rng.randf(), 4.0)
		var side := Vector3.UP if absf(up) < 0.9 else Vector3.RIGHT
		many.set_instance_transform(i, Transform3D(Basis.looking_at(way, side).scaled_local(Vector3.ONE * lerpf(0.0011, 0.0030, light)), way))
		many.set_instance_custom_data(i, Color(lerpf(0.35, 1.0, light), rng.randf() * TAU, 0.0))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = many
	_stars.material_override = _paint.duplicate()
	(_stars.material_override as ShaderMaterial).set_shader_parameter("star", 1.0)
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.get_global_transform_interpolated().origin
	var away := camera.far * AWAY
	for i in _bodies.size():
		var size := 2.0 * away * _spans[i] / _wides[i]
		# Never so big that its far side is cut off.
		away = minf(away, camera.far * 0.97 / (1.0 + _spans[i] * SQUASH))
		_bodies[i].global_transform = Transform3D(Basis.looking_at(_ways[i], Vector3.UP).scaled_local(Vector3(size, size, size * SQUASH)), eye + _ways[i] * away)
	if _stars:
		_stars.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * camera.far * 0.95), eye)
	var air := get_viewport().find_world_3d().environment
	if air and air.sky and air.sky.sky_material is ProceduralSkyMaterial:
		var paint: ProceduralSkyMaterial = air.sky.sky_material
		for one: ShaderMaterial in [_paint, _stars.material_override] if _stars else [_paint]:
			one.set_shader_parameter("sky", paint.sky_top_color.lerp(paint.sky_horizon_color, 0.35))
			one.set_shader_parameter("hidden", clampf(air.fog_sky_affect / GONE, 0.0, 1.0))
