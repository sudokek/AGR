class_name Hazards
extends Node3D
## What goes wrong on the road during a race: rocks come down, a door sticks halfway, a
## crane's load hangs too low, gusts, eruptions, lightning, road that breaks away, cargo
## adrift, and what is left of wrecks. Where each can happen is part of the map, and what it
## comes from stands there in every race. Whether it does, and when, is drawn anew for each
## race, from one number, so everybody online gets the same. Nobody is aimed at, and the
## racers are hit by it like the player. What it looks like is made in HazardLooks.
##
## Everything a race will bring is made before it starts, and then goes by the clock of the
## race alone. So it is the same on a computer that is a little behind, whoever comes later
## finds it as it is by then, and nothing has to be made while they race.
##
## On a track from the editor there are only those that were placed by hand, see PlacedHazards.
## Each of them happens once in every race, and only when is drawn anew.

## A bang of this size, at this place.
signal shook(size: float, at: Vector3)
## A ship flown here ran into this one and broke it.
signal broken(ship: Ship, id: String)
## A ship flown here blew up, and what is left of it lies there from now on.
signal wreck_left(ship: Ship, spot: Vector3, at: float)

## What can happen on each kind of scenery, and how wild it is there, 0 to 1. Doors need a
## tunnel, and lightning a storm.
const WORLDS := {
	"asteroid": [["slide", "door"], 0.6], "asteroid_pit": [["slide", "crane"], 0.7],
	"canopy": [["slide", "wind", "hole"], 0.5], "canopy_floor": [["slide", "hole"], 0.4],
	"canyon": [["slide", "wind"], 0.4], "city": [["crane", "door"], 0.15], "clouds": [["wind", "hole"], 0.5],
	"crystal": [["slide", "hole"], 0.4], "dunes": [["wind"], 0.5], "forest": [["wind"], 0.2],
	"glow": [["slide"], 0.3], "gorge": [["slide", "wind"], 0.6], "icemoon": [["throw", "hole"], 0.6],
	"moon": [["slide"], 0.3], "neon": [["crane", "door"], 0.25], "peaks": [["slide", "wind"], 0.6],
	"reef": [["throw", "door"], 0.3], "refinery": [["crane", "door", "throw"], 0.5], "rigs": [["crane", "wind", "hole"], 1.0],
	"rigs_ice": [["crane", "wind", "slide"], 0.7], "ruins": [["slide", "hole"], 0.4], "sea": [["wind"], 0.6],
	"station": [["door", "hole", "drift"], 0.4], "swamp": [["throw", "hole"], 0.3], "towers": [["crane"], 0.2],
	"toxic": [["throw", "hole"], 0.7], "volcano": [["throw", "slide"], 0.9],
	"wrecks": [["slide", "crane", "door"], 0.5], "wrecks_tide": [["slide", "crane"], 0.5],
}
## What rocks come off: models that may stand there already, and else the first is put there.
const HEIGHTS := {
	"asteroid": ["asteroid/vein_pillar"], "asteroid_pit": ["asteroid_pit/tethered_chunk"], "canopy": ["canopy/disc_tree", "canopy/balcony_tree", "canopy/fork_tree"],
	"canopy_floor": ["canopy_floor/hollow_stump", "canopy_floor/root_wall"], "canyon": ["canyon/hoodoo", "canyon/butte", "canyon/mesa"], "crystal": ["crystal/great_crystal"],
	"glow": ["glow/shelf_tree", "glow/twin_trunks"], "gorge": ["gorge/stacked_pillars", "gorge/wedged_boulder", "gorge/gorge_wall"], "moon": ["moon/moon_spires"],
	"peaks": ["peaks/crag"], "rigs_ice": ["rigs_ice/standing_floes"], "ruins": ["ruins/broken_pillars", "ruins/stone_head", "ruins/dome", "ruins/gate"],
	"volcano": ["volcano/basalt_columns"], "wrecks": ["wrecks/torn_fin"], "wrecks_tide": ["wrecks/torn_fin"],
}
## The same for what erupts. Without any, HazardLooks makes a cone or a well.
const VENTS := {"volcano": ["volcano/smoke_vent"], "reef": ["reef/vent"], "toxic": ["toxic/gas_vent"]}
## How many places a map has for each kind.
const MOST := {"crane": 2, "door": 2, "hole": 2, "wind": 3}
## How hard running into each is, in m/s, see Ship.hit_thing(). 50 costs a ship with plain
## armor 150 energy.
const HARD := {"slide": 50.0, "wreck": 40.0, "throw": 33.0, "lightning": 33.0, "crane": 50.0, "door": 60.0, "drift": 45.0}
## The share of its speed a ship loses in one of them.
const SLOWS := {"slide": 0.3, "wreck": 0.25, "throw": 0.15, "lightning": 0.15, "crane": 0.3, "door": 0.35, "drift": 0.25}
## How far along from where it was put by hand something may stand that needs room beside the road
## (m, on the road as the editor has it).
const NEAR_ENOUGH: Array[float] = [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 48.0, -48.0, 60.0, -60.0]
## How fast a gust pushes sideways at its strongest (m/s), how long it blows (s), and how
## far from the wall it starts to let go (m).
const GUST := 11.0
const GUST_LASTS := 3.4
const LEE := 7.0
## How far it reaches along the road, either way (m), and the space between wind socks. This
## and the other distances along the road are on one as long as the ships think it is, so on a
## longer track they are that much longer too, see TrackLayout.big.
const GUST_LONG := 260.0
const SOCKS := 65.0
## Seconds rocks and wrecks lie on the road if nobody runs into them, and how many wrecks at most.
const LIES := 75.0
const WRECK_LIES := 45.0
const MOST_WRECKS := 4
const LUMP_LIES := 9.0
## They get smaller before they go. In these last seconds there is too little left to hit.
const CRUMB := 0.5
## Seconds a wreck slides on before it lies there.
const WRECK_SLIDES := 1.6
## The road that breaks away: from how far out to how far out, and half its length (m).
const HOLE := Vector2(7.0, 30.0)
const HOLE_LONG := 26.0
## The seconds that each gives itself away before: cracks in the road, stones that trickle
## down, a vent that smokes, and a road that crackles.
const CRACKS := 3.0
const CRUMBLES := 1.4
const SMOKES := 3.5
const CRACKLES := 1.8
## Seconds a rock takes to come down, and the share of them until it is on the road.
const FALLS := 1.8
const LANDS := 0.8
## No trouble in the first seconds, on the start straight, or where nobody can see it coming (m).
const FIRST := 22.0
const CLEAR_START := 500.0
const SEEN_FROM := 330.0
## What only drifts is slow enough to be seen from nearer by, so it may come after a bend.
const SEEN_NEAR := 260.0
## Two things in one race never happen closer together than this (m).
const APART := 400.0
## A map with fewer places than this for everything together gets more of them, also behind an easy
## bend, for the kinds that are fair there: they come with a sign of their own beforehand.
const ENOUGH := 8
const FAIR_IN_BENDS := ["wind", "lightning", "slide", "throw"]
## The most seconds something can start late and still be heard and seen starting.
const TOO_LATE := 1.0
const TOP_SPEED := 125.0
## The road's own light posts blink in amber from this far before it to this near (m).
const LAMPS := [300.0, 15.0]
## Seconds they blink before anything moves. With the time it takes until it is in the way,
## whoever is too close to steer round it is past it by then.
const SIGN := 1.5
## Goes up when the same number would give another race than before. A run that was driven with
## other rules is shown without its hazards.
const RULES := 3
## The most a run can say about what was broken in it. Nobody needs more.
const MOST_NOTED := 400
const EASY_PIECES := ["straight", "turn", "hill", "rise", "drop"]
## A crane: how far out it stands, how high its arm is, and what it carries, up there and
## how far from side to side when it hangs low.
const CRANE_OUT := 47.0
const CRANE_TALL := 62.0
const LOAD := Vector3(11.0, 6.0, 8.0)
const LOAD_UP := 33.0
const SWINGS := 19.0
## The opening of a door: half its width and its height, in a tunnel ships fly tall in.
const DOORWAY := Vector2(30.6, 16.0)
const PLANK := 2.4
## Seconds a door takes to slide shut. It is in the way a moment before that.
const SHUTS := 2.0

var racers: Racers
## Everything there is or will be on the road: see _block().
var blocks: Array[Dictionary] = []

var _track: Track
var _lap: TrackLayout
var _scenery: Scenery
var _surface: ShaderMaterial
## The underside of the road, and what it is drawn with once there is a hole in it.
var _shells: Array[MeshInstance3D] = []
var _torn_shell := ShaderMaterial.new()
## The lap from which lightning can strike, or 0.
var _storm_from := 0
var _luck := RandomNumberGenerator.new()
## What only makes a bang or a puff, as [seconds into the race, what to do], soonest first.
var _later: Array = []
## What somebody has broken so far, by its name.
var _broken := {}
## The number of this race, and what happened in it that wasn't clear from the start, see record().
var _number := 0
var _breaks: Array = []
var _left_wrecks: Array = []
## What is still to come of that, in a run that is shown again.
var _notes: Array = []
var _is_shown := false
## Where the map has room for each kind, and what stands there for it, by kind and place.
var _places := {}
## Those placed by hand, by kind and place, and why some of them can't be there, by their number.
var _own := {}
var left_out := {}
var _stands := {}
## What moves, as {node, from, until, how, block}: `how` is told the seconds since `from`.
var _moving: Array[Dictionary] = []
var _gusts: Array[Dictionary] = []
var _wrecks: Array[Dictionary] = []
## The posts that blink, as {node, from, blocks}.
var _lamps: Array[Dictionary] = []
var _hole := {}
## The smoke, the fire and the scattered bits of the next wrecks.
var _fires: Array[Dictionary] = []
## The rocks of each scenery, and all that is only there for this race.
var _rocks := {}
var _made: Node3D
## Where the scenery spans the road.
var _arches: Array[Vector3] = []
var _amber: StandardMaterial3D
var _shadow: ArrayMesh
var _scorch: ArrayMesh
var _plates: Array[ArrayMesh] = []


func set_up(all: Racers, track: Track) -> void:
	racers = all
	_track = track
	_lap = track.layout
	_scenery = track.scenery()
	_surface = track.surface()
	_storm_from = _find_storm()
	# Red where the road's own lights are about as yellow already.
	var posts: Color = _lap.look().posts
	_amber = Track._light(Color(1.0, 0.05, 0.02) if posts.h > 0.055 and posts.h < 0.2 else Color(1.0, 0.6, 0.02), 4.0)
	_shadow = HazardLooks.spot(0.05, 1, 0.55)
	_scorch = HazardLooks.spot(0.5, 2, 0.8)
	for i in 3:
		_plates.append(HazardLooks.rock(["plate", ["4a4f5c", "2b2e36", "7a3a28"]], i))
	_torn_shell.shader = preload("res://shaders/road_shell.gdshader")
	for node in track.get_children():
		if node is MeshInstance3D and node.mesh is ArrayMesh:
			var paint := (node.mesh as ArrayMesh).surface_get_material(0) as StandardMaterial3D
			if paint and paint.albedo_color.is_equal_approx(Color(0.09, 0.1, 0.14)):
				_shells.append(node)
	_find_places()
	_build_standing()


## Only shows what stands there in every race, for the track editor.
func show_standing(track: Track) -> void:
	_is_shown = true
	set_up(Racers.new(), track)
	for crane: Dictionary in _stands.get("crane", {}).values():
		_swing(crane, 0.0)


## The side of the road that the one with this number comes from. It may have had no room on its own.
func side_of(number: int) -> float:
	var text: String = _lap.hazards[number]
	for own: Dictionary in _own.values():
		if own.text == text:
			return own.side
	return -1.0 if PlacedHazards.from_text(text).x < 0.0 else 1.0


## The road is kept for the next race, and has to be whole again.
func _exit_tree() -> void:
	_mend_road()
	if _is_shown:
		racers.free()


## A new race. The same number always gives the same race.
func begin(luck: int) -> void:
	if _made:
		_made.queue_free()
	_made = Node3D.new()
	add_child(_made)
	blocks.clear()
	_later.clear()
	_broken.clear()
	_number = luck
	_breaks.clear()
	_left_wrecks.clear()
	_moving.clear()
	_gusts.clear()
	_wrecks.clear()
	_lamps.clear()
	_fires.clear()
	_mend_road()
	for i in MOST_WRECKS + 1:
		_fires.append(_make_fire(i))
	for crane: Dictionary in _stands.get("crane", {}).values():
		crane.merge({"low": INF, "high": INF, "snaps": INF, "phase": 0.0, "block": null}, true)
	for door: Dictionary in _stands.get("door", {}).values():
		door.merge({"shut": INF, "open": INF, "side": 0, "inner": 0.0, "block": null}, true)
	for vent: Dictionary in _stands.get("throw", {}).values():
		vent.wakes = []
	_luck.seed = hash([_lap.shape(), luck])
	_draw()
	_later.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


# --- A run that is shown again ---

## All it takes to have the hazards of this race again, for a run that began `from` seconds
## into it and is over now: see play_back(). A ghost keeps it.
func record(from: float) -> Dictionary:
	return {"placed": _placed_print(), "rules": RULES, "luck": _number, "from": from, "breaks": _breaks.slice(-MOST_NOTED), "wrecks": _left_wrecks.duplicate()}


## Tells apart what was placed by hand, as a track's shape doesn't.
func _placed_print() -> int:
	return 0 if _lap.hazards == null else hash(_lap.hazards)


## Whether that is something to play back. It can come from somebody else's file.
static func is_sound(kept: Variant) -> bool:
	if not kept is Dictionary or kept.get("rules") != RULES or not kept.get("luck") is int or not kept.get("from") is float or not is_finite(kept.from):
		return false
	if not kept.get("breaks") is Array or kept.breaks.size() > MOST_NOTED or not kept.get("wrecks") is Array or kept.wrecks.size() > Racers.PLACES:
		return false
	return kept.breaks.all(func(one: Variant) -> bool: return one is Array and one.size() == 2 and one[0] is float and one[1] is String) \
		and kept.wrecks.all(func(one: Variant) -> bool: return one is Array and one.size() == 4 and one[0] is float and one[1] is Vector3 and one[1].is_finite() and one[2] is Vector2 and one[2].is_finite() and one[3] is Dictionary)


## The hazards of a race that is over, on the same map, for a run that is shown again. They go
## by the seconds show_at() is given, and nobody is hit by them.
func play_back(track: Track, kept: Dictionary) -> void:
	_is_shown = true
	# Only for its clock: there is nobody in it.
	var nobody := Racers.new()
	nobody.running = true
	set_up(nobody, track)
	if not is_same(kept.get("placed", 0), _placed_print()):
		# Others are placed there now, so it was another race.
		_places.clear()
	begin(kept.luck)
	for one: Array in kept.breaks:
		_notes.append([one[0], break_up.bind(one[1])])
	for one: Array in kept.wrecks:
		_notes.append([one[0], _wreck_again.bind(one[3], one[1], one[0], one[2])])
	_notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## Puts everything where it was at this second of the race. Only ever goes on, never back.
func show_at(clock: float) -> void:
	while _notes and clock >= _notes[0][0]:
		var next: Array = _notes.pop_front()
		racers.clock = next[0]
		# Long over: only what is left of it.
		racers.running = clock - next[0] < TOO_LATE
		next[1].call()
	racers.running = true
	racers.clock = clock


## A wreck of a ship that isn't there any more: a hidden one that looks the same leaves it.
func _wreck_again(look: Dictionary, spot: Vector3, at: float, was: Vector2) -> void:
	if racers.clock > at + WRECK_LIES:
		return
	var ship := Ship.new()
	ship.look = ShipBuild.clean(look)
	ship.layout = _lap
	ship.controls_enabled = false
	ship.hide()
	_made.add_child(ship)
	ship.set_physics_process(false)
	ship.s = fposmod(was.x, _lap.length)
	ship.x = was.y
	put_wreck(ship, Vector3(fposmod(spot.x, _lap.length), clampf(spot.y, -24.0, 24.0), spot.z), at)


# --- What happens in this race ---

## Often one small thing, in some races nothing, now and then a lot. More on wild planets.
func _draw() -> void:
	var can := _places.keys()
	if can.is_empty():
		return
	var lasts := _lap.length / _lap.big * Racers.LAPS / (TOP_SPEED * Ship.RUSH)
	if _lap.hazards != null:
		_draw_placed(lasts)
		return
	var wild := 0.0
	for id: String in Scenery.kinds_of(_lap.scenery):
		wild = maxf(wild, WORLDS[id][1] if WORLDS.has(id) else 0.0)
	var roll := _luck.randf()
	var count := 0 if roll < lerpf(0.35, 0.12, wild) else 1 if roll < lerpf(0.85, 0.5, wild) else 2 if roll < lerpf(0.97, 0.8, wild) else 4
	var taken: Array[float] = []
	for i in count:
		var kind: String = can[_luck.randi() % can.size()]
		if kind == "hole" and (_hole or _luck.randf() > 0.3):
			# Something big, so it is rare, and never twice.
			var others := can.filter(func(other: String) -> bool: return other != "hole")
			if others.is_empty():
				continue
			kind = others[_luck.randi() % others.size()]
		var places: Array = _places[kind].filter(func(there: float) -> bool: return taken.all(func(other: float) -> bool: return absf(other - there) > APART * _lap.big))
		if places.is_empty():
			continue
		var s: float = places[_luck.randi() % places.size()]
		taken.append(s)
		var at := _luck.randf_range(FIRST, lasts * 0.8)
		if kind == "lightning":
			at = maxf(at, lasts * (_storm_from - 1.0) / Racers.LAPS + 8.0)
		call("_plan_" + kind, at, s)


## Everything placed by hand, once each, but for those that only come in some races. The road can
## only have one hole, so of those one is drawn.
func _draw_placed(lasts: float) -> void:
	var kinds := _places.keys()
	kinds.sort()
	var come := {}
	for kind: String in kinds:
		for s: float in _places[kind]:
			come[[kind, s]] = _own[[kind, s]].sure or _luck.randf() < PlacedHazards.CHANCE
	if _places.has("hole"):
		# First, or a crane's load could make another.
		kinds.erase("hole")
		var holes: Array = _places.hole.filter(func(s: float) -> bool: return _own[["hole", s]].sure)
		if holes.is_empty():
			holes = _places.hole.filter(func(s: float) -> bool: return come[["hole", s]])
		if holes:
			_plan_hole(_luck.randf_range(FIRST, lasts * 0.8), holes[_luck.randi() % holes.size()])
	for kind: String in kinds:
		for s: float in _places[kind]:
			if come[[kind, s]]:
				call("_plan_" + kind, _luck.randf_range(FIRST, lasts * 0.8), s)


## How large one is, and the side it was placed on, or else the one that was drawn.
func _size_of(kind: String, s: float) -> float:
	return _own.get([kind, s], {}).get("size", 1.0)


func _side_of(kind: String, s: float) -> float:
	var drawn := _side()
	return _own[[kind, s]].side if _own.has([kind, s]) else drawn


func _at(when: float, what: Callable) -> void:
	_later.append([when, what])


func _side() -> float:
	return 1.0 if _luck.randf() < 0.5 else -1.0


## Shows something from one second of the race until another, and moves it. If it lies in
## the way it goes once somebody has broken it.
func _move(node: Node3D, from: float, until: float, how: Callable, block: Variant = null) -> void:
	if not node.get_parent():
		_made.add_child(node)
	node.visible = false
	_moving.append({"node": node, "from": from, "until": until, "how": how, "block": block})


func _mesh(mesh: Mesh, paint: Material = null, shadows := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Dust and the like that is made now, and flies at its time.
func _bits_at(when: float, bits: CPUParticles3D, at: Vector3, lasts := 0.0) -> void:
	_made.add_child(bits)
	bits.global_position = at
	if bits.one_shot:
		_at(when, bits.restart)
	else:
		_at(when, bits.set.bind("emitting", true))
		_at(when + lasts, bits.set.bind("emitting", false))


func _thump(when: float, size: float, at: Vector3) -> void:
	_at(when, func() -> void: shook.emit(size, at))


## Rocks come down on one side of the road.
func _plan_slide(at: float, s: float) -> void:
	var source: Dictionary = _stands.slide[s]
	var side: float = source.side
	var kind := _scenery.kind_at(s)
	var dust := HazardLooks.dust_of(kind)
	var hits: Array[Dictionary] = []
	var trickle := HazardLooks.cloud(dust, 34, 2.4, 9.0)
	trickle.emission_box_extents = Vector3(6.0, 3.0, 6.0)
	trickle.direction = Vector3.DOWN
	trickle.gravity = Vector3.DOWN * 7.0
	_bits_at(at - CRUMBLES, trickle, source.top, CRUMBLES + 1.0)
	var chips := HazardLooks.bits(dust.darkened(0.35), 46, 1.7, Vector3.ONE * 0.9, 2.0, 11.0, false)
	chips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chips.emission_box_extents = Vector3(6.0, 2.0, 6.0)
	chips.gravity = Vector3.DOWN * 34.0
	_bits_at(at - CRUMBLES, chips, source.top, CRUMBLES + 0.6)
	var spots: Array[Vector2] = []
	var own: Dictionary = _own.get(["slide", s], {})
	for i in _luck.randi_range(3, 5):
		var size := _luck.randf_range(2.4, 3.9) * _size_of("slide", s)
		var spot := Vector2()
		for attempt in 8:
			spot = Vector2(side * _luck.randf_range(5.0, 25.0), s + _luck.randf_range(-38.0, 38.0))
			if own:
				spot.x = clampf(own.x + side * spot.x - 15.0, -25.0, 25.0)
			if spots.all(func(other: Vector2) -> bool: return other.distance_to(spot) > 9.0):
				break
		spots.append(spot)
		_drop_rock(_rocks[kind][_luck.randi() % 3], size, spot, source.top, dust, at + i * _luck.randf_range(0.1, 0.35), hits)
	_light_lamps(s, at - SIGN, hits, 0.0 if own and absf(own.x) < 10.0 else side)


func _drop_rock(mesh: Mesh, size: float, spot: Vector2, top: Vector3, dust: Color, at: float, hits: Array[Dictionary]) -> void:
	var box := mesh.get_aabb()
	var node := _mesh(mesh, _scenery.material)
	var turned := Basis(Vector3.UP, _luck.randf_range(-PI, PI)).scaled(Vector3.ONE * size)
	var rest := _lap.frame_at(spot.y) * Transform3D(turned, Vector3(spot.x, -box.position.y * size - 0.3, 0.0))
	var from := top + _lap.frame_at(spot.y).basis.z * _luck.randf_range(-7.0, 7.0) + Vector3.UP * _luck.randf_range(-1.0, 2.0)
	var axis := (rest.origin - from).cross(Vector3.DOWN).normalized()
	var half := maxf(box.size.x, box.size.z) * size * 0.43
	var lands := at + FALLS * LANDS
	var block := _block("slide", spot.y, spot.x, half, half, box.size.y * size, lands, at + LIES, node)
	hits.append(block)
	_move(node, at - CRUMBLES, at + LIES, func(t: float) -> void:
		t -= CRUMBLES
		if t < 0.0:
			# It comes loose.
			node.global_transform = Transform3D(Basis(axis, 9.0 + sin(t * 41.0) * 0.05 * (1.0 + t)) * rest.basis, from + Vector3(sin(t * 47.0), 0.0, cos(t * 37.0)) * 0.18 * (1.0 + t))
			return
		var p := minf(t / FALLS, 1.0)
		var q := minf(p / LANDS, 1.0)
		var way := from.lerp(rest.origin, p)
		way += Vector3.UP * (lerpf(from.y, rest.origin.y, q * q * q) + 32.0 * q * (1.0 - q) - way.y)
		if p > LANDS:
			way.y = rest.origin.y + 3.0 * sin((p - LANDS) / (1.0 - LANDS) * PI)
		node.global_transform = Transform3D(Basis(axis, (1.0 - p) * 9.0) * rest.basis * _left(t, LIES), way), block)
	var puff := HazardLooks.cloud(dust, 16, 1.6, 7.0, true)
	puff.initial_velocity_min = 5.0
	puff.initial_velocity_max = 17.0
	puff.damping_min = 6.0
	puff.damping_max = 14.0
	var there := _lap.point(spot.y, spot.x, 1.2)
	_bits_at(lands, puff, there)
	_bits_at(lands, _chips(dust.darkened(0.35), 26, 24.0), there)
	_thump(lands, 0.4, there)


func _chips(color: Color, amount: int, fast: float) -> CPUParticles3D:
	var chips := HazardLooks.bits(color, amount, 1.1, Vector3(0.9, 0.6, 0.8), fast * 0.4, fast, true)
	chips.spread = 75.0
	chips.gravity = Vector3.DOWN * 42.0
	return chips


## Smaller and smaller in the last moments of what lies around.
static func _left(t: float, lasts: float) -> float:
	return clampf(lasts - t, 0.02, 1.0)


## Lumps fly out of a vent beside the road, and some come down on it.
func _plan_throw(at: float, s: float) -> void:
	var vent: Dictionary = _stands["throw"][s]
	var hits: Array[Dictionary] = []
	for burst in _luck.randi_range(1, 4):
		at += _luck.randf_range(4.0, 11.0)
		vent.wakes.append(Vector2(at - SMOKES, at + 0.6))
		_at(at, _erupt.bind(vent))
		for i in _luck.randi_range(3, 6):
			_throw(vent, at + _luck.randf_range(0.0, 0.5), s + _luck.randf_range(-80.0, 80.0), _luck.randf_range(-24.0, 34.0), _luck.randf_range(2.0, 2.9), _luck.randf_range(0.7, 1.3) * _size_of("throw", s), hits)
	_light_lamps(s, vent.wakes[0].x, hits)


func _erupt(vent: Dictionary) -> void:
	for bits: CPUParticles3D in vent.bursts:
		bits.restart()
	shook.emit(0.6, vent.mouth)


func _throw(vent: Dictionary, at: float, s: float, x: float, flies: float, size: float, hits: Array[Dictionary]) -> void:
	# Beside the road it is only something to see, and comes down behind the wall.
	var on_road := x < Track.ROAD_HALF_WIDTH - 1.0
	var kind := _scenery.kind_at(vent.s)
	var mesh: Mesh = _rocks[kind + " lump"][_luck.randi() % 3]
	var node := _mesh(mesh, _scenery.material)
	var from: Vector3 = vent.mouth
	var frame := _lap.frame_at(s)
	x *= vent.side
	var to := frame * Vector3(x, -mesh.get_aabb().position.y * size - 0.3, 0.0)
	if not on_road:
		to = frame * Vector3(vent.side * (Track.ROAD_HALF_WIDTH + 12.0 + absf(x)), 0.0, 0.0)
		to.y = _scenery.surface_at(to.x, to.z)
	var turned := frame.basis * Basis(Vector3.UP, _luck.randf_range(-PI, PI)).scaled(Vector3.ONE * size)
	var axis := (to - from).cross(Vector3.DOWN).normalized()
	var high := maxf(to.y - from.y, 0.0) + _luck.randf_range(30.0, 44.0)
	var until := at + flies + (LUMP_LIES if on_road else 0.0)
	var trail := HazardLooks.cloud(vent.dust, 30, 1.0, 4.4)
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 2.0
	trail.gravity = Vector3.ZERO
	node.add_child(trail)
	var block: Variant = null
	if on_road:
		block = _block("throw", s, x, size + 0.6, size + 0.6, size * 1.6, at + flies, until, node)
		hits.append(block)
	_move(node, at, until, func(t: float) -> void:
		var p := minf(t / flies, 1.0)
		node.global_transform = Transform3D(Basis(axis, (1.0 - p) * 11.0) * turned * (_left(t, flies + LUMP_LIES) if on_road else 1.0), from.lerp(to, p) + Vector3.UP * high * 4.0 * p * (1.0 - p))
		trail.emitting = p < 1.0, block)
	if not on_road:
		return
	# Its shadow says where it will come down.
	var shadow := _mesh(_shadow, null, false)
	_move(shadow, at, at + flies, func(t: float) -> void: shadow.global_transform = frame * Transform3D(Basis.from_scale(Vector3.ONE * size * lerpf(0.4, 1.9, t / flies)), Vector3(x, 0.14, 0.0)))
	var there := frame * Vector3(x, 1.0, 0.0)
	var puff := HazardLooks.cloud(vent.dust, 14, 1.3, 5.5, true)
	puff.initial_velocity_min = 4.0
	puff.initial_velocity_max = 14.0
	_bits_at(at + flies, puff, there)
	_bits_at(at + flies, _chips(vent.hot, 24, 26.0), there)
	_thump(at + flies, 0.35, there)


## A few bolts along one stretch.
func _plan_lightning(at: float, s: float) -> void:
	for i in _luck.randi_range(2, 5):
		at += _luck.randf_range(3.0, 9.0)
		var there := s
		for attempt in 8:
			there = s + _luck.randf_range(-160.0, 160.0) * _size_of("lightning", s)
			if not _under_arch(there, 25.0, 25.0) and not _lap.piece_at(there).get("tunnel", false):
				break
		_strike(at, there, _luck.randf_range(-24.0, 24.0))


## The road crackles before it is hit, right where that will be.
func _strike(at: float, s: float, x: float) -> void:
	var spot := _lap.frame_at(s) * Transform3D(Basis(), Vector3(x, 0.0, 0.0))
	var number := _luck.randi() % 1000
	var glow := ShipWreck._glow(Color(0.72, 0.88, 1.0))
	(glow as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 3:
		var arcs := _mesh(HazardLooks.arcs(6.5, number + i), glow, false)
		_move(arcs, at - CRACKLES, at, func(t: float) -> void:
			# Another one every moment, and more of them the nearer it is.
			var tick := int(t * 17.0)
			var on := tick % 3 == i and fposmod(sin(tick * 12.9 + number) * 43758.5, 1.0) < 0.45 + 0.55 * t / CRACKLES
			arcs.global_transform = spot * Transform3D(Basis(Vector3.UP, tick * 2.1), Vector3.ZERO).scaled_local(Vector3.ONE * (lerpf(0.6, 1.0, t / CRACKLES) if on else 0.001)))
	var sparks := HazardLooks.bits(Color(0.75, 0.9, 1.0), 70, 0.45, Vector3.ONE * 0.28, 6.0, 24.0, false)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 4.0
	_bits_at(at - CRACKLES, sparks, spot * Vector3(0.0, 0.8, 0.0), CRACKLES)
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.85, 1.0)
	light.omni_range = 70.0
	_made.add_child(light)
	light.global_position = spot * Vector3(0.0, 9.0, 0.0)
	_move(light, at - CRACKLES, at + 0.5, func(t: float) -> void:
		light.light_energy = 1.5 + 1.5 * sin(t * 60.0) if t < CRACKLES else 26.0 * (0.5 - t + CRACKLES))
	for wide: float in [1.0, 3.6]:
		var paint := ShipWreck._glow(Color(1.0, 1.0, 1.0, 1.0) if wide == 1.0 else Color(0.45, 0.68, 1.0, 0.3))
		(paint as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		var bolt := _mesh(HazardLooks.bolt(wide, number), paint, false)
		bolt.position = spot.origin
		_move(bolt, at, at + 0.5, func(t: float) -> void:
			# It flares up twice.
			(paint as StandardMaterial3D).albedo_color.a = (1.0 if wide == 1.0 else 0.3) * (1.0 if t < 0.1 else 0.25 if t < 0.16 else 1.0 if t < 0.26 else (0.5 - t) / 0.24))
	var mark := _mesh(_scorch, null, false)
	_move(mark, at, INF, func(_t: float) -> void: mark.global_transform = spot * Transform3D(Basis(Vector3.UP, number).scaled(Vector3(7.5, 1.0, 7.5)), Vector3.UP * 0.13))
	_block("lightning", s, x, 7.0, 7.0, 400.0, at, at + 0.12, null)
	var smoke := HazardLooks.cloud(Color("8a8c92"), 16, 2.6, 4.0)
	smoke.direction = Vector3.UP
	smoke.spread = 25.0
	_bits_at(at, smoke, spot.origin, 6.0)
	_bits_at(at, _chips(Color(0.8, 0.92, 1.0), 40, 34.0), spot.origin)
	_thump(at, 0.7, spot.origin)


## Gusts across one stretch, all from the same side.
func _plan_wind(at: float, s: float) -> void:
	# It blows from the side it was placed on.
	var side := _side_of("wind", s)
	var long := _size_of("wind", s) * _lap.big
	var kind := _scenery.kind_at(s)
	var air: Array[CPUParticles3D] = []
	for step in range(-220, 221, 44 if _lap.big > 1.5 else 88):
		air.append_array(_air(_lap.frame_at(s + step * long), side, kind))
	for i in _luck.randi_range(3, 7):
		_gusts.append({"at": at, "s": s, "from": s - GUST_LONG * long, "to": s + GUST_LONG * long, "way": side * _luck.randf_range(0.6, 1.0)})
		_at(at - 0.7, func() -> void:
			for bits in air:
				bits.emitting = true)
		_at(at + GUST_LASTS - 0.8, func() -> void:
			for bits in air:
				bits.emitting = false)
		at += GUST_LASTS + _luck.randf_range(2.0, 7.0)


## What the wind carries over the road: dust, snow, spray or leaves.
func _air(frame: Transform3D, way: float, kind: String) -> Array[CPUParticles3D]:
	var dust := HazardLooks.dust_of(kind)
	var leaves := {"canopy": Color("6fbf5c"), "forest": Color("d08a34"), "gorge": Color("35b48e"), "canopy_floor": Color("4aa86a")}
	# Drawn out low over the road, and thin enough to see through.
	var wisps := HazardLooks.bits(dust, 34, 1.5, Vector3.ONE, 46.0, 66.0, false)
	wisps.mesh = HazardLooks.wisp(Color(dust.lightened(0.25), 0.34))
	wisps.gravity = Vector3.ZERO
	var fades := Curve.new()
	fades.add_point(Vector2(0.0, 0.0))
	fades.add_point(Vector2(0.2, 1.0))
	fades.add_point(Vector2(0.75, 1.0))
	fades.add_point(Vector2(1.0, 0.0))
	wisps.scale_amount_curve = fades
	var bits := HazardLooks.bits(leaves.get(kind, dust.lightened(0.3)), 60, 1.2, Vector3(0.7, 0.08, 0.5) if leaves.has(kind) else Vector3(0.13, 1.5, 0.13), 58.0, 84.0, false)
	bits.gravity = Vector3.DOWN * 4.0
	for some: CPUParticles3D in [wisps, bits]:
		some.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
		some.direction = Vector3.RIGHT * way
		some.spread = 5.0
		some.damping_min = 0.0
		some.damping_max = 6.0
		some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		some.emission_box_extents = Vector3(6.0, 2.6, 44.0)
		_made.add_child(some)
		some.global_transform = frame * Transform3D(Basis(), Vector3(-way * 38.0, 4.0, 0.0))
	return [wisps, bits]


## The load of a crane comes down too far. Mostly it is pulled up again. Once in a while the
## rope breaks, and it goes right through the road.
func _plan_crane(at: float, s: float) -> void:
	var crane: Dictionary = _stands.crane[s]
	var lasts := _luck.randf_range(13.0, 22.0)
	crane.low = at
	if _luck.randf() < 0.1 and not _hole and _can_break(s):
		# It hangs over the side it falls on by then.
		var side := _side()
		var snaps := at + 5.0
		crane.high = INF
		crane.snaps = snaps
		crane.over = side * (HOLE.x + HOLE.y) * 0.5
		_bits_at(snaps - 2.6, _sparks(40), crane.node.global_transform * Vector3(crane.over, CRANE_TALL - 3.0, 0.0), 2.8)
		_break_road(snaps + 1.05, s, side, 0.12)
		return
	crane.high = at + lasts
	crane.phase = _luck.randf_range(0.0, TAU)
	crane.block = _block("crane", s, 0.0, LOAD.x * 0.5, crane.long, LOAD.y + 2.0, at + 2.0, crane.high, null, _load_x.bind(crane))
	_light_lamps(s, at - SIGN, [crane.block])


## One half of a door slides shut and stays there for a while.
func _plan_door(at: float, s: float) -> void:
	var door: Dictionary = _stands.door[s]
	var side := 0 if _luck.randf() < 0.5 else 1
	if _own.has(["door", s]):
		side = 0 if _own[["door", s]].side < 0.0 else 1
	var inner := _luck.randf_range(-3.0, 7.0)
	door.merge({"shut": at, "open": at + _luck.randf_range(12.0, 24.0), "side": side, "inner": inner}, true)
	var out := -1.0 if side == 0 else 1.0
	door.block = _block("door", s, out * (inner + Track.ROAD_HALF_WIDTH) * 0.5, (Track.ROAD_HALF_WIDTH - inner) * 0.5, 2.0, 40.0, at + SHUTS * 0.85, door.open, null)
	_light_lamps(s, at - SIGN, [door.block], out)
	for when: float in [at, door.open]:
		_bits_at(when, _sparks(46), door.node.global_transform * Vector3(out * 26.0, 0.4, 0.0), 1.3)


func _sparks(amount: int) -> CPUParticles3D:
	var sparks := HazardLooks.bits(Color(1.0, 0.72, 0.25), amount, 0.8, Vector3(0.14, 0.7, 0.14), 6.0, 24.0, false)
	sparks.gravity = Vector3.DOWN * 40.0
	sparks.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	return sparks


## Cargo that got loose drifts over the road, held up by what holds the ships, and leaves.
func _plan_drift(at: float, s: float) -> void:
	var side := _side_of("drift", s)
	var size := _size_of("drift", s)
	var lasts := _luck.randf_range(13.0, 20.0)
	var from := side * _luck.randf_range(14.0, 22.0)
	var to := -side * _luck.randf_range(0.0, 20.0)
	var model: String = ["station/cargo_net", "station/fuel_cluster"][_luck.randi() % 2]
	var node := _mesh(Scenery._models_of("station")[model.get_slice("/", 1)], _scenery.material)
	var frame := _lap.frame_at(s)
	var turn := _luck.randf_range(0.25, 0.5) * side
	for up: float in [-1.0, 1.0]:
		var lamp := HazardLooks.start()
		HazardLooks.box(lamp, Transform3D(Basis(), Vector3(0.0, up * 15.4, 0.0)), Vector3(3.4, 3.0, 3.4), Color.WHITE)
		node.add_child(_mesh(lamp.commit(), _amber, false))
	var comes := 6.0
	var block := _block("drift", s, from, 4.6 * size, 4.4 * size, 15.0 * maxf(size, 1.0), at, at + lasts, node, func(clock: float) -> float: return lerpf(from, to, clampf((clock - at) / lasts, 0.0, 1.0)))
	_move(node, at - comes, at + lasts + comes, func(t: float) -> void:
		var p := clampf(1.0 - t / comes, 0.0, 1.0)
		var after := maxf(t - comes - lasts, 0.0) / comes
		var spot := Vector3(block.where.call(at - comes + t), 8.0 * size, 0.0)
		spot += Vector3(side * 80.0 * p * p, 58.0 * (1.0 - (1.0 - p) * (1.0 - p)), -14.0 * p)
		spot += Vector3(-side * 60.0, 62.0, 20.0) * after * after
		node.global_transform = frame * Transform3D(Basis.from_euler(Vector3(0.2 * sin(t * 0.7), t * turn, 0.22 * sin(t * 0.9 + 1.0))).scaled(Vector3.ONE * 0.45 * size), spot), block)
	_light_lamps(s, at - SIGN, [block])


## Part of the road gives way, and stays gone.
func _plan_hole(at: float, s: float) -> void:
	_break_road(at, s, _side_of("hole", s))


## Its cracks show this many seconds before.
func _break_road(at: float, s: float, side: float, cracks := CRACKS) -> void:
	var walled := _track._wall(s, int(side)) == Track.Wall.FULL
	var half := Vector2((HOLE.y - HOLE.x) * 0.5, HOLE_LONG * _size_of("hole", s))
	var middle := Vector2(side * (HOLE.x + HOLE.y) * 0.5, s)
	var rim := PackedVector2Array()
	for i in 16:
		# Round a box with its corners off, in and out a little.
		var way := Vector2.from_angle(TAU * (i + _luck.randf_range(-0.2, 0.2)) / 16.0)
		var out := 1.0 / pow(pow(absf(way.x), 5.0) + pow(absf(way.y), 5.0), 0.2)
		var p := middle + way * out * half * _luck.randf_range(0.86, 1.0)
		var most := Track.ROAD_HALF_WIDTH - 0.5 if walled else Track.ROAD_HALF_WIDTH + 1.0
		p.x = clampf(p.x, -most, most) if absf(p.x) < most or walled else side * most
		rim.append(p)
	var rect := Rect2(middle, Vector2.ZERO)
	for p in rim:
		rect = rect.expand(p)
	var frame := _lap.frame_at(s)
	var centre := frame * Vector3(middle.x, 0.0, 0.0)
	var thick := 2.0 if _track._is_slab(s) else 1.5
	var look := RandomNumberGenerator.new()
	look.seed = _luck.randi()
	var edge := _mesh(HazardLooks.broken_edge(rim, func(p: Vector2, high: float) -> Vector3: return _lap.point(p.y, p.x, high) - centre, thick, look), _scenery.material)
	_move(edge, at, INF, func(_t: float) -> void: edge.global_position = centre)
	var block := _block("hole", s, middle.x, half.x - 1.5, half.y - 3.0, 2.0, at, INF, null)
	block.rim = Geometry2D.offset_polygon(rim, -1.0)[0]
	_hole = {"at": at, "cracks": cracks}
	_surface.set_shader_parameter("rim", rim)
	_torn_shell.set_shader_parameter("rim", rim)
	for paint: ShaderMaterial in [_surface, _torn_shell]:
		paint.set_shader_parameter("hole", Vector4(rect.position.x, rect.end.x, rect.position.y, rect.end.y))
	for shell in _shells:
		shell.set_surface_override_material(0, _torn_shell)
	_light_lamps(s, at - CRACKS, [block], side)
	# What was there falls away in slabs.
	var slabs := HazardLooks.slabs(look)
	for i in 12:
		var spot := middle + Vector2(((i % 3) - 1.0) * half.x * 0.6, (i / 3 - 1.5) * half.y * 0.46)
		var piece := _mesh(slabs[i % slabs.size()], _scenery.material)
		var start := _lap.frame_at(spot.y) * Transform3D(Basis(Vector3.UP, look.randf_range(-0.25, 0.25)), Vector3(spot.x, -0.75, 0.0))
		var spin := Vector3(look.randf_range(-2.0, 2.0), look.randf_range(-0.6, 0.6), look.randf_range(-2.0, 2.0))
		var waits := look.randf_range(0.0, 0.45)
		_move(piece, at, at + 3.2, func(t: float) -> void:
			t = maxf(t - waits, 0.0)
			piece.global_transform = Transform3D(start.basis * Basis.from_euler(spin * t), start.origin - start.basis.y * 26.0 * t * t))
	var dust := HazardLooks.dust_of(_scenery.kind_at(s))
	for i in 4:
		var there := _lap.point(s + (i - 1.5) * 11.0, middle.x + (i % 2 - 0.5) * 12.0, 0.6)
		var small := HazardLooks.cloud(Color("8c8f98"), 10, 1.2, 3.4)
		small.direction = Vector3.UP
		small.spread = 40.0
		_bits_at(at - cracks + minf(i * 0.3, cracks), small, there, cracks)
		var big := HazardLooks.cloud(Color("8c8f98").lerp(dust, 0.4), 16, 3.4, 11.0, true)
		big.initial_velocity_min = 6.0
		big.initial_velocity_max = 20.0
		big.damping_min = 5.0
		big.damping_max = 10.0
		_bits_at(at, big, there)
	_bits_at(at, _chips(Color("5a6070"), 60, 38.0), centre)
	# It goes on smoking a little, and torn cables spark on its near and far edge.
	var dark_sky := _scenery.kind_at(s) in ["station", "moon", "asteroid", "asteroid_pit"]
	var haze := HazardLooks.cloud(Color("a4a9b6") if dark_sky else Color("4c4f58"), 30, 4.5, 6.5)
	haze.emission_box_extents = Vector3(half.x * 0.7, 1.0, 2.0)
	haze.direction = Vector3.UP
	haze.spread = 9.0
	haze.initial_velocity_min = 6.0
	haze.initial_velocity_max = 11.0
	haze.damping_min = 0.0
	haze.damping_max = 1.0
	_bits_at(at + 0.5, haze, _lap.point(s + half.y * 0.8, middle.x, -2.0), 3600.0)
	for i: int in [2, 5, 11, 14]:
		_bits_at(at, _sparks(22), _lap.point(rim[i].y, rim[i].x, 0.6), 3600.0)
	_thump(at, 1.0, centre)
	for wreck in _wrecks:
		if absf(wreck.s - s) < half.y + 10.0:
			_remove(wreck)


func _mend_road() -> void:
	_hole = {}
	if _surface:
		_surface.set_shader_parameter("hole", Vector4.ZERO)
		_surface.set_shader_parameter("gone", false)
		_surface.set_shader_parameter("cracks", 0.0)
	_torn_shell.set_shader_parameter("gone", false)
	for shell in _shells:
		if is_instance_valid(shell):
			shell.set_surface_override_material(0, null)


func _show_hole(clock: float) -> void:
	var gone: bool = clock >= _hole.at
	_surface.set_shader_parameter("cracks", smoothstep(-_hole.cracks, -0.12 * _hole.cracks, clock - _hole.at))
	_surface.set_shader_parameter("hot", 1.0 if not gone else 0.55 + 0.45 * exp(-(clock - _hole.at) * 0.2) + 0.08 * sin(clock * 9.0) * sin(clock * 23.0))
	_surface.set_shader_parameter("gone", gone)
	_torn_shell.set_shader_parameter("gone", gone)


## Where a ship can come back onto the road: past the hole, if that is where it would be.
func beside_holes(s: float) -> float:
	for block in blocks:
		var ahead := wrapf(block.s - s, -_lap.length * 0.5, _lap.length * 0.5)
		var long: float = block.long + 3.0
		if block.kind == "hole" and ahead > -long and ahead < long * 4.0:
			return fposmod(block.s + long + 10.0, _lap.length)
	return s


## What is left of a ship that blew up slides on and lies on the road for a while. Whoever
## flew it says where.
func leave_wreck(ship: Ship) -> void:
	if ship.remote or ship.fell or ship.layout != _lap or _lap.in_pipe(ship.s):
		return
	var s := fposmod(ship.s + randf_range(40.0, 110.0) * _lap.big, _lap.length)
	if not _in_sight(s, true) or _lap.open_at(s) or blocks.any(func(block: Dictionary) -> bool: return block.kind == "hole" and absf(block.s - s) < block.long + 13.0):
		return
	var spot := Vector3(s, clampf(ship.x + randf_range(-7.0, 7.0), -24.0, 24.0), randf_range(-PI, PI))
	wreck_left.emit(ship, spot, racers.clock)
	put_wreck(ship, spot, racers.clock)


## `spot` is how far along the lap, how far to the side, and how far turned it lies, and
## `at` when the ship blew up.
func put_wreck(ship: Ship, spot: Vector3, at: float) -> void:
	var hull := ship.parts.filter(func(part: Dictionary) -> bool: return part.kind == "hull")
	hull = hull.slice(0, maxi(2, hull.size() - 1))
	if hull.is_empty() or _wrecks.any(func(other: Dictionary) -> bool: return other.ship == ship):
		return
	_wrecks.append(_lay_wreck(ship, hull, spot, at))
	if not _is_shown:
		_left_wrecks.append([at, spot, Vector2(ship.s, ship.x), ship.look.duplicate() if ship.look else ShipBuild.load_choice()])
	# The oldest go, and those are the same everywhere, whoever heard of which first.
	_wrecks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	while _wrecks.size() > MOST_WRECKS:
		_remove(_wrecks.pop_front())


## What lies there and what is broken, for somebody who comes later.
func wrecks() -> Array[Dictionary]:
	return _wrecks.filter(func(wreck: Dictionary) -> bool: return not wreck.gone)


func broken_so_far() -> Array:
	return _broken.keys()


func _lay_wreck(ship: Ship, hull: Array, spot: Vector3, at: float) -> Dictionary:
	var node := Node3D.new()
	var middle := Vector3.ZERO
	for part: Dictionary in hull:
		middle += part.centre / hull.size()
	var reach := 2.0
	for part: Dictionary in hull:
		var piece := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		for surface: Dictionary in part.surfaces:
			if surface.points.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = surface.points
			arrays[Mesh.ARRAY_NORMAL] = surface.normals
			arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, ship.body().get_active_material(0) if mesh.get_surface_count() == 1 else ShipWreck._hot_metal())
		piece.mesh = mesh
		piece.position = part.centre - middle
		node.add_child(piece)
		reach = maxf(reach, (part.centre - middle).length() + part.size.length() * 0.35)
	var fire: Dictionary = _fires.filter(func(one: Dictionary) -> bool: return one.block == null or one.block.gone)[0]
	fire.node.visible = true
	fire.bits.visible = false
	fire.flames.visible = true
	fire.smoke.emitting = true
	fire.sparks.emitting = true
	var block := _block("wreck", spot.x, spot.y, minf(reach, 4.0), minf(reach, 4.5), 4.0, at + WRECK_SLIDES, at + WRECK_LIES, node)
	block.merge({"ship": ship, "spot": spot, "at": at, "fire": fire})
	fire.block = block
	# From where it blew up, slower and slower, and round once.
	var from := Vector2(minf(fposmod(spot.x - ship.s, _lap.length), 150.0 * _lap.big), ship.x)
	_move(node, at, at + WRECK_LIES, func(t: float) -> void:
		var left := 1.0 - minf(t / WRECK_SLIDES, 1.0)
		left *= left
		var lies := _lap.frame_at(spot.x - from.x * left) * Transform3D(Basis(), Vector3(lerpf(spot.y, from.y, left), 0.0, 0.0))
		node.global_transform = lies * Transform3D((Basis(Vector3.UP, spot.z + left * TAU) * Basis(Vector3.BACK, 0.35)).scaled(Vector3.ONE * _left(t, WRECK_LIES)), Vector3.UP * 1.1)
		fire.node.global_transform = lies
		fire.sparks.initial_velocity_max = 26.0 if left > 0.0 else 11.0
		fire.bits.visible = left == 0.0, block)
	_light_lamps(spot.x, at, [block], signf(spot.y) if absf(spot.y) > 6.0 else 0.0)
	return block


## What burns round a wreck, and what came off it.
func _make_fire(number: int) -> Dictionary:
	var node := Node3D.new()
	node.visible = false
	_made.add_child(node)
	var smoke := HazardLooks.cloud(Color("34353b"), 34, 3.4, 3.6)
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.initial_velocity_min = 5.0
	smoke.initial_velocity_max = 9.0
	smoke.damping_min = 0.0
	smoke.damping_max = 1.0
	smoke.position.y = 1.6
	node.add_child(smoke)
	var sparks := _sparks(26)
	sparks.position.y = 0.6
	node.add_child(sparks)
	var flames := HazardLooks.steam(9, 1.5, 5.0, 0.8, {"young": Color(1.0, 0.72, 0.25), "old": Color(1.0, 0.2, 0.04), "strength": 0.85, "grow": 0.3, "shine": 2.6})
	flames.position.y = 1.2
	node.add_child(flames)
	var bits := Node3D.new()
	node.add_child(bits)
	var mark := _mesh(_scorch, null, false)
	mark.transform = Transform3D(Basis.from_scale(Vector3(6.5, 1.0, 6.5)), Vector3.UP * 0.13)
	bits.add_child(mark)
	var made := RandomNumberGenerator.new()
	made.seed = number
	for i in 6:
		var size := made.randf_range(0.5, 1.2)
		var piece := _mesh(_plates[i % 3], _scenery.material)
		var way := Vector2.from_angle(TAU * i / 6.0 + made.randf_range(-0.4, 0.4)) * made.randf_range(3.6, 7.0)
		piece.transform = Transform3D(Basis.from_euler(Vector3(made.randf_range(-0.3, 0.3), made.randf_range(-PI, PI), made.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * size), Vector3(way.x, size * 0.3, way.y))
		bits.add_child(piece)
	return {"node": node, "smoke": smoke, "sparks": sparks, "flames": flames, "bits": bits, "block": null}


# --- What there is to run into ---

## Something on the road from one second of the race until another: `x` across it, and half
## as `wide` and half as `long` as it is. If it moves, `where` tells its x at a time.
func _block(kind: String, s: float, x: float, wide: float, long: float, high: float, from: float, until: float, node: Node3D, where := Callable()) -> Dictionary:
	# Named by where and when it is, as that is the same on every computer in a race.
	var block := {"id": "%s %.1f %.1f %.1f" % [kind, s, x, from], "kind": kind, "s": fposmod(s, _lap.length), "x": x, "wide": wide, "long": long, "high": high,
		"from": from, "until": until, "node": node, "gone": false, "where": where}
	blocks.append(block)
	return block


func running() -> bool:
	return racers != null and racers.running


func _physics_process(delta: float) -> void:
	_sway(racers.clock if racers else 0.0)
	if not running():
		return
	var clock := racers.clock
	while not _later.is_empty() and clock >= _later[0][0]:
		var next: Array = _later.pop_front()
		# Whoever comes late only finds what is left of it.
		if clock - next[0] < TOO_LATE:
			next[1].call()
	for i in range(_moving.size() - 1, -1, -1):
		_go(i, clock)
	for crane: Dictionary in _stands.get("crane", {}).values():
		_swing(crane, clock)
	for door: Dictionary in _stands.get("door", {}).values():
		_slide(door, clock)
	for vent: Dictionary in _stands.get("throw", {}).values():
		vent.plume.emitting = vent.wakes.any(func(when: Vector2) -> bool: return clock > when.x and clock < when.y)
	if _hole and clock > _hole.at - _hole.cracks:
		_show_hole(clock)
	_amber.emission_energy_multiplier = 4.5 if fmod(clock, 0.7) < 0.4 else 0.25
	for lamp in _lamps:
		lamp.node.visible = clock >= lamp.from and lamp.blocks.any(func(block: Dictionary) -> bool: return not block.gone and clock < block.until)
	for i in range(blocks.size() - 1, -1, -1):
		if blocks[i].gone or clock > blocks[i].until:
			_remove(blocks[i])
			blocks.remove_at(i)
		elif blocks[i].where.is_valid():
			blocks[i].x = blocks[i].where.call(clock)
	for ship in racers.order:
		if ship.remote or not ship.alive or ship.finished or ship.held or ship.layout != _lap:
			continue
		_push(ship, clock, delta)
		var s := ship.lap_s()
		for block in blocks:
			if clock >= block.from and not block.gone and _touches(ship, s, block):
				_hit(ship, block)


## Shows and moves one of the things that move, or takes it off the list once it is over.
func _go(i: int, clock: float) -> void:
	var one := _moving[i]
	if not is_instance_valid(one.node) or one.node.is_queued_for_deletion() or one.block and one.block.gone:
		_moving.remove_at(i)
		return
	if clock >= one.until:
		one.node.queue_free()
		_moving.remove_at(i)
	elif clock >= one.from:
		one.how.call(clock - one.from)
		if not one.node.visible:
			one.node.visible = true
			one.node.reset_physics_interpolation()
		if one.until == INF:
			# It only lies there from now on.
			_moving.remove_at(i)


func _touches(ship: Ship, s: float, block: Dictionary) -> bool:
	var along := wrapf(s - block.s, -_lap.length * 0.5, _lap.length * 0.5)
	if block.kind == "hole":
		return absf(along) < block.long + 3.0 and Geometry2D.is_point_in_polygon(Vector2(ship.x, block.s + along), block.rim)
	if block.node and not block.where.is_valid() and racers.clock > block.until - CRUMB:
		return false
	return absf(along) < block.long + ship.long * 0.4 and absf(ship.x - block.x) < block.wide + ship.half_wide


func _hit(ship: Ship, block: Dictionary) -> void:
	if block.kind == "hole":
		if not ship.airborne:
			ship.drop_through()
		return
	if ship.airborne and ship.lift > block.high:
		return
	var way := signf(ship.x - block.x)
	if way == 0.0:
		way = 1.0
	ship.hit_thing(way, HARD[block.kind], SLOWS[block.kind])
	if block.kind != "lightning":
		break_up(block.id)
		broken.emit(ship, block.id)


## Whoever runs into something clears the road for the rest: a rock bursts, a door gives
## way, and a crane pulls its load up.
func break_up(id: String) -> void:
	if not _broken.has(id) and not _is_shown:
		_breaks.append([racers.clock, id])
	_broken[id] = true
	for block in blocks:
		if block.id == id and not block.gone:
			block.gone = true
			for crane: Dictionary in _stands.get("crane", {}).values():
				if is_same(crane.block, block):
					crane.high = racers.clock
			for door: Dictionary in _stands.get("door", {}).values():
				if is_same(door.block, block):
					door.open = racers.clock
			_remove(block)
			# Whoever comes later finds it broken already.
			if racers.clock > block.until or not running():
				return
			var at := _lap.frame_at(block.s) * Vector3(block.x, 1.5, 0.0)
			var dust := HazardLooks.dust_of(_scenery.kind_at(block.s))
			var bits := HazardLooks.bits(dust.darkened(0.4) if block.kind in ["slide", "throw"] else Color("9aa0ac"), 46, 1.1, Vector3(1.4, 0.9, 1.1), 18.0, 58.0, true)
			bits.gravity = Vector3.DOWN * 30.0
			_made.add_child(bits)
			bits.global_position = at
			bits.finished.connect(bits.queue_free)
			bits.restart()
			_puff(at, 0.6)


func _remove(block: Dictionary) -> void:
	block.gone = true
	if block.has("fire"):
		block.fire.smoke.emitting = false
		block.fire.sparks.emitting = false
		block.fire.flames.visible = false
		block.fire.bits.visible = false
	if is_instance_valid(block.node) and not block.node.is_queued_for_deletion():
		block.node.queue_free()


func _push(ship: Ship, clock: float, delta: float) -> void:
	if _gusts.is_empty() or ship.airborne or _lap.piece_at(ship.s).get("tunnel", false):
		return
	var s := ship.lap_s()
	for gust in _gusts:
		if clock > gust.at and clock < gust.at + GUST_LASTS and s > gust.from and s < gust.to:
			# It lets go near the wall or the edge, so that it alone never pushes anybody into it.
			var room := clampf((Ship.WALL_X - ship.x * signf(gust.way) - 1.0) / LEE, 0.0, 1.0)
			ship.x += gust.way * GUST * sin((clock - gust.at) / GUST_LASTS * PI) * room * delta


## What lies ahead of a racer who looks this many seconds ahead, as {id, gap, from, to}: how
## far ahead, and from where to where across the road.
func ahead_of(ship: Ship, speed: float, look: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if ship.layout != _lap:
		return found
	var s := ship.lap_s()
	for block in blocks:
		if block.gone or block.kind == "lightning":
			continue
		var gap: float = wrapf(block.s - s, -_lap.length * 0.5, _lap.length * 0.5)
		var there: float = gap / maxf(speed * Ship.RUSH * _lap.big, 20.0)
		if gap < -block.long - Ship.LENGTH or there * Ship.RUSH > look or racers.clock + there > block.until or racers.clock + there < block.from:
			continue
		var x: float = block.where.call(racers.clock + there) if block.where.is_valid() else block.x
		found.append({"id": block.id, "gap": maxf(gap - block.long, 0.0) / _lap.big, "from": x - block.wide, "to": x + block.wide})
	return found


# --- What stands there in every race ---

func _build_standing() -> void:
	for s: float in _places.get("crane", []):
		_stands.crane[s] = _build_crane(s, _stands.crane[s].side)
	for s: float in _places.get("door", []):
		_stands.get_or_add("door", {})[s] = _build_door(s)
	for s: float in _places.get("wind", []):
		_stands.get_or_add("wind", {})[s] = _build_socks(s)
	for s: float in _places.get("slide", []):
		var source: Dictionary = _stands.slide[s]
		_get_rocks(_scenery.kind_at(s), HazardLooks.ROCKS, "")
		if source.has("model"):
			var node := _mesh(Scenery._models_of(source.model.get_slice("/", 0))[source.model.get_slice("/", 1)], _scenery._paint_for(source.model.get_slice("/", 1)))
			add_child(node)
			node.global_transform = Transform3D(Basis(Vector3.UP, source.turned).scaled(Vector3.ONE * source.size), source.foot)
	for s: float in _places.get("throw", []):
		_get_rocks(_scenery.kind_at(s), HazardLooks.LUMPS, " lump")
		_build_vent(s, _stands["throw"][s])


func _get_rocks(kind: String, looks: Dictionary, more: String) -> void:
	if not _rocks.has(kind + more):
		var look: Array = looks.get(kind, looks.get("", HazardLooks.LUMPS.volcano))
		_rocks[kind + more] = [HazardLooks.rock(look, 1), HazardLooks.rock(look, 2), HazardLooks.rock(look, 3)]


## A tower crane beside the road, with a load on a rope.
func _build_crane(s: float, side: float) -> Dictionary:
	var kind := _scenery.kind_at(s)
	var crane := Node3D.new()
	add_child(crane)
	crane.global_transform = _scenery.across(s)
	var foot := crane.global_transform * Vector3(side * CRANE_OUT, 0.0, 0.0)
	var deep := maxf(foot.y - _scenery.ground_at(foot.x, foot.z), 4.0) + 2.0
	# High over a city it is built onto the road itself.
	var hung := deep > 75.0
	var paint := Color("d9921c") if kind != "wrecks" and kind != "wrecks_tide" else Color("b8582c")
	crane.add_child(_mesh(HazardLooks.crane(side * CRANE_OUT, 4.0 if hung else deep, CRANE_TALL, paint, Color("2f3440"), hung), _scenery.material))
	var trolley_mesh := HazardLooks.start()
	HazardLooks.box(trolley_mesh, Transform3D(Basis(), Vector3(0.0, -2.6, 0.0)), Vector3(5.0, 1.8, 4.6), Color("2f3440"))
	var trolley := _mesh(trolley_mesh.commit(), _scenery.material)
	crane.add_child(trolley)
	var rope_mesh := HazardLooks.start()
	for x: float in [-0.5, 0.5]:
		HazardLooks.box(rope_mesh, Transform3D(Basis(), Vector3(x, 0.0, 0.0)), Vector3(0.22, 1.0, 0.22), Color("1c1e24"))
	var rope := _mesh(rope_mesh.commit(), _scenery.material)
	crane.add_child(rope)
	var what: String = {"refinery": "pipes", "rigs": "pipes", "rigs_ice": "pipes", "wrecks": "plate", "wrecks_tide": "plate"}.get(kind, "box")
	var color: Color = [Color("b5482f"), Color("2f7f8c"), Color("4a6b3a")][absi(hash(s)) % 3] if what == "box" else Color("8a6a54") if what == "pipes" else Color("5a7da0")
	var load := _mesh(HazardLooks.load_of(what, LOAD, color), _scenery.material)
	crane.add_child(load)
	var lamps := HazardLooks.start()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			HazardLooks.box(lamps, Transform3D(Basis(), Vector3(x * LOAD.x * 0.5, 0.6, z * LOAD.z * 0.5) if what != "plate" else Vector3(x * 4.9, 0.9, z * 1.4)), Vector3(1.3, 1.3, 1.3), Color.WHITE)
	var lamp := _mesh(lamps.commit(), _amber, false)
	load.add_child(lamp)
	return {"s": s, "side": side, "node": crane, "trolley": trolley, "rope": rope, "load": load, "lamp": lamp, "low": INF, "high": INF, "snaps": INF, "over": 0.0, "phase": 0.0, "block": null, "long": 2.0 if what == "plate" else LOAD.z * 0.5}


## How far down a crane has let its load, 0 to 1.
static func _lowered(crane: Dictionary, clock: float) -> float:
	return smoothstep(0.0, 2.4, clock - crane.low) * (1.0 - smoothstep(0.0, 2.4, clock - crane.high)) if clock >= crane.low else 0.0


## Where across the road a crane's load is. It waits beside the road.
static func _load_x(clock: float, crane: Dictionary) -> float:
	var waits: float = crane.side * 25.0 + sin(clock * 0.7) * 1.0
	if crane.snaps < INF:
		return lerpf(waits, crane.over, smoothstep(0.0, 3.0, clock - crane.low))
	return lerpf(waits, sin(clock * TAU / 8.5 + crane.phase) * SWINGS, _lowered(crane, clock))


func _swing(crane: Dictionary, clock: float) -> void:
	var low := _lowered(crane, clock)
	var x := _load_x(clock, crane)
	var high := lerpf(LOAD_UP, 1.2, low)
	var tips := cos(clock * TAU / 8.5 + crane.phase) * 0.09 * low
	var falls := 0.0
	if crane.snaps < INF:
		# Up there it jerks, and then the rope gives.
		falls = maxf(clock - crane.snaps, 0.0)
		var jerks := smoothstep(-2.6, -2.0, clock - crane.snaps) if not falls else 0.0
		high = LOAD_UP - 30.0 * falls * falls + jerks * sin(clock * 31.0) * 0.5
		tips = jerks * sin(clock * 13.0) * 0.12 + falls * 0.35
	var load: MeshInstance3D = crane.load
	load.visible = falls < 2.2
	load.position = Vector3(x, high, 0.0)
	load.rotation.z = tips
	crane.lamp.visible = clock >= crane.low and clock < crane.high
	var top := Vector3(x * 0.85 if not falls else crane.over * 0.85, CRANE_TALL - 3.4, 0.0)
	crane.trolley.position = Vector3(top.x, CRANE_TALL, 0.0)
	var end := load.transform * Vector3(0.0, LOAD.y + 7.6, 0.0) if not falls else top + Vector3(sin(clock * 5.0) * 2.0 * exp(-falls), -9.0, 0.0)
	crane.rope.transform = Transform3D(Basis(Vector3.BACK, atan2(end.x - top.x, top.y - end.y)) * Basis.from_scale(Vector3(1.0, top.distance_to(end), 1.0)), (top + end) * 0.5)


## A sliding door in a tunnel, open for now.
func _build_door(s: float) -> Dictionary:
	var door := Node3D.new()
	add_child(door)
	door.global_transform = _lap.frame_at(s)
	var big := _lap.big_at(s)
	var paint := Color("c98a1e")
	var dark := Color("363c4a")
	var line := PackedVector2Array()
	if big:
		for point: Vector2 in BigTunnel.INSIDE[BigTunnel.skin_at(_lap, s)[0]]:
			line.append(point)
		door.add_child(_mesh(HazardLooks.door_frame(line, DOORWAY, 6.0, paint, dark), _scenery.material))
	else:
		line = PackedVector2Array(Track.TUNNEL_ROOF)
		door.add_child(_mesh(HazardLooks.door_ring(line, 5.0, paint), _scenery.material))
	var planks: Array[Node3D] = []
	var tall := DOORWAY.y if big else 11.7
	for i in ceili((Track.ROAD_HALF_WIDTH + 3.0) / PLANK) + 1:
		var node := _mesh(HazardLooks.plank(PLANK, tall, i, dark, i == 0), _scenery.material)
		node.visible = false
		door.add_child(node)
		planks.append(node)
	return {"s": s, "node": door, "big": big, "line": line, "tall": tall, "planks": planks, "shut": INF, "open": INF, "side": 0, "inner": 0.0, "block": null}


func _slide(door: Dictionary, clock: float) -> void:
	var shut := 0.0
	if clock >= door.shut:
		shut = smoothstep(0.0, SHUTS, clock - door.shut) * (1.0 - smoothstep(0.0, 1.4, clock - door.open))
	var out := -1.0 if door.side == 0 else 1.0
	var edge := lerpf(DOORWAY.x + 1.0, door.inner, shut)
	for i: int in door.planks.size():
		var plank: Node3D = door.planks[i]
		var x := edge + (i + 0.5) * PLANK
		# What has gone into the wall is not to be seen on the other side of it.
		plank.visible = shut > 0.0 and x < DOORWAY.x + 0.6
		var high: float = door.tall
		if not door.big:
			high = _height_in(door.line, out * minf(x, 29.6)) - 0.35
		plank.transform = Transform3D(Basis.from_scale(Vector3(out, high / door.tall, 1.0)), Vector3(out * x, 0.0, 0.0))


static func _height_in(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / (line[i + 1].x - line[i].x), 0.0, 1.0))
	return line[-1].y


## Wind socks on both walls, all along where it blows.
func _build_socks(s: float) -> Dictionary:
	var spots: Array[Transform3D] = []
	var long := GUST_LONG * _lap.big * _size_of("wind", s)
	var step := -long + SOCKS * 0.5
	var apart := _lap.length / int(_lap.length / Track.POST_SPACING)
	while step < long:
		# Halfway between two light posts.
		var at := fposmod(roundf((s + step) / apart) * apart, _lap.length)
		for side: float in [-1.0, 1.0]:
			if _lap.piece_at(at).get("tunnel", false) or _lap.gap_at(at) != Vector2.ZERO:
				continue
			# The poles are as high as what passes close overhead.
			if _scenery.overheads.any(func(over: Transform3D) -> bool: return over.origin.distance_to(_lap.point(at, 0.0, 0.0)) < Overheads.DEEP + 4.0):
				continue
			var wall := _track._wall(at, int(side))
			if wall == Track.Wall.FULL:
				spots.append(_lap.frame_at(at) * Transform3D(Basis(), Vector3(side * 36.2, 3.6, 0.0)))
			elif wall == Track.Wall.BANK:
				spots.append(_lap.frame_at(at) * Transform3D(Basis(), Vector3(side * 35.0, 3.0, 0.0)))
			elif _lap.open_at(at):
				spots.append(_lap.frame_at(at) * Transform3D(Basis(), Vector3(side * 30.4, -1.4, 0.0)))
		step += SOCKS
	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = HazardLooks.pole(9.0)
	poles.instance_count = spots.size()
	var socks := MultiMesh.new()
	socks.transform_format = MultiMesh.TRANSFORM_3D
	socks.mesh = HazardLooks.sock()
	socks.instance_count = spots.size()
	for i in spots.size():
		poles.set_instance_transform(i, spots[i])
		socks.set_instance_transform(i, spots[i])
	for multi: MultiMesh in [poles, socks]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _scenery.material
		add_child(node)
	return {"s": s, "spots": spots, "socks": socks}


## Wind socks hang down, and stand out across the road when it blows. They turn a moment
## before it does.
func _sway(clock: float) -> void:
	for place: Dictionary in _stands.get("wind", {}).values():
		var blows := 0.0
		for gust in _gusts:
			if gust.s == place.s:
				blows += gust.way * smoothstep(-1.8, -0.3, clock - gust.at) * (1.0 - smoothstep(GUST_LASTS - 0.5, GUST_LASTS + 1.6, clock - gust.at))
		for i: int in place.spots.size():
			var spot: Transform3D = place.spots[i]
			var strong := minf(absf(blows) * 1.5, 1.0)
			var flaps := (sin(clock * lerpf(2.0, 21.0, strong) + i * 1.7) * 0.6 + sin(clock * lerpf(1.3, 33.0, strong) + i) * 0.4) * lerpf(0.12, 0.09, strong)
			var hangs := lerpf(1.3, 0.04, strong) + flaps
			var turns := lerpf(sin(clock * 0.4 + i * 0.3) * 0.5 + 0.7, 0.0, strong) + flaps * 0.7
			var way := Basis(spot.basis.y, turns) * (spot.basis.x * (signf(blows) if blows else 1.0))
			var x := (way * cos(hangs) - spot.basis.y * sin(hangs)).normalized()
			var z := x.cross(spot.basis.y).normalized()
			place.socks.set_instance_transform(i, Transform3D(Basis(x, z.cross(x), z), spot * Vector3(0.0, 8.6, 0.0)))


## Where eruptions come from. It smokes a little in every race.
func _build_vent(s: float, vent: Dictionary) -> void:
	var kind := _scenery.kind_at(s)
	var cones := {
		"icemoon": [["41506c", "6f9cc4", "b4dcf2", "eef8ff"], "9fe4ff"], "swamp": [["2f2a1c", "43371f", "54472a", "665934"], "a4c83c"],
		"toxic": [["37351c", "4a4724", "5f5a2a", "747032"], "a6f02c"],
	}
	var colors := {
		"icemoon": [Color("eef8ff"), Color("c4e6f8"), Color("d8f0ff")], "reef": [Color("e8f4ec"), Color("8fb8b8"), Color("ffb06a")],
		"refinery": [Color("ffc65a"), Color("ff5a14"), Color("ffa62e")], "swamp": [Color("b8c47a"), Color("6a7444"), Color("9cb04c")],
		"toxic": [Color("c8f05a"), Color("7a9a2c"), Color("a6f02c")], "volcano": [Color("ff9a4a"), Color("463c42"), Color("ff7a1e")],
	}
	var look: Array = colors.get(kind, colors.volcano)
	vent.dust = HazardLooks.dust_of(kind) if kind != "refinery" else Color("4a4242")
	vent.hot = look[2]
	vent.wakes = []
	if vent.built:
		var body: MeshInstance3D
		if vent.has("model"):
			body = _mesh(Scenery._models_of(vent.model.get_slice("/", 0))[vent.model.get_slice("/", 1)], _scenery.material)
		elif kind == "refinery":
			body = _mesh(HazardLooks.well(vent.tall), _scenery.material)
		else:
			var cone: Array = cones.get(kind, [["2f2a2c", "40393b", "54494a", "6a5c5a"], "ff7a1e"])
			body = _mesh(HazardLooks.cone(vent.tall, vent.wide, cone[0], Color(cone[1] as String), absi(hash(s)) % 1000), _scenery.material)
		add_child(body)
		body.global_transform = Transform3D(Basis(Vector3.UP, vent.turned).scaled(Vector3.ONE * vent.size), vent.foot)
	var wide: float = vent.mouth_wide
	var burns := kind == "refinery"
	var idle := HazardLooks.steam(8, wide * (0.55 if burns else 0.7), 16.0 if burns else 34.0, 1.0 if burns else 6.0,
		{"young": look[0], "old": look[1], "strength": 0.85 if burns else 0.3, "shine": 2.6 if burns else 1.0, "grow": 0.3 if burns else 2.6})
	add_child(idle)
	idle.global_position = vent.mouth
	# More of it before it goes, and then all at once.
	var gray: Color = vent.dust if burns else look[1].lerp(vent.dust, 0.5)
	var plume := HazardLooks.cloud(gray, 60, 2.6, wide * 1.1)
	plume.direction = Vector3.UP
	plume.spread = 14.0
	plume.gravity = Vector3.DOWN * 4.0
	plume.initial_velocity_min = 16.0
	plume.initial_velocity_max = 30.0
	plume.emission_box_extents = Vector3(wide * 0.4, 0.5, wide * 0.4)
	var burst := HazardLooks.cloud(gray, 60, 3.2, wide * 1.6, true)
	burst.direction = Vector3.UP
	burst.spread = 20.0
	burst.initial_velocity_min = 14.0
	burst.initial_velocity_max = 62.0
	burst.damping_min = 8.0
	burst.damping_max = 22.0
	var hot := HazardLooks.bits(vent.hot, 90, 2.3, Vector3(1.3, 1.0, 1.1), 26.0, 66.0, true)
	hot.direction = Vector3.UP
	hot.spread = 19.0
	hot.gravity = Vector3.DOWN * 40.0
	for some: CPUParticles3D in [plume, burst, hot]:
		add_child(some)
		some.global_position = vent.mouth
	vent.plume = plume
	vent.bursts = [burst, hot]


# --- Where it can happen ---

func _find_places() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_lap.shape(), "places"])
	for id: String in _scenery.kinds:
		for row: Array in Scenery.KINDS[id].get("over", []):
			for spot: Transform3D in _scenery.placed.get(id + "/" + row[0], {}).get("spots", []):
				_arches.append(spot.origin)
	for spot in _scenery.overheads:
		_arches.append(spot.origin)
	if _lap.hazards != null:
		_find_placed()
		return
	var kinds := {}
	var big := _lap.big
	var s := CLEAR_START * big
	while s < _lap.length - CLEAR_START * big * 0.8:
		var id := _scenery.kind_at(s)
		var can: Array = (WORLDS[id][0] if WORLDS.has(id) else []) + (["lightning"] if _storm_from else [])
		# Nothing is upright out in space.
		var easy := _in_sight(s, Scenery.KINDS[id].has("floats"))
		for kind: String in can:
			if (easy or kind == "drift" and _in_sight(s, true)) and _has_room(kind, s) and not (kind != "door" and _under_arch(s, 130.0 if kind == "crane" else 30.0, 30.0)):
				kinds.get_or_add(kind, []).append(s)
		s += 45.0 * big
	var stood: Array[Vector3] = []
	_pick_places(kinds, rng, stood)
	if _places.values().reduce(func(sum: int, some: Array) -> int: return sum + some.size(), 0) < ENOUGH:
		_pick_places(_places_in_bends(), rng, stood)
	# Two that stand in the way of each other would be too much.
	for there: float in _places.get("crane", []):
		if _places.has("door"):
			_places.door = _places.door.filter(func(other: float) -> bool: return absf(other - there) > 250.0 * big)
	for kind: String in _places.keys():
		if _places[kind].is_empty():
			_places.erase(kind)


## What was placed by hand, wherever the road and the land beside it let it be. What needs room
## there may stand a little further along than it was put, or else on the other side.
func _find_placed() -> void:
	var stood: Array[Vector3] = []
	for i: int in _lap.hazards.size():
		var one := PlacedHazards.from_text(_lap.hazards[i])
		var kind: String = one.kind
		var s := PlacedHazards.where(_lap, one)
		one.side = -1.0 if one.x < 0.0 else 1.0
		one.text = _lap.hazards[i]
		var trouble := PlacedHazards.trouble(_lap, kind, s)
		if trouble == "" and kind in ["slide", "throw", "crane"]:
			var found := _room_near(kind, s, one.side, hash([_lap.shape(), _lap.hazards[i]]), stood)
			if found.is_empty():
				trouble = "There is no room beside the road for what this comes from. Try it further along."
			else:
				s = found.at
				one.side = found.source.side
				_stands.get_or_add(kind, {})[s] = found.source
				stood.append(found.source.takes)
		if trouble:
			left_out[i] = trouble
			continue
		# Two at the very same place would be taken for one.
		while _own.has([kind, s]):
			s += 0.5
		_own[[kind, s]] = one
		_places.get_or_add(kind, []).append(s)


## The nearest place with room for what one comes from, as {at, source}, or {}.
func _room_near(kind: String, s: float, side: float, number: int, stood: Array[Vector3]) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for way: float in [side, -side]:
		for off: float in NEAR_ENOUGH:
			var at := s + off * _lap.big
			if at < 0.0 or at >= _lap.length or off and PlacedHazards.trouble(_lap, kind, at) or kind != "throw" and _under_arch(at, 30.0, 30.0) or _stands.get(kind, {}).has(at):
				continue
			# Where the land is crowded, something lower may do.
			for tall_by: float in [1.0] if kind == "crane" else [1.0, 0.6]:
				var source := _find_source(kind, at, rng, stood, way, tall_by)
				if source:
					return {"at": at, "source": source}
	return {}


## Adds to a map's places: a few of its own for each kind, where there is also room for what it
## comes from.
func _pick_places(kinds: Dictionary, rng: RandomNumberGenerator, stood: Array[Vector3]) -> void:
	for kind: String in kinds:
		var all: Array = kinds[kind]
		var few: Array = _places.get(kind, [])
		while not all.is_empty() and few.size() < MOST.get(kind, 4):
			var there: float = all.pop_at(rng.randi() % all.size())
			if not few.all(func(other: float) -> bool: return absf(other - there) > APART * _lap.big):
				continue
			if kind in ["slide", "throw", "crane"]:
				var source := _find_source(kind, there, rng, stood)
				if source.is_empty():
					continue
				_stands.get_or_add(kind, {})[there] = source
				stood.append(source.takes)
			few.append(there)
		_places[kind] = few


## Where else something can happen on a map that hardly has a straight, by kind.
func _places_in_bends() -> Dictionary:
	var kinds := {}
	var big := _lap.big
	var s := CLEAR_START * big
	while s < _lap.length - CLEAR_START * big * 0.8:
		var id := _scenery.kind_at(s)
		var can: Array = (WORLDS[id][0] if WORLDS.has(id) else []) + (["lightning"] if _storm_from else [])
		can = can.filter(func(kind: String) -> bool: return kind in FAIR_IN_BENDS)
		if not can.is_empty() and _in_sight(s, true) and not _under_arch(s, 30.0, 30.0):
			for kind: String in can:
				if _has_room(kind, s):
					kinds.get_or_add(kind, []).append(s)
		s += 15.0 * big
	return kinds


## Whether the scenery spans the road here, from so far before it to so far behind it (m).
func _under_arch(s: float, before: float, behind: float) -> bool:
	var back := _lap.frame_at(s).affine_inverse()
	return _arches.any(func(arch: Vector3) -> bool:
		var at := back * arch
		return absf(at.x) < 70.0 and absf(at.y) < 70.0 and at.z < before and at.z > -behind)


## Whether it is seen in time: nearly straight and clear of jumps, splits and the like, with
## nothing but road between it and somebody who is still far off. `near` is for what may lie
## behind a bend, or where the road leans.
func _in_sight(s: float, near := false) -> bool:
	var big := _lap.big
	for back in range(-120, 241, 30):
		var at := fposmod(s - back * big, _lap.length)
		if _lap.piece_at(at).get("type", "") not in EASY_PIECES or _lap.gap_at(at) != Vector2.ZERO or _lap.in_pipe(at):
			return false
		if back > -60 and back < 70 and absf(_lap.turn_curve(at)) * big > (0.004 if near else 0.002) or not near and _lap.frame_at(at).basis.y.y < 0.9:
			return false
	for paths: Array in _lap.splits.values():
		if s > paths[0].from_s - SEEN_FROM * big * 0.5 and s < paths[0].to_s + SEEN_FROM * big * 0.7:
			return false
	if _lap.recharge_side(s) != 0 or not _lap.flat_at(s).is_empty():
		return false
	var far := (SEEN_NEAR if near else SEEN_FROM) * big
	return [1.0, 0.75, 0.5].all(func(share: float) -> bool: return _sees(s - far * share, s))


## Whether a driver at one spot sees something this high at another.
func _sees(from: float, to: float, high := 2.5) -> bool:
	var eye := _lap.point(fposmod(from, _lap.length), 0.0, 3.5)
	var goal := _lap.point(to, 0.0, high)
	var steps := int((to - from) / 20.0 / _lap.big)
	for i in range(1, steps):
		var at := fposmod(lerpf(from, to, float(i) / steps), _lap.length)
		var p := _lap.frame_at(at).affine_inverse() * eye.lerp(goal, float(i) / steps)
		if absf(p.x) > Track.ROAD_HALF_WIDTH - 2.0 or p.y < high * 0.24 or p.y > (9.0 if _lap.piece_at(at).get("tunnel", false) else 40.0):
			return false
	return true


## The lap on which the map's weather first brings lightning, or 0. Not by the player's
## own weather setting, as online it has to be the same for everybody.
func _find_storm() -> int:
	if Weather.kind_of(_lap.weather).get("lightning", false):
		return 1
	for number: int in _lap.weather_on_lap:
		if Weather.kind_of(_lap.weather_on_lap[number]).get("lightning", false):
			return number
	return 0


func _has_room(kind: String, s: float) -> bool:
	var roofed: bool = _lap.piece_at(s).get("tunnel", false)
	match kind:
		"door":
			return roofed and _lap.piece_at(s - 25.0).get("tunnel", false) and _lap.piece_at(s + 25.0).get("tunnel", false)
		"slide":
			return not roofed and not _lap.open_at(s)
		"hole":
			# It lies flat, so nothing may hide the road itself.
			return not roofed and _can_break(s) and _sees(s - 300.0 * _lap.big, s, 0.4) and _sees(s - 180.0 * _lap.big, s, 0.4) and _sees(s - 110.0 * _lap.big, s + HOLE_LONG, 0.4)
	return not roofed


## Whether there is nothing right under the road.
func _can_break(s: float) -> bool:
	return _lap.ground_at(s - 40.0) < 0.01 and _lap.ground_at(s + 40.0) < 0.01


## What rocks, lumps or a load come from here, and where there is room for it, or {}. In
## `takes` is how much room it takes (x, z, m). `only` is the side it has to be on, for those that
## were placed by hand.
func _find_source(kind: String, s: float, rng: RandomNumberGenerator, stood: Array[Vector3], only := 0.0, tall_by := 1.0) -> Dictionary:
	var id := _scenery.kind_at(s)
	var first := 1.0 if rng.randf() < 0.5 else -1.0
	var sides: Array[float] = [first, -first]
	if only:
		sides = [only]
	if kind == "crane":
		for side in sides:
			var foot := _scenery.across(s) * Vector3(side * CRANE_OUT, 0.0, 0.0)
			if _scenery.has_room(s, int(side), AABB(Vector3(0.0, -90.0, -8.0), Vector3(16.0, 150.0, 16.0))) and _is_clear(foot, 9.0, stood):
				return {"side": side, "takes": Vector3(foot.x, foot.z, 9.0)}
		return {}
	var frame := _lap.frame_at(s)
	var road := frame.origin.y
	var models: Array = (HEIGHTS if kind == "slide" else VENTS).get(id, ["moon/moon_spires"] if only and kind == "slide" else [])
	# Something that stands there already.
	var nearest := {}
	var back := frame.affine_inverse()
	for prop in _scenery.props:
		if prop.gone or prop.model not in models:
			continue
		var at := back * (prop.at as Transform3D).origin
		if absf(at.z) > 50.0 or absf(at.x) < Track.ROAD_HALF_WIDTH + 14.0 or absf(at.x) > 125.0 or only and signf(at.x) != only or nearest and absf(at.x) > absf(nearest.x):
			continue
		var box := Scenery.size_of(prop.model)
		var size: float = prop.at.basis.get_scale().y
		var top: float = prop.at.origin.y + box.end.y * size
		if top > road + (20.0 if kind == "slide" else 7.0):
			nearest = {"x": at.x, "foot": prop.at.origin, "top": top, "wide": maxf(box.size.x, box.size.z) * 0.5 * size}
	if nearest:
		return _source(s, signf(nearest.x), nearest.foot, nearest.top - nearest.foot.y, nearest.wide, kind)
	if kind == "slide":
		for side in sides:
			for out: float in [46.0, 54.0, 62.0, 70.0, 78.0]:
				# A slope, or the ceiling of a cave.
				var top := _lap.point(s, side * out, 0.0)
				top.y = _scenery.ground_at(top.x, top.z) + 1.0
				if top.y > road + 15.0 and top.y < road + 60.0:
					return {"side": side, "top": top, "takes": Vector3(top.x, top.z, 4.0)}
			var under := _lap.point(s, side * 27.0, 0.0)
			var roof := _scenery._roof_at(under.x, under.z)
			if roof > road + 20.0 and roof < road + 110.0:
				return {"side": side, "top": Vector3(under.x, roof - 1.0, under.z), "takes": Vector3(under.x, under.z, 1.0)}
	if kind == "slide" and models.is_empty():
		return {}
	var over := (rng.randf_range(27.0, 34.0) if kind == "slide" else rng.randf_range(9.0, 15.0)) * tall_by
	for more: float in [0.0, 22.0, -22.0, 44.0, -44.0] + ([66.0, -66.0, 88.0, -88.0] if only else []):
		for side in sides:
			for out: float in [50.0, 56.0, 63.0, 71.0, 80.0, 90.0] + ([44.0, 101.0, 114.0] if only else []):
				var foot := _lap.point(s + more, side * out, 0.0)
				foot.y = _scenery.ground_at(foot.x, foot.z)
				var tall := road + over - foot.y
				if not is_finite(foot.y) or tall < 14.0 or tall > 260.0 * _scenery.vast:
					continue
				var size := 1.0
				var wide := 5.0 if id == "refinery" else tall * 0.34 + 6.0
				if models:
					var box := Scenery.size_of(models[0])
					size = tall / box.end.y
					if size > 1.7 * _scenery.vast or size < 0.2:
						continue
					wide = maxf(box.size.x, box.size.z) * 0.5 * size
				if out - wide < Scenery.ROAD_EDGE + 2.0 or out - wide > Scenery.ROAD_EDGE + (50.0 if only else 26.0) or not _is_clear(foot, wide, stood):
					continue
				# Its foot stands in the ground all the way round.
				var low := foot.y
				for i in 6:
					low = minf(low, _scenery.ground_at(foot.x + cos(i) * wide * 0.7, foot.z + sin(i) * wide * 0.7))
				if foot.y - low > tall * 0.25:
					continue
				var made := _source(s, side, foot, tall, wide, kind)
				made.merge({"size": size, "turned": rng.randf_range(-PI, PI), "built": true})
				if models:
					made.model = models[0]
				return made
	return {}


func _source(s: float, side: float, foot: Vector3, tall: float, wide: float, kind: String) -> Dictionary:
	var way := _lap.frame_at(s).basis.x * -side
	var high := minf(tall * 0.86, _lap.frame_at(s).origin.y + 36.0 - foot.y)
	return {"s": s, "side": side, "foot": foot, "tall": tall, "wide": wide, "built": false, "takes": Vector3(foot.x, foot.z, wide),
		"top": Vector3(foot.x, foot.y + high, foot.z) + Vector3(way.x, 0.0, way.z) * wide * 0.35,
		"mouth": foot + Vector3.UP * tall * (0.97 if VENTS.has(_scenery.kind_at(s)) else 1.0), "mouth_wide": clampf(wide * 0.3, 3.0, 9.0)}


## Whether nothing stands within so many metres of a spot, and no road runs there.
func _is_clear(at: Vector3, wide: float, stood: Array[Vector3]) -> bool:
	if _scenery._look(at.x, at.z).away < Scenery.ROAD_EDGE + wide - 6.0 or _scenery._taken(Vector2(at.x, at.z), wide * 0.9, 0.8) or _scenery._headroom(at.x, at.z, wide) < at.y + CRANE_TALL + 20.0:
		return false
	return stood.all(func(other: Vector3) -> bool: return Vector2(other.x - at.x, other.y - at.z).length() > other.z + wide + 4.0)


# --- Looks ---

## The road's own light posts blink in amber before something, for as long as it is there: on
## the side of the road that it takes up, or on both.
func _light_lamps(s: float, from: float, hits: Array[Dictionary], on := 0.0) -> void:
	var spots: Array[Transform3D] = []
	var count := int(_lap.length / Track.POST_SPACING)
	var apart := _lap.length / count
	# The faster the ships live, the sooner it has to be seen.
	var early: float = LAMPS[0] * _lap.big * Ship.RUSH
	for i in range(ceili((s - early) / apart - 0.5), ceili((s - LAMPS[1]) / apart - 0.5)):
		var at := fposmod((i + 0.5) * apart, _lap.length)
		var frame := _lap.frame_at(at)
		if _lap.ground_at(at) > 0.5:
			continue
		for side: float in [-1.0, 1.0]:
			if side == -on:
				continue
			if _lap.piece_at(at).get("tunnel", false) and not _lap.big_at(at):
				spots.append(frame * Transform3D(Basis.from_scale(Vector3(0.6, 0.12, 1.2)), Vector3(side * 29.5, 7.4, 0.0)))
			elif _track._wall(at, int(side)) == Track.Wall.FULL:
				spots.append(frame * Transform3D(Basis.from_scale(Vector3(1.3, 1.03, 1.2)), Vector3(side * Track._across(19.0), 7.0, 0.0)))
			elif _lap.open_at(at):
				spots.append(frame * Transform3D(Basis.from_scale(Vector3(1.0, 0.1, 3.0)), Vector3(side * 29.4, 0.45, 0.0)))
	# Where the road fades out into the ground, the stakes along it have lights, see Scenery.
	for part in _lap.grounds():
		for i in int((part.y - part.x) / 36.0):
			var at := part.x + (i + 0.5) * 36.0
			var before := wrapf(s - at, -_lap.length * 0.5, _lap.length * 0.5)
			if _lap.ground_at(at) < 0.55 or before > early or before < LAMPS[1]:
				continue
			for side: float in [-1.0, 1.0]:
				if side == -on:
					continue
				var lean := _lap.frame_at(at).basis * Basis(Vector3.BACK, side * -0.12)
				spots.append(Transform3D(lean * Basis.from_scale(Vector3(1.9, 0.41, 1.06)), _lap.point(at, side * 37.0, 0.0) + lean * Vector3(0.0, 11.0, 0.0) + Vector3.UP * 1.5))
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 7.0, 0.9)
	box.material = _amber
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = box
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	_made.add_child(node)
	_lamps.append({"node": node, "from": from, "blocks": hits})


func _puff(at: Vector3, size: float) -> void:
	var smoke := Smoke.make("blast", size)
	_made.add_child(smoke)
	smoke.global_position = at
	smoke.finished.connect(smoke.queue_free)
