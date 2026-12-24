class_name Track
extends Node3D
## Builds the visible track from a TrackLayout: road, walls, tunnels and markers.

const TRACK_PIECE := preload("res://assets/track/track.glb")
const TUNNEL_PIECE := preload("res://assets/track/tunnel_trackpiece.glb")
const ARCH := preload("res://assets/track/starting_line.glb")
const SURFACE_SHADER := preload("res://shaders/track_surface.gdshader")

const ROAD_HALF_WIDTH := 24.0
## Half the width of the road in the modelled track pieces.
const MODELLED := 15.28
const WIDEN := ROAD_HALF_WIDTH / MODELLED
## The walls outside it are this much larger than modelled, however wide the road is.
const WALL_WIDEN := 1.2
## Room needed between the centre lines of two stretches of road.
const CLEARANCE := (ROAD_HALF_WIDTH + 7.5) * 2.0
const PIECE_LENGTH := 11.846
const WALL_SCALE := 0.55
const PIECES_PER_CHUNK := 16
const POST_SPACING := 20.0
const GANTRY_SPACING := 220.0

enum Wall { NONE, THIN, FULL }

var layout: TrackLayout
## The materials that the weather wets or snows on: the road and the land.
var outside: Array[ShaderMaterial] = []
## Where the road is missing under jumps, rounded to whole track pieces.
var _gaps: Array[Vector2] = []
var _scenery: Scenery


func build(new_layout: TrackLayout, with_scenery := true) -> void:
	layout = new_layout
	for child in get_children():
		child.free()
	outside.clear()
	# Each path of a split is built the same way as the lap.
	for road in new_layout.roads():
		layout = road
		_build_road()
	layout = new_layout
	var arch: Node3D = ARCH.instantiate()
	add_child(arch)
	arch.transform = layout.frame_at(0.0) * Transform3D(Basis.from_scale(Vector3(WIDEN, 1, 1)), Vector3(0, 7.5, 0))
	if with_scenery:
		var scenery := Scenery.new()
		add_child(scenery)
		scenery.build(layout)
		_scenery = scenery
		outside.append(scenery.material)


func _build_road() -> void:
	_find_gaps()
	_build_pieces()
	var shell := _shell_material()
	_build_ribbon(PackedVector2Array([Vector2(_across(-19.83), 4.3), Vector2(_across(-21.0), -1.5), Vector2(_across(21.0), -1.5), Vector2(_across(19.83), 4.3)]), shell,
			func(s: float, part: int) -> bool: return _wall(s, part - 1) == Wall.FULL if part != 1 else not _is_slab(s))
	_build_ribbon(PackedVector2Array([Vector2(-ROAD_HALF_WIDTH, 0.0), Vector2(-ROAD_HALF_WIDTH + 2.0, -2.0), Vector2(ROAD_HALF_WIDTH - 2.0, -2.0), Vector2(ROAD_HALF_WIDTH, 0.0)]), shell,
			func(s: float, _part: int) -> bool: return _is_slab(s))
	_build_surface()
	_build_dividers(shell)
	_build_posts()
	_build_gantries()
	_build_jumps()
	_build_edges()


## How far from the middle something on the modelled track piece ends up.
static func _across(modelled: float) -> float:
	var out := maxf(absf(modelled) - MODELLED, 0.0)
	return signf(modelled) * ((absf(modelled) - out) * WIDEN + out * WALL_WIDEN)


func _piece_count() -> int:
	return maxi(roundi(layout.length / PIECE_LENGTH), 1)


func _find_gaps() -> void:
	_gaps.clear()
	var piece := layout.length / _piece_count()
	for i in layout.pieces.size():
		var gap := layout.gap_of(i)
		if gap != Vector2.ZERO:
			_gaps.append(Vector2(roundf(gap.x / piece), roundf(gap.y / piece)) * piece)


func _missing(s: float) -> bool:
	return _gaps.any(func(gap: Vector2) -> bool: return s > gap.x and s < gap.y)


## What stands on one side of a spot, -1 for left and 1 for right. Decided for a
## whole track piece at a time.
func _wall(s: float, side: int) -> Wall:
	var piece := layout.length / _piece_count()
	s = (clampf(floorf(s / piece), 0.0, _piece_count() - 1.0) + 0.5) * piece
	var seam := layout.seam_at(s, side)
	if layout.open_at(s) or seam < ROAD_HALF_WIDTH:
		return Wall.NONE
	return Wall.THIN if seam <= TrackLayout.NEAR else Wall.FULL


## Whether the road is a plain slab here, as it lacks a full wall somewhere.
func _is_slab(s: float) -> bool:
	return _wall(s, -1) != Wall.FULL or _wall(s, 1) != Wall.FULL


## Thin walls where two paths have just parted, with a light and arrows at the
## point.
func _build_dividers(shell: Material) -> void:
	var points: Array[Transform3D] = []
	for side: int in [-1, 1]:
		var x := side * ROAD_HALF_WIDTH
		var here := func(s: float, _part: int) -> bool: return _wall(s, side) == Wall.THIN
		_build_ribbon(PackedVector2Array([Vector2(x, -2.0), Vector2(x, 4.3)]), shell, here)
		_build_ribbon(PackedVector2Array([Vector2(x - 0.35, 4.3), Vector2(x + 0.35, 4.3)]), _light(Color(0.1, 0.75, 1.0), 2.5), here)
		if not layout.parent and layout.splits.is_empty():
			continue
		var piece := layout.length / _piece_count()
		for i in range(1, _piece_count()):
			var before := layout.seam_at((i - 0.5) * piece, side)
			var after := layout.seam_at((i + 0.5) * piece, side)
			# From one side of the road's edge to the other, but not a split's own start.
			if minf(before, after) < ROAD_HALF_WIDTH and maxf(before, after) >= ROAD_HALF_WIDTH and maxf(before, after) < TrackLayout.FAR - 1.0:
				var here_now := layout.frame_at(i * piece)
				points.append(here_now * Transform3D(Basis.from_scale(Vector3(0.9, 6.0, 1.6)), Vector3(x, 3.0, 0)))
				# Arrows both ways over the place where the road parts, seen from afar.
				if side == 1 and after > before:
					for to_side: int in [-1, 1]:
						for up: int in [-1, 1]:
							var tilt := Basis(Vector3.BACK, to_side * up * PI / 4.0) * Basis.from_scale(Vector3(1.5, 7.5, 1.0))
							points.append(here_now * Transform3D(tilt, Vector3(x + to_side * 5.0, 12.0 + up * 2.4, 0)))
	if not points.is_empty():
		var box := BoxMesh.new()
		box.material = _light(Color(1.0, 0.5, 0.08), 2.5)
		Scenery.scatter(self, box, points)


static func _light(color: Color, strength: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	return material


## Makes what stands near a place, and along the way something flies, solid.
func make_solid(place: Vector3, speed: Vector3) -> void:
	if _scenery:
		_scenery.make_solid(place, speed)


## How high the ground is below a place.
func ground_at(place: Vector3) -> float:
	return _scenery.ground_at(place.x, place.z) if _scenery else -INF


## Low lights along the edges where there are no walls.
func _build_edges() -> void:
	var spots: Array[Transform3D] = []
	var count := int(layout.length / 10.0)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if not layout.open_at(s) or _missing(s):
			continue
		for side in [-1, 1]:
			if layout.seam_at(s, side) >= ROAD_HALF_WIDTH:
				spots.append(layout.frame_at(s) * Transform3D(Basis(), Vector3(side * (ROAD_HALF_WIDTH - 0.4), 0.3, 0.0)))
	if spots.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.5, 5.0)
	box.material = _light(Color(1.0, 0.16, 0.05), 2.5)
	Scenery.scatter(self, box, spots)


## Lights on the road where each gap starts and ends.
func _build_jumps() -> void:
	var edge: Array[Transform3D] = []
	var landing: Array[Transform3D] = []
	for gap in _gaps:
		for i in 4:
			edge.append(layout.frame_at(gap.x - 1.0 - i * 9.0) * Transform3D(Basis.from_scale(Vector3(ROAD_HALF_WIDTH * 2.0 - 3.0 - i * 6.0, 0.25, 1.5)), Vector3(0, 0.12, 0)))
			landing.append(layout.frame_at(gap.y + 1.0 + i * 9.0) * Transform3D(Basis.from_scale(Vector3(ROAD_HALF_WIDTH * 2.0 - 3.0 - i * 6.0, 0.25, 1.5)), Vector3(0, 0.12, 0)))
	for lights: Array in [[edge, Color(1.0, 0.45, 0.05)], [landing, Color(0.15, 1.0, 0.5)]]:
		if lights[0].is_empty():
			return
		var box := BoxMesh.new()
		box.material = _light(lights[1], 2.0)
		Scenery.scatter(self, box, lights[0])


## Bends copies of the modelled track piece along the layout.
func _build_pieces() -> void:
	var road := _read_piece(TRACK_PIECE)
	var halves := {-1: _half(road, -1), 1: _half(road, 1)}
	var tunnel := _read_piece(TUNNEL_PIECE)
	tunnel.material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var count := _piece_count()
	var piece_len := layout.length / count
	for first in range(0, count, PIECES_PER_CHUNK):
		for is_tunnel in [false, true]:
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var uvs := PackedVector2Array()
			var indices := PackedInt32Array()
			for i in range(first, mini(first + PIECES_PER_CHUNK, count)):
				var middle := (i + 0.5) * piece_len
				if bool(layout.piece_at(middle).get("tunnel", false)) != is_tunnel or _missing(middle):
					continue
				var left := _wall(middle, -1) == Wall.FULL
				var right := _wall(middle, 1) == Wall.FULL
				if not left and not right:
					continue
				var piece: Dictionary = tunnel if is_tunnel else road if left and right else halves[-1 if left else 1]
				var offset := verts.size()
				for ring in piece.rings:
					var frame := layout.frame_at(middle - ring.z / PIECE_LENGTH * piece_len)
					verts.append_array(frame * (ring.verts as PackedVector3Array))
					normals.append_array(Transform3D(frame.basis, Vector3.ZERO) * (ring.normals as PackedVector3Array))
				uvs.append_array(piece.uvs)
				for index in piece.indices:
					indices.append(index + offset)
			if not verts.is_empty():
				_add_mesh(verts, normals, uvs, PackedColorArray(), indices, (tunnel if is_tunnel else road).material)


## Sorts a piece's vertices into flat rings, so each ring can be moved in one go.
func _read_piece(scene: PackedScene) -> Dictionary:
	var root := scene.instantiate()
	var mesh: Mesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	var rings := {}
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var key := snappedf(v.z, 0.01)
		if not rings.has(key):
			rings[key] = {"z": v.z, "verts": PackedVector3Array(), "normals": PackedVector3Array(), "source": []}
		rings[key].verts.append(Vector3(_across(v.x), v.y * WALL_SCALE, 0.0))
		rings[key].normals.append(arrays[Mesh.ARRAY_NORMAL][i])
		rings[key].source.append(i)
	var uvs := PackedVector2Array()
	var moved := {}
	for ring in rings.values():
		for i in ring.source:
			moved[i] = uvs.size()
			uvs.append(arrays[Mesh.ARRAY_TEX_UV][i])
	var indices := PackedInt32Array()
	for i in arrays[Mesh.ARRAY_INDEX]:
		indices.append(moved[i])
	var material: Material = mesh.surface_get_material(0).duplicate()
	root.free()
	return {"rings": rings.values(), "uvs": uvs, "indices": indices, "material": material}


## A piece with only one of its walls.
static func _half(piece: Dictionary, side: int) -> Dictionary:
	var across := PackedFloat32Array()
	for ring: Dictionary in piece.rings:
		for vert: Vector3 in ring.verts:
			across.append(vert.x * side)
	var kept := PackedInt32Array()
	for i in range(0, piece.indices.size(), 3):
		var three: PackedInt32Array = piece.indices.slice(i, i + 3)
		if minf(across[three[0]], minf(across[three[1]], across[three[2]])) > ROAD_HALF_WIDTH - 6.0:
			kept.append_array(three)
	var half := piece.duplicate()
	half.indices = kept
	return half


## Runs a flat-sided profile (x, height) round the track, or just where `wanted`
## says so of a spot and a part of the profile. Where the next path of a split
## takes over, it is cut off at the line between them.
func _build_ribbon(profile: PackedVector2Array, material: Material, wanted := Callable()) -> void:
	var steps := _piece_count() * 2
	var closed := layout.errors.is_empty()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var ring := (profile.size() - 1) * 2
	for i in steps + 1:
		var s := layout.length * i / steps
		var frame := layout.frame_at(s if closed else minf(s, layout.length - 0.01))
		var middle := layout.length * (i + 0.5) / steps
		var side := layout.recharge_side(middle)
		var info := Color(float(side < 0), float(side > 0), clampf(0.5 + layout.turn_curve(s) * 60.0, 0.0, 1.0),
				0.0 if layout.piece_at(middle).get("tunnel", false) else 1.0)
		var most := layout.seam_at(s, 1.0)
		var least := -layout.seam_at(s, -1.0)
		for p in profile.size() - 1:
			var a := Vector2(clampf(profile[p].x, least, most), profile[p].y)
			var b := Vector2(clampf(profile[p + 1].x, least, most), profile[p + 1].y)
			var normal := frame.basis * Vector3(a.y - b.y, b.x - a.x, 0.0).normalized()
			for corner in [a, b]:
				verts.append(frame * Vector3(corner.x, corner.y, 0.0))
				normals.append(normal)
				uvs.append(Vector2(corner.x, s))
				colors.append(info)
			if i < steps and not _missing(middle) and (not wanted.is_valid() or wanted.call(middle, p)):
				var v := i * ring + p * 2
				indices.append_array([v, v + ring, v + 1, v + 1, v + ring, v + ring + 1])
	_add_mesh(verts, normals, uvs, colors, indices, material)


func _build_surface() -> void:
	var material := ShaderMaterial.new()
	outside.append(material)
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("track_length", layout.length)
	material.set_shader_parameter("widen", WIDEN)
	_build_ribbon(PackedVector2Array([Vector2(-ROAD_HALF_WIDTH, 0.06), Vector2(ROAD_HALF_WIDTH, 0.06)]), material)


func _shell_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.09, 0.1, 0.14)
	material.metallic = 0.4
	material.roughness = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Light posts on both walls. Things rushing past close by are what sells speed.
func _build_posts() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 7.0, 0.9)
	box.material = _light(Color(0.1, 0.75, 1.0), 2.5)
	var spots: Array[Transform3D] = []
	var count := int(layout.length / POST_SPACING)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if layout.piece_at(s).get("tunnel", false) or _missing(s):
			continue
		for side in [-1, 1]:
			if _wall(s, side) == Wall.FULL:
				spots.append(layout.frame_at(s) * Transform3D(Basis(), Vector3(side * _across(19.0), 7.0, 0.0)))
	Scenery.scatter(self, box, spots)


## Lit frames over the road, for something to shoot through.
func _build_gantries() -> void:
	var bars: Array[Transform3D] = []
	var count := int(layout.length / GANTRY_SPACING)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if layout.piece_at(s).get("tunnel", false) or layout.piece_at(s).get("type", "") == "jump" or _is_slab(s):
			continue
		var frame := layout.frame_at(s)
		bars.append(frame * Transform3D(Basis.from_scale(Vector3(_across(20.5) * 2.0, 0.9, 1.4)), Vector3(0.0, 17.0, 0.0)))
		for x in [_across(-20.2), _across(20.2)]:
			bars.append(frame * Transform3D(Basis.from_scale(Vector3(0.9, 14.0, 1.4)), Vector3(x, 10.0, 0.0)))
	var box := BoxMesh.new()
	box.material = _light(Color(1.0, 0.35, 0.75), 1.8)
	Scenery.scatter(self, box, bars)


func _add_mesh(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array, material: Material) -> void:
	if indices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
