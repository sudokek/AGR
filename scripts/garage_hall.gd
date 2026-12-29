class_name GarageHall
extends Node3D
## The hall where all the teams stand, from the back wall to the big door, with the sky of the
## next race behind it. It is always the same hall: only the player's place in it moves, from a
## rented corner to the middle in front of the door. This node's own space is the player's place,
## with -z towards the door; everything in `_inside` is in hall meters, where the door is at z 0,
## the back wall at z LONG, and the lane runs along x 0.

const WIDE := 56.0
const LONG := 196.0
const HIGH := 44.0
const DOOR := Vector2(68.0, 34.0)
const SCREEN := Vector2(32.0, 18.0)
## How deep the block is that the big screen is one side of, and the pictures on its flanks.
const SCREEN_DEEP := 17.0
const FLANK := Vector2(15.4, 8.66)
const MASTS := Color("98a2b4")
## The big screen as something to click on, in the space of `screen`.
const SCREEN_BOX := AABB(Vector3(-16, -9, -1), Vector3(32, 18, 1.5))
## The player's places, by name. at: where in the hall. haze: how thick the air is, for the
## light in it and for the distance. sun: how strong it is, how far from the side it comes, and
## how much of it hangs in the air. from, till: which of the TEAMS places are there. screen:
## where the big screen hangs, and how big it is.
const LOOKS := {
	"corner": {"at": Vector3(25, 0, 160), "ambient": 0.42, "haze": Vector2(0.0065, 0.0011), "sun": Vector3(2.1, -0.32, 1.6), "far_team": 200.0, "crew": 9, "screen": Vector3(10, 26.5, 108), "screen_size": 0.8},
	"bay": {"at": Vector3(26, 0, 78), "ambient": 0.46, "haze": Vector2(0.0055, 0.0009), "sun": Vector3(1.9, -0.32, 1.3), "far_team": 130.0, "crew": 9, "screen": Vector3(-6, 29.4, 26), "screen_size": 0.74},
	"middle": {"at": Vector3(0, 0, 66), "ambient": 0.36, "haze": Vector2(0.0036, 0.0005), "sun": Vector3(1.15, -0.1, 0.55), "far_team": 120.0, "crew": 6, "screen": Vector3(0, 24.0, 12), "screen_size": 0.78},
}
const TEAMS: Array[Vector3] = [Vector3(-34, 0, 22), Vector3(35, 0, 22), Vector3(-34, 0, 60), Vector3(35, 0, 60), Vector3(-34, 0, 98), Vector3(35, 0, 98), Vector3(-34, 0, 136), Vector3(40, 0, 127), Vector3(-34, 0, 172)]
const CARRIERS: Array[Vector3] = [Vector3(-49, 0, 41), Vector3(-49, 0, 117), Vector3(49.5, 0, 41), Vector3(49.5, 0, 113)]
## The doorways in both long walls that people come and go by: how far down the hall (m),
## between the ribs and clear of the carriers' feet, and how wide and high they are.
const DOORS: Array[float] = [47.0, 72.5, 108.0]
const DOORWAY := Vector2(1.6, 2.5)
const FLOOR_COLOR := Color("50545c")
## What hangs in the sky of a world that has nothing of its own there.
const PLANET := {"swamp": "gas_giant", "sea": "small_moon", "canopy": "gas_giant", "peaks": "gas_giant", "volcano": "red_sun", "crystal": "gas_giant", "neon": "small_moon", "canyon": "Ochre", "rigs": "grey_moon", "asteroid": "Ochre"}
## The big things of each world that can be seen from the door, by their models.
const FAR_THINGS := {
	"swamp": ["great_mangrove", "mangrove", "drowned_tree", "stilt_hut"], "sea": ["sea_stack", "cliff_arch", "rig", "lighthouse", "sea_stack"],
	"canopy": ["world_tree", "fork_tree", "disc_tree", "balcony_tree"], "dunes": ["sand_spires", "wind_fin", "sunk_colossus", "moisture_tower"],
	"peaks": ["crag", "horn", "crag"], "volcano": ["crater_cone", "basalt_columns", "smoke_vent"], "rigs": ["mega_rig", "jackup_rig", "flare_tower"],
	"canyon": ["mesa", "butte", "hoodoo", "rock_arch"], "refinery": ["cooling_tower", "flare", "crane"], "icemoon": ["seracs", "ice_geyser"],
	"neon": ["needle", "twins", "arcology", "stack", "setback"], "crystal": ["great_crystal", "floating_rock"], "asteroid": ["vein_pillar"],
}
## Worlds without a file of big things borrow another's.
const ALIKE := {"city": "neon"}
## Seen from inside and from outside: only the sun outside shines on these when shadows are off.
const OUTSIDE := 3

static var _kept := {}
static var _lock := Mutex.new()

var how := {}
## The world outside, by its name in Scenery.LOOKS.
var world := "swamp"
var air := Environment.new()
var sun := DirectionalLight3D.new()
## Who is about. Whoever builds the player's place adds theirs, then calls people.finish().
var people := PlacePeople.new()
## The big screen, if there is one.
var screen: Node3D
## What this room changes about the spots to look at, by their names. See GarageLook.add_spot().
var spots := {}
## Where the career's other ships stand, or empty for GarageCareer's own places.
var parked: Array = []
var _look := {}
var _what := {}
var _inside := Node3D.new()
var _day: SpotLight3D
var _beams: Array[MeshInstance3D] = []
var _movers: Array[Dictionary] = []
var _cranes: Array[Node3D] = []
var _open := 0.0
## Where each team's crew stands, by the number of their place, in hall meters.
var _crews := {}
var _ships := {}
## Whether it takes a few frames to build itself instead of doing it all in one, and whether
## it is there.
var slowly := false
var built := false


## Makes the hall with the player's place in one of LOOKS. What may be said more:
##   world   the world outside, by its name in Scenery.LOOKS
##   planet  what it says over the door
##   teams   the racers with a place of their own, by their ids, the greatest first
##   screen  the picture on the big screen, or none for no screen
static func make(look: String, what := {}) -> GarageHall:
	var made := GarageHall.new()
	made.how = LOOKS[look]
	made._what = what
	var wanted: String = what.get("world", "swamp")
	made.world = wanted if Scenery.LOOKS.has(wanted) else "canyon"
	return made


## The world a map is in, for make(): the first of its sceneries.
static func world_of(path: String) -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.scenery[0] if data is Dictionary and data.get("scenery", []) else "canyon"


## Makes the big shapes ahead, on any thread.
static func make_ahead() -> void:
	for id: String in ["shell", "door", "platform", "liner"]:
		_shape(id)
	Scenery.models_in(["sky", ALIKE.get(Garage.WORLD, Garage.WORLD)])
	for i in CARRIERS.size():
		_shape("carrier %d" % i)
	for slot: String in ShipBuild.SLOTS:
		for id: String in ShipBuild.SLOTS[slot]:
			GarageShip.part("%s_%s" % [slot, id])


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = Scenery.LOOKS[world]
	add_child(_inside)
	_inside.position = -(how.at as Vector3)
	add_child(people)
	people.position = _inside.position
	var steps: Array[Callable] = [_add_air, _add_building, _add_outside, _add_teams]
	if _what.get("screen"):
		steps.append(_add_screen.bind(_what.screen))
	steps.append(_add_traffic)
	if not slowly:
		for step in steps:
			step.call()
	elif not await ToCard.one_by_one(self, steps, true):
		return
	Settings.changed.connect(_follow)
	_follow("")
	built = true


## Where a point of the hall is in this node's space, and the other way round for people.
func from_hall(at: Vector3) -> Vector3:
	return at - (how.at as Vector3)


func to_hall(at: Vector3) -> Vector3:
	return at + (how.at as Vector3)


## How big it is, seen from the player's place.
func room() -> AABB:
	return AABB(from_hall(Vector3(-WIDE, 0, 0)), Vector3(WIDE * 2.0, HIGH, LONG))


## For rooms of their own: what tells whose place it is. GaragePlace calls it before the people
## are drawn, and wear() whenever the ship's name (in capitals) or the player's number changes.
func furnish(_place: GaragePlace) -> void:
	pass


func wear(_called: String, _plate: String) -> void:
	pass


# --- Shapes that are kept ---

static func _shape(id: String) -> Mesh:
	_lock.lock()
	var found: Mesh = _kept.get(id)
	_lock.unlock()
	if found:
		return found
	var kit := PlaceKit.new()
	match id.get_slice(" ", 0):
		"shell":
			_draw_shell(kit)
		"door":
			_draw_door(kit)
		"platform":
			_draw_platform(kit)
		"liner":
			_draw_liner(kit)
		"carrier":
			_draw_carrier(kit, int(id.get_slice(" ", 1)))
		"team":
			_draw_stand(kit, id.get_slice(" ", 1), int(id.get_slice(" ", 2)))
	found = kit.mesh()
	_lock.lock()
	_kept[id] = found
	_lock.unlock()
	return found


func _show(id: String, parent: Node3D, shadow := true) -> MeshInstance3D:
	return PlaceKit.show(parent, _shape(id), GarageKit.paint(), shadow)


# --- Light and air ---

func _add_air() -> void:
	var clear: Array = _look.clear
	var horizon: Color = clear[1]
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = clear[0]
	paint.sky_horizon_color = horizon
	paint.ground_horizon_color = clear[2]
	paint.ground_bottom_color = (clear[2] as Color).darkened(0.6)
	paint.sky_curve = 0.22
	paint.sun_angle_max = 9.0
	air.sky = Sky.new()
	air.sky.sky_material = paint
	air.background_mode = Environment.BG_SKY
	air.background_energy_multiplier = clampf(0.72 / maxf(horizon.get_luminance(), 0.01), 0.62, 1.25)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("8fa4c8").lerp(horizon, 0.22)
	air.ambient_light_energy = how.ambient
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.1
	air.tonemap_white = 1.6
	air.glow_intensity = 0.7
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 0.95
	air.fog_sky_affect = 0.0
	air.fog_sun_scatter = 0.1
	air.ssao_radius = 1.6
	air.ssao_intensity = 2.6
	air.ssr_max_steps = 48
	air.ssr_fade_in = 0.1
	air.ssr_fade_out = 3.0
	air.volumetric_fog_albedo = Color("c8d2e0").lerp(horizon, 0.4)
	air.volumetric_fog_anisotropy = 0.55
	air.volumetric_fog_length = 200.0
	air.volumetric_fog_detail_spread = 2.2
	air.volumetric_fog_ambient_inject = 0.1
	air.volumetric_fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = air
	add_child(node)
	var light: Vector3 = how.sun
	sun.light_color = clear[3]
	sun.light_energy = clampf(float(_look.bright), 0.9, 1.6) * light.x
	sun.light_specular = 0.25
	sun.directional_shadow_max_distance = 230.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_volumetric_fog_energy = light.z
	sun.basis = Basis.looking_at(Vector3(light.y, -0.36, 1.0), Vector3.UP)
	add_child(sun)
	# What the sun leaves on the floor behind the door, for when it can't cast shadows.
	_day = GarageKit.lamp(_inside, Vector3(0, 30, -34), Vector3(0, 0, 36), clear[3], 5.0, 120.0, 38.0)
	_day.spot_attenuation = 0.5


## The air and the lights as the graphics settings want them.
func _follow(_id: String) -> void:
	GarageKit.follow(self, air)
	var shadows: bool = Settings.of("shadows") > 0
	sun.shadow_enabled = shadows
	# Without shadows it would shine through the walls, so then it is only for what is outside.
	sun.light_cull_mask = 0xFFFFF if shadows else 2
	_day.visible = not shadows
	# Indoors the haze is only as bright as the light in it. Where that is turned off, it is darker.
	var horizon: Color = _look.clear[1]
	air.fog_light_color = horizon.lerp(_look.clear[2], 0.5).darkened(0.0 if air.volumetric_fog_enabled else 0.4)
	for beam in _beams:
		beam.visible = not air.volumetric_fog_enabled
	clear_air(_open)


## Clears the air as a ship leaves the hall: 0 is the haze indoors, 1 the open air.
func clear_air(share: float) -> void:
	_open = share
	var haze: Vector2 = how.haze
	air.volumetric_fog_density = lerpf(haze.x, 0.0001, share)
	air.fog_density = lerpf(haze.y, 0.00022, share)


## A lamp whose light can be seen in the air at every setting.
func beam(parent: Node3D, at: Vector3, aim: Vector3, color: Color, long: float, wide: float, strength := 0.12) -> void:
	var made := MeshInstance3D.new()
	made.mesh = PlaceHall._beam_mesh()
	if _haze == null:
		_haze = ShaderMaterial.new()
		_haze.shader = PlaceHall.HAZE
	made.material_override = _haze
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var end := long * tan(deg_to_rad(wide))
	made.transform = PlaceHall._aimed(at, aim).scaled_local(Vector3(end, end, long))
	made.set_instance_shader_parameter("color", color)
	made.set_instance_shader_parameter("strength", strength)
	parent.add_child(made)
	made.visible = not Settings.of("shafts")
	_beams.append(made)


static var _haze: ShaderMaterial


# --- The building ---

func _add_building() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE * 2.0, LONG + 50.0)
	ground.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = GarageKit.FLOOR
	paint.set_shader_parameter("tint", FLOOR_COLOR)
	ground.material_override = paint
	ground.position = Vector3(0, 0, LONG * 0.5 - 25.0)
	_inside.add_child(ground)
	_show("shell", _inside)
	_show("door", _inside)
	for x: float in [-25.0, 25.0]:
		for z in range(33, int(LONG) - 8, 38):
			var wash := GarageKit.lamp(_inside, Vector3(x, 36.0, z + 0.5), Vector3(x * 0.8, 0, z), Color("c4d6f4"), 5.0, 52.0, 58.0, false, 0.25)
			wash.spot_attenuation = 0.5
	var planet: String = _what.get("planet", "")
	if planet:
		PlaceKit.words(_inside, planet.to_upper(), PlaceKit.facing(Vector3(0, DOOR.y + 4.1, 2.6), Vector3.BACK), 3.6, Color(1.6, 1.45, 1.2))


static func _draw_shell(kit: PlaceKit) -> void:
	# Walls and roof, each a slab outside the ribs so that no daylight gets past them.
	var outline: Array[Vector2] = [Vector2(-WIDE, 0), Vector2(-WIDE, 25), Vector2(-39, HIGH), Vector2(39, HIGH), Vector2(WIDE, 25), Vector2(WIDE, 0)]
	for i in outline.size() - 1:
		var a := outline[i]
		var b := outline[i + 1]
		var way := (b - a).normalized()
		var out := Vector2(-way.y, way.x)
		var middle := (a + b) * 0.5 + out * 4.6
		if absf(way.y) > 0.9:
			_draw_long_wall(kit, signf(middle.x), middle, (b - a).length() + 9.0)
			continue
		kit.box(Vector3(middle.x, middle.y, LONG * 0.5), Vector3((b - a).length() + 9.0, 8.0, LONG), GarageKit.DARK if i != 2 else GarageKit.DEEP, PlaceKit.MATTE, Basis(Vector3(way.x, way.y, 0), Vector3(out.x, out.y, 0), Vector3.BACK))
	kit.box(Vector3(0, HIGH * 0.5, LONG + 0.5), Vector3(WIDE * 2.0, HIGH + 2.0, 1.0), GarageKit.DARK)
	var steel := GarageKit.STEEL
	# Ribs that carry the roof, with a truss between them.
	for z in range(6, int(LONG), 19):
		for i in outline.size() - 1:
			kit.bar(Vector3(outline[i].x, outline[i].y, z), Vector3(outline[i + 1].x, outline[i + 1].y, z), 1.7, steel.darkened(0.25), PlaceKit.SATIN, 1.1)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * (WIDE - 1.4), 6.0, z), Vector3(2.8, 12.0, 2.6), steel.darkened(0.35), PlaceKit.SATIN)
			kit.box(Vector3(side * (WIDE - 2.85), 5.0, z), Vector3(0.12, 6.0, 0.35), GarageKit.LIGHT, PlaceKit.glow(1.3))
		kit.bar(Vector3(-40, 37.5, z), Vector3(40, 37.5, z), 0.8, steel.darkened(0.3), PlaceKit.SATIN)
		for k in range(-5, 6):
			var x := k * 7.4
			kit.bar(Vector3(x, 37.5, z), Vector3(x + 3.7, HIGH, z), 0.35, steel.darkened(0.3))
			kit.bar(Vector3(x + 3.7, HIGH, z), Vector3(x + 7.4, 37.5, z), 0.35, steel.darkened(0.3))
	# Light strips along the roof, a catwalk and pipes along the walls.
	for x: float in [-25.0, 25.0]:
		for z in range(14, int(LONG) - 8, 19):
			kit.box(Vector3(x, 36.6, z + 0.5), Vector3(1.6, 0.4, 11.0), GarageKit.LIGHT, PlaceKit.glow(1.7))
			kit.box(Vector3(x, 37.0, z + 0.5), Vector3(2.4, 0.5, 11.6), GarageKit.DEEP)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 52.5, 15.0, LONG * 0.5), Vector3(4.0, 0.35, LONG - 8.0), steel.darkened(0.2))
		kit.bar(Vector3(side * 50.6, 16.2, 4), Vector3(side * 50.6, 16.2, LONG - 4), 0.12, steel)
		kit.bar(Vector3(side * 50.6, 15.7, 4), Vector3(side * 50.6, 15.7, LONG - 4), 0.08, steel)
		for z in range(4, int(LONG) - 3, 6):
			kit.bar(Vector3(side * 50.6, 15.1, z), Vector3(side * 50.6, 16.2, z), 0.1, steel)
		for h: float in [20.5, 22.0]:
			kit.tube(Vector3(side * 54.6, h, 2), Vector3(side * 54.6, h, LONG - 2), 0.45, 8, steel.lerp(Color("7a5a3a"), 0.4 if h > 21.0 else 0.0), PlaceKit.SATIN)
	# The lane to the door: lights in the floor, all the way out.
	for z in range(-46, int(LONG) - 20, 6):
		for x: float in [-11.0, 11.0]:
			kit.box(Vector3(x, 0.03, z), Vector3(0.3, 0.06, 1.7), Color("ffe2a8"), PlaceKit.glow(2.6))
	for x: float in [-12.0, 12.0]:
		kit.box(Vector3(x, 0.012, LONG * 0.5 - 20.0), Vector3(0.25, 0.02, LONG - 20.0), Color("8a8f98"))


## One of the long walls, with a corridor through it at each of the DOORS that turns off
## towards the back of the hall before it ends.
static func _draw_long_wall(kit: PlaceKit, side: float, middle: Vector2, high: float) -> void:
	var inner := absf(middle.x) - 4.0
	var top := middle.y + high * 0.5
	var low := middle.y - high * 0.5
	var from := 0.0
	var walls := Color("8d97a6")
	var piece := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: Color) -> void:
		kit.box(Vector3(side * (x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), color)
	for z: float in DOORS:
		var a := z - DOORWAY.x * 0.5
		var b := z + DOORWAY.x * 0.5
		var turn := inner + 4.4
		piece.call(inner, inner + 8.0, low, top, from, a, GarageKit.DARK)
		piece.call(inner, inner + 8.0, DOORWAY.y, top, a, b + 3.0, GarageKit.DARK)
		piece.call(inner, turn, low, DOORWAY.y, b, b + 3.0, GarageKit.DARK)
		from = b + 3.0
		# The corridor: floor, walls, a stripe along them and lamps.
		piece.call(inner - 0.8, inner + 6.2, -0.1, 0.015, a, b + 3.0, Color("4a5160"))
		piece.call(inner + 0.05, inner + 6.2, 0.0, DOORWAY.y, a, a + 0.04, walls)
		piece.call(inner + 0.05, turn, 0.0, DOORWAY.y, b - 0.04, b, walls)
		piece.call(inner + 6.1, inner + 6.2, 0.0, DOORWAY.y, a, b + 3.0, walls)
		piece.call(turn, inner + 6.2, 0.0, DOORWAY.y, b + 2.9, b + 3.0, walls)
		piece.call(turn - 0.04, turn, 0.0, DOORWAY.y, b, b + 3.0, walls)
		piece.call(inner + 6.06, inner + 6.1, 0.9, 1.05, a, b + 2.9, GarageKit.AMBER)
		for k in 3:
			var x := side * (inner + 1.0 + k * 2.0)
			kit.box(Vector3(x, DOORWAY.y - 0.03, z), Vector3(0.3, 0.05, 0.9), GarageKit.LIGHT, PlaceKit.glow(2.2))
		# The frame around it.
		for edge: float in [a - 0.12, b + 0.12]:
			kit.box(Vector3(side * inner, DOORWAY.y * 0.5, edge), Vector3(0.4, DOORWAY.y + 0.24, 0.24), GarageKit.STEEL, PlaceKit.SATIN)
		kit.box(Vector3(side * inner, DOORWAY.y + 0.12, z), Vector3(0.4, 0.24, DOORWAY.x + 0.48), GarageKit.STEEL, PlaceKit.SATIN)
	piece.call(inner, inner + 8.0, low, top, from, LONG, GarageKit.DARK)


static func _draw_door(kit: PlaceKit) -> void:
	var w := DOOR.x * 0.5
	var h := DOOR.y
	var steel := GarageKit.STEEL
	var dark := GarageKit.DARK
	# The wall round the opening, with cut corners.
	kit.cut([Vector2(-WIDE - 2, -1), Vector2(-w, -1), Vector2(-w, h - 9), Vector2(-w + 9, h), Vector2(-w + 9, HIGH + 2), Vector2(-WIDE - 2, HIGH + 2)], Vector3(0, 0, -1), 2.4, dark)
	kit.cut([Vector2(WIDE + 2, -1), Vector2(WIDE + 2, HIGH + 2), Vector2(w - 9, HIGH + 2), Vector2(w - 9, h), Vector2(w, h - 9), Vector2(w, -1)], Vector3(0, 0, -1), 2.4, dark)
	kit.box(Vector3(0, (h + HIGH + 2) * 0.5, -1), Vector3(DOOR.x - 18.0 + 0.2, HIGH + 2 - h, 2.4), dark)
	# A bright edge that draws the opening from far away.
	var edge: Array[Vector3] = [Vector3(-w, 0, 0.6), Vector3(-w, h - 9, 0.6), Vector3(-w + 9, h, 0.6), Vector3(w - 9, h, 0.6), Vector3(w, h - 9, 0.6), Vector3(w, 0, 0.6)]
	for i in edge.size() - 1:
		kit.bar(edge[i], edge[i + 1], 1.6, steel, PlaceKit.SATIN, 1.6)
		kit.bar(edge[i] + Vector3(0, 0, 0.9), edge[i + 1] + Vector3(0, 0, 0.9), 0.28, Color("ffd9a0"), PlaceKit.glow(2.4), 0.28)
	# The leaves, slid aside, with a warning band.
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var x := side * (w + 6.5 + k * 1.5)
			kit.box(Vector3(x, 14.5, 1.4 + k * 1.2), Vector3(13.0, 29.0, 1.0), steel.darkened(0.1 + 0.15 * k), PlaceKit.SATIN)
			for i in 5:
				kit.box(Vector3(x, 3.2 + i * 5.6, 2.0 + k * 1.2), Vector3(11.6, 0.35, 0.3), steel.darkened(0.45))
			kit.box(Vector3(x, 1.0, 1.95 + k * 1.2), Vector3(13.0, 1.1, 0.12), GarageKit.AMBER)
	# The beam over the door that says where they race.
	kit.box(Vector3(0, h + 4.2, 1.6), Vector3(47, 6.2, 1.6), GarageKit.DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.4)
	kit.box(Vector3(0, h + 1.0, 2.0), Vector3(47, 0.22, 1.2), Color("ffd9a0"), PlaceKit.glow(2.0))


# --- What's outside ---

static func _draw_platform(kit: PlaceKit) -> void:
	kit.box(Vector3(0, -1.5, -40), Vector3(DOOR.x + 20.0, 2.9, 78), Color("3a3f4a"), PlaceKit.MATTE)
	kit.box(Vector3(0, 0.05, -78.6), Vector3(DOOR.x + 20.0, 0.5, 0.5), Color("ffe2a8"), PlaceKit.glow(2.5))
	for x: float in [-30.0, 30.0]:
		for z in range(-74, -6, 17):
			kit.box(Vector3(x, 1.4, z), Vector3(0.5, 2.8, 0.5), GarageKit.STEEL)
			kit.box(Vector3(x, 3.0, z), Vector3(0.7, 0.5, 0.7), Color("ff8a4a") if x < 0 else Color("6affc0"), PlaceKit.glow(4.0))


func _add_outside() -> void:
	# As seen from the player's place, a little left or right of the middle of the door.
	var from: Vector3 = how.at
	var away := from.z + 14.0
	var turn := rad_to_deg(atan2(-from.x, away))
	var span := rad_to_deg(atan2(DOOR.y, away))
	var sky := SkyBodies.new()
	_inside.add_child(sky)
	sky.build([[PLANET.get(world, "gas_giant"), span * 0.8, span * 0.62, turn + span * 0.42, 0.0]], Vector2(-26, 40), int(_look.get("stars", 0)))
	_show("platform", _inside).layers = OUTSIDE
	var land := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000, 5000)
	land.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = (_look.clear[2] as Color).lerp(_look.clear[0], 0.4).darkened(0.5)
	paint.roughness = 0.9
	paint.metallic_specular = 0.1
	land.material_override = paint
	land.position = Vector3(0, -60, -2600)
	land.layers = OUTSIDE
	_inside.add_child(land)
	_add_far_things(turn)


## The big shapes of the world, a kilometer and more away, so that they are only shapes.
func _add_far_things(turn: float) -> void:
	var from: String = ALIKE.get(world, world)
	var file := "res://assets/scenery/%s.glb" % from
	if not ResourceLoader.exists(file):
		return
	var models := Scenery.models_in([from])
	var shapes: Array[Mesh] = []
	if FAR_THINGS.has(from):
		for id: String in FAR_THINGS[from]:
			if models.has(id):
				shapes.append(models[id])
	else:
		shapes = _biggest(models)
	if shapes.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = Scenery.SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var made := PlaceKit.show(_inside, shapes[i % shapes.size()], paint, false)
		var far := rng.randf_range(650.0, 1900.0)
		var side := deg_to_rad(turn + (rng.randf_range(4.0, 34.0) * (1.0 if i % 2 else -1.0)))
		made.layers = OUTSIDE
		made.position = Vector3(sin(side) * far, -60.0, -cos(side) * far)
		made.rotation.y = rng.randf() * TAU
		made.scale = Vector3.ONE * rng.randf_range(0.6, 1.1)


## The four tallest things of a world nobody picked any for.
static func _biggest(models: Dictionary) -> Array[Mesh]:
	var shapes: Array[Mesh] = []
	shapes.assign(models.values())
	shapes.sort_custom(func(a: Mesh, b: Mesh) -> bool: return a.get_aabb().size.y > b.get_aabb().size.y)
	return shapes.slice(0, 4)


# --- The others ---

## The great teams along both sides of the lane, and the ships that brought the others.
func _add_teams() -> void:
	var mine: Vector3 = how.at
	for team in team_spots():
		_add_team(team.racer, to_hall(team.at), team.number)
	for i in CARRIERS.size():
		if CARRIERS[i].distance_to(mine) > 24.0:
			var node := _show("carrier %d" % i, _inside)
			node.position = CARRIERS[i]
			node.rotation.y = 0.0 if CARRIERS[i].x < 0.0 else PI
			PlaceKit.words(node, PlaceHall.FIRMS[i], PlaceKit.facing(Vector3(5.72, 11.0, 0), Vector3.RIGHT), 1.9, Color(1.2, 1.2, 1.2), true)


## Which racers have a place here, where its middle is, in this node's space, and where their
## crew stands, in hall meters. "ship" is the ship itself.
func team_spots() -> Array[Dictionary]:
	var ids: Array = _what.get("teams", [])
	var made: Array[Dictionary] = []
	for i in TEAMS.size():
		if not ids.is_empty() and TEAMS[i].distance_to(how.at) >= 27.0 and TEAMS[i].z <= how.get("far_team", 0.0):
			made.append({"racer": ids[i % ids.size()], "at": from_hall(TEAMS[i]), "number": i, "crew": _crews.get(i, []), "ship": _ships.get(i)})
	return made


## Their places were made for ships a good deal bigger than they are, and are drawn this big.
const TEAM_SIZE := 0.6


## One team's place: the ship high up on its stand under a crane, their banner, and a crew.
func _add_team(id: String, at: Vector3, number: int) -> void:
	var node := Node3D.new()
	node.position = at
	node.scale = Vector3.ONE * TEAM_SIZE
	_inside.add_child(node)
	var side := -signf(at.x)
	var color := team_color(id)
	_show("team %s %d" % [id, number], node)
	var crane := Node3D.new()
	node.add_child(crane)
	var hoist := PlaceKit.new()
	hoist.box(Vector3(0, 15.6, 0), Vector3(14.2, 0.8, 1.6), GarageKit.STEEL.darkened(0.15), PlaceKit.SATIN)
	hoist.box(Vector3(1.5, 15.0, 0), Vector3(1.8, 0.9, 2.0), GarageKit.AMBER)
	hoist.bar(Vector3(1.5, 14.6, 0), Vector3(1.5, 9.4, 0), 0.08, GarageKit.DEEP)
	hoist.box(Vector3(1.5, 9.2, 0), Vector3(0.4, 0.5, 0.4), GarageKit.AMBER)
	for x: float in [-4.5, -1.5, 4.5]:
		hoist.box(Vector3(x, 15.1, 0), Vector3(1.6, 0.2, 1.0), GarageKit.LIGHT, PlaceKit.glow(4.0))
	GarageKit.put(hoist, crane)
	_cranes.append(crane)
	var stand := Node3D.new()
	stand.position = Vector3(0, 5.0, 0)
	stand.rotation.y = side * 0.75 + (0.35 if at.z > 100.0 else 0.0)
	stand.scale = Vector3.ONE * GarageShip.SIZE / TEAM_SIZE
	node.add_child(stand)
	var model := ShipBuild.model(ShipBuild.choice_of(id))
	stand.add_child(model)
	_ships[number] = model.find_children("*", "MeshInstance3D", true, false)[0]
	GarageKit.lamp(node, Vector3(side * 3.0, 14.4, 5.0), Vector3(0, 4.6, 0), Color("fff2dd"), 7.0, 22.0, 42.0, false, 1.4)
	GarageKit.lamp(node, Vector3(-side * 5.0, 14.0, -6.0), Vector3(0, 4.6, 0), color.lerp(Color.WHITE, 0.55), 5.0, 22.0, 42.0, false, 0.6)
	beam(node, Vector3(side * 3.0, 14.4, 5.0), Vector3(0, 4.6, 0), Color("fff2dd"), 13.0, 30.0)
	_add_banner(_inside, id, at + Vector3(-side * 1.0, 25.5, 9.6), Vector2(8.0, 17.0))
	_crews[number] = people.stand_round(at, mini(how.crew, GarageRacers.CREWS.get(id, 99)), color, 10.4 * TEAM_SIZE, 13.4 * TEAM_SIZE, number)


static func team_color(id: String) -> Color:
	var color := ShipPaint.main_of({"ship": id})
	return color if color.s > 0.25 else color.lerp(Color(Fleet.all()[id].flame), 0.35)


static func _draw_stand(kit: PlaceKit, id: String, number: int) -> void:
	var at := TEAMS[number]
	var color := team_color(id)
	var side := -signf(at.x)
	var steel := GarageKit.STEEL
	var dark := GarageKit.DARK
	# The stand, with stairs.
	kit.box(Vector3(0, 0.6, 0), Vector3(19, 1.2, 17), dark, PlaceKit.MATTE, Basis.IDENTITY, 0.3)
	kit.box(Vector3(0, 2.2, 0), Vector3(13, 2.4, 11.5), steel.darkened(0.3), PlaceKit.SATIN, Basis.IDENTITY, 0.5)
	kit.box(Vector3(0, 3.46, 0), Vector3(12.4, 0.14, 10.9), color.lerp(Color.WHITE, 0.25), PlaceKit.glow(1.5))
	kit.box(Vector3(0, 3.6, 0), Vector3(12.0, 0.3, 10.5), dark, PlaceKit.SATIN)
	kit.box(Vector3(0, 1.25, 0), Vector3(19.06, 0.1, 17.06), color, PlaceKit.glow(0.9))
	for k in 6:
		kit.box(Vector3(side * (8.8 - k * 0.45), 1.35 + k * 0.38, 0), Vector3(0.5, 0.2, 3.4), steel)
	# The crane over it: two frames and a beam.
	var frame := color.darkened(0.25).lerp(steel, 0.35)
	for z: float in [-7.4, 7.4]:
		kit.bar(Vector3(-8.6, 0, z), Vector3(-6.6, 15, z), 0.7, frame, PlaceKit.SATIN)
		kit.bar(Vector3(8.6, 0, z), Vector3(6.6, 15, z), 0.7, frame, PlaceKit.SATIN)
		kit.bar(Vector3(-7.4, 15, z), Vector3(7.4, 15, z), 0.9, frame, PlaceKit.SATIN, 1.1)
		kit.bar(Vector3(-7.9, 5.6, z), Vector3(7.9, 5.6, z), 0.3, steel.darkened(0.2))
	for x: float in [-6.6, 6.6]:
		kit.bar(Vector3(x, 15.4, -8.6), Vector3(x, 15.4, 8.6), 0.6, steel)
	# Boxes and tanks at their feet, in two rows with room between them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + number
	for i in 8:
		var size := Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.8, 1.8), rng.randf_range(1.0, 1.7))
		var spot := Vector3(-8.0 + (i / 2) * 4.6 + rng.randf_range(-0.8, 0.8), size.y * 0.5, (10.0 + rng.randf_range(0, 1.6)) * (1.0 if i % 2 else -1.0))
		# Those are as big as any others.
		size /= TEAM_SIZE * 1.25
		spot.y = size.y * 0.5
		kit.box(spot, size, [steel, color.darkened(0.35), dark][i % 3], PlaceKit.MATTE, Basis.IDENTITY, 0.08)
	for i in 3:
		kit.tube(Vector3(-side * 9.0, 1.2, -5.0 + i * 2.2), Vector3(-side * 9.0, 3.4, -5.0 + i * 2.2), 0.7, 10, color.lerp(Color.WHITE, 0.5), PlaceKit.SATIN)


## A driver's cloth from the roof: their face, their name and who pays for it.
func _add_banner(parent: Node3D, id: String, at: Vector3, size: Vector2) -> void:
	var color := team_color(id)
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	var kit := PlaceKit.new()
	cloth(kit, size, color.darkened(0.3))
	kit.box(Vector3(0, -size.y * 0.16, 0.08), Vector3(size.x, 0.1, 0.02), color.lerp(Color.WHITE, 0.6))
	for x: float in [-0.4, 0.4]:
		kit.bar(Vector3(size.x * x, size.y * 0.5, 0), Vector3(size.x * x, size.y * 0.5 + 6.0, 0), 0.06, GarageKit.DEEP)
	GarageKit.put(kit, node)
	var driver := Career.name_of(id).to_upper()
	for way: float in [1.0, -1.0]:
		var side := Node3D.new()
		side.rotation.y = 0.0 if way > 0.0 else PI
		node.add_child(side)
		PlaceKit.picture(side, Portraits.of(id), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 - size.x * 0.5 - 0.7, 0.1)), Vector2.ONE * size.x * 0.96, 0.0, true)
		PlaceKit.words(side, driver, Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.16 - 1.7, 0.1)), minf(1.5, size.x * 1.18 / maxi(driver.length(), 5)), Color.WHITE, true)
		PlaceKit.words(side, PlaceHall.FIRMS[absi(hash(id)) % PlaceHall.FIRMS.size()], Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.16 - 3.8, 0.1)), 0.6, color.lerp(Color.WHITE, 0.6), true)
	GarageKit.lamp(parent, at + Vector3(0, -size.y * 0.5 - 1.0, 9.0), at + Vector3(0, 1.0, 0), Color("fff4e4"), 5.0, 26.0, 40.0)


## The shape of a cloth with a point, hanging from a bar.
static func cloth(kit: PlaceKit, size: Vector2, color: Color, look := PlaceKit.MATTE) -> void:
	kit.cut([Vector2(-size.x, size.y) * 0.5, Vector2(size.x, size.y) * 0.5, Vector2(size.x * 0.5, -size.y * 0.5 + 1.2), Vector2(0, -size.y * 0.5), Vector2(-size.x * 0.5, -size.y * 0.5 + 1.2)], Vector3.ZERO, 0.12, color, look)
	kit.box(Vector3(0, size.y * 0.5, 0), Vector3(size.x + 0.8, 0.35, 0.35), GarageKit.STEEL)


## A team's carrier, the ship that brings the others: too big to see all of it.
static func _draw_carrier(kit: PlaceKit, number: int) -> void:
	var color := PlaceHall.FIRM_COLORS[number]
	var hull := Color("596273").lerp(color, 0.12)
	# Seen from its side, nose towards -z. The cut goes along x.
	var turn := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	kit.cut([Vector2(-20, 6), Vector2(-15, 3), Vector2(14, 3), Vector2(18, 6), Vector2(18, 15), Vector2(12, 21), Vector2(0, 22.5), Vector2(-8, 19), Vector2(-18, 11)], Vector3(-1, 0, 0), 9.0, hull, PlaceKit.SATIN, turn)
	kit.cut([Vector2(-17, 7), Vector2(-13, 5), Vector2(12, 5), Vector2(16, 7), Vector2(16, 13), Vector2(-13, 13)], Vector3(4.2, 0, 0), 2.6, hull.darkened(0.2), PlaceKit.SATIN, turn)
	kit.box(Vector3(5.6, 9.0, 0), Vector3(0.3, 0.7, 24), color, PlaceKit.glow(0.8))
	for z in range(-9, 13, 2):
		for h: float in [15.6, 17.4]:
			if (z + int(h)) % 3:
				kit.box(Vector3(3.6, h, z), Vector3(0.2, 0.7, 1.2), Color("ffe6b8"), PlaceKit.glow(1.6))
	for z: float in [-12.0, 0.0, 12.0]:
		kit.box(Vector3(0, 1.7, z), Vector3(5.0, 3.4, 2.4), GarageKit.DARK)


# --- The big screen ---

## The screen under the roof, over the lane. It hangs square to the hall and not turned to the
## player, or it would look like something drawn on their screen.
func screen_place() -> Transform3D:
	return Transform3D(Basis.IDENTITY, how.screen - how.at)


## Where the camera stands to see all of it, as in GarageLook.spots.
func screen_pose(fov := 40.0) -> Dictionary:
	var there := screen_place()
	var high: float = SCREEN.y * how.screen_size
	return {"eye": there.origin + there.basis.z * high * 0.5 / tan(deg_to_rad(fov * 0.5)) * 1.22, "aim": there.origin, "fov": fov, "soft": 400.0}


## A block with a picture on every side that can be seen, on steel from the roof, as in an arena.
func _add_screen(picture: Texture2D) -> void:
	var node := Node3D.new()
	screen = node
	node.transform = screen_place()
	node.scale = Vector3.ONE * float(how.screen_size)
	add_child(node)
	var kit := PlaceKit.new()
	var half := SCREEN * 0.5 + Vector2(0.8, 0.8)
	var middle := -SCREEN_DEEP * 0.5 - 0.1
	kit.box(Vector3(0, 0, middle), Vector3(half.x * 2.0, half.y * 2.0, SCREEN_DEEP), GarageKit.DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.4)
	# A red band round its top, and a dark skirt with small lamps below.
	kit.box(Vector3(0, half.y + 0.35, middle), Vector3(half.x * 2.0 + 0.5, 0.35, SCREEN_DEEP + 0.5), Color("ff5040"), PlaceKit.glow(1.6))
	kit.box(Vector3(0, -half.y - 0.45, middle), Vector3(half.x * 2.0 - 1.6, 0.9, SCREEN_DEEP - 1.6), GarageKit.DARK)
	for x in range(-14, 15, 4):
		for z: float in [middle - 5.0, middle, middle + 5.0]:
			kit.box(Vector3(x, -half.y - 0.92, z), Vector3(1.1, 0.08, 1.1), Color("fff0d0"), PlaceKit.glow(2.4))
	_hang_screen(kit, half.y + 0.5, middle)
	GarageKit.put(kit, node)
	PlaceKit.picture(node, picture, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)), SCREEN, 1.15)
	for side: float in [-1.0, 1.0]:
		var flank := Basis(Vector3.UP, side * PI * 0.5)
		PlaceKit.picture(node, picture, Transform3D(flank, Vector3(side * (half.x + 0.06), 2.4, middle)), FLANK, 1.0)
		PlaceKit.words(node, "SCRAMJET", Transform3D(flank, Vector3(side * (half.x + 0.08), -5.2, middle)), 2.2, Color.WHITE, true)
	var shine := GarageKit.lamp(node, Vector3(0, 0, 1.0), Vector3(0, -8, 20), Color("9ab8ff"), 3.0, 46.0, 60.0, false, 0.5)
	shine.spot_attenuation = 0.6


## Four masts with braces up to a girder under the roof, and the loudspeakers at both ends.
## `top` and `middle` are where the block ends and has its middle, in its own space.
func _hang_screen(kit: PlaceKit, top: float, middle: float) -> void:
	var roof: float = (HIGH - 1.2 - how.screen.y) / how.screen_size
	var deep := SCREEN_DEEP * 0.5 - 2.0
	for x: float in [-11.0, 11.0]:
		for z: float in [middle - deep, middle + deep]:
			kit.bar(Vector3(x, top, z), Vector3(x, roof, z), 0.55, MASTS, PlaceKit.SATIN)
			kit.box(Vector3(x, top + 0.3, z), Vector3(1.8, 0.6, 1.8), GarageKit.DARK)
		kit.bar(Vector3(x, top, middle - deep), Vector3(x, roof, middle + deep), 0.28, MASTS)
		kit.bar(Vector3(x, top, middle + deep), Vector3(x, roof, middle - deep), 0.28, MASTS)
	var front := middle + deep
	kit.bar(Vector3(-11, top, front), Vector3(11, roof, front), 0.28, MASTS)
	kit.bar(Vector3(11, top, front), Vector3(-11, roof, front), 0.28, MASTS)
	for y: float in [roof, roof - 2.0]:
		kit.bar(Vector3(-24, y, front), Vector3(24, y, front), 0.5, MASTS, PlaceKit.SATIN)
	for i in 12:
		var x := -24.0 + i * 4.0
		kit.bar(Vector3(x, roof - 2.0 * (i % 2), front), Vector3(x + 4.0, roof - 2.0 * ((i + 1) % 2), front), 0.25, MASTS)
	for side: float in [-1.0, 1.0]:
		kit.bar(Vector3(side * 21.0, roof - 2.0, front), Vector3(side * 21.0, top - 2.0, front), 0.16, MASTS)
		for i in 6:
			kit.box(Vector3(side * 21.0, top - 3.0 - i * 1.7, front + i * i * 0.05), Vector3(3.0, 1.5, 1.8), GarageKit.DARK, PlaceKit.SATIN, Basis(Vector3.RIGHT, i * 0.07), 0.12)


# --- Traffic ---

static func _draw_liner(kit: PlaceKit) -> void:
	kit.cut([Vector2(-7, -1), Vector2(4, -1.6), Vector2(8, 0), Vector2(5, 1.6), Vector2(-5, 2.2), Vector2(-8, 1)], Vector3.ZERO, 4.0, Color("8a94a6"), PlaceKit.SATIN, Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT))
	for z in range(-5, 5, 2):
		for x: float in [-2.06, 2.06]:
			kit.box(Vector3(x, 0.6, z), Vector3(0.1, 0.6, 1.1), Color("ffe6b8"), PlaceKit.glow(4.0))
	kit.box(Vector3(0, 0.2, 7.6), Vector3(2.8, 1.6, 0.6), Color("7ac8ff"), PlaceKit.glow(7.0))


## Ships with visitors, far outside: strings of lights that drift in, and a few close enough to
## be seen as ships.
func _add_traffic() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var from: Vector3 = how.at
	var turn := atan2(-from.x, from.z)
	for i in 34:
		var made := _show("liner", _inside, false)
		made.layers = OUTSIDE
		var far := rng.randf_range(260.0, 900.0)
		var line := i % 3
		var high: float = [38.0, 74.0, 120.0][line] * far / 500.0 + rng.randf_range(-4, 4)
		var speed: float = [0.012, -0.009, 0.007][line] * rng.randf_range(0.8, 1.2)
		_movers.append({"node": made, "far": far, "high": high, "turn": turn, "at": rng.randf(), "speed": speed})
		made.scale = Vector3.ONE * rng.randf_range(1.0, 1.7)


func _process(delta: float) -> void:
	for one in _movers:
		one.at = fposmod(one.at + one.speed * delta, 1.0)
		var side: float = one.turn + (one.at - 0.5) * 1.5
		var node: MeshInstance3D = one.node
		node.position = Vector3(sin(side) * one.far, one.high, -cos(side) * one.far)
		node.rotation.y = -side - PI * 0.5 * signf(one.speed)
	var time := Time.get_ticks_msec() * 0.001
	for i in _cranes.size():
		_cranes[i].position.z = sin(time * 0.13 + i * 2.1) * 4.5
