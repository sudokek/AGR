class_name ZephyrSky
extends FarThing
## The sky of an airless moon: Zephyr, the planet it goes round, stands huge over the horizon as a
## bright crescent, and its rings pass over the moon. The small hard sun stands close beside it, so
## the light of the land comes from there. Only to look at.

const SHADER := preload("res://shaders/zephyr_sky.gdshader")
## How wide the planet is, and where its middle stands: its compass and how high (degrees).
const WIDE := 72.0
const COMPASS := 131.0
const HIGH := 25.0
## How much of the rings' face is seen from here, and how far they lean to one side (degrees).
const OPEN := 11.0
const LEAN := -5.0
## How far round from the planet's middle its light comes from (degrees). More is a broader crescent.
const ROUND := 66.0
## The rings from the inside out: from and to (radii of the planet), how much of the sky they cover, how
## bright they are, and how many ringlets each is made of. We are at 1.7. The threads far out and the
## dust between them go right round the sky, so that there is some of it to see with the planet behind us.
const RINGS := [[1.23, 1.335, 0.22, 0.6, 4], [1.345, 1.425, 0.95, 1.0, 5], [1.43, 1.532, 0.95, 1.0, 6], [1.575, 1.665, 0.7, 0.75, 4], [1.75, 1.762, 0.6, 0.8, 1], [1.93, 1.942, 0.5, 0.8, 1], [2.04, 2.24, 0.4, 0.8, 1], [2.28, 2.3, 0.5, 0.8, 1], [2.33, 2.336, 0.5, 0.9, 1], [3.0, 3.012, 0.45, 0.8, 1]]
const REACH := Vector2(1.2, 3.2)
const STRIP := 2048
## The thick ones are warm white. Where the dust is thin it is as blue as what is behind it.
const ICE := Color("f6e6cf")
const DUST := Color("8fa6d0")

## How bright the horizon of another weather may be before this sky fades in front of it, and when it is gone.
const DAY := Vector2(0.1, 0.4)

var _paint := ShaderMaterial.new()
var _there := 1.0


func build(_lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	var way := way_to(COMPASS, HIGH)
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var axis := up.rotated(way, deg_to_rad(LEAN))
	axis = (axis * cos(deg_to_rad(OPEN)) + way * sin(deg_to_rad(OPEN))).normalized()
	var toward := (sun - way * sun.dot(way)).normalized()
	# A ball round the camera: the shader goes by the way each pixel looks.
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	_paint.shader = SHADER
	_paint.set_shader_parameter("way_there", way)
	_paint.set_shader_parameter("off", 1.0 / sin(deg_to_rad(WIDE * 0.5)))
	_paint.set_shader_parameter("axis", axis)
	_paint.set_shader_parameter("sun", sun.normalized())
	_paint.set_shader_parameter("lit_from", way * cos(deg_to_rad(ROUND)) + toward * sin(deg_to_rad(ROUND)))
	_paint.set_shader_parameter("rings", _strip())
	_paint.set_shader_parameter("reach", REACH)
	add_far(ball, _paint, -100)


## The rings as a picture one pixel high. The engine makes its smaller copies, so that bands thinner than
## a pixel of the screen don't flicker.
static func _strip() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var picture := Image.create(STRIP, 1, false, Image.FORMAT_RGBA8)
	picture.fill(Color(ICE, 0.0))
	for ring: Array in RINGS:
		var at: float = ring[0]
		for i: int in ring[4]:
			var to: float = ring[1] if i == ring[4] - 1 else lerpf(at, ring[1], rng.randf_range(0.6, 1.4) / (ring[4] - i))
			var shade: float = ring[3] * (rng.randf_range(0.64, 1.0) if ring[4] > 1 else 1.0)
			var thick: float = ring[2] * (rng.randf_range(0.7, 1.0) if ring[4] > 1 else 1.0)
			var color := Color(DUST.lerp(ICE, smoothstep(0.1, 0.8, thick)) * shade, thick)
			for k in range(roundi((at - REACH.x) / (REACH.y - REACH.x) * STRIP), roundi((to - REACH.x) / (REACH.y - REACH.x) * STRIP)):
				picture.set_pixel(k, 0, color)
			at = to
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


## A fog bank hides it, and so does a weather that brings a bright sky of its own.
func show_sky(there: float, sky: ProceduralSkyMaterial, _mist: Color) -> void:
	_there = there * (1.0 - smoothstep(DAY.x, DAY.y, sky.sky_horizon_color.get_luminance()))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_paint.set_shader_parameter("away", camera.far * 0.94)
	# Rain or thick air over the whole lap closes the sky, as for the planets of the other worlds.
	var air := get_viewport().find_world_3d().environment
	var closed := clampf(air.fog_sky_affect / SkyBodies.GONE, 0.0, 1.0) if air else 0.0
	_paint.set_shader_parameter("there", _there * (1.0 - closed))
