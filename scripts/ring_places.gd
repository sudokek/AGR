class_name RingPlaces
extends RefCounted
## The great places on the ring world (RingWorld): the shafts through which the road leaves the
## land, the docks that hang under the ring, lights along its walls, windmills, boats, clouds,
## and the ships that pass by.

const AIR := preload("res://shaders/ring_air.gdshader")
const STEEL := Color("7c8796")
const PALE := Color("d5dae0")
const AMBER := Color("ffb45a")
const CYAN := Color("7fe4ff")
const NONE: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
## How far below the ring's underside its ribs reach, and how far they are apart (m).
const RIB := 12.0
const RIBS := 211.0
## Ships fly this far under the ring, and this high over the land (m).
const UNDER := 330.0
const OVER := 560.0

var _in: RingWorld
var _road: TrackLayout
var _rng := RandomNumberGenerator.new()


func _init(world: RingWorld) -> void:
	_in = world
	_road = world.layout
	_rng.seed = 31


func build() -> void:
	for i in _in.land.shafts.size():
		_add_shaft(_in.land.shafts[i], _in.land.shaft_wide[i])
	_add_docks()
	_add_beacons()
	_add_mills()
	_add_boats()
	_add_clouds()
	_add_ships()


## Walls down through the land and the ring, frames with lamps, and the curtain at the bottom.
func _add_shaft(part: Vector2, wide: float) -> void:
	var a := _in.flat(_road.point(part.x, 0.0, 0.0))
	var b := _in.flat(_road.point(part.y, 0.0, 0.0))
	b.x = a.x + wrapf(b.x - a.x, -_in.round_it * 0.5, _in.round_it * 0.5)
	var way := Vector2(b.x - a.x, b.z - a.z).normalized()
	var side_way := Vector2(-way.y, way.x)
	var long := Vector2(b.x - a.x, b.z - a.z).length()
	var from := Vector2(a.x, a.z)
	var stone := STEEL.srgb_to_linear()
	var low := -RingWorld.HULL_DEEP - 1.0
	var steps := ceili(long / 8.0)
	for i in steps:
		var one := long * i / steps
		var two := long * (i + 1) / steps
		for side: float in [-1.0, 1.0]:
			var p := from + way * one + side_way * side * wide
			var q := from + way * two + side_way * side * wide
			var up_p := _in.land.land_at(p.x, p.y) + 1.6
			var up_q := _in.land.land_at(q.x, q.y) + 1.6
			var inward := _in.at(p.x, 0.0, p.y).basis * Vector3(-side_way.x * side, 0.0, -side_way.y * side)
			_in._face([_in._spot(p.x, up_p, p.y), _in._spot(q.x, up_q, q.y), _in._spot(q.x, low, q.y), _in._spot(p.x, low, p.y)] as Array[Vector3], inward, stone, 0.65,
					[Vector2(one, up_p), Vector2(two, up_q), Vector2(two, low), Vector2(one, low)] as Array[Vector2])
			# A curb of pale stone along its edge.
			var out_p := p + side_way * side * 3.0
			var out_q := q + side_way * side * 3.0
			var up := _in.at(p.x, 0.0, 0.0).basis.y
			_in._face([_in._spot(p.x, up_p, p.y), _in._spot(q.x, up_q, q.y), _in._spot(out_q.x, up_q, out_q.y), _in._spot(out_p.x, up_p, out_p.y)] as Array[Vector3], up, PALE.srgb_to_linear(), 1.0, NONE)
			_in._face([_in._spot(out_p.x, up_p, out_p.y), _in._spot(out_q.x, up_q, out_q.y), _in._spot(out_q.x, up_q - 9.0, out_q.y), _in._spot(out_p.x, up_p - 9.0, out_p.y)] as Array[Vector3], -inward, PALE.srgb_to_linear(), 1.0, NONE)
			# Two lines of light.
			for deep: float in [-18.0, -44.0]:
				var near := side_way * side * -0.4
				_in._face([_in._spot(p.x + near.x, deep, p.y + near.y), _in._spot(q.x + near.x, deep, q.y + near.y), _in._spot(q.x + near.x, deep - 1.3, q.y + near.y), _in._spot(p.x + near.x, deep - 1.3, p.y + near.y)] as Array[Vector3], inward, AMBER.srgb_to_linear(), 0.0, NONE)
	for end: float in [0.0, 1.0]:
		var p := from + way * long * end - side_way * wide
		var q := from + way * long * end + side_way * wide
		var top := -7.0 if _in.flat(_road.point(part.x if end == 0.0 else part.y, 0.0, 0.0)).y > -10.0 else minf(_in.land.land_at(p.x, p.y), _in.land.land_at(q.x, q.y)) + 1.6
		var facing := _in.at(p.x, 0.0, p.y).basis * (Vector3(way.x, 0.0, way.y) * (1.0 if end == 0.0 else -1.0))
		_in._face([_in._spot(p.x, top, p.y), _in._spot(q.x, top, q.y), _in._spot(q.x, low, q.y), _in._spot(p.x, low, p.y)] as Array[Vector3], facing, stone, 0.65,
				[Vector2(0.0, top), Vector2(wide * 2.0, top), Vector2(wide * 2.0, low), Vector2(0.0, low)] as Array[Vector2])
	# Frames down both walls, with a lamp on each.
	var frames := floori(long / 62.0)
	for i in range(1, frames):
		var middle := from + way * long * i / frames
		var turn := atan2(way.y, way.x)
		for side: float in [-1.0, 1.0]:
			var foot := middle + side_way * side * (wide - 1.6)
			var top := _in.land.land_at(foot.x, foot.y)
			_in._put("bar", _in._sized(_in.at(foot.x, low, foot.y, -turn), Vector3(7.0, top - low + 1.0, 4.0)), PALE)
			_in._put("glow", _in._sized(_in.at(foot.x - side_way.x * side * 2.3, -40.0, foot.y - side_way.y * side * 2.3, -turn), Vector3(2.2, 26.0, 0.8)), CYAN)
	_add_curtain(from + way * long * 0.5, way, long * 0.5, wide)


func _add_curtain(middle: Vector2, way: Vector2, half: float, wide: float) -> void:
	var side_way := Vector2(-way.y, way.x)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in 16:
		var one := lerpf(-half, half, i / 16.0)
		var two := lerpf(-half, half, (i + 1) / 16.0)
		for corner: Vector2 in [Vector2(one, -wide), Vector2(two, -wide), Vector2(two, wide), Vector2(one, -wide), Vector2(two, wide), Vector2(one, wide)]:
			var spot := middle + way * corner.x + side_way * corner.y
			verts.append(_in._spot(spot.x, -RingWorld.HULL_DEEP + 1.0, spot.y))
			normals.append(_in.at(spot.x, 0.0, 0.0).basis.y)
			uvs.append(corner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	var paint := ShaderMaterial.new()
	paint.shader = AIR
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_in.add_child(node)


## How near the road comes to a spot under the ring (m).
func _from_road(x: float, z: float) -> float:
	var best := INF
	for i in range(0, _in._road.size(), 3):
		var spot := _in._road[i]
		if spot.y < -20.0:
			best = minf(best, Vector2(wrapf(spot.x - x, -_in.round_it * 0.5, _in.round_it * 0.5), spot.z - z).length())
	return best


## The underside of the ring: ribs across it, long pipes, and docks that hang from it.
func _add_docks() -> void:
	var bottom := -RingWorld.HULL_DEEP
	var count := roundi(_in.round_it / RIBS)
	for i in count:
		var x := _in.round_it * i / count
		for side: float in [-1.0, 1.0]:
			# In two halves, and none where a shaft is.
			var free := true
			for part in _in.land.shafts:
				var a := _in.flat(_road.point(part.x, 0.0, 0.0)).x
				var b := _in.flat(_road.point(part.y, 0.0, 0.0)).x
				free = free and (x < minf(a, b) - 20.0 or x > maxf(a, b) + 20.0)
			if free:
				_in._put("bar", _in._sized(_in.at(x, bottom - RIB, side * _in.wall_at * 0.5), Vector3(14.0, RIB + 1.0, _in.wall_at)), STEEL)
	for z: float in [-905.0 * _in.broad, -640.0 * _in.broad, -390.0, 640.0 * _in.broad, 905.0 * _in.broad]:
		for i in count:
			var x := _in.round_it * (i + 0.5) / count
			_in._put("bar", _in._sized(_in.at(x, bottom - 11.0, z), Vector3(_in.round_it / count + 1.0, 7.0, 9.0)), PALE if absf(z) < 700.0 * _in.broad else Color("b8743c"))
	# Towers hang down where the road is under there to see them.
	var spans: Array[Vector2] = []
	for i in _in._road.size():
		if _in._road[i].y < bottom:
			if spans.is_empty() or _in._road[i].x - spans[-1].y > 400.0:
				spans.append(Vector2(_in._road[i].x, _in._road[i].x))
			spans[-1].y = _in._road[i].x
	for span in spans:
		var x := span.x - 500.0
		while x < span.y + 900.0:
			for k in 13:
				var z := (k - 6) * 172.0 + _rng.randf_range(-24.0, 24.0)
				if _rng.randf() < 0.4 or absf(z) > _in.wall_at - 40.0 or _from_road(x, z) < 130.0:
					continue
				var deep := _rng.randf_range(38.0, 190.0)
				var wide := _rng.randf_range(24.0, 46.0)
				_in._put("block", _in._sized(_in.at(x, bottom - deep, z), Vector3(wide, deep + 1.0, wide)), RingLand.HULLS[_rng.randi() % 6])
				_in._put("bar", _in._sized(_in.at(x, bottom - deep - 6.0, z), Vector3(wide * 0.6, 6.5, wide * 0.6)), STEEL)
				_in._put("bar", _in._sized(_in.at(x, bottom - 16.0, z), Vector3(wide + 14.0, 17.0, wide + 14.0)), PALE)
				_in._put("glow", _in._sized(_in.at(x, bottom - deep - 7.6, z), Vector3(5.0, 1.8, 5.0)), AMBER if k % 2 else CYAN)
			x += 158.0


## A light on every wall, now and then, for whoever comes near in a ship.
func _add_beacons() -> void:
	var count := roundi(64 * _in.more)
	for i in count:
		for side: float in [-1.0, 1.0]:
			var x := _in.round_it * i / count
			var z := side * (_in.wall_at + RingWorld.WALL_WIDE - 6.0)
			_in._put("bar", _in._sized(_in.at(x, RingWorld.WALL_HIGH - 0.5, z), Vector3(5.0, 34.0, 5.0)), PALE)
			_in._put("glow", _in._sized(_in.at(x, RingWorld.WALL_HIGH + 33.0, z), Vector3(7.0, 5.0, 7.0)), Color("ff6a4a") if i % 2 else AMBER)


## Windmills in the fields, 90 m high.
func _add_mills() -> void:
	var placed := 0
	for n in int(700 * _in.more):
		var at := Vector2(_rng.randf() * _in.round_it, _rng.randf_range(-0.85, 0.85) * _in.land_half)
		if placed > 44 * _in.more or _in.land._rough(at, 800.0, 60.0) < 0.08 or _in.land.town(at) > 0.05 or not _in._is_free(at.x, at.y, Vector2(16.0, 16.0), 120.0):
			continue
		var low := _in.land.land_at(at.x, at.y)
		if low < RingWorld.SEA + 6.0 or low > 90.0:
			continue
		placed += 1
		_in._take(at.x, at.y, Vector2(16.0, 16.0))
		_in._put("mast", _in.at(at.x, low - 2.0, at.y), Color("f4f4f0"))
		_in._put("sails", _in.at(at.x, low + 86.0, at.y), Color("f4f4f0"))


func _add_boats() -> void:
	for n in int(320 * _in.more):
		var at := Vector2(_rng.randf() * _in.round_it, _rng.randf_range(-0.9, 0.9) * _in.land_half)
		if _in.land.land_at(at.x, at.y) > RingWorld.SEA - 6.0 or not _in._is_free(at.x, at.y, Vector2(8.0, 8.0), 74.0):
			continue
		_in._put("sailboat", _in.at(at.x, RingWorld.SEA, at.y, _rng.randf() * TAU), RingLand.HULLS[_rng.randi() % 6])


## Clouds, some way over the land. They keep off the road, which is higher than they are nowhere.
func _add_clouds() -> void:
	for n in int(78 * _in.more):
		var x := _rng.randf() * _in.round_it
		var z := _rng.randf_range(-0.9, 0.9) * _in.land_half
		var high := _rng.randf_range(640.0, 820.0)
		var size := _rng.randf_range(0.7, 1.6)
		for i in 5:
			var off := Vector2.from_angle(i * 1.9 + n) * i * 27.0 * size
			var puff := (62.0 - i * 7.0) * size
			_in._put("puff", _in._sized(_in.at(x + off.x * 1.8, high + _rng.randf_range(-6.0, 6.0) * size, z + off.y, _rng.randf() * TAU), Vector3(puff * 1.7, puff * 0.55, puff * 1.2)), Color.WHITE)


# --- The ships ---

func _add_ships() -> void:
	var many := {}
	var kinds: Array[String] = ["taxi", "ferry", "yacht", "taxi", "hauler", "van", "taxi", "yacht", "ferry"]
	# Lanes round the ring: how high, how far across, how many there are in each.
	for lane: Array in [[-UNDER, 60.0, 34], [-UNDER - 40.0, 300.0, 34], [OVER, -680.0, 46], [OVER + 30.0, 720.0, 46]]:
		for way: float in [-1.0, 1.0]:
			var count := roundi(int(lane[2]) * _in.more)
			for i in count:
				var what := kinds[(i * 2 + int(way > 0.0)) % kinds.size()]
				if lane[0] > 0.0 and what == "hauler":
					what = "ferry"
				var place := Transform3D(Basis(Vector3.UP, 0.0 if way > 0.0 else PI), Vector3(_in.middle + float(lane[1]) + way * 24.0, float(lane[0]) + _rng.randf_range(-8.0, 8.0), 0.0))
				var list: Array = many.get_or_add(what, [[], [], []])
				list[0].append(place)
				list[1].append((Color("ffc531") if what == "taxi" else LinerOutside.HULLS[_rng.randi() % LinerOutside.HULLS.size()]).srgb_to_linear())
				list[2].append(Color(0.0, 0.0, (i + _rng.randf_range(-0.3, 0.3)) / float(count), way * _rng.randf_range(0.02, 0.028) / _in.more))
	for what: String in many:
		var paint := ShaderMaterial.new()
		paint.shader = LinerOutside.SHIP_SHADER
		paint.set_shader_parameter("radius", _in.radius)
		paint.set_shader_parameter("ring", 1.0)
		var node := MultiMeshInstance3D.new()
		ToCard.place(node, LinerOutside._model(what), many[what][0], many[what][1], many[what][2])
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far := _in.radius + 600.0
		node.custom_aabb = AABB(Vector3(_in.middle - 1800.0, _in.radius - far, -far), Vector3(3600.0, far * 2.0, far * 2.0))
		_in.add_child(node)
