class_name Life
extends Node3D
## What moves beside a track: traffic on sky highways, crowds at the start, birds,
## boats, steam and lights. The graphics card moves all of it (shaders/life.gdshader),
## and none of it is solid except the stands and the signs. Which kind of scenery has
## what is in KINDS.

const SHADER := preload("res://shaders/life.gdshader")
const PUFF := preload("res://shaders/puff.gdshader")
const AURORA := preload("res://shaders/aurora.gdshader")
const GLASS := preload("res://shaders/glass.gdshader")
## traffic: how busy the sky highways are. haulers: the share of big freighters in it.
## ships: single ships instead, each on its own way round the lap.
## lights: how many small lights float beside the road, and their color. The others are
## how many there are of each on a lap.
const KINDS := {
	"city": {"traffic": 1.0, "haulers": 0.15, "blimps": 3, "drones": 5, "flocks": 5, "bird": Color("d8d4e0"), "spire": true},
	"neon": {"traffic": 1.7, "haulers": 0.1, "blimps": 2, "drones": 8, "signs": 44},
	"peaks": {"aurora": true, "flocks": 3, "bird": Color("20283a")},
	"forest": {"flocks": 7, "bird": Color("e8e0c8"), "lights": 220, "light": Color(0.7, 1.0, 0.3), "light_size": 0.25},
	"canyon": {"flocks": 6, "bird": Color("2a1712")},
	"refinery": {"traffic": 0.5, "haulers": 0.75, "steam": true},
	"ruins": {"lights": 380, "light": Color(1.0, 0.55, 0.15), "light_size": 1.0, "flocks": 3, "bird": Color("3a3f3a")},
	"sea": {"boats": 16, "whales": 7, "flocks": 7, "bird": Color("f4f6fa")},
	"crystal": {"lights": 300, "light": Color(0.75, 0.35, 1.0), "light_size": 0.45},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"clouds": {"flocks": 7, "bird": Color("ffffff")},
	"dunes": {"flocks": 3, "bird": Color("5a3a22")},
	"glow": {"lights": 500, "light": Color("5af0ff"), "light_size": 0.35},
	"gorge": {"flocks": 6, "bird": Color("e8e0f0")},
	"icemoon": {"aurora": true},
	"moon": {},
	"reef": {"lights": 420, "light": Color("8cf5e4"), "light_size": 0.3},
	"station": {"ships": 6},
	"swamp": {"lights": 420, "light": Color("c8ff4a"), "light_size": 0.3},
	"towers": {"traffic": 1.4, "haulers": 0.2, "blimps": 2, "drones": 4, "flocks": 4, "bird": Color("f4f6fa")},
	"toxic": {"lights": 260, "light": Color("8cff28"), "light_size": 0.5},
	"volcano": {"lights": 420, "light": Color("ff6a1a"), "light_size": 0.35},
	# End of the worlds.
}
## One model of each kind of scenery, made this many times larger: something to tell
## the map by from anywhere on it.
const LANDMARKS := {
	"neon": ["arcology", 2.6], "peaks": ["horn", 2.4], "forest": ["giant_tree", 3.5], "canyon": ["skeleton", 8.0],
	"refinery": ["cooling_tower", 2.2], "ruins": ["stone_head", 9.0], "sea": ["lighthouse", 4.0], "crystal": ["great_crystal", 2.6],
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"clouds": ["airship", 1.1],
	"dunes": ["buried_hull", 1.2],
	"glow": ["elder_cap", 1.5],
	"gorge": ["gorge_span", 1.1],
	"icemoon": ["ice_geyser", 1],
	"moon": ["moon_drill", 1],
	"reef": ["shipwreck", 1],
	"station": ["hab_ring", 1.2],
	"swamp": ["swamp_flower", 2],
	"towers": ["antenna_spire", 1.4],
	"toxic": ["outfall_pipe", 1.2],
	"volcano": ["crater_cone", 1],
	# End of the worlds.
}
## How fast civilians fly (m/s): 475 km/h on the ship's own dial.
const SPEED_LIMIT := 60.0
## The space kept free round a highway, and how high it is above the highest road.
const LANE := 26.0
const ABOVE := 45.0
## Birds fly up when something comes this close, and are back once it is this far away.
const SCARED := 170.0
const CALM := 700.0
## The common birds of a flock: [body, wings, tips of the wings]. Pale ones where the ground
## is dark, dark ones where it is light, by the color of the world's bird.
const PALE_BIRDS := [["f4f6fa", "f4f6fa", "30343c"], ["e8e0c8", "c89a5a", "f6eedd"], ["f4f6fa", "8fa4b8", "f4f6fa"], ["ffd9c0", "f08a5c", "7a3030"], ["dfeaf6", "4f86c8", "1f3560"]]
const DARK_BIRDS := [["2a1712", "2a1712", "e8d8c0"], ["3a3f4a", "1c2028", "3a3f4a"], ["5a3a22", "8a5a30", "20140e"], ["20283a", "b8402c", "20283a"], ["1c2430", "2f6a78", "d8e0e4"]]
const PEOPLE := [Color("e8604c"), Color("f2c14e"), Color("4d9de0"), Color("e7ebf0"), Color("5fbf7f"), Color("b06ad8"), Color("2f3a56")]
const PAINTS := [Color("d9dde4"), Color("c8472f"), Color("e0a92e"), Color("3a78b8"), Color("4d5564"), Color("4fa08a"), Color("8a5fb0")]

var _layout: TrackLayout
var _rng := RandomNumberGenerator.new()
## The flocks: {node, at, scare}.
var _flocks: Array[Dictionary] = []


## Where a track's sky highways run: {middle, wide, up}, an oval round the lap and one
## across it. Known before the scenery is placed, so that no tower stands in one.
static func highways(kinds: Array, bounds: Rect2, highest: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if kinds.any(func(id: String) -> bool: return KINDS[id].has("traffic")):
		var middle := bounds.get_center()
		var half := bounds.size / 2.0
		found.append({"middle": middle, "wide": half * 1.25 + Vector2.ONE * 120.0, "up": highest + ABOVE})
		found.append({"middle": middle + Vector2(half.x * 0.35, 0.0), "wide": Vector2(maxf(half.x * 0.45, 260.0), half.y * 1.35 + 200.0), "up": highest + ABOVE + 45.0})
	return found


func build(scenery: Scenery) -> void:
	_layout = scenery.layout
	_rng.seed = 11
	var all := {}
	for id: String in scenery.kinds:
		for key: String in KINDS[id]:
			# Two kinds share the traffic; everything else is each one's own.
			all[key] = maxf(all.get(key, 0.0), KINDS[id][key]) if key in ["traffic", "haulers"] else KINDS[id][key]
		_add_lights(scenery, KINDS[id])
		_add_flocks(scenery, KINDS[id], id)
	_add_stands(scenery)
	_close_in(scenery)
	if all.has("traffic"):
		for road in scenery.highways:
			_add_traffic(road, all.traffic, all.haulers)
	if all.has("ships"):
		_add_ships(scenery, all.ships)
	if all.has("blimps"):
		_add_round(_blimp(), all.blimps, scenery, 130.0, 0.35, 9.0, 2.0)
	if all.has("drones"):
		_add_round(_drone(), all.drones, scenery, 34.0, 0.06, 14.0, 3.0)
	if all.has("spire"):
		_add_spire(scenery)
	if all.has("signs"):
		_add_signs(scenery, all.signs)
	if all.has("aurora"):
		_add_aurora(scenery)
	if all.has("steam"):
		_add_steam(scenery)
	if all.has("boats"):
		_add_at_sea(scenery, all.boats, all.whales)


## Only the birds need to know where anybody is.
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.global_position
	for flock in _flocks:
		var away: float = from.distance_to(flock.at)
		if flock.scare == 0.0 and away > SCARED or flock.scare == 1.0 and away < CALM:
			continue
		flock.scare = 0.0 if flock.scare == 1.0 else minf(flock.scare + delta / 3.0, 1.0)
		flock.node.set_instance_shader_parameter("scare", flock.scare)
		# Once they are gone they stay out of sight until the next lap.
		flock.node.visible = flock.scare < 1.0


# --- What there is ---

func _add_traffic(road: Dictionary, busy: float, haulers: float) -> void:
	var middle := Vector3(road.middle.x, road.up, road.middle.y)
	var wide: Vector2 = road.wide
	var round_trip := PI * (3.0 * (wide.x + wide.y) - sqrt((3.0 * wide.x + wide.y) * (wide.x + 3.0 * wide.y)))
	var spots := {}
	for model in ["car", "van", "hauler"]:
		spots[model] = [[], [], []]
	for lane in 4:
		var way := 1.0 if lane < 2 else -1.0
		var out := (4.0 + 8.0 * (lane % 2)) * way * 1.6
		var count := int(round_trip / 85.0 * busy)
		for i in count:
			var model: String = "hauler" if _rng.randf() < haulers else "van" if _rng.randf() < 0.35 else "car"
			spots[model][0].append(Transform3D(Basis(), middle + Vector3.UP * (7.0 * (lane % 2) + _rng.randf_range(-1.0, 1.0))))
			spots[model][1].append(Color((i + _rng.randf() * 0.7) / count, way * SPEED_LIMIT / round_trip, wide.x + out, wide.y + out))
			spots[model][2].append(PAINTS[_rng.randi() % PAINTS.size()])
	for model: String in spots:
		if not spots[model][0].is_empty():
			_many(_car(model), spots[model][0], spots[model][1], spots[model][2], {}, wide.length())
	# The marks between the two ways, and a gate now and then.
	var marks: Array[Transform3D] = []
	var gates: Array[Transform3D] = []
	var steps := int(round_trip / 45.0)
	for i in steps:
		var a := TAU * i / steps
		var at := middle + Vector3(cos(a) * wide.x, -3.0, sin(a) * wide.y)
		var ahead := Vector3(-sin(a) * wide.x, 0.0, cos(a) * wide.y).normalized()
		marks.append(Transform3D(Basis.looking_at(ahead).scaled_local(Vector3(0.7, 0.35, 9.0)), at))
		if i % 14 == 0:
			for side: float in [-1.0, 1.0]:
				gates.append(Transform3D(Basis.looking_at(ahead).scaled_local(Vector3(0.8, 26.0, 0.8)), at + ahead.cross(Vector3.UP) * 27.0 * side + Vector3.UP * 7.0))
			gates.append(Transform3D(Basis.looking_at(ahead).scaled_local(Vector3(55.0, 0.8, 0.8)), at + Vector3.UP * 20.0))
	for lights: Array in [[marks, Color(1.0, 0.75, 0.25)], [gates, Color(0.25, 0.9, 1.0)]]:
		var box := BoxMesh.new()
		box.material = Track._light(lights[1], 1.6)
		Scenery.scatter(self, box, lights[0])


## A few ships far apart, each on an oval of its own and at its own height, every other one
## a freighter. All of them stay above the road.
func _add_ships(scenery: Scenery, count: int) -> void:
	var highest := 0.0
	for i in int(_layout.length / 40.0):
		highest = maxf(highest, _layout.point(i * 40.0, 0.0, 0.0).y)
	var middle := scenery.bounds.get_center()
	for i in count:
		var wide := scenery.bounds.size * 0.5 * _rng.randf_range(0.5, 1.3) + Vector2.ONE * 150.0
		var off := Vector2.from_angle(TAU * i / count) * scenery.bounds.size.length() * 0.12
		var at := Vector3(middle.x + off.x, highest + ABOVE + 30.0 * i, middle.y + off.y)
		var round_trip := PI * (wide.x + wide.y)
		var way := 1.0 if i % 2 else -1.0
		var paint: Color = PAINTS[i % PAINTS.size()]
		_many(_car("hauler" if i % 2 == 0 else "van"), [Transform3D(Basis(), at)], [Color(_rng.randf(), way * SPEED_LIMIT * 0.6 / round_trip, wide.x, wide.y)], [paint], {}, wide.length())


## Big slow things that go round over the lap.
func _add_round(mesh: ArrayMesh, count: int, scenery: Scenery, up: float, wide: float, speed: float, bob: float) -> void:
	var spots := []
	var custom := []
	var colors := []
	for i in count:
		var s := _layout.length * (i + 0.5) / count
		var at := _layout.point(s, 0.0, 0.0)
		var reach := maxf(scenery.bounds.size.length() * wide * _rng.randf_range(0.6, 1.0), 45.0)
		spots.append(Transform3D(Basis(), Vector3(at.x, maxf(at.y, 0.0) + up * _rng.randf_range(0.9, 1.4), at.z)))
		custom.append(Color(_rng.randf(), (1.0 if i % 2 else -1.0) * speed / (TAU * reach), reach, reach * 0.7))
		colors.append(PAINTS[i % 3])
	_many(mesh, spots, custom, colors, {"bob": bob, "bob_speed": 0.7}, 900.0)


func _add_lights(scenery: Scenery, kind: Dictionary) -> void:
	if not kind.has("lights"):
		return
	var spots := []
	var custom := []
	var colors := []
	for i: int in kind.lights:
		var at := scenery.beside_road(_rng, 44.0, 130.0)
		if at == Vector3.INF:
			continue
		at.y = maxf(at.y + 3.0, scenery.ground_at(at.x, at.z) + 3.0) + _rng.randf_range(0.0, 34.0)
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * kind.light_size * _rng.randf_range(0.8, 1.4)), at))
		custom.append(Color(_rng.randf(), _rng.randf_range(-0.05, 0.05), _rng.randf_range(2.0, 7.0), _rng.randf_range(2.0, 7.0)))
		colors.append(kind.light)
	_many(_lantern(), spots, custom, colors, {"bob": 2.2, "bob_speed": 0.6}, 20.0)


func _add_flocks(scenery: Scenery, kind: Dictionary, id: String) -> void:
	for i: int in kind.get("flocks", 0):
		var at := scenery.beside_road(_rng, 36.0, 62.0, id)
		if at == Vector3.INF:
			continue
		at.y += 13.0
		var spots := []
		var custom := []
		var colors := []
		# Two lines behind the first bird, all of them round one circle at one speed.
		var start := _rng.randf()
		var wide := 34.0
		for bird in 15:
			var row := ceilf(bird / 2.0)
			var aside := (1.0 if bird % 2 else -1.0) * row * 3.0 + _rng.randf_range(-0.5, 0.5)
			var back := row * 2.6 + _rng.randf_range(-0.5, 0.5)
			spots.append(Transform3D(Basis(), at + Vector3.UP * (row * 0.35 + _rng.randf_range(-0.3, 0.3))))
			custom.append(Color(fposmod(start - back / (TAU * wide), 1.0), 0.07, wide + aside, wide + aside))
			colors.append(Color.WHITE)
		var coats: Array = PALE_BIRDS if (kind.bird as Color).get_luminance() > 0.5 else DARK_BIRDS
		_flocks.append({"node": _many(_bird(coats[i % coats.size()]), spots, custom, colors, {"flap": 0.6, "bob": 1.0}, 120.0), "at": at, "scare": 0.0})


## Stands full of people on both sides of the start, with cameras going off.
func _add_stands(scenery: Scenery) -> void:
	var blocks: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var people := [[], [], []]
	var flashes := [[], [], []]
	for frame: Transform3D in scenery.stands:
		for row in 6:
			var high := 5.0 + row * 2.6
			blocks.append(frame * Transform3D(Basis.from_scale(Vector3(4.0, high + 4.0, 56.0)), Vector3(2.0 + row * 4.0, high / 2.0 - 2.0, 0.0)))
			for seat in 38:
				if _rng.randf() < 0.12:
					continue
				var at := frame * Transform3D(Basis.from_scale(Vector3(1.0, _rng.randf_range(0.85, 1.15), 1.0)), Vector3(2.0 + row * 4.0 + _rng.randf_range(-0.8, 0.8), high, -27.0 + seat * 1.45 + _rng.randf_range(-0.3, 0.3)))
				people[0].append(at)
				people[1].append(Color(_rng.randf(), 0, 0, 0))
				people[2].append(PEOPLE[_rng.randi() % PEOPLE.size()])
				if _rng.randf() < 0.16:
					flashes[0].append(at.translated(Vector3.UP * 1.7))
					flashes[1].append(Color(_rng.randf(), 0, 0, 0))
					flashes[2].append(Color.WHITE)
		# Legs down to the ground, whatever that is here.
		var foot := frame * Vector3(14.0, 0.0, 0.0)
		var drop := foot.y - minf(scenery.ground_at(foot.x, foot.z), foot.y - 5.0)
		for z: float in [-22.0, 0.0, 22.0]:
			blocks.append(frame * Transform3D(Basis.from_scale(Vector3(5.0, drop, 5.0)), Vector3(14.0, -4.0 - drop / 2.0, z)))
			blocks.append(frame * Transform3D(Basis.from_scale(Vector3(1.0, 16.0, 1.0)), Vector3(23.5, 25.0, z)))
		roofs.append(frame * Transform3D(Basis(Vector3.BACK, 0.16).scaled_local(Vector3(26.0, 0.8, 60.0)), Vector3(13.0, 33.0, 0.0)))
	if blocks.is_empty():
		return
	var box := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("3a4152")
	paint.roughness = 0.8
	box.material = paint
	Scenery.scatter(self, box, blocks + roofs)
	scenery.add_solid(box, blocks + roofs, 45.0)
	_many(_person(), people[0], people[1], people[2], {"circles": 0.0, "bob": 0.55, "bob_speed": 8.0, "hops": 1.0}, 2.0)
	_many(_flash(), flashes[0], flashes[1], flashes[2], {"circles": 0.0}, 2.0)


## Glass all round the stands where nobody could breathe outside, in a frame with lights
## under the roof. The roof leans, so the panes are higher at the back.
func _close_in(scenery: Scenery) -> void:
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bars: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	var panes: Array[Transform3D] = []
	var front := -0.6
	var back := 26.4
	var foot := -4.0
	var end := 29.4
	var top := func(x: float) -> float: return 33.0 + (x - 13.0) * tan(0.16)
	for i in scenery.stands.size():
		if not scenery.sealed[i]:
			continue
		var frame := scenery.stands[i]
		var around := [Vector2(front, -end), Vector2(front, end), Vector2(back, end), Vector2(back, -end)]
		for side in 4:
			var a: Vector2 = around[side]
			var b: Vector2 = around[(side + 1) % 4]
			var corners := [Vector3(a.x, foot, a.y), Vector3(b.x, foot, b.y), Vector3(b.x, top.call(b.x), b.y), Vector3(a.x, top.call(a.x), a.y)]
			var out := (frame.basis * Vector3(b.y - a.y, 0.0, a.x - b.x)).normalized()
			for corner: int in [0, 1, 2, 0, 2, 3]:
				glass.set_normal(out)
				glass.add_vertex(frame * (corners[corner] as Vector3))
			var middle := (a + b) * 0.5
			var wide := absf(a.x - b.x)
			var long := absf(a.y - b.y)
			var high: float = top.call(middle.x) - foot
			panes.append(frame * Transform3D(Basis.from_scale(Vector3(wide + 0.3, high, long + 0.3)), Vector3(middle.x, foot + high * 0.5, middle.y)))
			# Posts every 8 m or so, and rails between them.
			var steps := roundi((wide + long) / 8.4)
			for step in steps:
				var at := a.lerp(b, float(step) / steps)
				var tall: float = top.call(at.x) - foot
				bars.append(frame * Transform3D(Basis.from_scale(Vector3(0.5, tall, 0.5)), Vector3(at.x, foot + tall * 0.5, at.y)))
			for up: float in [foot + 0.4, 13.0, 23.0]:
				bars.append(frame * Transform3D(Basis.from_scale(Vector3(wide + 0.4, 0.4, long + 0.4)), Vector3(middle.x, up, middle.y)))
		for x: float in [front + 1.6, 13.0]:
			lights.append(frame * Transform3D(Basis.from_scale(Vector3(0.5, 0.3, end * 2.0 - 2.0)), Vector3(x, top.call(x) - 1.0, 0.0)))
	if panes.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = GLASS
	glass.set_material(paint)
	var node := MeshInstance3D.new()
	node.mesh = glass.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var box := BoxMesh.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("c4ccd8")
	metal.roughness = 0.5
	box.material = metal
	Scenery.scatter(self, box, bars)
	scenery.add_solid(box, panes, 45.0)
	var lamp := BoxMesh.new()
	lamp.material = Track._light(Color(1.0, 0.93, 0.8), 1.8)
	Scenery.scatter(self, lamp, lights)


## Moving signs on poles beside the road, turned to whoever is coming.
func _add_signs(scenery: Scenery, count: int) -> void:
	var panels := [[], [], []]
	var poles: Array[Transform3D] = []
	for i in count:
		var s := (i + _rng.randf_range(0.2, 0.8)) * _layout.length / count
		var piece := _layout.piece_at(s)
		if piece.get("tunnel", false) or TrackLayout.keeps_shape(piece) and piece.type != "split" or absf(piece.get("bank", 0.0)) > 45.0:
			continue
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var tall := _rng.randf() < 0.55
		var size := Vector2(15.0, 34.0) if tall else Vector2(38.0, 17.0)
		size *= _rng.randf_range(0.8, 1.25)
		var at := _layout.point(s, side * _rng.randf_range(58.0, 74.0), 0.0)
		if not scenery.is_free(at, 44.0):
			continue
		at.y += 12.0 + size.y / 2.0
		var back := _layout.frame_at(s).basis.z
		back.y = 0.0
		back = back.normalized().rotated(Vector3.UP, -side * 0.35)
		var basis := Basis.looking_at(-back)
		panels[0].append(Transform3D(basis.scaled_local(Vector3(size.x, size.y, 1.6)), at))
		panels[1].append(Color(_rng.randf(), 0, 0, 0))
		panels[2].append(Color.WHITE)
		var ground := scenery.ground_at(at.x, at.z)
		var top := at.y - size.y / 2.0
		poles.append(Transform3D(basis.scaled_local(Vector3(2.4, top - ground, 2.4)), Vector3(at.x, (top + ground) / 2.0, at.z)))
	_many(_panel(), panels[0], panels[1], panels[2], {"circles": 0.0}, 30.0)
	var box := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("1c1a2a")
	box.material = paint
	Scenery.scatter(self, box, poles)
	var solid: Array[Transform3D] = poles.duplicate()
	solid.append_array(panels[0])
	scenery.add_solid(box, solid, 0.8)


## A tower with rings of light turning round it.
func _add_spire(scenery: Scenery) -> void:
	var at := scenery.landmark_spot(85.0)
	if at == Vector3.INF:
		return
	at.y = scenery.ground_at(at.x, at.z)
	var high := 520.0
	var solids: Array[Transform3D] = []
	for part: Array in [[34.0, 0.0, 0.45], [22.0, 0.45, 0.8], [9.0, 0.8, 1.0]]:
		solids.append(Transform3D(Basis.from_scale(Vector3(part[0] * 2.0, (part[2] - part[1]) * high, part[0] * 2.0)), at + Vector3.UP * (part[1] + part[2]) / 2.0 * high))
	var tower := CylinderMesh.new()
	tower.top_radius = 0.36
	tower.bottom_radius = 0.5
	tower.height = 1.0
	tower.radial_segments = 8
	tower.rings = 0
	var paint := ShaderMaterial.new()
	paint.shader = Scenery.BUILDING_SHADER
	paint.set_shader_parameter("wall", Color("5a5470"))
	tower.material = paint
	Scenery.scatter(self, tower, solids)
	scenery.add_solid(tower, solids, 0.55)
	var spots := []
	var custom := []
	var colors := []
	for ring in 4:
		var wide := 78.0 - ring * 13.0
		for i in 14:
			spots.append(Transform3D(Basis(), at + Vector3.UP * high * (0.42 + ring * 0.15)))
			custom.append(Color(i / 14.0, (0.03 + ring * 0.012) * (1.0 if ring % 2 else -1.0), wide, wide))
			colors.append([Color(0.2, 0.85, 1.0), Color(1.0, 0.4, 0.8)][ring % 2])
	_many(_beam(), spots, custom, colors, {"bob": 0.0}, 90.0)


func _add_aurora(scenery: Scenery) -> void:
	var middle := scenery.bounds.get_center()
	for band: Array in [[3100.0, 0.3, 2.5, 650.0, 1100.0], [2700.0, 2.6, 4.6, 800.0, 900.0], [3300.0, 4.4, 6.6, 550.0, 1000.0]]:
		var mesh := SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 81:
			var t := i / 80.0
			var a := lerpf(band[1], band[2], t)
			for up in 2:
				mesh.set_uv(Vector2(t, up))
				mesh.add_vertex(Vector3(cos(a) * band[0], band[3] + up * band[4], sin(a) * band[0]))
		var paint := ShaderMaterial.new()
		paint.shader = AURORA
		mesh.set_material(paint)
		var node := MeshInstance3D.new()
		node.mesh = mesh.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 400.0
		node.position = Vector3(middle.x, 0.0, middle.y)
		add_child(node)


## Steam from the cooling towers and fire on the flares.
func _add_steam(scenery: Scenery) -> void:
	for source: Array in [
			["cooling_tower", 12, 17.0, 230.0, 14.0, {"young": Color(0.95, 0.85, 0.75), "old": Color(0.7, 0.5, 0.38), "strength": 0.3, "grow": 3.2}],
			["flare", 7, 6.5, 34.0, 1.1, {"young": Color(1.0, 0.75, 0.25), "old": Color(1.0, 0.16, 0.03), "strength": 0.9, "grow": 0.25, "shine": 3.0}]]:
		var made: Dictionary = scenery.placed.get(source[0], {})
		var spots := []
		var custom := []
		for spot: Transform3D in made.get("spots", []):
			var size := spot.basis.get_scale().x
			for i: int in source[1]:
				spots.append(Transform3D(Basis(), spot.origin + Vector3.UP * made.top * size * 0.97))
				custom.append(Color((i + _rng.randf() * 0.5) / source[1], source[2] * size, source[3] * size, source[4]))
		if spots.is_empty():
			continue
		var quad := QuadMesh.new()
		quad.size = Vector2(2.0, 2.0)
		var paint := ShaderMaterial.new()
		paint.shader = PUFF
		for key: String in source[5]:
			paint.set_shader_parameter(key, source[5][key])
		quad.material = paint
		_place(quad, spots, custom, [], source[3] * 3.0)


func _add_at_sea(scenery: Scenery, boats: int, whales: int) -> void:
	# The whales first, as they need the most room.
	for group: Array in [[_whale(), whales, 11.0, 60.0, 420.0, {"leap": 13.0}], [_boat(), boats, 5.0, 50.0, 420.0, {"bob": 1.2, "bob_speed": 1.1}]]:
		var spots := []
		var custom := []
		var colors := []
		for i: int in group[1]:
			var wide := _rng.randf_range(14.0, 30.0) if group[5].has("bob") else _rng.randf_range(26.0, 40.0)
			var at := scenery.open_water(_rng, group[3], group[4], wide + 16.0)
			if at == Vector3.INF:
				continue
			spots.append(Transform3D(Basis(), at))
			custom.append(Color(_rng.randf(), (1.0 if i % 2 else -1.0) * group[2] / (TAU * wide), wide, wide))
			colors.append(PAINTS[_rng.randi() % PAINTS.size()])
		if not spots.is_empty():
			_many(group[0], spots, custom, colors, group[5], 140.0)


# --- Drawing many of one thing ---

func _many(mesh: ArrayMesh, spots: Array, custom: Array, colors: Array, how: Dictionary, reach: float) -> MultiMeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	for key: String in how:
		paint.set_shader_parameter(key, how[key])
	mesh.surface_set_material(0, paint)
	return _place(mesh, spots, custom, colors, reach)


## reach: how far the shader takes them from where they are placed.
func _place(mesh: Mesh, spots: Array, custom: Array, colors: Array, reach: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.use_colors = not colors.is_empty()
	multi.mesh = mesh
	multi.instance_count = spots.size()
	var box := AABB(spots[0].origin if spots else Vector3.ZERO, Vector3.ZERO)
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
		multi.set_instance_custom_data(i, custom[i])
		if not colors.is_empty():
			multi.set_instance_color(i, colors[i].srgb_to_linear())
		box = box.expand(spots[i].origin)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.custom_aabb = box.grow(reach + 10.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# --- The models: a few boxes each, with the nose towards -Z ---

## A box that may be narrower at the front. back and front are (width, height).
static func _box(to: SurfaceTool, at: Vector3, back: Vector2, front: Vector2, length: float, kind := 1.0, color := Color.WHITE) -> void:
	var c: Array[Vector3] = []
	for end: Array in [[back, 0.5], [front, -0.5]]:
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			c.append(at + Vector3(corner.x * end[0].x, corner.y * end[0].y, end[1] * length))
	for face: Array in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]:
		var normal := (c[face[2]] - c[face[0]]).cross(c[face[1]] - c[face[0]]).normalized()
		for i: int in [0, 2, 1, 0, 3, 2]:
			to.set_normal(-normal)
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(kind, 0.0))
			to.set_uv2([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)][i])
			to.add_vertex(c[face[i]])


static func _model(parts: Array) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		_box.callv([to] + part)
	return to.commit()


static func _car(kind: String) -> ArrayMesh:
	match kind:
		"van":
			return _model([[Vector3(0, 0, 0), Vector2(7, 6), Vector2(6, 3), 20.0], [Vector3(0, 1.6, -7.2), Vector2(6.2, 2.4), Vector2(5, 0.6), 5.0, 0.9],
					[Vector3(0, 0.5, 10.1), Vector2(6, 1), Vector2(6, 1), 0.4, 0.1], [Vector3(0, -0.8, -10.1), Vector2(5, 0.7), Vector2(5, 0.7), 0.4, 0.2], [Vector3(0, -3.2, 1), Vector2(3, 0.5), Vector2(3, 0.5), 14.0, 0.3]])
		"hauler":
			var parts := [[Vector3(0, 0, -30), Vector2(10, 9), Vector2(7, 4), 14.0], [Vector3(0, 2.4, -34), Vector2(7.5, 3), Vector2(6, 1), 5.0, 0.9], [Vector3(0, -4.6, 0), Vector2(6, 1.6), Vector2(6, 1.6), 62.0, 1.0, Color(0.4, 0.4, 0.45)],
					[Vector3(0, -1, 31.3), Vector2(9, 2), Vector2(9, 2), 0.6, 0.1], [Vector3(0, -2, -37.2), Vector2(6, 1), Vector2(6, 1), 0.5, 0.2], [Vector3(0, -5.8, 0), Vector2(3, 0.6), Vector2(3, 0.6), 50.0, 0.3]]
			for i in 3:
				parts.append([Vector3(0, 1.0, -13.0 + i * 16.0), Vector2(11, 9.5), Vector2(11, 9.5), 14.5, 1.0, [Color(0.95, 0.75, 0.5), Color(0.6, 0.75, 0.95), Color(0.85, 0.85, 0.85)][i]])
			return _model(parts)
	return _model([[Vector3(0, 0, 0), Vector2(6, 2.6), Vector2(3.4, 1.0), 14.0], [Vector3(0, 1.7, 1.5), Vector2(4, 1.4), Vector2(2.6, 0.2), 7.0, 0.9],
			[Vector3(0, 0.3, 7.1), Vector2(5, 0.8), Vector2(5, 0.8), 0.4, 0.1], [Vector3(0, -0.1, -7.1), Vector2(3, 0.6), Vector2(3, 0.6), 0.4, 0.2], [Vector3(0, -1.5, 1), Vector2(2.4, 0.4), Vector2(2.4, 0.4), 9.0, 0.3],
			[Vector3(0, 1.6, 6.0), Vector2(7.4, 0.3), Vector2(7.4, 0.3), 1.6]])


static func _blimp() -> ArrayMesh:
	var parts := []
	var sizes := [4.0, 15.0, 21.0, 22.0, 18.0, 9.0]
	for i in 5:
		parts.append([Vector3(0, 0, 32.0 - i * 16.0), Vector2.ONE * sizes[i], Vector2.ONE * sizes[i + 1], 16.0])
	parts.append_array([[Vector3(0, -12.5, -4), Vector2(6, 4), Vector2(4, 3), 18.0, 0.9], [Vector3(0, 0, 0), Vector2(23.4, 11), Vector2(23.4, 11), 34.0, 0.8],
			[Vector3(0, 0, 34), Vector2(24, 0.8), Vector2(14, 0.8), 12.0], [Vector3(0, 0, 34), Vector2(0.8, 24), Vector2(0.8, 14), 12.0], [Vector3(0, 0, 40.4), Vector2(3, 3), Vector2(3, 3), 0.6, 0.1]])
	return _model(parts)


static func _drone() -> ArrayMesh:
	var parts := [[Vector3.ZERO, Vector2(2.4, 1.2), Vector2(1.6, 0.8), 3.6, 1.0, Color(0.35, 0.37, 0.42)], [Vector3(0, -0.8, -1.4), Vector2(1, 1), Vector2(1, 1), 1.0, 0.2], [Vector3(0, 0.8, 0.6), Vector2(0.6, 0.4), Vector2(0.6, 0.4), 0.6, 0.1]]
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.append([Vector3(x * 2.6, 0.4, z * 2.2), Vector2(2.6, 0.25), Vector2(2.6, 0.25), 2.6, 0.9])
			parts.append([Vector3(x * 2.6, 0.1, z * 2.2), Vector2(0.5, 0.4), Vector2(0.5, 0.4), 0.5, 0.3])
	return _model(parts)


static func _bird(coat: Array) -> ArrayMesh:
	var parts := [[Vector3.ZERO, Vector2(0.15, 0.15), Vector2(0.35, 0.3), 1.5, 1.0, Color(coat[0] as String)]]
	for side: float in [-1.0, 1.0]:
		parts.append([Vector3(side * 0.65, 0, 0), Vector2(1.1, 0.05), Vector2(1.0, 0.05), 0.55, 1.0, Color(coat[1] as String)])
		parts.append([Vector3(side * 1.5, 0, 0), Vector2(0.62, 0.05), Vector2(0.36, 0.05), 0.5, 1.0, Color(coat[2] as String)])
	return _model(parts)


static func _lantern() -> ArrayMesh:
	return _model([[Vector3.ZERO, Vector2(1.5, 1.9), Vector2(1.5, 1.9), 1.5, 0.5], [Vector3(0, 1.1, 0), Vector2(1.9, 0.3), Vector2(1.9, 0.3), 1.9, 0.9], [Vector3(0, -1.1, 0), Vector2(1.2, 0.3), Vector2(1.2, 0.3), 1.2, 0.9]])


static func _beam() -> ArrayMesh:
	return _model([[Vector3.ZERO, Vector2(2.0, 5.0), Vector2(2.0, 5.0), 20.0, 0.5]])


static func _person() -> ArrayMesh:
	return _model([[Vector3(0, 0.65, 0), Vector2(0.75, 1.3), Vector2(0.75, 1.3), 0.6], [Vector3(0, 1.55, 0), Vector2(0.42, 0.45), Vector2(0.42, 0.45), 0.42, 1.0, Color(1.0, 0.8, 0.65)]])


static func _flash() -> ArrayMesh:
	return _model([[Vector3.ZERO, Vector2(1.7, 0.12), Vector2(1.7, 0.12), 1.7, 0.7], [Vector3.ZERO, Vector2(0.12, 1.7), Vector2(0.12, 1.7), 0.12, 0.7]])


## One across, for signs of any size.
static func _panel() -> ArrayMesh:
	return _model([[Vector3.ZERO, Vector2.ONE, Vector2.ONE, 0.6, 0.9], [Vector3(0, 0, 0.31), Vector2(0.94, 0.94), Vector2(0.94, 0.94), 0.05, 0.8]])


static func _boat() -> ArrayMesh:
	return _model([[Vector3(0, 1.5, 0), Vector2(8, 4), Vector2(2, 6), 26.0], [Vector3(0, 6, 5), Vector2(6, 5), Vector2(5, 4), 9.0, 1.0, Color(1, 1, 1)], [Vector3(0, 7, 0.4), Vector2(5, 1.6), Vector2(5, 1.6), 0.6, 0.2],
			[Vector3(0, 12, 6), Vector2(0.5, 8), Vector2(0.5, 8), 0.5, 0.9], [Vector3(0, 16.3, 6), Vector2(1.4, 1.4), Vector2(1.4, 1.4), 1.4, 0.1], [Vector3(0, 0.4, 13.2), Vector2(6, 1), Vector2(6, 1), 0.4, 0.3]])


static func _whale() -> ArrayMesh:
	var skin := Color("33465c")
	return _model([[Vector3(0, 0, -11), Vector2(9, 8), Vector2(5, 4), 14.0, 1.0, skin], [Vector3(0, 0, 3), Vector2(7, 6), Vector2(9, 8), 14.0, 1.0, skin], [Vector3(0, 0.4, 16), Vector2(1.6, 1.4), Vector2(7, 6), 12.0, 1.0, skin],
			[Vector3(0, 0.8, 24), Vector2(12, 0.6), Vector2(3, 0.9), 5.0, 1.0, skin], [Vector3(-6.5, -2, -4), Vector2(7, 0.5), Vector2(4, 0.8), 5.0, 1.0, skin], [Vector3(6.5, -2, -4), Vector2(7, 0.5), Vector2(4, 0.8), 5.0, 1.0, skin],
			[Vector3(0, -3.2, -9), Vector2(6, 2.4), Vector2(3.4, 1.4), 14.0, 1.0, Color("a9b6c2")]])
