class_name GarageTransportRoom
## Draws the hold of the player's own transport: calm blue-gray walls with a stripe in their color,
## warm lamps, a window over the whole front, and what the crew needs to live in it. In the space
## of the garage: the ship at the middle, the window towards -z.

const LEFT := -12.3
const RIGHT := 14.1
const FRONT := -16.0
const BACK := 25.4
const HIGH := 10.2
## The window: its sill, its top, and the posts beside the hatch in the middle of it.
const SILL := 1.0
const TOP := 9.0
const POST := 6.0
## Where the walls start to lean in.
const LEAN := 8.0
const WALL := Color("7b8393")
const BASE := Color("30353f")
const RIB := Color("535b6b")
const ROOF := Color("434a58")
const CABIN := Color("6a7282")
const WOOD := Color("8a6648")
const CLOTH := Color("8c4a38")
const LEAF := Color("4f8a56")
const LAMP := Color("ffe6c2")


## What a part of it looks like, by its name.
static func draw(id: String) -> PlaceKit:
	var kit := PlaceKit.new()
	match id:
		"room":
			_draw_walls(kit)
			_draw_front(kit)
			_draw_lamps(kit)
			_draw_cabin(kit)
		"things":
			_draw_floor_lines(kit)
			_draw_corner(kit)
			_draw_cells(kit)
			_draw_cargo(kit)
		"hatch":
			_draw_hatch(kit)
	return kit


# --- The room ---

static func _draw_walls(kit: PlaceKit) -> void:
	var long := BACK - FRONT
	var middle := (BACK + FRONT) * 0.5
	for side: float in [-1.0, 1.0]:
		var x := LEFT if side < 0.0 else RIGHT
		kit.box(Vector3(x + side * 0.5, HIGH * 0.5, middle), Vector3(1.0, HIGH, long), WALL)
		kit.box(Vector3(x - side * 0.05, 0.45, middle), Vector3(0.1, 0.9, long), BASE)
		kit.box(Vector3(x - side * 0.03, 3.5, middle), Vector3(0.06, 0.5, long), Color(0.85, 0.85, 0.85), GarageKit.YOURS)
		kit.cut([Vector2(x, LEAN), Vector2(x - side * 2.2, HIGH), Vector2(x, HIGH)], Vector3(0, 0, middle), long, ROOF)
		kit.box(Vector3(x - side * 0.1, LEAN - 0.1, middle), Vector3(0.2, 0.14, long - 1.0), LAMP, PlaceKit.glow(1.8))
		for z in ribs():
			kit.box(Vector3(x - side * 0.14, LEAN * 0.5, z), Vector3(0.28, LEAN, 0.5), RIB)
	kit.box(Vector3((LEFT + RIGHT) * 0.5, HIGH + 0.5, middle), Vector3(RIGHT - LEFT + 2.0, 1.0, long), ROOF)
	kit.box(Vector3((LEFT + RIGHT) * 0.5, HIGH * 0.5, BACK + 0.5), Vector3(RIGHT - LEFT + 2.0, HIGH, 1.0), WALL)
	for z in ribs():
		kit.box(Vector3((LEFT + RIGHT) * 0.5, HIGH - 0.18, z), Vector3(RIGHT - LEFT - 4.2, 0.36, 0.5), RIB)


## Where a rib goes round the hold.
static func ribs() -> Array[float]:
	var found: Array[float] = []
	for k in 8:
		found.append(FRONT + 1.4 + k * 5.2)
	return found


static func _draw_front(kit: PlaceKit) -> void:
	var middle := (LEFT + RIGHT) * 0.5
	var wide := RIGHT - LEFT + 2.0
	kit.box(Vector3(middle, SILL * 0.5, FRONT - 0.3), Vector3(wide, SILL, 0.6), BASE)
	kit.box(Vector3(middle, (TOP + HIGH + 1.0) * 0.5, FRONT - 0.3), Vector3(wide, HIGH + 1.0 - TOP, 0.6), RIB)
	kit.box(Vector3(LEFT - 0.1, HIGH * 0.5, FRONT - 0.3), Vector3(1.8, HIGH, 0.6), RIB)
	kit.box(Vector3(RIGHT + 0.1, HIGH * 0.5, FRONT - 0.3), Vector3(1.8, HIGH, 0.6), RIB)
	for x: float in [-POST, POST]:
		kit.box(Vector3(x, (SILL + TOP) * 0.5, FRONT - 0.25), Vector3(0.4, TOP - SILL, 0.7), RIB)
	kit.box(Vector3(middle, SILL + 0.05, FRONT + 0.1), Vector3(RIGHT - LEFT, 0.1, 0.8), Color("8a94a6"), PlaceKit.SATIN)
	kit.box(Vector3(middle, SILL - 0.3, FRONT + 0.03), Vector3(RIGHT - LEFT, 0.1, 0.06), Color.WHITE, PlaceKit.tinted(1.5))
	kit.box(Vector3(middle, TOP + 0.3, FRONT + 0.05), Vector3(RIGHT - LEFT - 1.0, 0.12, 0.12), LAMP, PlaceKit.glow(1.6))


static func _draw_lamps(kit: PlaceKit) -> void:
	for x: float in [-4.6, 6.4]:
		for z: float in [-7.0, 3.4, 13.8]:
			kit.box(Vector3(x, HIGH - 0.16, z), Vector3(1.1, 0.32, 3.6), GarageKit.DEEP)
			kit.box(Vector3(x, HIGH - 0.34, z), Vector3(0.86, 0.06, 3.3), LAMP, PlaceKit.glow(2.4))


## The crew sleeps in a cabin behind the bench. One of its corners is cut off for the bench.
static func _draw_cabin(kit: PlaceKit) -> void:
	var high := 4.4
	var shape: PackedVector2Array = [Vector2(LEFT, 8.26), Vector2(-7.0, 13.56), Vector2(-7.0, BACK), Vector2(LEFT, BACK)]
	var lying := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	kit.cut(shape, Vector3(0, high * 0.5, 0), high, CABIN, PlaceKit.MATTE, lying)
	kit.cut(shape, Vector3(0, high + 0.06, 0), 0.12, RIB, PlaceKit.MATTE, lying)
	for z: float in [16.0, 21.0]:
		kit.box(Vector3(-6.98, 2.3, z), Vector3(0.06, 1.1, 1.8), Color("ffcf90"), PlaceKit.glow(1.1))
	# A rail round its roof.
	for h: float in [4.95, 5.4]:
		kit.bar(Vector3(LEFT + 0.2, h, 8.7), Vector3(-7.1, h, 13.8), 0.05, Color("9aa4b4"))
		kit.bar(Vector3(-7.1, h, 13.8), Vector3(-7.1, h, BACK - 0.1), 0.05, Color("9aa4b4"))
	for k in 5:
		kit.bar(Vector3(-7.1, 4.5, 13.8 + k * 2.8), Vector3(-7.1, 5.4, 13.8 + k * 2.8), 0.06, Color("9aa4b4"))


## The middle of the window in its frame, which slides up over the hull. Its middle is at 0.
static func _draw_hatch(kit: PlaceKit) -> void:
	var wide := POST * 2.0 - 0.3
	var high := TOP - SILL + 0.1
	var frame := Color("8a94a6")
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (wide * 0.5 - 0.1), 0, 0), Vector3(0.3, high, 0.16), frame, PlaceKit.SATIN)
		kit.box(Vector3(0, side * (high * 0.5 - 0.1), 0), Vector3(wide, 0.3, 0.16), frame, PlaceKit.SATIN)


# --- What stands in it ---

## The way out from the stand to the hatch.
static func _draw_floor_lines(kit: PlaceKit) -> void:
	for x: float in [-3.6, 3.6]:
		kit.box(Vector3(x, 0.01, -10.2), Vector3(0.12, 0.012, 9.6), Color("d8dde6"))
	kit.box(Vector3(0, 0.01, -15.0), Vector3(7.32, 0.012, 0.12), GarageKit.AMBER)


## Where they sit together in the evening: a sofa and a table on a rug, and a lamp. A plant
## stands beside the cups.
static func _draw_corner(kit: PlaceKit) -> void:
	var rug: Array[Vector2] = [Vector2(2.1, 0.0), Vector2(2.1, 0.03), Vector2(0, 0.03)]
	kit.turned(rug, Vector3(8.2, 0, -2.2), 28, CLOTH)
	# The sofa looks at the ship.
	kit.box(Vector3(9.2, 0.24, -2.2), Vector3(1.0, 0.36, 2.6), BASE, PlaceKit.MATTE, Basis.IDENTITY, 0.04)
	kit.box(Vector3(9.62, 0.66, -2.2), Vector3(0.26, 0.72, 2.6), Color(0.62, 0.62, 0.62), GarageKit.YOURS, Basis.IDENTITY, 0.08)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(9.12, 0.48, -2.2 + side * 0.53), Vector3(0.8, 0.18, 1.02), Color(0.74, 0.74, 0.74), GarageKit.YOURS, Basis.IDENTITY, 0.06)
		kit.box(Vector3(9.2, 0.5, -2.2 + side * 1.2), Vector3(0.9, 0.46, 0.24), Color(0.62, 0.62, 0.62), GarageKit.YOURS, Basis.IDENTITY, 0.06)
	kit.box(Vector3(7.5, 0.46, -2.2), Vector3(0.9, 0.07, 1.6), WOOD, PlaceKit.MATTE, Basis.IDENTITY, 0.02)
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.7, 0.7]:
			kit.box(Vector3(7.5 + x, 0.23, -2.2 + z), Vector3(0.07, 0.42, 0.07), WOOD.darkened(0.35))
	# Two mugs, a book and a lamp.
	for mug: Array in [[Vector3(7.4, 0.49, -2.65), Color("e8e2d4")], [Vector3(7.62, 0.49, -1.7), Color("d8a030")]]:
		kit.tube(mug[0], (mug[0] as Vector3) + Vector3(0, 0.13, 0), 0.055, 8, mug[1])
	kit.box(Vector3(7.5, 0.52, -2.16), Vector3(0.26, 0.05, 0.36), Color("3a62b0"))
	var lamp := Vector3(9.5, 0, -0.5)
	kit.tube(lamp, lamp + Vector3(0, 0.05, 0), 0.24, 12, BASE)
	kit.bar(lamp, lamp + Vector3(0, 1.3, 0), 0.05, Color("9aa4b4"), PlaceKit.METAL)
	kit.tube(lamp + Vector3(0, 1.15, 0), lamp + Vector3(0, 1.5, 0), 0.26, 12, Color("ffd9a0"), PlaceKit.glow(1.7), 0.18)
	_draw_plant(kit, Vector3(13.2, 0, 8.0), 1.0)


static func _draw_plant(kit: PlaceKit, at: Vector3, size: float) -> void:
	kit.tube(at, at + Vector3(0, 0.42, 0) * size, 0.2 * size, 8, Color("b8684a"), PlaceKit.MATTE, 0.27 * size)
	for i in 9:
		var a := TAU * i / 9.0
		var out := 0.5 if i % 3 else 0.2
		var tip := at + Vector3(cos(a) * out, 1.05 + 0.3 * ((i * 2) % 3), sin(a) * out) * size
		var knee := at.lerp(tip, 0.6) + Vector3(0, 0.12, 0) * size
		kit.tube(at + Vector3(0, 0.4, 0) * size, knee, 0.03 * size, 4, LEAF.darkened(0.2), PlaceKit.MATTE, 0.09 * size)
		kit.tube(knee, tip, 0.09 * size, 4, LEAF, PlaceKit.MATTE, 0.01)


## The power for the way there: five cells on the wall beside the window.
static func _draw_cells(kit: PlaceKit) -> void:
	var x := RIGHT - 0.55
	kit.box(Vector3(x, 0.2, -5.0), Vector3(1.0, 0.4, 5.4), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(x, 3.0, -5.0), Vector3(1.0, 0.24, 5.4), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	for i in 5:
		var at := Vector3(x, 0, -7.1 + i * 1.05)
		kit.tube(at + Vector3(0, 0.4, 0), at + Vector3(0, 2.88, 0), 0.26, 12, Color("e8a030"), PlaceKit.glow(0.5))
		for h: float in [0.5, 1.64, 2.78]:
			kit.tube(at + Vector3(0, h - 0.1, 0), at + Vector3(0, h + 0.1, 0), 0.36, 12, GarageKit.STEEL, PlaceKit.SATIN)


## Crates with a strap round each, and a chest of drawers by the wall.
static func _draw_cargo(kit: PlaceKit) -> void:
	for one: Array in [[Vector3(-11.3, 0, -7.4), Vector3(1.3, 1.0, 1.3), WOOD], [Vector3(-11.3, 1.0, -7.4), Vector3(1.1, 0.8, 1.1), Color("5f6b52")], [Vector3(12.9, 0, 9.6), Vector3(1.4, 1.1, 1.4), Color("5f6b52")], [Vector3(12.9, 0, 11.6), Vector3(1.4, 0.8, 1.4), WOOD]]:
		var at: Vector3 = one[0]
		var size: Vector3 = one[1]
		kit.box(at + Vector3(0, size.y * 0.5, 0), size, one[2], PlaceKit.MATTE, Basis.IDENTITY, 0.04)
		kit.box(at + Vector3(0, size.y * 0.5, 0), Vector3(size.x + 0.03, size.y + 0.03, 0.12), GarageKit.AMBER)
	var chest := Vector3(13.4, 0, 13.4)
	kit.box(chest + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 1.5), Color(0.8, 0.8, 0.8), GarageKit.YOURS, Basis.IDENTITY, 0.05)
	for i in 3:
		kit.box(chest + Vector3(-0.41, 0.26 + i * 0.25, 0), Vector3(0.02, 0.03, 1.2), GarageKit.DARK)
