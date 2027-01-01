class_name ShipRows
## Which part of a ready-made ship every one of its triangles belongs to. Those ships are one
## piece, and this lets them be painted part by part like one that is built: the pieces they were
## modelled from are told apart by where they are and what they are painted with.

## The parts such a ship has. The others of ShipPaint.PARTS are only in ships that are built.
const PARTS: Array[String] = ["nose", "cockpit", "engine", "body", "wings"]
## Two corners closer than this are one.
const WELD := 0.002
## Where the nose may end: how much of the hull is in front of it.
const NOSE := Vector2(0.18, 0.4)
## As a part below: a piece that is split into nose and body like the hull.
const HULL := "hull"
## What is put right by hand, where a shape says something else than what the part is. For each
## ship [part, from, to]: every piece whose middle is in that box, which counts for both sides
## unless it begins left of the middle.
const BY_HAND := {
	"zeus_02": [[HULL, Vector3(1.3, -1, -2.6), Vector3(1.5, 1, -1)]],
	"artemis_01": [[HULL, Vector3(2.0, -0.6, -2.4), Vector3(2.2, 0, -1.9)]],
	"atlas_01": [["engine", Vector3(1.6, -2, -4), Vector3(3.2, 0.5, -0.5)]],
	"chronos_01": [["body", Vector3(0, 0.2, -5), Vector3(0.6, 1.5, -1.5)]],
	"dionysus_01": [[HULL, Vector3(-1.8, -0.5, -2.2), Vector3(-1.6, 0, -1.8)], ["body", Vector3(-0.4, -0.4, -1.2), Vector3(0.2, 0.1, 1.3)]],
	"hades_01": [["engine", Vector3(1.9, -0.4, 1.9), Vector3(2.1, 0, 2.3)], ["cockpit", Vector3(0, 0.1, -0.2), Vector3(0.1, 0.4, 0.2)]],
	"medusa_01": [[HULL, Vector3(0.4, -0.7, -1.6), Vector3(2.5, 0.3, 0.3)]],
	"yaksha_01": [[HULL, Vector3(1.0, -0.5, -1.6), Vector3(1.2, -0.1, -1.2)], ["cockpit", Vector3(1.0, 0.2, -3.8), Vector3(1.2, 0.5, -3.4)], ["body", Vector3(0, -0.5, -1.4), Vector3(1.2, 0.5, -0.5)]],
}
## Where the nose ends on hulls that have no better place for it.
const ENDS := {"apollo_01": -3.7, "nemesis_01": -3.4}

static var _known := {}
static var _sizes := {}
static var _lock := Mutex.new()


## A ready-made ship's triangles with its parts told apart, as [triangles, and for each of them the
## number of its part in ShipPaint.PARTS]. Panels that the nose ends in are cut in two there. It can
## be called on any thread, and is only worked out once for each ship and gear.
static func of(id: String, gear: String, arrays: Array) -> Array:
	var key := id + " " + gear
	_lock.lock()
	var found: Array = _known.get(key, [])
	_lock.unlock()
	if found.is_empty():
		found = _work_out(id, arrays)
		_lock.lock()
		_known[key] = found
		_lock.unlock()
	return found


## The triangles of one part alone.
static func only(arrays: Array, rows: PackedByteArray, part: int) -> Array:
	var indices := _indices(arrays)
	var made := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	for i in indices.size():
		if rows[i / 3] == part:
			made[0].append(arrays[Mesh.ARRAY_VERTEX][indices[i]])
			made[1].append(arrays[Mesh.ARRAY_NORMAL][indices[i]])
			made[2].append(arrays[Mesh.ARRAY_TEX_UV][indices[i]])
	return ShipBuild._mesh_arrays(made[0], made[1], made[2])


## The same triangles, each with the row of its part in where it is on the picture: `step` further
## down for every part.
static func laid_out(arrays: Array, rows: PackedByteArray, step: float, from := 0.0) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices := _indices(arrays)
	var made := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	for list: Variant in made:
		list.resize(indices.size())
	for i in indices.size():
		var n := indices[i]
		made[0][i] = points[n]
		made[1][i] = normals[n]
		made[2][i] = Vector2(uvs[n].x, (uvs[n].y if from == 0.0 else from) + rows[i / 3] * step)
	return ShipBuild._mesh_arrays(made[0], made[1], made[2])


static func _indices(arrays: Array) -> PackedInt32Array:
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not arrays[Mesh.ARRAY_INDEX].is_empty():
		return arrays[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range(arrays[Mesh.ARRAY_VERTEX].size()))


## One of the pieces a ship was modelled from.
class Piece:
	var tris := PackedInt32Array()
	var box := AABB()
	var area := 0.0
	var glass := 0.0
	var part := ""


## How wide a ship's hull is and where its nose ends. It is asked of the ship as it came, so that a
## wreck or another gear has its parts in the same places.
static func _measures(id: String) -> Vector2:
	return ShipBuild._keep(_sizes, id, func() -> Vector2:
		var arrays := ShipBuild._fleet_mesh(id).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices := _indices(arrays)
		var hull := _hull_of(_pieces(points, indices, _glass_of(Fleet.all()[id], arrays[Mesh.ARRAY_TEX_UV], indices)))
		return Vector2(_half_of(hull, points, indices), ENDS[id] if ENDS.has(id) else _nose_of(hull, points, indices)))


## The longest piece in the middle.
static func _hull_of(pieces: Array[Piece]) -> Piece:
	var hull: Piece = null
	for piece in pieces:
		if piece.box.position.x < -0.1 and piece.box.end.x > 0.1 and (hull == null or piece.box.size.z * piece.area > hull.box.size.z * hull.area):
			hull = piece
	return hull


static func _work_out(id: String, arrays: Array) -> Array:
	var ship: Dictionary = Fleet.all()[id]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices := _indices(arrays)
	var is_glass := _glass_of(ship, uvs, indices)
	var pieces := _pieces(points, indices, is_glass)
	var hull := _hull_of(pieces)
	var wide := _measures(id).x
	var nose := _measures(id).y
	var whole := AABB(points[0], Vector3.ZERO)
	for at in points:
		whole = whole.expand(at)
	var cabin := AABB()
	for piece in pieces:
		if piece.glass > 0.12 * piece.area and piece != hull:
			piece.part = "cockpit"
			cabin = piece.box if cabin.size == Vector3.ZERO else cabin.merge(piece.box)
	for i in is_glass.size():
		if is_glass[i] and cabin.size == Vector3.ZERO:
			cabin = AABB(points[indices[i * 3]], Vector3.ZERO)
	var pods: Array[AABB] = []
	for piece in pieces:
		if piece.part == "" and piece != hull and _burns(piece, ship.flames):
			piece.part = "engine"
			pods.append(piece.box.grow(0.06))
	for piece in pieces:
		if piece == hull:
			piece.part = HULL
		var told := _by_hand(id, piece.box.get_center())
		if told:
			piece.part = told
		if piece.part:
			continue
		var middle := piece.box.get_center()
		if pods.any(func(pod: AABB) -> bool: return pod.encloses(piece.box) or pod.has_point(middle) and piece.box.size.x < pod.size.x * 1.6):
			piece.part = "engine"
		elif cabin.size != Vector3.ZERO and cabin.grow(0.12).encloses(piece.box):
			piece.part = "cockpit"
		elif middle.z < nose:
			piece.part = "nose"
		elif absf(middle.x) > wide * 0.85 or piece.box.size.x > whole.size.x * 0.6:
			piece.part = "wings"
		else:
			piece.part = "body"
	var from := [points, arrays[Mesh.ARRAY_NORMAL], uvs]
	var made := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	var rows := PackedByteArray()
	for piece in pieces:
		var ends := nose if piece == hull or piece.part != HULL else _nose_of(piece, points, indices)
		for tri in piece.tris:
			var corners := []
			for k in 3:
				var n := indices[tri * 3 + k]
				corners.append([from[0][n], from[1][n], from[2][n]])
			var at: Vector3 = (corners[0][0] + corners[1][0] + corners[2][0]) / 3.0
			var part := piece.part
			if part == HULL:
				if is_glass[tri]:
					part = "cockpit"
				else:
					part = "wings" if absf(at.x) > wide * 1.02 and hull.box.size.x > whole.size.x * 0.7 else "body"
					var sides := _cut(corners, ends)
					_put(made, rows, sides[0], "nose")
					corners = sides[1]
			_put(made, rows, corners, part)
	return [ShipBuild._mesh_arrays(made[0], made[1], made[2]), rows]


## Adds the triangles of a flat piece with these corners to a part.
static func _put(made: Array, rows: PackedByteArray, corners: Array, part: String) -> void:
	for k in range(2, corners.size()):
		for corner: Array in [corners[0], corners[k - 1], corners[k]]:
			for n in 3:
				made[n].append(corner[n])
		rows.append(ShipPaint.PARTS.find(part))


## A triangle cut in two across the ship: the corners of what is in front, and of the rest.
static func _cut(corners: Array, line: float) -> Array:
	var ahead := []
	var behind := []
	for k in 3:
		var a: Array = corners[k]
		var b: Array = corners[(k + 1) % 3]
		var z: float = a[0].z - line
		var next: float = b[0].z - line
		if absf(z) < 0.004:
			z = 0.0
		if absf(next) < 0.004:
			next = 0.0
		if z <= 0.0:
			ahead.append(a)
		if z >= 0.0:
			behind.append(a)
		if z * next < 0.0:
			var share := z / (z - next)
			var between := [a[0].lerp(b[0], share), a[1].lerp(b[1], share).normalized(), a[2].lerp(b[2], share)]
			ahead.append(between)
			behind.append(between)
	return [ahead, behind]


static func _by_hand(id: String, middle: Vector3) -> String:
	for row: Array in BY_HAND.get(id, []):
		if AABB(row[1], row[2] - row[1]).has_point(middle if row[1].x < 0.0 else Vector3(absf(middle.x), middle.y, middle.z)):
			return row[0]
	return ""


## Which of a ship's colors can be seen on a part: those of ShipPaint.BY_HAND that change something there.
static func colors_of(ship: Dictionary, arrays: Array) -> Array[String]:
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var found: Array[String] = []
	var picture := _picture_of(ship)
	for i in range(0, uvs.size(), 3):
		var middle := (uvs[i] + uvs[i + 1] + uvs[i + 2]) / 3.0
		for at: Vector2 in [middle, middle.lerp(uvs[i], 0.6), middle.lerp(uvs[i + 1], 0.6), middle.lerp(uvs[i + 2], 0.6)]:
			if at.x > 1.5:
				break
			var seen := _pixel(picture, at)
			var color := Vector3(seen.r, seen.g, seen.b)
			for slot in 3:
				var id: String = ShipPaint.BY_HAND[slot]
				if id in found:
					continue
				var own := Color(ship.from[slot]).srgb_to_linear()
				var from := Vector3(own.r, own.g, own.b)
				var amount := color.dot(from) / from.dot(from)
				if amount > 0.25 and (color - from * amount).length() / (color.length() + 0.001) < 0.08:
					found.append(id)
		if found.size() == 3:
			break
	return found


static func _picture_of(ship: Dictionary) -> Image:
	var picture: Image = (ShipBuild._pictures(ship.file)[0] as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	return picture


static func _pixel(picture: Image, at: Vector2) -> Color:
	return picture.get_pixelv(Vector2i(Vector2(fposmod(at.x, 1.0), fposmod(at.y, 1.0)) * Vector2(picture.get_size() - Vector2i.ONE))).srgb_to_linear()


## Whether a piece is around one of the ship's flames and ends where it begins.
static func _burns(piece: Piece, flames: Array) -> bool:
	for flame: Array in flames:
		var at := Vector3(flame[0], flame[1], flame[2])
		var room := Vector2(maxf(flame[3], 0.2), maxf(flame[4], 0.2))
		if absf(piece.box.end.z - at.z) < 0.9 and piece.box.grow(0.1).has_point(Vector3(at.x, at.y, minf(at.z, piece.box.end.z))) and piece.box.size.x < room.x * 4.4 and piece.box.size.y < room.y * 4.4:
			return true
	return false


## Half the width of the hull in its middle, without what it reaches out with.
static func _half_of(hull: Piece, points: PackedVector3Array, indices: PackedInt32Array) -> float:
	var all := PackedFloat32Array()
	for tri in hull.tris:
		for k in 3:
			var at := points[indices[tri * 3 + k]]
			if absf(at.z - hull.box.get_center().z) < hull.box.size.z * 0.3:
				all.append(absf(at.x))
	all.sort()
	return all[int(all.size() * 0.85)] if all else hull.box.size.x * 0.5


## Where its nose ends: across the hull where it was put together anyway, so that the line is straight.
static func _nose_of(hull: Piece, points: PackedVector3Array, indices: PackedInt32Array) -> float:
	var spans: Array[Vector2] = []
	var lines := {}
	for tri in hull.tris:
		var from := INF
		var to := -INF
		for k in 3:
			var z := points[indices[tri * 3 + k]].z
			from = minf(from, z)
			to = maxf(to, z)
			lines[snappedf(z, 0.01)] = true
		spans.append(Vector2(from, to))
	var best := INF
	var found := hull.box.position.z + hull.box.size.z * (NOSE.x + NOSE.y) * 0.5
	for line: float in lines:
		var share := (line - hull.box.position.z) / hull.box.size.z
		if share < NOSE.x or share > NOSE.y:
			continue
		var crossed := 0.0
		for span in spans:
			if span.x < line - 0.02 and span.y > line + 0.02:
				crossed += 1.0
		crossed += absf(share - (NOSE.x + NOSE.y) * 0.5) * 20.0
		if crossed < best:
			best = crossed
			found = line
	return found


## Triangles that touch, as pieces.
static func _pieces(points: PackedVector3Array, indices: PackedInt32Array, is_glass: PackedByteArray) -> Array[Piece]:
	var ids := {}
	var parent := PackedInt32Array()
	var spot := PackedInt32Array()
	spot.resize(points.size())
	for i in points.size():
		var key := Vector3i((points[i] / WELD).round())
		if not ids.has(key):
			ids[key] = parent.size()
			parent.append(parent.size())
		spot[i] = ids[key]
	for i in range(0, indices.size(), 3):
		var a := _root(parent, spot[indices[i]])
		for k in [1, 2]:
			var b := _root(parent, spot[indices[i + k]])
			if b != a:
				parent[b] = a
	var found := {}
	var all: Array[Piece] = []
	for tri in indices.size() / 3:
		var key := _root(parent, spot[indices[tri * 3]])
		var a := points[indices[tri * 3]]
		var piece: Piece = found.get(key)
		if piece == null:
			piece = Piece.new()
			piece.box = AABB(a, Vector3.ZERO)
			found[key] = piece
			all.append(piece)
		var b := points[indices[tri * 3 + 1]]
		var c := points[indices[tri * 3 + 2]]
		piece.tris.append(tri)
		piece.box = piece.box.expand(a).expand(b).expand(c)
		var size := (b - a).cross(c - a).length() * 0.5
		piece.area += size
		if is_glass[tri]:
			piece.glass += size
	return all


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


## Which triangles are the glass of the cockpit: by their tone, or by their color in the picture.
static func _glass_of(ship: Dictionary, uvs: PackedVector2Array, indices: PackedInt32Array) -> PackedByteArray:
	var found := PackedByteArray()
	found.resize(indices.size() / 3)
	var picture: Image = null if ship.has("paint") else _picture_of(ship)
	for tri in found.size():
		var at := (uvs[indices[tri * 3]] + uvs[indices[tri * 3 + 1]] + uvs[indices[tri * 3 + 2]]) / 3.0
		if picture == null:
			found[tri] = int(int(at.x * 8.0) == ShipPaint.GLASS)
		elif at.x < 1.5:
			var color := _pixel(picture, at).linear_to_srgb()
			var glass := Color(ship.from[2])
			found[tri] = int(absf(color.h - glass.h) < 0.06 and color.s > glass.s * 0.5 and color.v > glass.v * 0.5)
	return found
