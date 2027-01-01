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
	"apollo_01": ["c5252a", "fefefe", "85f5f7", "791029", "71132b", "22202c", "c5252a", "aaafc0"],
	"apollo_02": ["e7b130", "34353a", "f08a2a", "1a1a22", "1a1a22", "e7b130", "34353a", "fcdd53"],
	"ascelpius": ["7ad2a3", "b6283e", "d5fad3", "7a1b33", "4a8971", "22202c", "7ad2a3", "d5fad3"],
	"hephaestus": ["b14b24", "485054", "ff7a34", "313440", "2a2a32", "22202c", "a84d2e", "80868a"],
	"hermes_01": ["8ae729", "77449d", "b166e5", "472769", "472769", "22202c", "8ae729", "b166e5"],
	"hermes_02": ["b9248a", "991e6f", "f48de8", "671352", "5d144d", "b9248a", "b9248a", "f0b440"],
	"iris": ["503a8c", "3a909a", "c34bd6", "2e1f5b", "2e1f5b", "22202c", "503a8c", "88b5c0"],
	"zeus_01": ["2e59be", "fefefe", "7fd4f0", "19337b", "19337b", "2e59be", "2e59be", "aaafc0"],
	"zeus_02": ["3e4c53", "2f3a42", "f2f4a7", "1b1f21", "1b1f21", "3e4c53", "3e4c53", "ecd02c"],
	"aeolus_01": ["e8e7cc", "317d6a", "8ff3c1", "1c5152", "1c5152", "22202c", "e8e7cc", "a5a18d"],
	"ares_01": ["6d784f", "cd8028", "e8963a", "3b4033", "2f2a26", "6a3936", "6d784f", "b4b8c0"],
	"artemis_01": ["d5d9e1", "9d2b33", "f08cc0", "878ca2", "67172d", "d5d9e1", "d5d9e1", "8f94a8"],
	"athena_01": ["e6a928", "375cb5", "9ef6f6", "28377b", "28377b", "22202c", "375cb5", "e6a928"],
	"atlas_01": ["607796", "fc7004", "ff9a40", "3f4d6e", "2f3a56", "22202c", "607796", "c4c8d0"],
	"boreas_01": ["1e568d", "32b0b6", "7fe8f0", "142a63", "142a63", "1e568d", "1e568d", "e2e9ec"],
	"chronos_01": ["7a0734", "b4843f", "f3a150", "794a23", "3e0f2c", "22202c", "7a0734", "c98f34"],
	"demeter_01": ["61954e", "ebe1bd", "f6f9bb", "325f47", "5a3a24", "61954e", "61954e", "c9a24a"],
	"dionysus_01": ["ac337c", "b1e156", "9be04a", "521d4e", "521d4e", "cfc8d8", "ac337c", "b1e156"],
	"eos_01": ["fa7366", "e1d49b", "fad5a0", "9f3142", "923747", "9f3142", "fa7366", "f0bc48"],
	"hades_01": ["2f323e", "2a2c38", "e0623c", "181623", "181623", "22202c", "2f323e", "c4442e"],
	"hecate_01": ["694695", "e09035", "b8f0d0", "402861", "402861", "22202c", "694695", "e09035"],
	"helios_01": ["fc8204", "ebe2b6", "ffd24a", "a63712", "7f3a39", "3a2a2c", "fc8204", "f0bc48"],
	"icarus_01": ["f9a172", "bd2a30", "dc422b", "791029", "791029", "f9a172", "f9a172", "bd2a30"],
	"medusa_01": ["2b5e3d", "c8e62a", "e9f698", "10312d", "10312d", "22202c", "2b5e3d", "c8e62a"],
	"nemesis_01": ["929ba5", "ea3485", "ff8ad8", "595f70", "3a3d4c", "22202c", "929ba5", "ea3485"],
	"nike_01": ["1c8a60", "ebe2bd", "49aa80", "134f48", "134f48", "1c8a60", "1c8a60", "f0bc48"],
	"orion_01": ["4cbae7", "f97b12", "ffb648", "2b72a3", "2b72a3", "4cbae7", "4cbae7", "f97b12"],
	"pan_01": ["ac5433", "655358", "83ebec", "442a2c", "3a2426", "22202c", "90442a", "a8adb8"],
	"pegasus_01": ["1d99ea", "f579ae", "99edf1", "b8457b", "195ba7", "f579ae", "1d99ea", "99edf1"],
	"poseidon_01": ["195e89", "f4bf47", "85f5f7", "0e375a", "1c1c26", "195e89", "195e89", "f4bf47"],
	"selene_01": ["c8c4dc", "4d2d6e", "d89ff4", "2e194d", "2e194d", "c8c4dc", "c8c4dc", "d89ff4"],
	"triton_01": ["2e8486", "ededf1", "93efed", "14525e", "14525e", "22202c", "2e8486", "e8a88a"],
}
## Their heads. "skin", "hair", "eyes", "lips" and "brows" are colors, "light" and "dark" other
## colors in their hair. "wide" and "long" stretch the whole head, "bones" makes the skull wider or
## narrower at some heights. "nose" is how wide, long and big it is, "angry" how far the brows come
## down in the middle (degrees), "bushy" how thick they are and "open" how far the eyes are.
## The rest are names of what RacerHeads, RacerHats and RacerMore can make: "whiskers" is the color of a
## beard that isn't like the hair, "hang" the hair that comes out below the helmet.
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
	"apollo_01": {"skin": "f4ba92", "hair": "4e3d35", "light": "64503f", "eyes": "4a3328", "brows": "261a1d", "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.0, 1.0, 1.0), "angry": 5.0, "bushy": 1.3, "mouth": "line", "hairdo": "quiff", "high": 0.014, "shade": 0.95},
	"apollo_02": {"woman": true, "skin": "f4ba92", "hair": "2c1f20", "light": "f2c23c", "eyes": "4a3020", "brows": "21131a", "lips": "c4705c", "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 0.95, 0.95), "angry": 8.0, "liner": 1.2, "mouth": "smirk", "hairdo": "streaked tail", "hang": "tail", "earring": "hoop", "jewel": "f0bc48"},
	"ascelpius": {"skin": "915e45", "hair": "9799a1", "light": "b4b6be", "eyes": "2a1814", "brows": "6a6976", "wide": 0.98,
		"nose": Vector3(1.25, 1.0, 1.05), "angry": -4.0, "bushy": 1.3, "mouth": "smile", "beard": "trimmed", "hairdo": "swept", "hat": "round glasses", "marks": ["forehead", "folds"]},
	"hephaestus": {"skin": "f4ba92", "hair": "2a2226", "eyes": "33241f", "brows": "1b1a21", "wide": 0.98, "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.05, 1.05, 1.05), "angry": 9.0, "bushy": 1.4, "open": 0.85, "mouth": "sullen", "hairdo": "short", "hat": "smith", "marks": ["soot", "folds"]},
	"hermes_01": {"skin": "f4ba92", "hair": "12141e", "light": "2a323c", "eyes": "3a261e", "brows": "12141e", "wide": 0.96, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.0, 0.95), "angry": 6.0, "bushy": 1.25, "mouth": "laugh", "hairdo": "side spikes", "hat": "headset"},
	"hermes_02": {"skin": "f4ba92", "hair": "22242f", "light": "7a7e8a", "whiskers": "22202c", "eyes": "3a261e", "brows": "16151d", "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.0, 1.08, 1.05), "angry": 5.0, "bushy": 1.3, "open": 0.85, "mouth": "laugh", "beard": "pencil", "hairdo": "grey temples", "earring": "ring", "jewel": "f0b440", "marks": ["folds"]},
	"iris": {"woman": true, "skin": "f7d6c3", "hair": "f79d9c", "light": "f3de90", "eyes": "4a4878", "brows": "8a5a60", "lips": "d08a84", "wide": 0.95, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.85, 0.90, 0.85), "angry": -13.0, "open": 1.08, "mouth": "worried", "hairdo": "rainbow", "hang": "rainbow", "hat": "headphones", "freckles": true},
	"zeus_01": {"skin": "f4ba92", "hair": "aeaeac", "light": "c9c9c5", "dark": "72706e", "eyes": "35507a", "brows": "4a464a", "wide": 1.02, "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.15, 1.05, 1.15), "angry": 17.0, "bushy": 1.8, "open": 0.80, "mouth": "sullen", "beard": "trimmed", "hairdo": "steel", "marks": ["forehead", "frown", "folds"]},
	"zeus_02": {"woman": true, "skin": "e69f73", "hair": "1a1b22", "light": "fefefe", "dark": "0f0f15", "eyes": "4a2c20", "brows": "16151d", "lips": "b0604c", "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(1.05, 0.95, 1.0), "angry": 5.0, "bushy": 1.3, "liner": 1.1, "mouth": "laugh", "hairdo": "storm", "hang": "long", "hat": "storm goggles"},
	"aeolus_01": {"skin": "e3a57d", "hair": "8a705f", "eyes": "2a2a30", "brows": "33242a", "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(1.0, 1.1, 1.05), "angry": 3.0, "bushy": 1.2, "open": 0.68, "mouth": "line", "hairdo": "buzz", "marks": ["cheeks", "folds"]},
	"ares_01": {"skin": "d7a27e", "hair": "8a8688", "light": "a5a1a0", "eyes": "35302c", "brows": "5a5458", "wide": 1.04, "bones": [Vector2(-0.13, 1.5), Vector2(-0.09, 1.22), Vector2(-0.05, 1.08), Vector2(0.0, 1.02)],
		"nose": Vector3(1.25, 1.05, 1.2), "angry": 14.0, "bushy": 1.9, "open": 0.78, "mouth": "sullen", "beard": "walrus", "hairdo": "bald", "hat": "eyepatch", "marks": ["war scars", "forehead", "folds"]},
	"artemis_01": {"woman": true, "skin": "f3cfbb", "hair": "d8d2bd", "light": "eae7d6", "eyes": "7f9cc0", "brows": "7d6e68", "lips": "a8606c", "jewel": "9d2b33", "wide": 0.95, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.05, 0.95), "angry": 12.0, "open": 0.84, "liner": 1.2, "mouth": "line", "hairdo": "combed braid", "hang": "braid", "marks": ["cheeks"]},
	"athena_01": {"woman": true, "skin": "efb189", "hair": "2a2830", "light": "9a9ba6", "eyes": "3a261e", "brows": "1f1923", "lips": "b06a58", "wide": 0.97,
		"nose": Vector3(1.0, 1.05, 1.0), "angry": 10.0, "open": 0.84, "mouth": "line", "hairdo": "bun", "hat": "square glasses", "marks": ["folds"]},
	"atlas_01": {"skin": "c87f5a", "hair": "20202a", "light": "343642", "eyes": "2a1814", "brows": "191721", "wide": 1.12, "bones": [Vector2(-0.13, 1.5), Vector2(-0.09, 1.22), Vector2(-0.05, 1.08), Vector2(0.0, 1.02)],
		"nose": Vector3(1.40, 0.95, 1.10), "angry": -2.0, "bushy": 1.8, "mouth": "laugh", "beard": "round", "hairdo": "trucker knot", "hat": "headset", "marks": ["forehead"]},
	"boreas_01": {"woman": true, "skin": "f0d5d2", "hair": "cfe6e6", "light": "effaf5", "eyes": "78b4c8", "brows": "a8bcc4", "lips": "b87c84", "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.0, 0.95), "angry": 6.0, "open": 0.84, "mouth": "line", "hairdo": "frost braid", "hang": "braid", "hat": "fur hood", "marks": ["wind", "red nose tip"]},
	"chronos_01": {"skin": "f4ba92", "hair": "c4c7cc", "light": "e6e8e8", "whiskers": "dee0df", "eyes": "3a4a5c", "brows": "dee0df", "wide": 0.97,
		"nose": Vector3(1.20, 1.10, 1.20), "angry": -8.0, "bushy": 2.0, "open": 0.84, "mouth": "calm", "beard": "curled", "hairdo": "old sides", "hat": "loupe", "marks": ["forehead", "folds"]},
	"demeter_01": {"woman": true, "skin": "eeac82", "hair": "dcae4c", "light": "f5d46f", "eyes": "6a4a2c", "brows": "a8783a", "lips": "b8685a", "wide": 1.02, "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(1.10, 0.95, 1.0), "angry": 10.0, "bushy": 1.4, "mouth": "sullen", "hairdo": "farm braids", "hang": "braids", "hat": "bandana", "freckles": true, "marks": ["rosy"]},
	"dionysus_01": {"skin": "f0b189", "hair": "4c2856", "light": "6b3c78", "dark": "2f1338", "eyes": "4a3426", "brows": "2f1338", "wide": 0.98,
		"nose": Vector3(1.10, 1.05, 1.05), "angry": -9.0, "bushy": 1.5, "heavy": 0.5, "mouth": "smirk", "beard": "stubble", "hairdo": "party curls", "hat": "party shades", "marks": ["bags"]},
	"eos_01": {"woman": true, "skin": "fad0b7", "hair": "d1622a", "light": "e88a3e", "dark": "ab4821", "eyes": "6a4326", "brows": "a04a20", "lips": "d2706a", "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(0.90, 0.90, 0.90), "angry": -9.0, "open": 1.08, "mouth": "smile", "hairdo": "red_curls", "hang": "long", "freckles": true, "marks": ["flower"]},
	"hades_01": {"skin": "e8dbcb", "hair": "7e7f8a", "light": "a0a2ac", "eyes": "3a3c4a", "brows": "565864", "wide": 0.90, "long": 1.06, "bones": [Vector2(-0.12, 0.86), Vector2(-0.07, 0.88), Vector2(-0.03, 1.02), Vector2(0.0, 1.0)],
		"nose": Vector3(0.95, 1.20, 1.20), "angry": 3.0, "open": 0.80, "mouth": "smirk", "beard": "sideburns", "hairdo": "short", "hat": "top hat+dark glasses", "marks": ["cheeks", "folds", "forehead"]},
	"hecate_01": {"woman": true, "skin": "be7a59", "hair": "2c1a25", "light": "4a2e36", "dark": "1f1219", "eyes": "e0a030", "brows": "2c1a25", "lips": "8f4a40", "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(1.10, 0.95, 1.0), "angry": 7.0, "open": 0.88, "liner": 1.4, "mouth": "smirk", "hairdo": "hood curls", "hang": "curls", "hat": "hood", "earring": "hoop", "jewel": "e8c890"},
	"helios_01": {"skin": "de8860", "hair": "f2d98c", "light": "fbe7a4", "eyes": "3f7a9a", "brows": "a07d3d", "wide": 1.03, "bones": [Vector2(-0.13, 1.5), Vector2(-0.09, 1.22), Vector2(-0.05, 1.08), Vector2(0.0, 1.02)],
		"nose": Vector3(1.10, 1.0, 1.10), "angry": 7.0, "bushy": 1.5, "wink": true, "mouth": "laugh", "hairdo": "quiff", "high": 0.062, "shade": 0.85, "hat": "gold shades+headset left", "marks": ["plaster", "gold tooth", "folds"]},
	"icarus_01": {"skin": "f6c29e", "hair": "c98638", "light": "edb160", "eyes": "5a3a22", "brows": "6a3e24", "wide": 0.98, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(1.0, 0.90, 0.90), "angry": 9.0, "bushy": 1.3, "mouth": "laugh", "hairdo": "side spikes", "shade": 0.95, "freckles": true},
	"medusa_01": {"woman": true, "skin": "c2bd87", "hair": "24503a", "light": "396f48", "eyes": "9ad46a", "brows": "1b3a2c", "lips": "6f7a50", "wide": 0.97, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(1.05, 1.05, 1.0), "angry": 11.0, "bushy": 1.2, "open": 0.80, "liner": 1.4, "mouth": "line", "hairdo": "locks", "dark": "1a3a2c", "hang": "long", "marks": ["serpent", "cheeks"]},
	"nemesis_01": {"skin": "d9a184", "hair": "c9cfda", "light": "eaeef4", "dark": "aab0be", "eyes": "2c2c38", "brows": "8a8c98", "wide": 0.97,
		"nose": Vector3(0.9, 0.9, 0.8), "mask": true, "mouth": "line", "hairdo": "champion", "hang": "long"},
	"nike_01": {"woman": true, "skin": "ae6949", "hair": "17161c", "light": "2a2932", "eyes": "2a1814", "brows": "14121a", "lips": "7e3f38", "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(1.20, 0.95, 1.0), "angry": 7.0, "bushy": 1.2, "liner": 1.1, "mouth": "line", "hairdo": "big curls", "hang": "curls", "hat": "mint band", "earring": "drop", "jewel": "f0bc48"},
	"orion_01": {"skin": "e6a87e", "hair": "16141f", "light": "2c2c3a", "eyes": "3a261e", "brows": "16141f", "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.05, 1.0, 1.0), "angry": 5.0, "bushy": 1.45, "mouth": "laugh", "hairdo": "quiff", "high": 0.034, "shade": 0.70},
	"pan_01": {"skin": "edb087", "hair": "24989a", "light": "30b4aa", "dark": "1b7175", "whiskers": "3c2c2c", "eyes": "4a3a2c", "brows": "2f2226", "wide": 0.99, "bones": [Vector2(-0.12, 1.18), Vector2(-0.07, 1.06), Vector2(0.0, 1.0)],
		"nose": Vector3(1.10, 0.95, 1.05), "angry": 14.0, "bushy": 1.4, "open": 0.82, "mouth": "sullen", "beard": "tuft", "hairdo": "shark fin", "earring": "ring", "jewel": "d6dbe2", "marks": ["nose ring"]},
	"pegasus_01": {"woman": true, "skin": "f8c0a0", "hair": "dfe6f0", "light": "f8fbfe", "dark": "b7c0cf", "eyes": "4a6a8a", "brows": "a8adb8", "lips": "c22f3a", "wide": 1.03, "bones": [Vector2(-0.12, 1.06), Vector2(-0.06, 1.05), Vector2(0.0, 1.01)],
		"nose": Vector3(1.05, 1.0, 1.05), "angry": -8.0, "mouth": "laugh", "hairdo": "white bob", "earring": "wing", "jewel": "f0bc48", "marks": ["folds", "rosy"]},
	"poseidon_01": {"skin": "df926e", "hair": "33343d", "light": "7c7c82", "whiskers": "2b2b30", "eyes": "2a3a44", "brows": "2b2b2f", "wide": 1.08, "bones": [Vector2(-0.13, 1.5), Vector2(-0.09, 1.22), Vector2(-0.05, 1.08), Vector2(0.0, 1.02)],
		"nose": Vector3(1.35, 1.0, 1.20), "angry": 17.0, "bushy": 2.2, "open": 0.72, "mouth": "gritted", "beard": "sailor", "hairdo": "old sides", "hat": "captain", "marks": ["old scar", "gold tooth", "folds"]},
	"selene_01": {"woman": true, "skin": "f3c9b5", "hair": "111722", "light": "273248", "eyes": "4a3a5c", "brows": "14141e", "lips": "4e1f34", "wide": 0.97, "bones": [Vector2(-0.12, 0.9), Vector2(-0.07, 0.95), Vector2(0.0, 1.0)],
		"nose": Vector3(0.90, 1.0, 0.90), "angry": 6.0, "open": 0.88, "liner": 1.5, "mouth": "smirk", "hairdo": "bob", "earring": "drop", "jewel": "dfe6f4", "marks": ["beauty spot"]},
	"triton_01": {"skin": "7b4c3e", "hair": "1d3d44", "light": "2f6a70", "dark": "12252b", "eyes": "2a1a18", "brows": "1a1216", "wide": 0.98,
		"nose": Vector3(1.20, 1.0, 1.0), "angry": -9.0, "bushy": 1.3, "mouth": "calm", "beard": "stubble", "whiskers": "17121a", "hairdo": "sea curls", "earring": "tooth", "jewel": "eef0ee", "marks": ["glow dots"]},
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
	"apollo_01": ["c5252a", "fefefe", "2a3444", "5a9ac0", "broad"],
	"apollo_02": ["e7b130", "34353a", "2a3444", "5a9ac0", "half"],
	"ascelpius": ["7ad2a3", "b6283e", "2a3444", "5a9ac0", "broad"],
	"hephaestus": ["6b6058", "a84d2e", "2a3444", "5a9ac0", "half"],
	"hermes_01": ["8ae729", "77449d", "2a3444", "5a9ac0", "twin"],
	"hermes_02": ["991e6f", "3cc7e0", "2a3444", "5a9ac0", "broad"],
	"iris": ["503a8c", "a44999", "2a3444", "5a9ac0", "sides"],
	"zeus_01": ["2e59bd", "fefefe", "2a3444", "5a9ac0", "wings"],
	"zeus_02": ["3e4c53", "2a3036", "2a3444", "5a9ac0", "broad"],
	"aeolus_01": ["307a69", "8ff3c1", "1c5152", "8ff3c1", "top"],
	"ares_01": ["6d784f", "cd8028", "2a3444", "5a9ac0", "sides"],
	"artemis_01": ["d5d9e1", "9d2b33", "2a3444", "5a9ac0", "twin"],
	"athena_01": ["e6a928", "375cb5", "2a3444", "5a9ac0", "sides"],
	"atlas_01": ["607796", "fc7004", "2a3444", "5a9ac0", "broad"],
	"boreas_01": ["1d6896", "32b0b6", "2a3444", "5a9ac0", "top"],
	"chronos_01": ["7a0734", "f27f2a", "2a3444", "5a9ac0", "ring"],
	"demeter_01": ["61954e", "cd534c", "2a3444", "5a9ac0", "top"],
	"dionysus_01": ["aa337b", "b1e156", "2a3444", "5a9ac0", "half"],
	"eos_01": ["fa7366", "fabf8d", "2a3444", "5a9ac0", "top"],
	"hades_01": ["2f323e", "d95636", "2a3444", "5a9ac0", "broad"],
	"hecate_01": ["694695", "402861", "1f2430", "b07ae0", "ring"],
	"helios_01": ["fc8204", "ebe2b6", "2a3444", "5a9ac0", "twin"],
	"icarus_01": ["f9a172", "bd2a30", "2a3444", "5a9ac0", "wings"],
	"medusa_01": ["2b5d3d", "c8e62a", "2a3444", "5a9ac0", "sides"],
	"nemesis_01": ["929ba5", "595f70", "16161d", "e2407e", "broad"],
	"nike_01": ["1c8a60", "ebe2bd", "2a3444", "5a9ac0", "broad"],
	"orion_01": ["4cbae7", "f97b12", "2a3444", "5a9ac0", "twin"],
	"pan_01": ["90442a", "6a5a58", "2a3444", "5a9ac0", "half"],
	"pegasus_01": ["1d99ea", "f579ae", "2a3444", "5a9ac0", "wings"],
	"poseidon_01": ["195e89", "f4bf47", "2a3444", "5a9ac0", "ring"],
	"selene_01": ["c8c4dc", "4d2d6e", "2a3444", "5a9ac0", "half"],
	"triton_01": ["2e8486", "ededf1", "2a3444", "5a9ac0", "top"],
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
	"apollo_01": {"tall": 1.03, "wide": 1.03, "deep": 1.02, "arm": 1.03, "leg": 1.02, "neck": 1.04, "way": 0},
	"apollo_02": {"tall": 1.03, "wide": 0.98, "hips": 0.97, "arm": 0.95, "leg": 0.96, "neck": 0.95, "way": 1},
	"ascelpius": {"hips": 1.02, "deep": 1.03, "belly": 0.10, "way": 2},
	"hephaestus": {"tall": 1.02, "wide": 1.06, "deep": 1.06, "arm": 1.14, "leg": 1.04, "neck": 1.12, "way": 1},
	"hermes_01": {"tall": 0.99, "wide": 0.95, "hips": 0.94, "deep": 0.93, "arm": 0.90, "leg": 0.92, "neck": 0.92, "way": 0},
	"hermes_02": {"tall": 1.02, "wide": 1.02, "deep": 1.02, "belly": 0.06, "neck": 1.02, "way": 0},
	"iris": {"tall": 0.94, "wide": 0.92, "hips": 0.92, "deep": 0.93, "arm": 0.87, "leg": 0.89, "neck": 0.88, "head": 1.02, "way": 2},
	"zeus_01": {"tall": 1.05, "wide": 1.09, "hips": 1.03, "deep": 1.09, "belly": 0.10, "arm": 1.08, "leg": 1.05, "neck": 1.12, "way": 1},
	"zeus_02": {"tall": 1.01, "wide": 0.99, "hips": 0.97, "leg": 0.98, "neck": 0.96, "way": 0},
	"aeolus_01": {"tall": 1.02, "hips": 0.97, "deep": 0.98, "arm": 0.98, "leg": 0.97, "way": 2},
	"ares_01": {"tall": 1.02, "wide": 1.08, "hips": 1.03, "deep": 1.10, "belly": 0.10, "arm": 1.12, "leg": 1.07, "neck": 1.20, "way": 1},
	"artemis_01": {"tall": 1.06, "wide": 0.97, "hips": 0.95, "deep": 0.96, "arm": 0.94, "leg": 0.95, "neck": 0.93, "way": 2},
	"athena_01": {"wide": 0.98, "hips": 0.98, "deep": 0.98, "arm": 0.95, "leg": 0.97, "neck": 0.96, "way": 1},
	"atlas_01": {"tall": 1.09, "wide": 1.16, "hips": 1.10, "deep": 1.18, "belly": 0.28, "arm": 1.24, "leg": 1.18, "neck": 1.38, "head": 1.02, "way": 0},
	"boreas_01": {"tall": 1.02, "hips": 0.99, "deep": 1.03, "arm": 1.04, "neck": 0.98, "way": 2},
	"chronos_01": {"tall": 0.95, "wide": 0.94, "hips": 0.98, "deep": 0.98, "belly": 0.12, "arm": 0.89, "leg": 0.91, "neck": 0.92, "head": 1.02, "way": 2},
	"demeter_01": {"tall": 1.02, "wide": 1.05, "hips": 1.03, "deep": 1.02, "arm": 1.10, "leg": 1.06, "neck": 1.05, "way": 1},
	"dionysus_01": {"tall": 1.01, "wide": 0.98, "deep": 0.99, "belly": 0.10, "arm": 0.94, "leg": 0.95, "neck": 0.98, "way": 0},
	"eos_01": {"tall": 0.99, "wide": 0.94, "hips": 0.95, "deep": 0.95, "arm": 0.89, "leg": 0.93, "neck": 0.90, "way": 0},
	"hades_01": {"tall": 1.08, "wide": 0.93, "hips": 0.92, "deep": 0.88, "arm": 0.86, "leg": 0.87, "neck": 0.88, "way": 2},
	"hecate_01": {"tall": 1.01, "wide": 0.97, "hips": 0.99, "deep": 0.98, "arm": 0.93, "leg": 0.97, "neck": 0.94, "way": 0},
	"helios_01": {"tall": 1.04, "wide": 1.10, "hips": 1.02, "deep": 1.10, "arm": 1.18, "leg": 1.07, "neck": 1.22, "way": 0},
	"icarus_01": {"tall": 0.96, "wide": 0.95, "hips": 0.94, "deep": 0.93, "arm": 0.90, "leg": 0.91, "neck": 0.92, "head": 1.01, "way": 1},
	"medusa_01": {"tall": 1.05, "wide": 0.97, "hips": 0.97, "deep": 0.97, "arm": 0.95, "leg": 0.95, "neck": 0.94, "way": 0},
	"nemesis_01": {"tall": 1.08, "wide": 0.99, "hips": 0.95, "deep": 0.96, "arm": 0.94, "leg": 0.94, "neck": 0.96, "way": 2},
	"nike_01": {"tall": 1.03, "wide": 1.02, "hips": 0.99, "arm": 1.04, "leg": 1.04, "neck": 0.98, "way": 1},
	"orion_01": {"tall": 1.03, "wide": 1.05, "hips": 0.98, "deep": 1.05, "arm": 1.08, "leg": 1.04, "neck": 1.08, "way": 0},
	"pan_01": {"wide": 1.01, "hips": 0.97, "arm": 1.02, "leg": 0.98, "neck": 1.05, "way": 1},
	"pegasus_01": {"tall": 0.96, "wide": 0.99, "hips": 1.04, "deep": 1.04, "belly": 0.10, "arm": 0.98, "neck": 0.98, "head": 1.02, "way": 1},
	"poseidon_01": {"tall": 1.04, "wide": 1.13, "hips": 1.07, "deep": 1.15, "belly": 0.20, "arm": 1.18, "leg": 1.10, "neck": 1.30, "head": 1.02, "way": 0},
	"selene_01": {"tall": 1.02, "wide": 0.94, "hips": 0.95, "deep": 0.94, "arm": 0.88, "leg": 0.92, "neck": 0.88, "way": 0},
	"triton_01": {"tall": 1.02, "wide": 1.01, "hips": 0.97, "leg": 0.99, "way": 2},
}

## How they walk: "easy" or one of PilotMoves.GAITS. Who isn't in here walks as PilotFigure does.
const WALKS := {
	"apollo_02": "runway", "medusa_01": "runway", "selene_01": "runway", "roc_01": "runway", "seraph_01": "runway", "hermes_02": "runway",
	"artemis_01": "feminine", "athena_01": "feminine", "eos_01": "feminine", "hecate_01": "feminine", "nike_01": "feminine", "pegasus_01": "feminine", "kanthaka_01": "feminine", "dionysus_01": "feminine",
	"iris": "easy", "apollo_01": "easy", "ascelpius": "easy", "hermes_01": "easy", "aeolus_01": "easy", "chronos_01": "easy", "azathoth_01": "easy", "bayard_01": "easy", "triton_01": "easy", "sleipnir_01": "easy", "demeter_01": "easy",
	"helios_01": "swagger", "icarus_01": "swagger", "fenrir_01": "swagger", "pan_01": "swagger", "zeus_02": "swagger",
	"zeus_01": "upright", "ares_01": "upright", "nemesis_01": "upright", "orion_01": "upright", "gungnir_01": "upright", "hades_01": "upright", "boreas_01": "upright",
	"yaksha_01": "heavy", "atlas_01": "heavy",
	"hephaestus": "easy", "poseidon_01": "easy", "mjolnir_01": "easy", "asterion_01": "easy", "shoggoth_01": "easy",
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
	"apollo_01": [0.58, -0.265, 0.363],
	"apollo_02": [0.58, -0.531, -2.345],
	"ascelpius": [0.20, -0.462, -0.353],
	"hephaestus": [0.58, 0.029, -1.448],
	"hermes_01": [1.20, -0.268, -0.374],
	"hermes_02": [1.20, -0.358, -3.821],
	"zeus_01": [0.20, -0.553, 1.157],
	"zeus_02": [0.86, -0.197, -1.078],
	"aeolus_01": [0.58, -0.544, -2.615],
	"ares_01": [0.48, -0.316, -0.857],
	"artemis_01": [0.68, -0.386, -1.474],
	"athena_01": [0.68, -0.387, -2.351],
	"atlas_01": [0.20, -0.477, -2.907],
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
		known[key] = Color(str(face[key])) if key in ["skin", "hair", "light", "dark", "eyes", "lips", "brows", "jewel", "whiskers"] else face[key]
	return known


## The pieces of their body, their bare head with whatever they wear on it, and the head in
## the helmet, for PilotFigure.
static func outfit(racer: String) -> Array:
	return [_keep(racer + " body", func() -> Variant: return RacerBody.dressed(racer, of(racer))), bare(racer), cover(racer)]


## Their body as one skin on the bones of a PilotRig.
static func skin(racer: String) -> Array:
	return _keep(racer + " skin", func() -> Variant: return PilotRig.racer(RacerBody.dressed(racer, of(racer)), RacerBody.bones(racer)))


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
