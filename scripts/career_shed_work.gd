class_name CareerShedWork
extends Node3D
## What building the first ship leaves behind in the shed. For every part that is on there is
## its empty crate or its packing, the tools lie where they were used last, and the drawing of
## the ship gets that part colored in and ticked off. When a part is gone again, so is all that.

const CRATE := Color("8f6e46")
const BOARD := Color("a98a5e")
const STRAW := Color("c2a358")
const FOAM := Color("d4d0c4")
const RED := Color("a0402c")
const SHEET := Color("2f5478")
const LINE := Color("b9cfe0")
const TICK := Color("8fe08a")
## Where the drawing stands, on the lower of the two crates by the gate, and how big it is.
const DRAWING := Vector3(-4.32, 1.23, -2.79)
const DRAWING_SIZE := Vector2(1.24, 0.82)
## Where the tools lie after each slot: under the ship, ahead of where somebody stood, so that
## nobody steps into them on their way to the next part.
const TOOLS := {"body": Vector3(0.15, 0, 1.72), "engine": Vector3(-0.35, 0, 1.85), "mount": Vector3(-0.3, 0, 1.85), "wings": Vector3(-0.3, 0, 1.8), "cockpit": Vector3(-0.35, 0, 0.55), "nose": Vector3(-0.35, 0, -2.6)}
## The parts of the drawing: the ship from its left side, its nose to the left (m).
const SHAPES := {
	"body": [Vector2(-0.2, -0.1), Vector2(0.4, -0.1), Vector2(0.44, 0.0), Vector2(0.34, 0.09), Vector2(-0.14, 0.08), Vector2(-0.22, -0.02)],
	"nose": [Vector2(-0.225, -0.1), Vector2(-0.23, 0.055), Vector2(-0.52, -0.045), Vector2(-0.54, -0.085)],
	"cockpit": [Vector2(-0.14, 0.095), Vector2(-0.02, 0.19), Vector2(0.09, 0.185), Vector2(0.17, 0.1)],
	"wings": [Vector2(0.24, 0.105), Vector2(0.4, 0.33), Vector2(0.52, 0.33), Vector2(0.44, 0.06)],
	"mount": [Vector2(0.19, -0.02), Vector2(0.27, -0.02), Vector2(0.27, 0.06), Vector2(0.19, 0.06)],
	"engine": [Vector2(0.08, -0.17), Vector2(0.13, -0.215), Vector2(0.45, -0.215), Vector2(0.53, -0.18), Vector2(0.53, -0.08), Vector2(0.45, -0.035), Vector2(0.13, -0.035), Vector2(0.08, -0.08)],
}

var _left := {}
var _tools: MeshInstance3D
var _colors := MeshInstance3D.new()
## The parts that were on when it was last looked at.
var _on: Array[String] = []

static var _shapes := {}
static var _lock := Mutex.new()


## Makes the shapes ahead, on any thread.
static func make_ahead() -> void:
	for id: String in CareerShedShop.ORDER + (["tools", "drawing"] as Array[String]):
		_shape(id)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for slot in CareerShedShop.ORDER:
		_left[slot] = PlaceKit.show(self, _shape(slot), GarageKit.paint())
		(_left[slot] as MeshInstance3D).hide()
	_tools = PlaceKit.show(self, _shape("tools"), GarageKit.paint())
	_tools.hide()
	PlaceKit.show(self, _shape("drawing"), GarageKit.paint()).transform = _drawing_at()
	_colors.material_override = GarageKit.paint()
	_colors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_colors.transform = _drawing_at()
	add_child(_colors)


## It leans back a little, and looks at whoever comes from behind the ship.
static func _drawing_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, -0.16), DRAWING)


## Shows what is left of the parts of this ship, "" where it has none.
func show_parts(ship: Dictionary) -> void:
	var before := _on.duplicate()
	_on.assign(CareerShedShop.ORDER.filter(func(slot: String) -> bool: return ship[slot] != ""))
	for slot: String in _left:
		(_left[slot] as MeshInstance3D).visible = slot in _on
	_color_in(ship)
	if _on.is_empty():
		_tools.hide()
	elif _on != before:
		var new := _on.filter(func(slot: String) -> bool: return slot not in before)
		lay_tools(new[-1] if new else _on[-1])


## The tools lie where this slot's part was put on.
func lay_tools(slot: String) -> void:
	_tools.visible = TOOLS.has(slot)
	_tools.position = TOOLS.get(slot, Vector3.ZERO)
	_tools.rotation.y = 0.5 + slot.length() * 0.9


## The parts that are on, in their colors, with a tick for each.
func _color_in(ship: Dictionary) -> void:
	var kit := PlaceKit.new()
	for slot: String in SHAPES:
		if slot not in _on:
			continue
		var id := str(ship["engine" if slot == "mount" else slot])
		# Most of an engine has the color that is the second one on everything else.
		var tone := 3 if slot == "engine" else 0
		var old := Color(str(GarageShip.OLD_PAINT[absi(hash(id + slot)) % GarageShip.OLD_PAINT.size()][tone]))
		kit.cut(PackedVector2Array(SHAPES[slot]), Vector3(0, 0.05, 0.026 + _depth(slot)), 0.006, ShipPaint.color(ship, "main", old))
		var tick := _tick_at(slot)
		kit.bar(tick + Vector3(-0.045, 0.0, 0.012), tick + Vector3(-0.012, -0.035, 0.012), 0.02, TICK)
		kit.bar(tick + Vector3(-0.012, -0.035, 0.012), tick + Vector3(0.055, 0.055, 0.012), 0.02, TICK)
	_colors.mesh = kit.mesh() if _on else null


## What is in front of what in the drawing.
static func _depth(slot: String) -> float:
	return {"wings": 0.0, "body": 0.003, "nose": 0.003, "cockpit": 0.003, "engine": 0.007, "mount": 0.011}[slot]


static func _tick_at(slot: String) -> Vector3:
	return Vector3(-0.425 + 0.17 * CareerShedShop.ORDER.find(slot), -0.285, 0.025)


# --- Shapes ---

static func _shape(id: String) -> Mesh:
	_lock.lock()
	if not _shapes.has(id):
		var kit := PlaceKit.new()
		match id:
			"body": _draw_body_crate(kit)
			"engine": _draw_pallet(kit)
			"mount": _draw_offcuts(kit)
			"wings": _draw_sleeves(kit)
			"cockpit": _draw_box(kit)
			"nose": _draw_crate(kit, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-4.4, 0, 0.7)), Vector3(0.75, 0.42, 0.85))
			"tools": _draw_tools(kit)
			"drawing": _draw_drawing(kit)
		_shapes[id] = kit.mesh()
	var made: Mesh = _shapes[id]
	_lock.unlock()
	return made


## An open crate with straw in it.
static func _draw_crate(kit: PlaceKit, at: Transform3D, size: Vector3) -> void:
	kit.to = at
	kit.box(Vector3(0, 0.03, 0), Vector3(size.x, 0.06, size.z), CRATE.darkened(0.25))
	var rows := maxi(roundi(size.y / 0.17), 2)
	for i in rows:
		var y := (i + 0.5) * size.y / rows
		var high := size.y / rows - 0.025
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * size.x * 0.5, y, 0), Vector3(0.03, high, size.z), CRATE.lightened(0.06 * (i % 2)))
			kit.box(Vector3(0, y, side * size.z * 0.5), Vector3(size.x, high, 0.03), CRATE.lightened(0.06 * (1 - i % 2)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x * (size.x * 0.5 + 0.02), size.y * 0.5, z * (size.z * 0.5 - 0.05)), Vector3(0.03, size.y + 0.03, 0.1), BOARD)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(size.z * 100.0)
	for i in int(size.x * size.z * 14.0) + 6:
		var spot := Vector3(rng.randf_range(-0.42, 0.42) * size.x, size.y * rng.randf_range(0.5, 0.85), rng.randf_range(-0.42, 0.42) * size.z)
		kit.box(spot, Vector3(0.3, 0.07, 0.16), STRAW.darkened(rng.randf_range(0.0, 0.25)), PlaceKit.MATTE, Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))))
	_litter(kit, rng, size)
	kit.to = Transform3D.IDENTITY


## Straw that fell out, on the floor around it.
static func _litter(kit: PlaceKit, rng: RandomNumberGenerator, size: Vector3) -> void:
	for i in 14:
		var turn := rng.randf() * TAU
		var spot := Vector3(cos(turn) * (size.x * 0.5 + rng.randf_range(0.05, 0.3)), 0.012, sin(turn) * (size.z * 0.5 + rng.randf_range(0.05, 0.3)))
		kit.box(spot, Vector3(0.14, 0.014, 0.03), STRAW, PlaceKit.MATTE, Basis(Vector3.UP, rng.randf() * TAU))


## The hull came in the biggest one, whose lid leans on it.
static func _draw_body_crate(kit: PlaceKit) -> void:
	_draw_crate(kit, Transform3D(Basis(Vector3.UP, 0.06), Vector3(3.55, 0, 1.5)), Vector3(0.95, 0.52, 2.5))
	kit.to = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, 0.95), Vector3(2.93, 0.3, 1.2))
	for i in 4:
		kit.box(Vector3(0.0 + (i - 1.5) * 0.2, 0, 0), Vector3(0.18, 0.025, 2.2), BOARD.darkened(0.06 * (i % 2)))
	for z: float in [-0.85, 0.85]:
		kit.box(Vector3(0, 0.025, z), Vector3(0.8, 0.03, 0.1), CRATE)
	kit.to = Transform3D.IDENTITY


## Two cradles on a pallet, each for one engine, and the straps that held them.
static func _draw_pallet(kit: PlaceKit) -> void:
	kit.to = Transform3D(Basis(Vector3.UP, -0.15), Vector3(-4.05, 0, -1.55))
	for i in 5:
		kit.box(Vector3(-0.5 + i * 0.25, 0.12, 0), Vector3(0.2, 0.03, 1.1), BOARD.darkened(0.07 * (i % 2)))
	for z: float in [-0.45, 0.0, 0.45]:
		kit.box(Vector3(0, 0.055, z), Vector3(1.2, 0.09, 0.09), CRATE.darkened(0.15))
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.3, 0.3]:
			kit.cut([Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0.24, 0.2), Vector2(0.12, 0.07), Vector2(-0.12, 0.07), Vector2(-0.24, 0.2)], Vector3(x, 0.135, z), 0.08, CRATE)
		kit.cable(Vector3(x - 0.24, 0.32, 0.3), Vector3(x + 0.3, 0.02, 0.75), -0.04, 0.03, GarageKit.AMBER, 5)
	kit.to = Transform3D.IDENTITY


## Ends of tube that were too long, under the ship.
static func _draw_offcuts(kit: PlaceKit) -> void:
	var steel := Color("8d9088")
	for one: Array in [[Vector3(0.45, 0.05, -0.55), 0.62, 0.4], [Vector3(0.62, 0.05, -0.25), 0.4, 1.3], [Vector3(0.25, 0.05, -0.15), 0.3, 2.2], [Vector3(0.52, 0.14, -0.42), 0.5, 0.9]]:
		var at: Vector3 = one[0]
		var half := Vector3(cos(float(one[2])), 0, sin(float(one[2]))) * float(one[1]) * 0.5
		kit.tube(at - half, at + half, 0.045, 7, steel, PlaceKit.SATIN)
	kit.box(Vector3(0.05, 0.04, -0.6), Vector3(0.3, 0.05, 0.22), GarageKit.RUST, PlaceKit.SATIN, Basis(Vector3.UP, 0.5))
	# A hacksaw next to them.
	kit.bar(Vector3(0.15, 0.03, 0.12), Vector3(0.55, 0.03, 0.2), 0.025, GarageKit.IRON, PlaceKit.METAL)
	kit.bar(Vector3(0.17, 0.03, 0.03), Vector3(0.57, 0.03, 0.11), 0.012, steel, PlaceKit.METAL)
	kit.bar(Vector3(0.03, 0.03, 0.04), Vector3(0.16, 0.03, 0.08), 0.045, RED)


## Flat sleeves of cardboard, one on the other, and a bit of tape.
static func _draw_sleeves(kit: PlaceKit) -> void:
	for i in 2:
		kit.to = Transform3D(Basis(Vector3.UP, 0.12 - 0.3 * i), Vector3(3.5 - 0.06 * i, 0.06 + 0.12 * i, 3.75))
		kit.box(Vector3.ZERO, Vector3(0.95, 0.11, 1.9), Color("a8845a").lightened(0.07 * i), PlaceKit.MATTE, Basis.IDENTITY, 0.01)
		kit.box(Vector3(0, 0.057, 0), Vector3(0.1, 0.008, 1.92), Color("c9b48a"))
		kit.box(Vector3(0, 0.0, -0.99), Vector3(0.9, 0.012, 0.14), Color("96744c"), PlaceKit.MATTE, Basis(Vector3.RIGHT, 0.5))
	kit.to = Transform3D.IDENTITY


## A cardboard box whose flaps stand open, with the foam that lay around the canopy.
static func _draw_box(kit: PlaceKit) -> void:
	var card := Color("ab875c")
	kit.to = Transform3D(Basis(Vector3.UP, 0.35), Vector3(-3.95, 0, -0.35))
	var size := Vector3(0.75, 0.5, 0.6)
	kit.box(Vector3(0, 0.02, 0), Vector3(size.x, 0.04, size.z), card.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * size.x * 0.5, size.y * 0.5, 0), Vector3(0.02, size.y, size.z), card)
		kit.box(Vector3(0, size.y * 0.5, side * size.z * 0.5), Vector3(size.x, size.y, 0.02), card.darkened(0.08))
		var out := Basis(Vector3.BACK, -side * 0.6)
		kit.box(Vector3(side * size.x * 0.5, size.y, 0) + out * Vector3(side * 0.14, 0, 0), Vector3(0.28, 0.015, size.z), card.lightened(0.08), PlaceKit.MATTE, out)
	kit.box(Vector3(-0.08, 0.42, 0.04), Vector3(0.6, 0.12, 0.42), FOAM, PlaceKit.MATTE, Basis.from_euler(Vector3(0.15, 0.3, 0.1)), 0.03)
	kit.box(Vector3(0.12, 0.55, -0.06), Vector3(0.44, 0.1, 0.36), FOAM.darkened(0.05), PlaceKit.MATTE, Basis.from_euler(Vector3(-0.2, -0.4, 0.25)), 0.03)
	kit.box(Vector3(0.55, 0.05, 0.42), Vector3(0.42, 0.09, 0.3), FOAM, PlaceKit.MATTE, Basis(Vector3.UP, 0.7), 0.03)
	kit.to = Transform3D.IDENTITY


## An open tray with a wrench beside it, a hammer, and a few bolts.
static func _draw_tools(kit: PlaceKit) -> void:
	var steel := Color("a4a8ad")
	kit.box(Vector3(0, 0.02, 0), Vector3(0.46, 0.03, 0.24), RED, PlaceKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.06, side * 0.12), Vector3(0.46, 0.1, 0.02), RED, PlaceKit.SATIN)
		kit.box(Vector3(side * 0.23, 0.08, 0), Vector3(0.02, 0.14, 0.24), RED, PlaceKit.SATIN)
	kit.bar(Vector3(-0.23, 0.15, 0), Vector3(0.23, 0.15, 0), 0.025, GarageKit.IRON, PlaceKit.METAL)
	kit.bar(Vector3(-0.17, 0.06, -0.04), Vector3(0.15, 0.09, -0.06), 0.03, steel, PlaceKit.SATIN)
	kit.bar(Vector3(-0.14, 0.06, 0.05), Vector3(0.18, 0.08, 0.03), 0.035, GarageKit.AMBER, PlaceKit.SATIN)
	kit.bar(Vector3(0.36, 0.025, -0.12), Vector3(0.42, 0.025, 0.16), 0.035, steel, PlaceKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.36 + 0.022 * side, 0.025, -0.15), Vector3(0.022, 0.035, 0.07), steel, PlaceKit.SATIN)
	kit.bar(Vector3(-0.34, 0.025, 0.14), Vector3(-0.42, 0.025, -0.12), 0.028, CRATE)
	kit.box(Vector3(-0.43, 0.035, -0.14), Vector3(0.13, 0.055, 0.05), GarageKit.IRON, PlaceKit.SATIN, Basis(Vector3.UP, 0.3))
	for at: Vector2 in [Vector2(0.1, 0.24), Vector2(0.18, 0.2), Vector2(-0.06, 0.27), Vector2(0.3, 0.27), Vector2(-0.2, -0.22)]:
		kit.box(Vector3(at.x, 0.015, at.y), Vector3(0.035, 0.03, 0.035), steel, PlaceKit.SATIN, Basis(Vector3.UP, at.x * 9.0))


## A sheet pinned to a board: the ship they want, in thin lines, and a row of boxes to tick.
static func _draw_drawing(kit: PlaceKit) -> void:
	var size := DRAWING_SIZE
	kit.box(Vector3(0, 0, -0.01), Vector3(size.x + 0.08, size.y + 0.08, 0.03), BOARD)
	kit.box(Vector3(0, 0, 0.01), Vector3(size.x, size.y, 0.014), SHEET)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.box(Vector3(x * (size.x * 0.5 - 0.03), y * (size.y * 0.5 - 0.03), 0.02), Vector3(0.03, 0.03, 0.02), RED)
	for slot: String in SHAPES:
		var shape: Array = SHAPES[slot]
		for i in shape.size():
			var a: Vector2 = shape[i]
			var b: Vector2 = shape[(i + 1) % shape.size()]
			kit.bar(Vector3(a.x, a.y + 0.05, 0.021 + _depth(slot)), Vector3(b.x, b.y + 0.05, 0.021 + _depth(slot)), 0.011, LINE)
	for slot in CareerShedShop.ORDER:
		var at := _tick_at(slot)
		for side: float in [-1.0, 1.0]:
			kit.box(at + Vector3(side * 0.05, 0, -0.004), Vector3(0.011, 0.111, 0.008), LINE)
			kit.box(at + Vector3(0, side * 0.05, -0.004), Vector3(0.1, 0.011, 0.008), LINE)
