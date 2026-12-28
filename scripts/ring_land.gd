class_name RingLand
extends RefCounted
## The land on the inside of the ring world (RingWorld): hills, a mountain range, a sea with
## islands, towns and woods. It makes way for the road: level beside it, a dam through the sea,
## a pass between the mountains, and a shaft where the road dives through the ring.

## Half as wide as such a shaft is (m).
const SHAFT := 52.0
## How far from the road the land is as it wants to be, and up to where it is level.
const FREE := 330.0
const LEVEL := 62.0
## How far the land beside it is below the road.
const FLOOR_UNDER := 6.0
const GRASS: Array[Color] = [Color("5f9e4a"), Color("6fae52"), Color("7cb45a"), Color("559447")]
const FIELD: Array[Color] = [Color("d8bf62"), Color("a9bd58"), Color("c9a24e"), Color("8fb556")]
const SAND := Color("dcc896")
const ROCK := Color("8c8478")
const DARK_ROCK := Color("6f6a66")
const SNOW := Color("f2f5f8")
const STREETS := Color("9aa0a4")
const WATER := Color("1f86a8")

## The stretches of lap where the road runs through the land or the ring, as from and to.
var shafts: Array[Vector2] = []
## Half as wide as each of them is: more where the road bends in it (m).
var shaft_wide: Array[float] = []

var _in: RingWorld
var _noise := FastNoiseLite.new()
var _around := 0
var _over := 0
var _heights := PackedFloat32Array()
## For each corner of the land: how far the road is, and how high.
var _off := PackedFloat32Array()
var _road_high := PackedFloat32Array()
## The lowest road close by, where one crosses over another.
var _lowest := PackedFloat32Array()


func _init(world: RingWorld) -> void:
	_in = world
	_noise.seed = 5
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE


func build() -> void:
	_around = roundi(_in.round_it / RingWorld.SQUARE)
	_over = roundi(_in.land_half * 2.0 / RingWorld.SQUARE)
	_find_shafts()
	_find_road()
	_heights.resize(_around * (_over + 1))
	for i in _around:
		for k in _over + 1:
			_heights[_at(i, k)] = _height(i, k)


func _at(i: int, k: int) -> int:
	return posmod(i, _around) * (_over + 1) + k


func _place(i: int, k: int) -> Vector2:
	return Vector2(_in.round_it * i / _around, lerpf(-_in.land_half, _in.land_half, float(k) / _over))


func _find_shafts() -> void:
	var lap := _in.layout.length
	var step := 8.0
	var from := -1.0
	var lowest := 0.0
	var s := 0.0
	while s < lap:
		var high := _in.flat(_in.layout.point(s, 0.0, 0.0)).y
		var inside := high < -1.0 and high > -RingWorld.HULL_DEEP - 38.0
		if inside and from < 0.0:
			from = s
			lowest = high
		elif inside:
			lowest = minf(lowest, high)
		elif from >= 0.0:
			# The land goes along with a small dip.
			if lowest < -FLOOR_UNDER:
				shafts.append(Vector2(from, s))
				shaft_wide.append(_wide_of(from, s))
			from = -1.0
		s += step


func _wide_of(from: float, to: float) -> float:
	var a := _in.flat(_in.layout.point(from, 0.0, 0.0))
	var most := 0.0
	var way := Vector2.ZERO
	for turn in 2:
		for i in 33:
			var here := _in.flat(_in.layout.point(lerpf(from, to, i / 32.0), 0.0, 0.0))
			var off := Vector2(wrapf(here.x - a.x, -_in.round_it * 0.5, _in.round_it * 0.5), here.z - a.z)
			if turn == 0:
				way = off
			else:
				most = maxf(most, absf(off.dot(way.normalized().orthogonal())))
	return SHAFT + most


func _find_road() -> void:
	_off.resize(_around * (_over + 1))
	_off.fill(9999.0)
	_road_high.resize(_off.size())
	_lowest.resize(_off.size())
	_lowest.fill(9999.0)
	var reach := ceili(FREE / RingWorld.SQUARE)
	for n in range(0, _in._road.size(), 2):
		if _in._no_road(n * _in._step):
			continue
		var spot := _in._road[n]
		var i := roundi(spot.x / _in.round_it * _around)
		var k := roundi((spot.z + _in.land_half) / _in.land_half * 0.5 * _over)
		for a in range(i - reach, i + reach + 1):
			for b in range(maxi(k - reach, 0), mini(k + reach, _over) + 1):
				var far := (_place(a, b) - Vector2(spot.x, spot.z)).length()
				var index := _at(a, b)
				if far < LEVEL + 26.0 and spot.y > -FLOOR_UNDER:
					_lowest[index] = minf(_lowest[index], spot.y)
				if far < _off[index]:
					_off[index] = far
					_road_high[index] = spot.y


## How much of something there is at this share of the way round, from a list of stretches.
static func share_of(list: Array, round: float, soft := 0.025) -> float:
	var most := 0.0
	for one: Array in list:
		var middle: float = (one[0] + one[1]) * 0.5
		var off := absf(wrapf(round - middle, -0.5, 0.5))
		most = maxf(most, 1.0 - smoothstep((one[1] - one[0]) * 0.5 - soft, (one[1] - one[0]) * 0.5 + soft, off))
	return most


func _rough(at: Vector2, size: float, salt := 0.0) -> float:
	var a := at.x / _in.radius
	return _noise.get_noise_3d(sin(a) * _in.radius / size + salt, cos(a) * _in.radius / size, at.y / size)


func _hills(at: Vector2, size: float, rounds: int, salt := 0.0) -> float:
	var sum := 0.0
	var part := 1.0
	for i in rounds:
		sum += _rough(at, size, salt + i * 17.0) * part
		size *= 0.48
		part *= 0.5
	return sum


## How much town there is at a spot, 0 to 1.
func town(at: Vector2) -> float:
	var round := at.x / _in.round_it
	var most := 0.0
	for one: Array in RingWorld.TOWNS:
		var wide := 1.0 - smoothstep(500.0, 800.0, absf(at.y - float(one[2])) + _rough(at, 420.0, 40.0) * 260.0)
		most = maxf(most, share_of([one], round, 0.012) * wide)
	return most


func sea(at: Vector2) -> float:
	return share_of(RingWorld.SEAS, at.x / _in.round_it + _rough(at, 700.0, 80.0) * 0.012, 0.012)


func _height(i: int, k: int) -> float:
	var at := _place(i, k)
	var round := at.x / _in.round_it
	var wet := sea(at)
	var in_town := town(at)
	var high := 14.0 + _hills(at, 900.0, 4) * 62.0
	var mountains := share_of(RingWorld.HEIGHTS, round, 0.03)
	if mountains > 0.0:
		var ridge := 1.0 - absf(_rough(at, 620.0, 7.0)) * 1.9
		ridge = ridge * 0.72 + (1.0 - absf(_rough(at, 260.0, 9.0)) * 2.0) * 0.28
		high += mountains * maxf(ridge, 0.0) * 430.0
	# Lakes lie where the hills are lowest.
	high = lerpf(high, RingWorld.SEA - 20.0 + maxf(_hills(at, 560.0, 3, 30.0) - 0.2, 0.0) * 190.0, wet)
	high = lerpf(high, 0.0, in_town)
	# The foot of the walls.
	high = lerpf(high, 6.0 if wet < 0.5 else high, smoothstep(_in.land_half - 190.0, _in.land_half - 40.0, absf(at.y)) * 0.85)
	var off := _off[_at(i, k)]
	if off > FREE:
		return high
	var road := _road_high[_at(i, k)]
	if road < -RingWorld.HULL_DEEP - 30.0:
		return high
	if road - _lowest[_at(i, k)] > 12.0 and _lowest[_at(i, k)] < 9000.0:
		road = _lowest[_at(i, k)]
	var by_road := (road if absf(road) < FLOOR_UNDER and road < 0.0 else 0.0) - FLOOR_UNDER if road < 2.0 else road - FLOOR_UNDER if road < 14.0 else minf(high, road - 24.0)
	var level := LEVEL + 26.0
	var free := FREE
	if wet > 0.5:
		free = level + 52.0
	elif mountains > 0.5:
		free = FREE * 0.8
	return lerpf(by_road, high, smoothstep(level, free, off))




## How high the land or the water is at a spot, as it is drawn.
func ground(x: float, z: float) -> float:
	return maxf(land_at(x, z), RingWorld.SEA)


func land_at(x: float, z: float) -> float:
	var a := x / _in.round_it * _around
	var b := clampf((z + _in.land_half) / _in.land_half * 0.5 * _over, 0.0, _over - 0.001)
	var i := floori(a)
	var k := floori(b)
	var u := a - i
	var v := b - k
	# The same two faces that each square is drawn with.
	if u + v < 1.0:
		var base := _heights[_at(i, k)]
		return base + (_heights[_at(i + 1, k)] - base) * u + (_heights[_at(i, k + 1)] - base) * v
	var last := _heights[_at(i + 1, k + 1)]
	return last + (_heights[_at(i, k + 1)] - last) * (1.0 - u) + (_heights[_at(i + 1, k)] - last) * (1.0 - v)


func _far_from_road(at: Vector2) -> float:
	return _off[_at(roundi(at.x / _in.round_it * _around), clampi(roundi((at.y + _in.land_half) / _in.land_half * 0.5 * _over), 0, _over))]


func _color(at: Vector2, high: float, steep: float) -> Color:
	var in_town := town(at)
	var spot := _rough(at, 150.0, 3.0)
	if high < RingWorld.SEA + 5.0:
		return SAND.darkened(clampf((RingWorld.SEA - high) * 0.02, 0.0, 0.5))
	if steep > 0.62:
		return ROCK if spot > 0.0 else DARK_ROCK
	if high > 300.0 + spot * 120.0:
		return SNOW
	if steep > 0.4:
		return ROCK.lerp(GRASS[0], 0.35)
	if in_town > 0.55:
		return STREETS if _rough(at, 170.0, 33.0) < 0.12 else GRASS[1]
	# Fields in squares, between the towns.
	var plot := Vector2(floorf(at.x / 190.0), floorf(at.y / 150.0))
	if _rough(at, 800.0, 60.0) > 0.12 and high < 60.0 and _far_from_road(at) > 90.0:
		return FIELD[int(absf(sin(plot.x * 12.9 + plot.y * 78.2)) * 977.0) % 4]
	return GRASS[int((spot + 1.0) * 2.0 + absf(_rough(at, 60.0)) * 2.0) % 4]


## The land in pieces round the ring, and the water.
func draw() -> void:
	var pieces := 24
	for piece in pieces:
		var first := piece * _around / pieces
		var last := (piece + 1) * _around / pieces
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		var uv2s := PackedVector2Array()
		var indices := PackedInt32Array()
		var wide := _over + 1
		for i in range(first, last + 1):
			for k in wide:
				var at := _place(i, k)
				var high := _heights[_at(i, k)]
				var slope := Vector2(_heights[_at(i + 1, k)] - high, _heights[_at(i, mini(k + 1, _over))] - high) / RingWorld.SQUARE
				verts.append(_in._spot(at.x, high, at.y))
				normals.append(_in.at(at.x, 0.0, 0.0).basis * Vector3(-slope.x, 1.0, -slope.y).normalized())
				var middle := at + Vector2(RingWorld.SQUARE, RingWorld.SQUARE) * 0.35
				colors.append(_color(middle, high, slope.length()).srgb_to_linear())
				uvs.append(Vector2(0.97, 1.0))
				uv2s.append(at)
		for i in last - first:
			for k in _over:
				var a := i * wide + k
				# The first corner of each gives it its color.
				indices.append_array([a, a + 1, a + wide, a + wide + 1, a + wide, a + 1])
		_show(verts, normals, colors, uvs, uv2s, indices)
	_draw_water()


func _draw_water() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var tone := WATER.srgb_to_linear()
	var big := 3
	for i in range(0, _around, big):
		for k in range(0, _over, big):
			var wet := false
			for a in range(i, i + big + 1):
				for b in range(k, mini(k + big, _over) + 1):
					wet = wet or _heights[_at(a, b)] < RingWorld.SEA
			if not wet:
				continue
			var from := _place(i, k)
			var to := _place(mini(i + big, _around), mini(k + big, _over))
			var up := _in.at((from.x + to.x) * 0.5, 0.0, 0.0).basis.y
			for corner: Vector2 in [from, Vector2(to.x, from.y), to, from, to, Vector2(from.x, to.y)]:
				verts.append(_in._spot(corner.x, RingWorld.SEA, corner.y))
				normals.append(up)
				colors.append(tone)
				uvs.append(Vector2(0.75, 1.0))
				uv2s.append(corner)
	if verts:
		_show(verts, normals, colors, uvs, uv2s, PackedInt32Array())


func _show(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array, indices: PackedInt32Array) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	if indices:
		arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _in._paint
	# The far side of the ring must not throw its shadow on this one.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_in.add_child(node)


# --- Towns and woods ---

const LOTS := 76.0
const HULLS: Array[Color] = [Color("f6efe0"), Color("f3e2c2"), Color("eec9a4"), Color("e9ddd0"), Color("e2a98a"), Color("d8dfe0")]


func add_towns() -> void:
	var rng := _in._rng
	for i in floori(_in.round_it / LOTS):
		for k in floori(_in.land_half * 2.0 / LOTS) - 2:
			var at := Vector2((i + 0.5) * LOTS, -_in.land_half + (k + 1.5) * LOTS)
			var here := town(at)
			if here < 0.5 or not _in._is_free(at.x, at.y, Vector2(28.0, 28.0), 72.0):
				continue
			var ground_here := land_at(at.x, at.y)
			if ground_here < RingWorld.SEA + 4.0:
				continue
			var seed_here := rng.randf()
			if seed_here < 0.14:
				# A square with trees.
				for n in 5:
					var spot := at + Vector2.from_angle(TAU * n / 5.0 + seed_here * 9.0) * 17.0
					_in._put("round_tree", _in.at(spot.x, land_at(spot.x, spot.y) - 0.3, spot.y, rng.randf() * TAU))
				continue
			_in._take(at.x, at.y, Vector2(28.0, 28.0))
			# Towers stand together where the town is densest.
			var dense := clampf(_rough(at, 380.0, 21.0) * 1.6 + 0.35, 0.0, 1.0) * smoothstep(0.6, 1.0, here)
			# Low beside the road, so that the ring and its sky show over the roofs.
			dense *= smoothstep(150.0, 460.0, _far_from_road(at))
			var tall := lerpf(14.0, 230.0, pow(dense, 3.0)) * rng.randf_range(0.65, 1.3)
			var tone := HULLS[rng.randi() % HULLS.size()]
			var low := minf(minf(land_at(at.x - 26.0, at.y - 26.0), land_at(at.x + 26.0, at.y + 26.0)), minf(land_at(at.x + 26.0, at.y - 26.0), land_at(at.x - 26.0, at.y + 26.0))) - 1.0
			if tall > 60.0:
				var wide := rng.randf_range(27.0, 36.0)
				_in._house(at.x, at.y, low, Vector3(50.0, 12.0, 50.0), tone)
				_in._house(at.x, at.y, low + 12.0, Vector3(wide, tall * 0.68, wide), tone)
				_in._house(at.x, at.y, low + 12.0 + tall * 0.68, Vector3(wide * 0.66, tall * 0.32, wide * 0.66), tone)
			else:
				_in._house(at.x, at.y, low, Vector3(rng.randf_range(30.0, 52.0), tall, rng.randf_range(30.0, 52.0)), tone)


## Small places between the towns: a few houses, lit at night.
func add_villages() -> void:
	var rng := _in._rng
	for n in 110:
		var middle := Vector2(rng.randf() * _in.round_it, rng.randf_range(-1.0, 1.0) * (_in.land_half - 170.0))
		if town(middle) > 0.1 or sea(middle) > 0.3:
			continue
		for i in 9:
			var at := middle + Vector2.from_angle(i * 2.4) * (14.0 + 15.0 * sqrt(float(i)) * 1.5)
			var low := INF
			var most := -INF
			for corner: Vector2 in [Vector2(-7, -9), Vector2(7, -9), Vector2(7, 9), Vector2(-7, 9)]:
				var here := land_at(at.x + corner.x, at.y + corner.y)
				low = minf(low, here)
				most = maxf(most, here)
			if low < RingWorld.SEA + 5.0 or most - low > 5.0 or most > 200.0 or not _in._is_free(at.x, at.y, Vector2(8.0, 8.0), 66.0):
				continue
			_in._take(at.x, at.y, Vector2(8.0, 8.0))
			_in._house(at.x, at.y, low - 0.5, Vector3(rng.randf_range(10.0, 13.0), 7.6 + most - low, rng.randf_range(13.0, 17.0)), HULLS[rng.randi() % HULLS.size()], rng.randi() % 4 * PI * 0.5)


func add_trees() -> void:
	var rng := _in._rng
	var kinds := ["round_tree", "cone_tree"]
	for n in 9000:
		var at := Vector2(rng.randf() * _in.round_it, rng.randf_range(-1.0, 1.0) * (_in.land_half - 60.0))
		if _rough(at, 330.0, 50.0) < 0.02 or town(at) > 0.3:
			continue
		var high := land_at(at.x, at.y)
		if high < RingWorld.SEA + 5.0 or high > 260.0 or not _in._is_free(at.x, at.y, Vector2(4.0, 4.0), 62.0):
			continue
		var steep := absf(land_at(at.x + 8.0, at.y) - high) + absf(land_at(at.x, at.y + 8.0) - high)
		if steep > 5.0:
			continue
		var size := rng.randf_range(0.8, 1.5)
		_in._put(kinds[1] if high > 70.0 or _rough(at, 500.0, 71.0) > 0.1 else kinds[0], _in.at(at.x, high - 0.6, at.y, rng.randf() * TAU) * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
