class_name LogoBoard
extends Control
## The middle of the logo designer: the logo itself, what is picked in it with its handles, and
## the mouse, the keys and the controller that work on it.
##
## With a controller there is a cursor. The shape under it is taken up, and the sticks move and
## turn it until it is put down again.

## The controller took up a shape or put it down, or the view changed.
signal hand_changed
## Whoever presses back with nothing in hand wants to leave the board.
signal left
## The mouse is over something else now, see points_at.
signal pointed

const ORANGE := Color(1.0, 0.55, 0.16)
const BLUE := Color(0.4, 0.8, 1.0)
const STEPS := 20
const WHOLE := 1000.0
## How near the mouse has to be to a handle, and how far a press may move and still be a click.
const REACH := 19.0
const SLACK := 4.0
const DIAL := 50.0
## How far the buttons stay away from what is picked, and from the edge.
const BAR_GAP := 26.0
const TOOL := Vector2(92, 66)
## How near something has to come to a line, and the angle of the dial, to catch there.
const CATCH := 7.0
const CATCH_TURN := 3.0
const MOST_ZOOM := 16.0
const WHEEL := 1.2
## Of the sticks: how far a shape goes in a second, how far it turns, how much bigger it gets,
## and how much wider with the pad.
const PUSH := 420.0
const SPIN := 150.0
const GROWTH := 1.5
const STRETCH := 200.0
const DEAD := 0.2
const SIDES: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

var edit: LogoEdit
## What is behind the logo: see-through for nothing.
var behind := Color.TRANSPARENT
var grid := true
## Whether the controller has what is picked in hand.
var holds := false
## Where the cursor is, in the logo.
var cursor := Vector2.ZERO
## What the mouse is over: a handle as in _does, "shape", "picked" or "".
var points_at := ""

var _view := SubViewport.new()
var _art := LogoArt.new()
var _picture := TextureRect.new()
var _over := Control.new()
## Big buttons right at what is picked, for the mouse.
var _bar := GridContainer.new()
## The shape the mouse is over, or -1.
var _hover := -1
## The square of the logo on the screen, and the part of the logo in it.
var _square := Rect2()
var _zoom := 1.0
var _middle := Vector2.ZERO
## What the mouse is doing: "", "press", "move", "corner", "side", "dial" or "look".
var _does := ""
var _which := 0
var _from := Vector2.ZERO
var _was := {}
var _pieces_then := []
var _new_press := false
var _catches := Vector2(INF, INF)


func _init(with: LogoEdit) -> void:
	edit = with
	focus_mode = FOCUS_ALL
	clip_contents = true
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.msaa_2d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	# It is only drawn when something changes, so nothing may still be on its way then.
	_art.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_art)
	add_child(_view)
	_picture.material = LogoArt.picture_material()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture = _view.get_texture()
	for layer: Control in [_picture, _over]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)
	_over.draw.connect(_draw_over)
	_bar.add_theme_constant_override("h_separation", 6)
	_bar.add_theme_constant_override("v_separation", 6)
	add_child(_bar)
	mouse_exited.connect(_point.bind("", -1))


func _ready() -> void:
	_over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	edit.changed.connect(show_logo)
	edit.picked_changed.connect(func() -> void:
		_hover = -1
		show_logo())
	focus_entered.connect(func() -> void:
		_over.queue_redraw()
		hand_changed.emit())
	focus_exited.connect(func() -> void:
		holds = false
		_over.queue_redraw()
		hand_changed.emit())
	Prompts.device_changed.connect(show_logo)


## One more button at what is picked. `icon` draws it around its middle.
func add_tool(words: String, icon: Callable, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	PieceTile.dress(button, TOOL.y)
	button.custom_minimum_size = TOOL
	button.add_theme_font_size_override("font_size", 15)
	for state: String in {"normal": 0, "hover": 0, "pressed": 0, "disabled": 0}:
		var look: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
		look.bg_color = {"normal": Color(0.16, 0.17, 0.24, 0.96), "hover": Color(0.3, 0.32, 0.44), "pressed": Color(0.45, 0.37, 0.1), "disabled": Color(0.13, 0.14, 0.19, 0.9)}[state]
		look.border_color = Color(1, 1, 1, 0.25)
		look.set_border_width_all(1)
		button.add_theme_stylebox_override(state, look)
	button.pressed.connect(pressed)
	button.draw.connect(func() -> void:
		button.draw_set_transform(Vector2(button.size.x / 2.0, 25))
		icon.call(button, Color(1, 1, 1, 0.3) if button.disabled else Color.WHITE))
	_bar.add_child(button)
	return button


## Under what is picked or over it, and beside the logo where there is no room for that. Out of the
## way of a drag.
func _place_bar() -> void:
	_bar.visible = not edit.picked.is_empty() and Prompts.style == "keys" and _does in ["", "press", "look"]
	if not _bar.visible:
		return
	var box := Rect2(_dial(), Vector2.ZERO)
	for corner in _corners():
		box = box.expand(corner)
	_bar.columns = _bar.get_child_count()
	var room := _bar.get_combined_minimum_size()
	var at := Vector2(box.get_center().x - room.x / 2.0, box.end.y + BAR_GAP)
	if at.y + room.y > _square.end.y:
		at.y = box.position.y - BAR_GAP - room.y
	if at.y < _square.position.y:
		_bar.columns = 1
		room = _bar.get_combined_minimum_size()
		at = Vector2(_square.end.x + 5.0, _square.get_center().y - room.y / 2.0)
	_bar.size = room
	_bar.position = at.clamp(Vector2(4, 4), size - room - Vector2(4, 4))

## Where the square of the logo goes.
func place(square: Rect2) -> void:
	_square = square
	_picture.position = square.position
	_picture.size = square.size
	# As sharp as the screen it is on, which can have more dots than the menus count in.
	_view.size = Vector2i(square.size * get_viewport().get_screen_transform().get_scale()).clampi(64, 2048)
	show_logo()


func show_logo() -> void:
	_art.show_pieces(edit.pieces)
	var scale_now := _view.size.x / WHOLE * _zoom
	_art.scale = Vector2.ONE * scale_now
	_art.position = Vector2(_view.size) / 2.0 - _middle * scale_now
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()
	_over.queue_redraw()
	_place_bar()


func to_screen(at: Vector2) -> Vector2:
	return _square.get_center() + (at - _middle) * _square.size.x / WHOLE * _zoom


func to_logo(at: Vector2) -> Vector2:
	return (at - _square.get_center()) / _square.size.x * WHOLE / _zoom + _middle


## How long this many dots on the screen are in the logo.
func _dots(many: float) -> float:
	return many / _square.size.x * WHOLE / _zoom


func position_of_middle() -> Vector2:
	return _square.get_center()


## Closer by this much, while this place in the logo stays where it is on the screen.
func zoom_by(much: float, around: Vector2) -> void:
	var now := clampf(_zoom * much, 1.0, MOST_ZOOM)
	_middle = around + (_middle - around) * _zoom / now
	_zoom = now
	_look(Vector2.ZERO)


func _look(by: Vector2) -> void:
	var far := WHOLE / 2.0 * (1.0 - 1.0 / _zoom)
	_middle = (_middle + by).clamp(Vector2(-far, -far), Vector2(far, far))
	show_logo()
	hand_changed.emit()


# --- Drawing ---

func _draw() -> void:
	if behind.a > 0.0:
		draw_rect(_square, behind)
	else:
		var step := _square.size.x / STEPS
		for x in STEPS:
			for y in STEPS:
				draw_rect(Rect2(_square.position + Vector2(x, y) * step, Vector2(step, step)), Color("2b3044") if (x + y) % 2 else Color("242939"))
	if grid:
		var line := Color(0, 0, 0) if behind.get_luminance() > 0.4 and behind.a > 0.0 else Color(1, 1, 1)
		for i in range(1, STEPS):
			var at := (i - STEPS / 2.0) * WHOLE / STEPS
			var strong := i == STEPS / 2
			for upright: bool in [true, false]:
				var on := to_screen(Vector2(at, at))
				if upright and on.x > _square.position.x and on.x < _square.end.x:
					draw_line(Vector2(on.x, _square.position.y), Vector2(on.x, _square.end.y), Color(line, 0.3 if strong else 0.07), 1.0)
				elif not upright and on.y > _square.position.y and on.y < _square.end.y:
					draw_line(Vector2(_square.position.x, on.y), Vector2(_square.end.x, on.y), Color(line, 0.3 if strong else 0.07), 1.0)


func _draw_over() -> void:
	for upright in 2:
		if _catches[upright] < INF:
			var on := to_screen(Vector2(_catches[upright], _catches[upright]))
			if upright == 0:
				_over.draw_line(Vector2(on.x, _square.position.y), Vector2(on.x, _square.end.y), BLUE, 1.0)
			else:
				_over.draw_line(Vector2(_square.position.x, on.y), Vector2(_square.end.x, on.y), BLUE, 1.0)
	# What a click would pick.
	if _hover >= 0 and _hover < edit.pieces.size() and _does == "":
		_draw_edge(edit.pieces[_hover], BLUE)
	# A hole can't be seen by itself.
	for i in edit.picked:
		if edit.pieces[i].get("cut", false):
			_draw_edge(edit.pieces[i], ORANGE)
	if edit.picked:
		_draw_handles()
	if has_focus() and Prompts.style != "keys" and not holds:
		var on := to_screen(cursor)
		for part: Array in [[6.0, Color(0, 0, 0, 0.7)], [2.5, Color.WHITE]]:
			_over.draw_circle(on, 11.0, part[1], false, part[0] * 0.8, true)
			for side in SIDES:
				_over.draw_line(on + side * 15.0, on + side * 24.0, part[1], part[0], true)


func _draw_edge(piece: Dictionary, color: Color) -> void:
	for outline: PackedVector2Array in LogoShapes.edge(piece.shape):
		var around := PackedVector2Array()
		for at in outline:
			around.append(to_screen(piece.at + (at * piece.size).rotated(deg_to_rad(piece.turn))))
		around.append(around[0])
		_over.draw_polyline(around, Color(0, 0, 0, 0.6), 5.0, true)
		_over.draw_polyline(around, color, 2.5, true)


func _draw_handles() -> void:
	var corners := _corners()
	corners.append(corners[0])
	_over.draw_polyline(corners, Color(0, 0, 0, 0.6), 4.0, true)
	_over.draw_polyline(corners, ORANGE if holds else Color.WHITE, 2.0, true)
	if edit.picked.size() > 1:
		for i in edit.picked:
			var each := LogoArt.corners(edit.pieces[i])
			each.append(each[0])
			for n in each.size():
				each[n] = to_screen(each[n])
			_over.draw_polyline(each, Color(1, 1, 1, 0.35), 1.0, true)
	# With a controller the sticks do it all.
	if Prompts.style != "keys":
		return
	var top := (corners[0] + corners[1]) / 2.0
	var lit := points_at if _does == "" else _does
	_over.draw_line(top, _dial(), ORANGE, 3.0, true)
	_over.draw_circle(_dial(), 18.0 if lit == "dial" else 16.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	_over.draw_circle(_dial(), 16.0 if lit == "dial" else 14.0, ORANGE, true, -1.0, true)
	# An arrow going round.
	_over.draw_arc(_dial(), 7.0, -PI * 0.35, PI * 1.2, 16, Color(0.1, 0.1, 0.12), 2.5, true)
	_over.draw_colored_polygon(PackedVector2Array([_dial() + Vector2(0, -11), _dial() + Vector2(7, -7), _dial() + Vector2(1, -2)]), Color(0.1, 0.1, 0.12))
	if edit.picked.size() == 1:
		# The one on top would be under the stick of the dial.
		for i in range(1, 4):
			var out := SIDES[i].rotated(deg_to_rad(edit.one().turn))
			for way: float in [1.0, -1.0]:
				var foot := _side(i) + out * way * 4.0
				var big := 1.25 if lit == "side" and _which == i else 1.0
				for part: Array in [[3.0, Color(0, 0, 0, 0.6)], [0.0, BLUE]]:
					_over.draw_colored_polygon(PackedVector2Array([foot + out * way * (15.0 * big + part[0]), foot + out.orthogonal() * (11.0 * big + part[0]), foot - out.orthogonal() * (11.0 * big + part[0])]), part[1])
	for i in 4:
		var big := 1.25 if lit == "corner" and _which == i else 1.0
		_over.draw_circle(corners[i], 11.5 * big, Color(0.08, 0.08, 0.1), true, -1.0, true)
		_over.draw_circle(corners[i], 8.0 * big, Color.WHITE, true, -1.0, true)


## On the screen, clockwise, and never so close together that no handle can be got hold of.
func _corners() -> PackedVector2Array:
	var frame := edit.frame()
	var least := Vector2.ONE * _dots(56.0)
	var corners := LogoArt.corners(frame.merged({"size": frame.size.max(least)}, true))
	for i in 4:
		corners[i] = to_screen(corners[i])
	return corners


func _side(i: int) -> Vector2:
	var corners := _corners()
	return (corners[i] + corners[(i + 1) % 4]) / 2.0


func _dial() -> Vector2:
	var corners := _corners()
	return (corners[0] + corners[1]) / 2.0 + Vector2(0, -DIAL).rotated(deg_to_rad(edit.frame().turn))


# --- The mouse ---

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_button(event)
	elif event is InputEventMouseMotion:
		_on_motion(event)
	elif event is InputEventKey and event.pressed:
		_on_key(event)
	elif event is InputEventJoypadMotion:
		# The sticks are read every frame. They mustn't move the highlight too.
		accept_event()
	elif event is InputEventJoypadButton and event.pressed:
		_on_pad(event)


func _on_button(event: InputEventMouseButton) -> void:
	var at := to_logo(event.position)
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			accept_event()
			if event.pressed:
				grab_focus()
				_press(event.position, event.shift_pressed or event.ctrl_pressed)
			else:
				_let_go(event)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			accept_event()
			if _does in ["", "look"]:
				_does = "look" if event.pressed else ""
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			accept_event()
			if event.pressed and _does in ["", "look"]:
				zoom_by(WHEEL if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL, at)


func _press(on: Vector2, more: bool) -> void:
	if _does != "" and _does != "look":
		return
	_from = on
	_new_press = false
	_does = ""
	if edit.picked and not more:
		_does = _handle_at(on)
	if _does == "":
		_does = "press"
		# What is picked can be dragged even where something else lies over it.
		if more or not edit.is_picked_at(to_logo(on), _dots(SLACK)):
			var found := edit.find(to_logo(on), _dots(SLACK))
			if found >= 0 or not more:
				edit.pick(found, more)
			_new_press = true
	if edit.picked:
		_was = edit.frame()
	_pieces_then = []


func _handle_at(on: Vector2) -> String:
	var corners := _corners()
	if on.distance_to(_dial()) < REACH:
		return "dial"
	for i in 4:
		if on.distance_to(corners[i]) < REACH:
			_which = i
			return "corner"
	if edit.picked.size() == 1:
		for i in range(1, 4):
			if on.distance_to(_side(i)) < REACH:
				_which = i
				return "side"
	return ""


func _let_go(event: InputEventMouseButton) -> void:
	var was := _does
	_does = ""
	if was == "press" and not _new_press:
		# Only a click: now whatever is on top counts.
		edit.pick(edit.find(to_logo(event.position), _dots(SLACK)))
	_catches = Vector2(INF, INF)
	_pieces_then = []
	show_logo()
	hand_changed.emit()


func _point(what: String, hover: int) -> void:
	if hover != _hover:
		_hover = hover
		_over.queue_redraw()
	if what != points_at:
		points_at = what
		_over.queue_redraw()
		pointed.emit()


func _on_motion(event: InputEventMouseMotion) -> void:
	if _does == "look":
		_look(-event.relative / _square.size.x * WHOLE / _zoom)
	elif _does == "press":
		if event.position.distance_to(_from) > SLACK and edit.picked:
			_does = "move"
	if _does in ["move", "corner", "side", "dial"] and edit.picked:
		accept_event()
		_drag(event.position, event.shift_pressed)
	elif _does == "":
		var was := _which
		var handle := _handle_at(event.position) if edit.picked else ""
		if handle:
			_point(handle, -1)
		elif edit.picked and edit.is_picked_at(to_logo(event.position), _dots(SLACK)):
			_point("picked", -1)
		else:
			var found := edit.find(to_logo(event.position), _dots(SLACK))
			_point("shape" if found >= 0 else "", found)
		if was != _which:
			_over.queue_redraw()
		mouse_default_cursor_shape = {"": CURSOR_ARROW, "shape": CURSOR_MOVE, "picked": CURSOR_MOVE}.get(points_at, CURSOR_POINTING_HAND)


## Each step of a drag starts from how it was at first, so that nothing adds up. With shift,
## nothing catches.
func _drag(on: Vector2, freely: bool) -> void:
	if _pieces_then.is_empty():
		edit.remember()
		_pieces_then = edit.pieces.duplicate(true)
	edit.pieces = _pieces_then.duplicate(true)
	var by := to_logo(on) - to_logo(_from)
	match _does:
		"move":
			edit.move(by if freely else _caught(by))
		"corner":
			var held: Vector2 = LogoArt.corners(_was)[(_which + 2) % 4]
			var then: Vector2 = LogoArt.corners(_was)[_which] - held
			edit.scale(maxf((then + by).dot(then) / maxf(then.length_squared(), 0.01), 0.01), held)
		"side":
			var out := SIDES[_which]
			var much := by.rotated(-deg_to_rad(_was.turn)).dot(out)
			edit.stretch(out.abs() * much, -out)
		"dial":
			var middle: Vector2 = _was.at
			var turned := rad_to_deg((to_logo(_from) - middle).angle_to(to_logo(on) - middle))
			var ends: float = _was.turn + turned
			if not freely and absf(ends - snappedf(ends, 15.0)) < CATCH_TURN:
				turned = snappedf(ends, 15.0) - _was.turn
			edit.turn(turned, middle)


## The middle and the sides of what is moved catch on the middle lines, and with the grid on them too.
func _caught(by: Vector2) -> Vector2:
	_catches = Vector2(INF, INF)
	var near := _dots(CATCH)
	var half := Vector2.ZERO
	for corner in LogoArt.corners(_was):
		half = half.max((corner - _was.at).abs())
	for way in 2:
		var best := near
		var change := 0.0
		for place: float in [0.0, -half[way], half[way]]:
			var at: float = _was.at[way] + by[way] + place
			var line := snappedf(at, WHOLE / STEPS) if grid else 0.0
			if absf(line - at) < best:
				best = absf(line - at)
				change = line - at
				_catches[way] = line
		by[way] += change
	return by


# --- The keys ---

func _on_key(event: InputEventKey) -> void:
	if event.ctrl_pressed or event.alt_pressed:
		return
	var step := 10.0 if event.shift_pressed else 1.0
	var ways := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
	if not edit.picked or _does != "":
		return
	if ways.has(event.keycode):
		edit.remember("nudge")
		edit.move(ways[event.keycode] * step)
	elif event.keycode in [KEY_Q, KEY_E]:
		edit.remember("turn")
		edit.turn(step * (1.0 if event.keycode == KEY_E else -1.0), edit.frame().at)
	elif event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		edit.remember("size")
		edit.scale(1.0 + step * (-0.02 if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else 0.02), edit.frame().at)
	else:
		return
	accept_event()


# --- The controller ---

func _on_pad(event: InputEventJoypadButton) -> void:
	match event.button_index:
		JOY_BUTTON_A:
			accept_event()
			if holds:
				put_down()
			else:
				var at := edit.find(cursor, _dots(SLACK))
				if at >= 0 and not (edit.picked.size() > 1 and at in edit.picked):
					edit.pick(at)
				if at >= 0:
					take_up()
				else:
					edit.pick(-1)
		JOY_BUTTON_RIGHT_STICK:
			accept_event()
			if not holds:
				edit.pick(edit.find(cursor, _dots(SLACK)), true)
		JOY_BUTTON_B:
			accept_event()
			if holds:
				# Back to where it was.
				holds = false
				if _pieces_then:
					edit.forget()
				cursor = edit.frame().at if edit.picked else cursor
				hand_changed.emit()
				_over.queue_redraw()
			else:
				left.emit()
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			if holds:
				accept_event()


## `is_new` for one that was just added: whoever cancels that doesn't get it at all.
func take_up(is_new := false) -> void:
	if edit.picked:
		holds = true
		_pieces_then = [true] if is_new else []
		grab_focus()
		hand_changed.emit()
		_over.queue_redraw()


func put_down() -> void:
	holds = false
	_pieces_then = []
	if edit.picked:
		cursor = edit.frame().at
	hand_changed.emit()
	_over.queue_redraw()


static func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	var pushed := Vector2(Input.get_joy_axis(Prompts.pad, x), Input.get_joy_axis(Prompts.pad, y))
	# Gentle for small pushes, so that things can be placed exactly.
	return pushed.normalized() * clampf((pushed.length() - DEAD) / (1.0 - DEAD), 0.0, 1.0) ** 2.0


func _process(delta: float) -> void:
	if not has_focus() or AskBox.showing or _does != "" or Prompts.style == "keys":
		return
	var pushed := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var spun := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var grown := Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_LEFT)
	var pad := Vector2(float(Input.is_joy_button_pressed(Prompts.pad, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(Prompts.pad, JOY_BUTTON_DPAD_LEFT)), float(Input.is_joy_button_pressed(Prompts.pad, JOY_BUTTON_DPAD_UP)) - float(Input.is_joy_button_pressed(Prompts.pad, JOY_BUTTON_DPAD_DOWN))) if holds else Vector2.ZERO
	work(delta, pushed, spun.x, grown if absf(grown) > 0.05 else 0.0, pad)


## What the controller does in this much time.
func work(delta: float, pushed: Vector2, spun: float, grown: float, pad: Vector2) -> void:
	if pushed == Vector2.ZERO and spun == 0.0 and grown == 0.0 and pad == Vector2.ZERO:
		return
	if not holds:
		cursor = (cursor + pushed * PUSH * delta / sqrt(_zoom)).clamp(Vector2(-WHOLE, -WHOLE) / 2.0, Vector2(WHOLE, WHOLE) / 2.0)
		if grown:
			zoom_by(exp(grown * GROWTH * delta), cursor)
		# The view goes along, so that the cursor never leaves it.
		var seen := WHOLE / 2.0 / _zoom
		var out := (cursor - _middle) - (cursor - _middle).clamp(Vector2(-seen, -seen), Vector2(seen, seen))
		if out != Vector2.ZERO:
			_look(out)
		_over.queue_redraw()
		return
	if _pieces_then.is_empty():
		edit.remember()
		_pieces_then = [true]
	if pushed != Vector2.ZERO:
		edit.move(pushed * PUSH * delta / sqrt(_zoom))
	if spun:
		edit.turn(spun * SPIN * delta, edit.frame().at)
	if grown:
		edit.scale(exp(grown * GROWTH * delta), edit.frame().at)
	if pad != Vector2.ZERO and edit.picked.size() == 1:
		edit.stretch(pad * STRETCH * delta)
