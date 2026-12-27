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


## Where the camera should be, as in GarageLook.spots.
func pose() -> Dictionary:
	return {}


## How far what the player changes has gone from where pose() has it, by turning the ship.
func drift() -> Vector3:
	return Vector3.ZERO


## Writes the note.
func tell() -> void:
	pass


## What lies left and right, as GarageNotes.set_names() takes it. A click on a name moves that
## way: its `spot` is -1 or 1, or one of GarageLook.WAYS.
func names() -> Array[Dictionary]:
	return []
