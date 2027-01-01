class_name CareerShedTrip
extends Node
## The way from the shed to the races: the lamps of the ship go on, it lifts off its trestles,
## leaves by the gate and climbs over the road, and then, on another planet, the race hall lies
## ahead of it, with everybody else on their way in too. Any button skips the rest.

## Seconds until the ship rises, moves off, is in the dark between the two, and arrives.
const RISE := 0.55
const GO := 1.25
const AWAY := 3.5
const DIP := 0.22
const LONG := 7.2
## How big the hall is, and how big the door is that they all fly into (m).
const HALL := Vector2(1500, 330)
const DOOR := Vector2(130, 46)
const HIGH := 70.0
## Who else arrives, and where they are from the player's ship (m).
const OTHERS := {"zeus_01": Vector3(-34, 16, -150), "nike_01": Vector3(38, 6, -105), "hades_01": Vector3(-58, -14, -60), "poseidon_01": Vector3(62, 26, -210), "icarus_01": Vector3(-16, 30, -260), "orion_01": Vector3(27, -20, -40)}
const NIGHT := [Color("070a1c"), Color("7a4a62"), Color("2a2036")]
const WARM := Color("ffdca8")
const STEEL := Color("56607a")
const DARK := Color("2b3142")
const GROUND := Color("3d3a4a")
## The ribs of the wall stand this far apart, and a big screen hangs on each side of the door (m).
const BAY := 125.0
const BIG_SCREEN := Vector3(130, 86, 3)
const BIG_SCREEN_SIZE := Vector2(98, 55.1)
## The light of the sky, which the ship is in once it has left the roof, and what is lit by it.
const MOON := Color("a8c0f0")
const DUSK := Color("ffc9b0")
const SHIP_LAYER := 4

## The race hall may be shown now.
signal over

var shed: CareerShed
var _time := 0.0
## The time it began at: the player has to get in first.
var _began := 0.0
var _path := Curve3D.new()
var _from := {}
var _hall := Node3D.new()
var _light := DirectionalLight3D.new()
var _others: Array[Node3D] = []
var _there := false
var _over := false

static var _shape: ArrayMesh
static var _lock := Mutex.new()


## Makes the hall ahead, on any thread.
static func make_ahead() -> void:
	_hall_mesh()


func _ready() -> void:
	var ship := shed.ship
	ship.settle()
	ship.spins = false
	var from := ship.position + Vector3(0, ship.body.position.y, 0)
	_path.add_point(from, Vector3.ZERO, Vector3(0, 0, -6))
	_path.add_point(Vector3(0, 2.3, -14.0), Vector3(0, 0, 5), Vector3(0, 0.2, -30))
	_path.add_point(Vector3(4, 34, -170.0), Vector3(-1, -14, 60), Vector3(4, 40, -120))
	_path.add_point(Vector3(30, 330, -900.0), Vector3(0, -120, 260))
	_from = {"eye": shed.camera.position, "aim": shed.camera.position - shed.camera.basis.z * 10.0, "fov": shed.camera.fov, "low": ship.body.position}
	for piece: MeshInstance3D in ship.body.find_children("*", "MeshInstance3D", true, false):
		piece.layers |= SHIP_LAYER
	_light.light_color = MOON
	_light.light_energy = 0.0
	_light.light_cull_mask = SHIP_LAYER
	_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_light.rotation_degrees = Vector3(-38, 34, 0)
	add_child(_light)
	_build_hall()
	_began = -shed.pilot.leave()
	_time = _began


func _unhandled_input(event: InputEvent) -> void:
	var button := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if button and event.is_pressed() and not event.is_echo() and _time > _began + 0.15:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if not _over:
		_over = true
		over.emit()


func _process(delta: float) -> void:
	_time += delta
	shed.pilot.board(_time, delta)
	if _time < AWAY:
		_leave()
	else:
		if not _there:
			_there = true
			_change_place()
		_arrive()
	shed.dim(maxf(1.0 - clampf(absf(_time - AWAY) / DIP, 0.0, 1.0), shed.pilot.dark()))
	if _time > LONG - CareerShed.FADE:
		_finish()


# --- Out of the shed ---

func _leave() -> void:
	var ship := shed.ship
	ship.wake(smoothstep(0.05, 0.35, _time))
	ship.burn(lerpf(0.0, 2.0, smoothstep(0.1, 1.7, _time)), lerpf(0.16, 2.8, smoothstep(0.3, 1.9, _time)))
	var going := clampf((_time - GO) / (AWAY - GO), 0.0, 1.0)
	var long := _path.get_baked_length()
	var far := long * pow(going, 3.0)
	var spot := _path.sample_baked(far, true)
	var next := _path.sample_baked(minf(far + 2.0, long), true)
	var way := (next - spot).normalized() if far < long - 2.5 else Vector3.FORWARD
	var lift := smoothstep(RISE, GO + 0.1, _time) * 0.5
	var nose := asin(clampf(way.y, -1.0, 1.0)) * smoothstep(0.0, 0.1, going)
	ship.body.top_level = true
	ship.body.global_transform = Transform3D(Basis.from_euler(Vector3(nose, atan2(-way.x, -way.z), 0.0)).scaled(Vector3.ONE * GarageShip.SIZE), spot + Vector3(0, lift, 0))
	# Low and to the left at first, past the hook of the crane.
	var behind := spot + Vector3(-2.3 * (1.0 - going), lerpf(1.1, 2.0, going) + lift, 0) - way * lerpf(8.4, 11.0, going)
	var share := smoothstep(0.35, GO + 0.75, _time)
	var eye := (_from.eye as Vector3).lerp(behind, share)
	var aim := (_from.aim as Vector3).lerp(spot + way * 9.0 + Vector3(0, 0.8, 0), share)
	shed.camera.look_at_from_position(eye, aim)
	shed.camera.fov = lerpf(_from.fov, shed.look._fov(64.0), smoothstep(GO, AWAY, _time))
	shed.look._lens.dof_blur_far_enabled = false
	shed.place.clear_air(smoothstep(GO + 0.2, GO + 1.2, _time))
	_light.light_energy = 1.3 * smoothstep(CareerShedPlace.FRONT + 1.0, CareerShedPlace.FRONT - 6.0, spot.z)


# --- The race hall from outside ---

func _build_hall() -> void:
	add_child(_hall)
	_hall.hide()
	PlaceKit.show(_hall, _hall_mesh(), GarageKit.paint(), false)
	PlaceKit.words(_hall, "GALACTIC GRAND PRIX", Transform3D(Basis.IDENTITY, Vector3(0, HIGH + 56.0, 6.0)), 17.0, Color(2.2, 2.0, 1.7))
	for side: float in [-1.0, 1.0]:
		PlaceKit.picture(_hall, shed.place.show.get_texture(), Transform3D(Basis.IDENTITY, BIG_SCREEN * Vector3(side, 1, 1)), BIG_SCREEN_SIZE, 1.25)
		for i in 3:
			_add_flood(Vector3(side * BAY * (1.0 + i), 10.0, 34.0), 110.0)
	_add_flood(Vector3(0, HIGH, 30.0), 100.0)
	var sky := SkyBodies.new()
	_hall.add_child(sky)
	sky.build([["gas_giant", 34.0, 16.0, 24.0, 0.15]], Vector2(-12, 60), 600)
	for id: String in OTHERS:
		var choice := ShipBuild.choice_of(id)
		var other := ShipBuild.model(choice)
		for flame in ShipBuild.flames(choice):
			other.add_child(flame)
			ShipBuild.fire_up(flame, 1.4)
			flame.scale.y = 1.8
		_hall.add_child(other)
		other.set_meta("at", OTHERS[id])
		_others.append(other)


## A lamp that lights the wall from below.
func _add_flood(at: Vector3, far: float) -> void:
	var made := OmniLight3D.new()
	made.position = at
	made.light_color = WARM
	made.light_energy = 26.0
	made.omni_range = far
	made.light_specular = 0.0
	_hall.add_child(made)


func _change_place() -> void:
	var place := shed.place
	place.inside.hide()
	place.outside.hide()
	shed.ship.table.hide()
	_hall.show()
	place.clear_air(1.0)
	var paint: ProceduralSkyMaterial = place.air.sky.sky_material
	paint.sky_top_color = NIGHT[0]
	paint.sky_horizon_color = NIGHT[1]
	paint.sky_curve = 0.14
	paint.ground_horizon_color = NIGHT[1]
	paint.ground_bottom_color = NIGHT[2]
	place.air.fog_light_color = (NIGHT[1] as Color).darkened(0.25)
	place.air.fog_density = 0.00032
	place.air.ambient_light_energy = 0.55
	_light.light_color = DUSK
	_light.light_energy = 0.5
	_light.light_cull_mask = 0xFFFFF
	# The body belongs to the table, which isn't there any more.
	var body := shed.ship.body
	body.get_parent().remove_child(body)
	_hall.add_child(body)
	body.top_level = false
	shed.ship.burn(1.5, 1.7)
	shed.ship.wake(0.7)


func _arrive() -> void:
	var share := clampf((_time - AWAY) / (LONG - AWAY), 0.0, 1.0)
	var far := lerpf(980.0, 175.0, 1.0 - pow(1.0 - share, 1.7))
	var sway := sin(_time * 1.3) * 1.2
	var spot := Vector3(sway, HIGH + 14.0 * (1.0 - share), far)
	shed.ship.body.transform = Transform3D(Basis.from_euler(Vector3(-0.02, 0, -cos(_time * 1.3) * 0.1)).scaled(Vector3.ONE * GarageShip.SIZE), spot)
	for i in _others.size():
		var at: Vector3 = _others[i].get_meta("at")
		_others[i].position = Vector3(0, HIGH, far) + at * Vector3(1, 1, 1.0 - 0.25 * share) * Vector3(lerpf(1.0, 0.75, share), lerpf(1.0, 0.6, share), 1) + Vector3(sin(_time * 0.9 + i) * 1.5, cos(_time * 1.1 + i), 0)
	shed.camera.look_at_from_position(spot + Vector3(2.2, 3.6, 13.5), Vector3(0, HIGH + lerpf(24.0, 8.0, share), 0))
	shed.camera.fov = shed.look._fov(lerpf(52.0, 60.0, share))


static func _hall_mesh() -> ArrayMesh:
	_lock.lock()
	if _shape == null:
		_shape = _draw_hall()
	_lock.unlock()
	return _shape


## A wall of steel as wide as a town, with a door in its middle, seen from +z.
static func _draw_hall() -> ArrayMesh:
	var kit := PlaceKit.new()
	kit.face([Vector3(-6000, 0, 3000), Vector3(6000, 0, 3000), Vector3(6000, 0, -3000), Vector3(-6000, 0, -3000)], Vector3.UP, GROUND)
	# The front in four pieces, so that the door is a hole in it, and two higher steps behind it.
	var front := 150.0
	var part := (HALL.x - DOOR.x) * 0.5
	var over := HIGH + DOOR.y * 0.5
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (DOOR.x + part) * 0.5, front * 0.5, -20.0), Vector3(part, front, 40.0), STEEL, PlaceKit.MATTE)
	kit.box(Vector3(0, (over + front) * 0.5, -20.0), Vector3(DOOR.x, front - over, 40.0), STEEL)
	kit.box(Vector3(0, (HIGH - DOOR.y * 0.5) * 0.5, -20.0), Vector3(DOOR.x, HIGH - DOOR.y * 0.5, 40.0), STEEL)
	kit.box(Vector3(0, front, 1.0), Vector3(HALL.x, 5.0, 6.0), DARK)
	_add_windows(kit, HALL.x, [44.0, 122.0], 0.0)
	for step: Array in [[HALL.x * 0.75, 232.0, -90.0], [HALL.x * 0.42, HALL.y, -160.0]]:
		var wide: float = step[0]
		var high: float = step[1]
		var back: float = step[2]
		kit.box(Vector3(0, high * 0.5, back - 30.0), Vector3(wide, high, 60.0), STEEL)
		kit.box(Vector3(0, high, back + 1.0), Vector3(wide, 5.0, 4.0), DARK)
		_add_windows(kit, wide, [high - 52.0, high - 28.0], back)
	# Ribs, and towers at the ends with a light on each.
	for i in 12:
		var x := (i - 5.5) * BAY
		if absf(x) > DOOR.x * 0.8:
			kit.box(Vector3(x, 78.0, 5.0), Vector3(11.0, 156.0, 12.0), DARK)
	for x: float in [-6.0, -4.5, -2.5, 2.5, 4.5, 6.0]:
		var high := 400.0 if absf(x) < 3.0 else 290.0
		kit.box(Vector3(x * BAY, high * 0.5, -24.0), Vector3(24.0, high, 24.0), DARK)
		kit.box(Vector3(x * BAY, high + 3.0, -24.0), Vector3(8.0, 6.0, 8.0), Color("ff5a44"), PlaceKit.glow(4.0))
	for side: float in [-1.0, 1.0]:
		kit.box(BIG_SCREEN * Vector3(side, 1, 0.4), Vector3(BIG_SCREEN_SIZE.x + 5.0, BIG_SCREEN_SIZE.y + 5.0, 3.0), DARK)
	# The door: its light, its frame, and the rows of lights that lead to it.
	kit.box(Vector3(0, HIGH, -88.0), Vector3(DOOR.x + 60.0, DOOR.y + 40.0, 1.0), Color("c98d55"), PlaceKit.glow(0.8))
	for i in 3:
		kit.box(Vector3(0, HIGH + DOOR.y * 0.5 - 3.0, -14.0 - i * 24.0), Vector3(DOOR.x - 24.0, 1.6, 3.0), WARM, PlaceKit.glow(3.0))
	kit.box(Vector3(0, HIGH - DOOR.y * 0.5 - 1.0, -62.0), Vector3(DOOR.x + 60.0, 2.0, 50.0), DARK)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (DOOR.x * 0.5 + 4.0), HIGH, 3.0), Vector3(8.0, DOOR.y + 16.0, 12.0), DARK)
		kit.box(Vector3(side * (DOOR.x * 0.5 + 0.6), HIGH, 9.5), Vector3(1.6, DOOR.y, 1.0), WARM, PlaceKit.glow(4.0))
		kit.box(Vector3(0, HIGH + side * (DOOR.y * 0.5 + 4.0), 3.0), Vector3(DOOR.x, 8.0, 12.0), DARK)
		kit.box(Vector3(0, HIGH + side * (DOOR.y * 0.5 + 0.6), 9.5), Vector3(DOOR.x, 1.6, 1.0), WARM, PlaceKit.glow(4.0))
		for i in 16:
			var at := Vector3(side * (DOOR.x * 0.5 + 6.0 + i * 1.6), HIGH - DOOR.y * 0.5 - 12.0, 40.0 + i * 58.0)
			kit.box(at, Vector3(4.0, 1.6, 12.0), DARK)
			kit.box(at + Vector3(0, 1.4, 0), Vector3(2.0, 1.2, 8.0), Color("9fd0ff"), PlaceKit.glow(4.0))
	return kit.mesh()


## Rows of windows, one long one in each bay between two ribs.
static func _add_windows(kit: PlaceKit, wide: float, rows: Array[float], back: float) -> void:
	for y in rows:
		for i in range(-5, 6):
			var x := i * BAY
			# The door and the big screens are in the front's middle.
			if absf(x) + BAY * 0.5 > wide * 0.5 or (back == 0.0 and absi(i) < 2):
				continue
			kit.box(Vector3(x, y, back + 0.6), Vector3(BAY - 26.0, 5.0, 1.2), WARM, PlaceKit.glow(1.3))
