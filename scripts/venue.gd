class_name Venue
extends Node3D
## What makes a race track of a road: a run-off strip beside it, level with it, a solid wall
## round that, and an audience above the wall. Each is a setting of a piece of road, for its
## left side, its right side or both:
##   strip     "left", "right" or "both"
##   strip_of  what the strip is made of, one of GROUNDS. Without it, what suits the world
##   barrier   the wall
##   crowd     the audience. There is always a wall under it
##
## The lap is cut into sections of the same length, and every section is the same few models:
## the graphics card bends them to the road (venue.gdshaderinc), so a whole lap of stands costs
## next to nothing to build. A section is left out where it doesn't fit: see plan_of.
##
## Real people are only drawn in the sections close to the camera. Everywhere else the rows are
## flat pictures of the same people, in the same clothes on the same seats.

const STRUCTURE := preload("res://shaders/venue.gdshader")
const FLAT := preload("res://shaders/venue_crowd.gdshader")
const PEOPLE := preload("res://shaders/venue_people.gdshader")
const PANES := preload("res://shaders/venue_glass.gdshader")

## The settings, as the track's file has them, and what each may be.
const SETTINGS: Array[String] = ["strip", "barrier", "crowd"]
const SIDES: Array[String] = ["", "left", "right", "both"]
## What a strip can be made of: its name in the editor and its two colors.
const GROUNDS := {
	"grass": ["Grass", Color("3f7a35"), Color("4d8c3f")],
	"sand": ["Sand", Color("c69a5c"), Color("d2a869")],
	"snow": ["Snow", Color("dfe8f2"), Color("eef4fa")],
	"ash": ["Ash", Color("3b3638"), Color("4a4345")],
	"gravel": ["Gravel", Color("77797c"), Color("85878a")],
}
## What suits a world. Gravel for all others.
const SUITS := {
	"grass": ["city", "towers", "forest", "canopy", "canopy_floor", "ruins", "swamp", "gorge", "glow", "sea", "clouds"],
	"sand": ["canyon", "dunes", "wrecks", "wrecks_tide", "reef", "rigs"],
	"snow": ["peaks", "icemoon", "rigs_ice"],
	"ash": ["volcano", "refinery", "toxic"],
}
## About how long a section is (m).
const SECTION := 48.0
## From the middle of the road to where a strip begins, against the outside of the road's own
## wall, how far below the road it lies there, and how wide it is.
const EDGE := 36.4
const LOWER := 0.25
const STRIP := 22.0
## It climbs a little towards the wall, so that a pilot sees it over the road's own wall: this
## much for each meter out. On the high side of a leaning road it climbs that much more than
## the road does. The wall and the stands stand as much higher.
const CLIMB := 0.18
const STEEPEST := 0.95
## The wall: how high its top is, and how thick it is.
const HIGH := 6.0
const THICK := 1.6
## The rows: how many, where the first one is (m out from the strip, m up), and from one to
## the next. Behind the last one is a railing, and then the back of the stands.
const ROWS := 9
const FIRST := Vector2(3.2, 5.6)
const NEXT := Vector2(2.5, 1.6)
const SEATS := 35
const AISLE := 2
const BACK := 27.2
const RAIL := 21.6
## The roof: from its front edge to its back one.
const ROOF_FRONT := Vector2(4.0, 33.0)
const ROOF_BACK := Vector2(28.5, 30.5)
## How far out all of it reaches past the strip, and how high.
const REACH := 30.0
const TOP := 34.0
## The lamps on masts behind the stands: how high, and one for so many sections.
const MAST := 56.0
const MAST_EACH := 7
## Ground further below than this is reached by pillars, and not by the wall itself.
const DEEP := 62.0
const HANGS := 12.0
## A strip that ends is closed off by a wall across it, over this many sections. It leads
## whoever is out there back onto the road, and is all the way in one section before the end.
const LEADS := 10
## Sections drawn in one go, and how near the real people are (m).
const TOGETHER := 8
const NEAR := 190.0
const POOL := 26
## Different sets of people that take turns.
const SETS := 3
## In the editor's map, which shows a track in the size its file has, all this is smaller.
const DRAWN := Vector2(0.34, 0.45)

static var _models := {}
static var _sets: Array[ArrayMesh] = []
static var _who: ImageTexture
static var _lock := Mutex.new()

var _layout: TrackLayout
var _scenery: Scenery
var _ring: RingWorld
var _plan: Dictionary
var _squeeze := Vector2.ONE
## By kind of model and group of sections: its places and numbers, see _put.
var _parts := {}
## The sections with an audience, by square of the map: {at, spot, end, more, set}.
var _near := {}
var _figures: Array[MeshInstance3D] = []
var _shown := {}


## Whether a piece has one of the SETTINGS on a side, -1 for left and 1 for right.
static func has(piece: Dictionary, what: String, side: int) -> bool:
	var where: Variant = piece.get(what, "")
	return where is String and (where == "both" or where == ("left" if side < 0 else "right"))


static func has_any(piece: Dictionary) -> bool:
	return SETTINGS.any(func(what: String) -> bool: return has(piece, what, -1) or has(piece, what, 1))


static func ground_of(piece: Dictionary, world: String) -> String:
	var picked: Variant = piece.get("strip_of", "")
	if picked is String and GROUNDS.has(picked):
		return picked
	for id: String in SUITS:
		if world in SUITS[id]:
			return id
	return "gravel"


## What stands where on a lap: {count, long, sides: {-1: [...], 1: [...]}}. For each section
## of a side there is {strip, barrier, crowd, roof, sealed, ground, out0, out1, lift0, lift1},
## the last four being how wide the strip is where the section begins and ends, and how much
## higher its outer edge is there. {} if there is nothing.
## Empty for a lap without any of it. The layout keeps it, see TrackLayout.venue.
static func plan_of(layout: TrackLayout) -> Dictionary:
	if layout.parent != null or not layout.errors.is_empty() or not layout.pieces.any(has_any):
		return {}
	var drawn := layout.big == 1.0
	var squeeze := DRAWN if drawn else Vector2.ONE
	var count := maxi(roundi(layout.length / (SECTION / (TrackLayout.LONGER if drawn else 1.0))), 4)
	var long := layout.length / count
	# Every road, to keep clear of the others: (x, y, z, how far along the lap, or -1).
	var others := PackedVector4Array()
	for road: TrackLayout in layout.roads():
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0.0, 0.0)
			others.append(Vector4(p.x, p.y, p.z, i * 30.0 if road == layout else -1.0))
	var sides := {}
	for side: int in [-1, 1]:
		var all: Array[Dictionary] = []
		for i in count:
			all.append(_section(layout, (i + 0.5) * long, long, side, others, squeeze))
		# A roof over some of them, and always where the race starts.
		for i in count:
			if all[i].get("crowd", false):
				var from_start := minf(i, count - i) * long
				all[i]["roof"] = all[i].sealed or from_start < 420.0 * long / SECTION or posmod(i + (4 if side > 0 else 0), 9) < 5
		# It runs on into the wall round the way under the ground, and doesn't narrow there.
		var under := func(i: int) -> bool: return Underground.is_under(layout, (posmod(i, count) + 0.5) * long)
		for i in count:
			var before: Dictionary = all[posmod(i - 1, count)]
			if all[i].is_empty():
				continue
			# It narrows down to nothing where it ends, if that is where all of it ends.
			all[i]["out0"] = STRIP * squeeze.x if all[i].strip and (before.get("strip", false) or before.is_empty() and under.call(i - 1)) else 0.0
			all[i]["lift0"] = all[i].out0 * _climb(layout, i * long, side)
		for i in count:
			var after: Dictionary = all[(i + 1) % count]
			if all[i].get("strip", false) and after.is_empty() and under.call(i + 1):
				all[i]["out1"] = STRIP * squeeze.x
				all[i]["lift1"] = STRIP * squeeze.x * _climb(layout, (i + 1) * long, side)
			elif not all[i].is_empty():
				all[i]["out1"] = after.get("out0", 0.0)
				all[i]["lift1"] = after.get("lift0", 0.0)
		# How many sections it still goes on for after each one, as far as that matters.
		for i in range(count * 2 - 1, -1, -1):
			var now := all[i % count]
			if now.get("strip", false):
				var next := all[(i + 1) % count]
				now["left"] = mini(int(next.get("left", LEADS + 1 if i >= count else 0)) + 1, LEADS + 1) if next.get("strip", false) else 0
		sides[side] = all
	return {"count": count, "long": long, "sides": sides, "squeeze": squeeze}


static func _climb(layout: TrackLayout, s: float, side: int) -> float:
	var leans := asin(clampf(layout.lean_at(fposmod(s, layout.length), 0.0) * side, 0.0, 0.9))
	return minf(tan(leans + atan(CLIMB)), STEEPEST)


static func _section(layout: TrackLayout, s: float, long: float, side: int, others: PackedVector4Array, squeeze: Vector2) -> Dictionary:
	var piece := layout.piece_at(s)
	var crowd := has(piece, "crowd", side)
	var barrier := crowd or has(piece, "barrier", side)
	var strip := has(piece, "strip", side)
	if not strip and not barrier:
		return {}
	var world := Scenery.kind_on(layout, s)
	if Scenery.KINDS[world].has("cave"):
		# There is rock right beside the road.
		return {}
	if Underground.is_under(layout, s):
		return {}
	for at: float in [s - long * 0.5, s, s + long * 0.5]:
		if Underground.is_under(layout, at):
			continue
		var frame := layout.frame_at(at)
		var here := layout.piece_at(at)
		if here.get("tunnel", false) or TrackLayout.keeps_shape(here) or layout.in_pipe(at) or layout.gap_at(at) != Vector2.ZERO or layout.ground_at(at) > 0.0 or layout.open_at(at) or layout.own_way(fposmod(at, layout.length)) != null:
			return {}
		var up := layout.up_at(frame.origin)
		if frame.basis.y.dot(up) < 0.6 or absf(frame.basis.z.dot(up)) > 0.45:
			return {}
		for flat: Dictionary in layout.flats:
			if minf(absf(at - float(flat.a)), absf(at - float(flat.b))) < float(flat.reach) + 50.0:
				return {}
	# All of it if there is room, or else less.
	var width := STRIP * squeeze.x if strip else 0.0
	for tries: Array in [[crowd, barrier, strip], [false, barrier, strip], [false, false, strip]]:
		if not tries.has(true):
			return {}
		var far := EDGE + width + (REACH * squeeze.x if tries[0] else 2.0)
		if _fits(layout, s, side, far, others):
			return {"strip": strip, "barrier": tries[1], "crowd": tries[0], "sealed": tries[0] and Scenery.KINDS[world].get("airless", false), "roof": false, "ground": ground_of(piece, world), "out0": 0.0, "out1": 0.0, "lift0": 0.0, "lift1": 0.0}
	return {}


## Whether nothing else is there up to `far` from the middle of the road: neither another
## road, nor the same one coming round a sharp corner.
static func _fits(layout: TrackLayout, s: float, side: int, far: float, others: PackedVector4Array) -> bool:
	if layout.turn_curve(s) * side * far > 0.88:
		return false
	var here := layout.point(s, 0.0, 0.0)
	var there := layout.point(s, side * far, 0.0)
	var room := EDGE + 6.0
	var up := layout.up_at(here)
	for other in others:
		var way := Vector3(other.x, other.y, other.z) - there
		var higher := way.dot(up)
		if absf(higher) > 75.0 and not layout.drum or absf(higher) > 200.0:
			continue
		var apart := absf(other.w - s)
		if other.w >= 0.0 and minf(apart, layout.length - apart) < far * 2.5:
			continue
		var off := (way - up * higher).length_squared()
		if off < room * room:
			return false
		# The other road may have as much beside it.
		if other.w >= 0.0 and off < far * far and has_any(layout.piece_at(other.w)):
			return false
	return true


## The section of a side at a spot of the lap, or {}.
static func at(layout: TrackLayout, s: float, side: int) -> Dictionary:
	var plan := layout.venue()
	if plan.is_empty():
		return {}
	return plan.sides[side][posmod(floori(s / plan.long), plan.count)]


## A place in the stands: `row` of them back, and this far above the floor there (m).
static func seat(layout: TrackLayout, index: int, side: int, row: int, up: float) -> Vector3:
	var here: Dictionary = layout.venue().sides[side][index]
	return edge_of(layout, index, side) * Vector3(here.out0 + FIRST.x + row * NEXT.x, here.lift0 + FIRST.y + row * NEXT.y + up, 0.0)


## How far the strip and the wall reach out past the road's own wall at a spot (m).
static func out_at(layout: TrackLayout, s: float, side: int) -> float:
	var here := at(layout, s, side)
	if here.is_empty():
		return 0.0
	var plan := layout.venue()
	var share := fposmod(s / plan.long, 1.0)
	return lerpf(here.out0, here.out1, share) + (THICK + 0.6 if here.barrier else 0.0)


## The strip as a ship finds it on one side of a spot: how far from the middle of the road the
## way is open there, how steeply it rises against the road past EDGE, whether there is a wall at
## the end of it (1) or a drop (0), and whether it is being closed off (1). All 0 without one.
static func run_off(layout: TrackLayout, s: float, side: int) -> Vector4:
	var here := at(layout, s, side)
	if not here.get("strip", false):
		return Vector4.ZERO
	var plan := layout.venue()
	var share := fposmod(s / plan.long, 1.0)
	var open := (int(here.left) - share) / LEADS
	if open <= 0.0:
		return Vector4.ZERO
	var road := layout.frame_at(s).basis
	var up := layout.up_at(layout.frame_at(s).origin)
	var way := (road.x - up * road.x.dot(up)).normalized() * side * lerpf(here.out0, here.out1, share) + up * lerpf(here.lift0, here.lift1, share)
	var wide := way.dot(road.x) * side
	var far := EDGE + wide
	var closes := open < 1.0
	return Vector4(lerpf(Track.ROAD_HALF_WIDTH, far, minf(open, 1.0)), way.dot(road.y) / maxf(wide, 0.1), 1.0 if here.barrier or closes else 0.0, float(closes))


## How far the strip lies above the road `x` metres to the side of its middle, and how much it
## leans against it there (radians). `rises` is what run_off has.
static func rise_at(rises: float, x: float) -> Vector2:
	var out := absf(x)
	var down := -LOWER * clampf(inverse_lerp(Track.ROAD_HALF_WIDTH, EDGE, out), 0.0, 1.0)
	return Vector2(down + maxf(out - EDGE, 0.0) * rises, atan(rises) * smoothstep(EDGE - 3.0, EDGE + 4.0, out) * signf(x))


## The road's edge at the beginning of a section, standing upright with X pointing away from
## the road and Z along it: backwards on the right side.
static func edge_of(layout: TrackLayout, index: int, side: int) -> Transform3D:
	var plan := layout.venue()
	var s := fposmod(index * float(plan.long), layout.length)
	var frame := layout.frame_at(s)
	var up := layout.up_at(frame.origin)
	var out := (frame.basis.x - up * frame.basis.x.dot(up)).normalized() * side
	return Transform3D(Basis(out, up, out.cross(up)), layout.point(s, side * EDGE, -LOWER))


# --- Building it ---

## `scenery` tells how deep the ground is, and takes note of what is solid. Without it, as in
## the editor's plain map, it all hangs in the air a little way. A ring world has land of its own.
func build(layout: TrackLayout, scenery: Scenery, ring: RingWorld = null) -> void:
	_ring = ring
	_layout = layout
	_scenery = scenery
	_plan = layout.venue()
	set_process(false)
	if _plan.is_empty():
		return
	_squeeze = _plan.squeeze
	_make_sets()
	var solid := {"wall": [] as Array[Transform3D], "stand": [] as Array[Transform3D], "strip": [] as Array[Transform3D]}
	for side: int in [-1, 1]:
		var all: Array[Dictionary] = []
		all.assign(_plan.sides[side])
		for i: int in _plan.count:
			if not all[i].is_empty():
				_add_section(all, i, side, solid)
	for key: Array in _parts:
		_draw(key[0], _parts[key], _paint_for(key[0], key[2]))
	_parts.clear()
	if scenery:
		var box := BoxMesh.new()
		for what: String in solid:
			if not solid[what].is_empty():
				scenery.add_solid(box, solid[what], 32.0)
	if not _near.is_empty() and _squeeze == Vector2.ONE:
		_add_figures()


func _add_section(all: Array[Dictionary], i: int, side: int, solid: Dictionary) -> void:
	var here := all[i]
	var count: int = _plan.count
	# On the right side a section runs backwards, as Z does.
	var first := edge_of(_layout, i if side < 0 else i + 1, side)
	var last := edge_of(_layout, i + 1 if side < 0 else i, side)
	var out0: float = here.out0 if side < 0 else here.out1
	var out1: float = here.out1 if side < 0 else here.out0
	var lift0: float = here.lift0 if side < 0 else here.lift1
	var lift1: float = here.lift1 if side < 0 else here.lift0
	var before: Dictionary = all[posmod(i - 1 if side < 0 else i + 1, count)]
	var after: Dictionary = all[posmod(i + 1 if side < 0 else i - 1, count)]
	var far0 := out0 + (BACK * _squeeze.x if here.crowd else THICK)
	var far1 := out1 + (BACK * _squeeze.x if here.crowd else THICK)
	var deep0 := _depth(first, far0)
	var deep1 := _depth(last, far1)
	var to := first.affine_inverse() * last
	var end := Color(to.origin.x, to.origin.z, to.origin.y, atan2(to.basis.z.x, to.basis.z.z))
	# How wide the strip is goes without saying: it has its full width or none.
	var more := Color(lift0, lift1, deep0.x, deep1.x)
	var group := i / TOGETHER
	if here.strip:
		_put("strip", group, here.ground, first, end, more)
		if not here.barrier:
			_put("bank", group, here.ground, first, end, more)
	if here.barrier:
		_put("wall", group, "", first, end, more)
		_put("foot", group, "", first, end, more)
	if here.crowd:
		_put("stand", group, "", first, end, more)
		_put("flat", group, "", first, end, Color(lift0, lift1, posmod(i * 2 + maxi(side, 0), SETS), 1.0 if here.roof else 0.0))
		if here.roof:
			_put("roof", group, "", first, end, more)
		if here.sealed:
			_put("glass", group, "", first, end, more)
	for cap: Array in [[before, "begin"], [after, "end"]]:
		for what: String in ["wall", "crowd", "roof"]:
			var mine: bool = here.barrier if what == "wall" else here.get(what, false)
			var theirs: bool = cap[0].get("barrier" if what == "wall" else what, false)
			if mine and not theirs:
				_put(what + "_" + cap[1], group, "", first, end, more)
				if what == "crowd" and here.sealed:
					_put("glass_" + cap[1], group, "", first, end, more)
	# Pillars down to where the ground really is.
	if deep0.y > 0.0:
		var middle := (out0 + far0) * 0.5 if here.crowd else far0 * 0.5
		var box := Transform3D(Basis.from_scale(Vector3(5.0, deep0.y - deep0.x + 6.0, 5.0)), Vector3(middle, -(deep0.x + deep0.y) * 0.5 - 1.0, 0.0))
		_put("pillar", group, "", first * box, Color(), Color())
	if here.crowd and i % MAST_EACH == 3 and _squeeze == Vector2.ONE and not here.sealed:
		_add_mast(first, out0, lift0, deep0, group)
	if here.crowd:
		_note_people(first, end, Color(lift0, lift1, posmod(i * 2 + maxi(side, 0), SETS), 0.0))
	if _scenery == null:
		return
	# Straight boxes for whoever flies into it.
	var flat := first.basis
	var chord := last.origin - first.origin
	var long := chord.length()
	flat.z = chord.normalized()
	flat.x = Vector3.UP.cross(flat.z).normalized()
	flat.y = flat.z.cross(flat.x)
	var middle_of := (first.origin + last.origin) * 0.5
	var out := (out0 + out1) * 0.5
	var lift := (lift0 + lift1) * 0.5
	var spot := Transform3D(flat, middle_of)
	if here.strip and out > 2.0:
		solid.strip.append(spot * Transform3D(Basis(Vector3.BACK, atan2(lift, out)).scaled_local(Vector3(Vector2(out, lift).length(), 2.0, long + 0.5)), Vector3(out * 0.5, lift * 0.5 - 1.0, 0.0)))
	spot = spot.translated_local(Vector3(0.0, lift, 0.0))
	if here.barrier:
		solid.wall.append(spot * Transform3D(Basis.from_scale(Vector3(THICK, HIGH + 12.0, long + 0.5)), Vector3(out + 0.5 + THICK * 0.5, (HIGH - 12.0) * 0.5, 0.0)))
	if here.crowd:
		for half in 2:
			var from := FIRST.x - 1.2 + half * ROWS * NEXT.x * 0.5
			var top := FIRST.y + (half * 0.5 + 0.35) * ROWS * NEXT.y
			solid.stand.append(spot * Transform3D(Basis.from_scale(Vector3(ROWS * NEXT.x * 0.5 + 1.0, top + 14.0, long + 0.5)), Vector3(out + from + ROWS * NEXT.x * 0.25, (top - 14.0) * 0.5, 0.0)))
		if here.roof:
			solid.stand.append(spot * Transform3D(Basis(Vector3.BACK, atan2(ROOF_BACK.y - ROOF_FRONT.y, ROOF_BACK.x - ROOF_FRONT.x)).scaled_local(Vector3(ROOF_BACK.x - ROOF_FRONT.x, 1.2, long + 0.5)), Vector3(out + (ROOF_FRONT.x + ROOF_BACK.x) * 0.5, (ROOF_FRONT.y + ROOF_BACK.y) * 0.5, 0.0)))


## How far down the walls go at the beginning of a section, and how deep the ground lies where
## only pillars reach it, or 0.
func _depth(edge: Transform3D, far: float) -> Vector2:
	if _ring:
		var most := 0.0
		for x: float in [0.0, far * 0.5, far]:
			var under := _ring.flat(edge * Vector3(x, 0.0, 0.0))
			most = maxf(most, under.y - _ring.land.ground(under.x, under.z))
		return Vector2(maxf(most, 6.0) + 3.0, 0.0) if most < DEEP else Vector2(HANGS, most + 3.0)
	if _scenery == null:
		return Vector2(HANGS * _squeeze.y, 0.0)
	if _scenery.floats():
		return Vector2(HANGS, 0.0)
	var deepest := 0.0
	for x: float in [0.0, far * 0.5, far]:
		var foot := edge * Vector3(x, 0.0, 0.0)
		deepest = maxf(deepest, foot.y - _scenery.ground_at(foot.x, foot.z))
	return Vector2(maxf(deepest, 6.0) + 3.0, 0.0) if deepest < DEEP else Vector2(HANGS, deepest + 3.0)


## Lamps on a mast behind the stands, where no sky highway is in the way.
func _add_mast(edge: Transform3D, out: float, lift: float, deep: Vector2, group: int) -> void:
	var foot := edge * Vector3(out + BACK + 3.2, 0.0, 0.0)
	if _scenery and _scenery._headroom(foot.x, foot.z, 8.0) < foot.y + MAST + 8.0:
		return
	var down := maxf(deep.x, deep.y)
	_put("post", group, "", edge * Transform3D(Basis.from_scale(Vector3(2.2, MAST + down, 2.2)), Vector3(out + BACK + 3.2, (MAST - down) * 0.5 + lift, 0.0)), Color(), Color())
	_put("lamps", group, "", edge * Transform3D(Basis(), Vector3(out + BACK + 1.6, MAST + lift, 0.0)), Color(), Color())


## Notes a model of one kind: where it is, and the eight numbers that bend it (see
## venue.gdshaderinc).
func _put(what: String, group: int, ground: String, spot: Transform3D, end: Color, more: Color) -> void:
	var key := [what, group, ground]
	if not _parts.has(key):
		_parts[key] = [[], [], []]
	_parts[key][0].append(spot)
	_parts[key][1].append(more)
	_parts[key][2].append(end)


func _draw(what: String, all: Array, paint: Material) -> void:
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, _model(what), all[0], all[1], all[2])
	node.material_override = paint
	var box := AABB(all[0][0].origin, Vector3.ZERO)
	for spot: Transform3D in all[0]:
		box = box.expand(spot.origin)
	box = box.grow(SECTION + REACH + STRIP)
	box.position.y -= 40.0
	box.end.y += 40.0
	node.custom_aabb = box
	if what in ["flat", "glass", "glass_begin", "glass_end", "strip", "lamps"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _paint_for(what: String, ground: String) -> Material:
	if what in ["pillar", "post"]:
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color("3a4152") if what == "pillar" else Color("aeb6c2")
		steel.roughness = 0.75
		return steel
	var key := "paint " + what if what in ["flat", "lamps"] or what.begins_with("glass") else "paint of " + ground
	if _shown.has(key):
		return _shown[key]
	var paint := ShaderMaterial.new()
	if what == "lamps":
		_shown[key] = Track._light(Color(1.0, 0.96, 0.86), 2.6)
		return _shown[key]
	paint.shader = FLAT if what == "flat" else PANES if what.begins_with("glass") else STRUCTURE
	paint.set_shader_parameter("squeeze", _squeeze)
	paint.set_shader_parameter("strip", STRIP * _squeeze.x)
	if what == "flat":
		paint.set_shader_parameter("who", _who)
		paint.set_shader_parameter("near", NEAR if _squeeze == Vector2.ONE else 0.0)
		paint.set_shader_parameter("seats", float(SEATS) if _squeeze == Vector2.ONE else 11.0)
	elif not what.begins_with("glass"):
		var look := _layout.look()
		paint.set_shader_parameter("lines", look.posts)
		if GROUNDS.has(ground):
			paint.set_shader_parameter("ground_a", GROUNDS[ground][1])
			paint.set_shader_parameter("ground_b", GROUNDS[ground][2])
	_shown[key] = paint
	return paint


# --- The people close by ---

func _note_people(spot: Transform3D, end: Color, more: Color) -> void:
	var square := Vector2i((Vector2(spot.origin.x, spot.origin.z) / NEAR).floor())
	if not _near.has(square):
		_near[square] = []
	_near[square].append({"spot": spot, "end": end, "more": more})


func _add_figures() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = PEOPLE
	paint.set_shader_parameter("strip", STRIP)
	for i in POOL:
		var node := MeshInstance3D.new()
		node.mesh = _sets[0]
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-30.0, -30.0, -SECTION), Vector3(110.0, 80.0, SECTION * 3.0))
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.visible = false
		add_child(node)
		_figures.append(node)
	_shown.clear()
	set_process(true)


## Puts the real people into the sections round the camera. The flat ones are left out there,
## by the same distance.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.global_position
	var middle := Vector2i((Vector2(from.x, from.z) / NEAR).floor())
	var wanted := {}
	for x in range(-1, 2):
		for z in range(-1, 2):
			for one: Dictionary in _near.get(middle + Vector2i(x, z), []):
				if from.distance_squared_to(one.spot.origin) < NEAR * NEAR and wanted.size() < POOL:
					wanted[one.spot.origin] = one
	for node in _figures:
		if node.visible:
			if wanted.has(node.position):
				wanted.erase(node.position)
			else:
				node.visible = false
	for at_edge: Vector3 in wanted:
		for node in _figures:
			if not node.visible:
				var one: Dictionary = wanted[at_edge]
				node.transform = one.spot
				node.mesh = _sets[int(one.more.b)]
				node.set_instance_shader_parameter("ends", Vector4(one.end.r, one.end.g, one.end.b, one.end.a))
				node.set_instance_shader_parameter("lift", Vector2(one.more.r, one.more.g))
				node.visible = true
				break


## Who sits where, the same for every track: as a small picture for the flat ones, and as
## models for the real ones.
static func _make_sets() -> void:
	_lock.lock()
	if _sets.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var kinds := Spectators.PEOPLES.keys()
		var picture := Image.create_empty(SEATS, ROWS * SETS, false, Image.FORMAT_RGBA8)
		for number in SETS:
			var to := SurfaceTool.new()
			to.begin(Mesh.PRIMITIVE_TRIANGLES)
			for row in ROWS:
				for seat in SEATS:
					if seat < AISLE or rng.randf() < 0.09:
						picture.set_pixel(seat, number * ROWS + row, Color(0, 0, 0, 0))
						continue
					var draw := rng.randf()
					var who := 0
					for k in kinds.size():
						who = k
						draw -= Spectators.PEOPLES[kinds[k]]
						if draw < 0.0:
							break
					var clothes: Color = Life.PEOPLE[rng.randi() % Life.PEOPLE.size()]
					var mine := float(seat + row * SEATS + 1) / (SEATS * ROWS + 2)
					picture.set_pixel(seat, number * ROWS + row, Color(clothes, (who + 1) * 0.15))
					_add_person(to, kinds[who], clothes, row, seat, mine, rng.randf())
			_sets.append(to.commit())
		_who = ImageTexture.create_from_image(picture)
	_lock.unlock()


## One of them, looking at the road. UV.y tells whom a corner belongs to, and UV2 where that
## one stands along the section.
static func _add_person(to: SurfaceTool, who: String, clothes: Color, row: int, seat: int, mine: float, extra: float) -> void:
	var foot := Vector3(FIRST.x + row * NEXT.x, FIRST.y + row * NEXT.y, 0.0)
	var along := (seat + 0.5) / SEATS
	var parts := Spectators.person_parts(who)
	if extra < 0.16:
		parts.append([Vector3(0.0, 1.9, 0.0), Vector2(1.5, 0.12), Vector2(1.5, 0.12), 0.12, 0.7])
	elif extra < 0.34:
		parts.append([Vector3(0.3, 2.3, -0.3), Vector2(0.2, 1.4), Vector2(0.2, 1.4), 0.2, 0.5, Spectators.GLOWS[int(extra * 1000.0) % Spectators.GLOWS.size()]])
	for part: Array in parts:
		var at_part: Vector3 = part[0]
		var back: Vector2 = part[1]
		var front: Vector2 = part[2]
		var deep: float = part[3]
		var kind: float = part[4] if part.size() > 4 else 1.0
		var color: Color = part[5] if part.size() > 5 else clothes if kind > 0.95 else Color.WHITE
		var c: Array[Vector3] = []
		for end: Array in [[back, 0.5], [front, -0.5]]:
			for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				var p := at_part + Vector3(corner.x * end[0].x, corner.y * end[0].y, end[1] * deep)
				# Their front is -Z, and the road is at -X from here.
				c.append(Vector3(p.z, p.y, -p.x))
		to.set_color(color.srgb_to_linear())
		to.set_uv(Vector2(kind, mine))
		to.set_uv2(Vector2(along, foot.x))
		# Without the face below, which nobody sees.
		for face: Array in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7]]:
			to.set_normal(-(c[face[2]] - c[face[0]]).cross(c[face[1]] - c[face[0]]).normalized())
			for k: int in [0, 2, 1, 0, 3, 2]:
				to.add_vertex(c[face[k]] + Vector3(0.0, foot.y, 0.0))


# --- The models ---

## Which paint a face has, see venue.gdshader.
enum Paint { GROUND, WALL, STEP, SEAT, STEEL, ROOF, LINE, LAMP, BACK, STAIR }

## Corners are (x, y, how x counts, how y counts): x from the outside of the strip, or if the
## third is 1, as a share of its width. y from the road, or if the fourth is 1, from the
## ground. Kept once for all maps.
static func _model(what: String) -> ArrayMesh:
	_lock.lock()
	if not _models.has(what):
		_models[what] = _make_model(what)
	var found: ArrayMesh = _models[what]
	_lock.unlock()
	return found


static func _make_model(what: String) -> ArrayMesh:
	var to := Faces.new()
	var on := 0.5
	var row := func(k: int) -> Vector2: return Vector2(FIRST.x - NEXT.x * 0.5 + k * NEXT.x, FIRST.y + k * NEXT.y)
	match what:
		"strip":
			to.run(Vector4(0, 0, 1, 0), Vector4(1, 0, 1, 0), Vector2(0, 1), Paint.GROUND)
		"bank":
			# Down to the ground at a slope.
			to.run(Vector4(1, 0, 1, 0), Vector4(9.0, 0, 0, 1), Vector2(0.8, 0.6), Paint.GROUND)
			to.run(Vector4(0, 0, 1, 0), Vector4(0, 0, 1, 1), Vector2(-1, 0), Paint.STEEL)
		"wall":
			to.run(Vector4(on, -1.0, 0, 0), Vector4(on, HIGH - 0.5, 0, 0), Vector2(-1, 0), Paint.WALL)
			to.run(Vector4(on - 0.25, HIGH - 0.5, 0, 0), Vector4(on - 0.25, HIGH + 0.15, 0, 0), Vector2(-1, 0), Paint.LINE)
			to.run(Vector4(on - 0.25, HIGH + 0.15, 0, 0), Vector4(on + THICK, HIGH + 0.15, 0, 0), Vector2(0, 1), Paint.ROOF)
			to.run(Vector4(on - 0.25, HIGH - 0.5, 0, 0), Vector4(on, HIGH - 0.5, 0, 0), Vector2(0, -1), Paint.STEEL)
			to.run(Vector4(on + THICK, HIGH + 0.15, 0, 0), Vector4(on + THICK, FIRST.y - 1.6, 0, 0), Vector2(1, 0), Paint.STEEL)
		"foot":
			to.run(Vector4(on + THICK, FIRST.y - 1.6, 0, 0), Vector4(on + THICK, 0, 0, 1), Vector2(1, 0), Paint.STEEL)
			to.run(Vector4(0, 0, 1, 0), Vector4(0, 0, 1, 1), Vector2(-1, 0), Paint.STEEL)
			to.run(Vector4(0, 0, 1, 1), Vector4(on + THICK, 0, 0, 1), Vector2(0, -1), Paint.STEEL)
		"wall_begin", "wall_end":
			var t := 0.0 if what.ends_with("begin") else 1.0
			to.end(t, [Vector4(on, 0, 0, 1), Vector4(on + THICK, 0, 0, 1), Vector4(on + THICK, HIGH + 0.15, 0, 0), Vector4(on - 0.25, HIGH + 0.15, 0, 0)], Paint.WALL)
			to.end(t, [Vector4(0, 0, 1, 1), Vector4(on, 0, 0, 1), Vector4(on, 0, 0, 0), Vector4(0, 0, 1, 0)], Paint.STEEL)
		"stand":
			to.run(Vector4(on + THICK, FIRST.y - 1.6, 0, 0), Vector4(FIRST.x - NEXT.x * 0.5, FIRST.y - 1.6, 0, 0), Vector2(0, 1), Paint.STEP)
			for k in ROWS:
				var p: Vector2 = row.call(k)
				to.run(Vector4(p.x, p.y - (NEXT.y if k else 1.6), 0, 0), Vector4(p.x, p.y, 0, 0), Vector2(-1, 0), Paint.STEP)
				to.run(Vector4(p.x, p.y, 0, 0), Vector4(p.x + NEXT.x, p.y, 0, 0), Vector2(0, 1), Paint.STEP)
				# The backs of the seats, where the aisle isn't.
				to.run(Vector4(p.x + NEXT.x - 0.5, p.y + 0.1, 0, 0), Vector4(p.x + NEXT.x - 0.4, p.y + 1.0, 0, 0), Vector2(-1, 0), Paint.SEAT, float(AISLE) / SEATS, 1.0)
				to.run(Vector4(p.x + NEXT.x - 1.1, p.y + 0.5, 0, 0), Vector4(p.x + NEXT.x - 0.5, p.y + 0.42, 0, 0), Vector2(0, 1), Paint.SEAT, float(AISLE) / SEATS, 1.0)
			var top: Vector2 = row.call(ROWS)
			top.y -= NEXT.y
			to.run(Vector4(top.x, top.y, 0, 0), Vector4(top.x, RAIL, 0, 0), Vector2(-1, 0), Paint.STEEL)
			to.run(Vector4(top.x, RAIL, 0, 0), Vector4(BACK, RAIL, 0, 0), Vector2(0, 1), Paint.ROOF)
			to.run(Vector4(BACK, RAIL, 0, 0), Vector4(BACK - 1.2, 0, 0, 1), Vector2(1, 0), Paint.BACK)
			to.run(Vector4(on + THICK, 0, 0, 1), Vector4(BACK - 1.2, 0, 0, 1), Vector2(0, -1), Paint.STEEL)
			# Ribs up the back.
			for k in 4:
				var t := (k + 0.5) / 4.0
				var half := 0.55 / SECTION
				to.run(Vector4(BACK + 1.2, RAIL + 0.6, 0, 0), Vector4(BACK + 0.2, 0, 0, 1), Vector2(1, 0), Paint.STEEL, t - half, t + half, 1)
				for side: float in [-1.0, 1.0]:
					to.end(t + half * side, [Vector4(BACK - 0.4, RAIL + 0.6, 0, 0), Vector4(BACK + 1.2, RAIL + 0.6, 0, 0), Vector4(BACK + 0.2, 0, 0, 1), Vector4(BACK - 1.4, 0, 0, 1)], Paint.STEEL, side)
				to.run(Vector4(BACK - 0.4, RAIL + 0.6, 0, 0), Vector4(BACK + 1.2, RAIL + 0.6, 0, 0), Vector2(0, 1), Paint.STEEL, t - half, t + half, 1)
		"crowd_begin", "crowd_end":
			var t := 0.0 if what.ends_with("begin") else 1.0
			to.end(t, [Vector4(on + THICK, 0, 0, 1), Vector4(FIRST.x - NEXT.x * 0.5, 0, 0, 1), Vector4(FIRST.x - NEXT.x * 0.5, FIRST.y - 1.6, 0, 0), Vector4(on + THICK, FIRST.y - 1.6, 0, 0)], Paint.WALL)
			for k in ROWS:
				var p: Vector2 = row.call(k)
				to.end(t, [Vector4(p.x, 0, 0, 1), Vector4(p.x + NEXT.x, 0, 0, 1), Vector4(p.x + NEXT.x, p.y + 1.1, 0, 0), Vector4(p.x, p.y + 1.1, 0, 0)], Paint.WALL)
			var top: Vector2 = row.call(ROWS)
			to.end(t, [Vector4(top.x, 0, 0, 1), Vector4(BACK - 1.2, 0, 0, 1), Vector4(BACK, RAIL, 0, 0), Vector4(top.x, RAIL, 0, 0)], Paint.WALL)
		"roof":
			var a := ROOF_FRONT
			var b := ROOF_BACK
			to.run(Vector4(a.x, a.y, 0, 0), Vector4(b.x, b.y, 0, 0), Vector2(0.1, 1), Paint.ROOF)
			to.run(Vector4(a.x, a.y - 1.0, 0, 0), Vector4(b.x, b.y - 1.0, 0, 0), Vector2(0, -1), Paint.STEEL)
			to.run(Vector4(a.x, a.y - 1.0, 0, 0), Vector4(a.x, a.y, 0, 0), Vector2(-1, 0), Paint.LINE)
			to.run(Vector4(b.x, b.y - 1.0, 0, 0), Vector4(b.x, b.y, 0, 0), Vector2(1, 0), Paint.STEEL)
			for x: float in [9.0, 18.0]:
				var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) - 1.12
				to.run(Vector4(x, y, 0, 0), Vector4(x + 0.7, y, 0, 0), Vector2(0, -1), Paint.LAMP)
			for k in 4:
				# A post at the back, and a strut from it out to the middle of the roof.
				var t := (k + 0.5) / 4.0
				var half := 0.4 / SECTION
				to.beam(Vector2(BACK - 0.4, RAIL), Vector2(BACK - 0.4, b.y - 0.6), 0.9, t - half, t + half, Paint.STEEL)
				to.beam(Vector2(BACK - 0.6, RAIL + 3.0), Vector2(15.0, 31.0), 0.6, t - half, t + half, Paint.STEEL)
		"roof_begin", "roof_end":
			var t := 0.0 if what.ends_with("begin") else 1.0
			to.end(t, [Vector4(ROOF_FRONT.x, ROOF_FRONT.y - 1.0, 0, 0), Vector4(ROOF_BACK.x, ROOF_BACK.y - 1.0, 0, 0), Vector4(ROOF_BACK.x, ROOF_BACK.y, 0, 0), Vector4(ROOF_FRONT.x, ROOF_FRONT.y, 0, 0)], Paint.LINE)
		"glass":
			to.run(Vector4(on + 0.8, HIGH, 0, 0), Vector4(ROOF_FRONT.x + 0.4, ROOF_FRONT.y - 0.9, 0, 0), Vector2(-1, 0), Paint.WALL)
			to.run(Vector4(BACK - 0.8, RAIL, 0, 0), Vector4(BACK - 0.8, ROOF_BACK.y - 0.9, 0, 0), Vector2(1, 0), Paint.WALL)
		"glass_begin", "glass_end":
			var t := 0.0 if what.ends_with("begin") else 1.0
			var last := Vector2(on + 0.8, HIGH)
			for k in ROWS + 1:
				var p: Vector2 = row.call(k)
				var next := Vector2(p.x + (NEXT.x if k < ROWS else BACK - 0.8 - p.x), p.y)
				var roof := func(x: float) -> float: return lerpf(ROOF_FRONT.y, ROOF_BACK.y, (x - ROOF_FRONT.x) / (ROOF_BACK.x - ROOF_FRONT.x)) - 0.9
				var low := RAIL if k == ROWS else p.y + 1.1
				to.end(t, [Vector4(p.x, low, 0, 0), Vector4(next.x, low, 0, 0), Vector4(next.x, roof.call(next.x) as float, 0, 0), Vector4(p.x, roof.call(maxf(p.x, ROOF_FRONT.x)) as float if k else HIGH + 6.0, 0, 0)], Paint.WALL)
				last = p
		"flat":
			for k in ROWS:
				var foot := FIRST + NEXT * k
				to.run(Vector4(foot.x - 0.45, foot.y, 0, 0), Vector4(foot.x + 0.55, foot.y + 2.8, 0, 0), Vector2(-0.6, 0.8), k, 0.0, 1.0, 4, true)
		"pillar", "post":
			var box := BoxMesh.new()
			return _from(box.get_mesh_arrays())
		"lamps":
			# Two rows of lamps in a frame that leans to the road.
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for y in 2:
				for z in 5:
					var one := BoxMesh.new()
					one.size = Vector3(0.7, 2.6, 2.6)
					var arrays := one.get_mesh_arrays()
					var tilt := Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.0, 0.0, 0.0)) * Transform3D(Basis(), Vector3(0.0, y * 3.2, (z - 2) * 3.2))
					for index: int in arrays[Mesh.ARRAY_INDEX]:
						tool.set_normal(tilt.basis * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[index])
						tool.add_vertex(tilt * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index])
			return tool.commit()
	return to.mesh()


static func _from(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Collects the faces of a model. The graphics card needs to know how each corner counts:
## VERTEX is (x, y, 0 to 1 along the section), UV how x and y count, UV2 the paint and how far
## up the face it is.
class Faces:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var how := PackedVector2Array()
	var paint := PackedVector2Array()

	## A strip from one line across the section to another, all along it or from one share of it
	## to another, in as many parts.
	func run(a: Vector4, b: Vector4, normal: Vector2, what: int, from := 0.0, to := 1.0, parts := 4, by_height := true) -> void:
		var out := Vector3(normal.x, normal.y, 0.0).normalized()
		for i in parts:
			var t0 := lerpf(from, to, float(i) / parts)
			var t1 := lerpf(from, to, float(i + 1) / parts)
			_four([[a, t0, 0.0], [a, t1, 0.0], [b, t1, 1.0 if by_height else 0.0], [b, t0, 1.0 if by_height else 0.0]], out, what)

	## A face across the section, at a share of its length. It looks out of the section.
	func end(t: float, corners: Array, what: int, way := 0.0) -> void:
		var out := Vector3(0.0, 0.0, way if way else (-1.0 if t < 0.5 else 1.0))
		_four([[corners[0], t, 0.0], [corners[1], t, 0.0], [corners[2], t, 1.0], [corners[3], t, 1.0]], out, what)

	## A straight beam across the section, as thick as this.
	func beam(a: Vector2, b: Vector2, thick: float, from: float, to: float, what: int) -> void:
		var off := (b - a).normalized().orthogonal() * thick * 0.5
		for side: float in [-1.0, 1.0]:
			var p := a + off * side
			var q := b + off * side
			run(Vector4(p.x, p.y, 0, 0), Vector4(q.x, q.y, 0, 0), off * side, what, from, to, 1)
		for t: float in [from, to]:
			end(t, [Vector4(a.x - off.x, a.y - off.y, 0, 0), Vector4(a.x + off.x, a.y + off.y, 0, 0), Vector4(b.x + off.x, b.y + off.y, 0, 0), Vector4(b.x - off.x, b.y - off.y, 0, 0)], what, -1.0 if t == from else 1.0)

	func _four(corners: Array, out: Vector3, what: int) -> void:
		# As it looks once it is bent, to tell which way round its corners go.
		var real: Array[Vector3] = []
		for corner: Array in corners:
			var p: Vector4 = corner[0]
			real.append(Vector3(p.x * 22.0 - 22.0 if p.z else p.x, p.y - 30.0 if p.w else p.y, corner[1] * 48.0))
		var order := [0, 1, 2, 0, 2, 3]
		if (real[2] - real[0]).cross(real[1] - real[0]).dot(out) + (real[3] - real[0]).cross(real[2] - real[0]).dot(out) < 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k: int in order:
			var p: Vector4 = corners[k][0]
			verts.append(Vector3(p.x, p.y, corners[k][1]))
			normals.append(out)
			how.append(Vector2(p.z, p.w))
			paint.append(Vector2(what, corners[k][2]))

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = how
		arrays[Mesh.ARRAY_TEX_UV2] = paint
		return Venue._from(arrays)
