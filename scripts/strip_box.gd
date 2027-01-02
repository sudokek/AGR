class_name StripBox
extends StyleBox
## What is behind a StripButton. It draws itself by how far that is picked.

## How much longer the picked one gets, and how far it moves to the right.
const LONGER := 46.0
const ASIDE := 18.0

## 0 as it stands there, 1 as it is picked.
var out := 0.0
## How much of it is there yet, while a page opens.
var grown := 1.0
## The mouse is over one that can't be picked, or it is held down.
var is_lit := false
var is_down := false
## Only gets brighter when it is picked, for those with more on them than a word.
var is_calm := false
## Whether there is nothing beside it, so it has the room to come out.
var is_alone := false


func _draw(on: RID, rect: Rect2) -> void:
	if grown <= 0.0:
		return
	rect.size.x = maxf(rect.size.x * grown, rect.size.y)
	if is_calm:
		MenuLook.strip(on, rect, MenuLook.STRIP.lerp(MenuLook.LIT, 0.5 if is_lit and out < 0.5 else out), MenuLook.DULL.lerp(MenuLook.AMBER[1], out), Color.TRANSPARENT)
		return
	if out < 1.0:
		MenuLook.strip(on, rect, MenuLook.LIT if is_lit else MenuLook.STRIP, MenuLook.PALE, MenuLook.DULL)
	if out <= 0.0:
		return
	var wide := rect.size.x
	if is_alone:
		# What is drawn after this, as the word on it, moves along.
		RenderingServer.canvas_item_add_set_transform(on, Transform2D(0.0, Vector2(ASIDE * out, 0.0)))
		wide += LONGER * out
	wide = lerpf(rect.size.y * 0.8, wide, out)
	MenuLook.plate(on, Rect2(rect.position, Vector2(wide, rect.size.y)), Color(MenuLook.AMBER[1].darkened(0.12) if is_down else MenuLook.AMBER[1], minf(out * 3.0, 1.0)))
	if is_alone:
		MenuLook.heads(on, Vector2(rect.position.x + wide - rect.size.y * MenuLook.LEAN, rect.end.y), rect.size.y, out)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow_individual(0.0, 0.0, LONGER + ASIDE + 90.0, 0.0) if is_alone else rect
