class_name GarageKit
## What the garage's pieces have in common on top of PlaceKit: their paint, lamps, frames for
## what is picked, and how all of that follows the graphics settings.

const GOLD := Color("ffcf5a")
const RUST := Color("7a5238")
const STEEL := Color("4a5160")
const DARK := Color("23262e")
const DEEP := Color("15171c")
const PANEL := Color("39404d")
const IRON := Color("33373f")
const AMBER := Color("d8a030")
const LIGHT := Color("dfe8f5")
const WARM := Color("fff0da")
## A face in the color of whoever the place belongs to, see tint(). What the face is painted
## with then only makes it darker: Color.WHITE is that color itself.
const YOURS := Vector2(0.8, 0.45)
const SHADER := preload("res://shaders/garage_paint.gdshader")
const FLOOR := preload("res://shaders/garage_floor.gdshader")
const SHADOWED := "garage_shadowed"

static var _paint: ShaderMaterial


## The material everything of the garage is painted with.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	return _paint


## Gives the place its owner's color: everything painted YOURS or PlaceKit.tinted() changes.
static func tint(color: Color) -> void:
	paint().set_shader_parameter("tint", color)
	RoomLight.tinted()


## The color a ship gives its place.
static func color_of(ship: Dictionary) -> Color:
	if GarageShip.is_ready_made(ship):
		var own: Dictionary = Fleet.all()[ship.ship]
		var color := ShipPaint.color(ship, "accent", Color(own.paint[ShipPaint.ACCENT] if own.has("paint") else own.to[1]))
		return color if color.s > 0.25 and color.v > 0.3 else Color(ShipPaint.PARTS_PAINT[ShipPaint.ACCENT])
	return ShipPaint.color(ship, "accent", Color(ShipPaint.PARTS_PAINT[ShipPaint.ACCENT]))


static func put(kit: PlaceKit, parent: Node3D, shadow := true) -> MeshInstance3D:
	return kit.put(parent, paint(), shadow)


## A lamp at `at` that shines on `aim`. `wide` is half its angle (degrees) and `haze` how much of
## its beam can be seen in the air.
static func lamp(parent: Node3D, at: Vector3, aim: Vector3, color: Color, energy: float, reach: float, wide: float, shadow := false, haze := 0.0) -> SpotLight3D:
	var made := SpotLight3D.new()
	made.light_color = color
	made.light_energy = energy
	made.spot_range = reach
	made.spot_angle = wide
	made.spot_attenuation = 0.8
	made.spot_angle_attenuation = 1.2
	made.light_volumetric_fog_energy = haze
	made.position = at
	made.basis = Basis.looking_at(aim - at, Vector3.UP if absf((aim - at).normalized().y) < 0.98 else Vector3.FORWARD)
	parent.add_child(made)
	if shadow:
		made.add_to_group(SHADOWED)
		made.shadow_enabled = Settings.of("shadows") > 0
		made.shadow_blur = 1.5
	return made


static func bulb(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var made := OmniLight3D.new()
	made.light_color = color
	made.light_energy = energy
	made.omni_range = reach
	made.light_volumetric_fog_energy = 0.3
	made.position = at
	parent.add_child(made)
	return made


## Sets a place's air and lamps to what the player picked in the graphics settings. Call it at
## the start and whenever Settings changed.
static func follow(place: Node, air: Environment) -> void:
	air.glow_enabled = Settings.of("glow")
	air.fog_enabled = Settings.of("fog")
	air.ssao_enabled = Settings.of("occlusion")
	air.ssil_enabled = Settings.of("bounce") == "ultra"
	air.ssr_enabled = Settings.of("reflections")
	air.volumetric_fog_enabled = Settings.of("shafts")
	for key: String in ["adjustment_enabled", "adjustment_brightness", "adjustment_saturation", "adjustment_contrast"]:
		air.set(key, Settings.world.get(key))
	if place.is_inside_tree():
		for lamp: Light3D in place.get_tree().get_nodes_in_group(SHADOWED):
			lamp.shadow_enabled = Settings.of("shadows") > 0


# --- Shapes ---

## A glowing line round a circle.
static func ring(kit: PlaceKit, radius: float, high: float, color: Color, look: Vector2) -> void:
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		kit.bar(Vector3(cos(a) * radius, high, sin(a) * radius), Vector3(cos(b) * radius, high, sin(b) * radius), 0.09, color, look)


## A bright frame for GarageLook.add_thing(), `at` its middle, standing upright and seen from +z.
static func frame(parent: Node3D, at: Vector3, size: Vector2, thick := 0.03) -> MeshInstance3D:
	var kit := PlaceKit.new()
	var h := size * 0.5
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(0, side * h.y, 0), Vector3(size.x + thick, thick, thick), GOLD, PlaceKit.glow(1.9))
		kit.box(at + Vector3(side * h.x, 0, 0), Vector3(thick, size.y + thick, thick), GOLD, PlaceKit.glow(1.9))
	return put(kit, parent, false)


## The same lying down, around something that stands on a table, with a little light.
static func frame_round(parent: Node3D, size: Vector2) -> MeshInstance3D:
	var kit := PlaceKit.new()
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.03, side * size.y * 0.5), Vector3(size.x + 0.05, 0.06, 0.05), GOLD, PlaceKit.glow(2.2))
		kit.box(Vector3(side * size.x * 0.5, 0.03, 0), Vector3(0.05, 0.06, size.y + 0.05), GOLD, PlaceKit.glow(2.2))
	var made := put(kit, parent, false)
	bulb(made, Vector3(0, 0.9, 0.7), GOLD, 1.6, 1.8)
	return made


## Corner marks and the shape of a parking place on the floor.
static func corners(kit: PlaceKit, wide: float, long: float, color: Color, look: Vector2) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x * (wide * 0.5 - 0.375), 0.015, z * long * 0.5), Vector3(0.75, 0.025, 0.12), color, look)
			kit.box(Vector3(x * wide * 0.5, 0.015, z * (long * 0.5 - 0.375)), Vector3(0.12, 0.025, 0.85), color, look)


static func trophy(kit: PlaceKit, at: Vector3, high: float, metal := GOLD) -> void:
	var s := high
	kit.box(at + Vector3(0, -0.46 * s, 0), Vector3(0.42, 0.12, 0.42) * s, DARK, PlaceKit.SATIN)
	var shape: Array[Vector2] = [Vector2(0.16, -0.4) * s, Vector2(0.05, -0.3) * s, Vector2(0.05, -0.12) * s, Vector2(0.2, 0.0) * s, Vector2(0.27, 0.22) * s, Vector2(0.29, 0.44) * s, Vector2(0.24, 0.44) * s, Vector2(0.18, 0.1) * s, Vector2(0.0, 0.05 * s)]
	kit.turned(shape, at, 10, metal, Vector2(1.0, 0.95))
	for side: float in [-1.0, 1.0]:
		kit.bar(at + Vector3(side * 0.27, 0.32, 0) * s, at + Vector3(side * 0.42, 0.28, 0) * s, 0.04 * s, metal, PlaceKit.METAL)
		kit.bar(at + Vector3(side * 0.42, 0.28, 0) * s, at + Vector3(side * 0.36, 0.08, 0) * s, 0.04 * s, metal, PlaceKit.METAL)
		kit.bar(at + Vector3(side * 0.36, 0.08, 0) * s, at + Vector3(side * 0.22, 0.04, 0) * s, 0.04 * s, metal, PlaceKit.METAL)
