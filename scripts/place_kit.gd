class_name PlaceKit
extends RefCounted
## Makes low-poly things out of boxes, bars, tubes and cut shapes, for the places the menus
## stand in (PlaceHall). All of one kit ends up in one mesh with one material, so a whole
## corner of a hall is a single thing to draw.

const SURFACE := preload("res://shaders/place_surface.gdshader")
## How a face looks: painted, painted and smooth, or like metal. See glow() and tinted() too.
const MATTE := Vector2(1.0, 0.1)
const SATIN := Vector2(1.0, 0.45)
const METAL := Vector2(1.0, 0.85)

static var _paint: ShaderMaterial
## A box of 1 m as triangles, and one with its edges cut off: there, a corner is
## _cut_out * (half its size - edge) + _cut_edge * edge.
static var _box_points := PackedVector3Array()
static var _box_normals := PackedVector3Array()
static var _cut_out := PackedVector3Array()
static var _cut_edge := PackedVector3Array()
static var _cut_normals := PackedVector3Array()

## Whatever is added is moved by this first.
var to := Transform3D.IDENTITY
## For people: which limb a face belongs to, how high that starts, and how much it swings.
var limb := Vector3.ZERO
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _looks := PackedVector2Array()
var _limbs := PackedVector2Array()


static func _static_init() -> void:
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for way: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = way
			var flat: Array[Vector3] = []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := n
				corner[u] = pair.x
				corner[v] = pair.y
				flat.append(corner)
			_corners(_box_points, _box_normals, [flat[0] * 0.5, flat[1] * 0.5, flat[2] * 0.5, flat[3] * 0.5], n)
			_cut_face(flat, [n, n, n, n], n)
			# The cut between this face and the next one round.
			for side: float in [-1.0, 1.0]:
				var m := Vector3.ZERO
				m[u] = side
				var a := n + m
				var b := n + m
				a[v] = -1.0
				b[v] = 1.0
				_cut_face([a, b, b, a], [n, n, m, m], n + m)
	for i in 8:
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		_cut_face([s, s, s], [Vector3(s.x, 0, 0), Vector3(0, s.y, 0), Vector3(0, 0, s.z)], s)


static func _cut_face(out: Array, edge: Array, n: Vector3) -> void:
	# The order that suits a box with a bit cut off suits them all.
	var shape: Array[Vector3] = []
	for i in out.size():
		shape.append((out[i] as Vector3) * 0.8 + (edge[i] as Vector3) * 0.2)
	var order := _order(shape, n)
	for i in order:
		_cut_out.append(out[i])
		_cut_edge.append(edge[i])
		_cut_normals.append(n.normalized())


static func _corners(points: PackedVector3Array, normals: PackedVector3Array, shape: Array[Vector3], n: Vector3) -> void:
	for i in _order(shape, n):
		points.append(shape[i])
		normals.append(n)


## The corners of a face as triangles. The game draws the side whose corners run clockwise.
static func _order(shape: Array[Vector3], out: Vector3) -> PackedInt32Array:
	var turned := (shape[1] - shape[0]).cross(shape[2] - shape[0]).dot(out) > 0.0
	var order := PackedInt32Array()
	for i in range(1, shape.size() - 1):
		order.append_array([0, i + 1, i] if turned else [0, i, i + 1])
	return order


## A face that glows by itself.
static func glow(bright: float) -> Vector2:
	return Vector2(0.0, bright)


## A face that glows in the color the place has been given, see PlaceHall.tint.
static func tinted(bright: float) -> Vector2:
	return Vector2(0.5, bright)


## The material everything here is painted with. A place that has a color of its own makes one.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SURFACE
	return _paint


func _add(count: int, color: Color, look: Vector2) -> void:
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	_colors.append_array(colors)
	var looks := PackedVector2Array()
	looks.resize(count)
	looks.fill(look)
	_looks.append_array(looks)
	var limbs := PackedVector2Array()
	limbs.resize(count)
	if limb.x != 0.0:
		var first := _points.size() - count
		for i in count:
			limbs[i] = Vector2(limb.x, clampf(limb.y - _points[first + i].y, 0.0, 1.0) * limb.z)
	_limbs.append_array(limbs)


## One flat face, its corners in order. `out` is any direction away from the solid.
func face(corners: PackedVector3Array, out: Vector3, color: Color, look := MATTE) -> void:
	var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if normal.length_squared() < 1e-12 and corners.size() > 3:
		normal = (corners[2] - corners[0]).cross(corners[3] - corners[0])
	var turned := normal.dot(out) > 0.0
	normal = (to.basis * (normal if turned else -normal)).normalized()
	for i in range(1, corners.size() - 1):
		_points.append(to * corners[0])
		_points.append(to * corners[i + 1 if turned else i])
		_points.append(to * corners[i if turned else i + 1])
		for k in 3:
			_normals.append(normal)
	_add((corners.size() - 2) * 3, color, look)


## A box, with its edges cut off by `edge`.
func box(at: Vector3, size: Vector3, color: Color, look := MATTE, turn := Basis.IDENTITY, edge := 0.0) -> void:
	var whole := to.basis * turn
	if edge <= 0.0:
		_points.append_array(Transform3D(whole.scaled_local(size), to * at) * _box_points)
		_normals.append_array(Transform3D(whole.orthonormalized(), Vector3.ZERO) * _box_normals)
		_add(_box_points.size(), color, look)
		return
	var h := size * 0.5
	var e := minf(edge, minf(h.x, minf(h.y, h.z)) * 0.95)
	h -= Vector3.ONE * e
	var points := PackedVector3Array()
	points.resize(_cut_out.size())
	for i in _cut_out.size():
		points[i] = _cut_out[i] * h + _cut_edge[i] * e
	_points.append_array(Transform3D(whole, to * at) * points)
	_normals.append_array(Transform3D(whole.orthonormalized(), Vector3.ZERO) * _cut_normals)
	_add(points.size(), color, look)


## A bar with a square cross-section from one point to another.
func bar(from: Vector3, till: Vector3, thick: float, color: Color, look := MATTE, high := 0.0) -> void:
	box((from + till) * 0.5, Vector3(thick, high if high > 0.0 else thick, from.distance_to(till)), color, look, _along(till - from))


static func _along(way: Vector3) -> Basis:
	return Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)


## A round one, which can get thinner towards its end.
func tube(from: Vector3, till: Vector3, radius: float, sides: int, color: Color, look := MATTE, end := -1.0) -> void:
	var way := till - from
	var turn := _along(way)
	var far := radius if end < 0.0 else end
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in sides:
		var out := turn * Vector3(cos(TAU * (i + 0.5) / sides), sin(TAU * (i + 0.5) / sides), 0.0)
		a.append(from + out * radius)
		b.append(till + out * far)
	for i in sides:
		var k := (i + 1) % sides
		face([a[i], a[k], b[k], b[i]] if far > 0.001 else [a[i], a[k], till], a[i] + a[k] - from * 2.0, color, look)
	face(a, -way, color, look)
	if far > 0.001:
		face(b, way, color, look)


## A shape in x and y, made `deep` thick along z, its middle at `at`.
func cut(shape: PackedVector2Array, at: Vector3, deep: float, color: Color, look := MATTE, turn := Basis.IDENTITY) -> void:
	var order := Geometry2D.triangulate_polygon(shape)
	for z: float in [-0.5, 0.5]:
		for i in range(0, order.size(), 3):
			var three := PackedVector3Array()
			for k in 3:
				three.append(at + turn * Vector3(shape[order[i + k]].x, shape[order[i + k]].y, z * deep))
			face(three, turn * Vector3(0, 0, z), color, look)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var out := (b - a).orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out.normalized() * 0.01, shape):
			out = -out
		face([at + turn * Vector3(a.x, a.y, -deep * 0.5), at + turn * Vector3(b.x, b.y, -deep * 0.5), at + turn * Vector3(b.x, b.y, deep * 0.5), at + turn * Vector3(a.x, a.y, deep * 0.5)], turn * Vector3(out.x, out.y, 0.0), color, look)


## A shape turned round the up axis: radius and height of each step, from the bottom up.
func turned(profile: Array[Vector2], at: Vector3, sides: int, color: Color, look := MATTE) -> void:
	for k in profile.size() - 1:
		var low := profile[k]
		var high := profile[k + 1]
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var b := TAU * (i + 1.5) / sides
			var corners: PackedVector3Array = [at + Vector3(cos(a) * low.x, low.y, sin(a) * low.x), at + Vector3(cos(b) * low.x, low.y, sin(b) * low.x),
				at + Vector3(cos(b) * high.x, high.y, sin(b) * high.x), at + Vector3(cos(a) * high.x, high.y, sin(a) * high.x)]
			if low.x < 0.001:
				corners.remove_at(1)
			elif high.x < 0.001:
				corners.remove_at(3)
			var middle := (a + b) * 0.5
			face(corners, Vector3(cos(middle) * (high.y - low.y), low.x - high.x, sin(middle) * (high.y - low.y)), color, look)


## A flat ring on the floor, or a part of one: `from` and `till` are angles.
func ring(at: Vector3, radius: float, wide: float, color: Color, look := MATTE, sides := 48, from := 0.0, till := TAU, high := 0.05) -> void:
	for i in sides:
		var a := lerpf(from, till, float(i) / sides)
		var b := lerpf(from, till, float(i + 1) / sides)
		var out_a := Vector3(cos(a), 0.0, sin(a))
		var out_b := Vector3(cos(b), 0.0, sin(b))
		var up := Vector3.UP * high
		var inside := radius - wide
		face([at + out_a * inside + up, at + out_b * inside + up, at + out_b * radius + up, at + out_a * radius + up], Vector3.UP, color, look)
		face([at + out_a * radius, at + out_b * radius, at + out_b * radius + up, at + out_a * radius + up], out_a + out_b, color, look)
		face([at + out_a * inside, at + out_b * inside, at + out_b * inside + up, at + out_a * inside + up], -out_a - out_b, color, look)


## A cable that sags between two points.
func cable(from: Vector3, till: Vector3, sag: float, thick: float, color: Color, parts := 8) -> void:
	var last := from
	for i in range(1, parts + 1):
		var t := float(i) / parts
		var next := from.lerp(till, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		bar(last, next, thick, color)
		last = next


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _looks
	arrays[Mesh.ARRAY_TEX_UV2] = _limbs
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## The same for place_alive.gdshader, where the color of a point is the color of the whole
## copy, so what a face is painted with goes along by itself.
func live_mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _looks
	arrays[Mesh.ARRAY_TEX_UV2] = _limbs
	var paints := PackedByteArray()
	for color in _colors:
		paints.append_array([color.r8, color.g8, color.b8, 255])
	arrays[Mesh.ARRAY_CUSTOM0] = paints
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return made


## Puts what was made into the scene.
func put(parent: Node3D, with: Material = null, shadow := true) -> MeshInstance3D:
	return show(parent, mesh(), with, shadow)


static func show(parent: Node3D, what: Mesh, with: Material = null, shadow := true) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = what
	made.material_override = with if with else paint()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


# --- Words and pictures in the scene ---

## Letters on a surface, read from +z of `at`. `high` is about how high a capital is (m).
## `lit` if the lamps shine on them, otherwise they are as bright as `color`.
static func words(parent: Node3D, text: String, at: Transform3D, high: float, color := Color.WHITE, lit := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = high / 70.0
	label.modulate = color
	label.shaded = lit
	label.double_sided = false
	label.horizontal_alignment = align
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.transform = at
	parent.add_child(label)
	return label


## A picture on a surface, seen from +z of `at`, so many meters wide and high. `shine` is how
## bright it is by itself, or 0 if the lamps shine on it. `sharp` keeps the pixels of a face.
static func picture(parent: Node3D, texture: Texture2D, at: Transform3D, size: Vector2, shine := 0.0, sharp := false) -> MeshInstance3D:
	var square := QuadMesh.new()
	square.size = size
	var look := StandardMaterial3D.new()
	look.albedo_texture = texture
	look.roughness = 0.9
	look.texture_repeat = false
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if sharp else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if texture and texture.has_alpha():
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if shine > 0.0:
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.albedo_color = Color(shine, shine, shine)
	square.material = look
	var made := MeshInstance3D.new()
	made.mesh = square
	made.transform = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


## Where something stands that looks towards `way`, for words, pictures, screens and banners.
static func facing(at: Vector3, way: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(-way, Vector3.UP), at)
