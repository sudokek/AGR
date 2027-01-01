class_name WeeklyMaker
extends RefCounted
## Makes the track of the week from nothing but the number of the week, so that it comes out
## the same on every computer: all the luck is from a generator of its own, and nothing in
## here goes by the player, the clock or what is on the disk. A lap that isn't good enough is
## thrown away, and the next one of that week is tried.
##
## Any change to what this makes, here, in TrackShaper or in TrackLayers, changes the track of
## the week that is on, with its leaderboard. VERSION has to go up with it.

const VERSION := 1
## The worlds, each with the weather it has on the game's own maps. later is what the weather
## turns into, by lap. roof is what the road may run through, ground whether it may fade out
## into the land, and edge how much of it has no walls.
const WORLDS: Array[Dictionary] = [
	{"scenery": ["city", "towers"], "weather": "clear", "roof": ["tunnel"]},
	{"scenery": ["neon", "towers"], "weather": "rain", "later": {"3": "storm"}, "roof": ["pipe", "glass"]},
	{"scenery": ["refinery"], "weather": "heat", "roof": ["pipe"]},
	{"scenery": ["canyon"], "weather": "heat", "roof": ["tunnel"], "ground": true},
	{"scenery": ["dunes", "canyon"], "weather": "sandstorm", "ground": true},
	{"scenery": ["station"], "weather": "clear", "edge": 0.2},
	{"scenery": ["peaks"], "weather": "snow", "roof": ["tunnel"], "ground": true},
	{"scenery": ["icemoon"], "weather": "clear", "roof": ["pipe", "glass"], "ground": true},
	{"scenery": ["volcano"], "weather": "ash", "roof": ["tunnel"], "ground": true},
	{"scenery": ["ruins"], "weather": "sun_shower", "roof": ["tunnel"], "ground": true},
	{"scenery": ["gorge", "forest"], "weather": "falls_mist", "edge": 0.2},
	{"scenery": ["sea"], "weather": "high_wind", "edge": 0.35},
	{"scenery": ["reef"], "weather": "bubbles", "roof": ["pipe", "glass"], "ground": true},
	{"scenery": ["swamp"], "weather": "fireflies", "roof": ["pipe"], "ground": true},
	{"scenery": ["glow"], "weather": "spores", "roof": ["pipe"]},
	{"scenery": ["crystal"], "weather": "clear"},
	{"scenery": ["toxic"], "weather": "acid_rain", "roof": ["pipe"], "ground": true},
	{"scenery": ["clouds"], "weather": "clear", "edge": 0.45},
	{"scenery": ["moon"], "weather": "clear", "roof": ["tunnel"], "ground": true, "edge": 0.25},
	{"scenery": ["wrecks"], "weather": "clear", "later": {"3": "salt_storm"}, "roof": ["tunnel", "big"], "ground": true},
	{"scenery": ["wrecks_tide"], "weather": "clear", "later": {"3": "tide_mist"}, "roof": ["tunnel", "big"], "ground": true},
	{"scenery": ["canopy"], "weather": "clear", "later": {"3": "golden_pollen"}, "roof": ["tunnel", "big"], "edge": 0.35},
	{"scenery": ["canopy_floor"], "weather": "leaf_fall", "roof": ["tunnel", "big"], "ground": true},
	{"scenery": ["rigs"], "weather": "storm", "roof": ["tunnel", "big"], "edge": 0.2},
	{"scenery": ["rigs_ice"], "weather": "clear", "later": {"2": "ice_dust"}, "roof": ["tunnel", "big"], "ground": true},
	{"scenery": ["asteroid"], "weather": "ore_dust", "roof": ["tunnel", "big"]},
	{"scenery": ["asteroid_pit"], "weather": "clear", "roof": ["tunnel", "big"], "edge": 0.2},
]
## How many laps are tried for a week, at the most. One in fifteen or so is good.
const TRIES := 1000
## Metres of a lap: 45 seconds to 2 minutes, with room to spare.
const SHORTEST := 9200.0
const LONGEST := 15500.0
## Corners, metres of road for each radian of a tight one and of a wide one, and the least a
## degree may have once the lap is joined up.
const CORNERS := Vector2i(8, 12)
const TIGHT := Vector2(112.0, 150.0)
const WIDE := Vector2(200.0, 330.0)
const TIGHTEST := 1.85
## Degrees a corner turns, at the least and the most. More would need another corner.
const TURNS := Vector2(18.0, 152.0)
## How far from the middle of the ring its points are, as a share of its size: most are far
## out, and the others make the lap bend back in.
const OUT := Vector2(0.8, 1.15)
const IN := Vector2(0.3, 0.62)
## So that no lap is just a ring: all its corners together, in degrees, how many go the other
## way than most, and how many are sharp, which is from so many degrees on.
const TWISTY := 640.0
const OTHER_WAY := 3
const SHARP := 80.0
const SHARP_ONES := 4
## Straight road between two corners, before the start line and after it, in metres.
const BETWEEN := 130.0
const BEFORE_START := 280.0
const AFTER_START := 470.0
## Straight road before and after anything special, and after a jump.
const AROUND := 110.0
const AFTER_JUMP := 170.0
## How many of them there are, and how often there may be a loop, a corkscrew or a drop at
## all, as those fit nearly anywhere.
const SPECIAL := Vector2i(3, 5)
const OFTEN := 0.55
## Two roads closer than this on the map run beside each other or cross, and how many metres
## of a lap may do that: enough for one crossing that isn't too slanted.
const BESIDE := 100.0
const BESIDE_MOST := 760.0
## How squarely the straights of the outline cross, as the sine of the angle between them,
## and how far from its corners that is and from each other the rest of them are, in metres.
const SQUARELY := 0.6
const CLEAR := 260.0
## How steep plain road may be, in degrees.
const STEEPEST := 21.0
## Metres of an energy strip, and how many there are.
const STRIP := Vector2(130.0, 175.0)
const STRIPS := 3
## Metres of a stretch under a roof or on the ground.
const STRETCH := Vector2(620.0, 1500.0)


## The track of a week as it goes into its file, or {} if nothing came of it or if
## stopped says so.
static func make(week: int, stopped := Callable()) -> Dictionary:
	var world: Dictionary = WORLDS[pick(WORLDS.size(), week, "world")]
	# Every third week the lap crosses itself.
	var crosses := pick(3, week, "crossing") == 0
	for attempt in TRIES:
		if stopped.is_valid() and stopped.call():
			return {}
		var rng := RandomNumberGenerator.new()
		rng.seed = ("lap %d %d" % [week, attempt]).hash()
		var pieces := lap(rng, world, crosses)
		if not pieces.is_empty() and _is_good(pieces, world.scenery):
			rng.seed = ("name %d" % week).hash()
			return {"name": TrackSketch.random_name(rng), "weather": world.weather, "weather_on_lap": world.get("later", {}),
				"scenery": world.scenery, "crossings": "stack", "segments": pieces, "week": week, "maker": VERSION, "attempt": attempt}
	return {}


## One of so many, by the week: all of them once, in an order that looks random, and then
## again in another.
static func pick(count: int, week: int, what: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s %d" % [what, week / count]).hash()
	return _shuffled(range(count), rng)[week % count]


## Array.shuffle() goes by the luck everything else shares.
static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var mixed := list.duplicate()
	for i in range(mixed.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var kept: Variant = mixed[i]
		mixed[i] = mixed[other]
		mixed[other] = kept
	return mixed


## A lap with everything on it, or [] if it doesn't work out.
static func lap(rng: RandomNumberGenerator, world: Dictionary, crosses: bool) -> Array:
	var pieces := _outline(rng, crosses)
	if pieces.is_empty():
		return []
	pieces = _add_special(pieces, rng)
	if pieces.is_empty():
		return []
	_add_strips(pieces, rng)
	if world.has("roof"):
		var roof := {}
		for part: String in world.roof:
			roof[part] = true
		_cover(pieces, roof, rng)
	if world.get("ground", false):
		_cover(pieces, {"ground": true}, rng)
	# A corner and the road up to the next one are alike, so that nobody slides out of a corner
	# with walls and over an edge.
	var open := false
	for i in range(1, pieces.size() - 1):
		var piece: Dictionary = pieces[i]
		if piece.type == "turn":
			open = rng.randf() < world.get("edge", 0.12)
		if piece.type in ["jump", "stairs"] or open and piece.type in ["straight", "turn"] and not piece.has("ground") and not piece.has("tunnel") and not piece.has("pipe"):
			piece["open"] = true
	return pieces


# --- The road ---

## Straights and corners: a ring of points at uneven distances, with a corner at each. For a
## lap that crosses itself, a few of them in a row are gone through the other way round.
static func _outline(rng: RandomNumberGenerator, crosses: bool) -> Array:
	var count := rng.randi_range(CORNERS.x, CORNERS.y)
	var wide := rng.randf_range(0.75, 1.3)
	var size := rng.randf_range(1250.0, 1900.0)
	var knots: Array[Vector2] = []
	var was_in := false
	for i in count:
		var angle := TAU * (i + rng.randf_range(-0.3, 0.3)) / count
		was_in = not was_in and rng.randf() < 0.6
		var far := rng.randf_range(IN.x, IN.y) if was_in else rng.randf_range(OUT.x, OUT.y)
		# In whole metres, so that nothing after this hangs on how a processor rounds.
		knots.append((Vector2(cos(angle) * wide, sin(angle) / wide) * size * far).round())
	if crosses:
		var long := rng.randi_range(2, count / 2)
		var from := rng.randi_range(0, count - long)
		var part := knots.slice(from, from + long)
		part.reverse()
		knots = knots.slice(0, from) + part + knots.slice(from + long)
	if rng.randf() < 0.5:
		knots.reverse()
	if not _is_open(knots, crosses):
		return []
	var corners: Array[Dictionary] = []
	var bends := Vector3.ZERO
	for i in count:
		var turn := roundf(rad_to_deg((knots[i] - knots[i - 1]).angle_to(knots[(i + 1) % count] - knots[i])) * 10.0) / 10.0
		var tightness := rng.randf_range(TIGHT.x, TIGHT.y) if rng.randf() < 0.55 else rng.randf_range(WIDE.x, WIDE.y)
		if absf(turn) < TURNS.x or absf(turn) > TURNS.y:
			return []
		corners.append(_corner(turn, tightness))
		bends += Vector3(absf(turn), signf(turn), float(absf(turn) >= SHARP))
	if bends.x < TWISTY or (count - absf(bends.y)) / 2.0 < OTHER_WAY or bends.z < SHARP_ONES:
		return []
	var straights: Array[float] = []
	for i in count:
		var next := (i + 1) % count
		var side := knots[i].distance_to(knots[next])
		# Two wide corners that leave no room for a straight get tighter first.
		for k: int in [i, next]:
			if side - corners[i].reach - corners[next].reach < BETWEEN and corners[k].tightness > TIGHT.y:
				corners[k] = _corner(corners[k].turn, TIGHT.y)
		straights.append(side)
	var start := -1
	for i in count:
		straights[i] = roundf(straights[i] - corners[i].reach - corners[(i + 1) % count].reach)
		if straights[i] < BETWEEN:
			return []
		# The start line goes on the shortest one with room for it. The longer ones are for more fun.
		if straights[i] >= BEFORE_START + AFTER_START and (start < 0 or straights[i] < straights[start]):
			start = i
	var long: float = straights.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) + corners.reduce(func(sum: float, one: Dictionary) -> float: return sum + one.length, 0.0)
	if start < 0 or long < SHORTEST or long > LONGEST - 500.0:
		return []
	var before := maxf(BEFORE_START, roundf(straights[start] * 0.35))
	var pieces := [{"type": "straight", "length": straights[start] - before}]
	for k in range(1, count + 1):
		var i := (start + k) % count
		var turn: float = corners[i].turn
		var length: float = corners[i].length
		pieces.append({"type": "turn", "length": length, "turn": turn, "bank": TrackShaper.lean_for(deg_to_rad(turn), length)})
		pieces.append({"type": "straight", "length": straights[i] if k < count else before})
	var shaper := TrackShaper.new(pieces)
	return TrackLayers.uncross(shaper.segments) if shaper.join() else []


## Whether the ring crosses itself just once, or never, and has room everywhere else. This
## only saves the time that building such a lap would take.
static func _is_open(knots: Array[Vector2], crosses: bool) -> bool:
	var count := knots.size()
	var met := 0
	for i in count:
		for k in range(i + 2, count):
			if (k + 1) % count == i:
				continue
			var a := knots[i]
			var b := knots[i + 1]
			var c := knots[k]
			var d := knots[(k + 1) % count]
			var spot: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			if spot is Vector2:
				met += 1
				if absf((b - a).normalized().cross((d - c).normalized())) < SQUARELY or [a, b, c, d].any(func(knot: Vector2) -> bool: return knot.distance_to(spot) < CLEAR):
					return false
			elif Geometry2D.get_closest_points_between_segments(a, b, c, d)[0].distance_to(Geometry2D.get_closest_points_between_segments(a, b, c, d)[1]) < CLEAR:
				return false
	return met == int(crosses)


## A corner, and how far before and after its point the road has left the straight.
static func _corner(turn: float, tightness: float) -> Dictionary:
	var length := roundf(absf(deg_to_rad(turn)) * tightness)
	var end := TrackShaper._span({"type": "turn"}, length, deg_to_rad(turn))
	return {"turn": turn, "tightness": tightness, "length": length, "reach": end.length() / (2.0 * cos(deg_to_rad(turn) / 2.0))}


# --- What is on it ---

## Jumps, loops and the like, on straights that are long enough for them. [] if too few fit.
static func _add_special(pieces: Array, rng: RandomNumberGenerator) -> Array:
	var side := func() -> float: return 1.0 if rng.randf() < 0.5 else -1.0
	var ideas: Array = _shuffled([
		{"type": "jump", "size": ["massive", "large"][rng.randi_range(0, 1)]},
		{"type": "jump", "size": ["medium", "medium", "small"][rng.randi_range(0, 2)]},
		{"type": "loop", "length": 480.0, "drift": 84.0 * side.call()},
		{"type": "corkscrew", "length": 560.0, "rolls": side.call()},
		{"type": "flip", "length": 1200.0, "rolls": side.call()},
		{"type": "flip", "length": 1200.0, "rolls": side.call(), "wall": true},
		{"type": "split"},
		{"type": "stairs", "length": 600.0, "fall": 40.0, "steps": 4.0},
		{"type": "drop", "fall": 90.0},
		{"type": "hill", "length": 980.0, "hill": 14.0, "humps": 4.0},
	], rng)
	for often: String in ["loop", "corkscrew", "drop"]:
		if rng.randf() > OFTEN:
			ideas = ideas.filter(func(idea: Dictionary) -> bool: return idea.type != often)
	var wanted := rng.randi_range(SPECIAL.x, SPECIAL.y)
	var done := 0
	var flips := 0
	for idea: Dictionary in ideas:
		if done == wanted:
			break
		if idea.type == "flip" and flips > 0:
			continue
		var next := pieces
		match idea.type:
			"jump":
				next = _with(pieces, TrackLayout.jump(idea.size), rng)
			"split":
				next = _with(pieces, TrackShaper.split(), rng)
			"stairs":
				next = _with_climb(pieces, idea, 420.0, rng)
			"drop":
				next = _with_climb(pieces, TrackLayout.drop(idea.fall, 80.0), 560.0, rng)
			_:
				next = _with(pieces, idea, rng)
		if next != pieces:
			pieces = next
			done += 1
			flips += int(idea.type == "flip")
	return pieces if done >= SPECIAL.x else []


## The lap with a piece on one of its straights, from a place in the list on, or as it was if
## none of them has room.
static func _with(pieces: Array, piece: Dictionary, rng: RandomNumberGenerator, from := 1) -> Array:
	var across: float = TrackShaper._span(piece, piece.length, 0.0).y
	var after := AFTER_JUMP if piece.type in ["jump", "stairs", "drop"] else AROUND
	for i: int in _shuffled(range(from, pieces.size() - 1), rng):
		var room: float = pieces[i].length - across - AROUND - after
		if room < 0.0 or pieces[i].type != "straight" or not TrackShaper.is_plain(pieces[i]):
			continue
		var shaper := TrackShaper.new(pieces)
		if shaper.insert(i + 1, piece, roundf(AROUND + room * rng.randf()) + across / 2.0) and TrackLayers.crossing(shaper.segments, "stack").is_empty():
			return shaper.segments
	return pieces


## The same for something that goes down, with a climb somewhere before it. That way round,
## as the land or the sea is right below the road where the lap begins.
static func _with_climb(pieces: Array, piece: Dictionary, over: float, rng: RandomNumberGenerator) -> Array:
	for i: int in _shuffled(range(1, pieces.size() - 3), rng):
		if pieces[i].type != "straight" or pieces[i].length < over + 2.0 * AROUND or not TrackShaper.is_plain(pieces[i]):
			continue
		var next := _with(pieces, {"type": "straight", "length": over, "rise": piece.fall}, rng, i)
		# The climb comes right after the straight it was cut out of, if that is where it went.
		var climb := next.find_custom(func(seg: Dictionary) -> bool: return seg.get("rise", 0.0) == piece.fall)
		if climb < 0:
			continue
		var both := _with(next, piece, rng, climb + 1)
		if both != next:
			return both
	return pieces


## Energy strips on straights, each on a piece of its own.
static func _add_strips(pieces: Array, rng: RandomNumberGenerator) -> void:
	var left := STRIPS
	for piece: Dictionary in _shuffled(pieces.slice(1, -1), rng):
		if left == 0:
			return
		if piece.type != "straight" or piece.length < STRIP.y + 2.0 * TrackShaper.MIN_LENGTH or not TrackShaper.is_plain(piece) or piece.has("recharge"):
			continue
		var strip := piece.duplicate()
		var rest := piece.duplicate()
		strip["length"] = roundf(rng.randf_range(STRIP.x, STRIP.y))
		strip["recharge"] = "left" if rng.randf() < 0.5 else "right"
		piece["length"] = roundf((piece.length - strip.length) * rng.randf_range(0.3, 0.7))
		rest["length"] = snappedf(rest.length - strip.length - piece.length, 0.001)
		if minf(piece.length, rest.length) < TrackShaper.MIN_LENGTH:
			piece["length"] = snappedf(piece.length + strip.length + rest.length, 0.001)
			continue
		var at := _index_of(pieces, piece)
		pieces.insert(at + 1, strip)
		pieces.insert(at + 2, rest)
		left -= 1


## Where this very piece is, as others may look the same.
static func _index_of(pieces: Array, piece: Dictionary) -> int:
	for i in pieces.size():
		if is_same(pieces[i], piece):
			return i
	return -1


## Puts a stretch of plain road under a roof, or on the ground.
static func _cover(pieces: Array, what: Dictionary, rng: RandomNumberGenerator) -> void:
	for first: int in _shuffled(range(1, pieces.size() - 1), rng):
		var long := 0.0
		var last := first
		while last < pieces.size() - 1 and long < STRETCH.x and _is_free(pieces, last, what.has("ground")):
			long += pieces[last].length
			last += 1
		if long < STRETCH.x or long > STRETCH.y:
			continue
		for piece: Dictionary in pieces.slice(first, last):
			piece.merge(what)
		return


static func _is_free(pieces: Array, index: int, on_ground: bool) -> bool:
	var piece: Dictionary = pieces[index]
	if piece.type not in ["straight", "turn"] or ["ground", "tunnel", "pipe", "rise"].any(func(key: String) -> bool: return piece.has(key)):
		return false
	if on_ground and (piece.get("climb", 0.0) != 0.0 or piece.get("layer", 0) != 0):
		return false
	# Not right before a jump or after one.
	return [pieces[index - 1], pieces[index + 1]].all(func(other: Dictionary) -> bool: return other.type not in ["jump", "stairs", "drop"])


# --- Whether it is any good ---

## Closes, runs into itself nowhere, is never too steep or too tight, has jumps that the
## slowest ship there could be gets over, and takes 45 seconds to 2 minutes.
static func _is_good(pieces: Array, scenery: Array) -> bool:
	var layout := TrackLayout.new()
	# Its tracks are raced without, see TrackLayout.
	layout.even_leans = false
	layout.scenery = scenery
	layout.segments = pieces.duplicate(true)
	layout.rebuild()
	if not layout.errors.is_empty() or layout.length < SHORTEST or layout.length > LONGEST:
		return false
	if pieces[0].length < AFTER_START * 0.9 or pieces[-1].length < BEFORE_START * 0.9:
		return false
	for piece: Dictionary in pieces:
		if piece.get("turn", 0.0) != 0.0 and piece.length / absf(piece.turn) < TIGHTEST:
			return false
	if pieces.filter(func(piece: Dictionary) -> bool: return piece.has("recharge")).size() < 2:
		return false
	for i in range(0, int(layout.length / 12.0)):
		var piece := layout.piece_at(i * 12.0)
		if piece.get("type", "") in ["straight", "turn"] and absf(layout.climb_at(i * 12.0)) > deg_to_rad(STEEPEST):
			return false
	for road in layout.roads():
		for i in road.pieces.size():
			var gap := road.gap_of(i)
			if gap != Vector2.ZERO and not road.on_stairs(gap.x) and road.run_up(i) < road.jump_speed(gap.x):
				return false
	return _beside(layout) <= BESIDE_MOST and layout.find_overlap(Track.CLEARANCE).is_empty()


## Metres of the lap that have another stretch of it over them, under them or right beside.
static func _beside(layout: TrackLayout) -> float:
	const APART := 20.0
	var spots := PackedVector2Array()
	for i in int(layout.length / APART):
		var at := layout.point(i * APART, 0.0, 0.0)
		spots.append(Vector2(at.x, at.z))
	var skip := int(300.0 / APART)
	var found := 0
	for i in spots.size():
		for k in range(skip, spots.size() - skip):
			if spots[i].distance_squared_to(spots[(i + k) % spots.size()]) < BESIDE * BESIDE:
				found += 1
				break
	return found * APART
