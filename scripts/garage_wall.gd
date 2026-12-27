class_name GarageWall
extends Node3D
## The parts wall: parts of every kind, hung up by their noses. The player's own are in the colors
## of their ship, the others are dark shapes, and the one on the ship is missing. It looks along
## its own +z.

## What there is, by name. The first is wire on posts, with only a few of the others on it.
const KINDS := {
	"wire": {"wide": 6.6, "high": 3.3, "wire": true},
	"wall": {"wide": 11.0, "high": 6.2},
	"wide": {"wide": 12.0, "high": 6.6},
}
## The rows from the top.
const ROWS: Array[String] = ["wings", "body", "nose", "cockpit", "engine", "mount"]
const DIM := ["2a2f3a", "242832", "1c1f27", "323846", "232833", "1c1f27", "2a2f3a", "2a2f3a"]
const DIM_OLD := ["4a4f58", "3e434c", "26282e", "5a5248", "3a4654", "2a2c32", "4a4f58", "4a4f58"]
## How many hang side by side at least where they only fill three rows.
const FEWEST := 8
## How many hang in one row at most, and how many on wire that aren't the player's.
const MOST := 12
const MOST_OTHERS := 9

var kind := {}
## Those that hang there now, {slot, id, node, box}, the box in the wall's own space.
var _parts: Array[Dictionary] = []
## All that ever hung there, by slot and id.
var _made := {}
## Whether what comes off the racers' own ships is left out.
var _only_old := false
var _sign: Label3D
var _words := ""
var _dim: ShaderMaterial

static var _bracket: Mesh


static func make(which: String, words := "") -> GarageWall:
	var made := GarageWall.new()
	made.kind = KINDS[which]
	made._words = words
	return made


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var kit := PlaceKit.new()
	if kind.has("wire"):
		_add_wire(kit)
	else:
		_add_shelves(kit)
	GarageKit.put(kit, self)
	_dim = ShipPaint.from_tones(DIM_OLD if kind.has("wire") else DIM, {})


## The box to click on, for GarageLook.add_thing().
func box() -> AABB:
	return AABB(Vector3(-kind.wide * 0.5, 0, -0.5), Vector3(kind.wide, kind.high + 0.8, 1.2))


## Wire on posts, with one lamp.
func _add_wire(kit: PlaceKit) -> void:
	var wide: float = kind.wide
	var high: float = kind.high
	for x: float in [-wide * 0.5, 0.0, wide * 0.5]:
		kit.bar(Vector3(x, 0, 0), Vector3(x, high, 0), 0.1, GarageKit.RUST)
		kit.box(Vector3(x, 0.05, 0.2), Vector3(0.5, 0.1, 1.1), Color("3a3a3c"))
	for i in 13:
		kit.bar(Vector3(-wide * 0.5, 0.5 + i * 0.23, 0), Vector3(wide * 0.5, 0.5 + i * 0.23, 0), 0.018, Color("6d7176"))
	for i in 28:
		var x := lerpf(-wide * 0.5, wide * 0.5, i / 27.0)
		kit.bar(Vector3(x, 0.5, 0), Vector3(x, high - 0.05, 0), 0.018, Color("6d7176"))
	GarageKit.lamp(self, Vector3(1.5, 4.4, 3.4), Vector3(0, 1.4, 0), Color("ffe2b8"), 5.0, 8.0, 50.0, false, 0.4)


func _add_shelves(kit: PlaceKit) -> void:
	var wide: float = kind.wide
	var high: float = kind.high
	kit.box(Vector3(0, high * 0.5, -0.2), Vector3(wide, high, 0.3), GarageKit.PANEL, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.box(Vector3(0, high + 0.4, -0.2), Vector3(wide, 0.8, 0.34), Color(0.9, 0.9, 0.9), GarageKit.YOURS)
	kit.box(Vector3(0, 0.32, 0.12), Vector3(wide, 0.5, 0.5), GarageKit.DARK)
	for row in ROWS.size():
		kit.box(Vector3(0, _row_high(row) - 0.45, 0.0), Vector3(wide - 0.4, 0.05, 0.16), Color("6d7686"), PlaceKit.SATIN)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(x * wide, high * 0.5, -0.1), Vector3(0.3, high + 0.8, 0.6), Color("555e6e"), PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(0, high - 0.08, 0.12), Vector3(wide - 0.8, 0.07, 0.14), GarageKit.WARM, PlaceKit.glow(3.0))
	_sign = PlaceKit.words(self, _words, Transform3D(Basis.IDENTITY, Vector3(0, high + 0.4, 0.0)), 0.5, Color.WHITE, true)
	GarageKit.lamp(self, Vector3(0, high + 0.6, 4.6), Vector3(0, 2.8, 0), GarageKit.WARM, 3.4, 10.0, 62.0)


## What stands over it, such as the ship's name and number.
func say(words: String) -> void:
	_words = words
	if _sign:
		_sign.text = words


func _row_high(row: int) -> float:
	return 5.75 - row * 0.96


func _part(slot: String, id: String) -> Dictionary:
	var key := slot + " " + id
	if _made.has(key):
		return _made[key]
	var shape := GarageShip.part("%s_%s" % [slot, id])
	var stand_in := shape == null
	if stand_in:
		if _bracket == null:
			_bracket = _bracket_mesh()
		shape = _bracket
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if stand_in:
		made.material_override = GarageKit.paint()
	add_child(made)
	_made[key] = {"slot": slot, "id": id, "node": made, "box": AABB(), "stand_in": stand_in}
	return _made[key]


## Which parts hang there: all that are the player's, as far as there is room, and others from all
## over the list.
func _choose(owned: Callable) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	var left := []
	for slot in ROWS:
		var ids: Array = ShipBuild.SLOTS[slot].keys()
		if _only_old:
			ids = ids.filter(func(id: String) -> bool: return not ShipBuild.is_from_racer(slot, id))
		var has: Array = ids.filter(func(id: String) -> bool: return owned.call(slot, id)) if owned.is_valid() else []
		var others: Array = ids.filter(func(id: String) -> bool: return not id in has)
		has = has.slice(-MOST)
		if kind.has("wire"):
			left.append_array(others.map(func(id: String) -> Array: return [slot, id]))
			others = []
		others = _spread(others, MOST - has.size())
		for id: String in ids:
			if id in has or id in others:
				chosen.append(_part(slot, id))
	for one: Array in _spread(left, MOST_OTHERS):
		chosen.append(_part(one[0], one[1]))
	return chosen


## At most so many of these, evenly from the first to the last.
static func _spread(from: Array, most: int) -> Array:
	return from if from.size() <= most else range(most).map(func(i: int) -> Variant: return from[i * from.size() / most])


## An engine position without an arm of its own is a bracket.
static func _bracket_mesh() -> Mesh:
	var kit := PlaceKit.new()
	var steel := Color("8a93a5")
	for x: float in [-1.0, 1.0]:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			kit.bar(Vector3(x + cos(a) * 0.62, 0, sin(a) * 0.62), Vector3(x + cos(b) * 0.62, 0, sin(b) * 0.62), 0.16, steel, PlaceKit.METAL)
	kit.bar(Vector3(-0.4, 0, 0), Vector3(0.4, 0, 0), 0.2, steel.darkened(0.3), PlaceKit.METAL)
	return kit.mesh()


## Shows the wall for a ship. `owned` is a Callable (slot, id) for which parts are the player's,
## or left out if all of them are. `out` is a part that hangs on the crane, as [slot, id].
func show_parts(ship: Dictionary, owned := Callable(), out := []) -> void:
	var mine := ShipPaint.from_tones(ShipPaint.PARTS_PAINT, ship)
	var parts_ship := not GarageShip.is_ready_made(ship)
	var shown: Array[Dictionary] = []
	for one: Dictionary in _made.values():
		(one.node as Node3D).hide()
	_parts = _choose(owned)
	for one in _parts:
		var node: MeshInstance3D = one.node
		var has: bool = not owned.is_valid() or owned.call(one.slot, one.id)
		var gone: bool = parts_ship and ship[one.slot] == one.id or out == [one.slot, one.id]
		if not one.stand_in:
			node.material_override = mine if has else _dim
		node.visible = not gone
		if node.visible:
			shown.append(one)
	if kind.has("wire"):
		_hang_wire(shown)
	else:
		_hang_rows()


## On shelves each part has its own place, a row for each slot.
func _hang_rows() -> void:
	for row in ROWS.size():
		var row_parts := _parts.filter(func(one: Dictionary) -> bool: return one.slot == ROWS[row])
		var gap: float = (kind.wide - 0.6) / row_parts.size()
		for i in row_parts.size():
			_hang(row_parts[i], Vector3((i - (row_parts.size() - 1) * 0.5) * gap, _row_high(row), 0.12), Vector2(gap * 0.86, 0.8))


## On wire they fill three rows from the left. An even number of them, as there is a post in the
## middle.
func _hang_wire(shown: Array[Dictionary]) -> void:
	var across := maxi(ceili(shown.size() / 6.0) * 2, FEWEST)
	var gap: float = (kind.wide - 0.6) / across
	for k in shown.size():
		_hang(shown[k], Vector3((k % across - (across - 1) * 0.5) * gap, 2.75 - (k / across) * 0.85, 0.12), Vector2(gap * 0.86, 0.72))


## Hung up by its nose, seen from above.
func _hang(one: Dictionary, at: Vector3, room: Vector2) -> void:
	var node: MeshInstance3D = one.node
	var size := node.mesh.get_aabb()
	var fit := minf(minf(room.x / maxf(size.size.x, 0.1), room.y / maxf(size.size.z, 0.1)), 0.5)
	var turn := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * fit)
	node.transform = Transform3D(turn, at - turn * size.get_center() + Vector3(0, 0, size.size.y * fit * 0.5))
	one.box = AABB(at - Vector3(room.x, room.y, 0.1) * 0.5, Vector3(room.x, room.y, 0.5))


## The part along a line of sight as {slot, id, at}, `at` in the world, or {}.
func part_at(from: Vector3, way: Vector3) -> Dictionary:
	for one in _parts:
		if (one.node as Node3D).visible and GarageLook.ray_to(self, one.box, from, way) < INF:
			return {"slot": one.slot, "id": one.id, "at": to_global((one.box as AABB).get_center() - Vector3(0, one.box.size.y * 0.5, 0))}
	return {}
