extends SceneTree
## Paints the inside of Full Circle's ring as one long picture: its land, water, towns, woods and
## road, as RingArch shows them in the sky of the planet's maps and round its globe. Run it again
## when the ring looks different, from the project's folder. It needs no window:
##     godot --headless --path . --script tools/ring_picture.gd

const FILE := "res://assets/planets/ring_strip.webp"
const SIZE := Vector2i(6144, 416)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# Loaded here, as its scripts need the game to be up.
	var painter: GDScript = GDScript.new()
	painter.source_code = PAINTER
	painter.reload()
	var ring: Node3D = painter.new()
	root.add_child(ring)
	ring.build(load("res://scripts/track_layout.gd").load_file("res://tracks/game/full_circle.json"))
	var made: Image = ring.paint(SIZE)
	made.save_webp(FILE, true, 0.9)
	ring.free()
	quit()


## The ring as it is, but what stands on it is only noted.
const PAINTER := '''extends RingWorld

var stands: Array[Array] = []


func _plant() -> void:
	for what: String in _many:
		for chunk: int in _many[what]:
			var list: Array = _many[what][chunk]
			for i in list[0].size():
				stands.append([what, list[0][i], list[1][i]])
	_many.clear()


func paint(size: Vector2i) -> Image:
	var made := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var metre := Vector2(size.x / round_it, size.y / (land_half * 2.0))
	var square := SQUARE
	for px in size.x:
		for py in size.y:
			var spot := Vector2((px + 0.5) / metre.x, (py + 0.5) / metre.y - land_half)
			var high := land.land_at(spot.x, spot.y)
			var slope := Vector2(land.land_at(spot.x + 16.0, spot.y) - high, land.land_at(spot.x, minf(spot.y + 16.0, land_half)) - high) / 16.0
			# In one color for each square, as the land has it.
			var middle := Vector2((floorf(spot.x / square) + 0.35) * square, (floorf((spot.y + land_half) / square) + 0.35) * square - land_half)
			var color: Color = RingLand.WATER if high < SEA else land._color(middle, high, slope.length())
			if high >= SEA:
				color = color * clampf(0.92 - slope.x * 0.3 + slope.y * 0.24, 0.55, 1.2)
			made.set_pixel(px, py, Color(color, 1.0))
	for one: Array in stands:
		var on := flat(one[1].origin)
		var wide: Vector3 = one[1].basis.get_scale()
		var color := Color(one[2]).linear_to_srgb()
		var half := Vector2(4.0, 4.0)
		match one[0]:
			"block":
				half = Vector2(wide.x, wide.z) * 0.5
				if half.x < 8.0:
					half = Vector2.ONE * 8.0
				# Lit windows here and there.
				color = Color("ffe0a0") if randf() < 0.3 else color.darkened(0.15)
			"round_tree", "tall_tree", "kenney_oak", "cone_tree", "kenney_pine", "palm":
				half = Vector2.ONE * 7.0
				color = Color("2f7a3e") * Color(minf(color.r, 2.0), color.g, minf(color.b, 1.0))
			"giant_tree":
				half = Vector2.ONE * 30.0
				color = Color("3a8a44")
			"puff", "ziggurat", "dome":
				if one[0] == "puff":
					continue
				half = Vector2.ONE * 45.0
				color = Color("b4ab8c")
			_:
				continue
		if on.y < -30.0:
			continue
		_dab(made, metre, Vector2(on.x, on.z), half, color)
	# The road last, wider than it is, with its light.
	var steps := int(layout.length / 4.0)
	for i in steps:
		var spot := flat(layout.point(layout.length * i / steps, 0.0, 0.0))
		if spot.y < -30.0 or _no_road(layout.length * i / steps):
			continue
		_dab(made, metre, Vector2(spot.x, spot.z), Vector2.ONE * 17.0, Color("d8fbff"))
	return made


func _dab(made: Image, metre: Vector2, at: Vector2, half: Vector2, color: Color) -> void:
	color.a = 1.0
	var from := Vector2i(roundi((at.x - half.x) * metre.x), roundi((at.y + land_half - half.y) * metre.y))
	var to := Vector2i(maxi(roundi((at.x + half.x) * metre.x), from.x + 1), maxi(roundi((at.y + land_half + half.y) * metre.y), from.y + 1))
	for x in range(from.x, to.x):
		for y in range(maxi(from.y, 0), mini(to.y, made.get_height())):
			made.set_pixel(posmod(x, made.get_width()), y, color)
'''
