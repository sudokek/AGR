class_name OverheadLooks
## What passes close over the road looks like, see Overheads: each kind of scenery has a few
## things of its own, made out of the same shapes in its own colors.
##
## All are modelled the way they hang over a level road: x across it, y up from it, z along
## it. Over the road nothing comes lower than LOW, and what holds them up stands behind both
## walls and reaches down to FOOT, from where the scenery makes it as long as it has to be.

const LOW := Overheads.LOWEST
const FOOT := -Scenery.FOOT
## Where there is no ground they go all the way round the road, this far under it (m).
const UNDER := -9.0
## How far out the middle of what holds them up stands (m).
const OUT := 43.5
## How a face looks to the scenery's paint: plain, lit windows, glowing softly, glowing.
const PLAIN := Vector2(1.0, 0.0)
const WINDOWS := Vector2(0.5, 0.0)
const SOFT := Vector2(0.25, 0.0)
const LIT := Vector2(0.0, 0.0)

## By kind of scenery. paint: main, second, dark, light and glowing color, taken from what
## hangs over its roads already. things: the shape, and what is special about it here.
const WORLDS := {
	"city": {"paint": ["1a1e36", "10131f", "080912", "2c3352", "ff8b3f"], "things": [["beam", {"rail": true}], ["cables", {"glow": "099fff"}], ["duct", {"rings": true}]]},
	"neon": {"paint": ["0f1230", "0b0d1f", "03040b", "1b2050", "ff0c63"], "things": [["duct", {"rings": true, "glow": "07c9ff"}], ["beam", {}], ["cables", {"glow": "ff7210"}]]},
	"towers": {"paint": ["ebeff3", "b0a999", "6b6e6e", "ff3102", "ffefb6"], "things": [["duct", {"windows": "4696ed"}], ["beam", {"rail": true}], ["truss", {}]]},
	"peaks": {"paint": ["2a180d", "1a202f", "121724", "dae6ff", "58a7e2"], "things": [["timber", {"cap": true}], ["rock", {"main": "28324a", "second": "1a202f"}], ["rock", {"main": "58a7e2", "second": "2f6fa8", "icicles": true}]]},
	"forest": {"paint": ["2c190c", "1a0e07", "110905", "1b5a1c", "46cda0"], "things": [["limb", {"leaves": "0c400f"}], ["log", {"moss": "1b3113"}], ["vines", {"leaves": "0c400f"}]]},
	"canyon": {"paint": ["a64918", "6e1b07", "460f05", "c4702e", "ffb047"], "things": [["rock", {}], ["timber", {"main": "4a2410", "second": "2f1408"}], ["ribs", {"main": "d1af84", "second": "a37c50"}]]},
	"refinery": {"paint": ["be5906", "262c38", "521a09", "948971", "ffaf47"], "things": [["pipes", {}], ["truss", {"main": "948971"}], ["duct", {"main": "262c38", "second": "be5906"}]]},
	"ruins": {"paint": ["5a5749", "424037", "282723", "1b2b14", "34ffaf"], "things": [["lintel", {}], ["log", {"stone": true, "moss": "1b2b14"}], ["limb", {"main": "2a1a0e", "second": "1a0e07", "leaves": "0c400f"}]]},
	"sea": {"paint": ["860f0a", "c1cdde", "262c38", "c1cdde", "ffe26e"], "things": [["truss", {}], ["cables", {"main": "c1cdde"}], ["beam", {}]]},
	"crystal": {"paint": ["11ff94", "1a34ff", "0b0818", "ff1aa0", "11ff94"], "things": [["prism", {"soft": true}], ["rock", {"main": "1c1440", "second": "0b0818", "light": "2a1f66", "veins": "1a34ff"}], ["prism", {"soft": true, "main": "ff1aa0", "second": "521bff", "glow": "ff1aa0"}]]},
	"asteroid": {"paint": ["ed7802", "262029", "0b080c", "d5c5a4", "008450"], "things": [["duct", {"main": "262029", "second": "ed7802"}], ["rock", {"main": "401a10", "second": "220c0a", "light": "5a2a1a", "veins": "008450"}], ["beam", {}]]},
	"asteroid_pit": {"paint": ["ed7802", "0b080c", "1a0815", "d5c5a4", "ff6929"], "things": [["truss", {}], ["rock", {"main": "632212", "second": "40110a", "light": "7d4030"}], ["duct", {"main": "262029", "second": "ed7802"}]]},
	"canopy": {"paint": ["861306", "520a06", "290424", "b8290e", "3cff99"], "things": [["limb", {"leaves": "097b42"}], ["vines", {"leaves": "09592f"}], ["log", {"moss": "097b42"}]]},
	"canopy_floor": {"paint": ["4b1007", "2c0906", "12030d", "7a1d0b", "18d150"], "things": [["limb", {"leaves": "03361c"}], ["log", {"moss": "13813a"}], ["vines", {"leaves": "03361c", "glow": "ff570a"}]]},
	"clouds": {"paint": ["e4c794", "9b7b52", "0f1628", "ff3106", "ffb040"], "things": [["truss", {}], ["cables", {"main": "9b7b52"}], ["beam", {"rail": true}]]},
	"dunes": {"paint": ["d1af6e", "946733", "671507", "eddaab", "0ce2ba"], "things": [["ribs", {"main": "e6d0a0", "second": "b6965c"}], ["hull", {"main": "505c5c", "second": "151c21", "light": "b6ab90"}], ["rock", {}]]},
	"glow": {"paint": ["0b1450", "03062a", "020107", "1a10a0", "07deff"], "things": [["limb", {"leaves": "05602b", "buds": true}], ["vines", {"leaves": "1a10a0", "glow": "ff09a4"}], ["log", {"moss": "0a5a50", "buds": true}]]},
	"gorge": {"paint": ["505d80", "891b3c", "212942", "048c63", "ff6e11"], "things": [["rock", {}], ["beam", {"main": "891b3c", "second": "212942"}], ["cables", {"main": "52091f"}]]},
	"icemoon": {"paint": ["2874c1", "037b71", "0f2a55", "c9e0f3", "2cedc9"], "things": [["rock", {"icicles": true}], ["prism", {}], ["pipes", {"main": "a6bacf", "second": "c12205", "cap": true}]]},
	"moon": {"paint": ["444444", "242424", "101010", "777777", "ff6706"], "things": [["rock", {}], ["truss", {"main": "8c8c8c"}], ["pipes", {"main": "8c8c8c", "second": "373737"}]]},
	"reef": {"paint": ["ff2424", "94052a", "5a0820", "ff134d", "24ffd1"], "things": [["limb", {"buds": true, "leaves": "ff8911"}], ["ribs", {"main": "d1af74", "second": "91653e"}], ["hull", {"main": "35524e", "second": "17302e", "light": "ff3105"}]]},
	"rigs": {"paint": ["c96903", "4d0405", "0d151a", "b6b69b", "ff6e05"], "things": [["pipes", {}], ["truss", {"second": "901a03"}], ["beam", {"main": "901a03"}]]},
	"rigs_ice": {"paint": ["c96903", "4d0405", "16211d", "d5e8f8", "ff6e05"], "things": [["pipes", {"cap": true}], ["rock", {"main": "74abda", "second": "2f62b0", "icicles": true}], ["truss", {"cap": true}]]},
	"station": {"paint": ["dae0e8", "4e5c74", "2a3550", "c1650a", "0ac5ff"], "things": [["truss", {}], ["beam", {}], ["pipes", {"main": "9ba9be", "second": "c1650a"}]]},
	"swamp": {"paint": ["2a180b", "170d06", "0b0603", "475226", "90e20c"], "things": [["limb", {"leaves": "192406"}], ["vines", {"leaves": "242d12"}], ["log", {"moss": "403a26", "buds": true}]]},
	"toxic": {"paint": ["751f06", "442d04", "1a0502", "8c5c06", "26ff06"], "things": [["pipes", {"drips": true}], ["log", {"stack": true, "main": "41433b", "second": "751f06"}], ["duct", {}]]},
	"volcano": {"paint": ["1c181f", "0b0a0f", "060508", "2a242c", "ff2301"], "things": [["rock", {"veins": "ff2301"}], ["prism", {}], ["limb", {"main": "140c0c", "second": "0b0709", "bare": true}]]},
	"wrecks": {"paint": ["776a6e", "2f283c", "09070d", "cfc1a9", "0ccfff"], "things": [["ribs", {"steel": true, "main": "365271", "second": "0b1b37"}], ["hull", {}], ["pipes", {"main": "908098", "second": "540c06"}]]},
	"wrecks_tide": {"paint": ["776a6e", "521208", "09070d", "03402c", "0ccfff"], "things": [["ribs", {"steel": true, "main": "521208", "second": "2a0a06", "weed": "178642"}], ["hull", {"main": "5a4e56", "second": "2f283c", "weed": "03402c"}], ["pipes", {"main": "776a6e", "second": "b66b1f", "weed": "03402c"}]]},
}

static var _made := {}
static var _lock := Mutex.new()


## What there is of them in a kind of scenery: [shape, what is special about it].
static func kinds_of(id: String) -> Array:
	return (WORLDS[id] if WORLDS.has(id) else WORLDS.city).things


## One of them as {mesh, faces}, where `faces` are its corners. Every map with the same world needs it again, and maps are
## built on two threads.
static func model(id: String, what: int) -> Dictionary:
	var key := "%s/%d" % [id, what]
	_lock.lock()
	if not _made.has(key):
		_made[key] = _make(id, what)
	var found: Dictionary = _made[key]
	_lock.unlock()
	return found


static func _make(id: String, what: int) -> Dictionary:
	var world: Dictionary = WORLDS[id] if WORLDS.has(id) else WORLDS.city
	var thing: Array = world.things[what]
	var look: Dictionary = (thing[1] as Dictionary).duplicate()
	for i in 5:
		var name: String = ["main", "second", "dark", "light", "glow"][i]
		look[name] = Color(look.get(name, world.paint[i]) as String)
	look.foot = UNDER if Scenery.KINDS[id].has("floats") else FOOT
	var kit := HeadKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, what])
	match thing[0]:
		"beam": _beam(kit, look)
		"truss": _truss(kit, look)
		"pipes": _pipes(kit, look)
		"duct": _duct(kit, look)
		"cables": _cables(kit, look)
		"timber": _timber(kit, look)
		"lintel": _lintel(kit, look, rng)
		"rock": _rock(kit, look, rng)
		"prism": _prism(kit, look)
		"limb": _limb(kit, look, rng)
		"log": _log(kit, look, rng)
		"vines": _vines(kit, look, rng)
		"ribs": _ribs(kit, look, rng)
		"hull": _hull(kit, look, rng)
	if Scenery.KINDS[id].has("floats"):
		# Nothing there stands on anything, so it closes round the road.
		kit.box(Vector3(0.0, UNDER, 0.0), Vector3(OUT * 2.0 + 4.0, 3.0, 4.0), look.second, PLAIN)
	return _finish(kit)


## Painted like all the scenery, which has nothing but colors and one thing it is told about
## each face.
static func _finish(kit: HeadKit) -> Dictionary:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = kit._points
	arrays[Mesh.ARRAY_NORMAL] = kit._normals
	arrays[Mesh.ARRAY_COLOR] = kit._colors
	arrays[Mesh.ARRAY_TEX_UV] = kit._looks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {"mesh": mesh, "faces": kit._points}


# --- Built things ---

## Two square posts that hold something up, with a wider head and a foot.
static func _piers(kit: HeadKit, look: Dictionary, wide: float, deep: float, top: float) -> void:
	var foot: float = look.foot
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * OUT, (top + foot) * 0.5, 0.0), Vector3(wide, top - foot, deep), look.second, PLAIN)
		kit.box(Vector3(side * (OUT - 0.4), top - 1.0, 0.0), Vector3(wide + 2.6, 2.0, deep + 1.4), look.dark, PLAIN)


## A heavy girder, with lights along its lower edges.
static func _beam(kit: HeadKit, look: Dictionary) -> void:
	_piers(kit, look, 4.2, 4.6, LOW + 0.1)
	kit.box(Vector3(0.0, LOW + 0.4, 0.0), Vector3(94.0, 0.8, 7.0), look.second, PLAIN)
	kit.box(Vector3(0.0, LOW + 2.4, 0.0), Vector3(94.0, 3.4, 4.0), look.main, PLAIN)
	kit.box(Vector3(0.0, LOW + 4.3, 0.0), Vector3(94.0, 0.6, 6.4), look.second, PLAIN)
	for i in 11:
		kit.box(Vector3((i - 5) * 8.6, LOW + 2.4, 0.0), Vector3(1.0, 3.3, 6.0), look.dark, PLAIN)
	for side: float in [-1.0, 1.0]:
		for i in 10:
			kit.box(Vector3((i - 4.5) * 7.0, LOW + 0.42, side * 3.55), Vector3(5.0, 0.44, 0.2), look.glow, LIT)
	if look.has("rail"):
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.0, LOW + 5.4, side * 1.9), Vector3(94.0, 1.6, 0.7), look.light, PLAIN)


## Four chords with a zigzag between them, and lamps under it.
static func _truss(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	var low := LOW + 0.95
	var high := LOW + 5.6
	for z: float in [-2.6, 2.6]:
		kit.box(Vector3(0.0, low, z), Vector3(92.0, 1.2, 1.2), look.main, PLAIN)
		kit.box(Vector3(0.0, high, z), Vector3(92.0, 1.0, 1.0), look.main, PLAIN)
		for i in 10:
			var from := Vector3(-45.0 + i * 9.0, low if i % 2 else high, z)
			kit.bar(from, Vector3(from.x + 9.0, high if i % 2 else low, z), 0.75, look.light, PLAIN)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * OUT, (high + foot) * 0.5, z), Vector3(1.7, high - foot, 1.7), look.main, PLAIN)
	for i in 11:
		kit.box(Vector3((i - 5) * 9.0, low, 0.0), Vector3(0.9, 0.9, 5.2), look.second, PLAIN)
	for side: float in [-1.0, 1.0]:
		for y: float in [LOW - 5.0, -4.0]:
			kit.box(Vector3(side * OUT, y, 0.0), Vector3(1.2, 1.2, 5.0), look.second, PLAIN)
	for i in 5:
		kit.box(Vector3((i - 2) * 13.0, LOW + 0.7, 0.0), Vector3(3.6, 0.6, 2.0), look.dark, PLAIN)
		kit.box(Vector3((i - 2) * 13.0, LOW + 0.2, 0.0), Vector3(3.0, 0.4, 1.5), look.glow, LIT)
	if look.has("cap"):
		for z: float in [-2.6, 2.6]:
			kit.box(Vector3(0.0, high + 0.75, z), Vector3(92.4, 0.7, 1.6), look.light, PLAIN)


## Thick pipes that come up out of the ground on one side and go down again on the other.
static func _pipes(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	var top := 0.0
	for pipe: Array in [[1.75, LOW + 1.95, -2.4, "main"], [1.3, LOW + 1.5, 1.2, "second"], [0.8, LOW + 1.0, 3.7, "light"]]:
		var radius: float = pipe[0]
		var y: float = pipe[1]
		var z: float = pipe[2]
		var color: Color = look[pipe[3]]
		var out := OUT + 0.8 + radius * 0.4
		var turn := radius * 1.5
		kit.tube(Vector3(-out + turn, y, z), Vector3(out - turn, y, z), radius, 9, color, PLAIN)
		for side: float in [-1.0, 1.0]:
			kit.tube(Vector3(side * (out - turn), y, z), Vector3(side * out, y - turn, z), radius * 0.98, 9, color, PLAIN)
			kit.tube(Vector3(side * out, y - turn, z), Vector3(side * out, foot, z), radius, 9, color, PLAIN)
			kit.tube(Vector3(side * out, 1.0, z), Vector3(side * out, 2.0, z), radius * 1.25, 9, look.dark, PLAIN)
		for i in 5:
			var x := (i - 2) * 16.0 + z
			kit.tube(Vector3(x - 0.6, y, z), Vector3(x + 0.6, y, z), radius * 1.13, 9, look.dark, PLAIN)
		top = maxf(top, y + radius)
	# What holds them together, and the lamps on it.
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 39.6, LOW + 1.7, 0.4), Vector3(1.4, 5.2, 9.0), look.dark, PLAIN)
	for i in 4:
		var x := (i - 1.5) * 16.0 + 3.0
		kit.box(Vector3(x, top + 0.2, -0.6), Vector3(1.0, 0.8, 6.4), look.dark, PLAIN)
		kit.box(Vector3(x, LOW + 2.2, -4.5), Vector3(2.4, 0.9, 0.7), look.glow, LIT)
	if look.has("cap"):
		kit.box(Vector3(0.0, LOW + 3.75, -2.4), Vector3(84.0, 0.7, 2.6), look.light, PLAIN)
		kit.box(Vector3(0.0, LOW + 2.85, 1.2), Vector3(84.0, 0.6, 1.9), look.light, PLAIN)
	if look.has("drips"):
		for i in 5:
			kit.box(Vector3((i - 2) * 15.0 + 5.0, LOW + 0.5, 1.2), Vector3(1.6, 0.6, 1.4), look.glow, SOFT)
	if look.has("weed"):
		_weed(kit, Color(look.weed as String), LOW + 3.6, -2.4)


## A closed gallery on trestles: a conveyor, a walkway or a shaft.
static func _duct(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	var middle := LOW + 2.75
	kit.box(Vector3(0.0, middle, 0.0), Vector3(95.0, 5.4, 7.0), look.main, PLAIN, Basis.IDENTITY, 1.1)
	for i in 9:
		var x := (i - 4) * 10.6
		var lit: bool = look.has("rings") and i % 2 == 0 and absf(x) < 40.0
		kit.box(Vector3(x, middle, 0.0), Vector3(1.3 if not lit else 0.7, 5.42, 7.3), look.glow if lit else look.second, LIT if lit else PLAIN)
	for side: float in [-1.0, 1.0]:
		if look.has("windows"):
			kit.box(Vector3(0.0, middle + 0.2, side * 3.46), Vector3(88.0, 2.6, 0.3), Color(look.windows as String), WINDOWS)
		elif not look.has("rings"):
			for i in 8:
				kit.box(Vector3((i - 3.5) * 10.6, middle - 0.6, side * 3.5), Vector3(5.4, 0.7, 0.3), look.glow, LIT)
		for z: float in [-2.4, 2.4]:
			kit.box(Vector3(side * OUT, (LOW + foot) * 0.5, z), Vector3(1.8, LOW - foot + 1.0, 1.4), look.second, PLAIN)
		for y: float in [LOW - 3.0, -2.0]:
			kit.box(Vector3(side * OUT, y, 0.0), Vector3(1.3, 1.2, 4.6), look.dark, PLAIN)
	kit.box(Vector3(0.0, middle + 3.2, 0.0), Vector3(95.0, 1.0, 3.0), look.dark, PLAIN)


## A bundle of cables that sags between two masts, with lamps all along it.
static func _cables(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * OUT, (20.0 + foot) * 0.5, 0.0), Vector3(2.4, 20.0 - foot, 2.4), look.second, PLAIN)
		kit.box(Vector3(side * OUT, 17.6, 0.0), Vector3(2.0, 1.4, 9.0), look.dark, PLAIN)
		kit.box(Vector3(side * OUT, 20.4, 0.0), Vector3(1.4, 0.9, 1.4), look.glow, LIT)
	var sags := func(x: float, up: float) -> float: return LOW + up + (17.4 - LOW - up) * pow(absf(x) / OUT, 2.6)
	for cable: Vector3 in [Vector3(-3.4, 2.3, 0.75), Vector3(0.0, 2.7, 1.0), Vector3(3.4, 2.3, 0.75)]:
		for i in 12:
			var x := lerpf(-OUT, OUT, i / 12.0)
			var next := lerpf(-OUT, OUT, (i + 1) / 12.0)
			kit.tube(Vector3(x, sags.call(x, cable.y), cable.x), Vector3(next, sags.call(next, cable.y), cable.x), cable.z * 0.8, 5, look.main, PLAIN)
	for i in 9:
		var x := (i - 4) * 8.0
		var y: float = sags.call(x, 2.4)
		kit.box(Vector3(x, y, 0.0), Vector3(1.1, 1.7, 8.6), look.dark, PLAIN)
		for z: float in [-3.4, 3.4]:
			kit.box(Vector3(x, y - 1.3, z), Vector3(2.0, 0.7, 1.8), look.dark, PLAIN)
			kit.box(Vector3(x, y - 1.8, z), Vector3(1.6, 0.7, 1.4), look.glow, LIT)


## Two logs on two posts each, tied together.
static func _timber(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	for z: float in [-2.0, 2.0]:
		var y := LOW + 1.6 + (0.5 if z > 0.0 else 0.0)
		kit.tube(Vector3(-48.5, y, z), Vector3(48.5, y, z), 1.55, 8, look.main, PLAIN, 1.35)
		for side: float in [-1.0, 1.0]:
			kit.tube(Vector3(side * OUT, foot, z), Vector3(side * OUT, y + 3.4, z), 1.5, 8, look.second, PLAIN, 1.2)
			kit.bar(Vector3(side * OUT, y - 9.0, z), Vector3(side * 38.2, y - 1.0, z), 1.2, look.second, PLAIN)
		if look.has("cap"):
			kit.box(Vector3(0.0, y + 1.5, z), Vector3(96.0, 0.7, 2.0), look.light, PLAIN)
	for i in 7:
		kit.box(Vector3((i - 3) * 13.0, LOW + 1.85, 0.0), Vector3(1.1, 3.6, 7.2), look.dark, PLAIN)
	for i in 6:
		kit.box(Vector3((i - 2.5) * 13.0, LOW + 0.9, -3.8), Vector3(1.3, 1.4, 1.0), look.glow, LIT)


## Blocks of stone across two pillars, with signs that still glow.
static func _lintel(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * OUT, (LOW + foot) * 0.5, 0.0), Vector3(5.6, LOW - foot, 6.0), look.second, PLAIN)
		for y: float in [LOW - 1.2, LOW - 6.5]:
			kit.box(Vector3(side * OUT, y, 0.0), Vector3(8.0, 1.8, 8.6), look.main if y > LOW - 2.0 else look.dark, PLAIN)
	var x := -48.0
	while x < 47.0:
		var wide := minf(rng.randf_range(11.0, 17.0), 48.0 - x)
		var high := rng.randf_range(3.6, 5.6)
		var low := LOW + rng.randf_range(0.0, 0.35)
		kit.box(Vector3(x + wide * 0.5, low + high * 0.5, rng.randf_range(-0.3, 0.3)), Vector3(wide - 0.25, high, rng.randf_range(6.6, 7.6)), (look.main as Color).lerp(look.second, rng.randf()), PLAIN, Basis.IDENTITY, 0.45)
		if rng.randf() < 0.5:
			kit.box(Vector3(x + wide * 0.5, low + high + 0.2, rng.randf_range(-1.0, 1.0)), Vector3(wide * 0.7, 0.8, 5.0), look.light, PLAIN)
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x + wide * 0.5, low + 1.6, z * 3.85), Vector3(minf(wide * 0.3, 3.0), 1.2, 0.3), look.glow, LIT)
		x += wide


# --- Grown and broken things ---

## A bridge of rock or ice on two feet of it. Its top has another color than its sides.
static func _rock(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	var lifts := 1.5 if look.has("icicles") else 0.0
	var path: Array[Vector4] = [Vector4(-44.5, foot, 0.0, 4.2), Vector4(-44.5, -20.0, 0.0, 4.2), Vector4(-44.2, 0.0, 0.0, 4.2), Vector4(-42.5, 9.0, 0.0, 4.6), Vector4(-34.0, 13.8, 0.0, 3.8),
		Vector4(-22.0, 13.7, 0.5, 3.3), Vector4(-11.0, 13.2, -0.4, 2.9), Vector4(0.0, 13.5, 0.3, 3.2), Vector4(12.0, 13.1, -0.3, 2.8), Vector4(23.0, 13.8, 0.4, 3.4), Vector4(34.0, 13.8, 0.0, 3.9),
		Vector4(42.5, 9.0, 0.0, 4.6), Vector4(44.2, 0.0, 0.0, 4.2), Vector4(44.5, -20.0, 0.0, 4.2), Vector4(44.5, foot, 0.0, 4.2)]
	var rings: Array[PackedVector3Array] = []
	var sides := 8
	for i in path.size():
		var at := Vector3(path[i].x, path[i].y, path[i].z)
		var way := _way(path, i)
		var up := Vector3(-way.y, way.x, 0.0)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			var size := path[i].w * rng.randf_range(0.82, 1.14)
			var p := at + up * sin(a) * size + Vector3(0.0, 0.0, cos(a) * minf(size * 1.15, Overheads.DEEP - 0.3))
			if absf(p.x) < 39.0:
				p.y = maxf(p.y + lifts, LOW + lifts + rng.randf_range(0.0, 0.5))
			ring.append(p)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			var four: PackedVector3Array = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
			var middle := (four[0] + four[1] + four[2] + four[3]) * 0.25
			var out := middle - (Vector3(path[i].x, path[i].y, path[i].z) + Vector3(path[i + 1].x, path[i + 1].y, path[i + 1].z)) * 0.5
			var color: Color = look.light if out.normalized().y > 0.55 else look.dark if out.normalized().y < -0.55 else (look.main as Color).lerp(look.second, rng.randf_range(0.0, 0.6))
			# Two triangles, as four corners of rough rock are never level.
			for three: Array in [[0, 1, 2], [0, 2, 3]]:
				kit.face([four[three[0]], four[three[1]], four[three[2]]], out, color, PLAIN)
	if look.has("icicles"):
		for i in 13:
			var at := Vector3((i - 6) * 5.4 + rng.randf_range(-1.5, 1.5), LOW + lifts + 0.9, rng.randf_range(-2.2, 2.2))
			kit.tube(at, Vector3(at.x, LOW + rng.randf_range(0.0, 0.7), at.z), rng.randf_range(0.5, 0.85), 5, look.light, PLAIN, 0.05)
	if look.has("veins"):
		# Thin cracks that glow, along the edges of the faces in front and behind.
		for edge: Array in [[7, 0], [3, 4]]:
			for from: int in [4, 8]:
				var crack := PackedVector3Array()
				for i in range(from, from + 3 + rng.randi() % 2):
					crack.append(rings[i][edge[0]])
					if rng.randf() < 0.5:
						crack.append(rings[i][edge[0]].lerp(rings[i][edge[1]], rng.randf_range(0.4, 1.0)))
				var wide := PackedFloat32Array()
				for i in crack.size():
					wide.append(rng.randf_range(0.25, 0.4))
				wide[0] = 0.05
				wide[-1] = 0.05
				kit.strand(crack, wide, 1.0, Color(look.veins as String), LIT, 5, 0.0, Vector3.BACK, 1)


static func _way(path: Array[Vector4], i: int) -> Vector3:
	var from := path[maxi(i - 1, 0)]
	var till := path[mini(i + 1, path.size() - 1)]
	return Vector3(till.x - from.x, till.y - from.y, 0.0).normalized()


## Columns with six sides, some that stand and some that lie across them.
static func _prism(kit: HeadKit, look: Dictionary) -> void:
	var foot: float = look.foot
	var soft := SOFT if look.has("soft") else PLAIN
	for lying: Array in [[2.3, LOW + 2.45, 0.0, 48.5, "main"], [1.7, LOW + 1.85, -3.1, 45.0, "second"], [1.6, LOW + 1.75, 3.1, 47.0, "second"], [1.2, LOW + 5.2, -1.2, 41.0, "light"]]:
		var long: float = lying[3]
		for side: float in [-1.0, 1.0]:
			var tip := long - 3.0 * float(lying[0])
			var from := Vector3(side * tip, lying[1], lying[2])
			kit.tube(from, Vector3(side * long, lying[1], lying[2]), lying[0], 6, look[lying[4]], soft, 0.4)
		kit.tube(Vector3(-long + 3.0 * float(lying[0]), lying[1], lying[2]), Vector3(long - 3.0 * float(lying[0]), lying[1], lying[2]), lying[0], 6, look[lying[4]], soft)
	for side: float in [-1.0, 1.0]:
		for stands: Array in [[2.6, 41.8, 0.0, LOW, "second"], [2.0, 45.6, -2.4, 17.5, "main"], [1.7, 45.4, 2.6, 14.0, "dark"], [1.4, 47.4, 0.4, 21.0, "light"]]:
			var x: float = side * float(stands[1])
			var top: float = stands[3]
			kit.tube(Vector3(x, foot, stands[2]), Vector3(x, top, stands[2]), stands[0], 6, look[stands[4]], soft if stands[4] != "dark" else PLAIN)
			if top > LOW:
				kit.tube(Vector3(x, top, stands[2]), Vector3(x, top + 2.6, stands[2]), stands[0], 6, look[stands[4]], soft, 0.2)
	for i in 5:
		kit.tube(Vector3((i - 2) * 14.0 - 0.7, LOW + 2.45, 0.0), Vector3((i - 2) * 14.0 + 0.7, LOW + 2.45, 0.0), 2.42 if soft == SOFT else 2.36, 6, look.glow if soft == SOFT else look.dark, LIT if soft == SOFT else PLAIN)


## A branch or a root that grows over the road from one side to the other.
static func _limb(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	var main: PackedVector3Array = [Vector3(-45, foot, 0), Vector3(-45, -20, 0.4), Vector3(-44, 2, 0.8), Vector3(-39.5, 10.6, 0.4), Vector3(-29, 14.4, -0.4), Vector3(-15, 13.6, -1.0), Vector3(0, 13.0, 0.2),
		Vector3(15, 12.7, 1.0), Vector3(28, 13.2, 0.6), Vector3(38, 10.6, 0.0), Vector3(43.5, 2, -0.4), Vector3(45, -20, 0), Vector3(45, foot, 0)]
	kit.strand(main, [3.9, 3.8, 3.6, 3.3, 3.1, 2.8, 2.5, 2.2, 2.0, 2.0, 2.1, 2.4, 2.8], 1.0, look.main, PLAIN, 8, 0.22, Vector3.BACK, 2)
	# A thinner one that winds round it.
	var second: PackedVector3Array = [Vector3(45, foot, 2.9), Vector3(44.5, -8, 2.9), Vector3(41, 9, 3.0), Vector3(30, 14.6, 2.8), Vector3(17, 12.6, 3.2), Vector3(4, 12.2, 2.9), Vector3(-9, 15.2, 2.4), Vector3(-20, 17.0, -1.0), Vector3(-31, 16.4, -2.6)]
	kit.strand(second, [1.9, 1.7, 1.5, 1.3, 1.2, 1.1, 0.95, 0.8, 0.5], 1.0, look.second, PLAIN, 6, 0.2, Vector3.BACK, 2)
	for i in 6:
		var x := (i - 2.5) * 11.5 + rng.randf_range(-2.0, 2.0)
		var side := -1.0 if i % 2 else 1.0
		var from := Vector3(x, 13.6, side * 1.2)
		var till := from + Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(3.5, 6.0), side * rng.randf_range(1.4, 2.6))
		kit.tube(from, till, 0.8, 5, look.second, PLAIN, 0.3)
		if look.has("leaves"):
			var leaves := Color(look.leaves as String)
			kit.blob(till, Vector3(rng.randf_range(3.4, 5.0), rng.randf_range(1.5, 2.2), 2.4), leaves.lerp(look.light, rng.randf_range(0.0, 0.25)), PLAIN, Basis.IDENTITY, 6, 3)
			# Some hangs down to where ships pass.
			kit.blob(Vector3(x + 4.0, LOW + 1.5, side * 2.4), Vector3(2.6, 1.4, 1.8), leaves.darkened(0.2), PLAIN, Basis.IDENTITY, 6, 3)
		if look.has("buds"):
			kit.blob(Vector3(x - 3.0, LOW + 1.1, -side * 2.6), Vector3(0.9, 0.9, 0.9), look.glow, LIT, Basis.IDENTITY, 6, 3)
	if look.has("bare"):
		for i in 5:
			kit.tube(Vector3((i - 2) * 14.0, 12.4, 0.0), Vector3((i - 2) * 14.0 + 2.0, LOW + 0.1, 2.0), 0.7, 5, look.second, PLAIN, 0.12)


## A fallen trunk, column or chimney that came to lie across two supports.
static func _log(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	var y := LOW + 3.0
	var stone: bool = look.has("stone")
	for side: float in [-1.0, 1.0]:
		if stone or look.has("stack"):
			kit.box(Vector3(side * OUT, (LOW + foot) * 0.5, 0.0), Vector3(6.4, LOW - foot + 1.2, 7.0), look.second, PLAIN)
			kit.box(Vector3(side * OUT, LOW - 0.6, 0.0), Vector3(8.4, 1.8, 8.8), look.dark, PLAIN)
		else:
			kit.tube(Vector3(side * OUT, foot, 0.0), Vector3(side * OUT, LOW + 1.2, 0.0), 4.4, 8, look.second, PLAIN, 3.4)
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				kit.bar(Vector3(side * OUT + cos(a) * 2.6, LOW - 0.6, sin(a) * 2.8), Vector3(side * OUT + cos(a) * 3.2, LOW + rng.randf_range(1.8, 4.2), sin(a) * 3.6), 1.3, look.dark, PLAIN)
	if stone:
		# The drums of a column.
		var x := -48.0
		while x < 47.0:
			var long := minf(rng.randf_range(8.0, 12.0), 48.5 - x)
			var radius := rng.randf_range(2.7, 2.95)
			kit.tube(Vector3(x, y, 0.0), Vector3(x + long - 0.35, y, 0.0), radius, 10, look.main if rng.randf() < 0.6 else look.second, PLAIN, radius * 0.98)
			x += long
		kit.tube(Vector3(-46.0, y, 0.0), Vector3(46.0, y, 0.0), 2.3, 8, look.dark, PLAIN)
	else:
		kit.strand([Vector3(-48.5, y, 0.0), Vector3(48.5, y - 0.3, 0.0)], [2.95, 2.45], 1.0, look.main, PLAIN, 10, 0.0 if look.has("stack") else 0.25, Vector3.BACK, 1)
		for i in 7:
			var x := (i - 3) * 13.0
			if look.has("stack"):
				kit.tube(Vector3(x - 0.7, y, 0.0), Vector3(x + 0.7, y, 0.0), 3.0, 10, look.second, PLAIN)
			else:
				# The stumps of branches.
				var a := rng.randf_range(0.4, 2.7)
				kit.tube(Vector3(x, y, 0.0), Vector3(x + 1.5, y + sin(a) * 5.2, cos(a) * 4.4), 0.9, 5, look.second, PLAIN, 0.45)
	if look.has("moss"):
		var moss := Color(look.moss as String)
		for i in 8:
			kit.blob(Vector3((i - 3.5) * 11.0 + rng.randf_range(-3.0, 3.0), y + 2.3, rng.randf_range(-1.0, 1.0)), Vector3(rng.randf_range(3.0, 5.5), 1.2, 2.4), moss.lerp(look.main, rng.randf_range(0.0, 0.25)), PLAIN, Basis.IDENTITY, 6, 3)
	if look.has("buds"):
		for i in 7:
			var side := -1.0 if i % 2 else 1.0
			kit.blob(Vector3((i - 3) * 9.0 + 2.0, y - 0.8, side * 2.9), Vector3(1.5, 0.45, 1.1), look.glow, LIT, Basis.IDENTITY, 6, 2)
	if look.has("stack"):
		for i in 6:
			kit.box(Vector3((i - 2.5) * 13.0, y - 0.4, -2.75), Vector3(3.0, 0.9, 0.7), look.glow, SOFT)


## Thick vines between two trunks, with bunches of leaves that hang down from them.
static func _vines(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	var leaves := Color(look.leaves as String)
	for side: float in [-1.0, 1.0]:
		var trunk: PackedVector3Array = [Vector3(side * 45, foot, 0), Vector3(side * 44.5, -15, 0), Vector3(side * 43.5, 6, 0), Vector3(side * 44.5, 20, 0), Vector3(side * 43.0, 23, 0)]
		kit.strand(trunk, [3.6, 3.0, 2.4, 1.9, 0.8], 1.0, look.main, PLAIN, 7, 0.22, Vector3.BACK, 2)
		kit.blob(Vector3(side * 43.5, 20.5, 0.0), Vector3(5.2, 2.6, 4.6), leaves, PLAIN, Basis.IDENTITY, 7, 3)
	for vine: Vector3 in [Vector3(-2.6, 13.4, 0.95), Vector3(0.2, 14.2, 1.25), Vector3(2.8, 13.0, 0.85)]:
		var path: PackedVector3Array = [Vector3(-44, 18.5, vine.x * 0.4), Vector3(-30, vine.y + 1.4, vine.x), Vector3(-13, vine.y - 0.3, vine.x), Vector3(4, vine.y + 0.2, vine.x), Vector3(19, vine.y - 0.2, vine.x), Vector3(31, vine.y + 1.6, vine.x), Vector3(44, 18.0, vine.x * 0.4)]
		kit.strand(path, [vine.z * 1.2, vine.z, vine.z * 0.9, vine.z, vine.z * 0.9, vine.z, vine.z * 1.2], 1.0, look.main if vine.z > 1.0 else look.second, PLAIN, 6, 0.2, Vector3.BACK, 2)
	for i in 13:
		var x := (i - 6) * 5.2 + rng.randf_range(-1.2, 1.2)
		var z := rng.randf_range(-3.0, 3.0)
		var tip := LOW + rng.randf_range(0.0, 1.2)
		kit.tube(Vector3(x, 14.0, z), Vector3(x, tip + 0.6, z), 0.42, 5, look.second, PLAIN, 0.3)
		if i % 3 == 1:
			kit.blob(Vector3(x, tip + 0.8, z), Vector3(0.95, 0.8, 0.95), look.glow, LIT, Basis.IDENTITY, 6, 3)
		else:
			kit.blob(Vector3(x, tip + 1.2, z), Vector3(rng.randf_range(1.6, 2.6), 1.2, 1.7), leaves.lerp(look.light, rng.randf_range(0.0, 0.3)), PLAIN, Basis.IDENTITY, 6, 3)
	for i in 7:
		kit.blob(Vector3((i - 3) * 10.0 + rng.randf_range(-2.0, 2.0), 14.6, rng.randf_range(-1.5, 1.5)), Vector3(4.4, 1.6, 3.0), leaves.lerp(look.light, rng.randf_range(0.0, 0.3)), PLAIN, Basis.IDENTITY, 6, 3)


## Ribs of something huge, bones or steel. Each stands by itself, and one is broken off.
static func _ribs(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	var steel: bool = look.has("steel")
	var sides := 4 if steel else 7
	for z: float in [-2.8, 2.8]:
		for side: float in [-1.0, 1.0]:
			var ends := 4.0 if side * z > 0.0 else -6.0
			var path: PackedVector3Array = [Vector3(side * 45, foot, z), Vector3(side * 45.5, -20, z), Vector3(side * 44, 3, z), Vector3(side * 39, 10.8, z), Vector3(side * 30, 13.4, z), Vector3(side * 18, 13.2, z)]
			# The one that is broken ends well short of the other.
			var till := -ends if ends < 0.0 else ends
			path.append(Vector3(side * (till + 5.0), 12.7, z))
			path.append(Vector3(side * till, 12.0 if steel else 11.3, z))
			kit.strand(path, [2.6, 2.4, 2.2, 2.0, 1.8, 1.6, 1.25, 0.95 if steel else 0.6], 0.85, look.main if z < 0.0 else (look.main as Color).lerp(look.second, 0.45), PLAIN, sides, 0.2, Vector3.BACK, 2)
			if steel:
				# What is left of the plates between them.
				for i in 3:
					var x := side * (13.0 + i * 9.5)
					if z < 0.0 and rng.randf() < 0.75:
						kit.box(Vector3(x, 14.4, 0.0), Vector3(8.6, 0.7, 7.6), look.second if i % 2 else look.light, PLAIN)
				kit.box(Vector3(side * 26.0, 11.9, z), Vector3(2.4, 0.6, 2.4), look.glow, LIT)
			else:
				for i in 3:
					kit.blob(Vector3(side * (14.0 + i * 8.0), 14.5, z), Vector3(1.9, 1.3, 1.6), look.second, PLAIN, Basis.IDENTITY, 6, 3)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 45.0, -1.0, 0.0), Vector3(2.4, 2.4, 7.0), look.second, PLAIN)
	if look.has("weed"):
		_weed(kit, Color(look.weed as String), 14.6, 0.0)


## A piece of a ship's side that fell across two others.
static func _hull(kit: HeadKit, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var foot: float = look.foot
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * OUT, (LOW + foot) * 0.5, 0.0), Vector3(7.0, LOW - foot + 0.6, 7.6), look.second, PLAIN)
		for y: float in [LOW - 3.4, LOW - 8.4, LOW - 14.4]:
			kit.box(Vector3(side * OUT, y, 0.0), Vector3(7.8, 1.2, 8.4), look.dark, PLAIN)
	var shape: PackedVector2Array = [Vector2(-48, LOW + 0.5), Vector2(-31, LOW), Vector2(-8, LOW + 0.1), Vector2(9, LOW + 0.5), Vector2(30, LOW), Vector2(48.5, LOW + 0.5), Vector2(47, LOW + 3.6), Vector2(38, LOW + 5.0),
		Vector2(31, LOW + 3.4), Vector2(19, LOW + 4.4), Vector2(11, LOW + 6.6), Vector2(2, LOW + 4.2), Vector2(-9, LOW + 5.6), Vector2(-19, LOW + 3.8), Vector2(-27, LOW + 6.0), Vector2(-39, LOW + 4.6), Vector2(-46, LOW + 5.2)]
	kit.cut(shape, Vector3.ZERO, 7.0, look.main, PLAIN)
	for z: float in [-1.0, 1.0]:
		for i in 9:
			var x := (i - 4) * 10.2 + rng.randf_range(-1.0, 1.0)
			var high := rng.randf_range(2.0, 3.0)
			kit.box(Vector3(x, LOW + 0.65 + high * 0.5, z * 3.6), Vector3(rng.randf_range(6.0, 9.0), high, 0.5), [look.light, look.second, look.main][i % 3], PLAIN)
		for i in 5:
			kit.box(Vector3((i - 2) * 15.0 + 4.0, LOW + 1.2, z * 3.95), Vector3(2.6, 0.8, 0.4), look.glow, LIT)
	for i in 8:
		kit.box(Vector3((i - 3.5) * 10.0, LOW + 1.9, 0.0), Vector3(1.0, 3.4, 8.4), look.dark, PLAIN)
	if look.has("weed"):
		_weed(kit, Color(look.weed as String), LOW + 5.0, 0.0)


## Weed that lies over something, and hangs down a little on both sides of it.
static func _weed(kit: HeadKit, color: Color, y: float, z: float) -> void:
	for i in 7:
		var x := (i - 3) * 11.0 + (i % 3) * 1.6
		kit.blob(Vector3(x, y, z), Vector3(4.2, 0.9, 3.0), color.lightened(0.05 * (i % 3)), PLAIN, Basis.IDENTITY, 6, 3)
		for side: float in [-1.0, 1.0]:
			var tip := maxf(y - 3.4 - (i % 2) * 0.8, LOW + 0.1)
			kit.tube(Vector3(x + side * 1.5, y, z + side * 2.6), Vector3(x + side * 1.5, tip, z + side * 2.7), 0.6, 5, color.darkened(0.15), PLAIN, 0.25)
