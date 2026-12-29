class_name ShipGear
## The hover gear in the belly of a ship. A gear is only a design, a list of pieces in GearDesigns
## with their places as shares of the belly, so that any of them fits under any body: this feels
## the belly of the ship from below, cuts the wells out of it and builds the pieces into them.
## Only what is drawn gets it. What the ship touches things with, breaks into and weighs goes by
## the ship alone. All in the ship's own size, x to the right, y up, z back.

## The tones of the ship's own paint, as art/ships/make_ships.py has them.
enum {BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT}
## Goes up when gear gets built differently, so that what is written down is made again.
const VERSION := 1
## Where tools/bake_shapes.gd writes down the racers' ships with their own gear.
const DIR := "res://assets/gear/"
## How far anything stands out of the belly at most, and that only where the ship itself has
## something lower than it.
const DEEP := 0.17
## The lowest that gear may come: 7 cm over the road.
const FLOOR := -1.8
## With less room than this under the belly, what would stand out of it lies in a bay instead.
const LEAST_ROOM := 0.05
const BAY := 0.1
const BIN := 0.3
## What is lower than the hull by more than this is in the way.
const SLACK := 0.03
const WIDEST := 1.25
## A bought ship's picture has no place for the gear's tones. They lie this far to the right of it,
## where shaders/ship_paint.gdshader knows them by.
const PAST_PICTURE := Vector2(2.0, 0.0)
## How far to each side hulls are looked for.
const EDGE := 2.6
## Flat belly in the middle that has at least this much, its length times half its width, is enough.
## With less it looks for a hull beside it.
const ENOUGH := 2.2

var _bins := {}
var _hull_bins := {}
var _hull := PackedVector3Array()
var _all := PackedVector3Array()
var _own: bool
## The stretch of flat belly: from, to and half its width.
var _middle := 0.0
var _from := 0.0
var _to := 0.0
var _wide := 0.0
var _room := 0.0
## Whether the ship is painted from a picture of its own instead of the eight tones.
var _picture := false
## What is left of the skin around the gear, as [corners, normal, place in the picture]. In a ship
## with a picture of its own, which is shaded smoothly too, the place is [corners, places, normals]
## of the triangle it was cut from.
var _skin: Array[Array] = []
var _made: Array[Array] = []
var _bays: Array[PackedVector2Array] = []


## A ship's triangles with a gear in its belly, or as they were where there is no room for it.
## hull is the body alone, for a ship built from parts: what its other parts cover is left free.
## all is the whole ship, where only its body is asked for. picture is for a bought ship, which isn't
## painted with the eight tones: see PAST_PICTURE.
static func fit(ship: Array, gear: String, hull := [], all := ship, picture := false) -> Array:
	if not GearDesigns.ALL.has(gear):
		return ship
	var made := ShipGear.new()
	made._picture = picture
	var design: Dictionary = GearDesigns.ALL[gear]
	return made._fit(ship, design.pictured if picture and design.has("pictured") else design.pieces, hull, all)


## What a racer's ship with its own gear was made from: the gear's design and the ship's model.
static func made_from(id: String, model: String) -> String:
	return "%d %d %s" % [VERSION, hash(GearDesigns.ALL.get(id, {})), ShipShape.fingerprint(model)]


## A racer's ship with its own gear as it was written down, or null if there is none or an old one.
static func ready_made(id: String, model: String) -> ShipShape:
	var path := DIR + id + ".shape.res"
	if not ResourceLoader.exists(path):
		return null
	var shape := load(path) as ShipShape
	# Without the model file, in a finished build, only the design can be told.
	return shape if shape and shape.version == ShipShape.VERSION and shape.made_from.begins_with(made_from(id, model)) else null


## The gear a ship wears: the one it was given, or else the one of its body.
static func of(choice: Dictionary) -> String:
	var own := str(choice.get("gear", ""))
	if GearDesigns.ALL.has(own):
		return own
	return str(choice.body if choice.has("body") else choice.get("ship", ""))


func _fit(ship: Array, pieces: Array, hull: Array, all: Array) -> Array:
	_all = _corners(all)
	_bins = _sorted(_all)
	_own = hull.is_empty()
	_hull = _all if _own else _corners(hull)
	_hull_bins = _bins if _own else _sorted(_hull)
	for middle in _hulls():
		if _find_run(middle):
			ship = _build(ship, pieces)
	return ship


func _build(ship: Array, pieces: Array) -> Array:
	_skin.clear()
	_made.clear()
	_bays.clear()
	var kept := _take_belly(ship)
	var pairs := []
	for piece: Dictionary in pieces:
		for side: float in ([1.0, -1.0] if _is_pair(piece) else [1.0]):
			pairs.append([piece, side])
	if _room < LEAST_ROOM:
		for pair: Array in pairs:
			if pair[0].has("rib"):
				_bays.append(_around(_path(pair[0], pair[1])))
		for i in _bays.size():
			_dig_bay(i)
	for pair: Array in pairs:
		if pair[0].has("well"):
			_well(pair[0], pair[1])
		elif pair[0].has("line"):
			_line(pair[0], pair[1])
	for pair: Array in pairs:
		if pair[0].has("rib"):
			_rib(_path(pair[0], pair[1]), pair[0].tone, pair[0].get("crown", 0.5))
		elif pair[0].has("bar"):
			var at: Array = pair[0].bar
			_bar(_place(at[0] * pair[1], at[1]), _place(at[2] * pair[1], at[3]), pair[0].wide, pair[0].get("low", -0.05), pair[0].high, pair[0].tone, pair[0].get("top", 0.5))
	return _joined(ship, kept)


static func _is_pair(piece: Dictionary) -> bool:
	if piece.get("once", false):
		return false
	if piece.has("rib"):
		return (piece.rib as Array).any(func(spot: Array) -> bool: return absf(spot[0]) > 0.001)
	if piece.has("bar"):
		return absf(piece.bar[0] + piece.bar[2]) > 0.001
	return absf(piece.get("x", 0.0)) > 0.001


# Feeling the belly.

static func _corners(arrays: Array) -> PackedVector3Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return points
	var corners := PackedVector3Array()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		corners.append(points[i])
	return corners


## The triangles by the squares of ground they are over.
static func _sorted(corners: PackedVector3Array) -> Dictionary:
	var bins := {}
	for i in range(0, corners.size(), 3):
		var a := corners[i]
		var b := corners[i + 1]
		var c := corners[i + 2]
		if minf(a.y, minf(b.y, c.y)) > 0.6 or absf((b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)) < 1e-7:
			continue
		if minf(a.x, minf(b.x, c.x)) > EDGE or maxf(a.x, maxf(b.x, c.x)) < -EDGE:
			continue
		for x in range(floori(maxf(minf(a.x, minf(b.x, c.x)), -EDGE) / BIN), floori(minf(maxf(a.x, maxf(b.x, c.x)), EDGE) / BIN) + 1):
			for z in range(floori(minf(a.z, minf(b.z, c.z)) / BIN), floori(maxf(a.z, maxf(b.z, c.z)) / BIN) + 1):
				if not bins.has(Vector2i(x, z)):
					bins[Vector2i(x, z)] = PackedInt32Array()
				bins[Vector2i(x, z)].append(i)
	return bins


## The lowest height over a place, INF beside the ship.
static func _low(corners: PackedVector3Array, bins: Dictionary, x: float, z: float) -> float:
	var lowest := INF
	for i: int in bins.get(Vector2i(floori(x / BIN), floori(z / BIN)), PackedInt32Array()):
		var a := corners[i]
		var b := corners[i + 1]
		var c := corners[i + 2]
		var whole := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / whole
		var v := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / whole
		if u > -0.0001 and v > -0.0001 and u + v < 1.0001:
			lowest = minf(lowest, a.y * u + b.y * v + c.y * (1.0 - u - v))
	return lowest


## The height of the hull over a place, INF where something else is lower.
func _at(x: float, z: float) -> float:
	var hull := _low(_hull, _hull_bins, x, z)
	if not _own and _low(_all, _bins, x, z) < hull - SLACK:
		return INF
	return hull


## How far to each side the belly stays about as low as in the middle.
func _flat(z: float) -> float:
	var middle := _at(_middle + 0.02, z)
	if middle == INF:
		return 0.0
	var x := 0.0
	while x < 1.6 and absf(_at(_middle + x + 0.05, z) - middle) <= 0.1 and absf(_at(_middle - x - 0.05, z) - middle) <= 0.1:
		x += 0.05
	return x


## The middles of the hulls that get the gear. That is the middle of the ship, unless there is little
## or nothing there and its hulls lie beside it. Then each of them gets one.
func _hulls() -> Array[float]:
	var there := (_to - _from) * _wide if _find_run(0.0) else 0.0
	if there >= ENOUGH:
		return [0.0]
	var found: Array[Vector2] = []
	for i in range(-12, 13):
		if _find_run(i * 0.2):
			# To the middle of its flat part.
			var at := i * 0.2
			var z := (_from + _to) * 0.5
			var left := 0.0
			var right := 0.0
			var height := _at(at + 0.02, z)
			while right < 1.6 and absf(_at(at + right + 0.05, z) - height) <= 0.1:
				right += 0.05
			while left < 1.6 and absf(_at(at - left - 0.05, z) - height) <= 0.1:
				left += 0.05
			at = snappedf(at + (right - left) * 0.5, 0.01)
			# Its twin on the other side gets the same place.
			for side: float in [at, -at]:
				if _find_run(side):
					found.append(Vector2((_to - _from) * _wide, side))
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x > b.x)
	if found.is_empty() or found[0].x < there * 1.3:
		return [0.0]
	var middles: Array[float] = []
	for one in found:
		if one.x > found[0].x * 0.6 and middles.all(func(other: float) -> bool: return absf(other - one.y) > 0.6):
			middles.append(one.y)
	return middles


## Finds the longest stretch of belly with room for gear along a hull.
func _find_run(middle: float) -> bool:
	_middle = middle
	var ends := Vector2(INF, -INF)
	for bin: Vector2i in _hull_bins:
		ends = Vector2(minf(ends.x, bin.y * BIN), maxf(ends.y, (bin.y + 1) * BIN))
	var flat := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var steps := roundi((ends.y - ends.x) / 0.1)
	for i in steps:
		flat.append(_flat(ends.x + i * 0.1))
		heights.append(_at(_middle + 0.02, ends.x + i * 0.1))
	var best := Vector2i.ZERO
	var start := -1
	# A round tube is only flat along its lowest side.
	var least := 0.4 if Array(flat).max() >= 0.4 else 0.15
	for i in steps + 1:
		var fits := i < steps and flat[i] >= least and heights[i] < -0.3 and (start < 0 or absf(heights[i] - heights[i - 1]) < 0.09)
		if fits and start < 0:
			start = i
		elif not fits and start >= 0:
			if i - 1 - start > best.y - best.x:
				best = Vector2i(start, i - 1)
			start = -1
	if best.y - best.x < 15:
		return false
	# Not where it climbs to the nose or the tail.
	var low := INF
	for i in range(best.x, best.y + 1):
		low = minf(low, heights[i])
	while heights[best.x] > low + 0.22:
		best.x += 1
	while heights[best.y] > low + 0.22:
		best.y -= 1
	var widths := flat.slice(best.x + 1, best.y)
	widths.sort()
	_from = ends.x + (best.x + 1) * 0.1
	_to = ends.x + (best.y - 1) * 0.1
	_wide = minf(widths[floori(widths.size() / 4.0)], WIDEST)
	var lowest := INF
	for at in _all:
		lowest = minf(lowest, at.y)
	_room = clampf(low - maxf(lowest, FLOOR) - 0.02, 0.0, DEEP)
	return _to - _from >= 1.2


## Where a share of the belly is: x from the middle to its side, z from front to back.
func _place(x: float, z: float) -> Vector2:
	var along := lerpf(_from, _to, z)
	return Vector2(_middle + x * clampf(_flat(along), minf(0.3, _wide), _wide), along)


func _spot(at: Vector2, out := 0.0) -> Vector3:
	var height := _low(_hull, _hull_bins, at.x, at.y)
	if height == INF:
		height = _low(_hull, _hull_bins, _middle, at.y)
	return Vector3(at.x, height - out, at.y)


# Cutting.

## Takes the triangles of the belly out of the ship to work on them. Returns the numbers of the
## ones that stay as they are.
func _take_belly(ship: Array) -> PackedInt32Array:
	var points: PackedVector3Array = ship[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = ship[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = ship[Mesh.ARRAY_NORMAL]
	var index := PackedInt32Array()
	if ship[Mesh.ARRAY_INDEX] == null:
		index = PackedInt32Array(range(points.size()))
	else:
		index = ship[Mesh.ARRAY_INDEX]
	var high := -INF
	for i in 11:
		var height := _at(_middle + 0.02, lerpf(_from, _to, i / 10.0))
		if height < INF:
			high = maxf(high, height)
	var kept := PackedInt32Array()
	for i in range(0, index.size(), 3):
		var a := points[index[i]]
		var b := points[index[i + 1]]
		var c := points[index[i + 2]]
		if minf(a.y, minf(b.y, c.y)) > high + 0.3 or minf(a.z, minf(b.z, c.z)) > _to + 0.3 or maxf(a.z, maxf(b.z, c.z)) < _from - 0.3 \
				or minf(a.x, minf(b.x, c.x)) > _middle + EDGE or maxf(a.x, maxf(b.x, c.x)) < _middle - EDGE:
			kept.append_array([index[i], index[i + 1], index[i + 2]])
		else:
			var corners := PackedVector3Array([a, b, c])
			var place: Variant = [corners, PackedVector2Array([uvs[index[i]], uvs[index[i + 1]], uvs[index[i + 2]]]), PackedVector3Array([normals[index[i]], normals[index[i + 1]], normals[index[i + 2]]])] if _picture else uvs[index[i]]
			_skin.append([corners, normals[index[i]], place])
	return kept


## Takes the skin away inside a convex outline, up to a height.
func _cut(shape: PackedVector2Array, up: float) -> void:
	var box := Rect2(shape[0], Vector2.ZERO)
	var middle := Vector2.ZERO
	for p in shape:
		box = box.expand(p)
		middle += p / shape.size()
	var left: Array[Array] = []
	for face in _skin:
		var rest: PackedVector3Array = face[0]
		var over := Rect2(rest[0].x, rest[0].z, 0.0, 0.0)
		var low := INF
		for p in rest:
			over = over.expand(Vector2(p.x, p.z))
			low = minf(low, p.y)
		if low > up or not box.intersects(over, true):
			left.append(face)
			continue
		var outside: Array[PackedVector3Array] = []
		for i in shape.size():
			var p := shape[i]
			var way := (shape[(i + 1) % shape.size()] - p).orthogonal()
			if way.dot(middle - p) > 0.0:
				way = -way
			var inner := PackedVector3Array()
			var outer := PackedVector3Array()
			var most := -INF
			for k in rest.size():
				var v := rest[k]
				var w := rest[(k + 1) % rest.size()]
				var a := way.dot(Vector2(v.x, v.z) - p)
				var b := way.dot(Vector2(w.x, w.z) - p)
				most = maxf(most, a)
				if a <= 0.0:
					inner.append(v)
				if a >= 0.0:
					outer.append(v)
				if a * b < 0.0:
					inner.append(v.lerp(w, a / (a - b)))
					outer.append(inner[-1])
			if outer.size() >= 3 and most > 0.0:
				outside.append(outer)
			rest = inner
			if rest.size() < 3:
				break
		var height := 0.0
		for v in rest:
			height += v.y / rest.size()
		if rest.size() < 3 or height > up:
			left.append(face)
			continue
		for piece in outside:
			if _facing(piece).length() > 1e-6:
				left.append([piece, face[1], face[2]])
	_skin = left


## A convex outline made smaller by a distance on every side.
static func _inset(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var n := shape.size()
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / n
	var ways := PackedVector2Array()
	var offs := PackedFloat32Array()
	for i in n:
		var way := (shape[(i + 1) % n] - shape[i]).orthogonal().normalized()
		if way.dot(middle - shape[i]) > 0.0:
			way = -way
		ways.append(way)
		offs.append(way.dot(shape[i]) - by)
	var smaller := PackedVector2Array()
	for i in n:
		var a := ways[i - 1]
		var b := ways[i]
		var k := a.cross(b)
		smaller.append(shape[i].lerp(middle, 0.1) if absf(k) < 1e-5 else Vector2(offs[i - 1] * b.y - offs[i] * a.y, a.x * offs[i] - b.x * offs[i - 1]) / k)
	return smaller


## From the middle of an outline to its nearest side.
static func _reach(shape: PackedVector2Array) -> float:
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	var least := INF
	for i in shape.size():
		least = minf(least, absf((shape[(i + 1) % shape.size()] - shape[i]).orthogonal().normalized().dot(middle - shape[i])))
	return least


# Building.

static func _facing(ring: PackedVector3Array) -> Vector3:
	var total := Vector3.ZERO
	for i in ring.size():
		total += ring[i].cross(ring[(i + 1) % ring.size()])
	return total


## Skins rings, each given with the tone of what leads to the next one. A closed piece faces
## outward, an open one, a well, the way its floor does: down.
func _loft(rings: Array[PackedVector3Array], tones: Array, front: int, back: int, holes := -1) -> void:
	var faces: Array[Array] = []
	var n := rings[0].size()
	var middle := Vector3.ZERO
	for ring in rings:
		for p in ring:
			middle += p / (n * rings.size())
	for i in rings.size() - 1:
		for j in n:
			var k := (j + 1) % n
			faces.append([PackedVector3Array([rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]]), tones[i]])
	if front >= 0:
		var turned := rings[0].duplicate()
		turned.reverse()
		faces.append([turned, front])
	faces.append([rings[-1], back])
	var wrong := _facing(rings[-1]).y > 0.0
	if front >= 0:
		var volume := 0.0
		for face in faces:
			var ring: PackedVector3Array = face[0]
			for i in range(1, ring.size() - 1):
				volume += (ring[0] - middle).dot((ring[i] - middle).cross(ring[i + 1] - middle))
		wrong = volume < 0.0
	for face in faces:
		var ring: PackedVector3Array = face[0]
		var facing := _facing(ring)
		if facing.length() < 1e-7:
			continue
		if holes >= 0 and _in_other_bay(ring, holes):
			continue
		if not wrong:
			# Godot shows the side a face runs clockwise on.
			ring.reverse()
		var made := [ring, (-facing if wrong else facing).normalized(), Vector2((face[1] + 0.5) / 8.0, 0.5)]
		if holes >= 0:
			_skin.append(made)
		else:
			_made.append(made)


## Whether a side of a bay would stand in the middle of another one.
func _in_other_bay(ring: PackedVector3Array, bay: int) -> bool:
	if absf(_facing(ring).normalized().y) > 0.9:
		return false
	var middle := Vector3.ZERO
	for p in ring:
		middle += p / ring.size()
	for i in _bays.size():
		if i != bay and Geometry2D.is_point_in_polygon(Vector2(middle.x, middle.z), _bays[i]):
			return true
	return false


func _ring(shape: PackedVector2Array, out: float, parts := 2) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in shape.size():
		for k in parts:
			ring.append(_spot(shape[i].lerp(shape[(i + 1) % shape.size()], float(k) / parts), minf(out, _room)))
	return ring


## Where a fairing would stand out of a belly that has no room under it: a shallow bay for it.
func _dig_bay(i: int) -> void:
	var shape := _bays[i]
	var top := -INF
	for p in shape:
		top = maxf(top, _spot(p).y)
	_cut(shape, top + BAY * 0.7)
	# Its floor counts as belly from here on, so that the pads cut through it.
	_loft([_ring(shape, 0.0, 1), _ring(_inset(shape, minf(0.05, _reach(shape) * 0.5)), -BAY, 1)], [SHADE], -1, DARK, i)


func _path(piece: Dictionary, side: float) -> Array[Array]:
	var path: Array[Array] = []
	for spot: Array in piece.rib:
		path.append([_place(spot[0] * side, spot[1]), spot[2] * _wide, spot[3]])
	return path


## The convex outline around a fairing, with a gap.
static func _around(path: Array[Array]) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in path.size():
		var side: Vector2 = (path[mini(i + 1, path.size() - 1)][0] - path[maxi(i - 1, 0)][0]).orthogonal().normalized() * (path[i][1] + 0.06)
		points.append_array([path[i][0] + side, path[i][0] - side])
	var hull := Geometry2D.convex_hull(points)
	hull.resize(hull.size() - 1)
	return hull


## A fairing that lies along the belly, or in its bay.
func _rib(path: Array[Array], tone: int, crown: float) -> void:
	var sunk := _room < LEAST_ROOM
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var side: Vector2 = (path[mini(i + 1, path.size() - 1)][0] - path[maxi(i - 1, 0)][0]).orthogonal().normalized() * path[i][1]
		var out: float = path[i][2]
		var base := -0.05
		if sunk:
			out = -BAY + clampf(out / DEEP, 0.0, 1.0) * (BAY - 0.01)
			base = -BAY - 0.02
		else:
			out = minf(out, _room)
		var ring := PackedVector3Array()
		for spot: Vector2 in [Vector2(-1.0, 0.0), Vector2(-crown - 0.22, 0.72), Vector2(-crown + 0.1, 1.0), Vector2(crown - 0.1, 1.0), Vector2(crown + 0.22, 0.72), Vector2(1.0, 0.0)]:
			ring.append(_spot(path[i][0] + side * spot.x, lerpf(base, out, spot.y)))
		rings.append(ring)
	var tones := []
	tones.resize(rings.size())
	tones.fill(tone)
	_loft(rings, tones, tone, tone)


## A blade between two places, its edge toward the road. low and high: how far out of the belly.
func _bar(a: Vector2, b: Vector2, wide: float, low: float, high: float, tone: int, top := 0.4) -> void:
	var side := (b - a).orthogonal().normalized() * wide * 0.5
	if high > 0.0 and _room < LEAST_ROOM:
		high = -0.005
		low = -BAY - 0.02
	high = minf(high, _room + 0.015)
	var rings: Array[PackedVector3Array] = []
	for p: Vector2 in [a, b]:
		rings.append(PackedVector3Array([_spot(p - side, low), _spot(p + side, low), _spot(p + side * top, high), _spot(p - side * top, high)]))
	_loft(rings, [tone, tone], tone, tone)


## A thin inlaid line that can widen on its way back.
func _line(piece: Dictionary, side: float) -> void:
	var a := _place(piece.get("x", 0.0) * side, piece.line[0])
	var b := _place(piece.get("x2", piece.get("x", 0.0)) * side, piece.line[1])
	var way := (b - a).orthogonal().normalized()
	var shape := PackedVector2Array([a + way * piece.line[2], b + way * piece.line[3], b - way * piece.line[3], a - way * piece.line[2]])
	_cut(shape, _spot((a + b) * 0.5).y + 0.1)
	_loft([_ring(shape, 0.0, 3), _ring(_inset(shape, 0.012), -0.04, 3)], [piece.tone], -1, piece.tone)


## The outlines, within 1 to each side and to front and back. Always convex.
static func _outline(kind: String, sides: int) -> PackedVector2Array:
	match kind:
		"arrow": return PackedVector2Array([Vector2(0.0, -1.0), Vector2(1.0, 0.64), Vector2(0.0, 1.0), Vector2(-1.0, 0.64)])
		"drop": return PackedVector2Array([Vector2(-0.45, -1.0), Vector2(0.45, -1.0), Vector2(1.0, -0.55), Vector2(0.9, -0.1), Vector2(0.12, 1.0), Vector2(-0.12, 1.0), Vector2(-0.9, -0.1), Vector2(-1.0, -0.55)])
		"fang": return PackedVector2Array([Vector2(-0.8, -0.9), Vector2(0.2, -1.0), Vector2(1.0, -0.45), Vector2(0.75, 0.2), Vector2(0.1, 1.0), Vector2(-0.45, 0.35), Vector2(-0.9, -0.4)])
		"leaf": return PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.72, -0.45), Vector2(1.0, 0.1), Vector2(0.7, 0.6), Vector2(0.0, 1.0), Vector2(-0.7, 0.6), Vector2(-1.0, 0.1), Vector2(-0.72, -0.45)])
		"gem": return PackedVector2Array([Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)])
		"box": return PackedVector2Array([Vector2(-0.8, -1.0), Vector2(0.8, -1.0), Vector2(1.0, -0.8), Vector2(1.0, 0.8), Vector2(0.8, 1.0), Vector2(-0.8, 1.0), Vector2(-1.0, 0.8), Vector2(-1.0, -0.8)])
		"wedge": return PackedVector2Array([Vector2(-0.5, -1.0), Vector2(0.5, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)])
		"tri": return PackedVector2Array([Vector2(0.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)])
	var oval := PackedVector2Array()
	for i in sides:
		oval.append(Vector2.from_angle(TAU * (i + 0.5) / sides))
	return oval


## How a well goes down, as [how far in from the edge as a share of the way to the middle, how
## far out of the belly, the tone from there on]. The last one's tone is the floor's.
static func _steps(look: String, rim: int) -> Array:
	match look:
		"lens": return [[0.0, 0.0, rim], [0.18, 0.0, DARK], [0.25, -0.05, SHADE], [0.46, -0.13, GLOW]]
		"slit": return [[0.0, 0.0, rim], [0.14, 0.0, DARK], [0.32, -0.15, GLOW]]
		"vent": return [[0.0, 0.0, rim], [0.12, 0.0, SHADE], [0.3, -0.12, DARK]]
		"disc": return [[0.0, 0.0, rim], [0.1, 0.03, rim], [0.18, 0.03, DARK], [0.26, -0.12, GLOW], [0.44, -0.12, DARK], [0.5, -0.02, rim], [0.72, -0.01, SHADE]]
		"ring": return [[0.0, 0.0, SHADE], [0.12, -0.04, rim], [0.2, -0.04, DARK], [0.24, -0.14, GLOW], [0.36, -0.14, DARK], [0.4, -0.04, rim], [0.5, -0.04, DARK], [0.54, -0.14, GLOW], [0.68, -0.14, DARK], [0.74, -0.03, rim]]
		"dish": return [[0.0, 0.0, rim], [0.1, 0.02, SHADE], [0.45, -0.1, DARK], [0.55, -0.15, GLOW]]
	return [[0.0, 0.0, SHADE], [0.1, 0.05, rim], [0.17, 0.05, DARK], [0.36, -0.17, GLOW], [0.68, -0.17, rim], [0.74, -0.07, rim], [0.88, -0.03, DARK]]


## A hole in the belly with a sloped edge, and what is in it.
func _well(piece: Dictionary, side: float) -> void:
	var middle := _place(piece.get("x", 0.0) * side, piece.at)
	var size := Vector2(piece.wide * _wide, piece.long * (_to - _from))
	if piece.get("round", false):
		size = Vector2.ONE * minf(size.x, size.y)
	var turn := deg_to_rad(piece.get("turn", 0.0))
	var shape := PackedVector2Array()
	for p in _outline(piece.well, piece.get("sides", 8)):
		var at := (p * size).rotated(turn)
		shape.append(middle + Vector2(at.x * side, at.y))
	var steps := _steps(piece.get("look", "bowl"), piece.get("rim", METAL))
	var reach := _reach(shape)
	var top := -INF
	for p in shape:
		top = maxf(top, _spot(p).y)
	_cut(shape, top + 0.17)
	var rings: Array[PackedVector3Array] = []
	var tones := []
	var parts := 1 if shape.size() > 9 else 2
	# A small one isn't as deep as a big one.
	var deep := minf(1.0, reach / 0.2)
	for step: Array in steps:
		rings.append(_ring(_inset(shape, step[0] * reach) if step[0] > 0.0 else shape, step[1] * deep, parts))
		tones.append(step[2])
	_loft(rings, tones, -1, tones[-1])
	var tone: int = piece.get("bars", piece.get("rim", METAL))
	var count: int = piece.get("count", 4)
	var low := -0.19 * deep
	match piece.get("cross", ""):
		"vanes":
			for i in count:
				var way := Vector2.from_angle(TAU * (i + 0.5) / count) * reach
				_bar(middle + way * 0.24, middle + way * 0.76, reach * 0.16, low, -0.03 * deep, tone)
		"blade":
			var way := Vector2(0.0, size.y * 0.93).rotated(turn)
			way.x *= side
			_bar(middle - way, middle + way, minf(0.1, reach * 0.4), low, -0.01, tone)
		"slats":
			# Across it, each only as wide as the well is there.
			var inner := _inset(shape, reach * 0.16)
			for i in count:
				var away := Vector2(0.0, size.y * (2.0 * (i + 1.0) / (count + 1.0) - 1.0)).rotated(turn)
				var along := Vector2(size.x * 1.5, 0.0).rotated(turn)
				var line := Geometry2D.intersect_polyline_with_polygon([middle + Vector2((away.x - along.x) * side, away.y - along.y), middle + Vector2((away.x + along.x) * side, away.y + along.y)], inner)
				if line:
					_bar(line[0][0], line[0][-1], minf(0.1, size.y / (count + 1.0) * 0.6), low, -0.015, tone)


## How much each corner of a triangle counts at a point in it.
static func _shares(corners: PackedVector3Array, at: Vector3) -> Vector3:
	var one := corners[1] - corners[0]
	var two := corners[2] - corners[0]
	var across := one.cross(two)
	var size := across.length_squared()
	if size < 1e-12:
		return Vector3(1.0, 0.0, 0.0)
	var b := (at - corners[0]).cross(two).dot(across) / size
	var c := one.cross(at - corners[0]).dot(across) / size
	return Vector3(1.0 - b - c, b, c)


func _joined(ship: Array, kept: PackedInt32Array) -> Array:
	var points: PackedVector3Array = ship[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = ship[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = ship[Mesh.ARRAY_TEX_UV]
	for face in _skin + _made:
		var ring: PackedVector3Array = face[0]
		var first := points.size()
		for at in ring:
			points.append(at)
			if face[2] is Array:
				var share := _shares(face[2][0], at)
				uvs.append(face[2][1][0] * share.x + face[2][1][1] * share.y + face[2][1][2] * share.z)
				normals.append((face[2][2][0] * share.x + face[2][2][1] * share.y + face[2][2][2] * share.z).normalized())
			else:
				normals.append(face[1])
				uvs.append(face[2] + PAST_PICTURE if _picture else face[2])
		for i in range(1, ring.size() - 1):
			kept.append_array([first, first + i, first + i + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = kept
	return arrays
