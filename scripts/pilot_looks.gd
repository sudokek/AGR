class_name PilotLooks
## What each of the 40 pilots in Portraits.PILOTS wears and looks like as a figure (PilotFigure):
## the colors of their suit, their hair and skin, and the helmet or mask they are known by.
## PilotHeads makes their faces and hair, PilotCovers what they wear over them.
##
## Meshes are in the space of a head: its middle is at the origin, it is 0.2 m wide, 0.26 high
## and 0.23 deep, and it looks along -z.

## What the colors in SUITS are for. The neck is what shows between suit and helmet: a dark
## undersuit, a scarf, or skin with those who only wear a mask.
const PARTS: Array[String] = ["suit", "second", "trim", "gloves", "boots", "neck", "sleeves", "metal"]
## Suit, shoulders and side panels, lines, gloves, boots, neck, sleeves, and buckles or armor. The portraits
## only show the shoulders, the rest goes on in the same colors.
const SUITS := {
	"custom_ship": ["e4edf2", "4d5f67", "87d6d2", "313440", "313440", "1a1b24", "e4edf2", "aeb6cd"],
	"pilot_scrap": ["c9962d", "9a4b31", "b69b7b", "396ea2", "44495a", "6d7877", "c9962d", "848d8d"],
	"pilot_scrap_rusty": ["bb8526", "8e3f2a", "f07f2c", "5d302d", "4f2e2c", "22202c", "8a5623", "848d8d"],
	"pilot_astronaut": ["f2f3f6", "f3711c", "e4b94a", "8a909e", "616876", "9da1b2", "f2f3f6", "e4b94a"],
	"pilot_astronaut_gold": ["f2f3f6", "c6cad9", "d9a83e", "f3711c", "f3711c", "787f8c", "f2f3f6", "f6cc51"],
	"pilot_screen": ["394149", "262934", "58dfe2", "1c1e28", "1c1e28", "22202c", "394149", "4a5560"],
	"pilot_robot": ["344268", "f0efd2", "e2494a", "3b3b47", "f0efd2", "3b3b47", "2c385c", "6d7474"],
	"pilot_robot_antenna": ["344268", "f0efd2", "e2494a", "3981ba", "3981ba", "3b3b47", "344268", "857974"],
	"pilot_robot_scratched": ["2c3653", "cac1a7", "b63b3c", "5d5e62", "4b4c55", "3b3b47", "2c3653", "64696b"],
	"pilot_robot_smooth": ["3a4b78", "f9f9f1", "f05052", "f0efd2", "1e2345", "36313a", "3a4b78", "9b9086"],
	"pilot_desert": ["ae9262", "772826", "7d493e", "4b2d29", "533935", "937554", "a68962", "c89a48"],
	"pilot_knight": ["4f697f", "894fbd", "a359ce", "28364c", "3a4e66", "28364c", "4f697f", "d8a64a"],
	"pilot_knight_gold": ["4f697f", "6e3b9f", "e4b952", "6e3b9f", "a37741", "28364c", "43276e", "e4b952"],
	"pilot_knight_dark": ["40566c", "5d3590", "7ea2b7", "1e2939", "1e2939", "28364c", "334157", "9a6329"],
	"pilot_fox": ["2a2d37", "bd2a30", "eceef4", "191922", "191922", "191922", "bd2a30", "d9a35e"],
	"pilot_fox_dark": ["23252e", "a3252c", "d9a35e", "16161e", "16161e", "191922", "23252e", "d9a35e"],
	"pilot_fox_gold": ["2a2d37", "d02a30", "f8dc82", "d02a30", "620f1f", "191922", "ae2024", "f3ca74"],
	"pilot_braid": ["f2f2f6", "f62f8a", "e66ca3", "f62f8a", "942d64", "1a1822", "e6e6ee", "fa80b9"],
	"pilot_braid_white": ["f8f8fb", "dcdde8", "ee58c4", "f8f8fb", "fd96ca", "1a1822", "f8f8fb", "fd96ca"],
	"pilot_jet": ["66764e", "414732", "abf061", "1a1a22", "24262e", "24262e", "66764e", "9da1b2"],
	"pilot_beetle": ["14575a", "11a051", "dba04a", "0b2934", "0b2934", "181b2a", "14575a", "dba04a"],
	"pilot_beetle_small": ["0c9048", "22c868", "d9923e", "14575a", "14575a", "181b2a", "14575a", "d9923e"],
	"pilot_gem": ["c2d4e8", "79c9ed", "fdfeff", "b9a0e7", "9f8bd6", "465279", "c2d4e8", "bcf5f9"],
	"pilot_gem_blue": ["b0c4e2", "58ace4", "f2f8ff", "5e93cf", "486190", "39476d", "b0c4e2", "95e2f5"],
	"pilot_wrestler": ["1a4db5", "bec2ca", "94e1ec", "22202c", "bec2ca", "22202c", "333e4d", "bec2ca"],
	"pilot_wrestler_masked": ["1a4db5", "e6eaf2", "94e1ec", "1a4db5", "0d2c78", "1b1a29", "333e4d", "bec2ca"],
	"pilot_doll": ["f4f4f7", "d02029", "ea6c74", "d02029", "22202c", "d9a184", "f4f4f7", "d02029"],
	"pilot_masquerade": ["871f37", "313440", "e6b450", "191824", "3a0c1a", "c48462", "871f37", "e6b450"],
	"pilot_moth": ["efe8c8", "a88fd0", "9a3fe0", "8e70b0", "795ba3", "f9d6cc", "efe8c8", "d6bda5"],
	"pilot_valkyrie": ["68c0ed", "bdc6d5", "adf2f7", "8a95a8", "bdc6d5", "f0b496", "3b84bc", "bdc6d5"],
	"pilot_neon": ["27272f", "1e9da2", "e02af0", "141420", "168b93", "9c5f48", "1e9da2", "4a4a56"],
	"pilot_outlaw": ["7f5a41", "445e7d", "d66b38", "482c28", "482c28", "f4ba92", "7f5a41", "a97e64"],
	"pilot_sugar": ["242730", "f9891d", "ee5f95", "f9891d", "1b1c25", "d09267", "242730", "f9c64a"],
	"pilot_queen": ["49309c", "2e186b", "f6c860", "2c1762", "2c1762", "884e38", "49309c", "f6c860"],
	"pilot_popstar": ["f8f8fb", "f878a1", "f0d860", "fda1c7", "f878a1", "f4ba92", "f878a1", "fbee8f"],
	"pilot_ice": ["86d5f5", "effafd", "f8fdff", "effafd", "4790c5", "f7d4c4", "86d5f5", "baf2fc"],
	"pilot_ice_tiara": ["7accf0", "f6fbfe", "c4ecfa", "4790c5", "f6fbfe", "f7d4c4", "7accf0", "b8e5f6"],
	"pilot_widow": ["292932", "6f202c", "d23c52", "6f202c", "16151d", "a46449", "6f202c", "46485a"],
	"pilot_siren": ["195b6b", "e3e0e5", "83efe2", "0d3f48", "0d3f48", "d9a074", "195b6b", "d6d2f1"],
	"pilot_siren_star": ["195b6b", "d6d2f1", "83efe2", "e3e0e5", "247265", "d9a074", "195b6b", "f0a060"],
}
## Their faces: skin, hair and how it is worn (see PilotHeads.hair), eyes, and what else there
## is to them. Where a portrait shows none of it they were given one, so that nobody is alike.
const FACES := {
	"custom_ship": {"skin": "dda27c", "hair": "4a3020", "hairdo": "side", "eyes": "5a3a22"},
	"pilot_scrap": {"skin": "ecb798", "hair": "c0662a", "hairdo": "messy", "eyes": "3f78a8", "beard": "short", "freckles": true},
	"pilot_scrap_rusty": {"skin": "8f5c3e", "hair": "2a1c18", "hairdo": "mohawk", "eyes": "3a2418", "beard": "stubble", "jaw": 1.05},
	"pilot_astronaut": {"skin": "c88c64", "hair": "5b5a60", "hairdo": "short", "eyes": "3a5a78", "beard": "mustache"},
	"pilot_astronaut_gold": {"skin": "f0c09c", "hair": "dcb060", "hairdo": "swept", "eyes": "4a88b8"},
	"pilot_desert": {"skin": "a86e4a", "hair": "241a18", "hairdo": "tied", "eyes": "4a6a3a", "beard": "full"},
	"pilot_knight": {"skin": "e2ae8a", "hair": "6a4228", "hairdo": "long", "eyes": "4a6a8a", "beard": "goatee"},
	"pilot_knight_gold": {"skin": "d89a70", "hair": "8a3c20", "hairdo": "swept", "eyes": "6a4a20", "beard": "full"},
	"pilot_knight_dark": {"skin": "efcdb6", "hair": "1c1c26", "hairdo": "long", "eyes": "7a8a9c", "scar": true, "jaw": 0.92},
	"pilot_fox": {"skin": "e4b48e", "hair": "1e1a20", "hairdo": "knot", "eyes": "3a2418", "jaw": 0.92},
	"pilot_fox_dark": {"skin": "6b4430", "hair": "1c1618", "hairdo": "dreads", "eyes": "2e1c14", "beard": "goatee"},
	"pilot_fox_gold": {"skin": "e8b890", "hair": "e2e2ea", "hairdo": "spiky", "eyes": "8a5a20", "brows": "4a4048", "jaw": 0.90},
	"pilot_braid": {"skin": "f2c4a4", "hair": "22202a", "hairdo": "braid_right", "eyes": "5a3a22", "lips": "d86a80"},
	"pilot_braid_white": {"skin": "b87a54", "hair": "201c26", "hairdo": "braid_left", "eyes": "4a6a3a", "lips": "b84a5c"},
	"pilot_jet": {"skin": "a5694f", "hair": "2a201e", "hairdo": "buzz", "eyes": "3a2418", "beard": "stubble", "jaw": 1.06},
	"pilot_beetle": {"skin": "c68e62", "hair": "2e2018", "hairdo": "curls", "eyes": "4a6a30", "jaw": 0.95},
	"pilot_beetle_small": {"skin": "f2c6a6", "hair": "b98444", "hairdo": "mop", "eyes": "3a7a5a", "freckles": true, "jaw": 0.94},
	"pilot_wrestler": {"skin": "b87c58", "hair": "241a18", "hairdo": "bald", "eyes": "3a2418", "beard": "horseshoe", "jaw": 1.12},
	"pilot_wrestler_masked": {"skin": "875640", "hair": "1c1616", "hairdo": "flat", "eyes": "2e1c14", "beard": "short", "jaw": 1.10},
	"pilot_doll": {"skin": "e2ab8c", "hair": "22202c", "hairdo": "doll", "eyes": "3a2a2a", "lips": "c8323e"},
	"pilot_masquerade": {"skin": "c48462", "hair": "a04522", "hairdo": "waves_left", "eyes": "6a3820", "lips": "7c1c30", "earring": "e6b450"},
	"pilot_moth": {"skin": "f9d6cc", "hair": "b69ae0", "hairdo": "lavender", "eyes": "7a5ab0", "lips": "c0a0e0", "brows": "8a70b8"},
	"pilot_valkyrie": {"skin": "f7c3a5", "hair": "efe6bc", "hairdo": "wind", "eyes": "4a88b8", "lips": "c87868", "brows": "b89a60"},
	"pilot_neon": {"skin": "9c5f48", "hair": "18b4ac", "hairdo": "high_tail", "eyes": "2a7a7a", "lips": "8a2c48", "brows": "2a1a1c"},
	"pilot_outlaw": {"skin": "f4ba92", "hair": "b5481f", "hairdo": "red_curls", "eyes": "3f9a44", "lips": "c05a50", "freckles": true},
	"pilot_sugar": {"skin": "d09267", "hair": "20222b", "hairdo": "black_waves", "eyes": "3a2418", "lips": "c83a5c", "earring": "f0b83c"},
	"pilot_queen": {"skin": "884e38", "hair": "1c1d23", "hairdo": "thin_braids", "eyes": "3a2a20", "lips": "dea62c", "earring": "f6c860"},
	"pilot_popstar": {"skin": "f4ba92", "hair": "f98cb8", "hairdo": "two_tails", "eyes": "4a7ac0", "lips": "e0607c", "brows": "c05a88", "earring": "fbdc5a"},
	"pilot_ice": {"skin": "f7d4c4", "hair": "e2ecf4", "hairdo": "ice_braid", "eyes": "6cb1d6", "lips": "8cc4e0", "brows": "a5b7d1", "earring": "9de1f7"},
	"pilot_ice_tiara": {"skin": "f9dacb", "hair": "eef4f8", "hairdo": "half_braid", "eyes": "5a90b8", "lips": "e08ab4", "brows": "a5b7d1", "earring": "86d5f5"},
	"pilot_widow": {"skin": "a46449", "hair": "c0c1c8", "hairdo": "silver_side", "eyes": "4a2a24", "lips": "701226", "brows": "3a2a2c", "earring": "f4f4f6"},
	"pilot_siren": {"skin": "d9a074", "hair": "3d9e80", "hairdo": "sea_waves", "eyes": "2a7a78", "lips": "ec6a58", "brows": "1f5a4c", "earring": "f0eef4"},
	"pilot_siren_star": {"skin": "c98c62", "hair": "36907a", "hairdo": "sea_left", "eyes": "2a6a58", "lips": "e4604e", "brows": "1f5a4c", "earring": "f0eef4"},
}
## The one in the white helmet as a woman.
const HER := {"skin": "eab795", "hair": "7a4a2a", "hairdo": "tail", "eyes": "4a6a3a", "lips": "cc6a68"}

## Helmets that hide the whole head, where nobody could say whose face is under it. In the career
## the player picks one of heads() for them. The others show skin or hair of their own, or have no
## face at all.
const FULL: Array[String] = ["custom_ship", "pilot_scrap", "pilot_scrap_rusty", "pilot_astronaut", "pilot_astronaut_gold", "pilot_desert", "pilot_knight", "pilot_knight_gold", "pilot_knight_dark", "pilot_fox", "pilot_fox_dark", "pilot_fox_gold", "pilot_beetle", "pilot_beetle_small", "pilot_wrestler_masked"]

static var _made := {}
static var _lock := Mutex.new()


## Everything about one pilot: the colors named in PARTS, their skin and hair, and what else
## FACES says about them. `head` is somebody else whose face they have, see FULL.
static func of(pilot: String, woman := false, head := "") -> Dictionary:
	var id := pilot if SUITS.has(pilot) else Portraits.MASKED
	var known := {"skin": Color("3b3b47"), "hair": Color("3b3b47"), "hairdo": "bald", "eyes": Color("3a2418"), "beard": ""}
	var suit: Array = SUITS[id]
	for i in PARTS.size():
		known[PARTS[i]] = Color(str(suit[i]))
	var from := head_of(id, head)
	var face: Dictionary = HER if woman and from == Portraits.MASKED else FACES.get(from, {})
	for key: String in face:
		known[key] = Color(str(face[key])) if key in ["skin", "hair", "eyes", "lips", "brows", "earring"] else face[key]
	return known


## The helmet, mask or head that everybody knows them by.
static func cover(pilot: String) -> Mesh:
	return _keep(pilot if SUITS.has(pilot) else Portraits.MASKED, func(id: String) -> Mesh: return PilotCovers.make(id, of(id)))


## Only what comes off when they take it off: the helmet, or the mask without the head and hair it
## sits on. To hold in a hand or to lay down somewhere, in the space of a head as well.
static func loose(pilot: String) -> Mesh:
	var id := pilot if SUITS.has(pilot) else Portraits.MASKED
	return _keep(id + "_loose", func(_name: String) -> Mesh: return PilotCovers.make(id, of(id), true))


## Their bare head with face and hair, for the shed. Those in Portraits.OWN_HEAD have their cover.
static func bare(pilot: String, woman: bool, head := "") -> Mesh:
	if pilot in Portraits.OWN_HEAD:
		return cover(pilot)
	var id := pilot if SUITS.has(pilot) else Portraits.MASKED
	var her := Portraits.is_woman({"pilot": id, "woman": woman})
	var from := head_of(id, head)
	return _keep(from + ("_her" if her else "_him"), func(_name: String) -> Mesh: return PilotHeads.make(of(from, her), her))


## The faces there are to pick from, each by the pilot it belongs to otherwise.
static func heads(woman: bool) -> Array[String]:
	var found: Array[String] = []
	for id: String in FACES:
		if id == Portraits.MASKED or (id in Portraits.WOMEN) == woman:
			found.append(id)
	return found


## Whose face somebody has: the one that was picked for a helmet that hides it, or their own.
static func head_of(pilot: String, head: String) -> String:
	return head if pilot in FULL and FACES.has(head) else pilot


## Makes something once. Another thread that wants it meanwhile waits for it.
static func _keep(key: String, make: Callable) -> Mesh:
	_lock.lock()
	if not _made.has(key):
		_made[key] = make.call(key)
	var mesh: Mesh = _made[key]
	_lock.unlock()
	return mesh
