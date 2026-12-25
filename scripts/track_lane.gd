class_name TrackLane
extends MeshInstance3D
## Shows in the track editor what racers make of a track: how much of the road they
## use, colored by how fast each spot can be taken, and the line they aim for. It is
## worked out again next to everything else each time the track changes, also while a
## part is being pulled, so it never holds up the mouse.

## Metres above the road, for the lane and for the line on top of it.
const LANE_UP := 1.7
const LINE_UP := 2.3
const LINE_WIDE := 1.3
## m/s. From FLAT_OUT up a spot is green, as not even a boost gets a ship there, and
## from SLOW down it is red.
const FLAT_OUT := 245.0
const SLOW := 155.0
const FAST_COLOR := Color(0.15, 1.0, 0.45)
const HALF_COLOR := Color(1.0, 0.8, 0.1)
const SLOW_COLOR := Color(1.0, 0.2, 0.15)
const SOLID := 0.5
const STEP := 10.0

## Set while the lane is worked out, and the track that comes after it.
var _task := -1
var _made: ArrayMesh
var _next := []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Works it out for a track's pieces. Asked again before it is done, it goes on with
## the newest.
func show_for(layout: TrackLayout) -> void:
	_next = [layout.segments.duplicate(true), layout.crossings]


func _process(_delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_finish()
		mesh = _made
	if visible and not _next.is_empty():
		_task = WorkerThreadPool.add_task(_work.bind(_next[0], _next[1]))
		_next = []


func _exit_tree() -> void:
	if _task >= 0:
		_finish()


func _finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _work(pieces: Array, crossings: String) -> void:
	var layout := TrackLayout.new()
	layout.segments = pieces
	layout.crossings = crossings
	layout.rebuild()
	_made = _draw(layout, RaceLine.new(layout))


static func _draw(layout: TrackLayout, line: RaceLine) -> ArrayMesh:
	var made := ArrayMesh.new()
	var lane := SurfaceTool.new()
	var aim := SurfaceTool.new()
	for tool: SurfaceTool in [lane, aim]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for road in layout.roads():
		var steps := maxi(ceili(road.length / STEP), 1)
		var before := []
		for i in steps + 1:
			var s := minf(road.length * i / steps, road.length - 0.01)
			# On the line, with everything practice laps have taught them.
			var speed := line.fastest_at(road, s, 1.0) * line.lesson_at(road, s)
			var share := clampf(inverse_lerp(SLOW, FLAT_OUT, speed), 0.0, 1.0)
			var color := SLOW_COLOR.lerp(HALF_COLOR, share * 2.0) if share < 0.5 else HALF_COLOR.lerp(FAST_COLOR, share * 2.0 - 1.0)
			var frame := road.frame_at(s)
			var room := line.room_at(road, s, 0.0)
			var x := line.best_x(road, s, 1.0)
			var now := [frame * Vector3(-room, LANE_UP, 0), frame * Vector3(room, LANE_UP, 0), Color(color, SOLID),
					frame * Vector3(x - LINE_WIDE, LINE_UP, 0), frame * Vector3(x + LINE_WIDE, LINE_UP, 0), color.lerp(Color.WHITE, 0.75)]
			if before:
				_strip(lane, before[0], before[1], now[0], now[1], before[2], now[2])
				_strip(aim, before[3], before[4], now[3], now[4], before[5], now[5])
			before = now
	lane.set_material(_material(0))
	lane.commit(made)
	aim.set_material(_material(1))
	aim.commit(made)
	return made


static func _strip(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, from: Color, to: Color) -> void:
	for corner: Array in [[a, from], [b, from], [c, to], [c, to], [b, from], [d, to]]:
		tool.set_color(corner[1])
		tool.add_vertex(corner[0])


static func _material(order: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = order
	material.disable_fog = true
	return material
