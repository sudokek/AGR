class_name Track
extends Node3D
## Builds the visible track from a TrackLayout: road, walls, tunnels and markers.

const TRACK_PIECE := preload("res://assets/track/track.glb")
const TUNNEL_PIECE := preload("res://assets/track/tunnel_trackpiece.glb")
const ARCH := preload("res://assets/track/starting_line.glb")
const GLASS_SHADER := preload("res://shaders/glass_road.gdshader")
const STRIP_SHADER := preload("res://shaders/venue_edge.gdshader")
const WALL_SHADER := preload("res://shaders/track_wall.gdshader")
const SURFACE_SHADER := preload("res://shaders/track_surface.gdshader")

const ROAD_HALF_WIDTH := 30.0
## Half the width of the road in the modelled track pieces.
const MODELLED := 15.28
const WIDEN := ROAD_HALF_WIDTH / MODELLED
## The walls outside it are this much larger than modelled, however wide the road is.
const WALL_WIDEN := 1.2
## Room needed between the centre lines of two stretches of road.
const CLEARANCE := (ROAD_HALF_WIDTH + 7.5) * 2.0
const PIECE_LENGTH := 11.846
## Where an energy strip starts and ends, from the middle of the road.
const ENERGY := Vector2(2.58, 13.02) * WIDEN
## One on the roof of a pipe is as wide, with its middle right over the road's.
const ROOF_ENERGY := (ENERGY.y - ENERGY.x) / 2.0
const WALL_SCALE := 0.55
const PIECES_PER_CHUNK := 16
## How wide a strip of flat road can be, and how close to a split's start it is cut.
const STRIP := 8.0
const CUT := 0.002
## Half as wide as a floor of glass is, how long one of its windows is about, and into how many
## panes that is split along the road.
const GLASS_WIDE := 26.0
const GLASS_LONG := 124.0
const GLASS_PANES := 5
const POST_SPACING := 20.0
const GANTRY_SPACING := 220.0
## Metres between the rings of light in a pipe, and how thick its shell is.
const RING_SPACING := 48.0
## The inside of a tunnel's roof from left to right: metres across, and up.
const TUNNEL_ROOF: Array[Vector2] = [Vector2(-29.7, 8.3), Vector2(-23.3, 9.7), Vector2(-16.0, 10.8), Vector2(-8.1, 11.5), Vector2(0.0, 11.7), Vector2(8.4, 11.5), Vector2(16.3, 10.8), Vector2(23.6, 9.7), Vector2(30.0, 8.2)]
const PIPE_SHELL := 1.6
## Straight pieces that a pipe is round with.
const PIPE_SIDES := 40
## Track pieces of a pipe that go into one mesh.
const PIPES_PER_CHUNK := 24

enum Wall { NONE, THIN, FULL, BANK}
## The wall between two roads that have just parted.
const DIVIDER := Color(0.42, 0.5, 0.58)

var layout: TrackLayout
## The materials that the weather wets or snows on: the road and the land.
var outside: Array[ShaderMaterial] = []
## Where the road is missing under jumps, rounded to whole track pieces.
var _gaps: Array[Vector2] = []
## What the road is drawn with, and the one of the lap itself.
var _surface: ShaderMaterial
var _lap_surface: ShaderMaterial
## Where splits start and end on the lap.
## The land of a ring world, if the track is on one.
var _ring: RingWorld
## Every road and what it is drawn with: the lap and the paths beside it.
var surfaces: Array[Array] = []
var _split_ends := PackedFloat32Array()
var _scenery: Scenery
var _venue: Venue
## What the weather puts up round this map, by what it is and for which kind of weather, and the way
## to the sun it was made for. It is built together with the map and stays with it, hidden, until
## Weather shows it, see Weather.build_for(). Its sounds are only held here, so that they stay read.
var ahead := {}
var ahead_sun := Vector3.ZERO
var ahead_sounds: Array[AudioStream] = []
## The roller coaster along the lap, if it has one.
var coaster: Coaster
var _frames: Array[Vector3] = []
## The modelled pieces once they are read, by their file. Maps are built on two threads.
static var _read := {}
static var _read_lock := Mutex.new()


func build(new_layout: TrackLayout, with_scenery := true) -> void:
	layout = new_layout
	for child in get_children():
		child.free()
	outside.clear()
	surfaces.clear()
	ahead.clear()
	layout.lap().mirrors = false
	# Each path of a split is built the same way as the lap.
	for road in new_layout.roads():
		layout = road
		_build_road()
		surfaces.append([road, _surface])
		if road == new_layout:
			_lap_surface = _surface
	layout = new_layout
	var arch: Node3D = ARCH.instantiate()
	add_child(arch)
	arch.transform = layout.frame_at(0.0) * Transform3D(Basis.from_scale(Vector3(WIDEN, 1, 1)), Vector3(0, 7.5, 0))
	_scenery = null
	_venue = null
	coaster = null
	if with_scenery:
		add_scenery()
		for one: Array in surfaces:
			RoadShine.give(one[0], _scenery, one[1])
		if layout.coaster() and _scenery:
			coaster = Coaster.new()
			add_child(coaster)
			coaster.build(layout, layout.coaster(), _scenery.ground_at)
		BouncedLight.make(self)
		Weather.build_for(self)
	else:
		_add_venue()


func scenery() -> Scenery:
	return _scenery


## What the lap's own road is drawn with, not the paths beside it.
func surface() -> ShaderMaterial:
	return _lap_surface


func add_scenery() -> void:
	if layout.drum:
		# The inside of a ship. It has no land, no sky and no weather.
		var liner := RingWorld.new() if layout.on_ring() else Liner.new()
		add_child(liner)
		liner.build(layout)
		BouncedLight.make_drum(liner, layout.lap(), liner.along())
		_ring = liner as RingWorld
		_add_venue()
		_add_turn_boards()
		return
	var scenery := Scenery.new()
	add_child(scenery)
	scenery.build(layout)
	_scenery = scenery
	layout.lap().ground = scenery.ground_at
	outside.append_array(scenery.paints())
	_add_venue()
	_add_turn_boards()


## Arrows beside the super tight turns. They come last and stay out of all there is.
func _add_turn_boards() -> void:
	var boards := TurnBoards.new()
	add_child(boards)
	boards.build(layout, _scenery)


## The strip, the wall and the audience of a race track. They reach down to the ground, so
## they are made again once there is some.
func _add_venue() -> void:
	if _venue:
		_venue.free()
		_venue = null
	if layout.venue().is_empty():
		return
	_venue = Venue.new()
	add_child(_venue)
	_venue.build(layout, _scenery, _ring)


func _build_road() -> void:
	_find_gaps()
	_split_ends.clear()
	for paths: Array in layout.splits.values():
		_split_ends.append_array([paths[0].from_s, paths[0].to_s])
	_build_pieces()
	var shell := _shell_material()
	_build_ribbon(PackedVector2Array([Vector2(_across(-19.83), 4.3), Vector2(_across(-21.0), -1.5), Vector2(_across(21.0), -1.5), Vector2(_across(19.83), 4.3)]), shell,
			func(s: float, part: int) -> bool: return _wall(s, part - 1) == Wall.FULL and layout.seam_at(s, part - 1) > TrackLayout.NEAR if part != 1 else not _is_slab(s) and not _see_through(s))
	_build_ribbon(PackedVector2Array([Vector2(-ROAD_HALF_WIDTH, 0.0), Vector2(-ROAD_HALF_WIDTH + 2.0, -2.0), Vector2(ROAD_HALF_WIDTH - 2.0, -2.0), Vector2(ROAD_HALF_WIDTH, 0.0)]), shell,
			func(s: float, _part: int) -> bool: return _is_slab(s) and not _see_through(s))
	_build_surface()
	_build_pipes(shell)
	_build_roof_strips()
	_build_big_tunnels()
	_build_dividers()
	_build_strips(shell)
	_build_posts()
	_build_gantries()
	_build_tunnel_lights()
	_build_jumps()
	_build_edges()
	_build_floors()
	if layout.parent == null and layout.errors.is_empty():
		_build_grid()


## Where this road dips under a jump of another one, it is solid to a ship that
## drops out of the air there, the way the scenery is.
func _build_floors() -> void:
	# By piece and not by segment: the lap's pieces include those of every split's first path.
	for i in layout.pieces.size():
		_build_floor(layout.pieces[i], layout.piece_start[i])


## The floor under the hollow of one piece, which starts `start` metres along this road.
func _build_floor(seg: Dictionary, start: float) -> void:
	var dip: Array = seg.get("dip", [])
	# Only where the hollow belongs: the pieces next to it have a copy.
	if dip.size() != 3:
		return
	var body := StaticBody3D.new()
	body.collision_layer = Scenery.LAYER
	body.collision_mask = 0
	add_child(body)
	var from: float = start + dip[0] - dip[2] / 2.0
	for k in int(dip[2] / 20.0):
		var at := from + (k + 0.5) * 20.0
		# Short of the edges, so that a ship going over this road's own edge misses it.
		_add_box(body, at, Vector3(0.0, -0.5, 0.0), Vector3((ROAD_HALF_WIDTH - 3.0) * 2.0, 1.0, 21.0))
		for side: int in [-1, 1]:
			if _wall(at, side) == Wall.FULL:
				_add_box(body, at, Vector3(side * (ROAD_HALF_WIDTH + 2.0), 1.65, 0.0), Vector3(10.0, 5.3, 21.0))


func _add_box(body: StaticBody3D, s: float, middle: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = layout.frame_at(s) * Transform3D(Basis(), middle)
	body.add_child(shape)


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
## whole track piece at a time. The piece a split starts or ends on has its walls.
func _wall(s: float, side: int) -> Wall:
	var piece := layout.length / _piece_count()
	s = (clampf(floorf(s / piece), 0.0, _piece_count() - 1.0) + 0.5) * piece
	var seam := layout.seam_at(s, side)
	for edge in _split_ends:
		if absf(edge - s) < piece / 2.0:
			seam = TrackLayout.FAR
	if layout.ground_at(s) > 0.5:
		return Wall.BANK
	if layout.open_at(s) or seam < ROAD_HALF_WIDTH or layout.strip_at(s, side).x > 0.0:
		return Wall.NONE
	# Another stretch of the lap crosses here on the same ground.
	for at: float in [s - piece / 2.0, s, s + piece / 2.0] if not layout.flats.is_empty() else []:
		if layout.flat_through(at, side):
			return Wall.NONE
	return Wall.THIN if seam <= TrackLayout.NEAR else Wall.FULL


## Where two stretches share the ground, the later one is drawn a hair lower, so
## that the two don't flicker.
func _sunk(s: float) -> float:
	for flat: Dictionary in layout.flats:
		var from_middle := absf(s - float(flat.b))
		if from_middle < flat.reach:
			return 0.05 * (1.0 - smoothstep(flat.reach * 0.6, flat.reach, from_middle))
	return 0.0


## Whether the road is a plain slab here, as it lacks a full wall somewhere.
func _is_slab(s: float) -> bool:
	return _wall(s, -1) != Wall.FULL or _wall(s, 1) != Wall.FULL


## Thin walls where two paths have just parted, with a light and arrows at the
## point.
func _build_dividers() -> void:
	var points: Array[Transform3D] = []
	# As light as the other walls, or nobody sees it on the dark road.
	var plain := Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	plain.fill(DIVIDER)
	var paint := ShaderMaterial.new()
	paint.shader = WALL_SHADER
	paint.set_shader_parameter("picture", ImageTexture.create_from_image(plain))
	for side: int in [-1, 1]:
		var x := side * ROAD_HALF_WIDTH
		var here := func(s: float, _part: int) -> bool: return _wall(s, side) == Wall.THIN
		_build_ribbon(PackedVector2Array([Vector2(x, -2.0), Vector2(x, 4.3)]), paint, here)
		# A line of light along its top, over both faces: from behind a ship nobody sees the top.
		_build_ribbon(PackedVector2Array([Vector2(x - 0.35, 3.5), Vector2(x - 0.35, 4.3), Vector2(x + 0.35, 4.3), Vector2(x + 0.35, 3.5)]), _light(_look().posts, 2.5), here)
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


## Where there is a strip beside the road, see Venue: the first metres of it, up to where the
## rest begins, and the walls across it that lead back onto the road where it ends.
func _build_strips(shell: Material) -> void:
	var plan := layout.venue()
	if plan.is_empty():
		return
	for side: int in [-1, 1]:
		var here := func(s: float, _part: int) -> bool: return _has_strip(s, side)
		var kinds := {}
		for section: Dictionary in plan.sides[side]:
			if section.get("strip", false):
				kinds[section.ground] = true
		var from := side * ROAD_HALF_WIDTH
		var profile := PackedVector2Array([Vector2(from, 0.0), Vector2(side * Venue.EDGE, -Venue.LOWER)])
		if side < 0:
			profile.reverse()
		for kind: String in kinds:
			var paint := ShaderMaterial.new()
			paint.shader = STRIP_SHADER
			paint.set_shader_parameter("ground_a", Venue.GROUNDS[kind][1])
			paint.set_shader_parameter("ground_b", Venue.GROUNDS[kind][2])
			paint.set_shader_parameter("section", plan.long)
			_build_ribbon(profile, paint, func(s: float, part: int) -> bool: return here.call(s, part) and Venue.at(layout, _middle_of(s), side).ground == kind)
		for i: int in plan.count:
			# A short strip is being closed off from where it begins.
			var left: int = plan.sides[side][i].get("left", 0)
			if left == Venue.LEADS or left > 0 and left < Venue.LEADS and not plan.sides[side][posmod(i - 1, plan.count)].get("strip", false):
				_build_lead(i * float(plan.long), left, side, plan.long, shell)


## One of those walls, from the section on that begins at `from`, over so many of them.
func _build_lead(from: float, sections: int, side: int, section: float, shell: Material) -> void:
	var light := _light(Color(1.0, 0.5, 0.08), 2.5)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	var faces := [[Vector2(0.0, -1.0), Vector2(0.0, 4.3), shell], [Vector2(-0.35, 4.32), Vector2(0.35, 4.32), light]]
	for face: Array in faces:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		var steps := sections * 3
		for k in steps + 1:
			var s := fposmod(from + minf(k * section / 3.0, sections * section - 0.5), layout.length)
			var strip := layout.strip_at(s, side)
			var road := layout.frame_at(s)
			var up := Venue.rise_at(strip.y, strip.x).x
			for corner: Vector2 in [face[0], face[1]]:
				verts.append(road * Vector3(side * (strip.x + corner.x), up + corner.y, 0.0))
				normals.append(road.basis.x * -side if face[2] == shell else road.basis.y)
			if k:
				var v := k * 2
				indices.append_array([v - 2, v, v - 1, v - 1, v, v + 1])
		_add_mesh(verts, normals, PackedVector2Array(), PackedColorArray(), indices, face[2])


## Whether the road has no wall at a spot because there is a strip to go out onto.
func _has_strip(s: float, side: int) -> bool:
	return layout.strip_at(_middle_of(s), side).x > 0.0


## The middle of the track piece a spot is on.
func _middle_of(s: float) -> float:
	var piece := layout.length / _piece_count()
	return (clampf(floorf(s / piece), 0.0, _piece_count() - 1.0) + 0.5) * piece


## The colors that go with the scenery. A split's paths don't know it themselves.
func _look() -> Dictionary:
	return layout.lap().look()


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


## Whom the locals beside the road throw things at: a function that gives the ship.
func set_target(who: Callable) -> void:
	if _scenery:
		_scenery.creatures.target = who


## What the big screen over the road shows, see Spectators.
func set_screen(what: Callable) -> void:
	if _scenery:
		_scenery.spectators.show_on_screen = what


## How high the ground is below a place.
func ground_at(place: Vector3) -> float:
	return _scenery.ground_at(place.x, place.z) if _scenery else -INF


## A bracket on the road for each place on the starting grid.
func _build_grid() -> void:
	var lines: Array[Transform3D] = []
	for place in range(1, TrackLayout.GRID_PLACES + 1):
		var spot := layout.grid_place(place)
		if spot.x < 0.0 or _missing(spot.x) or _missing(spot.x + 4.0):
			continue
		lines.append(layout.frame_at(spot.x + 4.2) * Transform3D(Basis.from_scale(Vector3(6.0, 0.08, 0.35)), Vector3(spot.y, 0.12, 0.0)))
		for side: int in [-1, 1]:
			lines.append(layout.frame_at(spot.x + 3.2) * Transform3D(Basis.from_scale(Vector3(0.35, 0.08, 2.0)), Vector3(spot.y + side * 2.83, 0.12, 0.0)))
	var box := BoxMesh.new()
	box.material = _light(Color(0.85, 0.9, 1.0), 0.8)
	Scenery.scatter(self, box, lines)


## Low lights along the edges where there are no walls.
func _build_edges() -> void:
	var spots: Array[Transform3D] = []
	var count := int(layout.length / 10.0)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if not layout.open_at(s) or _missing(s) or layout.ground_at(s) > 0.3:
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
	var count := _piece_count()
	var piece_len := layout.length / count
	for first in range(0, count, PIECES_PER_CHUNK):
		for is_tunnel: bool in [false, true]:
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var uvs := PackedVector2Array()
			var indices := PackedInt32Array()
			for i in range(first, mini(first + PIECES_PER_CHUNK, count)):
				var middle := (i + 0.5) * piece_len
				if (bool(layout.piece_at(middle).get("tunnel", false)) and not layout.big_at(middle)) != is_tunnel or _missing(middle) or layout.in_pipe(middle):
					continue
				var left := _wall(middle, -1) == Wall.FULL
				var right := _wall(middle, 1) == Wall.FULL
				if not left and not right:
					continue
				var piece: Dictionary = tunnel if is_tunnel else road if left and right else halves[-1 if left else 1]
				var offset := verts.size()
				for ring in piece.rings:
					var frame := layout.frame_at(middle - ring.z / PIECE_LENGTH * piece_len)
					frame.origin.y -= _sunk(middle)
					verts.append_array(frame * (ring.verts as PackedVector3Array))
					normals.append_array(Transform3D(frame.basis, Vector3.ZERO) * (ring.normals as PackedVector3Array))
				uvs.append_array(piece.uvs)
				for index in piece.indices:
					indices.append(index + offset)
			if not verts.is_empty():
				_add_mesh(verts, normals, uvs, PackedColorArray(), indices, (tunnel if is_tunnel else road).material)


## Sorts a piece's vertices into flat rings, so each ring can be moved in one go.
## Its triangles are fetched back from the graphics card, so only once for all maps.
func _read_piece(scene: PackedScene) -> Dictionary:
	_read_lock.lock()
	if not _read.has(scene.resource_path):
		_read[scene.resource_path] = _read_model(scene)
	var piece: Dictionary = _read[scene.resource_path].duplicate()
	_read_lock.unlock()
	# The model's own picture, with the light that comes back off the world on it.
	var paint := ShaderMaterial.new()
	paint.shader = WALL_SHADER
	paint.set_shader_parameter("picture", (piece.material as BaseMaterial3D).albedo_texture)
	paint.set_shader_parameter("line", _look().posts)
	piece.material = paint
	if scene == TUNNEL_PIECE:
		# Little of it gets in there.
		paint.set_shader_parameter("let_in", 0.25)
	return piece


static func _read_model(scene: PackedScene) -> Dictionary:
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
	var from: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, from.size(), 3):
		var three := [arrays[Mesh.ARRAY_VERTEX][from[i]], arrays[Mesh.ARRAY_VERTEX][from[i + 1]], arrays[Mesh.ARRAY_VERTEX][from[i + 2]]]
		# Not the floor: _build_surface() lies there, and it would poke through in twists.
		if three.all(func(v: Vector3) -> bool: return absf(v.y) < 0.1 and absf(v.x) < MODELLED + 0.1):
			continue
		for corner in 3:
			indices.append(moved[from[i + corner]])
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
## takes over, it is cut off at the line between them. Wide parts are cut into
## strips, to follow the road where it twists.
func _build_ribbon(profile: PackedVector2Array, material: Material, wanted := Callable()) -> void:
	var strips := PackedVector2Array()
	var part_of := PackedInt32Array()
	var across := PackedVector3Array()
	for p in profile.size() - 1:
		var count := maxi(ceili(absf(profile[p + 1].x - profile[p].x) / STRIP), 1)
		for n in count:
			strips.append(profile[p].lerp(profile[p + 1], float(n) / count))
			strips.append(profile[p].lerp(profile[p + 1], (n + 1.0) / count))
			part_of.append(p)
			var normal := Vector3(profile[p].y - profile[p + 1].y, profile[p + 1].x - profile[p].x, 0.0).normalized()
			across.append_array([normal, normal])
	var steps := _piece_count() * 2
	var stops := PackedFloat32Array()
	for i in steps + 1:
		stops.append(layout.length * i / steps)
	# The road is cut off at once where a split or its glass starts, so there is a stop either side.
	var edges := _split_ends.duplicate()
	for part in layout.glass_stretches():
		edges.append_array([part.x, part.y])
	for edge in edges:
		for stop: float in [edge - CUT, edge + CUT]:
			if stop > 0.0 and stop < layout.length:
				stops.append(stop)
	stops.sort()
	var closed := layout.errors.is_empty()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var parts := profile.size() - 1
	var none: Array[bool] = []
	none.resize(parts)
	var before := none
	for i in stops.size():
		var s := stops[i]
		var last := i + 1 == stops.size()
		var middle := s if last else (s + stops[i + 1]) / 2.0
		# The parts drawn from here to the next stop.
		var after := none
		if not last and stops[i + 1] - s > CUT * 3.0 and not _missing(middle) and not layout.in_pipe(middle):
			after = none.duplicate()
			for p in parts:
				after[p] = not wanted.is_valid() or wanted.call(middle, p)
		if not before.has(true) and not after.has(true):
			before = after
			continue
		var frame := layout.frame_at(s if closed else minf(s, layout.length - 0.01))
		frame.origin.y -= _sunk(s)
		var side := layout.recharge_side(middle)
		var info := Color(float(side < 0), float(side > 0), clampf(0.5 + layout.turn_curve(s) * 60.0, 0.0, 1.0),
				0.0 if layout.piece_at(middle).get("tunnel", false) else 1.0)
		var most := layout.seam_at(s, 1.0)
		var least := -layout.seam_at(s, -1.0)
		var first := verts.size()
		for p in strips.size():
			var x := clampf(strips[p].x, least, most)
			verts.append(frame * Vector3(x, strips[p].y, 0.0))
			normals.append(frame.basis * across[p])
			uvs.append(Vector2(x, s))
			colors.append(info)
		for p in part_of.size():
			if before[part_of[p]]:
				var v := first + p * 2
				var was := v - strips.size()
				indices.append_array([was, v, was + 1, was + 1, v, v + 1])
		before = after
	_add_mesh(verts, normals, uvs, colors, indices, material)


## The pipes: the road's own surface all the way round, a shell around it, and rings of
## light. The upper half of a glass one can be seen through.
func _build_pipes(shell: Material) -> void:
	var count := _piece_count()
	var piece := layout.length / count
	var i := 0
	while i < count:
		if not layout.in_pipe((i + 0.5) * piece):
			i += 1
			continue
		var from := i
		while i < count and layout.in_pipe((i + 0.5) * piece) and i - from < PIPES_PER_CHUNK:
			i += 1
		_build_pipe(from * piece, i * piece, shell)


func _build_big_tunnels() -> void:
	if layout.bigs().is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = Scenery.SHADER
	outside.append(paint)
	for mesh in BigTunnel.meshes(layout):
		mesh.surface_set_material(0, paint)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		add_child(node)


func _build_pipe(from: float, to: float, shell: Material) -> void:
	var steps := maxi(ceili((to - from) / 6.0), 1)
	var kinds := {
		"road": [_surface, 0.06],
		"shell": [shell, -PIPE_SHELL],
		"glass": [_glass(), 0.06],
	}
	var parts := {}
	for kind: String in kinds:
		parts[kind] = {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()}
		for k in steps + 1:
			var s := lerpf(from, to, float(k) / steps)
			var wide := layout.half_width(s)
			var clear: bool = layout.piece_at(clampf(s, from + 0.1, to - 0.1)).get("glass", false)
			var info := Color(0.0, 0.0, clampf(0.5 + layout.turn_curve(s) * 60.0, 0.0, 1.0), 0.0)
			for n in PIPE_SIDES + 1:
				var x := lerpf(-wide, wide, float(n) / PIPE_SIDES)
				var at := layout.on_road(s, x)
				parts[kind].verts.append(at * Vector3(0.0, kinds[kind][1], 0.0))
				parts[kind].normals.append(at.basis.y if kind != "shell" else -at.basis.y)
				parts[kind].uvs.append(Vector2(x, s))
				parts[kind].colors.append(info)
			if k == 0:
				continue
			var row: int = k * (PIPE_SIDES + 1)
			for n in PIPE_SIDES:
				# Only once it has closed far enough for there to be an upper half.
				var high := absf(n + 0.5 - PIPE_SIDES * 0.5) > PIPE_SIDES * 0.2 and clear
				if high != (kind == "glass"):
					continue
				var v := row + n
				var was := v - PIPE_SIDES - 1
				parts[kind].indices.append_array([was, v, was + 1, was + 1, v, v + 1])
		_add_mesh(parts[kind].verts, parts[kind].normals, parts[kind].uvs, parts[kind].colors, parts[kind].indices, kinds[kind][0])
	# The rings.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for k in range(ceili(from / RING_SPACING), ceili(to / RING_SPACING)):
		var s := k * RING_SPACING
		var wide := layout.half_width(s)
		for n in PIPE_SIDES + 1:
			var x := lerpf(-wide, wide, float(n) / PIPE_SIDES)
			for side: float in [-1.1, 1.1]:
				var at := layout.on_road(s + side, x)
				verts.append(at * Vector3(0.0, 0.18, 0.0))
				normals.append(at.basis.y)
			if n:
				var v := verts.size() - 2
				indices.append_array([v - 2, v, v - 1, v - 1, v, v + 1])
	var light := _light(_look().posts, 1.6)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh(verts, normals, PackedVector2Array(), PackedColorArray(), indices, light)


## The energy strips on the roofs of pipes. They are the road's own strip, laid over the
## roof: the paint takes where it is across the road from UV.x.
func _build_roof_strips() -> void:
	var across := PackedFloat32Array([-ROOF_ENERGY])
	# Bent where the pipe is, or its flat sides would poke through.
	var side := TAU * TrackLayout.PIPE / PIPE_SIDES
	for n in range(-int(ROOF_ENERGY / side), int(ROOF_ENERGY / side) + 1):
		across.append(n * side)
	across.append(ROOF_ENERGY)
	for roof in layout.roofs():
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var steps := ceili((roof.y - roof.x) / 6.0)
		for k in steps + 1:
			var s := lerpf(roof.x, roof.y, float(k) / steps)
			for n in across.size():
				var at := layout.on_road(s, PI * TrackLayout.PIPE + across[n])
				# Under the rings of light, and clear of the roof itself.
				verts.append(at * Vector3(0.0, 0.12, 0.0))
				normals.append(at.basis.y)
				uvs.append(Vector2(ENERGY.x + ROOF_ENERGY + across[n], s))
				colors.append(Color(0.0, 1.0, 0.5, 0.0))
				if k and n:
					var v := verts.size() - 1
					var was := v - across.size()
					indices.append_array([was - 1, v - 1, was, was, v - 1, v])
		_add_mesh(verts, normals, uvs, colors, indices, _surface)


func _glass() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.55, 0.8, 0.95, 0.09)
	material.roughness = 0.08
	material.metallic_specular = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _build_surface() -> void:
	var material := ShaderMaterial.new()
	_surface = material
	outside.append(material)
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("track_length", layout.length)
	material.set_shader_parameter("widen", WIDEN)
	material.set_shader_parameter("apart", layout.big)
	material.set_shader_parameter("lines", _look().posts)
	material.set_shader_parameter("energy", ENERGY / WIDEN)
	if layout.glass_stretches().is_empty():
		_build_ribbon(PackedVector2Array([Vector2(-ROAD_HALF_WIDTH, 0.06), Vector2(ROAD_HALF_WIDTH, 0.06)]), material)
		return
	# With parts of it left out where there is glass instead.
	var profile := PackedVector2Array()
	for x: float in [-ROAD_HALF_WIDTH, -GLASS_WIDE, -ENERGY.x, ENERGY.x, GLASS_WIDE, ROAD_HALF_WIDTH]:
		profile.append(Vector2(x, 0.06))
	_build_ribbon(profile, material, func(s: float, part: int) -> bool: return not _is_glass(s, part))
	for part in layout.glass_stretches():
		_build_glass(profile, part.x, part.y)


## A row of floor windows as wide as the road, with frames like a large window in a wall.
func _build_glass(profile: PackedVector2Array, from: float, to: float) -> void:
	var glass := glass_paint()
	var windows := glass_windows(to - from)
	var pane := (to - from) / windows / GLASS_PANES
	glass.set_shader_parameter("start", from)
	glass.set_shader_parameter("pane", pane)
	glass.set_shader_parameter("middle", ENERGY.x)
	glass.set_shader_parameter("wide", GLASS_WIDE)
	glass.set_shader_parameter("mirrors", true)
	_build_ribbon(profile, glass, func(s: float, part: int) -> bool: return s > from and s < to and _is_glass(s, part))
	var bars: Array[Transform3D] = []
	for i in windows * GLASS_PANES + 1:
		var thick := i % GLASS_PANES == 0
		# The first and the last one lie on the glass with all of their width.
		var half := 1.8 if thick else 0.4
		var s := clampf(from + i * pane, from + half, to - half)
		if _is_glass(s, 2):
			var left := -GLASS_WIDE if _is_glass(s, 1) else -ENERGY.x
			var right := GLASS_WIDE if _is_glass(s, 3) else ENERGY.x
			bars.append(layout.frame_at(s) * Transform3D(Basis.from_scale(Vector3(right - left, 0.12, half * 2.0)), Vector3((left + right) * 0.5, 0.04, 0.0)))
	for i in int((to - from) / 8.0):
		var s := from + (i + 0.5) * 8.0
		for x: float in [-GLASS_WIDE, -ENERGY.x, ENERGY.x, GLASS_WIDE]:
			if _is_glass(s, 1 if x < 0.0 else 3) or (absf(x) < GLASS_WIDE and _is_glass(s, 2)):
				bars.append(layout.frame_at(s) * Transform3D(Basis.from_scale(Vector3(0.9, 0.12, 8.3)), Vector3(x, 0.045, 0.0)))
	var box := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("b4bec9")
	paint.roughness = 0.5
	box.material = paint
	Scenery.scatter(self, box, bars)


## How many windows there are in a stretch of glass.
static func glass_windows(long: float) -> int:
	return maxi(roundi(long / GLASS_LONG), 1)


static func glass_paint() -> ShaderMaterial:
	var glass := ShaderMaterial.new()
	glass.shader = GLASS_SHADER
	return glass


## Whether a part of the road's surface is glass, counted from the left as in _build_surface.
## An energy strip stays on the road's own surface.
func _is_glass(s: float, part: int) -> bool:
	if part < 1 or part > 3 or not layout.glass_at(s) or _missing(s):
		return false
	return part == 2 or layout.recharge_side(s) != part - 2


## Whether there is nothing under a floor of glass.
func _see_through(s: float) -> bool:
	return layout.glass_at(s)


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
	box.material = _light(_look().posts, 2.5)
	var spots: Array[Transform3D] = []
	var count := int(layout.length / POST_SPACING)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if layout.piece_at(s).get("tunnel", false) and not layout.big_at(s) or _missing(s):
			continue
		for side in [-1, 1]:
			if _wall(s, side) == Wall.FULL:
				spots.append(layout.frame_at(s) * Transform3D(Basis(), Vector3(side * _across(19.0), 7.0, 0.0)))
			elif _has_strip(s, side):
				# On the wall round the strip.
				var strip := layout.strip_at(s, side)
				if strip.z > 0.0 and strip.w == 0.0:
					spots.append(layout.frame_at(s) * Transform3D(Basis(), Vector3(side * (strip.x + 1.0), Venue.rise_at(strip.y, strip.x).x + Venue.HIGH + 2.5, 0.0)))
	Scenery.scatter(self, box, spots)


## All that can be heard going by, as Scenery.passes: the lit frames, what the scenery has,
## and both mouths of every tunnel.
func passes() -> Array[Vector3]:
	var all := _frames.duplicate()
	if _scenery:
		all.append_array(_scenery.passes)
	var roofed: Callable = func(s: float) -> bool: return layout.piece_at(s).get("tunnel", false) or layout.in_pipe(s)
	var was: bool = roofed.call(0.0)
	for i in range(1, int(layout.length / 5.0)):
		var now: bool = roofed.call(i * 5.0)
		if now != was:
			all.append(Vector3(i * 5.0, 0.0, 2.0))
		was = now
	return all


## Lit frames over the road, for something to shoot through.
func _build_gantries() -> void:
	var bars: Array[Transform3D] = []
	var count := int(layout.length / GANTRY_SPACING)
	for i in count:
		var s := (i + 0.5) * layout.length / count
		if layout.piece_at(s).get("tunnel", false) or layout.piece_at(s).get("type", "") == "jump":
			continue
		if not [-1, 1].all(func(side: int) -> bool: return _wall(s, side) == Wall.FULL or _has_strip(s, side) and layout.strip_at(s, side).z > 0.0):
			continue
		var frame := layout.frame_at(s)
		_frames.append(Vector3(s, 0.0, 1.0))
		var ends := {-1: _across(20.5), 1: _across(20.5)}
		for side: int in ends:
			var foot := 3.0
			if _has_strip(s, side):
				# It stands on the wall round the strip.
				var strip := layout.strip_at(s, side)
				foot = Venue.rise_at(strip.y, strip.x).x + (Venue.HIGH if strip.w == 0.0 else 4.0) - 0.5
				ends[side] = strip.x + 1.2
			bars.append(frame * Transform3D(Basis.from_scale(Vector3(0.9, 17.0 - foot, 1.4)), Vector3(side * (ends[side] - _across(0.3)), (17.0 + foot) * 0.5, 0.0)))
		bars.append(frame * Transform3D(Basis.from_scale(Vector3(ends[-1] + ends[1], 0.9, 1.4)), Vector3((ends[1] - ends[-1]) * 0.5, 17.0, 0.0)))
	var box := BoxMesh.new()
	box.material = _light(_look().bars, 1.8)
	Scenery.scatter(self, box, bars)


## Bars of light under a tunnel's roof, as far apart as the rings in a pipe.
func _build_tunnel_lights() -> void:
	var bars: Array[Transform3D] = []
	for i in int(layout.length / RING_SPACING):
		var s := (i + 0.5) * RING_SPACING
		if not layout.piece_at(s).get("tunnel", false) or layout.big_at(s) or layout.in_pipe(s) or _missing(s) or _wall(s, -1) != Wall.FULL or _wall(s, 1) != Wall.FULL:
			continue
		var frame := layout.frame_at(s)
		for k in TUNNEL_ROOF.size() - 1:
			var from := TUNNEL_ROOF[k]
			var to := TUNNEL_ROOF[k + 1]
			var middle := (from + to) / 2.0
			bars.append(frame * Transform3D(Basis(Vector3.BACK, (to - from).angle()) * Basis.from_scale(Vector3(from.distance_to(to), 0.3, 1.4)), Vector3(middle.x, middle.y - 0.2, 0.0)))
	if bars.is_empty():
		return
	var box := BoxMesh.new()
	box.material = _light(_look().bars, 1.6)
	Scenery.scatter(self, box, bars)


func _add_mesh(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array, material: Material) -> void:
	if indices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
