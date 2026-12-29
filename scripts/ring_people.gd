class_name RingPeople
extends RefCounted
## Life on the ring world (RingWorld): people on roofs, bridges, hills and beaches, herds in the
## fields, birds, boats, balloons, and small traffic over the streets. Most of it is close to
## the road and where it shows over the walls, further away there are only the lights.

const COATS: Array[Color] = [Color("f4f1e8"), Color("efe9da"), Color("5a4434"), Color("f4f1e8"), Color("8a5f3e")]
const SAILS: Array[Color] = [Color("e8604c"), Color("f2b63c"), Color("2aa6a0"), Color("3f7fd0"), Color("e07ab0"), Color("8d6ad8")]
## How high a footbridge is over the road, and how wide (m).
const BRIDGE_HIGH := 27.0
const BRIDGE_WIDE := 7.0
const BRIDGE_HALF := 62.0

var _in: RingWorld
var _land: RingLand
var _road: TrackLayout
var _bridges: Array[float] = []
var _rng := RandomNumberGenerator.new()


func _init(world: RingWorld) -> void:
	_in = world
	_land = world.land
	_road = world.layout
	_rng.seed = 404


func build() -> void:
	_on_roofs()
	for s in _bridges:
		_add_bridge(s)
	_beside_road()
	_on_water()
	_add_balloons()
	_add_birds()
	_add_traffic()


func _anyone() -> Color:
	return Liner.CLOTHES[_rng.randi() % Liner.CLOTHES.size()]


func _person(x: float, y: float, z: float, yaw: float) -> void:
	_in._put("kid" if _rng.randf() < 0.18 else "person", _in.at(x, y, z, yaw), _anyone())


## Which way somebody at `from` turns to look at `to`.
static func _facing(from: Vector2, to: Vector2) -> float:
	return atan2(-(to.y - from.y), to.x - from.x) - PI * 0.5


## People out on the roofs beside the road, under umbrellas and strings of lamps.
func _on_roofs() -> void:
	for roof: Array in _land.roofs:
		var spot: Vector3 = roof[0]
		var half: Vector2 = roof[1]
		if _rng.randf() < 0.12:
			continue
		for i in _rng.randi_range(7, 16):
			var off := Vector2(_rng.randf_range(-1.0, 1.0) * (half.x - 1.2), _rng.randf_range(-1.0, 1.0) * (half.y - 1.2))
			_person(spot.x + off.x, spot.y, spot.z + off.y, _rng.randf() * TAU)
		for i in 2:
			_in._put("umbrella", _in.at(spot.x + _rng.randf_range(-0.6, 0.6) * half.x, spot.y - 0.1, spot.z + _rng.randf_range(-0.6, 0.6) * half.y), Liner.GAY[_rng.randi() % Liner.GAY.size()])
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_in._put("bar", _in._sized(_in.at(spot.x + corner.x * (half.x - 0.5), spot.y, spot.z + corner.y * (half.y - 0.5)), Vector3(0.3, 3.4, 0.3)), RingPlaces.STEEL)
			_in._put("glow", _in._sized(_in.at(spot.x + corner.x * (half.x - 0.5), spot.y + 3.4, spot.z + corner.y * (half.y - 0.5)), Vector3(0.9, 0.7, 0.9)), RingPlaces.AMBER)


## Finds the places for the footbridges, before the towns take them.
func find_bridges() -> void:
	var last := -9999.0
	var s := 0.0
	var count := _road.pieces.size()
	while s < _road.length - 700.0:
		s += 60.0
		var here := _road.piece_index(s)
		var piece: Dictionary = _road.pieces[here]
		var spot := _in.flat(_road.point(s, 0.0, 0.0))
		if not piece.type in ["straight", "turn"] or piece.has("crowd") or absf(spot.y) > 9.0 or s - last < 1300.0:
			continue
		# Nobody comes flying there, and the road stays on the land.
		if _road.pieces[posmod(here - 1, count)].type == "jump" or _road.pieces[(here + 1) % count].type == "jump" or _land.sea(Vector2(spot.x, spot.z)) > 0.2:
			continue
		var level := absf(_in.flat(_road.point(s - 90.0, 0.0, 0.0)).y) < 9.0 and absf(_in.flat(_road.point(s + 90.0, 0.0, 0.0)).y) < 9.0
		var free := true
		for side: float in [-1.0, 1.0]:
			var foot := _in.flat(_road.point(s, side * (BRIDGE_HALF + 4.5), 0.0))
			free = free and absf(foot.z) < _in.land_half - 30.0 and _in._squares(foot.x, foot.z, Vector2(6.0, 6.0)).all(func(index: int) -> bool: return index >= 0 and _in._taken[index] == 0)
		if level and free:
			last = s
			_bridges.append(s)
			for side: float in [-1.0, 1.0]:
				var foot := _in.flat(_road.point(s, side * (BRIDGE_HALF + 4.5), 0.0))
				_in._take(foot.x, foot.z, Vector2(9.0, 9.0))


## One over the road, with people at the railings.
func _add_bridge(s: float) -> void:
	# Upright, however the road leans.
	var from := _road.frame_at(s)
	var up := _road.up_at(from.origin)
	var right := (-from.basis.z).cross(up).normalized()
	var frame := Transform3D(Basis(right, up, right.cross(up)), from.origin)
	var deck := frame * Transform3D(Basis.IDENTITY, Vector3(0.0, BRIDGE_HIGH, 0.0))
	var place := func(x: float, y: float, z: float, size: Vector3) -> Transform3D: return deck * Transform3D(Basis.from_scale(size), Vector3(x, y, z))
	_in._put("bar", place.call(0.0, -1.4, 0.0, Vector3(BRIDGE_HALF * 2.0, 1.4, BRIDGE_WIDE)), RingPlaces.PALE)
	for side: float in [-1.0, 1.0]:
		_in._put("bar", place.call(0.0, 0.0, side * (BRIDGE_WIDE * 0.5 - 0.15), Vector3(BRIDGE_HALF * 2.0, 1.1, 0.12)), RingPlaces.STEEL)
		_in._put("glow", place.call(0.0, -1.1, side * (BRIDGE_WIDE * 0.5 + 0.1), Vector3(BRIDGE_HALF * 2.0 - 4.0, 0.35, 0.2)), RingPlaces.CYAN)
		# A tower with stairs in it at each end, down to the land.
		var foot := _in.flat(deck * Vector3(side * (BRIDGE_HALF + 4.5), 0.0, 0.0))
		var low := _land.ground(foot.x, foot.z) - 4.0
		var high := foot.y - low + 4.6
		_in._put("block", place.call(side * (BRIDGE_HALF + 4.5), 4.6 - high, 0.0, Vector3(9.0, high, 11.0)), RingLand.HULLS[_rng.randi() % 6])
		_in._put("box", place.call(side * (BRIDGE_HALF + 4.5), 4.6, 0.0, Vector3(10.4, 0.8, 12.4)), RingWorld.ROOFS[_rng.randi() % 6])
		for i in 30:
			var x := _rng.randf_range(-1.0, 1.0) * (BRIDGE_HALF - 3.0)
			var here := deck * Vector3(x, 0.0, side * (BRIDGE_WIDE * 0.5 - _rng.randf_range(0.6, 1.5)))
			# Towards the railing.
			var way := frame.basis * Basis(Vector3.UP, (0.0 if side < 0.0 else PI) + _rng.randf_range(-0.4, 0.4))
			_in._put("kid" if i % 6 == 0 else "person", Transform3D(way, here), _anyone())


## On the hills beside the road: people on the grass, herds, and in the towns people in the streets.
func _beside_road() -> void:
	var s := 0.0
	while s < _road.length:
		s += 21.0
		var spot := _in.flat(_road.point(s, 0.0, 0.0))
		if spot.y < RingWorld.SEA - 6.0:
			continue
		for side: float in [-1.0, 1.0]:
			var off := side * _rng.randf_range(76.0, 260.0)
			var here := _in.flat(_road.point(s, off, 0.0))
			var at := Vector2(here.x, here.z)
			if absf(at.y) > _in.land_half - 60.0 or not _in._is_free(at.x, at.y, Vector2(9.0, 9.0), 70.0):
				continue
			var high := _land.land_at(at.x, at.y)
			var steep := maxf(absf(_land.land_at(at.x + 10.0, at.y) - high), absf(_land.land_at(at.x, at.y + 10.0) - high))
			if high < RingWorld.SEA + 1.0 or high > 170.0 or steep > 4.5:
				continue
			var town := _land.town(at) > 0.4
			var beach := high < RingWorld.SEA + 7.0
			# On flat ground they would be behind the road's walls. Some are there all the same.
			if not town and not beach and high < spot.y + 1.0 and _rng.randf() < 0.55:
				continue
			_in._take(at.x, at.y, Vector2(9.0, 9.0))
			if not town and not beach and _rng.randf() < 0.42:
				_add_herd(at)
			else:
				_add_group(at, Vector2(spot.x, spot.z), town, beach)


func _add_group(at: Vector2, road: Vector2, town: bool, beach: bool) -> void:
	for i in _rng.randi_range(5, 11) + (6 if town else 0):
		var here := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.5, 11.0)
		_person(here.x, maxf(_land.land_at(here.x, here.y), RingWorld.SEA - 1.0) - 0.05, here.y, _facing(here, road) + _rng.randf_range(-0.7, 0.7))
	for i in 3 if beach else 1:
		var here := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.0, 9.0)
		_in._put("umbrella", _in.at(here.x, _land.land_at(here.x, here.y) - 0.2, here.y), Liner.GAY[_rng.randi() % Liner.GAY.size()])
	if town:
		for i in 2:
			var here := at + Vector2(-9.0 + 18.0 * i, _rng.randf_range(-8.0, 8.0))
			var low := _land.land_at(here.x, here.y)
			_in._put("bar", _in._sized(_in.at(here.x, low - 0.3, here.y), Vector3(0.3, 7.0, 0.3)), RingPlaces.STEEL)
			_in._put("glow", _in._sized(_in.at(here.x, low + 6.7, here.y), Vector3(1.0, 0.8, 1.0)), RingPlaces.AMBER)


func _add_herd(at: Vector2) -> void:
	var what: String = ["sheep", "cow", "sheep"][_rng.randi() % 3]
	var way := _rng.randf() * TAU
	for i in _rng.randi_range(6, 13):
		var here := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.0, 17.0)
		if not _in._is_free(here.x, here.y, Vector2.ONE, 66.0) and _land._far_from_road(here) < 66.0:
			continue
		_in._put(what, _in.at(here.x, _land.land_at(here.x, here.y) - 0.1, here.y, way + _rng.randf_range(-0.9, 0.9)), COATS[_rng.randi() % 2 if what == "sheep" else _rng.randi_range(2, 4)])


## Sails and people on boards beside the road that runs on the water, and swimmers off the islands.
func _on_water() -> void:
	for part in _in.sea.parts:
		var s := part.x + 40.0
		while s < part.y - 40.0:
			s += _rng.randf_range(26.0, 52.0)
			var off := (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(66.0, 210.0)
			var here := _in.flat(_road.point(s, off, 0.0))
			if absf(here.z) > _in.land_half - 60.0 or _land.land_at(here.x, here.z) > RingWorld.SEA - 4.0 or not _in._is_free(here.x, here.z, Vector2(6.0, 6.0), 56.0):
				continue
			_in._take(here.x, here.z, Vector2(6.0, 6.0))
			if _rng.randf() < 0.4:
				_in._put("sailboat", _in.at(here.x, RingWorld.SEA + 0.4, here.z, _rng.randf() * TAU), RingLand.HULLS[_rng.randi() % 6])
			else:
				_in._put("board", _in.at(here.x, RingWorld.SEA + 1.1, here.z, _rng.randf() * TAU), SAILS[_rng.randi() % SAILS.size()])
	for isle in _in.sea.isles:
		for i in 14:
			var here := Vector2(isle.x, isle.y) + Vector2.from_angle(_rng.randf() * TAU) * isle.z * _rng.randf_range(0.3, 1.2)
			var high := _land.land_at(here.x, here.y)
			if high > RingWorld.SEA + 0.4 and high < RingWorld.SEA + 9.0 and _land._far_from_road(here) > 70.0:
				_person(here.x, high - 0.05, here.y, _rng.randf() * TAU)
				if i % 3 == 0:
					_in._put("umbrella", _in.at(here.x + 1.6, high - 0.3, here.y), Liner.GAY[_rng.randi() % Liner.GAY.size()])


## Balloons with people in the basket, over fields and towns. At night their flame lights them.
func _add_balloons() -> void:
	var placed := 0
	for n in 400:
		if placed >= int(44.0 * _in.more):
			return
		var s := _rng.randf() * _road.length
		var here := _in.flat(_road.point(s, (1.0 if n % 2 else -1.0) * _rng.randf_range(150.0, 620.0), 0.0))
		var at := Vector2(here.x, here.z)
		if absf(at.y) > _in.land_half - 90.0 or here.y < RingWorld.SEA - 6.0:
			continue
		var high := _land.ground(at.x, at.y) + _rng.randf_range(70.0, 260.0)
		if high > 420.0 or (_land.town(at) > 0.4 and high < 290.0) or not _in._is_free(at.x, at.y, Vector2(14.0, 14.0), 130.0):
			continue
		_in._take(at.x, at.y, Vector2(14.0, 14.0))
		placed += 1
		_in._put("balloon", _in.at(at.x, high, at.y, _rng.randf() * TAU), SAILS[_rng.randi() % SAILS.size()])


## Flocks that go round over the sea and the fields.
func _add_birds() -> void:
	var spots: Array[Transform3D] = []
	var customs: Array[Color] = []
	for n in int(30.0 * _in.more):
		var here := _in.flat(_road.point(_rng.randf() * _road.length, (1.0 if n % 2 else -1.0) * _rng.randf_range(130.0, 300.0), 0.0))
		if here.y < RingWorld.SEA - 6.0 or absf(here.z) > _in.land_half - 90.0 or _land.town(Vector2(here.x, here.z)) > 0.4:
			continue
		var place := _in.at(here.x, _land.ground(here.x, here.z) + _rng.randf_range(38.0, 80.0), here.z)
		var wide := _rng.randf_range(30.0, 58.0)
		var speed := (1.0 if n % 3 else -1.0) * 9.0 / (TAU * wide)
		for i in 9:
			spots.append(place * Transform3D(Basis.IDENTITY, Vector3(0.0, _rng.randf_range(-3.0, 3.0), 0.0)))
			customs.append(Color(ceilf(i / 2.0) * 3.2 / (TAU * wide) * -signf(speed) + n * 0.37, speed, wide + (1.0 if i % 2 else -1.0) * ceilf(i / 2.0) * 2.2, wide + (1.0 if i % 2 else -1.0) * ceilf(i / 2.0) * 2.2))
	if spots.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = Life.SHADER
	paint.set_shader_parameter("flap", 0.6)
	paint.set_shader_parameter("bob", 1.0)
	_show(Life._bird(Life.PALE_BIRDS[0]), spots, [], customs, paint)


## Cars over the streets of the towns, each up and down a line of its own.
func _add_traffic() -> void:
	var spots: Array[Transform3D] = []
	var customs: Array[Color] = []
	var colors: Array[Color] = []
	var long := 420.0
	for n in 2600:
		if spots.size() >= int(230.0 * _in.more):
			break
		var at := Vector2(floorf(_rng.randf() * _in.round_it / RingLand.LOTS) * RingLand.LOTS, floorf(_rng.randf_range(-0.8, 0.8) * _in.land_half / RingLand.LOTS) * RingLand.LOTS)
		if _land.town(at) < 0.5 or _land._far_from_road(at) > 330.0:
			continue
		var free := true
		for i in 9:
			var x := at.x + (i / 8.0 - 0.5) * long
			free = free and _land._far_from_road(Vector2(x, at.y)) > 78.0 and absf(_land.land_at(x, at.y)) < 7.0 and _land.town(Vector2(x, at.y)) > 0.35
		if not free:
			continue
		var way := 1.0 if n % 2 else -1.0
		# Above the ends of its line, as the street bends up there.
		var high := long * long / 8.0 / _in.radius + _rng.randf_range(1.6, 2.4) + (18.0 if n % 5 == 0 else 0.0)
		spots.append(_in.at(at.x, high, at.y + way * 3.4, -way * PI * 0.5))
		customs.append(Color(_rng.randf(), _rng.randf_range(15.0, 24.0), 0.0, 0.0))
		colors.append((Color("ffc531") if n % 4 == 0 else _anyone()).srgb_to_linear())
	if spots.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = LinerOutside.SHIP_SHADER
	paint.set_shader_parameter("radius", _in.radius)
	paint.set_shader_parameter("ring", 1.0)
	paint.set_shader_parameter("lane", long)
	paint.set_shader_parameter("ends", 1.0)
	_show(_car(), spots, colors, customs, paint)


## 4.6 m long, with lamps front and back.
static func _car() -> ArrayMesh:
	return Life._model([[Vector3(0, 0, 0), Vector2(1.9, 0.8), Vector2(1.6, 0.5), 4.6], [Vector3(0, 0.65, 0.3), Vector2(1.6, 0.6), Vector2(1.3, 0.3), 2.3, 1.0, Color(0.12, 0.16, 0.22)],
			[Vector3(0, 0.05, 2.33), Vector2(1.6, 0.2), Vector2(1.6, 0.2), 0.08, 0.0, Color(1.0, 0.1, 0.05)], [Vector3(0, 0.0, -2.33), Vector2(1.4, 0.2), Vector2(1.4, 0.2), 0.08, 0.2]])


func _show(mesh: Mesh, spots: Array[Transform3D], colors: Array[Color], customs: Array[Color], paint: Material) -> void:
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, mesh, spots, colors, customs)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 500.0
	_in.add_child(node)


## The models that only live here. All in metres, at true size.
static func model(what: String) -> ArrayMesh:
	var dark := Color(0.2, 0.17, 0.15)
	match what:
		"sheep":
			var parts := [[Vector3(0, 0.72, 0.05), Vector2(0.62, 0.62), Vector2(0.56, 0.56), 1.15], [Vector3(0, 0.95, -0.72), Vector2(0.24, 0.3), Vector2(0.18, 0.2), 0.34, 1.0, dark]]
			for x: float in [-0.2, 0.2]:
				for z: float in [-0.35, 0.42]:
					parts.append([Vector3(x, 0.22, z), Vector2(0.1, 0.46), Vector2(0.1, 0.46), 0.1, 1.0, dark])
			return Life._model(parts)
		"cow":
			var parts := [[Vector3(0, 1.05, 0.1), Vector2(0.75, 0.8), Vector2(0.7, 0.75), 1.9], [Vector3(0, 1.3, -1.2), Vector2(0.4, 0.45), Vector2(0.28, 0.3), 0.7], [Vector3(0, 1.58, -1.05), Vector2(0.7, 0.08), Vector2(0.7, 0.08), 0.08, 1.0, Color(0.95, 0.9, 0.8)]]
			for x: float in [-0.26, 0.26]:
				for z: float in [-0.65, 0.85]:
					parts.append([Vector3(x, 0.35, z), Vector2(0.16, 0.72), Vector2(0.16, 0.72), 0.16, 1.0, dark])
			return Life._model(parts)
		"board":
			# Somebody on a board under a sail.
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			Life._box(to, Vector3(0, 0, 0), Vector2(0.7, 0.16), Vector2(0.4, 0.16), 3.0, 1.0, Color(0.95, 0.95, 0.95))
			Life._box(to, Vector3(-0.45, 0.75, 0.35), Vector2(0.45, 1.3), Vector2(0.45, 1.3), 0.4, 1.0, Color(0.15, 0.2, 0.3))
			Life._box(to, Vector3(-0.45, 1.6, 0.35), Vector2(0.3, 0.32), Vector2(0.3, 0.32), 0.3, 1.0, Color(1.0, 0.8, 0.65))
			for turned in 2:
				var p: Array[Vector3] = [Vector3(0, 0.6, -0.2), Vector3(0, 1.3, 2.2), Vector3(0, 5.0, 0.2)]
				for k: int in [0, 1, 2] if turned else [0, 2, 1]:
					to.set_normal(Vector3(1.0 if turned else -1.0, 0, 0))
					to.set_color(Color.WHITE)
					to.set_uv(Vector2(1.0, 0.0))
					to.set_uv2(Vector2.ZERO)
					to.add_vertex(p[k])
			return to.commit()
	# The balloon: 17 m across, its basket 22 m under its top.
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[Vector2] = [Vector2(1.6, 4.5), Vector2(5.4, 8.6), Vector2(8.0, 12.8), Vector2(8.5, 16.2), Vector2(6.9, 19.6), Vector2(3.6, 21.6), Vector2(0.05, 22.2)]
	for i in rows.size() - 1:
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			var one := Vector3(cos(a) * rows[i].x, rows[i].y, sin(a) * rows[i].x)
			var two := Vector3(cos(b) * rows[i].x, rows[i].y, sin(b) * rows[i].x)
			var three := Vector3(cos(b) * rows[i + 1].x, rows[i + 1].y, sin(b) * rows[i + 1].x)
			var four := Vector3(cos(a) * rows[i + 1].x, rows[i + 1].y, sin(a) * rows[i + 1].x)
			var normal := (four - one).cross(two - one).normalized()
			for p: Vector3 in [one, two, three, one, three, four]:
				to.set_normal(normal)
				to.set_color(Color.WHITE if k % 3 else Color(1.0, 0.95, 0.85))
				# It glows softly, more at night.
				to.set_uv(Vector2(0.25, 0.0))
				to.set_uv2(Vector2.ZERO)
				to.add_vertex(p)
	Life._box(to, Vector3(0, 0.6, 0), Vector2(1.8, 1.2), Vector2(1.8, 1.2), 1.8, 1.0, Color(0.55, 0.36, 0.2))
	Life._box(to, Vector3(0, 3.0, 0), Vector2(0.4, 0.4), Vector2(0.4, 0.4), 0.4, 0.0, Color(1.0, 0.6, 0.2))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		Life._box(to, Vector3(corner.x * 0.85, 2.8, corner.y * 0.85), Vector2(0.06, 3.4), Vector2(0.06, 3.4), 0.06, 1.0, Color(0.5, 0.45, 0.4))
	for x: float in [-0.45, 0.45]:
		Life._box(to, Vector3(x, 1.2, 0.2), Vector2(0.42, 1.1), Vector2(0.42, 1.1), 0.35, 1.0, Color(0.9, 0.4, 0.35))
		Life._box(to, Vector3(x, 1.9, 0.2), Vector2(0.28, 0.3), Vector2(0.28, 0.3), 0.28, 1.0, Color(1.0, 0.8, 0.65))
	return to.commit()
