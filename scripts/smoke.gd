class_name Smoke
## The smoke of a ship that is nearly gone, and that of one blowing up. How it looks is
## the player's choice: little blocks, puffs, or clouds with depth to them.

## By kind: color, then as blocks and as clouds: how many, seconds each lasts, how big,
## and its slowest and fastest speed. A cloud grows by the last number.
const KINDS := {
	"trail": [Color(0.2, 0.17, 0.2, 0.85), [70, 0.6, 0.65, 1.5, 5.0], [70, 0.9, 1.8, 0.5, 3.0, 2.2]],
	"blast": [Color(0.12, 0.1, 0.12, 1.0), [50, 1.8, 1.6, 5.0, 21.0], [26, 2.6, 5.2, 4.0, 17.0, 2.4]],
}
## m from the camera: gone at the first, all there at the second, so none fills the screen.
const NEAR := {"trail": Vector2(1.5, 6.0), "blast": Vector2(5.0, 16.0)}
const STEPS := {"normal": 0, "volumetric": 12}

static var _noise: ImageTexture3D
static var _materials := {}


static func make(kind: String, size := 1.0) -> CPUParticles3D:
	var color: Color = KINDS[kind][0]
	var blocks: Array = KINDS[kind][1]
	var once := kind == "blast"
	var look: String = Settings.of("smoke")
	if look == "low":
		var bits := ShipWreck._particles(color, int(blocks[0] * size), blocks[1], blocks[2], blocks[3], blocks[4], once)
		var paint: BaseMaterial3D = bits.mesh.surface_get_material(0)
		paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		paint.distance_fade_min_distance = NEAR[kind].x
		paint.distance_fade_max_distance = NEAR[kind].y
		return bits
	var cloud: Array = KINDS[kind][2]
	var smoke := ShipWreck._particles(color, maxi(int(cloud[0] * size), 4), cloud[1], 1.0, cloud[3], cloud[4], once, _puff(cloud[2], _material(kind, look)))
	smoke.gravity = Vector3(0.0, 3.0, 0.0)
	smoke.damping_min = 1.0
	smoke.damping_max = 4.0
	smoke.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var grow := Curve.new()
	grow.max_value = cloud[5]
	grow.add_point(Vector2(0.0, 0.7), 0.0, 6.0)
	grow.add_point(Vector2(1.0, cloud[5]))
	smoke.scale_amount_curve = grow
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	var life := Gradient.new()
	life.set_color(0, Color.WHITE)
	life.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	smoke.color_ramp = life
	var own := Gradient.new()
	own.set_color(0, Color.BLACK)
	own.set_color(1, Color.WHITE)
	smoke.color_initial_ramp = own
	return smoke


## One cloud. The smoke gets it from the start: swapping the mesh of particles that are made
## already logs an error now and then, as the old one can be gone before the new one is in.
static func _puff(size: float, paint: Material) -> QuadMesh:
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * size
	puff.material = paint
	return puff


## What a ship throws up from ground it races over: sand, snow or water of this color.
static func spray(color: Color, liquid: bool) -> CPUParticles3D:
	# Water flies in drops, and the rest in clouds, or in blocks like all smoke when that is low.
	var look: String = Settings.of("smoke")
	var clouds := not liquid and look != "low"
	var puff: Mesh = null
	if clouds:
		var paint: ShaderMaterial = _material("trail", look).duplicate()
		paint.set_shader_parameter("tint", color)
		puff = _puff(2.1, paint)
	var bits := ShipWreck._particles(color, 60 if clouds else 130, 0.5, 0.2 if liquid else 0.3, 1.0, 2.0, false, puff)
	if not clouds:
		var bit: BaseMaterial3D = bits.mesh.surface_get_material(0)
		# Solid beside the ship, and see-through only right before the camera.
		bit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bit.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		bit.distance_fade_min_distance = 2.0
		bit.distance_fade_max_distance = 6.0
	bits.gravity = Vector3(0.0, -52.0 if liquid else -10.0, 0.0)
	bits.direction = Vector3(0.0, 0.11 if liquid else 0.07, -1.0)
	bits.spread = 7.0 if liquid else 5.0
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(1.9, 0.1, 0.8)
	if clouds:
		var grow := Curve.new()
		grow.max_value = 3.0
		grow.add_point(Vector2(0.0, 0.5))
		grow.add_point(Vector2(1.0, 2.6))
		bits.scale_amount_curve = grow
		bits.scale_amount_min = 0.6
		bits.scale_amount_max = 1.3
		var life := Gradient.new()
		life.set_color(0, Color.WHITE)
		life.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		bits.color_ramp = life
		var own := Gradient.new()
		own.set_color(0, Color.BLACK)
		own.set_color(1, Color.WHITE)
		bits.color_initial_ramp = own
	return bits


## The wake a ship leaves over sand: it hangs where it was thrown up and spreads.
static func dust(color: Color) -> CPUParticles3D:
	var look: String = Settings.of("smoke")
	var clouds := look != "low"
	var puff: Mesh = null
	if clouds:
		var paint: ShaderMaterial = _material("trail", look).duplicate()
		paint.set_shader_parameter("tint", Color(color, 0.5))
		paint.set_shader_parameter("near", Vector2(4.0, 14.0))
		puff = _puff(3.0, paint)
	var bits := ShipWreck._particles(color, 98 if clouds else 122, 3.2, 0.55, 2.0, 7.0, false, puff)
	# Each hangs for 2.8 to 3.2 seconds, so that the trail has no hard end.
	bits.lifetime_randomness = 0.125
	bits.direction = Vector3(0.0, 0.5, -1.0)
	bits.spread = 60.0
	bits.gravity = Vector3(0.0, 1.2, 0.0)
	bits.damping_min = 2.0
	bits.damping_max = 5.0
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(1.6, 0.2, 2.5)
	if not clouds:
		var bit: BaseMaterial3D = bits.mesh.surface_get_material(0)
		bit.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		bit.distance_fade_min_distance = 5.0
		bit.distance_fade_max_distance = 14.0
		return bits
	bits.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var grow := Curve.new()
	grow.max_value = 2.4
	grow.add_point(Vector2(0.0, 0.6), 0.0, 4.0)
	grow.add_point(Vector2(1.0, 2.4))
	bits.scale_amount_curve = grow
	bits.scale_amount_min = 0.7
	bits.scale_amount_max = 1.3
	var life := Gradient.new()
	life.set_color(0, Color.WHITE)
	life.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	bits.color_ramp = life
	var own := Gradient.new()
	own.set_color(0, Color.BLACK)
	own.set_color(1, Color.WHITE)
	bits.color_initial_ramp = own
	return bits


static func _material(kind: String, look: String) -> ShaderMaterial:
	var key := "%s %s" % [kind, look]
	if not _materials.has(key):
		if _noise == null:
			_noise = _make_noise()
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/smoke.gdshader")
		material.set_shader_parameter("tint", KINDS[kind][0].lightened(0.16))
		material.set_shader_parameter("thick", 1.3 if look == "normal" else 1.6)
		material.set_shader_parameter("steps", STEPS[look])
		material.set_shader_parameter("near", NEAR[kind])
		material.set_shader_parameter("noise", _noise)
		_materials[key] = material
	return _materials[key]


static func _make_noise() -> ImageTexture3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.07
	noise.fractal_octaves = 3
	var made := ImageTexture3D.new()
	var slices := noise.get_seamless_image_3d(32, 32, 32)
	made.create(slices[0].get_format(), 32, 32, 32, false, slices)
	return made
