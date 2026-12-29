class_name RacerLooks
## What the racers look like in person: the colors of their suits, their build, face, hair and
## what they have on, each matched to their picture in Portraits. RacerHeads makes the faces and
## hair, RacerHats what goes over them and the helmets, RacerBody the rest of them.
##
## PilotFigure.make({"racer": id, "covered": false}) is somebody with a bare head, hat and all;
## with "covered" true or left out they wear their helmet. To add a racer give them a row in
## SUITS, FACES and HELMETS, and in BUILDS unless they are built like everybody else.

## As PilotLooks.PARTS: suit, shoulders and side panels, lines, gloves, boots, neck, sleeves, buckle.
const SUITS := {
	"fenrir_01": ["618194", "4b6577", "e0403f", "2c3846", "2c3846", "22202c", "566f82", "807f84"],
	"roc_01": ["464766", "e7e1cb", "9148dd", "2a2944", "2a2944", "22202c", "464766", "e7e1cb"],
	"yaksha_01": ["1a7450", "dda432", "fde04f", "9a621e", "123f3a", "22202c", "1a7450", "f1cc50"],
	"seraph_01": ["ae2b0e", "fdbb11", "f5a82f", "6b1020", "6b1020", "22202c", "ae2b0e", "fdbb11"],
	"azathoth_01": ["70284d", "e59745", "eaf6bc", "41143a", "41143a", "22202c", "70284d", "b9723e"],
	"sleipnir_01": ["1ac8ce", "f6bc32", "f9eaa8", "13707e", "5a3a24", "22202c", "1ac8ce", "f6bc32"],
	"asterion_01": ["46352e", "e9e2c7", "e23a3c", "29161e", "5c3a26", "cb8055", "46352e", "c9a24a"],
	"bayard_01": ["a3432d", "4c724b", "fce7b7", "5f3818", "4a2a1a", "22202c", "a3432d", "a9b0c4"],
	"shoggoth_01": ["2b6a5c", "e55076", "85edeb", "173c46", "173c46", "22202c", "2b6a5c", "4a5560"],
	"kanthaka_01": ["f2f7fb", "3154b0", "f8fbc2", "3154b0", "1d3180", "d99a74", "f2f7fb", "b9c0d4"],
	"mjolnir_01": ["5d6e7c", "ad4d36", "7fe6ec", "501d20", "3a2a26", "22202c", "505b67", "788e9c"],
	"gungnir_01": ["d6ae5b", "206067", "f1fbfb", "b48a45", "17444c", "22202c", "d6ae5b", "c98a2c"],
}
## Their heads. "skin", "hair", "eyes", "lips" and "brows" are colors, "light" and "dark" other
## colors in their hair. "wide" and "long" stretch the whole head, "bones" makes the skull wider or
## narrower at some heights. "nose" is how wide, long and big it is, "angry" how far the brows come
## down in the middle (degrees), "bushy" how thick they are and "open" how far the eyes are.
## The rest are names of what RacerHeads and RacerHats can make.
const FACES := {
	"fenrir_01": {"skin": "e9b493", "hair": "4d6274", "light": "7690a0", "dark": "3b4a5c", "eyes": "f0a020", "brows": "2f3a48", "wide": 1.02, "bones": [Vector2(-0.12, 1.22), Vector2(-0.07, 1.08), Vector2(0.0, 1.0)],
		"nose": Vector3(1.10, 1.05, 1.15), "angry": 17.0, "bushy": 2.1, "open": 0.86, "mouth": "grin", "beard": "chops", "hairdo": "mane", "marks": ["frown", "folds", "chin"]},
	"roc_01": {"woman": true, "skin": "e1ae81", "hair": "1a1920", "light": "e7e1cb", "eyes": "9a6420", "brows": "17151c", "lips": "54293b", "wide": 0.95, "long": 1.05, "bones": [Vector2(-0.11, 1.10), Vector2(-0.07, 0.99), Vector2(-0.03, 1.05), Vector2(0.02, 1.0)],
		"nose": Vector3(1.10, 1.16, 1.40), "angry": 6.0, "bushy": 1.35, "open": 0.80, "liner": 1.4, "mouth": "smile", "hairdo": "streaks", "earring": "bone", "jewel": "e7e1cb", "marks": ["cheeks"]},
	"yaksha_01": {"skin": "b46a4b", "hair": "17161c", "eyes": "2a1814", "brows": "17161c", "wide": 1.15, "bones": [Vector2(-0.13, 2.10), Vector2(-0.115, 1.60), Vector2(-0.09, 1.30), Vector2(-0.06, 1.14), Vector2(0.0, 1.03)],
		"nose": Vector3(1.40, 1.0, 1.15), "angry": 13.0, "bushy": 2.5, "open": 0.66, "mouth": "sullen", "beard": "handlebar", "hairdo": "bald", "earring": "hoop", "jewel": "f1b52c", "marks": ["forehead", "folds", "second chin"]},
	"seraph_01": {"woman": true, "skin": "6f3f2e", "hair": "c01c1a", "light": "fdbb11", "dark": "8a1420", "eyes": "f9b00d", "brows": "26100f", "lips": "ae2b1a", "bones": [Vector2(-0.10, 1.10), Vector2(-0.05, 1.05), Vector2(0.0, 1.0)],
		"nose": Vector3(1.25, 0.95, 1.0), "angry": 5.0, "bushy": 1.3, "liner": 1.15, "mouth": "laugh", "hairdo": "flames", "earring": "sun", "jewel": "fdbb11", "marks": ["gold dots"]},
	"azathoth_01": {"skin": "f4ba92", "hair": "7a3454", "light": "9a4c72", "dark": "501f3d", "eyes": "696f77", "brows": "331d1e", "wide": 0.94, "long": 1.05, "bones": [Vector2(-0.12, 0.90), Vector2(-0.06, 0.94), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.12, 1.15), "angry": -9.0, "open": 0.92, "heavy": 0.55, "mouth": "smirk", "beard": "scruff", "hairdo": "curtains", "earring": "ring", "jewel": "f0b440", "marks": ["bags", "folds"]},
	"sleipnir_01": {"skin": "e9ac5e", "hair": "1d1c23", "light": "3a3c41", "eyes": "241a1c", "brows": "231618", "bones": [Vector2(-0.12, 0.92), Vector2(-0.07, 0.98), Vector2(-0.03, 1.07), Vector2(0.02, 1.01)],
		"nose": Vector3(1.08, 1.0, 0.95), "angry": 4.0, "open": 0.66, "mouth": "calm", "beard": "horseman", "hairdo": "horsetail", "jewel": "f6bc32", "marks": ["cheeks", "wind"]},
	"asterion_01": {"skin": "cb8055", "hair": "1f1d21", "light": "34323a", "eyes": "3a261e", "brows": "0f0d11", "wide": 1.03, "bones": [Vector2(-0.13, 1.45), Vector2(-0.09, 1.20), Vector2(-0.05, 1.05), Vector2(0.0, 1.0)],
		"nose": Vector3(1.32, 1.0, 1.15), "angry": 16.0, "bushy": 1.75, "open": 0.72, "mouth": "gritted", "beard": "bristles", "hairdo": "neck curls", "hat": "cowboy", "marks": ["frown", "folds", "split brow"]},
	"bayard_01": {"skin": "f0b08c", "hair": "c9581f", "light": "de7a34", "eyes": "3f7a46", "brows": "ba4f23", "wide": 1.05, "bones": [Vector2(-0.12, 1.20), Vector2(-0.06, 1.08), Vector2(0.0, 1.02)],
		"nose": Vector3(1.25, 0.95, 1.0), "angry": -5.0, "bushy": 1.6, "mouth": "smile", "beard": "curly", "hairdo": "curls", "hat": "flat cap", "freckles": true, "marks": ["rosy", "red nose", "straw"]},
	"shoggoth_01": {"woman": true, "skin": "d5ba84", "hair": "e55076", "light": "f06c8c", "dark": "a82a55", "eyes": "2f8a48", "brows": "3c1b1f", "lips": "903355", "wide": 0.95, "bones": [Vector2(-0.11, 0.98), Vector2(-0.06, 0.97), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.0, 1.05), "angry": 13.0, "bushy": 1.15, "open": 0.82, "liner": 1.2, "mouth": "smirk", "hairdo": "undercut", "hat": "night goggles", "marks": ["split brow"]},
	"kanthaka_01": {"woman": true, "skin": "eaab83", "hair": "1a1a22", "light": "2e2e38", "eyes": "3a2018", "brows": "1c1418", "lips": "c86f5c", "bones": [Vector2(-0.12, 0.90), Vector2(-0.08, 0.98), Vector2(-0.03, 1.04), Vector2(0.0, 1.02)],
		"nose": Vector3(0.95, 0.95, 0.95), "angry": -7.0, "liner": 1.1, "mouth": "smile", "hairdo": "dancer", "earring": "drop", "jewel": "c3cbe0"},
	"mjolnir_01": {"skin": "f4ba92", "hair": "e0a834", "light": "f3c845", "dark": "b97c26", "eyes": "48aebc", "brows": "d99a28", "wide": 1.07, "bones": [Vector2(-0.12, 1.30), Vector2(-0.06, 1.10), Vector2(0.0, 1.0)],
		"nose": Vector3(1.40, 0.92, 1.05), "angry": 15.0, "bushy": 2.3, "open": 0.82, "mouth": "roar", "beard": "three braids", "hairdo": "top braid", "jewel": "8b9fac", "hat": "headband", "marks": ["forehead", "folds"]},
	"gungnir_01": {"skin": "eeb188", "hair": "b09e7c", "light": "cfbe91", "eyes": "3aa8b0", "brows": "a08a64", "wide": 0.89, "long": 1.08, "bones": [Vector2(-0.12, 0.86), Vector2(-0.07, 0.86), Vector2(-0.03, 1.0), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.20, 1.25), "angry": 10.0, "open": 0.66, "mouth": "line", "beard": "pointed", "hairdo": "slick", "jewel": "d29a34", "hat": "lens", "marks": ["forehead", "folds", "cheeks", "frown"]},
}
## Their helmets as they hold them in their pictures: the shell, what is painted on it, the glass,
## the light in that, and the pattern (see RacerHats.helmet).
const HELMETS := {
	"fenrir_01": ["566a7a", "8c5959", "1f2430", "5a86a0", "claws"],
	"roc_01": ["464766", "e7e1cb", "1f2430", "5a86a0", "streaks"],
	"yaksha_01": ["1a7450", "f1cc50", "9a621e", "fde04f", "crest"],
	"seraph_01": ["ae2b0e", "fdbb11", "2a3444", "5a86a0", "flames"],
	"azathoth_01": ["70284d", "e59745", "1f2430", "7aa0b8", "moons"],
	"sleipnir_01": ["1ba4ae", "f6bc32", "1f2430", "5a86a0", "horsetail"],
	"asterion_01": ["4a3029", "e9e2c7", "2a3444", "5a9ac0", "horns"],
	"bayard_01": ["3b5e46", "a3432d", "2a3444", "5a9ac0", "pinstripe"],
	"shoggoth_01": ["2b6a5c", "e55076", "1f2430", "5a86a0", "goggles"],
	"kanthaka_01": ["f2f7fb", "3154b0", "1f2430", "5a9ac0", "braid"],
	"mjolnir_01": ["505b67", "788e9c", "1c1c26", "4f98a2", "beard"],
	"gungnir_01": ["d6ae5b", "206067", "3b8f84", "b8fff0", "crosshair"],
}
## How they are built next to anybody else: how tall, how wide in the shoulders and hips, how deep
## the chest is, a belly, how thick arms, legs and neck are, and how big the head is. "way" is how
## they like to stand: 0 with a hand on the hip or both, 1 with crossed arms if it is a man and with
## both hands on the hips if it is a woman, 2 with the arms down.
const BUILDS := {
	"fenrir_01": {"tall": 1.03, "wide": 1.05, "deep": 1.05, "arm": 1.07, "neck": 1.12, "way": 0},
	"roc_01": {"tall": 1.07, "wide": 0.98, "hips": 0.95, "arm": 0.94, "leg": 0.95, "neck": 0.94, "way": 0},
	"yaksha_01": {"tall": 1.01, "wide": 1.09, "hips": 1.14, "deep": 1.18, "belly": 0.55, "arm": 1.15, "leg": 1.20, "neck": 1.30, "head": 1.04, "way": 2},
	"seraph_01": {"tall": 1.00, "wide": 0.99, "hips": 0.97, "arm": 1.02, "leg": 0.99, "way": 1},
	"azathoth_01": {"tall": 1.04, "wide": 0.94, "hips": 0.94, "deep": 0.90, "arm": 0.88, "leg": 0.90, "neck": 0.92, "way": 2},
	"sleipnir_01": {"tall": 0.99, "wide": 1.03, "arm": 1.03, "leg": 1.05, "way": 1},
	"asterion_01": {"tall": 1.03, "wide": 1.10, "hips": 1.04, "deep": 1.12, "arm": 1.16, "leg": 1.10, "neck": 1.28, "way": 1},
	"bayard_01": {"tall": 1.01, "wide": 1.01, "hips": 1.04, "deep": 1.06, "belly": 0.14, "arm": 1.06, "leg": 1.05, "neck": 1.08, "way": 0},
	"shoggoth_01": {"tall": 1.03, "wide": 0.97, "hips": 0.93, "deep": 0.96, "arm": 0.96, "leg": 0.93, "neck": 0.95, "way": 0},
	"kanthaka_01": {"tall": 0.99, "wide": 0.94, "hips": 0.94, "deep": 0.95, "arm": 0.88, "leg": 0.92, "neck": 0.90, "way": 2},
	"mjolnir_01": {"tall": 0.925, "wide": 1.20, "hips": 1.13, "deep": 1.16, "belly": 0.10, "arm": 1.32, "leg": 1.22, "neck": 1.32, "head": 1.06, "way": 0},
	"gungnir_01": {"tall": 1.06, "wide": 0.93, "hips": 0.92, "deep": 0.88, "arm": 0.86, "leg": 0.87, "neck": 0.88, "way": 2},
}

## Where they sit at the controls of their own ship: how far they lie back (PilotFigure.lean), and
## how high and how far along the ship's model their hips are. In there nothing of them comes out
## through the hull or the glass.
const SEATS := {
	"fenrir_01": [0.30, -0.548, -2.742],
	"roc_01": [0.58, -0.444, -4.313],
	"yaksha_01": [0.58, -0.575, -4.270, 1.08],
	"seraph_01": [0.58, -0.513, -3.924],
	"azathoth_01": [0.58, -0.412, -3.299],
	"sleipnir_01": [0.54, -0.589, -2.788],
	"asterion_01": [0.44, -0.624, -4.091],
	"bayard_01": [0.58, -0.516, -2.957],
	"shoggoth_01": [0.58, -0.201, -2.819],
	"kanthaka_01": [0.58, -0.362, -3.651],
	"mjolnir_01": [0.58, -0.279, -2.524],
	"gungnir_01": [0.72, -0.480, -3.333],
}

static var _made := {}
static var _lock := Mutex.new()


static func has(racer: String) -> bool:
	return FACES.has(racer)


static func is_woman(racer: String) -> bool:
	return (FACES.get(racer, {}) as Dictionary).get("woman", false)


## Everything about one racer: the colors named in PilotLooks.PARTS and what FACES says.
static func of(racer: String) -> Dictionary:
	var known := {}
	var suit: Array = SUITS[racer]
	for i in PilotLooks.PARTS.size():
		known[PilotLooks.PARTS[i]] = Color(str(suit[i]))
	var face: Dictionary = FACES[racer]
	for key: String in face:
		known[key] = Color(str(face[key])) if key in ["skin", "hair", "light", "dark", "eyes", "lips", "brows", "jewel"] else face[key]
	return known


## The pieces of their body, their bare head with whatever they wear on it, and the head in
## the helmet, for PilotFigure.
static func outfit(racer: String) -> Array:
	return [_keep(racer + " body", func() -> Variant: return RacerBody.dressed(racer, of(racer))), bare(racer), cover(racer)]


## Their head with face, hair and hat.
static func bare(racer: String) -> Mesh:
	return _keep(racer + " bare", func() -> Variant: return RacerHeads.make(of(racer), is_woman(racer)))


## Their closed helmet, with the hair and the beards that hang out of it.
static func cover(racer: String) -> Mesh:
	return _keep(racer + " cover", func() -> Variant: return RacerHats.helmet(racer, of(racer), false))


## The helmet alone, to hold or to lay down.
static func loose(racer: String) -> Mesh:
	return _keep(racer + " loose", func() -> Variant: return RacerHats.helmet(racer, of(racer), true))


## Makes something once. Another thread that wants it meanwhile waits for it.
static func _keep(key: String, make: Callable) -> Variant:
	_lock.lock()
	if not _made.has(key):
		_made[key] = make.call()
	var made: Variant = _made[key]
	_lock.unlock()
	return made
