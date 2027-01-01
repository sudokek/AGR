class_name LogoSpots
## Where on a ship a logo belongs: the flat middle of a wing, of the body's side, of the nose or an
## engine, as a race team would pick it. Never over a bend, a colored strip, a seam or a vent.
## start() looks at the whole ship once, on another thread, and find() picks the best place for a logo.

## How far apart the ship is looked at, and how far over it that starts (in the ship's own size).
const STEP := 0.1
const HIGH := 8.0
## As far as this a surface is still flat: how much it may turn, and how far it may be off.
const SAME_WAY := 0.99
const OFF := 0.035
## A surface that leans away more than this is better seen from another side.
const LEANS := 0.45
## How big a logo gets by itself, and how much of its flat place it takes.
const SIZES := Vector2(0.34, 1.9)
const TAKES := 0.86
## Where there is only a smaller one than this without a line, a logo may lie over thin panel lines
## and small vents: this much of it at most.
const NICE := 0.9
const LINED := 0.1
## As deep as this such a line or vent goes, and as wide as this (in steps) its hole may be.
const DEEP := 0.12
const HOLE := 3
## The sides of a line stand steeper than this, and a bend never does. Together with lines, a bend
## nobody sees is all right too.
const STEEP := 0.7
const GENTLE := 0.97
## How good a part is for one, and a place in the ship's second color, out of sight, or on a dark
## strip.
const PARTS := {"wings": 1.0, "body": 1.0, "nose": 0.95, "engine": 0.8, "extra": 0.5}
const SECOND := 0.75
const HIDDEN := 0.3
const SHADED := 0.5
## How many places are looked at closely, and with how many lines of sight.
const TRIES := 10
const LINES := 12

var _ship: GarageShip
var _task := -1
## One for each side the ship is looked at from: {out, right, up, from, wide, high, spots, clean,
## lined}. The last two say what is flat and hangs together there, without lines or with them.
var _maps: Array[Dictionary] = []
var _picture: Image


func _init(ship: GarageShip) -> void:
	_ship = ship


## Looks at the ship as it stands there now.
func start() -> void:
	finish()
	var pieces := _ship.solids()
	if GarageShip.is_ready_made(_ship.choice) and not Fleet.all()[_ship.choice.ship].has("paint"):
		_picture = ShipRows._picture_of(Fleet.all()[_ship.choice.ship])
	_task = WorkerThreadPool.add_task(func() -> void:
		var maps: Array[Dictionary] = []
		for side: Array in [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD]]:
			maps.append(_map(pieces, side[0], side[1], side[2]))
		_maps = maps, false, "Places for logos")


func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## The best place for a logo this wide and high (its longer side is 1), away from those that are
## there, as {at, out, up, size, slot}, or {}. `eye` is who looks, in the ship's own space, and `top`
## where up is for them.
func find(shape: Vector2, taken: Array, eye: Vector3, top: Vector3) -> Dictionary:
	finish()
	var pieces := _ship.solids()
	var clean := _best(pieces, shape, taken, eye, top, "clean")
	if clean and clean.size >= NICE * TAKES:
		return clean
	var lined := _best(pieces, shape, taken, eye, top, "lined")
	return lined if clean.is_empty() or lined and lined.score > clean.score * 1.25 else clean


func _best(pieces: Array, shape: Vector2, taken: Array, eye: Vector3, top: Vector3, how: String) -> Dictionary:
	var all: Array[Dictionary] = []
	for map in _maps:
		# On a side it stands upright. Lying flat, it is upright for whoever looks.
		var up: Vector3 = map.up
		if map.out == Vector3.UP:
			up = Vector3(signf(top.x), 0, 0) if absf(top.x) > absf(top.z) else Vector3(0, 0, signf(top.z) if top.z else -1.0)
		var lies := absf(up.dot(map.up)) < 0.5
		all.append_array(_places(map, Vector2(shape.y, shape.x) if lies else shape, up, taken, how))
	for place in all:
		place.score = PARTS.get(place.slot, 0.0) * (1.0 if _is_main(place.tone) else SHADED if place.tone is int and place.tone != ShipPaint.ACCENT else SECOND)
		var to_eye: Vector3 = (eye - place.at).normalized()
		if place.out.dot(to_eye) < 0.3 or _first(pieces, place.at + to_eye * 0.06, to_eye):
			place.score *= HIDDEN
		else:
			place.score *= lerpf(0.5, 1.0, place.out.dot(to_eye))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score * a.size > b.score * b.size)
	var best := {}
	for place in all.slice(0, TRIES):
		# Those after it are smaller still, or count for less.
		if best and place.score * place.size * 1.2 < best.score:
			break
		for shrinks in 4:
			if place.size < SIZES.x:
				break
			if _is_flat(pieces, place, shape, how == "lined"):
				_grow(pieces, place, shape, how == "lined")
				place.size *= TAKES
				place.score *= place.size
				if best.is_empty() or place.score > best.score:
					best = place
				break
			place.size *= 0.85
	return best


## The ship was only looked at roughly. Here the place becomes as big as it can be, moved a little
## to wherever there is more room.
func _grow(pieces: Array, place: Dictionary, shape: Vector2, lined: bool) -> void:
	var right: Vector3 = place.up.cross(place.out).normalized()
	for grows in 12:
		var bigger := place.duplicate()
		bigger.size = place.size * 1.1
		if bigger.size * TAKES > SIZES.y:
			return
		var fits := false
		for way: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			bigger.at = place.at + (right * way.x * shape.x + place.up * way.y * shape.y) * place.size * 0.06
			if _is_flat(pieces, bigger, shape, lined):
				fits = true
				break
		if not fits:
			return
		place.merge(bigger, true)


## Which of the player's colors is there where a line meets the ship: "main", "accent", "glass", or
## "" for what keeps its own.
func color_at(from: Vector3, way: Vector3) -> String:
	var spot := _first(_ship.solids(), from, way)
	if spot.is_empty():
		return ""
	if spot.tone is int:
		return {ShipPaint.BODY: "main", ShipPaint.SHADE: "main", ShipPaint.ACCENT: "accent", ShipPaint.GLASS: "glass"}.get(spot.tone, "")
	# Every shade of one of the three counts, as in ship_paint.gdshader.
	var color := Vector3(spot.tone.r, spot.tone.g, spot.tone.b)
	var best := ""
	var least := 0.16
	for i in 3:
		var own := Color(Fleet.all()[_ship.choice.ship].from[i]).srgb_to_linear()
		var one := Vector3(own.r, own.g, own.b)
		var off := (color - one * color.dot(one) / maxf(one.length_squared(), 0.00001)).length() / (color.length() + 0.001)
		if off < least:
			least = off
			best = ShipPaint.BY_HAND[i]
	return best


# --- Looking at the ship ---

## What a line meets first, as {slot, at, out, tone}.
func _first(pieces: Array, from: Vector3, way: Vector3) -> Dictionary:
	var near := INF
	var best := {}
	var which: Dictionary
	for piece: Dictionary in pieces:
		if not piece.box.intersects_ray(from, way):
			continue
		var found: Dictionary = piece.solid.intersect_ray(piece.into * from, (piece.into.basis * way).normalized())
		if found:
			var at: Vector3 = piece.at * (found.position as Vector3)
			if from.distance_to(at) < near:
				near = from.distance_to(at)
				best = found
				which = piece
	if best.is_empty():
		return {}
	var out: Vector3 = (which.into.basis.transposed() * (best.normal as Vector3)).normalized()
	return {"slot": which.slots[best.face_index] if which.slots is Array else which.slot, "at": which.at * (best.position as Vector3), "out": out if out.dot(way) < 0.0 else -out, "tone": _tone(which, best)}


## The color of a place, as one of the eight tones or as the picture has it.
func _tone(piece: Dictionary, found: Dictionary) -> Variant:
	var corners: PackedInt32Array = piece.corners
	var i: int = found.face_index * 3
	var uvs: PackedVector2Array = piece.uvs
	if corners:
		i = corners[i]
	if _picture == null or uvs[i].x > 1.5:
		return int(uvs[i].x * 8.0)
	var b: int = corners[found.face_index * 3 + 1] if corners else i + 1
	var c: int = corners[found.face_index * 3 + 2] if corners else i + 2
	var points: PackedVector3Array = piece.points
	var share := Geometry3D.get_triangle_barycentric_coords(found.position, points[i], points[b], points[c])
	return ShipRows._pixel(_picture, uvs[i] * share.x + uvs[b] * share.y + uvs[c] * share.z)


## Whether it is the ship's first color, where a logo stands out best.
func _is_main(tone: Variant) -> bool:
	if tone is int:
		return tone == ShipPaint.BODY
	var own := Color(Fleet.all()[_ship.choice.ship].from[0]).srgb_to_linear()
	return absf(tone.r - own.r) + absf(tone.g - own.g) + absf(tone.b - own.b) < 0.3


static func _same(a: Variant, b: Variant) -> bool:
	if a is Color and b is Color:
		return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.2
	return typeof(a) == typeof(b) and a == b


func _map(pieces: Array, out: Vector3, right: Vector3, up: Vector3) -> Dictionary:
	var whole := AABB()
	for piece: Dictionary in pieces:
		whole = piece.box if whole.size == Vector3.ZERO else whole.merge(piece.box)
	var from := whole.get_center() - right * absf(whole.size.dot(right)) * 0.5 - up * absf(whole.size.dot(up)) * 0.5
	from += out * (HIGH - from.dot(out))
	var wide := ceili(absf(whole.size.dot(right)) / STEP)
	var high := ceili(absf(whole.size.dot(up)) / STEP)
	var spots: Array = []
	spots.resize(wide * high)
	for y in high:
		for x in wide:
			var spot := _first(pieces, from + right * (x + 0.5) * STEP + up * (y + 0.5) * STEP, -out)
			if spot and spot.out.dot(out) > LEANS and PARTS.has(spot.slot):
				spots[y * wide + x] = spot
	return {"out": out, "right": right, "up": up, "from": from, "wide": wide, "high": high, "spots": spots, "clean": _patches(spots, wide, false), "lined": _patches(spots, wide, true)}


## What is flat and hangs together is one patch: [the patch of each spot, the middle of each patch, a spot
## of each patch].
func _patches(spots: Array, wide: int, lined: bool) -> Array:
	var patch := PackedInt32Array()
	patch.resize(spots.size())
	var middles := [Vector2.ZERO]
	var firsts: Array = [null]
	for start in spots.size():
		if spots[start] == null or patch[start]:
			continue
		var first: Dictionary = spots[start]
		var open := [start]
		var middle := Vector2.ZERO
		patch[start] = middles.size()
		var i := 0
		while i < open.size():
			var at: int = open[i]
			i += 1
			middle += Vector2(at % wide, at / wide)
			for next: int in [at - 1 if at % wide else -1, at + 1 if (at + 1) % wide else -1, at - wide, at + wide]:
				if next < 0 or next >= spots.size() or spots[next] == null or patch[next]:
					continue
				var one: Dictionary = spots[next]
				if one.slot == first.slot and one.out.dot(first.out) > (GENTLE if lined else SAME_WAY) and absf((one.at - first.at).dot(first.out)) < (DEEP if lined else OFF) and (lined or _same(one.tone, first.tone)):
					patch[next] = middles.size()
					open.append(next)
		middles.append(middle / open.size())
		firsts.append(first)
	if lined:
		patch = _filled(patch, wide)
	return [patch, middles, firsts]


## The same with the holes that lines and vents make in a patch closed.
static func _filled(patch: PackedInt32Array, wide: int) -> PackedInt32Array:
	var full := patch.duplicate()
	var high := patch.size() / wide
	for at in patch.size():
		var found := {}
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			for far in range(1, HOLE + 1):
				var spot := Vector2i(at % wide, at / wide) + way * far
				if spot.x < 0 or spot.y < 0 or spot.x >= wide or spot.y >= high:
					break
				var id := patch[spot.y * wide + spot.x]
				if id and id != patch[at]:
					found[id] = found.get(id, 0) + 1
					break
		for id: int in found:
			if found[id] == 4:
				full[at] = id
	return full


# --- Picking one ---

## The biggest place on each flat patch, as near to its middle as it can be.
func _places(map: Dictionary, shape: Vector2, up: Vector3, taken: Array, how: String) -> Array[Dictionary]:
	var patch: PackedInt32Array = map[how][0]
	var middles: Array = map[how][1]
	# Looked at so that the logo is a square there, which makes the biggest one easy to find.
	var cell := shape / maxf(shape.x, shape.y)
	cell *= 1.0 if minf(cell.x, cell.y) > 0.6 else 1.5
	var wide := floori(map.wide / cell.x)
	var high := floori(map.high / cell.y)
	var sizes := PackedInt32Array()
	sizes.resize(wide * high)
	var ids := PackedInt32Array()
	ids.resize(wide * high)
	var best := {}
	for y in high:
		for x in wide:
			var i := y * wide + x
			var from := int((y + 0.5) * cell.y) * int(map.wide) + int((x + 0.5) * cell.x)
			var id := patch[from]
			if id == 0 or map.spots[from] and taken.any(func(one: Array) -> bool: return one[0] == map.spots[from].slot and one[1].distance_to(map.spots[from].at) < one[2]):
				continue
			ids[i] = id
			sizes[i] = 1
			if x and y and ids[i - 1] == id and ids[i - wide] == id and ids[i - wide - 1] == id:
				sizes[i] = mini(mini(sizes[i - 1], sizes[i - wide]), sizes[i - wide - 1]) + 1
			var middle := (Vector2(x + 1, y + 1) - Vector2.ONE * sizes[i] * 0.5) * cell
			var away := middle.distance_to(middles[id] + Vector2.ONE * 0.5)
			if not best.has(id) or sizes[i] > best[id][0] or sizes[i] == best[id][0] and away < best[id][1]:
				best[id] = [sizes[i], away, middle]
	var found: Array[Dictionary] = []
	for id: int in best:
		var size: float = best[id][0] * maxf(cell.x, cell.y) * STEP
		if size < SIZES.x:
			continue
		var middle: Vector2 = best[id][2]
		# Its middle may be on a line or a vent, so it lies as the whole patch does.
		var spot: Dictionary = map[how][2][id]
		# Right on the surface, where the line through its middle goes in.
		var start: Vector3 = map.from + map.right * middle.x * STEP + map.up * middle.y * STEP
		var at: Vector3 = start - map.out * ((start - spot.at).dot(spot.out) / (map.out as Vector3).dot(spot.out))
		if map.out == Vector3.UP and absf(at.x) < STEP:
			at.x = 0.0
		found.append({"at": at, "out": spot.out, "up": (up - spot.out * up.dot(spot.out)).normalized(), "size": minf(size, SIZES.y), "slot": spot.slot, "tone": spot.tone})
	return found


## Whether all of it lies on one surface in one color, looked at much more closely. The lines lie
## across it at a slant, so that a thin seam doesn't slip through between them. With `lined`, seams
## and vents may be on it, but nothing as wide as a strip.
func _is_flat(pieces: Array, place: Dictionary, shape: Vector2, lined: bool) -> bool:
	# Each color on it with how often it is there. A vent can be right in the middle.
	var tones := []
	var right: Vector3 = place.up.cross(place.out).normalized()
	for i in LINES * LINES:
		var on: Vector2 = Vector2(fposmod((i % LINES + 0.37 * (i / LINES)) / LINES, 1.0) - 0.5, (i / LINES + fposmod(0.29 * (i % LINES), 1.0)) / LINES - 0.5) * shape * place.size
		var spot := _first(pieces, place.at + right * on.x + place.up * on.y + place.out * 0.5, -place.out)
		if spot.is_empty() or spot.slot != place.slot:
			return false
		var same: float = spot.out.dot(place.out)
		var off := absf((spot.at - place.at).dot(place.out))
		if off > (DEEP if lined else OFF):
			return false
		if not lined:
			if same < SAME_WAY - 0.01 or not _same(spot.tone, place.tone):
				return false
			continue
		# A line is narrow and dark and may lean any way. What leans and has the same color is a bend.
		if off > OFF and same > SAME_WAY or same < STEEP:
			continue
		if same < GENTLE:
			if _same(spot.tone, place.tone):
				return false
			continue
		var known := tones.filter(func(one: Array) -> bool: return _same(one[0], spot.tone))
		if known:
			known[0][1] += 1
		else:
			tones.append([spot.tone, 1])
	if not lined:
		return true
	tones.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if tones.is_empty() or LINES * LINES - tones[0][1] > LINES * LINES * LINED:
		return false
	place.tone = tones[0][0]
	return true
