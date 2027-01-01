class_name ShipBuild
## The player's ships: which one they race, the ones they made, and how a ship is
## put together. A ready-made ship is one model (see Fleet). A ship of the
## player's own is made of parts, where any part fits any other. The parts come
## from art/ships/make_parts.py.

const PATH := "user://garage.cfg"
const DIR := "res://assets/parts/"
## The engine models run from z -3 to 3 with a radius of 1.6.
const MODEL_LENGTH := 6.0
const MODEL_RADIUS := 1.6
## The mesh every flame shares, and how much wider than the flame the glow round it is.
const FIRE_SIDES := 14
const FIRE_RINGS := 12
const FIRE_GLOW := 2.2
static var _fire: ArrayMesh

## Noses end at z -3, where bodies begin.
const NOSES := {
	"dart": {name = "Dart"},
	"needle": {name = "Needle"},
	"hammerhead": {name = "Hammerhead"},
	"shovel": {name = "Shovel"},
	"fork": {name = "Fork"},
	"open_intake": {name = "Open intake"},
	"beak": {name = "Beak"},
	"bullet": {name = "Bullet"},
	"aeolus_01": {name = "Bow fan"},
	"apollo_01": {name = "Nose wing"},
	"apollo_02": {name = "Show hood"},
	"ares_01": {name = "Ram"},
	"artemis_01": {name = "Twin prows"},
	"ascelpius": {name = "Padded arms"},
	"athena_01": {name = "Shield cap"},
	"atlas_01": {name = "Truck face"},
	"boreas_01": {name = "Manta horns"},
	"chronos_01": {name = "Hot rod"},
	"demeter_01": {name = "Spiked dome"},
	"dionysus_01": {name = "Crooked fin"},
	"eos_01": {name = "Stiletto"},
	"hades_01": {name = "Spikes"},
	"hecate_01": {name = "Duckbill"},
	"helios_01": {name = "Ringed spike"},
	"hephaestus": {name = "Anvil"},
	"hermes_01": {name = "Long prongs"},
	"hermes_02": {name = "Window nose"},
	"icarus_01": {name = "Quill"},
	"iris": {name = "Petal snout"},
	"medusa_01": {name = "Rocket stairs"},
	"nemesis_01": {name = "Arrowhead"},
	"nike_01": {name = "Canard nose"},
	"orion_01": {name = "Front wing"},
	"pan_01": {name = "Radial drill"},
	"pegasus_01": {name = "Blunt lance"},
	"poseidon_01": {name = "Spearhead"},
	"selene_01": {name = "Moon horns"},
	"triton_01": {name = "Shark jaw"},
	"zeus_01": {name = "King's stairs"},
	"zeus_02": {name = "Railgun"},
	"fenrir_01": {name = "Wolf jaw"},
	"roc_01": {name = "Hooked beak"},
	"yaksha_01": {name = "Vault prow"},
	"seraph_01": {name = "Flame canards"},
	"azathoth_01": {name = "Lamprey mouth"},
	"sleipnir_01": {name = "Barbed needle"},
	"asterion_01": {name = "Bull horns"},
	"bayard_01": {name = "Horse head"},
	"shoggoth_01": {name = "Bubble face"},
	"kanthaka_01": {name = "Boomerang"},
	"mjolnir_01": {name = "War hammer"},
	"gungnir_01": {name = "Leaf blade"},
}
## seat is the middle of the cockpit. side moves engines beside the body out, and
## back lifts one on top.
const BODIES := {
	"slim": {name = "Slim", seat = Vector3(0.0, 0.12, -1.6), side = 0.0, back = 0.0},
	"barrel": {name = "Barrel", seat = Vector3(0.0, 0.17, -1.6), side = 0.3, back = 0.0},
	"wide_deck": {name = "Wide deck", seat = Vector3(0.0, 0.1, -1.5), side = 0.55, back = 0.0},
	"wasp_waist": {name = "Wasp waist", seat = Vector3(0.0, 0.14, -1.6), side = 0.1, back = 0.0},
	"hunchback": {name = "Hunchback", seat = Vector3(0.0, 0.12, -1.8), side = 0.0, back = 0.6},
	"side_pods": {name = "Side pods", seat = Vector3(0.0, 0.12, -1.6), side = 0.75, back = 0.0},
	"twin_hull": {name = "Twin hull", seat = Vector3(0.0, 0.1, -1.5), side = 0.25, back = 0.0},
	"stripped_frame": {name = "Stripped frame", seat = Vector3(0.0, 0.02, -1.6), side = 0.0, back = -0.2},
	"aeolus_01": {name = "Flank fans", seat = Vector3(0.0, 0.2, -1.6), side = 0.23, back = 0.0},
	"apollo_01": {name = "Louvers", seat = Vector3(0.0, 0.2, -1.6), side = 0.48, back = 0.0},
	"apollo_02": {name = "Black scoops", seat = Vector3(0.0, 0.14, -1.6), side = 0.55, back = 0.1},
	"ares_01": {name = "Muscle car", seat = Vector3(0.0, 0.22, -1.6), side = 0.45, back = 0.0},
	"artemis_01": {name = "Catamaran", seat = Vector3(0.0, 0.16, -1.6), side = 0.62, back = 0.0},
	"ascelpius": {name = "Heartbeat deck", seat = Vector3(0.0, 0.2, -1.6), side = 0.5, back = 0.1},
	"athena_01": {name = "Shield", seat = Vector3(0.0, 0.2, -1.6), side = 0.85, back = 0.1},
	"atlas_01": {name = "Cargo deck", seat = Vector3(0.0, 0.24, -1.6), side = 0.27, back = 0.2},
	"boreas_01": {name = "Stingray", seat = Vector3(0.0, 0.13, -1.6), side = 0.75, back = 0.0},
	"chronos_01": {name = "Exhausts", seat = Vector3(0.0, 0.2, -1.6), side = 0.35, back = 0.0},
	"demeter_01": {name = "Keg", seat = Vector3(0.0, 0.27, -1.6), side = 0.42, back = 0.12},
	"dionysus_01": {name = "Side drum", seat = Vector3(0.0, 0.14, -1.6), side = 0.75, back = 0.0},
	"eos_01": {name = "Spindle", seat = Vector3(0.0, 0.22, -1.6), side = 0.0, back = 0.05},
	"hades_01": {name = "Spiked armor", seat = Vector3(0.0, 0.2, -1.6), side = 0.75, back = 0.0},
	"hecate_01": {name = "Torpedo bay", seat = Vector3(0.0, 0.22, -1.6), side = 0.15, back = 0.0},
	"helios_01": {name = "Halo", seat = Vector3(0.0, 0.19, -1.6), side = 0.1, back = 0.0},
	"hephaestus": {name = "Iron hearth", seat = Vector3(0.0, 0.3, -1.6), side = 0.4, back = 0.1},
	"hermes_01": {name = "Twin wedges", seat = Vector3(0.0, 0.19, -1.6), side = 0.72, back = 0.3},
	"hermes_02": {name = "Shuttle", seat = Vector3(0.0, 0.22, -1.6), side = 0.5, back = 0.45},
	"icarus_01": {name = "Plumage", seat = Vector3(0.0, 0.2, -1.6), side = 0.3, back = 0.0},
	"iris": {name = "Rainbow back", seat = Vector3(0.0, 0.16, -1.6), side = 0.1, back = 0.05},
	"medusa_01": {name = "Tube bundle", seat = Vector3(0.0, 0.22, -1.6), side = 0.48, back = 0.0},
	"nemesis_01": {name = "Stealth hull", seat = Vector3(0.0, 0.22, -1.6), side = 0.75, back = 0.12},
	"nike_01": {name = "Vented deck", seat = Vector3(0.0, 0.28, -1.6), side = 0.35, back = 0.12},
	"orion_01": {name = "Racing tub", seat = Vector3(0.0, 0.17, -1.6), side = 0.6, back = 0.1},
	"pan_01": {name = "Engine block", seat = Vector3(0.0, 0.22, -1.6), side = 0.38, back = 0.0},
	"pegasus_01": {name = "Tail boom", seat = Vector3(0.0, 0.13, -1.6), side = 0.0, back = 0.0},
	"poseidon_01": {name = "Trident deck", seat = Vector3(0.0, 0.24, -1.6), side = 0.6, back = 0.15},
	"selene_01": {name = "Crescent", seat = Vector3(0.0, 0.2, -1.6), side = 0.3, back = 0.0},
	"triton_01": {name = "Gills", seat = Vector3(0.0, 0.2, -1.6), side = 0.2, back = 0.1},
	"zeus_01": {name = "Pillar hall", seat = Vector3(0.0, 0.18, -1.6), side = 0.25, back = 0.1},
	"zeus_02": {name = "Twin beams", seat = Vector3(0.0, 0.16, -1.6), side = 0.42, back = 0.1},
	"fenrir_01": {name = "Wolf pelt", seat = Vector3(0.0, 0.24, -1.6), side = 0.26, back = 0.1},
	"roc_01": {name = "Clawed stern", seat = Vector3(0.0, 0.24, -1.6), side = 0.1, back = 0.2},
	"yaksha_01": {name = "Strongbox", seat = Vector3(0.0, 0.24, -1.6), side = 0.3, back = 0.0},
	"seraph_01": {name = "Fire spine", seat = Vector3(0.0, 0.2, -1.6), side = 0.35, back = 0.3},
	"azathoth_01": {name = "Many eyes", seat = Vector3(0.0, 0.26, -1.6), side = 0.3, back = 0.1},
	"sleipnir_01": {name = "Fletched tail", seat = Vector3(0.0, 0.2, -1.6), side = 0.0, back = 0.1},
	"asterion_01": {name = "Bull hump", seat = Vector3(0.0, 0.24, -1.6), side = 0.1, back = 0.6},
	"bayard_01": {name = "Saddle back", seat = Vector3(0.0, 0.22, -1.6), side = 0.0, back = 0.35},
	"shoggoth_01": {name = "Bubble back", seat = Vector3(0.0, 0.26, -1.6), side = 0.25, back = 0.45},
	"kanthaka_01": {name = "Saddle scoops", seat = Vector3(0.0, 0.22, -1.6), side = 0.5, back = 0.0},
	"mjolnir_01": {name = "Leather grip", seat = Vector3(0.0, 0.24, -1.6), side = 0.0, back = 0.0},
	"gungnir_01": {name = "Spear shaft", seat = Vector3(0.0, 0.22, -1.6), side = 0.25, back = 0.15},
}
const COCKPITS := {
	"bubble": {name = "Bubble"},
	"visor": {name = "Visor"},
	"greenhouse": {name = "Greenhouse"},
	"dome": {name = "Dome"},
	"tandem": {name = "Tandem"},
	"twin_bubbles": {name = "Twin bubbles"},
	"armoured": {name = "Armored"},
	"wedge": {name = "Wedge"},
	"aeolus_01": {name = "Fan canopy"},
	"apollo_01": {name = "Black hood"},
	"apollo_02": {name = "Sun visor"},
	"ares_01": {name = "Truck cab"},
	"artemis_01": {name = "Slung pod"},
	"ascelpius": {name = "Light bar"},
	"athena_01": {name = "Crest canopy"},
	"atlas_01": {name = "Windscreen"},
	"boreas_01": {name = "Low canopy"},
	"chronos_01": {name = "Chopped top"},
	"demeter_01": {name = "Hooped glass"},
	"dionysus_01": {name = "Sidecar"},
	"eos_01": {name = "Halo canopy"},
	"hades_01": {name = "Bunker"},
	"hecate_01": {name = "Eight panes"},
	"helios_01": {name = "Sun canopy"},
	"hephaestus": {name = "Smith's cab"},
	"hermes_01": {name = "Keyhole"},
	"hermes_02": {name = "Flight deck"},
	"icarus_01": {name = "Winged canopy"},
	"iris": {name = "Dewdrop"},
	"medusa_01": {name = "Strapped in"},
	"nemesis_01": {name = "Stealth cabin"},
	"nike_01": {name = "Finned canopy"},
	"orion_01": {name = "Airbox"},
	"pan_01": {name = "Stub cabin"},
	"pegasus_01": {name = "Long canopy"},
	"poseidon_01": {name = "Trident glass"},
	"selene_01": {name = "Teardrop"},
	"triton_01": {name = "Gill canopy"},
	"zeus_01": {name = "Throne"},
	"zeus_02": {name = "Thunder ears"},
	"fenrir_01": {name = "Wolf ears"},
	"roc_01": {name = "Plumed canopy"},
	"yaksha_01": {name = "Wheel hatch"},
	"seraph_01": {name = "Flame collar"},
	"azathoth_01": {name = "Tentacle hood"},
	"sleipnir_01": {name = "Arrow cabin"},
	"asterion_01": {name = "Horned cab"},
	"bayard_01": {name = "Mane canopy"},
	"shoggoth_01": {name = "Blister canopy"},
	"kanthaka_01": {name = "Draped canopy"},
	"mjolnir_01": {name = "Wound canopy"},
	"gungnir_01": {name = "Blade canopy"},
}
## flame is the size of its fire: width and height, as shares of the engine's radius.
## It comes out near the end of the engine, or as far along it as from says. low is how
## far below the middle, also as a share of the radius.
const ENGINES := {
	"barrel": {name = "Barrel", flame = Vector2(0.7, 0.7)},
	"spike": {name = "Spike", flame = Vector2(0.82, 0.82), from = 0.61},
	"cluster": {name = "Rocket cluster", flame = Vector2(0.85, 0.85)},
	"ring": {name = "Ring", flame = Vector2(0.84, 0.84), from = 0.87},
	"rotor": {name = "Rotor", flame = Vector2(0.3, 0.3)},
	"radial": {name = "Radial", flame = Vector2(0.65, 0.65)},
	"slab": {name = "Slab", flame = Vector2(1.15, 0.38)},
	"cage": {name = "Glowing core", flame = Vector2(0.8, 0.8)},
	"fan": {name = "Big fan", flame = Vector2(0.5, 0.5)},
	"scoop": {name = "Ram scoop", flame = Vector2(0.75, 0.75)},
	"claws": {name = "Claws", flame = Vector2(0.5, 0.5), from = 0.61},
	"coil": {name = "Coil stack", flame = Vector2(0.75, 0.75)},
	"hot_rod": {name = "Hot rod", flame = Vector2(0.55, 0.55), low = 0.1},
	"disc": {name = "Disc", flame = Vector2(0.9, 0.24)},
	"turbine": {name = "Turbine", flame = Vector2(0.7, 0.7)},
	"fenrir_01": {name = "Wolf pack", flame = Vector2(0.8, 0.8)},
	"roc_01": {name = "Talon egg", flame = Vector2(0.74, 0.74)},
	"yaksha_01": {name = "Vault door", flame = Vector2(0.86, 0.6)},
	"seraph_01": {name = "Burning heart", flame = Vector2(0.5, 0.5)},
	"azathoth_01": {name = "Hungry throat", flame = Vector2(0.72, 0.72)},
	"sleipnir_01": {name = "Feathered bolt", flame = Vector2(0.6, 0.6), from = 0.64},
	"asterion_01": {name = "Bull's lungs", flame = Vector2(0.42, 0.92)},
	"bayard_01": {name = "Mill wheel", flame = Vector2(0.7, 0.56)},
	"shoggoth_01": {name = "Bubble heap", flame = Vector2(0.6, 0.6)},
	"kanthaka_01": {name = "Saddled spike", flame = Vector2(0.62, 0.62), from = 0.68},
	"mjolnir_01": {name = "Hammerhead", flame = Vector2(0.66, 0.66)},
	"gungnir_01": {name = "Spear thrower", flame = Vector2(0.64, 0.64)},
	"aeolus_01": {name = "Twin winds", flame = Vector2(0.47, 0.47)},
	"apollo_01": {name = "Quad pipes", flame = Vector2(1.1, 0.26)},
	"apollo_02": {name = "Sunburst", flame = Vector2(0.68, 0.68)},
	"ares_01": {name = "War drum", flame = Vector2(0.7, 0.7)},
	"artemis_01": {name = "Bow and arrow", flame = Vector2(0.42, 0.42), from = 0.66},
	"ascelpius": {name = "Air bottles", flame = Vector2(0.62, 0.62)},
	"athena_01": {name = "Shield jet", flame = Vector2(0.76, 0.76)},
	"atlas_01": {name = "Hauler engines", flame = Vector2(0.67, 0.67)},
	"boreas_01": {name = "Ice crystal", flame = Vector2(0.6, 0.6)},
	"chronos_01": {name = "Clockwork", flame = Vector2(0.67, 0.67)},
	"demeter_01": {name = "Big bell", flame = Vector2(1.08, 1.08)},
	"dionysus_01": {name = "Wine jar", flame = Vector2(0.6, 0.6)},
	"eos_01": {name = "Diamond needle", flame = Vector2(0.44, 0.44), from = 0.63},
	"hades_01": {name = "Furnace", flame = Vector2(0.8, 0.6)},
	"hecate_01": {name = "Three rotors", flame = Vector2(0.8, 0.8)},
	"helios_01": {name = "Trumpets", flame = Vector2(1.0, 1.0)},
	"hephaestus": {name = "Forge", flame = Vector2(0.8, 0.66)},
	"hermes_01": {name = "Winged heel", flame = Vector2(0.62, 0.62)},
	"hermes_02": {name = "Money cage", flame = Vector2(0.9, 0.56), from = 0.8},
	"icarus_01": {name = "Feather coat", flame = Vector2(0.57, 0.57)},
	"iris": {name = "Prism", flame = Vector2(0.7, 0.6)},
	"medusa_01": {name = "Snake pit", flame = Vector2(1.0, 1.0)},
	"nemesis_01": {name = "Saw slot", flame = Vector2(0.8, 0.28), from = 0.9},
	"nike_01": {name = "Double jet", flame = Vector2(0.95, 0.42)},
	"orion_01": {name = "Racing slick", flame = Vector2(0.6, 0.6)},
	"pan_01": {name = "Drill radial", flame = Vector2(0.76, 0.76)},
	"pegasus_01": {name = "Prop star", flame = Vector2(0.5, 0.5)},
	"poseidon_01": {name = "Trident", flame = Vector2(1.05, 0.4)},
	"selene_01": {name = "Crescent jet", flame = Vector2(0.58, 0.58)},
	"triton_01": {name = "Shark mouth", flame = Vector2(0.6, 0.6)},
	"zeus_01": {name = "Temple", flame = Vector2(0.7, 0.62)},
	"zeus_02": {name = "Caught bolt", flame = Vector2(0.82, 0.46)},
}
## Each engine: middle x and y, front z, length, radius. An x other than 0 is
## mirrored. Wide engines reach 1.3 times the radius, and the ship may reach 3.1.
## ShipFit moves them from there when the wings are in the way.
const MOUNTS := {
	"side_by_side": {name = "Side by side", engines = [[1.2, -0.15, 0.2, 3.7, 0.64]]},
	"straight_arms": {name = "Straight arms", engines = [[2.3, -0.3, -0.7, 3.4, 0.61]]},
	"swept_arms": {name = "Swept arms", engines = [[2.3, -0.3, 1.3, 3.4, 0.61]]},
	"wingtips": {name = "Wingtips", engines = []},
	"on_its_back": {name = "On its back", engines = [[0.0, 1.0, 0.1, 3.6, 0.72]]},
	"stacked": {name = "Stacked", engines = [[1.4, 0.42, 0.2, 3.5, 0.48], [1.4, -0.68, 0.2, 3.5, 0.48]]},
	"out_front": {name = "Out front", engines = [[2.15, -0.35, -6.8, 3.6, 0.66]]},
	"one_big_one": {name = "One big one", engines = [[0.0, 0.05, 0.9, 4.0, 1.05]]},
}
## The small burners in the stern of some hulls, as [x, y, z, radius], the one on the left as well.
## They burn for the look of it and push nothing.
const HULL_FIRES := {
	"wide_deck": [[0.0, -0.3, 3.1, 0.155]], "hunchback": [[0.0, -0.18, 3.2, 0.214]], "twin_hull": [[0.78, -0.3, 3.2, 0.163]],
	"apollo_01": [[0.0, -0.25, 3.3, 0.203]], "artemis_01": [[1.13, -0.33, 3.1, 0.159]], "eos_01": [[0.0, -0.27, 3.45, 0.137]],
	"icarus_01": [[0.0, -0.25, 3.2, 0.159]], "iris": [[0.0, -0.21, 3.0, 0.115]], "orion_01": [[0.0, -0.26, 3.45, 0.185]],
	"medusa_01": [[0.0, -0.27, 3.0, 0.196], [0.66, 0.06, 3.18, 0.22], [0.82, -0.52, 2.86, 0.27], [1.25, -0.44, 3.38, 0.22]],
	"pan_01": [[0.0, -0.29, 2.7, 0.181]], "pegasus_01": [[0.0, -0.12, 3.5, 0.096]], "zeus_01": [[0.0, -0.25, 3.45, 0.159]],
	"roc_01": [[0.0, -0.24, 3.28, 0.319]], "seraph_01": [[0.0, -0.29, 3.2, 0.152]], "sleipnir_01": [[0.0, -0.23, 3.4, 0.107]],
	"bayard_01": [[0.0, -0.22, 3.3, 0.14]], "kanthaka_01": [[0.0, -0.26, 3.3, 0.148]], "mjolnir_01": [[0.0, -0.25, 3.45, 0.181]],
}
## The radius from which on one of them is as long as an engine's.
const FULL_FIRE := 0.45
## Which mounts sit against the body, and so move with its sides.
const BESIDE := ["side_by_side", "stacked"]
const WINGS := {
	"drooping": {name = "Drooping"},
	"upturned": {name = "Upturned"},
	"swept_back": {name = "Swept back"},
	"swept_forward": {name = "Swept forward"},
	"double": {name = "Double"},
	"box": {name = "Box"},
	"stub_fins": {name = "Stub fins"},
	"tall_tails": {name = "Tall tails"},
	"aeolus_01": {name = "Lift fans", tip = Vector3(3.09, -0.42, 1.4)},
	"apollo_01": {name = "Side skirts", tip = Vector3(2.8, -1.0, 1.25)},
	"apollo_02": {name = "Sun rays", tip = Vector3(3.04, -0.5, 1.7)},
	"ares_01": {name = "Big spoiler", tip = Vector3(3.0, -0.5, 1.2), high = 1.1, roof = 1.4},
	"artemis_01": {name = "Outriggers", tip = Vector3(3.12, -0.7, 2.8), high = 1.0, roof = 1.46},
	"ascelpius": {name = "Side fans", tip = Vector3(3.05, -0.2, 0.9)},
	"athena_01": {name = "Shield wings", tip = Vector3(2.95, 0.1, 2.6)},
	"atlas_01": {name = "Corner pods", tip = Vector3(2.86, -0.5, 2.6)},
	"boreas_01": {name = "Manta wings", tip = Vector3(3.14, -0.9, 3.0)},
	"chronos_01": {name = "Drag wing", tip = Vector3(2.95, -0.5, 1.0), roof = 1.2},
	"demeter_01": {name = "Four stubs", tip = Vector3(3.12, -0.62, 2.55)},
	"dionysus_01": {name = "Odd wings", tip = Vector3(3.1, -0.42, 0.75)},
	"eos_01": {name = "Diamond ring", tip = Vector3(3.08, 0.2, 2.0), high = 0.9, roof = 1.3},
	"hades_01": {name = "Spiked pods", tip = Vector3(2.76, -0.36, 1.3)},
	"hecate_01": {name = "Finned pods", tip = Vector3(3.1, -0.66, 1.0)},
	"helios_01": {name = "Sun ring", tip = Vector3(3.08, -0.35, 0.6)},
	"hephaestus": {name = "Bolted stubs", tip = Vector3(3.15, -0.5, 1.1)},
	"hermes_01": {name = "Side prongs", tip = Vector3(3.08, -0.3, 1.6)},
	"hermes_02": {name = "Short delta", tip = Vector3(3.1, -0.42, 1.9)},
	"icarus_01": {name = "Feather wings", tip = Vector3(3.1, -0.4, 2.15)},
	"iris": {name = "Rainbow wings", tip = Vector3(3.2, 0.2, -0.5)},
	"medusa_01": {name = "Rocket rack", tip = Vector3(3.12, -0.24, 2.75)},
	"nemesis_01": {name = "Sawtooth", tip = Vector3(3.0, -0.42, 2.0)},
	"nike_01": {name = "Sickle wings", tip = Vector3(3.05, -0.4, -1.2)},
	"orion_01": {name = "Open wheels", tip = Vector3(3.08, -0.62, 2.95), roof = 1.24},
	"pan_01": {name = "Caged pods", tip = Vector3(2.98, -0.2, 1.5)},
	"pegasus_01": {name = "Gull wings", tip = Vector3(3.1, -0.25, 1.85), roof = 1.42},
	"poseidon_01": {name = "Spear booms", tip = Vector3(3.13, -0.2, 2.9)},
	"selene_01": {name = "Moon wings", tip = Vector3(3.12, -0.34, 0.0)},
	"triton_01": {name = "Shark fins", tip = Vector3(3.1, -0.94, 2.0)},
	"zeus_01": {name = "Talons", tip = Vector3(3.05, -0.9, 2.9)},
	"zeus_02": {name = "Haunches", tip = Vector3(3.05, -0.45, 2.4)},
	"fenrir_01": {name = "Wolf tail", tip = Vector3(3.08, -0.38, 2.2)},
	"roc_01": {name = "Eagle wings", tip = Vector3(3.12, -0.16, 0.6)},
	"yaksha_01": {name = "Arch tail", tip = Vector3(3.05, -0.2, 1.6)},
	"seraph_01": {name = "Flame wings", tip = Vector3(3.08, -0.42, 2.1)},
	"azathoth_01": {name = "Tentacles", tip = Vector3(3.0, -0.62, 2.0)},
	"sleipnir_01": {name = "Eight legs", tip = Vector3(3.14, -0.5, 2.3)},
	"asterion_01": {name = "Longhorns", tip = Vector3(2.95, -0.3, 1.6)},
	"bayard_01": {name = "Swallow wings", tip = Vector3(3.1, 0.62, 2.7)},
	"shoggoth_01": {name = "Eyeball pods", tip = Vector3(3.08, -0.3, 1.4)},
	"kanthaka_01": {name = "W wings", tip = Vector3(2.5, -0.85, 1.7)},
	"mjolnir_01": {name = "Hammer pods", tip = Vector3(3.1, -0.32, 1.5)},
	"gungnir_01": {name = "Blade fins", tip = Vector3(2.75, -0.32, 1.3)},
	# Out of a pack by Dark Palette, see art/ships/pack_wings.py.
	"crossed": {name = "Crossed wings", tip = Vector3(3.05, -0.3, 1.9)},
	"long_pods": {name = "Long pods", tip = Vector3(3.05, -0.3, 2.4)},
	"forked": {name = "Forked wings", tip = Vector3(3.0, -0.55, 2.0)},
}
## What a ship can have on top of its wings. Ships have none unless the player picks one, and their
## engines and wings stay where they are with one. Out of the packs by Dark Palette, see
## art/ships/pack_wings.py. They are fitted like wings, see ShipFit._find_extra.
const NO_EXTRA := "none"
const EXTRAS := {
	"none": {name = "None"},
	"hoop": {name = "Roll hoop", tip = Vector3(1.4, 1.3, 2.9), high = 0.9, roof = 1.2},
	"bow_tie": {name = "Bow tie", tip = Vector3(2.7, 1.5, 3.0)},
	"paddles": {name = "Paddles", tip = Vector3(2.95, 1.3, 3.4)},
	"hooked_ends": {name = "Hooked ends", tip = Vector3(2.45, 1.42, 3.0)},
	"surfboard": {name = "Surfboard", tip = Vector3(2.0, 0.98, 2.75)},
}
const TIP_LENGTH := 2.8
const TIP_RADIUS := 0.44
## Where the body of a ship made of parts breaks, in z.
const BODY_BREAKS: Array[float] = [-1.2, 1.4]

const SLOTS := {"body": BODIES, "nose": NOSES, "cockpit": COCKPITS, "engine": ENGINES, "mount": MOUNTS, "wings": WINGS, "extra": EXTRAS}
## A new ship, before the player changes anything. Ships saved before there were
## noses, bodies, cockpits and colors get theirs from here too.
const START := {"name": "", "pilot": Portraits.MASKED, "body": "slim", "nose": "dart", "cockpit": "bubble", "engine": "ring", "mount": "out_front", "wings": "tall_tails", "extra": NO_EXTRA, "main": "", "accent": "", "glass": "", "flame": "", "gear": ""}

## Every race has most of the ready-made ships in it, so what takes long to work out
## is kept: their models, their meshes and the pieces they break into. The loader
## fills these in ahead, from its own thread.
static var _models := {}
static var _meshes := {}
static var _lows := {}
static var _wrecks := {}
## What is written down about each model file, or null where there is nothing.
static var _shapes := {}
static var _lock := Mutex.new()
## How often a model had to be asked for its triangles, which the graphics card
## has to hand back. With every model's ShipShape in place this stays 0.
static var fetched := 0


## The racing number of somebody who hasn't picked one, and how many there are to pick from.
const NUMBER := 33
const NUMBERS := 100

## The player's own ships by id, each {name, pilot, a part per slot, a color per slot},
## in the order made.
static func ships() -> Dictionary:
	var found := {}
	var kept: Dictionary = _read("ships", {})
	for id in kept:
		if not kept[id] is Dictionary:
			continue
		# A part that no longer exists falls back to the first ship's.
		var ship := START.duplicate()
		ship.name = str(kept[id].get("name", "Ship"))
		ship.pilot = Portraits.pilot_of(kept[id])
		for slot: String in SLOTS:
			if SLOTS[slot].has(kept[id].get(slot, "")):
				ship[slot] = kept[id][slot]
		ship.gear = _gear_in(kept[id])
		ship.merge(_colors(kept[id], true), true)
		found[str(id)] = ship
	return found


## Whether a part is cut from a whole ship: that of one of the racers, which it is then named after,
## or wings out of a pack.
static func is_from_racer(slot: String, id: Variant) -> bool:
	return SLOTS.has(slot) and (Fleet.has(str(id)) or slot == "wings" and WINGS.get(str(id), {}).has("tip"))


## Every ship there is to pick, by id.
static func everything() -> Array:
	return Fleet.all().keys() + ships().keys()


## The id of the ship the player races.
static func flying() -> String:
	# In a race of the career it is the ship of the career, whatever the garage shows.
	if Career.racing():
		return Career.SHIP
	# And on the track of the week it is the one that everybody flies there.
	if Weekly.flown:
		return Weekly.flown
	var id := str(_read("flying", Fleet.APOLLO))
	return id if Fleet.has(id) or ships().has(id) else Fleet.APOLLO


static func fly(id: String) -> void:
	_write("flying", id)


## Saves a ship of the player's own and flies it. Without an id it is a new one.
## Returns its id.
static func save_ship(ship: Dictionary, id := "") -> String:
	var all := ships()
	if id == "":
		var n := 1
		while all.has("ship_%d" % n):
			n += 1
		id = "ship_%d" % n
	all[id] = ship.duplicate()
	_write("ships", all)
	_write("flying", id)
	return id


static func delete_ship(id: String) -> void:
	var all := ships()
	all.erase(id)
	_write("ships", all)
	_write("flying", Fleet.APOLLO)


## The player's own racing number, 0 to 99. It is the same in every ship, and in the career.
static func number() -> int:
	return _as_number(_read("number", NUMBER))


static func set_number(to: int) -> void:
	_write("number", posmod(to, NUMBERS))


static func _as_number(from: Variant) -> int:
	return posmod(int(from), NUMBERS) if from is int or from is float else NUMBER


## A racing number as it is shown, always with two digits.
static func plate(of: int) -> String:
	return "%02d" % of


## Gives any ship its colors: main, accent and flame, as ShipPaint names them. One of the
## player's own gets its pilot too.
static func paint(id: String, colors: Dictionary) -> void:
	if not Fleet.has(id):
		var ship: Dictionary = ships()[id]
		ship.merge(_colors(colors, true), true)
		ship.pilot = Portraits.pilot_of(colors)
		save_ship(ship, id)
		return
	var all: Dictionary = _read("colors", {})
	all[id] = _colors(colors, true)
	_write("colors", all)


## A ship as another player's computer describes it, with nothing in it that this game
## doesn't know.
static func clean(choice: Variant, mine := false) -> Dictionary:
	var from: Dictionary = choice if choice is Dictionary else {}
	var id := str(from.get("ship", ""))
	if Fleet.has(id):
		return {"ship": id, "name": Fleet.all()[id].name, "gear": _gear_in(from)}.merged(_colors(from, mine))
	var ship := START.duplicate()
	ship.ship = "custom"
	ship.name = str(from.get("name", "Ship")).left(16)
	ship.pilot = Portraits.pilot_of(from)
	for slot: String in SLOTS:
		if SLOTS[slot].has(str(from.get(slot, ""))):
			ship[slot] = str(from[slot])
	ship.gear = _gear_in(from)
	ship.merge(_colors(from, mine), true)
	return ship


## The hover gear a ship was given, "" for the one that belongs to its body.
static func _gear_in(from: Dictionary) -> String:
	var gear := str(from.get("gear", ""))
	return gear if GearDesigns.ALL.has(gear) else ""


## Whether this is one of the racers' ships in other colors than it came in.
static func is_repainted(choice: Dictionary) -> bool:
	return Fleet.has(str(choice.get("ship", ""))) and _colors(choice) != _colors({})


## The same ship in the colors it came in.
static func in_own_colors(choice: Dictionary) -> Dictionary:
	return choice.merged(_colors({}), true)


## The same ship without what was painted by hand and without logos, for where nobody sees them.
static func plain(choice: Dictionary) -> Dictionary:
	return choice.merged({"coats": {}, "logos": []}, true)


## Everything about how a ship is painted. `mine` keeps what only matters on this computer.
static func _colors(from: Dictionary, mine := false) -> Dictionary:
	var colors := {}
	for slot: String in ShipPaint.SLOTS:
		var id := str(from.get(slot, ShipPaint.OWN))
		colors[slot] = id if ShipPaint.SLOTS[slot].has(id) else ShipPaint.OWN
	colors.coats = ShipPaint.clean_coats(from.get("coats"), Fleet.has(str(from.get("ship", ""))))
	colors.logos = ShipLogos.clean(from.get("logos"), mine)
	if mine:
		colors.logos = ShipLogos.follow(colors.logos)
	return colors


static func _read(key: String, otherwise: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(PATH)
	return config.get_value("garage", key, otherwise)


static func _write(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("garage", key, value)
	config.save(PATH)


## The ship to race, as model(), flames() and wreck_parts() take it.
static func load_choice() -> Dictionary:
	return choice_of(flying())


## A ready-made ship by its id with its colors, or everything about one of the
## player's own.
static func choice_of(id: String) -> Dictionary:
	if id == Career.SHIP:
		return Career.now.ship
	if Fleet.has(id):
		var kept: Dictionary = _read("colors", {})
		return {"ship": id, "name": Fleet.all()[id].name}.merged(_colors(kept.get(id, {}).merged({"ship": id}, true), true))
	return ships()[id].merged({"ship": "custom"})


## The ship as one model, its mesh the first child.
static func model(choice: Dictionary) -> Node3D:
	var mesh: ArrayMesh
	var paint: Material
	if Fleet.has(choice.ship):
		var ship: Dictionary = Fleet.all()[choice.ship]
		mesh = _fleet_mesh(choice.ship, ShipGear.of(choice), ShipPaint.is_by_part(choice))
		paint = ShipPaint.from_tones(ship.paint, choice) if ship.has("paint") else ShipPaint.from_picture(_pictures(ship.file), ship, choice)
	else:
		var pieces := _pieces(choice)
		mesh = _mesh(ShipGear.fit(_joined(pieces), ShipGear.of(choice), _hull_of(pieces)))
		paint = ShipPaint.from_tones(ShipPaint.PARTS_PAINT, choice)
	ShipLogos.dress(paint, choice, ShipLogos.FEWER if choice.has("owner") else ShipLogos.DOTS)
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.set_surface_override_material(0, paint)
	var root := Node3D.new()
	root.add_child(body)
	return root


static func _mesh(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A ready-made ship's mesh, with its own hover gear unless it is another. Every ship of its kind
## shares it.
static func _fleet_mesh(id: String, gear := id, by_part := false) -> ArrayMesh:
	if by_part:
		return _keep(_meshes, id + " " + gear + " by part", func() -> ArrayMesh:
			return _mesh(_by_part(id, _fleet_mesh(id, gear).surface_get_arrays(0), gear)))
	return _keep(_meshes, id + " " + gear, func() -> ArrayMesh:
		var written := ShipGear.ready_made(id, Fleet.all()[id].file) if gear == id else null
		if written:
			return _mesh(written.arrays())
		var arrays := _arrays(Fleet.all()[id].file)
		return _mesh(ShipGear.fit(arrays, gear, [], arrays, not Fleet.all()[id].has("paint"))))


## A ready-made ship's triangles, those of every part with a paint of their own.
static func _by_part(id: String, arrays: Array, gear := "") -> Array:
	var told := ShipRows.of(id, gear, arrays)
	if Fleet.all()[id].has("paint"):
		return ShipRows.laid_out(told[0], told[1], 1.0 / ShipPaint.ROWS, 0.5 / ShipPaint.ROWS)
	return ShipRows.laid_out(told[0], told[1], ShipPaint.APART)


## The body alone of a ship built from parts: what its hover gear goes into.
static func _hull_of(pieces: Array) -> Array:
	return _joined(pieces.filter(func(piece: Dictionary) -> bool: return piece.kind == "body"))


## The body of a ship built from parts with its hover gear, for the garage, where every part is a
## model of its own.
static func body_with_gear(choice: Dictionary) -> Array:
	var pieces := _pieces(choice)
	return ShipGear.fit(_hull_of(pieces), ShipGear.of(choice), _hull_of(pieces), _joined(pieces))


static func _model_of(file: String) -> PackedScene:
	return _keep(_models, file, func() -> PackedScene: return load(file))


## Whether a model file's ShipShape is there and can be used, so the model isn't needed.
static func has_shape(file: String) -> bool:
	return _shape(file) != null


## What is written down about a model file, or null. See ShipShape.
static func _shape(file: String) -> ShipShape:
	_lock.lock()
	var known := _shapes.has(file)
	var shape: ShipShape = _shapes.get(file)
	_lock.unlock()
	if not known:
		shape = ShipShape.of(file)
		_lock.lock()
		_shapes[file] = shape
		_lock.unlock()
	return shape


## The pictures a bought model is painted with: its colors, then what glows.
static func _pictures(file: String) -> Array:
	var shape := _shape(file)
	if shape and shape.paint:
		return [shape.paint, shape.glow]
	var material := _material(_model_of(file))
	return [material.albedo_texture, material.emission_texture]


## What was worked out before under this name, or else works it out now.
static func _keep(kept: Dictionary, id: String, make: Callable) -> Variant:
	_lock.lock()
	var found = kept.get(id)
	_lock.unlock()
	if found == null:
		found = make.call()
		_lock.lock()
		kept[id] = found
		_lock.unlock()
	return found


## The few points of a ship that can be its lowest, however it leans and tilts.
static func low_points(choice: Dictionary) -> PackedVector3Array:
	if Fleet.has(choice.ship):
		return _keep(_lows, choice.ship, func() -> PackedVector3Array: return _lowest(_arrays(Fleet.all()[choice.ship].file)[Mesh.ARRAY_VERTEX]))
	return _lowest(_joined(_pieces(choice))[Mesh.ARRAY_VERTEX])


static func _lowest(points: PackedVector3Array) -> PackedVector3Array:
	# Only the outline of each slice from front to back can touch anything.
	var slices := {}
	for at in points:
		var slice := floori(at.z * 2.0)
		if not slices.has(slice):
			slices[slice] = {}
		slices[slice][Vector2(at.x, at.y)] = at
	var outline := PackedVector3Array()
	for slice: Dictionary in slices.values():
		for corner in Geometry2D.convex_hull(PackedVector2Array(slice.keys())):
			outline.append(slice[corner])
	var found := {}
	for tilt in range(-30, 31, 10):
		for lean in range(-120, 121, 10):
			var down := -(Basis.from_euler(Vector3(deg_to_rad(tilt), 0.0, deg_to_rad(lean))).transposed().y)
			var furthest := -INF
			var lowest := Vector3.ZERO
			for at in outline:
				if at.dot(down) > furthest:
					furthest = at.dot(down)
					lowest = at
			found[lowest] = true
	return PackedVector3Array(found.keys())


## Does the slow work for a ready-made ship before anybody needs it.
static func make_ahead(id: String) -> void:
	var ship: Dictionary = Fleet.all()[id]
	_fleet_mesh(id)
	low_points({"ship": id})
	if not ship.has("paint"):
		_pictures(ship.file)
	wreck_parts({"ship": id}, preload("res://data/apollo_01.tres"))


## What it breaks into at the size it flies, in the form ShipWreck takes. See
## ShipParts.
static func wreck_parts(choice: Dictionary, stats: ShipStats) -> Array[Dictionary]:
	if Fleet.has(choice.ship):
		return _keep(_wrecks, choice.ship + (" by part" if ShipPaint.is_by_part(choice) else ""), func() -> Array[Dictionary]: return ShipParts.resized(_break_up(choice, stats), Ship.SIZE))
	return ShipParts.resized(_break_up(choice, stats), Ship.SIZE)


static func _break_up(choice: Dictionary, stats: ShipStats) -> Array[Dictionary]:
	if Fleet.has(choice.ship):
		var arrays := _arrays(Fleet.all()[choice.ship].file)
		if ShipPaint.is_by_part(choice):
			arrays = _by_part(choice.ship, arrays)
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(arrays[Mesh.ARRAY_VERTEX].size()))
		var ahead := INF
		var behind := -INF
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			ahead = minf(ahead, point.z)
			behind = maxf(behind, point.z)
		var breaks: Array[float] = []
		for share in stats.break_shares:
			breaks.append(lerpf(ahead, behind, share))
		return ShipParts.split(arrays, stats.wing_line, breaks)
	var parts: Array[Dictionary] = []
	for piece in _pieces(choice):
		if piece.kind == "body":
			var arrays := _arrays(DIR + "body_%s.glb" % choice.body).duplicate()
			if ShipPaint.is_by_part(choice):
				var row := ShipPaint.row_of("body")
				arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(Array(arrays[Mesh.ARRAY_TEX_UV]).map(func(at: Vector2) -> Vector2: return Vector2(at.x, row)))
			parts.append_array(ShipParts.split(arrays, stats.wing_line, BODY_BREAKS))
		else:
			parts.append(ShipParts._finish(piece.tris, piece.caps, piece.kind))
	return parts


## Its fire: a flame for each nozzle, pointing back. Their y scale is how long they
## are, and fire_up() says how hard the engine works.
static func flames(choice: Dictionary) -> Array[MeshInstance3D]:
	var spots := []
	if Fleet.has(choice.ship):
		spots = Fleet.all()[choice.ship].flames
	else:
		for engine in _engines(choice):
			var kind: Dictionary = ENGINES[choice.engine]
			var size: Vector2 = kind.flame * engine[4]
			spots.append([engine[0], engine[1] - kind.get("low", 0.0) * engine[4], engine[2] + engine[3] * kind.get("from", 0.96), size.x, size.y])
		spots.append_array(_hull_fires(choice))
	if _fire == null:
		_fire = _fire_mesh()
	var color := fire_color(choice)
	var found: Array[MeshInstance3D] = []
	for spot: Array in spots:
		var flame := MeshInstance3D.new()
		flame.mesh = _fire
		flame.set_instance_shader_parameter("color", color)
		flame.set_instance_shader_parameter("wide", smoothstep(1.7, 2.3, spot[3] / float(spot[4])))
		flame.set_instance_shader_parameter("phase", found.size() * 1.7 + randf() * TAU)
		flame.rotation.x = PI / 2.0
		flame.position = Vector3(spot[0], spot[1], spot[2])
		# It lies on its side, so its own z is the flame's height.
		flame.scale = Vector3(spot[3], 1.0, spot[4])
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if spot.size() > 5:
			flame.set_instance_shader_parameter("reach", spot[5])
			flame.set_meta("small", true)
		found.append(flame)
	return found


## What burns in the stern of the hull, like the other flames. An engine that sits over a burner
## covers it.
static func _hull_fires(choice: Dictionary) -> Array:
	var all := []
	var engines := _engines(choice)
	for one: Array in HULL_FIRES.get(choice.body, []):
		for side: float in ([1.0, -1.0] if one[0] else [1.0]):
			var at := Vector2(one[0] * side, one[1])
			if not engines.any(func(engine: Array) -> bool: return engine[2] + engine[3] > one[2] and at.distance_to(Vector2(engine[0], engine[1])) < engine[4]):
				all.append([at.x, at.y, one[2], one[3], one[3], clampf(one[3] / FULL_FIRE, 0.35, 1.0)])
	return all


static func fire_color(choice: Dictionary) -> Color:
	return ShipPaint.color(choice, "flame", Color(Fleet.all()[choice.ship].flame) if Fleet.has(choice.ship) else ShipPaint.FLAME)


## 0 is letting go, 1 full throttle and 2 a boost.
static func fire_up(flame: MeshInstance3D, power: float) -> void:
	flame.set_instance_shader_parameter("power", power)


## A tube of rings, which the shader gives its shape, and a disc of glow round its start.
static func _fire_mesh() -> ArrayMesh:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var add := func(i: int, along: float, wide: float, mark: float) -> void:
		var out := Vector3(cos(TAU * i / FIRE_SIDES), 0.0, sin(TAU * i / FIRE_SIDES))
		spots.append(out * wide + Vector3.UP * along)
		normals.append(out)
		uvs.append(Vector2(float(i) / FIRE_SIDES, mark))
	for i in FIRE_SIDES:
		for ring in FIRE_RINGS:
			var a := float(ring) / FIRE_RINGS
			var b := float(ring + 1) / FIRE_RINGS
			for corner: Array in [[i, a], [i, b], [i + 1, b], [i, a], [i + 1, b], [i + 1, a]]:
				add.call(corner[0], corner[1], 1.0, corner[1])
		for corner: Array in [[i, 0.0], [i, 1.0], [i + 1, 1.0]]:
			# Just under 0, where the flame begins.
			add.call(corner[0], 0.0, corner[1] * FIRE_GLOW, -0.001 - 0.999 * corner[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := _mesh(arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/engine_fire.gdshader")
	mesh.surface_set_material(0, material)
	return mesh


## Every engine on the ship, both sides, as [x, y, front z, length, radius].
static func _engines(choice: Dictionary) -> Array:
	var all := []
	for one: Array in ShipFit.of(choice).engines:
		all.append(one)
		if one[0] != 0.0:
			var other := one.duplicate()
			other[0] = -one[0]
			all.append(other)
	return all


## The nose, the body, the cockpit, each engine with the arm that holds it, and
## each side's wings with what there is on top of them. Kinds are what ShipWreck knows them as.
static func _pieces(choice: Dictionary) -> Array:
	var body: Dictionary = BODIES[choice.body]
	var pieces := [
		{kind = "hull", tris = _in_row(choice, "nose", ShipFit.nose(choice)), caps = []},
		{kind = "body", tris = _in_row(choice, "body", ShipFit.body(choice)), caps = []},
		{kind = "extra", tris = _in_row(choice, "cockpit", ShipFit.cockpit(choice)), caps = []}]
	var strut := "mount_" + str(choice.mount)
	var arms := {tris = [], caps = []}
	if ResourceLoader.exists(DIR + strut + ".glb"):
		arms.tris = ShipFit.arms(choice, _tris(strut))
		if choice.mount == "on_its_back" and body.back != 0.0:
			for tri: Array in arms.tris:
				for corner: Array in tri:
					corner[0].y += body.back
	elif choice.mount in BESIDE or choice.mount == "wingtips":
		arms.tris = ShipFit.struts(choice)
	arms.tris = _in_row(choice, "mount", arms.tris)
	var sides := ShipParts._slice(arms, Plane(Vector3.RIGHT, 0.0))
	for engine: Array in _engines(choice):
		var radius: float = engine[4] / MODEL_RADIUS
		var length: float = engine[3] / MODEL_LENGTH
		var place := Transform3D(Basis.from_scale(Vector3(radius, radius, length)), Vector3(engine[0], engine[1], engine[2] + engine[3] * 0.5))
		var arm: Dictionary = arms if engine[0] == 0.0 else sides[0 if engine[0] > 0.0 else 1]
		pieces.append({kind = "engine", tris = _in_row(choice, "engine", _tris("engine_" + str(choice.engine), place)) + arm.tris, caps = [] if engine[0] == 0.0 else arm.caps})
	for side in ShipParts._slice({tris = _in_row(choice, "wings", ShipFit.wings(choice, _tris("wings_" + str(choice.wings)))) + _in_row(choice, "extra", ShipFit.extra(choice)), caps = []}, Plane(Vector3.RIGHT, 0.0)):
		pieces.append({kind = "wing", tris = side.tris, caps = side.caps})
	return pieces


## Where the parts of a ship are painted differently, each has its own row of the paint.
static func _in_row(choice: Dictionary, part: String, tris: Array) -> Array:
	if not ShipPaint.is_by_part(choice):
		return tris
	var row := ShipPaint.row_of(part)
	return tris.map(func(tri: Array) -> Array: return tri.map(func(corner: Array) -> Array: return [corner[0], corner[1], Vector2(corner[2].x, row)]))


static func _joined(pieces: Array) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for piece in pieces:
		for tri in piece.tris:
			for corner in tri:
				points.append(corner[0])
				normals.append(corner[1])
				uvs.append(corner[2])
	return _mesh_arrays(points, normals, uvs)


static func _mesh_arrays(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	return arrays


## A model's points, normals, picture places and triangles. Every ship is drawn
## from just these, so that they are all the same kind of thing to draw. They come
## from the model's ShipShape where it has one.
static func _arrays(file: String) -> Array:
	var shape := _shape(file)
	if shape:
		return shape.arrays()
	return arrays_of_model(_model_of(file))


## The same, asked of the model itself. The graphics card has to hand them back for
## this, so the game only does it for a model nothing is written down about.
static func arrays_of_model(scene: PackedScene) -> Array:
	fetched += 1
	var root := scene.instantiate()
	var from: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var full := from.mesh.surface_get_arrays(0)
	var place := from.transform
	root.free()
	var arrays := _mesh_arrays(place * full[Mesh.ARRAY_VERTEX], Transform3D(place.basis, Vector3.ZERO) * full[Mesh.ARRAY_NORMAL], full[Mesh.ARRAY_TEX_UV])
	arrays[Mesh.ARRAY_INDEX] = full[Mesh.ARRAY_INDEX]
	return arrays


static func _material(scene: PackedScene) -> BaseMaterial3D:
	var root := scene.instantiate()
	var material: BaseMaterial3D = root.find_children("*", "MeshInstance3D", true, false)[0].mesh.surface_get_material(0)
	root.free()
	return material


## A part's triangles, each three [point, normal, uv], as ShipParts uses them.
static func _tris(part: String, place := Transform3D.IDENTITY) -> Array:
	var arrays := _arrays(DIR + part + ".glb")
	var turned := place.basis.inverse().transposed()
	var points: PackedVector3Array = place * arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var corners := []
	for i in points.size():
		corners.append([points[i], (turned * normals[i]).normalized(), uvs[i]])
	var tris := []
	for i in range(0, indices.size(), 3):
		tris.append([corners[indices[i]], corners[indices[i + 1]], corners[indices[i + 2]]])
	return tris
