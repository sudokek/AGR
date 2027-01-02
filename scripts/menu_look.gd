class_name MenuLook
## How the menus look: strips that lean like the game's name and are folded out of its colors, on a
## dark fold on the left, with the track beside it. The letters are drawn by art/title/font.py.

const LETTERS := preload("res://assets/fonts/letters.ttf")
## White above a slanted cut and amber below it, like the name.
const CUT := preload("res://assets/fonts/letters_cut.ttf")
## How far everything leans to the right, for each unit up.
const LEAN := 0.27
const STRIP := Color(0.078, 0.102, 0.173, 0.86)
const LIT := Color(0.173, 0.208, 0.341, 0.95)
const PALE := Color(0.796, 0.824, 0.902)
const DULL := Color(0.49, 0.529, 0.651)
const AMBER: Array[Color] = [Color(1.0, 0.761, 0.29), Color(1.0, 0.631, 0.122), Color(0.878, 0.478, 0.063)]
## Text on amber. The letters make its darker folds themselves.
const INK := Color(0.243, 0.149, 0.027)
## The title of a page, and where that is too high for the screen.
const TITLE := 66
const TITLE_SMALL := 36
## How far from the left edge every page starts, where there is the room.
const ASIDE := 92.0
## How far down the name is on every page, where there is the room.
const DOWN := 64.0
## What stays free beside and over and under a page together.
const SPARE := 24.0
## How far from the left edge of a strip with more than a word on it that starts.
const BESIDE := 22
## Seconds a strip takes to come out when a page opens, how much later each one starts than the one
## over it, and the latest that any does.
const COMES := 0.2
const NEXT := 0.018
const LATEST := 0.2
## Half the width of the soft edge that keeps slanted lines smooth.
const SOFT := 0.55


## A flat piece with any corners, as long as it has no dents. `rims` has for each edge, which begins at
## the corner of the same number, the color it goes over into, or null if the piece beside it does
## that. Without it all of them just end.
static func face(on: RID, points: PackedVector2Array, color: Color, rims := []) -> void:
	var count := points.size()
	var middle := Vector2.ZERO
	for point in points:
		middle += point / count
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	for i in count:
		var side := (points[i] - points[i - 1]).normalized().orthogonal()
		var out := (side + (points[(i + 1) % count] - points[i]).normalized().orthogonal()).normalized()
		out *= SOFT / maxf(out.dot(side), 0.3)
		if out.dot(points[i] - middle) < 0.0:
			out = -out
		near.append(points[i] - out)
		far.append(points[i] + out)
	var corners := near.duplicate()
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	var order := PackedInt32Array()
	for i in count:
		if i > 1:
			order.append_array([0, i - 1, i])
		var beside: Variant = rims[i] if rims else Color(color, 0.0)
		if beside == null:
			continue
		var next := (i + 1) % count
		var from := corners.size()
		corners.append_array([near[i], far[i], far[next], near[next]])
		colors.append_array([color, beside, beside, color])
		order.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
	RenderingServer.canvas_item_add_triangle_array(on, order, corners, colors)


## The corners of a strip that leans and just fits in there, from its lower left one on.
static func leaning(rect: Rect2) -> PackedVector2Array:
	var lean := rect.size.y * LEAN
	return PackedVector2Array([Vector2(rect.position.x, rect.end.y), Vector2(rect.position.x + lean, rect.position.y), Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x - lean, rect.end.y)])


## A dark strip with its bright edge on the left.
static func strip(on: RID, rect: Rect2, color: Color, edge: Color, dark_edge: Color) -> void:
	face(on, leaning(rect), color)
	var lean := rect.size.y * LEAN
	var thick := clampf(rect.size.y * 0.16, 4.0, 7.5)
	face(on, leaning(Rect2(rect.position, Vector2(thick + lean, rect.size.y))), edge)
	if dark_edge.a > 0.0:
		face(on, leaning(Rect2(rect.position + Vector2(thick, 0.0), Vector2(thick * 0.66 + lean, rect.size.y))), dark_edge)


## A strip with its edges folded down, lit from the upper left.
static func plate(on: RID, rect: Rect2, color: Color, fold := 5.0) -> void:
	var outer := leaning(rect)
	var aside := fold * sqrt(1.0 + LEAN * LEAN)
	# The same lines, moved in by the fold.
	var low := Vector2(fold * LEAN, -fold)
	var high := Vector2(-fold * LEAN, fold)
	var in_by := Vector2(aside, 0.0)
	var inner := PackedVector2Array([outer[0] + low + in_by, outer[1] + high + in_by, outer[2] + high - in_by, outer[3] + low - in_by])
	var tones: Array[Color] = [color.lightened(0.36), color.lightened(0.5), color.darkened(0.36), color.darkened(0.5)]
	for i in 4:
		var next := (i + 1) % 4
		face(on, PackedVector2Array([outer[i], outer[next], inner[next], inner[i]]), tones[i])
	RenderingServer.canvas_item_add_polygon(on, inner, [color])


## Something larger in front of a page, with an amber edge on its left.
static func sheet(on: RID, rect: Rect2) -> void:
	face(on, leaning(rect), Color(0.063, 0.082, 0.153, 0.97))
	var lean := rect.size.y * LEAN
	face(on, leaning(Rect2(rect.position, Vector2(8.0 + lean, rect.size.y))), AMBER[1])
	face(on, leaning(Rect2(rect.position + Vector2(8.0, 0.0), Vector2(5.0 + lean, rect.size.y))), AMBER[2])


## The three arrowheads behind what is picked, of which so much is out.
static func heads(on: RID, at: Vector2, high: float, out: float) -> void:
	var up := Vector2(high * LEAN, -high)
	for i in 3:
		var share := clampf(out * 3.0 - i, 0.0, 1.0)
		if share <= 0.0:
			return
		var low := at + Vector2(10.0 + i * 25.0 * out, 0.0)
		var tip := low + up * 0.5 + Vector2(18.0 * share, 0.0)
		face(on, PackedVector2Array([low + up * 0.5, low + up, tip]), Color(AMBER[i], share))
		face(on, PackedVector2Array([low, low + up * 0.5, tip]), Color(AMBER[i].darkened(0.25), share))


## Points to the left or the right.
static func arrow(on: RID, middle: Vector2, by: int, high: float, color: Color) -> void:
	face(on, PackedVector2Array([middle + Vector2(by * high * 0.42, 0.0), middle + Vector2(-by * high * 0.42, -high * 0.5), middle + Vector2(-by * high * 0.42, high * 0.5)]), color)


## A button with something of its own on it, which only gets brighter.
static func dress(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StripBox.new()
		box.is_calm = true
		box.out = 0.0 if state == "normal" else 1.0
		button.add_theme_stylebox_override(state, box)
	button.gui_input.connect(MenuKit.pick_by_mouse.bind(button))


## A field to type in, which is a strip like the others.
static func field(line: LineEdit) -> void:
	for state in ["normal", "focus", "read_only"]:
		var box := StripBox.new()
		box.is_calm = true
		box.out = 1.0 if state == "focus" else 0.0
		box.content_margin_left = BESIDE
		box.content_margin_right = BESIDE
		line.add_theme_stylebox_override(state, box)


## Turns a label into a page's title.
static func title(label: Label, large := TITLE) -> void:
	label.add_theme_font_override("font", CUT)
	label.add_theme_font_size_override("font_size", large)
	label.add_theme_constant_override("outline_size", 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## Puts a page on the left, so far down at most, and in the middle of a screen it only just fits on. One
## that is too big for it gets smaller. Returns where it ends on the right.
## `low` stays free under it, for what is always at the bottom of the screen.
static func put(box: MarginContainer, page: Control, down := DOWN, low := 0.0) -> float:
	var all := box.get_viewport_rect().size - Vector2(0.0, low)
	var needs := page.get_combined_minimum_size()
	var small := minf(minf((all.x - SPARE) / needs.x, (all.y - SPARE) / needs.y), 1.0)
	var room := all / small
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.scale = Vector2.ONE * small
	box.size = room
	box.position = Vector2.ZERO
	var aside := clampf((room.x - needs.x) * 0.5, 0.0, ASIDE)
	box.add_theme_constant_override("margin_left", roundi(aside))
	var free := room.y - needs.y
	box.add_theme_constant_override("margin_top", roundi(clampf(free - SPARE * 0.5, minf(free * 0.5, down), down)))
	return (aside + needs.x) * small


## Everything on a page comes out from the left, one after the other.
static func come_in(page: Node) -> void:
	var parts := page.find_children("*", "Control", true, false).filter(func(part: Node) -> bool: return part is StripButton or part is PickRow)
	for i in parts.size():
		parts[i].come(minf(i * NEXT, LATEST))
