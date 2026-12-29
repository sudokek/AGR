class_name RingSea
extends RefCounted
## Where the road of the ring world (RingWorld) runs on the water itself: swell that rises
## beside it, foam along its edges, spray, and islands on both sides. The swell never comes as
## high as the road. RingLand builds the islands, see `isles`.

## The road counts as on the water when it is at most this far above it (m).
const LOW := 6.0
## How far from the road the swell reaches, and how its rows lie across (m from the middle).
const ROWS: Array[float] = [38.0, 41.0, 46.0, 53.0, 62.0, 73.0, 86.0, 101.0, 118.0, 137.0, 158.0, 181.0, 206.0, 233.0]
const STEP := 9.0
## How high the swell goes: a little by the road, most further out.
const BESIDE := 0.35
const MOST := 1.25
const ISLE_APART := 520.0

## The islands: how far round, how far across, how wide and how high each is (m).
var isles := PackedVector4Array()
## The stretches of lap on the water, as from and to.
var parts: Array[Vector2] = []
## The same as from and to round the ring (m).
var rounds: Array[Vector2] = []
## Where ships fly over a gap in the road, as from and to on the ring (round, across).
var gaps := PackedVector4Array()

var _in: RingWorld
var _rng := RandomNumberGenerator.new()


func _init(world: RingWorld) -> void:
	_in = world
	_rng.seed = 77


## Finds the stretches and picks where islands go. Before the land is built.
func find() -> void:
	var from := -1.0
	var lap := _in.layout.length
	for i in int(lap / STEP) + 1:
		var s := i * STEP
		var low := s < lap and on_water(_in.flat(_in.layout.point(s, 0.0, 0.0)).y)
		if low and from < 0.0:
			from = s
		elif not low and from >= 0.0:
			if s - from > 100.0:
				parts.append(Vector2(from, s))
			from = -1.0
	for i in _in.layout.pieces.size():
		var gap := _in.layout.gap_of(i)
		if gap != Vector2.ZERO:
			var a := _in.flat(_in.layout.point(gap.x, 0.0, 0.0))
			var b := _in.flat(_in.layout.point(gap.y, 0.0, 0.0))
			gaps.append(Vector4(a.x, a.z, b.x, b.z))
	for part in parts:
		var a := _in.flat(_in.layout.point(part.x, 0.0, 0.0)).x
		var b := _in.flat(_in.layout.point(part.y, 0.0, 0.0)).x
		rounds.append(Vector2(minf(a, b), maxf(a, b)) if absf(b - a) < _in.round_it * 0.5 else Vector2(maxf(a, b) - _in.round_it, minf(a, b)))
		var s := part.x + 120.0
		var side := 1.0
		while s < part.y - 60.0:
			var wide := _rng.randf_range(62.0, 118.0)
			var off := side * (wide + _rng.randf_range(170.0, 260.0))
			var spot := _in.flat(_in.layout.point(s, off, 0.0))
			if absf(spot.z) < _in.land_half - 80.0:
				isles.append(Vector4(spot.x, spot.z, wide, _rng.randf_range(9.0, 26.0)))
			side = -side
			s += ISLE_APART * _rng.randf_range(0.4, 0.7)


## How much a spot lies under a jump, where nothing may stand up.
func under_jump(at: Vector2) -> float:
	var most := 0.0
	for gap in gaps:
		var from := Vector2(at.x + wrapf(gap.x - at.x, -_in.round_it * 0.5, _in.round_it * 0.5), gap.y)
		var to := from + Vector2(wrapf(gap.z - gap.x, -_in.round_it * 0.5, _in.round_it * 0.5), gap.w - gap.y)
		most = maxf(most, 1.0 - smoothstep(150.0, 330.0, Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at)))
	return most


static func on_water(high: float) -> bool:
	return high > RingWorld.SEA and high < RingWorld.SEA + LOW


## How open the sea is there: only its own islands stand beside the road that runs on it.
func open_at(x: float) -> float:
	var most := 0.0
	for part in rounds:
		var off := absf(wrapf(x - (part.x + part.y) * 0.5, -_in.round_it * 0.5, _in.round_it * 0.5)) - (part.y - part.x) * 0.5
		most = maxf(most, 1.0 - smoothstep(100.0, 420.0, off))
	return most * 0.92


## How high the islands are there above the bottom of the sea, 0 where there is none.
func isle_at(at: Vector2, rough: float) -> float:
	var most := 0.0
	for isle in isles:
		var off := Vector2(wrapf(at.x - isle.x, -_in.round_it * 0.5, _in.round_it * 0.5), at.y - isle.y)
		var share := off.length() / (isle.z * (1.0 + rough * 0.45))
		if share < 1.7:
			most = maxf(most, (1.0 - smoothstep(0.1, 1.7, share)) * (isle.w + 24.0))
	return most


## The swell, as a strip on each side of the road, and the spray.
func build() -> void:
	if parts.is_empty():
		return
	var paint: ShaderMaterial = _in._paint.duplicate()
	paint.set_shader_parameter("swell", 1.0)
	for part in parts:
		for side: float in [-1.0, 1.0]:
			_add_swell(part, side, paint)
	_add_spray()


func _add_swell(part: Vector2, side: float, paint: ShaderMaterial) -> void:
	var tone := RingLand.WATER.srgb_to_linear()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	var count := ceili((part.y - part.x) / STEP)
	var wide := ROWS.size()
	for i in count + 1:
		var s := part.x + (part.y - part.x) * i / count
		# It ends flat, and lies flat where a dam begins.
		var ends := smoothstep(0.0, 90.0, minf(s - part.x, part.y - s))
		for k in wide:
			var off := ROWS[k]
			var spot := _in.flat(_in.layout.point(s, side * off, 0.0))
			var power := lerpf(BESIDE, MOST, smoothstep(40.0, 100.0, off)) * (1.0 - smoothstep(180.0, ROWS[-1], off)) * ends
			# Over the flat water at its lowest, and under it round the edge.
			var up := RingWorld.SEA + (power + 0.12 if k < wide - 1 else -0.4)
			verts.append(_in._spot(spot.x, up if ends > 0.0 else RingWorld.SEA - 0.4, spot.z))
			normals.append(_in.at(spot.x, 0.0, 0.0).basis.y)
			colors.append(Color(tone.r, tone.g, tone.b, power))
			uvs.append(Vector2(0.75, 1.0 + (off - ROWS[0]) / 100.0))
			uv2s.append(Vector2(spot.x, spot.z))
	for i in count:
		for k in wide - 1:
			var a := i * wide + k
			indices.append_array([a, a + 1, a + wide, a + wide + 1, a + wide, a + 1])
	_in.land.show_as(verts, normals, colors, uvs, uv2s, indices, paint)


## Drops that leap beside the road, white, now here and now there.
func _add_spray() -> void:
	for part in parts:
		var s := part.x + 70.0
		while s < part.y - 70.0:
			for side: float in [-1.0, 1.0]:
				var spot := _in.flat(_in.layout.point(s + _rng.randf_range(-7.0, 7.0), side * _rng.randf_range(39.5, 45.0), 0.0))
				var size := _rng.randf_range(1.1, 1.9)
				# At rest all of it is under water.
				_in._put("spray", _in._sized(_in.at(spot.x, RingWorld.SEA - 7.5, spot.z, _rng.randf() * TAU), Vector3.ONE * size), Color("eaf6fb"))
			s += 11.0


## A splash: drops in a fan, close together below and far apart above.
static func splash() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var drops := []
	for i in 26:
		var up := sqrt(rng.randf())
		var out := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 0.5 + 2.6 * up)
		var size := lerpf(0.75, 0.22, up) * rng.randf_range(0.7, 1.3)
		drops.append([Vector3(out.x, up * 5.5, out.y), Vector2(size, size * 1.7), Vector2(size * 0.4, size * 0.8), size])
	return Life._model(drops)
