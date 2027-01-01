class_name GarageShip
extends Node3D
## A ship on a stand, for any 3D place: one of the ready-made ones or one made of parts. It can
## be turned and tilted by hand, spin by itself, show what the last race did to it, and hold one
## slot's part up over its place while the player thinks about it. Where this node is, is the
## foot of the stand. Whatever should turn along with the ship goes under `table`.

## How big ships are drawn here: as big as on the track (Ship.SIZE), so that people and tools
## next to them have the right size.
const SIZE := 0.6
## All views of a ship were made for one drawn at 0.8, and come this much closer. See nearer().
const NEARER := SIZE / 0.8
## By hand and by itself, as the garage always did it.
const TURN_SPEED := 0.5
const REST := 4.0
## Share of its turning that a ship loses each second after it was let go.
const GLIDES := 8.0
const SPIN_UP := 5.0
const MOST_TILT := 1.1
const MOST_GLIDE := 4.0
## Between these tilts what it stands on and what hangs over it get out of its way, if they can.
const SINKS := [0.03, 0.3]
## Cheap parts come in whatever color they had. That lasts until the ship is painted.
const OLD_PAINT: Array[Array] = [
	["a7a294", "7d786b", "26251f", "c4682c", "5fb7c0", "ffd27a", "7d7a70", "ffffff"],
	["6f7f86", "556269", "202428", "d8d2c0", "5fb7c0", "ffd27a", "7d828c", "ffffff"],
	["8c5a3c", "6a4430", "241d1a", "a7a294", "5fb7c0", "ffd27a", "85796c", "ffffff"],
	["7c8a68", "5c684e", "22251f", "d0c69a", "5fb7c0", "ffd27a", "7d828c", "ffffff"],
	["b8b4a8", "8a867c", "26272d", "3f6f9a", "5fb7c0", "ffd27a", "7d828c", "ffffff"],
]
## How far a part that is being thought about is held off the ship, in the ship's own size.
const HELD := {"nose": Vector3(0, 0.75, -0.6), "body": Vector3(0, 0.95, 0), "cockpit": Vector3(0, 1.4, 0), "engine": Vector3(0, 0.95, 0.4), "mount": Vector3(0, 0.95, 0.4), "wings": Vector3(0, 1.05, 0), "extra": Vector3(0, 1.05, 0)}
## Engines and what holds them are lifted together.
const TOGETHER := {"engine": ["engine", "mount"], "mount": ["engine", "mount"]}
## Shapes kept for ships seen before, at most.
const MOST_KEPT := 400

static var _kept := {}
static var _lock := Mutex.new()
static var _soot: ImageTexture
static var _rim: ShaderMaterial
static var _grime: StandardMaterial3D
## By the mesh's number: what a line of sight can meet, and which colors there are on it.
static var _solids := {}
static var _toned := {}
static var _mark: ShaderMaterial


## Whether it is still a ship put together in a corner, each part in its own color.
var homemade := false
## How high the top of the stand is (m).
var high := 1.3:
	set(value):
		high = value
		_place()
## How far it hums up and down on its stand (m).
var hum := 0.0
## Which way the stand is turned (radians). GarageLook sets this as the camera travels.
var heading := 0.0:
	set(value):
		heading = value
		_place()
## Whether it turns by itself when nobody touches it.
var spins := false
## Whether it doesn't spin for now, as somebody is on their way round it.
var waits := false
## The line it tilts round, in this node's space: across the view of whoever looks.
var tilt_round := Vector3.RIGHT
var choice := {}
## Where each slot's part is, in the ship's own space, for cameras: see spot().
var spots := {}
## Holds the ship and turns with it. A stand's own shape goes in here.
var table := Node3D.new()
## The part of the stand that sinks while it is tilted, or null: how far that goes down, and
## how high the lowest point of the ship is then (m).
var props: Node3D
var props_down := 0.0
var props_gone := 0.0
## How high it may reach when it is tilted (m).
var roof := INF
## How far everything is out of its way, 0 to 1.
var room := 0.0
## The ship itself.
var body := Node3D.new()
## The slot whose part is held up, or "", and how much of its way up it is: 0 is on the ship.
var held_slot := ""
var lift := 0.0:
	set(value):
		lift = value
		_held.position = _way_up(held_slot) * lift
## The paint that is on it, one for all of it or one for each part.
var paints: Array[ShaderMaterial] = []
var _held := Node3D.new()
## What the held part hangs in, see slings(), and which part that was worked out for.
var _slings: Array[Dictionary] = []
var _slings_of := []
var _rest := Node3D.new()
var _marks := Node3D.new()
## Set while it is painted by hand. A ready-made ship then has its parts apart, so that each can be hit.
var painting := false
## The edges of one part of a ready-made ship.
var _lit := MeshInstance3D.new()
var _flames: Array[MeshInstance3D] = []
var _skins: Array[Array] = []
var _shape_shown := ""
var _slots := {}
var _low := 0.0
var _up := 0.0
var _boxes: Array[AABB] = []
var _yaw := 0.0
var _tilt := 0.0
var _spin := 0.0
## How fast it turns on after it was let go.
var _glide := 0.0
var _wait := 0.0
## How fast it swings back at most (radians a second), see settle().
var swings_back := 1000.0
var _back := false
var _harm := Vector2.ZERO


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(table)
	table.add_child(body)
	body.scale = Vector3.ONE * SIZE
	_lit.material_override = _mark_paint()
	for node: Node3D in [_rest, _held, _marks, _lit]:
		body.add_child(node)


# --- Which ship ---

static func is_ready_made(ship: Dictionary) -> bool:
	return Fleet.has(ship.get("ship", ""))


## Shows a ship as ShipBuild.choice_of() describes it. With `slot`, that slot's part is held up
## over its place, see `lift`.
func show_ship(ship: Dictionary, slot := "") -> void:
	choice = ship.duplicate()
	var shape := _name_of(ship, slot) + (" by part" if is_ready_made(ship) and (painting or ShipPaint.is_by_part(ship)) else "")
	if shape != _shape_shown:
		_shape_shown = shape
		held_slot = slot
		_build()
		_show_marks()
	_paint_all()
	burn(0.0, 0.16)
	lift = lift
	_place()


## How far a part is held off the ship, and which way.
func _way_up(slot: String) -> Vector3:
	return HELD.get(slot, Vector3.ZERO)


## The slots whose parts go up when this one's does. With a body it is the whole ship.
func _go_up(slot: String) -> Array:
	return ["body", "nose", "cockpit", "engine", "mount", "wings", "extra"] if slot == "body" else TOGETHER.get(slot, [slot])


static func _name_of(ship: Dictionary, slot: String) -> String:
	if is_ready_made(ship):
		return str(ship.ship)
	return "%s %s %s %s | %s" % [_fit_name(ship), ShipFit.extra_of(ship), ship.nose, ship.cockpit, slot]


## What decides where engines and wings go.
static func _fit_name(ship: Dictionary) -> String:
	return "%s %s %s %s" % [ship.mount, ship.wings, ship.engine, ship.body]


func _build() -> void:
	for node: Node3D in [_rest, _held]:
		for old in node.get_children():
			node.remove_child(old)
			old.queue_free()
	_slots.clear()
	_skins.clear()
	spots.clear()
	if is_ready_made(choice):
		_add("ship", ShipBuild._fleet_mesh(choice.ship, ShipGear.of(choice), painting or ShipPaint.is_by_part(choice)), Transform3D.IDENTITY)
		_skins.append([ShipBuild._arrays(Fleet.all()[choice.ship].file), Transform3D.IDENTITY])
	else:
		_build_parts()
	var boxes := {}
	_low = 0.0
	_boxes.clear()
	for slot: String in _slots:
		var whole := AABB()
		for piece: MeshInstance3D in _slots[slot]:
			var box := piece.transform * piece.get_aabb()
			_boxes.append(box)
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
		boxes[slot] = whole
		spots[slot] = whole.get_center()
		_low = minf(_low, whole.position.y)
	if spots.has("ship"):
		spots.body = spots.ship
		spots.cockpit = spots.ship + Vector3(0, (boxes.ship as AABB).size.y * 0.2, 0)
	elif not spots.has("mount"):
		spots.mount = spots.engine
	if not spots.has("extra"):
		# Where one would be, away from the wings, so that a click can tell them apart.
		spots.extra = spots.get("wings", spots.get("ship", Vector3.ZERO)) + Vector3(0, 1.1, 0.5)


func _build_parts() -> void:
	var seat := Transform3D(Basis.IDENTITY, ShipBuild.BODIES[choice.body].seat)
	for one: Array in [["nose", Transform3D.IDENTITY], ["body", Transform3D.IDENTITY], ["cockpit", seat]]:
		var file := "%s_%s" % [one[0], choice[one[0]]]
		_add(one[0], _cockpit(choice) if one[0] == "cockpit" else _nose(choice) if one[0] == "nose" else _body(choice), one[1])
		_skins.append([ShipBuild._arrays(ShipBuild.DIR + file + ".glb"), one[1]])
	for engine: Array in ShipBuild._engines(choice):
		var wide: float = engine[4] / ShipBuild.MODEL_RADIUS
		var long: float = engine[3] / ShipBuild.MODEL_LENGTH
		var at := Transform3D(Basis.from_scale(Vector3(wide, wide, long)), Vector3(engine[0], engine[1], engine[2] + engine[3] * 0.5))
		_add("engine", part("engine_" + str(choice.engine)), at)
		_skins.append([ShipBuild._arrays(ShipBuild.DIR + "engine_%s.glb" % choice.engine), at])
	var arms := _arms(choice)
	if arms:
		var up: float = ShipBuild.BODIES[choice.body].back if choice.mount == "on_its_back" else 0.0
		_add("mount", arms, Transform3D(Basis.IDENTITY, Vector3(0, up, 0)))
	_add("wings", _wings(choice), Transform3D.IDENTITY)
	var on_top := _extra(choice)
	if on_top:
		_add("extra", on_top, Transform3D.IDENTITY)


func _add(slot: String, mesh: Mesh, at: Transform3D) -> void:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.transform = at
	var up: bool = held_slot != "" and slot in _go_up(held_slot)
	if up and (held_slot != "body" or slot == "body"):
		made.material_overlay = _rim_paint()
	(_held if up else _rest).add_child(made)
	# Where this part is on the ship, for the logos on it.
	for i in 3:
		made.set_instance_shader_parameter(["piece_x", "piece_y", "piece_z"][i], Vector4(at.basis.x[i], at.basis.y[i], at.basis.z[i], at.origin[i]))
	if not _slots.has(slot):
		_slots[slot] = []
	_slots[slot].append(made)


## Colors and fire, which change without anything being built again.
func _paint_all() -> void:
	paints.clear()
	if _slots.has("ship"):
		var ship: Dictionary = Fleet.all()[choice.ship]
		var paint := ShipPaint.from_tones(ship.paint, choice) if ship.has("paint") else ShipPaint.from_picture(ShipBuild._pictures(ship.file), ship, choice)
		ShipLogos.dress(paint, choice)
		paints.append(paint)
		_slots.ship[0].set_surface_override_material(0, paint)
	else:
		var old: bool = homemade and choice.main == ""
		var by_part := ShipPaint.is_by_part(choice)
		var one: ShaderMaterial
		for slot: String in _slots:
			# Each part is a model of its own here, and so is its paint if it has its own.
			if one == null or old or by_part:
				var tones: Array = ShipPaint.PARTS_PAINT
				if old:
					var id := str(choice["engine" if slot == "mount" else slot])
					tones = OLD_PAINT[absi(hash(id + slot)) % OLD_PAINT.size()]
				one = ShipPaint.from_tones(tones, ShipPaint.on_part(choice, slot))
				if by_part:
					one.set_meta("part", slot)
				ShipLogos.dress(one, choice)
				paints.append(one)
			for piece: MeshInstance3D in _slots[slot]:
				piece.set_surface_override_material(0, one)
				# What is held up has its rim there.
				if piece.material_overlay == null or piece.material_overlay == _grime:

					piece.material_overlay = _grime_paint() if ShipTune.is_used(choice, slot) else null
	for flame in _flames:
		flame.queue_free()
	_flames = ShipBuild.flames(choice)
	var tail := Vector3.ZERO
	var main := 0
	for flame in _flames:
		# The small ones are the hull's, and the engines are somewhere else.
		var small := flame.has_meta("small")
		(_held if ("body" if small else "engine") in _go_up(held_slot) else _rest).add_child(flame)
		if not small:
			tail += flame.position
			main += 1
	if _slots.has("ship"):
		spots.engine = Vector3(0, tail.y / main, tail.z / main) if main else spots.ship


static func _rim_paint() -> ShaderMaterial:
	if _rim == null:
		_rim = ShaderMaterial.new()
		_rim.shader = preload("res://shaders/garage_rim.gdshader")
	return _rim


static func _mark_paint() -> ShaderMaterial:
	if _mark == null:
		_mark = _rim_paint().duplicate()
		_mark.set_shader_parameter("fill", 0.13)
	return _mark


## Used parts have lost their shine: a coat of dust over whatever color they are.
static func _grime_paint() -> StandardMaterial3D:
	if _grime == null:
		_grime = StandardMaterial3D.new()
		_grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_grime.albedo_color = Color(0.2, 0.165, 0.12, 0.5)
		_grime.roughness = 1.0
	return _grime


## How hard the engines burn (0 to 2), and how long their fire is.
func burn(power: float, long: float) -> void:
	for flame in _flames:
		ShipBuild.fire_up(flame, power)
		flame.scale.y = long


# --- Painting it by hand ---

## Moves its logos without painting anything again, while one of them is dragged.
func move_logos(ship: Dictionary) -> void:
	choice = ship.duplicate()
	for paint in paints:
		ShipLogos.move(paint, ship)


## What a line of sight meets first on the ship, as {slot, at, out}, both in the ship's own space,
## or {} if it goes past.
func hit(from: Vector3, way: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for slot: String in _slots:
		for piece: MeshInstance3D in _slots[slot]:
			var into := piece.global_transform.affine_inverse()
			var found := _solid(piece.mesh).intersect_ray(into * from, (into.basis * way).normalized())
			if found.is_empty():
				continue
			var at: Vector3 = piece.global_transform * (found.position as Vector3)
			if from.distance_to(at) < near:
				near = from.distance_to(at)
				var out: Vector3 = (piece.transform.basis.inverse().transposed() * (found.normal as Vector3)).normalized()
				best = {"slot": _part_of(slot, found.face_index), "at": piece.transform * (found.position as Vector3), "out": out}
	if best:
		# Seen from outside, whichever way round the triangle is.
		var seen := (body.global_basis.inverse() * way).normalized()
		if best.out.dot(seen) > 0.0:
			best.out = -best.out
	return best


## The same from a place in the ship's own space, as if no part was held up. With `only`, all other
## parts of a ship made of parts are looked through.
func hit_from(from: Vector3, way: Vector3, only := "") -> Dictionary:
	var best := {}
	var near := INF
	for slot: String in _slots:
		if only and slot != only and slot != "ship":
			continue
		for piece: MeshInstance3D in _slots[slot]:
			var into := piece.transform.affine_inverse()
			var found := _solid(piece.mesh).intersect_ray(into * from, (into.basis * way).normalized())
			if found.is_empty():
				continue
			var at: Vector3 = piece.transform * (found.position as Vector3)
			if from.distance_to(at) < near:
				near = from.distance_to(at)
				var out: Vector3 = (into.basis.transposed() * (found.normal as Vector3)).normalized()
				best = {"slot": _part_of(slot, found.face_index), "at": at, "out": out if out.dot(way) < 0.0 else -out}
	return best


## All of its parts for LogoSpots, which looks at them on another thread.
func solids() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for slot: String in _slots:
		for piece: MeshInstance3D in _slots[slot]:
			var arrays := piece.mesh.surface_get_arrays(0)
			var one := {"slot": slot, "slots": null, "solid": _solid(piece.mesh), "at": piece.transform, "into": piece.transform.affine_inverse(), "box": piece.transform * piece.get_aabb(), "uvs": arrays[Mesh.ARRAY_TEX_UV], "points": arrays[Mesh.ARRAY_VERTEX], "corners": arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array()}
			if slot == "ship" and painting:
				one.slots = Array(_told(choice)[1]).map(func(part: int) -> String: return ShipPaint.PARTS[part])
			all.append(one)
	return all


## The logos of this ship, set onto the parts it has now.
func settled() -> Array:
	var all: Array = choice.get("logos", [])
	if all:
		choice.logos = ShipLogos.settle(all, hit_from)
		move_logos(choice)
		return choice.logos
	return all


## The part a triangle belongs to. A ready-made ship is one piece, and ShipRows tells its parts apart.
func _part_of(slot: String, face: int) -> String:
	return ShipPaint.PARTS[_told(choice)[1][face]] if slot == "ship" and painting else slot


static func _told(ship: Dictionary) -> Array:
	var gear := ShipGear.of(ship)
	ShipBuild._fleet_mesh(ship.ship, gear, true)
	return ShipRows.of(ship.ship, gear, [])


## Everything that is one part of the ship, in its own space.
func box_of(slot: String) -> AABB:
	var whole := AABB()
	if _slots.has("ship"):
		return _alone(choice, slot).get_aabb() if ShipRows.PARTS.has(slot) else whole
	for piece: MeshInstance3D in _slots.get(slot, []):
		var box := piece.transform * piece.get_aabb()
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole


## One part of a ready-made ship alone, as a mesh.
static func _alone(ship: Dictionary, slot: String) -> ArrayMesh:
	return ShipBuild._keep(ShipBuild._meshes, "%s %s alone %s" % [ship.ship, ShipGear.of(ship), slot], func() -> ArrayMesh:
		var told := _told(ship)
		var arrays := ShipRows.only(told[0], told[1], ShipPaint.PARTS.find(slot))
		return ArrayMesh.new() if arrays[Mesh.ARRAY_VERTEX].is_empty() else ShipBuild._mesh(arrays))


## What painting a ready-made ship part by part needs, worked out while the camera is on its way.
static func prepare_to_paint(ship: Dictionary) -> void:
	if is_ready_made(ship):
		WorkerThreadPool.add_task(func() -> void:
			for slot in ShipRows.PARTS:
				_alone(ship, slot), false, "Parts of a ship")


## Lights up the edges of a part, or of none. The ship is not painted again for that.
func mark(slot: String) -> void:
	if _slots.has("ship"):
		_lit.mesh = _alone(choice, slot) if ShipRows.PARTS.has(slot) else null
		return
	for one: String in _slots:
		for piece: MeshInstance3D in _slots[one]:
			piece.material_overlay = _mark_paint() if one == slot else _grime_paint() if not is_ready_made(choice) and ShipTune.is_used(choice, one) else null


static func _solid(mesh: Mesh) -> TriangleMesh:
	var id := mesh.get_instance_id()
	if not _solids.has(id):
		if _solids.size() > MOST_KEPT:
			_solids.clear()
		_solids[id] = mesh.generate_triangle_mesh()
	return _solids[id]


## Whether a part has places with this color to paint.
func has_tone(slot: String, tone: int) -> bool:
	if _slots.has("ship"):
		var ship: Dictionary = Fleet.all()[choice.ship]
		var id := [choice.ship, slot, tone]
		if not _toned.has(id):
			var mesh := _alone(choice, slot)
			if mesh.get_surface_count() == 0:
				_toned[id] = false
			elif ship.has("paint"):
				_toned[id] = Array(mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]).any(func(at: Vector2) -> bool: return int(at.x * 8.0) == tone)
			else:
				_toned[id] = {ShipPaint.BODY: "main", ShipPaint.ACCENT: "accent", ShipPaint.GLASS: "glass"}.get(tone, "") in ShipRows.colors_of(ship, mesh.surface_get_arrays(0))
		return _toned[id]
	for piece: MeshInstance3D in _slots.get(slot, []):
		var key := [piece.mesh.get_instance_id(), tone]
		if not _toned.has(key):
			_toned[key] = Array(piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]).any(func(at: Vector2) -> bool: return int(at.x * 8.0) == tone)
		if _toned[key]:
			return true
	return false


# --- Shapes that are kept ---

## The shape of a part by its file in assets/parts, such as "nose_dart". Null if there is none.
static func part(file: String) -> Mesh:
	if not ResourceLoader.exists(ShipBuild.DIR + file + ".glb"):
		return null
	return _keep(file, func() -> ArrayMesh: return ShipBuild._mesh(ShipBuild._arrays(ShipBuild.DIR + file + ".glb")))


## The nose with its end as wide as this body begins.
static func _nose(ship: Dictionary) -> Mesh:
	if not ShipBuild.is_from_racer("nose", ship.nose):
		return part("nose_" + str(ship.nose))
	return _keep("nose %s %s" % [ship.nose, ship.body], func() -> ArrayMesh: return _mesh_of(ShipFit.nose(ship)))


## The body with its hover gear, and with its tail inside the engine if that takes its end.
static func _body(ship: Dictionary) -> Mesh:
	return _keep("body %s %s %s" % [_fit_name(ship), ship.nose, ShipGear.of(ship)], func() -> ArrayMesh: return ShipBuild._mesh(ShipBuild.body_with_gear(ship)))


## The cockpit from its seat, with its rim down on this body and nose.
static func _cockpit(ship: Dictionary) -> Mesh:
	return _keep("cockpit %s %s %s" % [ship.cockpit, ship.body, ship.nose], func() -> ArrayMesh:
		return _mesh_of(ShipFit.cockpit(ship, ShipBuild.BODIES[ship.body].seat)))


static func _wings(ship: Dictionary) -> Mesh:
	return _keep("wings " + _fit_name(ship), func() -> ArrayMesh: return _mesh_of(ShipFit.wings(ship, ShipBuild._tris("wings_" + str(ship.wings)))))


## What is on top of the wings, or null.
static func _extra(ship: Dictionary) -> Mesh:
	if ShipFit.extra_of(ship) == ShipBuild.NO_EXTRA:
		return null
	return _keep("extra %s %s" % [ShipFit.extra_of(ship), _fit_name(ship)], func() -> ArrayMesh: return _mesh_of(ShipFit.extra(ship)))


## What holds the engines, or null where nothing does.
static func _arms(ship: Dictionary) -> Mesh:
	if ship.mount in ShipBuild.BESIDE or ship.mount == "wingtips":
		return _keep("arms " + _fit_name(ship), func() -> ArrayMesh:
			var struts := ShipFit.struts(ship)
			return _mesh_of(struts) if struts else null)
	if not ResourceLoader.exists(ShipBuild.DIR + "mount_%s.glb" % ship.mount):
		return null
	return _keep("arms " + _fit_name(ship), func() -> ArrayMesh: return _mesh_of(ShipFit.arms(ship, ShipBuild._tris("mount_" + str(ship.mount)))))


static func _mesh_of(tris: Array) -> ArrayMesh:
	return ShipBuild._mesh(ShipBuild._joined([{"tris": tris}]))


static func _keep(id: String, make: Callable) -> Mesh:
	_lock.lock()
	var found: Mesh = _kept.get(id)
	_lock.unlock()
	if found == null:
		found = make.call()
		_lock.lock()
		if _kept.size() > MOST_KEPT:
			_kept.clear()
		_kept[id] = found
		_lock.unlock()
	return found


## Works out the shapes of these ships on another thread, in this order, so that stepping to
## one of them takes no time. A later call puts an earlier one off.
static func prepare(ships: Array) -> void:
	_asked += 1
	var mine := _asked
	WorkerThreadPool.add_task(func() -> void:
		for ship: Dictionary in ships:
			if mine != _asked:
				return
			ready_ship(ship)
			# Somebody else may be waiting for the same lock.
			OS.delay_msec(1), false, "Ships for the garage")


static var _asked := 0


## The slow part of showing a ship. Works on any thread.
static func ready_ship(ship: Dictionary) -> void:
	if is_ready_made(ship):
		ShipBuild._fleet_mesh(ship.ship, ShipGear.of(ship), ShipPaint.is_by_part(ship))
		return
	for slot: String in ["nose", "body", "cockpit", "engine"]:
		part("%s_%s" % [slot, ship[slot]])
	_nose(ship)
	_body(ship)
	_cockpit(ship)
	_wings(ship)
	_arms(ship)
	_extra(ship)


# --- By hand ---

## Turns (x) and tilts (y) it, in radians.
func turn_by(by: Vector2) -> void:
	_yaw += by.x
	_tilt = clampf(_tilt + by.y, -MOST_TILT, MOST_TILT)
	_spin = 0.0
	_glide = 0.0
	_wait = REST
	_back = false
	_place()


## Lets go of it while it turns this fast (radians each second), so that it runs out by itself.
func glide(fast: float) -> void:
	_glide = clampf(fast, -MOST_GLIDE, MOST_GLIDE)


## How far it is turned round by hand, 0 to PI.
func is_round() -> float:
	return absf(wrapf(_yaw, -PI, PI))


## Lets it swing back to where its stand points.
func settle() -> void:
	_back = true
	_glide = 0.0
	_yaw = wrapf(_yaw, -PI, PI)


## Whether it stands as its stand points.
func is_settled() -> bool:
	return absf(_yaw) < 0.01 and absf(_tilt) < 0.01


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_yaw += _glide * delta
	_glide *= exp(-GLIDES * delta)
	if _back:
		var fade := exp(-9.0 * delta)
		_yaw = move_toward(_yaw, _yaw * fade, swings_back * delta)
		_tilt *= fade
		_spin = 0.0
		if is_settled():
			_yaw = 0.0
			_tilt = 0.0
			_back = false
	elif waits:
		_spin = move_toward(_spin, 0.0, TURN_SPEED * 2.0 * delta)
	elif spins and _wait <= 0.0:
		_spin = move_toward(_spin, TURN_SPEED, TURN_SPEED / SPIN_UP * delta)
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-_spin * 2.0 * delta))
	elif not spins:
		_spin = 0.0
	_yaw += _spin * delta
	if not body.top_level:
		_place()


func _place() -> void:
	if body.top_level:
		return
	table.rotation.y = heading + _yaw
	var hover := sin(Time.get_ticks_msec() * 0.0011) * hum if held_slot == "" else 0.0
	# It is tilted as far as there is room for between the stand and what is over it.
	while true:
		# It tilts towards whoever looks, however it is turned.
		var turn := Basis(Vector3.UP, -table.rotation.y) * Basis(tilt_round, _tilt) * Basis(Vector3.UP, table.rotation.y)
		room = smoothstep(SINKS[0], SINKS[1], absf(_tilt))
		# Its lowest corner stays where its belly rests otherwise, so that it goes through nothing.
		var ends := _ends(turn) * SIZE
		var up := (lerpf(high, props_gone, room) if props else high) - ends.x
		if up + ends.y <= roof or absf(_tilt) < 0.1:
			_up = up
			body.transform = Transform3D(turn.scaled(Vector3.ONE * SIZE), Vector3(0, up + hover, 0))
			break
		_tilt *= 0.97
	if props:
		props.position.y = -props_down * room


## The heights of its lowest and highest corners once it is turned like this, without its size.
func _ends(turn: Basis) -> Vector2:
	if is_zero_approx(_tilt):
		return Vector2(_low, 0.0)
	var ends := Vector2.ZERO
	for box in _boxes:
		for i in 8:
			var at := (turn * box.get_endpoint(i)).y
			ends = Vector2(minf(ends.x, at), maxf(ends.y, at))
	return ends


## A view {eye, aim} of a ship on a stand this `high`, whose foot is there, that was made for a ship
## drawn at 0.8.
static func nearer(pose: Dictionary, high_: float, foot := Vector3.ZERO) -> Dictionary:
	for what: String in ["eye", "aim"]:
		var at: Vector3 = pose[what]
		pose[what] = foot + (at - foot) * NEARER + Vector3(0, high_ * (1.0 - NEARER), 0)
	return pose


## Where a slot's part is, in this node's space, while the ship stands as its stand points with
## `turn`. Without a slot it is the middle of the ship. The part's own side is left out.
func spot(slot: String, turn := 0.0) -> Vector3:
	var at: Vector3 = spots.get(slot, spots.get("body", Vector3.ZERO))
	at.x = 0.0
	return Vector3(0, high - _low * SIZE, 0) + Basis(Vector3.UP, turn) * at * SIZE


## How far that place has moved by turning and tilting the ship by hand.
func drift(slot: String) -> Vector3:
	if body.top_level or _yaw == 0.0 and _tilt == 0.0:
		return Vector3.ZERO
	var at: Vector3 = spots.get(slot, spots.get("body", Vector3.ZERO)) * Vector3(0, 1, 1)
	return Vector3(0, _up, 0) + table.basis * body.basis * at - spot(slot, heading)


## How the part that is held up stands in the world.
func held_at() -> Transform3D:
	return _held.global_transform


## How much higher the held part is when it is all the way up (m).
func lifts_by() -> float:
	return _way_up(held_slot).y * SIZE


## The slings a part hangs in, in its own space: `loop` is a line round the part, all in one plane,
## and `across` is the way that plane faces.
func slings() -> Array[Dictionary]:
	var pieces: Array[MeshInstance3D] = []
	for piece: Node in _held.get_children():
		var one := piece as MeshInstance3D
		if one == null or one.material_overlay == null or _slots.has("mount") and one in _slots.mount and held_slot in TOGETHER:
			continue
		pieces.append(one)
	# Looked up once for each part: this is asked on every frame while the ship turns.
	var which := [held_slot, pieces.map(func(one: MeshInstance3D) -> Array: return [one.mesh.get_instance_id(), one.transform])]
	if which != _slings_of:
		_slings_of = which
		_slings = _find_slings(pieces)
	return _slings


## Two round a single part, near its ends, and one round the middle of each engine if there are
## more. Engines on top of each other hang in the same one.
func _find_slings(pieces: Array[MeshInstance3D]) -> Array[Dictionary]:
	var groups: Array[Array] = []
	var boxes: Array[AABB] = []
	for one in pieces:
		var box := one.transform * one.get_aabb()
		var mine := -1
		for i in groups.size():
			if absf(boxes[i].get_center().x - box.get_center().x) < (boxes[i].size.x + box.size.x) * 0.25:
				mine = i
		if mine < 0:
			groups.append([one])
			boxes.append(box)
		else:
			groups[mine].append(one)
			boxes[mine] = boxes[mine].merge(box)
	var found: Array[Dictionary] = []
	for i in groups.size():
		var axis := Vector3.AXIS_X if held_slot in ["wings", "extra"] else Vector3.AXIS_Z
		var places := [[0.27, 0.33, 0.2, 0.4, 0.12], [-0.27, -0.33, -0.2, -0.4, -0.12]] if groups.size() == 1 else [[0.01, 0.06, -0.06, 0.15, -0.15]]
		for place: Array in places:
			# Where there is nothing of it, a little further on.
			for share: float in place:
				var loop := _loop_at(groups[i], axis, boxes[i].get_center()[axis] + boxes[i].size[axis] * share)
				if loop.size() > 2:
					var across := Vector3.ZERO
					across[axis] = 1.0
					found.append({"loop": loop, "across": across})
					break
	return found


## The line round parts where a plane cuts them, as a rope pulled tight would go.
static func _loop_at(pieces: Array, axis: int, at: float) -> PackedVector3Array:
	var side := Vector3.AXIS_Z if axis == Vector3.AXIS_X else Vector3.AXIS_X
	var flat := PackedVector2Array()
	for one: MeshInstance3D in pieces:
		var faces := one.transform * one.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			for k in 3:
				var from := faces[i + k]
				var till := faces[i + (k + 1) % 3]
				if (from[axis] - at) * (till[axis] - at) < 0.0:
					var cut := from.lerp(till, (at - from[axis]) / (till[axis] - from[axis]))
					flat.append(Vector2(cut[side], cut.y))
	var loop := PackedVector3Array()
	if flat.size() < 3:
		return loop
	var hull := Geometry2D.convex_hull(flat)
	hull.remove_at(hull.size() - 1)
	var last := Vector2.INF
	for i in hull.size():
		if hull[i].distance_to(last) < 0.06 or i == hull.size() - 1 and hull[i].distance_to(hull[0]) < 0.06:
			continue
		last = hull[i]
		var point := Vector3(0, last.y, 0)
		point[axis] = at
		point[side] = last.x
		loop.append(point)
	return loop


# --- What the last race did to it ---

## Soot, bent plates and sparks: more of them the more energy (0 to 100) is missing. A ship that
## was put together in a corner has patches too.
func show_damage(missing: float, wrecked := false) -> void:
	var harm := Vector2(missing, 1.0 if wrecked else 0.0)
	if harm == _harm:
		return
	_harm = harm
	_show_marks()


func _show_marks() -> void:
	for old in _marks.get_children():
		old.queue_free()
	if held_slot != "" or _skins.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var harm := 1.0 if _harm.y > 0.0 else clampf(_harm.x / 60.0, 0.0, 1.0)
	var kit := PlaceKit.new()
	if homemade and not is_ready_made(choice):
		_add_patches(kit, rng)
	var hits := ceili(harm * 7.0)
	for i in hits:
		var at := _surface(rng, Vector3(0.7, 0.7, 0))
		_marks.add_child(_burn_mark(at, rng.randf_range(1.1, 2.0)))
		for k in 2:
			var bent := at.basis.rotated(at.basis.x.normalized(), rng.randf_range(0.35, 0.8))
			kit.box(at * Vector3(rng.randf_range(-0.3, 0.3), 0.06, rng.randf_range(-0.3, 0.3)), Vector3(0.34, 0.03, 0.26), Color("4a4d52"), PlaceKit.METAL, bent)
		if i < 2:
			_add_sparks(at.origin)
	if harm > 0.0:
		_add_smoke(_surface(rng, Vector3.UP).origin, harm)
	if hits > 0 or homemade and not is_ready_made(choice):
		kit.put(_marks)


func _add_patches(kit: PlaceKit, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var at := _surface(rng, Vector3.UP if i % 3 else Vector3.RIGHT)
		var size := Vector3(rng.randf_range(0.28, 0.6), 0.035, rng.randf_range(0.3, 0.7))
		var color: Color = [Color("8a8478"), Color("b08a4a"), Color("6d7478"), Color("a4553a")][i % 4]
		kit.box(at.origin, size, color, PlaceKit.SATIN, at.basis)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			kit.box(at * Vector3(corner.x * (size.x * 0.5 - 0.05), 0.025, corner.y * (size.z * 0.5 - 0.05)), Vector3(0.045, 0.03, 0.045), Color("3a3a38"), PlaceKit.METAL, at.basis)


## A spot on the ship's skin that faces about `way`, its up away from the skin.
func _surface(rng: RandomNumberGenerator, way: Vector3) -> Transform3D:
	# Of a ship made of parts, any but the cockpit.
	var skin: Array = _skins[0 if _skins.size() == 1 else [0, 1, 1, 3, 3, _skins.size() - 1][rng.randi() % 6]]
	var points: PackedVector3Array = skin[0][Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = skin[0][Mesh.ARRAY_INDEX]
	var best := Vector3.ZERO
	var up := Vector3.UP
	var most := -INF
	for go in 90:
		var i := rng.randi() % (order.size() / 3) * 3
		var a := points[order[i]]
		var b := points[order[i + 1]]
		var c := points[order[i + 2]]
		var out := (c - a).cross(b - a)
		var worth := out.normalized().dot(way.normalized()) + minf(out.length(), 0.6)
		if worth > most:
			most = worth
			best = (a + b + c) / 3.0
			up = out.normalized()
	var ahead := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.UP).normalized()
	return (skin[1] as Transform3D) * Transform3D(Basis(up.cross(ahead).normalized(), up, -ahead).orthonormalized(), best)


func _burn_mark(at: Transform3D, wide: float) -> Decal:
	var burnt := Decal.new()
	burnt.texture_albedo = _soot_picture()
	burnt.size = Vector3.ONE * wide
	burnt.modulate = Color(0.05, 0.045, 0.04)
	burnt.transform = at
	burnt.upper_fade = 0.2
	burnt.lower_fade = 0.2
	return burnt


static func _soot_picture() -> ImageTexture:
	if _soot == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.035
		var made := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var out := Vector2(x - 64, y - 64).length() / 64.0
				made.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - out) * 1.7 + noise.get_noise_2d(x, y) * 0.9 - 0.25, 0.0, 0.92)))
		_soot = ImageTexture.create_from_image(made)
	return _soot


func _add_sparks(at: Vector3) -> void:
	var made := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = Vector3(0.01, 0.01, 0.03)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(4.0, 2.4, 0.9)
	bit.material = paint
	made.mesh = bit
	made.amount = 10
	made.lifetime = 0.6
	made.explosiveness = 0.75
	made.randomness = 0.6
	made.direction = Vector3(0.6, 1.0, 0.0)
	made.spread = 50.0
	made.gravity = Vector3(0, -7, 0)
	made.initial_velocity_min = 1.0
	made.initial_velocity_max = 3.4
	made.position = at
	made.preprocess = 0.3
	_marks.add_child(made)


func _add_smoke(at: Vector3, harm: float) -> void:
	var made := CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2(0.9, 0.9)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = _soot_picture()
	paint.albedo_color = Color(0.5, 0.5, 0.5, 0.16)
	puff.material = paint
	made.mesh = puff
	made.amount = 14
	made.lifetime = 3.2
	made.preprocess = 3.0
	made.direction = Vector3.UP
	made.spread = 12.0
	made.gravity = Vector3(0.1, 0.25, 0)
	made.initial_velocity_min = 0.25
	made.initial_velocity_max = 0.5
	made.scale_amount_min = 0.5 + harm * 0.4
	made.scale_amount_max = 1.2 + harm
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	made.color_ramp = fade
	made.position = at
	_marks.add_child(made)
