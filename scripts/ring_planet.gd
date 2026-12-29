class_name RingPlanet
extends Node3D
## The planet in the middle of a ring that goes all the way round it, seen from the ring: the globe
## of the planet, big enough to hang over the road, with clouds, towns at night and its thin air.

const GLOBE := "res://assets/scenery/flagship_%s.glb"
const GROUND := preload("res://shaders/ring_planet.gdshader")
const AIR := preload("res://shaders/ring_planet_air.gdshader")
## How far the ring is from the planet's middle, in planet radii. The skies of the planet's maps
## use the same number.
const RING := 1.65
## How far out its air shows, in planet radii.
const TOP := 1.045


## planet: its name. wide: how far the ring's road is from its middle line (m), where this node has to be.
## star: the direction to the star. The planet's poles lie along the ring's middle line, X.
func build(planet: String, wide: float, star: Vector3) -> void:
	var radius := wide / RING
	var id := planet.to_lower()
	var globe := MeshInstance3D.new()
	globe.mesh = Scenery.models_in(["flagship_" + id])[id]
	globe.material_override = _paint(GROUND, star)
	# With fewer corners its colors would jump.
	globe.lod_bias = 100.0
	globe.basis = Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3.ONE * (radius / (SkyBodies.GLOBE_WIDE * 0.5)))
	_add(globe)
	var ball := SphereMesh.new()
	ball.radius = radius * TOP
	ball.height = ball.radius * 2.0
	ball.radial_segments = 96
	ball.rings = 48
	var glow := MeshInstance3D.new()
	glow.mesh = ball
	glow.material_override = _paint(AIR, star)
	(glow.material_override as ShaderMaterial).set_shader_parameter("ground", radius)
	(glow.material_override as ShaderMaterial).set_shader_parameter("top", radius * TOP)
	_add(glow)


func _paint(shader: Shader, star: Vector3) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("star", star.normalized())
	return paint


func _add(node: MeshInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
