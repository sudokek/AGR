class_name Reactor
extends FarThing
## What the weather "Meltdown" is about: a cooling tower taller than any other has burst open on
## the side the race comes from. It is white-hot inside, and a still beam goes straight up out of it
## through a hole in the cloud. It is the one big light of the night, so the light on everything
## comes from there, also that on the cloud and the steam. Only to look at, and far from any road.

const SHELL := preload("res://shaders/reactor_shell.gdshader")
const BEAM := preload("res://shaders/reactor_beam.gdshader")
const CLOUD := preload("res://shaders/reactor_cloud.gdshader")
const STEAM := preload("res://shaders/puff.gdshader")
## The steam of the towers beside the road, in this light: fresh, and when it has spread.
const FRESH := Color("a9d6d4")
const SPREAD := Color("3d6468")
## How high it is (m), and how wide at its foot, its waist and where that is, all as shares of that.
const HIGH := 5200.0
const WAIST := 0.245
const WAIST_AT := 0.75
const BEND := 0.581
const THICK := 90.0
const SIDES := 52
## How high the rows of facets are, as shares of a side that is as high as it is there.
const ROWS: Array[float] = [0.0, 0.12, 0.25, 0.38, 0.5, 0.62, 0.73, 0.83, 0.91, 0.965, 1.0]
## Where it stands, from the start line: so far ahead and to the right (m), and further off where a
## road would come closer than CLEAR. A little to the left, as a ship of the visitors hangs over the
## right side of the first straight and would hide the light.
const AHEAD := 6500.0
const RIGHT := -150.0
const CLEAR := 3000.0
const STEP := 250.0
## The burst: half as wide as it is at the top (radians), and how high the wall still is under it.
const BURST := 0.66
const LIP := 0.4
## The cloud that lies over the whole night, with a hole where the beam goes through. From there it
## comes down in wide steps to the horizon, and the edge of each looks back at the light, so that even
## a road that leads away from it has some of it ahead. Each step: how far from the middle, how high
## over the foot its underside is, how much light its edge gets and how many puffs that has. Then
## where the last one ends, and how many facets go round.
const STEPS: Array[Array] = [
	[1950.0, 7600.0, 1.0, 14],
	[5200.0, 7050.0, 0.46, 24],
	[10000.0, 6150.0, 0.38, 36],
	[16500.0, 4900.0, 0.33, 48],
	[25500.0, 3300.0, 0.27, 60]]
const CLOUD_TO := Vector2(38000.0, 2300.0)
const CLOUD_PARTS := 384
## How far each step swings up and down on its way round (m).
const SWINGS: Array[float] = [0.0, 220.0, 330.0, 420.0, 420.0]
## How much light a part of an edge has that looks away from the beam.
const UNLIT := 0.14
## How deep the edge of the hole is. The others reach up to the step before them.
const HOLE := 280.0
## The picture that the beam and the light round the tower are painted on (m).
const PICTURE := Vector2(13000.0, 24000.0)

var _paints: Array[ShaderMaterial] = []
## The steam that was there, and its own two colors.
var _steam: Array[Array] = []
var _tinted := false


func build(lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	position = _place(lap)
	var start := lap.point(0.0, 0.0, 0.0)
	# The burst looks back at the start line and the road that passes on the right of it.
	var faces := atan2(start.x - position.x, start.z - position.z) + 0.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	_add(_shell(faces, rng), SHELL, -100)
	var picture := QuadMesh.new()
	picture.size = PICTURE
	picture.center_offset = Vector3(0.0, PICTURE.y * 0.5 - 300.0, 0.0)
	picture.subdivide_depth = 15
	# The cloud first, as its near half hides the beam and its far half doesn't.
	_add(_cloud(rng), CLOUD, -99)
	_add(picture, BEAM, -98)
	# The steam has the color of a hot day otherwise. The fire of the flares is painted with the same
	# shader, but it shines.
	for node: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if not node.multimesh or not node.multimesh.mesh or node.multimesh.mesh.get_surface_count() == 0:
			continue
		var paint := node.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if paint and paint.shader == STEAM and paint.get_shader_parameter("shine") == null:
			_steam.append([paint, paint.get_shader_parameter("young"), paint.get_shader_parameter("old")])


func _add(mesh: Mesh, shader: Shader, order: int) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_paints.append(paint)
	var wide := CLOUD_TO.x
	add_far(mesh, paint, order).custom_aabb = AABB(Vector3(-wide, -1000.0, -wide), Vector3(wide * 2.0, 26000.0, wide * 2.0))


func _place(lap: TrackLayout) -> Vector3:
	var from := lap.frame_at(0.0)
	var ahead := Vector3(-from.basis.z.x, 0.0, -from.basis.z.z).normalized()
	var right := ahead.cross(Vector3.UP)
	var far := AHEAD
	var lowest := INF
	while true:
		var spot := from.origin + ahead * far + right * RIGHT
		var near := INF
		for way in lap.roads():
			for i in int(way.length / 90.0):
				var p := way.point(i * 90.0, 0.0, 0.0)
				near = minf(near, Vector2(p.x - spot.x, p.z - spot.z).length())
				lowest = minf(lowest, p.y)
		if near >= CLEAR or far > 30000.0:
			return Vector3(spot.x, maxf(lowest, from.origin.y - 120.0) - 60.0, spot.z)
		far += STEP
	return Vector3.ZERO


## How far out the wall is at a height, both as shares of HIGH.
static func _out(high: float) -> float:
	return WAIST * sqrt(1.0 + pow((high - WAIST_AT) / BEND, 2.0))


## The wall, outside and inside, with a jagged edge. COLOR.r: how hot, COLOR.g: how light this facet
## is, COLOR.b: how high it is.
func _shell(faces: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var tops := PackedFloat32Array()
	var burst := PackedFloat32Array()
	for k in SIDES:
		var turn := absf(wrapf(k * TAU / SIDES - faces, -PI, PI)) / BURST
		burst.append(1.0 - smoothstep(0.9, 1.15, turn))
		var high := 1.0 - rng.randf() * 0.012
		if turn < 1.0:
			high = clampf(LIP + (1.0 - LIP) * pow(turn, 3.0) + rng.randf_range(-0.1, 0.1), LIP * 0.8, 0.97)
		tops.append(high)
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in SIDES:
		var j := (k + 1) % SIDES
		for inside: bool in [false, true]:
			for r in ROWS.size() - 1:
				var shade := rng.randf()
				var a := _spot(k, tops[k], ROWS[r], inside)
				var b := _spot(j, tops[j], ROWS[r], inside)
				var c := _spot(j, tops[j], ROWS[r + 1], inside)
				var d := _spot(k, tops[k], ROWS[r + 1], inside)
				var hot := [_heat(burst[k], ROWS[r], a.y, inside), _heat(burst[j], ROWS[r], b.y, inside), _heat(burst[j], ROWS[r + 1], c.y, inside), _heat(burst[k], ROWS[r + 1], d.y, inside)]
				var ways := [a, b, c, d]
				for corner: int in [0, 1, 2, 0, 2, 3]:
					to.set_color(Color(hot[corner], shade if not inside else 0.15 + shade * 0.7, ways[corner].y / HIGH, 1.0 if inside else 0.0))
					to.add_vertex(ways[corner])
		# The edge itself, as thick as the wall.
		var edge := [_spot(k, tops[k], 1.0, false), _spot(j, tops[j], 1.0, false), _spot(j, tops[j], 1.0, true), _spot(k, tops[k], 1.0, true)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			to.set_color(Color(maxf(burst[k], 0.5), 0.5, edge[corner].y / HIGH, 1.0))
			to.add_vertex(edge[corner])
	to.generate_normals()
	return to.commit()


func _spot(k: int, top: float, row: float, inside: bool) -> Vector3:
	var high := top * row
	var turn := k * TAU / SIDES
	return Vector3(sin(turn), 0.0, cos(turn)) * (_out(high) * HIGH - (THICK if inside else 0.0)) + Vector3.UP * high * HIGH


## Inside it is white-hot at the bottom and turquoise higher up, so that the beam stands out. Outside only the edge of the burst glows.
func _heat(burst: float, row: float, high: float, inside: bool) -> float:
	if inside:
		return lerpf(1.0, 0.4, smoothstep(0.32, 0.95, high / HIGH))
	return burst * smoothstep(0.93, 1.0, row) * 0.85


## The underside of the cloud, step by step, each with an edge of round puffs. COLOR.r: how much light
## a facet gets, COLOR.g: how thick the cloud still is, COLOR.b: how far out it is.
func _cloud(rng: RandomNumberGenerator) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges: Array[PackedVector2Array] = []
	# How high each step is, all round: it swings up and down, so that it doesn't look like a ring.
	var highs: Array[PackedFloat32Array] = []
	for n in STEPS.size():
		edges.append(_puffs(STEPS[n][3], STEPS[n][0], rng))
		var high := PackedFloat32Array()
		for k in CLOUD_PARTS:
			var turn := k * TAU / CLOUD_PARTS
			high.append(STEPS[n][1] + SWINGS[n] * (0.6 * sin(turn * 3.0 + n * 1.9) + 0.4 * sin(turn * 7.0 + n * 2.7)))
		highs.append(high)
	# Its edge bulges out to the light under the last step, and then it is flat below: [how far out,
	# how high, how much lower it is in the middle of a puff, how uneven, how far its light has turned
	# into that of the flat part].
	var bends: Array[Array] = [[0.24, 1.0, 0.0, 0.0, 0.0], [0.05, 0.8, 0.04, 0.02, 0.0], [0.0, 0.5, 0.15, 0.03, 0.0], [0.16, 0.2, 0.4, 0.035, 0.15], [0.65, 0.02, 0.6, 0.04, 0.65], [2.0, 0.0, 0.0, 0.0, 1.0]]
	for n in STEPS.size():
		var step := STEPS[n]
		var last := n == STEPS.size() - 1
		var rows: Array[PackedVector3Array] = []
		for bend in bends:
			var row := PackedVector3Array()
			for k in CLOUD_PARTS:
				var deep: float = highs[n - 1][k] - highs[n][k] if n > 0 else HOLE
				# The facets of the hole are small, and would look like pleats.
				var rough: float = bend[3] * (1.0 if n > 0 else 0.3)
				var out: float = bend[0] + rough * rng.randf_range(-1.0, 1.0)
				var up: float = bend[1] - bend[2] * edges[n][k].y + rough * rng.randf_range(-0.7, 0.7)
				row.append(_over(k, edges[n][k].x + out * deep, highs[n][k] + up * deep))
			rows.append(row)
		# The flat part goes on over the edge of the next, which hangs lower and covers its end.
		var end := PackedVector3Array()
		for k in CLOUD_PARTS:
			end.append(_over(k, CLOUD_TO.x, CLOUD_TO.y) if last else _over(k, edges[n + 1][k].x + (highs[n][k] - highs[n + 1][k]) * 0.2, highs[n][k]))
		for k in CLOUD_PARTS:
			var j := (k + 1) % CLOUD_PARTS
			# The folds between two puffs are darker.
			var fold := 0.5 + 0.25 * (edges[n][k].y * edges[n][k].y + edges[n][j].y * edges[n][j].y)
			# Further out some parts of an edge lie in the shadow of others.
			if n > 0:
				fold *= clampf(0.78 + 0.5 * sin(k * TAU / CLOUD_PARTS * 3.0 + n * 2.1) * sin(k * TAU / CLOUD_PARTS * 2.0 + n * 4.0), 0.3, 1.15)
			var far := float(n) / STEPS.size()
			# The light comes from the middle and a little from below.
			var turn := (k + 0.5) * TAU / CLOUD_PARTS
			var inward := Vector3(-sin(turn), 0.0, -cos(turn))
			var lit := (inward + Vector3.DOWN * 0.6).normalized()
			# Below, the light gets less on its way out.
			var near: float = step[2] * (0.3 if n == 0 else 0.36)
			for i in bends.size() - 1:
				# Each corner: where it is, and how far its light is that of the flat part.
				var a := [rows[i][k], bends[i][4]]
				var b := [rows[i][j], bends[i][4]]
				var c := [rows[i + 1][j], bends[i + 1][4]]
				var d := [rows[i + 1][k], bends[i + 1][4]]
				for part: Array in ([[a, b, c], [a, c, d]] if (k + i) % 2 else [[a, b, d], [b, c, d]]):
					var normal: Vector3 = (part[1][0] - part[0][0]).cross(part[2][0] - part[0][0]).normalized()
					if normal.dot(inward + Vector3.DOWN) < 0.0:
						normal = -normal
					var light: float = step[2] * (UNLIT + (1.0 - UNLIT) * maxf(normal.dot(lit), 0.0)) * fold
					for corner: Array in part:
						to.set_color(Color(lerpf(light, near, corner[1]), 1.0, far))
						to.add_vertex(corner[0])
			for corner: Array in [[rows[-1][k], near, 1.0], [rows[-1][j], near, 1.0], [end[j], near * 0.15, 0.0 if last else 1.0], [rows[-1][k], near, 1.0], [end[j], near * 0.15, 0.0 if last else 1.0], [end[k], near * 0.15, 0.0 if last else 1.0]]:
				to.set_color(Color(corner[1], corner[2], far))
				to.add_vertex(corner[0])
	return to.commit()


func _over(k: int, out: float, high: float) -> Vector3:
	var turn := k * TAU / CLOUD_PARTS
	return Vector3(sin(turn) * out, high, cos(turn) * out)


## How far from the middle the edge of a step is, all round: puffs of uneven width side by side. y: 0 in
## the fold between two puffs, and up to 1 in the middle of one, as not all hang equally low.
func _puffs(count: int, out: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var ends := PackedFloat32Array()
	var deep := PackedFloat32Array()
	var big := PackedFloat32Array()
	var sum := 0.0
	for i in count:
		sum += rng.randf_range(0.35, 1.0) * (1.0 if i % 3 else 2.2)
		ends.append(sum)
		big.append(rng.randf_range(0.4, 1.0))
		deep.append(rng.randf_range(0.14, 0.4) if count < 20 else rng.randf_range(0.28, 0.48))
	var edge := PackedVector2Array()
	for k in CLOUD_PARTS:
		var at := (k + 0.5) / CLOUD_PARTS * sum
		var i := 0
		while ends[i] < at:
			i += 1
		var from := ends[i - 1] if i > 0 else 0.0
		var wide := ends[i] - from
		var across := (at - from) / wide * 2.0 - 1.0
		var swings := 1.0 + 0.07 * sin(at / sum * TAU * 2.0 + out) + (0.06 if count < 20 else 0.09) * sin(at / sum * TAU * 3.0 + out * 0.01)
		var bulge := sqrt(maxf(1.0 - across * across, 0.0))
		edge.append(Vector2(out * swings - bulge * wide / sum * TAU * out * deep[i], bulge * big[i]))
	return edge


func show_sky(there: float, _sky: ProceduralSkyMaterial, mist: Color) -> void:
	for paint in _paints:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)
	_tint_steam(visible)


## The steam in this light, or as it was. It stays when the weather goes, as in the track editor or
## when the player turns weather off in a race.
func _tint_steam(on: bool) -> void:
	if on == _tinted:
		return
	_tinted = on
	for one in _steam:
		one[0].set_shader_parameter("young", FRESH if on else one[1])
		one[0].set_shader_parameter("old", SPREAD if on else one[2])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_tint_steam(false)
