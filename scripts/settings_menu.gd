class_name SettingsMenu
extends Control
## The Settings screen, drawn from Settings.PAGES. It is a screen of its own from the
## main menu, and lies over a paused race.

## Only during a race: the player is done here.
signal closed

const MENU_SCENE := "res://scenes/menu.tscn"
## Race keeps the best laps here.
const TIMES_PATH := "user://best_laps.cfg"
const WIDE := 830.0
## A line of the list, one with pictures of keys, the game's name, and what stays free over
## and under all of it.
const HIGH := 31.0
## What a line may grow to where there are only a few of them, with the room between two.
const ROOMY := 45.0
const APART := 2
const KEY_HIGH := 38.0
const SPARE := 20.0
const SPARE_TALL := 90.0
const SPARE_IN_RACE := 80.0
## On a screen with this much height everything over the list is larger.
const TALL := 980.0
const TITLE_SMALL := 54
const NAME_SMALL := 44.0

var page := "Display"
var in_race := false
## The game's name over the title. A paused race has none.
var _name: GameName
var _title := Hud._label(MenuLook.TITLE, HORIZONTAL_ALIGNMENT_LEFT)
var _all := VBoxContainer.new()
var _side := MarginContainer.new()
var _fold := MenuFold.new()
var _tabs := {}
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _rows := {}
var _binds := {}
static var _middles := {}
var _first: Control
## The buttons under a page.
var _last: HBoxContainer
## The limit for replays as it was when the settings opened.
var _space: Variant = Settings.of("replay_space")
## The control waiting for a new key or button: [action, for keyboard].
var _catching := []


func _ready() -> void:
	add_child(_fold)
	add_child(_side)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_all.add_theme_constant_override("separation", 6)
	_all.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_side.add_child(_all)
	var title := _title
	title.text = "SETTINGS"
	_all.add_child(title)
	if in_race:
		MenuLook.title(title)
	else:
		_name = GameName.beside(title)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	_all.add_child(tabs)
	for name: String in Settings.PAGES:
		var tab := MenuKit.button(tabs, name, open.bind(name))
		tab.custom_minimum_size = Vector2(110, 36.0)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		_tabs[name] = tab
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_all.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", APART)
	_scroll.add_child(_list)
	var hints := ButtonHints.new()
	hints.hints = [["change", "Change"], ["tabs", "Switch page"], ["back", "Back"]]
	_all.add_child(hints)
	get_viewport().size_changed.connect(_fit)
	# The hints only know their size once their pictures are in.
	hints.minimum_size_changed.connect(_fit)
	_fit()
	Settings.changed.connect(_refresh.unbind(1))
	Prompts.device_changed.connect(_refresh)
	open(page)


## The list gets what the title, tabs and hints leave, however big the menus are set.
func _fit() -> void:
	var is_tall := get_viewport_rect().size.y >= TALL
	_title.add_theme_font_size_override("font_size", MenuLook.TITLE if is_tall else TITLE_SMALL)
	if _name:
		_name.make(GameName.ASIDE if is_tall else NAME_SMALL, GameName.ASIDE_OVER if is_tall else 6.0)
	_all.add_theme_constant_override("separation", 12 if is_tall else 6)
	var others := _all.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var spare := SPARE_TALL if is_tall else SPARE_IN_RACE if in_race else SPARE
	var room := clampf(get_viewport_rect().size.y - spare - others, 200.0, 800.0)
	# The lines share it out between them, as long as they get neither too thin nor too thick.
	var high := clampf(floorf(room / maxf(_list.get_child_count(), 1.0)) - APART, HIGH, ROOMY)
	for id: String in _rows:
		_rows[id].make(high)
	if _last:
		for button: Button in _last.get_children():
			button.custom_minimum_size.y = high
	_scroll.custom_minimum_size = Vector2(WIDE, room)
	var aside := minf(MenuLook.ASIDE, (size.x - WIDE) * 0.5)
	_side.add_theme_constant_override("margin_left", roundi(aside))
	_fold.go_to(aside + WIDE)


func open(name: String) -> void:
	page = name
	for tab: String in _tabs:
		_tabs[tab].put_on(tab == name)
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_rows.clear()
	_binds.clear()
	_first = null
	for option: Array in Settings.PAGES[name]:
		if option[0] == "monitor" and DisplayServer.get_screen_count() < 2:
			continue
		var row := PickRow.new(option[1], 300.0, true)
		row.stepped.connect(func(by: int) -> void: Settings.step(option[0], by))
		if option[3] is Dictionary:
			row.slid.connect(_on_slid.bind(option[0]))
		_list.add_child(row)
		_rows[option[0]] = row
		if _first == null:
			_first = row.value
	if name == "Controls":
		_add_binds()
	_last = HBoxContainer.new()
	var last := _last
	last.add_theme_constant_override("separation", 2)
	_list.add_child(last)
	if name == "Game":
		MenuKit.button(last, "Clear best times", _ask_clear)
	MenuKit.button(last, "Reset this page", Settings.reset_page.bind(name))
	MenuKit.button(last, "Back", leave)
	for button: Button in last.get_children():
		button.custom_minimum_size = Vector2(0, HIGH)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.scroll_vertical = 0
	_fit()
	_refresh()
	_first.grab_focus()
	MenuLook.come_in(_list)


## Goes along while it is dragged. The size of the menu only changes once it is let go,
## or the slider would move away from under the mouse.
func _on_slid(share: float, done: bool, id: String) -> void:
	var to: int = Settings.value_at(id, share)
	if id == "ui_size" and not done:
		_rows[id].slide(share)
		_rows[id].value.text = "%d%%" % to
	elif to != Settings.of(id):
		Settings.set_value(id, to)
	else:
		_refresh()


func _add_binds() -> void:
	var head := HBoxContainer.new()
	for text in ["", "Keyboard", "Controller"]:
		var label := Hud._label(18, HORIZONTAL_ALIGNMENT_CENTER)
		label.text = text
		label.custom_minimum_size.x = 210
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(label)
	_list.add_child(head)
	for action: String in Settings.ACTIONS:
		var row := HBoxContainer.new()
		var label := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = Settings.ACTIONS[action]
		label.custom_minimum_size.x = 210
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_constant_override("outline_size", 0)
		var beside := StyleBoxEmpty.new()
		beside.content_margin_left = 30.0
		label.add_theme_stylebox_override("normal", beside)
		row.draw.connect(func() -> void: MenuLook.strip(row.get_canvas_item(), Rect2(Vector2.ZERO, Vector2(label.size.x, row.size.y)), MenuLook.STRIP, MenuLook.DULL, Color.TRANSPARENT))
		row.add_child(label)
		for keys in [true, false]:
			var button := MenuKit.button(row, "", _catch.bind(action, keys))
			button.calm = true
			button.custom_minimum_size = Vector2(210, KEY_HIGH)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.draw.connect(_draw_key.bind(button))
			_binds[[action, keys]] = button
		_list.add_child(row)


func _refresh() -> void:
	for id: String in _rows:
		_rows[id].value.text = Settings.text(id)
		if Settings.place_of(id) >= 0.0:
			_rows[id].slide(Settings.place_of(id))
	for bind: Array in _binds:
		var button: Button = _binds[bind]
		button.remove_meta("key")
		button.queue_redraw()
		if bind == _catching:
			button.text = "Press a key..." if bind[1] else "Press a button..."
			continue
		var used := Settings.device_codes(bind[0], bind[1])
		button.text = "Both strafes" if bind[0] == "drift" else "None"
		if used.is_empty():
			continue
		var shown = Prompts.picture(used[0])
		button.text = "" if shown is Texture2D else shown
		if shown is Texture2D:
			button.set_meta("key", [shown, Prompts.push_name(used[0])])


## The pictures stand in one line down the middle, whatever is beside them.
func _draw_key(button: Button) -> void:
	if not button.has_meta("key"):
		return
	var key: Array = button.get_meta("key")
	var shown: Texture2D = key[0]
	var high := button.size.y
	var wide := high * shown.get_width() / shown.get_height()
	button.draw_texture_rect(shown, Rect2(button.size.x * 0.5 - wide * _middle(shown), 0.0, wide, high), false)
	var font := button.get_theme_font("font")
	var big := button.get_theme_font_size("font_size")
	button.draw_string(font, Vector2((button.size.x + wide) * 0.5 + 6.0, (high + font.get_ascent(big) - font.get_descent(big)) * 0.5), key[1], HORIZONTAL_ALIGNMENT_LEFT, -1, big, button.get_theme_color("font_color"))


## Where the middle of what is written on a key is, from 0 on its left to 1. On the pictures of
## L2 and R2 it isn't in the middle.
static func _middle(shown: Texture2D) -> float:
	if not _middles.has(shown):
		var image := shown.get_image()
		if image.is_compressed():
			image.decompress()
		var from := image.get_width()
		var to := -1
		for x in image.get_width():
			for y in image.get_height():
				var color := image.get_pixel(x, y)
				if color.a > 0.5 and color.v > 0.6:
					from = mini(from, x)
					to = maxi(to, x)
		_middles[shown] = 0.5 if to < 0 else (from + to + 1) * 0.5 / image.get_width()
	return _middles[shown]


func _catch(action: String, keys: bool) -> void:
	_catching = [action, keys]
	_refresh()


func _input(event: InputEvent) -> void:
	if _catching.is_empty():
		MenuKit.rescue(event, self, _first)
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	var firm: bool = absf(event.axis_value) > 0.6 if event is InputEventJoypadMotion else event.is_pressed() and not event.is_echo()
	if not firm:
		return
	var bind := _catching
	# Esc or a click leaves it as it was, and so does the other device's button.
	var code := Settings.code_of(event)
	if (event is InputEventKey and event.physical_keycode == KEY_ESCAPE) or event is InputEventMouseButton or (event is InputEventKey) != bind[1]:
		_catching = []
		_refresh()
		return
	_catching = []
	Settings.rebind(bind[0], code)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Handled here, or the pause menu behind would see the same press.
		get_viewport().set_input_as_handled()
		leave()
		return
	var by := 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.physical_keycode == KEY_E) - int(event.physical_keycode == KEY_Q)
	if by:
		var names := Settings.PAGES.keys()
		open(names[posmod(names.find(page) + by, names.size())])


func _ask_clear() -> void:
	AskBox.ask(self, "Clear every best time?", [["Clear them", _clear_times], ["Keep them", func() -> void: pass]])


func leave() -> void:
	Replays.ask_to_fit(self, _space, _go_back)


func _go_back() -> void:
	if in_race:
		closed.emit()
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _clear_times() -> void:
	if FileAccess.file_exists(TIMES_PATH):
		DirAccess.remove_absolute(TIMES_PATH)
	Settings.changed.emit("times")
