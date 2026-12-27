class_name GarageLobby
extends Node
## Picking and changing a ship on the player's own pad in the multiplayer hall, while the lobby
## goes on around it. The camera comes over, and left and right bring the player's own ships, the
## place of a new one and the ready-made ones. The one on the pad is the one that races. Going
## through them and changing them is what the arcade's garage does (GarageArcadeShips and
## GarageArcadeShop). Here is only what is different on a pad.

## How big ships are in the hall, next to how big the garage draws them.
const SCALE := 1.0 / GarageShip.SIZE
## The stand is turned a quarter from the pad, as only the front of a pad is free. The camera
## stays there and the ship turns its side to it.
const QUARTER := PI * 0.5
## Where words go, as a share of the screen: on the right, or beside the chat while the advanced
## page is there.
const ASIDE := Vector2(0.71, 0.11)
const BY_CHAT := Vector2(0.24, 1.0)

## The player's ship or racing number is another one now.
signal changed
## The player went back. The camera is where it was last.
signal done

## What the player had not saved yet when a race started or the server was gone: {id, ship}. The
## next time goes on with it.
static var _unfinished := {}

## What stands on the pad. It is left there, for the hall to clear away.
var stand := Node3D.new()
## The ship to begin with. From ShipSelect one of the player's own is there to be changed right
## away, and with that done it goes back.
var first := GarageShips.last_used()
## Whether that ship is a new one.
var make_new := false
var _just_one := false
var look := GarageLook.new()
var _ship := GarageShip.new()
var _crane := GarageCrane.make("flying")
var _notes := GarageNotes.new()
var _stats: GarageArcadeStats
## The line at the top, which comes once the camera is there.
var _line: HBoxContainer = _notes._strip
var _said := []
var _is_open := false


## Takes over a pad and the camera, both of `hall`. A ship floats this far `over` its pad there
## (m), `turned` like this (radians).
func open(hall: Node3D, pad: Transform3D, camera: Camera3D, over: float, turned: float) -> void:
	_is_open = true
	hall.add_child(stand)
	stand.transform = pad * Transform3D(Basis(Vector3.UP, QUARTER) * Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO)
	_ship.high = over / SCALE
	_ship.heading = turned - QUARTER
	stand.add_child(_ship)
	stand.add_child(_crane)
	add_child(_notes)
	_stats = GarageArcadeStats.make(self)
	add_child(look)
	look.ship = _ship
	look.add_spot("ship", {})
	look.add_thing("ship", -1, _ship, AABB(Vector3(-2.6, 0, -4.2), Vector3(5.2, 4.0, 8.4)))
	_line.modulate.a = 0.0
	_line.position = Garage.LINE
	look.start(camera, stand, _notes)
	var work := _unfinished
	_unfinished = {}
	_just_one = true
	if work and (work.id == GarageShips.NEW or ShipBuild.ships().has(work.id)):
		_change(work.id).open(look, work.ship)
	elif make_new or ShipBuild.ships().has(first):
		_change(GarageShips.NEW if make_new else first)
	else:
		_just_one = false
		_show_ships(first)


## The chat makes room for the row of parts.
static func _lift_chat(over: float) -> void:
	if is_instance_valid(Net.chat_box):
		Net.chat_box.over = over


## Gives the buttons and the camera back.
func close() -> void:
	if _is_open:
		_stop()
		done.emit()
		queue_free()


## A race that starts takes the whole lobby away.
func _exit_tree() -> void:
	if _is_open:
		_stop()


func _stop() -> void:
	_is_open = false
	_lift_chat(0.0)
	var shop := look.hand as GarageArcadeShop
	if shop and shop.is_changed():
		_unfinished = {"id": shop.id, "ship": shop.fitted.duplicate()}
	look.stop()


# --- What leads where ---

func _show_ships(id: String) -> void:
	var ships := Ships.new(_ship, _stats)
	ships.shown.connect(_on_ship_shown)
	ships.pick = _change
	ships.make = _change.bind(GarageShips.NEW)
	# Not in the middle of the press that asked for it.
	ships.leave = func() -> void: close.call_deferred()
	ships.open(look, id)


func _on_ship_shown(id: String) -> void:
	if id != GarageShips.NEW and id != GarageShips.last_used():
		ShipBuild.fly(id)
		changed.emit()


func _change(id: String) -> GarageArcadeShop:
	var shop := Shop.new(_ship, _stats, _crane)
	shop.took.connect(func(stop: String, _what: Variant) -> void:
		if stop == "number":
			changed.emit())
	shop.saves_itself = true
	shop.done.connect(func(now: String) -> void:
		changed.emit()
		if _just_one:
			close.call_deferred()
		else:
			_show_ships(now))
	shop.open_ship(look, id)
	return shop


## Going through ships, seen from the front of the pad.
class Ships extends GarageArcadeShips:
	func _init(on_ship: GarageShip, with_stats: GarageArcadeStats) -> void:
		super(on_ship, with_stats)
		# Nothing about a ready-made one can be changed here.
		ready_words = ""
		eye = Vector3(9.6, 3.1, 4.6)
		aim = Vector3(0.1, 1.9, -1.2)
		turn = -0.62


	## Up and down go on to the next kind.
	func _go(way: String) -> void:
		_next_kind(-1 if way == "up" else 1)
		_show()
		look.follow_hand(true)


	func pose() -> Dictionary:
		return super().merged({"soft": 14.0 * SCALE}, true)


	func names() -> Array[Dictionary]:
		return GarageLobby._over_chat(super(), pose())


	func tell() -> void:
		super()
		look.notes._at = BY_CHAT if _is_open() else ASIDE


## Changing one of the player's own, with the racing number as one more stop.
class Shop extends GarageArcadeShop:
	func open(with: GarageLook, choice: Dictionary, first := "") -> void:
		if not stops.has("number"):
			stops.insert(stops.find("pilot"), "number")
		super(with, choice, first)


	func tell() -> void:
		super()
		if _is_open():
			look.notes._at = BY_CHAT


## What lies to the left has its name at the edge, over whatever the chat says.
static func _over_chat(names: Array[Dictionary], pose: Dictionary) -> Array[Dictionary]:
	for one in names:
		if one.way == "left":
			one.at = Garage.in_view(pose, -3.0, -0.04)
	return names


## The wheel goes along the ships, as in the arcade's garage.
func _input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed or not _is_open or look.is_busy() or not look.hand is Ships:
		return
	var way: int = {MOUSE_BUTTON_WHEEL_UP: -1, MOUSE_BUTTON_WHEEL_DOWN: 1}.get(wheel.button_index, 0)
	if way:
		look.move(Vector2i(way, 0))
		get_viewport().set_input_as_handled()


# --- The line at the top ---

func _process(delta: float) -> void:
	if not _is_open:
		return
	_lift_chat(_notes.tray.room())
	if look.arrived() or _line.modulate.a > 0.0:
		_line.modulate.a = minf(_line.modulate.a + delta * 6.0, 1.0)
	# What it says changes with the buttons, with where the player looks, and with the lock.
	var says := [Prompts.style, look._to.get("spin", false), Settings.of("garage_spin")]
	if says != _said:
		_said = says
		_show_line()


func _show_line() -> void:
	for old in _line.get_children():
		_line.remove_child(old)
		old.queue_free()
	_line.add_child(GarageArcadeStats.small_button(Prompts.icons("back"), "Back", look.back))
	_line.add_child(GarageArcadeStats.small_button(Prompts.icons("look"), "Drag to turn the ship" if Prompts.style == "keys" else "Turn the ship"))
	if look._to.get("spin", false):
		_line.add_child(GarageArcadeStats.small_button(Prompts.icons("view"), "Spin: on" if Settings.of("garage_spin") else "Spin: off", _lock_spin))
	_line.add_child(GarageExtras.new(look))


func _lock_spin() -> void:
	Settings.set_value("garage_spin", not Settings.of("garage_spin"))
	_ship.spins = Settings.of("garage_spin")
