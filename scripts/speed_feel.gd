class_name SpeedFeel
extends Node3D
## What makes speeds past the speed of sound look as fast as they are: things close beside the
## road smear past, and air streams back off the ship. The camera, the lines at the edges of the
## screen and the sounds take from here how far past it a ship is, so they all grow together.

## The speeds between which everything here grows (m/s over the ground): the speed of sound, up to
## which it all looks as it always did, and Mach 5, 6,175 km/h.
const FROM := SoundBarrier.SPEED
const TO := SoundBarrier.SPEED * SoundBarrier.LAST
## A boost at that speed goes a little past it.
const MOST := 1.15
## Seconds the film is open: how long a way the things beside the road smear. The real thing at
## 60 pictures a second is 1/60.
const SHUTTER := 1.0 / 60.0
## By which share of the way from FROM to TO the blur is all there.
const BLUR_FULL := 0.8
## The longest smear at FROM and at TO, 2 being the whole width of the picture, and how much
## longer in a boost.
const LONGEST := Vector2(0.06, 0.16)
const BOOST_LONGER := 0.3
## What each level of the "Speed blur" setting is: the most looks a pixel takes along its smear,
## how many pixels apart they are before that, and how long the smears are. More looks are
## smoother and cost the graphics card more.
const LEVELS := {
	"low": [10, 12.0, 0.6],
	"medium": [20, 7.0, 0.8],
	"high": [40, 4.0, 1.0],
	"ultra": [60, 3.0, 1.0],
	"cinematic": [96, 2.5, 1.5],
}
## How much of the air round the ship there is at FROM and at TO, and on top of that in a boost.
const AIR := Vector2(0.0, 0.4)
const BOOST_AIR := 0.25
## From where on the air at the nose glows, as a share of the way.
const HOT := Vector2(0.7, 1.2)
## How often the streaks of air go by in a second, at FROM and at TO.
const STREAMS := Vector2(1.4, 3.2)
## Seconds a boost takes to show in all this, and to be gone again.
const BOOST_TIMES := Vector2(0.1, 0.45)
## The shape of that air: how far ahead of the ship's middle it starts and behind it ends, and
## how wide it is there (m).
const NOSE := 3.9
const TAIL := 13.0
const WIDE := 4.6
const SHIPS := 6
const NEAR := 90.0

## Everybody in the race, to keep them sharp.
var racers: Racers

var _camera: ChaseCamera
var _blur := MeshInstance3D.new()
var _blur_paint := ShaderMaterial.new()
var _air := MeshInstance3D.new()
var _air_paint := ShaderMaterial.new()
var _flown := 0.0
var _boost := 0.0


## How far a ship is past the speed of sound, 0 to 1 at Mach 5, and up to MOST in a boost.
static func beyond(ship: Ship) -> float:
	return clampf(inverse_lerp(FROM, TO, ship.real_speed()), 0.0, MOST)


func _init(camera: ChaseCamera) -> void:
	_camera = camera
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_blur_paint.shader = preload("res://shaders/speed_blur.gdshader")
	# After the shimmer of hot air, and before flames, glass and everything else one can see
	# through, which would vanish under it.
	_blur_paint.render_priority = -99
	var quad := QuadMesh.new()
	quad.material = _blur_paint
	_blur.mesh = quad
	_blur.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	_air_paint.shader = preload("res://shaders/speed_air.gdshader")
	_air.mesh = _shell()
	_air.material_override = _air_paint
	for part: MeshInstance3D in [_blur, _air]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		add_child(part)


func _process(delta: float) -> void:
	var ship := _camera.ship
	if ship == null or ship.layout == null:
		return
	var from_behind := ship.alive and not ship.fell and not _camera.in_crowd()
	var past := beyond(ship) if from_behind else 0.0
	_boost = move_toward(_boost, 1.0 if ship.boosting and from_behind else 0.0, delta / (BOOST_TIMES.x if ship.boosting else BOOST_TIMES.y))
	_show_blur(ship, past)
	_show_air(ship, past, delta)


func _show_blur(ship: Ship, past: float) -> void:
	var level: Array = LEVELS.get(Settings.of("blur"), [])
	var much := smoothstep(0.0, BLUR_FULL, past) if level else 0.0
	_blur.visible = much > 0.01
	if not _blur.visible:
		return
	var at := ship.get_global_transform_interpolated()
	var road := ship.layout.on_road(ship.s, ship.x)
	var way := Vector3(sin(ship.heading), 0.0, -cos(ship.heading))
	var longer: float = level[2] * (1.0 + BOOST_LONGER * _boost)
	_blur_paint.set_shader_parameter("looks", level[0])
	_blur_paint.set_shader_parameter("apart", level[1])
	_blur_paint.set_shader_parameter("strength", much)
	_blur_paint.set_shader_parameter("flies", road.basis * way * ship.real_speed() * SHUTTER * longer)
	_blur_paint.set_shader_parameter("longest", lerpf(LONGEST.x, LONGEST.y, minf(past, 1.0)) * longer)
	_blur_paint.set_shader_parameter("road_at", road.origin + road.basis.x * -ship.x)
	_blur_paint.set_shader_parameter("road_up", road.basis.y)
	_blur_paint.set_shader_parameter("road_side", road.basis.x)
	var near := PackedVector3Array([at.origin])
	if racers:
		var eye := _camera.global_position
		var others := racers.order.filter(func(other: Ship) -> bool: return other != ship and other.visible and other.global_position.distance_squared_to(eye) < NEAR * NEAR)
		others.sort_custom(func(a: Ship, b: Ship) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
		for other: Ship in others.slice(0, SHIPS - 1):
			near.append(other.get_global_transform_interpolated().origin)
	_blur_paint.set_shader_parameter("ship_count", near.size())
	near.resize(SHIPS)
	_blur_paint.set_shader_parameter("ships", near)


func _show_air(ship: Ship, past: float, delta: float) -> void:
	var much: float = (lerpf(AIR.x, AIR.y, past) + BOOST_AIR * _boost * minf(past * 4.0, 1.0)) * Settings.share("lines")
	_air.visible = much > 0.01
	if not _air.visible:
		return
	_flown = fposmod(_flown + delta * lerpf(STREAMS.x, STREAMS.y, past) * (1.0 + 0.3 * _boost), 1000.0)
	_air.global_transform = ship.get_global_transform_interpolated()
	var first := _camera.view == ChaseCamera.View.FIRST and not ship.remote
	_air_paint.set_shader_parameter("strength", much)
	_air_paint.set_shader_parameter("flown", _flown)
	_air_paint.set_shader_parameter("hot", smoothstep(HOT.x, HOT.y, past + 0.2 * _boost))
	_air_paint.set_shader_parameter("clear", Vector2(0.45, 0.9) if first else Vector2(0.2, 0.65))


## A bell round the ship that opens to the back.
static func _shell() -> ArrayMesh:
	const ROUND := 40
	const RINGS := 9
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		var along := pow(float(ring) / RINGS, 1.5)
		var wide := 0.2 + WIDE * pow(along, 0.62)
		for k in ROUND + 1:
			var turn := TAU * k / ROUND
			made.set_uv(Vector2(float(k) / ROUND, along))
			made.set_normal(Vector3(cos(turn), sin(turn) * 1.4, -0.6).normalized())
			made.add_vertex(Vector3(cos(turn) * wide, sin(turn) * wide * 0.7, lerpf(-NOSE, TAIL, along)))
	for ring in RINGS:
		for k in ROUND:
			var a := ring * (ROUND + 1) + k
			var b := a + ROUND + 1
			for corner: int in [a, b, a + 1, a + 1, b, b + 1]:
				made.add_index(corner)
	return made.commit()
