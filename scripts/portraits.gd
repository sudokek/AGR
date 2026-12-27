class_name Portraits
## The drivers' faces. Each of the 32 racers has a picture named after its ship in
## assets/portraits, 128 pixels square. A ship the player built has a masked pilot,
## picked in the garage.

const DIR := "res://assets/portraits/"
const MASKED := "custom_ship"
## The pilots to pick from for a ship the player built. Each is a picture in DIR.
const PILOTS := {
	"custom_ship": "White helmet",
}

static var _kept := {}


## The face that goes with a ship, by the ship's id.
static func of(id: String) -> Texture2D:
	if not _kept.has(id):
		var path := DIR + id + ".png"
		_kept[id] = load(path if ResourceLoader.exists(path) else DIR + MASKED + ".png")
	return _kept[id]


## The face in a ship, from what is known about the ship (see ShipBuild.choice_of).
static func in_ship(look: Dictionary) -> Texture2D:
	return of(pilot_of(look) if look.get("ship", "") == "custom" else str(look.get("ship", "")))


## The pilot of a ship the player built. One this game doesn't know wears the white helmet.
static func pilot_of(look: Dictionary) -> String:
	var id := str(look.get("pilot", MASKED))
	return id if PILOTS.has(id) else MASKED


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
