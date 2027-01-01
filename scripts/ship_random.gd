class_name ShipRandom
## Random parts and random colors for the garage. What the player made is never replaced without
## asking first.

const SURE := "Are you sure you want to randomize?\nIt'll delete what's here and replace it totally!"
## Parts are drawn again this often to get a ship that may race everywhere, see ShipTune.is_past.
const TRIES := 60


## The same ship put together from random parts.
static func parts(choice: Dictionary) -> Dictionary:
	var made := choice.duplicate()
	for i in TRIES:
		for slot: String in ShipBuild.SLOTS:
			made[slot] = (ShipBuild.SLOTS[slot] as Dictionary).keys().pick_random()
		# Half of them have nothing on top.
		if randf() < 0.5:
			made.extra = ShipBuild.NO_EXTRA
		if only(made, ShipBuild.SLOTS.keys()) != only(choice, ShipBuild.SLOTS.keys()) and not ShipTune.is_past(ShipTune.points_of(made)):
			break
	return made


## The same ship in random colors.
static func colors(choice: Dictionary) -> Dictionary:
	var made := choice.duplicate()
	for slot in ShipPaint.BY_HAND:
		made = ShipPaint.under_can(made, slot)
	while true:
		for slot: String in ShipPaint.SLOTS:
			made[slot] = (ShipPaint.SLOTS[slot] as Dictionary).keys().filter(func(id: String) -> bool: return id != ShipPaint.OWN).pick_random()
		if made.main != made.accent and only(made, ShipPaint.SLOTS.keys()) != only(choice, ShipPaint.SLOTS.keys()):
			break
	return made


## What this ship has in these slots.
static func only(choice: Dictionary, slots: Array) -> Dictionary:
	var found := {}
	for slot: String in slots:
		found[slot] = choice.get(slot, "")
	return found


## Does it at once with what nobody changed, and asks first otherwise.
static func ask(parent: Node, unchanged: bool, does: Callable) -> void:
	if unchanged:
		does.call()
	else:
		AskBox.ask(parent, SURE, [["Randomize", does], ["Keep what's here", func() -> void: pass]])
