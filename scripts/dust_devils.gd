class_name DustDevils
extends Node3D
## What the weather "Dust devils" puts up: whirls of sand taller than any cliff that wander about
## in the land beside the road, and the storm they come from, a wall of sand along the horizon on
## the side away from the sun. Only to look at. They never come near the road.

const PAINT := preload("res://shaders/dust_devil.gdshader")
const WALL := preload("res://shaders/storm_wall.gdshader")
## How far from the middle of a road they stand at the least and at the most (m), how high they
## are, and how far they wander from their place. Where the road turns this much (degrees), one
## stands straight ahead, so far behind the bend's start.
const AWAY := Vector2(230.0, 360.0)
const HIGH := Vector2(560.0, 900.0)
const TURNS := 55.0
const AHEAD := Vector2(650.0, 1300.0)
const WANDERS := 45.0
const ROWS := 22
const AROUND := 14
## The wall: how far away it is, how high, how far down it goes (m), and how much of the horizon
## it takes (degrees).
const FAR := 6300.0
const TALL := 1900.0
const LOW := -500.0
const WIDE := 190.0

var _homes := PackedVector3Array()
var _devils: Array[MeshInstance3D] = []
var _clock := 0.0
## The corners of an even ball, once they are known. Maps are built on two threads.
static var _sphere := []
static var _sphere_lock := Mutex.new()


## `many` of them along a lap. `ground` tells how high the land is at a place.
func build(lap: TrackLayout, many: int, ground: Callable, sun: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([lap.shape(), "devils"])
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	paint.set_shader_parameter("sun", sun)
	var model := _devil()
	var road := PackedVector2Array()
	for i in int(lap.length / 40.0):
		var p := lap.point(i * 40.0, 0.0, 0.0)
		road.append(Vector2(p.x, p.z))
	var bends: Array[float] = []
	for i in lap.pieces.size():
		if lap.pieces[i].get("type", "") == "turn" and absf(lap.pieces[i].get("turn", 0.0)) >= TURNS and not lap.pieces[i].get("tunnel", false):
			bends.append(lap.piece_start[i])
	for i in many:
		for attempt in 40:
			var spot: Vector3
			if i < bends.size() and attempt < 30:
				var from := lap.frame_at(bends[i])
				spot = from * Vector3(rng.randf_range(-140.0, 140.0), 0.0, -rng.randf_range(AHEAD.x, AHEAD.y))
			else:
				var s := fposmod(lap.length * (i + rng.randf_range(0.2, 0.8)) / many, lap.length)
				spot = lap.point(s, rng.randf_range(AWAY.x, AWAY.y) * (1.0 if rng.randf() < 0.5 else -1.0), 0.0)
			var flat := Vector2(spot.x, spot.z)
			if Array(_homes).any(func(home: Vector3) -> bool: return Vector2(home.x, home.z).distance_to(flat) < 420.0):
				continue
			var near := INF
			for p in road:
				near = minf(near, p.distance_squared_to(flat))
			if near < (AWAY.x * 0.9) ** 2.0:
				continue
			spot.y = ground.call(spot.x, spot.z) if ground.is_valid() else Scenery.CITY_GROUND
			if spot.y == -INF:
				continue
			var high := rng.randf_range(HIGH.x, HIGH.y)
			var node := MeshInstance3D.new()
			node.mesh = model
			node.material_override = paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin = 120.0
			node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(node)
			node.transform = Transform3D(Basis.from_scale(Vector3(high * 0.2, high, high * 0.2)), spot)
			node.set_instance_shader_parameter("phase", rng.randf() * 10.0)
			_homes.append(spot)
			_devils.append(node)
			break
	_add_wall(sun)


## One of them, a unit high and about a unit wide: three skins of sand inside each other, dust
## that boils round its foot, and what it has picked up.
static func _devil() -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for skin in 3:
		var size: float = [0.62, 0.85, 1.12][skin]
		for row in ROWS:
			for k in AROUND:
				var corners := []
				for c: Vector2i in [Vector2i(k, row), Vector2i(k + 1, row), Vector2i(k + 1, row + 1), Vector2i(k, row + 1)]:
					var up := float(c.y) / ROWS
					var around := float(c.x) / AROUND
					var out := (0.1 + 0.55 * pow(up, 1.5) + 0.16 * smoothstep(0.1, 0.0, up)) * size
					corners.append([Vector3(cos(around * TAU) * out, up, sin(around * TAU) * out), Vector2(around, up)])
				for i: int in [0, 1, 2, 0, 2, 3]:
					to.set_uv(corners[i][1])
					to.set_uv2(Vector2(skin, 0.0))
					to.set_normal(Vector3(corners[i][0].x, 0.0, corners[i][0].z).normalized())
					to.add_vertex(corners[i][0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	# Puffs round the foot (kind 3), and bits that fly about in it (kind 4).
	for i in 46:
		var puff := i < 22
		var around := rng.randf() * TAU
		var up := rng.randf_range(0.0, 0.035) if puff else rng.randf_range(0.03, 0.5)
		var out := rng.randf_range(0.18, 0.62) if puff else 0.2 + up * 0.7
		var middle := Vector3(cos(around) * out, up, sin(around) * out)
		var ball := _ball(rng)
		var wide := rng.randf_range(0.1, 0.2) * (1.15 - out) if puff else rng.randf_range(0.008, 0.02)
		for v: Vector3 in ball:
			to.set_uv(Vector2(rng.randf(), up))
			to.set_uv2(Vector2(3.0 if puff else 4.0, out))
			to.set_normal(v.normalized())
			# The model is stretched upward by 1 / 0.16 more than sideways.
			to.add_vertex(middle + v * Vector3(wide, wide * 0.16, wide))
	return to.commit()


## The corners of a small, rough ball's faces, three for each.
static func _ball(rng: RandomNumberGenerator) -> PackedVector3Array:
	_sphere_lock.lock()
	var arrays := _sphere
	_sphere_lock.unlock()
	if arrays.is_empty():
		var sphere := SphereMesh.new()
		sphere.radial_segments = 7
		sphere.rings = 3
		sphere.radius = 1.0
		sphere.height = 2.0
		# A thread has to wait for a whole frame for them, so they are kept.
		arrays = sphere.get_mesh_arrays()
		_sphere_lock.lock()
		_sphere = arrays
		_sphere_lock.unlock()
	var rough := {}
	var corners := PackedVector3Array()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var key := v.snappedf(0.01)
		if not rough.has(key):
			rough[key] = rng.randf_range(0.8, 1.15)
		corners.append(v * rough[key])
	return corners


## A bow round the camera, opposite the sun. The shader paints the dust on it.
func _add_wall(sun: Vector3) -> void:
	var middle := atan2(-sun.z, -sun.x)
	var half := deg_to_rad(WIDE * 0.5)
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 48:
		var corners: Array[Vector3] = []
		for c: Vector2 in [Vector2(k, 0), Vector2(k + 1, 0), Vector2(k + 1, 1), Vector2(k, 1)]:
			corners.append(Vector3(c.x / 24.0 - 1.0, c.y, 0.0))
		for i: int in [0, 1, 2, 0, 2, 3]:
			var c := corners[i]
			var angle := middle + half * c.x
			to.set_normal(Vector3(-cos(angle), 0.0, -sin(angle)))
			# In metres, along it and up.
			to.set_uv(Vector2(c.x * half * FAR, lerpf(LOW, TALL * 1.25, c.y)))
			to.add_vertex(Vector3(cos(angle) * FAR, lerpf(LOW, TALL * 1.25, c.y), sin(angle) * FAR))
	var paint := ShaderMaterial.new()
	paint.shader = WALL
	paint.set_shader_parameter("sun", sun)
	paint.set_shader_parameter("tall", TALL)
	paint.set_shader_parameter("ends", half * FAR)
	# Before everything else that lets light through.
	paint.render_priority = -90
	var node := MeshInstance3D.new()
	node.mesh = to.commit()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader keeps it round the camera.
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(node)


## Called when a race begins with them, as they stay with their map.
func begin() -> void:
	_clock = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for i in _devils.size():
		var around := _clock * 0.11 + i * 2.1
		_devils[i].position = _homes[i] + Vector3(cos(around), 0.0, sin(around * 1.3)) * WANDERS
