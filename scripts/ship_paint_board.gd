class_name ShipPaintBoard
extends Control
## What is on the screen while a ship is painted by hand (ShipPainter): the player's logos on the
## left to drag onto the ship, and big buttons right at the part or the logo that is picked. The
## mouse does all of it. A controller has a cursor that does the same, and takes a logo in hand.

## Its buttons look like the editors'. Only loaded once it is needed, as that one needs the ships.
const EDITOR := "res://scripts/track_editor.gd"
const LEFT := 282.0
const TILE := 118.0
const TILE_DOTS := 128
## How far the card is from where the part was clicked.
const NEAR := 46.0
const SWATCH := 42.0
const COLUMNS := 12
## The field with every color: across it goes round the rainbow, and down from light to dark.
const FIELD := Vector2(190.0, SWATCH * 2.0 + 6.0)
## How many looks across and down tell where on the screen the ship and its parts are.
const LOOKS := Vector2i(36, 20)
const ORANGE := LogoBoard.ORANGE
const REACH := LogoBoard.REACH
const DIAL := 46.0
const PULL := 5.0
## A new logo's side, and how near the middle of the ship one catches there.
const SIZE_NEW := 1.5
## The same for a clicked one on a ship without a flat place for it.
const SIZE_SMALL := 0.7
const CATCH := 0.14
const CATCH_TURN := 3.0
## With the controller, each second: how far the cursor goes (px), how far a logo turns (radians)
## and how much it grows.
const PUSH := 620.0
const SPIN := 2.4
const GROWTH := 1.4
const TIPS := {"": "Click a part of the ship to paint it. Drag a logo onto it.", "logo": "Drag to move. Corners resize, the orange dial turns."}
const PAD_TIPS := {"": "Pick a part to paint it, or a logo to put it on.", "logo": "Pick the logo again to move it.", "hand": "The left stick moves it, the right one turns it, the triggers resize it."}
const WORDS := {"main": "Main", "accent": "Accent", "glass": "Glass"}

static var _rainbow: ImageTexture

var layer := CanvasLayer.new()
var painter: ShipPainter
## The part that is picked, or "", and whether its buttons are for the whole ship.
var part := ""
var whole := false
## The logo that is picked, or -1, and whether it is the one on the other side that was clicked.
var logo := -1
var on_twin := false
## Whether the controller has the logo in hand.
var in_hand := false
var cursor := Vector2.ZERO

var _over := Control.new()
var _tip := Hud._label(21, HORIZONTAL_ALIGNMENT_CENTER)
var _tiles := GridContainer.new()
var _scroll := ScrollContainer.new()
var _undo: Button
var _undo_too: Button
var _card := PanelContainer.new()
var _bar := HBoxContainer.new()
var _twin: Button
var _slot := "main"
var _spot := Vector3.ZERO
## Where the card is from there on the screen, once it is known.
var _beside := Vector2.INF
## Where the camera and the ship were, for how long they have been still, and whether they moved.
var _view := []
var _still := 0.0
var _turned := false
var _hover := ""
var _hover_logo := -1
var _lit := ""
## What the mouse is doing: "", "move", "corner", "dial", or "tile" while a new one is dragged in.
var _does := ""
var _from := Vector2.ZERO
var _was := {}
var _moved := false
var _new := ""
## How far from the middle of the logo it was taken, on the screen.
var _off := Vector2.ZERO
var _seen := []


func _init(with: ShipPainter) -> void:
	painter = with
	layer.layer = 2
	layer.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = load(EDITOR)._looks()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_over.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_over)
	_over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	_build_left()
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tip)
	_card.hide()
	add_child(_card)
	_bar.add_theme_constant_override("separation", 6)
	_bar.hide()
	add_child(_bar)
	_twin = _tool("Other side", _draw_twin, other_side)
	_tool("Flip", _draw_flip, flip)
	_tool("Duplicate", _draw_copy, copy)
	_tool("Delete", _draw_bin, remove)
	_undo_too = _tool("Undo", _draw_undo, undo)
	cursor = Vector2(size.x * 0.55, size.y * 0.5)
	_refresh()


# --- Building it ---

func _build_left() -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	panel.offset_top = 92.0
	panel.offset_right = LEFT
	# The campaign has its keys along the bottom.
	panel.offset_bottom = -64.0
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "Your logos"
	box.add_child(title)
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_tiles.columns = 2
	_scroll.add_child(_tiles)
	# Whoever never made one has the finished one to begin with, as in the logo designer.
	if not DirAccess.dir_exists_absolute(Logos.DIR):
		Logos.save("", Logos.sample())
	for one in Logos.all():
		_add_tile(one.path)
	_undo = _button(box, "Undo", undo)
	_undo.custom_minimum_size.y = 44
	var done := _button(box, "DONE", func() -> void: painter.done())
	done.custom_minimum_size.y = 52
	done.add_theme_font_size_override("font_size", 22)
	load(EDITOR)._paint(done, Color(0.1, 0.5, 0.25))


func _button(parent: Node, words: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = FOCUS_NONE
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func _add_tile(path: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	if Logos.unpack(bytes).is_empty():
		return
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(TILE, TILE)
	tile.focus_mode = FOCUS_NONE
	tile.mouse_default_cursor_shape = CURSOR_DRAG
	tile.set_meta("path", path)
	_tiles.add_child(tile)
	var shown := TextureRect.new()
	shown.mouse_filter = MOUSE_FILTER_IGNORE
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.material = LogoArt.picture_material()
	tile.add_child(shown)
	shown.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	ShipLogos.picture(ShipLogos.learn(bytes), TILE_DOTS, func(made: Image) -> void:
		if is_instance_valid(shown):
			shown.texture = ImageTexture.create_from_image(made))
	tile.gui_input.connect(_on_tile.bind(tile))


func _tool(words: String, icon: Callable, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	PieceTile.dress(button, LogoBoard.TOOL.y)
	button.custom_minimum_size = LogoBoard.TOOL
	button.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var back: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
		back.bg_color = {"normal": Color(0.16, 0.17, 0.24, 0.96), "hover": Color(0.3, 0.32, 0.44), "pressed": Color(0.45, 0.37, 0.1), "disabled": Color(0.13, 0.14, 0.19, 0.9)}[state]
		back.border_color = Color(1, 1, 1, 0.25)
		back.set_border_width_all(1)
		button.add_theme_stylebox_override(state, back)
	button.pressed.connect(pressed)
	button.draw.connect(func() -> void:
		button.draw_set_transform(Vector2(button.size.x / 2.0, 25))
		icon.call(button, Color(1, 1, 1, 0.3) if button.disabled else ORANGE if button == _twin and logo >= 0 and painter.choice.logos[logo].twin else Color.WHITE))
	_bar.add_child(button)
	return button


## The colors and finishes of what is picked.
func _fill_card() -> void:
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	_card.visible = part != ""
	if part == "":
		return
	var now := _now()
	# Low and wide, so that it goes below or above the part with the ship in sight.
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	box.add_child(top)
	for one: Array in [[ShipPainter.NAMES[part], false], ["Whole ship", true]]:
		_dress(_button(top, one[0], func() -> void:
			whole = one[1]
			_refresh()), Color(0.2, 0.22, 0.32), whole == one[1], 48.0)
	var slots := ShipPaint.BY_HAND.filter(func(slot: String) -> bool: return now == ShipPaint.WHOLE or _has(slot))
	if slots and not _slot in slots:
		_slot = slots[0]
	if slots:
		_gap(top)
		for slot: String in slots:
			_dress(_button(top, WORDS[slot], func() -> void:
				_slot = slot
				_refresh()), painter.color_of(now, slot), slot == _slot, 48.0)
		var colors := HBoxContainer.new()
		colors.add_theme_constant_override("separation", 10)
		box.add_child(colors)
		var cans := GridContainer.new()
		cans.columns = COLUMNS
		cans.add_theme_constant_override("h_separation", 6)
		cans.add_theme_constant_override("v_separation", 6)
		colors.add_child(cans)
		for id: String in ShipPaint.COLORS:
			if id == ShipPaint.OWN:
				continue
			var color: Color = ShipPaint.COLORS[id][1]
			var can := _button(cans, "", func() -> void: _take("#" + color.to_html(false)))
			can.custom_minimum_size = Vector2(SWATCH, SWATCH)
			can.tooltip_text = ShipPaint.COLORS[id][0]
			_dress(can, color, painter.color_of(now, _slot).is_equal_approx(color), SWATCH)
		var field := TextureRect.new()
		field.texture = _all_colors()
		field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		field.custom_minimum_size = FIELD
		field.mouse_filter = MOUSE_FILTER_STOP
		field.mouse_default_cursor_shape = CURSOR_CROSS
		field.set_meta("field", true)
		field.gui_input.connect(_on_field.bind(field))
		colors.add_child(field)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 6)
	box.add_child(last)
	for id: String in ShipPaint.FINISHES:
		_dress(_button(last, ShipPaint.FINISHES[id][0], func() -> void:
			painter.paint(now, "finish", id)
			_refresh()), Color(0.2, 0.22, 0.32), ShipPaint.finish_of(painter.choice, now) == id, 42.0)
	_gap(last)
	var wash := _button(last, "Take the paint off", func() -> void:
		painter.wash(now)
		_refresh())
	wash.custom_minimum_size.y = 42.0
	wash.disabled = not painter.is_painted(now)
	_card.reset_size()


static func _gap(row: HBoxContainer) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.x = 14.0
	row.add_child(gap)


static func _dress(button: Button, color: Color, is_it: bool, high: float) -> void:
	button.custom_minimum_size.y = high
	for state: String in ["normal", "hover", "pressed"]:
		var back := StyleBoxFlat.new()
		back.bg_color = color if state == "normal" else color.lightened(0.12)
		back.set_corner_radius_all(6)
		back.set_content_margin_all(4.0)
		back.border_color = Color.WHITE if is_it else Color(1, 1, 1, 0.18)
		back.set_border_width_all(3 if is_it else 1)
		button.add_theme_stylebox_override(state, back)
	var ink := Color(0.06, 0.06, 0.08) if color.get_luminance() > 0.45 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, ink)


static func _all_colors() -> ImageTexture:
	if _rainbow == null:
		var made := Image.create_empty(132, 42, false, Image.FORMAT_RGB8)
		for x in made.get_width():
			for y in made.get_height():
				made.set_pixel(x, y, color_at(Vector2(x, y) / Vector2(made.get_size() - Vector2i.ONE)))
		_rainbow = ImageTexture.create_from_image(made)
	return _rainbow


## A color of the field, from 0 to 1 both ways.
static func color_at(at: Vector2) -> Color:
	at = at.clampf(0.0, 1.0)
	return Color.from_hsv(minf(at.x, 0.999), lerpf(0.12, 1.0, minf(at.y * 2.0, 1.0)), lerpf(1.0, 0.1, maxf(at.y * 2.0 - 1.0, 0.0)))


func _has(slot: String) -> bool:
	var tones: Array = {"main": [ShipPaint.BODY, ShipPaint.SHADE], "accent": [ShipPaint.ACCENT], "glass": [ShipPaint.GLASS]}[slot]
	return tones.any(func(tone: int) -> bool: return painter.ship.has_tone(part, tone))


## What the buttons of the card are for.
func _now() -> String:
	return ShipPaint.WHOLE if whole else part


func _take(color: String) -> void:
	painter.paint(_now(), _slot, color)
	_refresh()


func _on_field(event: InputEvent, field: Control) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			painter.remember()
			_mix(button.position / field.size)
		else:
			painter.keep()
			_refresh()
	elif motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_mix(motion.position / field.size)


## The ship goes along while the mouse is dragged over the colors.
func _mix(at: Vector2) -> void:
	painter._put(_now(), _slot, "#" + color_at(at).to_html(false))
	painter.show()


# --- Everything in its place ---

func _refresh() -> void:
	_undo.disabled = not painter.can_undo()
	_undo_too.disabled = _undo.disabled
	var at := "logo" if logo >= 0 else ""
	_tip.text = TIPS[at] if Prompts.style == "keys" else PAD_TIPS["hand" if in_hand else at]
	_fill_card()
	_seen = []
	_over.queue_redraw()


func _process(delta: float) -> void:
	_tip.position = Vector2(LEFT, size.y - 54.0)
	_tip.size = Vector2(size.x - LEFT, 0)
	_work(delta)
	# They go along with the ship and the camera.
	var camera := painter.look.camera
	var now := [camera.global_transform, camera.fov, painter.ship.body.global_transform, painter.choice.logos.hash(), _does, in_hand, cursor, size, Prompts.style]
	if now != _seen:
		_seen = now
		_place_card()
		_place_bar()
		_over.queue_redraw()
	_settle_card(delta, camera.global_transform, painter.ship.body.global_transform)


## Once the ship has been turned, the card goes where it hides the least again.
func _settle_card(delta: float, camera: Transform3D, ship: Transform3D) -> void:
	if _view.is_empty() or not camera.is_equal_approx(_view[0]) or not ship.is_equal_approx(_view[1]):
		_turned = not _view.is_empty() and part != ""
		_view = [camera, ship]
		_still = 0.0
		return
	_still += delta
	if not _turned or _still < 0.12 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_turned = false
	var before := _card.position
	_beside = Vector2.INF
	_place_card()
	var to := _card.position
	_card.position = before
	var glide := create_tween()
	glide.tween_property(_card, "position", to, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	glide.parallel().tween_method(func(_part_way: float) -> void: _over.queue_redraw(), 0.0, 1.0, 0.16)


func _place_card() -> void:
	if part == "":
		return
	# Right at the part. It stays on the side it came up on while the ship turns.
	var room := _card.size
	if _beside == Vector2.INF:
		_beside = _best_side(room)
	_card.position = _in_sight(_part_at() + _beside, room)


func _in_sight(at: Vector2, room: Vector2) -> Vector2:
	return at.clamp(Vector2(LEFT + 12.0, 92.0), (size - room - Vector2(20.0, 64.0)).max(Vector2(LEFT + 12.0, 92.0)))


## Where the card goes from the click: as near as it can be with as much of the part in sight as
## possible, and then as much of the ship.
func _best_side(room: Vector2) -> Vector2:
	var on := _part_at()
	var ship := Rect2(on, Vector2.ZERO)
	for one in ShipPaint.PARTS:
		var box := painter.ship.box_of(one)
		if box.size != Vector3.ZERO:
			for i in 8:
				ship = ship.expand(_to_screen(box.get_endpoint(i)))
	var of_part := PackedVector2Array()
	var of_ship := PackedVector2Array()
	var around := Rect2(on, Vector2.ZERO)
	for i in LOOKS.x * LOOKS.y:
		var at := ship.position + ship.size * (Vector2(i % LOOKS.x, i / LOOKS.x) + Vector2(0.5, 0.5)) / Vector2(LOOKS)
		var hit := _hit(at)
		if hit:
			of_ship.append(at)
			if hit.slot == part:
				of_part.append(at)
				around = around.expand(at)
	var best := Vector2(NEAR, -room.y * 0.5)
	var least := INF
	var downs: Array[float] = [on.y + NEAR, around.end.y + 16.0, ship.end.y + 8.0, on.y - NEAR - room.y, around.position.y - 16.0 - room.y, ship.position.y - 8.0 - room.y]
	var acrosses: Array[float] = []
	for share: float in [0.5, 0.25, 0.75, 0.0, 1.0]:
		acrosses.append(on.x - room.x * share)
	var tries: Array[Vector2] = []
	for down in downs:
		for across in acrosses:
			tries.append(Vector2(across, down))
	for across: float in [on.x + NEAR, around.end.x + 16.0, on.x - NEAR - room.x, around.position.x - 16.0 - room.x]:
		for share: float in [0.5, 0.2, 0.8]:
			tries.append(Vector2(across, on.y - room.y * share))
	for to in tries:
		var card := Rect2(_in_sight(to, room), room).grow(6.0)
		if card.has_point(on):
			continue
		var cost := (on - on.clamp(card.position, card.end)).length() + absf(card.get_center().x - on.x) * 0.1
		for one: Array in [[of_part, 900.0], [of_ship, 500.0]]:
			var hidden := 0
			for at: Vector2 in one[0]:
				hidden += int(card.has_point(at))
			cost += one[1] * hidden / maxf(one[0].size(), 1.0)
		if cost < least:
			least = cost
			best = to - on
	return best


## Where the part that is picked is on the screen: where it was clicked, as that turns with the ship.
func _part_at() -> Vector2:
	return _to_screen(_spot)


func _place_bar() -> void:
	_bar.visible = logo >= 0 and _does == "" and not in_hand
	if not _bar.visible:
		return
	var box := Rect2(_dial(), Vector2.ZERO)
	for corner in _corners():
		box = box.expand(corner)
	var room := _bar.get_combined_minimum_size()
	var at := Vector2(box.get_center().x - room.x / 2.0, box.end.y + LogoBoard.BAR_GAP)
	if at.y + room.y > size.y - 64.0:
		at.y = box.position.y - LogoBoard.BAR_GAP - room.y
	_bar.size = room
	_bar.position = at.clamp(Vector2(LEFT + 8.0, 92.0), size - room - Vector2(8.0, 64.0))


func _to_screen(at: Vector3) -> Vector2:
	return painter.look.camera.unproject_position(painter.ship.body.global_transform * at)


# --- The logo that is picked ---

func _one() -> Dictionary:
	return painter.choice.logos[logo]


func _frame() -> Transform3D:
	return ShipLogos.frame(_one(), on_twin)


## On the screen, clockwise, and never so close together that no handle can be got hold of.
func _corners() -> PackedVector2Array:
	var at := _frame()
	var half: float = _one().size * 0.5
	var found := PackedVector2Array()
	var middle := _to_screen(at.origin)
	for way: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var on := _to_screen(at * Vector3(way.x * half, way.y * half, 0.0))
		if on.distance_to(middle) < 30.0:
			on = middle + middle.direction_to(on) * 30.0
		found.append(on)
	return found


func _dial() -> Vector2:
	var corners := _corners()
	var top := (corners[0] + corners[1]) * 0.5
	return top + _to_screen(_frame().origin).direction_to(top) * DIAL


## Whether it can be seen from here, and not only through the ship.
func _faces() -> bool:
	var at := painter.ship.body.global_transform * _frame()
	return at.basis.z.dot(painter.look.camera.global_position - at.origin) > 0.0


func _handle_at(on: Vector2) -> String:
	if logo < 0 or not _faces():
		return ""
	if on.distance_to(_dial()) < REACH:
		return "dial"
	for corner in _corners():
		if on.distance_to(corner) < REACH:
			return "corner"
	return ""


func _ray(on: Vector2) -> Array:
	var camera := painter.look.camera
	return [camera.project_ray_origin(on), camera.project_ray_normal(on)]


func _hit(on: Vector2) -> Dictionary:
	var ray := _ray(on)
	return painter.ship.hit(ray[0], ray[1])


## The logo on top at a point of the screen, as [number, whether it is the twin], or [-1, false].
func _logo_at(on: Vector2) -> Array:
	var hit := _hit(on)
	if hit:
		for i in range(painter.choice.logos.size() - 1, -1, -1):
			var one: Dictionary = painter.choice.logos[i]
			for other: bool in [false, true] if ShipLogos.has_twin(one) else [false]:
				var at := ShipLogos.frame(one, other)
				var inside: Vector3 = at.affine_inverse() * hit.at
				if hit.slot in ShipLogos.parts_of(one, str(painter.choice.get("ship", ""))) and maxf(absf(inside.x), absf(inside.y)) < one.size * 0.5 and absf(inside.z) < ShipLogos.deep(one) and at.basis.z.dot(hit.out) > 0.2:
					return [i, other]
	return [-1, false]


## Where a point of the screen is on the flat picture of the logo that is picked.
func _on_flat(on: Vector2) -> Variant:
	var into := painter.ship.body.global_transform.affine_inverse()
	var ray := _ray(on)
	var at := _was_frame()
	return Plane(at.basis.z, at.origin).intersects_ray(into * (ray[0] as Vector3), (into.basis * (ray[1] as Vector3)).normalized())


func _was_frame() -> Transform3D:
	return ShipLogos.frame(_was, on_twin)


## Which way the ship faces around a spot, evened out over the places a logo of this size covers.
func _facing(hit: Dictionary, big: float) -> Vector3:
	var out: Vector3 = hit.out
	var sum := out * 1.5
	var across := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.BACK).normalized()
	for turn in 8:
		var beside := across.rotated(out, turn * TAU / 8.0) * big * 0.32
		var found := painter.ship.hit_from((hit.at as Vector3) + beside + out * 0.8, -out)
		if found and absf(((found.at as Vector3) - (hit.at as Vector3)).dot(out)) < big * 0.5 + 0.15 and out.dot(found.out) > 0.35:
			sum += found.out
	return sum.normalized()


## Puts a logo where the ship was hit. It keeps its turn as the surface turns under it.
func _put(one: Dictionary, hit: Dictionary, other := false) -> Dictionary:
	var out := _facing(hit, one.size)
	var at: Vector3 = hit.at
	# It catches on the line down the middle of the ship.
	if absf(at.x) < CATCH and absf(out.x) < 0.4:
		at.x = 0.0
		out = Vector3(0.0, out.y, out.z).normalized()
	var was := ShipLogos.frame(one, other)
	var up := Quaternion(was.basis.z, out) * was.basis.y if was.basis.z.dot(out) > -0.99 else was.basis.y
	var side := Vector3(-1.0 if other else 1.0, 1.0, 1.0)
	return ShipLogos.placed(one.merged({"on": hit.slot}, true), at * side, out * side, up * side)


## A new one, its top up on the ship's sides.
func _fresh(path: String, hit: Dictionary, size := SIZE_NEW) -> Dictionary:
	var art := Logos.open(path)
	var out := _facing(hit, size)
	var up := Vector3.UP
	if absf(out.y) > 0.6:
		# Lying flat, it is upright for whoever looks.
		var seen := painter.ship.body.global_basis.inverse() * painter.look.camera.global_basis.y
		up = Vector3(signf(seen.x), 0, 0) if absf(seen.x) > absf(seen.z) else Vector3(0, 0, signf(seen.z))
	return _put(ShipLogos.placed({"logo": ShipLogos.keep(art), "from": path, "size": size, "flip": false, "twin": ShipLogos.ALONE}, hit.at, out, up), hit)


func _change(one: Dictionary) -> void:
	painter.choice.logos[logo] = one
	painter.ship.move_logos(painter.choice)


func _pick(part_now: String, logo_now := -1, other := false) -> void:
	part = part_now
	whole = false
	logo = logo_now
	on_twin = other
	painter.ship.mark("")
	_refresh()


func _add(one: Dictionary) -> void:
	painter.choice.logos.append(one)
	painter.show()
	_pick("", painter.choice.logos.size() - 1)


func _full() -> bool:
	if painter.choice.logos.size() < ShipLogos.MOST:
		return false
	_tip.text = "A ship has room for %d logos." % ShipLogos.MOST
	return true


func other_side() -> void:
	if logo < 0:
		return
	painter.remember()
	var one := _one().duplicate()
	if one.twin:
		if on_twin:
			# The one that was clicked stays.
			var at := _frame()
			one = ShipLogos.placed(one, at.origin, at.basis.z, at.basis.y)
			if one.twin == ShipLogos.MIRRORED:
				one.flip = not one.flip
		one.twin = ShipLogos.ALONE
		on_twin = false
	else:
		# In a mirror nobody could read it.
		one.twin = ShipLogos.READABLE if ShipLogos.has_words(Logos.unpack(ShipLogos.packed(one.logo))) else ShipLogos.MIRRORED
	painter.choice.logos[logo] = one
	_done()


func flip() -> void:
	if logo >= 0:
		painter.remember()
		painter.choice.logos[logo].flip = not _one().flip
		_done()


func copy() -> void:
	if logo < 0 or _full():
		return
	painter.remember()
	var one := _one().duplicate(true)
	var at := _frame()
	# Next to the first one, wherever there is still ship.
	for way: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 1, 0), Vector3(0.4, -0.4, 0)]:
		var hit := painter.ship.hit_from(at * (way * one.size * 0.8 + Vector3(0, 0, 1.0)), -at.basis.z)
		if hit and hit.out.dot(at.basis.z) > 0.3:
			one = _put(one, hit, on_twin)
			break
	painter.choice.logos.append(one)
	logo = painter.choice.logos.size() - 1
	_done()


func remove() -> void:
	if logo >= 0:
		painter.remember()
		painter.choice.logos.remove_at(logo)
		logo = -1
		in_hand = false
		_done()


func undo() -> void:
	painter.undo()
	in_hand = false
	if logo >= painter.choice.logos.size():
		logo = -1
		on_twin = false
	_refresh()


func _done() -> void:
	painter.show()
	painter.keep()
	_refresh()


# --- The mouse ---

func _on_tile(event: InputEvent, tile: Button) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_from = button.global_position
			_new = tile.get_meta("path")
			_does = "" if _full() else "tile"
			_moved = false
			_off = Vector2.ZERO
		elif _does == "tile":
			_does = ""
			if not _moved:
				_add_in_sight(_new)
			elif logo >= 0:
				painter.keep()
				_refresh()
	elif motion and _does == "tile" and (_moved or motion.global_position.distance_to(_from) > PULL):
		if not _moved:
			_moved = true
			_pick("")
		_drag_in(motion.global_position)


## A new one shows on the ship as soon as the mouse is over it.
func _drag_in(on: Vector2) -> void:
	var hit := _hit(on) if on.x > LEFT else {}
	if hit.is_empty():
		_over.queue_redraw()
	elif logo < 0:
		painter.remember()
		_add(_fresh(_new, hit))
	else:
		_change(_put(_one(), hit))


## A click on one of them puts it where a race team would: flat in the middle of a wing or the
## body's side, in a size that fits there. Otherwise where the ship is in the middle of the view.
func _add_in_sight(path: String) -> bool:
	if _full():
		return false
	var art := Logos.open(path)
	var taken := []
	for one: Dictionary in painter.choice.logos:
		for other: bool in [false, true] if ShipLogos.has_twin(one) else [false]:
			taken.append([one.get("on", ""), ShipLogos.frame(one, other).origin, one.size * 0.6])
	var into := painter.ship.body.global_transform.affine_inverse()
	var eye := painter.look.camera.global_transform
	var spot := painter.spots.find(ShipLogos.shape_of(art), taken, into * eye.origin, into.basis * eye.basis.y)
	if spot:
		painter.remember()
		_add(ShipLogos.placed({"logo": ShipLogos.keep(art), "from": path, "size": snappedf(spot.size, 0.001), "flip": false, "twin": ShipLogos.ALONE, "on": spot.slot}, spot.at, spot.out, spot.up))
		painter.keep()
		return true
	var middle := _to_screen(painter.ship.spots.get("body", Vector3.ZERO))
	for off: Vector2 in [Vector2.ZERO, Vector2(0, -40), Vector2(0, 40), Vector2(-80, 0), Vector2(80, 0), Vector2(0, 90)]:
		var hit := _hit(middle + off)
		if hit:
			painter.remember()
			_add(_fresh(path, hit, SIZE_SMALL))
			painter.keep()
			return true
	return false


## Before the garage gets it: a pull on a logo or its handles is not one that turns the ship.
func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if painter.look.is_busy():
		return
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grab(button.position)
			if _does:
				get_viewport().set_input_as_handled()
		elif _does in ["move", "corner", "dial"]:
			_let_go()
			get_viewport().set_input_as_handled()
	elif motion and _does in ["move", "corner", "dial"]:
		_drag(motion.position, motion.shift_pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_Z and event.ctrl_pressed:
			undo()
		elif event.keycode == KEY_DELETE and logo >= 0:
			remove()
		else:
			return
		get_viewport().set_input_as_handled()


func _grab(on: Vector2) -> void:
	_does = _handle_at(on)
	if _does == "":
		var found := _logo_at(on)
		if found[0] < 0:
			return
		if found[0] != logo or found[1] != on_twin or part:
			_pick("", found[0], found[1])
		_does = "move"
	_from = on
	_moved = false
	_was = _one().duplicate(true)
	_off = on - _to_screen(_frame().origin)


func _let_go() -> void:
	_does = ""
	if _moved:
		painter.keep()
	_refresh()


func _drag(on: Vector2, freely: bool) -> void:
	if not _moved:
		if on.distance_to(_from) < PULL:
			return
		_moved = true
		painter.remember()
	if _does == "move":
		var hit := _hit(on - _off)
		if hit:
			_change(_put(_one(), hit, on_twin))
		return
	var at := _was_frame()
	var then: Variant = _on_flat(_from)
	var now: Variant = _on_flat(on)
	if then == null or now == null:
		return
	var a: Vector3 = (then as Vector3) - at.origin
	var b: Vector3 = (now as Vector3) - at.origin
	if _does == "corner":
		_change(_one().merged({"size": snappedf(clampf(_was.size * b.length() / maxf(a.length(), 0.01), ShipLogos.SIZES.x, ShipLogos.SIZES.y), 0.001)}, true))
	else:
		_turn(at, a.signed_angle_to(b, at.basis.z), freely)


## Turns it out of where it was. It catches where its top points straight on or straight up.
func _turn(from: Transform3D, by: float, freely: bool) -> void:
	var straight := Vector3.FORWARD if absf(from.basis.z.y) > 0.6 else Vector3.UP
	straight = (straight - from.basis.z * straight.dot(from.basis.z)).normalized()
	var ends := straight.signed_angle_to(from.basis.y, from.basis.z) + by
	var even := snappedf(ends, PI / 12.0)
	if not freely and absf(even - ends) < deg_to_rad(CATCH_TURN):
		by += even - ends
	var side := Vector3(-1.0 if on_twin else 1.0, 1.0, 1.0)
	_change(ShipLogos.placed(_one(), from.origin * side, from.basis.z * side, from.basis.y.rotated(from.basis.z, by) * side))


func click(on: Vector2) -> void:
	var found := _logo_at(on)
	if found[0] >= 0:
		_pick("", found[0], found[1])
		return
	var hit := _hit(on)
	if hit:
		_spot = hit.at
		_beside = Vector2.INF
		# The color that was clicked is the one to change.
		var into := painter.ship.body.global_transform.affine_inverse()
		var ray := _ray(on)
		var there := painter.spots.color_at(into * ray[0], into.basis * ray[1])
		if there:
			_slot = there
	_pick(hit.slot if hit else "")


func point(on: Vector2) -> void:
	var found := _logo_at(on)
	var hit := _hit(on) if found[0] < 0 and _handle_at(on) == "" else {}
	var over: String = hit.slot if hit else ""
	var lit := _handle_at(on)
	if over != _hover or found[0] != _hover_logo or lit != _lit:
		_hover = over
		_hover_logo = found[0]
		_lit = lit
		painter.ship.mark(over if over != part else "")
		_over.queue_redraw()


# --- The controller ---

## Back: what is in hand first, then what is picked. False when there is nothing left to go back from.
func go_back() -> bool:
	if in_hand:
		in_hand = false
		painter.undo()
		logo = mini(logo, painter.choice.logos.size() - 1)
		_refresh()
		return true
	if part or logo >= 0:
		_pick("")
		return true
	return false


## The cross goes through the logos on the left.
func step(way: Vector2i) -> void:
	if Prompts.style != "keys" and way.y and cursor.x < LEFT:
		_scroll.scroll_vertical += way.y * int(TILE)


## The first button: puts down what is in hand, or clicks where the cursor is.
func press() -> void:
	if Prompts.style == "keys":
		return
	if in_hand:
		in_hand = false
		painter.keep()
		_refresh()
		return
	var on := _under(self, cursor)
	if on is Button:
		if on.has_meta("path"):
			if _add_in_sight(on.get_meta("path")):
				in_hand = true
				cursor = _to_screen(_frame().origin)
				_refresh()
		elif not on.disabled:
			on.pressed.emit()
	elif on and on.has_meta("field"):
		_take("#" + color_at((cursor - on.global_position) / on.size).to_html(false))
	elif on == null:
		var found := _logo_at(cursor)
		if found[0] < 0:
			click(cursor)
			return
		_pick("", found[0], found[1])
		painter.remember()
		in_hand = true
		_refresh()


## What of the board is under the cursor.
func _under(from: Control, on: Vector2) -> Control:
	for i in range(from.get_child_count() - 1, -1, -1):
		var one := from.get_child(i) as Control
		if one == null or not one.visible or one == _over:
			continue
		if from is ScrollContainer and not from.get_global_rect().has_point(on):
			return null
		var found := _under(one, on)
		if found:
			return found
		if one.mouse_filter == MOUSE_FILTER_STOP and one.get_global_rect().has_point(on):
			return one
	return null


func _work(delta: float) -> void:
	if Prompts.style == "keys" or painter.look.is_busy():
		return
	var pushed := LogoBoard._stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if pushed:
		cursor = (cursor + pushed * PUSH * delta).clamp(Vector2(8, 8), size - Vector2(8, 8))
	if not in_hand:
		if pushed:
			point(cursor)
		return
	var spun := LogoBoard._stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y).x
	var grown := Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_LEFT)
	work(pushed * PUSH * delta, -spun * SPIN * delta, exp(grown * GROWTH * delta) if absf(grown) > 0.05 else 1.0)


## What the sticks do with the logo in hand.
func work(pushed: Vector2, spun: float, grown: float) -> void:
	if pushed:
		var hit := _hit(cursor)
		if hit:
			_change(_put(_one(), hit, on_twin))
		else:
			cursor -= pushed
	if spun:
		_turn(_frame(), spun, true)
	if grown != 1.0:
		_change(_one().merged({"size": clampf(_one().size * grown, ShipLogos.SIZES.x, ShipLogos.SIZES.y)}, true))


# --- Drawing ---

func _draw_over() -> void:
	if _does == "tile" and _moved and logo < 0:
		_over.draw_arc(get_global_mouse_position(), 26.0, 0.0, TAU, 32, Color(1, 1, 1, 0.7), 2.0, true)
	if part and _card.visible:
		var on := _part_at()
		var from := on.clamp(_card.position, _card.position + _card.size)
		for one: Array in [[5.0, Color(0, 0, 0, 0.5), 8.0], [2.0, Color.WHITE, 5.5]]:
			_over.draw_line(from, on, one[1], one[0], true)
			_over.draw_circle(on, one[2], one[1], true, -1.0, true)
	if logo >= 0 and _faces():
		_draw_handles()
	elif _hover and _hover != part and _does == "":
		var on := get_global_mouse_position() if Prompts.style == "keys" else cursor
		var words: String = ShipPainter.NAMES[_hover]
		var font := get_theme_default_font()
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_over.draw_style_box(Garage._box(Color(GarageNotes.DARK, 0.75), 0.0), Rect2(on + Vector2(18, -40), Vector2(wide + 20, 32)))
		_over.draw_string(font, on + Vector2(28, -17), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	if Prompts.style != "keys" and not in_hand:
		for one: Array in [[6.0, Color(0, 0, 0, 0.7)], [2.5, Color.WHITE]]:
			_over.draw_circle(cursor, 11.0, one[1], false, one[0] * 0.8, true)
			for side in LogoBoard.SIDES:
				_over.draw_line(cursor + side * 15.0, cursor + side * 24.0, one[1], one[0], true)


func _draw_handles() -> void:
	var corners := _corners()
	var around := corners.duplicate()
	around.append(corners[0])
	_over.draw_polyline(around, Color(0, 0, 0, 0.6), 4.0, true)
	_over.draw_polyline(around, ORANGE if in_hand else Color.WHITE, 2.0, true)
	if Prompts.style != "keys":
		return
	var lit := _lit if _does == "" else _does
	var dial := _dial()
	_over.draw_line((corners[0] + corners[1]) / 2.0, dial, ORANGE, 3.0, true)
	_over.draw_circle(dial, 18.0 if lit == "dial" else 16.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	_over.draw_circle(dial, 16.0 if lit == "dial" else 14.0, ORANGE, true, -1.0, true)
	_over.draw_arc(dial, 7.0, -PI * 0.35, PI * 1.2, 16, Color(0.1, 0.1, 0.12), 2.5, true)
	_over.draw_colored_polygon(PackedVector2Array([dial + Vector2(0, -11), dial + Vector2(7, -7), dial + Vector2(1, -2)]), Color(0.1, 0.1, 0.12))
	for corner in corners:
		_over.draw_circle(corner, 11.5, Color(0.08, 0.08, 0.1), true, -1.0, true)
		_over.draw_circle(corner, 8.0, Color.WHITE, true, -1.0, true)


func _draw_twin(on: Button, color: Color) -> void:
	on.draw_line(Vector2(0, -15), Vector2(0, 15), Color(color, color.a * 0.5), 2.0)
	for side: float in [-1.0, 1.0]:
		on.draw_rect(Rect2(Vector2(5.0 if side > 0.0 else -19.0, -7.0), Vector2(14, 14)), color, side < 0.0, -1.0 if side < 0.0 else 2.0)


func _draw_copy(on: Button, color: Color) -> void:
	on.draw_rect(Rect2(-13, -13, 18, 18), color, false, 2.5)
	on.draw_rect(Rect2(-6, -6, 19, 19), color)


func _draw_flip(on: Button, color: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([Vector2(-4, -12), Vector2(-4, 12), Vector2(-18, 12)]), color)
	on.draw_polyline(PackedVector2Array([Vector2(5, -12), Vector2(5, 12), Vector2(19, 12), Vector2(5, -12)]), color, 2.0)


func _draw_bin(on: Button, color: Color) -> void:
	color = color * Color(1.0, 0.5, 0.45)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-10, -6), Vector2(10, -6), Vector2(8, 14), Vector2(-8, 14)]), color)
	on.draw_rect(Rect2(-13, -11, 26, 3), color)
	on.draw_rect(Rect2(-4, -14, 8, 3), color)


func _draw_undo(on: Button, color: Color) -> void:
	on.draw_arc(Vector2(1, 2), 9.5, -PI * 0.75, PI * 0.75, 20, color, 3.5)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-14, -2), Vector2(-9, -14), Vector2(0, -3)]), color)
