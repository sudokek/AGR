class_name PlayerHabits
## What the player's own pilot does in the race hall between two races, by how the last one went
## and what it cost. They wear their helmet or mask there, so there is nothing to drink.

## [how often, body, hands, what they hold, what they sit on], as in GarageHabits.OF. The body is
## an act of PilotFigure, or one of these, which GarageWork sees to:
##   help   at the ship along with the crew
##   touch  with a hand on the hull
##   crouch low beside the ship, for a look at what is broken
##   talk   with somebody from the crew who isn't busy
const OF := {
	# First place. The crew can take it from here.
	"won": [[5, "rest", "", "", "crate"], [3, "talk", "talk"], [2, "touch"], [2, "easy"], [2, "tablet"]],
	# There is something to repair, and enough money.
	"hurt": [[4, "crouch", "hold", "light"], [3, "touch"], [3, "talk", "point"], [2, "help"], [2, "easy", "read", "bill"], [2, "think"]],
	# There isn't enough money. Reads the bill, and then reads it again.
	"broke": [[5, "sit", "read", "bill", "crate"], [3, "easy", "read", "bill"], [2, "think"], [2, "touch"], [2, "help"]],
	# Nothing is the matter. The next race is.
	"ready": [[3, "stretch"], [3, "easy", "fiddle"], [3, "sit", "lap", "", "crate"], [3, "tablet"], [2, "talk", "talk"], [2, "help"], [2, "touch"], [2, "stand"]],
}
## Seconds of one thing before the next. In the corner they are the whole crew: they work this
## long, and then have a break.
const LASTS := Vector2(24.0, 45.0)
const WORKS := Vector2(40.0, 70.0)
const BREAK := Vector2(14.0, 24.0)
## How often they are on a break already when the player comes in.
const RESTS := 0.4
## A race that was won counts as that with less damage than this (percent).
const SCRATCHES := 20.0
## What they can do on a break of their own, with nobody else there.
const ALONE: Array[String] = ["rest", "sit", "easy", "stretch", "tablet", "think", "stand"]


static func mood() -> String:
	var price := Career.repair_price()
	if Career.now.get("won_last", false) and not Career.now.wrecked and Career.now.missing < SCRATCHES and price <= int(Career.now.money):
		return "won"
	if price > 0:
		return "broke" if price > int(Career.now.money) else "hurt"
	return "ready"


## The next thing they do, and never the same twice in a row. After a while in the hall a race
## that was won is over, and the next one is on their mind.
static func next(last: String, done: int, alone: bool) -> Dictionary:
	var how := mood()
	if how == "won" and done > 2:
		how = "ready"
	var rows: Array = (OF[how] as Array).filter(func(row: Array) -> bool: return _name(row) != last and (not alone or row[1] in ALONE))
	var all := 0
	for row: Array in rows:
		all += int(row[0])
	var at := randi() % all
	for row: Array in rows:
		at -= int(row[0])
		if at < 0:
			return GarageHabits.of_row(row).merged({"name": _name(row)})
	return {}


static func _name(row: Array) -> String:
	return " ".join(row.slice(1))
