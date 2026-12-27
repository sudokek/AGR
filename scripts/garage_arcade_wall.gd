class_name GarageArcadeWall
extends GarageHand
## The parts wall while a ready-made ship is on the stand. Nothing on that one comes off, so all
## the wall has to offer is a ship of the player's own.

## Makes a new ship, and goes back to the one on the stand, as Callables.
var make := Callable()
var leave := Callable()
var ship: GarageShip


func _init(on_ship: GarageShip) -> void:
	ship = on_ship


func move(way: Vector2i) -> void:
	if way != Vector2i.UP and Garage.is_fresh(look):
		leave.call()


func select() -> void:
	make.call()


func back() -> void:
	leave.call()


func click(at: Vector2) -> void:
	match look.thing_at(at).get("spot", ""):
		"parts", "up":
			make.call()
		"ship":
			leave.call()


func pose() -> Dictionary:
	return {"eye": Vector3(-0.6, 3.3, 8.4), "aim": Vector3(-9.6, 3.0, -1.3), "fov": 50.0, "turn": -0.95, "soft": 30.0}


func tell() -> void:
	var notes := look.notes
	var note := notes.begin(Vector2(0.695, 0.3))
	notes.text(note, "Parts", GarageNotes.BIG)
	notes.text(note, "%s comes as it is." % ship.choice.name, GarageNotes.MID, GarageNotes.SOFT)
	notes.space(note, 4)
	notes.act(note, "select", "Make a ship of your own", "select")


func names() -> Array[Dictionary]:
	return [{"spot": "down", "text": str(ship.choice.name), "way": "down", "at": Vector3.ZERO}]
