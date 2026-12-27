class_name CareerShed
extends Node3D
## Where a career starts: the player's shed at home. The champion wins the grand final on an old
## screen while they put their first ship together, part by part on the ship itself. They give
## it a name and a number, and then they fly off to the race hall (Career.SCREEN). The racers'
## ships are only sold there: whoever has to build one can't pay for one of those.
##
## Nothing is paid before they leave. Until then what is on the ship is kept in the career:
## `Career.now.ship` is the ship, and `Career.now.shed` which slots have a part ("on").

const SCENE := "res://scenes/career_shed.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
## Seconds a new player watches the screen before the camera turns to the frame.
const WATCH := 4.2
const FADE := 0.25
## The numbers go by this fast while a direction is held.
const NUMBER_STEP := 0.09
const PILOT_STEP := 0.12
const HOME_EYE := Vector3(-4.25, 2.3, 6.8)
const HOME_AIM := Vector3(1.65, 1.6, -1.1)
const HOME_FOV := 54.0
## Behind whoever sits on the stool and looks at the old screen, with the frame beside them.
const WATCH_EYE := Vector3(1.9, 1.5, 2.9)
const WATCH_AIM := Vector3(3.25, 1.87, -2.95)
const WATCH_FOV := 30.0
## Where a click means the ship, and where it means the frame, which the screen is seen over.
const SHIP_BOX := AABB(Vector3(-1.5, 0.7, -4.2), Vector3(3.0, 2.1, 8.0))
const FRAME_BOX := AABB(Vector3(-1.3, 0.7, -3.8), Vector3(2.6, 1.2, 7.4))

## A part for every slot that costs as little as a part can, with a name for the ship.
static var cheap: Dictionary = Career._fresh().ship

var place := CareerShedPlace.new()
var ship := CareerShedShip.new()
var camera := Camera3D.new()
var notes := GarageNotes.new()
var look := GarageLook.new()
var pilot := CareerShedPilot.new()
var trip: CareerShedTrip
## The player's own ship so far, "" where it has no part.
var own := {}
## Whether they have been at the plate, where the ship gets its name.
var _was_there := false
var _cover := ColorRect.new()
var _leaving := false


func _ready() -> void:
	Career.leave_race()
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("garage")
	var known := Career.open()
	if known and Career.now.built:
		_go_to.call_deferred(Career.SCREEN)
		return
	_read_ship()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(place)
	add_child(ship)
	add_child(camera)
	add_child(notes)
	add_child(look)
	_add_cover()
	camera.far = 9000.0
	camera.make_current()
	look.ship = ship
	pilot.ship = ship
	pilot.look = look
	add_child(pilot)
	GarageExtras.at_the_bottom(look, self)
	place.inside.add_child(pilot.cover)
	look.home = "frame"
	look.left.connect(_leave_for_menu)
	look.moved.connect(_on_moved)
	_add_spots()
	look.start(camera, self, notes)
	refresh()
	if known:
		look.go("frame", 0, true)
	else:
		_watch_first()


## Dark while the scene changes.
func _add_cover() -> void:
	var over := CanvasLayer.new()
	over.layer = 5
	add_child(over)
	_cover.color = Color.BLACK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(_cover, "modulate:a", 0.0, FADE)


## Somebody new sees the race end before anything else. Any button goes on at once.
func _watch_first() -> void:
	place.show.rewind()
	look.go("watch", 0, true)
	await get_tree().create_timer(WATCH).timeout
	if look.at == "watch" and look.hand == null and not _leaving:
		look.go("frame")


# --- What the player has ---

func _read_ship() -> void:
	own = (Career.now.ship if Career.now else cheap).duplicate()
	var kept: Variant = Career.now.get("shed")
	var before: Dictionary = kept if kept is Dictionary else {}
	var on: Array = before.get("on") if before.get("on") is Array else []
	for slot: String in CareerShedShop.ORDER:
		if slot not in on:
			own[slot] = ""
	own.pilot = Portraits.pilot_of(Career.now)
	Portraits.picks_women = Portraits.is_woman(Career.now)


## Keeps it in the career, which begins with the first thing the player does.
func _keep() -> void:
	if Career.now.is_empty():
		Career.begin()
	Career.now.ship = CareerShedShip.whole(own)
	Career.now.pilot = own.pilot
	Career.now.woman = Portraits.picks_women
	Career.now.shed = {"on": CareerShedShop.ORDER.filter(func(slot: String) -> bool: return own[slot] != "")}
	Career.save()


func money() -> int:
	return Career.now.money if Career.now else Career.START_MONEY


## What is left of it with what stands on the trestles.
func money_left() -> int:
	return money() - CareerShedShop.worth(own)


## Whether what stands there can fly.
func is_ready() -> bool:
	return CareerShedShop.next_empty(own) == ""


func _parts_on() -> int:
	return CareerShedShop.ORDER.filter(func(slot: String) -> bool: return own[slot] != "").size()


## Shows everything as it is now.
func refresh() -> void:
	ship.show_ship(own)
	place.wall.show_parts(own, _is_cheap)
	place.write_plate(_ship_name(), ShipBuild.number())
	place.show_pilot(own.pilot)
	place.work.show_parts(own)
	pilot.dress(own.pilot, Portraits.picks_women)
	GarageKit.tint(GarageKit.color_of(own))
	_say_money()
	# A click on a ship that has all its parts changes it. It doesn't fly away with the player.
	look.clear_things("frame")
	look.clear_things("parts")
	look.add_thing("parts" if is_ready() else "frame", 0, ship, SHIP_BOX if is_ready() else FRAME_BOX)
	look.add_thing("parts", 1, place.wall, place.wall.box())


static func _is_cheap(slot: String, id: Variant) -> bool:
	return Career.price_of(slot, id) == Career.PART_PRICES[1]


func _ship_name() -> String:
	return str(own.name)


func _say_money(left := money_left()) -> void:
	notes.strip([[Career.count(left), GarageNotes.MID, GarageNotes.YOU], ["credits left" if left < money() else "credits"]])


# --- Looking around ---

func _add_spots() -> void:
	var screen := CareerShedPlace.screen_at()
	var plate := CareerShedPlace.PLATE
	look.add_spot("frame", {
		"name": func() -> String: return "Your ship" if is_ready() else "The frame",
		"eye": HOME_EYE, "aim": HOME_AIM, "fov": HOME_FOV, "soft": 40000.0, "tag": Vector3(0, 1.9, 0),
		"left": "gate", "right": "screen", "up": "plate",
		"tell": _tell_frame, "select": _use_frame, "extra": _use_frame_too})
	look.add_spot("plate", {
		"name": "Name and number",
		"eye": plate + Vector3(0.8, -0.35, 3.0), "aim": plate + Vector3(0.65, -0.1, 0), "fov": 42.0, "soft": 8.0, "tag": plate + Vector3(0, 0.85, 0),
		"news": func() -> bool: return is_ready() and _ship_name() == cheap.name and not _was_there,
		"left": "pilot", "right": "frame", "hold": NUMBER_STEP, "first": func(_way: Vector2i) -> int: return ShipBuild.number(),
		"next": func(_index: int, way: Vector2i) -> int: return posmod(ShipBuild.number() - way.y, ShipBuild.NUMBERS) if way.y else -1,
		"tell": _tell_plate, "select": _type_name})
	# The pilot in person beside the mirror, from head to foot.
	look.add_spot("pilot", {
		"name": "Pilot", "tag": CareerShedPlace.MIRROR,
		"eye": CareerShedPlace.MIRROR_EYE, "aim": CareerShedPlace.MIRROR_EYE * Vector3(1, 0, 0) + Vector3(0, 1.32, -6.0), "fov": 42.0, "soft": 9.0,
		"right": "plate", "hold": PILOT_STEP, "first": func(_way: Vector2i) -> int: return _pilots().find(own.pilot),
		"next": func(at: int, way: Vector2i) -> int: return posmod(at + way.y, _pilots().size()) if way.y else -1,
		"tell": _tell_pilot, "extra": _swap_pilots, "select": func(_i: int) -> void: look.go("plate", ShipBuild.number())})
	look.add_spot("screen", {
		"name": "The grand final",
		"eye": screen * Vector3(0.0, 0.05, 2.35), "aim": screen * Vector3(0.0, -0.02, 0.0), "fov": 40.0, "soft": 8.0, "tag": screen * Vector3(0, 1.5, 0),
		"left": "frame", "select": func(_i: int) -> void: look.go("frame")})
	# How it all begins, see _watch_first().
	look.add_spot("watch", {
		"name": "The grand final",
		"eye": WATCH_EYE, "aim": WATCH_AIM, "fov": WATCH_FOV, "soft": 40000.0,
		"left": "frame", "select": func(_i: int) -> void: look.go("frame")})
	look.add_spot("gate", {
		"name": "Way out",
		"eye": Vector3(-1.6, 2.0, -7.0), "aim": Vector3(1.4, 3.2, -30.0), "fov": 48.0, "soft": 40000.0, "tag": Vector3(-2.2, 0.4, -6.6),
		"down": "frame", "up": "plate", "tell": _tell_gate, "select": _use_gate})
	# Going there does something at once, see _on_moved().
	look.add_spot("parts", {"name": "Parts", "eye": HOME_EYE, "aim": HOME_AIM, "fov": HOME_FOV})
	look.add_thing("screen", -1, _marker(screen), CareerShedPlace.screen_box())
	look.add_thing("plate", -1, place, CareerShedPlace.plate_box())
	look.add_thing("pilot", -1, place, CareerShedPlace.mirror_box())
	look.add_thing("gate", -1, place, AABB(Vector3(-CareerShedPlace.GATE.x, 0, CareerShedPlace.FRONT - 0.3), Vector3(CareerShedPlace.GATE.x * 2.0, CareerShedPlace.GATE.y, 0.2)))


func _marker(at: Transform3D) -> Node3D:
	var made := Node3D.new()
	made.transform = at
	place.add_child(made)
	return made


func _on_moved(spot: String, index: int) -> void:
	# Nobody hangs in the shed but whoever is being picked.
	place.show_face(spot == "pilot")
	_send_pilot(spot)
	match spot:
		"parts":
			_change(index == 1)
		"pilot":
			if _pilots()[index] != own.pilot:
				_put_in(_pilots()[index])
		"plate":
			_was_there = true
			if index != ShipBuild.number():
				ShipBuild.set_number(index)
				place.write_plate(_ship_name(), index)
				look.retell()


## The player in person goes along with what the player looks at.
func _send_pilot(spot: String) -> void:
	var at_once := look.arrived()
	match spot:
		"watch":
			pilot.sit()
		"pilot":
			if pilot._about != "mirror":
				pilot.at_mirror(at_once)
			pilot.prepare(_pilots(), own.pilot, Portraits.picks_women)
		"parts":
			pass
		_:
			if pilot._about != "frame" or pilot._ready_ship != is_ready():
				pilot.at_frame(is_ready(), at_once)


# --- The ship on its trestles ---

func _tell_frame(_index: int) -> void:
	var note := notes.begin(null, 1)
	if not is_ready():
		var on := _parts_on()
		notes.text(note, "Your first ship", GarageNotes.BIG)
		notes.text(note, "%d of %d parts on" % [on, CareerShedShop.ORDER.size()] if on else "A bare frame, so far", GarageNotes.MID, GarageNotes.SOFT)
		notes.space(note, 6)
		notes.act(note, "select", "Go on" if on else "Build it", "select")
		return
	notes.text(note, "Your first ship", GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, _ship_name(), GarageNotes.BIG)
	var points := ShipTune.points_of(ship.choice)
	notes.stats(note, points, points)
	notes.space(note, 8)
	var acts := notes.row(note, 30)
	notes.act(acts, "select", "Fly to the race hall", "select")
	notes.act(acts, "stats", "Change parts", "extra")


func _use_frame(_index: int) -> void:
	if is_ready():
		_set_off()
	else:
		_build()


func _use_frame_too(_index: int) -> void:
	if is_ready():
		_build()


func _come_back() -> void:
	look.give_back(true)
	place.park_crane()
	refresh()
	look.go("frame")


## After a click on the ship, or on the wall with the parts.
func _change(at_wall: bool) -> void:
	var mouse := look._press
	var part := place.wall.part_at(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)) if at_wall and mouse != Vector2.INF else {}
	_build(part)


## Opens the shop, with a part from the wall if one is given (GarageWall.part_at).
func _build(part := {}) -> void:
	if Career.now.is_empty():
		_keep()
	var shop := CareerShedShop.new(ship, place.crane, place.wall)
	shop.purse = money()
	shop.pilot = pilot
	shop.took.connect(func(stop: String, _id: Variant) -> void:
		own = shop.fitted.duplicate()
		_keep()
		place.work.show_parts(own)
		if stop in CareerShedShop.ORDER:
			place.work.lay_tools(stop)
		_say_money())
	shop.leave = _come_back
	shop.finished.connect(_come_back)
	shop.start(look, own, part)


# --- The pilot, the name and the number ---

func _pilots() -> Array[String]:
	return Portraits.to_pick(own.pilot)


## From men to women, or back.
func _swap_pilots(_index: int) -> void:
	var first := Portraits.swap_picks()
	_put_in(first)
	look.go("pilot", _pilots().find(first))
	look.retell()


func _put_in(id: String) -> void:
	own.pilot = id
	place.show_pilot(id)
	pilot.dress(id, Portraits.picks_women)
	_keep()


func _tell_pilot(index: int) -> void:
	var all := _pilots()
	var note := notes.begin(Vector2(0.66, 0.42))
	notes.either(note, "stats", "M", "F", Portraits.picks_women, "extra")
	notes.text(note, Portraits.PILOTS[all[index]])
	notes.steps(note, Portraits.PILOTS[all[index - 1]], Portraits.PILOTS[all[(index + 1) % all.size()]])



func _tell_plate(_index: int) -> void:
	# The number itself is on the plate.
	var note := notes.begin(Vector2(0.66, 0.42))
	notes.text(note, "Racing number")
	notes.steps(note, ShipBuild.plate(posmod(ShipBuild.number() + 1, ShipBuild.NUMBERS)), ShipBuild.plate(posmod(ShipBuild.number() - 1, ShipBuild.NUMBERS)))
	notes.space(note, 10)
	notes.act(note, "select", "Change the name", "select")


func _type_name(_index: int) -> void:
	var note := notes.begin(Vector2(0.66, 0.42))
	notes.text(note, "Name", GarageNotes.SMALL, GarageNotes.SOFT)
	var line := notes.field(note, str(own.name), GarageShop.LONGEST_NAME, _named)
	line.text_changed.connect(func(words: String) -> void: place.write_plate(words, ShipBuild.number()))
	line.custom_minimum_size.x = 420.0
	notes.set_names([])
	notes.arrive(true)
	line.grab_focus()
	line.edit()


func _named(words: String) -> void:
	if words:
		own.name = words
		_keep()
	place.write_plate(_ship_name(), ShipBuild.number())
	look.retell.call_deferred()


# --- Off to the races ---

func _tell_gate(_index: int) -> void:
	var note := notes.begin()
	if is_ready():
		notes.act(note, "select", "Fly to the race hall", "select")
	else:
		notes.text(note, "Nothing here flies yet", GarageNotes.MID, GarageNotes.SOFT)


func _use_gate(_index: int) -> void:
	if is_ready():
		_set_off()


## Pays for what stands there, and flies away in it.
func _set_off() -> void:
	if _leaving or not _pay():
		return
	_leaving = true
	look.active = false
	notes.show_all(false)
	trip = CareerShedTrip.new()
	trip.shed = self
	trip.over.connect(_go_to.bind(Career.SCREEN))
	add_child(trip)


func _pay() -> bool:
	if Career.now.is_empty():
		Career.begin()
	Career.now.erase("shed")
	if Career.fit(own):
		return true
	_keep()
	return false


## How dark the screen is, from 0 to 1. For the trip.
func dim(share: float) -> void:
	_cover.modulate.a = share


func _leave_for_menu() -> void:
	if not _leaving:
		_leaving = true
		look.active = false
		_go_to(MENU_SCENE)


func _go_to(scene: String) -> void:
	var dark := create_tween()
	dark.tween_property(_cover, "modulate:a", 1.0, FADE * (1.0 - _cover.modulate.a))
	dark.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))
