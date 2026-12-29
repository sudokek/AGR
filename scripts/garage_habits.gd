class_name GarageHabits
## What each of the racers does with their time in the race hall, by who they are. Some of it
## only one of them does, and the rest is shared by whoever it suits.

## What somebody does: [how often, body, hands, what they hold, what they sit on]. The body is an
## act of PilotFigure or a pose of PilotPoses, or one of these, which GarageRacers sees to:
##   work  on their own ship, beside it or on top of it
##   talk  with one of their crew
##   ship  looking their ship over
##   pace  up and down beside it
##   touch with a hand on the hull
##   under beside it, for a look at what is below
##   watch somebody else's stand
const OF := {
	# Knows everybody in the crew, and asks how they are.
	"apollo_01": [[5, "talk", "talk"], [3, "ship"], [2, "sit", "sip", "mug", "crate"], [1, "work"], [2, "talk", "sip", "mug"]],
	# Signs pictures of themself. Nobody has asked yet.
	"apollo_02": [[4, "easy", "hold", "phone"], [2, "talk", "talk"], [2, "lean"], [4, "sit", "write", "photo", "crate"], [2, "ship"], [3, "lounge", "swirl", "wine", "chair"]],
	# Goes through the medical case before every race. Knows exactly how bad smoking is.
	"ascelpius": [[4, "sit", "fiddle", "bandage", "case"], [3, "stand", "read", "book"], [2, "talk"], [1, "sit", "sip", "mug", "case"], [2, "watch", "write", "list"], [3, "sit", "smoke", "cigarette", "case"]],
	# Lets nobody else at it.
	"hephaestus": [[9, "work"], [2, "ship"], [4, "touch"], [5, "work", "lips", "cigarette"]],
	# On the phone, and never on the same spot.
	"hermes_01": [[5, "pace", "call", "phone"], [3, "talk", "talk"], [2, "pace"], [2, "pace", "hold", "sandwich"]],
	# Tells somebody that their money is on its way, or looks at who is calling and lets it ring.
	"hermes_02": [[4, "easy", "call", "phone"], [3, "lean"], [2, "easy", "toss", "coin"], [1, "talk", "talk"], [3, "easy", "hold", "phone"], [4, "lean", "smoke", "cigarette"], [2, "ship"]],
	# Drives the next track once more on a small screen.
	"iris": [[5, "sit", "pad", "pad", "crate"], [3, "tablet"], [2, "ship"], [1, "talk"], [3, "sit", "lap", "", "crate"]],
	# Has people for that. They are late.
	"zeus_01": [[4, "guard"], [3, "talk"], [3, "sit", "sip", "mug", "stool"], [3, "easy", "wrist"]],
	# Looks for rain.
	"zeus_02": [[5, "tablet"], [3, "work"], [2, "pace"], [1, "lean"], [3, "under", "hold", "light"]],
	# Sweeps a clean floor.
	"aeolus_01": [[6, "floor", "", "", "rug"], [2, "sit", "sip", "bowl", "crate"], [2, "ship"], [4, "easy", "sweep", "broom"]],
	# Inspects everything twice, and signs for it. Then a cigar.
	"ares_01": [[4, "guard"], [4, "work"], [2, "ship"], [1, "talk"], [4, "easy", "write", "clip"], [3, "easy", "smoke", "cigar"], [3, "work", "lips", "cigar"]],
	# Has picked today's racer, and watches them.
	"artemis_01": [[5, "lean"], [3, "crouch"], [2, "tablet"], [1, "ship"], [5, "watch"], [2, "easy", "fiddle"]],
	"athena_01": [[5, "easy", "write", "notebook"], [3, "sit", "write", "notebook", "stool"], [2, "tablet"], [1, "talk", "talk"], [4, "watch", "write", "notebook"]],
	# Lunch, as on every other day.
	"atlas_01": [[4, "sit", "sip", "mug", "tire"], [3, "work"], [2, "talk"], [3, "sit", "sip", "sandwich", "tire"], [3, "work", "lips", "cigarette"]],
	"boreas_01": [[4, "lean", "sip", "mug"], [4, "guard"], [2, "ship"], [3, "easy", "radio"]],
	# Winds the watch they time every lap with.
	"chronos_01": [[4, "sit", "fiddle", "watch", "stool"], [2, "easy", "hold", "watch"], [3, "work"], [2, "touch"]],
	# Does the books, what can be fixed for nothing, and the floor, as nobody is paid for it.
	"demeter_01": [[4, "work"], [3, "sit", "write", "list", "crate"], [2, "sit", "hold", "apple", "crate"], [4, "easy", "sweep", "broom"]],
	# The night was long. The crew has it. One glass, and then another one.
	"dionysus_01": [[5, "nap", "", "", "mat"], [4, "lounge", "", "", "chair"], [2, "sit", "sip", "mug", "crate"], [1, "lean"], [1, "easy", "wrist"], [5, "sit", "pour", "glass", "crates"], [3, "sit", "smoke", "joint", "crate"]],
	# A line comes to them, and has to be written down.
	"eos_01": [[4, "sit", "write", "sketch", "crate"], [2, "floor", "write", "sketch", "rug"], [1, "lean"], [2, "easy", "hold", "mug"], [2, "ship"]],
	# Has a card on them, and notes who looks tired.
	"hades_01": [[5, "guard"], [2, "easy", "hold", "card"], [2, "easy", "write", "list"], [1, "talk"], [3, "watch", "write", "list"]],
	# Shuffles, and draws one.
	"hecate_01": [[4, "sit", "cards", "deck", "crate"], [3, "lean"], [2, "easy", "cards", "deck"], [2, "ship"], [3, "watch", "cards", "deck"]],
	# Tells the crew how it will go, with both hands.
	"helios_01": [[5, "talk", "talk"], [1, "ship"], [3, "talk", "point"], [2, "lounge", "", "", "chair"], [2, "work"]],
	# Is already done getting ready.
	"icarus_01": [[4, "talk", "talk"], [2, "easy", "toss", "apple"], [2, "pace"], [3, "easy", "lap"], [1, "lounge", "", "", "chair"], [2, "ship"]],
	# Draws the next one.
	"medusa_01": [[5, "sit", "write", "sketch", "stool"], [3, "lean"], [1, "lean", "sip", "mug"], [3, "watch", "write", "sketch"], [2, "lean", "smoke", "cigarette"], [2, "work"], [3, "lounge", "swirl", "wine", "chair"]],
	# Nobody knows what he waits for. Now and then somebody is added to the list.
	"nemesis_01": [[6, "guard"], [3, "easy", "write", "list"], [1, "ship"], [4, "watch"], [3, "watch", "write", "list"]],
	# Can't sit down before a race, and it is still two hours away.
	"nike_01": [[5, "pace"], [3, "ship"], [3, "stretch"], [1, "tablet"], [4, "easy", "wrist"]],
	"orion_01": [[4, "stretch"], [3, "easy", "curl", "weight"], [2, "tablet"], [1, "talk"], [3, "easy", "lap"], [1, "easy", "radio"]],
	# Takes a break when the wrench gets too hot.
	"pan_01": [[5, "work"], [3, "sit", "toss", "wrench", "tire"], [3, "under", "hold", "light"], [2, "sit", "smoke", "joint", "tire"], [2, "sit", "sip", "beer", "tire"], [1, "nap", "", "", "mat"], [3, "work", "lips", "cigarette"]],
	# Goes through the jumps with their crew, one hand for the ship.
	"pegasus_01": [[4, "talk", "talk"], [4, "work"], [2, "stretch"], [4, "easy", "lap"]],
	# Ties knots while they think, or lights the pipe.
	"poseidon_01": [[3, "sit", "fiddle", "rope", "crate"], [3, "talk", "talk"], [3, "work"], [2, "sit", "sip", "mug", "crate"], [3, "talk", "point"], [4, "sit", "pipe", "pipe", "crate"], [2, "work", "lips", "pipe"]],
	# Pulls the gloves tight. No prints.
	"selene_01": [[4, "lean", "toss", "coin"], [2, "lean"], [1, "ship"], [3, "easy", "fiddle"], [2, "lean", "smoke", "cigarette"], [2, "work"], [2, "touch"], [3, "lounge", "swirl", "wine", "chair"]],
	# Keeps to themself. It is loud in here.
	"triton_01": [[4, "work"], [4, "floor", "", "", "rug"], [2, "sit", "sip", "mug", "crate"], [3, "under", "hold", "light"]],
	# The ship is fine. They said so once.
	"asterion_01": [[4, "sit", "", "", "barrel"], [4, "lean"], [3, "nap", "", "", "mat"], [3, "sit", "sip", "sandwich", "barrel"], [2, "ship"]],
	# Hasn't slept, and writes down what they hum.
	"azathoth_01": [[4, "sit", "sip", "mug", "crate"], [4, "sit", "write", "sketch", "crate"], [2, "lounge", "", "", "chair"], [1, "lean"], [3, "touch"], [2, "sit", "smoke", "joint", "crate"], [1, "lean", "smoke", "joint"]],
	# Goes once round the ship before every start, as with a horse.
	"bayard_01": [[5, "ship"], [3, "talk"], [2, "work"], [2, "sit", "hold", "apple", "crate"], [6, "touch"]],
	"fenrir_01": [[5, "crouch"], [3, "pace"], [2, "lean"], [2, "crouch", "fiddle", "bandage"]],
	# The same coin, and the same side.
	"gungnir_01": [[4, "easy", "toss", "coin"], [3, "lean"], [2, "tablet"], [2, "talk", "talk"], [3, "watch"], [2, "easy", "lap"], [2, "ship", "lips", "cigarette"]],
	"kanthaka_01": [[6, "stretch"], [2, "floor", "", "", "rug"], [1, "sit", "sip", "bowl", "stool"], [3, "floor", "lap", "", "rug"]],
	# Has a bill from Shoggoth. It is the ninth.
	"mjolnir_01": [[4, "talk", "talk"], [3, "easy", "curl", "weight"], [4, "sit", "read", "bill", "barrel"], [3, "work"], [1, "sit", "sip", "beer", "barrel"]],
	# Goes through the drops in their head.
	"roc_01": [[4, "guard"], [3, "stretch"], [3, "tablet"], [1, "crouch"], [4, "easy", "lap"]],
	# Too much energy to stand still.
	"seraph_01": [[4, "stretch"], [3, "talk", "talk"], [3, "pace"], [2, "easy", "lap"], [1, "talk", "point"]],
	# Writes a bill for Mjolnir, and goes over the tow chain link by link. It will be needed.
	"shoggoth_01": [[5, "work"], [3, "sit", "fiddle", "chain", "tire"], [2, "lean", "sip", "mug"], [4, "sit", "write", "bill", "tire"], [4, "work", "lips", "cigarette"]],
	# Rested before every race, as they were yesterday.
	"sleipnir_01": [[3, "sit", "sip", "bowl", "crate"], [3, "work"], [3, "ship"], [2, "touch"], [2, "easy", "wrist"]],
	# Nobody gets near it, and whoever does has to sign. The keys are all there. They count them again.
	"yaksha_01": [[6, "guard"], [3, "easy", "fiddle", "keys"], [2, "sit", "", "", "crate"], [4, "easy", "write", "clip"]],
}
## Those who like each other enough to stand around at the other one's ship. Not all of them talk.
const FRIENDS: Array[Array] = [["apollo_01", "apollo_02"], ["ascelpius", "hades_01"], ["hephaestus", "pan_01"], ["dionysus_01", "pan_01"], ["hermes_02", "hecate_01"], ["iris", "atlas_01"], ["kanthaka_01", "iris"],
	["aeolus_01", "boreas_01"], ["fenrir_01", "boreas_01"], ["seraph_01", "boreas_01"], ["chronos_01", "eos_01"], ["icarus_01", "pegasus_01"], ["poseidon_01", "triton_01"], ["bayard_01", "sleipnir_01"], ["demeter_01", "bayard_01"], ["mjolnir_01", "shoggoth_01"], ["asterion_01", "pan_01"]]
## Those who take it easy while somebody else sees to their ship.
const IDLE: Array[String] = ["lounge", "nap", "sit", "lean", "floor"]


## One of a racer's habits: {body, hands, prop, seat}.
static func pick(racer: String, rng: RandomNumberGenerator) -> Dictionary:
	var rows: Array = OF.get(racer, [[1, "stand"], [1, "ship"]])
	var all := 0
	for row: Array in rows:
		all += int(row[0])
	var at := rng.randi() % all
	for row: Array in rows:
		at -= int(row[0])
		if at < 0:
			return of_row(row)
	return of_row(rows[0])


## Whether they ever work on their own ship.
static func works(racer: String) -> bool:
	return (OF.get(racer, []) as Array).any(func(row: Array) -> bool: return row[1] == "work")


static func of_row(row: Array) -> Dictionary:
	var made := {"body": row[1], "hands": "", "prop": "", "seat": ""}
	for i in range(2, row.size()):
		made[["hands", "prop", "seat"][i - 2]] = row[i]
	return made


## Everything they may hold or sit on, to make ahead on another thread.
static func make_ahead(racer: String) -> void:
	for row: Array in OF.get(racer, []):
		var one := of_row(row)
		for id: String in [one.prop, one.seat]:
			if id and id != "wrench":
				PilotProps.mesh(id)
