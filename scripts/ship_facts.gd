class_name ShipFacts
## What a ship's points mean on the road, for the garage: figures worked out from its
## ShipStats, and a few words on each stat. Nothing here changes how a ship drives.

## What the HUD shows for 1 m/s.
const KMH := 7.92
## The same for the speeds ShipStats has, which are before Ship.RUSH and the longer tracks:
## to the side and along the road. Times are that much shorter too.
const ASIDE := KMH * Ship.RUSH
const ALONG := ASIDE * TrackLayout.LONGER
## Where the figures on speeding up start and end, in km/h.
const QUICK := 4000.0
const FAST := 5500.0
## The seconds a run is worked out in. Small enough for the figures to hold.
const STEP := 1.0 / 120.0
## A crash into a wall at this speed sideways is the one the garage quotes.
const CRASH := 300.0
const G := 9.81

## Every line of the advanced page, under the stat it belongs to: its key, its title, how
## the figure is written, its unit, whether more of it is better (1), worse (-1) or neither
## (0), and what it says when pointed at. "kg" is up to the whole ship instead of its points,
## see ShipWeight.
const LINES := [
	["speed", "top", "Top speed", "%s", "km/h", 1, "Where the engine and the air cancel out on a long flat straight, without boost. You close in on it slowly and rarely get there."],
	["speed", "to_fast", "4,000 to 5,500 km/h", "%.1f", "s", -1, "Time from 4,000 to 5,500 km/h at full throttle on a flat straight, without boost."],
	["accel", "to_quick", "0 to 4,000 km/h", "%.1f", "s", -1, "Time from a standstill to 4,000 km/h at full throttle on a flat straight."],
	["accel", "launch", "Push off the line", "%s", "km/h/s", 1, "How much speed the engine adds each second from a standstill. It fades as the ship gets faster."],
	["boost", "kick", "Boost push", "%s", "km/h/s", 1, "Speed the boost adds each second below %s km/h. Above that it soon weakens."],
	["boost", "bar", "A full bar lasts", "%.1f", "s", 1, "How long a full energy bar keeps the boost going. It cuts out with 1% of it left."],
	["boost", "boosted", "Full bar from 4,000 km/h", "%s", "km/h", 1, "The speed a full bar of boost takes you to from 4,000 km/h on a flat straight."],
	["handling", "turn", "Turning", "%.1f", "°/s", 1, "How fast the nose comes round at full steering."],
	["handling", "drift_turn", "Turning in a drift", "%.1f", "°/s", 1, "How fast the nose comes round while drifting."],
	["handling", "turn_time", "Time to full turn", "%.2f", "s", -1, "How long a turn takes to build up from straight ahead."],
	["handling", "hold", "Holds before it slides", "%.1f", "g", 1, "The hardest turn the ship holds for as long as you like. Past that it starts to slide."],
	["strafe", "strafe", "Sideways speed", "%s", "km/h", 1, "Speed to the side with one airbrake held."],
	["strafe", "strafe_time", "Time to full strafe", "%.2f", "s", -1, "How long a strafe takes to build to full speed."],
	["strafe", "strafe_cost", "Speed lost strafing", "%.1f", "%/s", -1, "Share of your speed lost each second while one airbrake is held."],
	["armor", "energy", "Energy bar", "%s", "energy", 1, "The size of the ship's bar, which is its health and its boost fuel. Boost and green strips use and give the same share of every ship's bar."],
	["armor", "crash", "Wall hit at 300 km/h", "%.0f", "energy", -1, "Energy lost when you hit a wall at 300 km/h sideways."],
	["armor", "crash_speed", "Speed lost in that hit", "%.1f", "%", -1, "Share of your forward speed lost in the same wall hit."],
	["armor", "worst", "Most a wall can cost", "%.0f", "energy", -1, "No single crash into a wall costs more energy than this."],
	["armor", "bump", "Most a bump can cost", "%.0f", "energy", -1, "The most energy a ship that bumps into you can cost you. A ram from the side, or on boost from behind, costs up to 140 whatever your armor."],
	["armor", "shoved", "Shoved by other ships", "%.2f", "times", -1, "How far a ship of plain armor shoves you, next to the plain ship."],
	["armor", "shoves", "Shoves other ships", "%.2f", "times", 1, "How far you shove a ship of plain armor, next to the plain ship."],
	["armor", "scrape", "Scraping a wall", "%.0f", "energy/s", -1, "Energy lost each second while rubbing along a wall. Scraping alone never destroys the ship."],
	["weight", "kg", "Estimated weight", "%s", "kg", 0, "About what this ship would weigh for real with its pilot. The hull is titanium and carbon fiber, the wings are carbon fiber, and the engines have ceramic in their hottest parts. Each point of Weight makes it 7% heavier. Only for show: the ship drives by its points."],
]

## Figures of ships seen before, by their points.
static var _made := {}


## Every figure of a ship with these points, by the keys in LINES.
static func of(points: Dictionary) -> Dictionary:
	var key := str(points)
	if not _made.has(key):
		var stats := ShipTune.stats_from(_six(points))
		_made[key] = {
			"top": stats.balance_speed * ALONG,
			"to_fast": _run(stats, QUICK / ALONG, false, FAST / ALONG).time / Ship.RUSH,
			"to_quick": _run(stats, 0.0, false, QUICK / ALONG).time / Ship.RUSH,
			"launch": stats.thrust * ALONG * Ship.RUSH,
			"kick": stats.boost_thrust * ALONG * Ship.RUSH,
			"bar": (stats.max_energy - Ship.EMPTY) / stats.boost_drain / Ship.RUSH,
			"boosted": _run(stats, QUICK / ALONG, true, INF, (stats.max_energy - Ship.EMPTY) / stats.boost_drain).speed * ALONG,
			"turn": rad_to_deg(stats.steer_rate) * Ship.RUSH,
			"drift_turn": rad_to_deg(stats.drift_steer_rate) * Ship.RUSH,
			"turn_time": stats.turn_build_time / Ship.RUSH,
			"hold": stats.hold / G,
			"strafe": stats.strafe_speed * ASIDE,
			"strafe_time": stats.strafe_build_time / Ship.RUSH,
			"strafe_cost": stats.airbrake_drag * 100.0 * Ship.RUSH,
			"crash": minf(CRASH / ASIDE * stats.hit_damage, stats.max_hit_damage),
			"crash_speed": minf(CRASH / ASIDE * stats.wall_speed_loss, stats.most_wall_loss) * 100.0,
			"energy": stats.max_energy,
			"worst": stats.max_hit_damage,
			"bump": stats.max_bump_damage,
			"shoved": stats.shoved,
			"shoves": stats.shoves,
			"scrape": stats.scrape_damage * Ship.RUSH,
		}
	return _made[key]


## A figure as the garage writes it, with its unit or bare.
static func written(line: Array, value: float, with_unit := true) -> String:
	var form: String = line[3]
	var figure: String = _thousands(value) if form == "%s" else form % value
	if not with_unit:
		return figure
	# No gap before a sign.
	return figure + line[4] if line[4][0] in "°%" else "%s %s" % [figure, line[4]]


## What a line says when pointed at.
static func tip(line: Array) -> String:
	var text: String = line[6]
	return text % _thousands(ShipTune.BASE.fast_speed * ALONG) if "%s" in text else text


## A few words on a stat: what a point of it does, and what this ship gets from it.
static func about(stat: String, points: Dictionary) -> String:
	var mine := of(points)
	var plain := of({})
	var n: int = ShipTune.weight_of(points) if stat == "weight" else points[stat]
	var rule := ""
	var gets := ""
	# A point below 0 costs less than one above gives, so it says what counts for this ship.
	var up := n >= 0
	var each := "Each point" if up else "Each point below 0"
	var more := "more" if up else "less"
	var less := "less" if up else "more"
	var sooner := "sooner" if up else "later"
	var plain_gets := ""
	match stat:
		"speed":
			rule = "TOP SPEED is where the engine and the air cancel out. %s is %s%% %s, and a heavy ship gets a little on top." % [each, _share("speed", "balance_speed", up), more]
			gets = "top speed %s km/h" % _thousands(mine.top)
			plain_gets = "%s km/h" % _thousands(plain.top)
		"accel":
			rule = "ACCELERATION is how hard the engine pushes off the line. %s is %s%% %s push, and makes the ship %s." % [each, _share("accel", "thrust", up), more, "lighter" if up else "heavier"]
			gets = "0 to 4,000 km/h in %.1f s" % mine.to_quick
			plain_gets = "%.1f s" % plain.to_quick
		"boost":
			rule = "BOOST: %s makes the boost push %s%% %s, up to a speed %s%% %s, and use the bar %s%% %s." % [each.to_lower(), _share("boost", "boost_thrust", up), "harder" if up else "softer", _share("boost", "boost_reach", up), "higher" if up else "lower", _share("boost", "boost_drain", up), "slower" if up else "faster"]
			gets = "a full bar lasts %.1f s" % mine.bar
			plain_gets = "%.1f s" % plain.bar
		"handling":
			rule = "HANDLING: %s turns %s%% %s, slides in %s%% %s turns, and builds a turn %s%% %s." % [each.to_lower(), _share("handling", "steer_rate", up), "faster" if up else "slower", _share("handling", "hold", up), "harder" if up else "softer", _share("handling", "turn_build_time", up), sooner]
			gets = "it turns %.1f° a second and holds %.1f g" % [mine.turn, mine.hold]
			plain_gets = "%.1f° and %.1f g" % [plain.turn, plain.hold]
		"strafe":
			rule = "STRAFE: %s is %s%% %s speed to the side, reached %s%% %s, and strafing costs %s%% %s speed." % [each.to_lower(), _share("strafe", "strafe_speed", up), more, _share("strafe", "strafe_build_time", up), sooner, _share("strafe", "airbrake_drag", up), less]
			gets = "%s km/h to the side" % _thousands(mine.strafe)
			plain_gets = "%s km/h" % _thousands(plain.strafe)
		"armor":
			rule = "ARMOR is health and heft. More of it means a bigger energy bar, less damage from walls and bumps, and a ship that shoves others further and hardly gets shoved itself. A ram hurts every ship the same. %s also means %s%% %s speed lost at a wall." % [each, _share("armor", "wall_speed_loss", up), less]
			gets = "%s energy, and a wall hit at 300 km/h costs %d of it" % [_thousands(mine.energy), roundi(mine.crash)]
			plain_gets = "%s and %d" % [_thousands(plain.energy), roundi(plain.crash)]
		_:
			rule = "WEIGHT is half of Armor minus Acceleration, or what a ready-made ship looks like. Each point costs %s%% of the push off the line and adds %s%% top speed." % [_number(absf(ShipTune.WEIGHT.thrust) * 100.0), _number(ShipTune.WEIGHT.balance_speed * 100.0)]
			gets = "%s%% %s push and %s%% %s top speed" % [_number(absf(n * ShipTune.WEIGHT.thrust) * 100.0), "less" if n > 0 else "more", _number(absf(n * ShipTune.WEIGHT.balance_speed) * 100.0), "more" if n > 0 else "less"]
	if n == 0:
		return "%s\nThis ship has 0, like the plain ship%s" % [rule, "." if stat == "weight" else ": %s." % gets]
	return "%s\nThis ship has %+d: %s.%s" % [rule, n, gets, " The plain ship: %s." % plain_gets if plain_gets else ""]


## What a ship past ShipTune.MOST races with where that isn't allowed, in words, or "".
static func in_bounds_words(points: Dictionary) -> String:
	var six := _six(points)
	if not ShipTune.is_past(six):
		return ""
	var kept := ShipTune.in_bounds(six)
	var bits := []
	for stat: String in ShipTune.STATS:
		if kept[stat] != six[stat]:
			bits.append("%s %s" % [ShipTune.STATS[stat], "%+d" % kept[stat] if kept[stat] else "0"])
	return "Past +5 or -5. In a lobby that doesn't allow that, it races with %s." % ", ".join(bits)


## The speed after driving flat out from `from` m/s for `seconds`, or the time it takes
## to get to `until` m/s. The same sums as Ship._push on a flat straight road.
static func _run(stats: ShipStats, from: float, boosting: bool, until: float, seconds := 120.0) -> Dictionary:
	var speed := from
	var time := 0.0
	while time < seconds and speed < until:
		var pace := speed / stats.fast_speed
		var full_power := stats.air_drag * pow(stats.balance_speed, 3.0) / maxf(pace * stats.fast_speed, 1.0)
		var push := lerpf(stats.thrust * (1.0 - pace), full_power, smoothstep(stats.punch_until, stats.punch_until + 0.05, pace))
		push -= stats.air_drag * speed * speed
		if boosting:
			push += stats.boost_thrust * minf(pow(maxf(pace / stats.boost_reach, 0.1), -8.0), 1.0)
		speed += push * STEP
		time += STEP
	return {"speed": speed, "time": time}


## Only the six stats of some points, with 0 for what is missing.
static func _six(points: Dictionary) -> Dictionary:
	var six := {}
	for stat: String in ShipTune.STATS:
		six[stat] = int(points.get(stat, 0))
	if points.has("weight"):
		six.weight = int(points.weight)
	return six


## What a point of a stat above 0, or one below, does to one of the numbers, as a percentage
## without its sign.
static func _share(stat: String, number: String, above: bool) -> String:
	return _number(absf((ShipTune.POINT if above else ShipTune.LESS)[stat][number]) * 100.0)


static func _number(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0")


static func _thousands(value: float) -> String:
	var digits := str(roundi(absf(value)))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < -0.5 else "") + digits + out
