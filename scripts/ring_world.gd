class_name RingWorld
extends Liner
## The ring world: a ring in space with land, sea and towns on its inside, fourteen kilometres from
## one side to the other. The track's file gives it with `drum` and `along`, see TrackLayout. A
## lap goes once round it, and it goes all the way round its planet, which hangs in its middle.
## Its star shines from one side for good, so half of it lies in the night, and a lap goes through
## a whole day. Lamps along both its walls light the land everywhere.
##
## Places are given as in Liner: x is how far round (m, the way the lap goes), y how far up from
## the road's height, z across the ring, from the middle of its land to the right.

const RING_SHADER := preload("res://shaders/ring.gdshader")
const SKY_SHADER := preload("res://shaders/ring_sky.gdshader")
## Its light and air, as in Scenery.LOOKS. `ring` tells the weather to go by its star.
const AIR := {"clear": [Color("0a1428"), Color("4a6a90"), Color("8fb0d0"), Color("fff0d6")], "cloudy": [Color("0a1428"), Color("4a6a90"), Color("8fb0d0"), Color("fff0d6")],
	"bright": 1.7, "low": Vector2(-40, 0), "posts": Color(0.25, 0.85, 1.0), "bars": Color(1.0, 0.45, 0.25), "thick": 0.00002, "fill": Color("8ea6c8"), "open": [1, 1], "ring": true}
## Where the star is. The planet in the ring's middle is MapList.RING_PLANET.
const STAR := Vector3(0.599, 0.689, -0.409)
## The light of the lamps on the road, and how much of the light from all round there is by it.
const LAMPS := Color("ffe9c4")
const NIGHT := 0.5
## Half as wide as the land is, and where the middle of the walls at its edges is (m).
const LAND := 1100.0
## How many times as wide a ring is whose lap goes all the way round it.
const WHOLE := 1.28
const WALL := 1215.0
const WALL_WIDE := 55.0
## How high the walls are, how high the sea stands and how deep the ring's underside is (m).
const WALL_HIGH := 114.0
const SEA := -13.0
const HULL_DEEP := 64.0
## Where the sea, the mountains and the towns are, as shares of the way round.
const SEAS := [[0.67, 0.88]]
const HEIGHTS := [[0.215, 0.404]]
const TOWNS := [[-0.055, 0.095, 0.0], [0.533, 0.652, 0.0], [0.885, 0.918, -420.0], [0.43, 0.485, -560.0]]
## As far round as this many things are counted for, see `more` (m).
const COUNTED := 25321.0
const SQUARE := 32.0
const ROOFS: Array[Color] = [Color("c8694a"), Color("d98a5c"), Color("e9dcc4"), Color("7fae5c"), Color("5f9e4a"), Color("4f9aa0")]

var land: RingLand
var sea: RingSea
## How many times as much there is to fill as on a ring of COUNTED.
var more := 1.0
## Half as wide as the land is here, where its walls are, and where its middle is in the world (m).
var land_half := LAND
var broad := 1.0
var wall_at := WALL
var middle := 0.0


## How much day it is at a place: 1 in full light, 0 in the night. Under the ring it is the
## other way round.
static func day_at(place: Vector3, wide: float) -> float:
	var to := Vector2(wide - place.y, -place.z)
	var high := to.normalized().dot(Vector2(STAR.y, STAR.z))
	if to.length() - wide > HULL_DEEP - 8.0:
		return smoothstep(-0.02, 0.16, -high)
	# As in ring.gdshader: how near the light of the star has to pass by the planet.
	var out := Vector3(place.x, -to.x, -to.y)
	var past := (out - STAR * minf(out.dot(STAR), 0.0)).length() / wide
	return smoothstep(-0.02, 0.16, high) * smoothstep(1.0 / RingPlanet.RING - 0.02, 1.0 / RingPlanet.RING + 0.035, past)


func build(new_layout: TrackLayout) -> void:
	layout = new_layout
	radius = layout.drum_radius()
	round_it = TAU * radius
	broad = WHOLE if float(layout.drum.turns) > 0.0 else 1.0
	more = round_it / COUNTED * broad
	slices = clampf(roundf(40.0 * more), 12.0, 60.0)
	_shapes = ["forest", "ruins"]
	_paint.shader = RING_SHADER
	_paint.set_shader_parameter("radius", radius)
	_paint.set_shader_parameter("star", STAR)
	_paint.set_shader_parameter("hull", HULL_DEEP)
	_paint.set_shader_parameter("planet", 1.0 / RingPlanet.RING)
	_rng.seed = 8
	_noise.seed = 12
	_noise.frequency = 1.0 / 900.0
	_find_middle()
	_paint.set_shader_parameter("middle", middle)
	_paint.set_shader_parameter("lamps_at", wall_at - WALL_WIDE)
	_find_road()
	sea = RingSea.new(self)
	sea.find()
	land = RingLand.new(self)
	land.build()
	_add_openings()
	land.draw()
	_add_walls()
	_add_banks()
	var people := RingPeople.new(self)
	people.find_bridges()
	land.add_towns()
	land.add_villages()
	land.add_trees()
	var places := RingPlaces.new(self)
	places.build()
	sea.build()
	people.build()
	RingFar.add(self)
	_send(_paint)
	_plant()
	_add_sky()


## A house. Low ones have roofs in color, or a garden on top.
func _house(x: float, z: float, y: float, size: Vector3, color: Color, yaw := 0.0) -> void:
	_put("block", _sized(at(x, y, z, yaw), size), color)
	var roof := Color("f3eee4") if size.y > 40.0 else ROOFS[_rng.randi() % ROOFS.size()]
	_put("box", _sized(at(x, y + size.y, z, yaw), Vector3(size.x + 1.2, 1.2, size.z + 1.2)), roof)


## Up is towards the middle of the ring, the way round is where the lap goes.
func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	var a := x / radius
	return Transform3D(Basis(Vector3(0.0, sin(a), -cos(a)), Vector3(0.0, cos(a), sin(a)), Vector3.RIGHT) * Basis(Vector3.UP, yaw), _spot(x, y, z))


func middle_line() -> float:
	return middle


func _spot(x: float, y: float, z: float) -> Vector3:
	var a := x / radius
	return Vector3(z + middle, radius - cos(a) * (radius - y), -sin(a) * (radius - y))


func flat(place: Vector3) -> Vector3:
	var to := Vector2(-place.z, radius - place.y)
	return Vector3(fposmod(atan2(to.x, to.y), TAU) * radius, radius - to.length(), place.x - middle)


## A lap that comes back to where it started, as those made in the editor do, has the ring's land
## round its own middle, and as much of it as it needs.
func _find_middle() -> void:
	if float(layout.drum.turns) > 0.0:
		land_half = LAND * WHOLE
		wall_at = land_half + WALL - LAND
		return
	var from := INF
	var to := -INF
	for i in 400:
		var here := layout.point(layout.length * i / 400.0, 0.0, 0.0).x
		from = minf(from, here)
		to = maxf(to, here)
	middle = (from + to) * 0.5
	land_half = maxf(LAND, (to - from) * 0.5 + 260.0)
	wall_at = land_half + WALL - LAND


func _find_road() -> void:
	super()
	# What is taken is noted for all of the land, wherever the road is on it.
	from_z = -wall_at - 60.0
	to_z = wall_at + 60.0
	_across = int(round_it / CELL)
	_along = ceili((to_z - from_z) / CELL)
	_away.resize(_across * _along)
	_away.fill(1000.0)
	_taken.clear()
	_taken.resize(_across * _along)
	var wide := 6
	for spot in _road:
		if spot.y < -HULL_DEEP:
			continue
		var column := int(spot.x / round_it * _across)
		var row := int((spot.z - from_z) / CELL)
		for i in range(-wide, wide + 1):
			var here := posmod(column + i, _across)
			var off := absf((here + 0.5) * round_it / _across - spot.x)
			off = minf(off, round_it - off)
			for k in range(maxi(row - wide, 0), mini(row + wide + 1, _along)):
				var index := k * _across + here
				_away[index] = minf(_away[index], Vector2(off, from_z + (k + 0.5) * CELL - spot.z).length())


## Where the road dives through the land and the ring under it.
func _add_openings() -> void:
	var openings := PackedVector4Array()
	var wide := PackedFloat32Array()
	for part in land.shafts:
		var a := flat(layout.point(part.x, 0.0, 0.0))
		var b := flat(layout.point(part.y, 0.0, 0.0))
		b.x = a.x + wrapf(b.x - a.x, -round_it * 0.5, round_it * 0.5)
		openings.append(Vector4((a.x + b.x) * 0.5, (a.z + b.z) * 0.5, (b.x - a.x) * 0.5, (b.z - a.z) * 0.5))
		wide.append(land.shaft_wide[wide.size()])
	_paint.set_shader_parameter("opening_count", mini(openings.size(), 24))
	openings.resize(24)
	wide.resize(24)
	_paint.set_shader_parameter("openings", openings)
	_paint.set_shader_parameter("opening_wide", wide)


## The walls that hold the air in, one along each edge, and the ring's underside.
func _add_walls() -> void:
	var stone := Color("c9ced6").srgb_to_linear()
	var pale := Color("e8e6de").srgb_to_linear()
	var dark := Color("6d7888").srgb_to_linear()
	var lamp := Color("fff1d0").srgb_to_linear() * 0.62
	var parts := int(round_it / 64.0)
	# Across the ring, from one inner foot over the wall and under the ring: where, how high, how it looks.
	var line: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		line.append([side * (wall_at - 140.0), -26.0, side * (wall_at - WALL_WIDE - 22.0), WALL_HIGH - 22.0, stone, 0.65])
		line.append([side * (wall_at - WALL_WIDE - 22.0), WALL_HIGH - 22.0, side * (wall_at - WALL_WIDE), WALL_HIGH, pale, 1.0])
		line.append([side * (wall_at - WALL_WIDE), WALL_HIGH, side * (wall_at + WALL_WIDE), WALL_HIGH, pale, 1.0])
		# The lamps, one long strip on each wall.
		var lip := side * (wall_at - WALL_WIDE + 2.0)
		line.append([lip, WALL_HIGH, lip, WALL_HIGH + 12.0, lamp, 0.0])
		line.append([lip, WALL_HIGH + 12.0, lip + side * 9.0, WALL_HIGH + 12.0, lamp, 0.0])
		line.append([lip + side * 9.0, WALL_HIGH + 12.0, lip + side * 9.0, WALL_HIGH, pale, 1.0])
		line.append([side * (wall_at + WALL_WIDE), WALL_HIGH, side * (wall_at + WALL_WIDE), -HULL_DEEP + 20.0, dark, 0.65])
		line.append([side * (wall_at + WALL_WIDE), -HULL_DEEP + 20.0, side * (wall_at + WALL_WIDE - 40.0), -HULL_DEEP, dark, 0.65])
	for i in 12:
		var a := lerpf(-wall_at - WALL_WIDE + 40.0, wall_at + WALL_WIDE - 40.0, i / 12.0)
		var b := lerpf(-wall_at - WALL_WIDE + 40.0, wall_at + WALL_WIDE - 40.0, (i + 1) / 12.0)
		line.append([a, -HULL_DEEP, b, -HULL_DEEP, dark, 0.65])
	for i in parts:
		var from := round_it * i / parts
		var to := round_it * (i + 1) / parts
		var basis_here := at((from + to) * 0.5, 0.0, 0.0).basis
		for one: Array in line:
			var way := Vector2(one[2] - one[0], one[3] - one[1])
			var out := Vector2(-way.y, way.x).normalized()
			# Away from the middle of the wall or the ring, which it is part of.
			var inside := Vector2(signf(one[0]) * wall_at, WALL_HIGH - 60.0) if one[1] > -HULL_DEEP + 1.0 or one[3] > -HULL_DEEP + 1.0 else Vector2(one[0], 0.0)
			if one[1] > WALL_HIGH or one[3] > WALL_HIGH:
				inside = Vector2(signf(one[0]) * (wall_at - WALL_WIDE + 6.5), WALL_HIGH + 6.0)
			out *= signf(out.dot(Vector2((one[0] + one[2]) * 0.5, (one[1] + one[3]) * 0.5) - inside))
			var wide := way.length()
			_face([_spot(from, one[1], one[0]), _spot(to, one[1], one[0]), _spot(to, one[3], one[2]), _spot(from, one[3], one[2])], basis_here * Vector3(0.0, out.y, out.x), one[4], one[5],
					[Vector2(from, 0.0), Vector2(to, 0.0), Vector2(to, wide), Vector2(from, wide)])


## What the road lies on: a bank down to the land, or a girder on pillars where it is high up.
func _add_banks() -> void:
	var tone := Color("d9d4c8").srgb_to_linear()
	var strip := Color("35506e").srgb_to_linear()
	# The corners on each side a step before, empty where there was another shape or none.
	var before: Array[Array] = [[], []]
	var was_high := false
	var last_pillar := -1000.0
	for i in _road.size() + 1:
		var s := fposmod(i * _step, layout.length)
		if _no_road(s):
			before = [[], []]
			continue
		var spot := _road[i % _road.size()]
		var ground := land.ground(spot.x, spot.z)
		var high := spot.y - ground > 16.0 or spot.y < -40.0
		for k in 2:
			var side := k * 2.0 - 1.0
			var frame := layout.on_road(s, side * EDGE)
			var top := frame * Vector3(0.0, -0.3, 0.0)
			var under := flat(frame * Vector3(side * 5.0, 0.0, 0.0))
			var foot := _spot(under.x, minf(land.ground(under.x, under.z), under.y - 5.0) - 1.5, under.z)
			var now: Array[Vector3] = [top, top.lerp(foot, 0.3), foot]
			if high:
				now = [top, frame * Vector3(0.0, -3.0, 0.0), layout.on_road(s, 0.0) * Vector3(side * 12.0, -GIRDER, 0.0), layout.on_road(s, 0.0) * Vector3(0.0, -GIRDER, 0.0)]
			if before[k] and high == was_high:
				var was: Array[Vector3] = before[k][0]
				var none: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
				for j in now.size() - 1:
					var normal := (now[j + 1] - was[j]).cross(now[j] - was[j + 1]).normalized()
					if high and j > 0:
						normal *= -signf(normal.dot(frame.basis.y))
					else:
						normal *= signf(normal.dot(frame.basis.x * side))
					_face([was[j], now[j], now[j + 1], was[j + 1]], normal, strip if j == 0 else tone, 1.0, none)
			before[k] = [now]
		was_high = high
		if high and spot.y > 0.0 and s - last_pillar > APART and spot.y < 400.0 and absf(spot.z) < land_half - 30.0 and layout.frame_at(s).basis.y.dot(layout.up_at(layout.frame_at(s).origin)) > 0.8 and not _road_under(spot):
			last_pillar = s
			_put("bar", _sized(at(spot.x, ground - 14.0, spot.z), Vector3(26.0, spot.y - ground + 7.0, 26.0)), Color("d9d4c8"))
			_put("bar", _sized(at(spot.x, ground - 4.0, spot.z), Vector3(44.0, 9.0, 44.0)), Color("aeb4bc"))


## Whether another stretch of road runs below this spot, where a pillar would stand.
func _road_under(spot: Vector3) -> bool:
	for other in _road:
		if other.y < spot.y - 8.0 and absf(other.x - spot.x) < 60.0 and absf(other.z - spot.z) < 60.0 and Vector2(other.x - spot.x, other.z - spot.z).length() < 60.0:
			return true
	return false


## Whether the road is missing there, over the gap of a jump.
func _no_road(s: float) -> bool:
	var index := layout.piece_index(s)
	var gap := layout.gap_of(index)
	return gap != Vector2.ZERO and s > gap.x - _step and s < gap.y + _step


func _add_sky() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SKY_SHADER
	paint.set_shader_parameter("star", STAR)
	var ball := SphereMesh.new()
	ball.radius = 10.0
	ball.height = 20.0
	ball.radial_segments = 24
	ball.rings = 12
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = paint
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var planet := RingPlanet.new()
	planet.position = Vector3(middle, radius, 0.0)
	add_child(planet)
	planet.build(MapList.RING_PLANET, radius, STAR)
