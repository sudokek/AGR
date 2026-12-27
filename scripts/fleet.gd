class_name Fleet
## The ready-made ships. Nine are bought, and the rest are our own: art/ships
## makes those, along with fleet.json, which has their colors and flames.

const DIR := "res://assets/ships/"
const APOLLO := "apollo_01"
## Every one of the 32 has a main, accent and flame color no other has. The bought
## ones come in just three looks, so `from` is the main and accent color in the
## ship's picture and `to` what they become.
## Each flame: x, y, front z, half its width and half its height. All but those
## in the middle are mirrored.
const PACK := {
	"apollo_01": {name = "Apollo 01", from = ["d22f2f", "f4f4f4"], to = ["d22f2f", "f4f4f4"], flame = "4dbfff", flames = [[1.0, 0.0, 3.2, 0.42, 0.42]]},
	"apollo_02": {name = "Apollo 02", from = ["d22f2f", "f4f4f4"], to = ["ffd21f", "1d1e24"], flame = "ff7a1f", flames = [[0.8, -0.2, 2.6, 0.45, 0.35]]},
	"ascelpius": {name = "Samaritan", from = ["d22f2f", "f4f4f4"], to = ["8fe3c0", "c8203f"], flame = "7dffc0", flames = [[0.55, -0.02, 3.4, 0.36, 0.25]]},
	"hephaestus": {name = "Wayland", from = ["1e3a77", "fe3d00"], to = ["b04a22", "26272d"], flame = "ff4a12", flames = [[0.0, 0.19, 3.7, 0.6, 0.42], [0.0, -0.74, 3.0, 0.55, 0.17]]},
	"hermes_01": {name = "Hermes", from = ["4b2c90", "fec007"], to = ["c6f135", "4b2c90"], flame = "b98aff", flames = [[1.4, 0.04, 3.45, 0.34, 0.5]]},
	"hermes_02": {name = "Mammon", from = ["4b2c90", "fec007"], to = ["e0329a", "35d0f0"], flame = "ff6ad0", flames = [[0.7, -0.07, 3.2, 0.5, 0.4]]},
	"iris": {name = "Iris", from = ["4b0081", "fec007"], to = ["5a12a8", "2ff0c8"], flame = "d04dff", flames = [[0.55, -0.02, 1.95, 0.42, 0.28]]},
	"zeus_01": {name = "Solomon", from = ["1e3a77", "fe3d00"], to = ["1e3a77", "e8f0ff"], flame = "35e0ff", flames = [[0.0, -0.55, 5.2, 0.28, 0.2], [0.58, -0.55, 5.1, 0.1, 0.14]]},
	"zeus_02": {name = "Raiju", from = ["1e3a77", "fe3d00"], to = ["3b3f4a", "ffe81f"], flame = "fff27a", flames = [[1.48, 0.82, 4.1, 0.3, 0.2], [1.48, 0.18, 4.25, 0.3, 0.2], [1.48, -0.45, 4.4, 0.3, 0.2]]},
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
}

static var _all := {}


## Every ship by id, in the order the garage shows them. Each has a name, a file
## and its flames as [x, y, front z, half width, half height]. The bought ones
## have from, to and flame, and ours the eight tones of their paint.
static func all() -> Dictionary:
	if not _all.is_empty():
		return _all
	for id: String in PACK:
		var ship: Dictionary = PACK[id].duplicate()
		ship.file = DIR + "pack/" + id + ".glb"
		var flames := []
		for flame: Array in ship.flames:
			flames.append(flame)
			if flame[0] != 0.0:
				flames.append([-flame[0]] + flame.slice(1))
		ship.flames = flames
		_all[id] = ship
	var ours: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "fleet.json"))
	for id: String in ours:
		_all[id] = {name = NAMES[id], file = DIR + id + ".glb", flames = ours[id].flames, paint = ours[id].paint, flame = ours[id].paint[ShipPaint.GLOW]}
	return _all


static func has(id: String) -> bool:
	return all().has(id)
