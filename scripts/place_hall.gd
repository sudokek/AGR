class_name PlaceHall
extends Node3D
## A place for a menu to stand in, made of boxes and lamps: a hall of the station the races are
## shown from, with a door to the outside. BAY and ARRIVAL are the two there are: a calm
## workshop with one ship over a pad of light, and the big hall where everybody comes in, with
## steps of pads for 32 ships, a big screen and stands full of people. The door is at the back
## (-z), whoever looks stands towards +z, and the floor is at y 0.
##
## It brings its own air, lamps and shadows and keeps to the graphics settings by itself, so
## the scene it goes into needs no WorldEnvironment and no sun. Its meshes are made once and
## kept, and Loader makes them ahead.

const HAZE := preload("res://shaders/place_haze.gdshader")
const FLOOR := preload("res://shaders/place_floor.gdshader")
const STEEL := Color("4a5160")
const DARK := Color("262a34")
const DEEP := Color("15171c")
const LIGHT := Color("dfe8f5")
const WARM := Color("ffd9a0")
const AMBER := Color("d8a030")
const FREE := Color("5a6a86")
## Firms that pay for it all, every one of them made up.
const FIRMS: Array[String] = ["VARNHOLT", "OSSEN HULLS", "TAVRIK FUEL", "HALVANE", "DRAYL", "KORVESS"]
const FIRM_COLORS: Array[Color] = [Color("e8c25a"), Color("d8dde6"), Color("e0603a"), Color("5ac8b8"), Color("b06ae0"), Color("6aa0f0")]

## wide, high: how big it is, back and front: where it ends (m). scale: how heavy its ribs
## are. door: how wide and high that is, no door without it. wall, floor: their colors.
## air: the color of the light that is everywhere, and dark: how little there is of it.
## haze: how thick the air is, with "Light in the air" on. sun: the light through the door: color, how bright, and which
## way it falls. planet: how big it is (degrees), how high and how far to the right.
const BAY := {
	"id": "bay", "wide": 38.0, "high": 17.0, "back": -19.0, "front": 25.0, "scale": 0.4, "ribs": 6.5, "door": Vector2(26.0, 12.4), "lane": 0.0, "plate": 3.0,
	"wall": Color("2c313d"), "floor": Color("565b66"), "air": Color("7f95c0"), "dark": 0.66, "haze": 0.012,
	"sun": [Color("ffc890"), 1.6, Vector3(0.30, -0.34, 1.0)], "planet": Vector3(20.0, 2.0, 5.0), "workshop": true,
}
const ARRIVAL := {
	"id": "arrival", "wide": 156.0, "high": 56.0, "back": -72.0, "front": 62.0, "scale": 1.0, "ribs": 19.0, "door": Vector2(98.0, 31.0), "lane": 0.0, "plate": 6.0,
	"wall": Color("262b38"), "floor": Color("5a5f6a"), "air": Color("8fa4d0"), "dark": 0.6, "haze": 0.0035,
	"sun": [Color("ffc48a"), 2.6, Vector3(-0.2, -0.5, 1.0)], "planet": Vector3(30.0, 4.0, 9.0), "fan": true, "stands": true,
}
## The pads stand on four steps round a point in front of them: how far away each step is, how
## high, and how many pads are on it. PAD_FILL is the order they are taken in.
const FAN_AT := 34.0
const FAN_RADII: Array[float] = [34.0, 44.0, 54.0, 64.0]
const FAN_HIGH: Array[float] = [0.4, 2.8, 5.2, 7.6]
const FAN_PADS: Array[int] = [5, 7, 9, 11]
const FAN_APART := 8.2
const FAN_END := 0.73
const PAD := 3.1
## Rows in the stands, and how far one is behind and above the next (m).
const STAND_ROWS := Vector2i(9, 6)
const STAND_STEP := Vector2(1.5, 0.86)
const SEAT := 1.04

static var _kept := {}
static var _lock := Mutex.new()
static var _cone: ArrayMesh

var how := {}
## What everything that glows in the place's own color is painted with, see tint().
var paint := ShaderMaterial.new()
var air := Environment.new()
var sun := DirectionalLight3D.new()
var people := PlacePeople.new()
## Where the middle of the ship is in the workshop.
var spot := Vector3(0.0, 3.6, 0.0)
var _haze := ShaderMaterial.new()
## Stands in for the sun where shadows are off, as that would then shine through the walls.
var _door_light: SpotLight3D
## Lamps that throw shadows, unless the settings are against it.
var _shadowed: Array[Light3D] = []
var _screens: Array[MeshInstance3D] = []
var _pads: MultiMesh
var _light: RoomLight
## Whether it takes a few frames to build itself instead of doing it all in one, and whether it is
## there.
var slowly := false
var built := false
var _banners: Array[Node3D] = []
## Whose banners hang in the big hall until others are put up.
const FIRST_BANNERS: Array[String] = ["artemis_01", "zeus_01", "nike_01", "athena_01", "apollo_01", "poseidon_01"]


## Makes one of the two: PlaceHall.BAY or PlaceHall.ARRIVAL.
static func make(which: Dictionary) -> PlaceHall:
	var hall := PlaceHall.new()
	hall.how = which
	return hall


## Makes the meshes of both, which takes the longest. For another thread, before they are needed.
static func make_ahead() -> void:
	for which: Dictionary in [BAY, ARRIVAL]:
		for part: String in _shapes(which):
			_shape(which, part)
	for pose: int in PlacePeople.Pose.values():
		PlacePeople.person(pose)


func _ready() -> void:
	# Nothing here moves with the physics.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	paint.shader = PlaceKit.SURFACE
	_haze.shader = HAZE
	add_child(people)
	var steps: Array[Callable] = [_add_air]
	for part: String in _shapes(how):
		steps.append(_add_shape.bind(part))
	steps.append(_add_floor)
	if how.has("door"):
		steps.append(_add_outside)
	if how.has("workshop"):
		steps.append(_furnish_workshop)
	if how.has("fan"):
		steps.append_array([_furnish_arrival, _light_arrival, _add_beams, screen.bind(PlaceKit.facing(Vector3(0, 41.6, -66.0), Vector3(0, -0.2, 1)), 36.0)])
		for n in 4:
			steps.append(_name_stand.bind(n))
		for i in FIRST_BANNERS.size():
			steps.append(_hang_banner.bind(i, FIRST_BANNERS[i]))
		steps.append(_add_cameras)
	steps.append_array([people.finish, _add_light])
	if not slowly:
		for step in steps:
			step.call()
	elif not await ToCard.one_by_one(self, steps, true):
		return
	built = true


func _add_shape(part: String) -> void:
	PlaceKit.show(self, _shape(how, part), paint, part not in ["outside", "road"])


func _add_light() -> void:
	Settings.changed.connect(_follow)
	_follow("")
	var room := AABB(Vector3(-float(how.wide) * 0.5, 0, how.back), Vector3(how.wide, how.high, float(how.front) - float(how.back)))
	_light = RoomLight.open(self, how.id, room, room, Vector3(0, float(how.high) * 0.4, 8.0 * float(how.scale)), 6.0 if how.has("fan") else 3.0)


# --- What is kept ---

## Every mesh of a hall by name, with what makes it.
static func _shapes(which: Dictionary) -> Dictionary:
	var all := {"shell": _shell}
	if which.has("door"):
		all.merge({"door": _door, "outside": _platform, "road": _road})
	if which.has("workshop"):
		all.merge({"pad": _ship_pad, "crane": _crane, "workshop": _workshop})
	if which.has("fan"):
		all.merge({"steps": _steps, "roof": _stage_roof, "press": _press})
	if which.has("stands"):
		all.stands = _stands
	return all


static func _shape(which: Dictionary, part: String) -> ArrayMesh:
	var id := "%s %s %d" % [which.get("id", ""), part, which.hash()]
	return _keep(id, func() -> ArrayMesh:
		var kit := PlaceKit.new()
		_shapes(which)[part].call(kit, which)
		return kit.mesh())


static func _keep(id: String, make_it: Callable) -> Mesh:
	_lock.lock()
	var found: Mesh = _kept.get(id)
	_lock.unlock()
	if found == null:
		found = make_it.call()
		_lock.lock()
		_kept[id] = found
		_lock.unlock()
	return found


# --- Light and air ---

func _add_air() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("060818")
	sky.sky_horizon_color = Color("262052")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_top_color
	sky.sky_curve = 0.4
	sky.ground_curve = 0.4
	sky.sun_angle_max = 0.0
	air.sky = Sky.new()
	air.sky.sky_material = sky
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = how.air
	air.ambient_light_energy = 1.0 - float(how.dark)
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.1
	air.tonemap_white = 1.6
	air.glow_intensity = 0.7
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 0.95
	air.fog_light_color = (how.air as Color).darkened(0.72)
	air.fog_density = 0.0016
	air.fog_sky_affect = 0.0
	air.ssao_radius = 1.6
	air.ssao_intensity = 2.4
	air.ssil_radius = 8.0
	air.ssil_intensity = 0.8
	air.ssr_max_steps = 40
	air.ssr_fade_in = 0.1
	air.ssr_fade_out = 3.0
	air.volumetric_fog_density = 0.0
	air.volumetric_fog_anisotropy = 0.55
	air.volumetric_fog_length = (float(how.front) - float(how.back)) * 1.2
	air.volumetric_fog_ambient_inject = 0.1
	air.volumetric_fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	# Haze only fills the hall, or everything outside would drown in it.
	var haze := FogVolume.new()
	haze.size = Vector3(how.wide, how.high, float(how.front) - float(how.back))
	haze.position = Vector3(0, float(how.high) * 0.5, (float(how.front) + float(how.back)) * 0.5)
	var thick := FogMaterial.new()
	thick.density = how.haze
	thick.albedo = (how.air as Color).lerp(Color.WHITE, 0.5)
	thick.edge_fade = 0.02
	haze.material = thick
	add_child(haze)
	if not how.has("door"):
		return
	sun.light_color = how.sun[0]
	sun.light_energy = how.sun[1]
	sun.light_specular = 0.3
	# It comes straight at whoever looks, which the haze makes much of.
	sun.light_volumetric_fog_energy = 0.3
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.shadow_blur = 1.6
	# The walls that stand in its way are as far off as this.
	sun.directional_shadow_pancake_size = float(how.front) - float(how.back)
	sun.directional_shadow_max_distance = (float(how.front) - float(how.back)) * 1.3
	sun.basis = Basis.looking_at(how.sun[2], Vector3.UP)
	add_child(sun)
	var way := (how.sun[2] as Vector3).normalized()
	var door := Vector3(0.0, how.door.y * 0.5, how.back)
	var off := float(how.door.x) * 1.6
	_door_light = SpotLight3D.new()
	_door_light.light_color = how.sun[0]
	_door_light.light_energy = float(how.sun[1]) * 2.0
	_door_light.spot_range = off + (float(how.front) - float(how.back)) * 0.55
	_door_light.spot_angle = 20.0
	_door_light.spot_attenuation = 0.5
	_door_light.position = door - way * off
	_door_light.basis = sun.basis
	add_child(_door_light)


## Puts the graphics settings into effect here, whenever one changes.
func _follow(_id: String) -> void:
	air.glow_enabled = Settings.of("glow")
	air.fog_enabled = Settings.of("fog")
	air.ssao_enabled = Settings.of("occlusion")
	air.ssil_enabled = Settings.of("bounce") == "ultra"
	air.ssr_enabled = Settings.of("reflections")
	air.volumetric_fog_enabled = Settings.of("shafts")
	for key: String in ["adjustment_enabled", "adjustment_brightness", "adjustment_saturation", "adjustment_contrast"]:
		air.set(key, Settings.world.get(key))
	_haze.set_shader_parameter("share", 0.45 if air.volumetric_fog_enabled else 1.0)
	var shadows: bool = Settings.of("shadows") > 0
	for light in _shadowed:
		light.shadow_enabled = shadows
	if _door_light:
		sun.shadow_enabled = shadows
		sun.visible = shadows
		_door_light.visible = not shadows


## The color of everything that glows for whoever the place belongs to: strips, rings, seams.
func tint(color: Color) -> void:
	paint.set_shader_parameter("tint", color)
	RoomLight.tinted()


## A lamp at `at` that shines on `aim`. `wide` is half its angle (degrees), `haze` how much of
## its beam can be seen in the air (0 to 1), and only a few should have a shadow.
func lamp(at: Vector3, aim: Vector3, color: Color, energy: float, reach: float, wide: float, haze := 0.0, shadow := false) -> SpotLight3D:
	var made := SpotLight3D.new()
	made.light_color = color
	made.light_energy = energy
	made.spot_range = reach
	made.spot_angle = wide
	made.spot_attenuation = 0.8
	made.spot_angle_attenuation = 1.2
	made.light_volumetric_fog_energy = haze * 2.0
	made.transform = _aimed(at, aim)
	add_child(made)
	if shadow:
		_shadowed.append(made)
		made.shadow_enabled = Settings.of("shadows") > 0
		made.shadow_blur = 1.5
	if haze > 0.0:
		beam(at, aim, color, reach * 0.9, wide * 0.8, haze)
	return made


## Only the haze a lamp lights up: from `at` towards `aim`, so long, `wide` half its angle, and
## `swing` how far it swings (radians), how fast, and where in it it starts.
func beam(at: Vector3, aim: Vector3, color: Color, long: float, wide: float, strength := 0.2, swing := Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = _beam_mesh()
	made.material_override = _haze
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var end := long * tan(deg_to_rad(wide))
	made.transform = _aimed(at, aim).scaled_local(Vector3(end, end, long))
	made.extra_cull_margin = long if swing.x > 0.0 else 0.0
	made.set_instance_shader_parameter("color", color)
	made.set_instance_shader_parameter("strength", strength)
	made.set_instance_shader_parameter("swing", swing)
	add_child(made)
	return made


static func _aimed(at: Vector3, aim: Vector3) -> Transform3D:
	var way := aim - at
	return Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.FORWARD), at)


## A cone from the origin along -z, 1 m long and 1 m wide at its end.
static func _beam_mesh() -> ArrayMesh:
	if _cone:
		return _cone
	const SIDES := 20
	const RINGS := 6
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for ring in RINGS:
		for side in SIDES:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var t := float(ring + corner.y) / RINGS
				var a := TAU * (side + corner.x) / SIDES
				points.append(Vector3(cos(a) * lerpf(0.05, 1.0, t), sin(a) * lerpf(0.05, 1.0, t), -t))
				normals.append(Vector3(cos(a), sin(a), 0.95).normalized())
				uvs.append(Vector2(0.0, t))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	_cone = ArrayMesh.new()
	_cone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _cone


# --- The building ---

func _add_floor() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(how.wide, float(how.front) - float(how.back))
	ground.mesh = plane
	var look := ShaderMaterial.new()
	look.shader = FLOOR
	look.set_shader_parameter("tint", how.floor)
	look.set_shader_parameter("lane", how.lane)
	look.set_shader_parameter("plate", how.plate)
	ground.material_override = look
	ground.position = Vector3(0, 0, (float(how.front) + float(how.back)) * 0.5)
	add_child(ground)


## Walls and a roof, each a slab outside the ribs so that no light gets past them.
static func _shell(kit: PlaceKit, which: Dictionary) -> void:
	var w: float = which.wide * 0.5
	var h: float = which.high
	var s: float = which.scale
	var back: float = which.back
	var front: float = which.front
	var long := front - back
	var middle := (front + back) * 0.5
	var wall: Color = which.wall
	var outline: Array[Vector2] = [Vector2(-w, 0), Vector2(-w, h * 0.58), Vector2(-w * 0.7, h), Vector2(w * 0.7, h), Vector2(w, h * 0.58), Vector2(w, 0)]
	for i in outline.size() - 1:
		var way := (outline[i + 1] - outline[i]).normalized()
		var out := Vector2(-way.y, way.x)
		var at := (outline[i] + outline[i + 1]) * 0.5 + out * 4.6 * s
		kit.box(Vector3(at.x, at.y, middle), Vector3(outline[i].distance_to(outline[i + 1]) + 9.0 * s, 8.0 * s, long + 8.0 * s), wall if i != 2 else wall.darkened(0.35), PlaceKit.MATTE, Basis(Vector3(way.x, way.y, 0), Vector3(out.x, out.y, 0), Vector3.BACK))
	kit.box(Vector3(0, h * 0.5, front + 0.5), Vector3(w * 2.0, h + 2.0, 1.0), wall)
	if not which.has("door"):
		kit.box(Vector3(0, h * 0.5, back - 0.5), Vector3(w * 2.0, h + 2.0, 1.0), wall)
	# Ribs that carry the roof, with a truss between them.
	var ribs := int(long / float(which.ribs))
	var low := h - 6.5 * s
	var steel := STEEL.darkened(0.25)
	for n in ribs + 1:
		var z := back + 4.0 * s + (long - 8.0 * s) * n / ribs
		for i in outline.size() - 1:
			kit.bar(Vector3(outline[i].x, outline[i].y, z), Vector3(outline[i + 1].x, outline[i + 1].y, z), 1.7 * s, steel, PlaceKit.SATIN, 1.1 * s)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * (w - 1.4 * s), 6.0 * s, z), Vector3(2.8, 12.0, 2.6) * s, steel.darkened(0.15), PlaceKit.SATIN, Basis.IDENTITY, 0.25 * s)
			kit.box(Vector3(side * (w - 2.85 * s), 5.0 * s, z), Vector3(0.12, 6.0, 0.35) * s, LIGHT, PlaceKit.glow(1.1))
			# Plates on the wall between them.
			if n < ribs:
				var gap := (long - 8.0 * s) / ribs
				for k in 2:
					var high := h * (0.17 if k == 0 else 0.42)
					kit.box(Vector3(side * (w - 0.25 * s), high, z + gap * 0.5), Vector3(0.7 * s, h * 0.2, gap * 0.72), wall.lightened(0.05 + 0.04 * ((n + k) % 2)), PlaceKit.SATIN, Basis.IDENTITY, 0.2 * s)
		var across := (w * 0.7 + 1.0)
		kit.bar(Vector3(-across, low, z), Vector3(across, low, z), 0.8 * s, steel, PlaceKit.SATIN)
		var steps := 11
		var each := across * 2.0 / steps
		for k in steps:
			var x := -across + k * each
			kit.bar(Vector3(x, low, z), Vector3(x + each * 0.5, h, z), 0.35 * s, steel)
			kit.bar(Vector3(x + each * 0.5, h, z), Vector3(x + each, low, z), 0.35 * s, steel)
		# Lamps along the roof.
		if n < ribs:
			var gap := (long - 8.0 * s) / ribs
			for x: float in [-w * 0.46, w * 0.46]:
				kit.box(Vector3(x, low - 0.9 * s, z + gap * 0.5), Vector3(1.6 * s, 0.4 * s, gap * 0.6), LIGHT, PlaceKit.glow(1.5))
				kit.box(Vector3(x, low - 0.5 * s, z + gap * 0.5), Vector3(2.4 * s, 0.5 * s, gap * 0.64), DEEP)
	# A gallery and pipes along the walls.
	for side: float in [-1.0, 1.0]:
		var rail := side * (w - 5.4 * s)
		var floor_at := h * 0.62 if which.has("stands") else h * 0.55
		kit.box(Vector3(side * (w - 3.0 * s), floor_at, middle), Vector3(5.0 * s, 0.35 * s, long), steel)
		kit.bar(Vector3(rail, floor_at + 1.2 * s, back), Vector3(rail, floor_at + 1.2 * s, front), 0.12 * s, STEEL)
		kit.bar(Vector3(rail, floor_at + 0.7 * s, back), Vector3(rail, floor_at + 0.7 * s, front), 0.08 * s, STEEL)
		kit.box(Vector3(side * (w - 5.5 * s), floor_at - 0.1 * s, middle), Vector3(0.1 * s, 0.16 * s, long), WARM, PlaceKit.tinted(1.0))
		for i in int(long / (6.0 * s)):
			kit.bar(Vector3(rail, floor_at, back + i * 6.0 * s), Vector3(rail, floor_at + 1.2 * s, back + i * 6.0 * s), 0.1 * s, STEEL)
		for k in 2:
			var up := floor_at + (4.0 + k * 1.6) * s
			kit.tube(Vector3(side * (w - 1.3 * s), up, back), Vector3(side * (w - 1.3 * s), up, front), 0.5 * s, 8, STEEL.lerp(Color("7a5a3a"), 0.4 * k), PlaceKit.SATIN)


## The wall round the opening, with cut corners, a bright edge that draws it from far away,
## and the two halves of the door slid aside.
static func _door(kit: PlaceKit, which: Dictionary) -> void:
	var s: float = which.scale
	var w: float = which.door.x * 0.5
	var h: float = which.door.y
	var cut := minf(9.0 * s, h * 0.4)
	var out: float = which.wide * 0.5 + 2.0
	var top: float = which.high + 2.0
	var back: float = which.back
	var wall: Color = (which.wall as Color).darkened(0.1)
	var side_wall := PackedVector2Array([Vector2(-out, -1), Vector2(-w, -1), Vector2(-w, h - cut), Vector2(-w + cut, h), Vector2(-w + cut, top), Vector2(-out, top)])
	kit.cut(side_wall, Vector3(0, 0, back - s), 2.4 * s, wall)
	for i in side_wall.size():
		side_wall[i].x *= -1.0
	kit.cut(side_wall, Vector3(0, 0, back - s), 2.4 * s, wall)
	kit.box(Vector3(0, (h + top) * 0.5, back - s), Vector3((w - cut) * 2.0 + 0.2, top - h, 2.4 * s), wall)
	var edge: Array[Vector3] = [Vector3(-w, 0, 0), Vector3(-w, h - cut, 0), Vector3(-w + cut, h, 0), Vector3(w - cut, h, 0), Vector3(w, h - cut, 0), Vector3(w, 0, 0)]
	for i in edge.size() - 1:
		var from := edge[i] + Vector3(0, 0, back + 0.6 * s)
		var till := edge[i + 1] + Vector3(0, 0, back + 0.6 * s)
		kit.bar(from, till, 1.6 * s, STEEL, PlaceKit.SATIN)
		kit.bar(from + Vector3(0, 0, 0.9 * s), till + Vector3(0, 0, 0.9 * s), 0.26 * s, WARM, PlaceKit.glow(2.2))
	for side: float in [-1.0, 1.0]:
		var wide := minf(13.0 * s, out - w - 3.0 * s)
		for k in 2:
			var x := side * (w + wide * 0.5 + s + k * 1.5 * s)
			kit.box(Vector3(x, h * 0.44, back + (1.4 + k * 1.2) * s), Vector3(wide, h * 0.88, 1.0 * s), STEEL.darkened(0.15 + 0.15 * k), PlaceKit.SATIN)
			for i in 5:
				kit.box(Vector3(x, h * (0.1 + i * 0.17), back + (2.0 + k * 1.2) * s), Vector3(wide * 0.9, 0.35 * s, 0.3 * s), STEEL.darkened(0.45))
			# A warning band at its foot.
			for i in 7:
				kit.box(Vector3(x + (i - 3) * wide / 7.0, 1.6 * s, back + (1.98 + k * 1.2) * s), Vector3(wide / 14.0, 1.6 * s, 0.12 * s), AMBER if k == 0 else AMBER.darkened(0.3))


# --- Outside ---

## The platform in front of the door, with lights to its edge.
static func _platform(kit: PlaceKit, which: Dictionary) -> void:
	var s: float = which.scale
	var w: float = which.door.x
	var back: float = which.back
	var long := 70.0 * s
	kit.box(Vector3(0, -1.51, back - long * 0.5), Vector3(w + 14.0 * s, 3.0, long), Color("3a3f4a"))
	kit.box(Vector3(0, 0.05, back - long), Vector3(w + 14.0 * s, 0.4 * s, 0.5 * s), WARM, PlaceKit.glow(2.4))
	for side: float in [-1.0, 1.0]:
		var x := side * w * 0.44
		for i in 5:
			var z := back - 8.0 * s - i * 14.0 * s
			kit.box(Vector3(x, 1.4 * s, z), Vector3(0.5, 2.8, 0.5) * s, STEEL)
			kit.box(Vector3(x, 3.0 * s, z), Vector3(0.7, 0.5, 0.7) * s, Color("ff8a4a") if side < 0.0 else Color("6affc0"), PlaceKit.glow(3.6))
		for i in 11:
			kit.box(Vector3(side * w * 0.14, 0.03, back - 3.0 * s - i * 6.0 * s), Vector3(0.3, 0.06, 1.8) * s, WARM, PlaceKit.glow(2.4))


## A piece of a track that leans into its bends on the way to the planet.
static func _road(kit: PlaceKit, which: Dictionary) -> void:
	var path := Curve3D.new()
	for one: Array in [[Vector3(-820, -95, -330), Vector3(260, 10, -40), 0.0], [Vector3(-130, -22, -470), Vector3(190, 34, 0), -0.55], [Vector3(270, 62, -400), Vector3(150, 24, -90), -0.75], [Vector3(420, 70, -700), Vector3(-50, -20, -190), -0.35], [Vector3(60, 0, -1250), Vector3(-260, -10, -220), 0.0]]:
		path.add_point(one[0], -(one[1] as Vector3), one[1])
		path.set_point_tilt(path.point_count - 1, one[2])
	const EACH := 18.0
	const WIDE := 15.0
	var last := []
	for i in int(path.get_baked_length() / EACH):
		var at := path.sample_baked_with_rotation(i * EACH, false, true)
		at.origin.z += float(which.back)
		var now := [at * Vector3(-WIDE, 0, 0), at * Vector3(WIDE, 0, 0)]
		if last:
			var up := at.basis.y
			kit.face([last[0], last[1], now[1], now[0]], up, Color("59627a").darkened(0.12 * (i % 2)))
			kit.face([last[0], last[1], now[1], now[0]], -up, Color("2c3140"))
			for side in 2:
				kit.bar((last[side] as Vector3) + up * 0.8, (now[side] as Vector3) + up * 0.8, 2.0, WARM, PlaceKit.tinted(2.2) if side else PlaceKit.glow(1.8))
			if i % 2 == 0:
				kit.bar(at.origin + up * 0.3, at * Vector3(0, 0.3, 8.0), 0.9, LIGHT, PlaceKit.glow(1.6))
			if i % 11 == 0:
				for side in 2:
					kit.bar(now[side], (now[side] as Vector3) + up * 22.0, 1.6, STEEL)
				kit.bar((now[0] as Vector3) + up * 22.0, (now[1] as Vector3) + up * 22.0, 2.6, LIGHT, PlaceKit.glow(1.6))
		last = now


## Stars, a planet, the rest of the station, the liners that brought everybody, and traffic.
func _add_outside() -> void:
	var planet: Vector3 = how.planet
	var sky := SkyBodies.new()
	add_child(sky)
	sky.build([["gas_giant", planet.x, planet.y, planet.z, 0.0], ["galaxy", 26.0, 34.0, -38.0, 0.35], ["grey_moon", 4.0, 19.0, -14.0, 0.1]], Vector2(-24, 62), 900)
	var back: float = how.back
	var scene: Node = (load("res://assets/scenery/station.glb") as PackedScene).instantiate()
	var look := ShaderMaterial.new()
	look.shader = Scenery.SHADER
	for one: Array in [["hab_ring", Vector3(-520, -70, -900), 0.5, 1.3], ["control_tower", Vector3(-250, -40, -420), 0.4, 1.0], ["solar_wings", Vector3(330, -30, -520), -0.5, 1.2], ["dish_array", Vector3(210, -70, -330), 0.7, 0.9],
			["truss_beam", Vector3(-150, -52, -300), 0.9, 1.1], ["dock_arm", Vector3(150, -34, -230), -0.6, 0.9]]:
		var node := scene.find_child(one[0], true, false) as MeshInstance3D
		if node:
			var made := PlaceKit.show(self, node.mesh, look, false)
			made.transform = Transform3D(Basis(Vector3.UP, one[2]).scaled(Vector3.ONE * float(one[3])), (one[1] as Vector3) + Vector3(0, 0, back))
	scene.free()
	_add_traffic(back)


func _add_traffic(back: float) -> void:
	var ship: Mesh = _keep("traffic", func() -> ArrayMesh:
		var kit := PlaceKit.new()
		kit.cut([Vector2(-7, -1), Vector2(4, -1.6), Vector2(8, 0), Vector2(5, 1.6), Vector2(-5, 2.2), Vector2(-8, 1)], Vector3.ZERO, 4.0, Color("aab4c6"), PlacePeople.SUIT, Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT))
		for z in range(-5, 5, 2):
			for x: float in [-2.06, 2.06]:
				kit.box(Vector3(x, 0.6, z), Vector3(0.1, 0.6, 1.1), Color("ffe6b8"), PlaceKit.glow(4.0))
		kit.box(Vector3(0, 0.2, 7.6), Vector3(2.8, 1.6, 0.6), Color("7ac8ff"), PlaceKit.glow(7.0))
		return kit.live_mesh())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var spots := []
	var colors := []
	var ways := []
	# Four lines of them, two each way.
	for i in 44:
		var line := i % 4
		var side := 1.0 if line % 2 else -1.0
		var at := Vector3(side * 1100.0, [38.0, 78.0, 130.0, 12.0][line] + rng.randf_range(-3, 3), back - [320.0, 520.0, 800.0, 430.0][line] + rng.randf_range(-12, 12))
		spots.append(Transform3D(Basis.looking_at(Vector3(-side, 0.02, 0.12 * side)).scaled(Vector3.ONE * rng.randf_range(1.0, 1.8)), at))
		colors.append(Life.PAINTS[i % Life.PAINTS.size()])
		ways.append(Color(1300.0, rng.randf_range(16.0, 21.0), float(i / 4) / 11.0 + rng.randf_range(-0.02, 0.02), 2.0))
	PlacePeople.many(self, ship, spots, colors, ways)
	for i in 2:
		var liner: Mesh = _keep("liner %d" % i, func() -> ArrayMesh: return Spectators._liner_ring() if i else Spectators._liner_long())
		_fly(liner, Transform3D(Basis(Vector3.UP, [1.2, -0.9][i]), Vector3([-330.0, 620.0][i], [150.0, 210.0][i], back - [760.0, 1150.0][i])), [Color("d9dde4"), Color("c9a86a")][i])


## One thing that Life's shader moves: where it is on its round, rounds a second, and how
## wide those are both ways. It stays where it is without that.
func _fly(mesh: Mesh, at: Transform3D, color: Color, round_of := Color(0, 0, 0, 0)) -> void:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_custom_data = true
	made.multimesh.use_colors = true
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = 1
	made.multimesh.set_instance_transform(0, at)
	made.multimesh.set_instance_color(0, color)
	made.multimesh.set_instance_custom_data(0, round_of)
	var skin := ShaderMaterial.new()
	skin.shader = Life.SHADER
	skin.set_shader_parameter("circles", 1.0 if round_of.b > 0.0 else 0.0)
	made.material_override = skin
	made.extra_cull_margin = maxf(round_of.b, round_of.a)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


# --- The workshop ---

## The ring the ship floats over, with a well of light in the middle.
static func _ship_pad(kit: PlaceKit, _which: Dictionary) -> void:
	const SIDES := 32
	kit.turned([Vector2(6.6, 0.0), Vector2(6.6, 0.34), Vector2(6.35, 0.46), Vector2(6.0, 0.46)], Vector3.ZERO, SIDES, STEEL.darkened(0.3), PlaceKit.SATIN)
	kit.turned([Vector2(6.0, 0.4), Vector2(6.0, 0.78), Vector2(5.8, 0.92), Vector2(4.5, 0.92), Vector2(4.3, 0.78), Vector2(4.3, 0.02)], Vector3.ZERO, SIDES, STEEL.darkened(0.12), PlaceKit.SATIN)
	kit.ring(Vector3(0, 0.45, 0), 6.36, 0.12, LIGHT, PlaceKit.glow(1.6), SIDES * 2, 0.0, TAU, 0.03)
	kit.ring(Vector3(0, 0.9, 0), 4.62, 0.14, LIGHT, PlaceKit.tinted(2.4), SIDES * 2, 0.0, TAU, 0.05)
	# Grips in the ring, and the rings of the well that hold the ship up.
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		kit.box(turn * Vector3(0, 0.93, 5.2), Vector3(1.5, 0.12, 0.8), DEEP, PlaceKit.SATIN, turn, 0.04)
		kit.box(turn * Vector3(0, 1.0, 5.2), Vector3(0.9, 0.05, 0.1), LIGHT, PlaceKit.tinted(1.6), turn)
	kit.turned([Vector2(4.3, 0.03), Vector2(0, 0.03)], Vector3.ZERO, SIDES, DEEP, PlaceKit.SATIN)
	for k in 3:
		kit.ring(Vector3(0, 0.03, 0), 3.7 - k * 1.15, 0.26, LIGHT, PlaceKit.tinted(1.5 - 0.25 * k), 48, 0.0, TAU, 0.04)
	for i in 12:
		var turn := Basis(Vector3.UP, TAU * i / 12.0)
		kit.box(turn * Vector3(0, 0.06, 2.4), Vector3(0.09, 0.08, 3.4), STEEL.darkened(0.35), PlaceKit.SATIN, turn)
	# Two steps up to it, towards whoever looks.
	for k in 2:
		kit.box(Vector3(0, 0.23 * (k + 0.5), 7.5 - k * 0.55), Vector3(2.6, 0.23 * (k + 1), 0.56), STEEL.darkened(0.2), PlaceKit.SATIN)
		kit.box(Vector3(0, 0.23 * (k + 1), 7.76 - k * 0.55), Vector3(2.6, 0.04, 0.05), AMBER)


## A beam over the ship on two legs, with lamps on it and a hoist.
static func _crane(kit: PlaceKit, _which: Dictionary) -> void:
	var paint_of := AMBER.darkened(0.25)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.7, 1.7]:
			kit.bar(Vector3(side * 11.2, 0.0, -3.0 + z), Vector3(side * 10.2, 12.0, -3.0 + z * 0.45), 0.42, paint_of, PlaceKit.SATIN)
		kit.box(Vector3(side * 11.2, 0.25, -3.0), Vector3(1.0, 0.5, 4.6), STEEL.darkened(0.3), PlaceKit.SATIN, Basis.IDENTITY, 0.08)
		kit.bar(Vector3(side * 10.82, 4.6, -4.35), Vector3(side * 10.82, 4.6, -1.65), 0.24, paint_of)
	for z: float in [-3.6, -2.4]:
		kit.bar(Vector3(-10.6, 12.1, z), Vector3(10.6, 12.1, z), 0.36, paint_of, PlaceKit.SATIN, 0.7)
	for i in 14:
		var x := -10.0 + i * 1.5
		kit.bar(Vector3(x, 12.1, -3.6), Vector3(x + 0.75, 12.1, -2.4), 0.14, paint_of.darkened(0.2))
	for x: float in [-5.0, 0.0, 5.0]:
		kit.box(Vector3(x, 11.55, -3.0), Vector3(2.4, 0.4, 1.0), DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
		kit.box(Vector3(x, 11.33, -3.0), Vector3(2.1, 0.1, 0.74), LIGHT, PlaceKit.glow(3.4))
	kit.box(Vector3(7.8, 12.3, -3.0), Vector3(1.5, 0.9, 1.7), STEEL.darkened(0.1), PlaceKit.SATIN, Basis.IDENTITY, 0.1)
	kit.bar(Vector3(7.8, 11.9, -3.0), Vector3(7.8, 7.4, -3.0), 0.07, DEEP)
	kit.box(Vector3(7.8, 7.2, -3.0), Vector3(0.46, 0.5, 0.4), AMBER, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.bar(Vector3(7.8, 7.0, -3.0), Vector3(7.8, 6.6, -3.0), 0.1, STEEL, PlaceKit.METAL)


## Everything that stands along the walls: tools, tanks and crates on the left, the bench with
## an engine on it and the screen on the right.
static func _workshop(kit: PlaceKit, which: Dictionary) -> void:
	var w: float = which.wide * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# The wall of tools.
	kit.to = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-w + 1.5, 0, -4.5))
	kit.box(Vector3(0, 2.7, 0), Vector3(12.6, 5.4, 0.4), DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
	kit.box(Vector3(0, 5.55, 0.35), Vector3(12.9, 0.35, 1.1), STEEL.darkened(0.3), PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.box(Vector3(0, 5.34, 0.6), Vector3(12.2, 0.08, 0.2), LIGHT, PlaceKit.glow(1.7))
	for row in 3:
		var high := 0.55 + row * 1.0
		kit.box(Vector3(0, high, 0.55), Vector3(12.3, 0.09, 0.9), STEEL, PlaceKit.SATIN)
		kit.box(Vector3(0, high, 1.01), Vector3(12.3, 0.05, 0.03), LIGHT, PlaceKit.tinted(0.8))
		var x := -5.8
		while x < 5.6:
			var size := Vector3(rng.randf_range(0.5, 1.2), rng.randf_range(0.35, 0.75), rng.randf_range(0.5, 0.75))
			var shade: Color = [Color("7a3a30"), Color("8a7136"), Color("39506a"), STEEL, Color("4a4f58")][rng.randi() % 5]
			if rng.randf() < 0.25:
				kit.tube(Vector3(x + size.x * 0.5, high + 0.05, 0.5), Vector3(x + size.x * 0.5, high + 0.05 + size.y, 0.5), 0.26, 8, shade, PlaceKit.SATIN)
			elif rng.randf() < 0.88:
				kit.box(Vector3(x + size.x * 0.5, high + 0.05 + size.y * 0.5, 0.5), size, shade, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
				kit.box(Vector3(x + size.x * 0.5, high + 0.05 + size.y * 0.5, 0.51 + size.z * 0.5), Vector3(size.x * 0.5, 0.08, 0.02), shade.lightened(0.35))
			x += size.x + rng.randf_range(0.08, 0.3)
	for i in 15:
		# Tools that hang there: a shaft with a head on it.
		var x := -5.6 + i * 0.8
		var long := 0.7 + 0.35 * sin(i * 2.4)
		kit.box(Vector3(x, 4.7 - long * 0.5, 0.26), Vector3(0.08, long, 0.05), [STEEL.lightened(0.25), AMBER.darkened(0.2), Color("8a3a30")][i % 3], PlaceKit.METAL)
		kit.box(Vector3(x, 4.72, 0.27), Vector3([0.3, 0.2, 0.42][i % 3], 0.18, 0.09), STEEL.lightened(0.3), PlaceKit.METAL)
	# Tanks in a rack, and crates.
	kit.to = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-w + 2.4, 0, 6.0))
	for i in 4:
		var x := -2.1 + i * 1.4
		var shade: Color = [Color("c8ccd4"), Color("c8ccd4"), Color("b0562e"), Color("b0562e")][i]
		kit.turned([Vector2(0.5, 0.15), Vector2(0.56, 0.4), Vector2(0.56, 2.7), Vector2(0.36, 3.05), Vector2(0.12, 3.12)], Vector3(x, 0, 0), 12, shade, PlaceKit.SATIN)
		kit.tube(Vector3(x, 3.05, 0), Vector3(x, 3.4, 0), 0.1, 8, STEEL, PlaceKit.METAL)
		kit.turned([Vector2(0.575, 1.9), Vector2(0.575, 2.15)], Vector3(x, 0, 0), 12, DARK)
	for high: float in [0.9, 2.4]:
		kit.box(Vector3(0, high, 0.6), Vector3(5.9, 0.12, 0.1), STEEL, PlaceKit.SATIN)
	kit.box(Vector3(0, 0.08, 0), Vector3(6.0, 0.16, 1.5), DARK)
	kit.cable(Vector3(2.1, 3.35, 0), Vector3(-2.6, 3.8, -0.8), 0.5, 0.09, DEEP)
	kit.to = Transform3D.IDENTITY
	for one: Array in [[Vector3(-14.6, 0, 12.6), 1.7, 0.2], [Vector3(-12.6, 0, 13.4), 1.3, -0.3], [Vector3(-14.4, 1.7, 12.8), 1.15, 0.5], [Vector3(-10.4, 0, -14.6), 1.5, 0.1], [Vector3(-12.3, 0, -14.4), 1.8, -0.12], [Vector3(-12.1, 1.8, -14.5), 1.2, 0.35],
			[Vector3(13.2, 0, 7.4), 1.6, 0.3], [Vector3(14.9, 0, 6.2), 1.9, -0.1], [Vector3(14.6, 1.9, 6.4), 1.2, 0.3], [Vector3(13.4, 0, -14.8), 1.7, 0.2]]:
		_crate(kit, one[0], one[1], one[2])
	# The bench.
	kit.to = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(w - 2.3, 0, -3.6))
	kit.box(Vector3(0, 1.05, 0), Vector3(8.6, 0.16, 1.9), STEEL.lightened(0.08), PlaceKit.SATIN, Basis.IDENTITY, 0.04)
	kit.box(Vector3(0, 0.98, 0.94), Vector3(8.6, 0.05, 0.05), LIGHT, PlaceKit.tinted(1.4))
	for x: float in [-3.4, 0.4, 3.5]:
		kit.box(Vector3(x, 0.5, 0), Vector3(1.4, 0.98, 1.6), DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
		for k in 3:
			kit.box(Vector3(x, 0.24 + k * 0.29, 0.82), Vector3(1.2, 0.22, 0.04), Color("7a3a30") if x > 0.0 else STEEL, PlaceKit.SATIN)
	kit.box(Vector3(2.9, 1.42, -0.2), Vector3(1.4, 0.58, 0.9), Color("7a3a30"), PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	for i in 5:
		kit.box(Vector3(0.6 + i * 0.32, 1.17, 0.35 + 0.1 * (i % 2)), Vector3(0.07, 0.05, 0.42), STEEL.lightened(0.3), PlaceKit.METAL, Basis(Vector3.UP, 0.2 * i))
	# An engine on its stand beside it.
	kit.box(Vector3(-2.7, 1.32, 0), Vector3(1.9, 0.4, 1.0), DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.turned([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.42, 0.01)], Vector3.ZERO, 12, DEEP)
	for part: Array in [[-1.45, -0.75, 0.62, 0.5, Color("d0d5de")], [-0.75, 0.35, 0.5, 0.56, Color("6d7588")], [0.35, 0.8, 0.6, 0.6, AMBER], [0.8, 1.25, 0.42, 0.3, Color("2f343f")]]:
		kit.tube(Vector3(-2.7 + float(part[0]), 2.05, 0), Vector3(-2.7 + float(part[1]), 2.05, 0), part[2], 12, part[4], PlaceKit.METAL, part[3])
	for i in 6:
		var a := TAU * i / 6.0
		kit.bar(Vector3(-3.4, 2.05 + sin(a) * 0.56, cos(a) * 0.56), Vector3(-2.35, 2.05 + sin(a) * 0.6, cos(a) * 0.6), 0.08, Color("b0562e"), PlaceKit.METAL)
	# Pipes and cables to the pad.
	kit.to = Transform3D.IDENTITY
	for z: float in [1.6, 2.1, 2.6]:
		kit.tube(Vector3(-w + 1.0, 0.12, z), Vector3(-6.2, 0.12, z), 0.11, 6, STEEL.darkened(0.2) if z < 2.5 else Color("8a5a3a"), PlaceKit.SATIN)
	for x: float in [-15.0, -11.0, -7.4]:
		kit.box(Vector3(x, 0.14, 2.1), Vector3(0.3, 0.32, 1.5), DARK, PlaceKit.SATIN)
	# A desk with figures beside the pad.
	kit.to = Transform3D(Basis(Vector3.UP, 0.75), Vector3(-8.6, 0, -4.2))
	kit.box(Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 0.55), DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.box(Vector3(0, 1.2, 0.06), Vector3(1.7, 0.08, 0.8), STEEL, PlaceKit.SATIN, Basis(Vector3.RIGHT, 0.35), 0.03)
	kit.box(Vector3(0, 1.62, -0.24), Vector3(1.5, 0.8, 0.07), DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.03)
	kit.to = Transform3D.IDENTITY
	# Paint on the floor: a frame round it all, and stripes in front of the door.
	for side: float in [-1.0, 1.0]:
		if side > 0.0:
			kit.box(Vector3(9.0, 0.012, 0.0), Vector3(0.14, 0.02, 19.0), LIGHT, PlaceKit.tinted(0.5))
		else:
			# With a gap for the pipes.
			kit.box(Vector3(-9.0, 0.012, -4.1), Vector3(0.14, 0.02, 10.8), LIGHT, PlaceKit.tinted(0.5))
			kit.box(Vector3(-9.0, 0.012, 6.15), Vector3(0.14, 0.02, 6.7), LIGHT, PlaceKit.tinted(0.5))
		kit.box(Vector3(0, 0.012, side * 9.5), Vector3(18.14, 0.02, 0.14), LIGHT, PlaceKit.tinted(0.5))
	for i in 13:
		kit.box(Vector3(-12.0 + i * 2.0, 0.012, float(which.back) + 2.2), Vector3(0.9, 0.02, 1.5), AMBER.darkened(0.2), PlaceKit.MATTE, Basis(Vector3.UP, 0.6))


static func _crate(kit: PlaceKit, at: Vector3, size: float, turn: float) -> void:
	var basis_of := Basis(Vector3.UP, turn)
	var shade: Color = [Color("4c5a48"), Color("5a4c3c"), STEEL, Color("6e3a2c")][absi(int(at.x * 3.0 + at.z)) % 4]
	kit.box(at + Vector3.UP * size * 0.4, Vector3(size, size * 0.8, size), shade, PlaceKit.SATIN, basis_of, 0.07 * size)
	for z: float in [-1.0, 1.0]:
		for x: float in [-0.3, 0.3]:
			kit.box(at + basis_of * Vector3(x * size, size * 0.4, z * size * 0.5), Vector3(0.1 * size, size * 0.7, 0.05), shade.darkened(0.35), PlaceKit.MATTE, basis_of)


func _furnish_workshop() -> void:
	var w: float = how.wide * 0.5
	# The pool of light the ship is in, and a colder one from behind it.
	lamp(Vector3(3.4, 14.6, 8.0), Vector3(0, 2.6, 0), Color("fff0dc"), 16.0, 24.0, 28.0, 0.16, true)
	lamp(Vector3(-5.0, 11.2, -3.0), Vector3(-0.6, 2.6, 0), Color("bcd2ff"), 8.0, 16.0, 38.0, 0.07)
	lamp(Vector3(5.0, 11.2, -3.0), Vector3(0.6, 2.6, 0), Color("bcd2ff"), 8.0, 16.0, 38.0, 0.07)
	# What the tools and the bench are seen by.
	lamp(Vector3(-w + 6.5, 9.0, -3.0), Vector3(-w + 1.5, 2.0, -4.0), Color("ffe2b8"), 2.6, 14.0, 52.0)
	lamp(Vector3(w - 6.0, 9.0, -2.0), Vector3(w - 2.0, 1.4, -3.4), Color("ffe2b8"), 5.0, 13.0, 46.0)
	lamp(Vector3(-w + 5.5, 9.0, 9.0), Vector3(-w + 2.0, 1.4, 9.0), Color("9fb8e8"), 2.4, 13.0, 50.0)
	screen(PlaceKit.facing(Vector3(w - 1.35, 5.2, -3.6), Vector3(-1, -0.08, 0.12)), 6.4)
	var suit := Color("c8862e")
	people.add(PlacePeople.Pose.WORK, Vector3(-8.0, 0, -3.6), Vector3(-0.68, 0, -0.73), suit)
	people.add(PlacePeople.Pose.WORK, Vector3(w - 4.0, 0, -5.2), Vector3(1, 0, 0.05), suit)
	people.add(PlacePeople.Pose.SIT, Vector3(12.6, 1.28, 7.5), Vector3(-1.0, 0, -0.5), Color("4f6a94"))
	for i in 3:
		people.walk(Vector3(-9.5 + i * 7.6, 0, float(how.back) - 6.0 - i * 4.0), Vector3(9.0 - i * 2.0, 0, float(how.back) - 9.0 - i * 5.0), [Color("b04a40"), Color("3a62b0"), Color("d8d8d8")][i], 1.1 + 0.1 * i, i * 0.31)


# --- The arrival hall ---

static func _on_fan(radius: float, angle: float, high := 0.0) -> Vector3:
	return Vector3(sin(angle) * radius, high, FAN_AT - cos(angle) * radius)


## The steps the pads are on, each a piece of a ring with a lit edge.
static func _steps(kit: PlaceKit, _which: Dictionary) -> void:
	const PARTS := 26
	for row in FAN_RADII.size():
		var near := FAN_RADII[row] - 5.0
		var far := FAN_RADII[row] + 5.0
		var high := FAN_HIGH[row]
		var under := 0.0 if row == 0 else FAN_HIGH[row - 1]
		var shade := STEEL.darkened(0.3 - 0.05 * (row % 2))
		for i in PARTS:
			var a := lerpf(-FAN_END, FAN_END, float(i) / PARTS)
			var b := lerpf(-FAN_END, FAN_END, float(i + 1) / PARTS)
			kit.face([_on_fan(near, a, high), _on_fan(near, b, high), _on_fan(far, b, high), _on_fan(far, a, high)], Vector3.UP, shade.lightened(0.03 * (i % 2)), PlaceKit.SATIN)
			var out := -_on_fan(1.0, (a + b) * 0.5) + _on_fan(0.0, 0.0)
			kit.face([_on_fan(near, a, under), _on_fan(near, b, under), _on_fan(near, b, high), _on_fan(near, a, high)], out, DARK, PlaceKit.SATIN)
			# The edge people see from below.
			kit.bar(_on_fan(near, a, high - 0.02), _on_fan(near, b, high - 0.02), 0.2, LIGHT, PlaceKit.tinted(1.7) if row % 2 == 0 else PlaceKit.glow(1.3), 0.12)
			if row > 0 and i % 2 == 0:
				kit.bar(_on_fan(near - 0.05, b, under + 0.3), _on_fan(near - 0.05, b, high - 0.4), 0.5, STEEL.darkened(0.2), PlaceKit.SATIN)
		for side: float in [-1.0, 1.0]:
			var end := FAN_END * side
			var away := _on_fan(1.0, end + side * PI * 0.5) - _on_fan(0.0, 0.0)
			kit.face([_on_fan(near, end, 0), _on_fan(far, end, 0), _on_fan(far, end, high), _on_fan(near, end, high)], away, DARK, PlaceKit.SATIN)
			# Its side: plates, and a way up beside it.
			kit.bar(_on_fan(near, end, high - 0.02), _on_fan(far, end, high - 0.02), 0.2, LIGHT, PlaceKit.tinted(1.7) if row % 2 == 0 else PlaceKit.glow(1.3), 0.12)
			if row > 0:
				var along := Basis.looking_at(_on_fan(far, end) - _on_fan(near, end), Vector3.UP)
				kit.box(_on_fan(FAN_RADII[row], end, high * 0.5) + away * 0.1, Vector3(0.3, high * 0.62, 8.2), STEEL.darkened(0.3), PlaceKit.SATIN, along, 0.1)
				kit.box(_on_fan(FAN_RADII[row], end, high * 0.5) + away * 0.27, Vector3(0.06, 0.24, 7.0), LIGHT, PlaceKit.tinted(1.1), along)
				var stairs := 8
				for k in stairs:
					var up := lerpf(under, high, (k + 1.0) / stairs)
					kit.box(_on_fan(near - 3.2 + k * 0.4, end - side * 0.07, up * 0.5 + 0.0), Vector3(2.6, up, 0.42), STEEL.darkened(0.3), PlaceKit.SATIN, along)
	var last := FAN_RADII[-1] + 5.0
	for i in PARTS:
		var a := lerpf(-FAN_END, FAN_END, float(i) / PARTS)
		var b := lerpf(-FAN_END, FAN_END, float(i + 1) / PARTS)
		kit.face([_on_fan(last, a, 0), _on_fan(last, b, 0), _on_fan(last, b, FAN_HIGH[-1]), _on_fan(last, a, FAN_HIGH[-1])], _on_fan(1.0, (a + b) * 0.5) - _on_fan(0.0, 0.0), DARK)
	# Lights in the floor that lead up to them.
	for i in 9:
		for x: float in [-8.0, 8.0]:
			kit.box(Vector3(x, 0.03, 8.0 + i * 5.0), Vector3(0.3, 0.06, 1.7), WARM, PlaceKit.glow(2.2))


## Where the people with the cameras stand, with a rail in front of them.
static func _press(kit: PlaceKit, _which: Dictionary) -> void:
	for side: float in [-1.0, 1.0]:
		_camera_arm(kit, Vector3(side * 27.0, 0, 15.0), side * 0.5)
		for i in 5:
			var at := Vector3(side * (13.0 + i * 2.6), 0, 10.6 + i * 1.1)
			var next := Vector3(side * (15.6 + i * 2.6), 0, 11.7 + i * 1.1)
			kit.bar(at, at + Vector3(0, 1.05, 0), 0.09, AMBER, PlaceKit.METAL)
			kit.box(at + Vector3(0, 0.03, 0), Vector3(0.45, 0.06, 0.45), DEEP)
			if i < 4:
				for y: float in [0.55, 1.0]:
					kit.bar(at + Vector3(0, y, 0), next + Vector3(0, y, 0), 0.05, AMBER, PlaceKit.METAL)
		for one: Array in [[Vector3(side * 34.0, 0, 21.0), 1.9, 0.2], [Vector3(side * 36.4, 0, 20.2), 1.5, -0.2], [Vector3(side * 34.4, 1.52, 21.0), 1.2, 0.5]]:
			_crate(kit, one[0], one[1], one[2])


## A camera on a long arm that looks at the steps, with its weight at the other end.
static func _camera_arm(kit: PlaceKit, at: Vector3, turn: float) -> void:
	kit.to = Transform3D(Basis(Vector3.UP, turn), at)
	kit.box(Vector3(0, 0.35, 0), Vector3(2.2, 0.3, 2.2), DARK, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			kit.tube(Vector3(x - 0.12, 0.22, z), Vector3(x + 0.12, 0.22, z), 0.22, 10, DEEP)
	kit.bar(Vector3(0, 0.4, 0), Vector3(0, 2.3, 0), 0.3, STEEL, PlaceKit.SATIN)
	for y: float in [0.0, 0.34]:
		kit.bar(Vector3(0, 1.7 + y, 2.6), Vector3(0, 5.6 + y, -7.4), 0.13, LIGHT.darkened(0.25), PlaceKit.SATIN)
	for i in 12:
		var t := i / 12.0
		var a := Vector3(0, 1.7, 2.6).lerp(Vector3(0, 5.6, -7.4), t)
		kit.bar(a, a + Vector3(0, 0.34 + 0.32, -0.83), 0.05, LIGHT.darkened(0.35))
	kit.box(Vector3(0, 1.8, 2.9), Vector3(0.7, 0.7, 0.7), DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
	kit.box(Vector3(0, 5.3, -7.8), Vector3(0.42, 0.5, 0.95), DARK, PlaceKit.SATIN, Basis(Vector3.RIGHT, -0.2), 0.06)
	kit.tube(Vector3(0, 5.2, -8.2), Vector3(0, 5.13, -8.55), 0.17, 10, DEEP, PlaceKit.METAL)
	kit.box(Vector3(0, 5.64, -8.0), Vector3(0.12, 0.08, 0.08), Color("ff3a28"), PlaceKit.glow(6.0))
	kit.to = Transform3D.IDENTITY


## What hangs from the roof: two frames of lamps over the steps.
static func _stage_roof(kit: PlaceKit, _which: Dictionary) -> void:
	for one: Array in [[8.0, 38.0, 34.0], [-26.0, 41.0, 44.0]]:
		var z: float = one[0]
		var y: float = one[1]
		var w: float = one[2]
		for k: float in [-0.9, 0.9]:
			kit.bar(Vector3(-w, y, z + k), Vector3(w, y, z + k), 0.3, STEEL, PlaceKit.SATIN)
			kit.bar(Vector3(-w, y + 1.8, z + k), Vector3(w, y + 1.8, z + k), 0.3, STEEL, PlaceKit.SATIN)
		var steps := int(w / 1.6)
		for i in steps:
			var x := lerpf(-w, w, float(i) / steps)
			var next := lerpf(-w, w, float(i + 1) / steps)
			kit.bar(Vector3(x, y, z + 0.9), Vector3(next, y + 1.8, z + 0.9), 0.14, STEEL)
			kit.bar(Vector3(x, y, z - 0.9), Vector3(x, y + 1.8, z + 0.9), 0.14, STEEL)
		for x: float in [-w * 0.8, -w * 0.27, w * 0.27, w * 0.8]:
			kit.bar(Vector3(x, y + 1.8, z), Vector3(x, 56.0, z), 0.12, DEEP)
		for i in 7:
			var x := lerpf(-w * 0.9, w * 0.9, i / 6.0)
			kit.tube(Vector3(x, y - 0.1, z), Vector3(x, y - 1.5, z + 0.5), 0.62, 10, DEEP, PlaceKit.SATIN, 0.8)
			kit.tube(Vector3(x, y - 1.5, z + 0.5), Vector3(x, y - 1.56, z + 0.52), 0.68, 10, LIGHT, PlaceKit.glow(5.0))


## Where the stands are: the lower and the upper ones on both sides. Their people look along
## -z of these, and the rows go up behind them.
static func _stand_places() -> Array[Transform3D]:
	var all: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var turn := Basis.looking_at(Vector3(-side, 0, 0.3).normalized(), Vector3.UP)
		all.append(Transform3D(turn, Vector3(side * 52.0, 1.6, -4.0)))
		all.append(Transform3D(turn, Vector3(side * 55.5, 14.5, -5.0)))
	return all


static func _stand_long(number: int) -> float:
	return 78.0 if number % 2 == 0 else 80.0


static func _stands(kit: PlaceKit, _which: Dictionary) -> void:
	var places := _stand_places()
	for n in places.size():
		kit.to = places[n]
		var upper := n % 2 == 1
		var rows := STAND_ROWS.y if upper else STAND_ROWS.x
		var long := _stand_long(n)
		var foot := -places[n].origin.y
		for row in rows:
			var high := row * STAND_STEP.y
			var low := high - 1.6 if upper else foot
			kit.box(Vector3(0, (high + low) * 0.5, row * STAND_STEP.x), Vector3(long, high - low, STAND_STEP.x + 0.02), Color("2f3541") if row % 2 else Color("363d4a"))
		# The wall in front, with a lit rail, and what the firms pay for on it.
		kit.box(Vector3(0, 0.1, -1.3), Vector3(long, 2.1, 0.35), DARK, PlaceKit.SATIN)
		kit.box(Vector3(0, 1.2, -1.3), Vector3(long, 0.12, 0.5), LIGHT, PlaceKit.tinted(1.6))
		if not upper:
			kit.box(Vector3(0, foot * 0.5 - 0.5, -1.2), Vector3(long, -foot, 0.3), DEEP)
		else:
			kit.box(Vector3(0, -1.25, 3.4), Vector3(long, 0.4, 9.8), DARK)
			kit.box(Vector3(0, -1.5, -0.7), Vector3(long - 1.0, 0.1, 0.5), WARM, PlaceKit.glow(1.7))
			for i in 7:
				kit.bar(Vector3(lerpf(-long, long, (i + 0.5) / 7.0) * 0.5, -1.4, 4.0), Vector3(lerpf(-long, long, (i + 0.5) / 7.0) * 0.5, foot, 9.0), 0.7, STEEL.darkened(0.2), PlaceKit.SATIN)
		for end: float in [-1.0, 1.0]:
			var top := rows * STAND_STEP.y
			kit.box(Vector3(end * (long * 0.5 + 0.2), top * 0.5 - 0.4, rows * STAND_STEP.x * 0.5 - 0.6), Vector3(0.4, top + 1.4, rows * STAND_STEP.x + 1.4), DARK, PlaceKit.SATIN)
	kit.to = Transform3D.IDENTITY


static func _seats(tall: float) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var seats: Array[Transform3D] = []
	var places := _stand_places()
	for n in places.size():
		var long := _stand_long(n) - 1.4
		for row in STAND_ROWS.y if n % 2 else STAND_ROWS.x:
			for i in int(long / SEAT):
				if rng.randf() < 0.9:
					seats.append(places[n] * Transform3D(Basis.from_scale(Vector3(1.0, rng.randf_range(0.88, 1.1), 1.0) * tall), Vector3(-long * 0.5 + (i + 0.5) * SEAT + rng.randf_range(-0.12, 0.12), row * STAND_STEP.y, row * STAND_STEP.x + rng.randf_range(-0.15, 0.15))))
	return seats


func _furnish_arrival() -> void:
	var back: float = how.back
	_add_pads()
	# The ships on the pads are drawn as big as their models are, and not as big as on the track.
	people.tall = 1.0 / GarageShip.SIZE
	people.crowd(_seats(people.tall), 0.3)


func _light_arrival() -> void:
	# Lamps on the steps from the front, and cold ones from behind for the edges of the ships.
	for one: Vector2 in [Vector2(-24, 44), Vector2(0, 24), Vector2(24, 16)]:
		lamp(Vector3(one.x, 34.0, 26.0), Vector3(one.x * 0.85, 3.0, -8.0), Color("ffe8cc"), one.y, 74.0, 27.0, 0.0, one.y > 40.0)
	for x: float in [-30.0, 30.0]:
		lamp(Vector3(x, 34.0, -38.0), Vector3(x * 0.4, 4.0, -6.0), Color("a8c4ff"), 7.0, 70.0, 34.0)
		lamp(Vector3(x, 30.0, 4.0), Vector3(x * 1.9, 6.0, -10.0), Color("ffe6c4"), 2.2, 60.0, 48.0)


## Beams that wander over it all.
func _add_beams() -> void:
	for i in 7:
		var x := lerpf(-1.0, 1.0, i / 6.0)
		beam(Vector3(x * 30.6, 36.4, 8.5), Vector3(x * 22.0, 0.0, -14.0), [WARM, Color("bcd2ff")][i % 2], 50.0, 6.5, 0.1, Vector3(0.22, 0.31 + 0.04 * (i % 3), i * 1.7))
		beam(Vector3(x * 39.6, 39.4, -25.5), Vector3(x * 46.0, 0.0, -2.0), [Color("bcd2ff"), WARM][i % 2], 50.0, 6.0, 0.1, Vector3(0.26, 0.27 + 0.03 * (i % 3), i * 2.3))


## Who pays for it all, along the front of a stand.
func _name_stand(n: int) -> void:
	var place := _stand_places()[n]
	for k in 3:
		var firm := (n * 2 + k) % FIRMS.size()
		PlaceKit.words(self, FIRMS[firm], place * PlaceKit.facing(Vector3((k - 1) * 25.0, 0.12, -1.5), Vector3.FORWARD), 1.0, FIRM_COLORS[firm] * 1.1)


## Cameras that fly round it all.
func _add_cameras() -> void:
	var drone: Mesh = _keep("drone", func() -> ArrayMesh: return Spectators._camera_drone())
	for one: Array in [[Vector3(0, 12.5, 2.0), Color(0.1, 0.02, 17.0, 9.0)], [Vector3(-6.0, 16.0, -14.0), Color(0.55, -0.016, 30.0, 14.0)], [Vector3(8.0, 20.0, -8.0), Color(0.8, 0.013, 38.0, 18.0)]]:
		_fly(drone, Transform3D(Basis.from_scale(Vector3.ONE * 0.42), one[0]), Color("c8ccd4"), one[1])
	var suits: Array[Color] = [Color("5a606c"), Color("7a6a5a"), Color("4a5a70"), Color("8a4a4a")]
	for side: float in [-1.0, 1.0]:
		people.add(PlacePeople.Pose.WORK, Vector3(side * 28.6, 0, 18.4), Vector3(-side * 0.4, 0, -1), Color("c8862e"))
		people.stand_round(Vector3(side * 38.0, 0, 24.0), 4, Color("c8862e"), 1.2, 2.6, 4 + int(side))
		for i in 9:
			var at := Vector3(side * (13.6 + i * 1.12), 0, 11.8 + i * 0.5 + 0.5 * (i % 2))
			people.add([PlacePeople.Pose.CAMERA, PlacePeople.Pose.STAND, PlacePeople.Pose.CAMERA][i % 3], at, Vector3(-side * 5.0, 0, -4.0) - at * Vector3(0.6, 0, 1), suits[i % 4], 0.95 + 0.03 * (i % 4))
	for i in 10:
		var side := -1.0 if i % 2 else 1.0
		people.walk(Vector3(side * (17.0 + i * 2.2), 0, 34.0 - i * 1.4), Vector3(side * (38.0 + i * 0.5), 0, 8.0 + i * 1.1), [Color("b04a40"), Color("3a62b0"), Color("c8a030"), Color("9aa2b0")][i % 4], 1.15 + 0.05 * i, i * 0.137)


# --- The pads ---

func _add_pads() -> void:
	var mesh: Mesh = _keep("pads", func() -> ArrayMesh:
		var kit := PlaceKit.new()
		kit.turned([Vector2(PAD, 0.0), Vector2(PAD, 0.26), Vector2(PAD - 0.2, 0.4), Vector2(0, 0.4)], Vector3.ZERO, 24, Color("3a414f"), PlacePeople.PLAIN)
		kit.ring(Vector3(0, 0.39, 0), PAD - 0.28, 0.2, Color.WHITE, Vector2(0.25, 2.6), 36, 0.0, TAU, 0.05)
		kit.ring(Vector3(0, 0.39, 0), 1.5, 0.14, Color.WHITE, Vector2(0.25, 1.4), 24, 0.0, TAU, 0.04)
		for i in 4:
			var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
			kit.box(turn * Vector3(0, 0.41, 2.0), Vector3(0.5, 0.04, 0.7), Color("23272f"), PlacePeople.PLAIN, turn)
		return kit.live_mesh())
	var spots := []
	var colors := []
	var ways := []
	for i in pad_count():
		spots.append(pad(i))
		colors.append(Color(FREE, 0.35))
		ways.append(Color(0, 0, 0, -1.0))
	_pads = PlacePeople.many(self, mesh, spots, colors, ways, true).multimesh


static func pad_count() -> int:
	var all := 0
	for count in FAN_PADS:
		all += count
	return all


## Where pad number `i` is, from 0 to 31, looking at whoever stands in front (-z). The first
## is in the middle of the front step, then it goes outwards and up.
static func pad(i: int) -> Transform3D:
	var row := 0
	while row < FAN_PADS.size() - 1 and i >= FAN_PADS[row]:
		i -= FAN_PADS[row]
		row += 1
	# 0, 1, -1, 2, -2 and so on.
	var step := ceili(i / 2.0) * (1 if i % 2 else -1)
	var angle := step * FAN_APART / FAN_RADII[row]
	var at := _on_fan(FAN_RADII[row], angle, FAN_HIGH[row])
	return Transform3D(Basis.looking_at(Vector3(0, at.y, FAN_AT) - at, Vector3.UP), at)


## Lights up a pad, for whoever stands on it. `bright` is 0 to 1, and more to call for attention.
func light_pad(i: int, color: Color, bright := 1.0) -> void:
	_pads.set_instance_color(i, Color(color, bright))
	_light.glow(i, pad(i).origin, PAD, color.darkened(1.0 - minf(bright, 1.0) * 0.8))


## The rings of the other pads leave no color on the ship on pad number `i`, or do again.
func keep_off(i: int, kept: bool) -> void:
	_light.keep_off(pad(i).origin, kept)


## The pad of a place nobody has taken.
func free_pad(i: int) -> void:
	light_pad(i, FREE, 0.35)


## Where a camera stands to see the first `count` pads: from where, what it looks at, and how
## wide it sees.
static func overview(count: int) -> Array:
	var rows := 1
	var fits := FAN_PADS[0]
	while fits < count and rows < FAN_PADS.size():
		fits += FAN_PADS[rows]
		rows += 1
	return [[Vector3(-7.0, 6.0, 24.0), Vector3(0, 6.4, -4.0), 50.0], [Vector3(-9.0, 9.0, 33.0), Vector3(0, 8.6, -8.0), 52.0], [Vector3(-10.0, 11.5, 40.0), Vector3(0, 9.6, -11.0), 53.0], [Vector3(-10.0, 14.0, 46.0), Vector3(0, 10.6, -14.0), 54.0]][rows - 1]


# --- Screens and banners ---

## A big screen that is seen from +z of `at`, so many meters wide and 9/16 as high. It shows
## what show_on_screen() gets.
func screen(at: Transform3D, wide: float) -> MeshInstance3D:
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	var size := Vector2(wide, wide * 9.0 / 16.0)
	var s := wide / 32.0
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 0, -0.7 * s), Vector3(size.x + 1.4 * s, size.y + 1.4 * s, 1.2 * s), DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.3 * s)
	kit.box(Vector3(0, size.y * 0.5 + 1.0 * s, -0.6 * s), Vector3(size.x + 1.4 * s, 0.3 * s, 1.0 * s), LIGHT, PlaceKit.tinted(1.7))
	for x: float in [-0.36, 0.36]:
		kit.bar(Vector3(wide * x, size.y * 0.5, -0.8 * s), Vector3(wide * x, size.y * 0.5 + 14.0 * s, -0.8 * s), 0.3 * s, STEEL)
	kit.put(node, paint)
	var made := PlaceKit.picture(node, null, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05 * s)), size, 1.1)
	(made.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color("0b1020")
	_screens.append(made)
	# What it throws into the hall.
	lamp(at * Vector3(0, 0, 1.0), at * Vector3(0, -0.3 * wide, 0.7 * wide), Color("9ab8ff"), 2.4, wide * 1.4, 60.0).spot_attenuation = 0.6
	return made


## Puts a picture on every screen: a PlaceScreen's get_texture(), the picture of a track, a
## face, anything.
func show_on_screen(texture: Texture2D) -> void:
	for made in _screens:
		var look: StandardMaterial3D = made.mesh.surface_get_material(0)
		look.albedo_texture = texture
		look.albedo_color = Color(1.1, 1.1, 1.1)


## The cloths that hang on both sides of the arrival hall, for up to six drivers or ships by
## their id, or as {face, name, note, color}.
func set_banners(who: Array) -> void:
	for old in _banners:
		old.queue_free()
	_banners.clear()
	for i in mini(who.size(), 6):
		_hang_banner(i, who[i])


func _hang_banner(i: int, who: Variant) -> void:
	var side := -1.0 if i % 2 else 1.0
	var row := i / 2
	var one: Dictionary = who if who is Dictionary else _cloth_of(who)
	_banners.append(banner(PlaceKit.facing(Vector3(side * (32.0 + row * 3.0), 31.5 + row * 1.5, -8.0 - row * 17.0), Vector3(-side * 0.42, 0, 1)), Vector2(8.0, 17.0), one))


static func _cloth_of(id: String) -> Dictionary:
	var color := ShipPaint.main_of({"ship": id})
	if color.s < 0.25:
		color = color.lerp(Color(Fleet.all()[id].flame), 0.35)
	return {"face": Portraits.of(id), "name": Fleet.all()[id].name, "note": FIRMS[absi(hash(id)) % FIRMS.size()], "color": color}


## A cloth from the roof, seen from +z and -z of `at`, with a face, a name and a line under it.
func banner(at: Transform3D, size: Vector2, what: Dictionary) -> Node3D:
	var color: Color = what.get("color", STEEL)
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	var kit := PlaceKit.new()
	var h := size * 0.5
	kit.cut([Vector2(-h.x, h.y), Vector2(h.x, h.y), Vector2(h.x, -h.y + 1.2), Vector2(0, -h.y), Vector2(-h.x, -h.y + 1.2)], Vector3.ZERO, 0.12, color.darkened(0.3))
	kit.box(Vector3(0, h.y, 0), Vector3(size.x + 0.8, 0.35, 0.35), STEEL)
	kit.box(Vector3(0, -size.y * 0.16, 0), Vector3(size.x, 0.1, 0.18), color.lerp(Color.WHITE, 0.6))
	for x: float in [-0.4, 0.4]:
		kit.bar(Vector3(size.x * x, h.y, 0), Vector3(size.x * x, h.y + 8.0, 0), 0.07, DEEP)
	kit.put(node, paint, false)
	for back in 2:
		var side := Node3D.new()
		side.rotation.y = PI * back
		node.add_child(side)
		if what.get("face"):
			PlaceKit.picture(side, what.face, Transform3D(Basis.IDENTITY, Vector3(0, h.y - h.x - 0.7, 0.1)), Vector2.ONE * size.x * 0.96, 0.0, true)
		var name_of := str(what.get("name", "")).to_upper()
		PlaceKit.words(side, name_of, Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.16 - size.x * 0.21, 0.1)), minf(size.x * 0.19, size.x * 1.02 / maxi(name_of.length(), 5)), Color.WHITE, true)
		PlaceKit.words(side, str(what.get("note", "")).to_upper(), Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.16 - size.x * 0.47, 0.1)), size.x * 0.075, color.lerp(Color.WHITE, 0.6), true)
	var light := lamp(at * Vector3(0, -h.y - 1.0, 9.0), at * Vector3(0, 1.0, 0), Color("fff4e4"), 5.0, 26.0, 40.0)
	light.reparent(node)
	return node
