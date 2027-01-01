class_name ShipPaint
## The colors a player can give a ship, and the material that puts them on.

const SHADER := preload("res://shaders/ship_paint.gdshader")
## A ship keeps its own color where the player hasn't picked one.
const OWN := ""
const COLORS := {
	OWN: ["Standard", Color.WHITE],
	"white": ["White", Color("f2f4f7")], "silver": ["Silver", Color("b4bcc8")], "gray": ["Gray", Color("6b7280")], "black": ["Black", Color("26272d")],
	"red": ["Red", Color("d42a2a")], "crimson": ["Crimson", Color("8f1230")], "orange": ["Orange", Color("f0701a")], "amber": ["Amber", Color("ffa81c")],
	"yellow": ["Yellow", Color("ffe23d")], "lime": ["Lime", Color("aeea35")], "green": ["Green", Color("2fa84f")], "forest": ["Forest", Color("1f5c38")],
	"teal": ["Teal", Color("14a89a")], "cyan": ["Cyan", Color("35d0f0")], "sky": ["Sky", Color("5aa9ff")], "blue": ["Blue", Color("2456d8")],
	"navy": ["Navy", Color("1d2f6b")], "indigo": ["Indigo", Color("4a35b8")], "purple": ["Purple", Color("7d35c9")], "violet": ["Violet", Color("b05cf0")],
	"magenta": ["Magenta", Color("e0329a")], "pink": ["Pink", Color("ff8fb8")], "brown": ["Brown", Color("7a4a2a")], "sand": ["Sand", Color("d9c08c")],
}
## Fire only adds light, so dark colors would not show.
const FLAMES := {
	OWN: ["Standard", Color.WHITE],
	"blue": ["Blue", Color(0.25, 0.5, 1.0)], "ice": ["Ice", Color(0.55, 0.85, 1.0)], "cyan": ["Cyan", Color(0.15, 0.9, 1.0)], "teal": ["Teal", Color(0.1, 1.0, 0.7)],
	"green": ["Green", Color(0.2, 1.0, 0.25)], "lime": ["Lime", Color(0.65, 1.0, 0.15)], "yellow": ["Yellow", Color(1.0, 0.85, 0.2)], "orange": ["Orange", Color(1.0, 0.5, 0.12)],
	"red": ["Red", Color(1.0, 0.18, 0.1)], "pink": ["Pink", Color(1.0, 0.4, 0.65)], "magenta": ["Magenta", Color(1.0, 0.2, 0.85)], "purple": ["Purple", Color(0.6, 0.25, 1.0)],
	"white": ["White", Color(0.9, 0.9, 0.95)],
}
## What can be colored, each with its choices.
const SLOTS := {"main": COLORS, "accent": COLORS, "glass": COLORS, "flame": FLAMES}
const FLAME := Color(0.3, 0.75, 1.0)
## What the painted places feel like: [name, how rough, how metallic]. Standard is what each ship
## comes with.
const FINISHES := {OWN: ["Standard", 0.55, 0.1], "matte": ["Matte", 0.95, 0.0], "gloss": ["Gloss", 0.16, 0.05], "metal": ["Metal", 0.34, 0.85]}
## What a player can paint by hand: all of it, and each part of a ship that is built from parts. What
## is painted by hand lies in `coats` of a ship, as {part: {main, accent, glass, finish}}, over the
## colors of the whole ship. Any color goes there, as "#" and its number.
const WHOLE := "ship"
const PARTS: Array[String] = ["nose", "cockpit", "engine", "mount", "body", "wings", "extra"]
## Our own models have a row for each part in their paint if the parts differ. The fifth is the
## middle of it, where everything lies that doesn't say, such as the hover gear under the body.
const ROWS := 9
## How far apart the parts of a bought ship lie on its picture, in pictures. Our own ships have
## theirs in the rows.
const APART := 4.0
const BY_HAND: Array[String] = ["main", "accent", "glass"]

## Our own models have eight tones side by side in their paint: body, shade,
## dark, accent, glass, glow, metal and light.
const PARTS_PAINT := ["9aa3b5", "6d7588", "23242a", "ff8a1f", "35d0f0", "ffd27a", "7d828c", "ffffff"]
## How brightly each of them shines by itself.
const SHINE := [0.0, 0.0, 0.0, 0.0, 0.12, 1.0, 0.0, 0.9]
const BODY := 0
const SHADE := 1
const ACCENT := 3
const GLASS := 4
const GLOW := 5


## The picked color, or `own` if there is none.
static func color(picked: Dictionary, slot: String, own: Color) -> Color:
	var id: String = picked.get("coats", {}).get(WHOLE, {}).get(slot, picked.get(slot, OWN))
	if id.begins_with("#"):
		return Color(id)
	return own if id == OWN or not SLOTS[slot].has(id) else SLOTS[slot][id][1]


## What was painted by hand, with nothing in it that makes no sense.
static func clean_coats(from: Variant, ready_made: bool) -> Dictionary:
	var kept := {}
	if not from is Dictionary:
		return kept
	for part: String in [WHOLE] + (ShipRows.PARTS if ready_made else PARTS):
		if not from.get(part) is Dictionary:
			continue
		var coat := {}
		for slot in BY_HAND:
			var id := str(from[part].get(slot, ""))
			if id.length() == 7 and id.begins_with("#") and id.is_valid_html_color():
				coat[slot] = id.to_lower()
		if from[part].get("finish") is String and FINISHES.has(from[part].finish) and from[part].finish != OWN:
			coat.finish = from[part].finish
		if coat:
			kept[part] = coat
	return kept


## Whether its parts have to be told apart: they differ from each other, or there is a logo, which
## only goes on its own part.
static func is_by_part(choice: Dictionary) -> bool:
	if choice.get("logos"):
		return true
	return choice.get("coats", {}).keys().any(func(part: String) -> bool: return part != WHOLE)


## The ship's colors as one part of it has them.
static func on_part(choice: Dictionary, part: String) -> Dictionary:
	var coats: Dictionary = choice.get("coats", {})
	if not is_by_part(choice):
		return choice
	return choice.merged({"coats": {WHOLE: coats.get(WHOLE, {}).merged(coats.get(part, {}) if part != WHOLE else {}, true)}}, true)


## A can paints the whole ship. What was mixed by hand for all of it goes, single parts keep theirs.
static func under_can(choice: Dictionary, slot: String) -> Dictionary:
	var coats: Dictionary = choice.get("coats", {})
	if not coats.get(WHOLE, {}).has(slot):
		return choice
	coats = coats.duplicate(true)
	coats[WHOLE].erase(slot)
	if coats[WHOLE].is_empty():
		coats.erase(WHOLE)
	return choice.merged({"coats": coats}, true)


static func finish_of(choice: Dictionary, part := WHOLE) -> String:
	return on_part(choice, part).get("coats", {}).get(WHOLE, {}).get("finish", OWN)


static func row_of(part: String) -> float:
	return (PARTS.find(part) + 0.5) / ROWS


## The main color of a ship as ShipBuild describes it, light enough to be seen as a dot.
static func main_of(choice: Dictionary) -> Color:
	var own := Color(PARTS_PAINT[BODY])
	if Fleet.has(choice.get("ship", "")):
		var ship: Dictionary = Fleet.all()[choice.ship]
		own = Color(ship.paint[BODY] if ship.has("paint") else ship.to[0])
	var shown := color(on_part(choice, "body"), "main", own)
	return shown.lightened(0.35) if shown.get_luminance() < 0.12 else shown


## For our own models: their eight tones with the player's colors put in.
static func from_tones(tones: Array, picked: Dictionary) -> ShaderMaterial:
	var by_part := is_by_part(picked)
	var paint := Image.create(tones.size(), ROWS if by_part else 1, false, Image.FORMAT_RGB8)
	var glow := Image.create(tones.size(), ROWS if by_part else 1, false, Image.FORMAT_RGB8)
	for row in paint.get_height():
		var colors := _toned(tones, on_part(picked, PARTS[mini(row, PARTS.size() - 1)]) if by_part else picked)
		for i in colors.size():
			paint.set_pixel(i, row, colors[i])
			glow.set_pixel(i, row, colors[i] * SHINE[i])
	var material := _material(ImageTexture.create_from_image(paint), ImageTexture.create_from_image(glow))
	material.set_shader_parameter("roughness", 0.55)
	material.set_shader_parameter("metallic", 0.1)
	_finish(material, picked, Vector2(0.55, 0.1))
	return material


static func _toned(tones: Array, picked: Dictionary) -> Array:
	var colors := tones.map(func(tone: String) -> Color: return Color(tone))
	var body: Color = color(picked, "main", colors[BODY])
	if body != colors[BODY]:
		colors[BODY] = body
		# A shade that isn't darker is a second color, and stays.
		if Color(tones[SHADE]).v < Color(tones[BODY]).v:
			colors[SHADE] = body.darkened(0.36)
	colors[ACCENT] = color(picked, "accent", colors[ACCENT])
	colors[GLASS] = color(picked, "glass", colors[GLASS])
	colors[GLOW] = color(picked, "flame", colors[GLOW])
	return colors


## Gives the painted places their finish, if any has another than it came with.
static func _finish(material: ShaderMaterial, picked: Dictionary, own: Vector2) -> void:
	var all := PackedVector2Array()
	for row in ROWS:
		var id := finish_of(picked, PARTS[mini(row, PARTS.size() - 1)])
		all.append(own if id == OWN else Vector2(FINISHES[id][1], FINISHES[id][2]))
	if all.count(own) < ROWS:
		material.set_shader_parameter("finished", true)
		material.set_shader_parameter("finishes", all)


## For a bought model: its pictures (its colors, then what glows), with its main
## and accent color and its glass swapped. `own` is what Fleet says about the ship.
static func from_picture(pictures: Array, own: Dictionary, picked: Dictionary) -> ShaderMaterial:
	var material := _material(pictures[0], pictures[1])
	material.set_shader_parameter("swap", true)
	for i in 3:
		var slot: String = ["main", "accent", "glass"][i]
		material.set_shader_parameter(slot + "_from", Color(own.from[i]))
		material.set_shader_parameter(slot + "_to", color(picked, slot, Color(own.to[i])))
		if is_by_part(picked):
			var rows := PackedColorArray()
			for row in ROWS:
				rows.append(color(on_part(picked, PARTS[mini(row, PARTS.size() - 1)]), slot, Color(own.to[i])))
			material.set_shader_parameter(slot + "_rows", rows)
	material.set_shader_parameter("by_row", is_by_part(picked))
	# What the hover gear is painted with, as the picture has no place for it.
	var on_gear := on_part(picked, "body")
	var tones := PackedColorArray(PARTS_PAINT.map(func(tone: String) -> Color: return Color(tone)))
	tones[BODY] = color(on_gear, "main", Color(own.to[0]))
	tones[SHADE] = tones[BODY].darkened(0.36)
	tones[ACCENT] = color(on_gear, "accent", Color(own.to[1]))
	tones[GLASS] = color(on_gear, "glass", Color(own.to[2]))
	tones[GLOW] = color(picked, "flame", Color(own.flame))
	material.set_shader_parameter("tones", tones)
	material.set_shader_parameter("tones_shine", PackedFloat32Array(SHINE))
	_finish(material, picked, Vector2(0.6, 0.0))
	return material


static func _material(paint: Texture2D, glow: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("paint", paint)
	material.set_shader_parameter("glow", glow)
	return material
