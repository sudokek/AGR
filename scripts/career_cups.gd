class_name CareerCups
extends Node3D
## The cups of a season in the campaign's hall: six trophies on a stair, three small ones, two
## middle ones and the great one on top. A trophy is a dark shape until the player has won it.
## Under each hangs a plate with its maps and what it takes to race there, and along the foot are
## the small races without a fee. It looks along its own +z.

## Where the plates hang, by their middle, and how far to the side of it their trophies stand, so
## that none is in front of the plates behind it.
const PLATES: Array[Vector3] = [Vector3(-2.6, 0.95, 1.3), Vector3(0, 0.95, 1.3), Vector3(2.6, 0.95, 1.3), Vector3(-1.4, 2.15, 0.5), Vector3(1.4, 2.15, 0.5), Vector3(0, 3.35, -0.3)]
const ASIDE: Array[float] = [-0.5, 0.0, 0.42, -0.5, 0.62, 0.0]
const PLATE := Vector2(1.98, 1.0)
## The stair: how far each step reaches to the sides, its top, its front and the foot of its front.
const STEPS: Array[Array] = [[4.15, 0.4, 2.0, 0.0], [3.95, 1.5, 1.26, 0.4], [2.7, 2.7, 0.46, 1.5], [1.2, 3.9, -0.34, 2.7]]
const BACK := -1.3
const TALL: Array[float] = [0.9, 0.86, 0.9, 1.0, 1.0, 1.6]
const METALS: Array[Color] = [Color("c07a40"), Color("cfe8f5"), Color("ff6ac8"), Color("4fb4d8"), Color("b9c2ce"), Color("ffcf5a")]
const UNLIT := Color("3f4652")

## How far the player has come: 0 in the corner, 1 in the bay, 2 in the middle.
var step := 0
var look: GarageLook
## Something about the courses of the maps is new, for the notes.
var planned := Callable()
var _poor := false
var _board := Node3D.new()
var _tiles: Array[Dictionary] = []
var _trophies: Array[Node3D] = []
var _picked := -1
var _shine: SpotLight3D

static var _shapes := {}


# --- What a cup is to the player ---

## "won", "raced", "in", "open", "short" (of money) or "busy" (in another).
static func state_of(cup: Dictionary) -> String:
	if cup.id == Career.now.cup:
		return "in"
	if cup.id in Career.now.cups_done:
		return "won" if cup.id in Career.now.cups_won else "raced"
	if Career.now.cup != "":
		return "busy"
	return "open" if Career.fee(cup.id) <= Career.now.money else "short"


## Where the eye lands: on the best cup, or on the last small race if they can't enter any.
static func first_pick() -> int:
	var best := best_cup()
	return best if state_of(Career.CUPS[best]) in ["in", "open"] else Career.CUPS.size() + mini(Career.now.runts, Career.RUNTS.size() - 1)


## The cup the player is in, or the best one they can enter, or else the first that is left.
static func best_cup() -> int:
	for wanted: String in ["in", "open", "short"]:
		var i := Career.CUPS.rfind_custom(func(cup: Dictionary) -> bool: return state_of(cup) == wanted) if wanted == "open" else Career.CUPS.find_custom(func(cup: Dictionary) -> bool: return state_of(cup) == wanted)
		if i >= 0:
			return i
	return 0


## The next plate in a direction, or -1 past the edge. The small races come after the cups.
static func next_cup(index: int, way: Vector2i) -> int:
	var best := -1
	var near := INF
	for i in Career.CUPS.size() + Career.RUNTS.size():
		var gap := (place_of(i) - place_of(index)) * Vector2(1, -1)
		var ahead := gap.dot(Vector2(way))
		var aside := absf(gap.dot(Vector2(way).orthogonal()))
		if ahead > 0.4 and (way.y != 0 or aside < 0.4) and ahead + aside * 1.2 < near:
			near = ahead + aside * 1.2
			best = i
	return best


## Where a cup or a small race is on the stair, across and up.
static func place_of(index: int) -> Vector2:
	if index < PLATES.size():
		return Vector2(PLATES[index].x, PLATES[index].y)
	return Vector2((index - PLATES.size() - 1) * 2.6, 0.2)


# --- The stair ---

func _ready() -> void:
	_poor = step == 0
	_add_stair()
	add_child(_board)
	for i in Career.CUPS.size():
		_add_trophy(i)
		look.add_thing("board", i, self, AABB(PLATES[i] - Vector3(PLATE.x, PLATE.y, 0.2) * 0.5, Vector3(PLATE.x, PLATE.y, 0.3)), GarageKit.frame(self, PLATES[i], PLATE + Vector2(0.08, 0.08), 0.05))
		look.add_thing("board", i, _trophies[i], AABB(Vector3(-0.4, 0, -0.3) * TALL[i], Vector3(0.8, 1.0, 0.6) * TALL[i]))
	for i in Career.RUNTS.size():
		var sign_at := _sign_place(i)
		var holder := Node3D.new()
		holder.transform = sign_at
		add_child(holder)
		look.add_thing("board", PLATES.size() + i, holder, AABB(Vector3(-1.2, -0.2, -0.1), Vector3(2.4, 0.4, 0.3)), GarageKit.frame(holder, Vector3(0, 0, 0.03), Vector2(2.36, 0.4), 0.04))
	look.add_thing("board", -1, self, AABB(Vector3(-4.2, 0, BACK), Vector3(8.4, 5.4, 3.4)))
	GarageKit.lamp(self, Vector3(-1.5, 6.6, 6.5), Vector3(0, 2.0, 0), GarageKit.WARM, 5.5 if _poor else 6.0, 12.0, 48.0)
	_shine = GarageKit.lamp(self, Vector3(0, 6.5, 3.2), Vector3.ZERO, Color("fff4e0"), 0.0, 8.0, 13.0, false, 0.6)


func _add_stair() -> void:
	var kit := PlaceKit.new()
	var side: Color = [Color("6b5c42"), Color("39404d"), Color("262b35")][step]
	var top: Color = [Color("8a7a58"), Color("4a5160"), Color("39404d")][step]
	var trim: Color = [Color("a4906a"), Color.WHITE, GarageKit.GOLD][step]
	var trim_look: Vector2 = [PlaceKit.MATTE, PlaceKit.tinted(1.4), PlaceKit.glow(1.5)][step]
	for one: Array in STEPS:
		var wide: float = one[0]
		var high: float = one[1]
		var front: float = one[2]
		var foot: float = one[3]
		kit.box(Vector3(0, (high + foot) * 0.5, (front + BACK) * 0.5), Vector3(wide * 2.0, high - foot, front - BACK), side, PlaceKit.MATTE if _poor else PlaceKit.SATIN)
		kit.box(Vector3(0, high + 0.02, (front + BACK) * 0.5), Vector3(wide * 2.0 + 0.06, 0.05, front - BACK + 0.06), top, PlaceKit.MATTE if _poor else PlaceKit.SATIN)
		kit.box(Vector3(0, high - 0.01, front + 0.04), Vector3(wide * 2.0 + 0.1, 0.06, 0.05), trim, trim_look)
	if step < 2:
		# In the middle of the hall the crowd is behind it.
		kit.box(Vector3(0, 3.1, BACK - 0.5), Vector3(9.4, 6.2, 0.2), Color("4c4636") if _poor else GarageKit.PANEL, PlaceKit.MATTE if _poor else PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	GarageKit.put(kit, self)


## The signs of the small races lean back on the lowest step.
static func _sign_place(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3((i - 1) * 2.6, 0.24, 2.12))


# --- The trophies ---

func _add_trophy(i: int) -> void:
	var node := Node3D.new()
	node.position = Vector3(PLATES[i].x + ASIDE[i], PLATES[i].y + 0.6, PLATES[i].z - 0.42)
	add_child(node)
	_trophies.append(node)
	for lit: bool in [false, true]:
		var made := MeshInstance3D.new()
		made.mesh = _trophy(i, lit)
		made.material_override = GarageKit.paint()
		made.scale = Vector3.ONE * TALL[i]
		made.name = "Lit" if lit else "Dark"
		node.add_child(made)


static func _trophy(i: int, lit: bool) -> Mesh:
	var id := "%d %s" % [i, lit]
	if not _shapes.has(id):
		var kit := PlaceKit.new()
		_draw_trophy(kit, i, METALS[i] if lit else UNLIT, Vector2(1.0, 0.95) if lit else PlaceKit.SATIN)
		_shapes[id] = kit.mesh()
	return _shapes[id]


## The trophy of the greatest cup on a stand of its own.
static func great_trophy() -> Node3D:
	var node := Node3D.new()
	var last := Career.CUPS.size() - 1
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 1.0), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(0, 0.95, 0), Vector3(1.04, 0.06, 1.04), GarageKit.GOLD, PlaceKit.glow(1.5))
	GarageKit.put(kit, node)
	var made := MeshInstance3D.new()
	made.mesh = _trophy(last, true)
	made.material_override = GarageKit.paint()
	made.position.y = 1.0
	made.scale = Vector3.ONE * TALL[last]
	node.add_child(made)
	GarageKit.lamp(node, Vector3(-1.5, 5.5, 3.5), Vector3(0, 1.8, 0), Color("fff4e0"), 7.0, 9.0, 22.0, false, 0.6)
	return node


## Each one meter high and with a look of its own: a plain cup, ice, a ring, a wave, one with
## heavy handles, and a world with a ring round it.
static func _draw_trophy(kit: PlaceKit, i: int, metal: Color, shine: Vector2) -> void:
	kit.box(Vector3(0, 0.05, 0), Vector3(0.46, 0.1, 0.46), Color("1d2027"), PlaceKit.SATIN, Basis.IDENTITY, 0.02)
	match i:
		0:
			_turn(kit, [Vector2(0.15, 0.1), Vector2(0.06, 0.2), Vector2(0.07, 0.36), Vector2(0.24, 0.5), Vector2(0.3, 0.98), Vector2(0.24, 0.98), Vector2(0.18, 0.6), Vector2(0, 0.56)], 6, metal, shine)
			for side: float in [-1.0, 1.0]:
				_line(kit, [Vector3(side * 0.26, 0.86, 0), Vector3(side * 0.44, 0.86, 0), Vector3(side * 0.44, 0.6, 0), Vector3(side * 0.23, 0.56, 0)], 0.055, metal, shine)
		1:
			_turn(kit, [Vector2(0.2, 0.1), Vector2(0.17, 0.2), Vector2(0, 0.24)], 6, metal.darkened(0.3), shine)
			for shard: Array in [[Vector3(0, 0.12, 0), Vector3(0, 0.98, 0), 0.15], [Vector3(-0.1, 0.12, 0.06), Vector3(-0.3, 0.72, 0.1), 0.1], [Vector3(0.1, 0.12, 0.05), Vector3(0.27, 0.6, 0.08), 0.09], [Vector3(0.05, 0.12, -0.1), Vector3(0.14, 0.78, -0.2), 0.09]]:
				var from: Vector3 = shard[0]
				var till: Vector3 = shard[1]
				kit.tube(from, from.lerp(till, 0.78), shard[2], 6, metal, shine)
				kit.tube(from.lerp(till, 0.78), till, shard[2], 6, metal, shine, 0.012)
		2:
			_turn(kit, [Vector2(0.17, 0.1), Vector2(0.06, 0.17), Vector2(0.06, 0.28), Vector2(0, 0.28)], 10, metal, shine)
			_hoop(kit, Vector3(0, 0.63, 0), 0.32, 0.1, Basis.IDENTITY, metal, shine)
			_hoop(kit, Vector3(0, 0.63, 0), 0.17, 0.05, Basis.IDENTITY, metal, shine)
		3:
			_turn(kit, [Vector2(0.17, 0.1), Vector2(0.07, 0.18), Vector2(0.07, 0.26), Vector2(0, 0.26)], 10, metal, shine)
			kit.cut([Vector2(-0.4, 0.24), Vector2(0.4, 0.24), Vector2(0.4, 0.34), Vector2(0.16, 0.4), Vector2(0.05, 0.54), Vector2(0.09, 0.7), Vector2(0.23, 0.78), Vector2(0.38, 0.74), Vector2(0.3, 0.92), Vector2(0.08, 0.99), Vector2(-0.14, 0.9), Vector2(-0.27, 0.68)], Vector3(0, 0, -0.08), 0.16, metal, shine)
		4:
			_turn(kit, [Vector2(0.2, 0.1), Vector2(0.13, 0.18), Vector2(0.13, 0.4), Vector2(0.3, 0.56), Vector2(0.33, 0.96), Vector2(0.26, 0.96), Vector2(0.22, 0.62), Vector2(0, 0.58)], 8, metal, shine)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.47, 0.76, 0), Vector3(0.12, 0.42, 0.18), metal, shine, Basis.IDENTITY, 0.02)
				for h: float in [0.62, 0.88]:
					kit.box(Vector3(side * 0.37, h, 0), Vector3(0.14, 0.07, 0.12), metal, shine)
		5:
			_turn(kit, [Vector2(0.21, 0.1), Vector2(0.09, 0.17), Vector2(0.05, 0.3), Vector2(0.06, 0.42), Vector2(0.15, 0.52), Vector2(0, 0.5)], 12, metal, shine)
			var ball: Array[Vector2] = []
			for k in 9:
				var a := -PI * 0.5 + PI * k / 8.0
				ball.append(Vector2(cos(a) * 0.24, 0.72 + sin(a) * 0.24))
			kit.turned(ball, Vector3.ZERO, 14, metal, shine)
			_hoop(kit, Vector3(0, 0.72, 0), 0.39, 0.045, Basis(Vector3(0, 0, 1), 0.35) * Basis(Vector3.RIGHT, PI * 0.42), metal, shine)


static func _turn(kit: PlaceKit, shape: Array[Vector2], sides: int, metal: Color, shine: Vector2) -> void:
	kit.turned(shape, Vector3.ZERO, sides, metal, shine)


static func _line(kit: PlaceKit, spots: Array[Vector3], thick: float, metal: Color, shine: Vector2) -> void:
	for i in spots.size() - 1:
		kit.bar(spots[i], spots[i + 1], thick, metal, shine)


static func _hoop(kit: PlaceKit, middle: Vector3, radius: float, thick: float, turn: Basis, metal: Color, shine: Vector2) -> void:
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1.15) / 20.0
		kit.bar(middle + turn * Vector3(cos(a), sin(a), 0) * radius, middle + turn * Vector3(cos(b), sin(b), 0) * radius, thick, metal, shine)


## Lights the trophy over the plate the player looks at, or none with -1.
func pick(index: int) -> void:
	_picked = index if index < _trophies.size() else -1
	_show_trophies()
	if _picked >= 0:
		var at := _trophies[_picked].position + Vector3(0, TALL[_picked] * 0.5, 0)
		_shine.position = at + Vector3(-0.6, 3.6, 3.6)
		_shine.basis = Basis.looking_at(at - _shine.position, Vector3.UP)
	_shine.light_energy = 7.0 if _picked >= 0 else 0.0


func _show_trophies() -> void:
	for i in _trophies.size():
		var lit: bool = i == _picked or state_of(Career.CUPS[i]) == "won"
		_trophies[i].get_node("Lit").visible = lit
		_trophies[i].get_node("Dark").visible = not lit


func _process(delta: float) -> void:
	for i in _trophies.size():
		var node := _trophies[i]
		node.rotation.y = fposmod(node.rotation.y + delta * 0.9, TAU) if i == _picked else lerp_angle(node.rotation.y, 0.0, minf(delta * 5.0, 1.0))


# --- The plates ---

## Shows the cups as they are now.
func refresh() -> void:
	for old in _board.get_children():
		_board.remove_child(old)
		old.queue_free()
	_tiles.clear()
	var kit := PlaceKit.new()
	var names: Array[Label3D] = []
	for i in Career.CUPS.size():
		names.append(_fill_plate(kit, Career.CUPS[i], PLATES[i]))
	_fit(names, PLATE.x - 0.2)
	for i in Career.RUNTS.size():
		_fill_sign(kit, Career.RUNTS[i], i)
	GarageKit.put(kit, _board)
	GaragePlans.prepare(_tiles.map(func(tile: Dictionary) -> String: return tile.path), _on_plan)
	_show_trophies()


## A cup's name, its maps, and what it takes to race there or what came of it. Returns the name.
func _fill_plate(kit: PlaceKit, cup: Dictionary, at: Vector3) -> Label3D:
	var state := state_of(cup)
	var dim := state in ["raced", "busy"]
	var paper := Color("8c8470" if dim else "c2b79a") if _poor else Color("2c323d" if dim else "505a6c")
	if state == "in":
		paper = Color("dccb98") if _poor else Color("6e5630")
	kit.box(at, Vector3(PLATE.x, PLATE.y, 0.06), paper, PlaceKit.MATTE if _poor else PlaceKit.SATIN, Basis.IDENTITY, 0.02)
	var ink := Color("201d18") if _poor else Color(1, 1, 1, 0.65 if dim else 0.96)
	var left := at + Vector3(-PLATE.x * 0.5 + 0.1, 0, 0.05)
	var title := PlaceKit.words(_board, cup.name, Transform3D(Basis.IDENTITY, left + Vector3(0, 0.34, 0)), 0.19, ink, _poor, HORIZONTAL_ALIGNMENT_LEFT)
	var maps := Career.tracks_of(cup.id)
	for k in maps.size():
		var over: bool = state in ["won", "raced"] or state == "in" and k < Career.now.cup_race
		_add_tile(left + Vector3(0.16 + k * 0.365, 0.01, 0), 0.325, maps[k], over, state == "in" and k == Career.now.cup_race)
	var fee := Career.fee(cup.id)
	var says: String = {"won": "Won", "raced": "Raced", "in": "Race %d of %d" % [Career.now.cup_race + 1, maps.size()]}.get(state, "Entry %s" % Career.count(fee) if fee else "Free entry")
	var color := ink
	if state in ["won", "in"]:
		color = Color("5a2a04") if _poor else GarageKit.GOLD
	elif state == "short":
		color = Color("8a2010") if _poor else Color("ff9a80")
	PlaceKit.words(_board, says, Transform3D(Basis.IDENTITY, left + Vector3(0, -0.35, 0)), 0.14, color, _poor, HORIZONTAL_ALIGNMENT_LEFT)
	return title


func _fill_sign(kit: PlaceKit, runt: Dictionary, i: int) -> void:
	var open: bool = i <= Career.now.runts
	var there := _sign_place(i)
	var paper := (Color("c2b79a") if _poor else Color("505a6c")).darkened(0.0 if open else 0.4)
	kit.box(there.origin, Vector3(2.3, 0.34, 0.05), paper, PlaceKit.MATTE, there.basis, 0.01)
	var ink := Color("201d18") if _poor else Color(1, 1, 1, 0.92 if open else 0.45)
	PlaceKit.words(_board, runt.name, there * Transform3D(Basis.IDENTITY, Vector3(-1.05, 0, 0.04)), 0.15, ink, _poor, HORIZONTAL_ALIGNMENT_LEFT)
	PlaceKit.words(_board, Career.count(runt.prize), there * Transform3D(Basis.IDENTITY, Vector3(1.05, 0, 0.04)), 0.15, ink, _poor, HORIZONTAL_ALIGNMENT_RIGHT)


## Makes all of them smaller by the same share until the longest fits.
static func _fit(labels: Array[Label3D], wide: float) -> void:
	var share := 1.0
	for label in labels:
		share = minf(share, wide / (ThemeDB.fallback_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size))
	for label in labels:
		label.pixel_size *= share


## A map on a plate: the colors of its sky, and its course.
func _add_tile(at: Vector3, wide: float, id: String, over: bool, next: bool) -> void:
	var kit := PlaceKit.new()
	var path := Career.track_path(id)
	var clear: Array = Scenery.LOOKS.get(GarageHall.world_of(path), Scenery.LOOKS.canyon).clear
	var sky := (clear[0] as Color).lerp(clear[1], 0.4)
	kit.box(at, Vector3(wide, wide, 0.02), sky.lerp(Color("3a3f48"), 0.75) if over else sky, PlaceKit.glow(0.4 if over else 0.8))
	if next:
		kit.box(at + Vector3(0, 0, -0.015), Vector3(wide + 0.06, wide + 0.06, 0.02), GarageKit.GOLD, PlaceKit.glow(2.0))
	GarageKit.put(kit, _board, false)
	_tiles.append({"at": at, "wide": wide, "path": path, "over": over, "drawn": false})


func _on_plan(path: String) -> void:
	if not is_inside_tree():
		return
	planned.call()
	for tile in _tiles:
		if tile.path == path and not tile.drawn:
			_draw_plan(tile)


func _draw_plan(tile: Dictionary) -> void:
	tile.drawn = true
	var line := GaragePlans.of(tile.path)
	var kit := PlaceKit.new()
	var wide: float = tile.wide * 0.74
	var from: Vector3 = tile.at + Vector3(-wide * 0.5, wide * 0.5, 0.016)
	var color := Color("9aa0a8") if tile.over else Color.WHITE
	for i in range(0, line.size() - 1, 2):
		var a := line[i]
		var b := line[mini(i + 2, line.size() - 1)]
		if a.distance_to(b) > 0.002:
			kit.bar(from + Vector3(a.x, -a.y, 0) * wide, from + Vector3(b.x, -b.y, 0) * wide, tile.wide * 0.05, color, PlaceKit.glow(0.7 if tile.over else 1.3), 0.008)
	GarageKit.put(kit, _board, false)
