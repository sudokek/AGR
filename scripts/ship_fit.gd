class_name ShipFit
## Makes a player's ship out of parts fit together: finds a place for its engines where
## no wing cuts through one or through its fire, and has the wings make room where the
## engines can't. Lengths are those of the part models.

## Clear air kept around an engine. Parts cut from the ready-made ships are bulkier, and get more
## of it wherever there is room.
const GAP := 0.03
const WIDE_GAP := 0.09
## How far behind an engine its fire reaches.
const FIRE := 4.3
## The fire of an engine ahead of the cockpit goes past the whole ship. This far behind the engine it
## still counts, and is so much thinner there.
const FAR_FIRE := 7.6
const FAR_THIN := 0.6
## So far along an engine it is measured anew: a rotor's blades are much wider than the pod ahead of
## them, and what is behind a big fan is much slimmer.
const WAIST := 0.58
## An engine goes no lower and no further out than this.
const LOWEST := -1.32
const WIDEST := 3.12
## How far a wing goes into the engine it is fixed to, so that they touch.
const HOLD := 0.08
## An engine is not as round as it is reckoned. A wing that would miss it by more than MISS, looked at
## up to so far from its foot, goes in to where the engine really is.
const MISS := 0.04
const MISS_FROM := 0.6
## The side of an engine is measured in squares: so high, as a share of its radius, and so many along it.
const RIM_HIGH := 0.12
const RIM_LONG := 40
## From here up the middle of a box is its roof.
const BOX_ROOF := 1.15
## How much of a wing shows beside any body, at least.
const SHOWN := 0.6
## Engines beside the body stay there: no more than this is worth moving them (m) before the wings
## make room and begin at their sides.
const MAKES_ROOM := 0.3
## Two engines on top of each other are at most so high from their middle that they don't touch, and
## moving one further than this from the other looks like a stilt, so it counts this much more.
const STACKED_HIGH := 0.52
const STILT := 0.2
const STILT_COST := 3.0
## They stand against a body at least so wide, and one that moves in over it comes no nearer to the
## middle than this.
const LEAST_SIDE := 0.7
const MIDDLE := 0.4
## One on the back is at most so high from its middle, this much over the body is its lowest, and
## what is further out than FAR_OUT never gets near it.
const BACK_HIGH := 0.7
const BACK_CLEAR := 0.42
const FAR_OUT := 2.3
## The front pair of stub fins ends before this.
const FRONT_FINS := -0.4
## How many steps an engine's outline is measured in, from its front to its end.
const STEPS := 10
## Half of how thick an arm is that ShipFit makes by itself, and how far it goes into the body.
const ARM_THICK := 0.09
const ARM_IN := 0.15
## How far along a wing the shoe reaches that holds the engine on its end.
const SHOE := 0.35
## The rim of a cockpit is what is below this on its model with nothing of it further down. It
## goes so far into the body, and can be moved down so far to get there. The armored one has
## small plates there that would be torn off.
const RIM := 0.15
const RIM_IN := 0.04
const RIM_MOST := 0.12
## How each cockpit sits on each body before that: how wide it is there, and how far its front
## and its back go down, which tilts it. tools/bake_seats.gd works it out.
const SEATS_FILE := "res://data/seats.json"
## Where the side wings begin and end on their models. Those cut from the ready-made ships
## say so themselves, in ShipBuild.WINGS.
const ROOTS := {"tall_tails": 0.45}
const TIPS := {"stub_fins": 2.0, "tall_tails": 1.4}
## The wings can sit this much higher or lower on the body.
const LIFTS: Array[float] = [0.0, 0.1, -0.1, 0.2]
const SIZES: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6]
## Where nothing of that gives an engine enough room, it stands so much further off the body, on an
## arm, before it gets any smaller (m).
const OUTS_AT_LAST: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8]
const OUTS: Array[float] = [0.0, 0.15, 0.3, 0.45]
## Of the fire of an engine that wings hold on to, so much of its size has to be free of them, of the
## engine itself so much, and so much of all of it of everything else.
const CORE := 0.6
const FOOT_CORE := 0.25
## By engine and wings: this engine is a thin shaft between its cylinders and its nozzle, so the foot of
## the rockets goes further in to reach it.
const THIN_CORE := {"pan_01 medusa_01": 0.2}
## Wings with big rings lying flat at their ends: where the middle of the front and of the rear one is
## and how big each is, front to back. They get smaller evenly, to no less than ROUND_LEAST.
const ROUND := {"aeolus_01": [-1.32, 1.05, 1.4, 0.97]}
const ROUND_LEAST := 0.65
## How far out a piece may begin that is fixed to the body, on wings where that isn't 1.25: Roc's
## feathers begin close to it and are all on the arm.
const HELD_FROM := {"roc_01": 0.74}
## Wings whose front pieces sweep back so far that they go around every kind of engine, not only
## around one with blades.
const SWEPT := ["sleipnir_01"]
## Wings whose front feet are so short that an engine only just touches them, how much of its length
## has to hold them at least, and how much it is when they move back for it.
const SHORT_FEET := ["demeter_01"]
const HELD_LEAST := 0.2
const HELD := 0.25
## Wings that are a bow with a foot in front and one at the back, and over what length that bends out
## to an engine with blades, where it ends instead of on the body.
const BOWS := ["selene_01"]
const BOW := 1.0
const CLEAR := 0.92
## Wings whose feet stand left and right on one big engine, on its shoulders.
const ASTRIDE := ["hoop"]
## How high the top of such wings is over the engine, at least.
const OVER_TOP := 0.6
## Pods are at least so thick, begin so far out, take along what begins this near to them, and are
## never made smaller than this share.
const POD_THICK := 0.3
const POD_FROM := 1.2
const POD_NEAR := 0.3
const POD_LEAST := 0.65
## Tails and wings on two posts make room for an engine on the back: so much further apart, and so
## much taller.
const APART: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]
const TALLER: Array[float] = [1.0, 1.15, 1.3, 1.45, 1.6, 1.8, 2.0, 2.2]
## Where the body is too narrow for that, what stands on it leans out instead, over this height.
const SPLAY_HIGH := 0.5
## From how low down a ring of wings gets taller. It can also lean forward, over such a height, so that
## what holds it in the middle stands on the engine and not in its fire.
const RING_LOW := -0.5
const RING_HIGH := 1.95
const LEANS: Array[float] = [0.0, 0.5, 1.0, 1.5]
## How high the foot of a fin is that stands on an engine: that much of it is meant to be in there.
const FOOT := 0.35
## How far behind the front of an engine a fin on it begins, and how short it may get for that.
const FOOT_IN := 0.12
const SHORTEST := 0.45

## Where noses and bodies meet (z), and the height of the middle of that joint. The last part of a
## nose is drawn in over such a length, and outlines are measured in so many directions.
const SEAM := -3.0
const SEAM_HIGH := -0.36
const DRAWN_IN := 1.3
const OUTLINE := 48
## How much of one big engine's inside the tail of a body may fill.
const INSIDE := 0.8
## The same for engines that are open in front all round their middle, so that air gets in.
const HOLLOW := {"ring": 0.42, "fan": 0.4}
## How much of one of those beside the body may be in it, as a share of its radius.
const SUNK := 0.25

## What an extra pays for every point of it in an engine or its fire, and for lying all in the wings,
## which is where it comes this near to them.
const IN_ENGINE := 1.0
const IN_WINGS := 12.0
const NEAR_WINGS := 0.2
## A hoop gets no taller than so many times what it was, unless it goes over an engine on the
## back: it looks right between two tails.
const HOOP_GROWN := 1.6

static var _fits := {}
static var _drawn_in := {}
static var _outlines := {}
static var _points := {}
static var _reach := {}
static var _tries := {}
static var _cockpits := {}
static var _seats := {}
static var _wings := {}
static var _lock := Mutex.new()


## The ship's engines as in MOUNTS, moved to where they fit, and what its wings do.
static func of(choice: Dictionary) -> Dictionary:
	var extra := extra_of(choice)
	var key := "%s %s %s %s %s" % [choice.mount, choice.wings, choice.engine, choice.body, extra]
	_lock.lock()
	if not _fits.has(key):
		if extra == ShipBuild.NO_EXTRA:
			_fits[key] = _find(choice)
		else:
			# Everything else stays as it is without one.
			var without := of(choice.merged({"extra": ShipBuild.NO_EXTRA}, true))
			_fits[key] = without.merged({"extra": _find_extra(choice, without)})
	var fit: Dictionary = _fits[key]
	_lock.unlock()
	return fit


## What a ship has on top of its wings. Ships from before there was anything like that have nothing.
static func extra_of(choice: Dictionary) -> String:
	return str(choice.get("extra", ShipBuild.NO_EXTRA))


## What is written down about wings or an extra.
static func _kind(id: String) -> Dictionary:
	return ShipBuild.WINGS[id] if ShipBuild.WINGS.has(id) else ShipBuild.EXTRAS[id]


## The triangles of the extra, fitted around the engines. None without one.
static func extra(choice: Dictionary) -> Array:
	var id := extra_of(choice)
	if id == ShipBuild.NO_EXTRA:
		return []
	return _wings_in(choice.merged({"wings": id}, true), ShipBuild._tris("extra_" + id), of(choice).extra)


## The wings' triangles, making room.
static func wings(choice: Dictionary, tris: Array) -> Array:
	return _wings_in(choice, tris, of(choice).wings)


static func _wings_in(choice: Dictionary, tris: Array, state: Dictionary) -> Array:
	if _kind(choice.wings).has("tip"):
		var all := []
		for piece: Dictionary in _wing_pieces(choice.wings):
			var by := _shift(piece, choice, state)
			all.append_array(_moved(piece.tris.map(func(i: int) -> Array: return tris[i]), func(at: Vector3) -> Vector3: return _own_point(at, state, by, _lift_of(piece, state))))
		return all
	if not ShipBuild.is_from_racer("body", choice.body):
		return _moved(tris, func(at: Vector3) -> Vector3: return _wing_point(at, choice.wings, state))
	# Their roots were made for longer tails than some of the racers' bodies have.
	var ends := -INF
	for at: Vector3 in _points_of("body_" + str(choice.body)):
		if at.x > 0.5 and at.y < 0.0:
			ends = maxf(ends, at.z)
	return _moved(tris, func(at: Vector3) -> Vector3:
		var to := _wing_point(at, choice.wings, state)
		if absf(at.x) < ROOTS.get(choice.wings, 0.8) + 0.05:
			to.z = minf(to.z, ends - 0.1)
		return to)


## The nose's triangles. The end of one cut from a ready-made ship is drawn in to the outline that
## the body begins with, or it would stand out around a narrower one like a lid.
static func nose(choice: Dictionary) -> Array:
	if not ShipBuild.is_from_racer("nose", choice.nose):
		return ShipBuild._tris("nose_" + str(choice.nose))
	return _kept_as("nose %s %s" % [choice.nose, choice.body], func() -> Array:
		var outline := _outline_of(str(choice.body))
		return _moved(ShipBuild._tris("nose_" + str(choice.nose)), func(at: Vector3) -> Vector3:
			var share := smoothstep(SEAM - DRAWN_IN, SEAM - 0.02, at.z)
			var off := Vector2(at.x, at.y - SEAM_HIGH)
			var most := _out_to(outline, off)
			if share == 0.0 or off.length() <= most:
				return at
			off = off.limit_length(lerpf(off.length(), most, share))
			return Vector3(off.x, off.y + SEAM_HIGH, at.z)))


## The body's triangles. Under one big engine, the tail of one cut from a ready-made ship is drawn in
## and ends inside the engine, or it would come out through its sides.
static func body(choice: Dictionary) -> Array:
	var file := "body_" + str(choice.body)
	if choice.mount != "one_big_one" or not ShipBuild.is_from_racer("body", choice.body):
		return ShipBuild._tris(file)
	var engine: Array = of(choice).engines[0]
	return _kept_as("body %s %s %.2f" % [choice.body, choice.engine, engine[4]], func() -> Array:
		var reach := _reach_of(choice.engine)
		var front: float = engine[2] + (reach.front + 0.5) * engine[3]
		var middle := Vector2(0.0, engine[1] + (reach.high + reach.low) * 0.5 * engine[4])
		var room: Vector2 = Vector2(reach.sides[1], (reach.high - reach.low) * 0.5) * engine[4] * INSIDE
		if HOLLOW.has(choice.engine):
			room = Vector2.ONE * float(HOLLOW[choice.engine]) * engine[4]
		# All of it bends at the same places, or what lies on the hull would come off it.
		var bends := [0.9, 0.67, 0.44, 0.21, 0.0, -0.25].map(func(ahead: float) -> float: return front - ahead)
		return _moved(_cut_at(ShipBuild._tris(file), bends), func(at: Vector3) -> Vector3:
			var share := smoothstep(front - 0.9, front + 0.25, at.z)
			if share == 0.0:
				return at
			var off: Vector2 = (Vector2(at.x, at.y) - middle) / room
			off = off.limit_length(lerpf(maxf(off.length(), 1.0), 1.0, share)) * room + middle
			return Vector3(off.x, off.y, at.z if at.z < front + 0.25 else front + 0.25 + (at.z - front - 0.25) * 0.3)))


## How far a body reaches at its front in each direction, from the middle of the joint.
static func _outline_of(kind: String) -> PackedFloat32Array:
	if not _outlines.has(kind):
		var found := PackedFloat32Array()
		found.resize(OUTLINE)
		for at: Vector3 in points_on(ShipBuild._tris("body_" + kind), 0.05):
			if at.z > SEAM + 0.45:
				continue
			for x: float in [at.x, -at.x]:
				var off := Vector2(x, at.y - SEAM_HIGH)
				var i := posmod(roundi(off.angle() / TAU * OUTLINE), OUTLINE)
				found[i] = maxf(found[i], off.length())
		_outlines[kind] = found
	return _outlines[kind]


static func _out_to(outline: PackedFloat32Array, off: Vector2) -> float:
	var at := fposmod(off.angle() / TAU * OUTLINE, OUTLINE)
	var i := int(at)
	return lerpf(outline[i % OUTLINE], outline[(i + 1) % OUTLINE], at - i)


static func _kept_as(key: String, make: Callable) -> Array:
	_lock.lock()
	if not _drawn_in.has(key):
		_drawn_in[key] = make.call()
	var tris: Array = _drawn_in[key]
	_lock.unlock()
	return tris


## The cockpit's triangles at its seat, its rim let down onto the nose and the body wherever they
## fall away under it. `from` is where they count from.
static func cockpit(choice: Dictionary, from := Vector3.ZERO) -> Array:
	var key := "%s %s %s" % [choice.cockpit, choice.body, choice.nose]
	_lock.lock()
	if not _cockpits.has(key):
		var seat: Vector3 = ShipBuild.BODIES[choice.body].seat
		var under: Array = ShipBuild._tris("body_" + str(choice.body)) + nose(choice)
		var downs := {}
		var whole := ShipBuild._tris("cockpit_" + str(choice.cockpit))
		var lowest := {}
		for at: Vector3 in points_on(whole, 0.05):
			var spot := Vector2(at.x, at.z).snapped(Vector2(0.1, 0.1))
			lowest[spot] = minf(lowest.get(spot, INF), at.y)
			spot.x = -spot.x
			lowest[spot] = minf(lowest.get(spot, INF), at.y)
		var sits := seat_of(choice.body, choice.cockpit)
		var front := INF
		var back := -INF
		for tri: Array in whole:
			for corner: Array in tri:
				front = minf(front, corner[0].z)
				back = maxf(back, corner[0].z)
		_cockpits[key] = _moved(whole, func(at: Vector3) -> Vector3:
			var to := at + seat
			to.x *= sits.x
			to.y -= lerpf(sits.y, sits.z, inverse_lerp(front, back, at.z))
			if choice.cockpit == "armoured" or at.y >= RIM or lowest.get(Vector2(at.x, at.z).snapped(Vector2(0.1, 0.1)), at.y) < at.y - 0.12:
				return to
			var spot := Vector2(to.x, to.z).snapped(Vector2(0.02, 0.02))
			if not downs.has(spot):
				downs[spot] = _top_at(under, to.x, to.z) - RIM_IN
				if downs[spot] == -INF:
					# Out over an open frame, it only goes down a little.
					downs[spot] = seat.y
			to.y = minf(to.y, maxf(downs[spot], to.y - RIM_MOST))
			return to)
	var tris: Array = _cockpits[key]
	_lock.unlock()
	return tris if from == Vector3.ZERO else _moved(tris, func(at: Vector3) -> Vector3: return at - from)


## How a cockpit sits on a body: [how wide, down in front, down at the back].
static func seat_of(body: String, kind: String) -> Vector3:
	if _seats.is_empty():
		var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(SEATS_FILE)) if FileAccess.file_exists(SEATS_FILE) else null
		_seats = kept if kept is Dictionary else {"": {}}
	var sits: Array = _seats.get(body, {}).get(kind, [1.0, 0.0, 0.0])
	return Vector3(sits[0], sits[1], sits[2])


## How high the topmost of these is at a spot, seen from above, or -INF where there is nothing.
static func _top_at(tris: Array, x: float, z: float) -> float:
	var top := -INF
	for tri: Array in tris:
		var a: Vector3 = tri[0][0]
		var b: Vector3 = tri[1][0]
		var c: Vector3 = tri[2][0]
		if x < minf(a.x, minf(b.x, c.x)) or x > maxf(a.x, maxf(b.x, c.x)) or z < minf(a.z, minf(b.z, c.z)) or z > maxf(a.z, maxf(b.z, c.z)):
			continue
		var whole := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(whole) < 0.000001:
			continue
		var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / whole
		var v := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / whole
		if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
			top = maxf(top, a.y * u + b.y * v + c.y * (1.0 - u - v))
	return top


## The arms' triangles, reaching to where the engines are.
static func arms(choice: Dictionary, tris: Array) -> Array:
	var fit := of(choice)
	var from: Array = ShipBuild.MOUNTS[choice.mount].engines[0]
	var to: Array = fit.engines[0]
	var by := Vector3(to[0] - from[0], to[1] - from[1] - (ShipBuild.BODIES[choice.body].back if from[0] == 0.0 else 0.0), to[2] - from[2])
	return _moved(tris, func(at: Vector3) -> Vector3:
		if from[0] == 0.0:
			return at + by * clampf((at.y - 0.25) / 0.65, 0.0, 1.0)
		var share := clampf((absf(at.x) - 0.6) / (from[0] - 0.6), 0.0, 1.0)
		return at + Vector3(by.x * signf(at.x), by.y, 0.0) * share)


## What holds engines that hang beside the body or on the ends of the wings, as triangles for both
## sides: a flat arm to each that doesn't touch the body, and a shoe on the end of each wing. They are
## in the color of the other arms.
static func struts(choice: Dictionary) -> Array:
	var reach := _reach_of(choice.engine)
	var on_tips: bool = choice.mount == "wingtips"
	var around: Array = points_on(wings(choice, ShipBuild._tris("wings_" + str(choice.wings))), 0.1) if on_tips else _points_of("body_" + str(choice.body))
	var all := []
	for engine: Array in of(choice).engines:
		var middle := Vector2(engine[0], engine[1] + (reach.high + reach.low) * 0.5 * engine[4])
		var from: float = engine[2] + engine[3] * 0.3
		var to: float = engine[2] + engine[3] * 0.65
		# The nearest of it along the whole of the arm, so that it is held at both ends.
		var near := Vector2.ZERO
		var least := INF
		for at: Vector3 in around:
			if at.z > from and at.z < to and middle.distance_to(Vector2(at.x, at.y)) < least:
				least = middle.distance_to(Vector2(at.x, at.y))
				near = Vector2(at.x, at.y)
		var thick: float = minf(reach.middle, reach.high) * engine[4]
		if least == INF or not on_tips and least < thick * 0.95:
			continue
		var end := near + (near - middle).normalized() * ARM_IN
		if on_tips:
			end = _along_wing(around, near, middle, from, to)
			if end == Vector2.INF:
				continue
		all.append_array(_arm(middle + (end - middle).normalized() * thick * 0.6, end, from, to))
	return all


## Where a shoe on the end of a wing ends: so far along the wing from where it meets the engine.
static func _along_wing(wing: Array, near: Vector2, middle: Vector2, from: float, to: float) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for at: Vector3 in wing:
		var spot := Vector2(at.x, at.y)
		if at.z > from and at.z < to and absf(spot.distance_to(near) - SHOE) < 0.1 and spot.distance_to(middle) > near.distance_to(middle) + SHOE * 0.5:
			sum += spot
			count += 1
	return sum / count if count else Vector2.INF


## A flat arm between two places seen from behind, for both sides, that long.
static func _arm(begin: Vector2, end: Vector2, from: float, to: float) -> Array:
	var look: Vector2 = ShipBuild._tris("mount_straight_arms")[0][0][2]
	var all := []
	var up := (end - begin).normalized().orthogonal() * ARM_THICK
	var edge: Array[Vector3] = []
	for one: Vector2 in [Vector2(from, 0), Vector2(from + 0.3, 1), Vector2(to - 0.2, 1), Vector2(to, 0), Vector2(to - 0.2, -1), Vector2(from + 0.3, -1)]:
		edge.append(Vector3(up.x * one.y, up.y * one.y, one.x))
	for side: float in [1.0, -1.0]:
		for i in edge.size():
			var a := edge[i] + Vector3(begin.x, begin.y, 0.0)
			var b := edge[(i + 1) % edge.size()] + Vector3(begin.x, begin.y, 0.0)
			var c := edge[(i + 1) % edge.size()] + Vector3(end.x, end.y, 0.0)
			var d := edge[i] + Vector3(end.x, end.y, 0.0)
			var out := (edge[i] + edge[(i + 1) % edge.size()]) * 0.5 - Vector3(0.0, 0.0, (from + to) * 0.5)
			for tri: Array in [[a, b, c], [a, c, d]]:
				all.append(_facing(tri, out, side, look))
	return all


## One flat triangle that is seen from the side `out` points to, on the right or the left.
static func _facing(tri: Array, out: Vector3, side: float, look: Vector2) -> Array:
	var flip := Vector3(side, 1.0, 1.0)
	var a: Vector3 = tri[0] * flip
	var b: Vector3 = tri[1] * flip
	var c: Vector3 = tri[2] * flip
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(out * flip) < 0.0:
		return [[a, -normal, look], [c, -normal, look], [b, -normal, look]]
	return [[a, normal, look], [b, normal, look], [c, normal, look]]


static func _find(choice: Dictionary) -> Dictionary:
	var reach := _reach_of(choice.engine)
	if choice.mount == "wingtips":
		return _on_tips(choice, reach)
	var engines := start_of(choice, reach)
	if choice.mount == "one_big_one":
		# It takes the end of the body, so the wings begin at its sides.
		var roof: float = 1.22 if choice.wings == "box" else _kind(choice.wings).get("roof", INF)
		engines[0][4] = minf(engines[0][4], (roof - engines[0][1]) / reach.high)
		return {"engines": engines, "wings": _outside(engines, reach)}
	var bulky: bool = ShipBuild.is_from_racer("wings", choice.wings) or ShipBuild.is_from_racer("body", choice.body)
	var found := {"cost": INF}
	var known := {}
	for at_last: bool in [false, true]:
		for gap: float in ([WIDE_GAP, GAP] if bulky else [GAP]):
			if found.cost == INF:
				found = _find_room(choice, engines, reach, at_last, gap, known)
	return found


## How an extra goes around the engines, which stay where they are. All of them stand on posts, which
## get longer until it is clear of them, of their fire and of the wings.
static func _find_extra(choice: Dictionary, fit: Dictionary) -> Dictionary:
	var own: Dictionary = choice.merged({"wings": extra_of(choice)}, true)
	var engines: Array = fit.engines
	var reach := _reach_of(choice.engine)
	var on_back: bool = choice.mount == "on_its_back"
	var states := []
	if on_back and _kind(own.wings).has("roof"):
		for taller in TALLER:
			for lean in LEANS:
				states.append({"lift": 0.0, "cost": (taller - 1.0) * 0.5 + lean * 0.1, "ring": taller, "lean": lean, "on": engines[0], "reach": reach})
	elif on_back:
		for forward: float in [0.0, 0.3, 0.6, 0.9, 1.2]:
			states.append(_outside(engines, reach).merged({"cost": forward * 0.1, "back": true, "forward": forward}))
	else:
		states.append(_outside(engines, reach).merged({"cost": 0.0}))
	var grown := []
	for state: Dictionary in states:
		for taller in TALLER:
			if taller > HOOP_GROWN and _kind(own.wings).has("roof"):
				break
			grown.append(state.merged({"grow": taller, "cost": state.cost + (taller - 1.0) * 0.5}, true))
	states = grown
	states.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	# Where the wings are.
	var taken := {}
	for at: Vector3 in points_on(_wings_in(choice, ShipBuild._tris("wings_" + str(choice.wings)), fit.wings)):
		taken[Vector3i((at / NEAR_WINGS).round())] = true
	var best := {}
	var least := INF
	for state: Dictionary in states:
		if state.cost >= least:
			break
		var all := _wings_at(own, engines, state)
		var cost: float = state.cost
		for engine: Array in engines:
			for some: Array in [[all[1], CORE], [all[0], CLEAR]]:
				var core := engine.duplicate()
				core[4] *= some[1]
				var seen := _seen(core, some[0], reach)
				if some[1] == CORE:
					# Their foot is meant to be in it, only not up to its middle.
					var foot := engine.duplicate()
					foot[4] *= FOOT_CORE
					cost += hits(foot, seen.slice(0, 2), choice.engine, reach, 0.0, 99) * IN_ENGINE
					seen[0] = PackedVector2Array()
					seen[1] = PackedVector2Array()
				cost += hits(core, seen, choice.engine, reach, 0.0, 99) * IN_ENGINE
		var near := 0
		for some: Array in all:
			for at: Vector3 in some:
				if taken.has(Vector3i((at / NEAR_WINGS).round())):
					near += 1
		cost += IN_WINGS * near / maxi(all[0].size() + all[1].size(), 1)
		if cost < least:
			least = cost
			best = state
	return best


## Where the engines are before anything is in their way.
static func start_of(choice: Dictionary, reach: Dictionary) -> Array:
	var body: Dictionary = ShipBuild.BODIES[choice.body]
	var engines: Array = []
	var high: float = (reach.high - reach.low) * 0.5
	for engine: Array in ShipBuild.MOUNTS[choice.mount].engines:
		var one := engine.duplicate()
		if choice.mount in ShipBuild.BESIDE:
			one[0] += body.side
			if choice.mount == "stacked":
				one[4] = minf(one[4], STACKED_HIGH / high)
				# Close to a body that is slimmer up there than the widest one.
				one[0] = minf(one[0], maxf(_wide_of(choice.body, one[1], one[2], one[2] + one[3]), LEAST_SIDE) + reach.halves[0].x * one[4] - HOLD)
			if reach.hollow:
				# The body keeps out of its open front.
				var side := _wide_of(choice.body, one[1], one[2], one[2] + one[3])
				one[0] = maxf(one[0], side + (reach.wide - SUNK) * one[4])
		elif choice.mount == "on_its_back":
			one[4] = minf(one[4], BACK_HIGH / high)
			one[1] = body.back + BACK_CLEAR - reach.low * one[4]
		if reach.bladed and (choice.mount in ShipBuild.BESIDE or choice.mount == "on_its_back"):
			# Its blades turn behind the body.
			var ends := -INF
			for at: Vector3 in _points_of("body_" + str(choice.body)):
				ends = maxf(ends, at.z)
			one[2] = maxf(one[2], ends - WAIST * one[3])
		engines.append(one)
	return engines


## Tries every height of the wings, and wings that begin at the engines, and takes what moves
## things least, with this much clear air around the engines. `at_last` is for where that finds
## nothing: see OUTS_AT_LAST. `known` keeps where the wings are from one try to the next.
static func _find_room(choice: Dictionary, engines: Array, reach: Dictionary, at_last: bool, gap: float, known: Dictionary) -> Dictionary:
	var on_arms: bool = choice.mount in ["straight_arms", "swept_arms", "out_front"]
	var hull: Array = _points_of("body_" + str(choice.body)) if on_arms or at_last else []
	var states := []
	for lift in LIFTS:
		# The sides of a racer's body needn't reach as far down as those the wings were made for.
		if lift >= 0.0 or not ShipBuild.is_from_racer("body", choice.body):
			states.append({"lift": lift, "cost": absf(lift) * 2.0})
	if choice.mount in ShipBuild.BESIDE:
		for out: float in (OUTS_AT_LAST if at_last else OUTS):
			for size: float in (SIZES if at_last else [1.0]):
				var moved := engines.map(func(engine: Array) -> Array: return [engine[0] + out, engine[1], engine[2], engine[3], engine[4] * size])
				states.append(_outside(moved, reach).merged({"cost": MAKES_ROOM + out + (1.0 - size) * 3.0}))
	elif choice.mount == "on_its_back" and _kind(choice.wings).has("roof") and _kind(choice.wings).has("high"):
		# A ring around the end of the body is one whole: all of it gets taller.
		for taller in TALLER:
			for lean in LEANS:
				states.append({"lift": 0.0, "cost": 0.05 + (taller - 1.0) * 0.5 + lean * 0.1, "ring": taller, "lean": lean})
	elif choice.mount == "on_its_back" and _kind(choice.wings).has("tip"):
		# A fin in the middle goes on top of the engine, as far forward as it takes to keep out of its fire.
		for forward: float in [0.0, 0.3, 0.6, 0.9, 1.2]:
			states.append(_outside(engines, reach).merged({"cost": 0.1 + forward * 0.1, "back": true, "forward": forward}))
	if choice.mount == "on_its_back":
		for apart in APART:
			for taller in TALLER:
				if apart + taller > 1.0:
					states.append({"lift": 0.0, "cost": 0.05 + apart * 0.5 + (taller - 1.0) * 0.5, "apart": apart, "tall" if choice.wings == "box" else "taller": taller})
	var best := {}
	var least := INF
	for number in states.size():
		var state: Dictionary = states[number]
		var cost: float = state.cost
		if cost >= least:
			continue
		var key := number + (1000 if at_last and choice.mount in ShipBuild.BESIDE else 0)
		if not known.has(key):
			known[key] = _wings_at(choice, engines, state)
		var solid: Array = hull + known[key][0]
		# What holds on to the engines.
		var held: Array = known[key][1]
		if state.has("beside"):
			# These hold on to the engines, which stay where they are.
			var clear := cost < least
			for engine: Array in state.beside:
				for some: Array in ([[held, 0.5], [solid, 0.75]] if at_last else [[held, CORE], [solid, CLEAR]]):
					var core := engine.duplicate()
					core[4] *= some[1]
					var seen := _seen(core, some[0], reach)
					if some[0] == held:
						# Their foot is meant to be in it, only not up to its middle.
						var foot := engine.duplicate()
						foot[4] *= THIN_CORE.get("%s %s" % [choice.engine, choice.wings], FOOT_CORE)
						clear = clear and hits(foot, seen.slice(0, 2), choice.engine, reach, 0.0) == 0
						seen[0] = PackedVector2Array()
						seen[1] = PackedVector2Array()
					clear = clear and hits(core, seen, choice.engine, reach, 0.0) == 0
			if clear:
				least = cost
				best = {"engines": state.beside, "wings": state, "cost": cost}
			continue
		var placed := []
		for i in engines.size():
			var way := 0 if engines.size() == 1 else 1 if i == 0 else -1
			var place := _place(engines[i], solid, choice.engine, reach, _steps(on_arms, at_last, way != 0, choice.mount == "on_its_back"), way, least - cost, gap)
			if place.is_empty():
				break
			cost += place.cost
			placed.append(place.engine)
		if placed.size() == 2 and (ShipBuild.is_from_racer("wings", choice.wings) or ShipBuild.is_from_racer("body", choice.body)):
			# Two that belong together are of one size.
			var small: float = minf(placed[0][4], placed[1][4])
			for engine: Array in placed:
				engine[4] = small
		if placed.size() == 2:
			for i in 2:
				if absf(placed[i][1] - engines[i][1]) > STILT:
					_closer(placed[i], engines[i][1], solid, _points_of("body_" + str(choice.body)), choice.engine, reach, gap)
		if placed.size() == engines.size() and cost < least:
			least = cost
			var stands := {}
			if state.has("ring"):
				stands = {"on": placed[0], "reach": reach}
			elif choice.mount == "on_its_back" and choice.wings == "box":
				stands = {"post": placed[0], "reach": reach}
			best = {"engines": placed, "wings": state.merged(stands), "cost": cost}
	return best if best else {"engines": engines, "wings": {"lift": 0.0}, "cost": INF}


## Where all of the wings is then: what an engine has to keep out of, and what holds on to one.
static func _wings_at(choice: Dictionary, engines: Array, state: Dictionary) -> Array:
	var solid := []
	var held := []
	var on_back: bool = choice.mount == "on_its_back"
	var ends: float = engines[0][2] + engines[0][3]
	if _kind(choice.wings).has("tip"):
		for piece: Dictionary in _wing_pieces(choice.wings):
			var by := _shift(piece, choice, state)
			var lift := _lift_of(piece, state)
			var to_held: bool = by.has("to_root") and not by.has("ahead")
			for at: Vector3 in piece.points:
				# Nothing out there gets near an engine in the middle.
				if on_back and absf(at.x) > FAR_OUT:
					continue
				var to := _own_point(at, state, by, lift)
				# The foot of a fin that stands on the engine is meant to be in it.
				if state.has("ring") and absf(at.x) < 0.3 and to.z <= ends:
					continue
				if not by.has("on") or to.z > by.on[2] + by.on[3] or absf(at.x) >= 0.3 and at.y > by.foot:
					(held if to_held else solid).append(to)
	else:
		for at: Vector3 in _points_of("wings_" + str(choice.wings)):
			# The post in the middle of a box ends on the engine under it, and its roof is over that.
			if not on_back or choice.wings != "box" or at.x >= 0.3 or at.y > BOX_ROOF or at.z > ends:
				(held if state.has("beside") else solid).append(_wing_point(at, choice.wings, state))
	return [solid, held]


## The nearest place for an engine where nothing is in its way. way is 1 for one that
## may only go up and -1 for one that may only go down.
static func _place(engine: Array, solid: Array, kind: String, reach: Dictionary, steps: Array, way: int, most: float, gap: float) -> Dictionary:
	var seen := _seen(engine, solid, reach)
	for step: Array in steps:
		if step[0] >= most:
			break
		if step[2] * way < 0.0:
			continue
		var moved := engine.duplicate()
		moved[0] += step[1]
		moved[1] += step[2]
		moved[4] *= step[3]
		var wide: float = reach.wide * moved[4]
		if engine[2] < SEAM and step[1] < 0.0:
			# The nose is there.
			continue
		if engine[0] > 0.0 and moved[0] + wide > maxf(WIDEST, engine[0] + reach.wide * engine[4]):
			continue
		if moved[1] + reach.low * moved[4] < minf(LOWEST, 0.0):
			continue
		if hits(moved, seen, kind, reach, gap) == 0:
			return {"engine": moved, "cost": step[0]}
	return {}


## Moves an engine that went up or down past the wings in to the body and back to the height it had,
## as far as there is room, so that it isn't on a stalk.
static func _closer(engine: Array, high: float, solid: Array, hull: Array, kind: String, reach: Dictionary, gap: float) -> void:
	var on_wings := _seen(engine, solid, reach)
	var on_hull := _seen(engine, hull, reach)
	for i: int in [0, 1]:
		while engine[0] - reach.wide * engine[4] > MIDDLE if i == 0 else absf(engine[1] - high) > 0.05:
			var next := engine.duplicate()
			next[i] += -0.05 if i == 0 else 0.05 * signf(high - engine[1])
			if hits(next, on_wings, kind, reach, gap) > 0 or hits(next, on_hull, kind, reach, 0.0) > 0:
				break
			engine[i] = next[i]


## Every move an engine can make, the smallest first: [cost, x, y, size].
static func _steps(sideways: bool, at_last := false, stacked := false, on_back := false) -> Array:
	var key := [sideways, at_last, stacked, on_back]
	if not _tries.has(key):
		var all := []
		for size in SIZES:
			for up in range(-14, 31):
				for out in (range(-5 if sideways else 0, 9) if at_last else range(-5, 5) if sideways else range(0, 5) if stacked else [0]):
					var x: float = out * 0.1
					var y: float = up * 0.05
					all.append([absf(x) * (0.8 if at_last else 1.5) + absf(y) + (maxf(absf(y) - STILT, 0.0) * STILT_COST if stacked or on_back else 0.0) + (1.0 - size) * (5.0 if at_last else 3.0), x, y, size])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_tries[key] = all
	return _tries[key]


## What stands along the way of an engine's two halves and along that of its fire, seen from behind.
## The fire of one ahead of the cockpit has a second half too.
static func _seen(engine: Array, solid: Array, reach: Dictionary) -> Array[PackedVector2Array]:
	var front: float = engine[2] + (reach.front + 0.5) * engine[3]
	var back: float = engine[2] + engine[3]
	var ends: Array[float] = [engine[2] + WAIST * engine[3], back, back + FIRE]
	if engine[2] < SEAM:
		ends.append(back + FAR_FIRE)
	var spots := ends.map(func(_to: float) -> Dictionary: return {})
	for at: Vector3 in solid:
		if at.z < front:
			continue
		for i in ends.size():
			if at.z <= ends[i]:
				var spot := Vector2(at.x, at.y)
				spots[i][spot.snapped(Vector2(0.05, 0.05))] = spot
				break
	var found: Array[PackedVector2Array] = []
	for some: Dictionary in spots:
		found.append(PackedVector2Array(some.values()))
	return found


## How many of these are in the engine, in its fire or nearer than `gap` to them. With 1 as the most
## to find it stops at the first.
static func hits(engine: Array, seen: Array[PackedVector2Array], kind: String, reach: Dictionary, gap := GAP, most := 1) -> int:
	var part: Dictionary = ShipBuild.ENGINES[kind]
	var r: float = engine[4]
	var found := 0
	for i in seen.size():
		var size: Vector2 = part.flame * r * (1.0 if i == 2 else FAR_THIN) + Vector2(gap, gap)
		var middle := Vector2(engine[0], engine[1] - part.get("low", 0.0) * r)
		var square := false
		if i < 2:
			# How wide and how high and low this half is.
			var half: Vector3 = reach.halves[i]
			size = Vector2(half.x * r + gap, (half.y - half.z) * 0.5 * r + gap)
			middle = Vector2(engine[0], engine[1] + (half.y + half.z) * 0.5 * r)
			square = half.x > half.y * 1.5 or reach.boxy and gap > GAP
		for at in seen[i]:
			var off := (at - middle) / size
			off *= off
			if square:
				off *= off
			if off.x + off.y < 1.0:
				found += 1
				if found >= most:
					return found
	return found


## Wings that begin at the outer sides of the engines.
static func _outside(engines: Array, reach: Dictionary) -> Dictionary:
	return {"lift": 0.0, "beside": engines, "reach": reach}


## The engines hold on to the ends of the wings.
static func _on_tips(choice: Dictionary, reach: Dictionary) -> Dictionary:
	var r := ShipBuild.TIP_RADIUS
	var long := ShipBuild.TIP_LENGTH
	var wide: float = reach.wide
	match choice.wings:
		"double":
			# Between the two.
			r = minf(0.55 / ((reach.high - reach.low) * 0.5), 0.6 / wide)
			return {"engines": [[WIDEST - wide * r, 0.03 - (reach.high + reach.low) * 0.5 * r, 0.6, long, r]], "wings": {"lift": 0.0}}
		"box":
			return {"engines": [[2.99 - wide * r, 0.2, 0.2, long, r]], "wings": {"lift": 0.0}}
		"stub_fins":
			return {"engines": [[2.0 + wide * r - HOLD, -0.4, 1.1, long, r]], "wings": {"lift": 0.0}}
		"tall_tails":
			return {"engines": [[1.4, 1.46 - reach.low * r - HOLD, 1.85, long, r]], "wings": {"lift": 0.0, "tall": 0.75}}
	var tip: Vector3 = {
		"drooping": Vector3(3.05, -0.95, 2.4), "upturned": Vector3(3.05, 0.8, 2.4),
		"swept_back": Vector3(3.1, -0.4, 2.8), "swept_forward": Vector3(3.1, -0.4, -1.3)}.get(choice.wings, _kind(choice.wings).get("tip", Vector3(3.0, -0.4, 2.0)))
	var x := WIDEST - wide * r
	if _kind(choice.wings).has("tip"):
		tip.x = _tip_of(choice)
		# Short ones needn't be made shorter still.
		x = minf(WIDEST - wide * r, tip.x + wide * r - HOLD)
	var state := {"lift": 0.0, "narrow": (x - wide * r + HOLD - 0.8) / (tip.x - 0.8), "tall": 0.55 if choice.wings == "drooping" else 1.0}
	var high: float = tip.y if _kind(choice.wings).has("tip") else _wing_point(tip, choice.wings, state).y
	return {"engines": [[x, high, tip.z - long * 0.5, long, r]], "wings": state}


## The pieces of wings cut from a ready-made ship: which triangles each has, points all over its
## right side, where it begins and from what height to what height, how low it reaches and how far out it does there, and which piece it
## is fixed to, if not to the body.
static func _wing_pieces(kind: String) -> Array:
	if _wings.has(kind):
		return _wings[kind]
	var tris := ShipBuild._tris(("extra_" if ShipBuild.EXTRAS.has(kind) else "wings_") + kind)
	var parent := {}
	var top := func(key: Vector3i) -> Vector3i:
		while parent[key] != key:
			key = parent[key]
		return key
	for tri: Array in tris:
		var first := Vector3i.ZERO
		for i in 3:
			var key := Vector3i((tri[i][0] * 500.0).round())
			if not parent.has(key):
				parent[key] = key
			if i == 0:
				first = top.call(key)
			else:
				parent[top.call(key)] = first
	var found := {}
	for i in tris.size():
		var key: Vector3i = top.call(Vector3i((tris[i][0][0] * 500.0).round()))
		if not found.has(key):
			found[key] = {"tris": [], "root": INF, "points": [], "from": Vector3.ZERO, "front": INF, "back": -INF, "low": INF, "feet": INF, "under": INF, "over": -INF, "top": -INF, "begins": INF, "ends": -INF, "end": 0.0}
		found[key].tris.append(i)
	var pieces := found.values()
	for piece: Dictionary in pieces:
		var own: Array = piece.tris.map(func(i: int) -> Array: return tris[i])
		piece.all = points_on(own.map(func(tri: Array) -> Array: return tri.map(func(corner: Array) -> Array: return [corner[0] * Vector3(signf(tri[0][0].x + tri[1][0].x + tri[2][0].x + 0.0001), 1.0, 1.0)])))
		piece.points = points_on(own)
		for at: Vector3 in piece.all:
			piece.root = minf(piece.root, absf(at.x))
		var near: Array = piece.all.filter(func(at: Vector3) -> bool: return absf(at.x) < piece.root + 0.06)
		for at: Vector3 in near:
			piece.from += Vector3(absf(at.x), at.y, at.z) / near.size()
			piece.front = minf(piece.front, at.z)
			piece.back = maxf(piece.back, at.z)
			piece.under = minf(piece.under, at.y)
			piece.over = maxf(piece.over, at.y)
		for at: Vector3 in piece.all:
			piece.low = minf(piece.low, at.y)
			piece.top = maxf(piece.top, at.y)
			piece.begins = minf(piece.begins, at.z)
			piece.end = maxf(piece.end, absf(at.x))
			piece.ends = maxf(piece.ends, at.z)
		for at: Vector3 in piece.all:
			if at.y < piece.low + 0.1:
				piece.feet = minf(piece.feet, absf(at.x))
	# What begins further out, or is only a detail, goes with the piece that it is on.
	var held: Array = pieces.filter(func(piece: Dictionary) -> bool: return piece.root < HELD_FROM.get(kind, 1.25) and piece.low < 0.5 and piece.tris.size() >= 20)
	if held.is_empty():
		# A plain slab with few faces carries them.
		held = pieces.filter(func(piece: Dictionary) -> bool: return piece.root >= 0.3 and piece.root < 1.25 and piece.low < 0.5 and piece.tris.size() >= 12)
	for piece: Dictionary in pieces:
		if piece in held or held.is_empty():
			continue
		var least := INF
		for other: Dictionary in held:
			for a: Vector3 in piece.all.slice(0, 40):
				for b: Vector3 in other.all:
					if a.distance_squared_to(b) < least:
						least = a.distance_squared_to(b)
						piece.on = other
	for piece: Dictionary in held:
		# What hangs far out on it and is as thick as a pod keeps its shape. All of that moves as one.
		var pod := AABB()
		var thick := false
		for other: Dictionary in pieces:
			if other.get("on") == piece and other.root > POD_FROM:
				if not _is_thick(other.all):
					continue
				var box := AABB(Vector3(absf(other.all[0].x), other.all[0].y, 0.0), Vector3.ZERO)
				for at: Vector3 in other.all:
					box = box.expand(Vector3(absf(at.x), at.y, 0.0))
				thick = true
				pod = box if pod == AABB() else pod.merge(box)
		if thick:
			piece.pod = pod
		piece.riders = pieces.filter(func(other: Dictionary) -> bool: return other.get("on") == piece)
	# A bar high up lies on both sides of the wings and is fixed to only one of them here.
	var barred := pieces.any(func(piece: Dictionary) -> bool: return piece.has("on") and piece.root < 0.3 and piece.low > 1.0)
	for piece: Dictionary in held:
		piece.barred = barred
	_wings[kind] = pieces
	return pieces


## Whether a piece is as thick as a pod, seen from behind, and not a fin that leans.
static func _is_thick(points: Array) -> bool:
	var rows := {}
	for at: Vector3 in points:
		var row := roundi(at.y * 10.0)
		rows[row] = (rows.get(row, Vector2(INF, -INF)) as Vector2)
		rows[row] = Vector2(minf(rows[row].x, absf(at.x)), maxf(rows[row].y, absf(at.x)))
	var wide := 0.0
	for row: Vector2 in rows.values():
		wide += (row.y - row.x) / rows.size()
	return wide > POD_THICK and rows.size() > 3


## How such a piece moves so that it is held by the engines: `root` and `tip` are where it begins and
## ends and `to_root` and `to_tip` where that goes, `along` is how far it moves back, `front` where the
## engine begins that holds it, `ahead` whether it stays on the body ahead of the engine, where the
## strut that carries it gets longer instead, `from` where that begins, `pod` the middle of a pod that goes `to` there and gets that `size`, and `on` the engine it stands on, `up` higher than on the body.
## Nothing if it stays on the body.
static func _shift(piece: Dictionary, choice: Dictionary, state: Dictionary) -> Dictionary:
	var kind: String = choice.wings
	var on: Dictionary = piece.get("on", piece)
	if state.has("apart") and on.feet >= 0.3 and on.feet < 1.0 and on.low > 0.04:
		var room: float = _wide_of(choice.body, on.low - 0.15, on.front, on.back) - on.feet - 0.1
		var at_foot := clampf(room, 0.0, state.apart)
		return {"apart": at_foot, "splay": state.apart - at_foot, "taller": state.get("taller", 1.0), "root": on.feet, "base": on.low}
	if state.has("ring"):
		return {}
	if not state.has("beside"):
		return _spread(on, choice)
	var reach: Dictionary = state.reach
	if on.root < 0.3:
		for engine: Array in state.beside:
			if engine[0] == 0.0:
				var onto := _onto(on, engine, reach, state)
				if kind in ASTRIDE:
					onto.merge({"astride": true, "up": maxf(_top_of(reach, engine, on.back) + OVER_TOP - on.from.y, 0.0)}, true)
				return onto
		return {}
	if state.has("back"):
		return _spread(on, choice)
	var own: Dictionary = _kind(kind)
	var bowed: bool = reach.bladed and kind in BOWS
	var by := {}
	var edge := 0.0
	for engine: Array in state.beside:
		var front: float = engine[2] + (reach.front + 0.5) * engine[3]
		if on.back < front + 0.1 * engine[3] and not bowed:
			# This one is fixed to the body ahead of the engine, and what it carries goes past it.
			var before := minf(front - GAP - on.back, 0.0) if on.back > front - GAP else 0.0
			var inner := INF
			for rider: Dictionary in on.get("riders", []):
				if rider.ends + before > front and rider.root > on.root + 0.2:
					inner = minf(inner, rider.root)
			var past: float = engine[0] + reach.wide * engine[4] + GAP
			# So does what of itself sweeps back into the engine's place.
			var low: float = engine[1] + reach.low * engine[4]
			var high: float = engine[1] + reach.high * engine[4]
			for at: Vector3 in on.all if reach.bladed or kind in SWEPT else []:
				if at.z + before > front and absf(at.x) > on.root + (0.05 if kind in SWEPT else 0.2) and at.y > low and at.y < high:
					inner = minf(inner, absf(at.x))
			if inner < past and past > float(by.get("to_root", 0.0)):
				by = {"ahead": true, "along": before, "front": -INF, "root": inner, "to_root": past, "from": on.root}
			elif before < 0.0 and not by:
				by = {"ahead": true, "along": before, "front": -INF, "root": on.root, "to_root": on.root, "from": on.root}
			continue
		var along := minf(front + _bare(reach) * engine[3] - on.back, 0.0)
		# What would only just touch the engine's front moves back until it is held.
		if on.back - front < HELD_LEAST * engine[3] and kind in SHORT_FEET:
			along = front + HELD * engine[3] - on.back
		var high: float = (reach.high - reach.low) * 0.5 * engine[4]
		# It begins where the engine is as wide as anywhere along the height of its foot.
		var middle: float = engine[1] + (reach.high + reach.low) * 0.5 * engine[4]
		var off: float = (clampf(middle, on.under, on.over) - middle) / high
		var wide := _side_of(reach, (on.front + along - engine[2]) / engine[3], (on.back + along - engine[2]) / engine[3])
		if reach.bladed:
			# Its blades turn further back and hold nothing.
			off = (clampf(engine[1], on.under, on.over) - engine[1]) / (wide * engine[4])
			if absf(off) > 1.1:
				# It passes over or under such a slim engine, so it stays on the body.
				continue
		var out: float = engine[0] + wide * engine[4] * sqrt(maxf(1.0 - off * off, 0.0)) - HOLD
		var upright: bool = on.top > on.over + SHOE and on.low > on.under - 0.08
		if not reach.bladed and (upright or not _touches(on, reach, engine, along, front, out)):
			# It may be two thin pipes there, or flat and higher up. What stands upright leans on its side.
			var stands := upright and absf(off) >= 1.0
			var side := _rim_at(reach, engine, on.under, on.over + (FOOT if stands else 0.0), maxf(on.front + along, front), on.back + along)
			if side > -INF and (side < out or stands):
				out = side - HOLD
			elif side == -INF and stands and state.beside.size() > 1:
				# The other one of the two holds it.
				continue
		if bowed:
			return {"bow": front, "root": on.root, "tip": own.tip.x, "to_root": maxf(out, on.root), "to_tip": maxf(own.tip.x, out + 0.8)}
		if out > edge:
			edge = out
			by = {"along": along, "front": front + 0.12}
	var tip := maxf(own.tip.x, on.root + 0.4)
	if by.has("ahead"):
		by.merge({"tip": tip, "to_tip": maxf(tip, by.to_root + maxf(tip - by.root, 0.3) * 0.8)})
	elif edge <= on.root or on.from.y > own.get("high", INF):
		return {}
	else:
		by.merge({"root": on.root, "tip": tip, "to_root": edge, "to_tip": maxf(tip, edge + (0.8 if tip > on.root + 1.0 else 0.3))})
	if kind in ROUND and on.from.y < 0.0:
		by.to_tip = maxf(by.to_tip, by.to_root + (by.tip - by.root) * ROUND_LEAST)
		by.merge({"rings": ROUND[kind], "even": minf((by.to_tip - by.to_root) / (by.tip - by.root), 1.0)})
	if on.has("pod") and piece != on and (piece.root > on.pod.position.x - POD_NEAR or piece.low > 1.0):
		var pod: AABB = on.pod
		var size: float = clampf((by.to_tip - by.to_root) / (by.tip - by.root), POD_LEAST, 1.0)
		var past := 0.0
		for engine: Array in state.beside:
			past = maxf(past, engine[0] + reach.wide * engine[4] + GAP)
		var to: float = remap(pod.get_center().x, by.root, by.tip, by.to_root, by.to_tip)
		# What carries a bar from side to side stays as high as that is.
		by.merge({"pod": pod.get_center(), "size": size, "flat": 1.0 if on.get("barred", false) else size, "to": maxf(to, past + pod.size.x * 0.5 * size)})
		if piece.root < 0.3:
			# This is the bar.
			by.bar = (by.to + (piece.end - pod.get_center().x) * size) / piece.end
	return by


## The same on a body so wide that hardly anything of such wings would show: they begin at its sides.
static func _spread(on: Dictionary, choice: Dictionary) -> Dictionary:
	if on.root < 0.3 or on.from.y > 0.05:
		return {}
	var tip := _tip_of(choice)
	var own: float = _kind(choice.wings).tip.x
	if tip <= own:
		return {}
	return {"along": 0.0, "front": -INF, "root": on.root, "tip": own, "to_root": maxf(on.root, _wide_of(choice.body, on.from.y, on.front, on.back) - HOLD), "to_tip": tip}


## How far out such wings reach on this body: at least so much further than its sides.
static func _tip_of(choice: Dictionary) -> float:
	var tip: Vector3 = _kind(choice.wings).tip
	return maxf(tip.x, minf(_wide_of(choice.body, tip.y, tip.z - 1.0, tip.z + 1.0) + SHOWN, WIDEST))


## How wide the body is at this height somewhere between two places along it, from its middle.
static func _wide_of(kind: String, y: float, from: float, to: float) -> float:
	var wide := 0.0
	for at: Vector3 in _points_of("body_" + kind):
		if at.z >= from and at.z <= to and absf(at.y - y) < 0.25:
			wide = maxf(wide, at.x)
	return wide


## The same for a piece in the middle, which stands on the engine there. On one that lies on the
## body's back it stands as tall as it was, on one that takes the body's end it is half sunk.
static func _onto(on: Dictionary, engine: Array, reach: Dictionary, state: Dictionary) -> Dictionary:
	var is_back := state.has("back")
	var ends: float = engine[2] + _bare(reach) * engine[3]
	# What stands behind the engine comes forward onto its end.
	var along := minf(ends - engine[3] * 0.12 - on.from.z, 0.0) - float(state.forward) if is_back else 0.0
	if _bare(reach) < 1.0:
		along = minf(along, ends - on.back)
	# It gets shorter where its foot would stick out in front of a short engine.
	var long := 1.0
	if is_back and on.back > on.front:
		var from: float = engine[2] + (reach.front + 0.5) * engine[3] + FOOT_IN
		long = clampf((on.back + along - from) / (on.back - on.front), SHORTEST, 1.0)
	var top := -INF
	for i in 5:
		top = maxf(top, _top_of(reach, engine, on.back - (on.back - on.front) * long * i / 4.0 + along))
	return {"on": engine, "along": along, "long": long, "heel": on.back, "foot": on.low + FOOT, "up": maxf(top - on.from.y, 0.0) * (1.0 if is_back or reach.hollow else 0.5)}


## How much higher or lower the wings' height puts a piece of them. What stands on the body's back
## stays on it.
static func _lift_of(piece: Dictionary, state: Dictionary) -> float:
	var on: Dictionary = piece.get("on", piece)
	return 0.0 if on.root < 0.3 or on.from.y > 0.15 else state.lift


## Where a point of such wings goes.
static func _own_point(at: Vector3, state: Dictionary, by: Dictionary, lift: float) -> Vector3:
	if state.has("grow"):
		at.y = maxf(at.y, 0.0) * state.grow + minf(at.y, 0.0)
	var x := absf(at.x)
	var y: float = at.y + lift
	var z := at.z
	if state.has("narrow") and x > 0.8 and not by:
		x = 0.8 + (x - 0.8) * state.narrow
	if state.has("ring"):
		var to := Vector3(at.x, RING_LOW + (at.y - RING_LOW) * state.ring, at.z - maxf(at.y - RING_LOW, 0.0) / RING_HIGH * state.lean)
		if x < 0.3 and state.has("on") and to.z <= state.on[2] + state.on[3]:
			to.y = maxf(to.y, _top_of(state.reach, state.on, to.z))
		return to
	if by.has("apart"):
		return _apart(at, by.root, by.base, by.apart, by.taller, by.splay)
	if by.has("bow"):
		x = lerpf(x, remap(x, by.root, by.tip, by.to_root, by.to_tip), smoothstep(by.bow - BOW, by.bow, z))
		return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, z)
	if by:
		if by.has("long"):
			z = by.heel + (z - by.heel) * by.long
		if by.has("rings"):
			z = _round(z, by.rings, by.even)
		z += by.along
		if by.has("on"):
			y += by.up
			if x < 0.3:
				y = maxf(y, _top_of(state.reach, by.on, z))
			elif by.get("astride", false):
				var half := _wide_at(state.reach, (z - by.on[2]) / by.on[3]) * float(by.on[4])
				if x < half:
					y = maxf(y, by.on[1] + (_top_of(state.reach, by.on, z) - by.on[1]) * sqrt(1.0 - x * x / (half * half)) - HOLD)
		else:
			# What begins ahead of the engine is drawn back to it, or it would end in the air. A pod stays straight.
			var out: float = by.pod.x if by.has("pod") else x
			if not by.has("rings") or x < by.root + 0.15:
				z += maxf(by.front - z, 0.0) * (1.0 - clampf((out - by.root) / (by.tip - by.root), 0.0, 1.0))
			if by.has("pod"):
				x = x * by.bar if by.has("bar") else by.to + (x - by.pod.x) * by.size
				y = by.pod.y + (at.y - by.pod.y) * by.flat + lift
			elif by.has("from") and x < by.root:
				# The strut gets longer.
				x = remap(x, by.from, by.root, by.from, by.to_root) if by.root > by.from else x
			else:
				x = remap(x, by.root, by.tip, by.to_root, by.to_tip)
			if state.has("narrow") and x > 0.8:
				x = 0.8 + (x - 0.8) * state.narrow
	return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, z)


## Where along the ship a point of wings with two rings goes when those get smaller around their middles.
static func _round(z: float, rings: Array, even: float) -> float:
	var ends: float = rings[0] + rings[1]
	var begins: float = rings[2] - rings[3]
	if z <= ends:
		return rings[0] + (z - rings[0]) * even
	if z >= begins:
		return rings[2] + (z - rings[2]) * even
	return remap(z, ends, begins, rings[0] + rings[1] * even, rings[2] - rings[3] * even)


## Where a point of what stands on two posts goes when they are further apart and taller. Where the
## body falls away their feet go down with it. `splay` is how much further apart they are higher up.
static func _apart(at: Vector3, root: float, base: float, apart: float, taller: float, splay := 0.0) -> Vector3:
	var x := absf(at.x)
	var out := apart + splay * clampf((at.y - base) * taller / SPLAY_HIGH, 0.0, 1.0)
	x = x * (root + out) / root if x < root else x + out
	var y := base + (at.y - base) * taller if at.y > base else at.y
	y -= apart * 0.6 * (1.0 - clampf((at.y - base) / 0.5, 0.0, 1.0))
	return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, at.z)


## Where a point of the wings goes.
static func _wing_point(at: Vector3, kind: String, state: Dictionary) -> Vector3:
	if state.has("apart") and kind == "tall_tails":
		return _apart(at, ROOTS.tall_tails, 0.15, state.apart, state.taller)
	var x := absf(at.x)
	var y: float = at.y
	if state.has("tall"):
		var base := 0.15 if kind == "tall_tails" else -0.2
		y = base + (y - base) * state.tall
	y += state.lift
	if state.has("narrow") and x > 0.8:
		x = 0.8 + (x - 0.8) * state.narrow
	if state.has("post") and absf(at.x) < 0.3 and at.z <= state.post[2] + state.post[3]:
		var post: Array = state.post
		y = maxf(y, _top_of(state.reach, post, at.z) if at.z < post[2] + _bare(state.reach) * post[3] else post[1] + state.reach.high * post[4] - HOLD)
	if state.has("beside"):
		x = _beside(x, y, at.z, kind, state)
		if kind == "box" and absf(at.x) < 0.3:
			for engine: Array in state.beside:
				if engine[0] == 0.0:
					y = maxf(y, engine[1] + state.reach.high * engine[4])
	return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, at.z)


static func _beside(x: float, y: float, z: float, kind: String, state: Dictionary) -> float:
	# Only the lower half of a box is fixed to the sides.
	if kind == "box" and (y > 0.0 or x < 0.3):
		return x
	var root: float = 0.6 if kind == "double" and y > -0.15 else ROOTS.get(kind, 0.8)
	var tip: float = TIPS.get(kind, 3.0)
	var edge := 0.0
	for engine: Array in state.beside:
		if kind == "stub_fins" and z < FRONT_FINS:
			# These stay on the body.
			break
		var high: float = (state.reach.high - state.reach.low) * 0.5 * engine[4]
		var off: float = (y - engine[1] - (state.reach.high + state.reach.low) * 0.5 * engine[4]) / high
		edge = maxf(edge, engine[0] + _wide_at(state.reach, (z - engine[2]) / engine[3]) * engine[4] * sqrt(maxf(1.0 - off * off, 0.0)) - HOLD)
	if edge <= root:
		return x
	return remap(x, root, tip, edge, maxf(tip, edge + (0.3 if kind == "tall_tails" else 0.8)))


## How wide an engine is there, 0 at its front and 1 at its end.
static func _wide_at(reach: Dictionary, share: float) -> float:
	var from := WAIST - 0.13 if reach.bladed else WAIST
	return lerpf(reach.halves[0].x, reach.halves[1].x, smoothstep(from, from + 0.13, share))


## How far back wings can hold on to an engine, as a share of its length: up to where its blades turn
## or it gets much slimmer.
static func _bare(reach: Dictionary) -> float:
	return reach.bare


## How wide an engine is on average between two places along it, 0 at its front and 1 at its end.
static func _side_of(reach: Dictionary, from: float, to: float) -> float:
	var wide := 0.0
	for i in 5:
		wide += reach.sides[clampi(int(lerpf(clampf(from, 0.0, 1.0), clampf(to, 0.0, 1.0), i / 4.0) * STEPS), 0, STEPS - 1)] / 5.0
	return wide


## How far out this engine really is between two heights and two places along the ship, or -INF where
## there is nothing of it.
static func _rim_at(reach: Dictionary, engine: Array, low: float, high: float, from: float, to: float) -> float:
	var out := -INF
	for y in range(floori((low - engine[1]) / engine[4] / RIM_HIGH), floori((high - engine[1]) / engine[4] / RIM_HIGH) + 1):
		for z in range(maxi(floori((from - engine[2]) / engine[3] * RIM_LONG), -RIM_LONG), mini(floori((to - engine[2]) / engine[3] * RIM_LONG), RIM_LONG) + 1):
			out = maxf(out, engine[0] + reach.rim.get(Vector2i(y, z), -INF) * engine[4])
	return out


## Whether a piece of the wings that begins this far out, and that far along, meets this engine.
static func _touches(on: Dictionary, reach: Dictionary, engine: Array, along: float, front: float, out: float) -> bool:
	for at: Vector3 in on.all:
		var x: float = absf(at.x) - on.root
		if x > MISS_FROM:
			continue
		var y := floori((at.y - engine[1]) / engine[4] / RIM_HIGH)
		var z := floori((maxf(at.z + along, front + 0.12) - engine[2]) / engine[3] * RIM_LONG)
		for near: Vector2i in [Vector2i(y, z), Vector2i(y + 1, z), Vector2i(y - 1, z)]:
			if engine[0] + reach.rim.get(near, -INF) * engine[4] > out + x - MISS:
				return true
	return false


## How high the top of this engine is there, a little into it so that a fin's foot is in it.
static func _top_of(reach: Dictionary, engine: Array, z: float) -> float:
	return engine[1] + reach.tops[clampi(int((z - engine[2]) / engine[3] * STEPS), 0, STEPS - 1)] * engine[4] - HOLD


## How far a kind of engine reaches from its middle, as shares of its radius and length.
static func _reach_of(kind: String) -> Dictionary:
	if not _reach.has(kind):
		var box := AABB()
		for tri: Array in ShipBuild._tris("engine_" + kind):
			for corner: Array in tri:
				box = box.expand(corner[0])
		# In front, and where an arm would hold it.
		var front := 0.0
		var middle := 0.0
		var boxy := 0.0
		# Its top and its side, step by step from its front to its end.
		var tops := PackedFloat32Array()
		var sides := PackedFloat32Array()
		tops.resize(STEPS)
		sides.resize(STEPS)
		# Its right side in squares.
		var rim := {}
		for at in points_on(ShipBuild._tris("engine_" + kind), 0.06):
			var square := Vector2i(floori(at.y / ShipBuild.MODEL_RADIUS / RIM_HIGH), floori((at.z / ShipBuild.MODEL_LENGTH + 0.5) * RIM_LONG))
			rim[square] = maxf(rim.get(square, -INF), at.x / ShipBuild.MODEL_RADIUS)
			var step := clampi(int((at.z / ShipBuild.MODEL_LENGTH + 0.5) * STEPS), 0, STEPS - 1)
			if at.x < ShipBuild.MODEL_RADIUS * 0.08:
				tops[step] = maxf(tops[step], at.y / ShipBuild.MODEL_RADIUS)
			if absf(at.y) < ShipBuild.MODEL_RADIUS * 0.15:
				sides[step] = maxf(sides[step], at.x / ShipBuild.MODEL_RADIUS)
		for at in points_on(ShipBuild._tris("engine_" + kind)):
			var share: float = at.z / ShipBuild.MODEL_LENGTH + 0.5
			if share < 0.3:
				front = maxf(front, absf(at.x))
			elif share < 0.55:
				middle = maxf(middle, absf(at.x))
		var halves: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		for at in points_on(ShipBuild._tris("engine_" + kind), 0.06):
			var i := 0 if at.z / ShipBuild.MODEL_LENGTH + 0.5 <= WAIST else 1
			halves[i] = Vector3(maxf(halves[i].x, absf(at.x)), maxf(halves[i].y, at.y), minf(halves[i].z, at.y))
		for i in 2:
			halves[i] /= ShipBuild.MODEL_RADIUS
		var bladed := halves[1].x > halves[0].x * 1.5
		var bare := 1.0
		if bladed:
			bare = 0.55
		else:
			while bare > 0.4 and sides[roundi(bare * STEPS) - 1] < 0.55 * halves[0].x:
				bare -= 1.0 / STEPS
		var size := Vector2(maxf(box.end.x, -box.position.x), (box.end.y - box.position.y) * 0.5)
		for at in points_on(ShipBuild._tris("engine_" + kind)):
			boxy = maxf(boxy, (Vector2(at.x, at.y - box.get_center().y) / size).length())
		_reach[kind] = {
			# Whether its corners stand out far from an ellipse as wide and as high as it is.
			"boxy": boxy > 1.12, "halves": halves, "bladed": bladed, "bare": bare, "hollow": HOLLOW.has(kind),
			"tops": tops, "sides": sides, "rim": rim, "front_wide": front / ShipBuild.MODEL_RADIUS, "middle": middle / ShipBuild.MODEL_RADIUS,
			"wide": maxf(box.end.x, -box.position.x) / ShipBuild.MODEL_RADIUS, "high": box.end.y / ShipBuild.MODEL_RADIUS,
			"low": box.position.y / ShipBuild.MODEL_RADIUS, "front": box.position.z / ShipBuild.MODEL_LENGTH}
	return _reach[kind]


## Points all over the right side of a part.
static func _points_of(file: String) -> Array:
	if not _points.has(file):
		_points[file] = points_on(ShipBuild._tris(file))
	return _points[file]


static func points_on(tris: Array, step := 0.15) -> Array:
	var found := {}
	for tri: Array in tris:
		var a: Vector3 = tri[0][0]
		var b: Vector3 = tri[1][0]
		var c: Vector3 = tri[2][0]
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / step), 1, 40)
		for i in n + 1:
			for j in n + 1 - i:
				var at := a + (b - a) * i / n + (c - a) * j / n
				if at.x >= -0.01:
					found[at.snapped(Vector3.ONE * 0.04)] = at
	return found.values()


## Triangles cut at these places along the ship, so that they can bend there.
static func _cut_at(tris: Array, places: Array) -> Array:
	var all := tris
	for z: float in places:
		var cut := []
		for tri: Array in all:
			var sides := [[], []]
			for i in 3:
				var a: Array = tri[i]
				var b: Array = tri[(i + 1) % 3]
				sides[0 if a[0].z < z else 1].append(a)
				if (a[0].z < z) != (b[0].z < z):
					var share: float = (z - a[0].z) / (b[0].z - a[0].z)
					var middle := [a[0].lerp(b[0], share), a[1].lerp(b[1], share).normalized(), a[2].lerp(b[2], share)]
					sides[0].append(middle)
					sides[1].append(middle)
			for side: Array in sides:
				for i in range(2, side.size()):
					cut.append([side[0], side[i - 1], side[i]])
		all = cut
	return all


## Triangles with their corners moved, and their shading along with them.
static func _moved(tris: Array, move: Callable) -> Array:
	var all := []
	for tri: Array in tris:
		var to := [move.call(tri[0][0]), move.call(tri[1][0]), move.call(tri[2][0])]
		var was: Vector3 = (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0]).normalized()
		var is_now: Vector3 = (to[1] - to[0]).cross(to[2] - to[0]).normalized()
		if tri[0][1].dot(was) < 0.0:
			was = -was
			is_now = -is_now
		var corners := []
		for i in 3:
			corners.append([to[i], (tri[i][1] + is_now - was).normalized(), tri[i][2]])
		all.append(corners)
	return all
