class_name GarageHand
extends RefCounted
## Whoever has the buttons while the player does more in the garage than look around, such as
## changing parts or going through ships. GarageLook.take() gives them the buttons and
## GarageLook.give_back() takes them away again.

var look: GarageLook
## Seconds between two steps while a direction is held.
var hold_step := 0.11


## Called once it has the buttons, and once it has lost them.
func begin() -> void:
	pass


func end() -> void:
	pass


func move(_way: Vector2i) -> void:
	pass


## The mouse wheel, -1 or 1.
func roll(way: int) -> void:
	move(Vector2i(0, way))


func select() -> void:
	pass


## The second button: square, X or Tab.
func extra() -> void:
	pass


func back() -> void:
	look.give_back()


## A click somewhere, and the mouse moving there.
func click(_at: Vector2) -> void:
	pass


func point(_at: Vector2) -> void:
	pass


## Any other line of a note that was clicked, by its own word.
func asked(_what: String) -> void:
	pass


## Whether a click of the right stick or the R key puts random parts or colors on right now, see
## asked().
func randomizes() -> bool:
	return false


## Whether triangle, Y or the Delete key asks to delete something right now, see asked().
func deletes() -> bool:
	return false


## Whether triangle, Y or the E key opens painting by hand right now, see asked().
func can_paint() -> bool:
	return false


## Whether GarageGroups stands there, so that a key or a click picks a group, see pick_group().
func groups() -> bool:
	return false


func pick_group(_to: String) -> void:
	pass


## Whether the sticks and triggers move something in the player's hand right now, and not the view.
func holds() -> bool:
	return false


## Where the camera should be, as in GarageLook.spots.
func pose() -> Dictionary:
	return {}


## How far what the player changes has gone from where pose() has it, by turning the ship.
func drift() -> Vector3:
	return Vector3.ZERO


## Whether the ship is turned so far by hand that the camera steps back to see all of it, 0 to 1.
func is_turned() -> float:
	return 0.0


## Writes the note.
func tell() -> void:
	pass


## What lies left and right, as GarageNotes.set_names() takes it. A click on a name moves that
## way: its `spot` is -1 or 1, or one of GarageLook.WAYS.
func names() -> Array[Dictionary]:
	return []
