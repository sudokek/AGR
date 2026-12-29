class_name PieceTile
extends Button
## A piece in the track editor's parts list: a small drawing and a name. Drag it
## onto the track, or click it to add it after the selected piece.

const GOLD := Color(1, 0.8, 0.1)

var kind := ""
var piece := {}


func _init(new_kind: String, new_piece: Dictionary) -> void:
	kind = new_kind
	piece = new_piece
	text = kind
	tooltip_text = "Drag onto the track, or click to add after the selected piece"
	dress(self, 62.0)


## Gives a button the look of a tile, with room for a drawing above its name.
static func dress(button: Button, height: float) -> void:
	button.add_theme_font_size_override("font_size", 13)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": Color(1, 1, 1, 0.07), "hover": Color(1, 1, 1, 0.16), "pressed": Color(1, 0.8, 0.1, 0.25), "focus": Color(0, 0, 0, 0)}[state]
		box.set_corner_radius_all(6)
		box.content_margin_top = height - 24.0
		button.add_theme_stylebox_override(state, box)


func _draw() -> void:
	for line in _lines(Vector2(size.x / 2.0, 23)):
		if line.size() > 3:
			draw_polyline(line, GOLD, 4.0, true)
		else:
			for dot in line:
				draw_circle(dot, 1.5, Color(1, 1, 1, 0.7))


## The drawing, as lines of road. The short ones are dots, where there is no road.
func _lines(at: Vector2) -> Array[PackedVector2Array]:
	match kind:
		"Split":
			return [_line("Bulge left", at), _line("Bulge right", at)]
		"Upside down":
			return [_line("Flip", at), _line("Flip back", at)]
		"Wall ride":
			return [_line("Wall foot", at), _line("Wall top", at)]
		"Pipe":
			return [_line("Ring", at + Vector2(-21, 0)), _line("Ring", at + Vector2(21, 0)), PackedVector2Array([at + Vector2(-21, -12), at + Vector2(-7, -12), at + Vector2(7, -12), at + Vector2(21, -12)]), PackedVector2Array([at + Vector2(-21, 12), at + Vector2(-7, 12), at + Vector2(7, 12), at + Vector2(21, 12)])]
		"Big tunnel":
			return [_line("Hall", at + Vector2(-15, 2)), _line("Hall", at + Vector2(15, 2)), PackedVector2Array([at + Vector2(-15, -15), at + Vector2(-5, -15), at + Vector2(5, -15), at + Vector2(15, -15)])]
		"Open ground":
			var wavy := _line("Ground", at)
			return [wavy.slice(0, 7), wavy.slice(8, 10), wavy.slice(11, 13), wavy.slice(14, 16), wavy.slice(17)]
		"Corkscrew":
			return [_line("Corkscrew", at), _line("Corkscrew back", at)]
		"Barrel roll":
			return [_line("Barrel roll", at), _line("Barrel roll back", at)]
		"Shortcut":
			var short := _line("Straight", at + Vector2(6, 0))
			return [_line("Bulge left", at + Vector2(6, 0)), short.slice(0, 9), PackedVector2Array([short[11], short[13]]), short.slice(16)]
	var line := _line(kind, at)
	if piece.get("type", "") == "jump":
		return [line.slice(0, 8), PackedVector2Array([line[9], line[11], line[13]]), PackedVector2Array([line[15]]), line.slice(17)]
	return [line]


static func _line(name: String, at: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		var p := Vector2(0, 20 - 40 * t)
		match name:
			"Left", "Right":
				p = Vector2(16 - 28 * cos(t * PI / 2), 18 - 34 * sin(t * PI / 2)) * Vector2(1 if name == "Right" else -1, 1)
			"Wall foot", "Wall top":
				var over := smoothstep(0.1, 0.4, t) * (1.0 - smoothstep(0.6, 0.9, t))
				p.x = -10.0 if name == "Wall foot" else lerpf(10.0, -14.0, over)
				p.y -= over * (0.0 if name == "Wall foot" else 6.0)
			"180 left", "180 right":
				var round := PI * clampf((t - 0.2) / 0.8, 0.0, 1.0)
				p = Vector2(15 * cos(round), 20 - 80 * minf(t, 0.2) - 23 * sin(round)) * Vector2(1 if name == "180 left" else -1, 1)
			"Bulge left", "Bulge right":
				p.x = 15.0 * sin(t * PI) ** 2 * (1 if name == "Bulge right" else -1)
			"Hill":
				p = Vector2(-24 + 48 * t, 10 - 24 * sin(t * PI) ** 2)
			"Loop":
				var turn := TAU * clampf((t - 0.2) / 0.6, 0.0, 1.0)
				p = Vector2(-24 + 48 * t + 15 * sin(turn), 2 + 15 * cos(turn))
			"Flip", "Flip back":
				var over := smoothstep(0.08, 0.36, t) - smoothstep(0.64, 0.92, t)
				p = Vector2(-30 + 60 * t, 1 + 9 * cos(PI * over) * (1 if name == "Flip" else -1))
			"Ring":
				p = Vector2(7 * cos(TAU * t), 14 * sin(TAU * t))
			"Hall":
				p = Vector2(-15 * cos(PI * t), 14 - 32 * sin(PI * t) ** 0.6)
			"Waves":
				p = Vector2(-30 + 60 * t, 6 - 13 * sin(t * PI * 4.0) ** 2)
			"Ground":
				p = Vector2(-28 + 56 * t, 3 * sin(t * TAU * 2.0))
			"Drop":
				p = Vector2(-26 + 52 * smoothstep(0.0, 0.45, t) * 0.5 + 26 * smoothstep(0.55, 1.0, t), -17 + 34 * smoothstep(0.25, 0.75, t))
			"Stairs":
				var step := minf(floorf(t * 4.0), 3.0)
				p = Vector2(-28 + 56 * (step + smoothstep(0.0, 0.6, t * 4.0 - step)) / 4.0, -15 + 10 * (step + smoothstep(0.6, 1.0, t * 4.0 - step) * float(step < 3.0)))
			"Corkscrew", "Corkscrew back":
				p = Vector2(-28 + 56 * t, 1 + 11 * cos(TAU * t) * (1 if name == "Corkscrew" else -1))
			"Barrel roll", "Barrel roll back":
				p = Vector2(-28 + 56 * t, 1 + 13 * cos(TAU * smoothstep(0.28, 0.72, t)) * (1 if name == "Barrel roll" else -1))
			"Small jump", "Medium jump", "Large jump", "Massive jump":
				var big: float = {"Small jump": 0.45, "Medium jump": 0.65, "Large jump": 0.85, "Massive jump": 1.1}[name]
				p = Vector2((-30 + 60 * t) * (0.55 + big * 0.5), 14 - 26 * big * sin(t * PI) ** 1.3)
		points.append(at + p * 0.85)
	return points


func _get_drag_data(_at: Vector2) -> Variant:
	var holder := Control.new()
	for line in _lines(Vector2.ZERO):
		var carried := Line2D.new()
		carried.points = line
		carried.width = 6
		carried.default_color = Color(0.4, 1, 0.5)
		holder.add_child(carried)
	set_drag_preview(holder)
	return {"piece": piece}
