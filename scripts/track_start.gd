class_name TrackStart
extends ColorRect
## The track editor's first screen: draw a track, build it piece by piece, start
## from a shape, or have one made up. Editor only.

signal draw_picked
signal build_picked
signal shape_picked(line: PackedVector2Array)
signal surprise_picked
signal closed

var _back := Button.new()


func _ready() -> void:
	color = Color(0.02, 0.02, 0.05, 0.6)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.1, 0.1, 0.15, 0.97)
	look.set_corner_radius_all(12)
	look.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", look)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	_label(box, "Make a track", 34)
	_label(box, "Pick any way to start. Everything can be changed afterwards.", 16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_big(row, "Draw it", "Scribble a loop with the mouse\nand it turns into a track", draw_picked.emit)
	_big(row, "Build it", "Lay the road piece by piece.\nThe game can finish the lap", build_picked.emit)
	_big(row, "Surprise me", "Get a whole new track,\ndifferent every time", surprise_picked.emit)
	_label(box, "Or start from a shape", 16)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var shapes := TrackSketch.shapes()
	for id: String in shapes:
		var tile := Button.new()
		tile.text = id
		PieceTile.dress(tile, 118.0)
		tile.custom_minimum_size.x = 118.0
		tile.draw.connect(_draw_shape.bind(tile, shapes[id]))
		tile.pressed.connect(shape_picked.emit.bind(shapes[id]))
		row.add_child(tile)
	_back.custom_minimum_size.y = 40
	_back.pressed.connect(closed.emit)
	box.add_child(_back)


## Shows itself. `current` is the name of the track that can be carried on with,
## if there is one.
func open(current: String) -> void:
	_back.text = "Carry on with \"%s\"" % current
	_back.visible = current != ""
	visible = true


func _label(parent: Control, text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)


func _big(parent: Control, title: String, about: String, action: Callable) -> void:
	var button := Button.new()
	button.text = "%s\n%s" % [title.to_upper(), about]
	button.custom_minimum_size.y = 104
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)


func _draw_shape(tile: Button, line: PackedVector2Array) -> void:
	var box := Rect2(line[0], Vector2.ZERO)
	for p in line:
		box = box.expand(p)
	var points := PackedVector2Array()
	for p in line:
		points.append(Vector2(tile.size.x / 2.0, 50.0) + (p - box.get_center()) * 78.0 / maxf(box.size.x, box.size.y))
	points.append(points[0])
	tile.draw_polyline(points, PieceTile.GOLD, 4.0, true)
