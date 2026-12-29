class_name PickRow
extends HBoxContainer
## A named line whose value changes with left and right, or its two arrows.
## Holding left or right keeps going. slide() makes the value a slider for the mouse too.

signal stepped(by: int)
## The slider was dragged to this share of its way, 0 to 1. `done` once it is let go.
signal slid(share: float, done: bool)

const HOLD_WAIT := 0.4
const HOLD_STEP := 0.07
## The same for a row where each step is something big, like another map for everybody.
const SLOW_STEP := 0.35
const FILL := Color(0.25, 0.75, 1.0, 0.7)
const KNOB := Color.WHITE

var value := Button.new()
## Seconds between two steps while it is held.
var hold_step := HOLD_STEP
## How thick the slider is. Its knob is twice as high.
var _thick := 6.0
var _share := -1.0
var _dragging := false
## Which way is held, and for how much longer until the next step. All rows share this, as
## a page that is drawn again after a step has a new row, and that one mustn't take it for
## another press.
static var _held := 0
static var _wait := 0.0


## `is_small` for a page with many of them.
func _init(title: String, title_width := 300.0, is_small := false) -> void:
	var high := 31.0 if is_small else 44.0
	_thick = 3.0 if is_small else 6.0
	var label := Hud._label(18 if is_small else 20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = title
	label.custom_minimum_size.x = title_width
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(label)
	value.custom_minimum_size = Vector2(210 if is_small else 250, high)
	value.pressed.connect(stepped.emit.bind(1))
	# Left and right change the value, so they mustn't move the highlight.
	value.focus_neighbor_left = NodePath(".")
	value.focus_neighbor_right = NodePath(".")
	for by in [-1, 1]:
		var arrow := Button.new()
		arrow.text = "<" if by < 0 else ">"
		arrow.custom_minimum_size = Vector2(high, high)
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.pressed.connect(stepped.emit.bind(by))
		add_child(arrow)
		if by < 0:
			add_child(value)


## Shows the value as this share of a slider.
func slide(share: float) -> void:
	if _share < 0.0:
		value.pressed.disconnect(stepped.emit)
		value.draw.connect(_draw_slider)
		value.gui_input.connect(_drag)
	_share = share
	value.queue_redraw()


func _draw_slider() -> void:
	var there := _share * (value.size.x - 4.0)
	# Under the text, along the bottom.
	value.draw_rect(Rect2(0, value.size.y - _thick, there + 2.0, _thick), FILL)
	value.draw_rect(Rect2(there, value.size.y - 2.0 * _thick, 4.0, 2.0 * _thick), KNOB)


func _drag(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
	elif not (event is InputEventMouseMotion and _dragging):
		return
	slid.emit(clampf(event.position.x / value.size.x, 0.0, 1.0), not _dragging)


## Shows a color next to the value, or none.
func swatch(color: Color, shown := true) -> void:
	value.icon = null
	if shown:
		var square := Image.create(22, 22, false, Image.FORMAT_RGB8)
		square.fill(color)
		value.icon = ImageTexture.create_from_image(square)


func _process(delta: float) -> void:
	var way := int(Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)) - int(Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A))
	if way == 0:
		_held = 0
	elif not value.has_focus():
		return
	elif way != _held:
		_held = way
		_wait = HOLD_WAIT
		stepped.emit(way)
	else:
		_wait -= delta
		if _wait <= 0.0:
			_wait = hold_step
			stepped.emit(way)
