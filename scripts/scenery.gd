class_name Scenery
extends Node3D
## What stands beside a track. A track names one or more KINDS, and they take
## turns along the lap, melting into each other where they meet.

## Everything beside the track is this much larger than its numbers here say: the
## things, how far away they stand, the hills and the drop below the road.
const BIGGER := 1.4
## things: model, how many per km of lap, smallest and largest size, and how far
## from the road at most (m). "sea" things stand in water, everything else on land.
const KINDS := {
	"city": {"name": "City"},
	"neon": {"name": "Neon city", "things": [
		["arcology", 1.6, 1.0, 1.4, 600], ["needle", 1.6, 1.0, 1.3, 400], ["setback", 9, 0.8, 1.2, 500], ["twins", 8, 0.8, 1.2, 420],
		["drum", 8, 0.8, 1.3, 420], ["wedge", 8, 0.8, 1.2, 420], ["stack", 9, 0.8, 1.3, 500], ["billboards", 12, 1.6, 2.2, 260]]},
	"peaks": {"name": "Snowy mountains", "things": [
		["horn", 3.5, 0.7, 1.5, 1900], ["observatory", 0.7, 1.2, 1.5, 300], ["chalet", 3, 1.1, 1.5, 200], ["lift_tower", 4, 0.9, 1.2, 160],
		["crag", 12, 0.6, 1.5, 420], ["ice_spikes", 12, 0.7, 1.4, 240], ["pine_tall", 75, 0.7, 1.2, 380], ["pine_mid", 75, 0.7, 1.2, 380], ["pine_wide", 60, 0.7, 1.2, 300]]},
	"forest": {"name": "Forest", "things": [
		["giant_tree", 20, 0.8, 1.4, 420], ["mushrooms", 9, 0.8, 1.6, 130], ["boulders", 12, 0.7, 1.5, 200], ["round_tree", 70, 0.9, 1.6, 420],
		["tall_tree", 75, 0.8, 1.4, 420], ["cone_tree", 75, 0.8, 1.4, 420], ["kenney_oak", 45, 0.9, 1.5, 300], ["kenney_pine", 60, 0.9, 1.5, 420]]},
	"canyon": {"name": "Desert canyon", "things": [
		["mesa", 3.5, 0.8, 1.8, 1100], ["butte", 6, 0.7, 1.5, 700], ["rock_arch", 3, 0.9, 1.7, 260], ["hoodoo", 13, 0.7, 1.5, 260],
		["skeleton", 1.2, 1.0, 1.5, 120], ["desert_rocks", 24, 0.6, 1.5, 260], ["dead_tree", 10, 0.7, 1.2, 140], ["cactus", 36, 0.7, 1.3, 170]]},
	"refinery": {"name": "Refinery", "things": [
		["cooling_tower", 3, 0.9, 1.3, 420], ["flare", 5, 0.7, 1.1, 300], ["columns", 9, 0.8, 1.2, 260], ["tanks", 10, 0.9, 1.4, 320],
		["ball_tank", 7, 0.9, 1.3, 240], ["crane", 5, 0.8, 1.1, 260], ["pipe_rack", 12, 0.9, 1.4, 220]]},
	"ruins": {"name": "Ancient ruins", "things": [
		["ziggurat", 2.2, 1.0, 1.8, 420], ["dome", 3.5, 0.9, 1.5, 300], ["stone_head", 3, 0.8, 1.6, 220], ["stone_ring", 3, 0.8, 1.5, 200], ["gate", 5, 0.7, 1.2, 240],
		["colonnade", 7, 0.8, 1.2, 200], ["obelisk", 9, 0.7, 1.2, 180], ["broken_pillars", 16, 0.7, 1.2, 240], ["boulders", 10, 0.6, 1.2, 200], ["round_tree", 14, 0.8, 1.2, 260]]},
	"sea": {"name": "Open sea", "sea": true, "things": [
		["rig", 2.2, 1.1, 1.5, 500], ["lighthouse", 1.6, 1.1, 1.5, 260], ["cargo_ship", 2.4, 0.8, 1.3, 500], ["cliff_arch", 3, 0.8, 1.6, 420], ["turbine", 10, 0.8, 1.1, 600], ["sea_stack", 14, 0.6, 1.5, 520]]},
	"crystal": {"name": "Crystal fields", "things": [
		["great_crystal", 4, 0.6, 1.3, 420], ["ribs", 3, 0.9, 1.4, 220], ["floating_rock", 7, 0.7, 1.4, 320], ["crystals_mint", 16, 0.5, 1.2, 260], ["crystals_rose", 16, 0.5, 1.2, 260], ["glow_plants", 32, 0.6, 1.3, 150]]},
}
## What the air and the lights are like with each kind, going by the first one a track
## names. clear and cloudy: the top of the sky, the horizon, the haze and the sun.
## Bad weather uses cloudy, with its own thickness. low: how high the sun stands and
## where, in degrees. posts and bars: the lights on the walls and over the road.
const LOOKS := {
	"city": {"clear": [Color("2a2460"), Color("ff9355"), Color("d0785c"), Color("ffb873")], "cloudy": [Color("23263c"), Color("70616c"), Color("5a5060"), Color("d8b8a0")], "bright": 1.5, "low": Vector2(-13, 150), "posts": Color(0.1, 0.75, 1.0), "bars": Color(1.0, 0.35, 0.75)},
	"neon": {"clear": [Color("05030f"), Color("3d1258"), Color("2a1040"), Color("b8a0ff")], "cloudy": [Color("07050f"), Color("341050"), Color("241038"), Color("a890ff")], "bright": 0.5, "low": Vector2(-50, 120), "posts": Color(1.0, 0.08, 0.65), "bars": Color(0.05, 1.0, 0.8)},
	"peaks": {"clear": [Color("071a3a"), Color("5fb0c8"), Color("6fa8bc"), Color("cfe6ff")], "cloudy": [Color("0a1c3c"), Color("5a94b0"), Color("5f8ea8"), Color("c0dcff")], "bright": 0.9, "low": Vector2(-32, 200), "posts": Color(0.55, 0.85, 1.0), "bars": Color(0.15, 1.0, 0.45)},
	"forest": {"clear": [Color("2f74b8"), Color("cfe8c0"), Color("a8c8a0"), Color("fff0c8")], "cloudy": [Color("4a6460"), Color("a8b8a0"), Color("8a9c86"), Color("e8f0d8")], "bright": 1.5, "low": Vector2(-42, 60), "posts": Color(1.0, 0.95, 0.55), "bars": Color(0.35, 1.0, 0.25)},
	"canyon": {"clear": [Color("7a3418"), Color("ffb45a"), Color("e08a48"), Color("ffd89a")], "cloudy": [Color("7a3a1c"), Color("f0a050"), Color("d08044"), Color("ffdca0")], "bright": 2.0, "low": Vector2(-24, 130), "posts": Color(1.0, 0.32, 0.04), "bars": Color(1.0, 0.8, 0.12)},
	"refinery": {"clear": [Color("2c2430"), Color("d8662a"), Color("9a5030"), Color("ffb080")], "cloudy": [Color("2c2628"), Color("8a5a40"), Color("6e4a38"), Color("e8b090")], "bright": 1.2, "low": Vector2(-18, 100), "posts": Color(1.0, 0.7, 0.05), "bars": Color(1.0, 0.12, 0.05)},
	"ruins": {"clear": [Color("1a3a44"), Color("d8c878"), Color("8a9a70"), Color("ffe8a8")], "cloudy": [Color("0c1a18"), Color("4f6a50"), Color("38503c"), Color("b8d8a0")], "bright": 1.1, "low": Vector2(-26, 40), "posts": Color(0.95, 1.0, 0.35), "bars": Color(1.0, 0.55, 0.1)},
	"sea": {"clear": [Color("0c3a78"), Color("9ad0e0"), Color("78a8bc"), Color("fff4e0")], "cloudy": [Color("04080f"), Color("1c3a48"), Color("14303c"), Color("90b8d0")], "bright": 1.4, "low": Vector2(-40, 170), "posts": Color(0.12, 0.3, 1.0), "bars": Color(0.85, 0.95, 1.0)},
	"crystal": {"clear": [Color("120828"), Color("8a4ab8"), Color("5a3888"), Color("e0b8ff")], "cloudy": [Color("0e0820"), Color("4a2c70"), Color("342050"), Color("c0a0f0")], "bright": 0.9, "low": Vector2(-30, 220), "posts": Color(0.65, 0.2, 1.0), "bars": Color(0.2, 1.0, 0.7)},
}
## What the wind moves.
const SWAYING := ["giant_tree", "round_tree", "tall_tree", "cone_tree", "kenney_oak", "kenney_pine", "pine_tall", "pine_mid", "pine_wide", "dead_tree", "glow_plants"]
## Models that live in another kind's file.
const BORROWED := {"ruins": ["forest"]}
## The physics layer that the scenery is solid on.
const LAYER := 4
## Things become solid this close to where something flies, for this many seconds of
## flight.
const SOLID_REACH := 120.0
const SOLID_TIME := 3.0
const SHADER := preload("res://shaders/scenery.gdshader")
const BUILDING_SHADER := preload("res://shaders/building.gdshader")
const CITY_GROUND := -110.0 * BIGGER
const SEA := -34.0 * BIGGER
## Ground squares, in metres. Past the edge of the detailed part they grow.
const CELL := 66.0
const MARGIN := 800.0 * BIGGER
## Nothing comes closer to the middle of the road than this.
const KEEP_OUT := Track.ROAD_HALF_WIDTH + 20.0
const ROAD_EDGE := Track.ROAD_HALF_WIDTH + 7.0
## How far below the road the ground stays, and how fast it may rise beside it.
const BELOW_ROAD := 17.0
const BESIDE_ROAD := Track.ROAD_HALF_WIDTH + 42.0
## How much deeper the ground lies under a jump.
const CHASM := 45.0
const RISE := 1.1

var material := ShaderMaterial.new()
## The same paint for what the wind moves.
var swaying := ShaderMaterial.new()
## The sky highways over this track, see Life.
var highways: Array[Dictionary] = []
## Where the stands are: frames beside the road, with X pointing away from it.
var stands: Array[Transform3D] = []
## Where every model ended up, by name: {spots, top}. top is how tall one is.
var placed := {}
var bounds: Rect2:
	get:
		return _bounds
var layout: TrackLayout
var kinds: Array = []

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Points along the road, and which kind each belongs to.
var _line := PackedVector3Array()
var _turns := PackedInt32Array()
var _bounds := Rect2()
var _xs := PackedFloat32Array()
var _zs := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _shares: Array[PackedFloat32Array] = []
var _first := Vector2i.ZERO
var _has_sea := false
var _placed := PackedVector3Array()
## The big things that were there first, which the city's blocks keep clear of too.
var _reserved: Array[Vector3] = []
## Points along the sky highways.
var _lanes := PackedVector3Array()
## Everything that can be hit, by model: {faces, spots, reach}. A spot leaves the
## list once it is solid.
var _solids: Array[Dictionary] = []


## The kinds a track asks for that exist. A city if it asks for none.
static func kinds_of(wanted: Array) -> Array:
	var known := wanted.filter(func(id): return KINDS.has(id))
	return known if not known.is_empty() else ["city"]


## The look of a track with these kinds. See LOOKS.
static func look_of(wanted: Array) -> Dictionary:
	return LOOKS[kinds_of(wanted)[0]]


func build(new_layout: TrackLayout) -> void:
	layout = new_layout
	kinds = kinds_of(layout.scenery)
	material.shader = SHADER
	swaying.shader = SHADER
	swaying.set_shader_parameter("sway", 1.0)
	_has_sea = kinds.any(func(id): return KINDS[id].has("sea"))
	_rng.seed = 7
	_noise.seed = 7
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0
	_trace_road()
	var highest := 0.0
	for p in _line:
		highest = maxf(highest, p.y)
	highways = Life.highways(kinds, _bounds, highest)
	for road in highways:
		for i in 128:
			_lanes.append(Vector3(road.middle.x + cos(TAU * i / 128.0) * road.wide.x, road.up, road.middle.y + sin(TAU * i / 128.0) * road.wide.y))
	_find_stands()
	if kinds.all(func(id): return id in ["city", "neon"]):
		_add_plain()
	else:
		_add_land()
	if "city" in kinds:
		_add_city()
	for id: String in kinds:
		if KINDS[id].has("things"):
			_add_things(id)
	var life := Life.new()
	add_child(life)
	life.build(self)


func _trace_road() -> void:
	var count := int(layout.length / 30.0)
	# Two turns each, so a lap isn't just one half and then the other.
	var turns := kinds.size() * 2 if kinds.size() > 1 else 1
	_bounds = Rect2(Vector2.ZERO, Vector2.ZERO)
	for i in count:
		var p := layout.point(i * 30.0, 0, 0)
		# The ground has to clear the lower edge, which banked turns push far down.
		p.y = minf(layout.point(i * 30.0, -ROAD_EDGE, 0).y, layout.point(i * 30.0, ROAD_EDGE, 0).y)
		if layout.gap_at(i * 30.0) != Vector2.ZERO:
			p.y -= CHASM
		_line.append(p)
		_turns.append(int(float(i) / count * turns) % kinds.size())
		_bounds = _bounds.expand(Vector2(p.x, p.z))
	for road: TrackLayout in layout.roads().slice(1):
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0, 0)
			p.y = minf(road.point(i * 30.0, -ROAD_EDGE, 0).y, road.point(i * 30.0, ROAD_EDGE, 0).y)
			if road.gap_at(i * 30.0) != Vector2.ZERO:
				p.y -= CHASM
			_line.append(p)
			_turns.append(int(lerpf(road.from_s, road.to_s, i * 30.0 / road.length) / layout.length * turns) % kinds.size())
			_bounds = _bounds.expand(Vector2(p.x, p.z))


## How far a spot is from the road, the highest the ground may be there, and how
## much of each kind it has.
func _look(x: float, z: float) -> Dictionary:
	var nearest := INF
	var ceiling := INF
	var share := PackedFloat32Array()
	share.resize(kinds.size())
	var total := 0.0
	for i in _line.size():
		var p := _line[i]
		var dx := p.x - x
		var dz := p.z - z
		var square := dx * dx + dz * dz
		nearest = minf(nearest, square)
		var pull := 1.0 / ((square + 900.0) * (square + 900.0))
		share[_turns[i]] += pull
		total += pull
		if square < 160000.0:
			ceiling = minf(ceiling, p.y - BELOW_ROAD + maxf(0.0, sqrt(square) - BESIDE_ROAD) * RISE)
	for i in share.size():
		share[i] /= total
	return {"away": sqrt(nearest), "ceiling": ceiling, "share": share}


func _bumps(x: float, z: float, size: float) -> float:
	return clampf(_noise.get_noise_2d(x / size, z / size) * 1.6, -1.0, 1.0)


## How high each kind of land is, before making room for the road, all of it still
## without BIGGER.
func _height_of(id: String, x: float, z: float, away: float) -> float:
	match id:
		"city", "neon":
			return CITY_GROUND / BIGGER
		"peaks":
			var ridge := 1.0 - absf(_bumps(x, z, 420.0))
			return -26.0 + ridge * ridge * (50.0 + 330.0 * smoothstep(120.0, 1100.0, away)) + _bumps(z, x, 130.0) * 10.0
		"forest":
			return -18.0 + _bumps(x, z, 260.0) * 20.0 + 110.0 * smoothstep(150.0, 1300.0, away) * (0.6 + 0.4 * _bumps(z, x, 500.0))
		"canyon":
			var t := (_bumps(x, z, 330.0) * 0.5 + 0.35 + 0.6 * smoothstep(50.0, 420.0, away)) * 3.0
			return -34.0 + 42.0 * (floorf(t) + smoothstep(0.7, 1.0, t - floorf(t)))
		"refinery":
			return -30.0 + _bumps(x, z, 200.0) * 2.0 + 50.0 * smoothstep(500.0, 1500.0, away) * (0.5 + 0.5 * _bumps(z, x, 400.0))
		"ruins":
			return -20.0 + _bumps(x, z, 280.0) * 15.0 + 80.0 * smoothstep(200.0, 1400.0, away) * (0.6 + 0.4 * _bumps(z, x, 450.0))
		"sea":
			return SEA / BIGGER - 24.0 + _bumps(x, z, 240.0) * 34.0 * (1.0 - smoothstep(300.0, 900.0, away))
		"crystal":
			var ridge := 1.0 - absf(_bumps(x, z, 380.0))
			return -24.0 + ridge * 22.0 + ridge * ridge * 150.0 * smoothstep(150.0, 1200.0, away)
	return 0.0


## up: 1 for level ground, 0 for a cliff.
func _color_of(id: String, height: float, up: float, patch: float) -> Color:
	match id:
		"peaks":
			return Color("e9f0fb") if up > 0.74 else Color("7d889e") if up > 0.6 else Color("566076")
		"forest":
			return Color("5e5a4c") if up < 0.7 else Color("35603a").lerp(Color("4c7a3e"), patch)
		"canyon":
			return Color("cf9558").lerp(Color("b97842"), patch) if up > 0.8 else [Color("8f4527"), Color("b05c30"), Color("9c4a29"), Color("c97a42")][posmod(int(height / 9.0), 4)]
		"refinery":
			return Color("4a4a50").lerp(Color("6a5444"), patch)
		"ruins":
			return Color("6f6e68") if up < 0.75 else Color("556345").lerp(Color("7a7458"), patch)
		"sea":
			return Color("4c5563") if up < 0.8 else Color("4a6a4c")
		"crystal":
			return Color("241f38") if up < 0.75 else Color("332c50").lerp(Color("28505a"), patch * patch)
	return Color("262a3c")


func _axis(from: float, to: float) -> PackedFloat32Array:
	var middle := PackedFloat32Array()
	var steps := ceili((to - from) / CELL)
	for i in steps + 1:
		middle.append(from + i * CELL)
	var before := PackedFloat32Array()
	var step := CELL
	var out := 0.0
	while out < 5200.0:
		step *= 1.5
		out += step
		before.append(out)
	var all := PackedFloat32Array()
	for i in range(before.size() - 1, -1, -1):
		all.append(from - before[i])
	all.append_array(middle)
	for more in before:
		all.append(middle[-1] + more)
	_first = Vector2i.ONE * before.size()
	return all


## The ground, as flat-shaded squares cut in two, kept clear of the road.
func _add_land() -> void:
	var area := _bounds.grow(MARGIN)
	_xs = _axis(area.position.x, area.end.x)
	_zs = _axis(area.position.y, area.end.y)
	var wide := _xs.size()
	var waves := PackedFloat32Array()
	for z in _zs:
		for x in _xs:
			var here := _look(x, z)
			var height := 0.0
			var sea := 0.0
			for i in kinds.size():
				height += here.share[i] * _height_of(kinds[i], x / BIGGER, z / BIGGER, here.away / BIGGER) * BIGGER
				if KINDS[kinds[i]].has("sea"):
					sea = here.share[i]
			height = minf(height, here.ceiling)
			var drowned := height < SEA and sea > 0.08
			waves.append(clampf((SEA - height) / 8.0, 0.0, 1.0) if drowned else 0.0)
			_heights.append(SEA if drowned else height)
			_shares.append(here.share)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for row in _zs.size() - 1:
		for column in wide - 1:
			var a := row * wide + column
			for corners: Array in [[a, a + 1, a + wide], [a + 1, a + wide + 1, a + wide]]:
				var p: Array[Vector3] = []
				for i: int in corners:
					p.append(Vector3(_xs[i % wide], _heights[i], _zs[i / wide]))
				var normal := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
				var middle := (p[0] + p[1] + p[2]) / 3.0
				var water: bool = corners.all(func(i): return _heights[i] <= SEA + 0.01) and corners.any(func(i): return waves[i] > 0.0)
				var color := Color("14506e").lerp(Color("1f6f86"), _bumps(middle.x, middle.z, 90.0) * 0.5 + 0.5)
				if not water:
					var patch := _bumps(middle.z, middle.x, 150.0) * 0.5 + 0.5
					color = Color(0, 0, 0)
					for i in kinds.size():
						color += _color_of(kinds[i], middle.y, normal.y, patch) * _shares[a][i]
				color = color.srgb_to_linear()
				color.a = 1.0
				for i in 3:
					verts.append(p[i])
					normals.append(normal)
					colors.append(color)
					uvs.append(Vector2(0.75 if water else 1.0, waves[corners[i]]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)


## Straight, level road round the start line has room for people beside it.
func _find_stands() -> void:
	for s: float in [36.0, 98.0, 160.0, layout.length - 36.0, layout.length - 98.0]:
		var frame := layout.frame_at(s)
		if [-30.0, 30.0].any(func(more: float) -> bool: return layout.frame_at(fposmod(s + more, layout.length)).basis.z.dot(frame.basis.z) < 0.9999):
			continue
		for turn: float in [0.0, PI]:
			var stand := frame * Transform3D(Basis(Vector3.UP, turn), Vector3((ROAD_EDGE + 6.0) * cos(turn), 0.0, 0.0))
			var middle := stand * Vector3(14.0, 0.0, 0.0)
			# Another road may come by here.
			if _look(middle.x, middle.z).away > ROAD_EDGE + 12.0:
				stands.append(stand)
				_placed.append(Vector3(middle.x, middle.z, 52.0))
				_reserved.append(_placed[-1])


## How high something may be here: under the sky highways there is a limit.
func _headroom(x: float, z: float, around: float) -> float:
	var room := INF
	for lane in _lanes:
		var reach := around + 55.0
		if absf(lane.x - x) < reach and absf(lane.z - z) < reach:
			room = minf(room, lane.y - Life.LANE)
	return room


## A spot near the road, between `near` and `far` metres from the middle of it, at the
## height of the road. INF if there is no room. With an id, only in that kind.
func beside_road(rng: RandomNumberGenerator, near: float, far: float, id := "") -> Vector3:
	for attempt in 8:
		var from := _line[rng.randi() % _line.size()]
		var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		var here := _look(from.x + off.x, from.z + off.y)
		if here.away >= near and (id == "" or here.share[kinds.find(id)] > 0.5):
			return Vector3(from.x + off.x, from.y, from.z + off.y)
	return Vector3.INF


## Whether a spot is this far from every road, with nothing standing there.
func is_free(at: Vector3, room: float) -> bool:
	return _look(at.x, at.z).away >= room and not _taken(Vector2(at.x, at.z), 12.0) and _headroom(at.x, at.z, 15.0) == INF


## Open water with this much room round it, or INF.
func open_water(rng: RandomNumberGenerator, near: float, far: float, room: float) -> Vector3:
	for attempt in 120:
		var at := beside_road(rng, near, far, "sea")
		if at == Vector3.INF or _taken(Vector2(at.x, at.z), room):
			continue
		var wet := func(turn: float) -> bool: return ground_at(at.x + cos(turn) * room, at.z + sin(turn) * room) <= SEA + 0.5
		if ground_at(at.x, at.z) <= SEA + 0.5 and range(8).all(func(i: int) -> bool: return wet.call(i * TAU / 8.0)) and _look(at.x, at.z).away > KEEP_OUT + room:
			_placed.append(Vector3(at.x, at.z, room))
			return Vector3(at.x, SEA, at.z)
	return Vector3.INF


## Room for something big that is seen from the start: as near the road as it fits.
## Taken from then on. With an id, only in that kind.
func landmark_spot(reach: float, id := "") -> Vector3:
	var best := INF
	var found := Vector3.INF
	var seen := layout.point(minf(layout.length * 0.5, 900.0), 0.0, 0.0)
	var area := _bounds.grow(reach + KEEP_OUT + 200.0)
	for x in range(int(area.position.x), int(area.end.x), 80):
		for z in range(int(area.position.y), int(area.end.y), 80):
			var here := _look(x, z)
			if here.away < reach + KEEP_OUT + 10.0 or _headroom(x, z, reach) != INF or _taken(Vector2(x, z), reach) or id != "" and here.share[kinds.find(id)] < 0.6:
				continue
			var cost: float = here.away + 0.2 * Vector2(x - seen.x, z - seen.z).length()
			if cost < best:
				best = cost
				found = Vector3(x, 0.0, z)
	if found != Vector3.INF:
		_placed.append(Vector3(found.x, found.z, reach))
		_reserved.append(_placed[-1])
	return found


## Lets ships hit something that Life put here.
func add_solid(mesh: PrimitiveMesh, spots: Array[Transform3D], reach: float) -> void:
	_solids.append({faces = _faces_of(mesh), spots = spots, reach = reach})


## The corners of a simple shape: get_faces() would fetch them back from the graphics card.
static func _faces_of(mesh: PrimitiveMesh) -> PackedVector3Array:
	var corners := mesh.get_mesh_arrays()
	var faces := PackedVector3Array()
	for index: int in corners[Mesh.ARRAY_INDEX]:
		faces.append(corners[Mesh.ARRAY_VERTEX][index])
	return faces


## The height of the ground as drawn. Cities stand on a plain.
func ground_at(x: float, z: float) -> float:
	if _heights.is_empty():
		return CITY_GROUND
	var column := clampi(int((x - _xs[_first.x]) / CELL) + _first.x, 0, _xs.size() - 2)
	var row := clampi(int((z - _zs[_first.y]) / CELL) + _first.y, 0, _zs.size() - 2)
	var u := clampf((x - _xs[column]) / CELL, 0.0, 1.0)
	var v := clampf((z - _zs[row]) / CELL, 0.0, 1.0)
	var a := row * _xs.size() + column
	var b := a + _xs.size()
	if u + v < 1.0:
		return _heights[a] + (_heights[a + 1] - _heights[a]) * u + (_heights[b] - _heights[a]) * v
	return _heights[b + 1] + (_heights[b] - _heights[b + 1]) * (1.0 - u) + (_heights[a + 1] - _heights[b + 1]) * (1.0 - v)


func _add_things(id: String) -> void:
	var models := {}
	for file: String in [id] + BORROWED.get(id, []):
		var scene: Node = (load("res://assets/scenery/%s.glb" % file) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			models[String(node.name)] = node.mesh
		scene.free()
	var mine := kinds.find(id)
	var at_sea: bool = KINDS[id].has("sea")
	for thing: Array in KINDS[id].things:
		var mesh: Mesh = models[thing[0]]
		var reach := 0.0
		var top := 0.0
		var faces := mesh.get_faces()
		for point in faces:
			reach = maxf(reach, Vector2(point.x, point.z).length())
			top = maxf(top, point.y)
		var spots: Array[Transform3D] = []
		if Life.LANDMARKS.get(id, [""])[0] == thing[0]:
			var size: float = Life.LANDMARKS[id][1] * BIGGER
			var at := landmark_spot(reach * size, id)
			if at != Vector3.INF:
				at.y = ground_at(at.x, at.z)
				spots.append(Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * size), at))
		for i in roundi(thing[1] * layout.length / 1000.0):
			var size := _rng.randf_range(thing[2], thing[3]) * BIGGER
			var around := reach * size
			# A few tries each, as the first spot may be taken or on the road.
			for attempt in 5:
				var from := _line[_rng.randi() % _line.size()]
				var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(KEEP_OUT + around, maxf(thing[4] * BIGGER, KEEP_OUT + around * 1.6))
				var at := Vector2(from.x + off.x, from.z + off.y)
				var here := _look(at.x, at.y)
				if here.away < KEEP_OUT + around or here.share[mine] < _rng.randf_range(0.3, 0.7) or _taken(at, around):
					continue
				var ground := ground_at(at.x, at.y)
				if ground + top * size > _headroom(at.x, at.y, around):
					continue
				if at_sea != (_has_sea and ground <= SEA + 0.5):
					continue
				var turn := _rng.randf() * TAU
				if id == "neon":
					turn = snappedf(turn, PI / 2.0)
				elif not at_sea:
					# Its lowest edge goes into the slope, instead of hanging over it.
					var foot := minf(around * 0.5, 30.0)
					ground = minf(ground, minf(minf(ground_at(at.x + foot, at.y), ground_at(at.x - foot, at.y)), minf(ground_at(at.x, at.y + foot), ground_at(at.x, at.y - foot))))
				spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(at.x, ground, at.y)))
				_placed.append(Vector3(at.x, at.y, around))
				break
		if not spots.is_empty():
			scatter(self, mesh, spots, swaying if thing[0] in SWAYING else material)
			# A copy, as spots leave the list below once they are solid.
			placed[thing[0]] = {"spots": spots.duplicate(), "top": top}
			_solids.append({faces = faces, spots = spots, reach = reach})


## The race never touches the scenery until a ship comes off the track, so only what
## is near one becomes solid, and only then.
func make_solid(place: Vector3, speed: Vector3) -> void:
	var from := Vector2(place.x, place.z)
	var to := from + Vector2(speed.x, speed.z) * SOLID_TIME
	for solid in _solids:
		for i in range(solid.spots.size() - 1, -1, -1):
			var spot: Transform3D = solid.spots[i]
			var at := Vector2(spot.origin.x, spot.origin.z)
			var room: float = SOLID_REACH + solid.reach * spot.basis.get_scale().x
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, from, to)) > room * room:
				continue
			solid.spots.remove_at(i)
			if not solid.has("shape"):
				solid.shape = ConcavePolygonShape3D.new()
				solid.shape.backface_collision = true
				solid.shape.set_faces(solid.faces)
			var shape := CollisionShape3D.new()
			shape.shape = solid.shape
			var body := StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			body.add_child(shape)
			body.transform = Transform3D(Basis(), spot.origin)
			shape.transform = Transform3D(spot.basis, Vector3.ZERO)
			add_child(body)


func _taken(at: Vector2, around: float) -> bool:
	for other in _placed:
		var room := (other.z + around) * 0.75
		if absf(other.x - at.x) < room and absf(other.y - at.y) < room:
			return true
	return false


func _add_city() -> void:
	var box := BoxMesh.new()
	var walls := ShaderMaterial.new()
	walls.shader = BUILDING_SHADER
	box.material = walls
	var area := _bounds.grow(700.0 * BIGGER)
	var mine := kinds.find("city")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array[Transform3D] = []
	for i in 1100:
		var at := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var size := Vector3(rng.randf_range(30, 70), rng.randf_range(60, 260), rng.randf_range(30, 70)) * BIGGER
		var here := _look(at.x, at.y)
		if here.away < ROAD_EDGE + 50.0 * BIGGER:
			size.y = rng.randf_range(20, 75) * BIGGER
		var room := _headroom(at.x, at.y, maxf(size.x, size.z) * 0.5) - CITY_GROUND
		size.y = minf(size.y, room)
		var in_the_way := _reserved.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < other.z + 40.0)
		if here.share[mine] > 0.5 and not in_the_way:
			spots.append(Transform3D(Basis.from_scale(size), Vector3(at.x, size.y * 0.5 + CITY_GROUND, at.y)))
			_placed.append(Vector3(at.x, at.y, maxf(size.x, size.z) * 0.5))
	scatter(self, box, spots)
	_solids.append({faces = _faces_of(box), spots = spots, reach = 0.71})


func _add_plain() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(12000, 12000)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.02, 0.025, 0.05)
	plane.material = paint
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(_bounds.get_center().x, CITY_GROUND, _bounds.get_center().y)
	add_child(node)


## Many copies of one mesh, drawn in one go.
static func scatter(parent: Node3D, mesh: Mesh, spots: Array[Transform3D], paint: Material = null) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = paint
	parent.add_child(node)
