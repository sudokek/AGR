class_name GarageArcadePaint
extends GarageHand
## Painting the ship on the stand from the paint shelf. Left and right go along the cans, up and
## down between main, accent and flame, and the ship wears each at once.

const NAMES := {"main": "Main color", "accent": "Accent color", "flame": "Flame color"}
## Seconds between two cans while a direction is held.
const STEP := 0.09

## The ship has another color, as ShipBuild takes it.
signal painted(choice: Dictionary)

var ship: GarageShip
var rack: GarageArcadeRack
var choice := {}
## What back does, as a Callable.
var leave := Callable()
## The next thing below the last row, as a Callable, and what it is called.
var beyond := Callable()
var beyond_words := ""
## The colors that random ones may replace without asking, as `colors`, see GarageArcadeShop.
var free := {}
var row := 0


func _init(on_ship: GarageShip, with_rack: GarageArcadeRack) -> void:
	ship = on_ship
	rack = with_rack
	hold_step = STEP


func open(with: GarageLook, new_choice: Dictionary, first := 0) -> void:
	choice = new_choice.duplicate()
	row = first
	with.take(self)


func begin() -> void:
	rack.show_colors(choice, row)


func end() -> void:
	rack.show_colors(choice)


func slot() -> String:
	return GarageArcadeRack.ROWS[row]


func _ids() -> Array:
	return ShipPaint.SLOTS[slot()].keys()


func move(way: Vector2i) -> void:
	if way.x:
		var all := _ids()
		_take(all[posmod(all.find(choice[slot()]) + way.x, all.size())])
	elif Garage.is_fresh(look):
		_to_row(row + way.y)


func _to_row(to: int) -> void:
	if to < 0:
		back()
	elif to >= GarageArcadeRack.ROWS.size():
		if beyond.is_valid():
			beyond.call()
	else:
		row = to
		rack.show_colors(choice, row)
		look.follow_hand()


func _take(color: String) -> void:
	choice[slot()] = color
	_put_on()


## One of the racers' ships gets the colors back that it came in.
func extra() -> void:
	if ShipBuild.is_repainted(choice):
		choice = ShipBuild.in_own_colors(choice)
		_put_on()


func randomizes() -> bool:
	return true


func asked(what: String) -> void:
	if what == "random":
		ShipRandom.ask(look, free.get("colors", {}) == ShipRandom.only(choice, GarageArcadeRack.ROWS), func() -> void:
			choice = ShipRandom.colors(choice)
			free["colors"] = ShipRandom.only(choice, GarageArcadeRack.ROWS)
			_put_on())


func _put_on() -> void:
	ship.show_ship(choice)
	rack.show_colors(choice, row)
	painted.emit(choice)
	look.follow_hand(true)


func select() -> void:
	back()


func back() -> void:
	if leave.is_valid():
		leave.call()
	else:
		super()


func click(at: Vector2) -> void:
	var can := _can_under(at)
	if can:
		var other: bool = can.row != row
		row = can.row
		_take(_ids()[can.index])
		if other:
			look.follow_hand()
	elif look.thing_at(at).get("spot", "") == "ship":
		back()


## The name of the color under the mouse.
func point(at: Vector2) -> void:
	var can := _can_under(at)
	var tags: Array[Dictionary] = []
	if can:
		var colors: Dictionary = ShipPaint.SLOTS[GarageArcadeRack.ROWS[can.row]]
		tags.append({"spot": "can", "text": colors.values()[can.index][0], "way": "", "at": look.space.to_local(can.at)})
	look.notes.set_names(tags)


func _can_under(at: Vector2) -> Dictionary:
	return rack.can_at(look.camera.project_ray_origin(at), look.camera.project_ray_normal(at))


func pose() -> Dictionary:
	return rack.pose(slot() == "flame")


func tell() -> void:
	var notes := look.notes
	var note := notes.begin(rack.note_spot(), 1)
	notes.text(note, NAMES[slot()], GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, ShipPaint.SLOTS[slot()][choice[slot()]][0], GarageNotes.BIG)
	var above: String = NAMES[GarageArcadeRack.ROWS[row - 1]] if row > 0 else str(choice.name)
	var below: String = NAMES[GarageArcadeRack.ROWS[row + 1]] if row < 2 else beyond_words
	notes.act(note, "select", "Done", "select")
	notes.act(note, "random", "Randomize colors", "random", true, GarageNotes.SMALL)
	if ShipBuild.is_repainted(choice):
		notes.act(note, "stats", "Revert", "extra", true, GarageNotes.SMALL)
	notes.steps(note, above, below)
