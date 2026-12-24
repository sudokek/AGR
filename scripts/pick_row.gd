class_name PickRow
extends HBoxContainer
## A named line whose value changes with left and right, or its two arrows.
## Holding left or right keeps going.

signal stepped(by: int)

const HOLD_WAIT := 0.4
const HOLD_STEP := 0.07

var value := Button.new()
var _held := 0
var _wait := 0.0


func _init(title: String, title_width := 300.0) -> void:
	var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = title
	label.custom_minimum_size.x = title_width
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(label)
	value.custom_minimum_size = Vector2(250, 44)
	value.pressed.connect(stepped.emit.bind(1))
	# Left and right change the value, so they mustn't move the highlight.
	value.focus_neighbor_left = NodePath(".")
	value.focus_neighbor_right = NodePath(".")
	for by in [-1, 1]:
		var arrow := Button.new()
		arrow.text = "<" if by < 0 else ">"
		arrow.custom_minimum_size = Vector2(44, 44)
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.pressed.connect(stepped.emit.bind(by))
		add_child(arrow)
		if by < 0:
			add_child(value)


## Shows a color next to the value, or none.
func swatch(color: Color, shown := true) -> void:
	value.icon = null
	if shown:
		var square := Image.create(22, 22, false, Image.FORMAT_RGB8)
		square.fill(color)
		value.icon = ImageTexture.create_from_image(square)


func _process(delta: float) -> void:
	if not value.has_focus():
		_held = 0
		return
	var way := int(Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)) - int(Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A))
	if way != _held:
		_held = way
		_wait = HOLD_WAIT
		if way:
			stepped.emit(way)
	elif way:
		_wait -= delta
		if _wait <= 0.0:
			_wait = HOLD_STEP
			stepped.emit(way)
