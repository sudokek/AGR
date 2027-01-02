class_name ShipSelect
extends Control
## Picking the ship to race in, for Arcade and Multiplayer. Every ship is a card with its picture
## and its name in one list that scrolls, the player's own first, and the one that is lit up stands
## large beside it. One press picks it. Changing ships is what the garage is for, which is one
## button away and leads back here.

## The player wants to race this one.
signal picked(id: String)
signal left
## To the garage with this ship, or with GarageShips.NEW to make one.
signal garage(id: String)

const TITLE := "SELECT YOUR SHIP"
const CARD := Vector2(204, 126)
const GAP := 10.0
const EDGE := 34.0
## How much of the screen's width the cards may take up, and in how many columns.
const SHARE := 0.6
const FEWEST := 2
const MOST := 6
const BAR := 16.0
## How high the game's name is.
const NAME := 60.0
const SHADE := Color(0.031, 0.043, 0.086, 0.9)
const CARD_DARK := Color(0.106, 0.133, 0.22)
const GOLD := Color(1.0, 0.78, 0.3)
const SOFT := Color(1, 1, 1, 0.6)
const FACE := 76
## The large ship: where the camera is, how it stands at first, and how fast it turns by itself, by
## the stick and by the mouse.
const EYE := Vector3(0, 6.4, -20.0)
const AIM := Vector3(0, 0.2, 0)
## How wide and how high (degrees) it has to see for the longest ship to fit as it turns.
const FOV := Vector2(34.0, 25.0)
const STANDS := -0.66
const TURNS := 0.35
const BY_STICK := 2.6
const BY_MOUSE := 0.008

## The ship that is lit up.
var at := ""
## Room (px) under the large ship, for what lies over that corner.
var under := 0.0
## Whether the game's name stands over the heading, as on every page of the main menu.
var named := false
## What the first button does, in words.
var pick_words := "Select"
var _ids: Array[String] = []
var _cards: Array[Button] = []
var _columns := 4
var _head := HBoxContainer.new()
var _box := SubViewportContainer.new()
var _view := SubViewport.new()
var _stand := Node3D.new()
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _buttons := HFlowContainer.new()
var _pictures := ShipPictures.new()
## Only writes the stats, as in the garage.
var _notes := GarageNotes.new()
## Whether the mouse was used last. The list only follows what is lit up while it wasn't.
var _by_mouse := false
var _to := -1.0
var _held := Vector2i.ZERO
var _wait := 0.0


## Every ship there is: the player's own, then the ready-made ones by name.
static func all() -> Array[String]:
	var ready_made := Fleet.all().keys()
	ready_made.sort_custom(func(a: String, b: String) -> bool:
		return str(Fleet.all()[a].name).naturalnocasecmp_to(Fleet.all()[b].name) < 0)
	var ids: Array[String] = []
	ids.assign(ShipBuild.ships().keys() + ready_made)
	return ids


func _init(start := "") -> void:
	at = start


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = SHADE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ids = all()
	if not at in _ids:
		at = ShipBuild.flying() if ShipBuild.flying() in _ids else _ids[0]
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", int(EDGE))
	add_child(halves)
	halves.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, int(EDGE))
	halves.add_child(_about())
	halves.add_child(_list())
	add_child(_pictures)
	_pictures.taken.connect(func(id: String) -> void:
		_show_picture(_ids.find(id)))
	resized.connect(_fit)
	Prompts.device_changed.connect(_show_buttons)
	_show_buttons()
	_fit()
	_light_up(_ids.find(at))
	# Where the list is only becomes clear once it has been laid out.
	(func() -> void:
		if is_inside_tree():
			_go_to(_ids.find(at), true)).call_deferred()


func _exit_tree() -> void:
	_notes.free()


# --- What stands where ---

## The ship that is lit up, with what it is good at.
func _about() -> Control:
	var side := VBoxContainer.new()
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	if named:
		var name_over := GameName.new(true)
		name_over.make(NAME)
		side.add_child(name_over)
	var title := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = TITLE
	MenuLook.title(title, 40)
	side.add_child(title)
	_head.add_theme_constant_override("separation", 14)
	side.add_child(_head)
	_box.stretch = true
	_box.size_flags_vertical = SIZE_EXPAND_FILL
	_box.mouse_default_cursor_shape = CURSOR_DRAG
	_box.gui_input.connect(func(event: InputEvent) -> void:
		var drag := event as InputEventMouseMotion
		if drag and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_stand.rotation.y += drag.relative.x * BY_MOUSE)
	side.add_child(_box)
	ShipPictures.light(_view)
	var camera := Camera3D.new()
	_view.add_child(camera)
	_box.resized.connect(func() -> void:
		var wide := _box.size.x / maxf(_box.size.y, 1.0) < tan(deg_to_rad(FOV.x * 0.5)) / tan(deg_to_rad(FOV.y * 0.5))
		camera.keep_aspect = Camera3D.KEEP_WIDTH if wide else Camera3D.KEEP_HEIGHT
		camera.fov = FOV.x if wide else FOV.y)
	camera.look_at_from_position(EYE, AIM)
	_view.add_child(_stand)
	_stand.rotation.y = STANDS
	_box.add_child(_view)
	var room := Control.new()
	room.custom_minimum_size.y = under
	room.mouse_filter = MOUSE_FILTER_IGNORE
	side.add_child(room)
	return side


func _list() -> Control:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 14)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(_scroll)
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll.add_child(_grid)
	for id in _ids:
		var card := _card(id)
		_cards.append(card)
		_grid.add_child(card)
	_buttons.add_theme_constant_override("h_separation", 10)
	_buttons.add_theme_constant_override("v_separation", 6)
	_buttons.alignment = FlowContainer.ALIGNMENT_END
	side.add_child(_buttons)
	return side


func _card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = CARD
	card.set_meta("ship", id)
	for look: Array in [["normal", CARD_DARK, CARD_DARK], ["hover", MenuLook.LIT, MenuLook.LIT], ["pressed", MenuLook.STRIP, MenuLook.STRIP], ["focus", Color(0, 0, 0, 0), MenuLook.AMBER[1]]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.border_color = look[2]
		box.set_border_width_all(3)
		card.add_theme_stylebox_override(look[0], box)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.texture = ShipPictures.of(id)
	card.add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	picture.offset_bottom = -16.0
	var own := not Fleet.has(id)
	var ship_name := _say(card, str(ShipBuild.choice_of(id).name), 18, Color.WHITE)
	ship_name.clip_text = true
	ship_name.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	ship_name.offset_top = -31.0
	ship_name.offset_left = 11.0
	ship_name.offset_right = -8.0
	if own or id == GarageShips.last_used():
		var small := _say(card, "Yours" if own else "Last raced", 13, GOLD)
		if own and id == GarageShips.last_used():
			small.text += ", last raced"
		small.position = Vector2(11, 6)
	card.pressed.connect(func() -> void: picked.emit(id))
	card.focus_entered.connect(func() -> void: _light_up(_ids.find(id)))
	card.mouse_entered.connect(func() -> void:
		if _by_mouse and ChatBox.typing:
			_light_up(_ids.find(id))
		elif _by_mouse:
			card.grab_focus())
	return card


func _say(parent: Control, words: String, high: int, color: Color) -> Label:
	var label := Hud._label(high, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = words
	label.modulate = color
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


func _show_picture(index: int) -> void:
	if index >= 0:
		(_cards[index].get_node("Picture") as TextureRect).texture = ShipPictures.of(_ids[index])


## As many columns as there is room for, and which card is next to which.
func _fit() -> void:
	_columns = clampi(int((size.x * SHARE - BAR + GAP) / (CARD.x + GAP)), FEWEST, MOST)
	_grid.columns = _columns
	_scroll.custom_minimum_size.x = _columns * (CARD.x + GAP) - GAP + BAR
	for i in _cards.size():
		var card := _cards[i]
		card.focus_neighbor_left = _path(i, _next(i, Vector2i.LEFT))
		card.focus_neighbor_right = _path(i, _next(i, Vector2i.RIGHT))
		card.focus_neighbor_top = _path(i, _next(i, Vector2i.UP))
		card.focus_neighbor_bottom = _path(i, _next(i, Vector2i.DOWN))
		card.focus_next = card.focus_neighbor_right
		card.focus_previous = card.focus_neighbor_left


func _path(from: int, to: int) -> NodePath:
	return _cards[from].get_path_to(_cards[to])


## The card in this direction, or the same one at the end of the list.
func _next(from: int, way: Vector2i) -> int:
	var to := from + way.x + way.y * _columns
	if way.y > 0 and to >= _cards.size() and from / _columns < (_cards.size() - 1) / _columns:
		return _cards.size() - 1
	return to if to >= 0 and to < _cards.size() else from


func _show_buttons() -> void:
	for old in _buttons.get_children():
		_buttons.remove_child(old)
		old.queue_free()
	for one: Array in [["back", "Back", left.emit], ["new", "New ship", func() -> void: garage.emit(GarageShips.NEW)], ["stats", "Enter garage", func() -> void: garage.emit(at)], ["select", pick_words, func() -> void: picked.emit(at)]]:
		var button := StripButton.new()
		button.text = one[1]
		button.custom_minimum_size.y = 38
		button.focus_mode = FOCUS_NONE
		button.add_theme_constant_override("h_separation", 8)
		button.add_theme_constant_override("icon_max_width", 32)
		var icons := Prompts.icons(one[0])
		if icons and icons[0] is Texture2D:
			button.icon = icons[0]
		button.pressed.connect(one[2])
		_buttons.add_child(button)


# --- The one that is lit up ---

func _light_up(index: int) -> void:
	at = _ids[index]
	var choice := ShipBuild.choice_of(at)
	for old in _stand.get_children():
		old.free()
	_stand.add_child(ShipBuild.model(choice))
	for old in _head.get_children():
		_head.remove_child(old)
		old.queue_free()
	_notes.face(_head, Portraits.in_ship(choice), FACE)
	var words := _notes.column(_head, -4)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	var own := not Fleet.has(at)
	_notes.text(words, "Your own ship" if own else "Ready-made", GarageNotes.SMALL, SOFT)
	var ship_name := _notes.text(words, choice.name, GarageNotes.NAME)
	Garage.fit(ship_name, maxf(size.x - EDGE * 3.0 - _scroll.custom_minimum_size.x - FACE - 360.0, 150.0))
	var driver := "" if own else str(Pilot.file().ships.get(at, {}).get("driver", ""))
	if driver:
		_notes.text(words, driver, GarageNotes.SMALL)
	var points := ShipTune.points_of(choice, Net.keeps_in_bounds())
	_notes.stats(_head, points, points, ShipTune.MOST if Net.keeps_in_bounds() else ShipTune.FURTHEST)
	if not _by_mouse:
		_go_to(index)


## Scrolls so far that this card and a bit of the next row can be seen.
func _go_to(index: int, at_once := false) -> void:
	var card := _cards[index]
	if card.size.y == 0.0:
		return
	var peek := CARD.y * 0.4
	var now := _to if _to >= 0.0 else float(_scroll.scroll_vertical)
	var to := clampf(now, card.position.y + card.size.y + peek - _scroll.size.y, maxf(card.position.y - peek, 0.0))
	if at_once:
		_scroll.scroll_vertical = int(maxf(card.position.y - (_scroll.size.y - card.size.y) * 0.4, 0.0))
		_to = -1.0
		if not ChatBox.typing:
			card.grab_focus()
	elif to != now:
		_to = to


# --- The buttons ---

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouse:
		var moved := event as InputEventMouseMotion
		if moved == null or moved.relative != Vector2.ZERO:
			_by_mouse = true
			_to = -1.0
		return
	if ChatBox.typing or AskBox.showing or not event.is_pressed() and not event is InputEventJoypadMotion:
		return
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	var motion := event as InputEventJoypadMotion
	if motion and (motion.axis > JOY_AXIS_LEFT_Y or absf(motion.axis_value) < 0.5):
		return
	_by_mouse = false
	if get_viewport().gui_get_focus_owner() == null:
		_cards[_ids.find(at)].grab_focus()
	var to_garage := pad and pad.button_index == JOY_BUTTON_X or key and not key.echo and key.physical_keycode == KEY_TAB
	var to_new := pad and pad.button_index == JOY_BUTTON_Y or key and not key.echo and key.physical_keycode == KEY_N
	if to_garage or to_new:
		# First, as this screen may be gone afterwards and the garage would take the press for its own.
		get_viewport().set_input_as_handled()
		garage.emit(GarageShips.NEW if to_new else at)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		accept_event()
		left.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var push := Input.get_axis("look_left", "look_right")
	if push:
		_stand.rotation.y += push * BY_STICK * delta
	elif Settings.of("garage_spin") and not (_by_mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_stand.rotation.y += TURNS * delta
	if _to >= 0.0:
		var now := lerpf(_scroll.scroll_vertical, _to, 1.0 - exp(-14.0 * delta))
		_scroll.scroll_vertical = int(_to) if absf(now - _to) < 1.5 else int(now)
		if _scroll.scroll_vertical == int(_to):
			_to = -1.0
	_keep_moving(delta)


## A held direction goes on by itself. Keys do that anyway, a controller doesn't.
func _keep_moving(delta: float) -> void:
	var way := GarageLook._way_of_stick(Prompts.pad)
	for one: Array in [[JOY_BUTTON_DPAD_LEFT, Vector2i.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2i.RIGHT], [JOY_BUTTON_DPAD_UP, Vector2i.UP], [JOY_BUTTON_DPAD_DOWN, Vector2i.DOWN]]:
		if Input.is_joy_button_pressed(Prompts.pad, one[0]):
			way = one[1]
	if way != _held:
		_held = way
		_wait = PickRow.HOLD_WAIT
		return
	if way == Vector2i.ZERO or ChatBox.typing:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = PickRow.HOLD_STEP * 1.4
		_cards[_next(_ids.find(at), way)].grab_focus()
