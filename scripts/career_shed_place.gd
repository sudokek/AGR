class_name CareerShedPlace
extends Node3D
## The shed where a career starts: wood and tin, one work lamp, parts from every wreck around,
## an old screen, and a gate to the quiet planet outside. The ship stands at the middle with its
## nose to the gate (-z). What moves or changes in it is here too: the screen, the plate with
## the ship's name and number, the lamps. The walls can only be seen from inside, so the camera
## may stand behind them.

const LEFT := -5.2
const RIGHT := 5.2
const FRONT := -6.6
const BACK := 8.6
const EAVES := 3.9
const RIDGE := 5.6
## Half as wide as the gate, and how high it is.
const GATE := Vector2(3.6, 3.9)
const SCREEN := Vector3(3.95, 2.5, -2.35)
const SCREEN_SIZE := Vector2(2.05, 1.153)
const SCREEN_WAY := Vector3(-1.0, 0.0, 0.62)
const PLATE := Vector3(0, 4.62, -6.5)
const PLATE_SIZE := Vector2(1.7, 0.92)
const NAME_HIGH := 0.125
## The mirror in which the player sees their pilot, and how wide it is.
const MIRROR := Vector3(-4.43, 2.2, -6.5)
const MIRROR_WIDE := 0.8
const WALL := Vector3(4.75, 0, 2.7)
const LAMP := Vector3(-2.05, 4.45, 0.9)

const LAMP_AIM := Vector3(0.3, 1.0, -0.4)
## Where the player sits to watch the old screen, where they stand beside the mirror, what they
## look at there, and where their helmet or mask lies on the bench (see CareerShedPilot).
const STOOL := Vector3(2.1, 0, -0.75)
const MIRROR_SPOT := Vector3(-3.12, 0, -5.75)
const MIRROR_EYE := Vector3(-2.75, 1.5, -2.1)
const COVER := Vector3(-4.42, 0.97, 3.0)

const WOOD := Color("6f5640")
const TIN := Color("6e685b")
const FLOOR := Color("4b4239")
const BEAM := Color("4f3b2b")
const ROOF := Color("40362e")
const BLACK := Color("1c1d20")
const WARM := Color("ffd49a")

## The land outside is on a layer of its own, for a moon that doesn't shine through the roof.
const OUTSIDE := 2
const LAND := Color("3f4336")
const ROAD := Color("6a6250")
const FAR := 2600.0
const SKY := [Color("060a1a"), Color("3a4a72"), Color("2a3550")]

var air := Environment.new()
var show := CareerShedShow.new()
var wall := CareerShedWall.new()
var crane := GarageCrane.new()
var work := CareerShedWork.new()
## Everything of the shed, and everything outside, to put away once the ship has left.
var inside := Node3D.new()
var outside := Node3D.new()
var moon := DirectionalLight3D.new()
var _left: MeshInstance3D
var _screen_glow: OmniLight3D
var _screen_paint: StandardMaterial3D
var _face := Sprite3D.new()
var _face_lamp: SpotLight3D
var _name: Label3D
var _number: Label3D
## Whether it takes a few frames to build itself instead of doing it all in one, and whether
## it is there.
var slowly := false
var built := false

static var _shapes := {}
static var _lock := Mutex.new()
## The poster and what the old screen shows, kept so that nobody waits for them to load.
static var _pictures: Array[Texture2D] = []


## Makes the big shapes ahead, on any thread.
static func make_ahead() -> void:
	for id: String in ["shed", "things", "left", "land", "far"]:
		_shape(id)
	for track: String in [Career.CUPS[-1].tracks[0], Career.CUPS[-1].tracks[-1]]:
		var picture := "res://assets/loading/%s.webp" % track
		if ResourceLoader.exists(picture):
			_pictures.append(load(picture))
	CareerShedShip.make_ahead()
	CareerShedWork.make_ahead()
	CareerShedPilot.make_ahead({"pilot": Portraits.pilot_of(Career.now), "woman": Portraits.is_woman(Career.now), "head": str(Career.now.get("head", ""))})


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(inside)
	add_child(outside)
	var steps: Array[Callable] = [_add_air, _add_walls, _add_lamps, _add_screen, _add_plate, _add_mirror, _add_wall, _add_scrap, _add_poster, inside.add_child.bind(work), _add_outside]
	set_process(false)
	if not slowly:
		for step in steps:
			step.call()
	elif not await ToCard.one_by_one(self, steps, true):
		return
	set_process(true)
	Settings.changed.connect(_follow)
	_follow("")
	built = true


func _add_walls() -> void:
	for id: String in ["shed", "things"]:
		PlaceKit.show(inside, _shape(id), GarageKit.paint())
	_left = PlaceKit.show(inside, _shape("left"), GarageKit.paint())


func _follow(_id: String) -> void:
	GarageKit.follow(self, air)
	# The haze over the land belongs to the picture.
	air.fog_enabled = true


func _add_air() -> void:
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = SKY[0]
	paint.sky_horizon_color = SKY[1]
	paint.sky_curve = 0.09
	paint.ground_horizon_color = SKY[1]
	paint.ground_bottom_color = SKY[2]
	paint.sun_angle_max = 0.0
	air.sky = Sky.new()
	air.sky.sky_material = paint
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("8a90a8")
	air.ambient_light_energy = 0.42
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.1
	air.tonemap_white = 1.6
	air.glow_intensity = 0.7
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 0.95
	air.fog_light_color = SKY[1]
	air.fog_density = 0.0011
	air.fog_sky_affect = 0.0
	air.ssao_radius = 1.4
	air.ssao_intensity = 2.4
	air.volumetric_fog_albedo = Color("e0d2bc")
	air.volumetric_fog_density = 0.02
	air.volumetric_fog_anisotropy = 0.5
	air.volumetric_fog_length = 60.0
	air.volumetric_fog_ambient_inject = 0.0
	air.volumetric_fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = air
	add_child(node)


## No haze from the lamps once the ship is outside.
func clear_air(share: float) -> void:
	air.volumetric_fog_density = lerpf(0.02, 0.0001, share)


# --- Lamps ---

func _add_lamps() -> void:
	# What hangs from the crane is right below it, and must not be white from it.
	GarageKit.lamp(inside, LAMP + (LAMP_AIM - LAMP).normalized() * 0.2, LAMP_AIM, WARM, 3.0, 15.0, 66.0, true, 6.0).spot_attenuation = 0.25
	# What the lamp's light would do in a small room: a little of it comes back from everywhere.
	GarageKit.bulb(inside, Vector3(-3.9, 3.2, 4.4), Color("ffc98c"), 2.6, 13.0)
	GarageKit.bulb(inside, Vector3(-3.4, 3.0, -3.6), Color("ffc98c"), 1.5, 9.0)
	# The night at the gate.
	GarageKit.lamp(inside, Vector3(-1.0, 2.8, -15.0), Vector3(0.4, 0.2, -4.6), Color("8fb0ee"), 4.0, 16.0, 24.0, false, 1.0)


func _process(_delta: float) -> void:
	# Nothing of the left wall is in the way of a camera that stands behind it.
	var camera := get_viewport().get_camera_3d()
	_left.visible = camera == null or to_local(camera.global_position).x > LEFT + 0.4
	_screen_paint.albedo_color = Color.WHITE * show.bright * 1.15
	_screen_glow.light_energy = 0.9 * show.bright


# --- The old screen ---

## Which way the screen looks, in this place.
static func screen_at() -> Transform3D:
	return PlaceKit.facing(SCREEN, SCREEN_WAY)


func _add_screen() -> void:
	add_child(show)
	var at := screen_at()
	var kit := PlaceKit.new()
	kit.to = at
	var size := SCREEN_SIZE
	kit.box(Vector3(0, 0, -0.42), Vector3(size.x + 0.5, size.y + 0.42, 0.7), Color("565a4e"), PlaceKit.SATIN, Basis.IDENTITY, 0.1)
	kit.box(Vector3(0, 0, -0.95), Vector3(size.x - 0.2, size.y - 0.1, 0.5), Color("44483e"), PlaceKit.SATIN, Basis.IDENTITY, 0.12)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, side * (size.y * 0.5 + 0.06), -0.02), Vector3(size.x + 0.26, 0.12, 0.12), BLACK, PlaceKit.SATIN)
		kit.box(Vector3(side * (size.x * 0.5 + 0.06), 0, -0.02), Vector3(0.12, size.y + 0.12, 0.12), BLACK, PlaceKit.SATIN)
		kit.bar(Vector3(side * 0.12, size.y * 0.5 + 0.2, -0.45), Vector3(side * 0.72, size.y * 0.5 + 1.0, -0.6), 0.03, Color("9a9c98"), PlaceKit.METAL)
	kit.box(Vector3(0, size.y * 0.5 + 0.22, -0.45), Vector3(0.42, 0.1, 0.3), BLACK)
	GarageKit.put(kit, inside)
	var glass := PlaceKit.picture(inside, show.get_texture(), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)), size, 1.0)
	_screen_paint = (glass.mesh as QuadMesh).material
	_screen_paint.texture_repeat = false
	_screen_glow = GarageKit.bulb(inside, at * Vector3(0, -0.2, 1.5), Color("a8ccff"), 1.0, 3.6)


## The box to look at the screen by, for GarageLook.add_thing().
static func screen_box() -> AABB:
	return AABB(Vector3(-SCREEN_SIZE.x * 0.5 - 0.25, -SCREEN_SIZE.y * 0.5 - 0.2, -0.8), Vector3(SCREEN_SIZE.x + 0.5, SCREEN_SIZE.y + 0.4, 0.9))


# --- The plate with the ship's name ---

func _add_plate() -> void:
	var kit := PlaceKit.new()
	var size := PLATE_SIZE
	kit.box(PLATE, Vector3(size.x, size.y, 0.05), Color("c9c2ae"), PlaceKit.SATIN, Basis.IDENTITY, 0.02)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.box(PLATE + Vector3(x * (size.x * 0.5 - 0.09), y * (size.y * 0.5 - 0.09), 0.03), Vector3(0.06, 0.06, 0.03), Color("6a655a"), PlaceKit.METAL)
	GarageKit.put(kit, inside)
	_number = PlaceKit.words(inside, "", Transform3D(Basis.IDENTITY, PLATE + Vector3(0, 0.12, 0.04)), 0.38, Color("23201b"), true)
	_name = PlaceKit.words(inside, "", Transform3D(Basis.IDENTITY, PLATE + Vector3(0, -0.29, 0.04)), NAME_HIGH, Color("23201b"), true)
	GarageKit.lamp(inside, PLATE + Vector3(0.7, -0.6, 3.4), PLATE, WARM, 2.2, 5.0, 24.0)


## Paints a ship's name and a racing number on the plate.
func write_plate(words: String, number: int) -> void:
	_name.text = words
	# Sixteen wide letters still fit.
	var wide := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * NAME_HIGH / 70.0
	_name.pixel_size = NAME_HIGH / 70.0 * minf(1.0, (PLATE_SIZE.x - 0.46) / maxf(wide, 0.01))
	_number.text = ShipBuild.plate(number)


static func plate_box() -> AABB:
	return AABB(PLATE - Vector3(PLATE_SIZE.x, PLATE_SIZE.y, 0.3) * 0.5, Vector3(PLATE_SIZE.x, PLATE_SIZE.y, 0.4))


# --- The mirror ---

func _add_mirror() -> void:
	var kit := PlaceKit.new()
	var wide := MIRROR_WIDE
	kit.box(MIRROR + Vector3(0, 0, 0.01), Vector3(wide + 0.02, wide + 0.02, 0.02), Color("31424e"), PlaceKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.box(MIRROR + Vector3(side * (wide * 0.5 + 0.04), 0, 0.03), Vector3(0.09, wide + 0.17, 0.06), Color("8a6a46"))
		kit.box(MIRROR + Vector3(0, side * (wide * 0.5 + 0.04), 0.03), Vector3(wide, 0.09, 0.06), Color("8a6a46"))
	GarageKit.put(kit, inside)
	_face.position = MIRROR + Vector3(0, 0, 0.03)
	_face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_face.shaded = false
	# It is only as bright as the shed is.
	_face.modulate = Color("d9cdbd")
	inside.add_child(_face)
	GarageKit.lamp(inside, MIRROR + Vector3(0.5, 0.6, 2.4), MIRROR, WARM, 1.4, 4.0, 22.0)
	# For whoever stands beside it. Nobody needs it otherwise.
	_face_lamp = GarageKit.lamp(inside, MIRROR_SPOT + Vector3(0.9, 2.5, 3.2), MIRROR_SPOT + Vector3(0, 0.95, 0), WARM, 2.6, 7.0, 21.0)


## Whether somebody looks into the mirror now. It is empty glass otherwise.
func show_face(shown: bool) -> void:
	_face.visible = shown
	_face_lamp.visible = shown


## Whose face looks out of the mirror, as an id of Portraits.
func show_pilot(id: String) -> void:
	_face.texture = Portraits.of(id)
	_face.pixel_size = MIRROR_WIDE / _face.texture.get_width()


static func mirror_box() -> AABB:
	return AABB(MIRROR - Vector3(MIRROR_WIDE + 0.2, MIRROR_WIDE + 0.2, 0.2) * 0.5, Vector3(MIRROR_WIDE + 0.2, MIRROR_WIDE + 0.2, 0.3))


# --- Parts and the crane ---

func _add_wall() -> void:
	wall.position = WALL
	wall.rotation.y = -PI * 0.5
	inside.add_child(wall)
	for lamp: SpotLight3D in wall.find_children("*", "SpotLight3D", true, false):
		lamp.light_energy = 2.4
	# A chain hoist whose post stands against the right wall.
	crane.kind = GarageCrane.KINDS.old.merged({"high": 5.1, "foot": Vector3(-5.0, 0, 0.0), "beam": Vector2(-3.6, 3.6), "thick": 0.18}, true)
	crane.rotation.y = PI
	inside.add_child(crane)
	park_crane()


## Nothing hangs from the crane, and its hook is out of the way over the ship's tail.
func park_crane() -> void:
	crane._hook.position.z = -2.7
	crane.pull_up()


## What was too big for the wire. Each part by where its middle is.
func _add_scrap() -> void:
	for one: Array in [
			["engine", "barrel", Vector3(-2.4, 0.62, 7.7), Basis(Vector3.UP, 1.75) * 0.7],
			["nose", "shovel", Vector3(LEFT + 0.35, 2.75, 0.75), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5) * 0.55],
	]:
		var made := MeshInstance3D.new()
		made.mesh = GarageShip.part("%s_%s" % [one[0], one[1]])
		made.material_override = CareerShedWall.old_paint(one[0], one[1])
		var turn: Basis = one[3]
		made.transform = Transform3D(turn, (one[2] as Vector3) - turn * made.mesh.get_aabb().get_center())
		_left.add_child(made)


## The race everybody knows, on a wall nobody sees.
func _add_poster() -> void:
	var at := PlaceKit.facing(Vector3(-2.3, 2.5, BACK - 0.03), Vector3.FORWARD)
	var picture := "res://assets/loading/%s.webp" % str(Career.CUPS[-1].tracks[0])
	if ResourceLoader.exists(picture):
		PlaceKit.picture(inside, load(picture), at, Vector2(1.9, 1.07))
		PlaceKit.words(inside, "GALACTIC GRAND PRIX", at * Transform3D(Basis.IDENTITY, Vector3(0, -0.7, 0.01)), 0.13, Color("d8ccb0"), true)


# --- Outside ---

func _add_outside() -> void:
	for id: String in ["land", "far"]:
		var made := PlaceKit.show(outside, _shape(id), GarageKit.paint(), false)
		made.layers = OUTSIDE
	var sky := SkyBodies.new()
	outside.add_child(sky)
	sky.build([["gas_giant", 10.0, 5.4, 10.5, 0.0], ["small_moon", 3.2, 21.0, -9.0, 0.2]], Vector2(-14, 60), 900)
	moon.light_color = Color("a8c0f0")
	moon.light_energy = 0.75
	moon.light_specular = 0.1
	moon.light_cull_mask = OUTSIDE
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.rotation_degrees = Vector3(-24, 62, 0)
	outside.add_child(moon)


## Where the road runs, this far in front of the gate (m).
static func road_x(away: float) -> float:
	return sin(away * 0.0052) * 46.0 * smoothstep(60.0, 420.0, away)


static func _high(noise: FastNoiseLite, at: Vector2) -> float:
	var far := at.length()
	var beside := absf(at.x - road_x(-at.y)) if at.y < 0.0 else absf(at.x)
	var hills := (noise.get_noise_2dv(at) + 0.28) * lerpf(4.0, 150.0, smoothstep(120.0, 1500.0, far))
	return maxf(hills, -6.0) * smoothstep(9.0, 90.0 + far * 0.12, beside) * smoothstep(12.0, 70.0, far) - 0.06


# --- Shapes ---

static func _shape(id: String) -> Mesh:
	_lock.lock()
	if not _shapes.has(id):
		match id:
			"shed":
				_shapes[id] = _shed_mesh()
			"things":
				_shapes[id] = _things_mesh()
			"left":
				_shapes[id] = _left_mesh()
			"land":
				_shapes[id] = _land_mesh()
			"far":
				_shapes[id] = _far_mesh()
	var made: Mesh = _shapes[id]
	_lock.unlock()
	return made


static func _shed_mesh() -> ArrayMesh:
	var kit := PlaceKit.new()
	var middle := (LEFT + RIGHT) * 0.5
	var peak := Vector3(middle, RIDGE, 0)
	kit.face([Vector3(LEFT, 0, FRONT), Vector3(RIGHT, 0, FRONT), Vector3(RIGHT, 0, BACK), Vector3(LEFT, 0, BACK)], Vector3.UP, FLOOR)
	# Tin at the sides, wood in front and behind.
	kit.face([Vector3(LEFT, 0, FRONT), Vector3(LEFT, EAVES, FRONT), Vector3(LEFT, EAVES, BACK), Vector3(LEFT, 0, BACK)], Vector3.RIGHT, TIN)
	kit.face([Vector3(RIGHT, 0, FRONT), Vector3(RIGHT, EAVES, FRONT), Vector3(RIGHT, EAVES, BACK), Vector3(RIGHT, 0, BACK)], Vector3.LEFT, TIN)
	kit.face([Vector3(LEFT, 0, BACK), Vector3(RIGHT, 0, BACK), Vector3(RIGHT, EAVES, BACK), Vector3(middle, RIDGE, BACK), Vector3(LEFT, EAVES, BACK)], Vector3.FORWARD, WOOD)
	kit.face([Vector3(LEFT, 0, FRONT), Vector3(-GATE.x, 0, FRONT), Vector3(-GATE.x, EAVES, FRONT), Vector3(LEFT, EAVES, FRONT)], Vector3.BACK, WOOD)
	kit.face([Vector3(GATE.x, 0, FRONT), Vector3(RIGHT, 0, FRONT), Vector3(RIGHT, EAVES, FRONT), Vector3(GATE.x, EAVES, FRONT)], Vector3.BACK, WOOD)
	kit.face([Vector3(-GATE.x, GATE.y, FRONT), Vector3(GATE.x, GATE.y, FRONT), Vector3(GATE.x, EAVES, FRONT), Vector3(-GATE.x, EAVES, FRONT)], Vector3.BACK, WOOD)
	kit.face([Vector3(LEFT, EAVES, FRONT), Vector3(RIGHT, EAVES, FRONT), Vector3(middle, RIDGE, FRONT)], Vector3.BACK, WOOD)
	kit.face([Vector3(LEFT, EAVES, FRONT), Vector3(LEFT, EAVES, BACK), Vector3(middle, RIDGE, BACK), Vector3(middle, RIDGE, FRONT)], Vector3(1, -2, 0), ROOF)
	kit.face([Vector3(RIGHT, EAVES, FRONT), Vector3(RIGHT, EAVES, BACK), Vector3(middle, RIDGE, BACK), Vector3(middle, RIDGE, FRONT)], Vector3(-1, -2, 0), ROOF)
	# Posts and what they carry.
	for i in 5:
		var z := lerpf(FRONT + 0.1, BACK - 0.1, i / 4.0)
		kit.box(Vector3(RIGHT - 0.1, EAVES * 0.5, z), Vector3(0.2, EAVES, 0.22), BEAM)
		if i > 0:
			kit.bar(Vector3(RIGHT, EAVES - 0.1, z), peak + Vector3(0, -0.12, z), 0.2, BEAM)
	kit.bar(peak + Vector3(0, -0.2, FRONT), peak + Vector3(0, -0.2, BACK), 0.24, BEAM)
	# The gate: its frame, and two doors that stand open.
	for x: float in [-1.0, 1.0]:
		kit.box(Vector3(x * (GATE.x + 0.12), GATE.y * 0.5, FRONT), Vector3(0.28, GATE.y, 0.3), BEAM)
		var way := Basis(Vector3.UP, -x * 0.4)
		kit.box(Vector3(x * (GATE.x + 0.1), GATE.y * 0.5, FRONT - 0.2) + way * Vector3(0, 0, -1.6), Vector3(0.1, GATE.y - 0.1, 3.2), WOOD.darkened(0.15), PlaceKit.MATTE, way)
		for y: float in [0.5, GATE.y - 0.5]:
			kit.box(Vector3(x * (GATE.x + 0.1), y, FRONT - 0.2) + way * Vector3(-x * 0.08, 0, -1.6), Vector3(0.08, 0.2, 3.1), BEAM, PlaceKit.MATTE, way)
	kit.box(Vector3(0, GATE.y + 0.06, FRONT), Vector3(GATE.x * 2.0 + 0.5, 0.26, 0.3), BEAM)
	return kit.mesh()


## Everything that has gathered in here. It stands along the walls, and nothing on anything else
## that couldn't carry it.
static func _things_mesh() -> ArrayMesh:
	var kit := PlaceKit.new()
	_draw_cabinet(kit)
	_draw_tools(kit)
	_draw_stool(kit)
	return kit.mesh()


## What stands along the left, where the camera is while the ship is being worked on.
static func _left_mesh() -> ArrayMesh:
	var kit := PlaceKit.new()
	for i in 5:
		var z := lerpf(FRONT + 0.1, BACK - 0.1, i / 4.0)
		kit.box(Vector3(LEFT + 0.1, EAVES * 0.5, z), Vector3(0.2, EAVES, 0.22), BEAM)
		if i > 0:
			kit.bar(Vector3(LEFT, EAVES - 0.1, z), Vector3((LEFT + RIGHT) * 0.5, RIDGE - 0.12, z), 0.2, BEAM)
	_draw_lamp(kit)
	_draw_corner(kit)
	_draw_bench(kit)
	return kit.mesh()


## A tin shade on a cable.
static func _draw_lamp(kit: PlaceKit) -> void:
	var way := (LAMP_AIM - LAMP).normalized()
	kit.bar(LAMP - way * 0.3, Vector3(LAMP.x, 5.3, LAMP.z), 0.035, BLACK)
	kit.tube(LAMP - way * 0.42, LAMP - way * 0.2, 0.12, 8, BLACK, PlaceKit.SATIN)
	kit.tube(LAMP - way * 0.2, LAMP + way * 0.12, 0.12, 12, GarageKit.AMBER, PlaceKit.SATIN, 0.36)
	kit.tube(LAMP + way * 0.1, LAMP + way * 0.14, 0.27, 12, Color("ffe2ae"), PlaceKit.glow(2.6))


## What the screen stands on, with its cable.
static func _draw_cabinet(kit: PlaceKit) -> void:
	var at := screen_at()
	var low := SCREEN.y - SCREEN_SIZE.y * 0.5 - 0.21
	kit.to = Transform3D(at.basis, Vector3(SCREEN.x, 0, SCREEN.z) + at.basis * Vector3(0, 0, -0.55))
	kit.box(Vector3(0, low * 0.5, 0), Vector3(2.3, low, 0.95), Color("6d4a32"), PlaceKit.MATTE, Basis.IDENTITY, 0.03)
	for i in 3:
		kit.box(Vector3(0, low * (0.2 + 0.3 * i), 0.48), Vector3(2.1, low * 0.26, 0.04), Color("7d583c"))
		kit.box(Vector3(0, low * (0.2 + 0.3 * i), 0.52), Vector3(0.34, 0.05, 0.05), GarageKit.IRON, PlaceKit.METAL)
	kit.to = Transform3D.IDENTITY


## Drums, crates and planks in the corners beside the gate.
static func _draw_corner(kit: PlaceKit) -> void:
	for at: Vector3 in [Vector3(-4.72, 0, -5.5), Vector3(-4.55, 0, -4.65)]:
		kit.tube(at, at + Vector3(0, 0.95, 0), 0.34, 12, Color("4e6a72"), PlaceKit.SATIN)
		for y: float in [0.3, 0.62]:
			kit.tube(at + Vector3(0, y, 0), at + Vector3(0, y + 0.05, 0), 0.36, 12, Color("43595f"), PlaceKit.SATIN)
	kit.box(Vector3(-4.45, 0.4, -3.3), Vector3(1.0, 0.8, 1.2), Color("7a6242"), PlaceKit.MATTE, Basis(Vector3.UP, 0.12), 0.03)
	kit.box(Vector3(-4.5, 1.03, -3.35), Vector3(0.75, 0.46, 0.85), Color("6a5640"), PlaceKit.MATTE, Basis(Vector3.UP, -0.2), 0.03)
	# Cables that somebody hung up under the roof.
	kit.cable(Vector3(-5.1, 3.7, -4.0), Vector3(LAMP.x, 5.15, LAMP.z), 0.25, 0.035, BLACK)
	kit.cable(Vector3(5.1, 3.6, -4.2), Vector3(0.2, 5.3, -2.6), 0.35, 0.035, BLACK)


## Along the left: shelves with cans, a bench with a vise and a tool chest.
static func _draw_bench(kit: PlaceKit) -> void:
	for y: float in [1.55, 2.3]:
		kit.box(Vector3(LEFT + 0.22, y, -1.4), Vector3(0.42, 0.06, 2.3), Color("8a6a46"))
		for z: float in [-2.45, -0.35]:
			kit.bar(Vector3(LEFT + 0.05, y - 0.32, z), Vector3(LEFT + 0.4, y - 0.02, z), 0.05, BEAM)
	var cans: Array[Color] = [Color("a0402c"), Color("5a7a80"), Color("b08a4a"), Color("6d7478"), Color("4f6a4a"), Color("c9c2ae")]
	for i in 9:
		var at := Vector3(LEFT + 0.24, 1.58 if i < 5 else 2.33, -2.3 + (i % 5) * 0.42 + (0.2 if i > 4 else 0.0))
		if i % 4 == 3:
			kit.box(at + Vector3(0, 0.13, 0), Vector3(0.28, 0.26, 0.3), cans[i % cans.size()], PlaceKit.MATTE, Basis.IDENTITY, 0.02)
		else:
			kit.tube(at, at + Vector3(0, 0.24 + 0.05 * (i % 3), 0), 0.11, 10, cans[i % cans.size()], PlaceKit.SATIN)
	kit.box(Vector3(LEFT + 0.5, 0.92, 2.9), Vector3(0.95, 0.1, 3.0), Color("8a6a46"), PlaceKit.MATTE, Basis.IDENTITY, 0.02)
	for z: float in [1.6, 4.2]:
		for x: float in [0.12, 0.88]:
			kit.box(Vector3(LEFT + x, 0.44, z), Vector3(0.1, 0.88, 0.1), BEAM)
	kit.box(Vector3(LEFT + 0.45, 1.17, 2.2), Vector3(0.5, 0.4, 0.9), Color("a0402c"), PlaceKit.SATIN, Basis.IDENTITY, 0.04)
	kit.box(Vector3(LEFT + 0.7, 1.08, 3.7), Vector3(0.2, 0.22, 0.4), GarageKit.IRON, PlaceKit.METAL)


## A stool in front of the screen, as high as somebody sits on it, and a cup beside it.
static func _draw_stool(kit: PlaceKit) -> void:
	kit.tube(STOOL + Vector3(0, 0.37, 0), STOOL + Vector3(0, 0.45, 0), 0.24, 12, Color("8a6a46"))
	for i in 3:
		var turn := TAU * i / 3.0 + 0.4
		kit.bar(STOOL + Vector3(cos(turn) * 0.12, 0.37, sin(turn) * 0.12), STOOL + Vector3(cos(turn) * 0.26, 0, sin(turn) * 0.26), 0.05, BEAM)
	var cup := STOOL + Vector3(0.1, 0, -0.46)
	kit.tube(cup, cup + Vector3(0, 0.15, 0), 0.06, 10, Color("c9c2ae"), PlaceKit.SATIN)


## Tools and boxes on the right.
static func _draw_tools(kit: PlaceKit) -> void:
	kit.box(Vector3(4.45, 0.32, -5.6), Vector3(0.9, 0.64, 0.8), Color("55635c"), PlaceKit.SATIN, Basis(Vector3.UP, 0.2), 0.04)
	# Tools on the wood beside the gate.
	kit.box(Vector3(4.42, 2.34, FRONT + 0.03), Vector3(1.0, 0.1, 0.05), Color("8a6a46"))
	for i in 4:
		var top := Vector3(4.06 + i * 0.24, 2.34, FRONT + 0.08)
		kit.bar(top, top + Vector3(0, -0.42 + i * 0.05, 0), 0.045, Color("9a9da2"), PlaceKit.METAL)
		kit.box(top, Vector3(0.13, 0.09, 0.04), Color("9a9da2"), PlaceKit.METAL)
	kit.box(Vector3(3.3, 0.24, -3.9), Vector3(0.7, 0.48, 0.5), Color("a0402c"), PlaceKit.SATIN, Basis(Vector3.UP, 0.7), 0.04)


## The land in rings round the shed, each wider than the one before, flat where the road is.
static func _land_mesh() -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.0021
	noise.fractal_octaves = 3
	var around := 96
	var rings := 30
	var spots := PackedVector3Array()
	for r in rings + 1:
		var far := 3.0 * pow(FAR / 3.0, float(r) / rings)
		for a in around:
			var turn := TAU * (a + 0.5 * (r % 2)) / around
			var at := Vector2(cos(turn), sin(turn)) * far
			spots.append(Vector3(at.x, _high(noise, at), at.y))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for r in rings:
		for a in around:
			var b := (a + 1) % around
			var low := r * around
			var high := low + around
			var four: Array[Vector3] = [spots[low + a], spots[low + b], spots[high + b], spots[high + a]]
			for three: Array in [[0, 1, 2], [0, 2, 3]]:
				var normal := (four[three[2]] - four[three[0]]).cross(four[three[1]] - four[three[0]]).normalized()
				for k: int in ([0, 1, 2] if normal.y > 0.0 else [0, 2, 1]):
					points.append(four[three[k]])
					normals.append(normal if normal.y > 0.0 else -normal)
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(LAND)
	var looks := PackedVector2Array()
	looks.resize(points.size())
	looks.fill(PlaceKit.MATTE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = looks
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## The road with its posts, a neighbor's house, and a mast on a hill.
static func _far_mesh() -> ArrayMesh:
	var kit := PlaceKit.new()
	var step := 14.0
	for i in 110:
		var z := 7.0 + i * step
		var a := Vector3(road_x(z), 0.02, -z)
		var b := Vector3(road_x(z + step), 0.02, -z - step)
		kit.face([a + Vector3(-3.6, 0, 0), a + Vector3(3.6, 0, 0), b + Vector3(3.6, 0, 0), b + Vector3(-3.6, 0, 0)], Vector3.UP, ROAD)
		if i % 5 == 2:
			var post := a + Vector3(-6.0, 0, 0)
			kit.bar(post, post + Vector3(0, 5.0, 0), 0.16, BEAM)
			kit.bar(post + Vector3(0, 4.9, 0), post + Vector3(1.5, 4.9, 0), 0.1, BEAM)
			kit.box(post + Vector3(1.5, 4.8, 0), Vector3(0.6, 0.1, 0.3), GarageKit.WARM, PlaceKit.glow(3.0))
	kit.to = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-34, 0, -210))
	kit.box(Vector3(0, 2.0, 0), Vector3(12, 4, 8), WOOD.darkened(0.3))
	kit.cut([Vector2(-6.4, 4), Vector2(6.4, 4), Vector2(0, 7)], Vector3.ZERO, 8.6, ROOF)
	for x: float in [-3.4, 0.0, 3.4]:
		kit.box(Vector3(x, 2.1, 4.02), Vector3(1.5, 1.5, 0.05), GarageKit.WARM, PlaceKit.glow(1.8))
	kit.to = Transform3D.IDENTITY
	return kit.mesh()
