class_name PlacePeople
extends Node3D
## Who is about in a hall: crews at work, people on their way, and a crowd in the stands from
## all over the galaxy. Each pose is one mesh that is drawn many times. Add everybody, then
## call finish(). They all look along `way` and are 1.8 m tall.

enum Pose { STAND, WORK, CHEER, CAMERA, SIT, WALK }
const SHADER := preload("res://shaders/place_alive.gdshader")
const SKIN := Color("c89a78")
const DARK := Color("2a2c33")
const SUIT := Vector2(0.75, 0.0)
const PLAIN := Vector2(1.0, 0.0)

static var _meshes := {}
static var _paint: ShaderMaterial

## How tall everybody added from now on is next to that. Where ships are drawn bigger than they are,
## people are too.
var tall := 1.0
var _groups := {}


## Somebody out of few faces. The white parts of the suit take the color they are added with.
static func person(pose: Pose) -> ArrayMesh:
	if _meshes.has(pose):
		return _meshes[pose]
	var kit := PlaceKit.new()
	var white := Color("d8d8d8")
	var hip := 0.5 if pose == Pose.SIT else 0.92
	for side: float in [-1.0, 1.0]:
		kit.limb = Vector3(side, hip, 1.0) if pose == Pose.WALK else Vector3.ZERO
		if pose == Pose.SIT:
			kit.box(Vector3(side * 0.11, hip, -0.22), Vector3(0.17, 0.17, 0.5), white, SUIT)
			kit.box(Vector3(side * 0.11, hip * 0.5, -0.42), Vector3(0.15, hip, 0.16), white, SUIT)
			kit.box(Vector3(side * 0.11, 0.05, -0.48), Vector3(0.15, 0.1, 0.28), DARK, PLAIN)
		else:
			kit.box(Vector3(side * 0.11, 0.5, 0), Vector3(0.17, 0.84, 0.2), white, SUIT)
			kit.box(Vector3(side * 0.11, 0.05, -0.04), Vector3(0.16, 0.1, 0.3), DARK, PLAIN)
	kit.limb = Vector3.ZERO
	var lean := Basis(Vector3.RIGHT, -0.28) if pose == Pose.WORK else Basis.IDENTITY
	var chest := Vector3(0, hip, 0)
	kit.box(chest + lean * Vector3(0, 0.12, 0), Vector3(0.38, 0.22, 0.24), DARK, PLAIN, lean)
	kit.box(chest + lean * Vector3(0, 0.38, 0), Vector3(0.46, 0.36, 0.27), white, SUIT, lean, 0.05)
	var neck := chest + lean * Vector3(0, 0.6, 0)
	kit.box(neck + lean * Vector3(0, 0.17, 0), Vector3(0.21, 0.26, 0.24), SKIN, PLAIN, lean, 0.05)
	kit.box(neck + lean * Vector3(0, 0.27, 0.02), Vector3(0.24, 0.12, 0.27), DARK, PLAIN, lean, 0.03)
	for side: float in [-1.0, 1.0]:
		var shoulder := chest + lean * Vector3(side * 0.29, 0.52, 0)
		var elbow := shoulder + Vector3(side * 0.04, -0.3, 0.02)
		var hand := elbow + Vector3(0, -0.26, -0.08)
		match pose:
			Pose.WORK:
				elbow = shoulder + Vector3(0, -0.2, -0.24)
				hand = elbow + Vector3(-side * 0.08, 0.02, -0.3)
			Pose.CHEER:
				elbow = shoulder + Vector3(side * 0.12, 0.27, -0.03)
				hand = elbow + Vector3(side * 0.03, 0.3, -0.05)
			Pose.CAMERA:
				elbow = shoulder + Vector3(side * 0.02, -0.24, -0.18)
				hand = elbow + Vector3(-side * 0.12, 0.3, -0.2)
			Pose.SIT:
				elbow = shoulder + Vector3(side * 0.02, -0.26, -0.12)
				hand = elbow + Vector3(-side * 0.1, -0.06, -0.26)
		kit.limb = Vector3(-side, shoulder.y, 0.7) if pose == Pose.WALK else Vector3.ZERO
		kit.bar(shoulder + Vector3.UP * 0.04, elbow, 0.13, white, SUIT)
		kit.bar(elbow, hand, 0.11, white, SUIT)
		kit.box(hand, Vector3(0.1, 0.1, 0.1), DARK, PLAIN)
	kit.limb = Vector3.ZERO
	if pose == Pose.CAMERA:
		kit.box(neck + Vector3(0.1, 0.17, -0.3), Vector3(0.2, 0.24, 0.5), DARK, PLAIN)
		kit.tube(neck + Vector3(0.1, 0.17, -0.55), neck + Vector3(0.1, 0.17, -0.7), 0.1, 8, Color("55606e"), PLAIN)
		kit.box(neck + Vector3(0.1, 0.33, -0.42), Vector3(0.08, 0.05, 0.05), Color("ff4030"), PlaceKit.glow(2.0))
	if pose == Pose.STAND:
		# Something to read.
		kit.box(chest + Vector3(0, 0.3, -0.2), Vector3(0.24, 0.18, 0.03), Color("9ad0ff"), PlaceKit.glow(1.2))
	_meshes[pose] = kit.live_mesh()
	return _meshes[pose]


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	return _paint


static func _turned(way: Vector3) -> Basis:
	way.y = 0.0
	return Basis.looking_at(way.normalized() if way.length() > 0.01 else Vector3.FORWARD, Vector3.UP)


## Somebody who stays where they are.
func add(pose: Pose, at: Vector3, way: Vector3, color: Color, size := 1.0) -> void:
	_put(pose, Transform3D(_turned(way).scaled(Vector3.ONE * size * tall), at), color, Color(0, 0, 0, 1.0 if pose == Pose.CHEER else 0.0))


## Somebody who walks there and back, all the time. `start` is where on the way, 0 to 1.
func walk(from: Vector3, till: Vector3, color: Color, speed := 1.3, start := 0.0) -> void:
	_put(Pose.WALK, Transform3D(_turned(till - from).scaled(Vector3.ONE * tall), from), color, Color(from.distance_to(till) / tall, speed, start, 0.0))


## A crew round something: some at work, some talking about it.
func stand_round(middle: Vector3, count: int, color: Color, near: float, far: float, salt := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + salt
	for i in count:
		var turn := TAU * (i + rng.randf_range(0.1, 0.9)) / count
		var spot := middle + Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(near, far)
		add([Pose.STAND, Pose.WORK, Pose.STAND][i % 3], spot, (middle - spot).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)), color, rng.randf_range(0.94, 1.06))


func _put(pose: Pose, at: Transform3D, color: Color, how: Color) -> void:
	if not _groups.has(pose):
		_groups[pose] = [[], [], []]
	_groups[pose][0].append(at)
	_groups[pose][1].append(color)
	_groups[pose][2].append(how)


## A crowd: the same people as in the stands beside the road, some with a light in the hand and
## some with a camera going off. Each looks along -z of their seat. `wild` is how high they jump.
func crowd(seats: Array[Transform3D], wild := 0.4) -> void:
	if seats.is_empty():
		return
	var life := Life.new()
	add_child(life)
	life.add_people(seats)
	for node: MultiMeshInstance3D in life.get_children():
		var look: ShaderMaterial = node.multimesh.mesh.surface_get_material(0)
		look.set_shader_parameter("bob", wild)
		look.set_shader_parameter("bob_speed", 6.0)
		look.set_shader_parameter("glow", 0.6)


## Draws everybody who was added.
func finish() -> void:
	for pose: Pose in _groups:
		many(self, person(pose), _groups[pose][0], _groups[pose][1], _groups[pose][2], true)
	_groups.clear()


## Many of one mesh that place_alive.gdshader moves. `how` is what it says about INSTANCE_CUSTOM.
static func many(parent: Node3D, mesh: ArrayMesh, spots: Array, colors: Array, how: Array, shadow := false) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = spots.size()
	var box := AABB((spots[0] as Transform3D).origin, Vector3.ZERO)
	for i in spots.size():
		var at: Transform3D = spots[i]
		var far: float = how[i].r
		multi.set_instance_transform(i, at)
		multi.set_instance_color(i, colors[i])
		multi.set_instance_custom_data(i, how[i])
		box = box.expand(at.origin).expand(at * Vector3(0, 0, -far))
	var made := MultiMeshInstance3D.new()
	made.multimesh = multi
	made.material_override = paint()
	made.custom_aabb = box.grow(4.0)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made
