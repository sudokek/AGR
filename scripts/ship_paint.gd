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
	var id: String = picked.get(slot, OWN)
	return own if id == OWN or not SLOTS[slot].has(id) else SLOTS[slot][id][1]


## The main color of a ship as ShipBuild describes it, light enough to be seen as a dot.
static func main_of(choice: Dictionary) -> Color:
	var own := Color(PARTS_PAINT[BODY])
	if Fleet.has(choice.get("ship", "")):
		var ship: Dictionary = Fleet.all()[choice.ship]
		own = Color(ship.paint[BODY] if ship.has("paint") else ship.to[0])
	var shown := color(choice, "main", own)
	return shown.lightened(0.35) if shown.get_luminance() < 0.12 else shown


## For our own models: their eight tones with the player's colors put in.
static func from_tones(tones: Array, picked: Dictionary) -> ShaderMaterial:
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
	var paint := Image.create(colors.size(), 1, false, Image.FORMAT_RGB8)
	var glow := Image.create(colors.size(), 1, false, Image.FORMAT_RGB8)
	for i in colors.size():
		paint.set_pixel(i, 0, colors[i])
		glow.set_pixel(i, 0, colors[i] * SHINE[i])
	var material := _material(ImageTexture.create_from_image(paint), ImageTexture.create_from_image(glow))
	material.set_shader_parameter("roughness", 0.55)
	material.set_shader_parameter("metallic", 0.1)
	return material


## For a bought model: its pictures (its colors, then what glows), with its main
## and accent color and its glass swapped. `own` is what Fleet says about the ship.
static func from_picture(pictures: Array, own: Dictionary, picked: Dictionary) -> ShaderMaterial:
	var material := _material(pictures[0], pictures[1])
	material.set_shader_parameter("swap", true)
	for i in 3:
		var slot: String = ["main", "accent", "glass"][i]
		material.set_shader_parameter(slot + "_from", Color(own.from[i]))
		material.set_shader_parameter(slot + "_to", color(picked, slot, Color(own.to[i])))
	# What the hover gear is painted with, as the picture has no place for it.
	var tones := PackedColorArray(PARTS_PAINT.map(func(tone: String) -> Color: return Color(tone)))
	tones[BODY] = color(picked, "main", Color(own.to[0]))
	tones[SHADE] = tones[BODY].darkened(0.36)
	tones[ACCENT] = color(picked, "accent", Color(own.to[1]))
	tones[GLASS] = color(picked, "glass", Color(own.to[2]))
	tones[GLOW] = color(picked, "flame", Color(own.flame))
	material.set_shader_parameter("tones", tones)
	material.set_shader_parameter("tones_shine", PackedFloat32Array(SHINE))
	return material


static func _material(paint: Texture2D, glow: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("paint", paint)
	material.set_shader_parameter("glow", glow)
	return material
