class_name Portraits
## The drivers' faces. Each of the 32 racers has a picture named after its ship in
## assets/portraits, 128 pixels square. A ship the player built has a masked pilot,
## picked in the garage.

const DIR := "res://assets/portraits/"
const MASKED := "custom_ship"
## The pilots to pick from for a ship the player built. Each is a picture in DIR.
const PILOTS := {
	"custom_ship": "White helmet",
	"pilot_scrap": "Scrap helmet",
	"pilot_scrap_rusty": "Rusty helmet",
	"pilot_astronaut": "Astronaut",
	"pilot_astronaut_gold": "Gold visor",
	"pilot_screen": "Screen face",
	"pilot_robot": "Robot",
	"pilot_robot_antenna": "Antenna robot",
	"pilot_robot_scratched": "Scratched robot",
	"pilot_robot_smooth": "Smooth robot",
	"pilot_desert": "Desert mask",
	"pilot_knight": "Knight",
	"pilot_knight_gold": "Gold knight",
	"pilot_knight_dark": "Dark knight",
	"pilot_fox": "Fox mask",
	"pilot_fox_dark": "Dark fox",
	"pilot_fox_gold": "Gold fox",
	"pilot_braid": "Pink helmet",
	"pilot_braid_white": "Pink and white",
	"pilot_jet": "Jet pilot",
	"pilot_beetle": "Beetle",
	"pilot_beetle_small": "Small horns",
	"pilot_gem": "Crystal",
	"pilot_gem_blue": "Blue crystal",
	"pilot_wrestler": "Wrestler",
	"pilot_wrestler_masked": "Full mask",
	"pilot_doll": "Porcelain doll",
	"pilot_masquerade": "Masquerade",
	"pilot_moth": "Moth",
	"pilot_valkyrie": "Valkyrie",
	"pilot_neon": "Neon visor",
	"pilot_outlaw": "Outlaw",
	"pilot_sugar": "Sugar skull",
	"pilot_queen": "Queen",
	"pilot_popstar": "Pop star",
	"pilot_ice": "Ice princess",
	"pilot_ice_tiara": "Ice tiara",
	"pilot_widow": "Widow",
	"pilot_siren": "Siren",
	"pilot_siren_star": "Sea star",
}
## Which of them are women, and which could be anybody. All others are men.
const WOMEN: Array[String] = ["pilot_braid", "pilot_braid_white", "pilot_doll", "pilot_masquerade", "pilot_moth", "pilot_valkyrie", "pilot_neon", "pilot_outlaw", "pilot_sugar", "pilot_queen", "pilot_popstar", "pilot_ice", "pilot_ice_tiara", "pilot_widow", "pilot_siren", "pilot_siren_star"]
const ANYBODY: Array[String] = ["custom_ship", "pilot_screen", "pilot_robot", "pilot_robot_antenna", "pilot_robot_scratched", "pilot_robot_smooth", "pilot_gem", "pilot_gem_blue"]
## Who has no face under what they wear. All others take their helmet or mask off at home in the
## shed, and nowhere else: nobody ever sees them without it.
const OWN_HEAD: Array[String] = ["pilot_screen", "pilot_robot", "pilot_robot_antenna", "pilot_robot_scratched", "pilot_robot_smooth", "pilot_gem", "pilot_gem_blue"]

## Whether the player looks through the women.
static var picks_women := false
static var _kept := {}


## The face that goes with a ship, by the ship's id.
static func of(id: String) -> Texture2D:
	if not _kept.has(id):
		var path := DIR + id + ".png"
		_kept[id] = load(path if ResourceLoader.exists(path) else DIR + MASKED + ".png")
	return _kept[id]


## The face in a ship, from what is known about the ship (see ShipBuild.choice_of). In the
## career the player's own pilot also flies the racers' ships.
static func in_ship(look: Dictionary) -> Texture2D:
	return of(pilot_of(look) if look.get("ship", "") == "custom" or look.has("pilot") else str(look.get("ship", "")))


## The player's own pilot, also while they fly a racer's ship: then it is the one of the ship they
## built last, or the plain white helmet.
static func mine() -> Texture2D:
	var choice := ShipBuild.load_choice()
	if choice.get("ship", "") == "custom" or choice.has("pilot"):
		return in_ship(choice)
	var built: Array = ShipBuild.ships().values()
	return of(pilot_of(built[-1]) if built else MASKED)


## The pilots to go through when the player wants to see the women, or the men. Those who
## could be anybody are in both, after the others.
static func pilots(women: bool) -> Array[String]:
	var found: Array[String] = []
	for id: String in PILOTS:
		if not id in ANYBODY and (id in WOMEN) == women:
			found.append(id)
	return found + ANYBODY


## The same for whom the player picks from now, which goes by this pilot until they say otherwise.
static func to_pick(now: String) -> Array[String]:
	if not now in ANYBODY:
		picks_women = now in WOMEN
	return pilots(picks_women)


## Changes from men to women or back, and says who is the first to see there.
static func swap_picks() -> String:
	picks_women = not picks_women
	return pilots(picks_women)[0]


## The pilot of a ship the player built. One this game doesn't know wears the white helmet.
static func pilot_of(look: Dictionary) -> String:
	var id := str(look.get("pilot", MASKED))
	return id if PILOTS.has(id) else MASKED


## Whether that pilot is a woman. Those who could be anybody are what the player was looking
## through when they picked them, which is kept as "woman".
static func is_woman(look: Dictionary) -> bool:
	var id := pilot_of(look)
	return id in WOMEN or id in ANYBODY and look.get("woman") is bool and look.woman


## A frame for a face in a list or on a screen, so many pixels square. The big
## ones keep their pixels sharp, the small ones are smoothed down.
static func frame(across: int) -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = Vector2(across, across)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if across >= 128 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return rect
