class_name ParkCoaster
extends Node3D
## One of the other roller coasters in a theme park, with a train that goes round it: up a chain
## hill, down, through loops if it is made of steel, and back over hills that get lower.
## Its own frame: X is along it and Z across, and its foot is at the ground.

const STEP := 5.0
const CARS := 7

var long := 520.0
var wide := 90.0
var high := 90.0
var loops := 2
## Whether a road goes under its middle: it stays this high there, and has no feet in it (m).
var over := 0.0
const GAP := 62.0
var wood := false
var color := Color("e8283c")
var points := PackedVector3Array()
var ups := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _train: MultiMeshInstance3D
var _gone := 0.0
var _lift := Vector2.ZERO


func build(park: ThemePark, seed_of: int) -> void:
	_rng.seed = seed_of
	_find_way()
	_add_rail()
	_add_legs(park)
	_train = MultiMeshInstance3D.new()
	_train.multimesh = MultiMesh.new()
	_train.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_train.multimesh.mesh = Coaster._car(color.lightened(0.25) if wood else ThemePark.GOLD, false, seed_of)
	_train.multimesh.instance_count = CARS
	_train.material_override = Coaster.paint()
	_train.custom_aabb = AABB(Vector3(-long, -10, -wide), Vector3(long * 2.0, high + 80.0, wide * 3.0))
	_train.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_train)
	_gone = _rng.randf() * points.size() * STEP
	_place()


## How high it is at a share of the way round.
func _height(u: float) -> float:
	if u < 0.04 or u > 0.96:
		return 6.0
	if u < 0.27:
		return lerpf(6.0, high, smoothstep(0.0, 1.0, (u - 0.04) / 0.23) * 0.35 + (u - 0.04) / 0.23 * 0.65)
	if u < 0.36:
		return lerpf(high, 7.0, smoothstep(0.0, 1.0, (u - 0.27) / 0.09))
	var hills := 5.0
	var on := (u - 0.36) / 0.60 * hills
	return 7.0 + (0.5 - 0.5 * cos(on * TAU)) * high * lerpf(0.62, 0.2, on / hills)


func _find_way() -> void:
	var round := PI * wide * 0.5
	var all := long * 2.0 + round * 2.0
	var turns: Array[float] = []
	for i in loops:
		# At the foot between two hills, on the way out or back.
		turns.append(all * (0.36 + 0.60 * (i + 1) / 5.0))
	var s := 0.0
	while s < all:
		var u := s / all
		var at := Vector3(0, _height(u), 0)
		var lean := 0.0
		if s < long:
			at.x = s - long * 0.5
		elif s < long + round:
			var a := (s - long) / round * PI
			at.x = long * 0.5 + sin(a) * wide * 0.5
			at.z = wide * 0.5 - cos(a) * wide * 0.5
			lean = sin(a)
		elif s < long * 2.0 + round:
			at.x = long * 0.5 - (s - long - round)
			at.z = wide
		else:
			var a := (s - long * 2.0 - round) / round * PI
			at.x = -long * 0.5 - sin(a) * wide * 0.5
			at.z = wide * 0.5 + cos(a) * wide * 0.5
			lean = sin(a)
		if over > 0.0:
			at.y = maxf(at.y, lerpf(over + 14.0 * (1.0 - absf(at.x) / 150.0), at.y, smoothstep(GAP + 6.0, GAP + 88.0, absf(at.x))))
		var inward := Vector3(clampf(at.x, -long * 0.5, long * 0.5) - at.x, 0, wide * 0.5 - at.z).normalized()
		points.append(at)
		ups.append((Vector3.UP + inward * lean * 0.9).normalized())
		if u < 0.27:
			_lift.y = points.size() * STEP
		for i in turns.size():
			if s <= turns[i] and s + STEP > turns[i] and absf(at.x) < long * 0.5 - 10.0 and (over == 0.0 or absf(at.x) > GAP + 60.0):
				var way := Vector3(1 if at.z < wide * 0.5 else -1, 0, 0)
				var reach := high * 0.26
				for k in range(1, 26):
					var a := TAU * k / 26.0
					# Its far side is moved over a little, so that it misses itself.
					points.append(at + way * sin(a) * reach * 0.85 + Vector3(0, (1.0 - cos(a)) * reach, (k / 26.0 - 0.5) * 0.0 + (7.0 if at.z < wide * 0.5 else -7.0) * k / 26.0))
					ups.append((Vector3(0, cos(a), 0) - way * sin(a)).normalized())
				at.z += 7.0 if at.z < wide * 0.5 else -7.0
		s += STEP


func at(gone: float) -> Transform3D:
	var f := fposmod(gone / STEP, points.size())
	var i := int(f)
	var j := (i + 1) % points.size()
	var k := (i + 2) % points.size()
	var w := f - i
	var ahead := (points[j] - points[i]).normalized().lerp((points[k] - points[j]).normalized(), w)
	var right := ahead.cross(ups[i].lerp(ups[j], w)).normalized()
	return Transform3D(Basis(right, right.cross(ahead.normalized()), -ahead.normalized()), points[i].lerp(points[j], w))


func _add_rail() -> void:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail: Color = ThemePark.CREAM if wood else color
	var strips := [[Vector2(-1.7, 0.1), Vector2(1.7, 0.1), 1.0, rail.darkened(0.25)], [Vector2(-1.7, -1.0), Vector2(-1.7, 0.2), 1.0, rail], [Vector2(1.7, 0.2), Vector2(1.7, -1.0), 1.0, rail],
		[Vector2(1.0, -1.9), Vector2(-1.0, -1.9), 1.0, rail.darkened(0.3)], [Vector2(-1.8, 0.2), Vector2(-1.8, 0.75), 0.0, ThemePark.BULB if wood else color.lightened(0.3)], [Vector2(1.8, 0.75), Vector2(1.8, 0.2), 0.0, ThemePark.BULB if wood else color.lightened(0.3)]]
	for i in points.size():
		var one := at(i * STEP)
		var two := at((i + 1) * STEP)
		for strip: Array in strips:
			var out: Vector2 = (strip[1] - strip[0]).normalized().orthogonal() * -1.0
			var c := [one * Vector3(strip[0].x, strip[0].y, 0), one * Vector3(strip[1].x, strip[1].y, 0), two * Vector3(strip[1].x, strip[1].y, 0), two * Vector3(strip[0].x, strip[0].y, 0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				to.set_normal(one.basis * Vector3(out.x, out.y, 0))
				to.set_color((strip[3] as Color).srgb_to_linear())
				to.set_uv(Vector2(strip[2], 0))
				to.set_uv2(Vector2.ZERO)
				to.add_vertex(c[k])
	var node := MeshInstance3D.new()
	node.mesh = to.commit()
	node.material_override = Coaster.paint()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_legs(park: ThemePark) -> void:
	var paint: Color = ThemePark.CREAM if wood else [Color("f2f4ff"), ThemePark.TEAL, ThemePark.GOLD, ThemePark.VIOLET][_rng.randi() % 4]
	var each := 3 if wood else 6
	var last := []
	for i in range(0, points.size(), each):
		var up := ups[i]
		if over > 0.0 and absf(points[i].x) < GAP - 8.0:
			last = []
			continue
		if up.y < 0.55:
			last = []
			continue
		var here := at(i * STEP)
		var side := Vector3(here.basis.x.x, 0, here.basis.x.z).normalized()
		if not wood:
			var top := transform * (points[i] + Vector3.DOWN * 1.8)
			if points[i].y < 30.0:
				park._put("beam", Coaster._beam(transform * Vector3(points[i].x, -3, points[i].z), top, 1.6), Color(0, 0, 0, 0), paint)
			else:
				for out: float in [-1.0, 1.0]:
					var foot := Vector3(points[i].x, -3, points[i].z) + side * out * points[i].y * 0.2
					park._put("beam", Coaster._beam(transform * foot, top, 2.0), Color(0, 0, 0, 0), paint)
				park._put("beam", Coaster._beam(transform * (points[i] * Vector3(1, 0.5, 1) + side * points[i].y * 0.1), transform * (points[i] * Vector3(1, 0.5, 1) - side * points[i].y * 0.1), 1.2), Color(0, 0, 0, 0), paint)
			continue
		# Like a wooden one: a frame every few steps, crossed, and tied to the one before it.
		var now := []
		var top_at := points[i].y - 1.6
		var bays := maxi(ceili(top_at / 16.0), 1)
		for bay in bays + 1:
			var y := top_at * bay / bays
			var wider := 2.4 + (top_at - y) * 0.09
			now.append([Vector3(points[i].x, y, points[i].z) - side * wider, Vector3(points[i].x, y, points[i].z) + side * wider])
		for bay in bays:
			for k in 2:
				park._put("beam", Coaster._beam(transform * now[bay][k], transform * now[bay + 1][k], 0.9), Color(0, 0, 0, 0), paint)
			park._put("beam", Coaster._beam(transform * now[bay][bay % 2], transform * now[bay + 1][1 - bay % 2], 0.6), Color(0, 0, 0, 0), paint)
			park._put("beam", Coaster._beam(transform * now[bay + 1][0], transform * now[bay + 1][1], 0.7), Color(0, 0, 0, 0), paint)
			if last.size() > bay + 1:
				for k in 2:
					park._put("beam", Coaster._beam(transform * last[bay + 1][k], transform * now[bay + 1][k], 0.6), Color(0, 0, 0, 0), paint)
					park._put("beam", Coaster._beam(transform * last[bay][k], transform * now[bay + 1][k], 0.5), Color(0, 0, 0, 0), paint)
		last = now


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Not moved while it is too far off or behind.
	var to := global_position - camera.global_position
	if to.length_squared() > 900.0 * 900.0 or to.dot(-camera.global_basis.z) < -long:
		return
	var here := fposmod(_gone, points.size() * STEP)
	var y := points[int(here / STEP) % points.size()].y
	_gone += delta * (16.0 if here < _lift.y else maxf(sqrt(19.6 * maxf(high + 3.0 - y, 1.0)), 14.0))
	_place()


func _place() -> void:
	for i in CARS:
		_train.multimesh.set_instance_transform(i, at(_gone - i * Coaster.CAR))
