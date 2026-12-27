class_name GarageBumps
extends StaticBody3D
## What the camera of a garage can bump into: everything that stands around the ship, in its real
## shape. GarageLook asks here before it moves the camera by hand, so that it never ends up in a
## wall, a crane or a person. It is made one mesh a frame, as the big ones take a moment.

## Nothing else looks at this layer.
const LAYER := 1 << 19
## How much room the camera needs all around it (m).
const ROOM := 0.55
## The size of a person: half how wide they are, and how high.
const PERSON := Vector2(0.4, 1.9)

## Whether everything is in here.
var is_whole := false
var _ball := SphereShape3D.new()
var _ask := PhysicsShapeQueryParameters3D.new()


## Everything under `place` within `reach` meters of `middle`, but for what is under `without`.
static func of(place: Node3D, middle: Vector3, reach: float, without: Array[Node]) -> GarageBumps:
	var made := GarageBumps.new()
	made.collision_layer = LAYER
	made.collision_mask = 0
	place.add_child(made)
	made._ball.radius = ROOM
	made._ask.shape = made._ball
	made._ask.collision_mask = LAYER
	made._gather(place, place.to_global(middle), reach, without)
	return made


func _gather(place: Node3D, middle: Vector3, reach: float, without: Array[Node]) -> void:
	for node: Node in place.find_children("*", "GeometryInstance3D", true, false):
		if not is_instance_valid(node) or without.any(func(other: Node) -> bool: return other == node or other.is_ancestor_of(node)):
			continue
		if node is MultiMeshInstance3D:
			_add_people(node as MultiMeshInstance3D, middle, reach)
			continue
		var one := node as MeshInstance3D
		if one == null or one.mesh == null or not one.is_visible_in_tree() or not _is_solid(one):
			continue
		var box := one.global_transform * one.get_aabb()
		if middle.clamp(box.position, box.end).distance_to(middle) > reach:
			continue
		var shape := one.mesh.create_trimesh_shape()
		if shape == null:
			continue
		shape.backface_collision = true
		var here := CollisionShape3D.new()
		here.shape = shape
		add_child(here)
		here.global_transform = one.global_transform
		await get_tree().process_frame
		if not is_inside_tree():
			return
	is_whole = true


## Light in the air, pictures and glows are not.
static func _is_solid(one: MeshInstance3D) -> bool:
	var paint: Material = one.material_override if one.material_override else one.get_active_material(0)
	var plain := paint as BaseMaterial3D
	if plain:
		return plain.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and plain.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
	var drawn := paint as ShaderMaterial
	return drawn == null or not "blend_add" in drawn.shader.code


func _add_people(many: MultiMeshInstance3D, middle: Vector3, reach: float) -> void:
	var crowd := many.multimesh
	if crowd == null or crowd.mesh == null or absf(crowd.mesh.get_aabb().size.y - PERSON.y) > 0.8:
		return
	var body := CapsuleShape3D.new()
	body.radius = PERSON.x
	body.height = PERSON.y
	for i in crowd.instance_count:
		var at := many.global_transform * crowd.get_instance_transform(i).origin
		if at.distance_to(middle) < reach:
			var here := CollisionShape3D.new()
			here.shape = body
			add_child(here)
			here.global_position = at + Vector3.UP * PERSON.y * 0.5


## Whether the camera can go straight from one place to another, both in the world.
func is_free(from: Vector3, till: Vector3) -> bool:
	# From inside of something every way out is a good one.
	if is_inside(from):
		return true
	_ask.transform.origin = from
	_ask.motion = till - from
	return get_world_3d().direct_space_state.cast_motion(_ask)[0] >= 1.0 and not is_inside(till)


## Whether the camera would touch something there.
func is_inside(at: Vector3) -> bool:
	_ask.transform.origin = at
	_ask.motion = Vector3.ZERO
	return not get_world_3d().direct_space_state.intersect_shape(_ask, 1).is_empty()


## Whether anything of what is around `at` can be seen from `eye`: thin things may stand between.
func can_see(eye: Vector3, at: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var side := (at - eye).cross(Vector3.UP).normalized() * 2.4
	for by: float in [0.0, -1.0, 1.0]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + side * by, LAYER)).is_empty():
			return true
	return false
