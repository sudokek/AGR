class_name GaragePlace
extends Node3D
## The garage: the player's own place in the hall where everybody races from. Their ship stands
## in the middle, with the crane over it and the parts wall beside it, and the big door ahead.
## Arcade and the campaign both use it and add what is only theirs: spots to look at with
## `look`, notes with `notes`, and in the campaign the things from GarageCareer.
##
## Everything here is around the ship, in meters: -z is towards the door and +x right of it.

## What each of GarageHall.LOOKS has around the ship. With "people" there is a crowd that came
## for it, with "you" the player's own banners hang there.
const LOOKS := {
	"corner": {"stand": "cart", "crane": "old", "wall": "wire", "hum": 0.0},
	"bay": {"stand": "turntable", "crane": "yellow", "wall": "wall", "hum": 0.025},
	"middle": {"stand": "stage", "crane": "white", "wall": "wide", "hum": 0.05},
	"transport": {"stand": "turntable", "crane": "yellow", "wall": "wall", "hum": 0.03},
	"flagship": {"stand": "stage", "crane": "flying", "wall": "wide", "hum": 0.05},
}
const WALL := Vector3(-11.5, 0, -0.5)
## The spots every garage has, see GarageLook.add_spot(). Where there are three values, they are
## for the corner, the bay and the middle. A direction may lead to a spot that only some have.
const SPOTS := {
	"door": {
		"name": "Race", "eye": [Vector3(4.9, 1.15, 12.2), Vector3(5.2, 2.5, 15.0), Vector3(4.6, 5.9, 19.6)],
		"aim": [Vector3(-3.6, 3.9, 0), Vector3(-2.2, 3.7, 0), Vector3(-0.7, 4.2, 0)], "fov": [54.0, 52.0, 50.0], "turn": [-0.95, -0.8, -0.72], "soft": [95.0, 110.0, 230.0], "spin": true,
		"left": "parts", "right": "call", "up": "screen", "down": "ship", "tag": Vector3(0, 6.0, -9.0)},
	"parts": {
		"name": "Parts", "eye": [Vector3(-2.6, 2.1, 4.6), Vector3(-1.2, 3.3, 7.4), Vector3(-1.0, 3.6, 8.2)],
		"aim": [Vector3(-11.0, 1.8, -1.0), Vector3(-11.0, 3.2, -1.3), Vector3(-11.0, 3.4, -1.3)], "fov": 50.0, "turn": 0.0, "soft": 30.0,
		"left": "bench", "right": "door", "up": "hangar", "down": "ship", "tag": [Vector3(-11.0, 3.6, 4.5), Vector3(-11.0, 8.5, 3.4), Vector3(-11.0, 8.9, 3.4)]},
	"ship": {
		"name": "Ship", "eye": [Vector3(3.2, 2.6, 6.2), Vector3(3.7, 3.1, 7.7), Vector3(3.8, 3.8, 8.2)],
		"aim": [Vector3(1.3, 1.75, 0.1), Vector3(1.3, 2.0, 0.1), Vector3(1.4, 2.5, 0.1)], "fov": 46.0, "turn": -0.95, "soft": 12.0, "spin": true, "on_ship": true,
		"left": "parts", "right": "call", "up": "door", "down": "", "tag": Vector3(0, 0.5, 2.0)},
}
## Seconds from the start signal until the ship is out in the light.
const LEAVE := 3.6
const BLACK := Color("17181a")
const CLOTHES: Array[Color] = [Color("b04a40"), Color("3a62b0"), Color("c8a030"), Color("5a5f6a")]

## The ship is out of the door, after set_off(). What comes next may cover the screen now.
signal gone

## One of LOOKS.
var kind := ""
var hall: GarageHall
var ship := GarageShip.new()
var crane: GarageCrane
var _room_made := 0.0
var wall: GarageWall
var camera := Camera3D.new()
var look := GarageLook.new()
var notes := GarageNotes.new()
## The color, name and number the place is in, see wear().
var color := Color.WHITE
## Whose place it is, for everything their name is on. Without one it is the ship's name.
var team := ""
var _from := {}
var _room := false
var _step := 0
var _signs: Array[Label3D] = []
var _numbers: Array[Label3D] = []
var _names: Array[Label3D] = []
## The face and the number on each of the player's own cloths.
var _faces: Array[MeshInstance3D] = []
var _on_cloth: Array[Label3D] = []
var _drones: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _leaving := -1.0
var _path := Curve3D.new()
var _turn := 0.0
## Whether it takes a few frames to build itself instead of doing it all in one, and whether
## it is there.
var slowly := false
var built := false

static var _spark: QuadMesh


## A garage with this look, for a ship as ShipBuild.choice_of() gives it. `what` is for the
## hall, see GarageHall.make(). With "room" in it nobody and nothing stands close to the ship in a
## bay: for big ships that turn, and for things of the caller's own.
static func make(new_kind: String, for_ship: Dictionary, what := {}) -> GaragePlace:
	var made := GaragePlace.new()
	made.kind = new_kind
	made._step = mini(LOOKS.keys().find(new_kind), 2)
	made._from = for_ship
	match new_kind:
		"transport": made.hall = GarageTransport.build(what)
		"flagship": made.hall = GarageFlagship.build(what)
		_: made.hall = GarageHall.make(new_kind, what)
	made.look.changes = made.hall.spots
	made.color = GarageKit.color_of(for_ship)
	made._room = what.get("room", false)
	return made


## Makes the big shapes ahead, on any thread.
static func make_ahead() -> void:
	GarageHall.make_ahead()
	GarageTransport.make_ahead()
	GarageFlagship.make_ahead()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var steps: Array[Callable] = [_add_hall, _add_ship, _add_crane, _add_shelves, _add_story, hall.people.finish, _add_views, show_ship.bind(_from), _add_spots, _add_light]
	if not slowly:
		for step in steps:
			step.call()
	elif not await ToCard.one_by_one(self, steps, true):
		return
	built = true


func _add_hall() -> void:
	hall.slowly = slowly
	add_child(hall)
	while not hall.built:
		await get_tree().process_frame


func _add_ship() -> void:
	add_child(ship)
	ship.homemade = kind == "corner"
	ship.hum = LOOKS[kind].hum
	add_stand(ship, LOOKS[kind].stand)


func _add_crane() -> void:
	crane = GarageCrane.make(LOOKS[kind].crane)
	if _room:
		# The longest ships would turn through its post.
		crane.kind = crane.kind.merged({"foot": Vector3(-6.2, 0, -2.6)}, true)
	add_child(crane)
	ship.roof = crane.room()


func _add_shelves() -> void:
	wall = GarageWall.make(LOOKS[kind].wall)
	wall.position = WALL
	wall.rotation.y = PI * 0.5
	add_child(wall)


func _add_views() -> void:
	add_child(camera)
	camera.far = 9000.0
	add_child(notes)
	add_child(look)
	look.ship = ship
	look.zooms = true


## What the place mirrors and what its colors light up, which is most of all around the ship.
func _add_light() -> void:
	var whole := hall.room()
	var near := AABB(Vector3(-22, 0, -22), Vector3(44, 40, 44)).intersection(whole)
	RoomLight.open(self, "%s %s" % [kind, _room], near, whole, Vector3(1.0, 5.2, 5.0), 3.0)


func _add_spots() -> void:
	for id: String in SPOTS:
		look.add_spot(id, spot_for(SPOTS[id]))
	look.home = "door"
	look.add_thing("parts", -1, wall, wall.box())
	look.add_thing("ship", -1, ship, AABB(Vector3(-2.6, 0, -4.2), Vector3(5.2, 3.4, 8.4)))
	camera.make_current()
	look.start(camera, self, notes)


## One of SPOTS, or of a table like it, with only the values for this look.
func spot_for(what: Dictionary) -> Dictionary:
	var found := what.duplicate()
	for key: String in found:
		if found[key] is Array:
			found[key] = found[key][_step]
	return found


# --- The ship and whose place it is ---

## Puts a ship on the stand, and the whole place in its colors.
func show_ship(new_ship: Dictionary, owned := Callable()) -> void:
	ship.show_ship(new_ship)
	wear(new_ship)
	wall.show_parts(new_ship, owned)


## Puts the place in a ship's color, with its name and the player's number.
func wear(new_ship: Dictionary) -> void:
	color = GarageKit.color_of(new_ship)
	# One that is only drawn ahead leaves the color to the garage the player is in.
	if not get_viewport() is WarmUp:
		GarageKit.tint(color)
	var called := (team if team else str(new_ship.get("name", ""))).to_upper()
	var plate := ShipBuild.plate(ShipBuild.number())
	wall.say(("%s  %s" % [called, plate]).strip_edges())
	for label in _numbers:
		label.text = plate
	for label in _signs:
		label.modulate = Color(color, label.modulate.a)
	for label in _names:
		label.text = called
	hall.wear(called, plate)
	# A racer's ship has that racer's face on its cloth. Players don't hang up their own: there
	# the number takes its place.
	var driver := Fleet.has(new_ship.get("ship", "")) and not new_ship.has("pilot")
	for i in _faces.size():
		_faces[i].visible = driver
		if driver:
			(_faces[i].mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture = Portraits.in_ship(new_ship)
		_on_cloth[i].position.y = _on_cloth[i].get_meta("low") + (0.0 if driver else 4.6)
		_on_cloth[i].scale = Vector3.ONE * (1.0 if driver else 1.75)


## The parts shop for this garage: its crane and its wall are in it already.
func shop() -> GarageShop:
	var made := GarageShop.new(ship, crane, wall)
	made.took.connect(func(_stop: String, _id: Variant) -> void: wear(made.fitted))
	return made


## Going through ships on this garage's stand.
func ships() -> GarageShips:
	var made := GarageShips.new(ship)
	made.shown.connect(func(id: String) -> void:
		var choice := GarageShips.choice_of(id)
		wear(choice)
		wall.show_parts(choice))
	return made


# --- Stands ---

## Puts a stand under a ship: "cart", "turntable" or "stage". It turns along with the ship.
static func add_stand(under: GarageShip, which: String) -> void:
	var kit := PlaceKit.new()
	var still := PlaceKit.new()
	var props := PlaceKit.new()
	match which:
		"cart":
			_draw_cart(kit)
			under.high = 1.18
		"turntable":
			var disc: Array[Vector2] = [Vector2(4.5, 0.0), Vector2(4.5, 0.22), Vector2(4.2, 0.3), Vector2(0, 0.3)]
			kit.turned(disc, Vector3.ZERO, 24, Color("3a404c"), PlaceKit.SATIN)
			GarageKit.ring(kit, 4.35, 0.27, Color.WHITE, PlaceKit.tinted(1.6))
			for z: float in [-1.6, 1.7]:
				props.box(Vector3(0, 0.75, z), Vector3(0.5, 0.95, 0.5), GarageKit.STEEL, PlaceKit.SATIN, Basis.IDENTITY, 0.08)
				props.box(Vector3(0, 1.22, z), Vector3(1.9, 0.14, 0.4), Color(0.9, 0.9, 0.9), GarageKit.YOURS, Basis.IDENTITY, 0.05)
			under.high = 1.3
			under.props_down = 1.05
			under.props_gone = 0.45
		"stage":
			var low: Array[Vector2] = [Vector2(7.4, 0.0), Vector2(7.4, 0.3), Vector2(7.1, 0.42), Vector2(0, 0.42)]
			still.turned(low, Vector3.ZERO, 32, Color("2b2f38"), PlaceKit.SATIN)
			GarageKit.ring(still, 7.25, 0.36, Color("fff0d0"), PlaceKit.glow(2.6))
			GarageKit.put(still, under)
			var disc: Array[Vector2] = [Vector2(5.2, 0.42), Vector2(5.2, 0.72), Vector2(4.9, 0.82), Vector2(0, 0.82)]
			kit.turned(disc, Vector3.ZERO, 32, Color("3a404c"), PlaceKit.SATIN)
			GarageKit.ring(kit, 5.05, 0.78, Color.WHITE, PlaceKit.tinted(2.6))
			for z: float in [-1.7, 1.9]:
				props.box(Vector3(0, 0.98, z), Vector3(0.9, 0.34, 0.9), GarageKit.STEEL, PlaceKit.SATIN, Basis.IDENTITY, 0.1)
				props.box(Vector3(0, 1.17, z), Vector3(0.6, 0.06, 0.6), Color.WHITE, PlaceKit.tinted(3.0))
			under.high = 1.62
			under.props_down = 0.45
			under.props_gone = 0.97
	GarageKit.put(kit, under.table)
	if under.props_down > 0.0:
		under.props = GarageKit.put(props, under.table)


## A cart that belongs to somebody else, with trestles on it.
static func _draw_cart(kit: PlaceKit) -> void:
	kit.box(Vector3(0, 0.42, 0), Vector3(2.3, 0.16, 5.4), Color("ae873b"), PlaceKit.MATTE, Basis.IDENTITY, 0.04)
	for z: float in [-2.2, 2.2]:
		for x: float in [-0.95, 0.95]:
			kit.tube(Vector3(x - 0.1, 0.18, z), Vector3(x + 0.1, 0.18, z), 0.18, 10, BLACK)
		kit.box(Vector3(0, 0.3, z), Vector3(2.0, 0.1, 0.1), Color("3a3a3c"))
	for z: float in [-1.5, 1.6]:
		for x: float in [-1.0, 1.0]:
			kit.bar(Vector3(x, 0.5, z), Vector3(x * 0.55, 1.12, z), 0.1, GarageKit.RUST)
		kit.box(Vector3(0, 1.12, z), Vector3(1.7, 0.1, 0.16), Color("8a7a58"))
	kit.bar(Vector3(-1.1, 0.42, 2.7), Vector3(-0.7, 0.9, 3.7), 0.07, GarageKit.RUST)
	kit.bar(Vector3(-0.7, 0.9, 3.7), Vector3(0.1, 0.9, 3.7), 0.07, GarageKit.RUST)


# --- What tells how far the player has come ---

func _add_story() -> void:
	var kit := PlaceKit.new()
	match kind:
		"corner":
			_draw_corner(kit)
		"bay":
			_draw_bay(kit)
		"middle":
			_draw_middle(kit)
		_:
			# A room of its own brings all of it along.
			hall.furnish(self)
			return
	GarageKit.put(kit, self)


func _box(kit: PlaceKit, at: Vector3, size: Vector3, paint: Color, look_of := PlaceKit.MATTE, turn := 0.0) -> void:
	kit.box(at + Vector3.UP * size.y * 0.5, size, paint, look_of, Basis(Vector3.UP, turn), 0.03)


## One lamp, some boxes, tape on the floor and nobody but the driver.
func _draw_corner(kit: PlaceKit) -> void:
	var tape := Color("c8b890")
	for side: Array in [[Vector3(-9.6, 0, -8.5), Vector3(9.8, 0, -8.5)], [Vector3(9.8, 0, -8.5), Vector3(9.8, 0, 13.0)], [Vector3(-9.6, 0, -8.5), Vector3(-9.6, 0, 13.0)]]:
		var from: Vector3 = side[0]
		var till: Vector3 = side[1]
		for i in 14:
			kit.bar(from.lerp(till, i / 14.0) + Vector3.UP * 0.012, from.lerp(till, (i + 0.72) / 14.0) + Vector3.UP * 0.012, 0.11, tape, PlaceKit.MATTE, 0.012)
	_add_work_lamp(kit, Vector3(-2.4, 0, 6.2))
	GarageKit.lamp(self, Vector3(6.0, 4.6, 7.0), Vector3(0, 1.0, 0), Color("b8c8e0"), 2.6, 14.0, 40.0)
	# Boxes, a tool chest and a drum.
	_box(kit, Vector3(5.9, 0, 3.4), Vector3(1.1, 0.8, 0.9), Color("6a5a40"), PlaceKit.MATTE, 0.35)
	_box(kit, Vector3(7.1, 0, 2.3), Vector3(0.9, 0.6, 0.9), Color("4a5a5c"), PlaceKit.MATTE, -0.2)
	_box(kit, Vector3(-5.6, 0, 5.6), Vector3(1.2, 0.9, 0.6), Color("9a3a2a"), PlaceKit.MATTE, -0.3)
	kit.tube(Vector3(6.9, 0, 5.0), Vector3(6.9, 0.85, 5.0), 0.3, 10, Color("4a6a7a"))
	# The number, on a piece of cardboard on the box.
	var card := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -0.16), Vector3(5.6, 1.05, 3.55))
	kit.box(card.origin, Vector3(0.72, 0.5, 0.03), Color("d8d0bc"), PlaceKit.MATTE, card.basis)
	_numbers.append(PlaceKit.words(self, "", card * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02)), 0.3, Color("201d18"), true))
	_box(kit, Vector3(3.0, 0, 3.7), Vector3(0.6, 0.5, 0.5), Color("6a5a40"), PlaceKit.MATTE, 0.4)
	# Everybody else has somewhere to be. Who works on the ship is GarageWork's.
	for i in 7:
		var x := -16.0 - i * 2.3
		_walker(Vector3(x, 0, 24 - i * 3), Vector3(x + 2.0, 0, -80 + i * 9), i, 1.2 + 0.15 * (i % 3))


## A lamp on three legs that shines on the ship, with its cable.
func _add_work_lamp(kit: PlaceKit, at: Vector3) -> void:
	var iron := Color("2c2e33")
	for a: float in [0.3, 2.4, 4.5]:
		kit.bar(at + Vector3(0, 1.0, 0), at + Vector3(cos(a) * 0.8, 0, sin(a) * 0.8), 0.05, iron)
	kit.bar(at + Vector3(0, 0.9, 0), at + Vector3(0, 4.3, 0), 0.06, iron)
	var tilt := Basis.looking_at(Vector3(2.2, -2.6, -5.6), Vector3.UP)
	kit.box(at + Vector3(0, 4.35, 0), Vector3(0.52, 0.4, 0.5), GarageKit.AMBER, PlaceKit.MATTE, tilt, 0.04)
	kit.box(at + Vector3(0, 4.35, 0) + tilt * Vector3(0, 0, -0.26), Vector3(0.42, 0.3, 0.06), Color("fff0d0"), PlaceKit.glow(9.0), tilt)
	kit.cable(at + Vector3(0, 0.9, 0), Vector3(-9.4, 0.02, 9.4), 0.4, 0.04, BLACK)
	GarageKit.lamp(self, at + Vector3(0.15, 4.25, -0.4), Vector3(0.2, 0.9, 0.2), Color("ffd9a0"), 12.0, 14.0, 44.0, true, 2.0)


## A bay with the number on the floor, a crew, the first sponsor and one camera.
func _draw_bay(kit: PlaceKit) -> void:
	kit.box(Vector3(0, 0.008, 1.5), Vector3(18.8, 0.012, 22.0), Color("3a404b"), PlaceKit.SATIN)
	for x: float in [-1.0, 1.0]:
		kit.box(Vector3(x * 9.4, 0.016, 1.5), Vector3(0.22, 0.02, 22.0), Color.WHITE, PlaceKit.tinted(0.7))
		kit.box(Vector3(0, 0.016, 1.5 + x * 11.0), Vector3(18.8, 0.02, 0.22), Color.WHITE, PlaceKit.tinted(0.7))
	var number := PlaceKit.words(self, "", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.03, 8.3)), 2.6, Color.WHITE, true)
	_numbers.append(number)
	_signs.append(number)
	# A low wall on the right with the first firm that pays for something.
	kit.box(Vector3(13.6, 0.8, 3.0), Vector3(0.3, 1.6, 15.0), GarageKit.PANEL, PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	kit.box(Vector3(13.6, 1.72, 3.0), Vector3(0.44, 0.24, 15.2), Color(0.9, 0.9, 0.9), GarageKit.YOURS)
	kit.box(Vector3(13.4, 2.4, -7.6), Vector3(0.4, 4.8, 6.0), Color("e8e4da"), PlaceKit.SATIN, Basis.IDENTITY, 0.05)
	PlaceKit.words(self, PlaceHall.FIRMS[2], Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(13.18, 2.6, -7.6)), 0.62, PlaceHall.FIRM_COLORS[2].darkened(0.2), true)
	kit.box(Vector3(13.17, 1.7, -7.6), Vector3(0.03, 0.12, 4.2), PlaceHall.FIRM_COLORS[2])
	GarageKit.lamp(self, Vector3(2.5, 6.2, 5.0), Vector3(0, 1.2, 0), GarageKit.WARM, 6.5, 14.0, 46.0, true, 1.2)
	GarageKit.lamp(self, Vector3(-3.0, 6.0, -4.0), Vector3(0, 1.4, 0), Color("cfe0ff"), 5.0, 12.0, 46.0, false, 0.4)
	for at: Vector3 in [Vector3(5.9, 0, 4.9), Vector3(7.4, 0, 0.4), Vector3(-6.6, 0, 5.4)]:
		if _room and at.z > 1.0:
			continue
		kit.box(at + Vector3(0, 0.55, 0), Vector3(1.4, 0.9, 0.7), Color(0.8, 0.8, 0.8), GarageKit.YOURS, Basis.IDENTITY, 0.05)
		for i in 3:
			kit.box(at + Vector3(0, 0.32 + i * 0.25, 0.36), Vector3(1.2, 0.03, 0.02), GarageKit.DARK)
	# The first people who came to see this ship.
	_add_seats(kit, 1.0, 17.0, 4, Vector2(-7.0, 13.0), 0.22, 3)
	GarageKit.lamp(self, Vector3(12.0, 9.0, 3.0), Vector3(19.0, 2.0, 3.0), Color("cfe0ff"), 5.0, 18.0, 60.0, false, 0.2)
	# In the arcade the next ship's name is where they stand in the career.
	_person(PlacePeople.Pose.STAND, Vector3(10.4, 0, -6.4) if _room else Vector3(10.6, 0, -2.4), Vector3(-1, 0, 0.3), Color(0.85, 0.87, 0.9))
	for i in 6:
		_walker(Vector3(-15.5 - i * 2.4, 0, 30 - i * 5), Vector3(-14.5 - i * 2.4, 0, -62 + i * 6), i, 1.25)
	_add_drone(Vector3(6.4, 5.6, -7.5), 1.6, 0.35)


## The middle of the hall: the press at the rope, the crowd in the player's color, their face
## and number on the cloths, and cameras that circle the ship.
func _draw_middle(kit: PlaceKit) -> void:
	GarageKit.lamp(self, Vector3(4.5, 11.0, 8.0), Vector3(0, 1.4, 0), Color("fff2dc"), 13.0, 20.0, 30.0, true, 2.4)
	GarageKit.lamp(self, Vector3(-6.0, 11.0, 3.0), Vector3(0, 1.4, 0), Color("ffe0b0"), 7.5, 18.0, 30.0, false, 2.0)
	GarageKit.lamp(self, Vector3(2.0, 10.0, -8.0), Vector3(0, 1.4, 0), Color("bcd4ff"), 8.0, 18.0, 30.0, false, 0.6)
	hall.beam(self, Vector3(4.5, 11.0, 8.0), Vector3(0, 1.4, 0), Color("fff2dc"), 12.0, 24.0, 0.1)
	hall.beam(self, Vector3(-6.0, 11.0, 3.0), Vector3(0, 1.4, 0), Color("ffe0b0"), 11.0, 24.0, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_add_press(kit, rng)
	# Stands on both sides, full of people.
	for side: float in [-1.0, 1.0]:
		_add_seats(kit, side, 19.0, 7, Vector2(-20.4, 12.6), 0.55, 5)
		for k in 3:
			var words := PlaceKit.words(self, [PlaceHall.FIRMS[k], "", PlaceHall.FIRMS[k + 3]][k], PlaceKit.facing(Vector3(side * 17.88, 0.58, 6.0 - k * 10.0), Vector3(-side, 0, 0)), 0.55, Color.WHITE, true)
			if k == 1:
				_numbers.append(words)
		_add_banner(Vector3(side * 21.5, 14.4, -27.0), Vector2(7.4, 15.6), -side * 0.35)
	for k in 3:
		_add_drone(Vector3(0, 6.6 + k * 1.2, -4.0), 8.5 + k * 1.8, 0.2 * (1.0 if k != 1 else -1.0))
	for i in 22:
		var x := (-1.0 if i % 2 else 1.0) * rng.randf_range(20.0, 27.0)
		_flashes.append({"at": Vector3(x, 1.0 + (absf(x) - 19.0) * 0.56 + 1.7, rng.randf_range(-20, 12)), "wait": rng.randf_range(0.0, 7.0)})


## Two ropes in front of the ship, so that the way to the door stays free, and the press.
func _add_press(kit: PlaceKit, rng: RandomNumberGenerator) -> void:
	var lines: Array[Array] = [[], []]
	for side in 2:
		for i in 7:
			var a := (lerpf(-1.15, -0.42, i / 6.0) if side == 0 else lerpf(0.42, 1.0, i / 6.0)) - PI * 0.5
			var post := Vector3(cos(a), 0, sin(a)) * 11.0
			lines[side].append(post)
			kit.bar(post, post + Vector3(0, 1.0, 0), 0.07, GarageKit.GOLD, PlaceKit.METAL)
			kit.tube(post, post + Vector3(0, 0.05, 0), 0.2, 8, GarageKit.GOLD.darkened(0.2), PlaceKit.METAL)
			if i > 0:
				kit.cable((lines[side][i - 1] as Vector3) + Vector3(0, 0.95, 0), post + Vector3(0, 0.95, 0), 0.2, 0.05, Color("9a2030"), 5)
	# In three rows behind the rope, each with room to stand.
	var i := 0
	for side in 2:
		for row in 3:
			for k in 9:
				var t := (k + 0.5 * (row % 2) + rng.randf_range(0.1, 0.4)) / 9.6 * 5.99
				var on := (lines[side][int(t)] as Vector3).lerp(lines[side][int(t) + 1], t - int(t))
				var at := on + on.normalized() * (0.8 + row * 1.05 + rng.randf_range(-0.15, 0.15))
				var shoots := i % 2 == 0
				_person(PlacePeople.Pose.CAMERA if shoots else PlacePeople.Pose.STAND if i % 3 else PlacePeople.Pose.CHEER, at, -at, [Color("5a606c"), Color("7a6a5a"), Color("4a5a70"), Color("8a4a4a")][i % 4], rng.randf_range(0.93, 1.07))
				if shoots:
					_flashes.append({"at": at + Vector3(0, 1.72, 0) - at.normalized() * 0.8, "wait": rng.randf_range(0.0, 4.0)})
				i += 1


func _person(pose: PlacePeople.Pose, at: Vector3, way: Vector3, suit: Color, size := 1.0) -> void:
	hall.people.add(pose, hall.to_hall(at), way, suit, size)


func _walker(from: Vector3, till: Vector3, number: int, speed: float) -> void:
	hall.people.walk(hall.to_hall(from), hall.to_hall(till), CLOTHES[number % 4], speed, fposmod(number * 0.23, 1.0))


## Rows of people beside the bay, `yours` of them in the player's color.
func _add_seats(kit: PlaceKit, side: float, from_x: float, rows: int, along: Vector2, yours: float, start: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	var long := along.y - along.x
	var middle := (along.x + along.y) * 0.5
	for row in rows:
		var x := side * (from_x + row * 1.5)
		kit.box(Vector3(x, 0.5 + row * 0.42, middle), Vector3(1.6, 1.0 + row * 0.84, long + 1.0), Color("2f3541") if row % 2 else Color("363d4a"))
		for i in int(long / 1.04):
			if rng.randf() < 0.86:
				var shade: Color = color if rng.randf() < yours else [Color("d8d8d8"), CLOTHES[1], CLOTHES[0], CLOTHES[3]][rng.randi() % 4]
				var at := Vector3(x, 1.0 + row * 0.84, along.x + 0.5 + i * 1.04 + rng.randf_range(-0.15, 0.15))
				_person(PlacePeople.Pose.CHEER if rng.randf() < yours else PlacePeople.Pose.STAND, at, Vector3(-side, 0, 0.2), shade, rng.randf_range(0.92, 1.06))
	kit.box(Vector3(side * (from_x - 1.0), 0.55, middle), Vector3(0.2, 1.1, long + 1.0), Color(0.9, 0.9, 0.9), GarageKit.YOURS)
	kit.box(Vector3(side * (from_x - 1.12), 1.12, middle), Vector3(0.1, 0.06, long + 1.0), Color("fff0d0"), PlaceKit.glow(2.0))


## The player's own cloth: number and name, and the face of a racer whose ship it is.
func _add_banner(at: Vector3, size: Vector2, turn: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	add_child(node)
	var kit := PlaceKit.new()
	GarageHall.cloth(kit, size, Color(0.92, 0.92, 0.92), Vector2(0.8, 0.1))
	GarageKit.put(kit, node)
	_faces.append(PlaceKit.picture(node, Portraits.in_ship(_from), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 - size.x * 0.5 - 0.4, 0.1)), Vector2.ONE * size.x * 0.94, 0.0, true))
	var number := PlaceKit.words(node, "", Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.5 + 4.6, 0.1)), 3.0, Color.WHITE, true)
	number.set_meta("low", number.position.y)
	_numbers.append(number)
	_on_cloth.append(number)
	_names.append(PlaceKit.words(node, "", Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.5 + 2.1, 0.1)), 0.9, Color.WHITE, true))
	GarageKit.lamp(node, Vector3(0, -size.y * 0.5 - 1.0, 8.0), Vector3(0, 0.5, 0), Color("fff4e4"), 5.0, 22.0, 42.0)


# --- Things that move ---

## A camera that flies: a body with a lens and four rotors, looking at the ship.
func _add_drone(middle: Vector3, radius: float, speed: float) -> void:
	var node := Node3D.new()
	add_child(node)
	var kit := PlaceKit.new()
	kit.box(Vector3.ZERO, Vector3(0.42, 0.24, 0.56), Color("dfe3ea"), PlaceKit.SATIN, Basis.IDENTITY, 0.06)
	kit.tube(Vector3(0, -0.06, -0.26), Vector3(0, -0.06, -0.46), 0.12, 10, BLACK, PlaceKit.METAL)
	kit.box(Vector3(0, 0.1, -0.29), Vector3(0.08, 0.05, 0.03), Color("ff3a28"), PlaceKit.glow(7.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.bar(Vector3(x * 0.16, 0.05, z * 0.18), Vector3(x * 0.44, 0.1, z * 0.44), 0.05, GarageKit.PANEL)
			kit.tube(Vector3(x * 0.44, 0.08, z * 0.44), Vector3(x * 0.44, 0.13, z * 0.44), 0.21, 10, GarageKit.DARK)
	GarageKit.put(kit, node)
	_drones.append({"node": node, "middle": middle, "radius": radius, "speed": speed, "at": _drones.size() * 2.1})


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	if ship.room != _room_made:
		_room_made = ship.room
		crane.make_room(_room_made)
	for one in _drones:
		one.at += one.speed * delta
		var node: Node3D = one.node
		node.position = (one.middle as Vector3) + Vector3(cos(one.at) * one.radius, sin(time * 0.9 + one.at) * 0.25, sin(one.at) * one.radius)
		node.look_at(to_global(Vector3(0, 1.4, 0)))
	for one in _flashes:
		one.wait -= delta
		if one.wait <= 0.0:
			one.wait = randf_range(1.5, 7.0)
			_flash(one.at)
	if _leaving >= 0.0 and _leaving < LEAVE:
		_fly_on(delta)


## A camera flash, there for a blink.
func _flash(at: Vector3) -> void:
	if _spark == null:
		_spark = _flash_mesh()
	var made := MeshInstance3D.new()
	made.mesh = _spark
	made.position = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	var fade := create_tween()
	fade.tween_property(made, "scale", Vector3.ONE * 0.05, 0.16)
	fade.tween_callback(made.queue_free)


static func _flash_mesh() -> QuadMesh:
	var made := QuadMesh.new()
	made.size = Vector2(0.7, 0.7)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.billboard_keep_scale = true
	paint.albedo_texture = GarageNotes._fade([Color.WHITE, Color(0.8, 0.9, 1.0, 0.3), Color(0, 0, 0, 0)], [0.0, 0.25, 1.0], true)
	paint.albedo_color = Color(1.6, 1.6, 1.8)
	made.material = paint
	return made


# --- Off to the race ---

## The ship turns to the door, its engines catch, and it flies out into the light with the
## camera behind it. `gone` comes just before the end. Until then call_back() stops it.
func set_off() -> void:
	if _leaving >= 0.0:
		return
	_leaving = 0.0
	look.active = false
	notes.show_all(false)
	crane.pull_up()
	var from := ship.position + Vector3(0, ship.body.position.y, 0)
	var way := (hall.from_hall(Vector3.ZERO) - from) * Vector3(1, 0, 1)
	_path.clear_points()
	_path.add_point(from, Vector3.ZERO, way.normalized() * way.length() * 0.2)
	_path.add_point(from + way + Vector3(0, 3.0, 4.0), Vector3(-way.x * 0.12, -1.5, -way.z * 0.35), Vector3(0, 1.0, -50))
	_path.add_point(from + way + Vector3(0, 26.0, -330), Vector3(0, -4, 120))
	_turn = ship.table.rotation.y
	_from = {"eye": camera.position, "aim": to_local(camera.global_position - camera.global_basis.z * 12.0), "fov": camera.fov, "ship": ship.choice}


func is_leaving() -> bool:
	return _leaving >= 0.0


## The ship is on its stand again, and the player looks at the first spot.
func call_back() -> void:
	if _leaving < 0.0:
		return
	_leaving = -1.0
	hall.clear_air(0.0)
	ship.body.top_level = false
	ship.show_ship(_from.ship)
	notes.show_all(true)
	look.active = true
	look.go(look.home)


func _fly_on(delta: float) -> void:
	var before := _leaving
	_leaving = minf(_leaving + delta, LEAVE)
	var time := _leaving
	var turning := smoothstep(0.0, 0.75, time)
	var going := clampf((time - 0.55) / (LEAVE - 0.55), 0.0, 1.0)
	var long := _path.get_baked_length()
	var far := long * pow(going, 2.5)
	ship.burn(lerpf(0.3, 2.0, smoothstep(0.2, 1.4, time)), lerpf(0.2, 2.8, smoothstep(0.3, 1.5, time)))
	var spot := _path.sample_baked(far, true)
	var next := _path.sample_baked(minf(far + 3.0, long), true)
	var way := (next - spot).normalized() if far < long - 3.5 else Vector3.FORWARD
	var heading := lerp_angle(_turn, atan2(-way.x, -way.z), turning)
	if far < 0.5:
		ship.table.rotation.y = heading
	var lift := smoothstep(0.35, 1.1, time) * 0.45
	ship.body.top_level = true
	ship.body.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(asin(clampf(way.y, -1, 1)), heading, 0.0)).scaled(Vector3.ONE * GarageShip.SIZE), spot + Vector3.UP * lift)
	# The camera swings in behind and stays a little back, so that the ship pulls away.
	var behind := spot - way * lerpf(8.5, 12.0, going) + Vector3(1.6 * (1.0 - going), lerpf(2.6, 3.4, going), 0)
	var share := smoothstep(0.1, 1.15, time)
	var eye := (_from.eye as Vector3).lerp(behind, share)
	var aim := (_from.aim as Vector3).lerp(spot + way * 9.0 + Vector3.UP * 1.4, share)
	camera.look_at_from_position(to_global(eye), to_global(aim))
	camera.fov = lerpf(_from.fov, look._fov(66.0), smoothstep(0.6, LEAVE, time))
	look._lens.dof_blur_far_enabled = false
	hall.clear_air(smoothstep(1.2, 2.0, time))
	if before < LEAVE - 0.35 and time >= LEAVE - 0.35:
		gone.emit()
