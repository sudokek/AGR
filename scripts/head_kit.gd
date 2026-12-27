class_name HeadKit
extends PlaceKit
## What heads, helmets and hair are made of on top of PlaceKit, see PilotLooks: a round shell,
## what lies on it, and locks, braids and feathers.
##
## A spot on the shell is an angle in degrees, 0 in front and 90 at their right hand (+x), and
## a height. Flat shapes are drawn the way somebody sees them who stands in front of them.

## The shell from the bottom up: a height, half its width there, how far it comes forward and
## how far it goes back.
var shell: Array[Vector4] = []
## Makes patches that are seen from within, such as the lining of a hood.
var inside_out := false


## The shell made bigger or smaller all round, and more so at the top or at the back.
static func grown(of: Array[Vector4], by: float, top := 0.0, back := 0.0) -> Array[Vector4]:
	var made: Array[Vector4] = []
	for ring in of:
		var up := clampf(inverse_lerp(-0.02, 0.13, ring.x), 0.0, 1.0)
		made.append(Vector4(ring.x + by * (up * 2.0 - 1.0) * 0.6 + top * up, ring.y + by, ring.z + by, ring.w + by + back))
	return made


func _ring(high: float) -> Vector3:
	var last := shell[0]
	for ring in shell:
		if high <= ring.x:
			var t := clampf(inverse_lerp(last.x, ring.x, high), 0.0, 1.0) if ring.x > last.x else 0.0
			var there := last.lerp(ring, t)
			return Vector3(there.y, there.z, there.w)
		last = ring
	return Vector3(last.y, last.z, last.w)


## A point on the shell, or that far above it.
func on(angle: float, high: float, lift := 0.0) -> Vector3:
	var ring := _ring(high)
	var a := deg_to_rad(angle)
	var at := Vector3(sin(a) * ring.x, clampf(high, shell[0].x, shell[-1].x), (ring.z - ring.y) * 0.5 - cos(a) * (ring.z + ring.y) * 0.5)
	return at + out_of(angle, high) * lift if lift != 0.0 else at


## Which way is straight out of the shell there.
func out_of(angle: float, high: float) -> Vector3:
	var round_it := on(angle + 2.0, high) - on(angle - 2.0, high)
	var up := on(angle, high + 0.004) - on(angle, high - 0.004)
	var out := up.cross(round_it)
	return out.normalized() if out.length_squared() > 1e-14 else Vector3.UP if high > 0.0 else Vector3.DOWN


## A place on the shell to put something: z is straight out and y up, as far as it goes.
func spot(angle: float, high: float, lift := 0.0) -> Transform3D:
	var out := out_of(angle, high)
	var side := Vector3.UP.cross(out)
	side = side.normalized() if side.length_squared() > 1e-4 else Vector3.LEFT
	return Transform3D(Basis(side, out.cross(side), out), on(angle, high, lift))


## The highest point of the shell over a spot, to lay hair along the top.
func above(x: float, z: float, lift := 0.0) -> Vector3:
	var high := shell[-1].x
	while high > shell[0].x:
		var ring := _ring(high)
		var deep := (ring.z + ring.y) * 0.5
		if (x / ring.x) * (x / ring.x) + ((z - ring.z + deep) / deep) * ((z - ring.z + deep) / deep) <= 1.0:
			break
		high -= 0.002
	return Vector3(x, high + lift, z)


## The whole shell. `pick`, if there is one, says the color of a face from its angle and height.
func wrap(sides: int, color: Color, look := MATTE, pick := Callable()) -> void:
	var middle := Vector3(0.0, (shell[0].x + shell[-1].x) * 0.5, 0.0)
	for k in shell.size() - 1:
		for i in sides:
			var a := 360.0 * i / sides - 180.0
			var b := 360.0 * (i + 1) / sides - 180.0
			var corners: PackedVector3Array = [on(a, shell[k].x), on(b, shell[k].x), on(b, shell[k + 1].x), on(a, shell[k + 1].x)]
			var paint_it := color
			if pick.is_valid():
				paint_it = pick.call((a + b) * 0.5, (shell[k].x + shell[k + 1].x) * 0.5)
			face(corners, corners[0] + corners[2] - middle * 2.0, paint_it, look)
	for end: float in [shell[0].x, shell[-1].x]:
		var lid := PackedVector3Array()
		for i in sides:
			lid.append(on(360.0 * i / sides - 180.0, end))
		face(lid, Vector3(0.0, end - middle.y, 0.0), color, look)


## Something that lies on the shell. Every row says its height, and at which angles it begins
## and ends. With `deep` it has edges so thick, and `bend` lifts its ends, as in a smile. One
## that goes all round up there closes the top.
func patch(rows: Array[Vector3], lift: float, color: Color, look := MATTE, deep := 0.0, bend := 0.0) -> void:
	var fine: Array[Vector3] = [rows[0]]
	var span := rows[0].z - rows[0].y
	for k in range(1, rows.size()):
		var parts := maxi(1, ceili((rows[k].x - rows[k - 1].x) / 0.016))
		for i in parts:
			fine.append(rows[k - 1].lerp(rows[k], (i + 1.0) / parts))
		span = maxf(span, rows[k].z - rows[k].y)
	var wide := maxi(2, ceili(span / 14.0))
	var top: Array[PackedVector3Array] = []
	var low: Array[PackedVector3Array] = []
	for row in fine:
		var line := PackedVector3Array()
		var under := PackedVector3Array()
		for i in wide + 1:
			var t := float(i) / wide
			var angle := lerpf(row.y, row.z, t)
			var high := row.x + bend * (t * 2.0 - 1.0) * (t * 2.0 - 1.0)
			line.append(on(angle, high, lift))
			if deep > 0.0:
				under.append(on(angle, high, lift - deep))
		top.append(line)
		low.append(under)
	for k in fine.size() - 1:
		for i in wide:
			var middle := lerpf(lerpf(fine[k].y, fine[k].z, (i + 0.5) / wide), lerpf(fine[k + 1].y, fine[k + 1].z, (i + 0.5) / wide), 0.5)
			face([top[k][i], top[k][i + 1], top[k + 1][i + 1], top[k + 1][i]], out_of(middle, (fine[k].x + fine[k + 1].x) * 0.5) * (-1.0 if inside_out else 1.0), color, look)
		if deep > 0.0:
			face([top[k][0], top[k + 1][0], low[k + 1][0], low[k][0]], top[k][0] - top[k][1] + top[k + 1][0] - top[k + 1][1], color, look)
			face([top[k][wide], top[k + 1][wide], low[k + 1][wide], low[k][wide]], top[k][wide] - top[k][wide - 1] + top[k + 1][wide] - top[k + 1][wide - 1], color, look)
	if rows[-1].x >= shell[-1].x - 0.001 and rows[-1].z - rows[-1].y > 359.0:
		face(top[-1], Vector3.DOWN if inside_out else Vector3.UP, color, look)
	if deep > 0.0:
		var last := fine.size() - 1
		for i in wide:
			face([top[0][i], top[0][i + 1], low[0][i + 1], low[0][i]], top[0][i] - top[1][i], color, look)
			face([top[last][i], top[last][i + 1], low[last][i + 1], low[last][i]], top[last][i] - top[last - 1][i], color, look)


## A band as wide as twice `half` from in front over the top to the back, between two heights.
## `aside` moves it over to their right.
func stripe(half: float, front: float, back: float, lift: float, color: Color, look := MATTE, aside := 0.0) -> void:
	var crown := shell[-1].x
	while crown > front and _ring(crown).x < (half + absf(aside)) * 1.1:
		crown -= 0.003
	var lines: Array[PackedVector3Array] = []
	for way in 2:
		var low := front if way == 0 else back
		var parts := maxi(1, ceili((crown - low) / 0.016))
		for i in parts + 1:
			var high := lerpf(low, crown, float(i) / parts if way == 0 else 1.0 - float(i) / parts)
			var line := PackedVector3Array()
			for x: float in [aside - half, aside, aside + half]:
				var angle := rad_to_deg(asin(clampf(x / _ring(high).x, -1.0, 1.0)))
				line.append(on(angle if way == 0 else 180.0 - angle, high, lift))
			lines.append(line)
	var middle := Vector3(0.0, (shell[0].x + shell[-1].x) * 0.5, 0.0)
	for k in lines.size() - 1:
		for i in 2:
			face([lines[k][i], lines[k][i + 1], lines[k + 1][i + 1], lines[k + 1][i]], lines[k][i] + lines[k + 1][i + 1] - middle * 2.0, color, look)


## A flat shape on the shell, `deep` thick if that can be seen, turned by `roll` degrees.
func decal(shape: PackedVector2Array, angle: float, high: float, lift: float, color: Color, look := MATTE, deep := 0.0, roll := 0.0) -> void:
	plate(shape, spot(angle, high, lift), color, look, deep, roll)


## The same anywhere.
func plate(shape: PackedVector2Array, at: Transform3D, color: Color, look := MATTE, deep := 0.0, roll := 0.0) -> void:
	var there := at * Transform3D(Basis(Vector3.BACK, deg_to_rad(roll)), Vector3.ZERO)
	var order := Geometry2D.triangulate_polygon(shape)
	for i in range(0, order.size(), 3):
		var three := PackedVector3Array()
		for k in 3:
			three.append(there * Vector3(shape[order[i + k]].x, shape[order[i + k]].y, 0.0))
		face(three, there.basis.z, color, look)
	if deep <= 0.0:
		return
	var way := -1.0 if Geometry2D.is_polygon_clockwise(shape) else 1.0
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var out := Vector2(b.y - a.y, a.x - b.x) * way
		face([there * Vector3(a.x, a.y, 0), there * Vector3(b.x, b.y, 0), there * Vector3(b.x, b.y, -deep), there * Vector3(a.x, a.y, -deep)], there.basis * Vector3(out.x, out.y, 0.0), color, look)


## The other way round, for their left side.
static func mirrored(shape: PackedVector2Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point in shape:
		made.append(Vector2(-point.x, point.y))
	return made


## A round shape, or an oval one.
static func round_shape(wide: float, high: float, sides := 10) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i in sides:
		made.append(Vector2(cos(TAU * (i + 0.5) / sides) * wide, sin(TAU * (i + 0.5) / sides) * high))
	return made


## A star with so many points, for glasses, sea stars and flowers.
static func star_shape(radius: float, inner: float, points := 5) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i in points * 2:
		made.append(Vector2(sin(PI * i / points), cos(PI * i / points)) * (radius if i % 2 == 0 else inner))
	return made


## A round lens or button that stands out of the shell.
func knob(angle: float, high: float, radius: float, lift: float, deep: float, color: Color, look := MATTE, sides := 12) -> void:
	decal(round_shape(radius, radius, sides), angle, high, lift, color, look, deep)


## An oval ball with few faces. `size` is how far it goes from its middle.
func blob(at: Vector3, size: Vector3, color: Color, look := MATTE, turn := Basis.IDENTITY, sides := 7, rings := 4) -> void:
	var lines: Array[PackedVector3Array] = []
	for k in rings + 1:
		var tilt := PI * (float(k) / rings - 0.5)
		var line := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5 * (k % 2)) / sides
			line.append(turn * (Vector3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)) * size))
		lines.append(line)
	for k in rings:
		for i in sides:
			var j := (i + 1) % sides
			var four: PackedVector3Array = [lines[k][i], lines[k][j], lines[k + 1][j], lines[k + 1][i]]
			var out := four[0] + four[1] + four[2] + four[3]
			for corner in 4:
				four[corner] += at
			face(four, out, color, look)


## A line through these points without corners in it.
static func smooth(path: PackedVector3Array, parts: int) -> PackedVector3Array:
	var made: PackedVector3Array = [path[0]]
	var last := path.size() - 1
	for k in last:
		for i in parts:
			made.append(path[k].cubic_interpolate(path[k + 1], path[maxi(k - 1, 0)], path[mini(k + 2, last)], (i + 1.0) / parts))
	return made


static func _at_part(sizes: PackedFloat32Array, t: float) -> float:
	var place := t * (sizes.size() - 1)
	var k := mini(int(place), sizes.size() - 2)
	return lerpf(sizes[k], sizes[k + 1], place - k)


## A lock of hair, a horn, a hose or a feather along a path. `thick` says half its width along
## the way, evenly spread, and `flat` how thick it is next to that. It lies with its flat side
## towards `out`, or away from the middle of the head. Every other face is darker by `streak`.
func strand(path: PackedVector3Array, thick: PackedFloat32Array, flat: float, color: Color, look := MATTE, sides := 6, streak := 0.14, out := Vector3.ZERO, parts := 3) -> void:
	var line := smooth(path, parts)
	var rings: Array[PackedVector3Array] = []
	var other := color.darkened(streak)
	for i in line.size():
		var way := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var away := out if out != Vector3.ZERO else Vector3(line[i].x, 0.02, line[i].z - 0.01)
		var side := way.cross(away)
		side = side.normalized() if side.length_squared() > 1e-12 else Vector3.RIGHT
		var up := side.cross(way).normalized()
		var size := _at_part(thick, float(i) / (line.size() - 1))
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			ring.append(line[i] + (side * cos(a) + up * sin(a) * flat) * size)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			face([rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]], rings[i][k] + rings[i][j] + rings[i + 1][k] + rings[i + 1][j] - (line[i] + line[i + 1]) * 2.0, color if k % 2 == 0 else other, look)
	for end: int in [0, rings.size() - 1]:
		if thick[0 if end == 0 else -1] > 0.0015:
			face(rings[end], line[end] - line[1 if end == 0 else end - 1], color, look)


## A braid along a path, `thick` half its width at the start.
func braid(path: PackedVector3Array, thick: float, color: Color, end := 0.7, look := MATTE) -> void:
	var line := smooth(path, 10)
	var gone := 0.0
	var next := 0.0
	var side_now := 1.0
	var whole := 0.0
	for i in line.size() - 1:
		whole += line[i].distance_to(line[i + 1])
	for i in line.size() - 1:
		var way := line[i + 1] - line[i]
		gone += way.length()
		if gone < next:
			continue
		var size := thick * lerpf(1.0, end, gone / whole)
		next = gone + size * 0.52
		way = way.normalized()
		var side := way.cross(Vector3(line[i].x, 0.02, line[i].z)).normalized()
		var along := (way - side * side_now * 0.75).normalized()
		var out := side.cross(way).normalized()
		blob(line[i] + side * side_now * size * 0.42, Vector3(size * 0.62, size * 1.15, size * 0.70), color if side_now > 0.0 else color.darkened(0.12), look, Basis(along.cross(out).normalized(), along, out).orthonormalized(), 6, 4)
		side_now = -side_now
