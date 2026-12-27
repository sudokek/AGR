class_name GarageFlagship
extends GarageHall
## The player's flagship, the biggest garage there is: a wide dark command deck with the ship on
## its lit ring, a great window ahead that the planet of the next race fills, and everybody on
## the galleries because of the player. What is outside is GarageFlagshipSpace.
## All of it is in the place's own meters, with the ship at the origin and the window at FRONT.

## As GarageHall.LOOKS. The middle of the window's foot is where the ship flies out.
const DECK := {"at": Vector3(0, 0, 38), "ambient": 0.6, "haze": Vector2(0.0016, 0.0003), "screen_size": 0.36}
const FRONT := -38.0
const BACK := 26.0
## Half as wide as the deck is, how high its roof is, and where the roof starts to lean in.
const HALF := 28.0
const ROOF := 23.0
const LEAN := Vector2(20.0, 16.5)
## The window, half its width and all of its height.
const WINDOW := Vector2(18.0, 19.5)
const GALLERY := 6.9
## Where the player looks from first.
const EYE := Vector3(0, 6.6, 21.0)
const SCREEN_AT := Vector3(20.6, 12.4, -14.0)
const BANNER := Vector2(4.6, 11.4)
const RIBS: Array[float] = [-31.0, -17.0, -3.0, 11.0, 25.0]
const NAVY := Color("222b3c")
const PLATE := Color("36435a")
const ROOF_COLOR := Color("1b2230")
const TRIM := Color("e8b65a")
const COOL := Color("cfe4ff")
const FLOOR_BLUE := Color("2b3446")
const GUESTS: Array[Color] = [Color("6a6f86"), Color("7a6a80"), Color("52707c"), Color("8a8272")]

var _names: Array[Label3D] = []
var _numbers: Array[Label3D] = []
var _space := GarageFlagshipSpace.new()


static func build(what := {}) -> GarageFlagship:
	var made := GarageFlagship.new()
	made.how = DECK
	made._what = what
	var wanted: String = what.get("world", "swamp")
	made.world = wanted if Scenery.LOOKS.has(wanted) else "canyon"
	made.spots = {
		"door": {"eye": EYE, "aim": Vector3(0, 4.7, -4.0), "fov": 49.0, "turn": -0.62, "soft": 4000.0, "tag": Vector3(0, 6.0, -9.0)},
		# Beside the wall, because the screen hangs over it.
		"parts": {"tag": Vector3(-10.0, 4.6, -8.6)},
		"call": {"aim": Vector3(7.24, 2.0, -5.4)},
		"hangar": {"soft": 60.0},
	}
	return made


## Makes the big shapes ahead, on any thread.
static func make_ahead() -> void:
	for id: String in ["deck", "front"]:
		_deck_shape(id)


static func _deck_shape(id: String) -> Mesh:
	var key := "flagship " + id
	_lock.lock()
	var found: Mesh = _kept.get(key)
	_lock.unlock()
	if found:
		return found
	var kit := PlaceKit.new()
	if id == "deck":
		_draw_deck(kit)
	else:
		_draw_front(kit)
	found = kit.mesh()
	_lock.lock()
	_kept[key] = found
	_lock.unlock()
	return found


# --- Light and air ---

func _add_air() -> void:
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = GarageFlagshipSpace.DARK
	paint.sky_horizon_color = Color(0.035, 0.032, 0.085)
	paint.ground_horizon_color = paint.sky_horizon_color
	paint.ground_bottom_color = GarageFlagshipSpace.DARK
	paint.sun_angle_max = 0.0
	air.sky = Sky.new()
	air.sky.sky_material = paint
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("8ea4d0")
	air.ambient_light_energy = how.ambient
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.1
	air.tonemap_white = 1.6
	air.glow_intensity = 0.7
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 0.95
	air.fog_sky_affect = 0.0
	air.fog_light_color = Color("1d2842")
	air.ssao_radius = 1.6
	air.ssao_intensity = 2.4
	air.ssr_max_steps = 48
	air.ssr_fade_in = 0.1
	air.ssr_fade_out = 3.0
	air.volumetric_fog_albedo = Color("b8c8e8")
	air.volumetric_fog_anisotropy = 0.5
	air.volumetric_fog_length = 120.0
	air.volumetric_fog_ambient_inject = 0.1
	air.volumetric_fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = air
	add_child(node)
	sun.light_color = Color("fff2e0")
	sun.light_energy = 1.5
	sun.light_specular = 0.25
	sun.basis = Basis.looking_at(-GarageFlagshipSpace.SUN, Vector3.UP)
	add_child(sun)


func _follow(_id: String) -> void:
	GarageKit.follow(self, air)
	for one in _beams:
		one.visible = not air.volumetric_fog_enabled
	clear_air(_open)


## The sun is only for what is outside, until the ship is out there too.
func clear_air(share: float) -> void:
	super(share)
	sun.light_cull_mask = 0xFFFFF if share > 0.6 else 2


# --- The deck ---

func _add_building() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(HALF * 2.0, BACK - FRONT + 1.0)
	ground.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = GarageKit.FLOOR
	paint.set_shader_parameter("tint", FLOOR_BLUE)
	paint.set_shader_parameter("rough", 0.34)
	ground.material_override = paint
	ground.position.z = (FRONT + BACK) * 0.5
	add_child(ground)
	for id: String in ["deck", "front"]:
		PlaceKit.show(self, _deck_shape(id), GarageKit.paint())
	_add_lamps()


func _add_lamps() -> void:
	var ship := Vector3(0, 1.4, 0)
	GarageKit.lamp(self, Vector3(5.5, 13.0, 9.0), ship, Color("fff2dc"), 14.0, 24.0, 28.0, true, 2.0)
	GarageKit.lamp(self, Vector3(-7.0, 12.5, 4.0), ship, Color("ffe6c0"), 8.0, 22.0, 28.0, false, 1.4)
	GarageKit.lamp(self, Vector3(0.0, 12.0, -10.0), ship, COOL, 10.0, 22.0, 28.0, false, 0.8)
	beam(self, Vector3(5.5, 13.0, 9.0), ship, Color("fff2dc"), 13.0, 22.0, 0.07)
	beam(self, Vector3(-7.0, 12.5, 4.0), ship, Color("ffe6c0"), 12.0, 22.0, 0.06)
	# The planet shines in through the window.
	var glow := GarageKit.lamp(self, Vector3(0, 11.0, FRONT - 8.0), Vector3(0, 0, -4.0), _space.light_of(world), 7.0, 62.0, 48.0, false, 0.4)
	glow.spot_attenuation = 0.6
	glow.light_specular = 0.08
	GarageKit.lamp(self, Vector3(0, 21.5, -20.0), Vector3(0, 0, -20.0), COOL, 5.0, 30.0, 44.0, false, 0.2)
	GarageKit.lamp(self, Vector3(0, 21.5, 14.0), Vector3(0, 0, 14.0), COOL, 5.0, 30.0, 54.0, false, 0.2)
	GarageKit.lamp(self, Vector3(0, 19.0, 6.0), Vector3(0, 5.0, BACK), Color("bcd2ff"), 5.0, 34.0, 50.0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-24.0, -5.0, 14.0]:
			GarageKit.lamp(self, Vector3(side * 13.0, 19.5, z), Vector3(side * 26.0, 5.0, z), Color("bcd2ff"), 6.0, 30.0, 52.0, false, 0.2)


## Walls, roof, galleries and the lines of light that lead to the window.
static func _draw_deck(kit: PlaceKit) -> void:
	var long := BACK - FRONT
	var middle := (BACK + FRONT) * 0.5
	var outline: Array[Vector2] = [Vector2(-HALF, 0), Vector2(-HALF, LEAN.y), Vector2(-LEAN.x, ROOF), Vector2(LEAN.x, ROOF), Vector2(HALF, LEAN.y), Vector2(HALF, 0)]
	for i in outline.size() - 1:
		var way := (outline[i + 1] - outline[i]).normalized()
		var out := Vector2(-way.y, way.x)
		var at := (outline[i] + outline[i + 1]) * 0.5 + out
		kit.box(Vector3(at.x, at.y, middle), Vector3((outline[i + 1] - outline[i]).length() + 1.6, 2.0, long), NAVY if i in [0, 4] else ROOF_COLOR, PlaceKit.MATTE, Basis(Vector3(way.x, way.y, 0), Vector3(out.x, out.y, 0), Vector3.BACK))
		for z in RIBS:
			kit.bar(Vector3(outline[i].x, outline[i].y, z), Vector3(outline[i + 1].x, outline[i + 1].y, z), 1.5, PLATE, PlaceKit.SATIN, 1.5)
	kit.box(Vector3(0, ROOF * 0.5, BACK + 0.5), Vector3(HALF * 2.0 + 2.0, ROOF + 2.0, 1.0), NAVY)
	for side: float in [-1.0, 1.0]:
		_draw_side(kit, side, long, middle)
		# From the ring to the window, and in the roof.
		var from := -5.8
		kit.box(Vector3(side * 4.9, 0.012, (from + FRONT) * 0.5), Vector3(0.18, 0.024, from - FRONT), TRIM, PlaceKit.glow(2.2))
		kit.box(Vector3(side * 9.0, ROOF - 0.9, middle), Vector3(1.0, 0.3, long - 2.0), Color("e4ecfa"), PlaceKit.glow(1.7))
		kit.box(Vector3(side * 9.0, ROOF - 0.6, middle), Vector3(1.8, 0.5, long - 1.4), GarageKit.DEEP)


## One side: pillars with a line of light, a gallery with its rail, and calm panels between.
static func _draw_side(kit: PlaceKit, side: float, long: float, middle: float) -> void:
	var edge := HALF - 5.4
	kit.box(Vector3(side * (HALF - 2.7), GALLERY - 0.4, middle), Vector3(5.4, 0.8, long), Color("2b3446"), PlaceKit.SATIN)
	kit.box(Vector3(side * (edge - 0.03), GALLERY - 0.4, middle), Vector3(0.1, 0.3, long - 0.2), TRIM, PlaceKit.glow(1.0))
	kit.box(Vector3(side * (HALF - 2.4), GALLERY - 0.84, middle), Vector3(0.5, 0.1, long - 2.0), Color("ffe9c8"), PlaceKit.glow(1.5))
	kit.box(Vector3(side * (edge + 0.15), GALLERY + 1.05, middle), Vector3(0.12, 0.1, long), Color("8c96a8"), PlaceKit.SATIN)
	for i in 23:
		kit.box(Vector3(side * (edge + 0.15), GALLERY + 0.5, FRONT + 1.0 + i * 2.8), Vector3(0.06, 1.05, 0.06), Color("59616f"), PlaceKit.SATIN)
	for i in RIBS.size():
		var z := RIBS[i]
		kit.box(Vector3(side * (HALF - 0.9), 3.05, z), Vector3(1.8, 6.1, 2.0), PLATE, PlaceKit.SATIN)
		kit.box(Vector3(side * (HALF - 1.83), 3.05, z), Vector3(0.08, 4.4, 0.18), COOL, PlaceKit.glow(1.9))
		kit.box(Vector3(side * (HALF - 0.8), 12.0, z), Vector3(0.12, 7.0, 0.18), COOL, PlaceKit.glow(1.6))
		if i > 0:
			var between := (z + RIBS[i - 1]) * 0.5
			for span: Vector2 in [Vector2(3.0, 4.2), Vector2(12.0, 7.0)]:
				kit.box(Vector3(side * (HALF - 0.05), span.x, between), Vector3(0.3, span.y, 9.6), Color("2b364a"), PlaceKit.SATIN, Basis.IDENTITY, 0.1)


## The wall with the window, the places of the crew at its foot, and the bow deck beyond it.
static func _draw_front(kit: PlaceKit) -> void:
	var w := WINDOW.x
	var h := WINDOW.y
	var cut := 5.0
	var top := ROOF + 2.0
	var wide := HALF + 2.0
	var z := FRONT - 0.5
	kit.cut([Vector2(-wide, -1), Vector2(-w, -1), Vector2(-w, h - cut), Vector2(-w + cut, h), Vector2(-w + cut, top), Vector2(-wide, top)], Vector3(0, 0, z), 1.0, NAVY)
	kit.cut([Vector2(wide, -1), Vector2(wide, top), Vector2(w - cut, top), Vector2(w - cut, h), Vector2(w, h - cut), Vector2(w, -1)], Vector3(0, 0, z), 1.0, NAVY)
	kit.box(Vector3(0, (h + top) * 0.5, z), Vector3((w - cut) * 2.0 + 0.1, top - h, 1.0), NAVY)
	var edge: Array[Vector3] = [Vector3(-w, 0, FRONT), Vector3(-w, h - cut, FRONT), Vector3(-w + cut, h, FRONT), Vector3(w - cut, h, FRONT), Vector3(w, h - cut, FRONT), Vector3(w, 0, FRONT)]
	for i in edge.size() - 1:
		kit.bar(edge[i], edge[i + 1], 0.9, PLATE, PlaceKit.SATIN, 0.9)
		kit.bar(edge[i] + Vector3(0, 0, 0.5), edge[i + 1] + Vector3(0, 0, 0.5), 0.16, TRIM, PlaceKit.glow(1.8), 0.16)
	for side: float in [-1.0, 1.0]:
		# Thin ribs, so that it reads as a window. The middle is where the ship leaves.
		kit.box(Vector3(side * 9.6, h * 0.5, FRONT - 0.1), Vector3(0.3, h, 0.5), Color("8c96a8"), PlaceKit.SATIN)
		kit.box(Vector3(side * 13.8, 0.4, FRONT - 0.1), Vector3(8.4, 0.8, 0.6), PLATE, PlaceKit.SATIN)
		kit.box(Vector3(side * 13.8, 0.84, FRONT - 0.05), Vector3(8.4, 0.08, 0.7), TRIM, PlaceKit.glow(0.9))
		for x: float in [14.4, 17.0]:
			_draw_console(kit, Vector3(side * x, 0, FRONT + 2.2))
	kit.box(Vector3(0, 0.014, FRONT), Vector3(18.9, 0.028, 0.2), TRIM, PlaceKit.glow(1.8))
	# The bow deck, which points at the planet.
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	kit.cut([Vector2(-9.0, 0), Vector2(9.0, 0), Vector2(8.0, 22), Vector2(3.6, 40), Vector2(-3.6, 40), Vector2(-8.0, 22)], Vector3(0, -0.62, FRONT - 0.6), 1.2, Color("2a3344"), PlaceKit.SATIN, flat)
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = [Vector3(side * 8.8, 0.02, FRONT - 1.0), Vector3(side * 7.8, 0.02, FRONT - 22.4), Vector3(side * 3.5, 0.02, FRONT - 40.2)]
		for i in 2:
			kit.bar(line[i], line[i + 1], 0.22, TRIM, PlaceKit.glow(2.4), 0.12)


## A desk with two screens. Whoever sits at it looks out of the window.
static func _draw_console(kit: PlaceKit, at: Vector3) -> void:
	kit.box(at + Vector3(0, 0.42, 0), Vector3(1.9, 0.84, 0.7), PLATE, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.box(at + Vector3(0, 0.92, 0.05), Vector3(1.8, 0.06, 0.8), GarageKit.DEEP, PlaceKit.SATIN)
	for x: float in [-0.44, 0.44]:
		kit.box(at + Vector3(x, 1.22, -0.2), Vector3(0.8, 0.5, 0.05), GarageKit.DEEP, PlaceKit.SATIN)
		kit.box(at + Vector3(x, 1.22, -0.17), Vector3(0.72, 0.42, 0.02), Color("7ab8f0"), PlaceKit.glow(1.1))
	kit.box(at + Vector3(0, 0.25, 1.15), Vector3(0.6, 0.5, 0.6), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(at + Vector3(0, 0.85, 1.5), Vector3(0.6, 0.9, 0.1), GarageKit.DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.03)


func _add_outside() -> void:
	add_child(_space)
	_space.build(world, _what.get("teams", []))


func _add_teams() -> void:
	pass


func _add_traffic() -> void:
	pass


# --- Whose ship it is ---

## Everything in the player's colors. The place calls it before the people are drawn.
func furnish(place: GaragePlace) -> void:
	for side: float in [-1.0, 1.0]:
		_add_name_cloth(Vector3(side * 21.0, 13.9, FRONT + 0.7))
	var suit := place.color.lerp(Color.WHITE, 0.12)
	for side: float in [-1.0, 1.0]:
		# The crew lines up along the way out, short of where the other ships are looked at from.
		for i in 3:
			_stand(PlacePeople.Pose.STAND, Vector3(side * 7.8, 0, -9.0 - i * 1.6), Vector3(-side, 0, 0.5), suit)
		for x: float in [14.4, 17.0]:
			_stand(PlacePeople.Pose.SIT, Vector3(side * x, 0.02, FRONT + 3.4), Vector3.FORWARD, suit)
		_add_guests(side, place.color)
	people.walk(to_hall(Vector3(-19.5, 0, 14.0)), to_hall(Vector3(-19.5, 0, -26.0)), suit, 1.1, 0.2)
	# Close enough that they never pass in front of the cloths and the screens.
	place._add_drone(Vector3(0, 8.6, -2.0), 4.6, 0.16)
	place._add_drone(Vector3(0, 10.2, -3.0), 5.4, -0.12)


func _stand(pose: PlacePeople.Pose, at: Vector3, way: Vector3, suit: Color, size := 1.0) -> void:
	people.add(pose, to_hall(at), way, suit, size)


## Guests at the rail, in small groups, with nobody where the screen hangs or behind the cups.
func _add_guests(side: float, yours: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6 if side < 0.0 else 9
	for group: float in [-34.5, -27.5, -21.0, -9.0, 4.6, 13.0]:
		var z := group
		for i in 3 + rng.randi() % 2:
			z += rng.randf_range(0.85, 1.25)
			var suit: Color = yours if rng.randf() < 0.3 else GUESTS[rng.randi() % GUESTS.size()]
			var at := Vector3(side * (HALF - 4.6 + rng.randf_range(0.0, 0.5)), GALLERY, z)
			_stand(PlacePeople.Pose.CHEER if rng.randf() < 0.3 else PlacePeople.Pose.STAND, at, -at, suit, rng.randf_range(0.94, 1.06))


## The player's own cloth on the wall beside the window: their number and the ship's name.
func _add_name_cloth(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var kit := PlaceKit.new()
	cloth(kit, BANNER, Color(0.9, 0.9, 0.9), Vector2(0.8, 0.1))
	kit.box(Vector3(0, -1.5, 0.08), Vector3(BANNER.x * 0.7, 0.1, 0.03), Color.WHITE)
	GarageKit.put(kit, node)
	_numbers.append(PlaceKit.words(node, "", Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.1)), 2.5, Color.WHITE, true))
	_names.append(PlaceKit.words(node, "", Transform3D(Basis.IDENTITY, Vector3(0, -2.7, 0.1)), 1.0, Color.WHITE, true))
	GarageKit.lamp(node, Vector3(0, -6.0, 9.0), Vector3(0, 0.5, 0), Color("fff4e4"), 7.0, 22.0, 40.0)


func wear(called: String, plate: String) -> void:
	for label in _numbers:
		label.text = plate
	# A long name takes two lines, and gets smaller so that it stays on the cloth.
	var lines := called
	if called.length() > 8:
		var gap := called.rfind(" ", 9)
		if gap > 0:
			lines = called.substr(0, gap) + "\n" + called.substr(gap + 1)
	var longest := 1
	for line in lines.split("\n"):
		longest = maxi(longest, line.length())
	for label in _names:
		label.text = lines
		label.pixel_size = minf(1.0, 5.2 / longest) / 70.0


# --- The screens ---

## A little farther back, so that the names around it stay off its frame.
func screen_pose(fov := 40.0) -> Dictionary:
	var pose := super(fov)
	var aim: Vector3 = pose.aim
	var eye: Vector3 = pose.eye
	pose.eye = aim + (eye - aim) * 1.08
	return pose


func screen_tag() -> Vector3:
	return SCREEN_AT + Vector3(0, SCREEN.y * 0.5 * float(how.screen_size) + 1.1, 0)


func screen_place() -> Transform3D:
	return _screen_at(1.0)


func _screen_at(side: float) -> Transform3D:
	var at := SCREEN_AT * Vector3(side, 1, 1)
	var to := EYE - at
	return PlaceKit.facing(at, Vector3(to.x, to.y * 0.6, to.z).normalized())


## One on each side with the same broadcast. The right one is the one to walk up to.
func _add_screen(picture: Texture2D) -> void:
	for side: float in [-1.0, 1.0]:
		var node := Node3D.new()
		node.transform = _screen_at(side)
		node.scale = Vector3.ONE * float(how.screen_size)
		add_child(node)
		var kit := PlaceKit.new()
		kit.box(Vector3(0, 0, -0.7), Vector3(SCREEN.x + 1.2, SCREEN.y + 1.2, 1.2), GarageKit.DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.2)
		for y: float in [-1.0, 1.0]:
			kit.box(Vector3(0, y * (SCREEN.y * 0.5 + 0.68), -0.3), Vector3(SCREEN.x + 1.4, 0.18, 0.9), TRIM, PlaceKit.glow(1.1))
		for x: float in [-11.0, 11.0]:
			kit.bar(Vector3(x, SCREEN.y * 0.5, -0.8), Vector3(x, SCREEN.y * 0.5 + 24.0, -0.8), 0.4, PLATE, PlaceKit.SATIN)
		GarageKit.put(kit, node)
		PlaceKit.picture(node, picture, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)), SCREEN, 1.1)
		screen = node
