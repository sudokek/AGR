class_name FogSea
extends FarThing
## What the weather "Moonlit fog" puts up: a low sea of fog that fills the land as far as one can
## see, the moon that lights it from above, stars, and rows of pale lights that drift over it far
## off. Only to look at. The fog sinks away under every road, so that it never hides one. Only where
## a piece of road has a fog bank of its own does it rise over it.

const FOG := preload("res://shaders/fog_sea.gdshader")
const MIST := preload("res://shaders/fog_mist.gdshader")
const LIGHT := preload("res://shaders/ghost_light.gdshader")
## How far under a road the fog lies, how far over it beside it, and how high it stands far off (m),
## where only giants look out of it.
const UNDER := 2.5
const BESIDE := 7.0
const HIGH := 20.0
## It rises from one to the next between these distances from the middle of a road (m).
const SINKS := Vector2(40.0, 140.0)
const RISES := 620.0
## How far over most of the road a fog bank reaches, and how far to its sides it is that high and
## how far it is seen at all.
const BANK := 26.0
const BANK_WIDE := Vector2(190.0, 480.0)
## Its squares, in the land of the lap and so far round it. From there on they grow.
const SQUARE := 56.0
const AROUND := 700.0
const FAR := 9500.0
## A row of lights: how many there are in one, how far it goes, how far over most of the road, how
## far beside it, and how far its line stays from any other. There is one along each straight that is
## this long.
const ROW := 7
const ROW_LONG := 950.0
const ROW_UP := 50.0
const ROW_BESIDE := Vector2(190.0, 340.0)
const ROW_AWAY := 140.0
const STRAIGHT := 600.0
const MOST_ROWS := 9
## The moon: how wide it is in the sky (degrees), and how many stars there are.
const MOON := 18.0
const STARS := 800

## How high most of the road is.
var _level := 0.0


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	var road := PackedVector3Array()
	var bank := PackedVector3Array()
	for one: TrackLayout in lap.roads():
		for i in int(one.length / 60.0):
			var p := one.point(i * 60.0, 0.0, 0.0)
			if one.zone_at(i * 60.0) == "fog_bank":
				bank.append(p)
			else:
				road.append(p)
	var heights := PackedFloat32Array()
	for p in road + bank:
		heights.append(p.y)
	heights.sort()
	# Most of a lap is this low or higher.
	_level = heights[heights.size() / 4]
	_add_fog(road, bank, sun)
	_add_mist(sun)
	_add_lights(lap, road + bank)
	var sky := SkyBodies.new()
	add_child(sky)
	# It is lit from behind us, as it is full.
	var up := rad_to_deg(asin(sun.y))
	var turn := rad_to_deg(atan2(sun.x, -sun.z))
	sky.build([["grey_moon", MOON, up, turn]], Vector2(up, rad_to_deg(atan2(-sun.x, -sun.z))), STARS)


## Where the lines of its squares lie: even in the land of the lap, farther and farther apart outside.
static func _axis(from: float, to: float) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	var steps := ceili((to - from) / SQUARE)
	for i in steps + 1:
		all.append(from + i * SQUARE)
	var step := SQUARE
	var out := 0.0
	while out < FAR:
		step *= 1.35
		out += step
		all.append(from + steps * SQUARE + out)
		all.insert(0, from - out)
	return all


func _add_fog(road: PackedVector3Array, bank: PackedVector3Array, sun: Vector3) -> void:
	var all := road + bank
	var area := Rect2(all[0].x, all[0].z, 0.0, 0.0)
	for p in all:
		area = area.expand(Vector2(p.x, p.z))
	area = area.grow(AROUND)
	var xs := _axis(area.position.x, area.end.x)
	var zs := _axis(area.position.y, area.end.y)
	var wide := xs.size()
	# How high the fog is allowed to stand at each corner, and how near a bank is, 0 to 1.
	var tops := PackedFloat32Array()
	tops.resize(wide * zs.size())
	tops.fill(_level + HIGH)
	var banks := PackedFloat32Array()
	banks.resize(tops.size())
	for p in road:
		if p.y - UNDER < _level + HIGH:
			_near(p, RISES, xs, zs, func(at: int, away: float) -> void:
				var high := p.y - UNDER + (UNDER + BESIDE) * smoothstep(SINKS.x, SINKS.y, away) + (HIGH - BESIDE) * smoothstep(SINKS.y, RISES, away)
				if high < tops[at]:
					tops[at] = high)
	for p in bank:
		_near(p, BANK_WIDE.y, xs, zs, func(at: int, away: float) -> void: banks[at] = maxf(banks[at], smoothstep(BANK_WIDE.y, BANK_WIDE.x, away)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in zs.size():
		for column in wide:
			var at := row * wide + column
			var high := lerpf(tops[at], maxf(_level + BANK, tops[at]), banks[at])
			# Out of line, or it would show that they are squares.
			var x := xs[column] + (xs[mini(column + 1, wide - 1)] - xs[column]) * rng.randf_range(-0.3, 0.3)
			var z := zs[row] + (zs[mini(row + 1, zs.size() - 1)] - zs[row]) * rng.randf_range(-0.3, 0.3)
			verts.append(Vector3(x, high, z))
			# How much it billows: hardly where it had to make room for a road, and most far off.
			uvs.append(Vector2(clampf((tops[at] - _level + UNDER) / (BESIDE + UNDER), 0.12, 1.6), 0.0))
			if row == 0 or column == 0:
				continue
			if (row + column) % 2:
				indices.append_array([at - wide - 1, at - wide, at, at - wide - 1, at, at - 1])
			else:
				indices.append_array([at - wide - 1, at - wide, at - 1, at - wide, at, at - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = FOG
	paint.set_shader_parameter("sun", sun)
	# Before everything else that lets light through.
	paint.render_priority = -90
	_add(mesh, paint)


## The mist over the fog: one sheet over the whole picture, and the shader knows how far off things are.
func _add_mist(sun: Vector3) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = MIST
	paint.set_shader_parameter("sun", sun)
	paint.set_shader_parameter("level", _level)
	paint.render_priority = -85
	var node := _add(QuadMesh.new(), paint)
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)


## Calls `what` with each corner of the squares that is nearer than `room` to a place.
static func _near(p: Vector3, room: float, xs: PackedFloat32Array, zs: PackedFloat32Array, what: Callable) -> void:
	for row in range(zs.bsearch(p.z - room), zs.size()):
		if zs[row] > p.z + room:
			break
		for column in range(xs.bsearch(p.x - room), xs.size()):
			if xs[column] > p.x + room:
				break
			var away := Vector2(xs[column] - p.x, zs[row] - p.z).length()
			if away < room:
				what.call(row * xs.size() + column, away)


## Rows of lights, one behind the other, each going its own way through the fog beside a straight.
func _add_lights(lap: TrackLayout, road: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([lap.shape(), "lights"])
	var rows: Array[Transform3D] = []
	for i in lap.pieces.size():
		var s: float = lap.piece_start[i]
		var long: float = (lap.piece_start[i + 1] if i + 1 < lap.pieces.size() else lap.length) - s
		if rows.size() >= MOST_ROWS or long < STRAIGHT or lap.pieces[i].get("type", "") == "turn":
			continue
		for attempt in 40:
			var from := lap.frame_at(s + long * rng.randf_range(0.3, 0.9))
			# From high up on the road they would be lost below.
			if from.origin.y > _level + HIGH and lap.pieces[i].get("type", "") != "jump":
				continue
			var side := from.basis.x * Vector3(1, 0, 1) * (1.0 if rng.randf() < 0.5 else -1.0)
			var middle := from.origin + side * rng.randf_range(ROW_BESIDE.x, ROW_BESIDE.y)
			var way := (from.basis.z * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, rng.randf_range(-0.25, 0.25)) * ROW_LONG * (1.0 if rng.randf() < 0.5 else -1.0)
			middle.y = _level + ROW_UP
			var free := true
			for k in 9:
				var at := middle + way * (k / 8.0 - 0.5)
				for p in road:
					if Vector2(p.x - at.x, p.z - at.z).length_squared() < ROW_AWAY * ROW_AWAY:
						free = false
						break
				if not free:
					break
			if free:
				rows.append(Transform3D(Basis(way, Vector3.UP, way.normalized().cross(Vector3.UP)), middle - way * 0.5))
				break
	if rows.is_empty():
		return
	var quad := QuadMesh.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = rows.size() * ROW
	for i in many.instance_count:
		many.set_instance_transform(i, rows[i / ROW])
		many.set_instance_custom_data(i, Color((i % ROW + rng.randf_range(-0.2, 0.2)) / ROW, rng.randf(), rng.randf_range(0.7, 1.2), 0.0))
	var paint := ShaderMaterial.new()
	paint.shader = LIGHT
	paint.render_priority = -80
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = ROW_LONG
	add_child(node)


func _add(mesh: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.extra_cull_margin = 30.0
	add_child(node)
	return node
