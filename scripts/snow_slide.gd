class_name SnowSlide
extends FarThing
## What the weather "Last light" puts up: a giant peak at the end of the valley, and the avalanche
## that comes down it, far too slow and far off to ever get here. Only to look at. The road drops off
## the ridge straight toward it and turns away in front of it.

const PEAK := preload("res://shaders/slide_peak.gdshader")
const SLIDE := preload("res://shaders/snow_slide.gdshader")
const DISC := preload("res://shaders/slide_sun.gdshader")
## Where its top is, seen from above, and how high (m).
const AT := Vector2(-4950.0, 7400.0)
const HIGH := 7300.0
## How far its foot reaches by direction: degrees from north, toward east, and metres. Ridges reach
## far, and the hollows between them do not. The avalanche comes down the one in the north.
const REACH: Array[Vector2] = [Vector2(-180, 6500), Vector2(-135, 6000), Vector2(-90, 8300), Vector2(-50, 5500), Vector2(-10, 3650), Vector2(14, 3050), Vector2(58, 5300), Vector2(94, 9000), Vector2(135, 6000), Vector2(180, 6500)]
const SPOKES := 40
const RINGS := 13
## Its shoulders: where each is from the top, how high as a share of it, and how wide (m).
const SHOULDERS: Array[Vector4] = [Vector4(-800, -60, 0.86, 2700), Vector4(-2600, -200, 0.6, 3700), Vector4(4500, 300, 0.45, 4200)]
## Where the avalanche begins and where its front is: how far north of the top, and how wide it is
## there (m). It swings round on its way, and how many clumps it has.
const FROM := 560.0
const TO := 2420.0
const WIDE := Vector2(240.0, 4200.0)
const CLUMPS := 640
## How far down its front is when the race begins, as a share of its way, and how long it takes to
## get all the way (s). So it is lower on every lap.
const BEGINS := 0.88
const COMES := 120.0
## How wide the sun is (degrees), and how far away it is drawn (m): behind all land.
const SUN := 7.0
const SUN_AWAY := 7900.0
## The steps in which it is known where the slope is, across and down.
const STEPS := Vector2i(9, 24)

var _paints: Array[ShaderMaterial] = []
var _rough := FastNoiseLite.new()
var _nodes: Array[MeshInstance3D] = []
var _front := BEGINS


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	_rough.seed = 7
	_rough.frequency = 1.0 / 1500.0
	_rough.fractal_octaves = 2
	position = _place(lap)
	for one: Array in [[_peak(sun), PEAK], [_slide(), SLIDE], [_disc(sun), DISC]]:
		var paint := ShaderMaterial.new()
		paint.shader = one[1]
		paint.set_shader_parameter("sun", sun)
		_paints.append(paint)
		_nodes.append(add_far(one[0], paint, 0))
	_paints[1].set_shader_parameter("slope", _slope())
	_paints[1].set_shader_parameter("front", _front)


func begin() -> void:
	_front = BEGINS
	_paints[1].set_shader_parameter("front", _front)
	set_process(true)


func _process(delta: float) -> void:
	_front = move_toward(_front, 1.0, delta * (1.0 - BEGINS) / COMES)
	_paints[1].set_shader_parameter("front", _front)
	if _front == 1.0:
		set_process(false)


## Where it stands: further off if a track of the player's own would run through its foot.
func _place(lap: TrackLayout) -> Vector3:
	var at := AT
	var away := AT.normalized() * 1000.0
	var road := PackedVector2Array()
	for i in int(lap.length / 100.0):
		var spot := lap.point(i * 100.0, 0.0, 0.0)
		road.append(Vector2(spot.x, spot.z))
	for step in 40:
		var free := true
		for spot in road:
			if _high(spot.x - at.x, spot.y - at.y) > 1.0:
				free = false
				break
		if free:
			break
		at += away
	return Vector3(at.x, 0.0, at.y)


func show_sky(there: float, _sky: ProceduralSkyMaterial, mist: Color) -> void:
	for node in _nodes:
		node.visible = there > 0.02
	for paint in _paints:
		paint.set_shader_parameter("there", there)
		paint.set_shader_parameter("mist", mist)


## How high the peak is at a place, from the middle of its top.
func _high(x: float, z: float) -> float:
	var away := Vector2(x, z).length()
	var side := rad_to_deg(atan2(x, -z))
	var reach := REACH[0].y
	for i in REACH.size() - 1:
		if side >= REACH[i].x:
			reach = remap(side, REACH[i].x, REACH[i + 1].x, REACH[i].y, REACH[i + 1].y)
	var up := HIGH * pow(maxf(1.0 - away / reach, 0.0), 1.45)
	for one in SHOULDERS:
		up = maxf(up, HIGH * one.z * pow(maxf(1.0 - Vector2(x - one.x, z - one.y).length() / one.w, 0.0), 1.2))
	return up + _rough.get_noise_2d(x, z) * 300.0 * smoothstep(0.0, 1600.0, away) * smoothstep(0.0, 900.0, up)


## The peak in flat faces: rings round its top, each cut up by the spokes.
func _peak(sun: Vector3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rows: Array[PackedVector3Array] = []
	for k in RINGS + 1:
		var row := PackedVector3Array()
		for i in SPOKES:
			var turn := TAU * (i + (rng.randf_range(-0.28, 0.28) if k else 0.0)) / SPOKES
			var away := 9200.0 * pow((k + (rng.randf_range(-0.25, 0.25) if k > 0 and k < RINGS else 0.0)) / RINGS, 1.3)
			var x := -sin(turn) * away
			var z := -cos(turn) * away
			row.append(Vector3(x, _high(x, z), z))
		rows.append(row)
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in RINGS:
		for i in SPOKES:
			var n := (i + 1) % SPOKES
			var corners: Array[Vector3] = [rows[k][i], rows[k][n], rows[k + 1][n], rows[k + 1][i]]
			_add_face(to, rng, sun, [corners[0], corners[2], corners[1]])
			_add_face(to, rng, sun, [corners[0], corners[3], corners[2]])
	_add_track(to, rng)
	return to.commit()


func _add_face(to: SurfaceTool, rng: RandomNumberGenerator, sun: Vector3, corners: Array[Vector3]) -> void:
	var across := (corners[2] - corners[0]).cross(corners[1] - corners[0])
	if across.length() < 1.0 or maxf(corners[0].y, maxf(corners[1].y, corners[2].y)) < 5.0:
		return
	var normal := across.normalized()
	if normal.y < 0.0:
		normal = -normal
	var middle := (corners[0] + corners[1] + corners[2]) / 3.0
	# Snow doesn't stay where it is too steep.
	var snow := 1.0 if normal.y > 0.23 + rng.randf_range(-0.04, 0.04) else 0.0
	to.set_normal(normal)
	to.set_color(Color(snow, _sun_at(middle + normal * 60.0, sun), rng.randf()))
	for corner in corners:
		to.add_vertex(corner)


## Whether the sun gets to a place, or another part of the peak is in front of it.
func _sun_at(from: Vector3, sun: Vector3) -> float:
	for i in range(1, 13):
		var at := from + sun * i * 380.0
		if at.y < _high(at.x, at.z):
			return 0.0
	return 1.0


## The clumps, all round the middle: the shader takes each to its place.
func _slide() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var balls: Array[PackedVector3Array] = []
	for i in 12:
		balls.append(DustDevils._ball(rng))
	for i in CLUMPS:
		# Spread evenly, so that the cloud has no holes.
		var side := fposmod(i * 0.618, 1.0) * 2.0 - 1.0 + rng.randf_range(-0.05, 0.05)
		var size := lerpf(0.45, 1.15, pow(rng.randf(), 1.6))
		var up := rng.randf()
		var ball := balls[i % balls.size()]
		for k in range(0, ball.size(), 3):
			to.set_normal((ball[k] + ball[k + 1] + ball[k + 2]).normalized())
			to.set_uv(Vector2(side, (i + rng.randf()) / CLUMPS))
			to.set_uv2(Vector2(size, up))
			for c in 3:
				to.add_vertex(ball[k + c])
	return to.commit()


## The sun itself, as a flat disc.
func _disc(sun: Vector3) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := sun.cross(Vector3.UP).normalized() * SUN_AWAY * tan(deg_to_rad(SUN * 0.5))
	for i in 20:
		for corner: Vector3 in [Vector3.ZERO, across.rotated(sun, TAU * (i + 1) / 20.0), across.rotated(sun, TAU * i / 20.0)]:
			to.add_vertex(sun * SUN_AWAY + corner)
	return to.commit()


## Where the avalanche is when it is so far down (0 to 1), from one side (0) to the other (1).
func _on_slope(across: float, down: float) -> Vector3:
	var z := -lerpf(FROM, TO, down)
	var middle := lerpf(-260.0, 420.0, smoothstep(0.0, 0.75, down))
	var x := middle + (across - 0.5) * lerpf(WIDE.x, WIDE.y, pow(down, 1.35))
	# The cloud fills the hollow, so its front is more level than the slope.
	return Vector3(x, lerpf(_high(middle, z), _high(x, z), 0.55), z)


## The track it leaves, in fresh white snow over the slope.
func _add_track(to: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var rows: Array[PackedVector3Array] = []
	for k in 13:
		var row := PackedVector3Array()
		for i in 4:
			var at := _on_slope(0.5 + (i / 3.0 - 0.5) * 0.85 + (rng.randf_range(-0.1, 0.1) if k else 0.0), k / 12.0 * 0.66)
			row.append(at + Vector3(0.0, 60.0, -110.0))
		rows.append(row)
	for k in 12:
		for i in 3:
			for c: Vector2i in [Vector2i(k, i), Vector2i(k, i + 1), Vector2i(k + 1, i + 1), Vector2i(k, i), Vector2i(k + 1, i + 1), Vector2i(k + 1, i)]:
				to.set_normal(Vector3(0.0, 0.5, -0.87))
				to.set_color(Color(1.0, 0.0, [0.3, 0.9, 0.6][i] + 0.1 * (k % 2), 0.0))
				to.add_vertex(rows[c.x][c.y])


## Where the slope under the avalanche is, as a picture: from side to side, and from where it
## begins down to its front.
func _slope() -> ImageTexture:
	var picture := Image.create(STEPS.x, STEPS.y, false, Image.FORMAT_RGBF)
	for j in STEPS.y:
		for i in STEPS.x:
			var at := _on_slope(float(i) / (STEPS.x - 1), float(j) / (STEPS.y - 1))
			picture.set_pixel(i, j, Color(at.x, at.y, at.z))
	return ImageTexture.create_from_image(picture)
