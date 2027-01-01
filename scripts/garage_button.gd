class_name GarageButton
extends HBoxContainer
## A real button for the mouse, with the key that does the same on it. The campaign's places have
## them while the mouse and the keyboard are in use, see GarageNotes.has_buttons().

signal pressed

## What a button can look like: the way to the race, what one came here for, anything else, and in
## the row of places the one the player is at and one where something waits.
const LOOKS := {
	"go": {"fill": Color(1.0, 0.82, 0.22), "lit": Color(1.0, 0.91, 0.5), "edge": Color(1, 1, 1, 0.0), "ink": Color(0.05, 0.05, 0.08)},
	"first": {"fill": Color(0.93, 0.94, 0.97), "lit": Color(1.0, 0.91, 0.5), "edge": Color(1, 1, 1, 0.0), "ink": Color(0.05, 0.05, 0.08)},
	"more": {"fill": Color(0.03, 0.04, 0.07, 0.86), "lit": Color(0.2, 0.22, 0.3, 0.95), "edge": Color(1, 1, 1, 0.5), "ink": Color.WHITE},
	"here": {"fill": Color(1.0, 0.82, 0.22), "lit": Color(1.0, 0.91, 0.5), "edge": Color(1, 1, 1, 0.0), "ink": Color(0.05, 0.05, 0.08)},
	"news": {"fill": Color(0.03, 0.04, 0.07, 0.86), "lit": Color(0.2, 0.22, 0.3, 0.95), "edge": Color(1.0, 0.85, 0.3), "ink": Color(1.0, 0.85, 0.3)},
}
const RADIUS := 8
## The room before and after the words, as a share of how high the button is.
const PAD := 0.36

var look := "more":
	set(to):
		look = to
		_ink()
## Without it the button is dim and does nothing.
var can := true
## Lit from elsewhere, such as from the thing it hangs on.
var lit := false:
	set(to):
		lit = to
		queue_redraw()
var label := Label.new()
var _under := false
var _box := StyleBoxFlat.new()


## `high` is how high it is and `type` how big its words are.
static func make(words: String, high := 46.0, type := 23, looks := "more", icons := [], works := true) -> GarageButton:
	var made := GarageButton.new()
	made.can = works
	made.custom_minimum_size.y = high
	made.add_theme_constant_override("separation", 0)
	made._gap(high * PAD)
	for icon: Variant in icons:
		made.add_icon(icon, high * 0.62)
	made.label.text = words
	made.label.mouse_filter = MOUSE_FILTER_IGNORE
	made.label.size_flags_vertical = SIZE_SHRINK_CENTER
	made.label.size_flags_horizontal = SIZE_EXPAND_FILL
	made.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.label.add_theme_font_size_override("font_size", type)
	made.add_child(made.label)
	made._gap(high * PAD)
	made.look = looks
	return made


func _init() -> void:
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	size_flags_vertical = SIZE_SHRINK_CENTER
	_box.set_corner_radius_all(RADIUS)
	mouse_entered.connect(_on_mouse.bind(true))
	mouse_exited.connect(_on_mouse.bind(false))


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if can else CURSOR_ARROW
	modulate.a = 1.0 if can else 0.5


## A key before the words: a picture, or its name where it has none.
func add_icon(icon: Variant, wide: float) -> void:
	var made: Control
	if icon is Texture2D:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(wide, wide)
		made = picture
	else:
		var words := Label.new()
		words.text = str(icon)
		words.add_theme_font_size_override("font_size", 15)
		made = words
	made.size_flags_vertical = SIZE_SHRINK_CENTER
	made.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(made)
	_gap(wide * 0.25)
	if label.get_parent() == self:
		# Added later on: before the words all the same.
		move_child(get_child(-1), 1)
		move_child(made, 1)


## An arrow up or down before the words.
func add_arrow(up: bool) -> void:
	var made := Control.new()
	made.custom_minimum_size = Vector2(26, 24)
	made.size_flags_vertical = SIZE_SHRINK_CENTER
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.draw.connect(func() -> void:
		var way := -1.0 if up else 1.0
		made.draw_colored_polygon([Vector2(9, 12 + way * 7), Vector2(0, 12 - way * 6), Vector2(18, 12 - way * 6)], LOOKS[look].ink))
	add_child(made)
	move_child(made, 1)


func _gap(wide: float) -> void:
	var made := Control.new()
	made.custom_minimum_size.x = wide
	made.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(made)


func _ink() -> void:
	label.add_theme_color_override("font_color", LOOKS[look].ink)
	queue_redraw()


func _on_mouse(on: bool) -> void:
	_under = on
	queue_redraw()


func _draw() -> void:
	var is_lit := (_under or lit) and can
	_box.bg_color = LOOKS[look].lit if is_lit else LOOKS[look].fill
	_box.border_color = Color.WHITE if is_lit else LOOKS[look].edge
	_box.set_border_width_all(2)
	draw_style_box(_box, Rect2(Vector2.ZERO, size))


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if can:
			pressed.emit()
