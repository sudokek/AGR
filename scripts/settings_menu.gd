class_name SettingsMenu
extends Control
## The Settings screen, drawn from Settings.PAGES. It is a screen of its own from the
## main menu, and lies over a paused race.

## Only during a race: the player is done here.
signal closed

const MENU_SCENE := "res://scenes/menu.tscn"
## Race keeps the best laps here.
const TIMES_PATH := "user://best_laps.cfg"

var page := "Display"
var in_race := false
## The game's name over the title. A paused race has none.
var _name: GameName
var _tabs := {}
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _rows := {}
var _binds := {}
var _first: Control
## The control waiting for a new key or button: [action, for keyboard].
var _catching := []


func _ready() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 14)
	center.add_child(all)
	var title := Hud._label(48, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "SETTINGS"
	all.add_child(title)
	if not in_race:
		_name = GameName.over(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	all.add_child(tabs)
	for name: String in Settings.PAGES:
		var tab := MenuKit.button(tabs, name, open.bind(name))
		tab.custom_minimum_size = Vector2(130, 44)
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		_tabs[name] = tab
	get_viewport().size_changed.connect(_fit)
	_fit()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var hints := ButtonHints.new()
	hints.hints = [["change", "Change"], ["tabs", "Switch page"], ["back", "Back"]]
	all.add_child(hints)
	Settings.changed.connect(_refresh.unbind(1))
	Prompts.device_changed.connect(_refresh)
	open(page)


## Leaves room for the title and tabs, however big the menus are set.
func _fit() -> void:
	var over := _name.get_combined_minimum_size().y if _name else 0.0
	_scroll.custom_minimum_size = Vector2(840, clampf(get_viewport_rect().size.y - 250.0 - over, 200.0, 800.0))


func open(name: String) -> void:
	page = name
	for tab: String in _tabs:
		_tabs[tab].set_pressed_no_signal(tab == name)
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_rows.clear()
	_binds.clear()
	_first = null
	for option: Array in Settings.PAGES[name]:
		if option[0] == "monitor" and DisplayServer.get_screen_count() < 2:
			continue
		var row := PickRow.new(option[1])
		row.stepped.connect(func(by: int) -> void: Settings.step(option[0], by))
		if option[3] is Dictionary:
			row.slid.connect(_on_slid.bind(option[0]))
		_list.add_child(row)
		_rows[option[0]] = row
		if _first == null:
			_first = row.value
	if name == "Controls":
		_add_binds()
	if name == "Game":
		MenuKit.button(_list, "Clear best times", _ask_clear)
	MenuKit.button(_list, "Reset this page", Settings.reset_page.bind(name))
	MenuKit.button(_list, "Back", leave)
	_scroll.scroll_vertical = 0
	_refresh()
	_first.grab_focus()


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
		var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = Settings.ACTIONS[action]
		label.custom_minimum_size.x = 210
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		for keys in [true, false]:
			var button := MenuKit.button(row, "", _catch.bind(action, keys))
			button.custom_minimum_size = Vector2(210, 48)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_binds[[action, keys]] = button
		_list.add_child(row)


func _refresh() -> void:
	for id: String in _rows:
		_rows[id].value.text = Settings.text(id)
		if Settings.place_of(id) >= 0.0:
			_rows[id].slide(Settings.place_of(id))
	for bind: Array in _binds:
		var button: Button = _binds[bind]
		button.icon = null
		if bind == _catching:
			button.text = "Press a key..." if bind[1] else "Press a button..."
			continue
		var used := Settings.device_codes(bind[0], bind[1])
		button.text = "Both strafes" if bind[0] == "drift" else "None"
		if used.is_empty():
			continue
		var shown = Prompts.picture(used[0])
		button.icon = shown if shown is Texture2D else null
		button.text = Prompts.push_name(used[0]) if shown is Texture2D else shown
		# With a word next to it, the icon moves aside.
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if button.icon and button.text else HORIZONTAL_ALIGNMENT_CENTER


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
	if in_race:
		closed.emit()
	else:
		get_tree().change_scene_to_file(MENU_SCENE)


func _clear_times() -> void:
	if FileAccess.file_exists(TIMES_PATH):
		DirAccess.remove_absolute(TIMES_PATH)
	Settings.changed.emit("times")
