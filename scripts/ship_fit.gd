class_name ShipFit
## Makes a player's ship out of parts fit together: finds a place for its engines where
## no wing cuts through one or through its fire, and has the wings make room where the
## engines can't. Lengths are those of the part models.

## Clear air kept around an engine.
const GAP := 0.03
## How far behind an engine its fire reaches.
const FIRE := 4.3
## An engine goes no lower and no further out than this.
const LOWEST := -1.32
const WIDEST := 3.12
## How far a wing goes into the engine it is fixed to, so that they touch.
const HOLD := 0.08
## Where the side wings begin and end on their models.
const ROOTS := {"tall_tails": 0.45}
const TIPS := {"stub_fins": 2.0, "tall_tails": 1.4}
## The wings can sit this much higher or lower on the body.
const LIFTS: Array[float] = [0.0, 0.1, -0.1, 0.2]
const SIZES: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6]

static var _fits := {}
static var _points := {}
static var _reach := {}
static var _tries := {}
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
	return _moved(tris, func(at: Vector3) -> Vector3: return _wing_point(at, choice.wings, state))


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
		if choice.wings == "box":
			engines[0][4] = minf(engines[0][4], 1.17 / reach.high)
		return {"engines": engines, "wings": _outside(engines, reach)}
	var on_arms: bool = choice.mount in ["straight_arms", "swept_arms", "out_front"]
	var hull: Array = _points_of("body_" + str(choice.body)) if on_arms else []
	var states := []
	for lift in LIFTS:
		states.append({"lift": lift, "cost": absf(lift) * 2.0})
	if choice.mount in ShipBuild.BESIDE:
		states.append(_outside(engines, reach).merged({"cost": 1.0}))
	var best := {}
	var least := INF
	for state: Dictionary in states:
		var cost: float = state.cost
		var solid := hull.duplicate()
		for at: Vector3 in _points_of("wings_" + str(choice.wings)):
			solid.append(_wing_point(at, choice.wings, state))
		var placed := []
		for i in engines.size():
			var way := 0 if engines.size() == 1 else 1 if i == 0 else -1
			var place := _place(engines[i], solid, choice.engine, reach, on_arms, way, least - cost)
			if place.is_empty():
				break
			cost += place.cost
			placed.append(place.engine)
		if placed.size() == engines.size() and cost < least:
			least = cost
			best = {"engines": placed, "wings": state, "cost": cost}
	return best if best else {"engines": engines, "wings": {"lift": 0.0}, "cost": INF}


## The nearest place for an engine where nothing is in its way. way is 1 for one that
## may only go up and -1 for one that may only go down.
static func _place(engine: Array, solid: Array, kind: String, reach: Dictionary, sideways: bool, way: int, most: float) -> Dictionary:
	var seen := _seen(engine, solid, reach)
	for step: Array in _steps(sideways):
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
		if hits(moved, seen, kind, reach) == 0:
			return {"engine": moved, "cost": step[0]}
	return {}


## Every move an engine can make, the smallest first: [cost, x, y, size].
static func _steps(sideways: bool) -> Array:
	if not _tries.has(sideways):
		var all := []
		for size in SIZES:
			for up in range(-14, 31):
				for out in (range(-5, 5) if sideways else [0]):
					var x: float = out * 0.1
					var y: float = up * 0.05
					all.append([absf(x) * 1.5 + absf(y) + (1.0 - size) * 3.0, x, y, size])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_tries[sideways] = all
	return _tries[sideways]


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


## How many of these are in the engine or its fire. With 1 as the most to find it stops
## at the first.
static func hits(engine: Array, seen: Array[PackedVector2Array], kind: String, reach: Dictionary, most := 1) -> int:
	var part: Dictionary = ShipBuild.ENGINES[kind]
	var r: float = engine[4]
	var found := 0
	for i in 2:
		var size := Vector2(reach.wide * r + GAP, (reach.high - reach.low) * 0.5 * r + GAP)
		var middle := Vector2(engine[0], engine[1] + (reach.high + reach.low) * 0.5 * r)
		var square: bool = reach.wide > reach.high * 1.5
		if i == 1:
			size = part.flame * r + Vector2(GAP, GAP)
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
		"swept_back": Vector3(3.1, -0.4, 2.8), "swept_forward": Vector3(3.1, -0.4, -1.3)}[choice.wings]
	var x := WIDEST - wide * r
	var state := {"lift": 0.0, "narrow": (x - wide * r + HOLD - 0.8) / (tip.x - 0.8), "tall": 0.55 if choice.wings == "drooping" else 1.0}
	return {"engines": [[x, _wing_point(tip, choice.wings, state).y, tip.z - long * 0.5, long, r]], "wings": state}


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
		x = _beside(x, y, kind, state)
		if kind == "box" and absf(at.x) < 0.3:
			for engine: Array in state.beside:
				if engine[0] == 0.0:
					y = maxf(y, engine[1] + state.reach.high * engine[4])
	return Vector3(x * (-1.0 if at.x < 0.0 else 1.0), y, at.z)


static func _beside(x: float, y: float, kind: String, state: Dictionary) -> float:
	# Only the lower half of a box is fixed to the sides.
	if kind == "box" and (y > 0.0 or x < 0.3):
		return x
	var root: float = ROOTS.get(kind, 0.8)
	var tip: float = TIPS.get(kind, 3.0)
	var edge := 0.0
	for engine: Array in state.beside:
		var high: float = (state.reach.high - state.reach.low) * 0.5 * engine[4]
		var off: float = (y - engine[1] - (state.reach.high + state.reach.low) * 0.5 * engine[4]) / high
		edge = maxf(edge, engine[0] + state.reach.wide * engine[4] * sqrt(maxf(1.0 - off * off, 0.0)) - HOLD)
	if edge <= root:
		return x
	return remap(x, root, tip, edge, maxf(tip, edge + (0.3 if kind == "tall_tails" else 0.8)))


## How far a kind of engine reaches from its middle, as shares of its radius and length.
static func _reach_of(kind: String) -> Dictionary:
	if not _reach.has(kind):
		var box := AABB()
		for tri: Array in ShipBuild._tris("engine_" + kind):
			for corner: Array in tri:
				box = box.expand(corner[0])
		_reach[kind] = {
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
