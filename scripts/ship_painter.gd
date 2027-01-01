class_name ShipPainter
extends GarageHand
## Painting the ship on the stand by hand: a click on a part brings its colors up right beside it,
## and logos are dragged onto the ship, see ShipPaintBoard. Every change is kept right away.

const NAMES := {"ship": "Whole ship", "nose": "Nose", "cockpit": "Cockpit", "engine": "Engines", "mount": "Engine arms", "body": "Body", "wings": "Wings", "extra": "Extra"}
const STEPS_BACK := 60

## The ship is painted another way now, as ShipBuild takes it.
signal painted(choice: Dictionary)

var ship: GarageShip
var choice := {}
## What back does, as a Callable.
var leave := Callable()
## Another view than from here, as a Callable that gives it.
var view := Callable()
var board: ShipPaintBoard
var spots: LogoSpots
var _before: Array[Dictionary] = []


func _init(on_ship: GarageShip) -> void:
	ship = on_ship


func open(with: GarageLook, new_choice: Dictionary) -> void:
	choice = new_choice.duplicate(true)
	choice.coats = choice.get("coats", {})
	choice.logos = ShipLogos.follow(choice.get("logos", []))
	GarageShip.prepare_to_paint(choice)
	with.take(self)


func begin() -> void:
	look.notes.show_all(false)
	ship.painting = true
	ship.show_ship(choice)
	spots = LogoSpots.new(ship)
	spots.start()
	board = ShipPaintBoard.new(self)
	look.add_child(board.layer)


func end() -> void:
	look.notes.show_all(true)
	ship.mark("")
	ship.painting = false
	spots.finish()
	board.layer.queue_free()


# --- What it looks like now ---

## For undo. Called before anything changes.
func remember() -> void:
	_before.append({"coats": choice.coats.duplicate(true), "logos": choice.logos.duplicate(true)})
	if _before.size() > STEPS_BACK:
		_before.pop_front()


func can_undo() -> bool:
	return not _before.is_empty()


func undo() -> void:
	if _before:
		choice.merge(_before.pop_back(), true)
		show()
		keep()


func show() -> void:
	ship.show_ship(choice)


func keep() -> void:
	painted.emit(choice.duplicate(true))


## Gives a part, or ShipPaint.WHOLE, another color or finish. All of the ship means every part.
func paint(part: String, what: String, to: String) -> void:
	remember()
	_put(part, what, to)
	show()
	keep()


func _put(part: String, what: String, to: String) -> void:
	if part == ShipPaint.WHOLE:
		for one: String in choice.coats.keys():
			choice.coats[one].erase(what)
	var coat: Dictionary = choice.coats.get(part, {})
	coat[what] = to
	choice.coats[part] = coat
	# The standard finish doesn't have to be written down.
	if part == ShipPaint.WHOLE and to == ShipPaint.OWN:
		coat.erase(what)
	for one: String in choice.coats.keys():
		if choice.coats[one].is_empty():
			choice.coats.erase(one)


## A part gets the color of the whole ship back, and the whole ship the one from its cans.
func wash(part: String) -> void:
	remember()
	if part == ShipPaint.WHOLE:
		choice.coats.clear()
	else:
		choice.coats.erase(part)
	show()
	keep()


func is_painted(part: String) -> bool:
	return not choice.coats.is_empty() if part == ShipPaint.WHOLE else choice.coats.has(part)


## The color a part has now.
func color_of(part: String, slot: String) -> Color:
	return ShipPaint.color(ShipPaint.on_part(choice, part), slot, GarageArcadeRack.own_color(choice, slot))


# --- The buttons ---

func move(way: Vector2i) -> void:
	board.step(way)


func roll(way: int) -> void:
	look.zoom_by(way * GarageLook.ZOOM_STEP)


func select() -> void:
	board.press()


func extra() -> void:
	board.other_side()


func deletes() -> bool:
	return board.logo >= 0


func asked(what: String) -> void:
	if what == "delete":
		board.remove()


func back() -> void:
	if board.go_back():
		return
	done()


func done() -> void:
	if leave.is_valid():
		leave.call()
	else:
		look.give_back()


func holds() -> bool:
	return board != null and board.in_hand


func click(at: Vector2) -> void:
	board.click(at)


func point(at: Vector2) -> void:
	board.point(at)


# --- The camera ---

func pose() -> Dictionary:
	if view.is_valid():
		return view.call()
	var stand := look.space.global_transform.affine_inverse() * ship.global_transform
	var there := stand * ship.spot("body")
	var turn := stand.basis.orthonormalized()
	var big := stand.basis.get_scale().x
	# A little left of the middle, as the buttons for its parts are on the right.
	var aside := turn * Vector3(-0.59, 0, -0.81) * 0.85
	return {"eye": there + (turn * Vector3(6.6, 3.3, -4.8) + aside) * big, "aim": there + (turn * Vector3(0, -0.15, 0) + aside) * big, "fov": 47.0, "turn": 0.0, "soft": 14.0, "about": there, "zooms": true}
