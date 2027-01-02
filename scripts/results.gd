class_name Results
extends CanvasLayer
## Shown once the player has finished: everybody's place and time, filling in while
## the rest come home. After three laps against the clock it has the time of each lap.

signal restart_pressed
signal leave_pressed

const ROWS := 16
## How big the faces in the table are.
const FACE := 30
const MEDAL_FACE := 64
const YOU := Color(1.0, 0.85, 0.3)
## Behind the first three, like their medals.
const FIRST: Array[Color] = [Color(0.478, 0.353, 0.11), Color(0.349, 0.38, 0.486), Color(0.42, 0.247, 0.133)]
const EVERY_OTHER := Color(1, 1, 1, 0.045)
const OUT := Color(1.0, 1.0, 1.0, 0.45)
## How clear a racing number is next to its name.
const SOFT := 0.6

## Nobody, in a time trial.
var racers: Racers
var _center := MarginContainer.new()
var _list := VBoxContainer.new()
var _fold := MenuFold.new()
var _title := BigTitle.new()
## Which row is the player's, or -1.
var _mine := -1
var _table := GridContainer.new()
var _cells: Array[Label] = []
var _faces: Array[TextureRect] = []
## The laps of a time trial, as names and times.
var _laps := GridContainer.new()
## The medal it brought, and whose time that was.
var _medal := HBoxContainer.new()
var _note := Hud._label(24, HORIZONTAL_ALIGNMENT_LEFT)
var _again: Button
var _wait := 0.0
## Seconds until the buttons can be pressed.
var _deaf := 0.0


func _ready() -> void:
	# Against the clock, everything else stands still behind it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.4)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fold)
	_fold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_list.add_theme_constant_override("separation", 14)
	_center.add_child(_list)
	_center.resized.connect(_fit)
	_list.minimum_size_changed.connect(_fit)
	_list.add_child(_title)
	# Place, racing number, face, name and time, twice across.
	_table.columns = 10
	_table.add_theme_constant_override("h_separation", 14)
	_table.add_theme_constant_override("v_separation", 1)
	_table.draw.connect(_draw_rows)
	_table.sort_children.connect(_table.queue_redraw)
	_list.add_child(_table)
	for i in ROWS * 8:
		if i % 4 == 2:
			_faces.append(Portraits.frame(FACE))
			_table.add_child(_faces[-1])
		var cell := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT if i % 4 == 2 else HORIZONTAL_ALIGNMENT_RIGHT)
		cell.add_theme_constant_override("outline_size", 0)
		# The places of the right half stay clear of the times of the left one.
		cell.custom_minimum_size.x = [84 if i % 8 == 4 else 44, 28, 190, 130][i % 4]
		_table.add_child(cell)
		_cells.append(cell)
	_table.visible = racers != null
	_laps.visible = racers == null
	_laps.columns = 3
	_laps.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_laps.add_theme_constant_override("h_separation", 40)
	_laps.draw.connect(_draw_laps)
	_laps.sort_children.connect(_laps.queue_redraw)
	_list.add_child(_laps)
	_medal.add_theme_constant_override("separation", 14)
	_medal.visible = false
	_list.add_child(_medal)
	_list.add_child(_note)
	_note.visible = false
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 165)
	buttons.child_entered_tree.connect(func(button: Node) -> void:
		button.roomy = true
		button.custom_minimum_size.x = 400.0)
	_list.add_child(buttons)
	# A race of the career is settled once.
	if Career.racing():
		_again = MenuKit.button(buttons, "Continue", leave_pressed.emit)
		return
	_again = MenuKit.button(buttons, "Back to the lobby" if Net.racing else "Race again", restart_pressed.emit)
	MenuKit.button(buttons, "Leave the server" if Net.racing else "Leave race", leave_pressed.emit)


## Smaller when the menus are set so big that it wouldn't fit on the screen.
func _fit() -> void:
	var whole := get_viewport().get_visible_rect().size
	var needs := _list.get_combined_minimum_size()
	# Where there is too much it starts at the top and goes past the bottom.
	var small := minf(minf((whole.y - 12.0) / maxf(needs.y, 1.0), (whole.x - 24.0) / maxf(needs.x, 1.0)), 1.0)
	var aside := minf(MenuLook.ASIDE, (whole.x - needs.x * small) * 0.5)
	_center.scale = Vector2.ONE * small
	_center.add_theme_constant_override("margin_left", roundi(aside / small))
	_fold.go_to(aside + needs.x * small)


## Opens with the place coming down and the rest after it.
func _come() -> void:
	_title.land()
	for part: Control in [_table, _laps]:
		part.modulate.a = 0.0
		create_tween().tween_property(part, "modulate:a", 1.0, 0.2).set_delay(0.12)
	MenuLook.come_in(_list)


## The strips behind the rows, one for every place.
func _draw_rows() -> void:
	var on := _table.get_canvas_item()
	for i in racers.order.size():
		var first := (i % ROWS) * 8 + (i / ROWS) * 4
		var from := _cells[first]
		var to := _cells[first + 3]
		if not from.is_visible_in_tree():
			continue
		# The numbers stand on the right of their cells, which are wider in the right half.
		var left := from.get_rect().end.x - 48.0
		var row := Rect2(left, _faces[first / 4].position.y, to.get_rect().end.x + 14.0 - left, _faces[first / 4].size.y)
		if i == _mine:
			MenuLook.plate(on, row, MenuLook.AMBER[1], 3.0)
		elif i < 3 and racers.times.has(racers.order[i]):
			MenuLook.plate(on, row, FIRST[i], 3.0)
		elif i % 2:
			MenuLook.face(on, MenuLook.leaning(row), EVERY_OTHER)


func _draw_laps() -> void:
	for i in _laps.get_child_count() / 3:
		var name_there: Control = _laps.get_child(i * 3)
		MenuLook.strip(_laps.get_canvas_item(), Rect2(0.0, name_there.position.y, _laps.size.x, name_there.size.y), MenuLook.STRIP, MenuLook.DULL, Color.TRANSPARENT)


## `deaf` is how many seconds it takes until the buttons can be pressed, for whoever still had a
## finger on one while driving.
func open(deaf := 0.0) -> void:
	visible = true
	_deaf = deaf
	if Career.racing() and racers.order.size() < ROWS:
		# There are two in a duel, which don't need the room of 32.
		for i in _table.get_child_count():
			_table.get_child(i).visible = i / 10 < racers.order.size() and i % 10 < 5
		_table.columns = 5
		_table.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_title.say(title_of(racers))
	_fill()
	if deaf <= 0.0:
		_again.grab_focus()
	_come()


## The end of a time trial: what to call it, and how long each lap took.
func open_laps(title: String, splits: Array[float]) -> void:
	visible = true
	_title.say(title)
	for old in _laps.get_children():
		old.free()
	for i in splits.size():
		for text: String in ["LAP %d" % (i + 1), Hud.format_time(splits[i])]:
			var cell := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
			cell.text = text
			var beside := StyleBoxEmpty.new()
			beside.content_margin_left = 36.0 if text.begins_with("LAP") else 0.0
			cell.add_theme_stylebox_override("normal", beside)
			_laps.add_child(cell)
		# Against the lap before.
		var change := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
		_laps.add_child(change)
		Hud.show_change(change, splits[i] - splits[i - 1] if i else 0.0)
		if i == 0:
			change.text = ""
		change.custom_minimum_size.x = 110.0
	get_tree().paused = true
	_again.grab_focus()
	_come()


## A medal that was won, as Medals.won says it, with the face of the racer who had that time.
## Empty for none.
func show_medal(won: Dictionary) -> void:
	_medal.visible = not won.is_empty()
	for old in _medal.get_children():
		old.free()
	if won.is_empty():
		return
	var mark := Medals.mark(won.medal, 34.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_medal.add_child(mark)
	var title := Hud._label(30, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = Medals.title(won)
	title.modulate = Medals.COLORS[won.medal]
	_medal.add_child(title)
	var face := Portraits.frame(MEDAL_FACE)
	face.texture = Portraits.of(won.racer)
	_medal.add_child(face)
	var beaten := Hud._label(24, HORIZONTAL_ALIGNMENT_LEFT)
	beaten.text = Medals.beaten(won)
	_medal.add_child(beaten)


## A line under the laps.
func note(text: String) -> void:
	_note.text = text
	_note.visible = text != ""


func close() -> void:
	visible = false
	if racers == null:
		get_tree().paused = false


func _process(delta: float) -> void:
	if visible and _deaf > 0.0:
		_deaf -= delta
		if _deaf <= 0.0:
			_again.grab_focus()
	_wait -= delta
	if visible and racers and _wait <= 0.0:
		_wait = 0.25
		_fill()


func _fill() -> void:
	var mine := racers.own()
	_mine = racers.order.find(mine)
	_table.queue_redraw()
	for i in racers.order.size():
		var ship := racers.order[i]
		var first := (i % ROWS) * 8 + (i / ROWS) * 4
		var time := "DSQ" if _is_late(ship) else "OUT" if racers.outs.has(ship) else "racing" if not racers.times.has(ship) else Hud.format_time(racers.times[ship])
		# Nobody wins with a wreck.
		var texts := ["–" if racers.outs.has(ship) else str(i + 1), ShipBuild.plate(racers.numbers.get(ship, 0)), racers.name_of(ship), time]
		var face := _faces[first / 4]
		face.texture = racers.portrait_of(ship)
		face.modulate = Color.WHITE if racers.times.has(ship) or ship == mine else OUT
		for k in 4:
			_cells[first + k].text = texts[k]
			_cells[first + k].modulate = MenuLook.INK if ship == mine else Color.WHITE if racers.times.has(ship) else OUT
			if k == 1:
				_cells[first + k].modulate.a *= SOFT


## How it went for the player, in large.
static func title_of(all: Racers) -> String:
	var mine := all.own()
	return "OUT OF TIME" if all is OnlineRacers and all.late.has(mine) else "WRECKED" if all.outs.has(mine) else "YOU WIN!" if mine.place == 1 else "%s PLACE" % Hud.nth(mine.place).to_upper()


## Whether the race was over before it was home. Only online, see OnlineRacers.
func _is_late(ship: Ship) -> bool:
	return racers is OnlineRacers and racers.late.has(ship)


func _input(event: InputEvent) -> void:
	if visible and _deaf <= 0.0:
		MenuKit.rescue(event, self, _again)
