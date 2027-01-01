class_name CareerWords
extends RefCounted
## What is said about each thing in the campaign's hall, next to the thing itself. CareerHub
## says what the buttons then do. Each function writes the note for one spot of GarageLook.

## Where a note stands beside something in the middle of the screen, as shares of it.
const BESIDE := Vector2(0.685, 0.17)
const CUP_NOTE := Vector2(0.762, 0.2)
const DOOR_NOTE := 460.0

var place: GaragePlace
var notes: GarageNotes
## What the career has in the place, for where its things are.
var garage: GarageCareer
## The race that is next, as CareerHub.next_race() gives it.
var next := {}
## What the last race brought, to be shown once.
var earned := 0
var _maps := {}


func _init(at: GaragePlace) -> void:
	place = at
	notes = at.notes
	for map in MapList.all():
		_maps[map.id] = map


func map_of(track: String) -> Dictionary:
	return _maps.get(track, {"id": track, "name": track, "planet": "", "hard": 0.0})


## The line along the top: the money, and where the player is in the season.
func strip() -> void:
	var now := Career.now
	var pieces := [["%s credits" % Career.count(now.money), GarageNotes.MID, GarageNotes.YOU]]
	if earned:
		pieces.append(["%s%s" % ["+" if earned > 0 else "", Career.count(earned)], GarageNotes.SMALL, GarageNotes.GOOD if earned > 0 else GarageNotes.BAD])
	if now.debt > 0:
		pieces.append(["You owe %s" % Career.count(now.debt), GarageNotes.SMALL, GarageNotes.BAD])
	pieces.append(["Season %d" % now.season])
	if now.points:
		pieces.append(["%s, %s points" % [Hud.nth(Career.standing(now.points)), Career.count(now.points.get(Career.YOU, 0))]])
	notes.strip(pieces)


# --- The next race ---

func race(_index: int) -> void:
	var note := notes.begin()
	if Career.news:
		var calls: String = "" if Career.now.duel.get("about", "duel") == "duel" else " %s is calling you." % Career.name_of(Career.now.duel.racer)
		notes.text(note, Career.news + calls, GarageNotes.SMALL, GarageNotes.GOOD, DOOR_NOTE)

	if next.kind == "none":
		_say_no_race(note)
		return
	notes.text(note, next.title, GarageNotes.SMALL, GarageNotes.SOFT)
	var map := map_of(next.track)
	var top := notes.row(note, 22)
	var words := notes.column(top)
	notes.text(words, map.name, GarageNotes.BIG)
	var about := notes.row(words, 14)
	notes.text(about, map.planet, GarageNotes.MID, GarageNotes.SOFT)
	notes.bars(about, map.hard)
	notes.plan(top, map.path, 84.0)
	notes.space(note, 4)
	var facts := notes.row(note, 12)
	if next.kind == "cup":
		notes.face(facts, Portraits.of(Career.rival()), 52)
		_fact(facts, "Your rival", Career.name_of(Career.rival()))
		notes.space(facts, 0)
	_fact(facts, "First place", Career.count(next.prize), GarageNotes.YOU)
	if next.kind == "cup" and Career.now.cup_race > 0:
		notes.space(facts, 0)
		_fact(facts, "In the cup", Hud.nth(Career.cup_standing()))
	notes.space(note, 6)
	var acts := notes.row(note, 30)
	notes.go(acts, "RACE" if notes.has_buttons() else "Race", "select")
	var price := Career.repair_price()
	if price > 0:
		notes.act(acts, "stats", "Repair for %s" % Career.count(price) if Career.now.money >= price else "Repair now, pay later", "extra")
		notes.text(acts, "Energy %d%%" % roundi(Career.energy() * 100.0), GarageNotes.MID, GarageNotes.BAD).size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _say_no_race(note: Node) -> void:
	if not Career.season_over():
		notes.text(note, "No race yet", GarageNotes.BIG)
		notes.act(note, "select", "Pick a cup" if CareerCups.first_pick() < Career.CUPS.size() else "Pick a race", "select")
		return
	notes.text(note, "Season %d is over" % Career.now.season, GarageNotes.BIG)
	notes.text(note, "You finished %s. The others upgrade their ships now." % Hud.nth(Career.standing(Career.now.points)), GarageNotes.MID, GarageNotes.SOFT, DOOR_NOTE)
	notes.space(note, 6)
	notes.act(note, "select", "Start season %d" % (Career.now.season + 1), "select")


## A small word with what it is about under it.
func _fact(parent: Node, name: String, value: String, color := Color.WHITE) -> void:
	var made := notes.column(parent, -2)
	notes.text(made, name, GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(made, value, GarageNotes.MID, color)


# --- The ship ---

func ship(_index: int) -> void:
	var note := notes.begin(BESIDE)
	var now := Career.now
	notes.text(note, now.ship.name, GarageNotes.BIG)
	var price := Career.repair_price()
	if price > 0:
		notes.text(note, "%s, %d%% energy" % ["Wrecked" if now.wrecked else "Damaged", roundi(Career.energy() * 100.0)], GarageNotes.MID, GarageNotes.BAD)
	var steps := _steps_of(now.upgrades)
	if steps:
		notes.text(note, steps, GarageNotes.SMALL, GarageNotes.YOU)
	notes.space(note, 6)
	var points := ShipTune.points_of(now.ship)
	notes.stats(note, points, points)
	notes.space(note, 8)
	if price == 0:
		notes.act(note, "select", "Change the number", "select")
	elif now.money >= price:
		notes.act(note, "select", "Repair it for %s" % Career.count(price), "select")
		notes.act(note, "stats", "Change the number", "extra")
	elif now.wrecked or now.money == 0:
		notes.act(note, "select", "Repair it now, pay %s later" % Career.count(price), "select")
	else:
		notes.act(note, "select", "Repair part of it for %s" % Career.count(now.money), "select")
		notes.act(note, "stats", "Repair it now, pay %s later" % Career.count(price), "extra")


func _steps_of(upgrades: Dictionary) -> String:
	var steps := 0
	for stat: String in upgrades:
		steps += int(upgrades[stat])
	return "" if steps == 0 else "1 upgrade" if steps == 1 else "%d upgrades" % steps


func parts(_index: int) -> void:
	var note := notes.begin(Vector2(0.72, 0.3))
	if Career.is_racer_ship(Career.now.ship):
		notes.text(note, "Colors", GarageNotes.BIG)
		notes.text(note, "The parts of a racer's ship stay as they are.", GarageNotes.SMALL, GarageNotes.SOFT, 320.0)
		notes.act(note, "select", "Change its colors", "select")
		return
	var has := 0
	var all := 0
	for slot: String in ShipTune.PARTS:
		has += Career.now.parts.get(slot, []).size()
		all += ShipBuild.SLOTS[slot].size()
	# Nothing on top isn't a part.
	all -= 1
	notes.text(note, "Parts", GarageNotes.BIG)
	notes.text(note, "%d of %d are yours" % [has, all], GarageNotes.MID, GarageNotes.SOFT)
	var used: Array = Career.now.market.keys().filter(func(slot: String) -> bool: return Career.used_price(slot, Career.now.market[slot]) > 0).map(func(slot: String) -> String: return GarageShop.word(slot, Career.now.market[slot]))
	if used:
		notes.text(note, "Used ones: %s" % ", ".join(used), GarageNotes.SMALL, GarageNotes.SOFT, 320.0)
	for slot: String in Career.now.rare:
		var id: String = Career.now.market[slot]
		if Career.rare_grade(slot, id):
			notes.text(note, "Rare find: %s, %s, for %s" % [GarageShop.word(slot, id), Career.GRADES[Career.rare_grade(slot, id)], Career.count(Career.rare_price(slot, id))], GarageNotes.SMALL, GarageNotes.GOOD, 320.0)

	notes.act(note, "select", "Change the ship", "select")


func upgrade(index: int) -> void:
	var stat: String = ShipTune.STATS.keys()[index]
	# With a price on each of them there is nothing to press here.
	var hung := notes.has_buttons()
	var note := notes.begin(Vector2(0.17, 0.2) if hung else Vector2(0.035, 0.735))
	var has: int = Career.now.upgrades[stat]
	var price := Career.step_price(stat)
	notes.text(note, "Upgrade, %d of %d" % [has, Career.STEPS], GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, ShipTune.STATS[stat], GarageNotes.BIG)
	if price == 0:
		notes.text(note, "Nothing left to add", GarageNotes.MID, GarageNotes.GOOD)
		return
	notes.text(note, Career.STEP_WORDS[stat], GarageNotes.MID, GarageNotes.GOOD)
	if hung:
		return
	var short: int = price - int(Career.now.money)
	notes.space(note, 4)
	notes.act(note, "select", "Add it for %s" % Career.count(price) if short <= 0 else "%s credits, %s short" % [Career.count(price), Career.count(short)], "select", short <= 0)


## The price of each upgrade, right under it.
func upgrade_prices() -> Array:
	var all := []
	var bench := garage._bench
	for i in bench.size():
		var stat: String = ShipTune.STATS.keys()[i]
		var price := Career.step_price(stat)
		var can: bool = price > 0 and price <= int(Career.now.money)
		all.append({"at": place.to_local(bench[i].to_global(Vector3(0, -0.34, 0.62))), "above": ShipTune.STATS[stat], "words": Career.count(price) if price else "Full", "what": "at %d" % i, "can": can, "wide": 110.0,
			"look": "first" if i == place.look.index else "more", "hint": "select" if i == place.look.index and can else ""})
	return all


# --- Calls ---

## Whether the caller shown is the one who wants a duel.
func is_offer(index: int) -> bool:
	var said: Array = Career.now.messages
	return index < said.size() and not Career.now.duel.is_empty() and said[index][0] == Career.now.duel.racer


## Whether the duel can be raced: there is the money, and the other one has their ship.
static func can_duel() -> bool:
	return Career.now.duel.stake <= Career.now.money and Career.now.duel.racer != Career.grounded()


## Where the one who wants a duel at the end of a cup came in it.
func _after_cup() -> String:
	var duel: Dictionary = Career.now.duel
	return {"cup_won": ", winner of the %s", "cup_lost": ", second in the %s"}[duel.about] % Career.cup(duel.cup).name if duel.get("about", "duel") != "duel" else ""


func call_from(index: int) -> void:

	var said: Array = Career.now.messages
	var note := notes.begin(Vector2(0.08, 0.24))
	if index >= said.size():
		notes.text(note, "Nobody has called", GarageNotes.MID, GarageNotes.SOFT)
		return
	notes.text(note, Career.name_of(said[index][0]) + (_after_cup() if is_offer(index) else ""), GarageNotes.MID, GarageNotes.SOFT)
	if said[index][1]:
		# As far as the screen with the face.
		notes.text(note, said[index][1], 32, Color.WHITE, minf(560.0, place.get_viewport().get_visible_rect().size.x * 0.4))
	if not is_offer(index):
		return
	var duel: Dictionary = Career.now.duel
	var map := map_of(duel.track)
	notes.space(note, 8)
	var line := notes.row(note, 18)
	notes.plan(line, map.path, 72.0)
	var words := notes.column(line, -2)
	notes.text(words, "Duel on %s" % map.name, GarageNotes.MID)
	var about := notes.row(words, 14)
	notes.text(about, map.planet, GarageNotes.SMALL, GarageNotes.SOFT)
	notes.bars(about, map.hard)
	var bets := Career.bets()
	notes.text(note, "You both bet %s" % Career.count(duel.stake), GarageNotes.MID, GarageNotes.YOU)
	var pips := notes.row(note, 6)
	for bet: int in bets:
		notes.dab(pips, GarageNotes.YOU if bet <= int(duel.stake) else Color(GarageNotes.SOFT, 0.35), 46.0)
	notes.text(pips, " up to %s" % Career.count(bets[-1]), GarageNotes.SMALL, GarageNotes.SOFT)
	if duel.stake > Career.now.money:
		notes.text(note, "You don't have that much", GarageNotes.SMALL, GarageNotes.BAD)
	elif not can_duel():
		notes.text(note, "Not while you fly their ship", GarageNotes.SMALL, GarageNotes.BAD)
	notes.space(note, 4)
	var acts := notes.row(note, 26)
	notes.go(acts, "RACE" if notes.has_buttons() else "Race", "select", can_duel())
	notes.act(acts, "third", "Change the bet", "third", bets[0] <= int(Career.now.money))
	notes.act(acts, "stats", "Turn it down", "extra")


# --- The cups ---

func cup(index: int) -> void:
	if index >= Career.CUPS.size():
		_small_race(index - Career.CUPS.size())
		return
	var one: Dictionary = Career.CUPS[index]
	var note := notes.begin(CUP_NOTE)
	notes.text(note, "%s cup, %d races" % [one.size, Career.tracks_of(one.id).size()], GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, one.name, 34)
	for track: String in Career.tracks_of(one.id):
		_map_line(note, track)
	notes.space(note, 6)
	var prizes := GridContainer.new()
	prizes.columns = 2
	prizes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prizes.add_theme_constant_override("h_separation", 18)
	prizes.add_theme_constant_override("v_separation", 0)
	note.add_child(prizes)
	for line: Array in [["Win a race", one.prize], ["Win the cup", one.cup]]:
		notes.text(prizes, line[0], GarageNotes.SMALL, GarageNotes.SOFT)
		notes.text(prizes, Career.count(line[1]), GarageNotes.MID, GarageNotes.YOU)
	notes.space(note, 4)
	_cup_state(note, one)


func _cup_state(note: Node, one: Dictionary) -> void:
	var fee := Career.fee(one.id)
	var entry := "Entry %s" % Career.count(fee) if fee else "Free entry"
	var state := CareerCups.state_of(one)
	if Career.now.push and state in ["open", "short"]:
		notes.text(note, "You win so much that it's %s" % ("free" if fee == 0 else "half price"), GarageNotes.SMALL, GarageNotes.GOOD)
	match state:
		"won":
			notes.text(note, "You won it", GarageNotes.MID, GarageNotes.GOOD)
		"raced":
			notes.text(note, "Raced this season", GarageNotes.MID, GarageNotes.SOFT)
		"in":
			notes.text(note, "You're %s in it" % Hud.nth(Career.cup_standing()) if Career.now.cup_race else "You're in it", GarageNotes.MID, GarageNotes.GOOD)
			notes.act(note, "select", "To the next race", "select")
		"open":
			notes.act(note, "select", "Enter for %s" % Career.count(fee) if fee else "Enter for free", "select")
		"short":
			notes.text(note, "%s, %s short" % [entry, Career.count(fee - int(Career.now.money))], GarageNotes.SMALL, GarageNotes.BAD)
		"busy":
			notes.text(note, "%s, after the cup you're in" % entry, GarageNotes.SMALL, GarageNotes.SOFT)


func _small_race(index: int) -> void:
	var runt: Dictionary = Career.RUNTS[index]
	var open: bool = index <= Career.now.runts
	var note := notes.begin(CUP_NOTE)
	notes.text(note, "Small race, no entry fee", GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, runt.name, GarageNotes.NAME)
	_map_line(note, runt.track)
	notes.space(note, 6)
	_fact(note, "First place", Career.count(runt.prize), GarageNotes.YOU)
	notes.space(note, 4)
	if open:
		notes.go(note, "RACE" if notes.has_buttons() else "Race", "select")
	else:
		notes.text(note, "After %s" % Career.RUNTS[index - 1].name, GarageNotes.MID, GarageNotes.SOFT)


func _map_line(note: Node, track: String) -> void:
	var map := map_of(track)
	var line := notes.row(note, 12)
	notes.text(line, map.name, 21).custom_minimum_size.x = 150
	notes.bars(line, map.hard)
	notes.text(line, map.planet, GarageNotes.SMALL, GarageNotes.SOFT)


# --- The way out ---

func way_out(index: int) -> void:
	if notes.has_buttons():
		notes.begin()
		return
	var beside: float = [2.3, -0.95, -2.35][index]
	var note := notes.begin(GarageExit.at(place.kind) + Vector3(beside, 1.5, 0), -1 if index == GarageCareer.PAPERS else 1)
	match index:
		GarageCareer.DOOR:
			notes.act(note, "select", "Main menu", "select")
			notes.act(note, "back", "Stay", "back")
		GarageCareer.LEVEL:
			notes.text(note, "Difficulty", GarageNotes.SMALL, GarageNotes.SOFT)
			notes.text(note, Settings.text("difficulty"), GarageNotes.NAME, GarageNotes.YOU)
			notes.act(note, "select", "Change it", "select")
		GarageCareer.PAPERS:
			notes.act(note, "select", "Start over", "select")


## All there is at the way out, each right at its thing.
func ways_out() -> Array:
	var all := []
	for i in 3:
		all.append({"at": GarageExit.at(place.kind) + Vector3([3.3, 0.0, -3.4][i], 0.72 if i == GarageCareer.LEVEL else 1.1, -0.3), "what": "at %d" % i, "wide": 170.0, "above": "Difficulty" if i == GarageCareer.LEVEL else "",
			"words": ["Main menu", Settings.text("difficulty"), "Start over"][i], "look": "first" if i == place.look.index else "more", "hint": "select" if i == place.look.index else ""})
	return all


# --- The other ships ---

func other_ship(index: int) -> void:
	var note := notes.begin(Vector2(0.66, 0.16))
	if index >= Career.now.hangar.size():
		notes.text(note, "Room for a ship", GarageNotes.NAME)
		notes.text(note, "From %s credits" % Career.count(mini(Career.RACER_SHIP_PRICE, Career.SHIP_PRICE)), GarageNotes.MID, GarageNotes.YOU)
		notes.text(note, "Parts you own fit all ships you built", GarageNotes.SMALL, GarageNotes.SOFT)
		notes.space(note, 4)
		notes.act(note, "select", "Get another ship", "select")
		return
	var other: Dictionary = Career.now.hangar[index]
	notes.text(note, other.ship.name, GarageNotes.BIG)
	var steps := _steps_of(other.upgrades)
	notes.text(note, steps if steps else "No upgrades", GarageNotes.SMALL, GarageNotes.YOU if steps else GarageNotes.SOFT)
	if other.wrecked or other.missing > 0.5:
		notes.text(note, "Wrecked" if other.wrecked else "Energy %d%%" % roundi(maxf(1.0 - other.missing / 100.0, Career.LEAST_ENERGY) * 100.0), GarageNotes.MID, GarageNotes.BAD)
	notes.space(note, 4)
	notes.stats(note, ShipTune.points_of(Career.now.ship), ShipTune.points_of(other.ship))
	notes.space(note, 6)
	notes.act(note, "select", "Fly this one", "select")


func table(_index: int) -> void:
	notes.begin()


# --- The end of the way up ---

## What the greatest of the others have to say to the new champion, and what it took.
func champion(_index: int) -> void:
	var now := Career.now
	var note := notes.begin(Vector2(0.6, 0.12))
	notes.text(note, "Champion", 64, GarageNotes.YOU)
	notes.text(note, "You started with %s credits and no ship. Now all of them know your name." % Career.count(Career.START_MONEY), GarageNotes.MID, Color.WHITE, 520.0)
	notes.text(note, "%d races, %d of them won, in %s" % [now.races, now.wins, "one season" if now.season == 1 else "%d seasons" % now.season], GarageNotes.SMALL, GarageNotes.SOFT)
	notes.space(note, 14)
	# The rival may be one of the other two.
	for who: String in {Career.CHAMPION: true, "zeus_01": true}.merged({Career.rival(): true}):
		var line := notes.row(note, 16)
		notes.face(line, Portraits.of(who), 72)
		var words := notes.column(line, -2)
		notes.text(words, Career.name_of(who), GarageNotes.SMALL, GarageNotes.SOFT)
		notes.text(words, _letter(who), GarageNotes.MID, Color.WHITE, 430.0)
		notes.space(note, 4)
	notes.space(note, 8)
	notes.act(note, "select", "Keep racing", "select")


var _letters := {}


## The same line however often it is written again.
func _letter(who: String) -> String:
	if not _letters.has(who):
		_letters[who] = DriverLines.of(who, "lost")
	return _letters[who]
