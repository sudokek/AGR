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
## An engine goes no lower and no further out than this.
const LOWEST := -1.32
const WIDEST := 3.12
## How far a wing goes into the engine it is fixed to, so that they touch.
const HOLD := 0.08
## How much of a wing shows beside any body, at least.
const SHOWN := 0.6
## How many steps an engine's outline is measured in, from its front to its end.
const STEPS := 10
## Half of how thick an arm is that ShipFit makes by itself, and how far it goes into the body.
const ARM_THICK := 0.09
const ARM_IN := 0.15
## The rim of a cockpit is what is below this on its model with nothing of it further down. It
## goes so far into the body, and can be moved down so far to get there. The armored one has
## small plates there that would be torn off.
const RIM := 0.15
const RIM_IN := 0.04
const RIM_MOST := 0.12
## How each cockpit sits on each body before that: how wide it is there, and how far its front
## and its back go down, which tilts it. A cockpit that isn't here sits as it was made.
const SEATS := {
	"slim": {"bubble": Vector3(1.00, 0.12, 0.00), "visor": Vector3(1.00, 0.24, 0.16), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(0.96, 0.00, 0.00), "tandem": Vector3(1.00, 0.08, 0.00), "twin_bubbles": Vector3(1.00, 0.08, 0.08), "armoured": Vector3(0.88, 0.20, 0.00), "wedge": Vector3(1.00, 0.00, 0.00)},
	"barrel": {"bubble": Vector3(1.00, 0.16, 0.00), "visor": Vector3(1.00, 0.12, 0.00), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(1.00, 0.00, 0.00), "tandem": Vector3(1.00, 0.12, 0.00), "twin_bubbles": Vector3(1.00, 0.12, 0.00), "armoured": Vector3(1.00, 0.16, 0.00), "wedge": Vector3(1.00, 0.00, 0.00)},
	"wide_deck": {"bubble": Vector3(1.00, 0.08, 0.00), "visor": Vector3(1.00, 0.00, 0.00), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(1.00, 0.00, 0.00), "tandem": Vector3(1.00, 0.04, 0.00), "twin_bubbles": Vector3(1.00, 0.04, 0.00), "armoured": Vector3(1.00, 0.04, 0.04), "wedge": Vector3(1.00, 0.00, 0.00)},
	"wasp_waist": {"bubble": Vector3(1.00, 0.16, 0.00), "visor": Vector3(1.00, 0.08, 0.00), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(1.00, 0.00, 0.00), "tandem": Vector3(1.00, 0.08, 0.00), "twin_bubbles": Vector3(1.00, 0.12, 0.00), "armoured": Vector3(1.00, 0.12, 0.04), "wedge": Vector3(1.00, 0.00, 0.00)},
	"hunchback": {"bubble": Vector3(1.00, 0.16, 0.00), "visor": Vector3(0.84, 0.16, 0.00), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(0.92, 0.00, 0.00), "tandem": Vector3(1.00, 0.08, 0.00), "twin_bubbles": Vector3(1.00, 0.12, 0.12), "armoured": Vector3(0.88, 0.24, 0.00), "wedge": Vector3(1.00, 0.04, 0.04)},
	"side_pods": {"bubble": Vector3(1.00, 0.12, 0.00), "visor": Vector3(1.00, 0.24, 0.12), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(0.96, 0.00, 0.00), "tandem": Vector3(1.00, 0.08, 0.00), "twin_bubbles": Vector3(1.00, 0.08, 0.08), "armoured": Vector3(0.88, 0.20, 0.00), "wedge": Vector3(1.00, 0.00, 0.00)},
	"twin_hull": {"bubble": Vector3(1.00, 0.08, 0.08), "visor": Vector3(1.00, 0.08, 0.00), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(1.00, 0.00, 0.00), "tandem": Vector3(1.00, 0.12, 0.12), "twin_bubbles": Vector3(1.00, 0.04, 0.04), "armoured": Vector3(1.00, 0.12, 0.12), "wedge": Vector3(1.00, 0.00, 0.00)},
	"stripped_frame": {"bubble": Vector3(1.00, 0.24, 0.16), "visor": Vector3(1.00, 0.24, 0.16), "greenhouse": Vector3(1.00, 0.24, 0.16), "dome": Vector3(1.00, 0.20, 0.16), "tandem": Vector3(0.96, 0.16, 0.16), "twin_bubbles": Vector3(1.00, 0.16, 0.16), "armoured": Vector3(1.00, 0.16, 0.16), "wedge": Vector3(1.00, 0.16, 0.16)},
}
## The same for the parts cut from the ready-made ships, worked out by tools/bake_seats.gd.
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

## Where noses and bodies meet (z), and the height of the middle of that joint. The last part of a
## nose is drawn in over such a length, and outlines are measured in so many directions.
const SEAM := -3.0
const SEAM_HIGH := -0.36
const DRAWN_IN := 1.3
const OUTLINE := 48
## How much of one big engine's inside the tail of a body may fill.
const INSIDE := 0.8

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
	var key := "%s %s %s %s" % [choice.mount, choice.wings, choice.engine, choice.body]
	_lock.lock()
	if not _fits.has(key):
		_fits[key] = _find(choice)
	var fit: Dictionary = _fits[key]
	_lock.unlock()
	return fit


## The wings' triangles, making room.
static func wings(choice: Dictionary, tris: Array) -> Array:
	var state: Dictionary = of(choice).wings
	if ShipBuild.WINGS[choice.wings].has("tip"):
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
		return _moved(ShipBuild._tris(file), func(at: Vector3) -> Vector3:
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


## How a cockpit sits on a body, as in SEATS.
static func seat_of(body: String, kind: String) -> Vector3:
	if SEATS.has(body) and SEATS[body].has(kind):
		return SEATS[body][kind]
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
	var by := Vector3(to[0] - from[0], to[1] - from[1] - (ShipBuild.BODIES[choice.body].back if from[0] == 0.0 else 0.0), 0.0)
	return _moved(tris, func(at: Vector3) -> Vector3:
		if from[0] == 0.0:
			return at + by * clampf((at.y - 0.25) / 0.65, 0.0, 1.0)
		var share := clampf((absf(at.x) - 0.6) / (from[0] - 0.6), 0.0, 1.0)
		return at + Vector3(by.x * signf(at.x), by.y, 0.0) * share)


## What holds engines that hang beside the body, as triangles for both sides: a flat arm to each
## that doesn't touch it. They are in the color of the other arms.
static func struts(choice: Dictionary) -> Array:
	var reach := _reach_of(choice.engine)
	var look: Vector2 = ShipBuild._tris("mount_straight_arms")[0][0][2]
	var all := []
	for engine: Array in of(choice).engines:
		var middle := Vector2(engine[0], engine[1] + (reach.high + reach.low) * 0.5 * engine[4])
		var from: float = engine[2] + engine[3] * 0.3
		var to: float = engine[2] + engine[3] * 0.65
		# The nearest of the body along the whole of the arm, so that it is held at both ends.
		var near := Vector2.ZERO
		var least := INF
		for at: Vector3 in _points_of("body_" + str(choice.body)):
			if at.z > from and at.z < to and middle.distance_to(Vector2(at.x, at.y)) < least:
				least = middle.distance_to(Vector2(at.x, at.y))
				near = Vector2(at.x, at.y)
		var thick: float = minf(reach.middle, reach.high) * engine[4]
		if least == INF or least < thick * 0.95:
			continue
		var way := (near - middle).normalized()
		var begin: Vector2 = middle + way * thick * 0.6
		var end := near + way * ARM_IN
		var up := way.orthogonal() * ARM_THICK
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
	var body: Dictionary = ShipBuild.BODIES[choice.body]
	var engines: Array = []
	for engine: Array in ShipBuild.MOUNTS[choice.mount].engines:
		var one := engine.duplicate()
		if choice.mount in ShipBuild.BESIDE:
			one[0] += body.side
		elif choice.mount == "on_its_back":
			one[1] += body.back
		engines.append(one)
	if choice.mount == "one_big_one":
		# It takes the end of the body, so the wings begin at its sides.
		var roof: float = 1.22 if choice.wings == "box" else ShipBuild.WINGS[choice.wings].get("roof", INF)
		engines[0][4] = minf(engines[0][4], (roof - engines[0][1]) / reach.high)
		return {"engines": engines, "wings": _outside(engines, reach)}
	var bulky: bool = ShipBuild.is_from_racer("wings", choice.wings) or ShipBuild.is_from_racer("body", choice.body)
	var found := {"cost": INF}
	for at_last: bool in [false, true]:
		for gap: float in ([WIDE_GAP, GAP] if bulky else [GAP]):
			if found.cost == INF:
				found = _find_room(choice, engines, reach, at_last, gap)
	return found


## Tries every height of the wings, and wings that begin at the engines, and takes what moves
## things least, with this much clear air around the engines. `at_last` is for where that finds
## nothing: see OUTS_AT_LAST.
static func _find_room(choice: Dictionary, engines: Array, reach: Dictionary, at_last: bool, gap: float) -> Dictionary:
	var on_arms: bool = choice.mount in ["straight_arms", "swept_arms", "out_front"]
	var hull: Array = _points_of("body_" + str(choice.body)) if on_arms or at_last else []
	var states := []
	for lift in LIFTS:
		# The sides of a racer's body needn't reach as far down as those the wings were made for.
		if lift >= 0.0 or not ShipBuild.is_from_racer("body", choice.body):
			states.append({"lift": lift, "cost": absf(lift) * 2.0})
	if choice.mount in ShipBuild.BESIDE:
		for out: float in (OUTS_AT_LAST if at_last else [0.0]):
			for size: float in (SIZES if at_last else [1.0]):
				var moved := engines.map(func(engine: Array) -> Array: return [engine[0] + out, engine[1], engine[2], engine[3], engine[4] * size])
				states.append(_outside(moved, reach).merged({"cost": 1.0 + out + (1.0 - size) * 3.0}))
	elif choice.mount == "on_its_back" and ShipBuild.WINGS[choice.wings].has("tip"):
		# A fin in the middle goes on top of the engine, as far forward as it takes to keep out of its fire.
		for forward: float in [0.0, 0.3, 0.6, 0.9, 1.2]:
			states.append(_outside(engines, reach).merged({"cost": 0.1 + forward * 0.1, "back": true, "forward": forward}))
	var best := {}
	var least := INF
	for state: Dictionary in states:
		var cost: float = state.cost
		var solid := hull.duplicate()
		if ShipBuild.WINGS[choice.wings].has("tip"):
			for piece: Dictionary in _wing_pieces(choice.wings):
				var by := _shift(piece, choice, state)
				for at: Vector3 in piece.points:
					var to := _own_point(at, state, by, _lift_of(piece, state))
					# The foot of a fin that stands on the engine is meant to be in it.
					if not by.has("on") or to.z > by.on[2] + by.on[3] or absf(at.x) >= 0.3:
						solid.append(to)
		else:
			for at: Vector3 in _points_of("wings_" + str(choice.wings)):
				solid.append(_wing_point(at, choice.wings, state))
		if state.has("beside") and ShipBuild.WINGS[choice.wings].has("tip"):
			# These hold on to the engines, which stay where they are.
			var clear := cost < least
			for engine: Array in state.beside:
				var core := engine.duplicate()
				core[4] *= 0.5 if at_last else 0.75
				clear = clear and hits(core, _seen(core, solid, reach), choice.engine, reach, GAP) == 0
			if clear:
				least = cost
				best = {"engines": state.beside, "wings": state, "cost": cost}
			continue
		var placed := []
		for i in engines.size():
			var way := 0 if engines.size() == 1 else 1 if i == 0 else -1
			var place := _place(engines[i], solid, choice.engine, reach, _steps(on_arms, at_last), way, least - cost, gap)
			if place.is_empty():
				break
			cost += place.cost
			placed.append(place.engine)
		if placed.size() == 2 and (ShipBuild.is_from_racer("wings", choice.wings) or ShipBuild.is_from_racer("body", choice.body)):
			# Two that belong together are of one size.
			var small: float = minf(placed[0][4], placed[1][4])
			for engine: Array in placed:
				engine[4] = small
		if placed.size() == engines.size() and cost < least:
			least = cost
			best = {"engines": placed, "wings": state, "cost": cost}
	return best if best else {"engines": engines, "wings": {"lift": 0.0}, "cost": INF}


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
		if engine[0] > 0.0 and moved[0] + wide > maxf(WIDEST, engine[0] + reach.wide * engine[4]):
			continue
		if moved[1] + reach.low * moved[4] < minf(LOWEST, 0.0):
			continue
		if hits(moved, seen, kind, reach, gap) == 0:
			return {"engine": moved, "cost": step[0]}
	return {}


## Every move an engine can make, the smallest first: [cost, x, y, size].
static func _steps(sideways: bool, at_last := false) -> Array:
	var key := [sideways, at_last]
	if not _tries.has(key):
		var all := []
		for size in SIZES:
			for up in range(-14, 31):
				for out in (range(-5 if sideways else 0, 9) if at_last else range(-5, 5) if sideways else [0]):
					var x: float = out * 0.1
					var y: float = up * 0.05
					all.append([absf(x) * (0.8 if at_last else 1.5) + absf(y) + (1.0 - size) * (5.0 if at_last else 3.0), x, y, size])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_tries[key] = all
	return _tries[key]


## What stands along the way of an engine and along that of its fire, seen from behind.
static func _seen(engine: Array, solid: Array, reach: Dictionary) -> Array[PackedVector2Array]:
	var front: float = engine[2] + (reach.front + 0.5) * engine[3]
	var back: float = engine[2] + engine[3]
	var spots := [{}, {}]
	for at: Vector3 in solid:
		if at.z >= front and at.z <= back + FIRE:
			var spot := Vector2(at.x, at.y)
			spots[0 if at.z <= back else 1][spot.snapped(Vector2(0.05, 0.05))] = spot
	return [PackedVector2Array(spots[0].values()), PackedVector2Array(spots[1].values())]


## How many of these are in the engine, in its fire or nearer than `gap` to them. With 1 as the most
## to find it stops at the first.
static func hits(engine: Array, seen: Array[PackedVector2Array], kind: String, reach: Dictionary, gap := GAP, most := 1) -> int:
	var part: Dictionary = ShipBuild.ENGINES[kind]
	var r: float = engine[4]
	var found := 0
	for i in 2:
		var size := Vector2(reach.wide * r + gap, (reach.high - reach.low) * 0.5 * r + gap)
		var middle := Vector2(engine[0], engine[1] + (reach.high + reach.low) * 0.5 * r)
		var square: bool = reach.wide > reach.high * 1.5 or reach.boxy and gap > GAP
		if i == 1:
			size = part.flame * r + Vector2(gap, gap)
			middle = Vector2(engine[0], engine[1] - part.get("low", 0.0) * r)
			square = false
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
		"swept_back": Vector3(3.1, -0.4, 2.8), "swept_forward": Vector3(3.1, -0.4, -1.3)}.get(choice.wings, ShipBuild.WINGS[choice.wings].get("tip", Vector3(3.0, -0.4, 2.0)))
	var x := WIDEST - wide * r
	if ShipBuild.WINGS[choice.wings].has("tip"):
		tip.x = _tip_of(choice)
		# Short ones needn't be made shorter still.
		x = minf(WIDEST - wide * r, tip.x + wide * r - HOLD)
	var state := {"lift": 0.0, "narrow": (x - wide * r + HOLD - 0.8) / (tip.x - 0.8), "tall": 0.55 if choice.wings == "drooping" else 1.0}
	var high: float = tip.y if ShipBuild.WINGS[choice.wings].has("tip") else _wing_point(tip, choice.wings, state).y
	return {"engines": [[x, high, tip.z - long * 0.5, long, r]], "wings": state}


## The pieces of wings cut from a ready-made ship: which triangles each has, points all over its
## right side, where it begins and which piece it is fixed to, if not to the body.
static func _wing_pieces(kind: String) -> Array:
	if _wings.has(kind):
		return _wings[kind]
	var tris := ShipBuild._tris("wings_" + kind)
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
			found[key] = {"tris": [], "root": INF, "points": [], "from": Vector3.ZERO, "front": INF, "back": -INF}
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
	# What begins further out, or is only a detail, goes with the piece that it is on.
	var held: Array = pieces.filter(func(piece: Dictionary) -> bool: return piece.root < 1.25 and piece.tris.size() >= 20)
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
	_wings[kind] = pieces
	return pieces


## How such a piece moves so that it is held by the engines: `root` and `tip` are where it begins and
## ends and `to_root` and `to_tip` where that goes, `along` is how far it moves back, `front` where the
## engine begins that holds it, and `on` the engine it stands on, `up` higher than on the body.
## Nothing if it stays on the body.
static func _shift(piece: Dictionary, choice: Dictionary, state: Dictionary) -> Dictionary:
	var kind: String = choice.wings
	var on: Dictionary = piece.get("on", piece)
	if not state.has("beside"):
		return _spread(on, choice)
	var reach: Dictionary = state.reach
	if on.root < 0.3:
		for engine: Array in state.beside:
			if engine[0] == 0.0:
				return _onto(on, engine, reach, state)
		return {}
	if state.has("back"):
		return _spread(on, choice)
	var own: Dictionary = ShipBuild.WINGS[kind]
	var by := {}
	var edge := 0.0
	for engine: Array in state.beside:
		var front: float = engine[2] + (reach.front + 0.5) * engine[3]
		if on.back < front + 0.1 * engine[3]:
			# This one is fixed to the body ahead of the engine.
			continue
		var along := minf(front + _bare(reach) * engine[3] - on.back, 0.0)
		var high: float = (reach.high - reach.low) * 0.5 * engine[4]
		var off: float = (on.from.y - engine[1] - (reach.high + reach.low) * 0.5 * engine[4]) / high
		var wide := _side_of(reach, (on.front + along - engine[2]) / engine[3], (on.back + along - engine[2]) / engine[3])
		var out: float = engine[0] + wide * engine[4] * sqrt(maxf(1.0 - off * off, 0.0)) - HOLD
		if out > edge:
			edge = out
			by = {"along": along, "front": front + 0.12}
	if edge <= on.root or on.from.y > own.get("high", INF):
		return {}
	var tip := maxf(own.tip.x, on.root + 0.4)
	return by.merged({"root": on.root, "tip": tip, "to_root": edge, "to_tip": maxf(tip, edge + (0.8 if tip > on.root + 1.0 else 0.3))})


## The same on a body so wide that hardly anything of such wings would show: they begin at its sides.
static func _spread(on: Dictionary, choice: Dictionary) -> Dictionary:
	if on.root < 0.3 or on.from.y > 0.05:
		return {}
	var tip := _tip_of(choice)
	var own: float = ShipBuild.WINGS[choice.wings].tip.x
	if tip <= own:
		return {}
	return {"along": 0.0, "front": -INF, "root": on.root, "tip": own, "to_root": maxf(on.root, _wide_of(choice.body, on.from.y, on.front, on.back) - HOLD), "to_tip": tip}


## How far out such wings reach on this body: at least so much further than its sides.
static func _tip_of(choice: Dictionary) -> float:
	var tip: Vector3 = ShipBuild.WINGS[choice.wings].tip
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
	var top := -INF
	for i in 5:
		top = maxf(top, _top_of(reach, engine, lerpf(on.front, on.back, i / 4.0) + along))
	return {"on": engine, "along": along, "up": maxf(top - on.from.y, 0.0) * (1.0 if is_back else 0.5)}


## How much higher or lower the wings' height puts a piece of them. What stands on the body's back
## stays on it.
static func _lift_of(piece: Dictionary, state: Dictionary) -> float:
	var on: Dictionary = piece.get("on", piece)
	return 0.0 if on.root < 0.3 or on.from.y > 0.15 else state.lift


## Where a point of such wings goes.
static func _own_point(at: Vector3, state: Dictionary, by: Dictionary, lift: float) -> Vector3:
	var x := absf(at.x)
	var y: float = at.y + lift
	var z := at.z
	if state.has("narrow") and x > 0.8 and not by:
		x = 0.8 + (x - 0.8) * state.narrow
	if by:
		z += by.along
		if by.has("on"):
			y += by.up
			if x < 0.3:
				y = maxf(y, _top_of(state.reach, by.on, z))
		else:
			# What begins ahead of the engine is drawn back to it, or it would end in the air.
			z += maxf(by.front - z, 0.0) * (1.0 - clampf((x - by.root) / (by.tip - by.root), 0.0, 1.0))
			x = remap(x, by.root, by.tip, by.to_root, by.to_tip)
			if state.has("narrow") and x > 0.8:
				x = 0.8 + (x - 0.8) * state.narrow
	return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, z)


## Where a point of the wings goes.
static func _wing_point(at: Vector3, kind: String, state: Dictionary) -> Vector3:
	var x := absf(at.x)
	var y: float = at.y
	if state.has("tall"):
		var base := 0.15 if kind == "tall_tails" else -0.2
		y = base + (y - base) * state.tall
	y += state.lift
	if state.has("narrow") and x > 0.8:
		x = 0.8 + (x - 0.8) * state.narrow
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
	var root: float = ROOTS.get(kind, 0.8)
	var tip: float = TIPS.get(kind, 3.0)
	var edge := 0.0
	for engine: Array in state.beside:
		var high: float = (state.reach.high - state.reach.low) * 0.5 * engine[4]
		var off: float = (y - engine[1] - (state.reach.high + state.reach.low) * 0.5 * engine[4]) / high
		edge = maxf(edge, engine[0] + _wide_at(state.reach, (z - engine[2]) / engine[3]) * engine[4] * sqrt(maxf(1.0 - off * off, 0.0)) - HOLD)
	if edge <= root:
		return x
	return remap(x, root, tip, edge, maxf(tip, edge + (0.3 if kind == "tall_tails" else 0.8)))


## How wide an engine is there, 0 at its front and 1 at its end. Only one with its widest part
## far behind a thin middle counts as thinner than it is at most, as wings would hold on to air.
static func _wide_at(reach: Dictionary, share: float) -> float:
	if reach.middle > reach.wide * 0.6 or reach.front_wide > reach.wide * 0.6:
		return reach.wide
	return lerpf(reach.middle, reach.wide, smoothstep(0.45, 0.6, share))


## How far back wings can hold on to an engine, as a share of its length: up to where its blades turn.
static func _bare(reach: Dictionary) -> float:
	return 1.0 if reach.middle > reach.wide * 0.6 else 0.55


## How wide an engine is on average between two places along it, 0 at its front and 1 at its end.
static func _side_of(reach: Dictionary, from: float, to: float) -> float:
	var wide := 0.0
	for i in 5:
		wide += reach.sides[clampi(int(lerpf(clampf(from, 0.0, 1.0), clampf(to, 0.0, 1.0), i / 4.0) * STEPS), 0, STEPS - 1)] / 5.0
	return wide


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
		for at in points_on(ShipBuild._tris("engine_" + kind), 0.06):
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
		var size := Vector2(maxf(box.end.x, -box.position.x), (box.end.y - box.position.y) * 0.5)
		for at in points_on(ShipBuild._tris("engine_" + kind)):
			boxy = maxf(boxy, (Vector2(at.x, at.y - box.get_center().y) / size).length())
		_reach[kind] = {
			# Whether its corners stand out far from an ellipse as wide and as high as it is.
			"boxy": boxy > 1.12,
			"tops": tops, "sides": sides, "front_wide": front / ShipBuild.MODEL_RADIUS, "middle": middle / ShipBuild.MODEL_RADIUS,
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
