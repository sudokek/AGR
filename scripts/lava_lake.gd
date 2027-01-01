class_name LavaLake
extends FarThing
## What the weather "Lava lake" puts up: the whole floor of the crater is one lake of lava, and the
## rock stands in it like islands. It is the light of the map, so it also shines up at all that stands
## on the land, see shaders/lava_light.gdshaderinc. Only to look at.

const LAKE := preload("res://shaders/lava_lake.gdshader")
const RIVER := preload("res://shaders/lava_river.gdshader")
## How far under the lowest piece of road the lake stands (m). The land right beside a road is always
## lower than this.
const UNDER := 8.0
## How far it reaches round the camera (m).
const FAR := 9500.0
## The volcano, and the rivers down it: which way each starts, in degrees from where it is raced
## toward, and how far it swings. From how far off its middle to how far they run, half as wide as
## they are at both ends, and how far over the rock they lie, all in its own metres.
const CONE := "volcano/crater_cone"
const RIVERS: Array[Vector2] = [Vector2(-6, 7), Vector2(66, -6), Vector2(190, 6)]
const RUNS := Vector2(58, 440)
const WIDE := Vector2(5, 16)
const OVER := 2.5
const STEPS := 34
## A road that leads within this much toward a volcano (the cosine of it) and is this near looks at it.
const AHEAD := 0.9
const SEEN := 7000.0

var _level := INF
var _lake := ShaderMaterial.new()
var _river := ShaderMaterial.new()
## What the land and all on it is painted with.
var _paints: Array[ShaderMaterial] = []


func build(lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	for road: TrackLayout in lap.roads():
		for i in int(road.length / 30.0):
			for side: float in [-Track.ROAD_HALF_WIDTH, Track.ROAD_HALF_WIDTH]:
				_level = minf(_level, road.point(i * 30.0, side, 0.0).y - UNDER)
	var square := PlaneMesh.new()
	square.size = Vector2.ONE * FAR * 2.0
	_lake.shader = LAKE
	_lake.set_shader_parameter("level", _level)
	add_far(square, _lake, 0)
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		_paints.append_array(land.paints())
		_add_rivers(land)
	_light_up(1.0)


## Three rivers of lava down each volcano, all in one mesh. They carry the light where hills or walls
## hide the lake.
func _add_rivers(land: Scenery) -> void:
	var cones: Array[Transform3D] = []
	for node: MultiMeshInstance3D in land.find_children("*", "MultiMeshInstance3D", true, false):
		if node.multimesh and node.multimesh.mesh.resource_name == CONE.replace("/", "_"):
			cones.append_array(node.get_meta("spots", []))
	if cones.is_empty():
		return
	var rock := TriangleMesh.new()
	rock.create_from_faces(Scenery.faces_of(CONE))
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cone in cones:
		var front := _seen_from(land.layout, cone)
		for river in RIVERS:
			_add_river(to, rock, cone, front + deg_to_rad(river.x), deg_to_rad(river.y))
	_river.shader = RIVER
	add_far(to.commit(), _river, 0)


## Which way a volcano is mostly looked at from, as an angle on its own ground.
static func _seen_from(lap: TrackLayout, cone: Transform3D) -> float:
	var sum := Vector3.ZERO
	for i in int(lap.length / 120.0):
		var at := lap.frame_at(i * 120.0)
		var to := (cone.origin - at.origin) * Vector3(1, 0, 1)
		if to.length() < SEEN and -at.basis.z.dot(to.normalized()) > AHEAD:
			sum -= to.normalized() / to.length()
	var way := cone.basis.inverse() * (sum if sum else Vector3.FORWARD)
	return Vector2(way.x, way.z).angle()


static func _add_river(to: SurfaceTool, rock: TriangleMesh, cone: Transform3D, front: float, swing: float) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in STEPS + 1:
		var along := float(i) / STEPS
		var way := front + swing * sin(along * 7.0) * (0.3 + along)
		var middle := Vector2.from_angle(way) * lerpf(RUNS.x, RUNS.y, along)
		var half := lerpf(WIDE.x, WIDE.y, along)
		var row := PackedVector3Array()
		for side: float in [-1.0, 0.0, 1.0]:
			var at := middle + Vector2.from_angle(way + PI * 0.5) * half * side
			var hit := rock.intersect_ray(Vector3(at.x, 1000.0, at.y), Vector3.DOWN)
			row.append(Vector3(at.x, (hit.position.y if hit else -20.0) + OVER, at.y))
		# Its middle never lies deeper than its edges, or the rock would show through.
		row[1].y = maxf(row[1].y, (row[0].y + row[2].y) * 0.5)
		rows.append(row)
	var step := (RUNS.y - RUNS.x) / STEPS * cone.basis.get_scale().x
	for i in STEPS:
		for side in 2:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				to.set_uv(Vector2(side + c.y - 1.0, (i + c.x) * step))
				to.add_vertex(cone * rows[i + c.x][side + c.y])


func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint: ShaderMaterial in [_lake, _river]:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)
	_lake.set_shader_parameter("horizon", sky.ground_horizon_color)
	# In the ember rain it is hidden, but still there.
	_light_up(1.0 if visible else 0.0)


func _light_up(much: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter("lava", much)
		paint.set_shader_parameter("lake", _level)


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_light_up(0.0)
