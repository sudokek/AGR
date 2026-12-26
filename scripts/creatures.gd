class_name Creatures
extends Node3D
## The animals of a world: one giant, a few small groups where there is water and something
## to eat, or flocks in the air, and on a few
## worlds locals who stand beside the road and throw things at whoever comes past. What they
## throw bounces off and does nothing. None of it is solid. The models come from
## art/scenery/creatures, and shaders/creature.gdshader moves their legs, wings and tails.

const SHADER := preload("res://shaders/creature.gdshader")
## giant: what it does. "round" flies or swims round the lap high above it, "walk" goes round
## a free place beside the road, "leap" jumps out of the ground there. pace: steps or beats
## per second. flocks: how many on a lap. camps: how many groups of locals.
const KINDS := {
	"reef": {"giant": "round", "speed": 26.0, "pace": 0.16, "flocks": 7, "beat": 1.6, "form": "school", "wide": 46.0, "sway": 0.3},
	"swamp": {"giant": "walk", "pace": 0.11, "step": 1.5, "hops": 1.0, "camps": 3},
	"gorge": {"giant": "round", "speed": 34.0, "pace": 0.14, "step": 1.6},
	"volcano": {"giant": "walk", "pace": 0.16, "flocks": 5, "beat": 1.8, "form": "wedge", "wide": 85.0},
	"dunes": {"giant": "leap", "speed": 62.0, "step": 2.2, "camps": 3},
	"clouds": {"giant": "round", "speed": 14.0, "pace": 0.1, "flocks": 7, "beat": 1.0, "form": "wedge", "wide": 95.0},
	"toxic": {"giant": "walk", "pace": 0.12, "step": 2.0},
	"glow": {"giant": "walk", "pace": 0.13, "flocks": 6, "beat": 2.6, "form": "loose", "wide": 60.0, "camps": 3},
	"icemoon": {"giant": "walk", "pace": 0.14, "step": 1.7},
}
## Where the small ones on the ground live. count: how many such places a lap has, group: how
## many live at one. does: "graze" and "drink" stand with their heads down and go a few steps
## now and then, one of them looks out. "sit" stays at the water and hops along it, "huddle"
## stands close together. pool: how wide the water is (m), and plants as [model, how many,
## nearest, furthest, size]. dry: every other one has no water, only something to eat. Scenery puts these there.
const HOMES := {
	"swamp": {"count": 9, "group": Vector2i(2, 4), "does": "sit", "pool": 13.0, "water": Color("0f2422"), "bank": Color("3b3222"), "plants": [["reeds", 5, 17.0, 24.0, 0.8], ["lily_pads", 1, 2.0, 4.0, 0.5]]},
	"gorge": {"count": 8, "dry": true, "group": Vector2i(3, 5), "does": "graze", "pool": 7.0, "water": Color("2f8f9c"), "bank": Color("4d5672"), "grass": 26, "green": Color("4fae8f"), "plants": [["gorge_talus", 2, 32.0, 40.0, 0.7]]},
	"dunes": {"count": 8, "dry": true, "group": Vector2i(3, 5), "does": "drink", "pool": 12.0, "water": Color("2fa7a0"), "bank": Color("c79d5c"), "grass": 18, "green": Color("7da24a"), "plants": [["thorn_bush", 4, 24.0, 32.0, 1.1]]},
	"toxic": {"count": 9, "group": Vector2i(2, 4), "does": "drink", "pool": 11.0, "water": Color("a6f02c"), "glows": 0.25, "bank": Color("5c4a34"), "plants": [["petrified_tree", 3, 20.0, 34.0, 1.0], ["hazard_drums", 1, 27.0, 31.0, 0.9]]},
	"icemoon": {"count": 4, "group": Vector2i(5, 8), "does": "huddle", "pool": 9.0, "water": Color("123a5c"), "bank": Color("e6f1fa"), "plants": [["shelf_blocks", 2, 26.0, 34.0, 0.8], ["rime_rocks", 1, 22.0, 26.0, 0.7]]},
}
## Where the parts of each model are joined on (m), see art/scenery/creatures/BRIEF.md.
const PARTS := {
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"reef_giant": {"tail": -48.6, "wing": 14.0, "height": 76.0, "length": 190.7},
	"swamp_giant": {"hip": 77.1, "neck": Vector2(77.1, 22.3), "height": 109.9, "length": 129.0},
	"gorge_giant": {"tail": -9.0, "wing": 5.0, "height": 19.0, "length": 158.0},
	"volcano_giant": {"hip": 22.4, "neck": Vector2(20, -17.3), "tail": 26.7, "height": 50.5, "length": 97.1},
	"dunes_giant": {"tail": -85.1, "height": 78.8, "length": 208.7, "arc": Vector3(-115.9, -7.3, 125)},
	"clouds_giant": {"tail": -21.7, "wing": 12.0, "height": 90.1, "length": 184.7},
	"toxic_giant": {"neck": Vector2(9.2, -17.7), "tail": 8.5, "height": 34.9, "length": 100.9},
	"glow_giant": {"hip": 37.8, "neck": Vector2(39.6, -16.4), "tail": 10.6, "height": 82.6, "length": 82.4},
	"icemoon_giant": {"hip": 18.9, "neck": Vector2(18.9, -4.9), "tail": 31.5, "height": 45.2, "length": 75.9},
	"reef_small": {"tail": -1.6, "height": 5.7, "length": 6.4},
	"swamp_small": {"hip": 2.7, "tail": 1.6, "height": 6.1, "length": 7.2},
	"gorge_small": {"hip": 3.7, "neck": Vector2(4, -1.5), "tail": 1.9, "height": 7.4, "length": 7.7},
	"volcano_small": {"wing": 0.3, "tail": 1.4, "height": 2.1, "length": 8.0},
	"dunes_small": {"hip": 3.4, "neck": Vector2(3.57, -0.94), "tail": 1.36, "wing": 0.68, "height": 8.0, "length": 6.7},
	"clouds_small": {"wing": 0.2, "tail": 2.25, "height": 1.0, "length": 10.2},
	"toxic_small": {"hip": 2.09, "height": 3.9, "length": 7.5},
	"glow_small": {"wing": 0.2, "height": 2.1, "length": 6.4},
	"icemoon_small": {"hip": 1.4, "tail": 1.7, "wing": 1.9, "height": 5.6, "length": 5.5},
	"swamp_local": {"hip": 1.63, "shoulder": Vector3(1.55, 2.92, 0), "hand": Vector3(2.92, 0.43, -0.52), "height": 6.6, "length": 4.7},
	"dunes_local": {"hip": 1.55, "neck": Vector2(3.7, 0), "shoulder": Vector3(0.69, 3.18, 0), "hand": Vector3(1.76, 0.52, -0.3), "height": 6.8, "length": 3.5},
	"glow_local": {"hip": 1.47, "neck": Vector2(3.86, 0), "shoulder": Vector3(0.83, 2.67, 0), "hand": Vector3(2.76, 0.37, -0.51), "height": 6.3, "length": 5.2},
	"swamp_throw": {"height": 2.3, "length": 2.0},
	"dunes_throw": {"height": 2.0, "length": 2.0},
	"glow_throw": {"height": 2.2, "length": 1.8},
	"swamp_perch": {"height": 10.8, "length": 25.9},
	"dunes_perch": {"height": 12.7, "length": 26.0},
	"glow_perch": {"height": 10.9, "length": 25.5},
	# End of the worlds.
}
## The coats of the kinds that come in several, on one model: [pattern as in the shader,
## body, marks, second color]. The first is the model as painted. A school of fish has one
## coat, so that it reads as a kind of its own. Frogs differ within a group, but only among
## the coats of one family.
const COATS := {
	"reef_small": {"second_was": Color("ffc24a"), "waist": 0.1, "coats": [[0, "ffffff", "ffffff", "ffffff"],
		[1, "ffe14a", "16203c", "ffe14a"], [2, "ff4f7a", "fff0f4", "8a1f5c"], [3, "e8fbff", "2a4fd8", "7fd8ff"],
		[4, "7a3ad0", "7dffb0", "ff8ad8"], [2, "f4f6f0", "e8481f", "e8481f"], [1, "16b8a0", "fff3c8", "ff7a2a"]]},
	"swamp_small": {"second_was": Color("e8d86a"), "waist": 2.9, "families": [[1, 2], [3, 4], [5, 6, 7]], "coats": [[0, "ffffff", "ffffff", "ffffff"],
		[2, "3fb4d8", "10222c", "2f86c0"], [1, "49c8c0", "123a4a", "2f86c0"], [1, "f2b632", "3a2414", "e08a24"], [4, "e88a2c", "3a2414", "f2b632"],
		[2, "a8d84a", "2c4a18", "6fae34"], [1, "b8d060", "4a6a1c", "6fae34"], [4, "8ec83c", "2c4a18", "a8d84a"]]},
}
const FLOCK := 9
const SCHOOL := 13
## How far a leg swings (radians), as in the shader.
const SWING := 0.38
## A herd further away than this stands still (m).
const SEEN := 1300.0
## How deep below the ground the middle of a leaping giant's circle lies, as a share of how
## wide it is. Its model is bent along that circle already.
const LEAP := 0.6
## The floor of a camp, above the road: the walls are 4.3 m high (m).
const CAMP_UP := 5.0
const LOCALS := 3
## Seconds before the ship comes past that the first arm goes back, how long a throw takes,
## and how long the thing flies.
const AHEAD := 1.05
const THROW := 0.9
const FLIGHT := 0.5
## How many throws find the ship.
const HITS := 0.7
const FALL := 60.0

## Whom the locals throw at: a function that gives a Ship or null. None, no throwing.
var target := Callable()

var _scenery: Scenery
var _rng := RandomNumberGenerator.new()
var _models := {}
## {node, what, model, middle, wide, speed, high, turn}
var _giants: Array[Dictionary] = []
## {multi, at, does, speed, hop, step, animals: [{home, at, goal, look, turn, wait, walk, low, phase, coat}]}
var _herds: Array[Dictionary] = []
## {at, ready, locals: [{node, wait, time, model, thing}]}
var _camps: Array[Dictionary] = []
## {node, from, aim, time, hit, speed, spin}
var _thrown: Array[Dictionary] = []
var _last := Vector3.INF


## Picks the camps' places beside the road, before anything else stands there.
## Gives them as [s, side].
static func camps_of(scenery: Scenery) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var length := scenery.layout.length
	for id: String in scenery.kinds:
		var count: int = KINDS.get(id, {}).get("camps", 0)
		for i in count:
			for attempt in 24:
				var s := fposmod((i + 0.45) * length / count + attempt * 23.0, length)
				var side := 1 if (i + attempt) % 2 else -1
				if scenery.has_camp_room(s, side, id) and not found.any(func(other: Vector2) -> bool: return absf(other.x - s) < 200.0):
					found.append(Vector2(s, side))
					break
	return found


func build(scenery: Scenery) -> void:
	_scenery = scenery
	_rng.seed = 23
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not scenery.kinds.any(func(id: String) -> bool: return KINDS.has(id)):
		return
	_models = Scenery.models_in(["giants", "small"])
	for id: String in scenery.kinds:
		var kind: Dictionary = KINDS.get(id, {})
		if kind.has("giant"):
			_add_giant(id, kind)
		for i in ceili(kind.get("flocks", 0) / float(scenery.kinds.size())):
			_add_flock(id, kind, i)
		if kind.has("camps"):
			_add_camps(id)
	for i in scenery.homes.size():
		_add_herd(scenery.homes[i].id, KINDS[scenery.homes[i].id], scenery.homes[i], i)
	_process(0.0)


# --- Putting them there ---

func _paint(model: String, more: Dictionary) -> ShaderMaterial:
	var part: Dictionary = PARTS.get(model, {})
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("body_long", part.get("length", 10.0))
	for key: String in ["hip", "neck", "tail", "wing", "shoulder"]:
		if part.has(key):
			paint.set_shader_parameter(key, part[key])
	for key: String in more:
		paint.set_shader_parameter(key, more[key])
	if COATS.has(model):
		var coats: Array = COATS[model].coats
		paint.set_shader_parameter("second_was", COATS[model].second_was)
		paint.set_shader_parameter("waist", COATS[model].waist)
		paint.set_shader_parameter("patterns", PackedInt32Array(coats.map(func(coat: Array) -> int: return coat[0])))
		for i in 3:
			paint.set_shader_parameter(["body", "marks", "second"][i], PackedColorArray(coats.map(func(coat: Array) -> Color: return Color(coat[i + 1] as String))))
	return paint


## Which coat animal i of group `group` has.
func _coat(model: String, group: int, i: int) -> int:
	if not COATS.has(model):
		return 0
	if not COATS[model].has("families"):
		return group % int(COATS[model].coats.size())
	var family: Array = COATS[model].families[group % int(COATS[model].families.size())]
	return family[i % family.size()]


## Where each of a group goes, as (sideways, up, back) from the one in front (m).
## "wedge": two lines behind the first, as geese fly. "school": side by side in layers, with
## a tip at both ends. "loose": the same, further apart and less even.
func _places(form: String, count: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if form == "wedge":
		for i in count:
			var row := ceilf(i / 2.0)
			found.append(Vector3((1.0 if i % 2 else -1.0) * row * 10.0, row * 0.8, row * 8.5) + _off(0.9))
		return found
	var apart := Vector3(6.0, 6.5, 8.5) if form == "school" else Vector3(13.0, 9.0, 13.0)
	# Rows of 1, 3, 4, 3 and so on, each of them a ring round the middle.
	var rows: Array[int] = [1, 3, 4, 4, 3, 1]
	for row in rows.size():
		for i in rows[row]:
			var ring := 0.0 if rows[row] == 1 else 1.0
			var a := TAU * (i + row * 0.5) / rows[row]
			found.append(Vector3(cos(a) * ring, sin(a) * ring, row) * apart + _off(0.7 if form == "school" else 2.6))
	return found.slice(0, count)


func _off(by: float) -> Vector3:
	return Vector3(_rng.randf_range(-by, by), _rng.randf_range(-by, by), _rng.randf_range(-by, by))


func _one(model: String, paint: ShaderMaterial, reach: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _models[model]
	node.material_override = paint
	node.extra_cull_margin = reach
	add_child(node)
	return node


## How fast something with legs has to go so that its feet don't slide (m/s).
static func _walks(model: String, pace: float) -> float:
	return 4.0 * PARTS.get(model, {}).get("hip", 1.0) * sin(SWING) * pace


func _add_giant(id: String, kind: Dictionary) -> void:
	var model := id + "_giant"
	if not _models.has(model):
		return
	var length: float = PARTS[model].length
	var giant := {"what": kind.giant, "model": model, "turn": _rng.randf() * TAU, "high": 0.0, "long": length}
	if kind.giant == "round":
		var highest := 0.0
		for i in int(_scenery.layout.length / 40.0):
			highest = maxf(highest, _scenery.layout.point(i * 40.0, 0.0, 0.0).y)
		var middle := _scenery.bounds.get_center()
		giant.middle = Vector3(middle.x, highest + 85.0 + PARTS[model].height * 0.5, middle.y)
		giant.wide = (_scenery.bounds.size * 0.5).max(Vector2.ONE * length * 1.5)
		giant.speed = kind.speed
		giant.node = _one(model, _paint(model, {"pace": kind.pace, "sway": 0.12, "flap": 0.3}), length)
	else:
		var leaps: bool = kind.giant == "leap"
		var wide := 0.0 if leaps else maxf(length * 0.8, 55.0)
		var at := _scenery.landmark_spot(PARTS[model].arc.z * sqrt(1.0 - LEAP ** 2) + 30.0 if leaps else wide + length * 0.4, id, _scenery.layout.length * 0.6)
		if at == Vector3.INF:
			return
		giant.middle = at
		giant.wide = Vector2.ONE * wide
		if leaps:
			giant.speed = kind.speed / PARTS[model].arc.z
			giant.middle.y = _scenery.ground_at(at.x, at.z)
			# It leaps along the road, so that its side is seen.
			giant.way = _scenery.heading_near(at)
			giant.node = _one(model, _paint(model, {"pace": 0.3, "sway": 0.03}), length)
		else:
			giant.speed = maxf(_walks(model, kind.pace), 4.0)
			giant.high = PARTS[model].height
			giant.node = _one(model, _paint(model, {"pace": kind.pace, "sway": 0.08}), length)
	_giants.append(giant)


func _many(model: String, paint: ShaderMaterial, count: int) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = _models[model]
	multi.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = paint
	add_child(node)
	return node


## A few of them at their water, see HOMES.
func _add_herd(id: String, kind: Dictionary, home: Dictionary, number: int) -> void:
	var model := id + "_small"
	if not _models.has(model):
		return
	_scenery.dress_home(_rng, home)
	var has: Dictionary = HOMES[id]
	var count := _rng.randi_range(has.group.x, has.group.y)
	var node := _many(model, _paint(model, {"pace": kind.step, "rests": 1.0}), count)
	node.custom_aabb = AABB(home.at, Vector3.ZERO).grow(60.0)
	var animals: Array[Dictionary] = []
	var length: float = PARTS[model].length
	var pool: float = 0.0 if home.dry else has.pool
	var does: String = "graze" if home.dry else has.does
	for i in count:
		var animal := {"phase": _rng.randf(), "coat": _coat(model, number, i), "walk": 0.0, "low": 0.0, "wait": _rng.randf_range(0.0, 9.0), "guard": i == 0}
		if does == "huddle":
			# One in the middle and the others round it, all looking inwards, at the water.
			var ring := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / (count - 1) + _rng.randf_range(-0.2, 0.2)) * length * _rng.randf_range(0.85, 1.05)
			var middle: Vector2 = Vector2.from_angle(home.to_road + 0.5) * (pool + length * 1.7)
			animal.home = middle + ring
			animal.look = middle
			animal.roam = Vector2(0.03, 0.8)
		else:
			# Not in a ring: most of them at one side, each with some room of its own.
			var share := (i + 0.5) / count * 2.0 - 1.0
			animal.home = Vector2.from_angle(home.to_road + share * (1.0 if does == "drink" else 1.7) + _rng.randf_range(-0.12, 0.12))
			animal.home *= pool + (length * _rng.randf_range(0.55, 0.8) if does != "graze" else _rng.randf_range(6.0, 20.0))
			animal.look = Vector2.ZERO if does != "graze" else animal.home + Vector2.from_angle(_rng.randf() * TAU) * 20.0
			animal.roam = Vector2(0.22, 1.5 if does != "graze" else 5.0)
		animal.at = animal.home
		animal.goal = animal.home
		animal.turn = (animal.look - animal.at).angle() + _rng.randf_range(-0.5, 0.5)
		animals.append(animal)
	_herds.append({"multi": node.multimesh, "at": home.at, "does": does, "speed": maxf(_walks(model, kind.step), 4.0), "hop": kind.get("hops", 0.0) * PARTS[model].height * 0.6, "step": kind.step, "animals": animals})


func _add_flock(id: String, kind: Dictionary, number: int) -> void:
	var model := id + "_small"
	if not _models.has(model):
		return
	var at := _scenery.beside_road(_rng, 48.0, 90.0, id)
	if at == Vector3.INF:
		return
	at.y += _rng.randf_range(20.0, 38.0)
	var count := SCHOOL if kind.form == "school" else FLOCK
	var node := _many(model, _paint(model, {"pace": kind.beat, "circles": 1.0, "sway": kind.get("sway", 0.16)}), count)
	var wide: float = kind.wide
	node.custom_aabb = AABB(at, Vector3.ZERO).grow(wide + 75.0)
	# One circle for all of them at one speed, so that they keep their places.
	var way := 1.0 if _rng.randf() < 0.5 else -1.0
	var start := _rng.randf()
	var places := _places(kind.form, count)
	for i in count:
		var place := places[i]
		node.multimesh.set_instance_transform(i, Transform3D(Basis(), at + Vector3.UP * place.y))
		node.multimesh.set_instance_custom_data(i, Color(fposmod(start - way * place.z / (TAU * wide), 1.0), way * 17.0 / (TAU * wide), wide + place.x, _coat(model, number, i)))


func _add_camps(id: String) -> void:
	var local := id + "_local"
	var perch := id + "_perch"
	if not _models.has(local) or not _models.has(perch):
		return
	var spots: Array[Transform3D] = []
	for camp in _scenery.camps:
		if _scenery.kind_at(camp.x) != id:
			continue
		var spot := _scenery.beside(camp.x, int(camp.y)) * Transform3D(Basis(), Vector3.UP * CAMP_UP)
		spots.append(spot)
		var folk := []
		for i in LOCALS:
			var node := _one(local, _paint(local, {"pace": 0.7}), 6.0)
			# The road is at -x. They look a little towards whoever is coming.
			node.transform = spot * Transform3D(Basis(Vector3.UP, PI * 0.5 - camp.y * 0.35), Vector3(3.2 + (i % 2) * 2.6, 0.0, (i - 1) * 7.5))
			node.set_instance_shader_parameter("phase", _rng.randf())
			folk.append({"node": node, "wait": -1.0, "time": -1.0, "model": local, "thing": id + "_throw"})
		_camps.append({"at": spot.origin, "ready": true, "locals": folk})
	_scenery.add_beside(_models[perch], spots)


# --- Moving them ---

func _process(delta: float) -> void:
	for giant in _giants:
		_move_giant(giant, delta)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	for herd in _herds:
		if delta == 0.0 or camera and camera.global_position.distance_to(herd.at) < SEEN:
			_move_herd(herd, delta)
	if not _camps.is_empty() and target.is_valid() and delta > 0.0:
		_play(target.call(), delta)
	_move_thrown(delta)


func _move_giant(giant: Dictionary, delta: float) -> void:
	var node: MeshInstance3D = giant.node
	if giant.what == "leap":
		# Round the middle of its circle, out of the ground at one end and in at the other.
		var arc: Vector3 = PARTS[giant.model].arc
		giant.turn = fposmod(giant.turn + delta * giant.speed, TAU)
		node.transform = Transform3D(Basis(Vector3.UP, giant.way), giant.middle + Vector3.DOWN * arc.z * LEAP) * Transform3D(Basis(Vector3.RIGHT, -giant.turn), Vector3.ZERO) * Transform3D(Basis(), Vector3(0.0, -arc.x, -arc.y))
		return
	var wide: Vector2 = giant.wide
	giant.turn += delta * giant.speed / ((wide.x + wide.y) * 0.5)
	var a: float = giant.turn
	var at: Vector3 = giant.middle + Vector3(cos(a) * wide.x, 0.0, sin(a) * wide.y)
	var ahead := Vector3(-sin(a) * wide.x, 0.0, cos(a) * wide.y).normalized()
	if giant.what == "walk":
		# On the ground between its front and its back feet.
		var reach: Vector3 = ahead * giant.long * 0.25
		at.y = (_scenery.ground_at(at.x + reach.x, at.z + reach.z) + _scenery.ground_at(at.x - reach.x, at.z - reach.z)) * 0.5 - giant.high * 0.02
	node.transform = Transform3D(Basis.looking_at(ahead), at)


func _move_herd(herd: Dictionary, delta: float) -> void:
	for i: int in herd.animals.size():
		var animal: Dictionary = herd.animals[i]
		var left: Vector2 = animal.goal - animal.at
		var walks := left.length() > 0.3
		if walks:
			animal.at = animal.at.move_toward(animal.goal, herd.speed * delta)
			animal.turn = rotate_toward(animal.turn, left.angle(), 3.0 * delta)
			animal.wait = _rng.randf_range(4.0, 14.0)
		else:
			animal.wait -= delta
			if herd.does != "graze":
				animal.turn = rotate_toward(animal.turn, (animal.look - animal.at).angle(), 1.6 * delta)
			if animal.wait < 0.0:
				# Round the water, not through it.
				var from: Vector2 = animal.home
				animal.goal = from.rotated(_rng.randf_range(-1.0, 1.0) * animal.roam.x) + from.normalized() * _rng.randf_range(-0.3, 1.0) * animal.roam.y
		animal.walk = move_toward(animal.walk, 1.0 if walks else 0.0, delta * 4.0)
		animal.low = move_toward(animal.low, 1.0 if not walks and not animal.guard and herd.does in ["graze", "drink"] else 0.0, delta * 1.3)
		animal.phase = fposmod(animal.phase + delta * herd.step * animal.walk, 1.0)
		var at: Vector3 = herd.at + Vector3(animal.at.x, 0.0, animal.at.y)
		at.y = _scenery.ground_at(at.x, at.z) + sin(PI * animal.phase) * herd.hop * animal.walk
		herd.multi.set_instance_transform(i, Transform3D(Basis.looking_at(Vector3(cos(animal.turn), 0.0, sin(animal.turn))), at))
		herd.multi.set_instance_custom_data(i, Color(animal.phase, animal.walk, smoothstep(0.0, 1.0, animal.low), animal.coat))


## The locals: they wait until the ship is about to come past, then throw one after another.
func _play(ship: Ship, delta: float) -> void:
	if ship == null or not ship.alive or not ship.visible:
		_last = Vector3.INF
		return
	var here := ship.get_global_transform_interpolated().origin
	var speed := (here - _last) / delta if _last != Vector3.INF else Vector3.ZERO
	_last = here
	# Put back on the road somewhere else.
	if speed.length() > 1200.0:
		return
	for camp in _camps:
		var way: Vector3 = camp.at - here
		var away := way.length()
		if away > 600.0:
			camp.ready = true
		elif camp.ready and absf(way.y) < 45.0 and way.dot(speed) > 0.0 and away < maxf(speed.length() * AHEAD, 90.0):
			camp.ready = false
			for i in LOCALS:
				camp.locals[i].wait = i * 0.13 + _rng.randf() * 0.06
		for local: Dictionary in camp.locals:
			if local.wait >= 0.0:
				local.wait -= delta
				if local.wait < 0.0:
					local.time = 0.0
			elif local.time >= 0.0:
				var before: float = local.time
				local.time += delta / THROW
				# The arm is over the head: let go.
				if before < 0.5 and local.time >= 0.5:
					_throw(local, ship)
				if local.time >= 1.0:
					local.time = -1.0
				local.node.set_instance_shader_parameter("throwing", maxf(local.time, 0.0))


func _throw(local: Dictionary, ship: Ship) -> void:
	if not _models.has(local.thing):
		return
	var node := MeshInstance3D.new()
	node.mesh = _models[local.thing]
	node.material_override = _paint(local.thing, {})
	add_child(node)
	var arm: Dictionary = PARTS[local.model]
	var from: Vector3 = local.node.transform * Vector3(arm.hand.x, arm.shoulder.y + arm.shoulder.y - arm.hand.y, -0.8)
	node.position = from
	var hit := _rng.randf() < HITS
	# A little off its middle, or onto the road beside it.
	var aim := Vector3(_rng.randf_range(-1.8, 1.8), 0.7, _rng.randf_range(-2.0, 1.0)) if hit else Vector3((1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(6.0, 11.0), -0.8, -4.0)
	_thrown.append({"node": node, "ship": ship, "from": from, "aim": aim, "time": 0.0, "hit": hit, "speed": Vector3.ZERO, "spin": Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-4, 4), _rng.randf_range(-9, 9)), "was": from})


func _move_thrown(delta: float) -> void:
	for i in range(_thrown.size() - 1, -1, -1):
		var thing := _thrown[i]
		var node: MeshInstance3D = thing.node
		thing.time += delta
		node.rotation += thing.spin * delta
		if thing.time < FLIGHT and is_instance_valid(thing.ship):
			var t: float = thing.time / FLIGHT
			var to: Vector3 = thing.ship.get_global_transform_interpolated() * thing.aim
			node.position = thing.from.lerp(to, t) + Vector3.UP * 26.0 * t * (1.0 - t)
			continue
		if thing.speed == Vector3.ZERO:
			# It bounces off the hull, or off the road, and stays behind.
			var on := _last if _last != Vector3.INF else node.position
			thing.speed = (on - thing.was) / maxf(delta, 0.001) * (0.72 if thing.hit else 0.3)
			thing.speed = thing.speed.limit_length(260.0) + Vector3(_rng.randf_range(-12, 12), 27.0 if thing.hit else 16.0, _rng.randf_range(-12, 12))
		thing.speed.y -= FALL * delta
		node.position += thing.speed * delta
		if thing.time > FLIGHT + 1.6:
			node.queue_free()
			_thrown.remove_at(i)
	if _last != Vector3.INF:
		for thing in _thrown:
			thing.was = _last
