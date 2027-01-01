class_name SnowBanks
extends Node3D
## Snow that the wind has piled up along the outer edge of the railings, and frost on the light posts:
## a cap of snow with icicles, and a heap round the foot. Only to look at: none of it is on the road
## and nothing touches a ship. A kind of weather gets it with "banks".

const PAINT := preload("res://shaders/scenery.gdshader")
const SNOW := Color("fbfdff")
const SHADE := Color("cfdcf2")
const ICE := Color("a9dcf5")
## How long a drift is (m), and how many of the places for one have it. They come in rows.
const LONG := 30.0
const SHARE := 0.45
## Where it lies on the railing, as Track._across counts, and how high that is (m).
const BEHIND := 18.0
const TOP := 4.3
## How many different drifts there are.
const SHAPES := 4

var _rng := RandomNumberGenerator.new()
var _only_on := ""


## only_on: the kind of scenery that has it, if not all of the lap.
func build(lap: TrackLayout, track: Track, only_on := "") -> void:
	_only_on = only_on
	_rng.seed = 23
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	var drifts: Array[Array] = []
	for i in SHAPES:
		var places: Array[Transform3D] = []
		drifts.append(places)
	var rows := FastNoiseLite.new()
	rows.seed = 23
	rows.frequency = 0.16
	var count := int(lap.length / LONG)
	for i in count:
		for side: int in [-1, 1]:
			var s := (i + 0.5) * lap.length / count
			# 0 where a row of them begins, more in the middle of it.
			var deep := rows.get_noise_2d(i, side * 90.0) * 0.5 + 0.5 - (1.0 - SHARE)
			if deep < 0.0 or not _has_railing(lap, track, s, side) or not _snows(lap, s):
				continue
			# The same drift is turned round for the other side.
			var turned := Basis() if side > 0 else Basis(Vector3.UP, PI)
			var large := Vector3(1.0, clampf(0.6 + deep * 3.0, 0.6, 1.25), _rng.randf_range(0.9, 1.25))
			drifts[_rng.randi() % SHAPES].append(lap.frame_at(s) * Transform3D(turned * Basis.from_scale(large), Vector3(side * Track._across(BEHIND), TOP, 0.0)))
	for i in SHAPES:
		_put(_drift(), paint, drifts[i])
	# Its shadow would fall where the posts throw theirs.
	_put(_frost(), paint, _posts(lap, track), false)


func _put(mesh: ArrayMesh, paint: ShaderMaterial, spots: Array, shadow := true) -> void:
	if spots.is_empty():
		return
	mesh.surface_set_material(0, paint)
	Scenery.scatter(self, mesh, spots)
	if not shadow:
		(get_child(-1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _has_railing(lap: TrackLayout, track: Track, s: float, side: int) -> bool:
	var piece := lap.piece_at(s)
	if piece.get("tunnel", false) or piece.get("type", "") in ["jump", "drop", "loop"] or lap.in_pipe(s):
		return false
	return lap.frame_at(s).basis.y.y > 0.93 and track._wall(s, side) == Track.Wall.FULL


func _snows(lap: TrackLayout, s: float) -> bool:
	return not _only_on or Scenery.kind_on(lap, s) == _only_on


## The light posts, as Track puts them up.
func _posts(lap: TrackLayout, track: Track) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	var count := int(lap.length / Track.POST_SPACING)
	for i in count:
		var s := (i + 0.5) * lap.length / count
		if lap.piece_at(s).get("tunnel", false) or track._missing(s) or not _snows(lap, s):
			continue
		for side: int in [-1, 1]:
			if track._wall(s, side) == Track.Wall.FULL:
				var turned := Basis() if side > 0 else Basis(Vector3.UP, PI)
				spots.append(lap.frame_at(s) * Transform3D(turned, Vector3(side * Track._across(19.0), 0.0, 0.0)))
	return spots


## One drift: along z, steep toward the road and long away from it, where it hangs over a little.
func _drift() -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 8
	var rows: Array[PackedVector3Array] = []
	var peak := _rng.randf_range(0.3, 0.7)
	for i in ROWS:
		var t := float(i) / (ROWS - 1)
		var z := (t - 0.5) * LONG
		# Up to the peak on one side and down on the other, with a little unevenness.
		var high := smoothstep(0.0, 1.0, t / peak if t < peak else (1.0 - t) / (1.0 - peak))
		var crest := 0.15 + high * 3.3 * _rng.randf_range(0.75, 1.15)
		rows.append(PackedVector3Array([Vector3(-0.9 * high - 0.1, -0.3, z), Vector3(0.1 + 0.5 * high, crest, z), Vector3(1.6 + 1.6 * high, crest * 0.45, z),
			Vector3(1.9 + 1.9 * high, -0.5 - 0.7 * high, z), Vector3(0.2, -1.6, z)]))
	for i in ROWS - 1:
		for k in 4:
			var tint := SHADE if k == 3 else SNOW
			_face(to, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], tint, Vector3(0.9, -0.5, (rows[i][0].z + rows[i + 1][0].z) * 0.5))
			_face(to, rows[i][k], rows[i + 1][k + 1], rows[i + 1][k], tint, Vector3(0.9, -0.5, (rows[i][0].z + rows[i + 1][0].z) * 0.5))
	return to.commit()


## What sits on a light post, which ends 10.5 m above the road, and round its foot on the railing.
func _frost() -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	_heap(to, Vector3(0.0, 10.4, 0.0), Vector3(0.75, 1.0, 1.05), SNOW)
	_heap(to, Vector3(0.0, TOP - 0.1, 0.0), Vector3(1.1, 1.3, 2.6), SNOW)
	for icicle: Vector3 in [Vector3(-0.45, 2.3, -0.55), Vector3(-0.5, 1.3, 0.05), Vector3(-0.42, 1.8, 0.6), Vector3(0.45, 1.9, 0.2)]:
		var top := Vector3(icicle.x, 10.5, icicle.z)
		var tip := top + Vector3.DOWN * icicle.y
		for i in 4:
			var a := top + Vector3(cos(i * PI * 0.5), 0.0, sin(i * PI * 0.5)) * 0.2
			var b := top + Vector3(cos((i + 1) * PI * 0.5), 0.0, sin((i + 1) * PI * 0.5)) * 0.2
			_face(to, a, b, tip, ICE, (top + tip) * 0.5)
	return to.commit()


## A low heap with six sides and a flat underside that nobody sees.
func _heap(to: SurfaceTool, at: Vector3, size: Vector3, tint: Color) -> void:
	for i in 6:
		var ring: Array[Vector3] = []
		for k in 2:
			var turn := (i + k) * TAU / 6.0
			ring.append(at + Vector3(cos(turn) * size.x, 0.0, sin(turn) * size.z))
			ring.append(at + Vector3(cos(turn) * size.x * 0.6, size.y * 0.75, sin(turn) * size.z * 0.6))
		_face(to, ring[0], ring[2], ring[1], tint, at)
		_face(to, ring[2], ring[3], ring[1], tint, at)
		_face(to, ring[1], ring[3], at + Vector3.UP * size.y, tint, at)
		_face(to, ring[0], ring[2], at, SHADE, at + Vector3.UP * size.y)


## A flat face that looks away from `inside`.
func _face(to: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, inside: Vector3) -> void:
	var out := (a - c).cross(a - b)
	if out.length() < 0.0001:
		return
	var ends: Array[Vector3] = [a, b, c]
	if out.dot((a + b + c) / 3.0 - inside) < 0.0:
		out = -out
		ends = [a, c, b]
	for spot in ends:
		to.set_normal(out.normalized())
		to.set_color(tint)
		to.set_uv(Vector2(1.0, 0.0))
		to.add_vertex(spot)
