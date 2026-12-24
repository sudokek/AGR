class_name ShipParts
## Splits a ship's model into its real parts: anything modelled separately
## (cockpit, engine pods) stays whole, and the hull is sliced along flat lines
## and closed off, so each part is a solid piece.

## Separate bits with fewer triangles than this stay with the hull.
const SMALL_BIT := 100


## ShipBuild adds a kind of its own, "engine". `arrays` are the model's, as a mesh
## has them, and `break_lines` are places in z, front to back.
## Returns one {kind, centre, points, surfaces} per part. kind is "extra", "wing"
## or "hull", and hull parts come front to back. surfaces[0] is the painted
## skin and surfaces[1] the cut faces, each {points, normals, uvs}.
static func split(arrays: Array, wing_line: float, break_lines: Array[float]) -> Array[Dictionary]:
	var bodies := _separate(arrays)
	var parts: Array[Dictionary] = []
	for i in range(1, bodies.size()):
		parts.append(_finish(bodies[i], [], "extra"))
	# Wings first, so each comes off in one piece.
	var hull := {tris = bodies[0], caps = []}
	for side in [-1.0, 1.0]:
		var halves := _slice(hull, Plane(Vector3(side, 0.0, 0.0), wing_line))
		parts.append(_finish(halves[0].tris, halves[0].caps, "wing"))
		hull = halves[1]
	for line in break_lines:
		var halves := _slice(hull, Plane(Vector3(0.0, 0.0, -1.0), -line))
		parts.append(_finish(halves[0].tris, halves[0].caps, "hull"))
		hull = halves[1]
	parts.append(_finish(hull.tris, hull.caps, "hull"))
	return parts.filter(func(part: Dictionary) -> bool: return part.points.size() >= 12)


## The same parts for a ship of another size.
static func resized(parts: Array[Dictionary], by: float) -> Array[Dictionary]:
	var grow := Transform3D(Basis.from_scale(Vector3.ONE * by), Vector3.ZERO)
	for part in parts:
		part.centre *= by
		part.size *= by
		part.points = grow * part.points
		for surface in part.surfaces:
			surface.points = grow * surface.points
	return parts


## Groups triangles that touch. The first group is the hull with all small bits.
static func _separate(arrays: Array) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var ids := {}
	var parent: Array[int] = []
	var spot := PackedInt32Array()
	for v in verts:
		var key := Vector3i((v * 1000.0).round())
		if not ids.has(key):
			ids[key] = parent.size()
			parent.append(parent.size())
		spot.append(ids[key])
	var root := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	for i in range(0, indices.size(), 3):
		var a: int = root.call(spot[indices[i]])
		parent[root.call(spot[indices[i + 1]])] = a
		parent[root.call(spot[indices[i + 2]])] = a
	var groups := {}
	for i in range(0, indices.size(), 3):
		var key: int = root.call(spot[indices[i]])
		if not groups.has(key):
			groups[key] = []
		var tri := []
		for k in 3:
			var n := indices[i + k]
			tri.append([verts[n], normals[n], uvs[n]])
		groups[key].append(tri)
	var sorted := groups.values()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	var bodies := [sorted[0]]
	for i in range(1, sorted.size()):
		if sorted[i].size() < SMALL_BIT:
			bodies[0].append_array(sorted[i])
		else:
			bodies.append(sorted[i])
	return bodies


## Cuts along a plane. Returns what is over it, then what is under it.
static func _slice(body: Dictionary, plane: Plane) -> Array:
	var over := {tris = [], caps = []}
	var under := {tris = [], caps = []}
	var edge: Array[Vector3] = []
	for tri in body.tris:
		_clip(tri, plane, over.tris, under.tris, edge)
	for tri in body.caps:
		_clip(tri, plane, over.caps, under.caps, edge)
	if edge.size() >= 6:
		var middle := Vector3.ZERO
		for point in edge:
			middle += point / edge.size()
		for i in range(0, edge.size(), 2):
			for half in [[over, -plane.normal], [under, plane.normal]]:
				half[0].caps.append([[edge[i], half[1], Vector2.ZERO], [edge[i + 1], half[1], Vector2.ZERO], [middle, half[1], Vector2.ZERO]])
	return [over, under]


static func _clip(tri: Array, plane: Plane, over: Array, under: Array, edge: Array[Vector3]) -> void:
	var distance := [plane.distance_to(tri[0][0]), plane.distance_to(tri[1][0]), plane.distance_to(tri[2][0])]
	if distance.min() >= 0.0:
		over.append(tri)
		return
	if distance.max() <= 0.0:
		under.append(tri)
		return
	var above := []
	var below := []
	for i in 3:
		var j := (i + 1) % 3
		(above if distance[i] >= 0.0 else below).append(tri[i])
		if (distance[i] >= 0.0) != (distance[j] >= 0.0):
			var w: float = distance[i] / (distance[i] - distance[j])
			var cut := [tri[i][0].lerp(tri[j][0], w), tri[i][1].lerp(tri[j][1], w).normalized(), tri[i][2].lerp(tri[j][2], w)]
			above.append(cut)
			below.append(cut)
			edge.append(cut[0])
	for shape in [[above, over], [below, under]]:
		for i in range(1, shape[0].size() - 1):
			shape[1].append([shape[0][0], shape[0][i], shape[0][i + 1]])


static func _finish(tris: Array, caps: Array, kind: String) -> Dictionary:
	var points := PackedVector3Array()
	for tri in tris:
		for corner in tri:
			points.append(corner[0])
	if points.is_empty():
		return {points = points}
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	var centre := box.get_center()
	for i in points.size():
		points[i] -= centre
	var surfaces := []
	for source in [tris, caps]:
		var surface := {points = PackedVector3Array(), normals = PackedVector3Array(), uvs = PackedVector2Array()}
		for tri in source:
			for corner in tri:
				surface.points.append(corner[0] - centre)
				surface.normals.append(corner[1])
				surface.uvs.append(corner[2])
		surfaces.append(surface)
	return {kind = kind, centre = centre, points = points, surfaces = surfaces, size = box.size}
