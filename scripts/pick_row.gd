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
## How many pieces a slider has, how wide it is next to its number, and the piece that isn't reached.
const BARS := 20
const SLIDES := 0.7
const EMPTY := Color(0.227, 0.267, 0.408)
const FULL: Array[Color] = [Color.WHITE, Color(0.902, 0.918, 0.961), MenuLook.PALE]
## How quickly a row lights up once it is picked.
const QUICK := 16.0
const ARROW := 30.0

var value := Button.new()
## Seconds between two steps while it is held.
var hold_step := HOLD_STEP
var _share := -1.0
var _title: Label
var _arrows: Array[Button] = []
var _back := StyleBoxEmpty.new()
## How far it is lit, and how much of it is there yet, while a page opens.
var _out := 0.0
var _grown := 1.0
var _dragging := false
## Which way is held, and for how much longer until the next step. All rows share this, as
## a page that is drawn again after a step has a new row, and that one mustn't take it for
## another press.
static var _held := 0
static var _wait := 0.0


## `is_small` for a page with many of them.
func _init(title: String, title_width := 300.0, is_small := false) -> void:
	add_theme_constant_override("separation", 0)
	_title = Hud._label(18 if is_small else 24, HORIZONTAL_ALIGNMENT_LEFT)
	_title.add_theme_constant_override("outline_size", 0)
	if not is_small:
		_title.add_theme_font_override("font", MenuLook.LETTERS)
	_title.text = title
	var beside := StyleBoxEmpty.new()
	beside.content_margin_left = 30.0
	_title.add_theme_stylebox_override("normal", beside)
	_title.custom_minimum_size.x = title_width
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_title)
	value.pressed.connect(stepped.emit.bind(1))
	# Left and right change the value, so they mustn't move the highlight.
	value.focus_neighbor_left = NodePath(".")
	value.focus_neighbor_right = NodePath(".")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		value.add_theme_stylebox_override(state, _back)
	for state in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		value.add_theme_color_override(state, MenuLook.AMBER[0])
	value.add_theme_color_override("font_color", MenuLook.PALE)
	for by in [-1, 1]:
		var arrow := Button.new()
		arrow.flat = true
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		arrow.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		arrow.pressed.connect(stepped.emit.bind(by))
		arrow.draw.connect(_draw_arrow.bind(arrow, by))
		arrow.gui_input.connect(MenuKit.pick_by_mouse.bind(value))
		add_child(arrow)
		_arrows.append(arrow)
		if by < 0:
			add_child(value)
	var behind := Control.new()
	behind.custom_minimum_size.x = 14.0
	behind.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(behind)
	make(31.0 if is_small else 44.0, 270.0 if is_small else 250.0)
	for part: Control in [self, value]:
		part.gui_input.connect(MenuKit.pick_by_mouse.bind(value))
	value.resized.connect(_make_room)


## How high it is, and how wide its value.
func make(high: float, wide := value.custom_minimum_size.x) -> void:
	custom_minimum_size.y = high
	value.custom_minimum_size.x = wide
	for arrow in _arrows:
		arrow.custom_minimum_size.x = ARROW
	queue_redraw()


## For a page that opens: it comes out from the left after so many seconds.
func come(after: float) -> void:
	_grown = 0.0
	modulate.a = 0.0
	var comes := create_tween().set_parallel()
	comes.tween_method(func(share: float) -> void:
		_grown = share
		queue_redraw(), 0.0, 1.0, MenuLook.COMES).set_delay(after).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	comes.tween_property(self, "modulate:a", 1.0, MenuLook.COMES * 0.7).set_delay(after)


func _draw() -> void:
	if _grown > 0.0:
		MenuLook.strip(get_canvas_item(), Rect2(0, 0, maxf(size.x * _grown, size.y), size.y), MenuLook.STRIP.lerp(MenuLook.LIT, _out), MenuLook.DULL.lerp(MenuLook.AMBER[1], _out), Color.TRANSPARENT)


func _draw_arrow(arrow: Button, by: int) -> void:
	var color := MenuLook.PALE.lerp(MenuLook.AMBER[0], _out)
	MenuLook.arrow(arrow.get_canvas_item(), arrow.size * 0.5, by, 17.0, color.lightened(0.5) if arrow.is_hovered() else color)


## Shows the value as this share of a slider.
func slide(share: float) -> void:
	if _share < 0.0:
		value.pressed.disconnect(stepped.emit)
		value.draw.connect(_draw_slider)
		value.gui_input.connect(_drag)
	_share = share
	_make_room()
	value.queue_redraw()


## Its number stands beside the slider.
func _make_room() -> void:
	var left := value.size.x * SLIDES if _share >= 0.0 else 0.0
	if _back.content_margin_left != left:
		_back.content_margin_left = left


func _draw_slider() -> void:
	var step := value.size.x * SLIDES / BARS
	var high := clampf(value.size.y * 0.38, 11.0, 17.0)
	for i in BARS:
		var tones := MenuLook.AMBER if _out > 0.5 else FULL
		# The one that is only partly reached is only partly there.
		var color := EMPTY.lerp(tones[i % 3], clampf(_share * BARS - i, 0.0, 1.0))
		MenuLook.face(value.get_canvas_item(), MenuLook.leaning(Rect2(i * step, (value.size.y - high) * 0.5, step - 2.0 + high * MenuLook.LEAN, high)), color)


func _drag(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
	elif not (event is InputEventMouseMotion and _dragging):
		return
	slid.emit(clampf(event.position.x / (value.size.x * SLIDES), 0.0, 1.0), not _dragging)


## Shows a color next to the value, or none.
func swatch(color: Color, shown := true) -> void:
	value.icon = null
	if shown:
		var square := Image.create(22, 22, false, Image.FORMAT_RGB8)
		square.fill(color)
		value.icon = ImageTexture.create_from_image(square)


func _process(delta: float) -> void:
	var lit := 1.0 if value.has_focus() else 0.0
	if _out != lit:
		_out = lerpf(_out, lit, 1.0 - exp(-QUICK * delta)) if absf(_out - lit) > 0.01 else lit
		queue_redraw()
		for part: Control in [value, _arrows[0], _arrows[1]]:
			part.queue_redraw()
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
