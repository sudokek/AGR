class_name DriftAir
extends MeshInstance3D
## What a drift does to the air round a ship: streaks off both wing tips, air blown out of its outer
## side, and sparks where the low wing nearly touches the road. From the cockpit they come past
## beside the pilot. It is one mesh for all ships, which shaders/drift_air.gdshader moves.

## How quickly it comes up and how slowly it dies down (1/s), so that letting go and drifting on
## right away is one drift.
const COMES := 30.0
const GOES := 4.0
## Between these shares of the usual top speed it gets as strong as it can be.
const SPEEDS := Vector2(0.12, 0.45)
## m. Further off nobody can make it out.
const SEEN := 170.0
const AIR := 190
const SPARKS := 90
const STREAK_PARTS := 6

static var _mesh: ArrayMesh
static var _paint: ShaderMaterial

var _ship: Ship
var _blows := 0.0
var _tips: Array[Vector3] = []


func _init(ship: Ship) -> void:
	_ship = ship
	if _mesh == null:
		_mesh = _make()
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/drift_air.gdshader")
	mesh = _mesh
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	visibility_range_end = SEEN
	visible = false
	var box := ship.body().mesh.get_aabb()
	var middle := box.get_center()
	for side: float in [-1.0, 1.0]:
		_tips.append(Vector3(middle.x + side * box.size.x * 0.49, middle.y, middle.z + box.size.z * 0.28))


func _physics_process(delta: float) -> void:
	var wanted := 0.0
	if _ship.alive and not _ship.airborne:
		var usual := _ship.stats.fast_speed
		wanted = _ship.swung * smoothstep(usual * SPEEDS.x, usual * SPEEDS.y, _ship.speed())
	if wanted == 0.0 and _blows == 0.0:
		return
	# Right over to the other side it goes through nothing at all, which is quick.
	var more := absf(wanted) > absf(_blows) or wanted * _blows < 0.0 and absf(wanted) > 0.15
	_blows = lerpf(_blows, wanted, 1.0 - exp(-(COMES if more else GOES) * delta))
	if absf(_blows) < 0.02 and absf(wanted) < 0.02:
		_blows = 0.0
	show_at(_blows)


## Shows it as hard as that, -1 to 1.
func show_at(blows: float) -> void:
	visible = absf(blows) > 0.1
	if not visible:
		return
	var here := _ship.global_transform.affine_inverse() * _ship.seen_at()
	var camera := get_viewport().get_camera_3d() as ChaseCamera
	var back := Vector3(-_ship.velocity.y, 0.0, _ship.velocity.x).rotated(Vector3.UP, _ship.heading)
	set_instance_shader_parameter("blows", blows)
	set_instance_shader_parameter("left_tip", here * _tips[0])
	set_instance_shader_parameter("right_tip", here * _tips[1])
	set_instance_shader_parameter("back", back.normalized() if back else Vector3.BACK)
	set_instance_shader_parameter("hull", Vector4(_ship.half_wide, -_ship.middle, _ship.long * 0.36, 0.15 - _ship.h - _ship.lift))
	set_instance_shader_parameter("seated", float(camera != null and camera.ship == _ship and camera.in_seat()))


## Every piece is a narrow strip of its own. x is its edge, y how far along it is, and z what it
## is: 0 a streak, 1 air, 2 a spark. Its UV makes it another one than the rest.
static func _make() -> ArrayMesh:
	var at := PackedVector3Array()
	var ids := PackedVector2Array()
	var order := PackedInt32Array()
	var strip := func(kind: float, id: Vector2, parts: int) -> void:
		for k in parts + 1:
			for edge: float in [-1.0, 1.0]:
				at.append(Vector3(edge, k / float(parts), kind))
				ids.append(id)
		var first := at.size() - (parts + 1) * 2
		for k in parts:
			for corner: int in [0, 1, 2, 2, 1, 3]:
				order.append(first + k * 2 + corner)
	strip.call(0.0, Vector2(-1.0, 0.0), STREAK_PARTS)
	strip.call(0.0, Vector2(1.0, 0.0), STREAK_PARTS)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in AIR:
		strip.call(1.0, Vector2(dice.randf(), (i + 0.5) / AIR), 1)
	for i in SPARKS:
		strip.call(2.0, Vector2(dice.randf(), (i + 0.5) / SPARKS), 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = ids
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Where it all may be, as the shader puts it there.
	made.custom_aabb = AABB(Vector3(-14.0, -5.0, -12.0), Vector3(28.0, 12.0, 30.0))
	return made
