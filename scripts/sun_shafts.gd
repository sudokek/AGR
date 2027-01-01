class_name SunShafts
extends FarThing
## What the weather "Shafts of sun" puts up: a dark roof of leaves high over the forest, and enormous
## slanting shafts of sun that fall through its holes. A group of them stands ahead wherever the road
## comes up to a bend, and more where none would be in view. Where a shaft meets the ground it lights
## up whatever stands there. Only to look at.

const SHAFTS := preload("res://shaders/sun_shafts.gdshader")
const LEAVES := preload("res://shaders/leaf_roof.gdshader")
const ON_ROAD := preload("res://shaders/shaft_road.gdshader")
## How high the roof is over the highest piece of road, and how far under the lowest the floor is
## that the shafts are laid out on (m).
const ROOF := 760.0
const UNDER := 34.0
## The shafts of one group: how far across the sun and along it each is from the middle, and half
## its width (m).
const GROUP: Array[Vector3] = [Vector3(0, 0, 125), Vector3(-280, 80, 76), Vector3(230, -120, 58), Vector3(375, 90, 36)]
## A bend that turns at least so much (degrees) has a group behind it, this far from where it begins (m).
const BENDS := 45.0
const BEHIND: Array[float] = [500.0, 650.0, 800.0, 1000.0, 1250.0]
## How far off the road ahead a group may stand (degrees): at a bend, and beside a straight. Then how
## far its feet stay from any road, if there is room (m).
const ASIDE: Array[float] = [0.0, 7.0, -7.0, 14.0, -14.0, 21.0, -21.0]
const BESIDE: Array[float] = [17.0, -17.0, 11.0, -11.0, 24.0, -24.0]
const CLEAR := 190.0
## A straight that is longer than this has a group right on it (m).
const LONG := 1500.0
## The part of a shaft that is put straight over the end of the road, as a share of its height.
const MIDDLE := 0.4
## Every so many metres there is one group at least within SEEN (m) and IN_VIEW (degrees) ahead.
const STEP := 450.0
const SEEN := Vector2(500.0, 1700.0)
const IN_VIEW := 32.0
## Groups are never closer to each other than this (m).
const APART := 1000.0
## How fine the picture of the holes is (m), and how far it goes past the last shaft.
const TEXEL := 24.0
const EDGE := 220.0
## The plates of the roof: how many each way round the camera, and how far apart (m).
const PLATES := 56
const PLATE := 230.0

## What the sun does to a shaft: how far it moves over by each metre of height.
var _slant := Vector2.ZERO
var _floor := 0.0
var _roof := 0.0
var _rng := RandomNumberGenerator.new()
## The road from above, every 40 m, and the giants that could stand in the way: (x, z, half as wide).
var _road := PackedVector2Array()
var _giants: Array[Vector3] = []
## What spans the road.
var _arches := PackedVector2Array()
## The middles of the groups on the floor, and all shafts: (x, z, half its width).
var _groups := PackedVector2Array()
var _shafts: Array[Vector3] = []
var _paints: Array[ShaderMaterial] = []
var _nodes: Array[GeometryInstance3D] = []
## What the land and all on it is painted with, and the roads with what lies over them: [node, material].
var _lands: Array[ShaderMaterial] = []
var _roads: Array[Array] = []


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	# With a sun that stands low the shafts lean, but never lie down.
	var way := sun.normalized()
	_slant = Vector2(way.x, way.z) / maxf(way.y, 0.4)
	_rng.seed = 5
	var low := INF
	var high := -INF
	for road: TrackLayout in lap.roads():
		for i in int(road.length / 40.0):
			var spot := road.point(i * 40.0, 0.0, 0.0)
			_road.append(Vector2(spot.x, spot.z))
			low = minf(low, spot.y)
			high = maxf(high, spot.y)
	_floor = low - UNDER
	_roof = high + ROOF
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		_lands.append_array(land.paints())
		for what: String in land.placed:
			for spot: Transform3D in land.placed[what].spots:
				var tall: float = land.placed[what].top * spot.basis.get_scale().y
				if "/" in what and tall > 80.0:
					_arches.append(_flat(spot.origin))
				if tall > 200.0:
					_giants.append(Vector3(spot.origin.x, spot.origin.z, tall * 0.07))
	_place(lap)
	var holes := _holes()
	_add_shafts()
	_add_roof()
	_find_roads()
	for paint: ShaderMaterial in _paints + _lands:
		for id: String in holes:
			paint.set_shader_parameter(id, holes[id])


# --- Where they stand ---

func _place(lap: TrackLayout) -> void:
	# Over a jump, and in the middle of every long straight, the ships go right through one.
	for i in lap.pieces.size():
		var kind: String = lap.pieces[i].get("type", "")
		var long := lap.piece_length[i]
		if kind == "jump" or kind in ["straight", "hill"] and long > LONG and not lap.pieces[i].get("tunnel", false):
			_add_group(_clear_spot(lap, lap.piece_start[i], long), 1.25)
	for i in lap.pieces.size():
		if lap.pieces[i].get("type", "") == "turn" and absf(lap.pieces[i].get("turn", 0.0)) >= BENDS:
			_stage(lap, lap.piece_start[i], BEHIND, ASIDE)
	for i in int(lap.length / STEP):
		if not _in_view(lap, i * STEP):
			_stage(lap, i * STEP, [850.0, 1050.0, 1300.0], BESIDE)


## The spot near the middle of a piece that is furthest from all that spans the road, which would take
## the light away.
func _clear_spot(lap: TrackLayout, from: float, long: float) -> Vector2:
	var best := Vector2.ZERO
	var most := -1.0
	for share: float in [0.5, 0.45, 0.55, 0.4, 0.6, 0.35, 0.65]:
		var at := _flat(lap.point(from + long * share, 0.0, 0.0))
		var free := 300.0
		for arch in _arches:
			free = minf(free, arch.distance_to(at))
		if free > most:
			most = free
			best = at
	return best


static func _flat(from: Vector3) -> Vector2:
	return Vector2(from.x, from.z)


## Whether a group is to be seen ahead from a place on the lap.
func _in_view(lap: TrackLayout, s: float) -> bool:
	var from := lap.frame_at(s)
	var ahead := _flat(-from.basis.z).normalized()
	for group in _groups:
		var to := group + _slant * MIDDLE * (_roof - _floor) - _flat(from.origin)
		if to.length() > SEEN.x and to.length() < SEEN.y and absf(rad_to_deg(ahead.angle_to(to))) < IN_VIEW:
			return true
	return false


## Puts a group ahead of a place on the lap where it can best be seen from the road that leads there.
func _stage(lap: TrackLayout, s: float, distances: Array[float], sides: Array[float]) -> void:
	var from := lap.frame_at(s)
	var at := _flat(from.origin)
	var ahead := _flat(-from.basis.z).normalized()
	var best := Vector2.INF
	var size := 1.0
	var least := 1000.0
	for far: float in distances:
		for aside in sides:
			var middle := at + ahead.rotated(deg_to_rad(aside)) * far
			var foot := middle - _slant * MIDDLE * (_roof - _floor)
			var cost := absf(aside) * (9.0 if sides == ASIDE else 2.0) + absf(far - distances[1]) * 0.15
			for other in _groups:
				if other.distance_to(foot) < APART:
					cost = least
			if cost >= least:
				continue
			for spot in _road:
				cost += maxf(CLEAR - spot.distance_to(foot), 0.0) * 0.6
			for giant in _giants:
				var trunk := Vector2(giant.x, giant.y)
				cost += 260.0 * float(trunk.distance_to(foot) < giant.z + 130.0)
				cost += 200.0 * float(Geometry2D.get_closest_point_to_segment(trunk, at - ahead * 400.0, middle).distance_to(trunk) < giant.z + 60.0)
			if cost < least:
				least = cost
				best = foot
				size = clampf(far / 750.0, 1.0, 1.4)
	if best != Vector2.INF:
		_add_group(best, size)


## Further off they are larger, up to `big` times.
func _add_group(foot: Vector2, big := 1.0) -> void:
	_groups.append(foot)
	var along := _slant.normalized()
	var mirrored := -1.0 if _rng.randf() < 0.5 else 1.0
	var size := _rng.randf_range(0.95, 1.2) * big
	for one in GROUP:
		var at := foot + (along.orthogonal() * one.x * mirrored + along * one.y) * size
		_shafts.append(Vector3(at.x, at.y, one.z * size * _rng.randf_range(0.9, 1.1)))


# --- What is drawn ---

## The holes as they lie on the floor, for all shaders that ask whether a place is in a shaft. Red is
## how far inside it is, green how much of the light the leaves over it let through.
func _holes() -> Dictionary:
	var area := Rect2(_road[0], Vector2.ZERO)
	for shaft in _shafts:
		area = area.expand(Vector2(shaft.x, shaft.y))
	area = area.grow(600.0)
	var size := Vector2i((area.size / TEXEL).ceil())
	var data := PackedByteArray()
	data.resize(size.x * size.y * 2)
	var leaves := RandomNumberGenerator.new()
	leaves.seed = 7
	for shaft in _shafts:
		var middle := (Vector2(shaft.x, shaft.y) - area.position) / TEXEL
		var reach := ceili((shaft.z * 1.2 + EDGE) / TEXEL)
		var turn := _rng.randf() * TAU
		for y in range(maxi(int(middle.y) - reach, 0), mini(int(middle.y) + reach, size.y)):
			for x in range(maxi(int(middle.x) - reach, 0), mini(int(middle.x) + reach, size.x)):
				var off := (Vector2(x, y) + Vector2(0.5, 0.5) - middle) * TEXEL
				# A hole between leaves has corners.
				var way := off.angle() + turn
				var inside := shaft.z * (1.0 + 0.1 * sin(way * 3.0) + 0.07 * sin(way * 5.0 + 1.0)) - off.length()
				var value := int(clampf(inside / EDGE * 0.5 + 0.5, 0.0, 1.0) * 255.0)
				var i := (y * size.x + x) * 2
				if value > data[i]:
					data[i] = value
					data[i + 1] = leaves.randi() % 256
	var picture := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, data)
	var covers := Vector2(size) * TEXEL
	return {
		"holes": ImageTexture.create_from_image(picture),
		"holes_at": Vector4(area.position.x, area.position.y, 1.0 / covers.x, 1.0 / covers.y),
		"shaft_way": Vector3(_slant.x, _slant.y, _floor),
	}


func _add_shafts() -> void:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shaft in _shafts:
		var own := Vector2(shaft.z * 0.92, _rng.randf())
		for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			var high := lerpf(-60.0, _roof - _floor + 160.0, c.y)
			to.set_uv(c)
			to.set_uv2(own)
			to.add_vertex(Vector3(shaft.x + _slant.x * high, _floor + high, shaft.y + _slant.y * high))
	_add(to.commit(), SHAFTS, 20)
	_paints[-1].set_shader_parameter("sun", Vector3(_slant.x, 1.0, _slant.y).normalized())
	_paints[-1].set_shader_parameter("roof", _roof)


func _add(mesh: Mesh, shader: Shader, order: int) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_paints.append(paint)
	_nodes.append(add_far(mesh, paint, order))


## One plate of leaves, many times, and one flat lid over them: the shader puts them where they belong.
func _add_roof() -> void:
	var lid := SurfaceTool.new()
	lid.begin(Mesh.PRIMITIVE_TRIANGLES)
	lid.set_color(Color(0.0, 1.0, 0.0))
	for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		lid.add_vertex(c)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _plate()
	multi.instance_count = PLATES * PLATES
	for i in multi.instance_count:
		multi.set_instance_transform(i, Transform3D())
	var paint := ShaderMaterial.new()
	paint.shader = LEAVES
	paint.set_shader_parameter("across", PLATES)
	paint.set_shader_parameter("apart", PLATE)
	paint.set_shader_parameter("roof", _roof)
	_paints.append(paint)
	_nodes.append(add_far(lid.commit(), paint, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(node)
	_nodes.append(node)


## A flat star of eight leaves round a lower middle, 1 m wide to its tips, in flat faces.
func _plate() -> ArrayMesh:
	var rim := PackedVector3Array()
	var inner := PackedVector3Array()
	for i in 8:
		var out := 1.0 if i % 2 == 0 else 0.74
		rim.append(Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0)) * out + Vector3.UP * _rng.randf_range(-0.05, 0.09))
		inner.append(Vector3(cos(TAU * (i + 0.5) / 8.0), 0.0, sin(TAU * (i + 0.5) / 8.0)) * 0.42 + Vector3.DOWN * _rng.randf_range(0.03, 0.12))
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var n := (i + 1) % 8
		for face: Array in [[rim[i], rim[n], inner[i]], [inner[i], rim[n], inner[n]], [inner[i], inner[n], Vector3.DOWN * 0.16]]:
			to.set_color(Color(_rng.randf(), 0.0, 0.0))
			for corner: Vector3 in face:
				to.add_vertex(corner)
	return to.commit()


## Whether a shaft falls on a piece of road. All others need nothing laid over them.
func _is_lit(node: MeshInstance3D) -> bool:
	var box := node.global_transform * node.get_aabb()
	var middle := box.get_center()
	for shaft in _shafts:
		var at := Vector2(shaft.x, shaft.y) + _slant * (middle.y - _floor)
		if Rect2(_flat(box.position), _flat(box.size)).grow(shaft.z * 1.2 + box.size.y * _slant.length()).has_point(at):
			return true
	return false


func _find_roads() -> void:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var on := node.mesh.surface_get_material(0) if node.mesh and node.mesh.get_surface_count() > 0 else null
		if on is ShaderMaterial and on.shader in [Track.SURFACE_SHADER, Track.WALL_SHADER, Scenery.GROUND_SHADER] and (on.shader == Scenery.GROUND_SHADER or _is_lit(node)):
			var lit := ShaderMaterial.new()
			lit.shader = ON_ROAD
			lit.set_shader_parameter("bare", on.shader == Scenery.GROUND_SHADER)
			lit.set_shader_parameter("asphalt", on.shader == Track.SURFACE_SHADER)
			_roads.append([node, lit])
			_paints.append(lit)


# --- How much of it there is ---

func show_sky(there: float, sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint in _paints:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("shafts", there)
	_paints[1].set_shader_parameter("mist", mist)
	_paints[1].set_shader_parameter("clearing", sky.sky_horizon_color)
	for node in _nodes:
		node.visible = there > 0.01
	_light_up(there)


func _light_up(much: float) -> void:
	for paint in _lands:
		paint.set_shader_parameter("shafts", much)
	for road in _roads:
		if is_instance_valid(road[0]):
			road[0].material_overlay = road[1] if much > 0.0 else null


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_light_up(0.0)
