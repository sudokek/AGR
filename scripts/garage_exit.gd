class_name GarageExit
## The way out of the campaign's race hall, as part of the building: in a room of its own the
## doors go through its back wall, and in the big hall they are in a house that is as deep as it
## looks. Behind EXIT there is a lit corridor, behind RESTART the room with the records of
## careers. It is drawn in the space of GarageCareer's node for it, which looks along +z, and
## -z leads inside.

## Where it is, by GaragePlace.LOOKS, and how deep the house is (m), 0 where a wall is there.
const PLACES := {"corner": [24.0, 11.9], "bay": [24.0, 7.0], "middle": [24.0, 7.0], "transport": [25.3, 0.0], "flagship": [25.9, 0.0]}
const X := -1.5
## The middle of each door, and how wide and high the openings are.
const OUT := -3.3
const RECORDS := 3.4
const OPENING := Vector2(1.36, 2.42)
## The front of the wall, and how thick it is.
const FRONT := -0.1
const THICK := 0.35
const HOUSE := Vector2(6.5, 4.3)
const LIGHT_WALL := Color("8d97a6")
const FLOOR := Color("4a5160")


static func at(kind: String) -> Vector3:
	return Vector3(X, 0, PLACES.get(kind, PLACES.bay)[0])


## A wall from `left` to `right` and up to `high` with room for both doors, for whoever draws a
## room. Its front is at `z` and it is `thick` deep; the doors are where at() puts them.
static func wall_round(kit: PlaceKit, left: float, right: float, low: float, high: float, z: float, thick: float, color: Color) -> void:
	_wall(kit, left, right, low, high, z + thick * 0.5, thick, color, [X - RECORDS, X - OUT])


static func _wall(kit: PlaceKit, left: float, right: float, low: float, high: float, z: float, thick: float, color: Color, doors: Array) -> void:
	var from := left
	for door: float in doors:
		var a := door - OPENING.x * 0.5
		kit.box(Vector3((from + a) * 0.5, (low + high) * 0.5, z), Vector3(a - from, high - low, thick), color, PlaceKit.SATIN)
		kit.box(Vector3(door, (OPENING.y + high) * 0.5, z), Vector3(OPENING.x, high - OPENING.y, thick), color, PlaceKit.SATIN)
		from = a + OPENING.x
	kit.box(Vector3((from + right) * 0.5, (low + high) * 0.5, z), Vector3(right - from, high - low, thick), color, PlaceKit.SATIN)


static func build(kit: PlaceKit, node: Node3D, kind: String) -> void:
	var deep: float = PLACES.get(kind, PLACES.bay)[1]
	if deep > 0.0:
		_house(kit, deep)
	# The rooms start behind the wall.
	var back := FRONT - (THICK if deep > 0.0 else 1.0)
	_corridor(kit, node, back)
	_records(kit, node, back)
	for x: float in [OUT, RECORDS]:
		kit.box(Vector3(x, 0.005, (FRONT + back) * 0.5), Vector3(OPENING.x, 0.02, FRONT - back), FLOOR, PlaceKit.SATIN)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(x + side * (OPENING.x * 0.5 + 0.05), OPENING.y * 0.5 + 0.03, FRONT), Vector3(0.12, OPENING.y + 0.12, 0.14), GarageKit.STEEL, PlaceKit.SATIN)
		kit.box(Vector3(x, OPENING.y + 0.05, FRONT), Vector3(OPENING.x + 0.2, 0.12, 0.14), GarageKit.STEEL, PlaceKit.SATIN)


## Walls all around and a roof with an edge.
static func _house(kit: PlaceKit, deep: float) -> void:
	var w := HOUSE.x
	var h := HOUSE.y
	_wall(kit, -w, w, 0.0, h, FRONT - THICK * 0.5, THICK, GarageKit.PANEL, [OUT, RECORDS])
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (w - THICK * 0.5), h * 0.5, FRONT - deep * 0.5), Vector3(THICK, h, deep), GarageKit.PANEL, PlaceKit.SATIN)
		kit.box(Vector3(side * w, h * 0.5, FRONT - 0.1), Vector3(0.4, h, 0.5), GarageKit.STEEL.darkened(0.3), PlaceKit.SATIN)
		# Windows of the room beside the corridor, on both ends of the house.
		for k in int(deep / 2.4):
			kit.box(Vector3(side * (w + 0.01), 2.0, FRONT - 1.6 - k * 2.4), Vector3(0.04, 1.0, 1.5), GarageKit.WARM, PlaceKit.glow(0.8))
	kit.box(Vector3(0, h * 0.5, FRONT - deep + 0.1), Vector3(w * 2.0, h, 0.2), GarageKit.PANEL, PlaceKit.SATIN)
	kit.box(Vector3(0, h + 0.15, FRONT - deep * 0.5), Vector3(w * 2.0 + 0.5, 0.3, deep + 0.4), GarageKit.DARK)
	kit.box(Vector3(0, h - 0.35, FRONT + 0.03), Vector3(w * 2.0 - 0.6, 0.08, 0.06), GarageKit.LIGHT, PlaceKit.glow(1.0))


## Floor, ceiling and the two long walls of a room from `x0` to `x1` and from z `near` to `far`.
static func _room(kit: PlaceKit, x0: float, x1: float, near: float, far: float, high: float, color: Color) -> void:
	var middle := Vector3((x0 + x1) * 0.5, 0, (near + far) * 0.5)
	var size := Vector3(x1 - x0, 0.0, near - far)
	kit.box(middle + Vector3(0, 0.005, 0), Vector3(size.x, 0.02, size.z), FLOOR, PlaceKit.SATIN)
	kit.box(middle + Vector3(0, high + 0.05, 0), Vector3(size.x + 0.2, 0.1, size.z), color.darkened(0.35))
	kit.box(Vector3(x0 - 0.05, high * 0.5, middle.z), Vector3(0.1, high, size.z), color)
	kit.box(Vector3(x1 + 0.05, high * 0.5, middle.z), Vector3(0.1, high, size.z), color)


## Five meters straight on, and then it goes on to the left, where more light comes from.
static func _corridor(kit: PlaceKit, node: Node3D, back: float) -> void:
	var high := 2.6
	var x0 := OUT - 0.95
	var x1 := OUT + 0.95
	var far := back - 5.4
	_room(kit, x0, x1, back, back - 3.8, high, LIGHT_WALL)
	_room(kit, x0, x1 + 2.0, back - 3.8, far, high, LIGHT_WALL)
	kit.box(Vector3(OUT + 1.0, high * 0.5, far - 0.05), Vector3(4.0, high, 0.1), LIGHT_WALL)
	kit.box(Vector3(x1 + 1.0, high * 0.5, back - 3.75), Vector3(2.0, high, 0.1), LIGHT_WALL.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(OUT + side * 0.93, 1.0, back - 1.9), Vector3(0.03, 0.16, 3.8), Color("2fbf6a"))
	kit.box(Vector3(OUT + 0.4, 1.0, far + 0.02), Vector3(2.6, 0.16, 0.03), Color("2fbf6a"))
	for k in 3:
		kit.box(Vector3(OUT, high - 0.03, back - 0.9 - k * 1.7), Vector3(0.9, 0.05, 0.28), GarageKit.LIGHT, PlaceKit.glow(2.2))
	# Which way it goes on.
	kit.box(Vector3(OUT, 1.75, far + 0.03), Vector3(0.95, 0.42, 0.04), Color("2fbf6a"), PlaceKit.glow(1.2))
	kit.bar(Vector3(OUT - 0.28, 1.75, far + 0.07), Vector3(OUT + 0.28, 1.75, far + 0.07), 0.06, Color.WHITE, PlaceKit.glow(1.2))
	for up: float in [-1.0, 1.0]:
		kit.bar(Vector3(OUT + 0.28, 1.75, far + 0.07), Vector3(OUT + 0.12, 1.75 + up * 0.13, far + 0.07), 0.06, Color.WHITE, PlaceKit.glow(1.2))
	# The door stands open, folded back along the wall.
	_leaf(kit, x0 + 0.1, back)
	GarageKit.bulb(node, Vector3(OUT, 2.2, back - 1.4), Color("e8f0ff"), 1.2, 4.0)
	GarageKit.bulb(node, Vector3(OUT + 0.9, 2.0, back - 4.6), Color("fff0d8"), 1.4, 4.0)


## Shelves with a folder for every career there was, and a table with the one that is open.
static func _records(kit: PlaceKit, node: Node3D, back: float) -> void:
	var high := 2.6
	var far := back - 3.2
	var x0 := RECORDS - 1.3
	var x1 := RECORDS + 1.3
	_room(kit, x0, x1, back, far, high, Color("7a7478"))
	kit.box(Vector3(RECORDS, high * 0.5, far - 0.05), Vector3(2.6, high, 0.1), Color("7a7478"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var colors: Array[Color] = [Color("b04a40"), Color("c8a030"), Color("4a6aa0"), Color("d8dde6"), Color("5a8a6a")]
	for row in 4:
		var y := 0.55 + row * 0.5
		kit.box(Vector3(RECORDS, y, far + 0.2), Vector3(2.5, 0.04, 0.36), GarageKit.STEEL, PlaceKit.SATIN)
		var x := x0 + 0.12
		while x < x1 - 0.15:
			var wide := rng.randf_range(0.05, 0.1)
			var tall := rng.randf_range(0.26, 0.36)
			if rng.randf() < 0.86:
				kit.box(Vector3(x + wide * 0.5, y + 0.02 + tall * 0.5, far + 0.2), Vector3(wide - 0.01, tall, 0.26), colors[rng.randi() % colors.size()])
			x += wide
	kit.box(Vector3(RECORDS, 0.78, back - 1.75), Vector3(1.1, 0.06, 0.6), GarageKit.STEEL, PlaceKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(RECORDS + side * 0.48, 0.38, back - 1.75), Vector3(0.06, 0.76, 0.5), GarageKit.DARK)
	kit.box(Vector3(RECORDS, 0.825, back - 1.72), Vector3(0.44, 0.02, 0.32), Color("f0ece0"), PlaceKit.MATTE, Basis(Vector3.UP, 0.12))
	kit.box(Vector3(RECORDS, high - 0.03, back - 1.6), Vector3(0.9, 0.05, 0.28), Color("ffd8c8"), PlaceKit.glow(2.0))
	_leaf(kit, RECORDS + 0.82, back)
	GarageKit.bulb(node, Vector3(RECORDS, 2.1, back - 1.4), Color("ffc8b0"), 1.4, 3.6)


static func _leaf(kit: PlaceKit, x: float, back: float) -> void:
	kit.box(Vector3(x, OPENING.y * 0.5, back - 0.68), Vector3(0.07, OPENING.y - 0.06, 1.28), Color("6a7486"), PlaceKit.SATIN, Basis.IDENTITY, 0.02)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(x + side * 0.06, 1.1, back - 1.2), Vector3(0.05, 0.28, 0.06), Color("c8ced8"), PlaceKit.METAL)
