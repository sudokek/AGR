extends Node3D
## The career between races: the player's ship on show, with the next race, repairs, the
## shop, upgrades, the cups and the standings around it. Career keeps all of it.

const MENU_SCENE := "res://scenes/menu.tscn"
const RACE_SCENE := "res://scenes/race.tscn"
const PARTS := {"body": "Body", "nose": "Nose", "cockpit": "Cockpit", "engine": "Engines", "mount": "Engine position", "wings": "Wings"}
const COLORS := {"main": "Main color", "accent": "Accent color", "flame": "Flame color"}
const TURN_SPEED := 0.35
const BY_STICK := Vector2(2.6, 1.6)
const EDGE := 60
## How wide the list on the left and the messages on the right are, how far they stay from
## each other, the least that is free over and under them, and the room around the list for
## the frame of what is highlighted.
const WIDE := 560
const POST_WIDE := 400
const APART := 40
const FREE := 14
const FRAME := 3
const GOOD := Color(0.45, 1.0, 0.6)
const BAD := Color(1.0, 0.45, 0.35)
const SOFT := Color(1.0, 1.0, 1.0, 0.65)
## How many rows the standings have on each side, for the 32 and the player.
const ROWS := 17
## What the rest of that page takes up.
const AROUND_ROWS := 352
## Between its two halves.
const HALVES_APART := 56

var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_LEFT)
var _money := Hud._label(26, HORIZONTAL_ALIGNMENT_LEFT)
var _left := VBoxContainer.new()
var _list := VBoxContainer.new()
## The list goes up and down in this when there is more than fits.
var _scroll := ScrollContainer.new()
var _card := VBoxContainer.new()
## What drivers have to say, in the corner under the card.
var _post := VBoxContainer.new()
var _first: Control
var _back := Callable()
## The ship as it would be with the parts looked at in the shop.
var _trial := {}
var _rows := {}
var _part := "body"
## About what is highlighted, under the list.
var _about := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
var _buy: Button
var _yaw := 0.6
var _hints := ButtonHints.new()

@onready var stand: Node3D = $Stand


func _ready() -> void:
	Career.leave_race()
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("menu")
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	_left.add_theme_constant_override("separation", 10)
	$Ui.add_child(_left)
	_left.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_left.offset_left = EDGE - FRAME
	_left.offset_right = EDGE + WIDE + FRAME
	_left.grow_vertical = Control.GROW_DIRECTION_BOTH
	_left.add_child(_title)
	_left.add_child(_money)
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var frame := MarginContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, FRAME)
	frame.add_child(_list)
	_scroll.add_child(frame)
	_left.add_child(_scroll)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left.add_child(_about)
	_hints.hints = [["select", "Select"], ["back", "Back"]]
	_left.add_child(_hints)
	_card.add_theme_constant_override("separation", 0)
	$Ui.add_child(_card)
	# In the corner the ship never reaches.
	_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_card.offset_right = -EDGE
	_card.offset_left = -EDGE - 230
	_card.offset_top = 24
	_post.add_theme_constant_override("separation", 10)
	$Ui.add_child(_post)
	_post.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_post.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_post.offset_right = -EDGE
	_post.offset_bottom = -36
	_post.offset_top = -36
	get_viewport().size_changed.connect(_fit)
	for part: Control in [_list, _about, _hints, _card, _post]:
		part.minimum_size_changed.connect(_fit)
	if Career.open():
		if Career.now.ended:
			show_champion()
		else:
			show_garage()
	else:
		show_start()


# --- Pages ---

func show_start() -> void:
	_clear("CAREER", _to_menu)
	_money.visible = false
	_say("You start as a nobody with %s credits and no ship. Build one, learn to race it in three small races, then pay your way into the cups." % Career.count(Career.START_MONEY))
	_add("Start a career", func() -> void:
		Career.begin()
		show_garage())
	_add("Back", _to_menu)
	_show_ship(Career._fresh().ship)
	_finish()


## The first screen of the career, with everything else around it.
func show_garage() -> void:
	if not Career.now.built:
		show_shop()
		return
	_clear("SEASON %d" % Career.now.season, _to_menu)
	if Career.news:
		_say(Career.news, GOOD)
	_add_race()
	_add_duel()
	var price := Career.repair_price()
	if price > 0:
		_say("Your ship is %s: it starts the next race with %d%% energy." % ["wrecked" if Career.now.wrecked else "damaged", roundi(Career.energy() * 100.0)], BAD)
		if Career.now.money >= price or not Career.now.wrecked and Career.now.money > 0:
			_add("Repair it for %s" % Career.count(price) if Career.now.money >= price else "Repair part of it for %s" % Career.count(Career.now.money), func() -> void:
				Career.repair()
				show_garage())
		if Career.now.money < price:
			_add("Repair it now, pay %s later" % Career.count(price), func() -> void:
				Career.repair_later()
				show_garage())
	_add("Shop", show_shop)
	_add("Upgrades", show_upgrades)
	_add("Hangar", show_hangar)
	_add("Cups", show_cups)
	_add("Small races, no entry fee", show_small)
	_add("Standings", show_standings)
	var level := _add_level()
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	_list.add_child(last)
	var pair: Array[Button] = [MenuKit.button(last, "Back to the menu", _to_menu), MenuKit.button(last, "Start over", _ask_start_over)]
	for button in pair:
		button.custom_minimum_size.x = 200
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# By itself the highlight goes past the first of the two, and sideways up to the
	# difficulty.
	level.value.focus_neighbor_bottom = level.value.get_path_to(pair[0])
	for i in 2:
		pair[i].focus_neighbor_left = pair[i].get_path_to(pair[0])
		pair[i].focus_neighbor_right = pair[i].get_path_to(pair[1])
	_show_ship(Career.now.ship)
	_show_card()
	_show_post()
	_finish()


## Somebody wants to race the player alone, for money.
func _add_duel() -> void:
	var duel: Dictionary = Career.now.duel
	if duel.is_empty():
		return
	var who := Career.name_of(duel.racer)
	var stake := Career.count(duel.stake)
	_add("Duel: %s for %s" % [who, stake], func() -> void:
		var answers := [["Turn it down", func() -> void:
			Career.turn_down_duel()
			show_garage()], ["Later", func() -> void: pass]]
		if duel.stake > Career.now.money:
			AskBox.ask(self, "%s wants to race you for %s credits.\nYou don't have that much." % [who, stake], answers)
			return
		answers.push_front(["Race", func() -> void:
			Career.line_up_duel()
			_start_race()])
		AskBox.ask(self, "Race %s alone on %s for %s credits?\nWin and you get theirs. Lose and yours are gone." % [who, Career.track_name(duel.track), stake], answers))


## The big day: the top cup is won. After it the career goes on.
func show_champion() -> void:
	Career.now.ended = false
	Career.save()
	_clear("CHAMPION", show_garage)
	_say("You started with %s credits and no ship. Now all of them know your name." % Career.count(Career.START_MONEY))
	_say("%d races, %d of them won, in %s." % [Career.now.races, Career.now.wins, "one season" if Career.now.season == 1 else "%d seasons" % Career.now.season], SOFT)
	# The rival may be one of the other two.
	for who: String in {"zeus_01": true, "nike_01": true}.merged({Career.rival(): true}):
		_list.add_child(_letter(who, DriverLines.of(who, "lost"), WIDE))
	_add("Keep racing", show_garage)
	_show_ship(Career.now.ship)
	_show_card()
	_finish()


## Every ship of the player's: the one they fly, and those that wait.
func show_hangar() -> void:
	_clear("HANGAR", show_garage)
	_say("Parts you own fit all of your ships. Upgrades and damage stay with the ship.", SOFT)
	_say("You fly %s%s." % [Career.now.ship.name, _shape_of(Career.now)], GOOD)
	for i: int in Career.now.hangar.size():
		var other: Dictionary = Career.now.hangar[i]
		var button := _add("Fly %s%s" % [other.ship.name, _shape_of(other)], func() -> void:
			Career.take_ship(i)
			show_hangar())
		button.focus_entered.connect(func() -> void:
			_show_ship(other.ship)
			_show_card(other.ship, other.upgrades))
	if Career.now.hangar.size() + 1 < Career.MOST_SHIPS:
		var buy := _add("Buy another ship for %s" % Career.count(Career.SHIP_PRICE), func() -> void:
			if Career.buy_ship():
				show_shop())
		buy.disabled = Career.now.money < Career.SHIP_PRICE
		buy.focus_mode = Control.FOCUS_ALL
		buy.focus_entered.connect(_show_own)
		_say("It starts as a copy of the one you fly, without its upgrades. Change it in the shop.", SOFT)
	else:
		_say("The hangar is full.", SOFT)
	_add("Back", show_garage).focus_entered.connect(_show_own)
	_show_own()
	_finish()


## The ship the player flies, and what it can do.
func _show_own() -> void:
	_show_ship(Career.now.ship)
	_show_card()


## How many upgrades a ship has and what is wrong with it, for after its name.
func _shape_of(ship: Dictionary) -> String:
	var steps := 0
	for stat: String in ship.upgrades:
		steps += ship.upgrades[stat]
	var said := PackedStringArray()
	if steps:
		said.append("%d upgrades" % steps if steps > 1 else "1 upgrade")
	if ship.wrecked or ship.missing > 0.5:
		said.append("wrecked" if ship.wrecked else "damaged")
	return "  (%s)" % ", ".join(said) if said else ""


## The button for what comes next: the race of the cup, a learning race or a new season.
func _add_race() -> void:
	if Career.now.runts < Career.RUNTS.size() and Career.now.cup == "":
		var runt: Dictionary = Career.RUNTS[Career.now.runts]
		_add("Race: %s  (%s)" % [runt.name, Career.track_name(runt.track)], _race.bind(int(Career.now.runts)))
	elif Career.now.cup:
		var one := Career.cup(Career.now.cup)
		_add("Race %d of %d: %s" % [Career.now.cup_race + 1, one.tracks.size(), Career.track_name(one.tracks[Career.now.cup_race])], _race.bind(-1))
		_say("%s. %sYour rival: %s" % [one.name, "You're %s in it. " % Hud.nth(Career.standing(Career.now.cup_points)) if Career.now.cup_race else "", Career.name_of(Career.rival())], SOFT)
	elif Career.season_over():
		_add("Start season %d" % (Career.now.season + 1), func() -> void:
			Career.next_season()
			show_garage())
		_say("You finished season %d in %s place. The others will have upgraded their ships." % [Career.now.season, Hud.nth(Career.standing(Career.now.points))], SOFT)
	else:
		_add("Enter a cup", show_cups)


## Parts and colors. Everything is tried on first, and paid for together.
func show_shop() -> void:
	var new: bool = not Career.now.built
	_clear("BUILD YOUR SHIP" if new else "SHOP", _to_menu if new else show_garage)
	_trial = Career.now.ship.duplicate()
	_rows.clear()
	var name_row := HBoxContainer.new()
	var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = "Name"
	label.custom_minimum_size.x = 190
	name_row.add_child(label)
	var name_box := LineEdit.new()
	name_box.max_length = 16
	name_box.text = _trial.name
	name_box.custom_minimum_size.y = 44
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.text_changed.connect(func(text: String) -> void:
		_trial.name = text if text.strip_edges() else "Runt"
		_show_trial())
	name_row.add_child(name_box)
	_list.add_child(name_row)
	var number_row := PickRow.new("Number", 190.0)
	number_row.value.text = ShipBuild.plate(ShipBuild.number())
	number_row.stepped.connect(func(by: int) -> void:
		ShipBuild.set_number(ShipBuild.number() + by)
		number_row.value.text = ShipBuild.plate(ShipBuild.number())
		_show_trial())
	_list.add_child(number_row)
	for slot: String in PARTS.merged(COLORS):
		var row := PickRow.new(PARTS.get(slot, COLORS.get(slot)), 190.0)
		row.stepped.connect(_try.bind(slot))
		row.value.focus_entered.connect(func() -> void:
			if PARTS.has(slot):
				_part = slot
			_show_trial())
		_list.add_child(row)
		_rows[slot] = row
	_buy = _add("", _pay_for_it)
	_add("Back", _back)
	_first = _rows.body.value
	_show_trial()
	_finish([["change", "Change"], ["select", "Select"], ["back", "Back"]])


func _try(by: int, slot: String) -> void:
	var ids: Array = (ShipBuild.SLOTS[slot] if PARTS.has(slot) else ShipPaint.SLOTS[slot]).keys()
	_trial[slot] = ids[posmod(ids.find(_trial[slot]) + by, ids.size())]
	if PARTS.has(slot):
		_part = slot
	_show_ship(_trial)
	_show_trial()


func _show_trial() -> void:
	for slot: String in PARTS:
		var has: bool = Career.owns(slot, _trial[slot])
		_rows[slot].value.text = "%s  %s" % [ShipBuild.SLOTS[slot][_trial[slot]].name, "yours" if has else Career.count(Career.price_of(slot, _trial[slot]))]
	for slot: String in COLORS:
		var picked: Array = ShipPaint.SLOTS[slot][_trial[slot]]
		_rows[slot].value.text = picked[0]
		_rows[slot].swatch(picked[1], _trial[slot] != ShipPaint.OWN)
	_tell("%s: %s" % [ShipBuild.SLOTS[_part][_trial[_part]].name, ShipTune.words(ShipTune.part(_part, _trial[_part]))])
	var price := Career.cost_of(_trial)
	var short: int = price - Career.now.money
	_buy.text = "%s credits short" % Career.count(short) if short > 0 else "%s for %s" % ["Buy and put on" if Career.now.built else "Build it", Career.count(price)] if price else "Put it on"
	_buy.disabled = short > 0 or Career.now.built and _trial == Career.now.ship
	_show_card(_trial)


func _pay_for_it() -> void:
	if Career.fit(_trial):
		show_garage()


func show_upgrades() -> void:
	_clear("UPGRADES", show_garage)
	_say("On top of what your parts give. Each step costs more than the one before.", SOFT)
	for stat: String in ShipTune.STATS:
		var has: int = Career.now.upgrades[stat]
		var price := Career.step_price(stat)
		var button := _add("%s   %d of %d   %s" % [ShipTune.STATS[stat], has, Career.STEPS, "done" if price == 0 else Career.count(price)], func() -> void:
			if Career.buy_step(stat):
				var again := stat
				show_upgrades()
				_list.get_child(1 + ShipTune.STATS.keys().find(again)).grab_focus())
		button.disabled = price == 0 or price > Career.now.money
		button.tooltip_text = Career.STEP_WORDS[stat]
		# A step out of reach can still be looked at.
		button.focus_mode = Control.FOCUS_ALL
		button.focus_entered.connect(func() -> void: _tell("Each step: " + Career.STEP_WORDS[stat], GOOD))
	_add("Back", show_garage)
	_show_card()
	_finish()


func show_cups() -> void:
	_clear("CUPS", show_garage)
	for one: Dictionary in Career.CUPS:
		var fee := Career.fee(one.id)
		var state := "won" if one.id in Career.now.cups_won and one.id in Career.now.cups_done else "raced" if one.id in Career.now.cups_done else "you're in it" if one.id == Career.now.cup else "free" if fee == 0 else Career.count(fee)
		var button := _add("%s   %s" % [one.name, state], func() -> void:
			AskBox.ask(self, "Enter the %s for %s?" % [one.name, "free" if fee == 0 else Career.count(fee)], [["Enter", func() -> void:
				Career.enter(one.id)
				show_garage()], ["Not now", func() -> void: pass]]))
		button.disabled = Career.now.cup != "" or one.id in Career.now.cups_done or fee > Career.now.money
		button.focus_mode = Control.FOCUS_ALL
		var maps := ", ".join(one.tracks.map(Career.track_name))
		var tell := func() -> void:
			_tell("%s cup, %d races: %s.\nWin a race: %s. Win the cup: %s more." % [one.size, one.tracks.size(), maps, Career.count(one.prize), Career.count(one.cup)], SOFT)
		button.focus_entered.connect(tell)
		button.mouse_entered.connect(tell)
	# As high as it gets from the start, so that nothing jumps when another cup is picked.
	_about.custom_minimum_size.y = 81
	if Career.now.push:
		_say("You win so much that the next cup is %s." % ("free" if Career.now.push == "free" else "half price"), GOOD)
	_add("Back", show_garage)
	_show_card()
	_finish()


func show_small() -> void:
	_clear("SMALL RACES", show_garage)
	_say("No entry fee, as often as you like. Winning one pays %s." % Career.count(Career.RUNTS[0].prize), SOFT)
	for i in Career.RUNTS.size():
		var runt: Dictionary = Career.RUNTS[i]
		_add("%s  (%s)" % [runt.name, Career.track_name(runt.track)], _race.bind(i)).disabled = i > Career.now.runts
	_add("Back", show_garage)
	_show_card()
	_finish()


func show_standings() -> void:
	_clear("STANDINGS", show_garage)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", HALVES_APART)
	_list.add_child(halves)
	var rows := Career.ranked(Career.now.points)
	var rival := Career.rival()
	var numbers := Racers.numbers_beside([ShipBuild.number()])
	# Smaller when the screen has no room for them, as there is nothing to scroll with.
	var high := clampi(int((get_viewport().get_visible_rect().size.y - AROUND_ROWS) / ROWS), 16, 30)
	for half in 2:
		var table := GridContainer.new()
		table.columns = 5
		table.add_theme_constant_override("h_separation", 12)
		table.add_theme_constant_override("v_separation", 0)
		halves.add_child(table)
		_add_row(table, ["Place", "No.", "Driver", "Points"], null, high, SOFT)
		for at in range(half * ROWS, mini((half + 1) * ROWS, rows.size())):
			var row: Array = rows[at]
			var you: bool = row[0] == Career.YOU
			var face := Portraits.of(Portraits.pilot_of(Career.now.ship) if you else row[0])
			_add_row(table, [str(at + 1), ShipBuild.plate(ShipBuild.number() if you else numbers[row[0]]), Career.name_of(row[0]), str(row[1])], face, high, Results.YOU if you else BAD if row[0] == rival else Color.WHITE)
	_say("Your rival is in red. Beating them pays %d extra." % Career.BEAT_RIVAL, SOFT)
	_add("Back", show_garage)
	_finish()


## One row of the standings: place, racing number, face, name and points. Without a face it
## is the headings.
func _add_row(table: GridContainer, texts: Array, picture: Texture2D, high: int, color: Color) -> void:
	for k in 4:
		if k == 2:
			var face := Portraits.frame(high)
			face.texture = picture
			if picture == null:
				face.custom_minimum_size.y = 0
			table.add_child(face)
		var cell := Hud._label(mini(int(high * 0.7), 18) if picture else 13, HORIZONTAL_ALIGNMENT_LEFT if k == 2 else HORIZONTAL_ALIGNMENT_RIGHT)
		cell.text = texts[k]
		cell.custom_minimum_size.x = [36, 26, 130, 44][k]
		cell.modulate = color
		if k == 1 and picture:
			cell.modulate.a = Results.SOFT
		table.add_child(cell)


# --- What the pages are made of ---

func _clear(title: String, back: Callable) -> void:
	_back = back
	_first = null
	_title.text = title
	_buy = null
	_about.custom_minimum_size.y = 0
	_tell("")
	_scroll.scroll_vertical = 0
	for page: Control in [_list, _card, _post]:
		for old in page.get_children():
			page.remove_child(old)
			old.queue_free()
	_money.visible = not Career.now.is_empty()
	if _money.visible:
		_money.text = "%s credits%s" % [Career.count(Career.now.money), ", you owe %s" % Career.count(Career.now.debt) if Career.now.debt else ""]
		_money.modulate = Results.YOU


## What is highlighted, in a few words.
func _tell(text: String, color := Color.WHITE) -> void:
	_about.text = text
	_about.modulate = color
	_about.visible = text != ""


## The list gets as high as it is or as there is room for, and of the messages those are
## shown that fit under the card, the newest first.
func _fit() -> void:
	var room := get_viewport().get_visible_rect().size
	var rest := _left.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size.y = clampf(room.y - rest - FREE * 2.0, 100.0, _list.get_combined_minimum_size().y + FRAME * 2.0)
	_post.offset_left = -EDGE - minf(room.x - EDGE * 2 - WIDE - APART, POST_WIDE)
	var left := room.y + _post.offset_bottom - _card.offset_top - _card.get_combined_minimum_size().y
	for letter: Control in _post.get_children():
		left -= letter.get_combined_minimum_size().y + _post.get_theme_constant("separation")
		letter.visible = left >= 0.0


func _finish(hints: Array = [["select", "Select"], ["back", "Back"]]) -> void:
	_hints.hints = hints
	_hints._draw_hints()
	_first.grab_focus()


func _add(text: String, pressed: Callable) -> Button:
	var button := MenuKit.button(_list, text, pressed)
	if _first == null:
		_first = button
	return button


func _say(text: String, color := Color.WHITE) -> Label:
	var label := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = text
	label.modulate = color
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(label)
	return label


func _add_level() -> PickRow:
	var row := PickRow.new("Difficulty", 190.0)
	row.value.text = Settings.text("difficulty")
	row.stepped.connect(func(by: int) -> void:
		Settings.step("difficulty", by)
		row.value.text = Settings.text("difficulty"))
	_list.add_child(row)
	return row


func _show_post() -> void:
	for said: Array in Career.now.messages:
		_post.add_child(_letter(said[0], said[1], int(-EDGE - _post.offset_left)))


## What a driver says, next to their face. `wide` is how wide that is altogether.
func _letter(racer: String, line: String, wide: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var face := Portraits.frame(48)
	face.texture = Portraits.of(racer)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	for part: Array in [[Career.name_of(racer), 15, SOFT], [line, 18, Color.WHITE]]:
		var label := Hud._label(part[1], HORIZONTAL_ALIGNMENT_LEFT)
		label.text = part[0]
		label.modulate = part[2]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# From the start, as how high it is depends on it.
		label.size.x = wide - 48 - 12
		words.add_child(label)
	return row


## The ship's points and upgrades, on the right.
func _show_card(ship: Dictionary = Career.now.ship, upgrades: Dictionary = Career.now.upgrades) -> void:
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	var face := Portraits.frame(128)
	face.texture = Portraits.of(Portraits.pilot_of(Career.now.ship))
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card.add_child(face)
	var title := Hud._label(26, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "%s  %s" % [ShipBuild.plate(ShipBuild.number()), ship.name]
	_card.add_child(title)
	# A long name gets smaller letters.
	var long := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	title.add_theme_font_size_override("font_size", int(26.0 * minf(_card.size.x / maxf(long, 1.0), 1.0)))
	var points := ShipTune.points_of(ship)
	for stat: String in ShipTune.STATS:
		var line := HBoxContainer.new()
		_card.add_child(line)
		var steps: int = upgrades[stat]
		for part: Array in [[ShipTune.STATS[stat], Color.WHITE], ["%+d" % points[stat] if points[stat] else "0", GOOD if points[stat] > 0 else BAD if points[stat] < 0 else SOFT], ["+%d" % steps if steps else "", Results.YOU]]:
			var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT if line.get_child_count() == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
			label.text = part[0]
			label.modulate = part[1]
			label.custom_minimum_size.x = 0 if line.get_child_count() == 0 else 50
			if line.get_child_count() == 0:
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(label)
	var small := Hud._label(14, HORIZONTAL_ALIGNMENT_CENTER)
	small.text = "Yellow: upgrades"
	small.modulate = SOFT
	small.visible = upgrades.values().any(func(steps: int) -> bool: return steps > 0)
	_card.add_child(small)


func _show_ship(ship: Dictionary) -> void:
	for old in stand.get_children():
		stand.remove_child(old)
		old.queue_free()
	var model := ShipBuild.model(ship)
	for flame in ShipBuild.flames(ship):
		flame.scale.y = 1.6
		model.add_child(flame)
	model.position.z = -model.get_child(0).mesh.get_aabb().get_center().z
	stand.add_child(model)


# --- Going places ---

func _race(small: int) -> void:
	Career.line_up(small)
	_start_race()


func _start_race() -> void:
	Career.news = ""
	Racers.wanted = true
	Racers.three_laps = false
	TrackLayout.current_path = Career.track_path(Career.race.track)
	get_tree().change_scene_to_file(RACE_SCENE)


func _ask_start_over() -> void:
	AskBox.ask(self, "Start over? Your ship, credits and seasons are gone then.", [["Start over", func() -> void:
		Career.begin()
		show_garage()], ["Keep it", func() -> void: pass]])


func _to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_yaw += stick.x * BY_STICK.x * delta if stick else TURN_SPEED * delta if Settings.of("garage_spin") else 0.0
	stand.basis = Basis(Vector3.UP, _yaw)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _back.is_valid():
		_back.call()


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _first)
