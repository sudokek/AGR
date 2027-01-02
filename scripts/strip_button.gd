class_name StripButton
extends Button
## A button of the menus: a dark strip with its word in the letters of the game's name, which comes out
## and turns amber once it is picked. The mouse picks what it is moved over, so that there is only ever
## one.

## How quickly it comes out and goes back.
const QUICK := 16.0
const LARGE := 28

## With more on it than a word: it only gets brighter, and what is written on it is in plain letters.
var calm := false:
	set(is_calm):
		calm = is_calm
		_box.is_calm = is_calm
		_write()
## Whether there is room beside it to come out, as there always is in a list.
var roomy := false
## At the edge of the screen there is none, so it only turns amber.
var stays := false:
	set(has_none):
		stays = has_none
		_room()
var _box := StripBox.new()
var _is_dark := false


func _init() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, _box)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_box.content_margin_left = 30.0
	_box.content_margin_right = 22.0
	_write()
	resized.connect(_fit)
	gui_input.connect(MenuKit.pick_by_mouse.bind(self))
	for changed: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited, button_down, button_up, toggled, visibility_changed]:
		changed.connect(_look.unbind(1) if changed == toggled else _look)
	set_process(false)


func _ready() -> void:
	_room()
	_look()


func _room() -> void:
	_box.is_alone = not stays and (roomy or get_parent() is VBoxContainer)


## For a page that opens: it comes out from the left after so many seconds.
func come(after: float) -> void:
	_box.grown = 0.0
	self_modulate.a = 0.0
	var comes := create_tween().set_parallel()
	comes.tween_method(func(share: float) -> void:
		_box.grown = share
		queue_redraw(), 0.0, 1.0, MenuLook.COMES).set_delay(after).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	comes.tween_property(self, "self_modulate:a", 1.0, MenuLook.COMES * 0.7).set_delay(after)


## For a small one in a row: plain letters in the middle of it.
func tighten() -> void:
	calm = true
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.content_margin_left = 16.0
	_box.content_margin_right = 10.0


## Turned on without anybody being told, for one of several of which one is on.
func put_on(is_on: bool) -> void:
	set_pressed_no_signal(is_on)
	_look()


func _is_picked() -> bool:
	return has_focus() or toggle_mode and button_pressed


func _look() -> void:
	_box.is_lit = is_hovered() and not disabled
	_box.is_down = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] and not toggle_mode
	queue_redraw()
	set_process(true)


func _process(delta: float) -> void:
	var to := 1.0 if _is_picked() else 0.0
	_box.out = lerpf(_box.out, to, 1.0 - exp(-QUICK * delta))
	if absf(_box.out - to) < 0.01 or not is_visible_in_tree():
		_box.out = to
		set_process(false)
	if (_box.out > 0.4) != _is_dark:
		_is_dark = not _is_dark
		_write()
	queue_redraw()


## In which letters, and in which color.
func _write() -> void:
	if calm:
		remove_theme_font_override("font")
	else:
		add_theme_font_override("font", MenuLook.LETTERS)
	var color := MenuLook.INK if _is_dark and not calm else Color.WHITE
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, color)
	add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	_fit()


func _fit() -> void:
	var large := clampi(roundi(size.y * 0.58), 15, LARGE) if not calm else clampi(roundi(size.y * 0.48), 13, 18)
	if get_theme_font_size("font_size") != large:
		add_theme_font_size_override("font_size", large)
