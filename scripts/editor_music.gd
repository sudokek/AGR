class_name EditorMusic
extends Control
## A small music player in the corner of the track editor, one thin line: back, play or pause, next,
## the song and how loud, which takes the song's place while the mouse is on the speaker. A click on
## the song opens the list of all, where those one doesn't want to hear any more are unchecked. It is
## for the mouse only, so that no key of the editor ever lands here, and everything beside it goes to
## the map.

const WIDE := 228.0
## From the edges of the window, and between the line and the list.
const AWAY := 8.0
const GAP := 4.0
const HIGH := 22.0
## The list shows this many songs at most, and the rest by the wheel.
const ROWS := 8
const ROW_HIGH := 19.0
const LIST_WIDE := 276.0
const FAINT := Color(1, 1, 1, 0.55)

var _line := PanelContainer.new()
var _name := Button.new()
var _plays := Button.new()
var _speaker := Control.new()
var _loud := HSlider.new()
var _list := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_corner(_line, AWAY, WIDE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	_line.add_child(row)
	_picture(row, Button.new(), "The song before", _draw_step.bind(-1.0), func() -> void: Music.skip(-1))
	_picture(row, _plays, "", _draw_plays, func() -> void: Music.hold(_plays_now()))
	_picture(row, Button.new(), "The next song", _draw_step.bind(1.0), func() -> void: Music.skip(1))
	_flat(_name)
	_name.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.add_theme_font_size_override("font_size", 13)
	_name.pressed.connect(func() -> void: _open(not _list.visible))
	row.add_child(_name)
	_loud.max_value = 100.0
	_loud.step = 5.0
	_loud.focus_mode = FOCUS_NONE
	_loud.visible = false
	_loud.size_flags_horizontal = SIZE_EXPAND_FILL
	_loud.size_flags_vertical = SIZE_SHRINK_CENTER
	_loud.value = Settings.of("Music")
	_loud.value_changed.connect(func(value: float) -> void: Settings.set_value("Music", int(value)))
	row.add_child(_loud)
	_speaker.custom_minimum_size = Vector2(HIGH, HIGH)
	_speaker.draw.connect(_draw_speaker)
	row.add_child(_speaker)

	_corner(_list, AWAY + HIGH + 6.0 + GAP, LIST_WIDE)
	_list.visible = false
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(_scroll)
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 0)
	_scroll.add_child(_rows)
	Music.started.connect(_show.unbind(2))
	Music.held.connect(_show)
	_show()


## Puts a box into the bottom right corner, this far up. It grows up from there.
func _corner(box: PanelContainer, up: float, wide: float) -> void:
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.09, 0.09, 0.13, 0.9)
	look.set_corner_radius_all(5)
	look.set_content_margin_all(3)
	box.add_theme_stylebox_override("panel", look)
	box.custom_minimum_size.x = wide
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	box.grow_horizontal = GROW_DIRECTION_BEGIN
	box.grow_vertical = GROW_DIRECTION_BEGIN
	box.offset_right = -AWAY
	box.offset_bottom = -up


## It only looks on here, and every click goes where it would have gone.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pulls: bool = event.button_mask & MOUSE_BUTTON_MASK_LEFT
		if _loud.visible:
			_set_loud(pulls or _over(_speaker, event.position) or _over(_loud, event.position))
		else:
			_set_loud(not pulls and _over(_speaker, event.position))
	elif event is InputEventMouseButton and event.pressed and _list.visible and not _over(_list, event.position) and not _over(_line, event.position):
		_open(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_loud(false)


static func _over(box: Control, at: Vector2) -> bool:
	return box.get_global_rect().grow_individual(0, 3, 0, 3).has_point(at)


func _set_loud(on: bool) -> void:
	if on == _loud.visible:
		return
	# Something else may have changed it since.
	if on:
		_loud.set_value_no_signal(Settings.of("Music"))
	_loud.visible = on
	_name.visible = not on


func _show() -> void:
	var song := Music.playing()
	_name.text = song[1] if song else "No music"
	_name.tooltip_text = ("By %s. Click for all songs." % song[4]) if song and song[4] else "Click for all songs."
	_plays.tooltip_text = "Pause. It stays off until you press play." if _plays_now() else "Play"
	_plays.queue_redraw()
	if _list.visible:
		_mark()


static func _plays_now() -> bool:
	return not Music.is_held() and not Music.playing().is_empty()


func _open(on: bool) -> void:
	_list.visible = on
	if on:
		_fill()


func _fill() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var songs := Music.songs()
	_scroll.custom_minimum_size.y = mini(songs.size(), ROWS) * ROW_HIGH
	for song: Array in songs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		_rows.add_child(row)
		var tick := Button.new()
		_flat(tick)
		tick.toggle_mode = true
		tick.button_pressed = Music.wants(song)
		tick.custom_minimum_size = Vector2(ROW_HIGH, ROW_HIGH)
		tick.tooltip_text = "Unchecked: never comes up by itself here. A click on its name still plays it."
		tick.draw.connect(_draw_tick.bind(tick))
		tick.toggled.connect(_on_ticked.bind(song))
		row.add_child(tick)
		var title := Button.new()
		_flat(title)
		title.text = song[1]
		title.alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		title.add_theme_font_size_override("font_size", 12)
		title.pressed.connect(_pick.bind(song))
		row.add_child(title)
		var by := Label.new()
		by.text = song[4]
		by.add_theme_font_size_override("font_size", 10)
		by.add_theme_color_override("font_color", FAINT)
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		by.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		by.mouse_filter = MOUSE_FILTER_IGNORE
		title.add_child(by)
		by.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		by.offset_right = -5.0
	_mark()
	# As high as its songs, not as it was the last time.
	_list.reset_size()
	# It has to be laid out before it can be scrolled to the song that plays.
	var at := songs.find(Music.playing())
	_list.modulate.a = 0.0
	await get_tree().process_frame
	_scroll.scroll_vertical = int((at - ROWS / 2 + 1) * ROW_HIGH)
	_list.modulate.a = 1.0


## The song that plays stands out, and those that are left out are gray.
func _mark() -> void:
	var songs := Music.songs()
	for i in mini(songs.size(), _rows.get_child_count()):
		var song: Array = songs[i]
		var color := PieceTile.GOLD if song == Music.playing() else Color.WHITE
		color.a = 1.0 if Music.wants(song) else 0.35
		var title: Button = _rows.get_child(i).get_child(1)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			title.add_theme_color_override(state, color)
		title.get_child(0).modulate.a = color.a


func _on_ticked(yes: bool, song: Array) -> void:
	Music.want(song, yes)
	_mark()


func _pick(song: Array) -> void:
	_open(false)
	Music.pick(song)


## A button that is only its words until the mouse is on it.
static func _flat(button: Button) -> void:
	button.focus_mode = FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, {"normal": 0.0, "hover": 0.12, "pressed": 0.2}[state])
		box.set_corner_radius_all(4)
		box.content_margin_left = 5
		box.content_margin_right = 5
		button.add_theme_stylebox_override(state, box)


static func _picture(row: Control, button: Button, tip: String, picture: Callable, action: Callable) -> void:
	_flat(button)
	button.custom_minimum_size = Vector2(HIGH, HIGH)
	button.tooltip_text = tip
	button.draw.connect(picture.bind(button))
	button.pressed.connect(action)
	row.add_child(button)


## Bound arguments come from the back: the button, then the way.
static func _draw_step(button: Button, way: float) -> void:
	var at := button.size / 2.0
	button.draw_colored_polygon(PackedVector2Array([at + Vector2(-4 * way, -5), at + Vector2(3.5 * way, 0), at + Vector2(-4 * way, 5)]), Color.WHITE)
	button.draw_rect(Rect2(at + Vector2(4.5 * way - 1.0, -5), Vector2(2, 10)), Color.WHITE)


static func _draw_plays(button: Button) -> void:
	var at := button.size / 2.0
	if not _plays_now():
		button.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -6), at + Vector2(6, 0), at + Vector2(-4, 6)]), PieceTile.GOLD)
	else:
		for x: float in [-4.5, 1.5]:
			button.draw_rect(Rect2(at + Vector2(x, -5), Vector2(3, 10)), Color.WHITE)


func _draw_speaker() -> void:
	var at := _speaker.size / 2.0 + Vector2(-1, 0)
	_speaker.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -2), at + Vector2(-3, -2), at + Vector2(1, -5), at + Vector2(1, 5), at + Vector2(-3, 2), at + Vector2(-6, 2)]), FAINT)
	for far: float in [4.0, 7.0]:
		_speaker.draw_arc(at, far, -0.8, 0.8, 8, FAINT, 1.2, true)


static func _draw_tick(tick: Button) -> void:
	var box := Rect2(tick.size / 2.0 - Vector2(5, 5), Vector2(10, 10))
	tick.draw_rect(box, Color(1, 1, 1, 0.75 if tick.button_pressed else 0.5), false, 1.5)
	if tick.button_pressed:
		tick.draw_polyline(PackedVector2Array([box.position + Vector2(2, 5), box.position + Vector2(4.5, 7.5), box.position + Vector2(8.5, 2.5)]), PieceTile.GOLD, 1.6, true)
