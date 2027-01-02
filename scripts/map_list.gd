class_name MapList
## The game's maps for every menu that lists them: how hard each one is, which planet it is
## on, and in which order they come. A map file says how hard it is itself, from 1 to 10
## ("difficulty"). The planet follows from its scenery.

const DIR := "res://tracks/game"
## The planet each kind of scenery is on. A map with several is on that of the first.
const PLANETS := {
	"city": "Metra", "neon": "Metra", "towers": "Metra",
	"peaks": "Hoar", "icemoon": "Hoar",
	"canyon": "Ochre", "refinery": "Ochre", "dunes": "Ochre", "station": "Ochre",
	"volcano": "Cinder", "park": "Metra",
	"ruins": "Sylva", "forest": "Sylva", "gorge": "Sylva",
	"sea": "Pelagia", "reef": "Pelagia",
	"swamp": "Mire", "glow": "Mire",
	"crystal": "Vitra",
	"toxic": "Miasma",
	"clouds": "Zephyr", "moon": "Zephyr",
	"wrecks": "Ossuary", "wrecks_tide": "Ossuary",
	"canopy": "Arbor", "canopy_floor": "Arbor",
	"rigs": "Tempest", "rigs_ice": "Tempest",
	"asteroid": "Lode", "asteroid_pit": "Lode",
}
## Where a map is that lies inside a drum, which is a ship and no planet.
const LINER := "Liner"
## The planet that a ring world goes all the way round. Its maps have the ring in their sky, see
## RingArch.
const RING_PLANET := "Sylva"
## How many marks show how hard a map is, and their size.
const MARKS := 5
const MARK := Vector2(9, 5)
const HARD := Color(1.0, 0.78, 0.3)
## A picture of each planet, and of the liner. tools/planet_pictures.gd takes them.
const PICTURES := "res://assets/planets/%s.webp"
## How large the planet is on a map's button, which it just fits in, and how far its middle is
## from the right edge: between the names and the marks.
const GLOBE := 52.0
const GLOBE_AT := 103.0
## How large the medal is there that the player has on the map, in Time Trial.
const MEDAL := 18.0
## By planet: how many columns they stand in, how wide those are, how high a planet's name and
## each of its maps are, and the room under the last one.
const COLUMNS := 5
const COLUMN := 222.0
const HEAD := 44.0
const LINE := 39.0
const UNDER := 10.0
## How large the planet's picture is where one row goes from planet to planet.
const ICON := 34

## Each map's file is only read once.
static var _known := {}


## Every map as {id, name, path, planet, hard}, in the order the player picked in Arcade, or from
## easy to hard if that is by planet, see worlds().
static func all() -> Array[Dictionary]:
	var maps: Array[Dictionary] = []
	for file in DirAccess.get_files_at(DataPack.on_disk(DIR)):
		if not file.ends_with(".json"):
			continue
		var map := one(file.get_basename())
		if map:
			maps.append(map)
	var by: String = Settings.of("map_order")
	maps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if by != "name" and a.hard != b.hard:
			return a.hard < b.hard
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return maps


## The planets as {planet, maps}, the one with the easiest map first, and the maps on each of
## them from easy to hard.
static func worlds() -> Array[Dictionary]:
	var maps := all()
	maps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hard < b.hard if a.hard != b.hard else a.name.naturalnocasecmp_to(b.name) < 0)
	var found: Array[Dictionary] = []
	for map in maps:
		var at := found.find_custom(func(world: Dictionary) -> bool: return world.planet == map.planet)
		if at < 0:
			found.append({"planet": map.planet, "maps": []})
		found[at].maps.append(map)
	return found


## Which of these planets a map is on, or -1.
static func world_at(all_worlds: Array[Dictionary], id: String) -> int:
	return all_worlds.find_custom(func(world: Dictionary) -> bool: return world.maps.any(func(map: Dictionary) -> bool: return map.id == id))


## The row that goes from planet to planet shows this one, with its picture.
static func show_world(row: PickRow, world: Dictionary) -> void:
	row.value.text = world.get("title", world.planet)
	row.value.icon = null
	if ResourceLoader.exists(PICTURES % world.planet.to_lower()):
		row.value.icon = load(PICTURES % world.planet.to_lower())
	row.value.expand_icon = true
	row.value.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.value.add_theme_constant_override("icon_max_width", ICON)


## A single map the same way, empty if there is none.
static func one(id: String) -> Dictionary:
	if _known.has(id):
		return _known[id]
	var path := DIR.path_join(id + ".json")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary:
		return {}
	var map := {"id": id, "name": str(data.get("name", id)), "path": path,
		"planet": _drum_world(data.drum) if data.get("drum") is Dictionary else planet_of(data.get("scenery", [])), "hard": _number(data.get("difficulty"))}
	map.make_read_only()
	_known[id] = map
	return map


## The map's file has changed or is gone, so it is read again when it is next asked for.
static func forget(id: String) -> void:
	_known.erase(id)


## A ring world goes round a planet of its own, any other drum is the ship.
static func _drum_world(drum: Dictionary) -> String:
	return RING_PLANET if drum.get("along") == true else LINER


static func _number(found: Variant) -> float:
	return float(found) if found is float or found is int else 0.0


static func planet_of(scenery: Array) -> String:
	return PLANETS.get(scenery[0], "") if scenery else ""


## The planet with nothing around it, as large as whoever shows it makes it.
static func globe(planet: String) -> TextureRect:
	var made := TextureRect.new()
	var file := PICTURES % planet.to_lower()
	if ResourceLoader.exists(file):
		made.texture = load(file)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## A button with the map's name, its planet and how hard it is.
static func button(list: Node, map: Dictionary, pressed: Callable) -> Button:
	var made := MenuKit.button(list, "", pressed)
	made.custom_minimum_size = Vector2(270, 54)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.tooltip_text = ""
	var planet := globe(map.planet)
	planet.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	planet.offset_left = -GLOBE_AT - GLOBE / 2.0
	planet.offset_right = -GLOBE_AT + GLOBE / 2.0
	planet.offset_top = -GLOBE / 2.0
	planet.offset_bottom = GLOBE / 2.0
	made.add_child(planet)
	for line: Array in [[map.name, 18, 5.0, Color.WHITE], [map.planet, 13, 30.0, Color(1, 1, 1, 0.55)]]:
		var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
		label.text = line[0]
		label.modulate = line[3]
		label.position = Vector2(MenuLook.BESIDE + 4.0, line[2])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fit(label, line[1], made.custom_minimum_size.x - MenuLook.BESIDE - 10.0 - GLOBE_AT - GLOBE / 2.0)
		made.add_child(label)
	_add_marks(made, map.hard, 18.0)
	var medal := -1 if Racers.wanted else Medals.mine(map.id, map.path, Racers.three_laps)
	if medal >= 0:
		var mark := Medals.mark(medal, MEDAL)
		mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		mark.position += Vector2(-10.0, 7.0)
		made.add_child(mark)
	return made


## All the maps under the planets they are on, in columns that are read from top to bottom.
## `picked` gets the map. Gives back their buttons by the maps' ids.
static func by_planet(list: Node, picked: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	var buttons := {}
	for column in _columns(worlds()):
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 2)
		stack.custom_minimum_size.x = COLUMN
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(stack)
		for world: Dictionary in column:
			stack.add_child(head(world.planet))
			for map: Dictionary in world.maps:
				buttons[map.id] = _line(stack, map, picked.bind(map))
			var under := Control.new()
			under.custom_minimum_size.y = UNDER
			stack.add_child(under)
	return buttons


## Shares the planets out so that no column is much higher than the others.
static func _columns(all_worlds: Array[Dictionary]) -> Array[Array]:
	var high := func(world: Dictionary) -> float: return HEAD + LINE * world.maps.size() + UNDER
	var most: float = all_worlds.reduce(func(sum: float, world: Dictionary) -> float: return sum + high.call(world), 0.0) / COLUMNS
	while true:
		var columns: Array[Array] = [[]]
		var filled := 0.0
		for world in all_worlds:
			if filled > 0.0 and filled + high.call(world) > most:
				columns.append([])
				filled = 0.0
			columns[-1].append(world)
			filled += high.call(world)
		if columns.size() <= COLUMNS:
			return columns
		most += UNDER
	return []


## A planet's picture and name, over its maps.
static func head(planet: String) -> Control:
	var made := Control.new()
	made.custom_minimum_size.y = HEAD
	var picture := globe(planet)
	picture.position = Vector2(4.0, 2.0)
	picture.size = Vector2.ONE * (HEAD - 4.0)
	made.add_child(picture)
	var label := Hud._label(19, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = planet
	label.position = Vector2(HEAD + 8.0, 8.0)
	label.modulate = Color(0.75, 0.87, 1.0)
	made.add_child(label)
	return made


## A map in the list of its planet.
static func _line(list: Node, map: Dictionary, pressed: Callable) -> Button:
	var made := MenuKit.button(list, "", pressed)
	made.custom_minimum_size = Vector2(0, LINE - 2.0)
	made.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var medal := -1 if Racers.wanted else Medals.mine(map.id, map.path, Racers.three_laps)
	var label := Hud._label(17, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = map.name
	label.position = Vector2(MenuLook.BESIDE, 0.0)
	label.size.y = LINE - 2.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit(label, 17, COLUMN - MenuLook.BESIDE - (MARK.x + 3.0) * MARKS - 18.0 - (MEDAL + 4.0 if medal >= 0 else 0.0))
	made.add_child(label)
	_add_marks(made, map.hard, (LINE - 2.0 + MARK.y) / 2.0)
	if medal >= 0:
		var mark := Medals.mark(medal, MEDAL)
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		mark.position.x -= (MARK.x + 3.0) * MARKS + 16.0
		made.add_child(mark)
	return made


## Makes a name smaller until it fits.
static func _fit(label: Label, high: int, room: float) -> void:
	while high > 10 and label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x > room:
		high -= 1
	label.add_theme_font_size_override("font_size", high)


## How hard a map is, that far over the lower edge of its button.
static func _add_marks(on: Button, hard: float, over: float) -> void:
	if hard <= 0.0:
		return
	var marks := Control.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var full := clampi(roundi(hard / 10.0 * MARKS), 1, MARKS)
	marks.draw.connect(func() -> void:
		for i in MARKS:
			marks.draw_rect(Rect2(Vector2((MARK.x + 3.0) * (i - MARKS) - 11.0, -over), MARK), HARD if i < full else Color(1, 1, 1, 0.18)))
	on.add_child(marks)
