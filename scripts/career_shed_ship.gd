class_name CareerShedShip
extends GarageShip
## The first ship, from a bare frame on trestles to one that flies. A slot that has no part yet
## is "" in `choice`, and there the tubes of the frame can be seen. It takes ready-made ships
## too, like any GarageShip.

const TUBE := Color("8d9088")
const RUST := Color("8a5a3a")
const WOOD := Color("a07c50")
const LEATHER := Color("5a3d2c")
const FRESH := Color("c9cdd1")
const BOLT := Color("3a3a38")
## Whose joints come loose while a slot's part is being thought about. Engines sit elsewhere with
## other wings, and everything is on the hull.
## How far a part is held off the ship. Less than elsewhere, as the shed's roof is low.
const LIFTS := {"nose": Vector3(0, 0.34, -0.5), "cockpit": Vector3(0, 0.62, 0), "engine": Vector3(0, 0.6, 0.35), "mount": Vector3(0, 0.6, 0.35), "wings": Vector3(0, 0.62, 0), "extra": Vector3(0, 0.62, 0)}
const LOOSE := {"extra": [], "nose": ["nose"], "cockpit": ["cockpit"], "engine": ["engine", "mount", "wings"], "mount": ["engine", "mount", "wings"], "wings": ["engine", "mount", "wings"], "body": ["engine", "mount", "wings", "body", "cockpit", "nose"]}

## The slots without a part.
var empty: Array[String] = []
## The one of them that a part hangs over right now, or "". Set it before show_ship().
var over := ""
## Whether its engines run and its lamps are on. Until then it is only a thing on trestles.
var alive := false
## The two wooden things it lies on.
var trestles: MeshInstance3D
var _bones := {}
## New plates and bolts where each slot's part was joined to the rest, and which ship they fit.
var _joints := {}
var _joined := ""
var _headlamp: SpotLight3D

static var _shapes := {}
static var _bone_lock := Mutex.new()


func _init() -> void:
	# The pilot stands beside it and goes round with it, so there is no rush.
	swings_back = 2.2
	super()
	high = 1.24
	homemade = true
	for slot: String in CareerShedShop.ORDER:
		_bones[slot] = PlaceKit.show(body, _shape(slot), GarageKit.paint())
		_joints[slot] = PlaceKit.show(body, null, GarageKit.paint())
	trestles = PlaceKit.show(table, _shape("trestles"), GarageKit.paint())


static func make_ahead() -> void:
	for id: String in CareerShedShop.ORDER + (["trestles"] as Array[String]):
		_shape(id)


## The ship with something in every slot, so that it can be drawn at all.
static func whole(ship: Dictionary) -> Dictionary:
	if is_ready_made(ship):
		return ship
	var full := ship.duplicate()
	for slot: String in CareerShedShop.ORDER:
		if not ShipBuild.SLOTS[slot].has(full.get(slot, "")):
			full[slot] = CareerShed.cheap[slot]
	return full


func show_ship(ship: Dictionary, slot := "") -> void:
	var before := empty
	empty = []
	for one: String in CareerShedShop.ORDER:
		if not is_ready_made(ship) and (ship.get(one, "") == "" or one == over and one == slot):
			empty.append(one)
	super(whole(ship), slot)
	# Engines and their arms hang together, whichever of them is being looked at.
	var up: Array = TOGETHER.get(slot, [slot])
	for one: String in _slots:
		for piece: MeshInstance3D in _slots[one]:
			piece.visible = one not in empty or one in up
			piece.set_instance_shader_parameter("heat", 1.0 if alive else 0.0)
	for flame in _flames:
		flame.visible = alive and ("engine" not in empty or "engine" in up)
	for one: String in _bones:
		(_bones[one] as MeshInstance3D).visible = one in empty
	if before != empty:
		_show_marks()
	_show_joints()


## The first body has nothing on it yet, so it can come down from above like everything else.
func _way_up(slot: String) -> Vector3:
	return Vector3(0, 1.05, 0) if slot == "body" and "body" in empty else LIFTS.get(slot, Vector3.ZERO)


## Under the shed's low roof only the part itself goes up.
func _go_up(slot: String) -> Array:
	return TOGETHER.get(slot, [slot])


## Patches need all of the skin that they are on.
func _show_marks() -> void:
	if empty.is_empty():
		super()
		return
	for old in _marks.get_children():
		old.queue_free()


## Its engines and the lamp at its nose come on, from 0 to 1.
func wake(share: float) -> void:
	alive = share > 0.0
	for flame in _flames:
		flame.visible = alive
	for slot: String in _slots:
		for piece: MeshInstance3D in _slots[slot]:
			piece.set_instance_shader_parameter("heat", share)
	if _headlamp == null:
		_headlamp = GarageKit.lamp(body, Vector3(0, 0.1, -4.6), Vector3(0, -3.0, -40), Color("fff2d8"), 1.0, 90.0, 26.0, false, 1.0)
	_headlamp.light_energy = 14.0 * share


## Opens the cockpit at its rear end, from 0 to 1, with the seat in it.
func open_cockpit(share: float) -> void:
	var seat: Vector3 = ShipBuild.BODIES[choice.body].seat
	for piece: MeshInstance3D in _slots.get("cockpit", []):
		var box := piece.get_aabb()
		var hinge := seat + Vector3(0, box.position.y, box.end.z)
		var turn := Basis(Vector3.RIGHT, share * 0.95)
		piece.transform = Transform3D(turn, hinge + turn * (seat - hinge))
	(_bones.cockpit as MeshInstance3D).visible = share > 0.02
	(_joints.cockpit as MeshInstance3D).visible = share < 0.02


## Where the seat is, in the space of the body.
static func seat_at() -> Vector3:
	return Vector3(0, 0.28, -0.15)


# --- What holds it together ---

## Shows where somebody has just put a part on: straps over the seams, plates and bolts, all of
## them newer than the parts.
func _show_joints() -> void:
	if held_slot == "":
		var now := "%s %s" % [_shape_shown, empty]
		if now != _joined:
			_joined = now
			for slot: String in _joints:
				(_joints[slot] as MeshInstance3D).mesh = null if slot in empty or not _slots.has(slot) and slot != "mount" else _joint(slot)
	for slot: String in _joints:
		(_joints[slot] as MeshInstance3D).visible = held_slot == "" or slot not in LOOSE[held_slot]


func _joint(slot: String) -> Mesh:
	var kit := PlaceKit.new()
	match slot:
		"body":
			_join_body(kit, _whole("body"))
		"nose":
			for turn: float in [-0.25, 0.45, PI * 0.5, PI - 0.45, PI + 0.25]:
				var out := Vector3(cos(turn), sin(turn), 0)
				var a := _skin(Vector3(0, -0.2, -2.84) + out * 3.0, Vector3(0, -0.2, -2.84), ["body"])
				var b := _skin(Vector3(0, -0.2, -3.18) + out * 3.0, Vector3(0, -0.2, -3.18), ["nose"])
				if a and b:
					_strap(kit, a, b)
		"cockpit":
			var box := _whole("cockpit")
			for x: float in [-1.0, 1.0]:
				for i in 6:
					var z := lerpf(box.position.z + 0.5, box.end.z - 0.2, i / 5.0)
					_bolt(kit, _skin(Vector3(x * 3.0, box.position.y + 0.16, z), Vector3(0, box.position.y + 0.16, z), ["cockpit"]))
		"wings":
			_join_wings(kit, _whole("wings"))
		"engine", "mount":
			for piece: MeshInstance3D in _slots.engine:
				_join_engine(kit, piece.transform * piece.get_aabb(), slot == "mount")
	return kit.mesh() if kit._points.size() else null


## The box round a slot's part, in the space of the body.
func _whole(slot: String) -> AABB:
	var whole := AABB()
	for piece: MeshInstance3D in _slots[slot]:
		var box := piece.transform * piece.get_aabb()
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole


## Rivets along its lower edge, and a plate over each trestle.
func _join_body(kit: PlaceKit, box: AABB) -> void:
	for x: float in [-1.0, 1.0]:
		for i in 9:
			var z := lerpf(-2.7, 2.8, i / 8.0)
			var y := box.position.y + 0.3
			_bolt(kit, _skin(Vector3(x * 3.0, y, z), Vector3(0, y, z), ["body"]))
		for z: float in [-2.1, 1.5]:
			var y := box.position.y + 0.55
			_plate(kit, _skin(Vector3(x * 3.0, y, z), Vector3(0, y, z), ["body"]), Vector2(0.42, 0.3))


## A plate at the root of each wing, or at its foot if it stands up.
func _join_wings(kit: PlaceKit, box: AABB) -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [lerpf(box.position.z, box.end.z, 0.45), lerpf(box.position.z, box.end.z, 0.65)]:
			var found := {}
			for x: float in [0.8, 1.05, 1.3, 1.6]:
				found = _skin(Vector3(x * side, box.end.y + 0.5, z), Vector3(x * side, box.position.y - 0.5, z), ["wings"])
				if found and (found.normal as Vector3).y > 0.45:
					break
				found = {}
			if found.is_empty():
				var y := box.position.y + 0.3
				found = _skin(Vector3(side * 4.0, y, z), Vector3(0, y, z), ["wings"])
			_plate(kit, found, Vector2(0.34, 0.26))


## Bolts round an engine's front, and a band of steel round its middle that holds it.
func _join_engine(kit: PlaceKit, box: AABB, band: bool) -> void:
	var middle := box.get_center()
	middle.z = lerpf(box.position.z, box.end.z, 0.52 if band else 0.3)
	var last := {}
	for i in 13 if band else 8:
		var turn := TAU * i / (12.0 if band else 8.0) + 0.2
		var found := _skin(middle + Vector3(cos(turn), sin(turn), 0) * 2.0, middle, ["engine"])
		if not band:
			_bolt(kit, found)
		elif found and last:
			var a: Vector3 = last.at + last.normal * 0.02
			var b: Vector3 = found.at + found.normal * 0.02
			if a.distance_to(b) > 0.03:
				kit.box((a + b) * 0.5, Vector3(0.13, 0.03, a.distance_to(b) + 0.02), FRESH, PlaceKit.SATIN, Basis.looking_at(b - a, found.normal))
		last = found


## The first bit of these slots' parts between two points, as {at, normal}, or {}.
func _skin(from: Vector3, to: Vector3, slots: Array) -> Dictionary:
	var best := {}
	var near := INF
	for slot: String in slots:
		for piece: MeshInstance3D in _slots.get(slot, []):
			var back := piece.transform.affine_inverse()
			var found := piece.mesh.generate_triangle_mesh().intersect_segment(back * from, back * to)
			if found.is_empty():
				continue
			var at: Vector3 = found.position
			at = piece.transform * at
			if from.distance_to(at) < near:
				near = from.distance_to(at)
				var normal: Vector3 = found.normal
				normal = (back.basis.transposed() * normal).normalized()
				best = {"at": at, "normal": -normal if normal.dot(to - from) > 0.0 else normal}
	return best


static func _lies(found: Dictionary) -> Basis:
	var up: Vector3 = found.normal
	return Basis.looking_at(Vector3.FORWARD.slide(up) if absf(up.z) < 0.9 else Vector3.UP.slide(up), up)


static func _bolt(kit: PlaceKit, found: Dictionary) -> void:
	if found:
		var turn := _lies(found)
		kit.box(found.at + found.normal * 0.012, Vector3(0.11, 0.024, 0.11), FRESH, PlaceKit.SATIN, turn)
		kit.box(found.at + found.normal * 0.035, Vector3(0.06, 0.04, 0.06), BOLT, PlaceKit.METAL, turn * Basis(Vector3.UP, 0.4))


static func _plate(kit: PlaceKit, found: Dictionary, size: Vector2) -> void:
	if found.is_empty():
		return
	var turn := _lies(found)
	kit.box(found.at + found.normal * 0.015, Vector3(size.y, 0.035, size.x), FRESH, PlaceKit.SATIN, turn, 0.01)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.box(found.at + found.normal * 0.04 + turn * Vector3(corner.x * (size.y * 0.5 - 0.05), 0, corner.y * (size.x * 0.5 - 0.05)), Vector3(0.05, 0.03, 0.05), BOLT, PlaceKit.METAL, turn)


## A piece of steel over the seam between two parts, with a bolt at each end.
static func _strap(kit: PlaceKit, a: Dictionary, b: Dictionary) -> void:
	var from: Vector3 = a.at + a.normal * 0.02
	var till: Vector3 = b.at + b.normal * 0.02
	var up: Vector3 = (a.normal + b.normal).normalized()
	var turn := Basis.looking_at(till - from, up)
	kit.box((from + till) * 0.5, Vector3(0.17, 0.035, from.distance_to(till) + 0.14), FRESH, PlaceKit.SATIN, turn, 0.01)
	for end: Vector3 in [from, till]:
		kit.box(end + up * 0.025, Vector3(0.06, 0.035, 0.06), BOLT, PlaceKit.METAL, turn)


# --- The frame ---

static func _shape(id: String) -> Mesh:
	_bone_lock.lock()
	if not _shapes.has(id):
		var kit := PlaceKit.new()
		match id:
			"body":
				_draw_middle(kit)
			"nose":
				_draw_front(kit)
			"cockpit":
				_draw_seat(kit)
			"wings":
				for x: float in [-1.0, 1.0]:
					for z: float in [0.7, 1.9]:
						_tube(kit, Vector3(x * 0.42, -0.2, z), Vector3(x * 1.75, 0.0, z + 0.25))
					_tube(kit, Vector3(x * 1.75, 0.0, 0.95), Vector3(x * 1.75, 0.0, 2.15))
			"engine":
				_draw_rings(kit)
			"mount":
				_tube(kit, Vector3(-1.25, -0.2, 2.75), Vector3(1.25, -0.2, 2.75), 0.12, RUST)
			"trestles":
				_draw_trestles(kit)
		_shapes[id] = kit.mesh()
	var made: Mesh = _shapes[id]
	_bone_lock.unlock()
	return made


static func _tube(kit: PlaceKit, from: Vector3, till: Vector3, thick := 0.09, color := TUBE) -> void:
	kit.tube(from, till, thick * 0.5, 6, color, PlaceKit.SATIN)


## Four long tubes, held apart by hoops, with struts between them.
static func _draw_middle(kit: PlaceKit) -> void:
	var low := 0.5
	var top := 0.4
	for x: float in [-1.0, 1.0]:
		_tube(kit, Vector3(x * low, -0.55, -3.0), Vector3(x * low, -0.55, 3.0), 0.12)
		_tube(kit, Vector3(x * top, 0.12, -3.0), Vector3(x * top, 0.0, 3.0))
	for i in 6:
		var z := -3.0 + i * 1.2
		_tube(kit, Vector3(-low, -0.55, z), Vector3(low, -0.55, z))
		_tube(kit, Vector3(-top, 0.1, z), Vector3(top, 0.1, z))
		for x: float in [-1.0, 1.0]:
			_tube(kit, Vector3(x * low, -0.55, z), Vector3(x * top, 0.1, z))
			if i < 5:
				_tube(kit, Vector3(x * low, -0.55, z + (0.0 if i % 2 else 1.2)), Vector3(x * top, 0.1, z + (1.2 if i % 2 else 0.0)), 0.06, RUST)
	kit.box(Vector3(0, -0.5, -0.2), Vector3(0.9, 0.05, 2.2), GarageKit.IRON, PlaceKit.SATIN)


static func _draw_front(kit: PlaceKit) -> void:
	for x: float in [-1.0, 1.0]:
		_tube(kit, Vector3(x * 0.5, -0.55, -3.0), Vector3(x * 0.14, -0.5, -4.9))
		_tube(kit, Vector3(x * 0.4, 0.1, -3.0), Vector3(x * 0.14, -0.3, -4.9))
		_tube(kit, Vector3(x * 0.33, -0.53, -3.9), Vector3(x * 0.28, -0.08, -3.9), 0.06, RUST)
	_tube(kit, Vector3(-0.33, -0.53, -3.9), Vector3(0.33, -0.53, -3.9), 0.06, RUST)
	kit.box(Vector3(0, -0.4, -4.92), Vector3(0.4, 0.34, 0.08), RUST, PlaceKit.SATIN)


## A seat out of something else, a stick, and a bar over the driver's head.
static func _draw_seat(kit: PlaceKit) -> void:
	kit.box(Vector3(0, 0.2, -0.15), Vector3(0.62, 0.16, 0.6), LEATHER, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(0, 0.62, 0.2), Vector3(0.62, 0.8, 0.16), LEATHER, PlaceKit.SATIN, Basis(Vector3.RIGHT, 0.2), 0.05)
	_tube(kit, Vector3(0, 0.1, -0.8), Vector3(0, 0.55, -0.7), 0.05, GarageKit.IRON)
	_tube(kit, Vector3(-0.2, 0.55, -0.7), Vector3(0.2, 0.55, -0.7), 0.06, GarageKit.DARK)
	for x: float in [-1.0, 1.0]:
		_tube(kit, Vector3(x * 0.42, 0.05, 0.45), Vector3(x * 0.3, 1.05, 0.4))
	_tube(kit, Vector3(-0.3, 1.05, 0.4), Vector3(0.3, 1.05, 0.4))


## Two empty rings that wait for the engines.
static func _draw_rings(kit: PlaceKit) -> void:
	for x: float in [-1.0, 1.0]:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var middle := Vector3(x * 0.95, -0.2, 2.75)
			_tube(kit, middle + Vector3(cos(a), sin(a), 0) * 0.46, middle + Vector3(cos(b), sin(b), 0) * 0.46, 0.1, RUST)


## Two wooden trestles, low enough for every belly.
static func _draw_trestles(kit: PlaceKit) -> void:
	for z: float in [-1.7, 1.7]:
		kit.box(Vector3(0, 1.13, z), Vector3(2.0, 0.17, 0.24), WOOD, PlaceKit.MATTE, Basis.IDENTITY, 0.02)
		for x: float in [-0.8, 0.8]:
			for side: float in [-1.0, 1.0]:
				kit.bar(Vector3(x, 1.06, z + side * 0.06), Vector3(x * 1.12, 0.0, z + side * 0.46), 0.1, WOOD.darkened(0.12))
			kit.bar(Vector3(x * 1.07, 0.42, z - 0.33), Vector3(x * 1.07, 0.42, z + 0.33), 0.07, WOOD.darkened(0.2))
		kit.box(Vector3(0, 1.225, z), Vector3(1.1, 0.03, 0.22), GarageKit.DARK)
