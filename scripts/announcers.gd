class_name Announcers
extends RefCounted
## The people who talk on the broadcast of the career. Two of them sit in the booth of a race.
## They talk to each other before it (RaceIntro) and after it (the big screen in the hall), have
## favorites, know everybody's form and bet on who wins. What is written large after a race
## comes from here too. All words are in data/tv_lines.json and data/tv_booth.json.
##
## What they say goes by how famous somebody is, 0 to 100. Nobody ever sees that number, and
## it changes nothing but the words.

const LINES := "res://data/tv_lines.json"
const TALKS := "res://data/tv_booth.json"
const BOOTHS := [["Duke", "Roxy"], ["Finch", "Sal"]]
## From how much fame on somebody is a big name, and up to where nobody expects them to win.
const FAMOUS := 65.0
const UNKNOWN := 30.0
## The champion everybody would pay to see lose. These two never bet on him.
const VILLAIN := Career.CHAMPION
const AGAINST: Array[String] = ["Duke", "Sal"]
## The player is new until this.
const NOTICED := 12.0
## How famous the player has to be before each of them makes them a favorite.
const TAKES_TO := {"Sal": 10.0, "Duke": 30.0, "Roxy": 55.0, "Finch": 75.0}
## How famous the best known are at the start. The others are somewhere in between.
const KNOWN := {Career.CHAMPION: 95.0, "zeus_01": 88.0, "nike_01": 80.0, "orion_01": 72.0, "ares_01": 68.0, "artemis_01": 62.0, "hermes_01": 58.0}
const OTHERS := Vector2(12.0, 48.0)
## What a race does for it: a win, the podium, the first ten, anything else, a wreck. In the
## bigger cups it is more, and the more famous somebody is, the less is still to gain.
const GAINS := [7.0, 3.5, 1.5, -0.6, -1.5]
const CUP_WORTH := {"dirt": 0.7, "frost": 0.8, "neon": 1.0, "middle_1": 1.2, "middle_2": 1.4, "top": 2.0}
const CUP_WON := 8.0
const DUEL := 2.0
## For the player, for each ship they take out from the second on.
const TAKEN_OUT := 1.0
## How many of somebody's last races are remembered.
const MEMORY := 30
## How often they say that somebody had a good day or a bad one, and the places that show it.
const DAYS_TOLD := 0.3
const GOOD_DAY := 6
const BAD_DAY := 14
## This far down is a bad race.
const LOW := 20

static var _lines := {}
static var _talks := {}
## What hasn't been said yet, by what it is about, so that nothing comes twice until all of it
## has been said.
static var _unsaid := {}


static func _read() -> void:
	if _lines.is_empty():
		var lines = JSON.parse_string(FileAccess.get_file_as_string(LINES))
		var talks = JSON.parse_string(FileAccess.get_file_as_string(TALKS))
		_lines = lines if lines is Dictionary else {"_": []}
		_talks = talks if talks is Dictionary else {}


# --- Who is known, and how they are doing ---

static func fame_of(id: String) -> float:
	if Career.now.fame.has(id):
		return Career.now.fame[id]
	if id == Career.YOU:
		# A career from before there was fame.
		return minf(Career.now.wins * 3.0 + Career.now.cups_won.size() * CUP_WON, 100.0)
	return KNOWN.get(id, lerpf(OTHERS.x, OTHERS.y, float(hash(id) % 1000) / 1000.0))


## Whether the big screen in the hall is about the player at all: once they are famous, or for a
## race that they came in first in as somebody nobody knows.
static func shows_you(won: bool) -> bool:
	return won or fame_of(Career.YOU) >= UNKNOWN


static func _add_fame(id: String, much: float) -> void:
	var has := fame_of(id)
	Career.now.fame[id] = clampf(has + (much * (1.0 - has / 125.0) if much > 0.0 else much), 0.0, 100.0)


## Notes down how a race of a cup went for everybody. `order` has those who finished.
static func note_race(cup: String, order: Array, taken_out: int, cup_winner := "") -> void:
	var worth: float = CUP_WORTH.get(cup, 1.0)
	for id: String in [Career.YOU] + Fleet.racers():
		if id in Career.race.get("out", []):
			continue
		var place := order.find(id) + 1
		var form: Array = Career.now.form.get(id, [])
		form.append(place)
		Career.now.form[id] = form.slice(-MEMORY)
		_add_fame(id, GAINS[4 if place == 0 else 0 if place == 1 else 1 if place <= 3 else 2 if place <= 10 else 3] * worth)
	if taken_out > 1:
		_add_fame(Career.YOU, (taken_out - 1) * TAKEN_OUT)
	if cup_winner:
		_add_fame(cup_winner, CUP_WON * worth)


static func note_duel(won: bool, foe: String) -> void:
	_add_fame(Career.YOU, DUEL if won else -DUEL * 0.5)
	_add_fame(foe, -DUEL * 0.5 if won else DUEL * 0.5)


## The player left a race of a cup, which is -1 among their places and no wreck. If it was the
## last one, the cup has a `winner`.
static func note_left(cup := "", winner := "") -> void:
	Career.now.form[Career.YOU] = (Career.now.form.get(Career.YOU, []) + [-1]).slice(-MEMORY)
	_add_fame(Career.YOU, GAINS[4])
	if winner:
		_add_fame(winner, CUP_WON * float(CUP_WORTH.get(cup, 1.0)))


## What there is to say about somebody's last races, as [what, how many], or nothing.
static func trend_of(id: String) -> Array:
	var form: Array = Career.now.form.get(id, [])
	var runs := {
		"hot": _run(form, func(place: int) -> bool: return place == 1),
		"podiums": _run(form, func(place: int) -> bool: return place > 0 and place <= 3),
		"wrecks": _run(form, func(place: int) -> bool: return place == 0),
		"cold": _run(form, func(place: int) -> bool: return place < 1 or place > LOW),
	}
	var least := {"hot": 2, "podiums": 3, "wrecks": 2, "cold": 3}
	for what: String in runs:
		if runs[what] >= least[what]:
			return [what, runs[what]]
	if form.size() > 3 and form[-1] > 0 and form[-1] < form[-2] and form[-2] < form[-3] and form[-3] < form[-4] and form[-1] <= LOW:
		return ["climbing", 3]
	return []


static func _run(form: Array, fits: Callable) -> int:
	var many := 0
	for i in form.size():
		if not fits.call(int(form[-1 - i])):
			break
		many += 1
	return many


# --- The booth ---

## The two who talk about the race that is on.
static func booth() -> Array:
	if not Career.race.has("booth"):
		Career.race.booth = BOOTHS.pick_random()
	return Career.race.booth


static func likes(who: String, id: String) -> bool:
	_read()
	return fame_of(id) >= TAKES_TO[who] if id == Career.YOU else id in _lines.get("_announcers", {}).get(who, [])


## Whoever in the booth has this one as a favorite, or "".
static func fan_of(id: String) -> String:
	var fans := booth().filter(func(who: String) -> bool: return likes(who, id))
	return fans.pick_random() if fans else ""


## What they call somebody. The player has a racer name, and in a career from before there were
## any they are a number.
static func call_name(id: String) -> String:
	if id != Career.YOU:
		return Career.name_of(id)
	# There is no career yet while the TV in the shed runs for somebody who hasn't begun one.
	var racer: String = Career.now.get("racer", "")
	return racer if racer else "number %s" % ShipBuild.plate(ShipBuild.number())


## Something for the big letters.
static func line(about: String, words := {}) -> String:
	_read()
	return _fill(_next(about, _lines.get(about, [])), words)


## What the two in the booth say to each other about something, as [who, what they say] in turn.
## `who` is the one of them it is about, where it is about one of them. A talk
## about a ship built at "home" doesn't fit one that was bought.
static func talk(about: String, words := {}, who := "") -> Array:
	_read()
	var here := booth()
	var bought := Career.grounded() != ""
	var fits: Array = _talks.get(about, []).filter(func(one: Dictionary) -> bool:
		return one.say[0][0] in here and (who == "" or one.get("who", "") == who) and not (bought and one.has("home")))
	var one = _next("%s %s %s %s" % [about, here[0], who, bought], fits)
	return one.say.map(func(turn: Array) -> Array: return [turn[0], _fill(turn[1], words)]) if one is Dictionary else []


static func _next(key: String, all: Array) -> Variant:
	if all.is_empty():
		return ""
	if not _unsaid.get(key):
		var left := range(all.size())
		left.shuffle()
		_unsaid[key] = left
	return all[mini(_unsaid[key].pop_back(), all.size() - 1)]


static func _fill(text: String, words: Dictionary) -> String:
	var me := call_name(Career.YOU)
	var made := text.format(words.merged({"you": me, "number": ShipBuild.plate(ShipBuild.number())}))
	# A number that begins a sentence.
	for before: String in ["! ", "? ", ". ", "\""]:
		made = made.replace(before + "number ", before + "Number ")
	return made.left(1).to_upper() + made.substr(1)


# --- Before a race ---

## What they talk about while the whole field comes past: the map, who wins it, or the season.
static func opening(map: String, planet: String) -> Array:
	var words := {"map": map, "planet": planet if planet and planet != MapList.LINER else map}
	var dice := randf()
	if Career.race.get("kind") == "duel" or dice < 0.3:
		return talk("map", words)
	if dice < 0.5 and Career.now.season_races > 1:
		var rows := Career.ranked(Career.now.points)
		var ahead := int(rows[0][1]) - int(rows[1][1])
		# It isn't about the two of them if one sits this race out.
		if ahead > 1 and not rows.slice(0, 2).any(func(row: Array) -> bool: return row[0] in Career.race.get("out", [])):
			return talk("title_race", {"name": call_name(rows[0][0]), "foe": call_name(rows[1][0]), "n": ahead})
	var here := booth().duplicate()
	here.shuffle()
	var tip := _tip_of(here[0])
	var other := _tip_of(here[1])
	Career.race.tip = {"who": here[0], "racer": tip}
	if tip != other and randf() < 0.5:
		return talk("tip_clash", {"name": call_name(tip), "foe": call_name(other)}, here[0])
	return talk("tip", {"name": call_name(tip)}, here[0])


## Whom one of them bets on: a favorite, whoever wins a lot just now, or a big name.
static func _tip_of(who: String) -> String:
	var all: Array = ([Career.YOU] + Fleet.racers()).filter(func(id: String) -> bool: return not id in Career.race.get("out", []) and (id != Career.YOU or fame_of(id) >= UNKNOWN) and not (id == VILLAIN and who in AGAINST))
	var dice := randf()
	var some := all.filter(func(id: String) -> bool: return likes(who, id)) if dice < 0.45 else []
	if dice >= 0.45 and dice < 0.75:
		some = all.filter(func(id: String) -> bool: return trend_of(id) and trend_of(id)[0] in ["hot", "podiums", "climbing"])
	if some.is_empty():
		some = all.filter(func(id: String) -> bool: return fame_of(id) >= FAMOUS)
	return (some if some else all).pick_random()


## About the one everybody came to see.
static func about_star(id: String) -> Array:
	var words := {"name": call_name(id)}
	if Career.race.get("kind") == "duel":
		return talk("star_duel", words.merged({"credits": Career.count(Career.race.stake)}))
	if id == VILLAIN and randf() < 0.75:
		return talk("star_villain" if Career.now.crown == id else "star_dethroned", words)
	var trend := trend_of(id)
	if trend and randf() < 0.45:
		return talk(trend[0], words.merged({"n": trend[1]}))
	var fan := fan_of(id)
	if fan and randf() < 0.45:
		return talk("star_fan", words, fan)
	if Career.now.points and Career.ranked(Career.now.points)[0][0] == id:
		return talk("star_leader", words)
	if Career.now.crown == id:
		return talk("star_villain" if id == VILLAIN else "star_champion", words)
	return talk("star_watch", words)


## About the player.
static func about_you() -> Array:
	var fame := fame_of(Career.YOU)
	var trend := trend_of(Career.YOU)
	if trend and randf() < 0.5:
		return talk(trend[0], {"name": call_name(Career.YOU), "n": trend[1]})
	var fan := fan_of(Career.YOU)
	if fan and randf() < 0.4:
		return talk("you_fan", {}, fan)
	if Career.now.crown == Career.YOU:
		return talk("you_champion")
	if fame < NOTICED:
		return talk("you_new" if Career.now.season == 1 else "you_unknown")
	return talk("you_star" if fame >= FAMOUS else "you_rising")


# --- After it ---

## What they say about a race of a cup that is over: two talks, about whether the bet was right,
## how the player did, who won or how many were wrecked. `result` and `order` are those of
## Career.settle().
static func looking_back(map: String, result: Dictionary, order: Array) -> Array:
	var found := []
	var words := {"map": map, "place": Hud.nth(result.place)}
	var tip: Dictionary = Career.race.get("tip", {})
	var winner: String = order[0] if order else ""
	# Somebody beat the one they all wanted to see beaten.
	var beaten: bool = winner != VILLAIN and Career.now.crown == VILLAIN and not VILLAIN in Career.race.get("out", [])
	if not shows_you(winner == Career.YOU):
		pass
	elif result.wrecked:
		found.append(talk("after_you_wreck", words))
	elif winner == Career.YOU:
		found.append(talk("you_beat_villain" if beaten and randf() < 0.6 else "after_you_won", words))
	elif result.place <= 3:
		found.append(talk("after_you_podium", words))
	else:
		found.append(talk("after_you_mid", words))
	if tip and winner and (randf() < 0.7 or found.is_empty()):
		found.append(talk("after_tip_right" if tip.racer == winner else "after_tip_wrong", {"name": call_name(tip.racer)}, tip.who))
	var lost := Racers.PLACES - order.size()
	if lost >= CareerNews.CARNAGE:
		found.append(talk("after_carnage", {"map": map, "lost": lost, "left": order.size()}))
	if winner == VILLAIN:
		found.append(talk("after_villain_won", words))
	elif winner and winner != Career.YOU and beaten and randf() < 0.4:
		found.append(talk("after_villain_lost", words))
	elif winner and winner != Career.YOU:
		var fan := fan_of(winner)
		words.name = call_name(winner)
		found.append(talk("after_fan_won", words, fan) if fan else talk("after_upset" if fame_of(winner) < UNKNOWN else "after_name_won", words))
	if randf() < DAYS_TOLD:
		found.insert(mini(1, found.size()), _about_a_day(order))
	return found.filter(func(one: Array) -> bool: return not one.is_empty()).slice(0, 2)


## Somebody they know had a good or a bad day, and it showed.
static func _about_a_day(order: Array) -> Array:
	var days: Dictionary = Career.race.get("days", {})
	var seen := days.keys().filter(func(id: String) -> bool:
		var at := order.find(id)
		return fame_of(id) >= UNKNOWN and (at >= 0 and at < GOOD_DAY if days[id] > 0.0 else at < 0 or at >= BAD_DAY))
	if seen.is_empty():
		return []
	var id: String = seen.pick_random()
	return talk("after_good_day" if days[id] > 0.0 else "after_off_day", {"name": call_name(id), "place": Hud.nth(order.find(id) + 1)})


static func after_duel(won: bool, foe: String) -> Array:
	return [talk("after_duel_won" if won else "after_duel_lost", {"foe": call_name(foe)})]
