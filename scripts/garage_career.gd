class_name GarageCareer
extends Node3D
## What only the campaign has in its garage: the bench with the upgrades, the screen drivers
## call on, the cups, the other ships, the big screen and the way out. It shows
## the career as it is; refresh() after something changed. Whoever builds the campaign's page
## says what each spot tells and does, with GarageLook.add_spot().

const BENCH := Vector3(-9.0, 0, 10.5)
const CALL := Vector3(8.6, 0, -5.6)
const BOARD := Vector3(12.4, 0, 3.0)
const EXIT := Vector3(-1.5, 0, 24.0)
## Where the other ships stand in the corner, the bay and the middle.
const PARKED: Array[Array] = [
	[Vector3(-7.5, 0, -14.0), Vector3(-7.0, 0, -25.0), Vector3(-7.0, 0, -36.0)],
	[Vector3(-7.5, 0, -14.0), Vector3(-7.0, 0, -25.0), Vector3(-7.0, 0, -36.0)],
	[Vector3(-10.0, 0, -21.0), Vector3(10.0, 0, -21.0), Vector3(-10.0, 0, -31.0)],
]
## How high the other ships stand (m).
const PARKED_HIGH := 0.78
## The things of the way out, in the order of their index.
const DOOR := 0
const LEVEL := 1
const PAPERS := 2
const LEVELS := ["easy", "medium", "hard"]
## As GaragePlace.SPOTS. The names are only what is there; say more with add_spot().
const SPOTS := {
	"door": {"name": "Next race", "swing": true},
	"ship": {"name": "Repairs", "eye": [Vector3(3.7, 2.7, 7.0), Vector3(4.2, 3.2, 8.7), Vector3(4.4, 3.9, 9.4)], "aim": [Vector3(1.7, 1.75, 0.1), Vector3(1.8, 2.0, 0.1), Vector3(1.9, 2.5, 0.1)]},
	"bench": {
		"name": "Upgrades", "eye": Vector3(-5.75, 2.35, 7.25), "aim": Vector3(-8.9, 1.62, 10.4), "fov": 46.0, "turn": 0.0, "soft": 9.0,
		"left": "exit", "right": "parts", "tag": Vector3(-9.0, 2.0, 9.0)},
	"call": {
		"name": "Calls", "eye": [Vector3(6.4, 1.6, -2.2), Vector3(6.2, 1.95, -1.6), Vector3(6.0, 2.15, -1.0)], "aim": [Vector3(7.45, 1.5, -5.4), Vector3(7.5, 1.8, -5.4), Vector3(7.45, 2.0, -5.4)], "fov": 46.0, "turn": -0.6, "soft": 9.0,
		"left": "door", "right": "board", "up": "screen", "down": "ship", "across": false, "tag": [Vector3(8.6, 2.7, -5.6), Vector3(8.8, 3.2, -5.6), Vector3(8.9, 3.7, -5.6)]},
	"board": {
		"name": "Cups", "eye": Vector3(3.9, 2.95, 6.3), "aim": Vector3(12.4, 2.6, 4.95), "fov": 42.0, "turn": -1.0, "soft": 11.0,
		"left": "call", "right": "exit", "tag": Vector3(12.0, 3.2, 1.0)},
	"exit": {
		"name": "Way out", "eye": Vector3(-1.5, 2.0, 15.6), "aim": Vector3(-1.5, 1.8, 24.0), "fov": 40.0, "turn": -0.8, "soft": 14.0,
		"left": "board", "right": "bench", "tag": Vector3(-1.5, 2.6, 23.0)},
	"screen": {
		"name": "Standings", "turn": -0.8, "left": "hangar", "right": "call", "down": "door", "strip": false},
	"hangar": {
		"name": "Your ships", "eye": Vector3(5.4, 2.9, 7.4), "aim": Vector3(2.5, 1.75, 0), "fov": 46.0, "turn": -0.8, "soft": 16.0,
		"left": "parts", "right": "door", "down": "parts", "tag": [Vector3(-7.5, 1.6, -13.0), Vector3(-7.5, 3.4, -13.0), Vector3(-10.0, 4.0, -20.0)]},
}

var place: GaragePlace
var feed := GarageFeed.new()
var cups := CareerCups.new()
## Who works on the ship, and with what.
var work: GarageWork
## The next race's map, for the feed.
var _next := {}
var _step := 0
var _poor := false
var _bench: Array[Node3D] = []
var _call_face: MeshInstance3D
var _call_small: Array[MeshInstance3D] = []
var _call_light: OmniLight3D
var _parked: Array[Node3D] = []
var _arm := Node3D.new()


## A garage for the career as it is now: which place in the hall it is, the world of the next
## race outside, and all of the career's own things in it. Add the GaragePlace to the scene;
## this is its child. `track` is the id of the next race's map.
static func garage(kind: String, track: String) -> GaragePlace:
	var path := Career.track_path(track)
	var map := map_of(path)
	var made := GarageCareer.new()
	var what := {"world": GarageHall.world_of(path), "planet": map.get("planet", ""), "track": path, "teams": first_racers(), "screen": made.feed.get_texture()}
	made.place = GaragePlace.make(kind, Career.now.ship, what)
	made.place.team = str(Career.now.get("racer", ""))
	made.place.ready.connect(func() -> void: made.place.add_child(made))
	var picture := "res://assets/loading/%s.webp" % track
	made._next = {"name": map.get("name", Career.track_name(track)), "planet": map.get("planet", ""), "picture": load(picture) if ResourceLoader.exists(picture) else null}
	return made.place


## What MapList knows about a map, or {}.
static func map_of(path: String) -> Dictionary:
	for map: Dictionary in MapList.all():
		if map.path == path:
			return map
	return {}


## The first of the season that aren't the player, for the places of the teams.
static func first_racers(most := 9) -> Array:
	return Career.ranked(Career.now.points).map(func(row: Array) -> String: return row[0]).filter(func(id: String) -> bool: return id != Career.YOU).slice(0, most)


func _ready() -> void:
	_step = mini(GaragePlace.LOOKS.keys().find(place.kind), 2)
	_poor = _step == 0
	# The crane in the corner stands in front of the TV's lower left.
	feed.strip_on_top = _poor
	add_child(feed)
	_add_bench()
	_add_call()
	_add_board()
	_add_exit()
	_add_parked()
	for id: String in SPOTS:
		place.look.add_spot(id, place.spot_for(SPOTS[id]))
	place.look.add_spot("screen", place.hall.screen_pose().merged({"tag": GarageNotes.BY_STRIP}))
	place.look.add_spot("bench", {"count": ShipTune.STATS.size()})
	place.look.add_spot("call", {"count": func() -> int: return mini(Career.now.messages.size(), _call_small.size())})
	place.look.add_spot("exit", {"count": 3})
	place.look.add_spot("board", {"next": CareerCups.next_cup, "first": func(_way: Vector2i) -> int: return CareerCups.first_pick(), "pose": _pose_of_cup})
	place.look.add_spot("hangar", {"count": func() -> int: return mini(Career.now.hangar.size() + 1, room()), "pose": _pose_beside})
	place.look.add_thing("screen", -1, place.hall.screen, GarageHall.SCREEN_BOX)
	place.look.moved.connect(_on_moved)
	work = GarageWork.make(place)
	add_child(work)
	refresh()
	# What flies about isn't in the way for long.
	var loose: Array[Node] = [place.ship, work]
	for one in place._drones:
		loose.append(one.node)
	place.look.bumps = GarageBumps.of(place, place.ship.position, 24.0, loose)


func _on_moved(spot: String, index: int) -> void:
	feed.table = spot == "screen"
	cups.pick(index if spot == "board" else -1)
	if spot == "call":
		show_caller(index)


## Draws everything that shows a state again.
func refresh() -> void:
	place.show_ship(Career.now.ship, Career.owns)
	place.ship.show_damage(Career.now.missing, Career.now.wrecked)
	work.refresh()
	feed.show_season(_next, _step)
	_fill_bench()
	cups.refresh()
	_fill_parked()
	show_caller(0)
	show_level()


func _process(_delta: float) -> void:
	var ringing: bool = not Career.now.duel.is_empty()
	_call_light.light_energy = 1.2 + 1.4 * maxf(sin(Time.get_ticks_msec() * 0.004), 0.0) if ringing else 0.8
	_call_light.light_color = GarageKit.GOLD if ringing else Color("9ac8ff")


static func _wipe(node: Node3D) -> void:
	for old in node.get_children():
		node.remove_child(old)
		old.queue_free()


func _pick(spot: String, index: int, node: Node3D, box: AABB, frame: Node3D = null) -> void:
	place.look.add_thing(spot, index, node, box, frame)


func _node(at: Vector3, turn: float) -> Node3D:
	var made := Node3D.new()
	made.position = at
	made.rotation.y = turn
	add_child(made)
	return made


# --- The bench: upgrades ---

func _add_bench() -> void:
	var node := _node(BENCH, PI * 0.75)
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 0.92, 0), Vector3(5.6, 0.12, 1.2), Color("8a7a58") if _poor else GarageKit.STEEL, PlaceKit.MATTE if _poor else PlaceKit.SATIN, Basis.IDENTITY, 0.03)
	if _poor:
		for x: float in [-1.9, 1.9]:
			kit.box(Vector3(x, 0.43, 0), Vector3(1.0, 0.86, 1.0), Color("6a5a40"), PlaceKit.MATTE, Basis.IDENTITY, 0.04)
			kit.box(Vector3(x, 0.43, 0.51), Vector3(1.02, 0.12, 0.03), Color("3a3226"))
	else:
		for x: float in [-2.6, 0.0, 2.6]:
			kit.box(Vector3(x, 0.43, 0), Vector3(0.3, 0.86, 1.0), GarageKit.PANEL, PlaceKit.SATIN)
		kit.box(Vector3(0, 0.5, -0.4), Vector3(5.4, 0.8, 0.1), Color("2b303a"))
		kit.box(Vector3(0, 2.4, -0.62), Vector3(5.6, 3.0, 0.1), GarageKit.PANEL, PlaceKit.SATIN, Basis.IDENTITY, 0.03)
		kit.box(Vector3(0, 3.92, -0.4), Vector3(5.4, 0.08, 0.3), GarageKit.WARM, PlaceKit.glow(2.6))
		kit.box(Vector3(0, 0.99, 0.55), Vector3(5.6, 0.03, 0.06), Color.WHITE, PlaceKit.tinted(1.2))
	GarageKit.put(kit, node)
	GarageKit.lamp(node, Vector3(0, 3.8, 1.6), Vector3(0, 1.0, 0), Color("ffe8c8"), 2.4 if _poor else 4.0, 6.0, 60.0, false, 0.3)
	for i in ShipTune.STATS.size():
		var one := Node3D.new()
		one.position = Vector3((i - 2.5) * 0.9, 0.98, 0.0)
		node.add_child(one)
		_bench.append(one)
		_pick("bench", i, one, AABB(Vector3(-0.42, -0.1, -0.5), Vector3(0.84, 1.1, 1.0)), GarageKit.frame_round(one, Vector2(0.76, 0.72)))
	_pick("bench", -1, node, AABB(Vector3(-2.8, 0, -0.7), Vector3(5.6, 2.8, 1.4)))


## Each upgrade is a device of its own with five cells, as many of them lit as it has steps.
func _fill_bench() -> void:
	var stats := ShipTune.STATS.keys()
	for i in stats.size():
		if _bench[i].has_node("Device"):
			_bench[i].get_node("Device").free()
		var has: int = Career.now.upgrades[stats[i]]
		var kit := PlaceKit.new()
		kit.box(Vector3(0, 0.1, 0), Vector3(0.7, 0.2, 0.66), Color("2b303a"), PlaceKit.SATIN, Basis.IDENTITY, 0.03)
		for k in Career.STEPS:
			kit.box(Vector3((k - 2) * 0.12, 0.1, 0.34), Vector3(0.085, 0.11, 0.04), GarageKit.GOLD if k < has else Color("4a5160"), PlaceKit.glow(2.4) if k < has else PlaceKit.SATIN)
		_draw_device(kit, stats[i], Color("9aa3b5") if has else Color("6d7588"), has > 0)
		GarageKit.put(kit, _bench[i]).name = "Device"


## What each upgrade looks like: a turbine, pistons, a fuel cell, a gyro, side jets and plates.
static func _draw_device(kit: PlaceKit, stat: String, metal: Color, lit: bool) -> void:
	var c := Vector3(0, 0.46, 0)
	var bright := Color.WHITE if lit else Color("8a8f98")
	var shine := GarageKit.YOURS if lit else PlaceKit.SATIN
	match stat:
		"speed":
			kit.tube(c + Vector3(0, 0, -0.26), c + Vector3(0, 0, 0.2), 0.23, 12, metal, PlaceKit.METAL, 0.16)
			for i in 8:
				var a := TAU * i / 8.0
				kit.bar(c + Vector3(0, 0, 0.22), c + Vector3(cos(a) * 0.15, sin(a) * 0.15, 0.22), 0.035, bright, shine)
			kit.box(c + Vector3(0, -0.22, 0), Vector3(0.2, 0.1, 0.3), metal.darkened(0.4))
		"accel":
			for x: float in [-0.17, 0.0, 0.17]:
				var up := 0.1 if x == 0.0 else 0.0
				kit.tube(Vector3(x, 0.2, 0), Vector3(x, 0.52, 0), 0.07, 8, metal, PlaceKit.METAL)
				kit.tube(Vector3(x, 0.52, 0), Vector3(x, 0.66 + up, 0), 0.035, 8, bright, shine)
				kit.box(Vector3(x, 0.68 + up, 0), Vector3(0.12, 0.05, 0.12), metal, PlaceKit.METAL)
		"boost":
			kit.tube(Vector3(0, 0.2, 0), Vector3(0, 0.74, 0), 0.13, 10, bright, PlaceKit.tinted(1.6) if lit else PlaceKit.glow(0.6))
			for h: float in [0.24, 0.48, 0.74]:
				kit.tube(Vector3(0, h - 0.03, 0), Vector3(0, h + 0.03, 0), 0.19, 10, metal, PlaceKit.METAL)
			for a: float in [0.0, 2.1, 4.2]:
				kit.bar(Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), Vector3(cos(a) * 0.17, 0.74, sin(a) * 0.17), 0.03, metal, PlaceKit.METAL)
		"handling":
			for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)]:
				for i in 16:
					var a := TAU * i / 16.0
					var b := TAU * (i + 1) / 16.0
					kit.bar(c + turn * Vector3(cos(a), sin(a), 0) * 0.23, c + turn * Vector3(cos(b), sin(b), 0) * 0.23, 0.035, metal, PlaceKit.METAL)
			kit.box(c, Vector3(0.15, 0.15, 0.15), bright, shine, Basis(Vector3(1, 1, 0).normalized(), 0.7), 0.03)
		"strafe":
			kit.box(c, Vector3(0.24, 0.3, 0.3), metal, PlaceKit.METAL, Basis.IDENTITY, 0.05)
			kit.box(c + Vector3(0, -0.2, 0), Vector3(0.14, 0.14, 0.2), metal.darkened(0.4))
			for x: float in [-1.0, 1.0]:
				kit.tube(c + Vector3(x * 0.12, 0, 0), c + Vector3(x * 0.3, 0, 0), 0.07, 10, bright, shine, 0.13)
		"armor":
			kit.box(c + Vector3(0, -0.2, -0.02), Vector3(0.34, 0.14, 0.4), metal.darkened(0.4))
			for k in 3:
				kit.cut([Vector2(-0.24, 0.16), Vector2(0.24, 0.16), Vector2(0.24, -0.08), Vector2(0, -0.26), Vector2(-0.24, -0.08)], c + Vector3(0, 0.05, -0.16 + k * 0.14), 0.06, metal if k < 2 else bright, PlaceKit.METAL if k < 2 else shine)


# --- The screen drivers call on ---

func _add_call() -> void:
	var node := _node(CALL, -0.36)
	var kit := PlaceKit.new()
	var size: float = [1.05, 1.5, 1.9][_step]
	var high: float = [1.55, 1.9, 2.1][_step]
	var edge := Color("4a4438") if _poor else GarageKit.PANEL
	if _poor:
		# On a drum, with an aerial and a cable of its own.
		kit.tube(Vector3(0.1, 0, -0.1), Vector3(0.1, 0.92, -0.1), 0.42, 12, Color("5a6a4a"))
		for h: float in [0.2, 0.7]:
			kit.tube(Vector3(0.1, h, -0.1), Vector3(0.1, h + 0.05, -0.1), 0.44, 12, Color("46523a"))
		kit.bar(Vector3(0.3, high + 0.4, -0.2), Vector3(0.62, high + 1.1, -0.2), 0.03, Color("9aa0a8"))
		kit.cable(Vector3(0.1, 0.95, -0.5), Vector3(2.4, 0.02, -2.2), 0.35, 0.04, GaragePlace.BLACK)
	else:
		kit.box(Vector3(0, 0.15, -0.35), Vector3(1.6, 0.3, 1.0), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
		kit.bar(Vector3(0, 0.3, -0.45), Vector3(0, high, -0.3), 0.22, GarageKit.STEEL, PlaceKit.SATIN)
		kit.box(Vector3(0, 0.95, 0.12), Vector3(1.5, 0.08, 0.5), GarageKit.PANEL, PlaceKit.SATIN, Basis(Vector3.RIGHT, 0.35), 0.02)
		kit.box(Vector3(0, high + size * 0.5 + 0.16, -0.1), Vector3(size, 0.06, 0.1), Color.WHITE, PlaceKit.tinted(2.0))
	kit.box(Vector3(0, high, -0.12), Vector3(size + 0.2, size + 0.2, 0.22), edge, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(0, high, 0.0), Vector3(size + 0.04, size + 0.04, 0.02), Color("0c1420"), PlaceKit.glow(0.5))
	var small := size * 0.42
	for i in Career.MOST_MESSAGES:
		var at := Vector3(size * 0.5 + 0.2 + small * 0.5, high + size * 0.5 - small * 0.5 - i * (small + 0.09), -0.02)
		kit.box(at + Vector3(0, 0, -0.07), Vector3(small + 0.08, small + 0.08, 0.12), edge, PlaceKit.SATIN, Basis.IDENTITY, 0.02)
		kit.box(at, Vector3(small, small, 0.01), Color("0c1420"), PlaceKit.glow(0.5))
		_call_small.append(PlaceKit.picture(node, null, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.02)), Vector2.ONE * small, 0.75, false))
		_pick("call", i, node, AABB(at - Vector3(small, small, 0.2) * 0.5, Vector3(small, small, 0.3)), GarageKit.frame(node, at + Vector3(0, 0, 0.03), Vector2.ONE * (small + 0.07), 0.025))
	GarageKit.put(kit, node)
	_call_face = PlaceKit.picture(node, null, Transform3D(Basis.IDENTITY, Vector3(0, high, 0.03)), Vector2.ONE * size, 1.1, true)
	_call_light = GarageKit.bulb(node, Vector3(0, high, 1.0), Color("9ac8ff"), 1.0, 5.0)
	_pick("call", -1, node, AABB(Vector3(-size * 0.6, 0.6, -0.4), Vector3(size * 1.2, high, 0.8)))


## Puts whoever sent this message on the screen.
func show_caller(index: int) -> void:
	var said: Array = Career.now.messages
	for i in _call_small.size():
		_put_face(_call_small[i], said[i][0] if i < said.size() else "")
	_put_face(_call_face, said[index][0] if index < said.size() else "")


static func _put_face(on: MeshInstance3D, id: String) -> void:
	on.visible = id != ""
	if on.visible:
		var paint: BaseMaterial3D = on.mesh.surface_get_material(0)
		paint.albedo_texture = Portraits.of(id)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR


# --- The stair with the cups ---

func _add_board() -> void:
	cups.step = _step
	cups.look = place.look
	cups.planned = place.notes.redraw_plans
	cups.position = BOARD
	cups.rotation.y = -PI / 2.0
	add_child(cups)


## From where the picked one is seen best: a little closer to it, on its way up the stair.
func _pose_of_cup(index: int) -> Dictionary:
	var at := CareerCups.place_of(index)
	var out: Vector2 = Vector2(at.x, at.y - 1.75)
	return {"eye": Vector3(3.9, 2.9 + out.y * 0.45, 6.6 + out.x * 0.35), "aim": Vector3(12.4, 2.65 + out.y * 0.6, 5.0 + out.x * 0.5)}


# --- The way out ---

func _add_exit() -> void:
	var node := _node(EXIT, PI)
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 1.8, -0.7), Vector3(9.0, 3.6, 1.2), GarageKit.PANEL, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
	kit.box(Vector3(0, 3.8, -0.7), Vector3(9.4, 0.4, 1.6), GarageKit.DARK)
	# The door, with a green sign over it.
	kit.box(Vector3(-3.3, 1.25, -0.08), Vector3(1.5, 2.5, 0.1), GarageKit.DARK)
	kit.box(Vector3(-3.3, 1.2, -0.02), Vector3(1.26, 2.3, 0.08), Color("6a7486"), PlaceKit.SATIN, Basis.IDENTITY, 0.02)
	kit.box(Vector3(-2.82, 1.15, 0.05), Vector3(0.08, 0.3, 0.08), Color("c8ced8"), PlaceKit.METAL)
	kit.box(Vector3(-3.3, 1.75, 0.03), Vector3(0.6, 0.5, 0.03), Color("9ad8b0"), PlaceKit.glow(1.1))
	kit.box(Vector3(-3.3, 2.78, 0.0), Vector3(1.3, 0.34, 0.12), Color("2fbf6a"), PlaceKit.glow(1.3))
	# The switch for how good the others are.
	kit.box(Vector3(0.0, 1.45, -0.04), Vector3(1.3, 1.3, 0.14), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.04)
	for k in 3:
		var a := (k - 1) * 0.85
		kit.box(Vector3(sin(a) * 0.62, 1.3 + cos(a) * 0.62, 0.05), Vector3(0.09, 0.09, 0.04), [Color("6ad88a"), GarageKit.GOLD, Color("ff6a50")][k], PlaceKit.glow(1.6))
	# A locker with the papers.
	kit.box(Vector3(3.4, 1.2, 0.0), Vector3(1.0, 2.2, 0.3), GarageKit.STEEL, PlaceKit.SATIN, Basis.IDENTITY, 0.03)
	for h: float in [1.9, 1.98, 2.06]:
		kit.box(Vector3(3.4, h, 0.16), Vector3(0.5, 0.03, 0.02), GarageKit.DARK)
	kit.box(Vector3(3.76, 1.2, 0.18), Vector3(0.05, 0.26, 0.06), Color("c8ced8"), PlaceKit.METAL)
	GarageKit.put(kit, node)
	PlaceKit.words(node, "EXIT", Transform3D(Basis.IDENTITY, Vector3(-3.3, 2.78, 0.07)), 0.2, Color.WHITE)
	GarageKit.lamp(node, Vector3(0, 3.7, 2.6), Vector3(0, 1.2, 0), Color("e8f0ff"), 2.6, 7.0, 62.0)
	_arm.position = Vector3(0.0, 1.3, 0.05)
	node.add_child(_arm)
	var arm := PlaceKit.new()
	arm.tube(Vector3(0, 0, -0.02), Vector3(0, 0, 0.08), 0.13, 12, Color("8a93a5"), PlaceKit.METAL)
	arm.bar(Vector3(0, 0, 0.08), Vector3(0, 0.42, 0.08), 0.06, Color("c8ced8"), PlaceKit.METAL)
	arm.box(Vector3(0, 0.46, 0.08), Vector3(0.14, 0.14, 0.12), GarageKit.AMBER, PlaceKit.SATIN, Basis.IDENTITY, 0.03)
	GarageKit.put(arm, _arm)
	var spots: Array[Vector3] = [Vector3(-3.3, 1.5, 0.12), Vector3(0.0, 1.45, 0.14), Vector3(3.4, 1.2, 0.24)]
	var sizes: Array[Vector2] = [Vector2(1.6, 3.05), Vector2(1.45, 1.45), Vector2(1.14, 2.34)]
	for i in spots.size():
		_pick("exit", i, node, AABB(spots[i] - Vector3(sizes[i].x, sizes[i].y, 0.4) * 0.5, Vector3(sizes[i].x, sizes[i].y, 0.8)), GarageKit.frame(node, spots[i], sizes[i], 0.04))
	_pick("exit", -1, node, AABB(Vector3(-4.5, 0, -1.2), Vector3(9.0, 3.8, 1.6)))


## Points the switch at how good the others are.
func show_level() -> void:
	_arm.rotation.z = -(LEVELS.find(Settings.of("difficulty")) - 1) * 0.85


# --- The other ships ---

## Where they stand: where the room says, or else in one of PARKED.
func _berths() -> Array:
	return place.hall.parked if place.hall.parked else PARKED[_step]


func _add_parked() -> void:
	for at: Vector3 in _berths():
		var node := _node(at, 0.0)
		_parked.append(node)
		_pick("hangar", _parked.size() - 1, node, AABB(Vector3(-3, 0, -3.4), Vector3(6, 2.8, 6.8)))


## Where to look at one of the other ships from, over the player's own.
func _pose_beside(index: int) -> Dictionary:
	var at: Vector3 = _berths()[clampi(index, 0, _parked.size() - 1)]
	var left := at.x < 0.0
	return GarageShip.nearer({"eye": at + Vector3(6.0 if left else -5.4, 3.1, 8.5), "aim": at + Vector3(2.9 if left else 1.4, 1.8, 0)}, PARKED_HIGH, at)


## How many there is room for.
func room() -> int:
	return _parked.size()


## A ship on two blocks in each place that has one.
func _fill_parked() -> void:
	for i in _parked.size():
		var node := _parked[i]
		_wipe(node)
		var kit := PlaceKit.new()
		GarageKit.corners(kit, 5.2, 6.4, Color("c8b890") if _poor else Color.WHITE, PlaceKit.MATTE if _poor else PlaceKit.tinted(0.5))
		if i < Career.now.hangar.size():
			var other: Dictionary = Career.now.hangar[i]
			var there := GarageShip.new()
			there.high = PARKED_HIGH
			there.heading = -1.25 if node.position.x < 0.0 else 1.25
			node.add_child(there)
			there.show_ship(other.ship)
			there.show_damage(other.missing, other.wrecked)
			for z: float in [-1.4, 1.4]:
				kit.box(Basis(Vector3.UP, there.heading) * Vector3(0, 0.38, z), Vector3(1.5, 0.76, 0.5), Color("3a404c"), PlaceKit.SATIN, Basis(Vector3.UP, there.heading), 0.06)
			GarageKit.lamp(node, Vector3(1.5, 6.0, 3.0), Vector3(0, 0.8, 0), GarageKit.WARM, 4.0, 9.0, 36.0, false, 0.6)
		GarageKit.put(kit, node)
