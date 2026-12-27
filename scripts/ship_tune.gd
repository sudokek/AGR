class_name ShipTune
## How the ships differ in handling. A ship has points in six stats, and they always
## add up to 0: whatever it is better at than the plain ship, which has none, it pays for
## somewhere else. A ready-made ship has its own set, and a ship of the player's own
## adds up what its parts say. How heavy it is follows from two of them. docs/STATS.md
## lists them all.

const STATS := {"speed": "Top speed", "accel": "Acceleration", "boost": "Boost", "handling": "Handling", "strafe": "Strafe", "armor": "Armor"}
## Where a lobby doesn't allow more, no ship has more or fewer points than this in one
## stat. Anywhere else a ship of the player's own has whatever its parts add up to.
const MOST := 5
## Further than any set of parts gets in one stat, for drawing them as bars.
const FURTHEST := 10
const BASE: ShipStats = preload("res://data/apollo_01.tres")
## What one point above 0 changes, as a share of the plain ship's number.
const POINT := {
	"speed": {"fast_speed": 0.01, "balance_speed": 0.01},
	"accel": {"thrust": 0.09, "bank_push": 0.09, "punch_until": 0.018},
	"boost": {"boost_thrust": 0.11, "boost_drain": -0.07, "boost_reach": 0.035},
	"handling": {"steer_rate": 0.033, "drift_steer_rate": 0.033, "hold": 0.06, "turn_build_time": -0.06},
	"strafe": {"strafe_speed": 0.1, "strafe_build_time": -0.1, "airbrake_drag": -0.15},
	"armor": {"wall_speed_loss": -0.11, "ship_speed_loss": -0.14},
}
## The same for a point below 0. It costs less than one above gives, so that a ship with a
## weakness can still win with what it is good at.
const LESS := {
	"speed": {"fast_speed": 0.005, "balance_speed": 0.005},
	"accel": {"thrust": 0.05, "bank_push": 0.05, "punch_until": 0.01},
	"boost": {"boost_thrust": 0.05, "boost_drain": -0.02, "boost_reach": 0.015},
	"handling": {"steer_rate": 0.016, "drift_steer_rate": 0.016, "hold": 0.03, "turn_build_time": -0.05},
	"strafe": {"strafe_speed": 0.06, "strafe_build_time": -0.06, "airbrake_drag": -0.08},
	"armor": {"wall_speed_loss": -0.05, "ship_speed_loss": -0.05},
}
## What else armor does, from -5 to +5 points: the size of the energy bar, how much of the
## damage from walls and bumps gets through, how far other ships shove this one, and how far it
## shoves them. A ram on purpose hurts every ship the same, whatever its armor.
const ARMOR := {
	"energy": [800, 840, 880, 920, 960, 1000, 1080, 1170, 1280, 1420, 1600],
	"hurt": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.88, 0.78, 0.62, 0.4],
	"shoved": [1.2, 1.16, 1.12, 1.08, 1.04, 1.0, 0.92, 0.84, 0.75, 0.55, 0.3],
	"shoves": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.1, 1.2, 1.3, 1.5, 1.7],
}
## What a point past those adds to the bar, for ships of the player's own.
const PAST := {"more": 60, "less": 30}
## The damage that armor holds off.
const HURTS: Array[String] = ["hit_damage", "max_hit_damage", "bump_damage", "max_bump_damage", "scrape_damage"]

## The same for a point of weight, on top of that.
const WEIGHT := {"thrust": -0.02, "bank_push": -0.02, "punch_until": -0.004, "fast_speed": 0.002, "balance_speed": 0.002}

## The ready-made ships, matched to how they look and who flies them.
const FLEET := {
	"apollo_01": {"speed": 2, "strafe": -1, "armor": -1},
	"apollo_02": {"speed": 3, "accel": 3, "boost": 2, "armor": -1, "strafe": -3, "handling": -4},
	"ascelpius": {"strafe": 3, "handling": 2, "armor": 2, "accel": -1, "speed": -2, "boost": -4},
	"hephaestus": {"armor": 5, "handling": 3, "boost": 2, "speed": -2, "accel": -4, "strafe": -4},
	"hermes_01": {"strafe": 4, "speed": 2, "accel": 1, "handling": -1, "boost": -3, "armor": -3},
	"hermes_02": {"boost": 5, "speed": 3, "strafe": -1, "handling": -2, "accel": -5},
	"iris": {"handling": 4, "accel": 3, "strafe": 2, "boost": -4, "armor": -5},
	"zeus_01": {"speed": 4, "armor": 3, "strafe": 1, "handling": -2, "accel": -3, "boost": -3},
	"zeus_02": {"speed": 4, "boost": 3, "armor": 2, "accel": -1, "handling": -3, "strafe": -5},
	"aeolus_01": {"strafe": 5, "handling": 3, "accel": 1, "boost": -2, "speed": -3, "armor": -4},
	"ares_01": {"handling": 4, "armor": 3, "boost": 1, "strafe": -2, "speed": -3, "accel": -3},
	"artemis_01": {"speed": 3, "strafe": 2, "boost": 1, "accel": -1, "armor": -5},
	"athena_01": {"boost": 3, "armor": 3, "strafe": 2, "accel": -2, "speed": -3, "handling": -3},
	"atlas_01": {"boost": 5, "armor": 4, "speed": 1, "accel": -2, "strafe": -3, "handling": -5},
	"boreas_01": {"handling": 4, "speed": 2, "strafe": 2, "armor": -1, "accel": -3, "boost": -4},
	"chronos_01": {"accel": 5, "speed": 3, "handling": 1, "boost": -2, "armor": -2, "strafe": -5},
	"demeter_01": {"boost": 3, "handling": 2, "armor": 2, "accel": 1, "speed": -4, "strafe": -4},
	"dionysus_01": {"boost": 4, "handling": 3, "speed": 2, "strafe": -1, "accel": -4, "armor": -4},
	"eos_01": {"accel": 4, "speed": 2, "handling": 2, "boost": -3, "armor": -5},
	"hades_01": {"armor": 3, "speed": 2, "boost": 2, "strafe": -3, "accel": -4},
	"hecate_01": {"handling": 3, "strafe": 3, "boost": 1, "speed": -2, "armor": -5},
	"helios_01": {"speed": 3, "boost": 3, "strafe": 2, "handling": -4, "armor": -4},
	"icarus_01": {"speed": 3, "boost": 3, "handling": 3, "accel": -1, "strafe": -3, "armor": -5},
	"medusa_01": {"boost": 5, "speed": 3, "accel": 1, "handling": -1, "strafe": -4, "armor": -4},
	"nemesis_01": {"speed": 5, "handling": 3, "boost": -1, "strafe": -1, "accel": -2, "armor": -4},
	"nike_01": {"accel": 5, "handling": 4, "speed": -1, "strafe": -1, "boost": -3, "armor": -4},
	"orion_01": {"handling": 5, "speed": 3, "accel": 3, "boost": -1, "strafe": -5, "armor": -5},
	"pan_01": {"boost": 3, "armor": 3, "handling": 1, "strafe": -1, "accel": -2, "speed": -4},
	"pegasus_01": {"boost": 3, "handling": 3, "accel": 1, "speed": -3, "armor": -4},
	"poseidon_01": {"speed": 4, "boost": 2, "armor": 2, "strafe": 1, "handling": -4, "accel": -5},
	"selene_01": {"handling": 3, "strafe": 3, "speed": 2, "boost": 1, "armor": -4, "accel": -5},
	"triton_01": {"speed": 5, "armor": 4, "handling": 1, "boost": -2, "accel": -3, "strafe": -5},
}

## What each part of a ship of the player's own brings, by slot.
const PARTS := {
	"body": {
		"slim": {"speed": 1, "armor": -1},
		"barrel": {"boost": 1, "handling": -1},
		"wide_deck": {"strafe": 1, "speed": -1},
		"wasp_waist": {"handling": 1, "armor": -1},
		"hunchback": {"armor": 1, "strafe": -1},
		"side_pods": {"armor": 2, "accel": -1, "speed": -1},
		"twin_hull": {"strafe": 1, "armor": 1, "boost": -1, "handling": -1},
		"stripped_frame": {"accel": 2, "armor": -2},
	},
	"nose": {
		"dart": {"speed": 1, "strafe": -1},
		"needle": {"speed": 2, "handling": -1, "armor": -1},
		"hammerhead": {"handling": 1, "speed": -1},
		"shovel": {"armor": 1, "speed": -1},
		"fork": {"strafe": 1, "armor": -1},
		"open_intake": {"boost": 1, "armor": -1},
		"beak": {"handling": 1, "boost": -1},
		"bullet": {"armor": 1, "handling": -1},
	},
	"cockpit": {
		"bubble": {"handling": 1, "armor": -1},
		"visor": {"speed": 1, "accel": -1},
		"greenhouse": {"handling": 1, "speed": -1},
		"dome": {"strafe": 1, "boost": -1},
		"tandem": {"boost": 1, "accel": -1},
		"twin_bubbles": {"strafe": 1, "speed": -1},
		"armoured": {"armor": 2, "accel": -1, "handling": -1},
		"wedge": {"accel": 1, "strafe": -1},
	},
	"engine": {
		"barrel": {"accel": 1, "boost": -1},
		"spike": {"speed": 2, "accel": -2},
		"cluster": {"boost": 2, "handling": -2},
		"ring": {"speed": 1, "boost": 1, "accel": -1, "armor": -1},
		"rotor": {"accel": 2, "speed": -2},
		"radial": {"armor": 1, "accel": 1, "boost": -1, "speed": -1},
		"slab": {"strafe": 2, "accel": -1, "boost": -1},
		"cage": {"boost": 2, "armor": -2},
		"fan": {"accel": 1, "handling": 1, "speed": -2},
		"scoop": {"speed": 1, "accel": -1},
		"claws": {"accel": 2, "strafe": -1, "armor": -1},
		"coil": {"boost": 2, "speed": -1, "accel": -1},
		"hot_rod": {"accel": 2, "handling": -2},
		"disc": {"handling": 2, "speed": -1, "boost": -1},
	},
	"mount": {
		"side_by_side": {"armor": 1, "handling": -1},
		"straight_arms": {"handling": 1, "armor": -1},
		"swept_arms": {"speed": 1, "handling": -1},
		"wingtips": {"strafe": 2, "armor": -2},
		"on_its_back": {"accel": 1, "strafe": -1},
		"stacked": {"accel": 2, "speed": -1, "handling": -1},
		"out_front": {"handling": 2, "armor": -1, "boost": -1},
		"one_big_one": {"boost": 2, "strafe": -2},
	},
	"wings": {
		"drooping": {"handling": 1, "accel": -1},
		"upturned": {"strafe": 1, "handling": -1},
		"swept_back": {"speed": 1, "strafe": -1},
		"swept_forward": {"handling": 1, "strafe": 1, "speed": -1, "armor": -1},
		"double": {"handling": 2, "speed": -2},
		"box": {"armor": 1, "speed": -1},
		"stub_fins": {"speed": 1, "accel": 1, "handling": -2},
		"tall_tails": {"strafe": 1, "boost": 1, "accel": -1, "armor": -1},
	},
}

## Ships with the same points share their numbers.
static var _made := {}


## The points of a ship, as ShipBuild describes it, for every stat. `capped` keeps them
## within MOST, as a lobby does that doesn't allow more.
static func points_of(choice: Dictionary, capped := false) -> Dictionary:
	var sum := {}
	for stat: String in STATS:
		sum[stat] = 0
	if Fleet.has(choice.get("ship", "")):
		sum.merge(FLEET.get(choice.ship, {}), true)
		return sum
	for slot: String in PARTS:
		var gives := part(slot, choice.get(slot, ""))
		for stat: String in gives:
			sum[stat] += gives[stat]
		if is_used(choice, slot):
			var less := Career.used_loses(slot, choice.get(slot, ""))
			if less:
				sum[less] -= 1
	return in_bounds(sum) if capped else sum


static func part(slot: String, id: String) -> Dictionary:
	return PARTS[slot].get(id, {})


## Whether a ship's part is a used one. Only a ship of the career has any, see Career.USED.
static func is_used(choice: Dictionary, slot: String) -> bool:
	return choice.get(slot, "") in choice.get("used", {}).get(slot, [])


## The same points with none past MOST: what is over goes to where there is least, and
## the other way round, so that the sum stays 0.
static func in_bounds(points: Dictionary) -> Dictionary:
	var sum := points.duplicate()
	for way: int in [1, -1]:
		for stat: String in STATS:
			while sum[stat] * way > MOST:
				sum[stat] -= way
				var ends := sum.keys()
				ends.sort_custom(func(a: String, b: String) -> bool: return sum[a] * way < sum[b] * way)
				sum[ends[0]] += way
	return sum


## Whether any of these points is past MOST.
static func is_past(points: Dictionary) -> bool:
	return STATS.keys().any(func(stat: String) -> bool: return absi(points[stat]) > MOST)


## How heavy a ship with these points is: armor weighs, and whatever gets off the line
## quickly is light. The plain ship is in the middle, with 0.
static func weight_of(points: Dictionary) -> int:
	return roundi((points.armor - points.accel) * 0.5)


## One of the rows of ARMOR for this many points.
static func armor(what: String, points: int) -> float:
	var row: Array = ARMOR[what]
	var past := points - clampi(points, -MOST, MOST)
	var more: int = past * (PAST.more if past > 0 else PAST.less) if what == "energy" else 0
	return float(row[clampi(points + MOST, 0, row.size() - 1)]) + more


## The numbers a ship drives by.
static func stats_for(choice: Dictionary, capped := false) -> ShipStats:
	return stats_from(points_of(choice, capped))


static func stats_from(points: Dictionary) -> ShipStats:
	var key := str(points)
	if not _made.has(key):
		var stats: ShipStats = BASE.duplicate()
		for stat: String in points:
			var gives: Dictionary = POINT[stat] if points[stat] > 0 else LESS[stat]
			for number: String in gives:
				# Nothing is ever free, however many points a ship of the player's own has.
				stats.set(number, BASE.get(number) * maxf(1.0 + gives[number] * points[stat], 0.1))
		stats.max_energy = armor("energy", points.armor)
		# A boost and a green strip take and give the same share of every ship's bar.
		stats.boost_drain *= stats.max_energy / BASE.max_energy
		stats.recharge_rate *= stats.max_energy / BASE.max_energy
		for number in HURTS:
			stats.set(number, BASE.get(number) * armor("hurt", points.armor))
		stats.shoved = armor("shoved", points.armor)
		stats.shoves = armor("shoves", points.armor)
		stats.weight = weight_of(points)
		for number: String in WEIGHT:
			stats.set(number, stats.get(number) * (1.0 + WEIGHT[number] * stats.weight))
		_made[key] = stats
	return _made[key]


## The slowest ship there could be, slower than any real one: with the least of
## everything that parts can add up to, and with the most armor, as that weighs.
static func slowest() -> ShipStats:
	var points := {}
	for stat: String in STATS:
		points[stat] = 0
		for slot: String in PARTS:
			var gives: Array = PARTS[slot].values().map(func(part_gives: Dictionary) -> int: return part_gives.get(stat, 0))
			points[stat] += gives.max() if stat == "armor" else gives.min()
	return stats_from(points)


## A part's points in words, such as "+2 Boost, -2 Armor".
static func words(points: Dictionary) -> String:
	var bits := []
	for stat: String in points:
		if points[stat]:
			bits.append("%+d %s" % [points[stat], STATS[stat]])
	return ", ".join(bits) if bits else "No change"
