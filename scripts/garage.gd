class_name Garage
extends Node3D
## The arcade's garage, from the main menu and from the multiplayer lobby: a bay in the hall
## where everybody races from (see GaragePlace), with every part free. The ship on the stand is
## the one that races. Here is only what leads where; each of these does one thing and has the
## buttons while it does:
##   GarageArcadeShips   going through all ships, with GarageArcadeStats beside them
##   GarageArcadeShop    making and changing the player's own
##   GarageArcadePaint   the colors, at the GarageArcadeRack
##   GarageArcadeNumber  the racing number on the floor
##   GarageArcadeWall    the parts wall next to a ready-made ship

const SCENE := "res://scenes/garage.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const PARTS := {"body": "Body", "nose": "Nose", "cockpit": "Cockpit", "engine": "Engine", "mount": "Engine position", "wings": "Wings", "extra": "Extra"}
## The world outside the door, and who else stands in the hall.
const WORLD := "sea"
const TEAMS: Array[String] = ["hephaestus", "hermes_01", "athena_01", "zeus_01", "eos_01", "hermes_02", "medusa_01", "orion_01", "nike_01"]
## The line that says how the ship can be turned.
const LINE := Vector2(GarageNotes.EDGE, 26.0)

## Where Back leads: the multiplayer screen, when the garage was opened from there.
static var back_to := MENU_SCENE
## Set before opening the scene: straight to making a new ship.
static var make_new := false
## Set before opening the scene, by ShipSelect: whatever is changed is kept without asking. One of
## the player's own ships is there to be changed right away, and with that done it goes back.
static var from_select := false

var place: GaragePlace
var rack := GarageArcadeRack.new()
var stats: GarageArcadeStats
var number: GarageArcadeNumber
var _ships: GarageArcadeShips
var _shop: GarageArcadeShop
var _keeps := false
## Whether there is nothing here but the one ship to change.
var _just_one := false
var _line := HBoxContainer.new()
var _said := []


## A box for words, in one color.
static func _box(color: Color, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(padding)
	box.set_corner_radius_all(4)
	return box


## Whether a direction was only just pushed, and isn't being held. What leads somewhere else
## waits for a push of its own.
static func is_fresh(look: GarageLook) -> bool:
	return look._wait >= GarageLook.HOLD_WAIT or look._held == Vector2i.ZERO


## The same view from further right, lower (m) and further back, so that what is in it moves over
## to the left and up.
static func slid(pose: Dictionary, right: float, down := 0.0, back := 1.0) -> Dictionary:
	var ahead := (pose.aim as Vector3) - (pose.eye as Vector3)
	var way := ahead.cross(Vector3.UP).normalized() * right + Vector3.DOWN * down
	pose.eye += way + ahead * (1.0 - back)
	pose.aim += way
	return pose


## How far (in heights of the screen) words of this width (px) reach into what lies left of
## `from`, where the menus are set so big that the screen is small for them. 0 if they don't.
static func crowding(look: GarageLook, from: float, wide: float) -> float:
	var full := look.camera.get_viewport().get_visible_rect().size
	return maxf(from - (full.x * 0.5 - GarageNotes.EDGE - wide) / full.y, 0.0)


## A spot in front of the camera that is this far right of the middle of the screen and below it,
## in heights of the screen.
static func in_view(pose: Dictionary, right: float, down: float) -> Vector3:
	var high := tan(deg_to_rad(pose.fov * 0.5)) * 2.0
	return (pose.eye as Vector3) + Basis.looking_at((pose.aim as Vector3) - (pose.eye as Vector3)) * Vector3(right * high, -down * high, -1.0) * 10.0


## Makes the letters of a line smaller if it is wider than this.
static func fit(label: Label, wide: float) -> void:
	var now := label.get_minimum_size().x
	if now > wide:
		label.add_theme_font_size_override("font_size", int(label.get_theme_font_size("font_size") * wide / now))


func _ready() -> void:
	Music.play("garage", false, "", Music.ARCADE)
	var first := GarageShips.last_used()
	_keeps = from_select
	_just_one = from_select and (make_new or ShipBuild.ships().has(first))
	place = GaragePlace.make("bay", GarageShips.choice_of(first), {"world": WORLD, "teams": TEAMS, "room": true})
	add_child(place)
	place.add_child(rack)
	stats = GarageArcadeStats.make(place)
	number = GarageArcadeNumber.new(place)
	number.leave = show_ships
	number.counted.connect(func() -> void:
		_wear(place.ship.choice)
		# On a server, the others see it right away.
		Net.tell_look())
	place.look.add_spot("down", {})
	place.look.add_thing("down", -1, rack, GarageArcadeRack.box())
	place.look.add_spot("up", {})
	place.look.add_thing("up", -1, place.wall, place.wall.box())
	place.look.add_spot("number", {})
	place.look.add_thing("number", -1, number.frames[0], AABB(Vector3(-1.0, -0.1, -1.4), Vector3(4.1, 0.2, 2.8)))
	_add_line()
	if make_new:
		make_ship()
	elif _just_one:
		_change(first)
	else:
		show_ships(first)
	# There from the start, without flying in.
	place.look._travel(place.look.hand.pose(), true)


func _exit_tree() -> void:
	back_to = MENU_SCENE
	make_new = false
	from_select = false


# --- What leads where ---

## Going through the ships, starting at this one or at the last one used.
func show_ships(id := GarageShips.last_used()) -> void:
	_ships = GarageArcadeShips.new(place.ship, stats)
	_ships.shown.connect(_on_ship_shown)
	_ships.ways = {
		"up": {"name": "Parts", "at": Vector3(-11.0, 7.6, -0.5), "does": func() -> void: _to_parts(_ships.id_now())},
		"down": {"name": "Paint", "at": rack.transform * Vector3(-1.2, 1.65, 0), "does": func() -> void: _paint_shown(_ships.id_now())}}
	_ships.things = {"number": {"name": "Number", "at": GarageArcadeNumber.AT + Vector3(0, 0, -1.7), "does": func() -> void: number.open(place.look)}}
	_ships.pick = func(picked: String) -> void:
		if Fleet.has(picked):
			_paint_shown(picked)
		else:
			_change(picked)
	_ships.make = make_ship
	place.look.whole = _ships.pose
	_ships.revert = func(id: String) -> void:
		_repaint(ShipBuild.in_own_colors(place.ship.choice), id)
		place.look.follow_hand()
	# Not in the middle of the press that asked for it.
	_ships.leave = _go_back
	_ships.open(place.look, id)


func _go_back() -> void:
	Loader.go(back_to)


## The one on the stand is the one that races.
func _on_ship_shown(id: String) -> void:
	_wear(place.ship.choice)
	place.wall.show_parts(place.ship.choice)
	if id != GarageShips.NEW:
		ShipBuild.fly(id)
		Net.tell_look()


func _wear(choice: Dictionary) -> void:
	place.wear(choice)
	for label in place._signs:
		# A dark color couldn't be read on the floor.
		if label.modulate.get_luminance() < 0.3:
			label.modulate = label.modulate.lightened(0.35)
	rack.show_colors(choice)


func make_ship() -> void:
	_change(GarageShips.NEW)


func _to_parts(id: String) -> void:
	if not Fleet.has(id):
		_change(id)
		return
	var wall := GarageArcadeWall.new(place.ship)
	wall.make = make_ship
	wall.leave = show_ships
	place.look.take(wall)


func _change(id: String) -> void:
	_shop = GarageArcadeShop.new(place.ship, stats, place.crane, place.wall)
	_shop.wears.connect(_wear)
	_shop.saves_itself = _keeps
	_shop.rack = rack
	_shop.to_paint = func() -> void:
		var paint := _paint(_shop.fitted, func(choice: Dictionary) -> void:
			_shop.wear_colors(choice)
			_wear(_shop.fitted), func() -> void: place.look.take(_shop))
		paint.free = _shop.free
	_shop.views = {
		"paint": rack.pose().merged({"note": rack.note_spot()}),
		"name": {"eye": Vector3(-1.6, 5.2, 4.6), "aim": Vector3(-10.4, 5.0, -1.9), "fov": 50.0, "turn": 0.0, "soft": 30.0}}
	_shop.done.connect(func(now: String) -> void:
		Net.tell_look()
		if _just_one:
			_go_back()
		else:
			show_ships(now))
	_shop.open_ship(place.look, id)


func _repaint(choice: Dictionary, id: String) -> void:
	ShipBuild.paint(id, choice)
	place.ship.show_ship(choice)
	_wear(choice)
	Net.tell_look()


## Paints the ship on the stand, and keeps each color right away.
func _paint_shown(id: String) -> void:
	if id == GarageShips.NEW:
		make_ship()
		return
	var paint := _paint(place.ship.choice, _repaint.bind(id), show_ships)
	if not ShipBuild.is_repainted(place.ship.choice) and Fleet.has(id):
		paint.free = {"colors": ShipRandom.only(place.ship.choice, GarageArcadeRack.ROWS)}
	paint.beyond_words = "Number"
	paint.beyond = func() -> void: number.open(place.look)


func _paint(choice: Dictionary, painted: Callable, leave: Callable) -> GarageArcadePaint:
	var paint := GarageArcadePaint.new(place.ship, rack)
	paint.painted.connect(painted)
	paint.leave = leave
	paint.open(place.look, choice)
	return paint


# --- The line at the top ---

## Back, turning the ship and the lock of its spin, in small print.
func _add_line() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var shade := TextureRect.new()
	shade.texture = GarageNotes._fade([Color(GarageNotes.DARK, 0.6), Color(GarageNotes.DARK, 0.0)], [0.0, 1.0])
	(shade.texture as GradientTexture2D).fill_to = Vector2(0, 1)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 120.0
	layer.add_child(_line)
	_line.position = LINE
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_constant_override("separation", 26)


func _process(_delta: float) -> void:
	# What it says changes with the buttons, with where the player looks, and with the lock.
	var says := [Prompts.style, _can_turn(), place.look._to.get("spin", false), Settings.of("garage_spin")]
	if says != _said:
		_said = says
		_show_line()


## Whether the ship is in front of the player.
func _can_turn() -> bool:
	var hand := place.look.hand
	return not (hand is GarageArcadeWall or hand is GarageArcadeNumber or hand is GarageArcadeShop and (hand as GarageArcadeShop).now_at() == "name")


func _show_line() -> void:
	for old in _line.get_children():
		_line.remove_child(old)
		old.queue_free()
	var keys := Prompts.style == "keys"
	_line.add_child(GarageArcadeStats.small_button(Prompts.icons("back"), "Back", func() -> void: place.look.back()))
	if _can_turn():
		_line.add_child(GarageArcadeStats.small_button(Prompts.icons("look"), "Drag to turn the ship" if keys else "Turn the ship"))
	if place.look._to.get("spin", false):
		_line.add_child(GarageArcadeStats.small_button(Prompts.icons("view"), "Spin: on" if Settings.of("garage_spin") else "Spin: off", _lock_spin))
	_line.add_child(GarageExtras.new(place.look))


func _lock_spin() -> void:
	Settings.set_value("garage_spin", not Settings.of("garage_spin"))
	place.ship.spins = Settings.of("garage_spin")


## The wheel goes along the ships and the cans.
func _input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	var hand := place.look.hand
	if wheel == null or not wheel.pressed or place.look.is_busy() or not (hand is GarageArcadeShips or hand is GarageArcadePaint):
		return
	var way: int = {MOUSE_BUTTON_WHEEL_UP: -1, MOUSE_BUTTON_WHEEL_DOWN: 1}.get(wheel.button_index, 0)
	if way:
		place.look.move(Vector2i(way, 0))
		get_viewport().set_input_as_handled()


## A keyboard's digits go right into the racing number.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and place.look.hand == number and key.unicode >= KEY_0 and key.unicode <= KEY_9:
		number.type(key.unicode - KEY_0)
		get_viewport().set_input_as_handled()
