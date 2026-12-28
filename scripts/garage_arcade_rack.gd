class_name GarageArcadeRack
extends Node3D
## The paint shelf: a can for every main, accent and cockpit color and a bottle for every flame, on four
## steps one behind the other, so that the ship can be seen over them. It looks along its own +z.
## The ones that are on the ship stand on a bright plate. GarageArcadePaint goes through them.

const ROWS: Array[String] = ["main", "accent", "glass", "flame"]
const SIGNS := {"main": "MAIN", "accent": "ACCENT", "glass": "COCKPIT", "flame": "FLAME"}
## How high each step is and how far in front (m), in the order of ROWS.
const STEPS: Array[Vector2] = [Vector2(1.3, -0.84), Vector2(1.0, -0.42), Vector2(0.7, 0.0), Vector2(0.4, 0.42)]
const DEEP := 0.42
## The middle of all steps, seen from the side.
const MIDDLE := -0.21
const GAP := 0.262
## The ship's own color stands a little apart from the others.
const APART := 0.16
const WIDE := 6.7
const RADIUS := 0.098
const HIGH := 0.23
## How much bigger the picked one is.
const PICKED := 1.28
const SIDES := 14
## Where it stands in the bay, and how it is turned: so that from behind it the ship is left of
## the middle, over the cans.
const PLACE := Vector3(5.85, 0, 4.95)
const TURN := deg_to_rad(30.0)
## Which way the ship's nose points while the player paints, and while they pick a flame: right,
## and towards them or away from them.
const NOSE := -1.75
const TAIL := -0.35
const PLATE_DIM := Color("8a93a5")

var _paints: Array[MultiMesh] = []
var _tins: Array[MultiMesh] = []
var _plates: Array[MeshInstance3D] = []
var _lit := StandardMaterial3D.new()
var _dim := StandardMaterial3D.new()

static var _shapes := {}


func _init() -> void:
	transform = Transform3D(Basis(Vector3.UP, TURN), PLACE)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for paint: StandardMaterial3D in [_lit, _dim]:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.albedo_color = GarageKit.GOLD * 1.7
	_dim.albedo_color = PLATE_DIM
	# The light comes from so far behind that shadows would only be streaks on the steps.
	PlaceKit.show(self, _shape("shelf"), GarageKit.paint(), false)
	for row in ROWS.size():
		var bottles := ROWS[row] == "flame"
		_paints.append(_add_many(_shape("glass" if bottles else "can"), count(row)))
		_tins.append(_add_many(_shape("valve" if bottles else "tin"), count(row)))
		var plate := PlaceKit.show(self, _shape("plate"), _dim, false)
		_plates.append(plate)
		var at := Vector3(-WIDE * 0.5 + 0.12, STEPS[row].x - 0.1, STEPS[row].y + DEEP * 0.5 + 0.012)
		PlaceKit.words(self, SIGNS[ROWS[row]], Transform3D(Basis.IDENTITY, at), 0.085, Color(0.9, 0.92, 0.96), true, HORIZONTAL_ALIGNMENT_LEFT)
	GarageKit.lamp(self, Vector3(0, 3.8, 3.4), Vector3(0, 0.8, 0), GarageKit.WARM, 6.0, 8.0, 58.0)


static func count(row: int) -> int:
	return ShipPaint.SLOTS[ROWS[row]].size()


## Where one stands, in the shelf's own space.
static func spot(row: int, index: int) -> Vector3:
	var all := count(row)
	var x := (index - (all - 1) * 0.5) * GAP + (APART * 0.5 if index else -APART * 0.5)
	return Vector3(x, STEPS[row].x, STEPS[row].y)


# --- Shapes ---

static func _shape(id: String) -> Mesh:
	if not _shapes.has(id):
		var kit := PlaceKit.new()
		match id:
			"shelf":
				_draw_shelf(kit)
			"can":
				_disc(kit, 0.02, HIGH - 0.03, RADIUS, Color.WHITE)
				_disc(kit, HIGH - 0.03, HIGH + 0.004, RADIUS * 0.82, Color.WHITE)
			"tin":
				_disc(kit, 0.0, 0.025, RADIUS * 1.06, PLATE_DIM, PlaceKit.METAL)
				_disc(kit, HIGH - 0.03, HIGH - 0.004, RADIUS * 1.06, PLATE_DIM, PlaceKit.METAL)
			"glass":
				_disc(kit, 0.07, 0.21, RADIUS * 0.88, Color.WHITE, PlaceKit.glow(1.5))
			"valve":
				_disc(kit, 0.0, 0.07, RADIUS, GarageKit.STEEL, PlaceKit.SATIN)
				var top: Array[Vector2] = [Vector2(RADIUS, 0.21), Vector2(RADIUS, 0.25), Vector2(0.03, 0.32), Vector2(0.03, 0.36), Vector2(0, 0.36)]
				kit.turned(top, Vector3.ZERO, SIDES, GarageKit.STEEL, PlaceKit.SATIN)
				kit.box(Vector3(0, 0.375, 0), Vector3(0.12, 0.03, 0.04), GarageKit.AMBER)
			"plate":
				_disc(kit, 0.0, 0.012, RADIUS * PICKED * 1.17, Color.WHITE)
		_shapes[id] = kit.mesh()
	return _shapes[id]


static func _disc(kit: PlaceKit, from: float, till: float, radius: float, color: Color, look := PlaceKit.SATIN) -> void:
	var profile: Array[Vector2] = [Vector2(radius, from), Vector2(radius, till), Vector2(0, till)]
	kit.turned(profile, Vector3.ZERO, SIDES, color, look)


static func _draw_shelf(kit: PlaceKit) -> void:
	for row in STEPS.size():
		var step := STEPS[row]
		# It ends inside the plate on top. Two faces at the same height would flicker.
		kit.box(Vector3(0, step.x * 0.5 + 0.035, step.y), Vector3(WIDE, step.x - 0.13, DEEP), GarageKit.PANEL, PlaceKit.SATIN)
		kit.box(Vector3(0, step.x - 0.02, step.y), Vector3(WIDE, 0.04, DEEP + 0.02), Color("6d7686"), PlaceKit.SATIN)
	var back := STEPS[0]
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (WIDE * 0.5 + 0.05), back.x * 0.5 + 0.04, MIDDLE), Vector3(0.1, back.x + 0.08, DEEP * STEPS.size() + 0.04), Color(0.9, 0.9, 0.9), GarageKit.YOURS)
	kit.box(Vector3(0, back.x + 0.05, back.y - DEEP * 0.5 - 0.03), Vector3(WIDE + 0.2, 0.1, 0.06), Color(0.9, 0.9, 0.9), GarageKit.YOURS)


func _add_many(shape: Mesh, many: int) -> MultiMesh:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.mesh = shape
	all.instance_count = many
	for i in many:
		all.set_instance_color(i, Color.WHITE)
	var made := MultiMeshInstance3D.new()
	made.multimesh = all
	made.material_override = GarageKit.paint()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return all


# --- What is picked ---

## Shows the colors of a ship: the cans that are on it stand out, most of all in the row the
## player is at (-1 for none).
func show_colors(choice: Dictionary, lit := -1) -> void:
	for row in ROWS.size():
		var slot := ROWS[row]
		var ids: Array = ShipPaint.SLOTS[slot].keys()
		var on := maxi(ids.find(choice.get(slot, ShipPaint.OWN)), 0)
		for i in ids.size():
			var at := Transform3D(Basis.from_scale(Vector3.ONE * (PICKED if i == on else 1.0)), spot(row, i))
			_paints[row].set_instance_transform(i, at)
			_tins[row].set_instance_transform(i, at)
			_paints[row].set_instance_color(i, own_color(choice, slot) if i == 0 else ShipPaint.SLOTS[slot][ids[i]][1])
		_plates[row].position = spot(row, on)
		_plates[row].material_override = _lit if row == lit else _dim


## Where the camera stands to see the cans and the ship over them, as in GarageLook.spots.
func pose(from_behind := false) -> Dictionary:
	return {"eye": transform * Vector3(0, 3.4, 4.4), "aim": transform * Vector3(0, 0.95, -3.6), "fov": 46.0, "turn": TAIL if from_behind else NOSE, "soft": 16.0, "spin": true}


## Where words about it have room, right of the ship.
func note_spot() -> Vector3:
	return transform * Vector3(2.35, 3.05, -4.0)


## The color that is on a ship in a slot.
static func color_on(choice: Dictionary, slot: String) -> Color:
	var picked: String = choice.get(slot, ShipPaint.OWN)
	return own_color(choice, slot) if picked == ShipPaint.OWN else ShipPaint.SLOTS[slot][picked][1]


## The color a ship has in a slot when nothing is picked there.
static func own_color(choice: Dictionary, slot: String) -> Color:
	if slot == "flame":
		return ShipBuild.fire_color(choice.merged({"flame": ShipPaint.OWN}, true))
	var which := ROWS.find(slot)
	var tone: int = [ShipPaint.BODY, ShipPaint.ACCENT, ShipPaint.GLASS][which]
	if not GarageShip.is_ready_made(choice):
		return Color(ShipPaint.PARTS_PAINT[tone])
	var own: Dictionary = Fleet.all()[choice.ship]
	return Color(own.paint[tone] if own.has("paint") else own.to[which])


# --- The mouse ---

## All of it, for GarageLook.add_thing().
static func box() -> AABB:
	return AABB(Vector3(-WIDE * 0.5, 0, MIDDLE - DEEP * STEPS.size() * 0.5), Vector3(WIDE, STEPS[0].x + 0.35, DEEP * STEPS.size()))


## The can at a point of the screen, see can_at().
func can_under(look: GarageLook, at: Vector2) -> Dictionary:
	return can_at(look.camera.project_ray_origin(at), look.camera.project_ray_normal(at))


## The color of a can, over it, as GarageNotes.set_names() takes it.
static func name_of(can: Dictionary, look: GarageLook) -> Dictionary:
	return {"spot": "can", "text": ShipPaint.SLOTS[ROWS[can.row]].values()[can.index][0], "way": "", "at": look.space.to_local(can.at)}


## The can along a line of sight as {row, index, at}, `at` its foot in the world, or {}.
func can_at(from: Vector3, way: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for row in ROWS.size():
		for i in count(row):
			var foot := spot(row, i)
			var far := GarageLook.ray_to(self, AABB(foot - Vector3(GAP * 0.5, 0, 0.16), Vector3(GAP, HIGH + 0.1, 0.32)), from, way)
			if far < near:
				near = far
				best = {"row": row, "index": i, "at": to_global(foot + Vector3(0, HIGH + 0.2, 0))}
	return best
