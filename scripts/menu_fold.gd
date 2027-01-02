class_name MenuFold
extends Control
## The dark fold behind a page of the menus, so that it can be read over any track. It is as wide as
## the page needs, and goes over to the next one's width.

const DARK := Color(0.047, 0.063, 0.125, 0.72)
const SIDES: Array[Color] = [Color(0.11, 0.141, 0.251, 0.72), Color(0.165, 0.2, 0.345, 0.72)]
## How much further than the page it goes at the bottom.
const FURTHER := 70.0
const TAKES := 0.28

## Where its edge is at the bottom of the screen. The next screen goes on from there.
static var _edge := 0.0

var _goes: Tween


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## `to` is the right edge of the page.
func go_to(to: float) -> void:
	to += FURTHER
	if is_equal_approx(to, _edge):
		return
	if _goes:
		_goes.kill()
	if _edge == 0.0:
		_put(to)
		return
	_goes = create_tween()
	_goes.tween_method(_put, _edge, to, TAKES).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _put(edge: float) -> void:
	_edge = edge
	queue_redraw()


func _draw() -> void:
	lay(get_canvas_item(), _edge, size.y)


## The same fold on the right, behind a page that begins at `from`. `all` is how big the screen is.
static func lay_right(on: RID, from: float, all: Vector2) -> void:
	RenderingServer.canvas_item_add_set_transform(on, Transform2D(PI, all))
	lay(on, all.x - from, all.y)
	RenderingServer.canvas_item_add_set_transform(on, Transform2D.IDENTITY)


static func lay(on: RID, edge: float, high: float) -> void:
	var top := edge + high * MenuLook.LEAN
	var clear := Color(DARK, 0.0)
	# Each goes over into the one beside it, without a seam.
	MenuLook.face(on, PackedVector2Array([Vector2(-4, -4), Vector2(top, -4), Vector2(top, 0), Vector2(edge, high), Vector2(edge, high + 4), Vector2(-4, high + 4)]), DARK, [clear, clear, SIDES[1], clear, clear, clear])
	var low := Vector2(edge + high * 0.055, high * 0.8)
	MenuLook.face(on, PackedVector2Array([Vector2(top, 0), low, Vector2(edge, high)]), SIDES[1], [SIDES[0], Color(SIDES[1], 0.0), null])
	MenuLook.face(on, PackedVector2Array([Vector2(top, 0), Vector2(top + high * 0.1, 0), low]), SIDES[0], [null, Color(SIDES[0], 0.0), null])
