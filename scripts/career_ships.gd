class_name CareerShips
extends GarageShips
## Getting another ship in the campaign: one like the player's own, or the ship of one of the
## racers, who can't race then as long as the player flies it. What is looked at stands where
## the player's ship was, and nothing changes until it is paid for.

## Called when the player has another ship, and when they want to build their first one.
var bought := Callable()
var build := Callable()


static func at_place(place: GaragePlace) -> CareerShips:
	var made := CareerShips.new(place.ship)
	# Under the money.
	made.groups_at.y = 128.0
	made.ids = [NEW] + Fleet.racers().filter(func(id: String) -> bool: return not Career.has_racer_ship(id))
	return made


func begin() -> void:
	ship.show_damage(0.0)
	super()


## The player's own ship is back in its place.
func end() -> void:
	ship.show_ship(Career.now.ship)
	ship.show_damage(Career.now.missing, Career.now.wrecked)
	super()


func _ship_of(id: String) -> Dictionary:
	if id != NEW:
		return ShipBuild.choice_of(id)
	return GarageShop.new_ship() if Career.can_build() else Career.to_copy()


func _show() -> void:
	ship.show_ship(_ship_of(id_now()))
	var ahead := []
	for by: int in [1, -1, 2, -2, 3, -3]:
		ahead.append(_ship_of(ids[posmod(index + by, ids.size())]))
	GarageShip.prepare(ahead)


func _price() -> int:
	return Career.SHIP_PRICE if id_now() == NEW else Career.RACER_SHIP_PRICE


func select() -> void:
	if id_now() == NEW and Career.can_build():
		build.call()
	elif Career.buy_ship() if id_now() == NEW else Career.take_racer_ship(id_now()):
		bought.call()


func extra() -> void:
	pass


func tell() -> void:
	_show_groups()
	var notes := look.notes
	var note := notes.begin(NOTE)
	if id_now() == NEW and Career.can_build():
		notes.text(note, "New ship", GarageNotes.BIG)
		notes.text(note, "Put together from parts", GarageNotes.MID, GarageNotes.SOFT)
		notes.space(note, 6)
		notes.act(note, "select", "Pick its parts", "select")
		return
	var shown := _ship_of(id_now())
	if id_now() == NEW:
		notes.text(note, "New ship", GarageNotes.BIG)
		notes.text(note, "You buy its GravCore, the heart of every ship. The rest is a copy of %s, without the upgrades." % shown.name, GarageNotes.SMALL, GarageNotes.SOFT, 380.0)
	else:
		var line := notes.row(note, 16)
		notes.face(line, Portraits.of(id_now()), 84)
		var words := notes.column(line, -4)
		notes.text(words, "Racer's ship", GarageNotes.SMALL, GarageNotes.SOFT)
		notes.text(words, shown.name, GarageNotes.NAME)
		notes.text(note, "%s can't race while you fly it. Its parts stay as they are." % Career.name_of(id_now()), GarageNotes.SMALL, GarageNotes.SOFT, 380.0)
	notes.space(note, 6)
	notes.stats(note, ShipTune.points_of(Career.now.ship), ShipTune.points_of(shown))
	notes.space(note, 8)
	var short: int = _price() - int(Career.now.money)
	notes.act(note, "select", "Buy it for %s" % Career.count(_price()) if short <= 0 else "%s credits, %s short" % [Career.count(_price()), Career.count(short)], "select", short <= 0)


func names() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for by: int in [-1, 1]:
		var id: String = ids[posmod(index + by, ids.size())]
		found.append({"spot": str(by), "text": "New ship" if id == NEW else str(_ship_of(id).name), "way": "left" if by < 0 else "right", "at": Vector3.DOWN * 500.0})
	return found
