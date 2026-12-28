class_name Spectators
extends Node3D
## Who came to watch, and what tells that the whole galaxy did: decks beside the road where
## there is something to see, the flags of all the worlds along the start straight, a big
## screen over it, camera drones at the decks, and the liners that brought everybody hanging
## in the sky. The big stands at the start are in Life.
##
## Decks stand where a jump lands and outside sharp turns first, and then wherever a long
## stretch has none. They are closed in with glass where nobody could breathe.

## Who sits there, and how many of each: they add up to 1.
const PEOPLES := {"human": 0.42, "tall": 0.17, "broad": 0.16, "crested": 0.13, "robot": 0.12}
const GLOWS := [Color(1.0, 0.35, 0.2), Color(0.2, 0.8, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 1.0, 0.4), Color(1.0, 0.4, 0.9)]
const FLAG := preload("res://shaders/flag.gdshader")
const DECK := AABB(Vector3(0.0, -60.0, -17.0), Vector3(15.0, 84.0, 34.0))
const POLE := AABB(Vector3(0.0, -8.0, -1.0), Vector3(2.0, 32.0, 2.0))
## How wide and high the big screen is, and where its middle is over the road (m).
const SCREEN := Vector2(60.0, 25.5)
const SCREEN_UP := 48.0
const GANTRY := AABB(Vector3(-44.0, -60.0, -3.0), Vector3(88.0, 122.0, 6.0))
## One deck for so many meters of road, and how far apart they are at least.
const ONE_FOR := 900.0
const APART := 420.0
## Worlds without a sky above the road.
const NO_SKY := ["reef"]
## A drone watches whoever comes this near, and the screen is only drawn this near (m).
const NEAR := 420.0
const SCREEN_NEAR := 900.0

## What the big screen shows: a function that gives {title, note, lines: [{face, name}]}, or
## none, and then only the name of the event is on it.
var show_on_screen := Callable()

var _rng := RandomNumberGenerator.new()
var _scenery: Scenery
var _life: Life
var _drones: Array[MeshInstance3D] = []
var _view: SubViewport
var _screen_at := Vector3.INF
var _title: Label
var _note: Label
var _rows: Array[HBoxContainer] = []
var _redraw := 0.0


## Finds a place for everything beside the road, before anything else stands there.
static func find_places(scenery: Scenery) -> void:
	var layout := scenery.layout
	var length := layout.length
	for s: float in [230.0, 260.0, 290.0, 320.0, 350.0, 380.0, 200.0]:
		if scenery.has_room(s, 0, GANTRY):
			scenery.screen = s
			break
	var wanted := clampi(roundi(length / ONE_FOR), 3, 9)
	var found: Array[Vector2] = []
	for only_good: bool in [true, false]:
		for spot in _good_spots(layout) if only_good else _other_spots(length):
			if found.size() >= wanted:
				break
			var s := fposmod(spot.x, length)
			if s < 300.0 or s > length - 260.0 or found.any(func(other: Vector2) -> bool: return absf(other.x - s) < APART):
				continue
			for side: int in [int(spot.y), -int(spot.y)] if not only_good else [int(spot.y)]:
				if scenery.has_room(s, side, DECK) and _is_calm(layout, s, side):
					found.append(Vector2(s, side))
					break
	scenery.decks = found
	for from: float in [200.0, length - 340.0]:
		for i in 9 if from < 300.0 else 6:
			for side: int in [-1, 1]:
				var s := from + i * 30.0
				if scenery.has_room(s, side, POLE):
					scenery.flags.append(Vector2(s, side))


## Where something happens: [s, side], the best first. The outside of a turn sees the most.
static func _good_spots(layout: TrackLayout) -> Array[Vector2]:
	var jumps: Array[Vector2] = []
	var turns: Array[Vector2] = []
	for i in layout.pieces.size():
		var piece: Dictionary = layout.pieces[i]
		var start: float = layout.piece_start[i]
		if piece.get("type", "") == "jump":
			for more: float in [70.0, 100.0, 140.0]:
				jumps.append(Vector2(layout.gap_of(i).y + more, 1 if i % 2 else -1))
		elif piece.get("type", "") == "turn" and absf(piece.get("turn", 0.0)) > 50.0:
			var ahead := layout.frame_at(start + 1.0).basis
			var outside := -1 if ahead.x.dot(-layout.frame_at(start + layout.piece_length[i] * 0.5).basis.z) > 0.0 else 1
			for share: float in [0.3, 0.05, 0.6, 1.0]:
				turns.append(Vector2(start + layout.piece_length[i] * share, outside))
	return jumps + turns


static func _other_spots(length: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for i in int(length / 60.0):
		# All over the lap, not one after the other.
		spots.append(Vector2(fposmod(i * 0.618034, 1.0) * length, 1 if i % 2 else -1))
	return spots


## Whether the road beside a deck is straight or turns away from it, so that it fits.
static func _is_calm(layout: TrackLayout, s: float, side: int) -> bool:
	var frame := layout.frame_at(s)
	for more: float in [-20.0, 20.0]:
		var at := frame.affine_inverse() * layout.point(fposmod(s + more, layout.length), 0.0, 0.0)
		if at.x * side > 1.2 or absf(at.y) > 6.0:
			return false
	return true


func build(scenery: Scenery, life: Life) -> void:
	_scenery = scenery
	_life = life
	_rng.seed = 23
	_add_decks()
	_add_flags()
	if scenery.screen >= 0.0:
		_add_screen()
	if not scenery.kinds.all(func(id: String) -> bool: return id in NO_SKY or Scenery.KINDS[id].has("cave")):
		_add_liners()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.global_position
	var at := from - camera.global_basis.z * 12.0
	for drone in _drones:
		var away := at - drone.position
		if away.length_squared() < NEAR * NEAR and Vector2(away.x, away.z).length() > 2.0:
			drone.basis = drone.basis.slerp(Basis.looking_at(away), minf(delta * 7.0, 1.0)).orthonormalized()
	if _view:
		_redraw -= delta
		if _redraw < 0.0 and from.distance_squared_to(_screen_at) < SCREEN_NEAR * SCREEN_NEAR:
			_redraw = 0.5
			_fill_screen()


# --- Beside the road ---

func _add_decks() -> void:
	if _scenery.decks.is_empty():
		return
	var steel: Array[Transform3D] = []
	var pale: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	var jets: Array[Transform3D] = []
	var seats: Array[Transform3D] = []
	var rooms := []
	var eye := _camera_drone()
	for deck in _scenery.decks:
		var frame := _scenery.beside(deck.x, int(deck.y))
		var kind: Dictionary = Scenery.KINDS[Scenery.kind_on(_scenery.layout, deck.x)]
		var part := func(to: Array[Transform3D], size: Vector3, at: Vector3, lean := 0.0) -> void:
			to.append(frame * Transform3D(Basis(Vector3.BACK, lean).scaled_local(size), at))
		# The floor, three steps up from the wall, and a roof over them.
		part.call(steel, Vector3(14.0, 1.4, 32.0), Vector3(7.0, 3.6, 0.0))
		for row in 3:
			var high := 5.4 + row * 1.9
			part.call(steel, Vector3(3.6, high - 4.0, 30.0), Vector3(2.4 + row * 3.6, (high + 4.0) * 0.5, 0.0))
			for seat in 19:
				if _rng.randf() < 0.1:
					continue
				seats.append(frame * Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(1.0, _rng.randf_range(0.88, 1.12), 1.0)), Vector3(2.4 + row * 3.6 + _rng.randf_range(-0.7, 0.7), high, -13.9 + seat * 1.54 + _rng.randf_range(-0.3, 0.3))))
		part.call(pale, Vector3(16.0, 0.7, 33.0), Vector3(6.6, 16.8, 0.0), 0.14)
		for z: float in [-15.4, 15.4]:
			part.call(steel, Vector3(0.8, 14.0, 0.8), Vector3(13.2, 11.0, z))
			part.call(steel, Vector3(0.6, 12.0, 0.6), Vector3(1.0, 9.6, z))
		part.call(lights, Vector3(0.4, 0.5, 31.0), Vector3(-0.2, 3.6, 0.0))
		part.call(lights, Vector3(0.4, 0.4, 32.0), Vector3(-1.3, 15.5, 0.0))
		# Down to the ground on two legs, or held up by its own engines where that is far below.
		var foot := frame * Vector3(8.0, 0.0, 0.0)
		var drop := foot.y - _scenery.ground_at(foot.x, foot.z) + 3.0
		if kind.has("floats") or drop > 110.0:
			part.call(steel, Vector3(9.0, 3.0, 22.0), Vector3(7.0, 1.6, 0.0))
			for z: float in [-8.0, 8.0]:
				part.call(steel, Vector3(5.0, 2.0, 5.0), Vector3(7.0, -0.6, z))
				part.call(jets, Vector3(3.6, 0.8, 3.6), Vector3(7.0, -1.9, z))
		else:
			for z: float in [-10.0, 10.0]:
				part.call(steel, Vector3(3.0, drop, 3.0), Vector3(8.0, 3.0 - drop * 0.5, z))
			part.call(steel, Vector3(2.0, 2.0, 20.0), Vector3(8.0, 0.0, 0.0))
		if kind.get("airless", false):
			rooms.append([frame, -0.2, 14.0, 16.0, 4.3, 15.6, 17.6, [9.8]])
		# One camera drone in front of each, a little further up the road.
		var drone := MeshInstance3D.new()
		drone.mesh = eye
		drone.position = frame * Vector3(3.0, 21.5, 27.0 * signf(deck.y))
		drone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drone)
		_drones.append(drone)
	_boxes(steel, _painted(Color("3a4152")), 20.0)
	_boxes(pale, _painted(Color("c9d2de")), 20.0)
	_boxes(lights, Track._light(Color(1.0, 0.72, 0.3), 1.8), -1.0)
	if jets:
		_boxes(jets, Track._light(Color(0.35, 0.8, 1.0), 2.4), -1.0)
	_life.add_people(seats)
	if rooms:
		_life.close_in(_scenery, rooms)


## Boxes of all sizes in one color, solid if ships can come this near (m).
func _boxes(spots: Array[Transform3D], paint: Material, reach: float) -> void:
	var box := BoxMesh.new()
	box.material = paint
	Scenery.scatter(self, box, spots)
	if reach > 0.0:
		_scenery.add_solid(box, spots, reach)


func _painted(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.75
	return paint


## One flag for each world: along the start straight, on the roofs of the stands and on
## every deck. No two are the same.
func _add_flags() -> void:
	var poles: Array[Transform3D] = []
	var cloths: Array[Transform3D] = []
	var put := func(frame: Transform3D, foot: Vector3, high: float, size: float) -> void:
		poles.append(frame * Transform3D(Basis.from_scale(Vector3(0.35, high, 0.35)), foot + Vector3.UP * high * 0.5))
		# They fly back along the road, so that whoever comes sees them from the side as well.
		cloths.append(frame * Transform3D(Basis(Vector3.UP, 0.6).scaled_local(Vector3(size, size * 0.64, size)), foot + Vector3.UP * (high - size * 0.34)))
	for flag in _scenery.flags:
		put.call(_scenery.beside(flag.x, int(flag.y)), Vector3(1.4, -2.0, 0.0), 24.0, 9.0)
	for stand in _scenery.stands:
		for z: float in [-26.0, 0.0, 26.0]:
			put.call(stand, Vector3(24.0, 34.0, z), 10.0, 7.0)
	for deck in _scenery.decks:
		for z: float in [-15.4, 15.4]:
			put.call(_scenery.beside(deck.x, int(deck.y)), Vector3(13.2, 17.0, z), 8.5, 6.0)
	_add_venue_flags(put)
	if poles.is_empty():
		return
	_boxes(poles, _painted(Color("dfe4ea")), 12.0)
	var cloth := PlaneMesh.new()
	cloth.size = Vector2.ONE
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.center_offset = Vector3(0.5, 0.0, 0.0)
	cloth.subdivide_width = 7
	cloth.subdivide_depth = 1
	var paint := ShaderMaterial.new()
	paint.shader = FLAG
	# Without air a rod holds them out.
	var airless: bool = Scenery.KINDS[_scenery.kinds[0]].get("airless", false)
	paint.set_shader_parameter("wind", 0.12 if airless else 1.0)
	paint.set_shader_parameter("tempo", 1.2 if airless else 6.0)
	cloth.material = paint
	var custom := []
	for i in cloths.size():
		custom.append(Color(fposmod(i * 0.618034 + 0.137, 1.0), 0.0, 0.0, 0.0))
	_life._place(cloth, cloths, custom, [], 8.0)


## On a race track they fly from the top of the stands: from the roofs near the start, and
## everywhere else where there is none.
func _add_venue_flags(put: Callable) -> void:
	var layout := _scenery.layout
	var plan := layout.venue()
	if plan.is_empty():
		return
	for side: int in [-1, 1]:
		var all: Array = plan.sides[side]
		for i: int in plan.count:
			var here: Dictionary = all[i]
			if not here.get("crowd", false) or not all[i - 1].get("crowd", false) or here.sealed:
				continue
			var from_start: float = minf(i, plan.count - i) * plan.long
			if here.roof and all[i - 1].roof and from_start > 500.0:
				continue
			var edge := Venue.edge_of(layout, i, side)
			if here.roof and all[i - 1].roof:
				put.call(edge, Vector3(here.out0 + 26.0, Venue.ROOF_BACK.y + 0.4 + here.lift0, 0.0), 10.0, 7.0)
			else:
				put.call(edge, Vector3(here.out0 + Venue.BACK - 1.0, Venue.RAIL - 0.5 + here.lift0, 0.0), 11.0, 7.5)


# --- The big screen ---

func _add_screen() -> void:
	var frame := _scenery.across(_scenery.screen)
	var steel: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var foot := frame * Vector3(side * 41.5, 0.0, 0.0)
		var low := minf(_scenery.ground_at(foot.x, foot.z) - foot.y - 3.0, -8.0) if not Scenery.KINDS[_scenery.kinds[0]].has("floats") else -14.0
		steel.append(frame * Transform3D(Basis.from_scale(Vector3(4.0, 62.0 - low, 4.0)), Vector3(side * 41.5, (62.0 + low) * 0.5, 0.0)))
	for up: float in [SCREEN_UP - SCREEN.y * 0.5 - 1.6, SCREEN_UP + SCREEN.y * 0.5 + 1.2]:
		steel.append(frame * Transform3D(Basis.from_scale(Vector3(87.0, 2.0, 3.0)), Vector3(0.0, up, 0.0)))
	steel.append(frame * Transform3D(Basis.from_scale(Vector3(SCREEN.x + 2.0, SCREEN.y + 1.6, 1.6)), Vector3(0.0, SCREEN_UP, -0.6)))
	_boxes(steel, _painted(Color("2a2f3d")), 45.0)
	_screen_at = frame * Vector3(0.0, SCREEN_UP, 0.0)
	_view = SubViewport.new()
	_view.size = Vector2i(960, 408)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_lay_out()
	# Seen from both sides: the crowd past it wants to see it as well.
	var quad := QuadMesh.new()
	quad.size = SCREEN
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = _view.get_texture()
	paint.albedo_color = Color(1.25, 1.25, 1.25)
	quad.material = paint
	for back in 2:
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.transform = frame * Transform3D(Basis(Vector3.UP, PI * back), Vector3(0.0, SCREEN_UP, -1.6 if back else 0.4))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_fill_screen()


func _lay_out() -> void:
	var ground := ColorRect.new()
	ground.color = Color("0b1020")
	ground.size = _view.size
	_view.add_child(ground)
	var bar := ColorRect.new()
	bar.color = Color("d92b2f")
	bar.size = Vector2(960.0, 92.0)
	_view.add_child(bar)
	_title = _label(58, Vector2(28.0, 6.0))
	_view.add_child(_title)
	_note = _label(46, Vector2(0.0, 14.0))
	_note.size.x = 932.0
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_view.add_child(_note)
	for i in 3:
		var row := HBoxContainer.new()
		row.position = Vector2(28.0, 104.0 + i * 100.0)
		row.add_theme_constant_override("separation", 26)
		row.add_child(_label(66, Vector2.ZERO))
		row.add_child(Portraits.frame(92))
		row.add_child(_label(60, Vector2.ZERO))
		_view.add_child(row)
		_rows.append(row)


func _label(size: int, at: Vector2) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	return label


func _fill_screen() -> void:
	var what: Dictionary = show_on_screen.call() if show_on_screen.is_valid() else {}
	_title.text = what.get("title", "SCRAMJET")
	_note.text = what.get("note", "")
	var lines: Array = what.get("lines", [])
	for i in _rows.size():
		_rows[i].visible = i < lines.size()
		if i < lines.size():
			(_rows[i].get_child(0) as Label).text = lines[i].get("place", str(i + 1))
			(_rows[i].get_child(1) as TextureRect).texture = lines[i].face
			(_rows[i].get_child(2) as Label).text = lines[i].name
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- In the sky ---

## The ships that brought everybody, each from another world, past the end of the start
## straight where they are seen on every lap, with a few shuttles round each.
func _add_liners() -> void:
	var start := _scenery.layout.frame_at(0.0)
	var ahead := Vector3(-start.basis.z.x, 0.0, -start.basis.z.z).normalized()
	var right := ahead.cross(Vector3.UP)
	var highest := start.origin.y
	for road in _scenery.highways:
		highest = maxf(highest, road.up)
	var models := [_liner_long(), _liner_ring(), _liner_twin()]
	var standing := _scenery.standing()
	for i in 3:
		var at: Vector3 = start.origin + ahead * [1250.0, 1700.0, 1050.0][i] + right * [-520.0, 170.0, 760.0][i]
		at.y = highest + [330.0, 520.0, 430.0][i]
		# Never down among tall towers.
		for k in range(0, standing.size(), 2):
			if Vector2(standing[k].x - at.x, standing[k].y - at.z).length() < standing[k].z + 340.0:
				at.y = maxf(at.y, standing[k + 1].y + 190.0)
		var turn := Basis.looking_at((right * [1.0, -0.7, -1.0][i] + ahead * [0.35, 0.5, -0.4][i]).normalized())
		_life._many(models[i], [Transform3D(turn, at)], [Color(0.3 * i, 0, 0, 0)], [[Color("d9dde4"), Color("c9a86a"), Color("8fa6b8")][i]], {"circles": 0.0, "bob": 6.0, "bob_speed": 0.12}, 260.0)
		var spots := []
		var custom := []
		var colors := []
		for k in 3:
			var wide := 210.0 + k * 40.0
			spots.append(Transform3D(Basis(), at + Vector3.DOWN * (30.0 + k * 34.0)))
			custom.append(Color(_rng.randf(), (1.0 if k % 2 else -1.0) * 42.0 / (TAU * wide), wide, wide * 0.6))
			colors.append(Life.PAINTS[(i * 3 + k) % Life.PAINTS.size()])
		_life._many(Life._car("van"), spots, custom, colors, {}, 320.0)


## Rows of lit windows along a hull, as thin boxes a little wider than it.
static func _windows(parts: Array, wide: float, up: float, from: float, to: float) -> void:
	parts.append([Vector3(0.0, up, (from + to) * 0.5), Vector2(wide, 2.2), Vector2(wide, 2.2), to - from, 0.5, Color(1.0, 0.86, 0.6)])


static func _liner_long() -> ArrayMesh:
	var parts := [[Vector3(0, 0, 0), Vector2(46, 34), Vector2(46, 34), 200.0], [Vector3(0, -3, -140), Vector2(46, 28), Vector2(16, 8), 80.0], [Vector3(0, 0, 118), Vector2(30, 24), Vector2(46, 34), 36.0],
			[Vector3(0, 26, 30), Vector2(30, 18), Vector2(20, 12), 110.0], [Vector3(0, 41, 56), Vector2(16, 14), Vector2(10, 8), 40.0]]
	_windows(parts, 47.0, 6.0, -90.0, 90.0)
	_windows(parts, 47.0, -5.0, -90.0, 90.0)
	_windows(parts, 28.0, 28.0, -10.0, 76.0)
	for x: float in [-11.0, 11.0]:
		parts.append([Vector3(x, 0, 137.5), Vector2(15, 15), Vector2(15, 15), 3.0, 0.3])
	return Life._model(parts)


static func _liner_ring() -> ArrayMesh:
	var parts := [[Vector3(0, 0, 0), Vector2(22, 22), Vector2(22, 22), 220.0], [Vector3(0, 0, -130), Vector2(22, 22), Vector2(5, 5), 40.0], [Vector3(0, 0, 118), Vector2(38, 38), Vector2(26, 26), 24.0], [Vector3(0, 0, 131), Vector2(28, 28), Vector2(28, 28), 3.0, 0.3]]
	var mesh := Life._model(parts)
	var to := SurfaceTool.new()
	to.append_from(mesh, 0, Transform3D())
	# Twelve pieces round the hull, with four arms to it.
	for i in 12:
		var piece := [[Vector3(0, 74, 0), Vector2(41, 16), Vector2(41, 16), 34.0], [Vector3(0, 82.4, 0), Vector2(30, 1.0), Vector2(30, 1.0), 8.0, 0.5, Color(1.0, 0.86, 0.6)], [Vector3(0, 74, 17.3), Vector2(32, 3), Vector2(32, 3), 1.0, 0.5, Color(1.0, 0.86, 0.6)]]
		if i % 3 == 0:
			piece.append([Vector3(0, 38, 0), Vector2(9, 60), Vector2(9, 60), 12.0])
		to.append_from(Life._model(piece), 0, Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3(0, 0, -20)))
	return to.commit()


static func _liner_twin() -> ArrayMesh:
	var parts := [[Vector3(0, 10, 10), Vector2(96, 12), Vector2(70, 8), 90.0], [Vector3(0, 24, 26), Vector2(26, 18), Vector2(16, 8), 60.0]]
	for x: float in [-50.0, 50.0]:
		parts.append_array([[Vector3(x, 0, 0), Vector2(30, 30), Vector2(30, 30), 190.0], [Vector3(x, 0, -120), Vector2(30, 30), Vector2(4, 14), 50.0], [Vector3(x, 0, 96.5), Vector2(20, 20), Vector2(20, 20), 3.0, 0.3],
				[Vector3(x, 4, 0), Vector2(31, 2.2), Vector2(31, 2.2), 170.0, 0.5, Color(0.6, 0.9, 1.0)], [Vector3(x, -6, 0), Vector2(31, 2.2), Vector2(31, 2.2), 170.0, 0.5, Color(0.6, 0.9, 1.0)]])
	return Life._model(parts)


# --- The small models ---

## One of the crowd, standing at 0 and looking along -Z. White takes the color of the clothes.
static func person(who: String) -> ArrayMesh:
	return Life._model(person_parts(who))


## What they are made of, see Life._box.
static func person_parts(who: String) -> Array:
	var skin := {"human": Color(1.0, 0.8, 0.65), "tall": Color(0.62, 0.86, 0.72), "broad": Color(0.72, 0.5, 0.86), "crested": Color(1.0, 0.78, 0.35), "robot": Color(0.75, 0.8, 0.88)}
	var body: Color = skin[who]
	match who:
		"tall":
			return [[Vector3(0, 0.95, 0), Vector2(0.55, 1.9), Vector2(0.55, 1.9), 0.45], [Vector3(0, 2.05, 0), Vector2(0.18, 0.4), Vector2(0.18, 0.4), 0.18, 1.0, body], [Vector3(0, 2.5, 0.06), Vector2(0.42, 0.66), Vector2(0.34, 0.5), 0.5, 1.0, body], [Vector3(0, 2.52, -0.2), Vector2(0.36, 0.12), Vector2(0.36, 0.12), 0.06, 0.9]]
		"broad":
			return [[Vector3(0, 0.6, 0), Vector2(1.15, 1.2), Vector2(1.05, 1.1), 0.85], [Vector3(0, 1.36, -0.12), Vector2(0.62, 0.36), Vector2(0.5, 0.3), 0.6, 1.0, body], [Vector3(-0.72, 0.8, -0.1), Vector2(0.3, 0.8), Vector2(0.3, 0.7), 0.36, 1.0, body], [Vector3(0.72, 0.8, -0.1), Vector2(0.3, 0.8), Vector2(0.3, 0.7), 0.36, 1.0, body]]
		"crested":
			return [[Vector3(0, 0.7, 0), Vector2(0.7, 1.4), Vector2(0.6, 1.4), 0.6], [Vector3(0, 1.6, -0.05), Vector2(0.4, 0.42), Vector2(0.2, 0.2), 0.62, 1.0, body], [Vector3(0, 1.98, 0.14), Vector2(0.08, 0.6), Vector2(0.08, 0.3), 0.55, 1.0, Color(1.0, 0.35, 0.3)]]
		"robot":
			return [[Vector3(0, 0.3, 0), Vector2(0.4, 0.6), Vector2(0.4, 0.6), 0.4, 0.9], [Vector3(0, 0.95, 0), Vector2(0.72, 0.8), Vector2(0.72, 0.8), 0.52], [Vector3(0, 1.56, 0), Vector2(0.46, 0.34), Vector2(0.46, 0.34), 0.42, 1.0, body], [Vector3(0, 1.57, -0.22), Vector2(0.36, 0.1), Vector2(0.36, 0.1), 0.05, 0.3]]
	return [[Vector3(0, 0.65, 0), Vector2(0.75, 1.3), Vector2(0.75, 1.3), 0.6], [Vector3(0, 1.55, 0), Vector2(0.42, 0.45), Vector2(0.42, 0.45), 0.42, 1.0, body]]


## A camera with four rotors and a red light: it is live.
static func _camera_drone() -> ArrayMesh:
	var parts := [[Vector3(0, 0, 0.3), Vector2(2.2, 1.4), Vector2(1.6, 1.1), 2.6, 1.0, Color(0.92, 0.93, 0.95)], [Vector3(0, -0.2, -1.6), Vector2(1.0, 1.0), Vector2(1.3, 1.3), 1.4, 0.9], [Vector3(0, 0.95, 0.4), Vector2(0.4, 0.3), Vector2(0.4, 0.3), 0.4, 0.1]]
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.0, 1.7]:
			parts.append([Vector3(x, 0.5, z), Vector2(1.9, 0.16), Vector2(1.9, 0.16), 1.9, 0.9])
	var mesh := Life._model(parts)
	var paint := ShaderMaterial.new()
	paint.shader = Life.SHADER
	paint.set_shader_parameter("circles", 0.0)
	mesh.surface_set_material(0, paint)
	return mesh
