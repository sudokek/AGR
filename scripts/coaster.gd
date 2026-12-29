class_name Coaster
extends Node3D
## A roller coaster along the whole lap, see CoasterWay, and its trains. The first train keeps
## beside whoever is in first place. It never jumps and never stops at once: if that ship crashes
## or somebody else takes over, it slows down or speeds up until it is beside the leader again.
## The other trains do the same for ships further back. Nothing here can be hit.

const PAINT := preload("res://shaders/park.gdshader")
## Which places the trains keep to, and their colors: the first is gold.
const PACED: Array[int] = [1, 11, 21]
const COLORS: Array[Color] = [Color("ffc21a"), Color("19c8d8"), Color("e8439a")]
const CARS := 14
const CAR := 4.9
## How far ahead of its ship a train's nose is, and how close two trains may get (m).
const AHEAD := 80.0
const APART := 170.0
## How hard it can speed up and slow down (m/s each second), how fast it makes up for being behind
## or ahead (a share of the distance each second), and how slow it gets while it waits (m/s).
const PULLS := 260.0
const SLOWS := 130.0
const CATCHES := 0.8
const MOST_MORE := 260.0
const CREEPS := 45.0
## Seconds over which the ship's speed is evened out, so that a scrape is hardly felt.
const EVEN := 0.45
## From one support to the next, and how far a post keeps from the middle of any road (m).
const POSTS := 42.0
const CLEAR := 40.0

var way: CoasterWay
var racers: Racers
var player: Ship
## By train: how far it has come since the start line, laps and all, how fast it goes, and how
## fast its ship goes (m, m/s).
var gone := PackedFloat64Array()
var speeds := PackedFloat64Array()
var _paced := PackedFloat64Array()
var _cars: Array[Array] = []
var _roads := {}


func build(layout: TrackLayout, new_way: CoasterWay, ground: Callable) -> void:
	way = new_way
	for road in layout.roads():
		for i in int(road.length / 12.0):
			var p := road.point(i * 12.0, 0.0, 0.0)
			_roads.get_or_add(Vector2i(floori(p.x / 60.0), floori(p.z / 60.0)), PackedVector3Array())
			_roads[Vector2i(floori(p.x / 60.0), floori(p.z / 60.0))].append(p)
	_add_rail()
	_add_ties()
	_add_posts(ground)
	_add_trains()


static func paint() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = PAINT
	return made


func _add_rail() -> void:
	# (right, up) of two corners, kind and color: two rails, the tube under them and its lights.
	var strips := [
		[Vector2(-1.5, 0.12), Vector2(-1.1, 0.12), 1.0, Color("f4f6ff")], [Vector2(1.1, 0.12), Vector2(1.5, 0.12), 1.0, Color("f4f6ff")],
		[Vector2(-1.5, -0.25), Vector2(-1.5, 0.12), 1.0, Color("c8cce0")], [Vector2(1.5, 0.12), Vector2(1.5, -0.25), 1.0, Color("c8cce0")],
		[Vector2(-0.75, -1.0), Vector2(0.75, -1.0), 1.0, Color("d0246e")], [Vector2(0.75, -1.0), Vector2(0.75, -2.3), 0.0, Color.WHITE],
		[Vector2(0.75, -2.3), Vector2(-0.75, -2.3), 1.0, Color("a81a58")], [Vector2(-0.75, -2.3), Vector2(-0.75, -1.0), 0.0, Color.WHITE],
	]
	var material := paint()
	var rows := 240
	for first in range(0, way.count, rows):
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var last := mini(first + rows, way.count)
		var frames: Array[Transform3D] = []
		for i in range(first, last + 1):
			frames.append(way.at(i * way.step))
		for strip: Array in strips:
			var out: Vector2 = ((strip[1] as Vector2) - (strip[0] as Vector2)).normalized().orthogonal()
			for k in frames.size():
				var color: Color = strip[3]
				if strip[2] == 0.0:
					# The lights change their color along the lap.
					color = Color.from_hsv(fposmod((first + k) * way.step / 2600.0 + 0.5, 1.0), 0.75, 1.0)
				for corner: Vector2 in [strip[0], strip[1]]:
					verts.append(frames[k] * Vector3(corner.x, corner.y, 0.0))
					normals.append(frames[k].basis * Vector3(out.x, -out.y if absf(out.y) > 0.5 and corner.y < -0.9 and corner.y > -1.1 else out.y, 0.0))
					colors.append(color.srgb_to_linear())
					uvs.append(Vector2(strip[2], 0.0))
				if k:
					var v := verts.size() - 4
					indices.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		ToCard.sent_arrays(arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		add_child(node)


func _add_ties() -> void:
	var tie := Life._model([[Vector3(0, -0.45, 0), Vector2(3.3, 0.35), Vector2(3.3, 0.35), 0.5, 1.0, Color("e8eaf6")], [Vector3(0, -0.8, 0), Vector2(1.6, 0.6), Vector2(1.6, 0.6), 0.5, 1.0, Color("e8eaf6")]])
	for first in range(0, way.count, 400):
		var spots: Array[Transform3D] = []
		for i in range(first, mini(first + 400, way.count)):
			spots.append(way.at(i * way.step))
		Scenery.scatter(self, tie, spots, paint())


## Whether a straight post from the ground up to here misses every road.
func _is_free(at: Vector3, foot: float) -> bool:
	var cell := Vector2i(floori(at.x / 60.0), floori(at.z / 60.0))
	for a in range(-1, 2):
		for b in range(-1, 2):
			for p: Vector3 in _roads.get(cell + Vector2i(a, b), PackedVector3Array()):
				if p.y < at.y + 6.0 and p.y > foot - 6.0 and Vector2(p.x - at.x, p.z - at.z).length_squared() < CLEAR * CLEAR:
					return false
	return true


## Posts under the rail, and where it runs over the road a frame with a foot on each side.
func _add_posts(ground: Callable) -> void:
	var posts: Array[Transform3D] = []
	for i in int(way.layout.length / POSTS):
		var s := (i + 0.5) * POSTS
		var rail := way.at(s)
		var where := way.place(s)
		var road := way.layout.frame_at(s)
		var top := rail * Vector3(0.0, -2.2, 0.0)
		if way.layout.piece_at(s).get("tunnel", false):
			# From the roof.
			posts.append(_beam(road * Vector3(where.x, 32.0, 0.0), top, 1.1))
			continue
		if rail.basis.y.dot(road.basis.y) < 0.6 and where.y > MIDDLE_HIGH:
			# It hangs from a beam across the road, above the train.
			if road.basis.y.y < 0.8:
				continue
			var wide := CoasterWay.beside_start(s, way.layout.length)
			var high := where.y + 4.5
			var beam := road * Vector3(where.x, high, 0.0)
			posts.append(_beam(beam, top, 1.1))
			for side: int in [-1, 1]:
				var knee := road * Vector3(side * wide, high, 0.0)
				var foot: float = ground.call(knee.x, knee.z)
				if _is_free(knee, foot):
					posts.append(_beam(knee, Vector3(knee.x, foot - 2.0, knee.z), 1.7))
					posts.append(_beam(knee, beam, 1.5))
			continue
		var foot: float = ground.call(top.x, top.z)
		if rail.basis.y.y < 0.25 or top.y - foot < 0.5 or not _is_free(top, foot):
			continue
		posts.append(_beam(top, Vector3(top.x, foot - 2.0, top.z), 1.5))
		if top.y - foot > 70.0:
			# A tall one gets a second leg that leans on it.
			var out := road.basis.x * signf(where.x) * minf((top.y - foot) * 0.16, 60.0)
			var second := Vector3(top.x + out.x, foot - 2.0, top.z + out.z)
			if _is_free(Vector3(second.x, top.y, second.z), foot):
				posts.append(_beam(top, second, 1.3))
	var box := Life._model([[Vector3.ZERO, Vector2(1, 1), Vector2(1, 1), 1.0, 1.0, Color("f0f2ff")]])
	Scenery.scatter(self, box, posts, paint())


const MIDDLE_HIGH := 14.0


static func _beam(from: Vector3, to: Vector3, thick: float) -> Transform3D:
	var along := to - from
	var up := along.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	return Transform3D(Basis(side * thick, along, side.cross(up) * thick), (from + to) * 0.5)


# --- The trains ---

## A car with two rows of three, all with their arms up.
static func _car(color: Color, first: bool, seed_of: int) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := color.darkened(0.45)
	Life._box(to, Vector3(0, 0.55, 0), Vector2(4.4, 0.7), Vector2(4.4, 0.7), CAR - 0.4, 0.7, color)
	for side: float in [-1.0, 1.0]:
		Life._box(to, Vector3(side * 2.15, 1.1, 0), Vector2(0.22, 0.9), Vector2(0.22, 0.7), CAR - 0.5, 0.7, color)
		Life._box(to, Vector3(side * 2.32, 0.6, 0), Vector2(0.16, 0.6), Vector2(0.16, 0.6), CAR - 0.1, 0.0, color.lightened(0.15))
		Life._box(to, Vector3(side * 1.3, 0.1, 0), Vector2(0.5, 0.5), Vector2(0.5, 0.5), CAR * 0.7, 1.0, Color("20222c"))
	for end: float in [-1.0, 1.0]:
		Life._box(to, Vector3(0, 1.62, end * (CAR * 0.5 - 0.3)), Vector2(4.4, 0.14), Vector2(4.4, 0.14), 0.14, 0.0, color.lightened(0.15))
	if first:
		Life._box(to, Vector3(0, 0.95, -CAR * 0.5 - 1.1), Vector2(4.4, 1.6), Vector2(2.2, 0.5), 2.6, 0.7, color)
		for side: float in [-1.0, 1.0]:
			Life._box(to, Vector3(side * 1.2, 1.0, -CAR * 0.5 - 2.2), Vector2(0.7, 0.45), Vector2(0.6, 0.35), 0.5, 0.0, Color("fff6d0"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	for row: float in [-1.05, 1.15]:
		Life._box(to, Vector3(0, 1.1, row + 0.62), Vector2(4.0, 0.9), Vector2(4.0, 0.9), 0.18, 0.7, dark)
		for seat: float in [-1.3, 0.0, 1.3]:
			var shirt: Color = Life.PEOPLE[rng.randi() % Life.PEOPLE.size()]
			var skin: Color = [Color("f2c49c"), Color("8a5a3a"), Color("e0a878"), Color("9edbb8"), Color("b680dc")][rng.randi() % 5]
			var tall := rng.randf_range(0.92, 1.08)
			Life._box(to, Vector3(seat, 1.35, row + 0.25), Vector2(0.52, 0.72 * tall), Vector2(0.5, 0.72 * tall), 0.34, 0.7, shirt)
			Life._box(to, Vector3(seat, 1.92 * tall, row + 0.22), Vector2(0.3, 0.34), Vector2(0.28, 0.32), 0.3, 0.7, skin)
			# The mouth, wide open.
			Life._box(to, Vector3(seat, 1.86 * tall, row + 0.06), Vector2(0.13, 0.13), Vector2(0.13, 0.13), 0.03, 1.0, Color("3a0c10"))
			for side: float in [-1.0, 1.0]:
				_arm(to, Vector3(seat + side * 0.3, 1.62 * tall, row + 0.25), Vector3(seat + side * 0.42, 2.42 * tall, row + 0.05), skin)
	return to.commit()


## An arm: two crossed flat strips, whose upper end waves in the shader.
static func _arm(to: SurfaceTool, from: Vector3, up: Vector3, color: Color) -> void:
	for wide: Vector3 in [Vector3(0.075, 0.0, 0.0), Vector3(0.0, 0.0, 0.075)]:
		var c := [from - wide, from + wide, up + wide, up - wide]
		var normal := (up - from).cross(wide).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			to.set_normal(normal)
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(0.8, 0.0 if i < 2 else 1.0))
			to.set_uv2(Vector2.ZERO)
			to.add_vertex(c[i])


func _add_trains() -> void:
	var material := paint()
	for train in PACED.size():
		var cars: Array[MeshInstance3D] = []
		var models := [_car(COLORS[train], true, 1), _car(COLORS[train], false, 2), _car(COLORS[train], false, 3), _car(COLORS[train], false, 4)]
		for i in CARS:
			var car := MeshInstance3D.new()
			car.mesh = models[0 if i == 0 else 1 + i % 3]
			car.material_override = material
			car.extra_cull_margin = 4.0
			add_child(car)
			cars.append(car)
		_cars.append(cars)
	gone.resize(PACED.size())
	speeds.resize(PACED.size())
	_paced.resize(PACED.size())


## Whom the trains keep to. Without racers there is only one, for the player.
func follow(ship: Ship, others: Racers) -> void:
	player = ship
	racers = others
	again()


## Back to the start, with everybody.
func again() -> void:
	for train in _cars.size():
		var ship := _ship_of(train)
		for car: MeshInstance3D in _cars[train]:
			car.visible = ship != null
		if ship == null:
			continue
		gone[train] = _wanted(ship)
		if train:
			gone[train] = minf(gone[train], gone[train - 1] - APART)
		speeds[train] = 0.0
		_paced[train] = 0.0
		_put(train)
		for car: MeshInstance3D in _cars[train]:
			car.reset_physics_interpolation()


func _ship_of(train: int) -> Ship:
	if racers == null:
		return player if train == 0 else null
	return racers.order[PACED[train] - 1] if racers.order.size() >= PACED[train] else null


func _wanted(ship: Ship) -> float:
	return ship.raced() + AHEAD


func _physics_process(delta: float) -> void:
	if player == null or way == null:
		return
	for train in _cars.size():
		var ship := _ship_of(train)
		if ship == null:
			continue
		if absf(gone[train] - _wanted(ship)) > way.layout.length * 0.6:
			# A new race.
			again()
			return
		move(train, _wanted(ship), ship.real_speed() if ship.alive else 0.0, delta)
		_put(train)


## One step of a train after a ship that is at `to` and goes `fast`.
func move(train: int, to: float, fast: float, delta: float) -> void:
	_paced[train] = lerpf(_paced[train], fast, 1.0 - exp(-delta / EVEN))
	var behind := to - gone[train]
	var wanted: float = _paced[train] + clampf(behind * CATCHES, -2000.0, MOST_MORE)
	# It waits by rolling on slowly, unless the ship stands still beside it.
	var least := 0.0 if _paced[train] < 1.0 and behind > -30.0 else CREEPS
	wanted = maxf(wanted, least)
	if train:
		var room: float = gone[train - 1] - APART - gone[train]
		wanted = minf(wanted, maxf(speeds[train - 1] + room * 0.8, 0.0))
	speeds[train] = move_toward(speeds[train], wanted, (PULLS if wanted > speeds[train] else SLOWS) * delta)
	gone[train] += speeds[train] * delta


func _put(train: int) -> void:
	var cars := _cars[train]
	for i in cars.size():
		cars[i].global_transform = way.at(gone[train] - i * CAR)
