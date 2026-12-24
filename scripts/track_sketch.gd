class_name TrackSketch
extends RefCounted
## Makes whole laps for the track editor: from a line drawn with the mouse, from
## a few ready-made shapes, or at random. Editor only.

## Metres between the points a drawing is worked out from.
const STEP := 15.0
const SHORTEST := 1700.0
const LONGEST := 14000.0
## Gentler than this, in radians per metre, counts as straight.
const NEARLY_STRAIGHT := 0.0011
## The least road per radian of turn. A little easier than the shaper allows.
const EASY := 135.0
const FIRST_NAMES := ["Neon", "Static", "Copper", "Broken", "Silent", "Solar", "Velvet", "Iron", "Phantom", "Electric", "Hollow", "Crimson"]
const LAST_NAMES := ["Ribbon", "Circuit", "Serpent", "Mile", "Horizon", "Spiral", "Current", "Reach", "Divide", "Halo", "Crossing", "Drop"]


## The ready-made shapes, as closed lines on the map.
static func shapes() -> Dictionary:
	var all := {}
	var line := func(size: float, at: Callable) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 120:
			points.append(at.call(TAU * i / 120.0) * size)
		return points
	all["Oval"] = line.call(420.0, func(t: float) -> Vector2: return Vector2(cos(t), sin(t) * 1.9))
	all["Bean"] = line.call(520.0, func(t: float) -> Vector2: return Vector2(cos(t) * (1.0 + 0.42 * cos(2.0 * t)) + 0.35 * sin(t) * sin(t), sin(t) * 1.7))
	all["Triangle"] = line.call(700.0, func(t: float) -> Vector2: return Vector2(cos(t), sin(t)) * (1.0 + 0.2 * cos(3.0 * t)))
	all["Twisty"] = line.call(760.0, func(t: float) -> Vector2: return Vector2(cos(t) * 1.25, sin(t)) * (1.0 + 0.2 * cos(5.0 * t + 0.6)))
	all["Figure 8"] = line.call(900.0, func(t: float) -> Vector2: return Vector2(sin(2.0 * t) * 0.62, cos(t) * 1.25))
	return all


## Turns a drawn line into a lap: {segments, turn}, or {} if it can't be one. The
## game's laps all start heading up the map, so it comes out turned by `turn`.
static func trace(drawn: PackedVector2Array) -> Dictionary:
	for smooth: float in [45.0, 70.0, 110.0, 170.0]:
		var points := _tidy(drawn, smooth)
		if points.is_empty():
			return {}
		var made := _fit(points)
		if not made.is_empty():
			return made
	return {}


## Evenly spaced points along the drawing, closed, big enough and without the wobbles.
static func _tidy(drawn: PackedVector2Array, smooth: float) -> PackedVector2Array:
	if drawn.size() < 6:
		return PackedVector2Array()
	var line := drawn.duplicate()
	line.append(line[0])
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
	if total < 50.0:
		return PackedVector2Array()
	var size := clampf(total, SHORTEST, LONGEST) / total
	var count := maxi(roundi(total * size / STEP), 24)
	var even := PackedVector2Array()
	var part := 0
	var gone := 0.0
	for i in count:
		var wanted := total * i / count
		while part < line.size() - 2 and gone + line[part].distance_to(line[part + 1]) < wanted:
			gone += line[part].distance_to(line[part + 1])
			part += 1
		even.append(line[part].move_toward(line[part + 1], wanted - gone) * size)
	var reach := maxi(roundi(smooth / STEP), 1)
	for again in 2:
		var soft := PackedVector2Array()
		for i in count:
			var sum := Vector2.ZERO
			for k in range(-reach, reach + 1):
				sum += even[posmod(i + k, count)]
			soft.append(sum / (reach * 2 + 1))
		even = soft
	return even


static func _fit(points: PackedVector2Array) -> Dictionary:
	var n := points.size()
	var gaps := PackedFloat32Array()
	var bends := PackedFloat32Array()
	var whole := 0.0
	for i in n:
		var here := points[(i + 1) % n] - points[i]
		var next := points[(i + 2) % n] - points[(i + 1) % n]
		gaps.append(here.length())
		# On the map z points down, which makes a turn to the right positive.
		bends.append(here.angle_to(next))
		whole += bends[-1]
	var rounds := roundf(whole / TAU)
	if absf(rounds) > 1.0:
		return {}
	# Runs of road that bend the same way, starting from the calmest spot.
	var from := 0
	var calm := INF
	for i in n:
		var sum := 0.0
		for k in range(-6, 7):
			sum += absf(bends[posmod(i + k, n)])
		if sum < calm:
			calm = sum
			from = i
	var runs := []
	for j in n:
		var i := (from + j) % n
		var way := 0.0 if absf(bends[i]) < NEARLY_STRAIGHT * gaps[i] else signf(bends[i])
		if runs.is_empty() or runs[-1].way != way:
			runs.append({"way": way, "length": 0.0, "turn": 0.0})
		runs[-1].length += gaps[i]
		runs[-1].turn += bends[i]
	runs = _merge(runs)
	var pieces := []
	var off := rounds * TAU
	for run: Dictionary in runs:
		if run.way != 0.0:
			off -= run.turn
	for run: Dictionary in runs:
		if run.way == 0.0:
			pieces.append({"type": "straight", "length": maxf(run.length, TrackShaper.MIN_LENGTH)})
			continue
		var parts := ceili(absf(run.turn) / 3.3)
		for i in parts:
			var turn: float = rad_to_deg(run.turn) / parts
			var length := maxf(run.length / parts, absf(run.turn) / parts * EASY)
			pieces.append({"type": "turn", "length": length, "turn": turn, "bank": TrackShaper.lean_for(deg_to_rad(turn), length)})
	var turns := pieces.filter(func(p: Dictionary) -> bool: return p.type == "turn")
	if turns.is_empty():
		return {}
	for p: Dictionary in turns:
		p.turn += rad_to_deg(off) / turns.size()
	# The start line needs straight road on both sides of it.
	if pieces[0].type != "straight":
		pieces.push_front({"type": "straight", "length": 160.0})
	var first: Dictionary = pieces[0]
	first.length = maxf(first.length, 240.0)
	pieces.append({"type": "straight", "length": first.length / 2.0})
	first.length = first.length / 2.0
	var shaper := TrackShaper.new(pieces)
	if not shaper.join():
		return {}
	var done := uncross(shaper.segments)
	return {} if done.is_empty() else {"segments": done, "turn": Vector2(0, -1).angle_to(points[(from + 1) % n] - points[from])}


## Bits too short to matter go in with what is next to them.
static func _merge(runs: Array) -> Array:
	while runs.size() > 1:
		var least := -1
		for i in runs.size():
			var run: Dictionary = runs[i]
			var small: bool = run.length < 60.0 if run.way == 0.0 else absf(run.turn) < 0.14
			if small and (least < 0 or run.length < runs[least].length):
				least = i
		if least < 0:
			break
		var lost: Dictionary = runs.pop_at(least)
		var before: Dictionary = runs[least - 1] if least > 0 else runs[0]
		before.length += lost.length
		before.turn += lost.turn
		# What is left on either side may now be one and the same.
		if least > 0 and least < runs.size() and runs[least].way == before.way:
			var after: Dictionary = runs.pop_at(least)
			before.length += after.length
			before.turn += after.turn
	return runs


## Where the lap runs into itself, takes one of the roads over the other. Gives
## back the pieces, or [] if that can't be done.
static func uncross(pieces: Array) -> Array:
	for attempt in 8:
		var hit := crossing(pieces)
		if hit.is_empty():
			return pieces
		var better := []
		for index: int in [hit[1], hit[0]]:
			for height: float in [30.0, 45.0, -30.0]:
				if better.is_empty() and index != 0 and index != pieces.size() - 1:
					var next := _lift(pieces, index, height)
					if not next.is_empty() and crossing(next) != hit:
						better = next
		if better.is_empty():
			return []
		pieces = better
	return []


## Puts bridges where roads cross, and takes away the ones that aren't needed any
## more. Gives the pieces back as they were if it can't.
static func settle(pieces: Array) -> Array:
	if pieces.any(func(seg: Dictionary) -> bool: return seg.has("bridge")):
		var shaper := TrackShaper.new(pieces)
		for seg: Dictionary in shaper.segments:
			if seg.erase("bridge"):
				seg.erase("hill")
				if seg.type == "hill":
					seg["type"] = "straight"
		if shaper.join() and crossing(shaper.segments).is_empty():
			return shaper.segments
	var better := uncross(pieces)
	return pieces if better.is_empty() else better


## The two pieces that run into each other, or [].
static func crossing(pieces: Array) -> Array:
	var layout := TrackLayout.new()
	layout.segments = pieces
	layout.rebuild()
	return layout.find_overlap(Track.CLEARANCE) if layout.errors.is_empty() else [0, 0]


static func _lift(pieces: Array, index: int, height: float) -> Array:
	var seg: Dictionary = pieces[index]
	if TrackLayout.keeps_shape(seg) or seg.has("rise") or seg.length < absf(height) * 6.0:
		return []
	var shaper := TrackShaper.new(pieces)
	shaper.segments[index]["hill"] = height
	shaper.segments[index]["bridge"] = true
	if seg.type == "straight":
		shaper.segments[index]["type"] = "hill"
	return shaper.segments if shaper.join() else []


## A whole track made up on the spot: {weather, segments, turn}.
static func surprise(rng: RandomNumberGenerator) -> Dictionary:
	for attempt in 30:
		var corners := rng.randi_range(6, 10)
		var wide := rng.randf_range(0.7, 1.4)
		var size := rng.randf_range(560.0, 860.0)
		var knots := PackedVector2Array()
		for i in corners:
			var angle := TAU * (i + rng.randf_range(-0.28, 0.28)) / corners
			knots.append(Vector2(cos(angle) * wide, sin(angle) / wide) * size * rng.randf_range(0.5, 1.15))
		var line := PackedVector2Array()
		for i in corners:
			for k in 12:
				line.append(knots[i].cubic_interpolate(knots[(i + 1) % corners], knots[i - 1], knots[(i + 2) % corners], k / 12.0))
		var made := trace(line)
		if made.is_empty() or made.segments.size() < 7:
			continue
		var pieces: Array = made.segments
		for kind: Array in [[0.55, func() -> Dictionary: return TrackShaper.split()], [0.45, func() -> Dictionary: return {"type": "loop", "length": 520.0, "drift": 84.0}],
				[0.9, func() -> Dictionary: return TrackLayout.jump(["small", "medium", "large", "massive"][rng.randi_range(0, 3)])], [0.6, func() -> Dictionary: return TrackLayout.jump(["small", "medium"][rng.randi_range(0, 1)])]]:
			if rng.randf() < kind[0]:
				pieces = _with(pieces, kind[1].call(), rng)
		_dress(pieces, rng)
		return {"weather": Weather.KINDS.keys()[rng.randi() % Weather.KINDS.size()], "segments": pieces, "turn": made.turn}
	return {}


static func random_name(rng: RandomNumberGenerator) -> String:
	return "%s %s" % [FIRST_NAMES[rng.randi() % FIRST_NAMES.size()], LAST_NAMES[rng.randi() % LAST_NAMES.size()]]


static func random_scenery(rng: RandomNumberGenerator) -> Array:
	var kinds := Scenery.KINDS.keys()
	var first: String = kinds[rng.randi() % kinds.size()]
	var second: String = kinds[rng.randi() % kinds.size()]
	return [first] if first == second else [first, second]


## The lap with a piece added on one of its straights, or as it was if none has room.
static func _with(pieces: Array, piece: Dictionary, rng: RandomNumberGenerator) -> Array:
	var spots := range(1, pieces.size() - 1).filter(func(i: int) -> bool: return pieces[i].type == "straight")
	while not spots.is_empty():
		var i: int = spots.pop_at(rng.randi() % spots.size())
		var shaper := TrackShaper.new(pieces)
		if shaper.insert(i + 1, piece, pieces[i].length / 2.0) and crossing(shaper.segments).is_empty():
			return shaper.segments
	return pieces


## Energy strips, and some stretches without walls.
static func _dress(pieces: Array, rng: RandomNumberGenerator) -> void:
	var straights := range(1, pieces.size()).filter(func(i: int) -> bool: return pieces[i].type == "straight")
	straights.shuffle()
	for i: int in straights.slice(0, 2):
		pieces[i]["recharge"] = "left" if rng.randf() < 0.5 else "right"
	for i in range(1, pieces.size() - 1):
		if pieces[i].type in ["jump", "straight"] and rng.randf() < 0.35:
			pieces[i]["open"] = true
