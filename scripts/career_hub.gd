class_name CareerHub
extends Node3D
## The campaign between races: the player's place in the hall that everybody races from, with
## everything there is to do in it. GarageCareer builds the place, CareerWords says what is said
## about each thing, and this is what the buttons then do. Career keeps all of it.

const MENU_SCENE := "res://scenes/menu.tscn"
## Where a career begins, until its first ship is there.
const FIRST_SCENE := "res://scenes/career_shed.tscn"
const PICTURES := "res://assets/loading/%s.webp"
## Seconds the screen takes to get dark, and light again, when the place itself changes.
const DIP := 0.14
## Seconds the picture of the map takes to come up at the end of the flight.
const CARD := 0.3

var place: GaragePlace
var garage: GarageCareer
var look: GarageLook
var words: CareerWords
## What comes next, see next_race().
var next := {}
var _cover := CanvasLayer.new()
var _dark := ColorRect.new()
## Behind the line along the top, so that lamps in the hall don't run through it.
var _shade := CanvasLayer.new()
var _picture: TextureRect
var _moving := false
## Whether the parts shop opens as soon as the place is built anew.
var _shop_waits := false
## A new ship that isn't paid for yet.
var _draft := {}
## The place to go to once the shop is left, if not the one it was opened from.
var _wanted := ""


func _ready() -> void:
	Career.leave_race()
	TrackLayout.from_editor = false
	Loader.resume()
	Music.play("garage", false, "", Music.CAMPAIGN)
	# Careers from before the player had a name go home for one first.
	if not Career.open() or not Career.now.built or not Career.is_signed():
		_go_to(FIRST_SCENE)
		return
	_add_shade()
	_cover.layer = 5
	add_child(_cover)
	_dark.color = Color.BLACK
	_dark.modulate.a = 0.0
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(_dark)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	if Career.now.ended:
		_celebrate()
	else:
		look.go("door", 0, true)


func _add_shade() -> void:
	_shade.layer = 0
	add_child(_shade)
	var shade := TextureRect.new()
	shade.texture = GarageNotes._fade([Color(GarageNotes.DARK, 0.94), Color(GarageNotes.DARK, 0.86), Color(GarageNotes.DARK, 0.0)], [0.0, 0.45, 1.0], true)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(shade)
	# Only its lower right quarter is on the screen.
	shade.position = Vector2(-1000, -190)
	shade.size = Vector2(2000, 380)


# --- The place ---

## What comes next: a race of the cup, a learning race, or nothing before a cup is picked.
static func next_race() -> Dictionary:
	var now := Career.now
	if now.cup:
		var cup := Career.cup(now.cup)
		return {"kind": "cup", "title": "%s, race %d of %d" % [cup.name, now.cup_race + 1, Career.tracks_of(cup.id).size()], "track": Career.tracks_of(cup.id)[now.cup_race], "prize": cup.prize}
	if now.runts < Career.RUNTS.size():
		var runt: Dictionary = Career.RUNTS[now.runts]
		return {"kind": "small", "title": "%s, small race %d of %d" % [runt.name, now.runts + 1, Career.RUNTS.size()], "track": runt.track, "prize": runt.prize}
	return {"kind": "none", "title": "", "track": Career.tracks_of(Career.CUPS[CareerCups.best_cup()].id)[0], "prize": 0}


## Builds the place for the career as it is now, with the world of the next race at its door.
func _build() -> void:
	next = next_race()
	_answer_calls()
	place = GarageCareer.garage(Career.garage_look(), next.track)
	add_child(place)
	garage = place.get_children().filter(func(one: Node) -> bool: return one is GarageCareer)[0]
	look = place.look
	words = CareerWords.new(place)
	words.next = next
	words.garage = garage
	Loader.hurry(Career.track_path(next.track) if next.get("track") else "")
	words.earned = Career.earned
	Career.earned = 0
	_add_spots()
	_add_bar()
	place.gone.connect(_show_picture)
	look.left.connect(func() -> void: look.go("exit"))
	look.moved.connect(func(spot: String, _i: int) -> void: _shade.visible = look.spots[spot].get("strip", true))
	words.strip()
	# It goes when the garage does, see _move_house().
	GarageExtras.at_the_bottom(look, place)


## Whoever offers a duel is always among the callers.
func _answer_calls() -> void:
	var duel: Dictionary = Career.now.duel
	var said: Array = Career.now.messages
	if duel and not said.any(func(one: Array) -> bool: return one[0] == duel.racer):
		said.push_front([duel.racer, DriverLines.of(duel.racer, duel.get("about", "duel"))])

		said.resize(mini(said.size(), Career.MOST_MESSAGES))


func _add_spots() -> void:
	var racer := func() -> bool: return Career.is_racer_ship(Career.now.ship)
	var spots := {
		"door": {"tell": words.race, "select": _start, "extra": _mend_quickly},
		"parts": {"tell": words.parts, "select": _open_shop.unbind(1), "name": func() -> String: return "Colors" if racer.call() else "Parts"},
		"ship": {"tell": words.ship, "select": _tend_ship, "extra": _tend_ship_too, "free": func(_i: int) -> bool: return Career.repair_price() == 0, "name": func() -> String: return "Repairs" if Career.repair_price() else "Your ship", "news": func() -> bool: return Career.now.wrecked},
		"bench": {"tell": words.upgrade, "select": _add_step, "hovers": true, "hung": words.upgrade_prices},
		"call": {"tell": words.call_from, "select": _take_duel, "extra": _refuse_duel, "third": _change_bet, "name": func() -> String: return "Duel offer" if Career.now.duel else "Calls", "news": func() -> bool: return not Career.now.duel.is_empty()},
		"board": {"tell": words.cup, "select": _pick_cup, "free": _is_free_cup},
		"exit": {"tell": words.way_out, "select": _use_exit, "hovers": true, "free": func(i: int) -> bool: return i >= 0, "hung": words.ways_out},
		"screen": {"tell": words.table, "select": func(_i: int) -> void: look.go("door")},
		"hangar": {"tell": words.other_ship, "select": _use_hangar, "name": func() -> String: return "Other ships" if place.notes.has_buttons() else "Your ships", "free": func(i: int) -> bool: return i >= 0 and i == look.index,
			"beside": func(i: int) -> String: return Career.now.hangar[i].ship.name if i < Career.now.hangar.size() else "Get another ship"},
	}
	for id: String in spots:
		look.add_spot(id, spots[id])


## With the mouse every place is one click away, see CareerBar.
func _add_bar() -> void:
	place.notes.buttons = true
	var bar := CareerBar.make(look, [
		{"id": "door", "words": ["Next race"]}, {"id": "board", "words": ["Cups"]}, {"id": "ship", "words": ["Your ship", "Repairs"]}, {"id": "parts", "words": ["Parts", "Colors"]}, {"id": "bench", "words": ["Upgrades"]},
		{"id": "hangar", "words": ["Other ships"]}, {"id": "call", "words": ["Calls", "Duel offer"]}, {"id": "screen", "words": ["Standings"]}, {"id": "exit", "words": ["Exit"]}])
	bar.visit = func(id: String) -> void: _visit(id, look._first(id, Vector2i.ZERO))
	bar.here = func() -> String: return "parts" if look.hand is GarageShop else "hangar" if look.hand is CareerShips else look.at
	bar.open = func() -> bool: return not place.is_leaving()
	bar.out = func() -> void: _go_to(MENU_SCENE)
	look.visit = _visit


## Goes to a place from wherever the player is. The shop is open at once, and so are the ships
## that can be had where the player has no other one.
func _visit(spot: String, index: int) -> void:
	if _moving:
		return
	var buys: bool = spot == "hangar" and Career.now.hangar.is_empty()
	var stays := spot == "parts" or buys
	if look.hand:
		if spot == "parts" and look.hand is CareerShop and not look.hand.building or buys and look.hand is CareerShips:
			return
		_wanted = look.at if stays else spot
		look.back()
		if look.hand:
			look.give_back(true)
		_wanted = ""
	if stays:
		_shop_waits = spot == "parts" and _moving
		if not _moving:
			if buys:
				_go_through_ships()
			else:
				_open_shop()
	elif not _moving and (look.at != spot or look.index != index):
		look.go(spot, index)


## Shows what changed. Where the hall itself is another one now, or another world waits at its
## door, the place is built anew behind a dark screen.
func _refresh(spot := "", index := 0) -> void:
	var after := next_race()
	if Career.garage_look() != place.kind or after.track != next.track:
		_move_house(spot if spot else look.at, index if spot else look.index)
		return
	next = after
	words.next = next
	Loader.hurry(Career.track_path(next.track) if next.get("track") else "")
	words.earned = 0
	garage.refresh()
	words.strip()
	if spot:
		look.go(spot, index)
	else:
		look.retell()


func _move_house(spot: String, index: int) -> void:
	if _moving:
		return
	_moving = true
	look.active = false
	var dip := create_tween()
	dip.tween_property(_dark, "modulate:a", 1.0, DIP)
	dip.tween_callback(func() -> void:
		# Whoever still has the buttons there would go on listening without the place.
		look.give_back(true)
		place.queue_free()
		_build()
		look.go(spot, index, true)
		_moving = false
		if _shop_waits:
			_shop_waits = false
			_open_shop())
	dip.tween_interval(0.05)
	dip.tween_property(_dark, "modulate:a", 0.0, DIP * 2.0)


# --- Racing ---

## The next race in one press, or whatever has to come before it.
func _start(_index: int) -> void:
	if next.kind != "none":
		_race(-1 if next.kind == "cup" else int(Career.now.runts))
	elif Career.season_over():
		Career.next_season()
		_refresh("board", CareerCups.first_pick())
	else:
		look.go("board", CareerCups.first_pick())


func _set_off() -> void:
	_shade.hide()
	place.set_off()


func _race(small: int) -> void:
	Career.line_up(small)
	_set_off()


func _take_duel(index: int) -> void:
	if words.is_offer(index) and CareerWords.can_duel():
		Career.line_up_duel()
		_set_off()


func _change_bet(index: int) -> void:
	if words.is_offer(index):
		Career.change_bet()
		look.retell()


func _refuse_duel(index: int) -> void:
	if words.is_offer(index):
		Career.turn_down_duel()
		_refresh("call")


func _pick_cup(index: int) -> void:
	# A press that was meant for the way here enters nothing.
	if not look.arrived() and not look.sure:
		return
	if index >= Career.CUPS.size():
		if index - Career.CUPS.size() <= Career.now.runts:
			_race(index - Career.CUPS.size())
		return
	var cup: Dictionary = Career.CUPS[index]
	if cup.id == Career.now.cup:
		look.go("door")
	elif Career.enter(cup.id):
		_refresh("door")


## Whether a click on a plate of the cups does it at once: nothing is entered that way.
func _is_free_cup(index: int) -> bool:
	return index >= 0 and (Career.CUPS[index].id == Career.now.cup if index < Career.CUPS.size() else index - Career.CUPS.size() <= Career.now.runts)


## While the ship flies out, back brings it home again and anything else goes right to the race.
func _unhandled_input(event: InputEvent) -> void:
	if place == null or not place.is_leaving() or _picture:
		return
	if event.is_action_pressed("ui_cancel"):
		Career.leave_race()
		place.call_back()
	elif (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		_show_picture()
	else:
		return
	get_viewport().set_input_as_handled()


## The map comes up out of the light, and stays there until the race is ready.
func _show_picture() -> void:
	if _picture:
		return
	_picture = TextureRect.new()
	var file := PICTURES % Career.race.track
	if ResourceLoader.exists(file):
		_picture.texture = load(file)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.modulate.a = 0.0
	_cover.add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", -6)
	_picture.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 60)
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for line: Array in [[words.map_of(Career.race.track).name, 96], [Career.race.name, GarageNotes.MID]]:
		var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
		label.text = line[0]
		foot.add_child(label)
	var come := create_tween()
	come.tween_property(_picture, "modulate:a", 1.0, CARD)
	come.tween_callback(_go_racing)


func _go_racing() -> void:
	# One more picture first, so that this one is what stays while the race is made.
	await RenderingServer.frame_post_draw
	Career.news = ""
	Racers.wanted = true
	Racers.three_laps = false
	TrackLayout.current_path = Career.track_path(Career.race.track)
	Loader.to_race.call_deferred()


## A moment later, so that the press that asked for it is over before the hall is gone.
func _go_to(scene: String) -> void:
	Loader.go(scene)


# --- The ship ---

func _mend(later: bool) -> void:
	if later:
		Career.repair_later()
	else:
		Career.repair()
	_refresh()


## From where the race starts, in one press: with money, or on credit without.
func _mend_quickly(_index: int) -> void:
	if next.kind != "none" and Career.repair_price() > 0:
		_mend(Career.now.money < Career.repair_price())


## What the first button does at the ship, in the order CareerWords.ship() says it.
func _tend_ship(_index: int) -> void:
	if Career.repair_price() == 0:
		_open_shop("number")
	else:
		_mend(Career.now.money == 0 or Career.now.wrecked and Career.now.money < Career.repair_price())


func _tend_ship_too(_index: int) -> void:
	if Career.repair_price() == 0:
		return
	if Career.now.money >= Career.repair_price():
		_open_shop("number")
	elif not Career.now.wrecked and Career.now.money > 0:
		_mend(true)


func _add_step(index: int) -> void:
	if Career.buy_step(ShipTune.STATS.keys()[index]):
		_refresh()


## Opens the parts shop at one of its stops, or at the engines.
func _open_shop(first := "") -> void:
	var shop := CareerShop.at_place(place)
	shop.took.connect(func(_stop: String, _id: Variant) -> void:
		words.earned = 0
		words.strip())
	shop.leave = func() -> void:
		look.give_back(true)
		_refresh_wanted()
	var racer := Career.is_racer_ship(Career.now.ship)
	shop.open(look, Career.now.ship, "" if racer else first)
	if racer and first == "number":
		shop._go_to("number")


func _refresh_wanted() -> void:
	var to := _wanted if _wanted else look.at
	_refresh(to, look.index if to == look.at else look._first(to, Vector2i.ZERO))


# --- The other ships ---

func _use_hangar(index: int) -> void:
	if index < Career.now.hangar.size():
		Career.take_ship(index)
		_refresh("door")
	else:
		_go_through_ships()


func _go_through_ships() -> void:
	var ships := CareerShips.at_place(place)
	ships.build = _build_ship
	ships.bought = func() -> void:
		look.give_back(true)
		# A new one of the player's own is there to be changed.
		var own := not Career.is_racer_ship(Career.now.ship)
		_refresh("parts" if own else "door")
		# What it cost can change what comes next, and the place with it.
		_shop_waits = own and _moving
		if own and not _moving:
			_open_shop()
	ships.open(look, ships.ids[0])


## The first ship of parts beside the racers' ones.
func _build_ship() -> void:
	var shop := CareerShop.at_place(place)
	shop.leave = func() -> void:
		_draft = shop.fitted
		look.give_back(true)
		garage.refresh()
		if _wanted:
			look.go(_wanted, look.index if _wanted == look.at else look._first(_wanted, Vector2i.ZERO))
		else:
			_go_through_ships()
	shop.built = func() -> void:
		look.give_back(true)
		_refresh("door")
	shop.build(look, _draft)


# --- The way out ---

func _use_exit(index: int) -> void:
	match index:
		GarageCareer.DOOR:
			_go_to(MENU_SCENE)
		GarageCareer.LEVEL:
			Settings.step("difficulty", 1)
			garage.show_level()
			look.retell()
		GarageCareer.PAPERS:
			AskBox.ask(self, "Start over? Your ship, credits and seasons are gone then.", [["Start over", func() -> void:
				Career.begin()
				_go_to(FIRST_SCENE)], ["Keep it", func() -> void: pass]])


# --- The end of the way up ---

## The top cup is won, and stands next to the ship until the player goes on racing.
func _celebrate() -> void:
	Career.now.ended = false
	Career.save()
	look.add_spot("won", {
		"eye": Vector3(4.5, 2.4, 14.0), "aim": Vector3(4.4, 3.8, 0.0), "fov": 48.0, "turn": -0.9, "soft": 60.0, "spin": true, "strip": false,
		"tell": words.champion, "select": func(_i: int) -> void: look.go("door"), "back": "door"})
	var prize := CareerCups.great_trophy()
	prize.position = Vector3(0.9, 0, 7.6)
	place.add_child(prize)
	look.go("won", 0, true)
	look.moved.connect(func(_spot: String, _i: int) -> void: prize.queue_free(), CONNECT_ONE_SHOT)
