class_name LinerHalls
extends RefCounted
## The great places along the lap inside the cruise liner (Liner): the pool deck, what lies
## below deck wherever the road goes under the floor, the bow window and the grand hall.
## They follow the road: a place is given by how far along the lap it is, how far to the side,
## and how high.

## Below deck: half as wide as the opening in the floor and as the halls, how far the ceiling is
## under the floor, and how deep the road has to be for it (m).
const OPENING := 48.0
const WIDE := 112.0
const CEILING := 7.0
const DEEP := 50.0
## The share of it that is the engine room. The rest is the cargo hold.
const ENGINES := 0.56
## The grand hall: half as wide as it is, how high its walls and the middle of its roof are, and
## how far its columns are apart.
const HALL := 68.0
const WALLS := 54.0
const ROOF := 84.0
const COLUMNS := 38.0
## How long a window in the floor is, and how deep under the road the hull ends (m).
const WINDOW := 124.0
const HULL_DEEP := 34.0
## Half as wide as the shaft under the glass road is.
const SHAFT := 34.0
const BRASS := Color("c8963e")
const IRON := Color("3d4a5c")
const RUST := Color("a8523a")
const LAMP := Color("ffc98a")
const CREWMEN := Color("f08a2c")

var _in: Liner
var _road: TrackLayout
var _rng := RandomNumberGenerator.new()


func _init(liner: Liner) -> void:
	_in = liner
	_road = liner.layout
	_rng.seed = 11


# --- Along the road ---

## A place beside the road, on the flat floor: x is off to the right, y the height it is given.
func _spot(s: float, off: float, y: float) -> Vector3:
	var frame := _road.frame_at(fposmod(s, _road.length))
	var here := _in.flat(frame.origin)
	var ahead := _in.at(here.x, 0.0, here.z).basis.inverse() * -frame.basis.z
	var way := Vector2(ahead.x, ahead.z).normalized()
	return Vector3(here.x - way.y * off, y, here.z + way.x * off)


## The same as somewhere to put a thing, its -Z along the road.
func _place(s: float, off: float, y: float, yaw := 0.0) -> Transform3D:
	var spot := _spot(s, off, y)
	var ahead := _spot(s + 2.0, off, y)
	return _in.at(spot.x, y, spot.z, atan2(-wrapf(ahead.x - spot.x, -_in.round_it * 0.5, _in.round_it * 0.5), -(ahead.z - spot.z)) + yaw)


func _height(s: float) -> float:
	return _in.flat(_road.point(fposmod(s, _road.length), 0.0, 0.0)).y


## The ground the road lies on: the floor, or as deep under it as the road is.
func _bottom(s: float) -> float:
	return minf(-Liner.FLOOR, _height(s) - Liner.FLOOR)


## Runs a line of corners (off to the side, up from `base` there) along the road. It is seen from
## where `from` is, given the same way.
func _sweep(from: float, to: float, line: Array[Vector2], base: Callable, seen: Vector2, color: Color, kind := 1.0, step := 26.0) -> void:
	var tone := color.srgb_to_linear()
	var count := maxi(ceili((to - from) / step), 1)
	var before: Array[Vector3] = []
	var eye_before := Vector3.ZERO
	for i in count + 1:
		var s := lerpf(from, to, float(i) / count)
		var up: float = base.call(s)
		var now: Array[Vector3] = []
		for corner in line:
			var spot := _spot(s, corner.x, up + corner.y)
			now.append(_in._spot(spot.x, spot.y, spot.z))
		var eye := _spot(s, seen.x, up + seen.y)
		var eye_now := _in._spot(eye.x, eye.y, eye.z)
		if i:
			var long := to - from
			var along := Vector2(long * (i - 1) / count, long * i / count)
			var out := 0.0
			for k in line.size() - 1:
				var wide := line[k].distance_to(line[k + 1])
				var normal := (now[k + 1] - before[k]).cross(now[k] - before[k + 1]).normalized()
				var middle := (now[k] + now[k + 1] + before[k] + before[k + 1]) * 0.25
				normal *= signf(normal.dot((eye_now + eye_before) * 0.5 - middle))
				_in._face([before[k], now[k], now[k + 1], before[k + 1]], normal, tone, kind, [Vector2(along.x, out), Vector2(along.y, out), Vector2(along.y, out + wide), Vector2(along.x, out + wide)])
				out += wide
		before = now
		eye_before = eye_now


## A wall across, on both sides of the road and over it, with a way through for the road.
func _bulkhead(s: float, half: float, gap: Vector2, high: float, color: Color, back: float) -> void:
	var up := _bottom(s)
	for side: float in [-1.0, 1.0]:
		_in._put("bar", _in._sized(_place(s, side * (half + gap.x) * 0.5, up), Vector3(half - gap.x, high, 6.0)), color)
		_in._put("glow", _in._sized(_place(s + back, side * (gap.x + 1.0), up), Vector3(2.0, gap.y, 0.6)), CREWMEN)
	_in._put("bar", _in._sized(_place(s, 0.0, up + gap.y), Vector3(gap.x * 2.0, high - gap.y, 6.0)), color)
	_in._put("glow", _in._sized(_place(s + back, 0.0, up + gap.y), Vector3(gap.x * 2.0, 2.0, 0.6)), CREWMEN)


## A round pipe through some places.
func _pipe(through: Array[Vector3], wide: float, color: Color) -> void:
	for i in through.size() - 1:
		var from := through[i]
		var way := through[i + 1] - from
		var y := way.normalized()
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
		# A little longer, so that there is no gap at a bend.
		_in._put("pipe", Transform3D(Basis(x * wide, way + y * wide * 0.3, x.cross(y) * wide), from - y * wide * 0.15), color)


func _world(s: float, off: float, y: float) -> Vector3:
	var spot := _spot(s, off, y)
	return _in._spot(spot.x, spot.y, spot.z)


func _anyone() -> Color:
	return Liner.CLOTHES[_rng.randi() % Liner.CLOTHES.size()]


# --- Below deck ---

## Every stretch of the lap under the floor: where the way down starts, where the ceiling does,
## where that ends and where the road is up again.
func dives() -> Array[Vector4]:
	var found: Array[Vector4] = []
	var here := Vector4(-1.0, -1.0, -1.0, -1.0)
	var s := 0.0
	while s < _road.length:
		var high := _height(s)
		if here.x < 0.0:
			if high < -1.0:
				here.x = s
		elif high > -1.0:
			here.w = s
			if here.y > 0.0:
				found.append(here)
			here = Vector4(-1.0, -1.0, -1.0, -1.0)
		elif high < -DEEP:
			here.z = s
			if here.y < 0.0:
				here.y = s
		s += 6.0
	return found


## The openings in the floor, for the shader: the middle of each (x, z on the flat floor), and
## half its length as the way it runs.
func openings() -> PackedVector4Array:
	var all := PackedVector4Array()
	for dive in dives():
		for part: Vector2 in [Vector2(dive.x, dive.y), Vector2(dive.z, dive.w)]:
			var a := _spot(part.x, 0.0, 0.0)
			var b := _spot(part.y, 0.0, 0.0)
			b.x = a.x + wrapf(b.x - a.x, -_in.round_it * 0.5, _in.round_it * 0.5)
			all.append(Vector4((a.x + b.x) * 0.5, (a.z + b.z) * 0.5, (b.x - a.x) * 0.5, (b.z - a.z) * 0.5))
	return all


func add_below() -> void:
	var on_floor := func(_s: float) -> float: return -Liner.FLOOR
	for dive in dives():
		# The way down and the way up: walls, and a rim round the opening for whoever stands there.
		for part: Vector2 in [Vector2(dive.x, dive.y), Vector2(dive.z, dive.w)]:
			var count := maxi(ceili((part.y - part.x) / 26.0), 1)
			for i in count:
				var from := lerpf(part.x, part.y, float(i) / count)
				var to := lerpf(part.x, part.y, float(i + 1) / count)
				for side: float in [-1.0, 1.0]:
					var deep := maxf(-Liner.FLOOR - _bottom((from + to) * 0.5), 0.0) + 5.0
					_sweep(from, to, [Vector2(side * OPENING, -deep), Vector2(side * OPENING, 3.0)] as Array[Vector2], on_floor, Vector2(0.0, 0.0), IRON)
			for side: float in [-1.0, 1.0]:
				_sweep(part.x, part.y, [Vector2(side * OPENING, 3.0), Vector2(side * (OPENING + 3.0), 3.0), Vector2(side * (OPENING + 3.0), 0.0)] as Array[Vector2], on_floor, Vector2(side * 90.0, 60.0), Liner.HULL[0])
				_sweep(part.x, part.y, [Vector2(side * (OPENING - 0.2), 0.6), Vector2(side * (OPENING - 0.2), 2.0)] as Array[Vector2], on_floor, Vector2(0.0, 0.0), CREWMEN, 0.0)
			_sweep(part.x, part.y, [Vector2(-OPENING, 0.0), Vector2(-20.0, 0.0), Vector2(20.0, 0.0), Vector2(OPENING, 0.0)] as Array[Vector2], _bottom, Vector2(0.0, 60.0), IRON.darkened(0.35))
		for end: float in [dive.y, dive.z]:
			_in._put("bar", _in._sized(_place(end, 0.0, -Liner.FLOOR - CEILING), Vector3(OPENING * 2.0 + 6.0, CEILING + 3.0, 4.0)), Liner.HULL[0])
			# From the narrow way down to the wide hall.
			for side: float in [-1.0, 1.0]:
				_in._put("bar", _in._sized(_place(end, side * (OPENING + WIDE) * 0.5, _bottom(end)), Vector3(WIDE - OPENING, -Liner.FLOOR - CEILING - _bottom(end), 4.0)), IRON)
		_add_hall_below(dive.y, dive.z)


func _add_hall_below(from: float, to: float) -> void:
	var top := func(_s: float) -> float: return -Liner.FLOOR - CEILING
	var line: Array[Vector2] = []
	for i in 9:
		line.append(Vector2(lerpf(-WIDE, WIDE, i / 8.0), 0.0))
	_sweep(from, to, line, top, Vector2(0.0, -30.0), Color("2b3442"))
	_sweep(from, to, line, _bottom, Vector2(0.0, 30.0), Color("4a5360"))
	var part := lerpf(from, to, ENGINES)
	for side: float in [-1.0, 1.0]:
		for half: Vector2 in [Vector2(from, part), Vector2(part, to)]:
			var tone := Color("5b4a42") if half.x == from else Color("3f5566")
			var count := maxi(ceili((half.y - half.x) / 26.0), 1)
			for i in count:
				var a := lerpf(half.x, half.y, float(i) / count)
				var b := lerpf(half.x, half.y, float(i + 1) / count)
				var high := -Liner.FLOOR - CEILING - minf(_bottom(a), _bottom(b))
				_sweep(a, b, [Vector2(side * WIDE, -high - 3.0), Vector2(side * WIDE, 0.5)] as Array[Vector2], top, Vector2(0.0, -30.0), tone)
	# Beams under the ceiling, with lamps between them.
	for i in int((to - from) / 44.0):
		var s := from + 22.0 + i * 44.0
		_in._put("bar", _in._sized(_place(s, 0.0, -Liner.FLOOR - CEILING - 4.0), Vector3(WIDE * 2.0, 4.0, 5.0)), IRON)
		for off: float in [-70.0, 0.0, 70.0]:
			_in._put("glow", _in._sized(_place(s + 22.0, off, -Liner.FLOOR - CEILING - 1.6), Vector3(26.0, 1.0, 3.0)), LAMP)
	_bulkhead(part, WIDE, Vector2(50.0, 44.0), -Liner.FLOOR - CEILING - _bottom(part), Color("d9a441"), -3.4)
	_add_engines(from + 10.0, part - 10.0)
	_add_cargo(part + 12.0, to - 10.0)


## Giant wheels that turn, pistons that go up and down between them, pipes along the walls and
## fires behind.
func _add_engines(from: float, to: float) -> void:
	var count := maxi(roundi((to - from) / 150.0), 1)
	for i in count:
		var s := lerpf(from, to, (i + 0.5) / count)
		var up := _bottom(s)
		for side: float in [-1.0, 1.0]:
			_in._put("wheel" if (i + int(side > 0.0)) % 2 == 0 else "wheel back", _in._sized(_place(s, side * 74.0, up + 33.0), Vector3(12.0, 31.0, 31.0)), [Color("2aa6a0"), RUST, BRASS][i % 3] as Color)
			# What the wheel turns in.
			for end: float in [-1.0, 1.0]:
				_in._put("bar", _in._sized(_place(s, side * 74.0 + end * 10.0, up), Vector3(6.0, 36.0, 12.0)), IRON)
			_in._put("block", _in._sized(_place(s, side * 100.0, up), Vector3(20.0, 26.0, 60.0)), Color("6f7d8c"))
			var next := s + (to - from) / count * 0.5
			var low := _bottom(next)
			if next < to:
				for k in 4:
					var there := next + (k - 1.5) * 17.0
					_in._put("pipe", _in._sized(_place(there, side * 72.0, low), Vector3(14.0, 30.0, 14.0)), RUST if k % 2 == 0 else Color("7f8d9b"))
					_in._put("pipe", _in._sized(_place(there, side * 72.0, low + 30.0), Vector3(15.5, 2.0, 15.5)), BRASS)
					_in._put("piston", _in._sized(_place(there, side * 72.0, low + 20.0), Vector3(7.0, 24.0, 7.0)), Color("dfe5ea"))
	for i in int((to - from) / 30.0):
		var s := from + 15.0 + i * 30.0
		var up := _bottom(s)
		for side: float in [-1.0, 1.0]:
			# Fires.
			_in._put("glow", _in._sized(_place(s, side * (WIDE - 0.6), up + 3.0), Vector3(0.8, 8.0, 14.0)), Color("ff7a2a"))
			_in._put("bar", _in._sized(_place(s, side * (WIDE - 0.8), up + 11.0), Vector3(2.4, 2.0, 18.0)), BRASS)
			if i % 2 == 0:
				for k in 2:
					_in._put("person", _place(s + _rng.randf_range(-12.0, 12.0), side * _rng.randf_range(47.0, 51.0), up + 15.8, _rng.randf() * TAU), CREWMEN)
	for side: float in [-1.0, 1.0]:
		# A gangway along the road, high enough to be seen over its wall.
		_sweep(from, to, [Vector2(side * 45.0, 15.0), Vector2(side * 53.0, 15.0)] as Array[Vector2], _bottom, Vector2(side * 49.0, 60.0), BRASS.darkened(0.3))
		_sweep(from, to, [Vector2(side * 45.0, 14.2), Vector2(side * 45.0, 15.8)] as Array[Vector2], _bottom, Vector2(0.0, 15.0), BRASS)
		_sweep(from, to, [Vector2(side * 45.0, 16.8), Vector2(side * 45.0, 17.1)] as Array[Vector2], _bottom, Vector2(0.0, 15.0), BRASS)
		for i in int((to - from) / 30.0):
			_in._put("bar", _in._sized(_place(from + 8.0 + i * 30.0, side * 52.0, _bottom(from + 8.0 + i * 30.0)), Vector3(1.6, 15.0, 1.6)), IRON)
		for pipe: Array in [[WIDE - 6.0, 10.0, 7.0, RUST], [WIDE - 5.0, 20.0, 5.0, Color("7f8d9b")], [WIDE - 5.0, 28.0, 4.0, BRASS]]:
			var through: Array[Vector3] = []
			for i in int((to - from) / 60.0) + 1:
				var s := minf(from + i * 60.0, to)
				through.append(_world(s, side * pipe[0], -Liner.FLOOR - CEILING - pipe[1]))
			_pipe(through, pipe[2], pipe[3])


## Containers in stacks up to the ceiling, and cranes that carry some over the road.
func _add_cargo(from: float, to: float) -> void:
	var tones: Array[Color] = [Color("c4513f"), Color("2f7fa8"), Color("e0a63a"), Color("3f9a6c"), Color("d9dfe4"), Color("7a5aa8"), Color("e07a2f")]
	for i in int((to - from) / 21.0):
		var s := from + 11.0 + i * 21.0
		var up := _bottom(s)
		var room := int((-Liner.FLOOR - CEILING - 5.0 - up) / 7.1)
		for side: float in [-1.0, 1.0]:
			for row in 7:
				# Lower towards the road, with a gap here and there.
				var high := mini(roundi(1.5 + row * 0.9 + sin(i * 0.8 + side) * 1.5 + _rng.randf_range(-0.8, 1.6)), room)
				if i % 7 == 6 and row < 5:
					high = 0
				for level in high:
					_in._put("container", _in._sized(_place(s, side * (54.0 + row * 7.6), up + level * 7.0), Vector3(7.0, 6.9, 19.0)), tones[_rng.randi() % tones.size()])
	for share: float in [0.25, 0.72]:
		var s := lerpf(from, to, share)
		var top := -Liner.FLOOR - CEILING - 11.0
		for off: float in [-5.0, 5.0]:
			_in._put("bar", _in._sized(_place(s + off, 0.0, top), Vector3(WIDE * 2.0, 5.0, 2.4)), Color("f2c14e"))
		_in._put("bar", _in._sized(_place(s, 12.0, top - 2.0), Vector3(12.0, 3.0, 15.0)), Color("26344c"))
		if top - 21.0 > _height(s) + 24.0:
			for off: float in [-5.0, 5.0]:
				_in._put("bar", _in._sized(_place(s + off, 12.0, top - 14.0), Vector3(0.5, 13.0, 0.5)), Color("26344c"))
			_in._put("container", _in._sized(_place(s, 12.0, top - 21.0), Vector3(7.0, 7.0, 19.0)), tones[0])


# --- The bow window ---

## All of the drum's far end is one window, with the stars going round outside. Along its foot
## runs a promenade.
func add_bow(z: float) -> void:
	var radius := _in.radius
	_in._end_ring(radius + Liner.FLOOR, radius - 4.0, z, z, Liner.HULL[0], 1.0, 1.0)
	for i in 36:
		var way := Basis(Vector3.BACK, TAU * i / 36.0)
		var thick := 9.0 if i % 3 == 0 else 3.5
		_in._put("bar", _in._sized(Transform3D(way, way * Vector3(0.0, -radius + 2.0, 0.0) + Vector3(0.0, radius, z - 3.0)), Vector3(thick, radius - (120.0 if i % 3 == 0 else 420.0), 5.0)), Liner.HULL[0])
	for far: float in [radius - 60.0, radius - 200.0, radius - 420.0, 120.0]:
		_in._end_ring(far + 3.0, far - 3.0, z - 4.0, z - 4.0, Liner.HULL[0], 1.0, 1.0)
	_in._end_ring(120.0, 0.0, z - 4.5, z - 4.5, Liner.HULL[2], 1.0, 1.0)
	_in._end_ring(70.0, 52.0, z - 5.0, z - 5.0, LAMP, 0.0, 1.0)


## The windows in the floor along the bow: those the road runs over, where it is of glass, and more
## of the same row before and after it, where the road has turned away. Each is given on the flat
## floor: from and to round the drum, z along it, half as wide as it is, how high the glass lies,
## and whether it is the road.
func floor_windows() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in _road.pieces.size():
		var from := _road.piece_start[i]
		var to := from + _road.piece_length[i]
		if not _road.glass_at((from + to) * 0.5):
			continue
		var a := _spot(from, 0.0, 0.0)
		var b := _spot(to, 0.0, 0.0)
		b.x = a.x + wrapf(b.x - a.x, -_in.round_it * 0.5, _in.round_it * 0.5)
		# Only a straight one that runs right across the drum.
		if absf(a.z - b.z) > 2.0 or absf(_height(from)) > 9.0 or absf(_height(from) - _height(to)) > 1.0:
			continue
		var least := minf(a.x, b.x)
		var most := maxf(a.x, b.x)
		found.append({"from": least, "to": most, "z": a.z, "half": SHAFT, "high": 0.0, "road": true})
		for way: float in [-1.0, 1.0]:
			# As near to the road as there is room for it.
			var long := WINDOW * 3.0
			for k in 30:
				var begin := (most if way > 0.0 else least) + way * (120.0 + k * 20.0)
				if _in._is_free(begin + way * long * 0.5, a.z, Vector2(long * 0.5 + 10.0, 36.0), 40.0):
					found.append({"from": minf(begin, begin + way * long), "to": maxf(begin, begin + way * long), "z": a.z, "half": 26.0, "high": -Liner.FLOOR + 0.8, "road": false})
					_in._take(begin + way * long * 0.5, a.z, Vector2(long * 0.5 + 10.0, 36.0))
					break
	return found


## The openings under the glass road, a straight one for every window or for several in a row.
func glass_openings() -> PackedVector4Array:
	var all := PackedVector4Array()
	for part in _road.glass_stretches():
		var count := Track.glass_windows(part.y - part.x)
		var begin := _spot(part.x, 0.0, 0.0)
		var last := begin
		for i in range(1, count + 1):
			var here := _spot(lerpf(part.x, part.y, float(i) / count), 0.0, 0.0)
			here.x = last.x + wrapf(here.x - last.x, -_in.round_it * 0.5, _in.round_it * 0.5)
			var next := _spot(lerpf(part.x, part.y, float(i + 1) / count), 0.0, 0.0)
			next.x = here.x + wrapf(next.x - here.x, -_in.round_it * 0.5, _in.round_it * 0.5)
			last = here
			if i < count and absf((here - begin).normalized().cross((next - here).normalized()).y) < 0.002:
				continue
			# A little longer than it is, so that no wedge of floor is left in a bend or at an end.
			var half := (here - begin) * 0.5 + (here - begin).normalized() * 4.0
			all.append(Vector4((begin.x + here.x) * 0.5, (begin.z + here.z) * 0.5, half.x, half.z))
			begin = here
	return all


## What lies under the road's glass: a shaft through the hull and out into space, with a girder
## under every thick frame and rows of lamps. In a bend the road is high up, and so are the walls.
func add_glass_road() -> void:
	var iron := IRON.lightened(0.12).srgb_to_linear()
	var lamp := LAMP.srgb_to_linear()
	var none: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	# A place under the road's edge, this share of the way down through the hull.
	var down := func(s: float, off: float, share: float) -> Vector3:
		var on := _in.flat(_road.on_road(s, off) * Vector3(0.0, -0.8, 0.0))
		return _in._spot(on.x, lerpf(on.y, -HULL_DEEP, share), on.z)
	for part in _road.glass_stretches():
		var count := Track.glass_windows(part.y - part.x)
		var steps := count * 5
		for i in steps:
			var a := lerpf(part.x, part.y, float(i) / steps)
			var b := lerpf(part.x, part.y, float(i + 1) / steps)
			for side: float in [-1.0, 1.0]:
				var inward := -_road.on_road(a, 0.0).basis.x * side
				_in._face([down.call(a, side * SHAFT, 0.0), down.call(b, side * SHAFT, 0.0), down.call(b, side * SHAFT, 1.0), down.call(a, side * SHAFT, 1.0)] as Array[Vector3], inward, iron, 1.0, none)
				for share: float in [0.34, 0.67, 0.98]:
					var near := side * (SHAFT - 0.3)
					var up := _in.at(_spot(a, 0.0, 0.0).x, 0.0, 0.0).basis.y * 0.9
					var p: Vector3 = down.call(a, near, share)
					var q: Vector3 = down.call(b, near, share)
					_in._face([p + up, q + up, q, p] as Array[Vector3], inward, lamp, 0.0, none)
		# The walls outside go on a little farther than the glass, up to where the liner has a step.
		for end: float in [ceilf(part.x / _in._step - 2.0) * _in._step, floorf(part.y / _in._step + 2.0) * _in._step]:
			var corners: Array[Vector3] = []
			for side: float in [-1.0, 1.0]:
				var edge := _road.on_road(end, side * Liner.EDGE)
				var under := _in.flat(edge * Vector3(side * 5.0, 0.0, 0.0))
				corners.append(edge * Vector3(0.0, -0.3, 0.0))
				corners.append(_in._spot(under.x, minf(under.y, 0.0) - Liner.FLOOR, under.z))
			var high := Vector2(corners[0].distance_to(corners[1]), corners[2].distance_to(corners[3]))
			_in._face([corners[0], corners[2], corners[3], corners[1]] as Array[Vector3], _road.frame_at(end).basis.z * (1.0 if end < part.x else -1.0), Liner.HULL[0].srgb_to_linear(), 0.9,
					[Vector2(0.0, high.x), Vector2(80.0, high.y), Vector2(80.0, 0.0), Vector2.ZERO])
		for end: float in [part.x, part.y]:
			var into := _road.frame_at(end).basis.z * (-1.0 if end == part.x else 1.0)
			_in._face([down.call(end, -SHAFT, 0.0), down.call(end, SHAFT, 0.0), down.call(end, SHAFT, 1.0), down.call(end, -SHAFT, 1.0)] as Array[Vector3], into, iron, 1.0, none)
		for i in range(1, count):
			var s := lerpf(part.x, part.y, float(i) / count)
			var steel := IRON.lightened(0.3)
			_in._put("bar", _in._sized(_road.frame_at(s) * Transform3D(Basis(), Vector3(0.0, -5.6, 0.0)), Vector3(SHAFT * 2.0, 4.4, 2.6)), steel)
			_in._put("bar", _in._sized(_place(s, 0.0, -HULL_DEEP), Vector3(SHAFT * 2.0, 2.6, 2.6)), steel)
			for side: float in [-1.0, 1.0]:
				var top := _in.flat(_road.on_road(s, side * SHAFT * 0.5) * Vector3(0.0, -5.0, 0.0))
				_in._put("bar", _in._sized(_place(s, side * SHAFT * 0.5, -HULL_DEEP), Vector3(1.8, HULL_DEEP + top.y, 1.8)), steel)


## The windows of that row that lie in the lawn. The hull under them has girders and lamps too.
func add_floor_windows(windows: Array[Dictionary]) -> void:
	var glass := Track.glass_paint()
	glass.set_shader_parameter("pane", WINDOW / 5.0)
	glass.set_shader_parameter("middle", 8.0)
	for one in windows:
		if one.road:
			continue
		var half: float = one.half
		var z: float = one.z
		var top: float = one.high - 0.6
		var iron := IRON.lightened(0.12).srgb_to_linear()
		var lamp := LAMP.srgb_to_linear()
		var none: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		var parts := ceili((one.to - one.from) / 26.0)
		for i in parts:
			var a := lerpf(one.from, one.to, float(i) / parts)
			var b := lerpf(one.from, one.to, float(i + 1) / parts)
			for side: float in [-1.0, 1.0]:
				var inward := Vector3(0.0, 0.0, -side)
				var at := z + side * half
				_in._face([_in._spot(a, top, at), _in._spot(b, top, at), _in._spot(b, -HULL_DEEP, at), _in._spot(a, -HULL_DEEP, at)] as Array[Vector3], inward, iron, 1.0, none)
				for y: float in [-12.0, -HULL_DEEP + 1.0]:
					_in._face([_in._spot(a, y, at - side * 0.3), _in._spot(b, y, at - side * 0.3), _in._spot(b, y - 0.9, at - side * 0.3), _in._spot(a, y - 0.9, at - side * 0.3)] as Array[Vector3], inward, lamp, 0.0, none)
		for end: float in [one.from, one.to]:
			_in._put("bar", _in._sized(_in.at(end, -HULL_DEEP, z), Vector3(3.0, HULL_DEEP + top, half * 2.0)), IRON.lightened(0.12))
		var windows_here := maxi(roundi((one.to - one.from) / WINDOW), 1)
		for i in range(1, windows_here):
			# A girder under each thick frame, with two struts down to the hull.
			var x := lerpf(one.from, one.to, float(i) / windows_here)
			_in._put("bar", _in._sized(_in.at(x, top - 5.0, z), Vector3(2.6, 4.4, half * 2.0)), IRON.lightened(0.3))
			_in._put("bar", _in._sized(_in.at(x, -HULL_DEEP, z), Vector3(2.6, 2.6, half * 2.0)), IRON.lightened(0.3))
			for side: float in [-1.0, 1.0]:
				_in._put("bar", _in._sized(_in.at(x, -HULL_DEEP, z + side * half * 0.5), Vector3(1.8, HULL_DEEP + top - 4.0, 1.8)), IRON.lightened(0.3))
		# Away from the road they lie in the lawn, with a white rim and the same frames.
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		for i in parts:
			var a := lerpf(one.from, one.to, float(i) / parts)
			var b := lerpf(one.from, one.to, float(i + 1) / parts)
			for corner: Vector2 in [Vector2(a, -1), Vector2(b, -1), Vector2(b, 1), Vector2(a, -1), Vector2(b, 1), Vector2(a, 1)]:
				verts.append(_in._spot(corner.x, one.high, z + corner.y * half))
				normals.append(_in.at(corner.x, 0.0, z).basis.y)
				uvs.append(Vector2(corner.y * half, corner.x - one.from))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		ToCard.sent_arrays(arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = glass
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_in.add_child(node)
		for i in windows_here * 5 + 1:
			var x := lerpf(one.from, one.to, float(i) / (windows_here * 5))
			_in._put("bar", _in._sized(_in.at(x, one.high, z), Vector3(3.6 if i % 5 == 0 else 0.8, 0.25, half * 2.0)), Liner.HULL[0])
		for i in parts:
			var x := lerpf(one.from, one.to, (i + 0.5) / parts)
			for off: float in [-half - 1.5, -8.0, 8.0, half + 1.5]:
				var rim := absf(off) > half
				_in._put("bar", _in._sized(_in.at(x, -Liner.FLOOR - 0.5 if rim else one.high, z + off), Vector3((one.to - one.from) / parts + 0.6, 2.4 if rim else 0.25, 3.0 if rim else 0.8)), Liner.HULL[0])


## The promenade on that side of the road, as far as the road runs along the window.
func add_bow_deck(z: float) -> void:
	var from := -1.0
	var to := -1.0
	var s := 0.0
	while s < _road.length:
		if _in.flat(_road.point(s, 0.0, 0.0)).z > z - 190.0:
			from = s if from < 0.0 else from
			to = s
		s += 12.0
	if to - from < 100.0:
		return
	var out := 1.0 if _spot((from + to) * 0.5, 50.0, 0.0).z > _spot((from + to) * 0.5, 0.0, 0.0).z else -1.0
	_deck(from, to, out, 39.0, 58.0, 3.4, Liner.WOOD)
	_people(from, to, out, Vector2(40.0, 57.0), 3.4, 2.2)
	for i in int((to - from) / 52.0):
		_in._put("palm", _place(from + 26.0 + i * 52.0, out * 50.0, 3.4), Color.WHITE)


func _deck(from: float, to: float, side: float, near: float, far: float, y: float, color: Color, kind := 0.5) -> void:
	var on := func(_s: float) -> float: return 0.0
	var line: Array[Vector2] = [Vector2(side * near, y)]
	var parts := ceili((far - near) / 26.0)
	for i in parts:
		line.append(Vector2(side * lerpf(near, far, float(i + 1) / parts), y))
	_sweep(from, to, line, on, Vector2(side * (near + far) * 0.5, y + 90.0), color, kind)
	_sweep(from, to, [Vector2(side * near, y), Vector2(side * near, -Liner.FLOOR)] as Array[Vector2], on, Vector2(0.0, 0.0), Liner.HULL[0])
	_sweep(from, to, [Vector2(side * far, y), Vector2(side * far, -Liner.FLOOR)] as Array[Vector2], on, Vector2(side * (far + 90.0), 0.0), Liner.HULL[0])
	for i in int((to - from) / 24.0) + 1:
		var spot := _spot(minf(from + i * 24.0, to), side * (near + far) * 0.5, 0.0)
		_in._take(spot.x, spot.z, Vector2.ONE * (far - near) * 0.5)


## People here and there on a deck, more of them at the edge that is nearer the road.
func _people(from: float, to: float, side: float, off: Vector2, y: float, apart: float) -> void:
	var s := from
	while s < to:
		var share := _rng.randf()
		_in._put("person", _place(s, side * lerpf(off.x, off.y, share * share), y, side * PI * 0.5 + _rng.randf_range(-0.5, 0.5)), _anyone())
		s += apart * _rng.randf_range(0.5, 1.5)


# --- The pool deck ---

## A long lagoon on both sides of the road with decks in front of it, and slides from high
## towers into it. One goes right over the road.
func add_pool_deck(from: float, to: float) -> void:
	for side: float in [-1.0, 1.0]:
		_deck(from, to, side, 39.0, 60.0, 3.2, Liner.WOOD)
		_deck(from, to, side, 60.0, 64.0, 5.2, Color("f7f3ea"), 1.0)
		_deck(from, to, side, 64.0, 132.0, 4.7, Liner.POOL, 0.75)
		_deck(from, to, side, 132.0, 150.0, 5.4, Liner.WOOD)
		_people(from, to, side, Vector2(40.0, 58.0), 3.2, 3.0)
		_people(from, to, side, Vector2(70.0, 128.0), 3.7, 7.0)
		var count := int((to - from) / 7.0)
		for i in count:
			var s := from + (i + 0.5) * 7.0
			_in._put("chair", _place(s, side * 54.0, 3.2, side * PI * 0.5), Liner.GAY[i % Liner.GAY.size()])
			if i % 4 == 1:
				_in._put("umbrella", _place(s + 2.0, side * 56.5, 3.2), Liner.GAY[(i / 4) % Liner.GAY.size()])
			if i % 9 == 4:
				_in._put("palm", _place(s, side * 47.0, 3.2, i), Color.WHITE)
			if i % 13 == 6:
				# Little islands in the water.
				var spot := _spot(s, side * _rng.randf_range(84.0, 112.0), 0.0)
				_in._disc(spot.x, spot.z, 9.0, 5.5, Color("e7c98c"), 1.0, 0.1)
				_in._put("palm", _in.at(spot.x, 5.5, spot.z, i), Color.WHITE)
				_in._put("umbrella", _in.at(spot.x + 4.0, 5.5, spot.z + 3.0), Liner.GAY[i % Liner.GAY.size()])
	var towers := maxi(roundi((to - from) / 420.0), 1)
	for i in towers:
		_add_slides(lerpf(from, to, (i + 0.5) / towers), -1.0 if i % 2 == 0 else 1.0, i % 2 == 0)


func _add_slides(s: float, side: float, over_road: bool) -> void:
	var high := 74.0
	var foot := _place(s, side * 141.0, -Liner.FLOOR)
	_in._put("block", _in._sized(foot, Vector3(17.0, high + Liner.FLOOR, 17.0)), Liner.HULL[0])
	for level: float in [0.45, 0.72, 1.0]:
		_in._put("box", _in._sized(_place(s, side * 141.0, high * level), Vector3(24.0, 1.4, 24.0)), Liner.GAY[int(level * 5.0) % 5])
		for i in 5:
			_in._put("person", _place(s + _rng.randf_range(-10.0, 10.0), side * (131.0 + i * 1.5), high * level + 1.4, side * PI * 0.5), _anyone())
	for corner: Vector2 in [Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)]:
		_in._put("bar", _in._sized(_place(s + corner.x, side * 141.0 + corner.y, high), Vector3(1.0, 9.0, 1.0)), Color.WHITE)
	_in._put("umbrella", _in._sized(_place(s, side * 141.0, high - 10.0), Vector3(9.5, 6.0, 9.5)), Liner.GAY[0])
	# Two that wind down into the water, one each way.
	for way: float in [-1.0, 1.0]:
		var through: Array[Vector3] = []
		var from := high * (0.72 if way < 0.0 else 0.45)
		for k in 27:
			var share := k / 26.0
			var turn := share * TAU * (1.75 if way < 0.0 else 1.25)
			var middle := Vector2(s + way * (24.0 + share * 52.0), side * lerpf(132.0, 100.0, share))
			through.append(_world(middle.x + sin(turn) * 17.0 * way, middle.y - side * (1.0 - cos(turn)) * 11.0, lerpf(from, 5.0, share) + 2.0))
		_pipe(through, 5.0, Liner.GAY[2 if way < 0.0 else 1])
	if over_road:
		# It leaves the top and comes down on the other side.
		var through: Array[Vector3] = []
		for k in 25:
			var share := k / 24.0
			through.append(_world(s + sin(share * PI) * 60.0, side * lerpf(132.0, -104.0, share), lerpf(high + 3.0, 7.0, pow(share, 1.5))))
		_pipe(through, 9.0, Liner.GAY[0])
		for share: float in [0.36, 0.72]:
			var k := roundi(share * 24.0)
			var off := side * lerpf(132.0, -104.0, k / 24.0)
			var there := s + sin(k / 24.0 * PI) * 60.0
			_in._put("bar", _in._sized(_place(there, off, -Liner.FLOOR), Vector3(3.0, _in.flat(through[k]).y + Liner.FLOOR - 3.0, 3.0)), Color.WHITE)


# --- The grand hall ---

## Columns, three balconies full of people on either side, and chandeliers under a round roof.
func add_grand_hall(from: float, to: float) -> void:
	var on := func(_s: float) -> float: return 0.0
	for side: float in [-1.0, 1.0]:
		_deck(from, to, side, 39.0, HALL, 3.2, Color("b8584e"), 1.0)
		_sweep(from, to, [Vector2(side * HALL, 3.2), Vector2(side * HALL, WALLS)] as Array[Vector2], on, Vector2(0.0, 20.0), Color("f1e6d2"), 0.9)
		_sweep(from, to, [Vector2(side * (HALL + 1.5), -Liner.FLOOR), Vector2(side * (HALL + 1.5), WALLS)] as Array[Vector2], on, Vector2(side * 200.0, 20.0), Liner.HULL[0], 0.9)
		_people(from, to, side, Vector2(40.4, 60.0), 3.2, 1.5)
		for level in 3:
			var y := 16.0 + level * 12.5
			var edge := 53.0 + level * 2.0
			_sweep(from, to, [Vector2(side * HALL, y), Vector2(side * edge, y)] as Array[Vector2], on, Vector2(side * 60.0, y + 90.0), Color("b8584e"))
			_sweep(from, to, [Vector2(side * HALL, y - 1.6), Vector2(side * edge, y - 1.6)] as Array[Vector2], on, Vector2(side * 60.0, y - 90.0), Color("f7efdf"))
			_sweep(from, to, [Vector2(side * edge, y - 1.6), Vector2(side * edge, y + 1.0)] as Array[Vector2], on, Vector2(0.0, y), Color("f7efdf"))
			_sweep(from, to, [Vector2(side * (edge - 0.1), y - 1.2), Vector2(side * (edge - 0.1), y - 0.6)] as Array[Vector2], on, Vector2(0.0, y), LAMP, 0.0)
			_people(from, to, side, Vector2(edge + 0.6, edge + 9.0), y, 3.2)
		var count := int((to - from) / COLUMNS)
		for i in count + 1:
			var s := lerpf(from, to, float(i) / count)
			_in._put("pipe", _in._sized(_place(s, side * 49.0, 3.2), Vector3(5.0, WALLS - 3.2, 5.0)), Color("f7efdf"))
			for band: float in [3.2, WALLS - 4.0]:
				_in._put("pipe", _in._sized(_place(s, side * 49.0, band), Vector3(7.0, 3.0, 7.0)), BRASS)
			if i % 2 == 0 and i < count:
				_in._put("bar", _in._sized(_place(s, side * 46.2, 26.0), Vector3(0.4, 22.0, 7.0)), Liner.GAY[(i / 2) % 5])
	# The roof, and ribs from column to column.
	var arch: Array[Vector2] = []
	for i in 13:
		var a := PI * i / 12.0
		arch.append(Vector2(-cos(a) * (HALL + 1.5), WALLS + sin(a) * (ROOF - WALLS)))
	_sweep(from, to, arch, on, Vector2(0.0, 10.0), Color("e9dcc4"))
	var over: Array[Vector2] = []
	for corner in arch:
		over.append(corner + Vector2(0.0, 2.0))
	_sweep(from, to, over, on, Vector2(0.0, 900.0), Color("2aa6a0"))
	var ribs := int((to - from) / COLUMNS)
	for i in ribs + 1:
		var s := lerpf(from, to, float(i) / ribs)
		for k in 12:
			_in._bar(_world(s, arch[k].x * 0.985, arch[k].y - 1.0), _world(s, arch[k + 1].x * 0.985, arch[k + 1].y - 1.0), 4.0, 3.0, Color("f7efdf"))
	for i in maxi(int((to - from) / 150.0), 1):
		_add_chandelier(from + 75.0 + i * 150.0)
	for end: float in [from, to]:
		# The front: a frame round the way in, as high as the hall.
		for side: float in [-1.0, 1.0]:
			_in._put("block", _in._sized(_place(end, side * 62.0, -Liner.FLOOR), Vector3(26.0, WALLS + 22.0, 16.0)), Liner.HULL[0])
			_in._put("pipe", _in._sized(_place(end, side * 62.0, WALLS + 16.0), Vector3(18.0, 10.0, 18.0)), Color("2aa6a0"))
		_in._put("bar", _in._sized(_place(end, 0.0, WALLS - 4.0), Vector3(100.0, 12.0, 9.0)), Color("23406b"))
		_in._put("glow", _in._sized(_place(end, 0.0, WALLS - 5.4), Vector3(100.0, 1.2, 9.6)), LAMP)


## Three rings of lamps, one inside the other, that hang from the roof over the road.
func _add_chandelier(s: float) -> void:
	for ring: Array in [[15.0, 38.0, 20], [10.0, 45.0, 14], [5.0, 51.0, 8]]:
		var count: int = ring[2]
		for i in count:
			var a := TAU * i / count
			var place := _place(s, 0.0, ring[1]) * Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(0.0, 0.0, ring[0]))
			_in._put("bar", _in._sized(place, Vector3(TAU * ring[0] / count, 0.9, 1.0)), BRASS)
			_in._put("glow", _in._sized(place.translated_local(Vector3(0.0, 0.9, 0.0)), Vector3(1.5, 3.2, 1.5)), LAMP)
	_in._put("bar", _in._sized(_place(s, 0.0, 38.0), Vector3(1.2, ROOF - 39.0, 1.2)), BRASS)
