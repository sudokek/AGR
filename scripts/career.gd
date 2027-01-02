class_name Career
## The player's career: money, the ship they build, the cups of a season and everybody's
## points. It is one file, saved after everything that changes it. The screens are
## CareerHub's, and a race asks here for its ship, its rivals and what it pays.
## docs/CAMPAIGN.md has what it is meant to become.

const PATH := "user://career.json"
const SCREEN := "res://scenes/career.tscn"
## What the ship of the career is called where ships go by an id.
const SHIP := "career"
## Who the player is in a table of points.
const YOU := "you"
## The reigning champion when a career begins: the one everybody pays to see lose.
const CHAMPION := "nemesis_01"
## What a ship is called until its pilot has a name.
const UNNAMED := "Runt"
const START_MONEY := 1000
## What parts cost, by how many points the best thing about them is. The old ones at home, which
## the first ship is put together from, take whatever money there is, see build_first().
const PART_PRICES := {1: 2000, 2: 3500}
## What a racer's ship costs: about 15,000 for its parts and 10,000 for the core that makes it
## run, which is never sold alone.
const RACER_SHIP_PRICE := 25000
## The most steps of an upgrade, and what each costs.
const STEPS := 5
const STEP_PRICES := [400, 700, 1200, 2000, 3200]
## What each step changes, as a share of the ship's number without upgrades. All of them
## together take about 20 seconds off a lap of 2:00: a ship with everything, driven well,
## passes the worst ones a second time around the end of the third lap.
const STEP := {
	"speed": {"fast_speed": 0.04, "balance_speed": 0.04},
	"accel": {"thrust": 0.1, "bank_push": 0.1},
	"boost": {"boost_thrust": 0.05, "boost_drain": -0.05},
	"handling": {"steer_rate": 0.04, "drift_steer_rate": 0.04, "hold": 0.04},
	"strafe": {"strafe_speed": 0.06, "strafe_build_time": -0.06},
	"armor": {"hit_damage": -0.06, "max_hit_damage": -0.06, "bump_damage": -0.06, "max_bump_damage": -0.06, "scrape_damage": -0.06, "wall_speed_loss": -0.06},
}
## The same in words.
const STEP_WORDS := {"speed": "4% more top speed", "accel": "10% more push", "boost": "5% more boost for 5% less energy", "handling": "4% tighter corners", "strafe": "6% faster strafing", "armor": "6% less damage"}
## Repairs, as shares of what winning the race pays that the damage is from: for a whole bar of
## energy lost to hits, not to boosting, and for a wreck. The first bit is free, see FREE_REPAIR.
const REPAIR := 0.4
const WRECK := 0.5
## What the crew fixes for free after every race, in hundredths of the bar.
const FREE_REPAIR := 25.0
## What the ship's parts are worth changes both: less than that for cheap ones, more for dear
## ones. A ship without any worth would pay the first share, and this many credits of parts add
## a whole one.
const WORTH := {"least": 0.7, "whole": 165000.0}
## The parts of a racer's ship, without its core.
const RACER_PARTS := 15000
## A ship that wasn't repaired never starts with less of its bar than this.
const LEAST_ENERGY := 0.5
## Extra for the fastest lap of the race, for no damage at all, and for each racer the
## player's own hit finished off.
const FASTEST_LAP := 150
const CLEAN_RACE := 100
const TAKEN_OUT := 200
const BEAT_RIVAL := 125
## A driver challenges the player to a duel after this share of the races, for this share of
## what the winner of a race gets in the best cup so far.
const DUEL_CHANCE := 0.35
const DUEL_STAKE := 0.5
## The same share for the duel at the end of a cup. Both are the most there is to bet.
const LAST_DUEL_STAKE := 1.0
## The bets to choose from, as shares of the most. The other one always bets the same.
const BETS := [0.25, 0.5, 0.75, 1.0]
## What a duel can be about: any race, a cup they won, or one the player won ahead of them. In
## DriverLines it is the moment they ask at.
const DUELS := ["duel", "cup_won", "cup_lost"]
## Used parts in the shop of the hall. price: the share of the new one's. change: how many of the
## seven on offer, one for each slot, are other ones after a race. A used part keeps what it is good
## at and is a point worse at what it is worst at. loses: what that is for one without a weakness.
const USED := {"price": 0.5, "change": 2, "loses": {"nose": "speed", "engine": "accel", "cockpit": "boost", "wings": "handling", "mount": "strafe", "body": "armor"}}
## Better parts. Only the career has them: everywhere else all parts are plain ones. The player
## can pay a part they have up from one grade to the next, and it is better on all their ships.
## See ShipTune.graded(). An extra has none, or a ship without one could never be as good.
const GRADES := ["", "Tuned", "Race", "Master"]
## What each grade costs, from the one before it.
const GRADE_PRICES := [0, 2250, 4500, 9000]
## Now and then the hall sells one that is better already, by its grade. more: what it costs on top
## of the plain one, which is less than paying it up. from: the first cup it turns up in, and it
## goes on after that. chance: how many of the parts on offer are one.
const RARE := {2: {"more": 3750, "from": "neon", "chance": 0.125}, 3: {"more": 9000, "from": "middle_2", "chance": 0.04}}
## What another ship costs, which is its GravCore, and how many there is room for. The core is
## the heart of a ship: it is what makes it float. The ship starts as a copy of the one
## the player flies, without its upgrades. Parts are bought once and fit all of them.
const SHIP_PRICE := 10000
const MOST_SHIPS := 4
## How many messages from drivers are kept.
const MOST_MESSAGES := 3
## The first so many of a cup get a share of its prize.
const CUP_PAYS := 8
## Points for the season and the cup, first to sixteenth.
## How many have a good day in a race of a cup and how many a bad one, and how much that is, as skill.
const DAYS := 3
const DAY := 0.08
const POINTS := [30, 25, 21, 18, 16, 14, 12, 10, 8, 7, 6, 5, 4, 3, 2, 1]

## The learning races come first and in this order. Then they stay, as races without a fee.
## `teaches` are the lessons of each, see RuntSchool.
const RUNTS := [
	{"name": "First Laps", "track": "viridian_speedway", "prize": 400, "teaches": ["throttle", "steer", "strafe", "brake"]},
	{"name": "Full Bar", "track": "track_01", "prize": 400, "teaches": ["energy", "boost", "drift"]},
	{"name": "Off the Ground", "track": "scorch", "prize": 400, "teaches": ["jump", "land", "ground"]},
]
## What a new career switches on in the settings until those are done: the controls on the race
## screen and the steering help.
const SHOWN_FIRST := ["hints", "steer_help"]
## Every cup of a season. `prize` is what the winner of a race gets, `cup` what the winner
## of the whole cup gets on top. `steps` is how many upgrades the best of the others have
## by then in their first season. The worst have none. The more a cup is worth, the harder
## its maps are, see "difficulty" in the map files, and each cup gets harder as it goes on.
## `maps` are those a cup may race on, easiest first, and `races` how many of them a career
## draws, see _draw_maps. `last` is always there, as the last race.
const CUPS := [
	{"id": "dirt", "name": "Dirt Cup", "size": "Small", "fee": 500, "prize": 1000, "cup": 4000, "steps": 0, "races": 3, "maps": ["liner", "meltdown", "dust_devil", "undertow", "backwater"]},
	{"id": "frost", "name": "Frost Cup", "size": "Small", "fee": 1500, "prize": 1400, "cup": 6000, "steps": 4, "races": 3, "maps": ["overgrowth", "joyride", "whiteout", "dead_fleet", "deep_freeze", "avalanche"]},
	{"id": "neon", "name": "Neon Cup", "size": "Small", "fee": 3000, "prize": 1800, "cup": 8000, "steps": 8, "races": 3, "maps": ["night_bloom", "full_circle", "dead_quiet", "prism", "caldera", "redline"]},
	{"id": "middle_1", "name": "Tide Cup", "size": "Middle", "fee": 6000, "prize": 2400, "cup": 12000, "steps": 13, "races": 4, "maps": ["low_tide", "downpour", "high_orbit", "motherlode", "cliffside"]},
	{"id": "middle_2", "name": "Titan Cup", "size": "Middle", "fee": 10000, "prize": 3200, "cup": 16000, "steps": 18, "races": 4, "maps": ["cloudbreak", "ghost_line", "thunderhead", "breakwater", "icebound"]},
	{"id": "top", "name": "Galactic Grand Prix", "size": "Top", "fee": 20000, "prize": 4500, "cup": 40000, "steps": 24, "races": 5, "maps": ["open_cut", "caustic", "highbough", "rootbound", "fire_and_ice", "force_twelve"], "last": "force_twelve"},
]
## What the cups were before careers drew their maps. One that is in a cup from then, or has raced
## it this season, keeps it as it was until the season is over.
const MAPS_BEFORE := {
	"dirt": ["dust_devil", "backwater", "caldera"],
	"frost": ["whiteout", "avalanche", "deep_freeze"],
	"neon": ["downpour", "redline", "prism"],
	"middle_1": ["low_tide", "dead_fleet", "breakwater", "caustic"],
	"middle_2": ["night_bloom", "icebound", "cliffside", "thunderhead"],
	"top": ["motherlode", "open_cut", "rootbound", "highbough", "force_twelve"],
}

## The whole career as it is saved, or empty without one.
static var now := {}
## The race the player is in or about to be in: {kind, name, track, prize, cup}, and for a
## duel also {racer, stake}. Empty outside the career.
static var race := {}
## What came of the last cup, for the screen to say once.
static var news := ""
## What the last race changed about the player's money, for the screen to say once.
static var earned := 0
static var _read := false
## Numbers already worked out for ships with upgrades.
static var _made := {}
## The racers from worst to best, by how they drive.
static var _by_skill := []


## Reads the career from its file, once. False if there is none.
static func open() -> bool:
	if not _read:
		_read = true
		var data: Dictionary = Saves.career_in(PATH)
		if data.is_empty():
			# The file is broken or gone: keep the broken one, and go on from the newest good copy.
			# That can be a new file that was cut off right before it took the place of the old one.
			if FileAccess.file_exists(PATH):
				DirAccess.copy_absolute(PATH, PATH + ".broken")
			for copy: String in [PATH + ".new"] + Saves.careers():
				if data.is_empty():
					data = Saves.career_in(copy)
		if data:
			now = _fresh().merged(data, true)
			if not data.has("pilot") and data.ship is Dictionary:
				now.pilot = Portraits.pilot_of(data.ship)
			# From before these were kept.
			if not data.has("cup_wins"):
				now.cup_wins = now.wins
			if not data.has("crown") and _number(data.get("champion")) > 0:
				now.crown = YOU
			# From before there were 44 racers: a cup that has begun goes on with those who are in it,
			# and the twelve new ones are all in the next.
			if not data.has("cup_out"):
				now.cup_out = Fleet.NEWEST.duplicate()
			_tidy()
			# From before careers drew their maps. Kept at once, so that they stay the same.
			if not data.has("maps"):
				save()
	# A logo that was changed in the Logo Designer changes on the ships too.
	if now:
		for ship: Dictionary in [now.ship] + now.hangar.map(func(one: Dictionary) -> Dictionary: return one.ship):
			if ship.get("logos"):
				ship.logos = ShipLogos.follow(ship.logos)
	return not now.is_empty()


## JSON has no whole numbers, and a file can be changed by hand.
static func _tidy() -> void:
	_mend_kinds(now, _fresh().keys())
	for key: String in ["money", "debt", "season", "runts", "cup_race", "races", "wins", "season_races", "season_wins", "champion", "cup_wins", "began"]:
		now[key] = maxi(int(now[key]), 0)
	now.season = maxi(now.season, 1)
	if now.crown != YOU and not Fleet.has(now.crown):
		now.crown = CHAMPION
	now.pilot = Portraits.pilot_of(now)
	now.woman = Portraits.is_woman(now)
	# The cups aren't the same in every version.
	_draw_maps()
	var tracks := tracks_of(now.cup)
	if tracks.is_empty():
		now.cup = ""
	var known := Fleet.racers()
	now.cup_out = known.filter(func(id: String) -> bool: return id in now.cup_out).slice(0, _too_many())
	now.cup_race = clampi(now.cup_race, 0, maxi(tracks.size() - 1, 0))
	now.grid = now.grid.filter(func(id: Variant) -> bool: return id is String and (id == YOU or Fleet.has(id)) and now.grid.count(id) == 1)
	for key: String in ["points", "cup_points", "grown"]:
		for id: String in now[key]:
			now[key][id] = maxi(int(_number(now[key][id])), 0)
	now.hangar = now.hangar.filter(func(other: Variant) -> bool: return other is Dictionary)
	for one: Dictionary in [now] + now.hangar:
		# Damage from before repairs went by the race costs what it did then.
		if not one.has("mend"):
			one.mend = 300.0 if one.get("wrecked") is bool and one.wrecked else _number(one.get("missing", 0.0))
		_mend_kinds(one, ["ship", "upgrades", "missing", "mend", "wrecked"])
		one.ship = _manned(one.ship)
		one.missing = clampf(one.missing, 0.0, 100.0)
		for stat: String in ShipTune.STATS:
			one.upgrades[stat] = clampi(int(_number(one.upgrades.get(stat, 0))), 0, STEPS)
		# What is on a ship is paid for, also when it stands in for a part that is gone.
		for slot: String in ShipTune.PARTS if now.built and not is_racer_ship(one.ship) else {}:
			if not now.parts.get(slot) is Array:
				now.parts[slot] = []
			if not owns(slot, one.ship[slot]):
				now.parts[slot].append(one.ship[slot])
	for slot: String in now.used:
		now.used[slot] = now.used[slot].filter(func(id: Variant) -> bool: return id is String and owns(slot, id)) if now.used[slot] is Array else []
	for slot: String in now.market.keys():
		if not (now.market[slot] is String and ShipTune.PARTS.get(slot, {}).has(now.market[slot])):
			now.market.erase(slot)
	for slot: String in now.rare.keys():
		now.rare[slot] = int(_number(now.rare[slot]))
		if not RARE.has(now.rare[slot]) or not now.market.has(slot) or not has_grades(slot):
			now.rare.erase(slot)
	for slot: String in now.grades.keys():
		var grades: Dictionary = now.grades[slot] if now.grades[slot] is Dictionary else {}
		for id: String in grades.keys():
			grades[id] = clampi(int(_number(grades[id])), 0, GRADES.size() - 1)
			if grades[id] == 0 or not has_grades(slot) or not owns(slot, id) or is_used(slot, id):
				grades.erase(id)
		now.grades[slot] = grades
	_restock()
	if now.duel:
		var duel: Dictionary = now.duel
		now.duel = {"racer": str(duel.get("racer")), "stake": int(_number(duel.get("stake"))), "most": maxi(int(_number(duel.get("most"))), int(_number(duel.get("stake")))), "track": str(duel.get("track")), "cup": str(duel.get("cup", best_cup().id)), "about": duel.get("about")}
		if now.duel.about not in DUELS:
			now.duel.about = DUELS[0]
		if not Fleet.has(now.duel.racer) or now.duel.stake <= 0 or not FileAccess.file_exists(track_path(now.duel.track)):
			now.duel = {}
	now.headlines = now.headlines.filter(func(one: Variant) -> bool: return one is Dictionary and one.get("text") is String and one.get("track") is String)
	now.banter = now.banter.filter(func(one: Variant) -> bool: return one is Array and one.all(func(turn: Variant) -> bool: return turn is Array and turn.size() == 2 and turn[0] is String and turn[1] is String))
	for id: String in now.form.keys():
		now.form[id] = now.form[id].map(func(place: Variant) -> int: return int(_number(place))) if now.form[id] is Array else []
	for id: String in now.fame.keys():
		now.fame[id] = clampf(_number(now.fame[id]), 0.0, 100.0)
	now.messages = now.messages.filter(func(said: Variant) -> bool: return said is Array and said.size() == 2 and said[0] is String and Fleet.has(said[0]) and said[1] is String)


## Puts in a new career's value for each of these that isn't there or is the wrong kind of
## thing.
static func _mend_kinds(from: Dictionary, keys: Array) -> void:
	var fresh := _fresh()
	var numbers := [TYPE_INT, TYPE_FLOAT]
	for key: String in keys:
		var kinds := [typeof(from.get(key)), typeof(fresh[key])]
		if kinds[0] != kinds[1] and not (kinds[0] in numbers and kinds[1] in numbers):
			from[key] = fresh[key]


static func _number(value: Variant) -> float:
	return value if value is float or value is int else 0.0


static func _fresh() -> Dictionary:
	return {
		"money": START_MONEY, "debt": 0, "season": 1, "built": false, "hints": false, "steer_help": false,
		"ship": ShipBuild.clean(ShipBuild.START).merged({"ship": "custom", "name": UNNAMED, "mount": "side_by_side"}, true),
		"own_name": "", "racer": "", "head": "",
		"pilot": Portraits.MASKED, "woman": false, "parts": {}, "used": {}, "grades": {}, "market": {}, "rare": {}, "upgrades": {}, "missing": 0.0, "mend": 0.0, "wrecked": false,
		"runts": 0, "maps": {}, "cup": "", "cup_race": 0, "cup_points": {}, "cup_out": [], "grid": [], "cups_done": [], "cups_won": [], "push": "",
		"points": {}, "races": 0, "wins": 0, "season_races": 0, "season_wins": 0, "grown": {},
		"hangar": [], "duel": {}, "messages": [], "headlines": [], "banter": [], "form": {}, "fame": {}, "champion": 0, "crown": CHAMPION, "cup_wins": 0, "ended": false, "began": 0, "won_last": false,
	}


## Starts over.
static func begin() -> void:
	# They may still be on from the career before.
	var still_on := SHOWN_FIRST.filter(func(id: String) -> bool: return now.get(id, false))
	now = _fresh()
	# So that the races of one career are never taken for those of another.
	now.began = int(Time.get_unix_time_from_system())
	_read = true
	news = ""
	earned = 0
	_tidy()
	for id: String in SHOWN_FIRST:
		if id in still_on or not Settings.of(id):
			Settings.set_value(id, true)
			now[id] = true
	save()


static func save() -> void:
	var file := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if file == null:
		push_error("The career can't be saved")
		return
	file.store_string(JSON.stringify(now, "\t"))
	file.close()
	# Only a whole file takes the place of the old one. With the disk full it is cut off.
	if Saves.career_in(PATH + ".new").is_empty() or DirAccess.rename_absolute(PATH + ".new", PATH) != OK:
		push_error("The career can't be saved")


# --- The shop ---

static func price_of(slot: String, id: String) -> int:
	if slot == "extra" and id == ShipBuild.NO_EXTRA:
		return 0
	var best := 1
	for points: int in ShipTune.part(slot, id).values():
		best = maxi(best, points)
	return PART_PRICES[best]


static func owns(slot: String, id: String) -> bool:
	return slot == "extra" and id == ShipBuild.NO_EXTRA or id in now.parts.get(slot, [])


## What it costs to have the ship look like this: every part in it the player doesn't have.
## Colors are free, and all there is to change on a racer's ship.
static func cost_of(ship: Dictionary) -> int:
	var sum := 0
	for slot: String in {} if is_racer_ship(ship) else ShipTune.PARTS:
		if not owns(slot, ship[slot]):
			sum += price_of(slot, ship[slot])
	return sum


## Pays for those parts and puts everything on. False if there isn't the money. A racer's
## ship only gets its colors.
static func fit(ship: Dictionary) -> bool:
	var beside: bool = now.built and is_racer_ship(now.ship) and not is_racer_ship(ship)
	if is_racer_ship(ship) and ship.ship != now.ship.get("ship") or beside and not can_build() or not _pay(cost_of(ship)):
		return false
	_keep_parts(ship)
	if beside:
		# The racer's ship stays as it is, and waits in the hangar.
		_move_in(_manned(ship))
		return true
	now.ship = _manned(ship)
	now.built = true
	save()
	return true


## The parts of a ship are the player's from now on.
static func _keep_parts(ship: Dictionary) -> void:
	for slot: String in {} if is_racer_ship(ship) else ShipTune.PARTS:
		if not owns(slot, ship[slot]):
			if not now.parts.has(slot):
				now.parts[slot] = []
			now.parts[slot].append(ship[slot])


## Finishes the first ship, put together at home out of whichever old parts they liked. It takes
## the last of their money, whatever they picked.
static func build_first(ship: Dictionary) -> void:
	now.money = 0
	_keep_parts(ship)
	now.ship = _manned(ship)
	now.built = true
	save()


## Whether the player has said who they are, see CareerShedSign.
static func is_signed() -> bool:
	return str(now.get("racer", "")) != ""


## Says who the player is, once and for good: {pilot, woman, head, own_name, racer}. Their ship
## has the same name, unless they already gave it one.
static func sign_up(who: Dictionary) -> void:
	now.merge(who, true)
	_tidy()
	if now.racer and now.ship.name == UNNAMED:
		now.ship.name = now.racer
	save()


## What the next step of an upgrade costs, or 0 when there is none left.
static func step_price(stat: String) -> int:
	var has: int = now.upgrades.get(stat, 0)
	return STEP_PRICES[has] if has < STEPS else 0


static func buy_step(stat: String) -> bool:
	var price := step_price(stat)
	if price == 0 or not _pay(price):
		return false
	now.upgrades[stat] += 1
	save()
	return true


static func _pay(price: int) -> bool:
	if now.money < price:
		return false
	now.money -= price
	return true


# --- Used parts ---

## What this part costs used, or 0 where nobody sells it like that now.
static func used_price(slot: String, id: String) -> int:
	if now.market.get(slot, "") != id or owns(slot, id) or now.rare.has(slot):
		return 0
	return roundi(price_of(slot, id) * float(USED.get("price", 0.0)) / 10.0) * 10


## The stat a used part has a point less of, or "" if there is none.
static func used_loses(slot: String, id: String) -> String:
	var worst: String = USED.get("loses", {}).get(slot, "")
	var gives := ShipTune.part(slot, id)
	var least := 0
	for stat: String in gives if worst else {}:
		if gives[stat] < least:
			least = gives[stat]
			worst = stat
	return worst


## Whether the player has this part, but a used one.
static func is_used(slot: String, id: String) -> bool:
	return id in now.used.get(slot, [])


static func buy_used(slot: String, id: String) -> bool:
	var price := used_price(slot, id)
	if price == 0 or not _pay(price):
		return false
	for had: Dictionary in [now.parts, now.used]:
		if not had.has(slot):
			had[slot] = []
		had[slot].append(id)
	now.market.erase(slot)
	save()
	return true


## Buys a new one in place of a used part, on every ship that has it.
static func renew(slot: String, id: String) -> bool:
	if not is_used(slot, id) or not _pay(price_of(slot, id)):
		return false
	now.used[slot].erase(id)
	save()
	return true


# --- Better parts ---

## Whether the parts of a slot can be better ones at all.
static func has_grades(slot: String) -> bool:
	return slot != "extra"


static func grade_of(slot: String, id: String) -> int:
	return int(now.grades.get(slot, {}).get(id, 0))


static func _set_grade(slot: String, id: String, grade: int) -> void:
	if not now.grades.has(slot):
		now.grades[slot] = {}
	now.grades[slot][id] = grade


## What the next grade of a part the player has costs, or 0 when there is none. A used part has
## to be replaced by a new one first.
static func grade_price(slot: String, id: String) -> int:
	if not has_grades(slot):
		return 0
	var next := grade_of(slot, id) + 1
	return GRADE_PRICES[next] if owns(slot, id) and not is_used(slot, id) and next < GRADES.size() else 0


static func buy_grade(slot: String, id: String) -> bool:
	var price := grade_price(slot, id)
	if price == 0 or not _pay(price):
		return false
	_set_grade(slot, id, grade_of(slot, id) + 1)
	save()
	return true


## The grade of the part if it is the better one that the hall sells now, or 0.
static func rare_grade(slot: String, id: String) -> int:
	return now.rare.get(slot, 0) if now.market.get(slot, "") == id and not owns(slot, id) else 0


static func rare_price(slot: String, id: String) -> int:
	var grade := rare_grade(slot, id)
	return price_of(slot, id) + int(RARE[grade].more) if grade else 0


static func buy_rare(slot: String, id: String) -> bool:
	var grade := rare_grade(slot, id)
	if grade == 0 or not _pay(rare_price(slot, id)):
		return false
	if not now.parts.has(slot):
		now.parts[slot] = []
	now.parts[slot].append(id)
	_set_grade(slot, id, grade)
	now.market.erase(slot)
	now.rare.erase(slot)
	save()
	return true


## The grade of the next part on offer: mostly 0, which is a used one.
static func _luck() -> int:
	var far := CUPS.size() if now.season > 1 else CUPS.find(best_cup())
	var roll := randf()
	for grade: int in [3, 2]:
		if far >= CUPS.find(cup(RARE[grade].from)):
			roll -= RARE[grade].chance
			if roll < 0.0:
				return grade
	return 0


## Puts one part the player doesn't have on offer for each slot without one. Before that, so
## many of the others are gone.
static func _restock(gone := 0) -> void:
	if USED.is_empty():
		return
	var slots: Array = ShipTune.PARTS.keys()
	slots.shuffle()
	for i in slots.size():
		var slot: String = slots[i]
		var was: String = now.market.get(slot, "")
		if was and i >= gone and not owns(slot, was):
			continue
		var others: Array = _for_sale_used(slot).filter(func(id: String) -> bool: return id != was and not owns(slot, id))
		if others.is_empty():
			# The last one there is stays on offer. Once that is the player's too, there is none.
			if owns(slot, was):
				now.market.erase(slot)
				now.rare.erase(slot)
			continue
		now.market[slot] = others.pick_random()
		now.rare.erase(slot)
		var grade := _luck() if has_grades(slot) else 0
		if grade:
			now.rare[slot] = grade


## The parts of a slot that there can be a used one or a rare find of.
static func _for_sale_used(slot: String) -> Array:
	return ShipTune.PARTS[slot].keys().filter(func(id: String) -> bool: return slot != "extra" or id != ShipBuild.NO_EXTRA)


# --- The hangar ---

static func hangar_full() -> bool:
	return now.hangar.size() + 1 >= MOST_SHIPS


## Buys another ship and puts the player in it. The one they flew waits in the hangar with
## its upgrades and its damage.
static func buy_ship() -> bool:
	var ship := to_copy().duplicate()
	if ship.is_empty() or hangar_full() or not _pay(SHIP_PRICE):
		return false
	var called := str(ship.name).left(13).rstrip(" 0123456789")
	ship.name = "%s %d" % [called if called else "Ship", now.hangar.size() + 2]
	_move_in(ship)
	return true


## The ship made of parts that a new one is a copy of: the one the player flies, or the first
## in the hangar. Empty when they only have racers' ships.
static func to_copy() -> Dictionary:
	for one: Dictionary in [now] + now.hangar:
		if now.built and not is_racer_ship(one.ship):
			return one.ship
	return {}


## Whether a ship can be built beside the racers' ones. The first one costs what its parts
## cost, as at the start. After that there is one to copy.
static func can_build() -> bool:
	return to_copy().is_empty() and not hangar_full()


## The player gets into another ship of theirs, without upgrades.
static func _move_in(ship: Dictionary) -> void:
	var fresh := {"ship": ship, "upgrades": {}, "missing": 0.0, "mend": 0.0, "wrecked": false}
	for stat: String in ShipTune.STATS:
		fresh.upgrades[stat] = 0
	now.hangar.append(fresh)
	take_ship(now.hangar.size() - 1)


## Changes places with a ship in the hangar.
static func take_ship(index: int) -> void:
	var other: Dictionary = now.hangar[index]
	var mine := {}
	for key: String in ["ship", "upgrades", "missing", "mend", "wrecked"]:
		mine[key] = now[key]
		now[key] = other[key]
	now.hangar[index] = mine
	now.ship = _manned(now.ship)
	save()


# --- The racers' ships ---

## Whether a ship is one of the racers' ones, not one made of parts.
static func is_racer_ship(ship: Dictionary) -> bool:
	return Fleet.has(str(ship.get("ship", "")))


## Whether the player has this racer's ship, flown or in the hangar.
static func has_racer_ship(id: String) -> bool:
	return ([now] + now.hangar).any(func(one: Dictionary) -> bool: return one.ship.get("ship", "") == id)


## Buys the ship of one of the racers and puts the player in it. It is their first ship, or one
## more in the hangar. False if there isn't the money or the room, or they have it already.
static func take_racer_ship(id: String) -> bool:
	if not Fleet.has(id) or has_racer_ship(id) or now.built and hangar_full() or not _pay(RACER_SHIP_PRICE):
		return false
	var ship := _manned(ShipBuild.choice_of(id))
	if now.built:
		_move_in(ship)
		return true
	now.ship = ship
	now.built = true
	save()
	return true


## The racer whose ship the player flies, who can't race then, or "".
static func grounded() -> String:
	return now.ship.ship if is_racer_ship(now.ship) else ""


## A ship as the career keeps it, with the player's own pilot in it, whoever's ship it was. All
## of them share the list of which parts are used, as they share the parts.
static func _manned(ship: Dictionary) -> Dictionary:
	return ShipBuild.clean(ship, true).merged({"pilot": now.pilot, "used": now.used, "grades": now.grades}, true)


# --- Repairs ---

## What the parts on a ship are worth now: used ones half, better ones with what it takes to get
## them there. Its core and its upgrades don't count.
static func parts_worth(ship: Dictionary) -> int:
	if is_racer_ship(ship):
		return RACER_PARTS
	var sum := 0
	for slot: String in ShipTune.PARTS:
		var id: String = ship[slot]
		sum += roundi(price_of(slot, id) * (float(USED.price) if is_used(slot, id) else 1.0))
		for grade in grade_of(slot, id):
			sum += int(GRADE_PRICES[grade + 1])
	return sum


## How much dearer or cheaper that makes repairs.
static func worth_share(ship: Dictionary) -> float:
	return WORTH.least + parts_worth(ship) / WORTH.whole


## What it takes to have the ship whole again.
static func repair_price() -> int:
	return maxi(roundi(now.mend), 1) if now.wrecked or now.missing > 0.0 else 0


## Pays for the repairs, or for as much of them as there is money for. A wreck is fixed
## all at once or not at all.
static func repair() -> void:
	var price := repair_price()
	if price == 0 or now.wrecked and now.money < price:
		return
	var paid := mini(price, now.money)
	now.money -= paid
	_mend(float(paid) / price)


## Has it fixed now and owes the money. That adds up, and comes out of prize money.
static func repair_later() -> void:
	now.debt += repair_price()
	_mend(1.0)


static func _mend(share: float) -> void:
	now.missing *= 1.0 - share
	now.mend *= 1.0 - share
	if share >= 1.0:
		now.missing = 0.0
		now.mend = 0.0
	now.wrecked = now.wrecked and share < 1.0
	save()


## The share of its bar a ship that wasn't repaired begins the next race with.
static func energy() -> float:
	return LEAST_ENERGY if now.wrecked else maxf(1.0 - now.missing / 100.0, LEAST_ENERGY)


# --- Upgrades ---

## A ship's numbers with these steps on top.
static func tuned(stats: ShipStats, steps: Dictionary) -> ShipStats:
	var key := [stats, str(steps)]
	if not _made.has(key):
		var better: ShipStats = stats.duplicate()
		for stat: String in steps:
			for number: String in STEP[stat]:
				better.set(number, stats.get(number) * (1.0 + STEP[stat][number] * steps[stat]))
		_made[key] = better
	return _made[key]


## The steps each ship has in the race about to begin: the player's own for "", or those
## of a racer.
static func steps_of(racer: String) -> Dictionary:
	if racer == "":
		return now.upgrades
	var left: int = mini(roundi(_standing_of(racer) * cup(race.get("cup", "")).get("steps", 0)) + int(now.grown.get(racer, 0)), STEPS * STEP.size())
	# First on what the ship is good at already.
	var points := ShipTune.points_of({"ship": racer})
	var kinds: Array = STEP.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return points[a] * 10 - STEP.keys().find(a) > points[b] * 10 - STEP.keys().find(b))
	var steps := {}
	for kind: String in kinds:
		steps[kind] = left / kinds.size() + int(kinds.find(kind) < left % kinds.size())
	return steps


## How good a racer is among the others: 0 for the worst, 1 for the best.
static func _standing_of(racer: String) -> float:
	if _by_skill.is_empty():
		_by_skill = Fleet.racers()
		var skill := {}
		for id: String in _by_skill:
			skill[id] = Pilot.traits_of(Pilot.file().ships.get(id, {})).skill
		_by_skill.sort_custom(func(a: String, b: String) -> bool: return skill[a] < skill[b])
	return maxi(_by_skill.find(racer), 0) / float(_by_skill.size() - 1)


# --- Between races ---

## Which of the garages the player has between races, as GaragePlace names them. Nothing else
## decides it.
static func garage_look() -> String:
	var been: Array = [now.cup] + now.cups_done
	# A season only ends with every cup raced, also the top one.
	if now.season > 1 or now.champion > 0 or "top" in been:
		return "middle"
	return "bay" if been.any(func(id: String) -> bool: return id not in ["", "dirt"]) else "corner"


# --- Races ---

static func racing() -> bool:
	return not race.is_empty()


## Whether the ship they fly has no upgrades and no better parts on it, so that its laps count
## next to everybody else's.
static func is_plain() -> bool:
	return now.upgrades.values().all(func(steps: Variant) -> bool: return int(steps) == 0) and ShipBuild.SLOTS.keys().all(func(slot: String) -> bool: return grade_of(slot, now.ship.get(slot, "")) == 0)


static func cup(id: String) -> Dictionary:
	for one: Dictionary in CUPS:
		if one.id == id:
			return one
	return {}


## The maps this career races on in a cup, in that order.
static func tracks_of(id: String) -> Array:
	if not now.get("maps", {}).has(id):
		# Before there is a career, as on the TV in the shed.
		var one := cup(id)
		return one.maps.slice(-one.races) if one else []
	return now.maps[id]


## Draws the maps of every cup that has none yet, or that has some it can't have.
static func _draw_maps() -> void:
	var drawn := {}
	for one: Dictionary in CUPS:
		var has: Variant = now.maps.get(one.id)
		if has is Array and (has == MAPS_BEFORE[one.id] or has.size() == one.races and has.all(func(id: Variant) -> bool: return id in one.maps)):
			drawn[one.id] = has
		elif has == null and (one.id == now.cup or one.id in now.cups_done):
			drawn[one.id] = MAPS_BEFORE[one.id].duplicate()
		else:
			drawn[one.id] = _draw_from(one)
	now.maps = drawn


## So many maps of a cup, easiest first.
static func _draw_from(one: Dictionary) -> Array:
	var maps: Array = one.maps.duplicate()
	var always: Array = [one.last] if one.has("last") else []
	maps.shuffle()
	maps = always + maps.filter(func(id: String) -> bool: return not id in always)
	maps = maps.slice(0, one.races)
	return one.maps.filter(func(id: String) -> bool: return id in maps)


## What it costs to enter a cup now. Having won most races of the season makes the next
## one cheaper, or free: see _push_through.
static func fee(id: String) -> int:
	var full: int = cup(id).get("fee", 0)
	return 0 if now.push == "free" else full / 2 if now.push == "half" else full


static func enter(id: String) -> bool:
	if now.cup != "" or id in now.cups_done or not _pay(fee(id)):
		return false
	news = ""
	# Whoever wanted something about the last cup has waited long enough.
	if now.duel.get("about", DUELS[0]) != DUELS[0]:
		_drop_duel()
	now.push = ""
	now.cup_out = _draw_out()
	now.cup = id
	now.cup_race = 0
	now.cup_points = {}
	save()
	return true


## How many racers there is no room for in a race with the player.
static func _too_many() -> int:
	return maxi(Fleet.racers().size() - (Racers.PLACES - 1), 0)


## Who sits out the cup that is about to begin. The same ones are out of all of its races, so that
## the points are fair. The rival and the champion are always in it, and so is whoever sat out the
## cup before.
static func _draw_out() -> Array:
	var out := [grounded()] if grounded() else []
	var stay: Array = [rival(), now.crown] + now.cup_out
	var others := Fleet.racers().filter(func(id: String) -> bool: return not id in stay and not id in out)
	others.shuffle()
	return out + others.slice(0, _too_many() - out.size())


## Who isn't in a race. It is always whoever's ship the player flies. In a cup it is those who sit
## it out, and anywhere else other ones every time, but never the rival.
static func _sits_out(in_cup: bool) -> Array:
	var out: Array = now.cup_out.duplicate() if in_cup else []
	if grounded() and not grounded() in out:
		# The player changed ships in the middle of a cup, so one who sat out comes in.
		if out.size() >= _too_many():
			out.pop_front()
		out.append(grounded())
	var others := Fleet.racers().filter(func(id: String) -> bool: return id != rival() and not id in out)
	others.shuffle()
	return out + others.slice(0, maxi(_too_many() - out.size(), 0))


## Makes this the race to be driven: the next one of the cup the player is in, or a race
## without a fee by its number.
static func line_up(small := -1) -> void:
	if small >= 0:
		var runt: Dictionary = RUNTS[small]
		race = {"kind": "small", "number": small, "cup": "", "name": runt.name, "track": runt.track, "prize": runt.prize, "teaches": runt.teaches if small >= now.runts else [], "out": _sits_out(false)}
		return
	var one := cup(now.cup)
	race = {"kind": "cup", "number": now.cup_race, "cup": now.cup, "name": "%s, race %d of %d" % [one.name, now.cup_race + 1, tracks_of(one.id).size()], "track": tracks_of(one.id)[now.cup_race], "prize": one.prize, "teaches": [], "out": _sits_out(true), "grid": now.grid.duplicate(), "days": _days()}


## Who has a good day in the next race and who a bad one, as what that adds to their skill. Nobody
## says so before it. The same for the same race, also after leaving it.
static func _days() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([now.began, now.races, now.cup_race])
	var ids := Fleet.racers().filter(func(id: String) -> bool: return id != CHAMPION and not id in now.cup_out)
	var days := {}
	for i in mini(DAYS * 2, ids.size()):
		days[ids.pop_at(rng.randi() % ids.size())] = DAY if i < DAYS else -DAY
	return days


## The same for a duel that the player said yes to.
static func line_up_duel() -> void:
	var duel: Dictionary = now.duel
	var about := "Duel" if duel.get("about", DUELS[0]) == DUELS[0] else "%s duel" % cup(duel.cup).name
	race = {"kind": "duel", "number": 0, "cup": duel.cup, "name": "%s with %s for %s credits" % [about, name_of(duel.racer), count(duel.stake)], "track": duel.track, "prize": 0, "teaches": [], "racer": duel.racer, "stake": duel.stake, "out": []}


## The most valuable cup the player has been in this season, or the first one there is.
static func best_cup() -> Dictionary:
	var best: Dictionary = CUPS[0]
	for one: Dictionary in CUPS:
		if one.id == now.cup or one.id in now.cups_done:
			best = one
	return best


## What there is to bet in the duel on offer, least first.
static func bets() -> Array:
	var most: int = now.duel.get("most", now.duel.stake)
	return BETS.map(func(share: float) -> int: return maxi(roundi(most * share / 50.0) * 50, 50))


## The next higher bet, or the lowest one after the highest there is the money for.
static func change_bet() -> void:
	var some := bets()
	var next: int = some.find(int(now.duel.stake)) + 1
	now.duel.stake = some[next] if next < some.size() and some[next] <= now.money else some[0]
	save()


static func turn_down_duel() -> void:
	_drop_duel()
	save()


## Takes back a duel that wasn't raced, and what was said about it.
static func _drop_duel() -> void:
	if now.duel:
		var who: String = now.duel.racer
		now.messages = now.messages.filter(func(said: Array) -> bool: return said[0] != who)
	now.duel = {}


## Now and then somebody who came in close to the player wants to race them alone for money.
static func _challenge(order: Array) -> void:
	var stake := roundi(best_cup().prize * DUEL_STAKE / 50.0) * 50
	var at := order.find(YOU)
	if randf() > DUEL_CHANCE or stake > now.money or at < 0:
		return
	var close := range(maxi(at - 3, 0), mini(at + 4, order.size())).map(func(i: int) -> String: return order[i]).filter(func(id: String) -> bool: return id != YOU)
	if close.is_empty():
		return
	var who: String = close.pick_random()
	now.duel = {"racer": who, "stake": stake, "most": stake, "track": tracks_of(best_cup().id).pick_random(), "cup": best_cup().id, "about": "duel"}
	_message(who, "duel")


## Once a cup is over, the best driver in it apart from the player always wants a race of two on
## one of its maps: to get even with a player who won it, or to give them a chance at the winner.
static func _challenge_last(done: Dictionary) -> void:
	var first: Array = cup_ranked().slice(0, 2).map(func(row: Array) -> String: return row[0])
	var about := "cup_lost" if first[0] == YOU else "cup_won"
	first.erase(YOU)
	var stake := roundi(done.prize * LAST_DUEL_STAKE / 50.0) * 50
	now.duel = {"racer": first[0], "stake": stake, "most": stake, "track": tracks_of(done.id).pick_random(), "cup": done.id, "about": about}
	# As much of it as the player can pay, if there is that much.
	for bet: int in bets():
		now.duel.stake = bet if bet <= now.money or bet == bets()[0] else now.duel.stake
	_message(first[0], about)


static func _message(racer: String, moment: String) -> void:
	var line: String = DriverLines.of(racer, moment)
	if line:
		now.messages = now.messages.filter(func(said: Array) -> bool: return said[0] != racer)
		now.messages.push_front([racer, line])
		now.messages.resize(mini(now.messages.size(), MOST_MESSAGES))


## Out of the career's race, whatever came of it.
static func leave_race() -> void:
	race = {}


## What a place pays, of what the winner gets. Even the last gets a little.
static func prize_for(place: int, first: int) -> int:
	return roundi(first * lerpf(0.1, 1.0, pow(1.0 - (place - 1) / 31.0, 2.2)) / 5.0) * 5


## What a race comes to, as lines of [text, credits]. `result` has the place (1 to 32), harm
## (what it lost to damage, in hundredths of its energy bar), and whether it was wrecked, clean,
## had the fastest lap and beat the rival, and how many it took out.
static func bill(result: Dictionary) -> Array:
	var lines := []
	if race.kind == "duel":
		return [["You win", race.stake] if won_duel(result) else ["You lose", -race.stake]]
	if not result.wrecked:
		lines.append(["%s place" % Hud.nth(result.place), prize_for(result.place, race.prize)])
		for extra: Array in [["fastest", "Fastest lap", FASTEST_LAP], ["clean", "Clean race", CLEAN_RACE], ["beat_rival", "Beat your rival", BEAT_RIVAL]]:
			if result[extra[0]]:
				lines.append([extra[1], extra[2]])
	if result.taken_out > 0:
		lines.append(["Took out %d" % result.taken_out, TAKEN_OUT * int(result.taken_out)])
	var owed := mini(now.debt, _sum(lines))
	if owed > 0:
		lines.append(["Debt", -owed])
	return lines


static func won_duel(result: Dictionary) -> bool:
	return result.place == 1 and not result.wrecked


## A bill as one line, such as "8th place 120 + Clean race 40 = 160 credits".
static func words(lines: Array) -> String:
	var text := ""
	for line: Array in lines:
		text += "%s%s %s" % ["" if text == "" else " - " if line[1] < 0 else " + ", line[0], count(absi(line[1]))]
	return "No prize" if text == "" else text + " = %s credits" % count(_sum(lines)) if lines.size() > 1 else text + " credits"


static func _sum(lines: Array) -> int:
	var sum := 0
	for line: Array in lines:
		sum += line[1]
	return sum


## Settles a race that was driven to its end, or to the player's. `order` is the ids of all
## who are still in it, first to last, with YOU for the player, and `everybody` the same with
## those who are out at the end of it.
static func settle(result: Dictionary, order: Array, everybody: Array = []) -> void:
	var lines := bill(result)
	var before: int = now.money
	for line: Array in lines:
		if line[0] == "Debt":
			now.debt += line[1]
	now.money += _sum(lines)
	now.races += 1
	now.won_last = result.place == 1 and not result.wrecked
	if now.won_last:
		now.wins += 1
	var was: float = now.missing
	now.missing = clampf(was + maxf(minf(result.harm, 100.0) - FREE_REPAIR, 0.0), 0.0, 100.0)
	var win: float = (race.stake if race.kind == "duel" else race.prize) * worth_share(now.ship)
	now.mend = maxf(now.mend, win * WRECK) if result.wrecked else now.mend + (now.missing - was) / (100.0 - FREE_REPAIR) * REPAIR * win
	now.wrecked = now.wrecked or result.wrecked
	match race.kind:
		"small":
			_settle_small()
			now.headlines = []
			now.banter = []
		"duel":
			_settle_duel(won_duel(result))
			now.headlines = CareerNews.write(race, result, order)
			now.banter = Announcers.after_duel(won_duel(result), race.racer) if Announcers.shows_you(won_duel(result)) else []
			now.won_last = won_duel(result)
			Announcers.note_duel(won_duel(result), race.racer)
		"cup":
			_drop_duel()
			var foe := rival()
			var one := cup(now.cup)
			_settle_cup(order)
			if everybody:
				now.grid = everybody
			# Those who are out aren't in it. With both of them out nobody came in first.
			if YOU in order or foe in order:
				_message(foe, "won" if foe in order and (YOU not in order or order.find(foe) < order.find(YOU)) else "lost")
			if now.cup:
				_challenge(order)
			else:
				_challenge_last(one)
			var ended := {} if now.cup else {"name": one.name, "winner": cup_ranked()[0][0]}
			# The words are about how known everybody was before it, and about their form with it.
			now.headlines = CareerNews.write(race, result, order, ended, foe)
			now.banter = Announcers.looking_back(track_name(race.track), result, order)
			Announcers.note_race(one.id, order, result.taken_out, ended.get("winner", ""))
			now.headlines = CareerNews.with_trend(now.headlines, race, order)
	_restock(int(USED.get("change", 0)))
	earned = now.money - before
	save()


## Leaving a cup race is no points and no prize, and the ship is as it was.
static func give_up() -> void:
	earned = 0
	now.won_last = false
	match race.get("kind", ""):
		"cup":
			_drop_duel()
			var one := cup(now.cup)
			_settle_cup([])
			now.headlines = []
			now.banter = []
			if now.cup:
				Announcers.note_left()
			else:
				var winner: String = cup_ranked()[0][0]
				now.headlines = CareerNews.cup_over(race, one.name, winner)
				Announcers.note_left(one.id, winner)
				_challenge_last(one)
			save()

		"duel":
			now.money -= race.stake
			earned = -race.stake
			_settle_duel(false)
			# Nobody saw the end of it.
			now.headlines = []
			now.banter = []
			save()


static func _settle_duel(won: bool) -> void:
	news = "You %s the duel with %s: %s credits." % ["won" if won else "lost", name_of(race.racer), count(race.stake)]
	_message(race.racer, "duel_lost" if won else "duel_won")
	now.duel = {}


static func _settle_small() -> void:
	var before: int = now.runts
	now.runts = maxi(now.runts, race.number + 1)
	if before < RUNTS.size() and now.runts == RUNTS.size():
		Settings.learned(Settings.to_learn)
		for id: String in SHOWN_FIRST:
			if now[id]:
				now[id] = false
				Settings.set_value(id, false)


## Hands out the points, and after the last race the cup itself.
static func _settle_cup(order: Array) -> void:
	var one := cup(now.cup)
	now.season_races += 1
	if order and order[0] == YOU:
		now.season_wins += 1
		now.cup_wins += 1
	for i in mini(order.size(), POINTS.size()):
		for table: Dictionary in [now.points, now.cup_points]:
			table[order[i]] = table.get(order[i], 0) + POINTS[i]
	now.cup_race += 1
	if now.cup_race < tracks_of(one.id).size():
		return
	var place := cup_standing()
	var won := prize_for(place, one.cup) if place <= CUP_PAYS else 0
	now.money += won
	news = "You came %s in the %s%s." % [Hud.nth(place), one.name, " and won %s credits" % count(won) if won else ""]
	now.cups_done.append(now.cup)
	if one.size == "Top":
		now.crown = cup_ranked()[0][0]
	if place == 1:
		now.cups_won.append(now.cup)
		if one.size == "Top":
			now.champion += 1
			now.ended = true
	now.cup = ""
	now.cup_race = 0
	_push_through()


## Winning more than half of the season's races gets the player into the next cup for half,
## and nearly all of them for nothing.
static func _push_through() -> void:
	var share: float = float(now.season_wins) / maxf(now.season_races, 1.0)
	now.push = "free" if share >= 0.85 else "half" if share > 0.5 else ""


## The same for the cup the player is in, or was in last, without those who sit it out.
static func cup_ranked() -> Array:
	return ranked(now.cup_points).filter(func(row: Array) -> bool: return not row[0] in now.cup_out or now.cup_points.has(row[0]))


static func cup_standing() -> int:
	return cup_ranked().find_custom(func(row: Array) -> bool: return row[0] == YOU) + 1


## The player's place in a table of points.
static func standing(table: Dictionary) -> int:
	return ranked(table).find_custom(func(row: Array) -> bool: return row[0] == YOU) + 1


## A table of points as [racer id or YOU, points], best first, with everybody in it. The
## player comes before those with as many points, but not with none.
static func ranked(table: Dictionary) -> Array:
	var rows := [[YOU, table.get(YOU, 0)]]
	for id: String in Fleet.racers():
		rows.append([id, table.get(id, 0)])
	var worth := func(row: Array) -> float:
		return row[1] + (0.5 if row[0] == YOU and row[1] > 0 else 0.0 if row[0] == YOU else 0.1 + _standing_of(row[0]) * 0.1)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return worth.call(a) > worth.call(b))
	return rows


## Whoever is right in front of the player in the season, or right behind if they lead it.
## Before the first cup race it is somebody from the middle. Never somebody who can't race, or who
## sits out the cup the player is in.
static func rival() -> String:
	var rows := ranked(now.points).filter(func(row: Array) -> bool: return row[0] != grounded() and not (now.cup and row[0] in now.cup_out))
	var place := rows.find_custom(func(row: Array) -> bool: return row[0] == YOU) + 1
	if now.points.is_empty():
		return rows[rows.size() / 2][0]
	return rows[place - 2 if place > 1 else 1][0]


static func name_of(id: String) -> String:
	if id == YOU:
		return "YOU"
	var driver: String = Pilot.file().ships.get(id, {}).get("driver", "")
	return driver if driver else str(Fleet.all()[id].name)


static func track_name(id: String) -> String:
	var data = JSON.parse_string(FileAccess.get_file_as_string(track_path(id)))
	return data.get("name", id) if data is Dictionary else id


static func track_path(id: String) -> String:
	return "res://tracks/game/%s.json" % id


## 1234 as "1,234".
static func count(number: int) -> String:
	var text := str(absi(number))
	for at in range(text.length() - 3, 0, -3):
		text = text.insert(at, ",")
	return ("-" if number < 0 else "") + text


## Whether every cup there is has been raced or can't be, so a new season may begin.
static func season_over() -> bool:
	return now.cup == "" and CUPS.all(func(one: Dictionary) -> bool: return one.id in now.cups_done)


## The others have raced for money too: the higher they came, the more they upgrade.
static func next_season() -> void:
	var rows := ranked(now.points)
	for i in rows.size():
		if rows[i][0] != YOU:
			now.grown[rows[i][0]] = int(now.grown.get(rows[i][0], 0)) + 1 + roundi(3.0 * (1.0 - i / (rows.size() - 1.0)))
	news = ""
	now.season += 1
	now.points = {}
	now.cup_points = {}
	now.cups_done = []
	now.cups_won = []
	# Cups from before careers drew their maps get theirs now.
	for id: String in MAPS_BEFORE:
		if now.maps.get(id) == MAPS_BEFORE[id]:
			now.maps.erase(id)
	_draw_maps()
	now.season_races = 0
	now.season_wins = 0
	save()
