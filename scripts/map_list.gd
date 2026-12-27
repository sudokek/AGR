class_name MapList
## The game's maps for every menu that lists them: how hard each one is, which planet it is
## on, and in which order they come. A map file says how hard it is itself, from 1 to 10
## ("difficulty"). The planet follows from its scenery.

const DIR := "res://tracks/game"
## The planet each kind of scenery is on. A map with several is on that of the first.
const PLANETS := {
	"city": "Metra", "neon": "Metra", "towers": "Metra",
	"peaks": "Hoar", "icemoon": "Hoar",
	"canyon": "Ochre", "refinery": "Ochre", "dunes": "Ochre",
	"volcano": "Cinder",
	"ruins": "Sylva", "forest": "Sylva", "gorge": "Sylva",
	"sea": "Pelagia", "reef": "Pelagia",
	"swamp": "Mire", "glow": "Mire",
	"crystal": "Vitra",
	"toxic": "Miasma",
	"clouds": "Zephyr",
	"moon": "Umbra",
	"station": "Deep Space",
	"wrecks": "Ossuary", "wrecks_tide": "Ossuary",
	"canopy": "Arbor", "canopy_floor": "Arbor",
	"rigs": "Tempest", "rigs_ice": "Tempest",
	"asteroid": "Lode", "asteroid_pit": "Lode",
}
## How many marks show how hard a map is, and their size.
const MARKS := 5
const MARK := Vector2(9, 5)
const HARD := Color(1.0, 0.78, 0.3)


## Every map as {id, name, path, planet, hard}, in the order the player picked in Arcade.
static func all() -> Array[Dictionary]:
	var maps: Array[Dictionary] = []
	for file in DirAccess.get_files_at(DataPack.on_disk(DIR)):
		if not file.ends_with(".json"):
			continue
		var path := DIR.path_join(file)
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			maps.append({"id": file.get_basename(), "name": str(data.get("name", file.get_basename())), "path": path,
				"planet": planet_of(data.get("scenery", [])), "hard": _number(data.get("difficulty"))})
	var by: String = Settings.of("map_sort")
	maps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if by == "planet" and a.planet != b.planet:
			return a.planet < b.planet
		if by != "name" and a.hard != b.hard:
			return a.hard < b.hard
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return maps


static func _number(found: Variant) -> float:
	return float(found) if found is float or found is int else 0.0


static func planet_of(scenery: Array) -> String:
	return PLANETS.get(scenery[0], "") if scenery else ""


## A button with the map's name, its planet and how hard it is.
static func button(list: Node, map: Dictionary, pressed: Callable) -> Button:
	var made := MenuKit.button(list, "", pressed)
	made.custom_minimum_size = Vector2(270, 54)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.tooltip_text = ""
	for line: Array in [[map.name, 18, 5.0, Color.WHITE], [map.planet, 13, 30.0, Color(1, 1, 1, 0.55)]]:
		var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
		label.text = line[0]
		label.modulate = line[3]
		label.position = Vector2(14.0, line[2])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		made.add_child(label)
	if map.hard > 0.0:
		var marks := Control.new()
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		var full := clampi(roundi(map.hard / 10.0 * MARKS), 1, MARKS)
		marks.draw.connect(func() -> void:
			for i in MARKS:
				marks.draw_rect(Rect2(Vector2((MARK.x + 3.0) * (i - MARKS) - 11.0, -18.0), MARK), HARD if i < full else Color(1, 1, 1, 0.18)))
		made.add_child(marks)
	return made
