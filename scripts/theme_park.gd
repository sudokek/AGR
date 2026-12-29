class_name ThemePark
extends Node3D
## What a theme park has beside the road, for the scenery "park": tents, stalls and rides that
## turn, strings of bulbs along the walls, hoops of light round the road, a frame of steel under
## it where it is high up, the front of the haunted house where a big tunnel begins, with
## ghosts inside, a Ferris wheel without a middle that the road goes through, and fireworks
## where the race ends. The graphics card moves all of it (park.gdshader).
##
## A piece of road with `wheel` has the Ferris wheel round its middle.

const FIREWORKS := preload("res://shaders/fireworks.gdshader")
const GROUND := preload("res://shaders/park_ground.gdshader")
const RED := Color("e8283c")
const CREAM := Color("fff2d8")
const GOLD := Color("ffc21a")
const TEAL := Color("16c0c8")
const PINK := Color("ff4fa8")
const VIOLET := Color("7a3ad8")
const NIGHT := Color("2a2148")
const BULB := Color("ffd890")
## Pairs of colors for stripes.
const STRIPES: Array[Array] = [[RED, CREAM], [TEAL, CREAM], [VIOLET, GOLD], [PINK, CREAM], [Color("2f7ae0"), CREAM], [Color("38b058"), CREAM]]
## The Ferris wheel: how far out its rim is, how far its middle is over the road (m), how many
## cabins it has and how fast it turns (radians a second).
const WHEEL := 186.0
const WHEEL_UP := 62.0
const CABINS := 44
const WHEEL_TURNS := 0.075
## From one lamp behind the walls to the next, and from one hoop of light to the next (m).
const LAMPS := 62.0
const HOOPS := 190.0
const HOOP := 70.0
## From one steel tower under a high road to the next, and how high the road has to be (m).
const TOWERS := 31.0
const HIGH := 12.0
const BAY := 44.0
## The blocks between the paths (m), how wide half a path is, and how far from the road the park
## goes on. The same numbers are in park_ground.gdshader.
const PLOT := 92.0
const PATH := 9.0
const PARK_ENDS := 620.0
const EDGE := 58.0
## How far from the road the city's towers begin and end (m), and which of Metra's they are.
const SKYLINE := Vector2(1150.0, 1900.0)
const CITY: Array[String] = ["needle", "twins", "setback", "drum", "wedge", "stack"]
## Another big coaster for so many meters of road.
const COASTERS := 640.0
const NAMES: Array[String] = ["HOLD MY HAT", "LOST LUNCH", "THE BIG NOPE", "WOBBLER", "DIZZY DORIS", "MOON HOPPER", "LAST SNACK", "NO BRAKES", "GRAVY TRAIN", "KNEE KNOCKER"]
## How many bursts of fireworks there are, and how many sparks in each.
const BURSTS := 14
const SPARKS := 110

## How far off small things are still drawn (m), by the start of their model's name. Everything
## else always is.
const SEEN := {"crowd": 330.0, "post": 650.0, "stall": 900.0, "tree": 800.0, "tent": 1900.0, "carousel": 1500.0, "hall": 2000.0, "lamp": 1100.0, "string": 1300.0, "cabin": 2200.0, "ring": 2200.0, "ship": 1900.0, "beam": 2600.0, "flyer": 2200.0, "fort": 2600.0}

var _scenery: Scenery
var _layout: TrackLayout
var _way: CoasterWay
var _rng := RandomNumberGenerator.new()
## By model: its copies as [places, colors, how they move].
var _copies := {}
var _models := {}


func build(scenery: Scenery) -> void:
	_scenery = scenery
	_layout = scenery.layout
	_way = _layout.coaster()
	_rng.seed = 31
	_make_models()
	_add_wheels()
	_add_haunted()
	_add_gate()
	_add_coasters()
	_add_plots()
	_add_balloons()
	_add_skyline()
	_add_lamps()
	_add_hoops()
	_add_towers()
	for id: String in _copies:
		var all: Array = _copies[id]
		# In bunches that lie together, so that what is far behind the camera isn't drawn.
		var bunches := {}
		var seen := 0.0
		for start: String in SEEN:
			if id.begins_with(start):
				seen = SEEN[start]
		var wide := 1600.0 if seen == 0.0 else clampf(seen * 0.6, 350.0, 900.0)
		for i in all[0].size():
			var at: Vector3 = all[0][i].origin
			bunches.get_or_add(Vector2i(floori(at.x / wide), floori(at.z / wide)), []).append(i)
		for key: Vector2i in bunches:
			var mine: Array = bunches[key]
			var node := MultiMeshInstance3D.new()
			node.set_meta("id", id)
			ToCard.place(node, _models[id], mine.map(func(i: int) -> Transform3D: return all[0][i]), mine.map(func(i: int) -> Color: return all[1][i].srgb_to_linear()), mine.map(func(i: int) -> Color: return all[2][i]))
			node.material_override = Coaster.paint()
			node.extra_cull_margin = 230.0 if id == "cabin" else 130.0 if id == "drop" else 30.0
			if seen > 0.0:
				# Counted from the middle of the bunch.
				node.visibility_range_end = seen + wide * 0.5
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
	_add_fireworks()


## how: where in its movement it starts, how fast, which one, how far. See park.gdshader.
func _put(id: String, at: Transform3D, how := Color(0, 0, 0, 0), color := Color.WHITE) -> void:
	var all: Array = _copies.get_or_add(id, [[], [], []])
	all[0].append(at)
	all[1].append(color)
	all[2].append(how)


# --- The models ---

## A ring of faces round the middle, from one height and width to another: (width, height). With
## two colors every other face has the second. Kind as in the shader; bulbs are counted round it.
static func _round(to: SurfaceTool, from: Vector2, up: Vector2, sides: int, kind: float, colors: Array, bulbs := 0.0) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var c := [Vector3(cos(a) * from.x, from.y, sin(a) * from.x), Vector3(cos(b) * from.x, from.y, sin(b) * from.x), Vector3(cos(b) * up.x, up.y, sin(b) * up.x), Vector3(cos(a) * up.x, up.y, sin(a) * up.x)]
		var normal: Vector3 = Vector3(cos((a + b) * 0.5) * (up.y - from.y), from.x - up.x, sin((a + b) * 0.5) * (up.y - from.y)).normalized()
		var color: Color = colors[i % colors.size()]
		for k: int in [0, 2, 1, 0, 3, 2]:
			to.set_normal(normal)
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(kind, (i + (1.0 if k in [1, 2] else 0.0)) * bulbs / sides))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(c[k])


static func _bar(to: SurfaceTool, from: Vector3, up: Vector3, thick: float, kind: float, color: Color, bulbs := 0.0) -> void:
	var along := up - from
	var side := along.cross(Vector3.RIGHT if absf(along.normalized().x) < 0.8 else Vector3.UP).normalized() * thick * 0.5
	var other := along.cross(side).normalized() * thick * 0.5
	var c := [side + other, side - other, -side - other, -side + other]
	for i in 4:
		var one: Vector3 = c[i]
		var two: Vector3 = c[(i + 1) % 4]
		var four := [from + one, from + two, up + two, up + one]
		for k: int in [0, 1, 2, 0, 2, 3]:
			to.set_normal((one + two).normalized())
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(kind, bulbs if k > 1 and k != 0 and (k == 2 or k == 3) else 0.0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(four[k])


func _model(id: String, make: Callable) -> void:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	make.call(to)
	_models[id] = to.commit()


func _make_models() -> void:
	for i in STRIPES.size():
		var pair: Array = STRIPES[i]
		_model("tent%d" % i, func(to: SurfaceTool) -> void:
			_round(to, Vector2(20, -6), Vector2(20, 9), 24, 1.0, pair)
			_round(to, Vector2(22, 9), Vector2(5, 21), 24, 1.0, pair)
			_round(to, Vector2(5, 21), Vector2(0.2, 31), 24, 1.0, pair)
			_round(to, Vector2(22.2, 8.4), Vector2(22.2, 9.8), 24, 0.5, [BULB], 48.0)
			_round(to, Vector2(20.2, 1.0), Vector2(20.2, 4.5), 24, 0.25, [Color("ff9a40"), Color("30180a")])
			_bar(to, Vector3(0, 30, 0), Vector3(0, 37, 0), 0.4, 1.0, CREAM)
			Life._box(to, Vector3(2.2, 35.4, 0), Vector2(4.4, 2.4), Vector2(4.4, 2.4), 0.1, 0.25, pair[0]))
		_model("stall%d" % i, func(to: SurfaceTool) -> void:
			Life._box(to, Vector3(0, 0.6, 0), Vector2(9, 2.2), Vector2(9, 2.2), 6.0, 1.0, pair[0])
			Life._box(to, Vector3(0, 3.0, -1.2), Vector2(8.4, 3.0), Vector2(8.4, 3.0), 3.4, 0.25, Color("ffb050"))
			for k in 6:
				Life._box(to, Vector3(-4.2 + k * 1.68, 5.0, 0.6), Vector2(1.68, 0.4), Vector2(1.68, 2.0), 7.4, 1.0, pair[k % 2])
			Life._box(to, Vector3(0, 7.2, 0), Vector2(6.5, 1.8), Vector2(6.5, 1.8), 0.4, 0.0, [PINK, TEAL, GOLD][i % 3])
			_bar(to, Vector3(-4.6, 4.2, 4.4), Vector3(4.6, 4.2, 4.4), 0.5, 0.5, BULB, 14.0))
	_model("carousel_foot", func(to: SurfaceTool) -> void:
		_round(to, Vector2(15, -6), Vector2(15, 1.2), 24, 1.0, [RED, GOLD])
		_round(to, Vector2(15.1, 0.6), Vector2(15.1, 1.4), 24, 0.5, [BULB], 48.0))
	_model("carousel", func(to: SurfaceTool) -> void:
		_round(to, Vector2(14.5, 1.3), Vector2(0, 1.3), 24, 1.0, [Color("8a5a34")])
		_round(to, Vector2(4, 1.2), Vector2(4, 9), 12, 0.25, [GOLD, PINK])
		_round(to, Vector2(15.5, 9), Vector2(0.2, 17), 24, 1.0, [PINK, CREAM])
		_round(to, Vector2(15.6, 7.6), Vector2(15.6, 9.2), 24, 0.5, [BULB], 60.0)
		for i in 12:
			var a := TAU * i / 12.0
			var at := Vector3(cos(a) * (11.5 if i % 2 else 8.5), 4.0 + 0.8 * sin(i * 2.1), sin(a) * (11.5 if i % 2 else 8.5))
			_bar(to, Vector3(at.x, 1.3, at.z), Vector3(at.x, 9, at.z), 0.25, 1.0, GOLD)
			_round_at(to, at, 1.0, [CREAM, TEAL, PINK, GOLD][i % 4]))
	_model("drop_foot", func(to: SurfaceTool) -> void:
		for x: float in [-2.6, 2.6]:
			for z: float in [-2.6, 2.6]:
				_bar(to, Vector3(x, -6, z), Vector3(x, 118, z), 0.8, 1.0, CREAM)
		for i in 14:
			var y := i * 8.4
			_bar(to, Vector3(-2.6, y, 2.6), Vector3(2.6, y + 8.4, 2.6), 0.5, 1.0, RED)
			_bar(to, Vector3(2.6, y, -2.6), Vector3(-2.6, y + 8.4, -2.6), 0.5, 1.0, RED)
		for x: float in [-3.2, 3.2]:
			_bar(to, Vector3(x, 0, 0), Vector3(x, 118, 0), 0.7, 0.5, PINK, 70.0)
		_round(to, Vector2(6, 118), Vector2(0.3, 127), 10, 0.0, [GOLD]))
	_model("drop", func(to: SurfaceTool) -> void:
		_round(to, Vector2(7, 3), Vector2(7, 5), 16, 1.0, [TEAL, GOLD])
		_round(to, Vector2(7.2, 2.6), Vector2(7.2, 3.2), 16, 0.0, [CREAM])
		for i in 16:
			var a := TAU * i / 16.0
			_round_at(to, Vector3(cos(a) * 6.6, 6.0, sin(a) * 6.6), 0.55, Life.PEOPLE[i % Life.PEOPLE.size()]))
	_model("ship_foot", func(to: SurfaceTool) -> void:
		for z: float in [-6.5, 6.5]:
			for x: float in [-15.0, 15.0]:
				_bar(to, Vector3(x, -6, z), Vector3(0, 27, z), 1.2, 1.0, VIOLET)
				_bar(to, Vector3(x * 0.95, 0, z * 1.12), Vector3(0, 27, z * 1.12), 0.5, 0.5, GOLD, 26.0)
		_bar(to, Vector3(0, 27, -7), Vector3(0, 27, 7), 1.6, 1.0, GOLD))
	# Its rope hangs from the middle, so it is modelled below that.
	_model("ship", func(to: SurfaceTool) -> void:
		Life._box(to, Vector3(0, -21, 0), Vector2(20, 3.4), Vector2(20, 3.4), 6.0, 1.0, Color("8a4a24"))
		Life._box(to, Vector3(-12, -18.6, 0), Vector2(6, 4.0), Vector2(6, 4.0), 5.0, 1.0, Color("a85a2c"))
		Life._box(to, Vector3(12, -18.6, 0), Vector2(6, 4.0), Vector2(6, 4.0), 5.0, 1.0, Color("a85a2c"))
		Life._box(to, Vector3(0, -19.2, 0), Vector2(29, 0.6), Vector2(29, 0.6), 6.4, 0.0, GOLD)
		for x: float in [-9.0, 9.0]:
			_bar(to, Vector3(x, -19, 0), Vector3.ZERO, 0.8, 1.0, CREAM)
		for i in 14:
			_round_at(to, Vector3(-9.0 + i * 1.4, -18.3, -1.4 if i % 2 else 1.4), 0.6, Life.PEOPLE[i % Life.PEOPLE.size()]))
	_model("flyer_foot", func(to: SurfaceTool) -> void:
		_round(to, Vector2(3.2, -6), Vector2(1.8, 66), 12, 1.0, [TEAL, CREAM])
		for i in 6:
			_round(to, Vector2(3.4 - i * 0.25, 6.0 + i * 10.0), Vector2(3.4 - i * 0.25, 7.4 + i * 10.0), 12, 0.5, [PINK], 12.0))
	_model("flyer", func(to: SurfaceTool) -> void:
		_round(to, Vector2(14, 60), Vector2(3, 69), 20, 1.0, [VIOLET, GOLD])
		_round(to, Vector2(14.2, 59), Vector2(14.2, 60.4), 20, 0.5, [BULB], 40.0)
		for i in 20:
			var a := TAU * i / 20.0
			var out := Vector3(cos(a), 0, sin(a))
			_bar(to, out * 13.0 + Vector3.UP * 59.5, out * 27.0 + Vector3.UP * 43.0, 0.14, 1.0, CREAM)
			_round_at(to, out * 27.2 + Vector3.UP * 42.2, 0.8, Life.PEOPLE[i % Life.PEOPLE.size()]))
	_model("post", func(to: SurfaceTool) -> void:
		_bar(to, Vector3(0, -2, 0), Vector3(0, 6.4, 0), 0.3, 1.0, NIGHT)
		_round(to, Vector2(0.5, 6.4), Vector2(0.75, 7.6), 6, 0.0, [Color.WHITE]))
	_model("tree", func(to: SurfaceTool) -> void:
		_bar(to, Vector3(0, -2, 0), Vector3(0, 4, 0), 0.8, 1.0, Color("5a3a2a"))
		_round(to, Vector2(1.2, 3.0), Vector2(3.8, 5.6), 8, 1.0, [Color("2f8a4a"), Color("28793f")])
		_round(to, Vector2(3.8, 5.6), Vector2(3.0, 9.0), 8, 1.0, [Color("38a056"), Color("2f8a4a")])
		_round(to, Vector2(3.0, 9.0), Vector2(0.1, 11.0), 8, 1.0, [Color("46b466")])
		_round(to, Vector2(3.95, 5.4), Vector2(3.95, 5.8), 8, 0.5, [BULB], 12.0)
		_round(to, Vector2(3.2, 8.7), Vector2(3.2, 9.1), 8, 0.5, [PINK], 10.0))
	for i in 4:
		# People as large as they are: 1.75 m.
		_model("crowd%d" % i, func(to: SurfaceTool) -> void:
			for k in 13:
				var at := Vector3(_rng.randf_range(-5, 5), 0, _rng.randf_range(-5, 5))
				var shirt: Color = Life.PEOPLE[_rng.randi() % Life.PEOPLE.size()]
				var who := (k + 1.0) / 14.0
				_block(to, at + Vector3(0, 0.42, 0), Vector3(0.38, 0.84, 0.26), Color("2a2c48"), who)
				_block(to, at + Vector3(0, 1.13, 0), Vector3(0.5, 0.6, 0.3), shirt, who)
				_block(to, at + Vector3(0, 1.59, 0), Vector3(0.24, 0.32, 0.24), [Color("f2c49c"), Color("8a5a3a"), Color("9edbb8"), Color("b680dc")][k % 4], who)
				if k % 5 == 0:
					# With a balloon on a string.
					_block(to, at + Vector3(0.3, 3.4, 0), Vector3(0.6, 0.8, 0.6), [RED, GOLD, TEAL][k % 3], who))
	for i in STRIPES.size():
		var pair: Array = STRIPES[i]
		# An arcade or a food hall: a row of lit fronts under a striped roof with a big sign.
		_model("hall%d" % i, func(to: SurfaceTool) -> void:
			Life._box(to, Vector3(0, 5, 0), Vector2(58, 16), Vector2(58, 16), 26.0, 1.0, pair[0].lerp(CREAM, 0.35))
			for face: float in [-1.0, 1.0]:
				for k in 7:
					Life._box(to, Vector3(-24 + k * 8, 4.2, face * 13.2), Vector2(6.0, 7.0), Vector2(6.0, 7.0), 0.5, 0.25, Color("ffbe60") if k % 2 else Color("ff8ab0"))
				for k in 14:
					Life._box(to, Vector3(-27 + k * 4.15, 9.6, face * 15.0), Vector2(4.15, 0.5), Vector2(4.15, 1.6), 5.0, 1.0, pair[k % 2])
				_bar(to, Vector3(-29.5, 13.4, face * 13.6), Vector3(29.5, 13.4, face * 13.6), 0.7, 0.5, BULB, 40.0)
				Life._box(to, Vector3(0, 17.5, face * 10.0), Vector2(26, 7), Vector2(26, 7), 1.2, 0.0, [PINK, TEAL, GOLD, Color("ff7a3a"), VIOLET, Color("5ad04a")][i])
				Life._box(to, Vector3(0, 17.5, face * 10.7), Vector2(23, 4.6), Vector2(23, 4.6), 0.4, 1.0, NIGHT)
				for k in 5:
					Life._box(to, Vector3(-8 + k * 4, 17.5, face * 11.0), Vector2(2.4, 2.8), Vector2(2.4, 2.8), 0.4, 0.0, CREAM))
		_model("balloon%d" % i, func(to: SurfaceTool) -> void:
			for ring in 8:
				var a := PI * ring / 8.0 - PI * 0.5
				var b := PI * (ring + 1) / 8.0 - PI * 0.5
				_round(to, Vector2(maxf(cos(a) * 13.0, 2.0 if ring == 0 else 0.0), sin(a) * 15.0), Vector2(cos(b) * 13.0, sin(b) * 15.0), 16, 0.7, pair)
			Life._box(to, Vector3(0, -21, 0), Vector2(4, 3), Vector2(4.4, 3), 4.0, 0.7, Color("8a5a34"))
			for x: float in [-1.8, 1.8]:
				for z: float in [-1.8, 1.8]:
					_bar(to, Vector3(x, -19.5, z), Vector3(x * 1.3, -14.0, z * 1.3), 0.2, 1.0, CREAM))
	_model("wheel_foot", func(to: SurfaceTool) -> void:
		for z: float in [-4.6, 4.6]:
			for x: float in [-24.0, 24.0]:
				_bar(to, Vector3(x, -4, z * 1.6), Vector3(0, 52, z), 1.6, 1.0, CREAM)
			for k in 8:
				var a := TAU * k / 8.0
				_bar(to, Vector3(0, 52, z * 0.7), Vector3(cos(a) * 43.0, 52 + sin(a) * 43.0, z * 0.4), 0.5, 0.5, [PINK, GOLD, TEAL, VIOLET][k % 4], 30.0)
		_bar(to, Vector3(0, 52, -5), Vector3(0, 52, 5), 4.0, 0.0, GOLD))
	_model("fort", func(to: SurfaceTool) -> void:
		var wall := Color("f0d8f4")
		Life._box(to, Vector3(0, 8, 0), Vector2(46, 24), Vector2(46, 24), 34.0, 0.7, wall)
		Life._box(to, Vector3(0, 26, 0), Vector2(26, 26), Vector2(24, 26), 20.0, 0.7, wall)
		for spot: Array in [[-23, -17, 5.0, 34.0], [23, -17, 5.0, 34.0], [-23, 17, 5.0, 30.0], [23, 17, 5.0, 30.0], [-11, 8, 3.6, 50.0], [11, 8, 3.6, 50.0], [0, -4, 5.6, 68.0], [-8, -9, 2.8, 58.0], [9, -9, 2.8, 62.0]]:
			var one := SurfaceTool.new()
			one.begin(Mesh.PRIMITIVE_TRIANGLES)
			_round(one, Vector2(spot[2], -4), Vector2(spot[2] * 0.9, spot[3]), 10, 0.7, [wall, wall.darkened(0.08)])
			_round(one, Vector2(spot[2] * 1.05, spot[3] - 7.0), Vector2(spot[2] * 1.05, spot[3] - 3.5), 10, 0.25, [GOLD, wall])
			_round(one, Vector2(spot[2] * 1.35, spot[3]), Vector2(0.1, spot[3] + spot[2] * 3.6), 10, 0.7, [Color("4a6af0"), Color("6a4ae0")])
			_round(one, Vector2(spot[2] * 1.4, spot[3] - 0.4), Vector2(spot[2] * 1.4, spot[3] + 0.4), 10, 0.5, [BULB], 16.0)
			to.append_from(one.commit(), 0, Transform3D(Basis(), Vector3(spot[0], 0, spot[1])))
		for face: float in [-1.0, 1.0]:
			Life._box(to, Vector3(0, 6, face * 17.2), Vector2(9, 14), Vector2(7, 14), 0.6, 0.25, Color("ffb050")))
	# A mountain made of plaster, with a waterfall and a boat that comes down it.
	_model("mountain", func(to: SurfaceTool) -> void:
		var rings := [Vector2(36, -4), Vector2(33, 12), Vector2(24, 26), Vector2(21, 40), Vector2(11, 58), Vector2(8, 68), Vector2(0.2, 82)]
		for k in rings.size() - 1:
			_round(to, rings[k], rings[k + 1], 11, 0.7 if k == 5 else 1.0, [Color("f4f0ff"), Color("dcd4f0")] if k == 5 else [Color("a8604a"), Color("8a4a48"), Color("b87050")])
		for k in rings.size() - 2:
			_bar(to, Vector3(0, rings[k].y, rings[k].x + 1.0), Vector3(0, rings[k + 1].y, rings[k + 1].x + 1.0), 6.0, 0.25, Color("5ad0ff"))
		_round(to, Vector2(37, -2), Vector2(37, 1.2), 22, 0.5, [TEAL], 60.0))
	_model("board", func(to: SurfaceTool) -> void:
		Life._box(to, Vector3.ZERO, Vector2(46, 15), Vector2(46, 15), 1.6, 1.0, Color("3a2a58"))
		for y: float in [-7.6, 7.6]:
			_bar(to, Vector3(-23.4, y, 1), Vector3(23.4, y, 1), 1.0, 0.5, Color.WHITE, 26.0)
		for x: float in [-23.4, 23.4]:
			_bar(to, Vector3(x, -7.6, 1), Vector3(x, 7.6, 1), 1.0, 0.5, Color.WHITE, 9.0))
	_model("gate", func(to: SurfaceTool) -> void:
		for side: float in [-1.0, 1.0]:
			for spot: Array in [[56.0, 0.0, 9.0, 88.0], [74.0, 6.0, 6.5, 62.0], [74.0, -6.0, 6.5, 70.0]]:
				var one := SurfaceTool.new()
				one.begin(Mesh.PRIMITIVE_TRIANGLES)
				_round(one, Vector2(spot[2], -34), Vector2(spot[2] * 0.92, spot[3]), 12, 0.7, [RED, CREAM])
				for y in range(0, int(spot[3]), 22):
					_round(one, Vector2(spot[2] * 1.06, y), Vector2(spot[2] * 1.06, y + 1.6), 12, 0.5, [BULB], 24.0)
				_round(one, Vector2(spot[2] * 1.3, spot[3]), Vector2(0.1, spot[3] + spot[2] * 2.8), 12, 0.7, [GOLD, TEAL])
				to.append_from(one.commit(), 0, Transform3D(Basis(), Vector3(side * spot[0], 0, spot[1])))
		Life._box(to, Vector3(0, 78, 0), Vector2(104, 28), Vector2(96, 28), 9.0, 0.7, Color("8a1c4a"))
		Life._box(to, Vector3(0, 60, 0), Vector2(96, 9), Vector2(104, 9), 9.0, 0.7, Color("4a1c6a"))
		for y: float in [55.0, 64.6, 92.4]:
			_bar(to, Vector3(-51, y, 4.8), Vector3(51, y, 4.8), 1.4, 0.5, BULB, 60.0)
		for k in 9:
			var a := PI * (k + 0.5) / 9.0
			_bar(to, Vector3(cos(a) * 20.0, 93.0, 0), Vector3(cos(a) * 46.0, 93.0 + sin(a) * 30.0, 0), 2.4, 0.0, [GOLD, PINK, TEAL][k % 3]))
	_model("lamp", func(to: SurfaceTool) -> void:
		_bar(to, Vector3(0, -4, 0), Vector3(0, 12.4, 0), 0.6, 1.0, NIGHT)
		_round(to, Vector2(1.5, 12.4), Vector2(2.0, 14.4), 8, 0.0, [Color.WHITE])
		_round(to, Vector2(2.4, 14.4), Vector2(0.2, 16.0), 8, 1.0, [RED, CREAM]))
	# A string of bulbs, 1 m long: it is stretched from one lamp to the next.
	_model("string", func(to: SurfaceTool) -> void:
		for i in 6:
			var a := i / 6.0
			var b := (i + 1) / 6.0
			for flat: Vector3 in [Vector3(0.35, 0, 0), Vector3(0, 0.35, 0)]:
				var c := [Vector3(0, -sin(a * PI) * 2.6, 0.5 - a) - flat, Vector3(0, -sin(a * PI) * 2.6, 0.5 - a) + flat, Vector3(0, -sin(b * PI) * 2.6, 0.5 - b) + flat, Vector3(0, -sin(b * PI) * 2.6, 0.5 - b) - flat]
				for k: int in [0, 1, 2, 0, 2, 3]:
					to.set_normal(Vector3.UP)
					to.set_color(Color.WHITE)
					to.set_uv(Vector2(0.5, (a if k < 2 and k != 2 else b) * 16.0 if k != 3 else b * 16.0))
					to.set_uv2(Vector2.ZERO)
					to.add_vertex(c[k]))
	_model("hoop", func(to: SurfaceTool) -> void:
		for i in 48:
			var a := TAU * i / 48.0
			var b := TAU * (i + 1) / 48.0
			_bar(to, Vector3(cos(a), sin(a), 0) * HOOP, Vector3(cos(b), sin(b), 0) * HOOP, 1.6, 0.5, Color.WHITE, 4.0))
	_model("beam", func(to: SurfaceTool) -> void: _bar(to, Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), 1.0, 1.0, Color("e9ecff")))
	_model("glow", func(to: SurfaceTool) -> void: _bar(to, Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), 1.0, 0.5, Color.WHITE, 8.0))
	_model("rim", _make_rim)
	# The same for the small wheels, with less in it.
	_model("ring", func(to: SurfaceTool) -> void:
		for i in 22:
			var one := Vector3(cos(TAU * i / 22.0), sin(TAU * i / 22.0), 0)
			var two := Vector3(cos(TAU * (i + 1) / 22.0), sin(TAU * (i + 1) / 22.0), 0)
			for z: float in [-7.0, 7.0]:
				var off := Vector3(0, 0, z)
				_bar(to, one * WHEEL + off, two * WHEEL + off, 5.0, 0.5, [PINK, GOLD, TEAL, VIOLET][int(i / 5.5)], 9.0)
				_bar(to, one * WHEEL * 0.88 + off, two * WHEEL * 0.88 + off, 3.0, 1.0, CREAM)
				_bar(to, one * WHEEL * 0.88 + off, two * WHEEL + off, 2.0, 1.0, CREAM)
			_bar(to, one * WHEEL - Vector3(0, 0, 7), one * WHEEL + Vector3(0, 0, 7), 2.0, 1.0, CREAM))
	_model("cabin", func(to: SurfaceTool) -> void:
		_round(to, Vector2(3.6, -9.5), Vector2(4.2, -5.0), 10, 1.0, [Color.WHITE])
		_round(to, Vector2(4.2, -5.0), Vector2(4.2, -1.6), 10, 0.25, [Color("ffd890"), Color("ffb060")])
		_round(to, Vector2(4.6, -1.6), Vector2(0.4, 1.0), 10, 0.0, [GOLD, PINK])
		_bar(to, Vector3(0, 0, -6), Vector3(0, 0, 6), 0.9, 1.0, CREAM))
	_model("ghost", func(to: SurfaceTool) -> void:
		_round(to, Vector2(3.4, -9.0), Vector2(2.4, 0.0), 10, 0.9, [Color("9affc8"), Color("7ae0b8")])
		_round(to, Vector2(2.4, 0.0), Vector2(1.6, 2.2), 10, 0.9, [Color("9affc8")])
		_round(to, Vector2(1.6, 2.2), Vector2(0.0, 3.0), 10, 0.9, [Color("b8ffdc")])
		for x: float in [-0.9, 0.9]:
			Life._box(to, Vector3(x, 0.7, 2.05), Vector2(0.8, 1.2), Vector2(0.8, 1.2), 0.6, 1.0, Color("0a0612"))
		Life._box(to, Vector3(0, -1.6, 2.4), Vector2(1.2, 1.8), Vector2(1.2, 1.8), 0.6, 1.0, Color("0a0612"))
		for x: float in [-3.2, 3.2]:
			_bar(to, Vector3(x * 0.7, -1.8, 0.6), Vector3(x * 1.3, -0.2, 3.4), 0.9, 0.9, Color("9affc8")))
	_model("lantern", func(to: SurfaceTool) -> void:
		_bar(to, Vector3(0, 0, 0), Vector3(0, 6, 0), 0.2, 1.0, NIGHT)
		_round(to, Vector2(1.4, -2.4), Vector2(1.8, 0), 8, 0.0, [Color.WHITE]))
	_model("house", _make_house)
	_model("front", _make_front)


## A plain box for the people, who are told apart by `who` in the shader.
static func _block(to: SurfaceTool, at: Vector3, size: Vector3, color: Color, who: float) -> void:
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD]:
		var one := (Vector3.UP if way.y == 0.0 else Vector3.RIGHT)
		var two := way.cross(one)
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			to.set_normal(way)
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(0.7, who))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(at + (way + one * k.x + two * k.y) * size * 0.5)


static func _round_at(to: SurfaceTool, at: Vector3, wide: float, color: Color) -> void:
	Life._box(to, at, Vector2(wide, wide * 1.8), Vector2(wide, wide * 1.6), wide * 1.4, 1.0, color)


## The turning part of the Ferris wheel: two rims with bulbs and what holds them together.
func _make_rim(to: SurfaceTool) -> void:
	for i in CABINS * 2:
		var a := TAU * i / (CABINS * 2)
		var b := TAU * (i + 1) / (CABINS * 2)
		var one := Vector3(cos(a), sin(a), 0)
		var two := Vector3(cos(b), sin(b), 0)
		var color: Color = [PINK, GOLD, TEAL, VIOLET][int(i / 11.0) % 4]
		for z: float in [-7.0, 7.0]:
			var off := Vector3(0, 0, z)
			_bar(to, one * WHEEL + off, two * WHEEL + off, 1.8, 1.0, CREAM)
			_bar(to, one * (WHEEL - 13.0) + off, two * (WHEEL - 13.0) + off, 1.8, 1.0, CREAM)
			_bar(to, one * (WHEEL - 1.6) + off * 1.17, two * (WHEEL - 1.6) + off * 1.17, 1.4, 0.5, color, 5.0)
			_bar(to, one * (WHEEL - 14.6) + off * 1.17, two * (WHEEL - 14.6) + off * 1.17, 1.4, 0.5, color, 5.0)
			_bar(to, one * (WHEEL - 13.0) + off, two * WHEEL + off, 0.9, 1.0, CREAM)
			if i % 2 == 0:
				# Rays of light from one rim to the other.
				_bar(to, one * (WHEEL - 12.0) + off * 1.2, one * (WHEEL - 1.0) + off * 1.2, 1.2, 0.0, color)
		_bar(to, one * WHEEL - Vector3(0, 0, 7), one * WHEEL + Vector3(0, 0, 7), 0.9, 1.0, CREAM)
		_bar(to, one * (WHEEL - 13.0) - Vector3(0, 0, 7), one * (WHEEL - 13.0) + Vector3(0, 0, 7), 0.9, 1.0, CREAM)


## One of the crooked houses along the haunted house, with its foot at the ground.
func _make_house(to: SurfaceTool) -> void:
	var wall := Color("4a3468")
	Life._box(to, Vector3(0, 18, 0), Vector2(26, 56), Vector2(26, 56), 34.0, 1.0, wall)
	for side: float in [-1.0, 1.0]:
		var c := [Vector3(side * 16, 43, -19), Vector3(side * 16, 43, 19), Vector3(0, 66, 19), Vector3(0, 66, -19)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			to.set_normal(Vector3(side, 0.7, 0).normalized())
			to.set_color(Color("241a38").srgb_to_linear())
			to.set_uv(Vector2(1.0, 0.0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(c[k])
		for y: float in [6.0, 20.0, 34.0]:
			for z: float in [-9.0, 9.0]:
				Life._box(to, Vector3(side * 13.1, y, z), Vector2(0.4, 7.0), Vector2(0.4, 7.0), 4.4, 0.25, Color("ffb030") if fposmod(y + z, 3.0) > 1.0 else Color("7dff5a"))
	_tower(to, Vector3(5, 0, -20), 8.0, 74.0)


static func _tower(to: SurfaceTool, at: Vector3, wide: float, high: float) -> void:
	# Built round the middle and then moved, as _round only knows that.
	var one := SurfaceTool.new()
	one.begin(Mesh.PRIMITIVE_TRIANGLES)
	_round(one, Vector2(wide, -10), Vector2(wide * 0.85, high), 8, 1.0, [Color("54397a"), Color("452f66")])
	_round(one, Vector2(wide * 1.35, high), Vector2(0.1, high + wide * 3.4), 8, 1.0, [Color("2a1c44"), Color("20153a")])
	_round(one, Vector2(wide * 0.9, high - 12.0), Vector2(wide * 0.9, high - 5.0), 8, 0.25, [Color("7dff5a"), Color("1c1230")])
	to.append_from(one.commit(), 0, Transform3D(Basis(Vector3.BACK, 0.05), at))


## The front of the haunted house: a face whose mouth the road goes into. It looks at whoever
## comes, and its foot is at the road's height.
func _make_front(to: SurfaceTool) -> void:
	var wall := Color("5a3e86")
	var dark := Color("2c1c48")
	for side: float in [-1.0, 1.0]:
		Life._box(to, Vector3(side * 71, 18, 0), Vector2(50, 116), Vector2(50, 116), 14.0, 1.0, wall)
		# Cheeks, eyes and eyebrows.
		Life._box(to, Vector3(side * 58, 30, 8.0), Vector2(16, 30), Vector2(20, 34), 5.0, 1.0, Color("6c4aa0"))
		Life._box(to, Vector3(side * 27, 66, 8.5), Vector2(24, 24), Vector2(26, 26), 4.0, 1.0, dark)
		Life._box(to, Vector3(side * 27, 65, 11.0), Vector2(19, 18), Vector2(19, 18), 2.0, 0.0, Color("8dff4a"))
		Life._box(to, Vector3(side * 23, 62, 12.6), Vector2(6, 11), Vector2(6, 11), 1.6, 1.0, Color("08040e"))
		_bar(to, Vector3(side * 43, 89, 11.0), Vector3(side * 13, 78, 13.0), 6.0, 1.0, dark)
		_tower(to, Vector3(side * 104, -10, 0), 13.0, 112.0)
		_tower(to, Vector3(side * 62, 60, 2), 8.0, 58.0)
		for y: float in [2.0, 48.0]:
			Life._box(to, Vector3(side * 82, y, 8.0), Vector2(9, 15), Vector2(9, 15), 1.6, 0.25, Color("ffb030"))
	Life._box(to, Vector3(0, 66, 0), Vector2(92, 58), Vector2(92, 58), 14.0, 1.0, wall)
	Life._box(to, Vector3(0, 53, 10.0), Vector2(9, 15), Vector2(13, 17), 7.0, 1.0, Color("6c4aa0"))
	# The roof, crooked.
	for side: float in [-1.0, 1.0]:
		var c := [Vector3(side * 52, 92, 12), Vector3(side * 52, 92, -10), Vector3(6, 138, -10), Vector3(6, 138, 12)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			to.set_normal(Vector3(side * 0.7, 0.7, 0))
			to.set_color(dark.srgb_to_linear())
			to.set_uv(Vector2(1.0, 0.0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(c[k])
	for k: Vector3 in [Vector3(-52, 92, 8), Vector3(52, 92, 8), Vector3(6, 138, 8)]:
		to.set_normal(Vector3.BACK)
		to.set_color(wall.darkened(0.25).srgb_to_linear())
		to.set_uv(Vector2(1.0, 0.0))
		to.set_uv2(Vector2.ZERO)
		to.add_vertex(k)
	# Lips of light round the mouth, and teeth that stay well above the road and the rail.
	var mouth := [Vector3(-46, 0, 8.4), Vector3(-46, 27, 8.4), Vector3(-32, 37, 8.4), Vector3(32, 37, 8.4), Vector3(46, 27, 8.4), Vector3(46, 0, 8.4)]
	for i in 5:
		_bar(to, mouth[i], mouth[i + 1], 2.6, 0.5, Color("ff3a5a"), (mouth[i] as Vector3).distance_to(mouth[i + 1]) / 3.0)
	for i in 9:
		var x := -28.0 + i * 7.0
		var long := 5.0 if i in [3, 5] else 4.0
		for corner: Vector3 in [Vector3(x - 3.2, 37.5, 9.0), Vector3(x + 3.2, 37.5, 9.0), Vector3(x, 37.5 - long, 9.0)]:
			to.set_normal(Vector3.BACK)
			to.set_color(CREAM.srgb_to_linear())
			to.set_uv(Vector2(0.25, 0.0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(corner)


# --- Where they are ---

func _ground(at: Vector3) -> float:
	return _scenery.ground_at(at.x, at.z)


## Level at a place, with its front towards the road or along it.
static func _level(at: Vector3, front: Vector3) -> Transform3D:
	var back := Vector3(front.x, 0.0, front.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), at)


func _add_wheels() -> void:
	for i in _layout.pieces.size():
		if not _layout.pieces[i].get("wheel", false):
			continue
		var s := _layout.piece_start[i] + _layout.piece_length[i] * 0.5
		var road := _layout.frame_at(s)
		var hub := _level(road.origin + Vector3.UP * WHEEL_UP, road.basis.z)
		_put("rim", hub, Color(0.0, WHEEL_TURNS, 2.0, 0.0))
		for k in CABINS:
			_put("cabin", hub, Color(float(k) / CABINS, WHEEL_TURNS, 3.0, WHEEL), [RED, GOLD, TEAL, PINK, VIOLET, CREAM][k % 6])
		# It rolls on two pairs of legs that hold it from the sides.
		for side: float in [-1.0, 1.0]:
			for z: float in [-15.0, 15.0]:
				var top := hub * Vector3(side * (WHEEL + 6.0), 0.0, z)
				for lean: Vector2 in [Vector2(20.0, 0.0), Vector2(105.0, 0.0), Vector2(60.0, 70.0)]:
					var foot := hub * Vector3(side * (WHEEL + lean.x), 0.0, z + signf(z) * lean.y)
					foot.y = _ground(foot) - 3.0
					_put("beam", Coaster._beam(foot, top, 6.0))
				_scenery._placed.append(Vector3(top.x, top.z, 90.0))


func _add_haunted() -> void:
	for part in _layout.bigs():
		if Scenery.kind_on(_layout, part.x + 1.0) != "park":
			continue
		for end: Array in [[part.x, 1.0], [part.y, -1.0]]:
			var road := _layout.frame_at(end[0])
			_put("front", _level(road.origin + road.basis.z * 5.0 * end[1], road.basis.z * end[1]))
		var long := part.y - part.x
		for i in int(long / 74.0):
			var s := part.x + 50.0 + i * 74.0
			for side: float in [-1.0, 1.0]:
				var at := _layout.point(s, side * 64.0, 0.0)
				at.y = _ground(at)
				if s < part.y - 40.0:
					_put("house", _level(at, _layout.frame_at(s).basis.z * side) * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)).scaled(Vector3(1.0, _rng.randf_range(0.8, 1.25), 1.0)), Vector3.ZERO))
					_scenery._placed.append(Vector3(at.x, at.z, 34.0))
		for i in int(long / 38.0):
			var road := _layout.frame_at(part.x + 30.0 + i * 38.0)
			var side := -1.0 if i % 2 else 1.0
			# They hang about beside the road and high up, and never come down onto it.
			_put("ghost", road * Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.8, 1.3)), Vector3(side * _rng.randf_range(24.0, 33.0), _rng.randf_range(16.0, 21.0), 0.0)), Color(_rng.randf(), _rng.randf_range(0.6, 1.5), 6.0, 2.5))
			_put("lantern", road * Transform3D(Basis(), Vector3(side * -20.0, 26.0, 12.0)), Color(0, 0, 0, 0), [Color("8dff4a"), Color("b45aff"), Color("ff7a2a")][i % 3])


## The land as a mesh: the park's own part has the paths, the rest stays as it is.
static func split_ground(mesh: ArrayMesh, arrays: Array, land: Material, share: Callable) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = GROUND
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for ours: bool in [true, false]:
		var picked := PackedInt32Array()
		for i in range(0, verts.size(), 3):
			var middle := (verts[i] + verts[i + 1] + verts[i + 2]) / 3.0
			if (share.call(middle.x, middle.z) > 0.6) == ours:
				picked.append_array([i, i + 1, i + 2])
		if picked.is_empty():
			continue
		var part := arrays
		if picked.size() < verts.size():
			part = arrays.duplicate()
			part[Mesh.ARRAY_INDEX] = picked
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
		ToCard.sent_arrays(part)
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint if ours else land)


## Where a spot is in the park's blocks, which are bent a little (m).
static func bend(at: Vector2) -> Vector2:
	return at + Vector2(26.0 * sin(at.y / 190.0), 26.0 * sin(at.x / 230.0))


## A spot from its place in the blocks: the other way round.
static func unbend(place: Vector2) -> Vector2:
	var at := place
	for i in 8:
		at = place - (bend(at) - at)
	return at


## What is on a block: under 5 a square, under 8 a lawn, 8 a pool and 9 sand.
static func plot_kind(plot: Vector2i) -> int:
	return posmod(plot.x * 3 + plot.y * 7 + posmod(plot.x * plot.y, 5), 10)


func _stand(id: String, at: Vector2, front := Vector2.DOWN, size := 1.0, how := Color(0, 0, 0, 0), color := Color.WHITE) -> void:
	var here := Vector3(at.x, 0.0, at.y)
	here.y = _ground(here)
	_put(id, _level(here, Vector3(front.x, 0.0, front.y)).scaled_local(Vector3.ONE * size), how, color)


func _add_plots() -> void:
	# Kinds of rides: the parts that stand still, those that move and how, their reach, and how
	# often each comes: on squares, on lawns, and in pools or on sand.
	var rides := [
		[["tent%d"], [], 26.0, [1.0, 2.0, 0.0]], [["carousel_foot"], [["carousel", 1.0, 0.0, 0.5, 0.0]], 19.0, [1.4, 1.0, 0.0]],
		[["drop_foot"], [["drop", 5.0, 0.0, 0.09, 108.0]], 12.0, [1.5, 0.3, 0.3]], [["ship_foot"], [["ship", 4.0, 27.0, 1.25, 0.0]], 26.0, [1.3, 0.3, 2.0]],
		[["flyer_foot"], [["flyer", 1.0, 0.0, 0.7, 0.0]], 31.0, [1.7, 0.8, 1.5]], [["wheel_foot"], [], 32.0, [1.0, 0.8, 0.4]],
		[["fort"], [], 34.0, [0.12, 0.8, 0.5]], [["mountain"], [], 36.0, [0.1, 0.5, 2.0]], [["hall%d"], [], 32.0, [2.2, 0.4, 0.4]],
	]
	var area := _scenery._bounds.grow(PARK_ENDS)
	var first := Vector2i((bend(area.position) / PLOT).floor()) - Vector2i.ONE
	var last := Vector2i((bend(area.end) / PLOT).floor()) + Vector2i.ONE
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var middle := unbend((Vector2(x, z) + Vector2(0.5, 0.5)) * PLOT)
			var away := _scenery._away(middle.x, middle.y)
			if away > PARK_ENDS or not _is_ours(middle):
				continue
			_dress_paths(Vector2i(x, z), away)
			var kind := plot_kind(Vector2i(x, z))
			var ground := 0 if kind < 5 else 1 if kind < 8 else 2
			var all: float = rides.reduce(func(sum: float, ride: Array) -> float: return sum + ride[3][ground], 0.0)
			var close := away < 210.0
			if close:
				# What is tall comes first beside the road, or it would hide behind the wall.
				all += rides[2][3][ground] * 1.5 + rides[4][3][ground] * 1.5 + rides[5][3][ground] * 1.5 + rides[7][3][ground]
			for tries in 3:
				var draw := _rng.randf() * all
				var ride: Array = rides[0]
				for one: Array in rides:
					ride = one
					draw -= one[3][ground] * ((2.5 if one[0][0] in ["drop_foot", "flyer_foot", "wheel_foot"] else 2.0 if one[0][0] == "mountain" else 1.0) if close else 1.0)
					if draw < 0.0:
						break
				var reach: float = ride[2]
				if away < EDGE + reach or _scenery._taken(middle, reach, 0.9):
					continue
				_scenery._placed.append(Vector3(middle.x, middle.y, 38.0))
				var turn := Vector2.from_angle(roundf(_rng.randf() * 4.0) * PI * 0.5 + 0.2)
				for id: String in ride[0]:
					_stand(id % (_rng.randi() % STRIPES.size()) if "%d" in id else id, middle, turn)
				if ride[0][0] == "wheel_foot":
					# The big one again, a quarter as large.
					var at := Vector3(middle.x, 0.0, middle.y)
					at.y = _ground(at) + 52.0
					var hub := _level(at, Vector3(turn.x, 0, turn.y)).scaled_local(Vector3.ONE * 0.25)
					var starts := _rng.randf()
					_put("ring", hub, Color(starts, 0.2, 2.0, 0.0))
					for k in 22:
						_put("cabin", hub, Color(starts + k / 22.0, 0.2, 3.0, WHEEL), [RED, GOLD, TEAL, PINK, VIOLET, CREAM][k % 6])
				for part: Array in ride[1]:
					var at := Vector3(middle.x, 0.0, middle.y)
					at.y = _ground(at) + part[2]
					_put(part[0], _level(at, Vector3(turn.x, 0, turn.y)), Color(_rng.randf(), part[3], part[1], part[4]))
				break
			if away > EDGE + 40.0 and _rng.randf() < 0.06 and away < 420.0:
				var at := Vector3(middle.x, 0.0, middle.y)
				at.y = _ground(at) + _rng.randf_range(150.0, 260.0)
				_put("balloon%d" % (_rng.randi() % STRIPES.size()), Transform3D(Basis(), at), Color(_rng.randf(), 0.25, 6.0, 9.0))


## The city the park belongs to, all round it on the horizon: Metra's own towers.
func _add_skyline() -> void:
	if _scenery.kinds.size() > 1:
		return
	var models := Scenery.models_in(["neon"])
	var area := _scenery._bounds.grow(SKYLINE.y)
	var spots := {}
	for i in int(area.get_area() / 45000.0):
		var at := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		var away := _scenery._away(at.x, at.y)
		if away < SKYLINE.x or away > SKYLINE.y:
			continue
		var id: String = CITY[i % CITY.size()]
		var size := _rng.randf_range(1.5, 2.7)
		spots.get_or_add(id, [] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, _ground(Vector3(at.x, 0, at.y)) - 6.0, at.y)))
	for id: String in spots:
		Scenery.scatter(self, models[id], spots[id])


## Hot-air balloons beside the road where it is high over the park, or there would be nothing
## to rush past up there.
func _add_balloons() -> void:
	for i in int(_layout.length / 130.0):
		var s := (i + _rng.randf()) * 130.0
		var road := _layout.frame_at(s)
		var side := -1.0 if i % 2 else 1.0
		var at := road.origin + Vector3(road.basis.x.x, 0, road.basis.x.z).normalized() * side * _rng.randf_range(85.0, 190.0) + Vector3.UP * _rng.randf_range(-20.0, 45.0)
		if not _runs_here(s) or road.origin.y - _ground(road.origin) < 55.0 or absf(road.basis.x.y) > 0.8:
			continue
		if range(0, int(_layout.length / 25.0)).any(func(k: int) -> bool: return _layout.point(k * 25.0, 0, 0).distance_to(at) < 72.0):
			continue
		_put("balloon%d" % (i % STRIPES.size()), Transform3D(Basis(), at), Color(_rng.randf(), 0.25, 6.0, 5.0))


## People, stalls, lamps and trees on two of a block's paths and round its corner.
func _dress_paths(plot: Vector2i, away: float) -> void:
	if away > 330.0:
		return
	for flat in 2:
		var along := Vector2(1, 0) if flat == 0 else Vector2(0, 1)
		var across := Vector2(0, 1) if flat == 0 else Vector2(1, 0)
		for i in 4:
			var from := Vector2(plot) * PLOT + along * (i + 0.5) * PLOT * 0.25
			for side: float in [-1.0, 1.0]:
				var spot := unbend(from + across * side * (PATH + 1.2))
				if _is_open(spot, 3.0):
					_stand("post", spot, across, 1.0, Color(0, 0, 0, 0), [GOLD, PINK, TEAL, Color("ff9a4a")][(plot.x + plot.y + i) & 3])
				if away < 260.0 and _rng.randf() < 0.75:
					var walk := unbend(from + across * side * _rng.randf_range(2.0, 6.0) + along * _rng.randf_range(-9.0, 9.0))
					if _is_open(walk, 6.0):
						_stand("crowd%d" % (_rng.randi() % 4), walk, Vector2.from_angle(_rng.randf() * TAU), 1.0, Color(_rng.randf(), 0.0, 7.0, 0.0))
				var beside := unbend(from + across * side * (PATH + 6.5) + along * PLOT * 0.125)
				if i < 3 and _is_open(beside, 7.0) and not _scenery._taken(beside, 7.0, 0.9):
					if _rng.randf() < 0.55:
						_stand("stall%d" % (_rng.randi() % STRIPES.size()), beside, -across * side)
						_scenery._placed.append(Vector3(beside.x, beside.y, 6.0))
					else:
						_stand("tree", beside, across, _rng.randf_range(0.8, 1.3), Color(0, 0, 0, 0))
						_scenery._placed.append(Vector3(beside.x, beside.y, 4.0))


## Whether the land is a park there: other kinds of scenery can take turns with it.
func _is_ours(at: Vector2) -> bool:
	return _scenery.kinds.size() == 1 or _scenery._look(at.x, at.y).share[_scenery.kinds.find("park")] > 0.6


func _runs_here(s: float) -> bool:
	return _scenery.kinds.size() == 1 or Scenery.kind_on(_layout, fposmod(s, _layout.length)) == "park"


func _is_open(at: Vector2, around: float) -> bool:
	return _scenery._away(at.x, at.y) > 44.0 + around and not _scenery.in_venue(at, around) and not _scenery.stands.any(func(stand: Transform3D) -> bool: return Vector2(stand.origin.x - at.x, stand.origin.z - at.y).length() < 62.0)


## The other coasters: they lie along the road, with a sign that says what they are called.
func _add_coasters() -> void:
	var count := int(_layout.length / COASTERS)
	var made := 0
	for i in count:
		for tries in 24:
			var s := (i + _rng.randf()) * COASTERS
			var side := -1.0 if (i + tries) % 2 else 1.0
			var road := _layout.frame_at(s)
			var out := Vector3(road.basis.x.x, 0, road.basis.x.z)
			if out.length() < 0.6 or not _runs_here(s):
				continue
			if made % 3 == 2 and tries < 14:
				if _add_one_over(s, out.normalized(), made):
					made += 1
					break
				continue
			out = out.normalized() * side
			var one := ParkCoaster.new()
			one.wood = made % 2 == 0
			one.long = _rng.randf_range(300.0, 430.0) if tries < 14 else 230.0
			one.wide = _rng.randf_range(70.0, 110.0)
			one.high = _rng.randf_range(74.0, 104.0) if one.wood else _rng.randf_range(120.0, 175.0)
			one.loops = 0 if one.wood else 3
			one.color = [RED, TEAL, Color("ff7a1a"), Color("3a8af0"), PINK, Color("5ad04a")][(made / 2) % 6]
			var near := road.origin + out * _rng.randf_range(76.0, 112.0)
			near.y = 0.0
			var way := Vector3.UP.cross(out).rotated(Vector3.UP, _rng.randf_range(-0.2, 0.2))
			one.transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), near)
			var spots := []
			var half := one.long * 0.5 + one.wide * 0.5
			var fits := true
			for k in 11:
				for across: float in [0.0, 0.5, 1.0]:
					var at := one.transform * Vector3(lerpf(-half, half, k / 10.0), 0, one.wide * across)
					spots.append(Vector2(at.x, at.z))
					fits = fits and _scenery._away(at.x, at.z) > EDGE + 6.0 and not _scenery._taken(spots[-1], 16.0, 0.9)
			if not fits:
				one.free()
				continue
			for spot: Vector2 in spots:
				_scenery._placed.append(Vector3(spot.x, spot.y, 27.0))
			one.transform.origin.y = _ground(one.transform * Vector3(0, 0, one.wide * 0.5))
			one.build(self, 100 + i)
			add_child(one)
			_add_sign(s, side, NAMES[made % NAMES.size()], one.color if not one.wood else GOLD)
			made += 1
			break


## A steel one that goes right over the road, high above everything that belongs to it.
func _add_one_over(s: float, out: Vector3, made: int) -> bool:
	var road := _layout.frame_at(s)
	if not _is_plain(s) or _layout.piece_at(s).get("wheel", false) or minf(s, _layout.length - s) < 1300.0 or road.origin.y - _ground(road.origin + out * 60.0) > 60.0:
		return false
	var one := ParkCoaster.new()
	one.long = _rng.randf_range(420.0, 520.0)
	one.wide = _rng.randf_range(60.0, 80.0)
	one.high = _rng.randf_range(150.0, 185.0)
	one.loops = 3
	one.color = [Color("ff7a1a"), Color("3a8af0"), PINK, Color("5ad04a"), RED, TEAL][(made / 3) % 6]
	one.transform = Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), Vector3(road.origin.x, 0, road.origin.z) - out.cross(Vector3.UP) * one.wide * 0.5)
	var spots := []
	var half := one.long * 0.5 + one.wide * 0.5
	for k in 15:
		var x := lerpf(-half, half, k / 14.0)
		for across: float in [0.0, 0.5, 1.0]:
			var at := one.transform * Vector3(x, 0, one.wide * across)
			var away := _scenery._away(at.x, at.z)
			if absf(x) > ParkCoaster.GAP + 6.0:
				spots.append(Vector2(at.x, at.z))
				if away < EDGE or _scenery._taken(spots[-1], 14.0, 0.9):
					one.free()
					return false
	for spot: Vector2 in spots:
		_scenery._placed.append(Vector3(spot.x, spot.y, 27.0))
	one.transform.origin.y = _ground(one.transform * Vector3(half * 0.7, 0, 0))
	one.over = road.origin.y - one.transform.origin.y + 64.0
	one.build(self, 100 + made)
	add_child(one)
	return true


## Lit words on two legs beside the road, for whoever comes along.
func _add_sign(s: float, side: float, words: String, color: Color) -> void:
	for back: float in [150.0, 230.0, 310.0, 60.0]:
		var road := _layout.frame_at(s - back)
		if not _is_plain(fposmod(s - back, _layout.length)):
			continue
		var at := road.origin + Vector3(road.basis.x.x, 0, road.basis.x.z).normalized() * side * 78.0
		if _scenery._away(at.x, at.z) < 70.0 or _scenery._taken(Vector2(at.x, at.z), 20.0, 0.8):
			continue
		_scenery._placed.append(Vector3(at.x, at.z, 20.0))
		var frame := _level(Vector3(at.x, road.origin.y + 26.0, at.z), road.basis.z - road.basis.x * side * 0.25)
		_put("board", frame, Color(0, 0, 0, 0), color)
		for x: float in [-16.0, 16.0]:
			var top := frame * Vector3(x, -6.0, -1.0)
			_put("beam", Coaster._beam(Vector3(top.x, _ground(top) - 3.0, top.z), top, 1.6))
		_write(words, frame.translated_local(Vector3(0, 0, 1.2)), 40.0, 9.0, color.lightened(0.35))
		return


func _write(words: String, at: Transform3D, wide: float, tall: float, color: Color) -> void:
	var mesh := TextMesh.new()
	mesh.text = words
	mesh.font_size = 64
	mesh.pixel_size = 0.1
	mesh.depth = 0.6
	mesh.curve_step = 4.0
	var size := mesh.get_aabb().size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color * 1.5
	mesh.material = paint
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at.scaled_local(Vector3(minf(wide / size.x, tall / size.y * 1.3), tall / size.y, 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The way in: a gate over the road between two towers, a little behind the start.
func _add_gate() -> void:
	var s := 720.0
	while s < 1500.0 and not _is_plain(s):
		s += 40.0
	if s >= 1500.0 or s > _layout.length * 0.4 or not _runs_here(s):
		return
	var road := _layout.frame_at(s)
	var frame := _level(road.origin, road.basis.z)
	_put("gate", frame)
	_write((_layout.track_name if _layout.track_name else "JOYRIDE").to_upper(), frame.translated_local(Vector3(0, 78, 5.4)), 84.0, 17.0, Color("ffe9a0"))
	_write("THRILLS  AND  SPILLS", frame.translated_local(Vector3(0, 60, 5.4)), 74.0, 5.0, PINK.lightened(0.3))
	for side: float in [-1.0, 1.0]:
		var at := frame * Vector3(side * 66.0, 0, 0)
		_scenery._placed.append(Vector3(at.x, at.z, 24.0))


## Whether something that belongs to the road's edge may be there.
func _is_plain(s: float) -> bool:
	var piece := _layout.piece_at(s)
	return _runs_here(s) and not piece.get("tunnel", false) and not _layout.open_at(s) and _layout.gap_at(s) == Vector2.ZERO and piece.get("type", "") not in ["jump", "drop", "loop"] and _layout.frame_at(s).basis.y.y > 0.8


func _add_lamps() -> void:
	var count := int(_layout.length / LAMPS)
	var step := _layout.length / count
	for side: float in [-1.0, 1.0]:
		for i in count:
			var s := i * step
			if not _is_plain(s):
				continue
			var color: Color = [GOLD, PINK, TEAL, Color("ff7a3a")][i % 4]
			_put("lamp", _layout.frame_at(s) * Transform3D(Basis(), Vector3(side * 41.5, 0, 0)), Color(0, 0, 0, 0), color)
			if _is_plain(s + step) and _is_plain(s + step * 0.5):
				var from := _layout.point(s, side * 41.5, 13.2)
				var to := _layout.point(s + step, side * 41.5, 13.2)
				var back := (from - to)
				var right := Vector3.UP.cross(back).normalized()
				_put("string", Transform3D(Basis(right, back.cross(right).normalized(), back), (from + to) * 0.5), Color(0, 0, 0, 0), BULB)


## Hoops of light round the road where it twists or flies high.
func _add_hoops() -> void:
	for i in int(_layout.length / HOOPS):
		var s := (i + 0.5) * HOOPS
		var road := _layout.frame_at(s)
		var type: String = _layout.piece_at(s).get("type", "")
		if not _runs_here(s) or _layout.piece_at(s).get("wheel", false) or _layout.piece_at(s).get("tunnel", false):
			continue
		if type in ["loop", "corkscrew", "drop"] or road.origin.y - _ground(road.origin) > HOOP * 1.3:
			_put("hoop", road * Transform3D(Basis(), Vector3(0, 6, 0)), Color(0, 0, 0, 0), Color.from_hsv(fposmod(i * 0.09, 1.0), 0.8, 1.0))


## Steel towers under the road where it is high up, crossed like those of a wooden coaster.
func _add_towers() -> void:
	var roads := {}
	for i in int(_layout.length / 14.0):
		var p := _layout.point(i * 14.0, 0.0, 0.0)
		roads.get_or_add(Vector2i(floori(p.x / 70.0), floori(p.z / 70.0)), []).append(Vector4(p.x, p.y, p.z, i * 14.0))
	var last: Array[Vector3] = []
	var last_at := -9
	var last_foot := 0.0
	for i in int(_layout.length / TOWERS):
		var s := (i + 0.5) * TOWERS
		var road := _layout.frame_at(s)
		if not _runs_here(s) or _layout.gap_at(s) != Vector2.ZERO or _layout.piece_at(s).get("tunnel", false):
			continue
		if road.basis.y.y < 0.75:
			# Loops, twists and drops hang between tall legs on both sides.
			if i % 3 == 0:
				_hold(road, s, roads)
			continue
		var tops: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			tops.append(road * Vector3(side * 30.0, -2.0, 0.0))
		var foot := minf(_ground(tops[0]), _ground(tops[1]))
		if minf(tops[0].y, tops[1].y) - foot < HIGH:
			continue
		var free := true
		for a in range(-1, 2):
			for b in range(-1, 2):
				for p: Vector4 in roads.get(Vector2i(floori(road.origin.x / 70.0) + a, floori(road.origin.z / 70.0) + b), []):
					if minf(absf(p.w - s), _layout.length - absf(p.w - s)) > 160.0 and p.y < road.origin.y - 5.0 and Vector2(p.x - road.origin.x, p.z - road.origin.z).length() < 76.0:
						free = false
		if not free:
			for side: float in [-1.0, 1.0]:
				_put("glow", Coaster._beam(_layout.point(s - TOWERS * 0.5, side * 32.0, -2.4), _layout.point(s + TOWERS * 0.5, side * 32.0, -2.4), 1.2), Color(0, 0, 0, 0), Color.from_hsv(fposmod(s / 2600.0, 1.0), 0.7, 1.0))
			continue
		var paint: Color = Color("fff4e2") if absf(road.basis.z.y) > 0.06 or tops[0].y - foot > 60.0 else [Color("e8364a"), Color("18b8c4"), Color("f2b41e"), Color("8a4ae0")][int(s / 2400.0) % 4]
		if last_at == i - 1:
			for k in 2:
				# Tied to the frame before it, along the road and crossed.
				_put("beam", Coaster._beam(last[k], tops[k], 1.3), Color(0, 0, 0, 0), paint)
				var down := minf(tops[k].y - foot, BAY)
				if tops[k].y - foot > 40.0:
					# Bulbs along the lower edge, as this part is seen from below.
					_put("glow", Coaster._beam(last[k] + Vector3.DOWN * 1.4, tops[k] + Vector3.DOWN * 1.4, 1.0), Color(0, 0, 0, 0), Color.from_hsv(fposmod(s / 5200.0, 1.0), 0.7, 1.0))
				_put("beam", Coaster._beam(last[k] + Vector3.DOWN * minf(down, last[k].y - last_foot), tops[k], 0.9), Color(0, 0, 0, 0), paint)
				_put("beam", Coaster._beam(last[k], tops[k] + Vector3.DOWN * down, 0.9), Color(0, 0, 0, 0), paint)
		last = tops
		last_at = i
		last_foot = foot
		for k in 2:
			_put("beam", Coaster._beam(Vector3(tops[k].x, foot - 3.0, tops[k].z), tops[k], 2.2), Color(0, 0, 0, 0), paint)
		var bays := maxi(roundi((minf(tops[0].y, tops[1].y) - foot) / BAY), 1)
		for bay in bays:
			var low := []
			var high := []
			for k in 2:
				low.append(Vector3(tops[k].x, lerpf(foot, tops[k].y, float(bay) / bays), tops[k].z))
				high.append(Vector3(tops[k].x, lerpf(foot, tops[k].y, (bay + 1.0) / bays), tops[k].z))
			_put("beam", Coaster._beam(low[0], high[1], 1.2), Color(0, 0, 0, 0), paint)
			_put("beam", Coaster._beam(low[1], high[0], 1.2), Color(0, 0, 0, 0), paint)
			_put("beam", Coaster._beam(high[0], high[1], 1.4), Color(0, 0, 0, 0), paint)


## Two legs on each side that hold the road where it is steep or upside down.
func _hold(road: Transform3D, s: float, roads: Dictionary) -> void:
	for side: float in [-1.0, 1.0]:
		var top := road * Vector3(side * 39.0, -2.0, 0.0)
		var out := Vector3(road.basis.x.x, 0, road.basis.x.z)
		if out.length() < 0.35:
			continue
		out = out.normalized() * side
		var foot := top + out * 26.0
		foot.y = _ground(foot) - 3.0
		if top.y - foot.y < 20.0:
			continue
		var free := true
		for k in 9:
			var at := top.lerp(foot, (k + 0.6) / 9.0)
			for a in range(-1, 2):
				for b in range(-1, 2):
					for p: Vector4 in roads.get(Vector2i(floori(at.x / 70.0) + a, floori(at.z / 70.0) + b), []):
						free = free and Vector3(p.x, p.y, p.z).distance_to(at) > 38.0
		if not free:
			continue
		_put("beam", Coaster._beam(foot, top, 3.0), Color(0, 0, 0, 0), Color("fff4e2"))
		var second := foot + road.basis.z.slide(Vector3.UP).normalized() * 16.0 if absf(road.basis.z.y) < 0.95 else foot + out * 18.0
		_put("beam", Coaster._beam(second, top, 2.0), Color(0, 0, 0, 0), Color("fff4e2"))


func _add_fireworks() -> void:
	var quad := QuadMesh.new()
	var spots: Array[Transform3D] = []
	var ways: Array[Color] = []
	for burst in BURSTS:
		var s := fposmod(-700.0 + burst * 90.0, _layout.length)
		var side := -1.0 if burst % 2 else 1.0
		var road := _layout.frame_at(s)
		var at := road.origin + road.basis.x * side * _rng.randf_range(220.0, 420.0) + Vector3.UP * _rng.randf_range(170.0, 330.0)
		for spark in SPARKS:
			var way := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized() * _rng.randf_range(0.75, 1.0)
			spots.append(Transform3D(Basis(), at))
			ways.append(Color(way.x * 0.5 + 0.5, way.y * 0.5 + 0.5, way.z * 0.5 + 0.5, burst / 64.0))
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, quad, spots, [], ways)
	var paint := ShaderMaterial.new()
	paint.shader = FIREWORKS
	node.material_override = paint
	node.extra_cull_margin = 400.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
