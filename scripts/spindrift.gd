class_name Spindrift
extends MultiMeshInstance3D
## Snow that the wind blows low across the land beside the road, in gusts that travel over it. Only to
## look at. A kind of weather gets it with "spindrift": how much of it there is, 0 to 1. The gusts are
## the same as in the falling snow, see gust(). In other colors it is gas that creeps over the land, see
## PoisonGas.

const PAINT := preload("res://shaders/spindrift.gdshader")
## How far apart the wisps start along the road, and how far beside its middle (m).
const STEP := 14.0
const BESIDE := Vector2(110.0, 420.0)
## How far a wisp travels to each side of its place, and how near the road is near (m).
const WAY := 85.0
const NEAR := 190.0
## How far from the middle of the road a wisp has to stay: half its length and the road (m).
const CLEAR := 105.0
## Where the wind blows, as the flakes of a blizzard do.
const WIND := Vector2(0.944, 0.33)


## The road, seen from above, in steps of 50 m.
var _road := PackedVector2Array()


## only_on: the kind of scenery it blows over, if not over all of the lap.
func build(lap: TrackLayout, much: float, only_on := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array[Transform3D] = []
	for i in int(lap.length / 50.0):
		var spot := lap.point(i * 50.0, 0.0, 0.0)
		_road.append(Vector2(spot.x, spot.z))
	for i in int(lap.length / STEP):
		if only_on and Scenery.kind_on(lap, i * STEP) != only_on:
			continue
		for side: float in [-1.0, 1.0]:
			# More of them near the road, where they pass by.
			var out := lerpf(BESIDE.x, BESIDE.y, pow(rng.randf(), 1.8))
			var at := lap.point((i + rng.randf()) * STEP, side * out, 0.0)
			if not lap.ground.is_valid():
				continue
			var low: float = lap.ground.call(at.x, at.z)
			# Nothing blows over a hole or deep under a bridge.
			if absf(low - at.y) > 90.0:
				continue
			# It clears the highest land on its way, and close to the road it isn't hidden by the railing.
			for far: float in [-WAY, WAY]:
				low = maxf(low, lap.ground.call(at.x + WIND.x * far, at.z + WIND.y * far))
			if out < NEAR:
				low = maxf(low, at.y - 2.0)
			# And none of it blows over the road, which has to be clear to see.
			if _over_road(at):
				continue
			spots.append(Transform3D(Basis(), Vector3(at.x, low, at.z)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.subdivide_width = 6
	multi.mesh = quad
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	multimesh = multi
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	paint.render_priority = -20
	paint.set_shader_parameter("wind", WIND)
	paint.set_shader_parameter("much", much)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)


## If a wisp that starts at a place would reach over the road on its way.
func _over_road(at: Vector3) -> bool:
	for far: float in [-WAY, 0.0, WAY]:
		var there := Vector2(at.x + WIND.x * far, at.z + WIND.y * far)
		for spot in _road:
			if spot.distance_to(there) < CLEAR:
				return true
	return false


## How hard it blows right now, 0 to 1: a few calm seconds, then a gust.
static func gust(seconds: float) -> float:
	return smoothstep(-0.5, 0.9, sin(seconds * 0.9) * 0.65 + sin(seconds * 0.37 + 1.0) * 0.5)
