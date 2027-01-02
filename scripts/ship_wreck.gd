class_name ShipWreck
extends Node3D
## The ship blowing up. It breaks into its real parts, which become physics
## bodies: they keep the ship's speed, tumble, and bounce off the road and walls.
## There are eight ways it can go. Each is one function below.

## Every bang, including the later ones. size is about 1 for a full explosion.
signal blast(size: float)

const ROAD_BEHIND := 60.0
const ROAD_AHEAD := 560.0
const ROAD_STEP := 4.0
## Around somebody else's wreck, which is soon out of sight.
const SHORT_BEHIND := 24.0
const SHORT_AHEAD := 260.0
const SHORT_STEP := 8.0
const WALL_HEIGHT := 9.0
## At these speeds normal gravity would look like slow motion.
const GRAVITY_SCALE := 3.0
const ROAD_LAYER := 1
const PIECE_LAYER := 2
const TUNNEL_ROOF := 11.0
## Share of a tumbling section's spin that throws its parts when it breaks.
## All of it would fling the nose out of sight.
const SPIN_KEPT := 0.35
const PATTERNS: Array[String] = ["burst", "snap", "cartwheel", "barrel_roll", "tail_blast", "sky_high", "chain", "eject"]

## The patterns still to come. Each is used once before any repeats.
static var _bag: Array[String] = []
## The graphics card forgets how to draw a kind of material when the last one
## goes, and stalls when the next comes along. These are never let go.
static var _kept: Array[Material] = [_glow(Color.WHITE), _hot_metal()]

var pattern := ""
var _layout: TrackLayout
var _start_s := 0.0
var _speed := Vector3.ZERO
## How much of the ship's speed its parts keep, and its fire.
var keeps := Vector2(0.85, 0.6)
var _ship: Transform3D
var _middle := Vector3.ZERO
var _material: Material
var _time := 0.0
## What still has to happen: [seconds, what to do].
var _later: Array = []
## The ship's parts by what they are. Hull parts run front to back.
var _hull: Array = []
var _wings: Array = []
var _pods: Array = []
var _cockpit: Array = []
## Which way lopsided patterns go, 1 or -1.
var _side := 1.0


## `body` is the ship's mesh where it was destroyed, `parts` the pieces it breaks
## into (from ShipParts) and `speed` its velocity in the world. Not `watched` if it
## isn't the one the camera follows.
func explode(body: MeshInstance3D, parts: Array[Dictionary], layout: TrackLayout, s: float, speed: Vector3, chosen := "", watched := true) -> void:
	_layout = layout
	_start_s = s
	_speed = speed
	_ship = body.global_transform.orthonormalized()
	_middle = body.mesh.get_aabb().get_center() * Ship.SIZE
	_material = body.get_active_material(0)
	_side = 1.0 if randf() < 0.5 else -1.0
	for part in parts:
		if part.kind == "hull":
			_hull.append(part)
		elif part.kind == "wing":
			_wings.append(part)
		elif part.kind != "engine" and absf(part.centre.x) < 0.5:
			_cockpit.append(part)
		else:
			_pods.append(part)
	_build_road(layout, s, watched)
	pattern = chosen if chosen else _next_pattern(layout.piece_at(s))
	call("_" + pattern)


func _physics_process(delta: float) -> void:
	_time += delta
	while not _later.is_empty() and _time >= _later[0][0]:
		_later.pop_front()[1].call()


static func _next_pattern(place: Dictionary) -> String:
	if _bag.is_empty():
		_bag = PATTERNS.duplicate()
		_bag.shuffle()
	# Nothing can be thrown sky high under a roof or upside down.
	var closed_in: bool = place.get("tunnel", false) or place.get("type", "") in ["loop", "corkscrew"]
	for i in range(_bag.size() - 1, -1, -1):
		if not (closed_in and _bag[i] == "sky_high"):
			return _bag.pop_at(i)
	return "burst"


# --- The patterns ---

## Everything bursts outward at once.
func _burst() -> void:
	_blast(_ship * _middle, 1.0)
	for chunk in _start(_singles(_all())):
		_fling(chunk, 1.0)


## Breaks its back. The front flips away and the rear skids on, then blows.
func _snap() -> void:
	var half := (_hull.size() + 1) / 2
	var chunks := _start([_hull.slice(0, half), _hull.slice(half) + _cockpit] + _singles(_wings + _pods))
	_blast(_ship * _middle, 0.7)
	_push(chunks[0], Vector3(_side * 5.0, 19.0, 10.0), Vector3(6.0, 0.0, _side * 1.5))
	_push(chunks[1], Vector3(-_side * 4.0, 5.0, -12.0), Vector3(0.0, _side * 4.0, 0.0))
	_burn(chunks[1])
	for chunk in chunks.slice(2):
		_fling(chunk, 0.9)
	_after(0.65, _blow_up.bind(chunks[1], 0.9))


## Loses its wings and flips nose over tail down the road before it blows. Nose
## up, as a nose that dug in would stop it dead behind the camera.
func _cartwheel() -> void:
	var chunks := _start([_hull + _cockpit] + _singles(_wings + _pods))
	_blast(_ship * _middle, 0.45)
	_push(chunks[0], Vector3(0.0, 23.0, 6.0), Vector3(8.5, 0.0, _side * 0.8))
	_burn(chunks[0])
	for chunk in chunks.slice(1):
		_fling(chunk, 1.0)
	_after(0.95, _blow_up.bind(chunks[0], 1.1))


## One wing tears off, it rolls over and over, loses the other, then blows.
func _barrel_roll() -> void:
	var first := _wings.filter(func(part: Dictionary) -> bool: return part.centre.x * _side > 0.0)
	var rest := _all().filter(func(part: Dictionary) -> bool: return part not in first)
	var chunks := _start([rest] + _singles(first))
	_blast(chunks[-1].body.global_position, 0.4)
	_push(chunks[0], Vector3(-_side * 3.0, 13.0, 0.0), Vector3(0.0, 0.0, _side * 11.0))
	_burn(chunks[0])
	for chunk in chunks.slice(1):
		_fling(chunk, 1.2)
	_after(0.35, func() -> void:
		var others := _wings.filter(func(part: Dictionary) -> bool: return part not in first)
		var pieces := _break(chunks[0], [_without(chunks[0].parts, others)] + _singles(others))
		_blast(pieces[-1].body.global_position, 0.35)
		_burn(pieces[0])
		for piece in pieces.slice(1):
			_fling(piece, 0.8)
		_after(0.4, _blow_up.bind(pieces[0], 1.0)))


## The engines go first. The pods rocket off and the front is shot up the road.
func _tail_blast() -> void:
	var chunks := _start([_without(_all(), [_hull[-1]] + _pods), [_hull[-1]]] + _singles(_pods))
	_blast(chunks[1].body.global_position, 0.9)
	_push(chunks[0], Vector3(0.0, 9.0, 26.0), Vector3(1.5, _side * 5.0, 0.0))
	_push(chunks[1], Vector3(0.0, 9.0, -45.0), Vector3(9.0, 0.0, 0.0))
	for chunk in chunks.slice(2):
		var out := signf(chunk.centre.x)
		_push(chunk, Vector3(out * 9.0, 15.0, 48.0), Vector3(0.0, 0.0, out * 14.0))
		_burn(chunk)
	_after(0.75, _blow_up.bind(chunks[0], 0.8))


## One big blast from below throws the parts high, and they rain back down.
func _sky_high() -> void:
	_blast(_ship * _middle, 1.35)
	for chunk in _start(_singles(_all())):
		var kick := _kick(chunk)
		var out: Vector3 = (chunk.centre - _middle) / Ship.SIZE * Vector3(2.5, 0.0, 0.0)
		_push(chunk, Vector3(out.x, 22.0 + kick * 1.1, 0.0), Vector3(kick * 0.3, 0.0, -out.x * 0.8))
		_burn(chunk)


## Small blasts run from nose to tail, taking it apart section by section.
func _chain() -> void:
	_chain_step(_start([_all()])[0], 0)


func _chain_step(chunk: Dictionary, step: int) -> void:
	if step >= _hull.size() - 1:
		_blow_up(chunk, 1.0)
		return
	var gone: Array = [_hull[step]]
	# The wings and cockpit go with the section they sit on.
	if step == _hull.size() - 2:
		gone += _wings + _cockpit
	var pieces := _break(chunk, [_without(chunk.parts, gone)] + _singles(gone))
	_blast(pieces[1].body.global_position, 0.4)
	_burn(pieces[0])
	for i in range(1, pieces.size()):
		_push(pieces[i], Vector3((_side if step % 2 else -_side) * 12.0 if i == 1 else signf(pieces[i].centre.x) * 14.0, 13.0, 0.0), Vector3(5.0, 0.0, 3.0))
	_after(0.13, _chain_step.bind(pieces[0], step + 1))


## The cockpit shoots clear while everything else scatters low along the road.
func _eject() -> void:
	_blast(_ship * _middle, 0.8)
	for chunk in _start([_cockpit] + _singles(_hull + _wings + _pods)):
		if chunk.parts == _cockpit:
			var closed_in: bool = _layout.piece_at(_start_s).get("tunnel", false)
			_push(chunk, Vector3(0.0, 18.0 if closed_in else 44.0, 6.0), Vector3(1.5, 0.0, 0.0))
			_burn(chunk)
			continue
		var from_middle: Vector3 = (chunk.centre - _middle) / Ship.SIZE
		_push(chunk, Vector3(from_middle.x * 9.0 + _side * from_middle.z * 1.5, 2.5, -from_middle.z * 6.0), Vector3(0.0, _side * 7.0, 0.0))
		_sparks(chunk)


# --- What the patterns are built from ---

func _all() -> Array:
	return _hull + _wings + _pods + _cockpit


static func _singles(parts: Array) -> Array:
	return parts.map(func(part: Dictionary) -> Array: return [part])


static func _without(parts: Array, gone: Array) -> Array:
	return parts.filter(func(part: Dictionary) -> bool: return part not in gone)


## Runs something this many seconds from now.
func _after(seconds: float, what: Callable) -> void:
	_later.append([_time + seconds, what])
	_later.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## Turns groups of parts into physics bodies where the ship was. Parts in the
## same group stay joined.
func _start(groups: Array) -> Array[Dictionary]:
	var chunks: Array[Dictionary] = []
	for group in groups:
		if not group.is_empty():
			var chunk := _make_chunk(group, _ship)
			chunk.body.linear_velocity = _speed * keeps.x
			chunks.append(chunk)
	return chunks


## Breaks a chunk into smaller ones, which carry on moving as it was.
func _break(chunk: Dictionary, groups: Array) -> Array[Dictionary]:
	var old: RigidBody3D = chunk.body
	var ship := old.global_transform * Transform3D(Basis.IDENTITY, -chunk.centre)
	var chunks: Array[Dictionary] = []
	for group in groups:
		if group.is_empty():
			continue
		var piece := _make_chunk(group, ship)
		var arm: Vector3 = piece.body.global_position - old.global_position
		piece.body.linear_velocity = old.linear_velocity + old.angular_velocity.cross(arm) * SPIN_KEPT
		piece.body.angular_velocity = old.angular_velocity * 0.5
		chunks.append(piece)
	old.queue_free()
	old.hide()
	return chunks


## Breaks a chunk into its single parts with a bang.
func _blow_up(chunk: Dictionary, size: float) -> void:
	_blast(chunk.body.global_position, size)
	for piece in _break(chunk, _singles(chunk.parts)):
		_fling(piece, size * 0.9)


## Adds speed and spin. x is right, y is up from the road and z is ahead.
func _push(chunk: Dictionary, speed: Vector3, spin: Vector3) -> void:
	var road := _road_here()
	var turned := Basis(road.x, road.y, -road.z)
	chunk.body.linear_velocity += turned * speed
	chunk.body.angular_velocity += road * spin


## Throws a part the way it points from the ship's middle: wings out to the
## sides, nose ahead, engines back, cockpit up.
func _fling(chunk: Dictionary, power: float) -> void:
	var from_middle: Vector3 = chunk.centre - _middle
	var outward: Vector3 = (chunk.body.global_basis * (from_middle * Vector3(2.0, 2.0, 0.6))).normalized()
	var up := _road_here().y
	var kick := _kick(chunk) * power
	chunk.body.linear_velocity += outward * kick + up * kick * 0.7
	chunk.body.angular_velocity += up.cross(outward).normalized() * kick * 0.35
	if _kick(chunk) > 15.0:
		_burn(chunk)


## Small parts are light, so they fly further.
static func _kick(chunk: Dictionary) -> float:
	return clampf(26.0 - chunk.parts[0].size.length() / Ship.SIZE * 2.0, 9.0, 24.0)


## Which way the road runs where the wreck has got to by now.
func _road_here() -> Basis:
	return _layout.frame_at(_start_s + _speed.length() * 0.8 * _time).basis


func _burn(chunk: Dictionary) -> void:
	chunk.body.add_child(_particles(Color(1.0, 0.45, 0.1), 40, 0.5, 0.35, 0.8, 3.0, false))


func _sparks(chunk: Dictionary) -> void:
	chunk.body.add_child(_particles(Color(1.0, 0.8, 0.4), 40, 0.35, 0.15, 4.0, 14.0, false))


func _blast(at: Vector3, size: float) -> void:
	_fireball(at, _speed * keeps.y, size)
	blast.emit(size)


## One physics body made of one or more parts. `ship` is where the whole ship
## would be.
func _make_chunk(parts: Array, ship: Transform3D) -> Dictionary:
	var centre := Vector3.ZERO
	for part in parts:
		centre += part.centre / parts.size()
	var body := RigidBody3D.new()
	body.collision_layer = PIECE_LAYER
	body.collision_mask = ROAD_LAYER | Scenery.LAYER
	body.continuous_cd = true
	body.gravity_scale = GRAVITY_SCALE
	if _layout and _layout.lap().drum:
		# Inside a drum, down is away from its middle.
		body.gravity_scale = 0.0
		body.constant_force = _layout.lap().up_at(ship.origin) * -9.8 * GRAVITY_SCALE * body.mass
	body.linear_damp = 0.35
	body.angular_damp = 0.5
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.35
	body.physics_material_override.friction = 0.6
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = Vector3.ZERO
	for part in parts:
		var look := MeshInstance3D.new()
		look.mesh = _part_mesh(part)
		look.position = part.centre - centre
		# Its logos stay where they were on the whole ship.
		for i in 3:
			var row := Vector4(0.0, 0.0, 0.0, part.centre[i] / Ship.SIZE)
			row[i] = 1.0 / Ship.SIZE
			look.set_instance_shader_parameter(["piece_x", "piece_y", "piece_z"][i], row)
		var hull := ConvexPolygonShape3D.new()
		hull.points = part.points
		var shape := CollisionShape3D.new()
		shape.shape = hull
		shape.position = look.position
		body.add_child(look)
		body.add_child(shape)
	add_child(body)
	body.global_transform = ship * Transform3D(Basis.IDENTITY, centre)
	body.reset_physics_interpolation()
	return {body = body, parts = parts, centre = centre}


func _part_mesh(part: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in part.surfaces:
		if surface.points.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surface.points
		arrays[Mesh.ARRAY_NORMAL] = surface.normals
		arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	if mesh.get_surface_count() > 1:
		mesh.surface_set_material(1, _hot_metal())
	return mesh


## Where the ship snapped, still glowing.
static func _hot_metal() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.06, 0.06)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = Color(1.0, 0.35, 0.08)
	material.emission_energy_multiplier = 1.2
	return material


## The race itself needs no collision, so the nearby road is only made solid now.
func _build_road(layout: TrackLayout, s: float, watched: bool) -> void:
	var faces := PackedVector3Array()
	var profile := [Vector2(-Track.ROAD_HALF_WIDTH, WALL_HEIGHT), Vector2(-Track.ROAD_HALF_WIDTH, 0.0),
			Vector2(Track.ROAD_HALF_WIDTH, 0.0), Vector2(Track.ROAD_HALF_WIDTH, WALL_HEIGHT)]
	var from := s - (ROAD_BEHIND if watched else SHORT_BEHIND)
	var end := s + (ROAD_AHEAD if watched else SHORT_AHEAD)
	while from < end:
		var to := from + (ROAD_STEP if watched else SHORT_STEP)
		if layout.gap_at(from) != Vector2.ZERO:
			from = to
			continue
		for i in 3:
			# No walls where there are none to see: open edges, and between two paths.
			if i != 1 and (layout.open_at(from) or layout.seam_at(from, i - 1.0) < Track.ROAD_HALF_WIDTH):
				continue
			var inner: Vector2 = profile[i]
			var outer: Vector2 = profile[i + 1]
			if i != 1 and layout.flat_through(from, i - 1.0):
				# Another road crosses here on the same ground: its surface carries on
				# from this edge, where a wall would be.
				inner = Vector2((i - 1.0) * Track.ROAD_HALF_WIDTH, 0.0)
				outer = Vector2((i - 1.0) * (Track.ROAD_HALF_WIDTH + 60.0), 0.0)
			var strip := layout.strip_at(from, i - 1.0) if i != 1 else Vector4.ZERO
			if strip.x > 0.0:
				# The strip carries on from this edge. The wall round it is solid by itself.
				inner = Vector2((i - 1.0) * Track.ROAD_HALF_WIDTH, 0.0)
				outer = Vector2((i - 1.0) * strip.x, Venue.rise_at(strip.y, strip.x).x)
			var a := layout.point(from, inner.x, inner.y)
			var b := layout.point(from, outer.x, outer.y)
			var c := layout.point(to, inner.x, inner.y)
			var d := layout.point(to, outer.x, outer.y)
			faces.append_array([a, b, c, b, d, c])
		if layout.piece_at(from).get("tunnel", false):
			var roof := TUNNEL_ROOF if not layout.big_at(from) else 32.0
			var a := layout.point(from, -Track.ROAD_HALF_WIDTH, roof)
			var b := layout.point(from, Track.ROAD_HALF_WIDTH, roof)
			var c := layout.point(to, -Track.ROAD_HALF_WIDTH, roof)
			var d := layout.point(to, Track.ROAD_HALF_WIDTH, roof)
			faces.append_array([a, b, c, b, d, c])
		from = to
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = concave
	var road := StaticBody3D.new()
	road.collision_layer = ROAD_LAYER
	road.collision_mask = 0
	road.add_child(shape)
	add_child(road)


func _fireball(at: Vector3, drift: Vector3, size: float) -> void:
	for layer in [[Color(1.0, 0.95, 0.7), 3.8, 0.25], [Color(1.0, 0.5, 0.12), 6.8, 0.5]]:
		var ball := SphereMesh.new()
		ball.radial_segments = 10
		ball.rings = 5
		ball.material = _glow(layer[0])
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
		node.global_position = at
		node.scale = Vector3.ONE * 1.5 * size
		var tween := node.create_tween().set_parallel()
		tween.tween_property(node, "scale", Vector3.ONE * layer[1] * 2.0 * size, layer[2]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "global_position", at + drift * layer[2], layer[2])
		tween.tween_property(ball.material, "albedo_color:a", 0.0, layer[2])
		tween.chain().tween_callback(node.queue_free)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 12.0 * size
	light.omni_range = 70.0
	add_child(light)
	light.global_position = at
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.7)
	var up := _layout.lap().up_at(at) if _layout else Vector3.UP
	for burst in [_particles(Color(1.0, 0.75, 0.3), int(140 * size), 1.1, 0.28, 25.0, 75.0, true), Smoke.make("blast", size)]:
		add_child(burst)
		burst.global_position = at
		burst.gravity = up * burst.gravity.y


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


## Little cubes that fly out and shrink. Used for sparks and fire trails, and for smoke on Low.
static func _particles(color: Color, amount: int, life: float, size: float, slow: float, fast: float, once: bool, shape: Mesh = null) -> CPUParticles3D:
	if shape == null:
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * size
		cube.material = _glow(color)
		shape = cube
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var particles := CPUParticles3D.new()
	particles.mesh = shape
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = once
	particles.explosiveness = 0.95 if once else 0.0
	particles.local_coords = false
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3(0.0, -12.0, 0.0) if once else Vector3.ZERO
	particles.initial_velocity_min = slow
	particles.initial_velocity_max = fast
	particles.scale_amount_curve = shrink
	particles.emitting = true
	return particles
