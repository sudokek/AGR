class_name Overheads
## Things that pass close over the road: beams, pipes, branches and bridges of rock, a few in
## a row, and then a long stretch of open sky. They are there for the feeling of speed, as
## what is near goes by much faster to the eye than the lit frames and the arches of the
## worlds, which hang far higher. Here is where on a map they are. What they look like is
## made in OverheadLooks.
##
## A map has the same ones at the same places for everybody, as they go by its road alone.

## How many bursts of them a lap has, on the easiest map and on the hardest, and at most one
## for so many meters.
const BURSTS := Vector2(2.0, 5.0)
const ONE_FOR := 1500.0
## How many there are in one, and the meters between two of them: a third of a second to two
## thirds at full speed. Like every other length along the road here, that is on a road as
## long as the ships think it is, so a longer track has as many, that much further apart.
const FEWEST := 3
const MOST := 7
const BEAT := Vector2(50.0, 110.0)
## How often a place is looked for with so many in a row.
const TRIES := 60
## Meters of open sky between two bursts, and the least if a map has no more room.
const OPEN_SKY := [1100.0, 800.0, 550.0]
## None from this far before a takeoff to this far behind the landing, and before and behind
## everything else that may throw a ship up or has a roof of its own (m).
const JUMP := 250.0
const THROWN := 150.0
const ROOF := 70.0
## None this close to the start line, after it and before it: nobody is fast there yet.
const START := Vector2(520.0, 260.0)
## How far they stay from the lit frames (m), and how sharp a bend may be (1/radius).
const FRAME := 13.0
const GENTLE := 0.0015
## How far the road may lean there, as the sine of the angle, and how far at the most if a map
## has no better place: 2 degrees and 3.4.
const LEANS := Vector2(0.035, 0.06)
## The lowest any of them comes over the road (m). The camera gets up to 9.5 m high.
const LOWEST := 10.2
## Half of what they take up along the road, how far out they reach, and how high (m).
const DEEP := 5.0
const REACH := 49.0
const TALL := 24.0
## How much further out they stand where the road has no walls, as the camera gets further out
## there too.
const WIDER := 1.25
## The first of a burst hangs this much higher than the last (m).
const SINKS := 0.7


## Where they are: [{s, id, what, turned, up}], where `id` is the kind of scenery there,
## `what` which of its things it is, and `up` how much higher than modelled. `spanned` are
## the stretches that something else hangs over.
static func places(scenery: Scenery, spanned: Array[Vector2]) -> Array[Dictionary]:
	var layout := scenery.layout
	var found: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.shape(), "overhead"])
	var hard := clampf((layout.difficulty - 1.0) / 9.0, 0.0, 1.0) if layout.difficulty > 0.0 else 0.35
	var wanted := mini(roundi(lerpf(BURSTS.x, BURSTS.y, hard)), int(layout.length / layout.big / ONE_FOR))
	var bursts: Array[Vector2] = []
	var first := rng.randi()
	var calm := _calm(layout, spanned, LEANS.x)
	for number in wanted:
		var wish := rng.randi_range(FEWEST, roundi(lerpf(4.0, MOST, hard)))
		var best := _find(scenery, calm, bursts, wish, rng)
		if best.is_empty() and number < int(BURSTS.x):
			# A map without a good place gets them where the road leans a little.
			best = _find(scenery, _calm(layout, spanned, LEANS.y), bursts, wish, rng)
		if best.is_empty():
			break
		bursts.append(Vector2(best.from, best.from + best.beat * (best.many - 1)))
		var kinds: int = OverheadLooks.kinds_of(best.id).size()
		for k: int in best.many:
			var s: float = best.from + k * best.beat
			found.append({"s": s, "id": best.id, "what": (first + number) % kinds, "turned": rng.randf() < 0.5, "up": SINKS * (1.0 - k / (best.many - 1.0)) + _over(layout, s)})
	return found


## A place for the next burst, with so many in a row or as many as fit: {from, many, beat, id,
## bends}, or {}. `calm` is where there may be any, and `bursts` are those there are already.
static func _find(scenery: Scenery, calm: Array[bool], bursts: Array[Vector2], wish: int, rng: RandomNumberGenerator) -> Dictionary:
	var layout := scenery.layout
	var best := {}
	var starts: Array[int] = []
	for i in calm.size():
		if calm[i]:
			starts.append(i)
	if starts.is_empty():
		return best
	for sky: float in OPEN_SKY:
		for attempt in TRIES * (wish - FEWEST + 1):
			# One less in the row whenever there is no room for so many.
			var many := wish - int(attempt / float(TRIES))
			if best and many < best.many:
				break
			var beat := rng.randf_range(BEAT.x, BEAT.y) * layout.big
			var from := starts[rng.randi() % starts.size()] * 10.0
			var till := from + beat * (many - 1)
			if till > layout.length or bursts.any(func(other: Vector2) -> bool: return from < other.y + sky * layout.big and till > other.x - sky * layout.big):
				continue
			var id := scenery.kind_at(from)
			var fits := func(k: int) -> bool:
				var s := from + k * beat
				return calm[mini(floori(s / 10.0), calm.size() - 1)] and calm[mini(ceili(s / 10.0), calm.size() - 1)] and scenery.kind_at(s) == id
			var free := func(k: int) -> bool:
				var s := from + k * beat
				# A race track has its lit frames, and people who want to see something.
				if not Venue.at(layout, s, -1).is_empty() or not Venue.at(layout, s, 1).is_empty():
					return false
				var out := REACH * (WIDER if is_wide(layout, s) else 1.0)
				return scenery.has_room(s, 0, AABB(Vector3(-out, -60.0, -DEEP), Vector3(out * 2.0, 60.0 + TALL, DEEP * 2.0)))
			if not range(many).all(fits) or not range(many).all(free):
				continue
			# The straighter the way there, the faster everybody is.
			var bends := 0.0
			for back in range(0, 600, 60):
				bends += absf(layout.turn_curve(from - back * layout.big))
			if best.is_empty() or bends < best.bends:
				best = {"from": from, "many": many, "beat": beat, "bends": bends, "id": id}
		if best:
			break
	return best


## Whether there are no walls at a spot or close by.
static func is_wide(layout: TrackLayout, s: float) -> bool:
	return [-25.0, 0.0, 25.0].any(func(step: float) -> bool: return layout.open_at(s + step))


## How much higher something level has to hang where the road leans or climbs a little.
static func _over(layout: TrackLayout, s: float) -> float:
	if Scenery.KINDS[Scenery.kind_on(layout, s)].has("floats"):
		return 0.0
	var road := layout.frame_at(s).basis
	return absf(road.x.y) * Track.ROAD_HALF_WIDTH + absf(road.z.y) * DEEP


## For every 10 m of the lap, whether the road is level and straight or nearly so, and far
## enough from everything that throws a ship up or hangs over it.
static func _calm(layout: TrackLayout, spanned: Array[Vector2], leans: float) -> Array[bool]:
	var big := layout.big
	var taken: Array[Vector2] = [Vector2(0.0, START.x * big), Vector2(layout.length - START.y * big, layout.length)]
	for part in spanned:
		taken.append(part + Vector2(-DEEP, DEEP))
	for i in layout.pieces.size():
		var piece: Dictionary = layout.pieces[i]
		var from: float = layout.piece_start[i]
		var till: float = from + layout.piece_length[i]
		if piece.get("type", "") == "jump":
			taken.append(Vector2(layout.gap_of(i).x - JUMP * big, till + JUMP * big))
		elif piece.get("type", "straight") not in ["straight", "turn"] or piece.has("hop") or piece.has("dip") or piece.has("hill"):
			taken.append(Vector2(from - THROWN * big, till + THROWN * big))
		elif piece.get("tunnel", false) or piece.get("pipe", false):
			taken.append(Vector2(from - ROOF, till + ROOF))
	for paths: Array in layout.splits.values():
		taken.append(Vector2(paths[0].from_s - THROWN * big, paths[0].to_s + THROWN * big))
	var frames := int(layout.length / Track.GANTRY_SPACING)
	for i in frames:
		var at := (i + 0.5) * layout.length / frames
		taken.append(Vector2(at - FRAME, at + FRAME))
	var calm: Array[bool] = []
	for i in int(layout.length / 10.0):
		var s := i * 10.0
		var road := layout.frame_at(s).basis
		# Something level would look slanted over a road that leans, or that did just before it.
		var before := layout.frame_at(s - 45.0).basis
		var level: bool = absf(before.x.dot(road.y)) < leans if Scenery.KINDS[Scenery.kind_on(layout, s)].has("floats") else absf(road.x.y) < leans and absf(before.x.y) < leans and road.y.y > 0.99
		var good: bool = absf(layout.turn_curve(s)) * big < GENTLE and absf(layout.pitch_curve(s)) * big < 0.0006 and level and not layout.in_pipe(s)
		calm.append(good and not taken.any(func(part: Vector2) -> bool: return s > part.x and s < part.y or s + layout.length < part.y or s - layout.length > part.x))
	return calm
