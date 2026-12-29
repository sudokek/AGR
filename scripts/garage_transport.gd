class_name GarageTransport
extends GarageHall
## The player's own transport ship: its hold is the garage, and it flies from race to race. A room
## of their own at last: warm lamps, a corner to sit in, three berths for other ships, and the
## planet of the next race in the window. The middle of the window is the hatch the ship leaves by.

## As one of GarageHall.LOOKS. The hatch is the middle of its own space.
const HOLD := {"at": Vector3(0, 0, 16), "ambient": 0.5, "haze": Vector2(0.007, 0.0), "sun": Vector3(0.0, 0.16, 0.0), "far_team": 0.0, "crew": 0, "screen": Vector3(9.4, 7.5, 7.6), "screen_size": 0.15}
## Where the camera stands when the player comes in, and which way the planet lies from there.
const EYE := Vector3(6.2, 2.7, 16.4)
const PLANET_WAY := Vector3(-0.175, 0.105, -1.0)
## Seconds from the start signal until the hatch is open.
const OPENS := 0.95
const SPOTS := {
	"door": {"eye": EYE, "aim": Vector3(-1.0, 3.7, 0), "fov": 52.0, "turn": -0.8, "soft": 1200.0, "tag": Vector3(0, 6.4, -9.0)},
	"parts": {"eye": Vector3(-1.2, 3.3, 7.4), "aim": Vector3(-11.0, 3.2, -1.3), "tag": Vector3(-11.0, 8.9, -0.5)},
	"ship": {"eye": Vector3(4.2, 3.2, 8.7), "aim": Vector3(1.8, 2.0, 0.1)},
	"hangar": {"tag": Vector3(-7.9, 3.3, -10.6)},
}
const BERTHS: Array = [Vector3(-8.0, 0, -11.3), Vector3(9.9, 0, -11.5), Vector3(10.4, 0, 17.4)]

var _space := GarageTransportSpace.new()
var _hatch := Node3D.new()
var _outdoors := DirectionalLight3D.new()
var _shut := 0.0
var _leaving := 0.0


static func build(what := {}) -> GarageTransport:
	var made := GarageTransport.new()
	made.how = HOLD
	made._what = what
	made.spots = SPOTS.duplicate(true)
	made.spots.hangar.pose = _pose_beside
	made.parked = BERTHS
	var wanted: String = what.get("world", "swamp")
	made.world = wanted if Scenery.LOOKS.has(wanted) else "canyon"
	return made


## Makes the hold ahead, on any thread.
static func make_ahead() -> void:
	for id: String in ["room", "things", "hatch"]:
		_piece(id)


## A part of the hold, kept from the first time on.
static func _piece(id: String) -> Mesh:
	_lock.lock()
	var found: Mesh = _kept.get("transport " + id)
	_lock.unlock()
	if found == null:
		found = GarageTransportRoom.draw(id).mesh()
		_lock.lock()
		_kept["transport " + id] = found
		_lock.unlock()
	return found


## Where each of the other ships is looked at from. Beside the one on the right somebody calls.
static func _pose_beside(index: int) -> Dictionary:
	var at: Vector3 = BERTHS[clampi(index, 0, BERTHS.size() - 1)]
	match index:
		1:
			return GarageShip.nearer({"eye": at + Vector3(-7.4, 2.7, 4.0), "aim": at + Vector3(-0.6, 1.5, 0.6)}, GarageCareer.PARKED_HIGH, at)
		2:
			return GarageShip.nearer({"eye": at + Vector3(-5.4, 2.9, 7.3), "aim": at + Vector3(1.0, 1.75, 0)}, GarageCareer.PARKED_HIGH, at)
	return GarageShip.nearer({"eye": at + Vector3(5.4, 2.9, 7.4), "aim": at + Vector3(2.5, 1.75, 0)}, GarageCareer.PARKED_HIGH, at)


func room() -> AABB:
	return AABB(Vector3(GarageTransportRoom.LEFT, 0, GarageTransportRoom.FRONT), Vector3(GarageTransportRoom.RIGHT - GarageTransportRoom.LEFT, GarageTransportRoom.HIGH, GarageTransportRoom.BACK - GarageTransportRoom.FRONT))


# --- Light and air ---

func _add_air() -> void:
	super._add_air()
	air.background_mode = Environment.BG_COLOR
	air.background_color = GarageFlagshipSpace.DARK
	air.background_energy_multiplier = 1.0
	air.ambient_light_color = Color("a2abc0")
	air.volumetric_fog_albedo = Color("c8d2e6")
	air.volumetric_fog_length = 48.0
	air.ssao_radius = 1.2
	# The planet gives a soft light through the window, without edges on the floor.
	_day.queue_free()
	_day = GarageKit.lamp(self, Vector3(0, 8.6, GarageTransportRoom.FRONT + 0.6), Vector3(0, 0, -1.0), Color("dfe6ff").lerp(GarageFlagshipSpace.PLANETS.get(planet(), Color.WHITE), 0.35), 2.4, 26.0, 66.0, false, 0.5)
	_outdoors.basis = Basis.looking_at(-GarageFlagshipSpace.SUN, Vector3.UP)
	_outdoors.light_energy = 1.5
	_outdoors.light_cull_mask = GarageTransportSpace.LAYER
	_outdoors.light_volumetric_fog_energy = 0.0
	add_child(_outdoors)


func _follow(id: String) -> void:
	super._follow(id)
	# No sun gets in here. The light from the window is always there.
	sun.visible = false
	_day.visible = true


func clear_air(share: float) -> void:
	_open = share
	air.volumetric_fog_density = lerpf(how.haze.x, 0.0, share)
	air.fog_density = 0.0


## The name of the planet of the next race.
func planet() -> String:
	var said: String = _what.get("planet", "")
	return said if GarageFlagshipSpace.PLANETS.has(said) else str(MapList.PLANETS.get(world, ""))


# --- The hold ---

func _add_building() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(GarageTransportRoom.RIGHT - GarageTransportRoom.LEFT, GarageTransportRoom.BACK - GarageTransportRoom.FRONT)
	ground.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = GarageKit.FLOOR
	paint.set_shader_parameter("tint", Color("525967"))
	ground.material_override = paint
	ground.position = Vector3((GarageTransportRoom.RIGHT + GarageTransportRoom.LEFT) * 0.5, 0, (GarageTransportRoom.BACK + GarageTransportRoom.FRONT) * 0.5)
	add_child(ground)
	for id: String in ["room", "things"]:
		PlaceKit.show(self, _piece(id), GarageKit.paint())
	_add_hatch()
	_add_words()
	_add_lamps()


## The middle of the window, and the glass of all three parts of it.
func _add_hatch() -> void:
	_shut = (GarageTransportRoom.SILL + GarageTransportRoom.TOP) * 0.5
	_hatch.position = Vector3(0, _shut, GarageTransportRoom.FRONT - 0.72)
	add_child(_hatch)
	PlaceKit.show(_hatch, _piece("hatch"), GarageKit.paint())
	var high := GarageTransportRoom.TOP - GarageTransportRoom.SILL
	var post := GarageTransportRoom.POST
	_add_glass(_hatch, Vector3.ZERO, Vector2(post * 2.0 - 0.8, high - 0.4))
	for pane: Vector2 in [Vector2(GarageTransportRoom.LEFT + 0.8, -post - 0.2), Vector2(post + 0.2, GarageTransportRoom.RIGHT - 0.8)]:
		_add_glass(self, Vector3((pane.x + pane.y) * 0.5, _shut, GarageTransportRoom.FRONT - 0.3), Vector2(pane.y - pane.x, high))


static func _add_glass(parent: Node3D, at: Vector3, size: Vector2) -> void:
	var pane := QuadMesh.new()
	pane.size = size
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.72, 1.0, 0.02)
	glass.disable_fog = true
	pane.material = glass
	var made := PlaceKit.show(parent, pane, glass, false)
	made.position = at


## The number on the floor, and on the wall the firm that has paid from the start.
func _add_words() -> void:
	var number := PlaceKit.words(self, "", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 8.4)), 2.4, Color("d8dde6"), true)
	var place := get_parent() as GaragePlace
	if place:
		place._numbers.append(number)
	var on_wall := Basis(Vector3.UP, PI * 0.5)
	# In two lines it is free of the crane and of the rib behind it, seen from the door.
	var firm := PlaceKit.words(self, PlaceHall.FIRMS[2].replace(" ", "\n"), Transform3D(on_wall, Vector3(GarageTransportRoom.LEFT + 0.02, 6.85, -13.1)), 0.42, Color("232a3a"), true)
	firm.line_spacing = -28.0


func _add_lamps() -> void:
	GarageKit.lamp(self, Vector3(5.6, 9.4, 6.4), Vector3(0, 1.2, 0), GarageKit.WARM, 9.0, 18.0, 40.0, true, 1.0)
	GarageKit.lamp(self, Vector3(-4.6, 9.4, -6.6), Vector3(0, 1.4, 0), Color("cfdcff"), 5.0, 16.0, 44.0, false, 0.4)
	beam(self, Vector3(5.6, 9.4, 6.4), Vector3(0, 1.2, 0), GarageKit.WARM, 11.0, 30.0, 0.06)
	for at: Vector3 in [Vector3(-7.0, 6.8, -10.0), Vector3(8.0, 6.8, -9.5), Vector3(5.0, 6.8, 9.0), Vector3(-3.0, 6.8, 18.0)]:
		GarageKit.bulb(self, at, GarageKit.WARM, 1.5, 13.0)
	GarageKit.bulb(self, Vector3(9.2, 1.7, -0.9), Color("ffc890"), 1.6, 5.5)
	GarageKit.bulb(self, Vector3(GarageTransportRoom.RIGHT - 1.6, 1.8, -5.0), Color("ffb040"), 0.6, 4.0)


# --- Outside, and who is on board ---

func _add_outside() -> void:
	add_child(_space)
	_space.build(EYE, PLANET_WAY, planet(), _what.get("track", ""), _what.get("teams", []))


## A crew of a few: one at work on the ship, two at the window, and one who has the evening off.
func _add_teams() -> void:
	var place := get_parent() as GaragePlace
	var suit := (place.color if place else Color("3a8a86")).lerp(Color.WHITE, 0.1)
	people.add(PlacePeople.Pose.WORK, to_hall(Vector3(-3.7, 0, 3.6)), Vector3(1, 0, -0.8), suit)
	people.add(PlacePeople.Pose.STAND, to_hall(Vector3(4.6, 0, -13.7)), Vector3(-0.5, 0, -1), suit)
	people.add(PlacePeople.Pose.STAND, to_hall(Vector3(5.7, 0, -13.9)), Vector3(-0.7, 0, -1), Color(0.85, 0.87, 0.9))
	people.add(PlacePeople.Pose.SIT, to_hall(Vector3(9.15, 0.05, -1.65)), Vector3(-1, 0, 0.15), suit)


func _add_traffic() -> void:
	pass


# --- The screen under the roof ---

## In a room this small it is turned to the sofa.
func screen_place() -> Transform3D:
	var at: Vector3 = how.screen - how.at
	var to := Vector3(4, 2, 16) - at
	return PlaceKit.facing(at, Vector3(to.x, to.y * 0.35, to.z).normalized())


func _add_screen(picture: Texture2D) -> void:
	var node := Node3D.new()
	screen = node
	node.transform = screen_place()
	node.scale = Vector3.ONE * float(how.screen_size)
	add_child(node)
	var kit := PlaceKit.new()
	kit.box(Vector3(0, 0, -0.8), Vector3(SCREEN.x + 1.6, SCREEN.y + 1.6, 1.4), GarageKit.DEEP, PlaceKit.SATIN, Basis.IDENTITY, 0.4)
	kit.box(Vector3(0, -SCREEN.y * 0.5 - 1.1, -0.6), Vector3(SCREEN.x + 1.6, 0.5, 1.2), Color.WHITE, PlaceKit.tinted(1.6))
	GarageKit.put(kit, node)
	PlaceKit.picture(node, picture, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)), SCREEN, 1.0)
	# It hangs from the roof on two straight bars, however it is turned.
	var bars := PlaceKit.new()
	for x: float in [-10.0, 10.0]:
		var foot := node.transform * Vector3(x, SCREEN.y * 0.5, -0.8)
		bars.bar(foot, Vector3(foot.x, GarageTransportRoom.HIGH, foot.z), 0.09, GarageKit.STEEL)
	GarageKit.put(bars, self)


# --- Leaving ---

## The hatch opens for a ship that sets off, and is shut again when it is back.
func _process(delta: float) -> void:
	super._process(delta)
	var place := get_parent() as GaragePlace
	var goes := place != null and place.is_leaving()
	_leaving = _leaving + delta if goes else 0.0
	_hatch.position.y = _shut + smoothstep(0.1, OPENS, _leaving) * (GarageTransportRoom.TOP - GarageTransportRoom.SILL + 0.6)
