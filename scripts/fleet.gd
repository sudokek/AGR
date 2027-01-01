class_name Fleet
## The ready-made ships. Nine are bought, and the rest are our own: art/ships
## makes those, along with fleet.json, which has their colors and flames.

const DIR := "res://assets/ships/"
const APOLLO := "apollo_01"
## Every racer's ship has a main, accent and flame color no other has. The bought
## ones come in just three looks, so `from` is the main and accent color in the
## ship's picture and `to` what they become.
## Each flame: x, y, front z, half its width and half its height. All but those
## in the middle are mirrored.
const PACK := {
	"apollo_01": {name = "Apollo 01", from = ["d22f2f", "f4f4f4", "5cace1"], to = ["d22f2f", "f4f4f4", "5cace1"], flame = "4dbfff", flames = [[0.867, -0.165, 3.2, 0.28, 0.12]]},
	"hermes_01": {name = "Hermes", from = ["4b2c90", "fec007", "00befe"], to = ["c6f135", "4b2c90", "00befe"], flame = "b98aff", flames = [[1.451, 0.489, 3.5, 0.31, 0.13], [1.451, 0.039, 3.5, 0.31, 0.13], [1.451, -0.411, 3.5, 0.31, 0.13], [0.748, 0.039, 3.5, 0.12, 0.12, 0.35]]},
	"hermes_02": {name = "Mammon", from = ["4b2c90", "fec007", "00befe"], to = ["e0329a", "35d0f0", "00befe"], flame = "ff6ad0", flames = [[0.301, 0.344, 3.28, 0.25, 0.105], [0.909, 0.344, 3.28, 0.29, 0.105], [0.316, -0.078, 3.28, 0.25, 0.105], [1.018, -0.078, 3.28, 0.25, 0.105], [0.301, -0.5, 3.28, 0.25, 0.105], [0.909, -0.5, 3.28, 0.29, 0.105]]},
}

## What our own ships and their racers are called. The ids never change, as best times, ghosts and
## careers go by them.
const NAMES := {
	"aeolus_01": "Shambhala", "ares_01": "Tyr", "artemis_01": "Valkyrie", "athena_01": "Athena",
	"atlas_01": "Atlas", "boreas_01": "Skadi", "chronos_01": "Chronos", "demeter_01": "Sif",
	"dionysus_01": "Bacchus", "eos_01": "Eos", "hades_01": "Abaddon", "hecate_01": "Hecate",
	"helios_01": "Jericho", "icarus_01": "Icarus", "medusa_01": "Medusa", "nemesis_01": "Nemesis",
	"nike_01": "Grani", "orion_01": "Orion", "pan_01": "Grendel", "pegasus_01": "Pegasus",
	"poseidon_01": "Poseidon", "selene_01": "Lilith", "triton_01": "Dagon",
	"apollo_02": "Apollo 02", "ascelpius": "Samaritan", "hephaestus": "Wayland", "iris": "Iris",
	"zeus_01": "Solomon", "zeus_02": "Raiju",
	"asterion_01": "Asterion", "azathoth_01": "Azathoth", "bayard_01": "Bayard", "fenrir_01": "Fenrir",
	"gungnir_01": "Gungnir", "kanthaka_01": "Kanthaka", "mjolnir_01": "Mjolnir", "roc_01": "Roc",
	"seraph_01": "Seraph", "shoggoth_01": "Shoggoth", "sleipnir_01": "Sleipnir", "yaksha_01": "Yaksha",
}

## Those that come first in the garage, and those that came last. In between are the others by
## id. The racers' numbers go by this order, so what is new goes at the end.
const FIRST: Array[String] = ["apollo_01", "apollo_02", "ascelpius", "hephaestus", "hermes_01", "hermes_02", "iris", "zeus_01", "zeus_02"]
const NEWEST: Array[String] = ["asterion_01", "azathoth_01", "bayard_01", "fenrir_01", "gungnir_01", "kanthaka_01", "mjolnir_01", "roc_01", "seraph_01", "shoggoth_01", "sleipnir_01", "yaksha_01"]

## Engines of our own ships that aren't in fleet.json, as its flames are. Like the small ones in the
## stern of some hulls they only burn for the look of it.
const MORE_FLAMES := {
	"chronos_01": [[0.0, -0.32, 2.9, 0.22, 0.22, 0.5]],
	"orion_01": [[0.0, -0.26, 3.1, 0.19, 0.19, 0.45]],
	"selene_01": [[0.0, -0.28, 2.5, 0.19, 0.19, 0.45]],
	"hades_01": [[2.02, -0.252, 3.68, 0.4, 0.46], [-2.02, -0.252, 3.68, 0.4, 0.46]],
}

static var _all := {}
static var _racers: Array[String] = []


## Every ship by id, in the order the garage shows them. Each has a name, a file
## and its flames as [x, y, front z, half width, half height], and how long a small one is next
## to the others. The bought ones
## have from, to and flame, and ours the eight tones of their paint.
static func all() -> Dictionary:
	if not _all.is_empty():
		return _all
	var made := {}
	for id: String in PACK:
		var ship: Dictionary = PACK[id].duplicate()
		ship.file = DIR + "pack/" + id + ".glb"
		var flames := []
		for flame: Array in ship.flames:
			flames.append(flame)
			if flame[0] != 0.0:
				flames.append([-flame[0]] + flame.slice(1))
		ship.flames = flames
		made[id] = ship
	var ours: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "fleet.json"))
	for id: String in ours:
		made[id] = {name = NAMES[id], file = DIR + id + ".glb", flames = ours[id].flames + MORE_FLAMES.get(id, []), paint = ours[id].paint, flame = ours[id].paint[ShipPaint.GLOW]}
	var between := ours.keys().filter(func(id: String) -> bool: return not id in FIRST and not id in NEWEST)
	for id: String in FIRST + between + NEWEST:
		_all[id] = made[id]
	return _all


## The ships that somebody races, by id. One that isn't in data/drivers.json can be flown,
## but no racer comes to the start in it.
static func racers() -> Array[String]:
	if _racers.is_empty():
		# Read here and not by Pilot, or tools/bake_shapes.gd would need the whole game to run.
		var drivers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/drivers.json"))
		for id: String in all():
			if drivers.ships.has(id):
				_racers.append(id)
	return _racers.duplicate()


static func has(id: String) -> bool:
	return all().has(id)
