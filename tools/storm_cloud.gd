extends SceneTree
## Makes the cloud of Thunderhead: assets/scenery/storm_cloud.res, and the picture of it that lies in
## the sea, storm_cloud_mirror.res. It is made here and not in the game, as how the light falls on
## each of its faces takes a while to work out. Run it again after changing it, from the project's
## folder:
##     godot --headless --path . --script tools/storm_cloud.gd
## Here x is along the bow it stands on (m, to the right), y up and z toward the camera in the middle
## of that bow. See StormCloud, which puts it up.

const FOLDER := "res://assets/scenery"
const AWAY := 6000.0
## How high its dark, flat foot is.
const FOOT := 780.0
## The way to the last sun, which the cloud still sees from high up.
const SUN := Vector3(-0.92, 0.26, 0.2)
const RAYS := 20
## How far the heaps melt into each other, so that it is one cloud and not a pile of balls (m), and how
## far for the light, which goes more by the great shapes than by the small ones.
const MELT := 75.0
const MELT_LIGHT := 350.0
## Of the picture: pixels, how many degrees it is wide, and how steep the way up is at its top.
const PICTURE := Vector2i(768, 224)
const WIDE := 150.0
const STEEP := 1.25

var _rng := RandomNumberGenerator.new()
## The heaps it is made of: [middle, radii].
var _heaps: Array[Array] = []
## What gets in the way of the light: middle and 1 / radii of each, in turn.
var _shades := PackedVector3Array()
## The corners of its faces, three for each.
var _corners := PackedVector3Array()


func _initialize() -> void:
	_rng.seed = 41
	# The great tower with its head in the anvil, and lower ones that go down like stairs on both sides.
	_tower(Vector3(300, 0, -500), 2050.0, 6100.0, 0.7, 17)
	_tower(Vector3(-2150, 0, 150), 1350.0, 4500.0, 0.6, 9)
	_tower(Vector3(-3800, 0, 250), 1100.0, 3300.0, 0.6, 7)
	_tower(Vector3(-5200, 0, 250), 780.0, 2300.0, 0.6, 5)
	_tower(Vector3(2800, 0, 100), 1400.0, 4300.0, 0.6, 9)
	_tower(Vector3(4500, 0, 250), 1100.0, 3400.0, 0.6, 7)
	_tower(Vector3(5900, 0, 250), 780.0, 2300.0, 0.6, 5)
	# Two that have come loose, one at each end.
	_heap(Vector3(-6250, 1350, 200), Vector3(360, 200, 260))
	_heap(Vector3(7100, 1300, 200), Vector3(420, 210, 280))
	# The anvil: the tower opens out into it, and its top is level, as it can't rise any higher there. A
	# dome of cloud still pushes up through it.
	_heap(Vector3(300, 5600, -650), Vector3(1800, 850, 1000))
	_heap(Vector3(1950, 5850, -700), Vector3(2100, 560, 950))
	_heap(Vector3(-1350, 5850, -700), Vector3(1800, 560, 950))
	_heap(Vector3(200, 6950, -950), Vector3(1350, 560, 800))
	for part: Array in [[-4300, 1250, 190], [-3300, 1300, 300], [-2000, 1500, 410], [300, 2300, 500], [2500, 1900, 450], [4100, 1500, 320], [5300, 1300, 190]]:
		_heap(Vector3(part[0], 6850.0 - part[2] + _rng.randf_range(-40, 40), -850.0 + _rng.randf_range(-150, 150)), Vector3(part[1], part[2], 650.0 + part[2] * 1.2))
	# Toward its ends the wind combs it out into long strands.
	for part: Array in [[-5600, 6770, 1500, 75], [-4900, 6420, 1500, 85], [-4300, 6060, 1150, 75], [6300, 6780, 1500, 80], [5900, 6400, 1700, 90], [4900, 6020, 1300, 80]]:
		_heap(Vector3(part[0], part[1], -800.0 + _rng.randf_range(-150, 150)), Vector3(part[2], part[3], 400.0))
	# And pouches that hang from its underside.
	for x: float in [-3500, -2700, -1750, 2050, 3100, 4100]:
		var big := lerpf(560.0, 360.0, absf(x - 300.0) / 4000.0) * _rng.randf_range(0.85, 1.15)
		_heap(Vector3(x, 6120.0 - absf(x - 300.0) * 0.01, -420.0 + _rng.randf_range(-150, 150)), Vector3(big * 1.35, big * 0.55, big))
	_add_skin()
	_save()
	quit()


func _heap(middle: Vector3, radii: Vector3) -> void:
	_heaps.append([middle, radii])
	_shades.append(middle)
	_shades.append(Vector3.ONE / (radii * 0.93))


## A tower of heaps, `half` wide at its foot. `slim`: how much of that is left higher up. Its body is a
## few great ones, and `count` smaller ones swell out of its front.
func _tower(at: Vector3, half: float, top: float, slim: float, count: int) -> void:
	for i in 4:
		var t := (i + 0.3) / 4.0
		var wide := half * lerpf(1.0, slim, smoothstep(0.0, 0.8, t)) * 0.9
		_heap(Vector3(at.x, lerpf(FOOT, top, t), at.z), Vector3(wide, (top - FOOT) * 0.24, wide * 0.8))
	for i in count:
		# From the foot up, and from one side to the other.
		var t := (i + _rng.randf_range(0.2, 0.8)) / count
		var round_it := deg_to_rad(95.0 * sin(i * 2.4 + 0.6) + _rng.randf_range(-15.0, 15.0))
		var wide := half * lerpf(1.0, slim, smoothstep(0.0, 0.8, t))
		var big := half * _rng.randf_range(0.34, 0.5) * lerpf(1.0, 0.85, t)
		_heap(Vector3(at.x + sin(round_it) * wide * 0.8, lerpf(FOOT + big * 0.5, top - big * 0.4, t), at.z + cos(round_it) * wide * 0.6), Vector3(big * 1.1, big * 0.92, big))


## How far a spot is from heap `i`, below 0 in it.
func _from_heap(i: int, spot: Vector3) -> float:
	var at: Vector3 = (spot - _heaps[i][0]) / _heaps[i][1]
	return at.length() * (at.length() - 1.0) / maxf((at / _heaps[i][1]).length(), 0.000001)


## The same for the whole cloud with its heaps melted into each other (w), and the way out of it.
func _from_cloud(spot: Vector3, melt: float) -> Vector4:
	var all := 0.0
	var way := Vector3()
	for i in _heaps.size():
		var share := exp(clampf(-_from_heap(i, spot) / melt, -30.0, 30.0))
		all += share
		way += ((spot - _heaps[i][0]) / _heaps[i][1] / _heaps[i][1]).normalized() * share
	way = way.normalized()
	return Vector4(way.x, way.y, way.z, -melt * log(maxf(all, 1e-12)))


## How far a spot is from the surface, below 0 in it. Its foot is cut off almost flat.
func _from_surface(spot: Vector3) -> float:
	return maxf(_from_cloud(spot, MELT).w, FOOT + 25.0 * sin(spot.x * 0.004) - spot.y)


## Draws one skin of flat faces over all the heaps together. Balls that only lie in each other would
## show cracks wherever two of them run almost level. The cells it goes by are pushed about, so that
## no two faces look alike, and they are flat in the anvil, where the wind draws everything out.
func _add_skin() -> void:
	var lines: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for x in range(-8000, 8600, 250):
		lines[0].append(x)
	for from: Vector3i in [Vector3i(560, 5200, 225), Vector3i(5200, 6000, 115), Vector3i(6000, 6900, 75), Vector3i(6900, 7900, 130)]:
		for y in range(from.x, from.y, from.z):
			lines[1].append(y)
	for z in range(-2300, 1750, 250):
		lines[2].append(z)
	var size := Vector3i(lines[0].size(), lines[1].size(), lines[2].size())
	var spots := PackedVector3Array()
	var deep := PackedFloat32Array()
	for k in size.z:
		for j in size.y:
			for i in size.x:
				var thin := 0.45 if lines[1][j] > 5200.0 else 1.0
				# Every other row lies between the ones next to it, as bricks do.
				var at := Vector3(lines[0][i] + 125.0 * (j % 2), lines[1][j], lines[2][k] + 125.0 * (j % 2))
				at += Vector3(_rng.randf_range(-75, 75), _rng.randf_range(-65, 65) * thin, _rng.randf_range(-75, 75))
				spots.append(at)
				deep.append(_from_surface(at))
	var step: Array[int] = [1, size.x, size.x * size.y]
	# A corner of the skin in every cell that it runs through.
	var corners := {}
	for k in size.z - 1:
		for j in size.y - 1:
			for i in size.x - 1:
				var cell := i * step[0] + j * step[1] + k * step[2]
				var sum := Vector3()
				var count := 0
				for axis in 3:
					var one := step[(axis + 1) % 3]
					var two := step[(axis + 2) % 3]
					for from: int in [cell, cell + one, cell + two, cell + one + two]:
						var to := from + step[axis]
						if (deep[from] < 0.0) != (deep[to] < 0.0):
							sum += spots[from].lerp(spots[to], deep[from] / (deep[from] - deep[to]))
							count += 1
				if count > 0:
					corners[cell] = sum / count
	# And four of them round every line between two spots, one in the cloud and one out of it.
	for cell: int in corners:
		for axis in 3:
			var to := cell + step[axis]
			if (deep[cell] < 0.0) == (deep[to] < 0.0):
				continue
			var one := step[(axis + 1) % 3]
			var two := step[(axis + 2) % 3]
			var round_it: Array[Vector3] = []
			for other: int in [cell, cell - one, cell - one - two, cell - two]:
				if corners.has(other):
					round_it.append(corners[other])
			if round_it.size() < 4:
				continue
			if deep[to] < 0.0:
				round_it.reverse()
			if round_it[0].distance_to(round_it[2]) > round_it[1].distance_to(round_it[3]):
				round_it.append(round_it.pop_front())
			_add_face(round_it[0], round_it[1], round_it[2])
			_add_face(round_it[0], round_it[2], round_it[3])


## One face, if the camera can see it at all.
func _add_face(a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length() < 1.0:
		return
	var middle := (a + b + c) / 3.0
	if normal.dot(Vector3(0.0, 0.0, AWAY) - Vector3(0.0, middle.y, middle.z)) <= 0.0:
		return
	_corners.append_array([a, b, c])


## Whether anything of the cloud is that way, nearer than `far`.
func _hidden(from: Vector3, way: Vector3, far: float) -> bool:
	for k in range(0, _shades.size(), 2):
		var at := (from - _shades[k]) * _shades[k + 1]
		var go := way * _shades[k + 1]
		var b := at.dot(go)
		if b >= 0.0:
			continue
		var a := go.length_squared()
		var c := at.length_squared() - 1.0
		if c < 0.0:
			continue
		var under := b * b - a * c
		if under > 0.0 and (-b - sqrt(under)) / a < far:
			return true
	return false


## Onto the bow. What is level far off looks bent up at its ends there, so the ends come down.
static func _bend(at: Vector3) -> Vector3:
	var turn := at.x / AWAY
	var out := AWAY - at.z
	return Vector3(sin(turn) * out, at.y * cos(turn), -cos(turn) * out)


func _save() -> void:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	for i in range(0, _corners.size(), 3):
		var normal := (_corners[i + 1] - _corners[i]).cross(_corners[i + 2] - _corners[i]).normalized()
		var middle := (_corners[i] + _corners[i + 1] + _corners[i + 2]) / 3.0 + normal * 25.0
		# The light goes by the great shape it is on as well, so that whole sides of the cloud are lit.
		var great := _from_cloud(middle, MELT_LIGHT)
		var facing := (normal + Vector3(great.x, great.y, great.z) * 0.8).normalized()
		# How much of the sun it gets: some of it is half in the shade. Seen from high up it stands
		# lower, and lights the anvil from below.
		var sun := (SUN + Vector3.DOWN * 0.42 * smoothstep(4300.0, 6300.0, middle.y)).normalized()
		# On the far side of the bow from it the sun stands more in front of the cloud.
		sun = sun.rotated(Vector3.UP, maxf(middle.x, 0.0) / AWAY * 0.6)
		var lit := 0.0
		for k in 8:
			var way := (sun + Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.1, 0.1))).normalized()
			lit += 0.0 if _hidden(middle, way, 9000.0) else 0.125
		lit *= clampf(facing.dot(sun) * 1.15 + 0.1, 0.0, 1.0)
		# And how open it lies.
		var open := 0.0
		for k in RAYS:
			var high := 1.0 - 2.0 * (k + 0.5) / RAYS
			var turn := k * 2.39996 + i
			var way := (normal * 1.02 + Vector3(cos(turn) * sqrt(1.0 - high * high), high, sin(turn) * sqrt(1.0 - high * high))).normalized()
			open += 0.0 if _hidden(middle, way, 1500.0) else 1.0 / RAYS
		# The ends of the anvil are so thin that the sky shows through.
		var thin := smoothstep(4000.0, 7600.0, absf(middle.x - 400.0)) * smoothstep(5300.0, 5800.0, middle.y)
		var color := Color(lit, open, normal.y * 0.5 + 0.5, 1.0 - 0.85 * thin)
		# Clockwise, as the engine wants them.
		for k: int in [0, 2, 1]:
			verts.append(_bend(_corners[i + k]))
			colors.append(color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ResourceSaver.save(mesh, FOLDER.path_join("storm_cloud.res"), ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(ImageTexture.create_from_image(_picture(verts, colors)), FOLDER.path_join("storm_cloud_mirror.res"), ResourceSaver.FLAG_COMPRESS)
	print("T faces ", verts.size() / 3, " heaps ", _heaps.size())


## The cloud as seen from the middle of its bow: how wide round and how steep up each pixel is, with
## the colors of its faces, and nothing beside it.
func _picture(verts: PackedVector3Array, colors: PackedColorArray) -> Image:
	var image := Image.create(PICTURE.x, PICTURE.y, false, Image.FORMAT_RGBA8)
	var near := PackedFloat32Array()
	near.resize(PICTURE.x * PICTURE.y)
	near.fill(INF)
	for i in range(0, verts.size(), 3):
		var at: Array[Vector3] = []
		for k in 3:
			var p := verts[i + k]
			var out := Vector2(p.x, p.z).length()
			at.append(Vector3((rad_to_deg(atan2(p.x, -p.z)) / WIDE + 0.5) * PICTURE.x, (1.0 - p.y / out / STEEP) * PICTURE.y, out))
		var whole := (at[1].x - at[0].x) * (at[2].y - at[0].y) - (at[1].y - at[0].y) * (at[2].x - at[0].x)
		if absf(whole) < 0.0001:
			continue
		for y in range(maxi(int(minf(at[0].y, minf(at[1].y, at[2].y))), 0), mini(ceili(maxf(at[0].y, maxf(at[1].y, at[2].y))), PICTURE.y - 1) + 1):
			for x in range(maxi(int(minf(at[0].x, minf(at[1].x, at[2].x))), 0), mini(ceili(maxf(at[0].x, maxf(at[1].x, at[2].x))), PICTURE.x - 1) + 1):
				var p := Vector2(x + 0.5, y + 0.5)
				var one := ((p.x - at[0].x) * (at[2].y - at[0].y) - (p.y - at[0].y) * (at[2].x - at[0].x)) / whole
				var two := ((at[1].x - at[0].x) * (p.y - at[0].y) - (at[1].y - at[0].y) * (p.x - at[0].x)) / whole
				if one < 0.0 or two < 0.0 or one + two > 1.0:
					continue
				var out := at[0].z + (at[1].z - at[0].z) * one + (at[2].z - at[0].z) * two
				if out < near[y * PICTURE.x + x]:
					near[y * PICTURE.x + x] = out
					image.set_pixel(x, y, colors[i])
	# What is beside it takes the colors of its rim, so that they don't get dark there.
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return image
