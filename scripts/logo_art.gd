class_name LogoArt
extends Node2D
## Draws a logo: a list of pieces, the first one at the bottom, in a square from -500 to 500.
## A piece is {shape, at, size, turn (degrees), color}, and where wanted: to (a second color it
## fades into), see (how much of it shows, 0 to 1), line (only its edge, so wide) and cut (it makes
## a hole in everything under it). A size below zero is mirrored. The editor also keeps which
## group it is in, and the number it shares with its twin on the other side.
##
## Put it in a SubViewport that is see-through, or the holes go right through what is behind the
## logo too, and show that with the picture material below.

## Draws a hole: what is there is taken times nothing.
const HOLE := "shader_type canvas_item;\nrender_mode unshaded, blend_mul;\nvoid fragment() { COLOR = vec4(1.0 - COLOR.a); }"

static var _hole: ShaderMaterial
static var _shown: CanvasItemMaterial

var _pieces: Array = []


## For whatever shows the picture of a logo. Its colors already have how see-through they are in them.
static func picture_material() -> CanvasItemMaterial:
	if _shown == null:
		_shown = CanvasItemMaterial.new()
		_shown.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _shown


## Shows these pieces. Only those that are not as they were are drawn again.
func show_pieces(pieces: Array) -> void:
	while get_child_count() < pieces.size():
		var made := Node2D.new()
		add_child(made)
		made.draw.connect(_draw_one.bind(made))
		_pieces.append({})
	for i in range(get_child_count() - 1, -1, -1):
		var node: Node2D = get_child(i)
		if i >= pieces.size():
			_pieces.pop_back()
			remove_child(node)
			node.queue_free()
		elif _pieces[i] != pieces[i]:
			_pieces[i] = pieces[i].duplicate()
			node.position = pieces[i].at
			node.rotation_degrees = pieces[i].turn
			node.material = _hole_material() if pieces[i].get("cut", false) else null
			node.queue_redraw()


static func _hole_material() -> ShaderMaterial:
	if _hole == null:
		_hole = ShaderMaterial.new()
		_hole.shader = Shader.new()
		_hole.shader.code = HOLE
	return _hole


func _draw_one(node: Node2D) -> void:
	if node.get_index() < _pieces.size():
		draw_piece(node, _pieces[node.get_index()])


## Draws one piece onto this, around its middle.
static func draw_piece(on: CanvasItem, piece: Dictionary) -> void:
	var see: float = piece.get("see", 1.0)
	var color := Color(piece.color, see)
	var to := Color(piece.get("to", piece.color), see)
	var line: float = piece.get("line", 0.0)
	for outline: PackedVector2Array in LogoShapes.edge(piece.shape) if line > 0.0 else LogoShapes.inside(piece.shape):
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for at in outline:
			points.append(at * piece.size)
			colors.append(color.lerp(to, at.y + 0.5))
		if line > 0.0:
			points.append(points[0])
			colors.append(colors[0])
			on.draw_polyline_colors(points, colors, line)
		else:
			on.draw_polygon(points, colors)


## The frame around a piece, turned with it: its four corners, clockwise.
static func corners(piece: Dictionary) -> PackedVector2Array:
	var made := PackedVector2Array()
	for at: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		made.append(piece.at + (at * piece.size.abs()).rotated(deg_to_rad(piece.turn)))
	return made


## Whether this place in the logo is on the piece, or at most this far off it.
static func is_on(piece: Dictionary, at: Vector2, off := 0.0) -> bool:
	var inner: Vector2 = (at - piece.at).rotated(-deg_to_rad(piece.turn))
	if inner.abs().x > absf(piece.size.x) / 2.0 + off + piece.get("line", 0.0) or inner.abs().y > absf(piece.size.y) / 2.0 + off + piece.get("line", 0.0):
		return false
	var line: float = piece.get("line", 0.0)
	for outline: PackedVector2Array in LogoShapes.edge(piece.shape) if line > 0.0 else LogoShapes.inside(piece.shape):
		var points := PackedVector2Array()
		for point in outline:
			points.append(point * piece.size)
		if line <= 0.0 and Geometry2D.is_point_in_polygon(inner, points):
			return true
		for i in points.size():
			if Geometry2D.get_closest_point_to_segment(inner, points[i], points[(i + 1) % points.size()]).distance_to(inner) <= line / 2.0 + off:
				return true
	return false
