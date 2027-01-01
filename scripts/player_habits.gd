class_name PlayerHabits
## What the player's own pilot does in the race hall between two races, by how the last one went
## and what it cost. It is one thing for the whole visit: they live there, and it is no show. They
## wear their helmet or mask there, so there is nothing to drink.

## [how often, body, hands, what they hold, what they sit on], as in GarageHabits.OF. The body is
## one of those of GaragePerson.begin(), or one of these, which GarageWork sees to:
##   help   at the ship along with the crew
##   talk   with somebody from the crew who isn't busy
const OF := {
	# First place. The crew can take it from here.
	"won": [[5, "rest", "", "", "crate"], [3, "sit", "", "", "crate"], [2, "talk", "talk"], [2, "stand"], [2, "tablet"]],
	# There is something to repair, and enough money.
	"hurt": [[5, "help"], [3, "easy", "read", "bill"], [2, "think"], [2, "tablet"], [1, "talk", "talk"]],
	# There isn't enough money. Reads the bill, and then reads it again.
	"broke": [[5, "sit", "read", "bill", "crate"], [3, "easy", "read", "bill"], [2, "think"], [2, "help"]],
	# Nothing is the matter. The next race is.
	"ready": [[3, "sit", "", "", "crate"], [3, "sit", "write", "sketch", "crate"], [3, "tablet"], [3, "help"], [3, "stand"], [1, "talk", "talk"]],
}
## In the corner they are the whole crew. How often they are on a break when the player comes in,
## rather than at work.
const RESTS := 0.4
## A race that was won counts as that with less damage than this (percent).
const SCRATCHES := 20.0
## What they can do on a break of their own, with nobody else there.
const ALONE: Array[String] = ["rest", "sit", "easy", "tablet", "think", "stand"]
## What is done on the crate.
const SEATED: Array[String] = ["rest", "sit"]


static func mood() -> String:
	var price := Career.repair_price()
	if Career.now.get("won_last", false) and not Career.now.wrecked and Career.now.missing < SCRATCHES and price <= int(Career.now.money):
		return "won"
	if price > 0:
		return "broke" if price > int(Career.now.money) else "hurt"
	return "ready"


## What they do this time, other than `last`. Nobody walks over to the crate to sit down: they sit
## there when the player comes in, or not at all.
static func pick(last: String, alone: bool, may_sit := true) -> Dictionary:
	var how := mood()
	var rows: Array = (OF[how] as Array).filter(func(row: Array) -> bool: return _name(row) != last and (not alone or row[1] in ALONE) and (may_sit or row[1] not in SEATED))
	var all := 0
	for row: Array in rows:
		all += int(row[0])
	var at := randi() % all
	for row: Array in rows:
		at -= int(row[0])
		if at < 0:
			return GarageHabits.of_row(row).merged({"name": _name(row), "mood": how})
	return {}


static func _name(row: Array) -> String:
	return " ".join(row.slice(1))
