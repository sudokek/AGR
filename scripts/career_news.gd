class_name CareerNews
extends RefCounted
## The headlines after a race of the career, for the big screen in the hall. Each is {text,
## track}. A newcomer is hardly worth one, and it takes more than coming 20th to get in. The
## words are the Announcers'.

const MOST := 3
## Coming in this far up is news about somebody nobody knows yet.
const NOTICED := 10
## So many wrecks in one race are news.
const CARNAGE := 8


## The headlines of the race that was just settled. `result` and `order` are those of
## Career.settle(), `race` is the race itself, `ended` the name of the cup if this was its last
## race, with its winner, and `foe` who the rival was.
static func write(race: Dictionary, result: Dictionary, order: Array, ended := {}, foe := "") -> Array:
	var said: Array[String] = []
	var map := Career.track_name(race.track)
	var fame := Announcers.fame_of(Career.YOU)
	var words := {"map": map, "place": Hud.nth(result.place), "n": result.taken_out}
	if race.kind == "duel":
		said.append(Announcers.line("duel_won" if Career.won_duel(result) else "duel_lost", words.merged({"foe": Career.name_of(race.racer)})))
		return _with(said, race.track)
	if ended:
		said.append(Announcers.line(_cup_line(ended.winner), {"cup": ended.name, "name": Announcers.call_name(ended.winner)}))
	var won: bool = result.place == 1 and not result.wrecked
	if won:
		said.append(Announcers.line("win_first" if Career.now.cup_wins == 1 else "win_you_star" if fame >= Announcers.FAMOUS else "win_you", words))
	elif order:
		var first: String = order[0]
		var fan := Announcers.fan_of(first)
		var known := Announcers.fame_of(first)
		var what := "win_star" if known >= Announcers.FAMOUS else "win_upset" if known < Announcers.UNKNOWN else "win_name"
		if first == Announcers.VILLAIN:
			what = "win_villain"
			fan = ""
		elif Career.now.crown == Announcers.VILLAIN and not Announcers.VILLAIN in race.get("out", []) and randf() < 0.3:
			what = "lost_villain"
			fan = ""
		said.append(Announcers.line("win_fan" if fan and randf() < 0.35 else what, words.merged({"name": Announcers.call_name(first), "who": fan})))
	if result.wrecked:
		if fame >= Announcers.NOTICED:
			said.append(Announcers.line("wreck", words))
	elif not won and result.place <= 3:
		said.append(Announcers.line("podium", words))
	elif not won and result.place <= NOTICED and fame < Announcers.NOTICED:
		said.append(Announcers.line("newcomer" if Career.now.season == 1 else "unknown", words))
	elif fame >= Announcers.NOTICED and result.beat_rival and foe:
		said.append(Announcers.line("rival", words.merged({"foe": Career.name_of(foe)})))
	if result.taken_out > 1:
		said.append(Announcers.line("takeout", words))
	var tip: Dictionary = race.get("tip", {})
	if tip and order:
		said.append(Announcers.line("tip_right" if tip.racer == order[0] else "tip_wrong", {"who": tip.who, "name": Announcers.call_name(tip.racer), "map": map}))
	var lost := Racers.PLACES - order.size()
	if lost >= CARNAGE:
		said.append(Announcers.line("carnage", {"map": map, "lost": lost, "left": order.size()}))
	return _with(said, race.track)


## The headline of a cup whose last race the player left.
static func cup_over(race: Dictionary, cup: String, winner: String) -> Array:
	return _with([Announcers.line(_cup_line(winner), {"cup": cup, "name": Announcers.call_name(winner)})], race.track)


static func _cup_line(winner: String) -> String:
	return "cup_you" if winner == Career.YOU else "cup_villain" if winner == Announcers.VILLAIN else "cup_name"


static func _with(said: Array[String], track: String) -> Array:
	return said.slice(0, MOST).map(func(text: String) -> Dictionary: return {"text": text, "track": track})


## The same with one more about whoever is on a run: the winner, the player or a big name.
static func with_trend(lines: Array, race: Dictionary, order: Array) -> Array:
	var some := order.slice(0, 1) + [Career.YOU]
	some.append_array(Fleet.racers().filter(func(id: String) -> bool: return Announcers.fame_of(id) >= Announcers.FAMOUS))
	for id: String in some:
		var trend := Announcers.trend_of(id)
		if trend and not id in Career.race.get("out", []) and (id != Career.YOU or Announcers.fame_of(id) >= Announcers.NOTICED or trend[0] != "cold"):
			var text := Announcers.line(trend[0], {"name": Announcers.call_name(id), "n": trend[1]})
			return lines + [{"text": text, "track": race.track}]
	return lines


## As pages for the screen, see PlaceScreen.
static func pages() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Dictionary in Career.now.headlines:
		var picture := CareerHub.PICTURES % one.track
		found.append({"headline": one.text, "picture": load(picture) if ResourceLoader.exists(picture) else null})
	# What the booth has to say comes in between.
	for i in Career.now.banter.size():
		found.insert(mini(i * 2 + 1, found.size()), {"talk": Career.now.banter[i], "picture": found[0].picture if found else null})
	return found
