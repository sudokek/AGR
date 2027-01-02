class_name Scenery
extends Node3D
## What stands beside a track. A track names one or more KINDS, and they take
## turns along the lap, melting into each other where they meet.

## Everything beside the track is this much larger than its numbers here say: the
## things, how far away they stand, the hills and the drop below the road.
const BIGGER := 1.4
## things: model, how many per km of lap, smallest and largest size, and how far
## from the road at most (m). "sea" things stand in water, everything else on land.
## ground: the colours of level ground, of slopes and of patches, for the kinds that
## don't have their own in _color_of. plain: the ground is a flat floor far below, as
## under a city. floats: there is no ground at all, and the things hang in space.
## over: models that span the road, and how many per km. edge: slim ones in an even beat
## right behind both walls, and how many per km. Both are used at the size they are modelled.
## beside: the file those two are in, if it isn't the kind's own.
## row: models that stand side by side along the road with their front (+z) to it, how often
## each comes, and how far from the middle of the road the row is (m). With true after that,
## the next one waits for its room, however wide it is.
## face: things that turn their front to the road. wind: things that all point the same way.
## groups: things that belong together, set up along the road in line with it. Each group
## as [how far out its middle is, how far along it reaches, how far out it reaches, [[model,
## along the road, up, further out, size, degrees turned], ...]], in m. They take turns, on
## one side of the road and then on the other, with GROUP_GAP of open space in between.
## groves: things stand together with others of their kind, with open land in between.
## of: the kind whose models it uses, for another place in the same world. own: it has a file
## of its own as well.
## cave: the road runs through caves, with rock all round. [half as wide as the narrowest and
## as the widest are, how high their ceilings are over the road at least and at most] (m).
## hang: like things, but these hang from its ceiling. pillars: things that reach into it.
## swell: how much rougher the sea is than usual. water: its two colors. anywhere: things may
## stand on land and in the water.
## steady: things far off are not made larger, as they are modelled for the height of the road.
## apart: the share of their two reaches that has to lie between two things, where that is not 0.75. At 1 none ever touches another.
## pond: still water fills the land up to this height (m, 0 is the road's), in this color.
## gravity: that of the planet, for jumps: 1 is normal, and more takes more speed (see TrackLayout.jump_speed).
const KINDS := {
	"city": {"name": "City", "beside": "roadside", "over": [["city_over", 1.6]], "edge": [["city_edge", 10], ["city_edge2", 8]]},
	"neon": {"name": "Neon city", "beside": "roadside", "over": [["neon_over", 1.6]], "edge": [["neon_edge", 10], ["neon_edge2", 8]], "things": [
		["arcology", 1.6, 1.0, 1.4, 600], ["needle", 1.6, 1.0, 1.3, 400], ["setback", 9, 0.8, 1.2, 500], ["twins", 8, 0.8, 1.2, 420],
		["drum", 8, 0.8, 1.3, 420], ["wedge", 8, 0.8, 1.2, 420], ["stack", 9, 0.8, 1.3, 500], ["billboards", 12, 1.6, 2.2, 260]]},
	"peaks": {"name": "Snowy mountains", "gravity": 0.8, "beside": "roadside", "over": [["peaks_over", 1.6]], "edge": [["peaks_edge", 10], ["peaks_edge2", 8]], "things": [
		["horn", 3.5, 0.7, 1.5, 1900], ["observatory", 0.7, 1.2, 1.5, 300], ["chalet", 3, 1.1, 1.5, 200], ["lift_tower", 4, 0.9, 1.2, 160],
		["crag", 12, 0.6, 1.5, 420], ["ice_spikes", 12, 0.7, 1.4, 240], ["pine_tall", 75, 0.7, 1.2, 380], ["pine_mid", 75, 0.7, 1.2, 380], ["pine_wide", 60, 0.7, 1.2, 300]]},
	"forest": {"name": "Forest", "beside": "roadside", "over": [["forest_over", 1.6]], "edge": [["forest_edge", 10], ["forest_edge2", 8]], "things": [
		["giant_tree", 20, 0.8, 1.4, 420], ["mushrooms", 9, 0.8, 1.6, 130], ["boulders", 12, 0.7, 1.5, 200], ["round_tree", 70, 0.9, 1.6, 420],
		["tall_tree", 75, 0.8, 1.4, 420], ["cone_tree", 75, 0.8, 1.4, 420], ["kenney_oak", 45, 0.9, 1.5, 300], ["kenney_pine", 60, 0.9, 1.5, 420]]},
	"park": {"name": "Theme park", "of": "forest", "ground": [Color("2c4a3a"), Color("26313c"), Color("3a5a44")]},
	"canyon": {"name": "Desert canyon", "beside": "roadside", "over": [["canyon_over", 1.6]], "edge": [["canyon_edge", 10], ["canyon_edge2", 8]], "things": [
		["mesa", 3.5, 0.8, 1.8, 1100], ["butte", 6, 0.7, 1.5, 700], ["rock_arch", 3, 0.9, 1.7, 260], ["hoodoo", 13, 0.7, 1.5, 260],
		["skeleton", 1.2, 1.0, 1.5, 120], ["desert_rocks", 24, 0.6, 1.5, 260], ["dead_tree", 10, 0.7, 1.2, 140], ["cactus", 36, 0.7, 1.3, 170]]},
	"refinery": {"name": "Refinery", "beside": "roadside", "over": [["refinery_over", 1.6]], "edge": [["refinery_edge", 10], ["refinery_edge2", 8]], "things": [
		["cooling_tower", 3, 0.9, 1.3, 420], ["flare", 5, 0.7, 1.1, 300], ["columns", 9, 0.8, 1.2, 260], ["tanks", 10, 0.9, 1.4, 320],
		["ball_tank", 7, 0.9, 1.3, 240], ["crane", 5, 0.8, 1.1, 260], ["pipe_rack", 12, 0.9, 1.4, 220]]},
	"ruins": {"name": "Ancient ruins", "beside": "roadside", "over": [["ruins_over", 1.6]], "edge": [["ruins_edge", 10], ["ruins_edge2", 8]], "things": [
		["ziggurat", 2.2, 1.0, 1.8, 420], ["dome", 3.5, 0.9, 1.5, 300], ["stone_head", 3, 0.8, 1.6, 220], ["stone_ring", 3, 0.8, 1.5, 200], ["gate", 5, 0.7, 1.2, 240],
		["colonnade", 7, 0.8, 1.2, 200], ["obelisk", 9, 0.7, 1.2, 180], ["broken_pillars", 16, 0.7, 1.2, 240], ["boulders", 10, 0.6, 1.2, 200], ["round_tree", 14, 0.8, 1.2, 260]]},
	"sea": {"name": "Open sea", "beside": "roadside", "over": [["sea_over", 1.6]], "edge": [["sea_edge", 10], ["sea_edge2", 8]], "sea": true, "things": [
		["rig", 2.2, 1.1, 1.5, 500], ["lighthouse", 1.6, 1.1, 1.5, 260], ["cargo_ship", 2.4, 0.8, 1.3, 500], ["cliff_arch", 3, 0.8, 1.6, 420], ["turbine", 10, 0.8, 1.1, 600], ["sea_stack", 14, 0.6, 1.5, 520]]},
	"crystal": {"name": "Crystal fields", "gravity": 1.1, "beside": "roadside", "over": [["crystal_over", 1.6]], "edge": [["crystal_edge", 10], ["crystal_edge2", 8]], "things": [
		["great_crystal", 4, 0.6, 1.3, 420], ["ribs", 3, 0.9, 1.4, 220], ["floating_rock", 7, 0.7, 1.4, 320], ["crystals_mint", 16, 0.5, 1.2, 260], ["crystals_rose", 16, 0.5, 1.2, 260], ["glow_plants", 32, 0.6, 1.3, 150]]},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"asteroid": {"name": "Asteroid mine", "gravity": 0.7, "ground": [Color("3b4168"), Color("353a66"), Color("545c8c")], "over": [["shoring_frame", 1.6], ["ore_conveyor", 1]], "edge": [["mine_lamp", 12], ["vein_fang", 8]], "face": ["ore_smelter"], "groves": true, "airless": true, "cave": [52, 330, 48, 260], "hang": [["ore_stalactites", 4, 0.7, 1.25, 280], ["hook_crane", 1.6, 0.9, 1.2, 150], ["work_lamps", 4, 0.9, 1.3, 120]], "pillars": ["vein_pillar"], "steady": true, "things": [
		["wheel_miner", 0.7, 0.85, 1.05, 330], ["ore_smelter", 1, 0.8, 1.2, 280], ["vein_pillar", 2.2, 0.85, 1.05, 260], ["crew_modules", 3, 0.8, 1.2, 220],
		["belt_trestle", 3.5, 0.8, 1.2, 240], ["drill_crawler", 4, 0.8, 1.2, 200], ["ore_wagons", 8, 0.9, 1.3, 150], ["ore_heap", 12, 0.6, 1.5, 280]]},
	"asteroid_pit": {"name": "Open pit", "gravity": 0.7, "of": "asteroid", "ground": [Color("7d4a3c"), Color("4f3145"), Color("965a40")], "over": [["ore_train_bridge", 1.5], ["ore_conveyor", 0.7]], "edge": [["survey_pylon", 13], ["cut_tooth", 7]], "own": true, "face": ["ore_launcher", "pit_dragline", "airlock_domes", "ore_hauler", "wheel_miner"], "groves": true, "airless": true, "apart": 1, "things": [
		["ore_launcher", 0.2, 0.4, 0.5, 1900], ["wheel_miner", 0.4, 0.45, 0.65, 1300], ["pit_terrace", 2, 0.55, 0.85, 900], ["pit_dragline", 2, 0.7, 1, 650],
		["belt_trestle", 1.2, 0.7, 1, 340], ["drill_crawler", 1.4, 0.6, 0.9, 340], ["airlock_domes", 1.6, 0.9, 1.2, 210], ["ore_hauler", 4.5, 0.8, 1.2, 380],
		["tethered_chunk", 3, 0.6, 1, 520], ["blast_block", 4, 0.9, 1.8, 340], ["crate_stack", 5, 0.9, 1.4, 220], ["ore_heap", 12, 0.8, 2.2, 420]]},
	"canopy": {"name": "Giant trees", "gravity": 0.8, "ground": [Color("cfeedd"), Color("b4dcc8"), Color("e4f6e2")], "over": [["hollow_trunk", 1.2], ["bough_arch", 1.4]], "edge": [["lantern_sapling", 12], ["bud_tendril", 10]], "row": [[["hanging_village", 1.2], ["limb_bridge", 1], ["vine_curtain", 1.4], ["fork_tree", 1.4], ["windfall_trunk", 0.8], ["balcony_tree", 1.6], ["riven_giant", 1]], 190, true], "steady": true, "things": [
		["world_tree", 0.7, 1, 1.15, 1700], ["disc_tree", 5, 0.8, 1.2, 900], ["coil_fern", 16, 0.9, 1.25, 240]]},
	"canopy_floor": {"name": "Root floor", "gravity": 0.8, "of": "canopy", "ground": [Color("1c3d2d"), Color("3d2b22"), Color("2e5e3e")], "over": [["root_vault", 1.5], ["hollow_trunk", 0.6]], "edge": [["root_claw", 11], ["glow_sprout", 9]], "own": true, "face": ["root_shrine", "hollow_stump", "lantern_row", "cracked_nut"], "pond": [-28.5, Color("0a2422")], "groves": true, "apart": 1, "things": [
		["disc_tree", 2, 0.8, 1.1, 700], ["root_wall", 5, 0.8, 1.25, 260], ["floor_ferns", 34, 0.7, 1.4, 260], ["root_shrine", 0.6, 0.6, 0.9, 1100],
		["trumpet_caps", 18, 0.7, 1.5, 240], ["hollow_stump", 7, 0.7, 1.2, 230], ["balcony_tree", 1.4, 0.8, 1.1, 600], ["lantern_row", 6, 0.9, 1.2, 140],
		["limb_bridge", 0.9, 0.8, 1, 800], ["cracked_nut", 8, 0.7, 1.2, 190], ["fork_tree", 1.2, 0.8, 1.1, 700]]},
	"clouds": {"name": "Above the clouds", "gravity": 0.8, "ground": [Color("fff8f0"), Color("ffd0b0"), Color("ffe8d8")], "over": [["sky_ring", 1.4], ["wing_gate", 1]], "edge": [["sky_beacon", 10], ["sail_fin", 14]], "things": [
		["cloud_big", 2.4, 0.7, 1.1, 1500], ["cloud_mid", 9, 0.7, 1.1, 600], ["cloud_small", 18, 0.6, 1.1, 420], ["airship", 0.7, 0.9, 1.2, 1100],
		["mast", 1.6, 0.8, 1.1, 700], ["sky_platform", 3, 0.9, 1.15, 400], ["sky_island", 5, 0.8, 1.25, 450], ["kite_turbine", 6, 0.9, 1.3, 400],
		["sky_islet", 16, 0.8, 1.35, 320], ["balloon", 12, 0.85, 1.35, 380]]},
	"dunes": {"name": "Sandstorm planet", "ground": [Color("dfbf82"), Color("c79d5c"), Color("eed79f")], "over": [["wind_gate", 1], ["hull_frames", 0.8]], "edge": [["wind_fin", 9], ["banner_pole", 9]], "face": ["sunk_colossus"], "wind": ["crescent_dune", "wind_ribs"], "groves": true, "things": [
		["buried_hull", 0.8, 0.8, 1.2, 1500], ["sunk_colossus", 1, 0.8, 1.2, 1300], ["crescent_dune", 7, 0.7, 1.5, 600], ["sand_spires", 6, 0.6, 1.3, 460],
		["moisture_tower", 5, 0.7, 1.1, 340], ["sand_arch", 3, 0.7, 1.4, 420], ["wind_ribs", 8, 0.7, 1.4, 340], ["nomad_tents", 12, 0.9, 1.4, 160],
		["hull_scrap", 14, 0.7, 1.6, 260], ["thorn_bush", 48, 0.7, 1.4, 280]]},
	"glow": {"name": "Glowing forest", "ground": [Color("0d2730"), Color("1b1540"), Color("1c5a50")], "over": [["vine_gate", 1.3], ["twin_trunks", 1.1]], "edge": [["glow_stalk", 11], ["vine_post", 9]], "groves": true, "things": [
		["elder_cap", 1.2, 0.7, 1.2, 1200], ["shelf_tree", 8, 0.7, 1.4, 460], ["bonnet_cap", 14, 0.6, 1.5, 400], ["lantern_tree", 16, 0.7, 1.4, 440],
		["vine_arch", 3, 0.7, 1.2, 260], ["puffballs", 16, 0.7, 1.4, 220], ["giant_fern", 28, 0.7, 1.6, 320]]},
	"gorge": {"name": "Canyon and cliff faces", "ground": [Color("5b647f"), Color("6e4465"), Color("3a7f7c")], "over": [["gorge_bridge", 1.2], ["gorge_chockstone", 0.8]], "edge": [["gorge_buttress", 14], ["gorge_lamp", 8]], "row": [[["gorge_wall", 2.4], ["gorge_wall_high", 1.6], ["gorge_overhang", 1], ["gorge_falls", 0.9], ["cliff_dwellings", 0.9]], 175], "groves": true, "things": [
		["gorge_span", 0.7, 0.8, 1.2, 700], ["stacked_pillars", 6, 0.7, 1.4, 300], ["wedged_boulder", 4, 0.7, 1.2, 280], ["cable_pylons", 12, 0.9, 1.4, 180],
		["gorge_talus", 40, 0.6, 1.6, 260]]},
	"icemoon": {"name": "Ice moon", "gravity": 0.8, "ground": [Color("a9d6ec"), Color("e6f1fa"), Color("3f9fb8")], "over": [["ice_vault", 1.2], ["ice_lintel", 0.8]], "edge": [["ice_blade", 10], ["ice_beacon", 10]], "face": ["seracs", "ice_cave"], "wind": ["ice_geyser"], "groves": true, "airless": true, "things": [
		["ice_geyser", 0.7, 0.8, 1.2, 1700], ["seracs", 2.2, 0.8, 1.4, 1200], ["ice_arch", 2.5, 0.8, 1.3, 420], ["ice_cave", 2.5, 0.9, 1.5, 380],
		["frozen_ship", 1.2, 0.9, 1.2, 450], ["ice_outpost", 2, 0.9, 1.2, 420], ["lake_plates", 14, 0.8, 1.8, 260], ["pressure_ridge", 30, 0.8, 1.9, 360],
		["shelf_blocks", 28, 0.7, 1.7, 320], ["rime_rocks", 20, 0.8, 1.7, 420]]},
	"moon": {"name": "Airless moon", "gravity": 0.7, "ground": [Color("60626c"), Color("44464e"), Color("9a9ca4")], "over": [["moon_gate", 1.2], ["moon_ore_bridge", 0.8]], "edge": [["moon_marker", 12], ["moon_needle", 5]], "groves": true, "airless": true, "things": [
		["moon_drill", 0.7, 0.8, 1.2, 1700], ["moon_arch", 1.4, 0.8, 1.4, 900], ["moon_wall", 4, 0.9, 1.9, 420], ["moon_spires", 5, 0.7, 1.5, 450],
		["moon_crater", 7, 0.7, 1.6, 380], ["moon_domes", 3, 0.9, 1.3, 320], ["moon_lander", 3, 0.9, 1.3, 260], ["moon_dish", 4, 0.9, 1.5, 240],
		["moon_panels", 9, 0.9, 1.4, 180], ["moon_boulders", 30, 0.6, 1.8, 420]]},
	"reef": {"name": "Underwater", "ground": [Color("4f8c88"), Color("1f4f60"), Color("a3b48e")], "over": [["coral_vault", 1], ["titan_ribs", 1]], "edge": [["coral_pole", 11], ["kelp_mast", 9]], "groves": true, "airless": true, "things": [
		["shipwreck", 0.7, 0.8, 1.1, 900], ["coral_tower", 6, 0.6, 1.3, 340], ["kelp", 12, 0.8, 1.4, 380], ["fan_coral", 9, 0.6, 1.3, 240],
		["vent", 5, 0.7, 1.4, 300], ["giant_clam", 7, 0.7, 1.3, 220], ["brain_coral", 26, 0.7, 1.7, 220], ["anemone", 32, 0.8, 1.7, 180],
		["reef_rocks", 36, 0.7, 1.9, 400]]},
	"rigs": {"name": "Storm rigs", "gravity": 1.1, "ground": [Color("0a1c19"), Color("17332d"), Color("0f2722")], "over": [["pipe_gantry", 1.4], ["derrick_gate", 0.9]], "edge": [["flood_mast", 10], ["pipe_post", 10]], "wind": ["flare_tower", "mega_rig"], "sea": true, "water": [Color("143a3e"), Color("2c6260")], "swell": 2.4, "apart": 1, "things": [
		["mega_rig", 0.8, 0.8, 1.1, 1700], ["jackup_rig", 2, 0.8, 1.2, 600], ["flare_tower", 1.8, 0.8, 1.15, 600], ["tank_platform", 3, 0.8, 1.15, 500],
		["linked_decks", 3, 0.8, 1.2, 550], ["gravity_base", 2, 0.8, 1.3, 450], ["crane_barge", 3, 0.8, 1.2, 420], ["capsized_rig", 2.4, 0.8, 1.2, 450],
		["mooring_buoy", 9, 0.8, 1.2, 300], ["tetrapod_heap", 8, 0.85, 1.2, 280]]},
	"rigs_ice": {"name": "Frozen rigs", "gravity": 1.1, "of": "rigs", "ground": [Color("c4deee"), Color("2b68ac"), Color("9cc6e4")], "over": [["rime_gantry", 1.4], ["derrick_gate", 0.7]], "edge": [["rime_rail", 11], ["glaze_blade", 9]], "own": true, "face": ["cut_iceberg", "frozen_breaker"], "groves": true, "sea": true, "water": [Color("06131f"), Color("0c2233")], "anywhere": true, "apart": 1, "things": [
		["icebreaker", 0.3, 0.8, 1, 1700], ["slab_ridge", 5, 0.7, 1.3, 380], ["rimed_rig", 2.4, 0.8, 1.25, 480], ["cut_iceberg", 2.4, 0.7, 1.3, 650],
		["mega_rig", 0.4, 0.8, 1, 1800], ["frozen_breaker", 3, 0.7, 1.15, 380], ["jackup_rig", 1.2, 0.8, 1.1, 650], ["standing_floes", 20, 0.7, 1.6, 330],
		["sled_camp", 3.5, 0.9, 1.2, 330], ["capsized_rig", 0.8, 0.8, 1.1, 500], ["flag_route", 8, 0.9, 1.2, 300], ["mooring_buoy", 4, 0.8, 1.1, 300],
		["flare_tower", 1.2, 0.8, 1.1, 650]]},
	"station": {"name": "Space station", "gravity": 0.7, "floats": true, "ground": [Color("1b4f9c"), Color("3d6b4a"), Color("e9eef5")], "over": [["road_ring", 1.4], ["truss_gate", 1.4]], "edge": [["light_mast", 12], ["solar_fin", 10]], "groups": [[235, 215, 75, [["dock_arm", -10, 0, 0, 1.2, 0], ["truss_beam", 140, -30, -8, 1.1, 0], ["truss_beam", -134, -34, -5, 1, 0], ["tug", 20, 34, -70, 1.2, 90], ["tug", 70, 34, -70, 1.2, 90], ["cargo_net", 70, 0, -30, 1.1, 0], ["cargo_net", 70, 0, 14, 1.1, 0], ["cargo_net", 112, 0, -30, 1.1, 0], ["cargo_net", 112, 0, 14, 1.1, 0], ["cargo_net", 154, 0, -30, 1.1, 0], ["cargo_net", 154, 0, 14, 1.1, 0], ["cargo_net", 196, 0, -30, 1.1, 0], ["cargo_net", 196, 0, 14, 1.1, 0], ["fuel_cluster", -96, 0, -26, 1.2, 0], ["fuel_cluster", -96, 0, 16, 1.2, 0], ["fuel_cluster", -134, 0, -26, 1.2, 0], ["fuel_cluster", -134, 0, 16, 1.2, 0], ["fuel_cluster", -172, 0, -26, 1.2, 0], ["fuel_cluster", -172, 0, 16, 1.2, 0]]], [215, 175, 95, [["solar_wings", -88, 0, -50, 1.1, 0], ["solar_wings", -88, 0, 10, 1.1, 0], ["solar_wings", -88, 0, 70, 1.1, 0], ["solar_wings", 88, 0, -50, 1.1, 0], ["solar_wings", 88, 0, 10, 1.1, 0], ["solar_wings", 88, 0, 70, 1.1, 0], ["truss_beam", 0, -26, 10, 1.05, 90]]], [175, 185, 60, [["control_tower", 0, 10, 0, 1.3, 0], ["dish_array", -130, 0, 0, 1.1, 0], ["dish_array", 130, 0, 0, 1.1, 0], ["truss_beam", -75, -58, 0, 1, 0], ["truss_beam", 75, -58, 0, 1, 0]]]], "airless": true, "things": [
		["hab_ring", 0.35, 1, 1.5, 1700]]},
	"swamp": {"name": "Deep swamp", "ground": [Color("1f2b22"), Color("3b3222"), Color("46522a")], "over": [["root_gate", 1.4], ["fallen_giant", 0.9]], "edge": [["moss_post", 11], ["fungus_stake", 9]], "pond": [-19.5, Color("0e1711")], "groves": true, "things": [
		["great_mangrove", 1.6, 0.6, 1.1, 1000], ["sunk_idol", 0.9, 0.9, 1.4, 700], ["swamp_flower", 2, 0.4, 0.8, 300], ["mangrove", 22, 0.7, 1.4, 480],
		["drowned_tree", 26, 0.6, 1.3, 400], ["stilt_hut", 3, 0.8, 1.2, 220], ["lily_pads", 24, 0.7, 1.7, 280], ["fungus_log", 16, 0.8, 1.6, 180],
		["reeds", 60, 0.8, 1.7, 260], ["wisp_lamp", 18, 0.8, 1.4, 130]]},
	"towers": {"name": "Tower city by day", "plain": true, "ground": [Color("8f979f"), Color("c4cacf"), Color("6a727b")], "over": [["tower_portal", 0.8], ["glass_footbridge", 1.6]], "edge": [["light_mast", 14], ["facade_fin", 10]], "things": [
		["slab_tower", 2.4, 0.8, 1.2, 1500], ["antenna_spire", 0.7, 0.9, 1.2, 1900], ["slim_tower", 10, 0.9, 2, 500], ["sky_bridge", 4, 0.8, 1.3, 420],
		["pad_tower", 5, 0.8, 1.4, 400], ["street_deck", 6, 0.9, 1.2, 260], ["big_sign", 16, 0.8, 1.5, 200]]},
	"toxic": {"name": "Acid rain world", "ground": [Color("3e3f33"), Color("5c4a34"), Color("77702e")], "over": [["leaking_bridge", 1.2], ["fallen_stack", 0.6]], "edge": [["rust_post", 10], ["split_pipe", 8]], "wind": ["rust_stacks", "gas_vent"], "groves": true, "airless": true, "things": [
		["outfall_pipe", 0.8, 0.8, 1.2, 900], ["rust_stacks", 1.1, 0.7, 1.2, 700], ["rot_tanks", 7, 0.8, 1.3, 320], ["pipe_bridge", 5, 0.8, 1.3, 260],
		["fallen_gantry", 4, 0.8, 1.2, 260], ["acid_pool", 8, 0.7, 1.5, 300], ["sludge_puddle", 12, 0.7, 1.6, 200], ["petrified_tree", 50, 0.7, 1.5, 380],
		["hazard_drums", 9, 0.8, 1.5, 150], ["gas_vent", 14, 0.8, 1.6, 260]]},
	"volcano": {"name": "Volcano", "gravity": 1.1, "ground": [Color("2f2a31"), Color("1f1b22"), Color("4e2320")], "over": [["basalt_gate", 1], ["lava_arch", 0.8]], "edge": [["basalt_post", 10], ["lava_fang", 8]], "face": ["lava_fall"], "groves": true, "things": [
		["crater_cone", 0.8, 0.8, 1, 1800], ["lava_fall", 2.2, 0.8, 1.3, 700], ["basalt_columns", 9, 0.7, 1.5, 320], ["smoke_vent", 8, 0.8, 1.6, 360],
		["lava_pool", 6, 0.7, 1.3, 320], ["lava_river", 5, 0.8, 1.3, 300], ["obsidian_spikes", 30, 0.7, 1.7, 260], ["charred_tree", 40, 0.7, 1.4, 360],
		["ember_boulder", 34, 0.8, 2, 220]]},
	"wrecks": {"name": "Ship graveyard", "gravity": 1.1, "ground": [Color("d8cfde"), Color("ad9ebc"), Color("efe9ea")], "over": [["hull_passage", 1.6], ["engine_ring", 0.9]], "edge": [["bent_rib", 14], ["salvage_beacon", 7]], "face": ["bell_cluster", "cutter_rig"], "groves": true, "apart": 1, "things": [
		["broken_flagship", 0.8, 0.8, 1.1, 1700], ["nose_down_ship", 1.4, 0.8, 1.2, 1200], ["bell_cluster", 4, 0.8, 1.3, 400], ["keel_ribs", 4, 0.8, 1.3, 400],
		["sunk_turret", 6, 0.7, 1.2, 320], ["torn_fin", 6, 0.6, 1.3, 360], ["cutter_rig", 5, 0.8, 1.1, 280], ["stuck_plate", 28, 0.6, 1.6, 320],
		["spilled_cargo", 14, 0.8, 1.3, 220], ["escape_pod", 12, 0.8, 1.3, 180]]},
	"wrecks_tide": {"name": "Drowned fleet", "gravity": 1.1, "of": "wrecks", "ground": [Color("3e2a38"), Color("251824"), Color("5c414c")], "over": [["weed_ribs", 1.6], ["hull_passage", 0.7]], "edge": [["net_pole", 13], ["bent_rib", 7]], "own": true, "face": ["salvage_stilts", "cutout_barge", "bell_cluster"], "wind": ["scrap_reeds"], "pond": [-21, Color("2a1f3c")], "groves": true, "anywhere": true, "apart": 1, "things": [
		["drowned_prow", 0.4, 0.75, 1, 1700], ["nose_down_ship", 0.6, 0.7, 1, 1500], ["salvage_stilts", 2.6, 0.9, 1.3, 300], ["keel_ribs", 4, 0.8, 1.3, 420],
		["cutout_barge", 3, 0.85, 1.25, 320], ["torn_fin", 5, 0.6, 1.2, 400], ["mooring_posts", 16, 0.9, 1.25, 170], ["plate_shoal", 16, 0.7, 1.7, 360],
		["scrap_reeds", 46, 0.8, 1.3, 240], ["sunk_turret", 3, 0.6, 1.1, 340], ["bell_cluster", 2, 0.7, 1, 420]]},
	# End of the worlds.
}
## What the air and the lights are like with each kind, going by the first one a track
## names. clear and cloudy: the top of the sky, the horizon, the haze and the sun.
## Bad weather uses cloudy, with its own thickness. low: how high the sun stands and
## where, in degrees. posts and bars: the lights on the walls and over the road.
## thick: how thick the air always is, for worlds where that isn't the player's to
## pick: 0 on a moon, and a lot under water. sky: what hangs in the sky, each as
## [model in sky.glb or planet, degrees across, degrees above the horizon, compass direction].
## stars: how many. fill: light from everywhere, so that ships keep their colors in deep
## shadow. open: what the sky shows just below the horizon and straight down, as places in
## `clear`: the haze (2) where the land runs into it, the sky itself (1, 0) in space.
## far: the script of one big thing in the sky, see FarThing. disc: 0 hides the plain sun, for one
## that the script paints itself.
const LOOKS := {
	"city": {"clear": [Color("2a2460"), Color("ff9355"), Color("d0785c"), Color("ffb873")], "cloudy": [Color("23263c"), Color("70616c"), Color("5a5060"), Color("d8b8a0")], "bright": 1.5, "low": Vector2(-13, 150), "posts": Color(0.1, 0.75, 1.0), "bars": Color(1.0, 0.35, 0.75)},
	"neon": {"clear": [Color("05030f"), Color("3d1258"), Color("2a1040"), Color("b8a0ff")], "cloudy": [Color("07050f"), Color("341050"), Color("241038"), Color("a890ff")], "bright": 0.5, "low": Vector2(-50, 120), "posts": Color(1.0, 0.08, 0.65), "bars": Color(0.05, 1.0, 0.8)},
	"peaks": {"clear": [Color("071a3a"), Color("5fb0c8"), Color("6fa8bc"), Color("cfe6ff")], "cloudy": [Color("0a1c3c"), Color("5a94b0"), Color("5f8ea8"), Color("c0dcff")], "bright": 0.9, "low": Vector2(-32, 200), "posts": Color(0.55, 0.85, 1.0), "bars": Color(0.15, 1.0, 0.45)},
	"forest": {"clear": [Color("2f74b8"), Color("cfe8c0"), Color("a8c8a0"), Color("fff0c8")], "cloudy": [Color("4a6460"), Color("a8b8a0"), Color("8a9c86"), Color("e8f0d8")], "bright": 1.5, "low": Vector2(-42, 60), "posts": Color(1.0, 0.95, 0.55), "bars": Color(0.35, 1.0, 0.25)},
	"park": {"clear": [Color("05061e"), Color("6a2a6c"), Color("2a1a4c"), Color("b8b4ff")], "cloudy": [Color("08071a"), Color("40184e"), Color("28143c"), Color("9890d8")], "bright": 0.75, "low": Vector2(-46, 120), "posts": Color(1.0, 0.72, 0.15), "bars": Color(1.0, 0.2, 0.62), "stars": 900},
	"canyon": {"clear": [Color("7a3418"), Color("ffb45a"), Color("e08a48"), Color("ffd89a")], "cloudy": [Color("7a3a1c"), Color("f0a050"), Color("d08044"), Color("ffdca0")], "bright": 2.0, "low": Vector2(-24, 130), "posts": Color(1.0, 0.32, 0.04), "bars": Color(1.0, 0.8, 0.12)},
	"refinery": {"clear": [Color("2c2430"), Color("d8662a"), Color("9a5030"), Color("ffb080")], "cloudy": [Color("2c2628"), Color("8a5a40"), Color("6e4a38"), Color("e8b090")], "bright": 1.2, "low": Vector2(-18, 100), "posts": Color(1.0, 0.7, 0.05), "bars": Color(1.0, 0.12, 0.05)},
	"ruins": {"clear": [Color("1a3a44"), Color("d8c878"), Color("8a9a70"), Color("ffe8a8")], "cloudy": [Color("0c1a18"), Color("4f6a50"), Color("38503c"), Color("b8d8a0")], "bright": 1.1, "low": Vector2(-26, 40), "posts": Color(0.95, 1.0, 0.35), "bars": Color(1.0, 0.55, 0.1)},
	"sea": {"clear": [Color("0c3a78"), Color("9ad0e0"), Color("78a8bc"), Color("fff4e0")], "cloudy": [Color("04080f"), Color("1c3a48"), Color("14303c"), Color("90b8d0")], "bright": 1.4, "low": Vector2(-40, 170), "posts": Color(0.12, 0.3, 1.0), "bars": Color(0.85, 0.95, 1.0)},
	"crystal": {"clear": [Color("120828"), Color("8a4ab8"), Color("5a3888"), Color("e0b8ff")], "cloudy": [Color("0e0820"), Color("4a2c70"), Color("342050"), Color("c0a0f0")], "bright": 0.9, "low": Vector2(-30, 220), "posts": Color(0.65, 0.2, 1.0), "bars": Color(0.2, 1.0, 0.7)},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"asteroid": {"clear": [Color("0b0d22"), Color("20234a"), Color("2f3874"), Color("f4ead8")], "cloudy": [Color("0b0d22"), Color("20234a"), Color("2f3874"), Color("f4ead8")], "bright": 1, "low": Vector2(-68, 40), "posts": Color(1, 0.62, 0.24), "bars": Color(0.06, 0.95, 0.68), "thick": 0.0004, "fill": Color("8a8aa4"), "open": [1, 0]},
	"asteroid_pit": {"clear": [Color("000002"), Color("0d070b"), Color("120a0e"), Color("fff8f0")], "cloudy": [Color("000001"), Color("090508"), Color("0c070a"), Color("d8ccc4")], "bright": 2, "low": Vector2(-30, 65), "posts": Color(0.7, 0.92, 1), "bars": Color(1, 0.55, 0.12), "thick": 0, "fill": Color("8a6a68"), "open": [1, 0], "stars": 1300, "sky": [["Ochre", 40, 20, -110], ["galaxy", 30, 46, 60, 0.5]]},
	"canopy": {"clear": [Color("4fb0a8"), Color("ffe8a6"), Color("cdeccb"), Color("ffd48c")], "cloudy": [Color("3d6f6c"), Color("bcd0ae"), Color("a2c2b0"), Color("f0d8a4")], "bright": 1.6, "low": Vector2(-17, 110), "posts": Color(0.35, 1, 0.72), "bars": Color(1, 0.6, 0.14), "thick": 0.0004, "fill": Color("9aa890"), "open": [2, 2]},
	"canopy_floor": {"clear": [Color("07191e"), Color("1c4a46"), Color("163f3b"), Color("bdf0d0")], "cloudy": [Color("040f12"), Color("12302d"), Color("0e2826"), Color("7fb79c")], "bright": 0.55, "low": Vector2(-68, 40), "posts": Color(1, 0.58, 0.14), "bars": Color(0.35, 1, 0.6), "thick": 0.0014, "fill": Color("5f8a7a"), "open": [2, 2]},
	"clouds": {"clear": [Color("2a78dc"), Color("ffe0c4"), Color("f6dccb"), Color("fff0cc")], "cloudy": [Color("6c84ac"), Color("d9c9c6"), Color("cdc2c4"), Color("f2e4da")], "bright": 1.6, "low": Vector2(-24, 60), "posts": Color(0.25, 0.7, 1), "bars": Color(1, 0.45, 0.12), "open": [2, 2], "sky": [["gas_giant", 34, 24, -30]]},
	"dunes": {"clear": [Color("2f8296"), Color("f7e6b4"), Color("ecd3a0"), Color("fff3d2")], "cloudy": [Color("8a6a42"), Color("d6b27c"), Color("c8a670"), Color("ffe8c0")], "bright": 1.9, "low": Vector2(-36, 75), "posts": Color(0.1, 0.95, 0.85), "bars": Color(1, 0.72, 0.25), "open": [2, 2], "sky": [["gas_giant", 26, 20, -20], ["small_moon", 9, 34, 15]]},
	"glow": {"clear": [Color("040414"), Color("1c1a58"), Color("121038"), Color("8ea0ff")], "cloudy": [Color("03030c"), Color("110f38"), Color("0b0a26"), Color("6c7ac4")], "bright": 0.45, "low": Vector2(-35, 200), "posts": Color(0.7, 1, 0.2), "bars": Color(1, 0.25, 0.85), "fill": Color("7080c8"), "stars": 600, "sky": [["grey_moon", 14, 32, 110], ["small_moon", 9, 24, 80]]},
	"gorge": {"clear": [Color("2f4a9e"), Color("c9b3dc"), Color("9a93bc"), Color("ffe6d8")], "cloudy": [Color("3a4058"), Color("858aa6"), Color("6d728c"), Color("c4c8dc")], "bright": 1.3, "low": Vector2(-56, 35), "posts": Color(0.1, 0.95, 0.78), "bars": Color(1, 0.3, 0.5), "open": [2, 2]},
	"icemoon": {"clear": [Color("04102e"), Color("1e6f86"), Color("3a7f96"), Color("cfe9ff")], "cloudy": [Color("3a4c60"), Color("a9bccb"), Color("a4b8c8"), Color("dfeaf4")], "bright": 0.9, "low": Vector2(-20, 205), "posts": Color(0.25, 1, 0.9), "bars": Color(1, 0.55, 0.15), "fill": Color("80a8c8"), "stars": 450, "sky": [["gas_giant", 34, 24, 95]]},
	"moon": {"clear": [Color("000000"), Color("0b0b0b"), Color("0e0e0e"), Color("fffaf2")], "cloudy": [Color("000000"), Color("070707"), Color("0a0a0a"), Color("d8d8d8")], "bright": 1.9, "low": Vector2(-33, 95), "posts": Color(1, 0.62, 0.15), "bars": Color(0.3, 0.9, 1), "thick": 0.0, "fill": Color("5f7fb5"), "open": [1, 0], "stars": 1100, "far": "res://scripts/zephyr_sky.gd", "disc": 0.0, "sky": [["grey_moon", 14, 31, -97]]},
	"reef": {"clear": [Color("3cb8bc"), Color("0f6070"), Color("0d5566"), Color("d2fff0")], "cloudy": [Color("1c6a78"), Color("0a3e4e"), Color("093542"), Color("90d2cc")], "bright": 1.2, "low": Vector2(-72, 160), "posts": Color(1, 0.3, 0.55), "bars": Color(0.35, 1, 0.9), "thick": 0.0014, "fill": Color("8fb0b0"), "open": [2, 2]},
	"rigs": {"clear": [Color("0c1a1f"), Color("64867e"), Color("3c5753"), Color("d2e8de")], "cloudy": [Color("05090b"), Color("283d3c"), Color("1d2e2d"), Color("93b4ae")], "bright": 1, "low": Vector2(-24, 150), "posts": Color(1, 0.62, 0.1), "bars": Color(0.8, 0.94, 1), "thick": 0.0014, "fill": Color("7f9f9a"), "open": [2, 2]},
	"rigs_ice": {"clear": [Color("040a1c"), Color("1f8a8c"), Color("1c4f5c"), Color("cfe4ff")], "cloudy": [Color("0a1830"), Color("2c6a74"), Color("23505c"), Color("b4d2ea")], "bright": 0.6, "low": Vector2(-22, 215), "posts": Color(0.72, 0.92, 1), "bars": Color(1, 0.62, 0.2), "thick": 0.0005, "fill": Color("7090b0"), "open": [2, 2], "stars": 700, "sky": [["grey_moon", 12, 30, 120]]},
	"station": {"clear": [Color("01020a"), Color("0b1a3a"), Color("050814"), Color("fff4e0")], "cloudy": [Color("010106"), Color("08122a"), Color("03050d"), Color("c8d8ff")], "bright": 2, "low": Vector2(-28, 140), "posts": Color(0.2, 0.9, 1), "bars": Color(1, 0.7, 0.15), "thick": 0, "fill": Color("7a86a8"), "open": [1, 0], "stars": 1300, "sky": [["Ochre", 75, -24, 165, 0.25], ["galaxy", 34, 40, -70, 0.5]]},
	"swamp": {"clear": [Color("18241c"), Color("56684a"), Color("42523c"), Color("dcdca8")], "cloudy": [Color("0b110d"), Color("2a382b"), Color("222e24"), Color("96a27e")], "bright": 0.75, "low": Vector2(-26, 40), "posts": Color(1, 0.6, 0.15), "bars": Color(0.75, 1, 0.3), "thick": 0.0018, "fill": Color("5a6a58"), "open": [2, 2]},
	"towers": {"clear": [Color("1f6fd0"), Color("a9d4f5"), Color("cfe3f2"), Color("fff6e0")], "cloudy": [Color("6f7f90"), Color("b4c0ca"), Color("aab6c0"), Color("e6ebf0")], "bright": 1.35, "low": Vector2(-58, 150), "posts": Color(1, 0.48, 0.1), "bars": Color(0.85, 0.95, 1), "fill": Color("7a8aa0"), "open": [2, 2]},
	"toxic": {"clear": [Color("1e2610"), Color("b0b03a"), Color("787c38"), Color("eef2a0")], "cloudy": [Color("14180c"), Color("6a6a28"), Color("505224"), Color("bcc680")], "bright": 1, "low": Vector2(-28, 215), "posts": Color(0.5, 1, 0.1), "bars": Color(1, 0.6, 0), "fill": Color("70744a"), "open": [2, 2], "sky": [["red_sun", 12, 28, -35]]},
	"volcano": {"clear": [Color("14080d"), Color("a8301c"), Color("5a1f1a"), Color("ffb486")], "cloudy": [Color("0f0b0e"), Color("5a2a26"), Color("3a2224"), Color("d8a090")], "bright": 1.3, "low": Vector2(-24, 205), "posts": Color(1, 0.16, 0.02), "bars": Color(1, 0.62, 0.08), "fill": Color("8a5a50"), "sky": [["red_sun", 18, 24, -25]]},
	"wrecks": {"clear": [Color("1f6f78"), Color("f5c6c0"), Color("ddc0c8"), Color("ffe6d0")], "cloudy": [Color("566a70"), Color("cbb6bd"), Color("c4b2bc"), Color("efe0dc")], "bright": 1.6, "low": Vector2(-28, 65), "posts": Color(1, 0.62, 0.1), "bars": Color(0.25, 0.92, 1), "thick": 0.00025, "fill": Color("9a8a86"), "open": [2, 2], "sky": [["gas_giant", 30, 26, -30], ["small_moon", 9, 38, 20]]},
	"wrecks_tide": {"clear": [Color("2a1546"), Color("ee5a2a"), Color("a3425a"), Color("ffbe86")], "cloudy": [Color("150c24"), Color("8c3b3c"), Color("552c44"), Color("d69a7c")], "bright": 1.15, "low": Vector2(-9, 95), "posts": Color(0.25, 0.92, 1), "bars": Color(1, 0.66, 0.2), "thick": 0.0009, "fill": Color("8a6a86"), "open": [2, 2], "sky": [["small_moon", 9, 30, 60]]},
	# End of the worlds.
}
## What floats and rides the waves. Everything else stands on the ground, also in the sea.
const FLOATING := ["cargo_ship", "mooring_buoy", "crane_barge"]
## What the wind moves.
const SWAYING := ["giant_tree", "round_tree", "tall_tree", "cone_tree", "kenney_oak", "kenney_pine", "pine_tall", "pine_mid", "pine_wide", "dead_tree", "glow_plants"]
## The same, for the worlds. Written by art/scenery/worlds/put_in_game.py.
const WORLD_SWAYING: Array[String] = ["charred_tree", "coil_fern", "drowned_tree", "floor_ferns", "giant_fern", "kelp", "kelp_mast", "reeds", "scrap_reeds", "thorn_bush"]
## Models that live in another kind's file.
const BORROWED := {"ruins": ["forest"]}
## The physics layer that the scenery is solid on.
const LAYER := 4
## Things become solid this close to where something flies, for this many seconds of
## flight.
const SOLID_REACH := 120.0
const SOLID_TIME := 3.0
const SHADER := preload("res://shaders/scenery.gdshader")
const BUILDING_SHADER := preload("res://shaders/building.gdshader")
const CITY_GROUND := -110.0 * BIGGER
## City streets run in a grid this wide, with two lots along each side of a block. See
## shaders/streets.gdshader.
const STREETS := preload("res://shaders/streets.gdshader")
const BLOCK := 252.0
const STREET := 42.0
const LOT := (BLOCK - STREET) / 2.0
const SEA := -34.0 * BIGGER
## Ground squares, in metres. Past the edge of the detailed part they grow.
const CELL := 66.0
const MARGIN := 800.0 * BIGGER
## Nothing comes closer to the middle of the road than this.
const KEEP_OUT := Track.ROAD_HALF_WIDTH + 20.0
const ROAD_EDGE := Track.ROAD_HALF_WIDTH + 7.0
## How far below the road the ground stays, and how fast it may rise beside it.
const BELOW_ROAD := 17.0
## The room a model over the road leaves free to each side, and how far behind the wall the
## ones at the edge stand.
const OPENING := 38.0
const BEHIND_WALL := 1.2
## Their feet are modelled to go this far below the road. Where the ground lies deeper they
## are made longer: everything below SHIN is a foot.
const FOOT := 66.0
const SHIN := -60.0
## Two models of a row are never closer than this.
const ROW_NEAR := 180.0
## Which way the wind has shaped things, as a turn round the up axis.
const WIND := 0.7
## No model over the road this close to the start line, after it and before it.
const OPEN_START := Vector2(210.0, 130.0)
const BESIDE_ROAD := Track.ROAD_HALF_WIDTH + 42.0
## How much deeper the ground lies under a jump.
const CHASM := 45.0
const RISE := 1.1
## The road where it is ground: as liquid (its color, and how much it glows) for some kinds,
## and else dry, in a color of its own or else the land's.
const GROUND_ROADS := {
	"sea": {"liquid": Color("2b93ab")}, "neon": {"liquid": Color("1d2f5c")}, "swamp": {"liquid": Color("35452b")},
	"toxic": {"liquid": Color("6f8f14"), "glow": 0.16}, "glow": {"liquid": Color("127a86"), "glow": 0.3},
	"city": {"dry": Color("6b5a4c")}, "towers": {"dry": Color("a08a6c")}, "refinery": {"dry": Color("5e4a3c")},
	"clouds": {"dry": Color("fff4ea")}, "station": {"dry": Color("80838c")}, "volcano": {"dry": Color("453b42")},
	"reef": {"dry": Color("b9b98c")}, "icemoon": {"dry": Color("d8ebf7")}, "crystal": {"dry": Color("5c4a86")},
	"wrecks_tide": {"liquid": Color("3f6f86")}, "rigs": {"liquid": Color("0f2a30")}, "rigs_ice": {"dry": Color("cfe3ee")}, "canopy": {"dry": Color("7a5238")},
}
## What that drives like, by kind of scenery: ShipStats has the numbers for each. Dirt, ash
## and dust are sand here, and a space station's plates are as good as road.
const GROUND_FEELS := {
	"sea": "water", "neon": "water", "glow": "water", "swamp": "mud", "toxic": "mud",
	"peaks": "snow", "icemoon": "snow", "clouds": "snow", "station": "",
	"wrecks_tide": "water", "rigs": "water", "rigs_ice": "snow", "canopy_floor": "mud",
}
const GROUND_SHADER := preload("res://shaders/ground_road.gdshader")
## Its cross-section on one side: metres from the middle, and how high that is on the bank.
const BANK: Array[Vector2] = [Vector2(30, 0.0), Vector2(32.5, 1.4), Vector2(36, 4.2), Vector2(42, 6.6), Vector2(52, 7.4), Vector2(68, 3.0)]
const BANK_FOOT := 96.0

var material := ShaderMaterial.new()
## The same paint for what the wind moves.
var swaying := ShaderMaterial.new()
## And for the land and the sea themselves, which the waves move, and for what floats on them.
var land := ShaderMaterial.new()
var floating := ShaderMaterial.new()
## The sky highways over this track, see Life.
var highways: Array[Dictionary] = []
## Where the stands are: frames beside the road, with X pointing away from it.
var stands: Array[Transform3D] = []
## Where every model ended up, by name: {spots, top}. top is how tall one is.
var placed := {}
## The faces of the land and their colors until BouncedLight has seen them, and the colors of a
## city's streets.
var land_seen := []
var plain_ground: Array = []
var bounds: Rect2:
	get:
		return _bounds
var layout: TrackLayout
var kinds: Array = []

## Everything that stands about and can be moved in the editor: {model: "file/name", at, gone,
## node, slot}, the last two for where it is drawn.
var props: Array[Dictionary] = []
## The models of each file of assets/scenery, and their triangles, once they were needed.
static var _files := {}
static var _faces := {}
static var _files_lock := Mutex.new()

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Points along the road, and which kind each belongs to.
var _line := PackedVector3Array()
var _turns := PackedInt32Array()
## And how high the upper edge of the road is there.
var _tops := PackedFloat32Array()
var _bounds := Rect2()
var _xs := PackedFloat32Array()
var _zs := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _shares: Array[PackedFloat32Array] = []
var _first := Vector2i.ZERO
var _has_sea := false
## Whether this is a world inside the rock, how high its ceiling is at each corner of the
## ground's squares, and the big hall kept free for its landmark: {at, reach, high}.
var _cave := []
var _roofs := PackedFloat32Array()
var _hall := {}
## Where the mother lode stands, which has another hall for itself, see MotherLode.
var _lode := {}
## Where the giant night flower stands and is looked at from, if there is one, see NightFlower.
var _flower := {}
var _cell := CELL
var _placed := PackedVector3Array()
## The same places by square, and how many of them are in there, see _taken.
var _squares := {}
var _sorted := 0
## What stands where, by square, for telling whether something would stand in it: each
## {fill, at, back, ground, volume}. See _keep_apart.
var _standing := {}
## Picks another spot for what stood in something else, so that all the rest stay put.
var _spare := RandomNumberGenerator.new()
## Where those went, as in _placed.
var _moved := PackedVector3Array()
## The points of the road by square, all of them by number, those that can hold the land
## down in a square, and what tells the nearest one. See _sort_road.
var _points := {}
var _all := PackedInt32Array()
var _close := {}
var _finder := AStar2D.new()
## The same points in clumps, two of a row in one of the next, and the clumps that count for a
## square of the land: see _clumps_near.
var _clumps: Array[Dictionary] = []
var _near := {}
## Whether it matters how high the road is round a spot, see HIGH_UP.
var _needs_level := false
## The share of a map's only kind.
var _whole := PackedFloat32Array([1.0])
## The big things that were there first, which the city's blocks keep clear of too.
var _reserved: Array[Vector3] = []
## The earth over the road where it runs under the ground: [the area, its rows].
var _lids: Array[Array] = []
## Where a race track's strip, wall and stands are.
var _venue: Array[Vector3] = []
## Where locals stand beside the road, as (s, side). Nothing else goes there.
var homes: Array[Dictionary] = []
var camps: Array[Vector2] = []
var creatures: Creatures
var spectators: Spectators
## Which of the stands are closed in with glass, as nobody can breathe out there.
var sealed: Array[bool] = []
## Where people watch from besides the start, as [s, side], see Spectators. flags: where one
## stands behind the wall, the same way. screen: where a big one hangs over the road, or -1.
var decks: Array[Vector2] = []
var flags: Array[Vector2] = []
var screen := -1.0
## What can be heard going by: where along the road, on which side (0 is overhead) and how
## large, 0 to 2. Only 2 is heard: what hangs low over the road. Of what stands beside the road only some, or it would be one long hiss.
var passes: Array[Vector3] = []
const HEARD_ONE_IN := 2
var _beside_road := 0
## Where something passes close over the road, see Overheads.
var overheads: Array[Transform3D] = []
## Points along the sky highways.
## How high cities stand and the sea is on this track: lower if the road goes down there.
## How much larger the big things of the world are here, see VAST.
var vast := 1.0
var _plain_at := CITY_GROUND
## See land_of.
var _only_land := false
var _sea_at := SEA
var _lanes := PackedVector3Array()
## The same by square, and how many of them are in there, see _headroom.
var _lane_squares := {}
var _lanes_sorted := 0
## Where flocks go round, picked before anything tall stands there: {id, who, at}. They
## pass well over any road and the land, and nothing reaches up into them.
var flyways: Array[Dictionary] = []
## Everything that can be hit, by model: {faces, spots, reach}. A spot leaves the
## list once it is solid.
var _solids: Array[Dictionary] = []


## The file a kind's models are in.
static func file_of(id: String) -> String:
	return KINDS[id].get("of", id)


## All of them: those of the world it is a place in first, and then its own.
static func files_of(id: String) -> Array:
	if not KINDS[id].has("of"):
		return [id]
	return [KINDS[id].of] + ([id] if KINDS[id].has("own") else [])


## Where its models over the road and behind the walls are.
static func beside_files(id: String) -> Array:
	return [KINDS[id].beside] if KINDS[id].has("beside") else files_of(id)


## The kinds a track asks for that exist. A city if it asks for none.
static func kinds_of(wanted: Array) -> Array:
	var known := wanted.filter(func(id): return KINDS.has(id))
	return known if not known.is_empty() else ["city"]


## The gravity of the planet that a track with these kinds is on. Its first kind says
## which one that is.
static func gravity_of(wanted: Array) -> float:
	return KINDS[kinds_of(wanted)[0]].get("gravity", 1.0)


## The look of a track with these kinds. See LOOKS.
static func look_of(wanted: Array) -> Dictionary:
	return LOOKS[kinds_of(wanted)[0]]


## All of its paint, for the weather to change.
func paints() -> Array[ShaderMaterial]:
	return [material, swaying, land, floating]


func _paint_for(model: String) -> ShaderMaterial:
	if model in FLOATING:
		return floating
	return swaying if model in SWAYING or model in WORLD_SWAYING else material


## Only the land along a road, without anything on it, to ask how high the ground is.
static func land_of(road: TrackLayout) -> Scenery:
	var scenery := Scenery.new()
	scenery._only_land = true
	scenery.build(road)
	return scenery


func build(new_layout: TrackLayout) -> void:
	layout = new_layout
	vast = pow(layout.big, VAST)
	kinds = kinds_of(layout.scenery)
	for paint in paints():
		paint.shader = SHADER
	swaying.set_shader_parameter("sway", 1.0)
	land.set_shader_parameter("waves", 1)
	floating.set_shader_parameter("waves", 2)
	_has_sea = kinds.any(func(id): return KINDS[id].has("sea"))
	_rng.seed = 7
	_spare.seed = 23
	_noise.seed = 7
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0
	_trace_road()
	if kinds.size() == 1 and KINDS[kinds[0]].has("cave"):
		_cave = KINDS[kinds[0]].cave
		for paint in paints():
			paint.set_shader_parameter("cool", 1.0)
		_cell = 44.0
	var rough := 1.0
	for id: String in kinds:
		if KINDS[id].has("swell"):
			rough = KINDS[id].swell
			land.set_shader_parameter("rough", KINDS[id].swell)
			floating.set_shader_parameter("rough", KINDS[id].swell)
		if KINDS[id].has("pond"):
			for paint in paints():
				paint.set_shader_parameter("pond", KINDS[id].pond[0] * BIGGER)
	var lowest := INF
	for road: TrackLayout in layout.roads():
		for i in int(road.length / 15.0):
			lowest = minf(lowest, road.point(i * 15.0, 0.0, 0.0).y)
	_plain_at = minf(CITY_GROUND, lowest - 45.0)
	# No wave comes up over the road. This is as high as they get in the rain, see swell() in
	# shaders/scenery.gdshader.
	var highest_wave := 9.0 * minf(rough, 1.6) + 12.0 * maxf(rough - 1.0, 0.0)
	_sea_at = minf(SEA, lowest - maxf(24.0, highest_wave + 5.0))
	_sort_road()
	var highest := 0.0
	for p in _line:
		highest = maxf(highest, p.y)
	highways = Life.highways(kinds, _bounds, highest)
	# Near enough to each other that nothing tall fits in between, however large the lap is.
	var marks := ceili(128.0 * layout.big)
	for road in highways:
		for i in marks:
			var a := TAU * i / marks
			_lanes.append(Vector3(road.middle.x + cos(a) * road.wide.x, road.up, road.middle.y + sin(a) * road.wide.y))
	_find_stands()
	_keep_venue_clear()
	_keep_falls_clear()
	_keep_lode_clear()
	_keep_pools_clear()
	if Weather.kind_of(layout.lap().weather).has("flower"):
		_flower = NightFlower.place_of(layout.lap())
	_find_homes()
	if _cave:
		_find_hall()
	if kinds.all(func(id): return id in ["city", "neon"] or KINDS[id].has("plain")):
		_add_plain()
	elif not kinds.all(func(id): return KINDS[id].has("floats")):
		_add_land()
	if _only_land:
		return
	_add_lids()
	_add_ground_roads()
	_add_sky()
	if layout.lap().falls():
		var falls := GreatFalls.new()
		add_child(falls)
		falls.build(layout.lap(), material)
	if _lode:
		var stands := _lode.duplicate()
		if not _cave:
			# In the open there is no ridge for it to stand on, so its foot is in the land itself.
			stands.at.y = maxf(ground_at(_lode.at.x, _lode.at.z), _lode.at.y - MotherLode.MOUND) - MotherLode.MOUND
		var lode := MotherLode.new()
		add_child(lode)
		lode.build(stands, layout.lap().look().clear[2], material)
		# The ore all round it is gold as well.
		for paint in paints():
			paint.set_shader_parameter("lode", Vector4(_lode.at.x, _lode.at.y, _lode.at.z, MotherLode.TURNS_GOLD))
	_find_flyways()
	var by_hand := layout.props != null
	Spectators.find_places(self)
	camps = Creatures.camps_of(self)
	if by_hand:
		_add_props()
	else:
		_add_roadside()
	if "city" in kinds:
		_add_city()
	for id: String in kinds:
		if KINDS[id].has("row") and not by_hand:
			_add_rows(id)
	_keep_rail_clear()
	if "park" in kinds:
		var park := ThemePark.new()
		add_child(park)
		park.build(self)
	creatures = Creatures.new()
	add_child(creatures)
	creatures.build(self)
	for id: String in kinds:
		if KINDS[id].has("groups") and not by_hand:
			_add_groups(id)
	for id: String in kinds:
		if KINDS[id].has("things") and not by_hand:
			_add_things(id)
	if _cave and KINDS[kinds[0]].has("hang") and not by_hand:
		_add_hanging(kinds[0])
	_placed.append_array(_moved)
	var life := Life.new()
	add_child(life)
	life.build(self)
	# These are made again if somebody asks. Kept, they add up over all the maps that are ready.
	_near.clear()
	_close.clear()
	_shares.clear()


func _trace_road() -> void:
	var count := int(layout.length / 30.0)
	_bounds = Rect2(Vector2.ZERO, Vector2.ZERO)
	for i in count:
		var p := layout.point(i * 30.0, 0, 0)
		_tops.append(maxf(p.y, maxf(layout.point(i * 30.0, -ROAD_EDGE, 0).y, layout.point(i * 30.0, ROAD_EDGE, 0).y)))
		# The ground has to clear the lower edge, which leaning roads push down.
		p.y = minf(p.y, minf(layout.point(i * 30.0, -ROAD_EDGE, 0).y, layout.point(i * 30.0, ROAD_EDGE, 0).y))
		if layout.gap_at(i * 30.0) != Vector2.ZERO:
			p.y -= CHASM
		_line.append(p)
		_turns.append(kinds.find(kind_on(layout, i * 30.0)))
		_bounds = _bounds.expand(Vector2(p.x, p.z))
	for road: TrackLayout in layout.roads().slice(1):
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0, 0)
			_tops.append(maxf(p.y, maxf(road.point(i * 30.0, -ROAD_EDGE, 0).y, road.point(i * 30.0, ROAD_EDGE, 0).y)))
			p.y = minf(p.y, minf(road.point(i * 30.0, -ROAD_EDGE, 0).y, road.point(i * 30.0, ROAD_EDGE, 0).y))
			if road.gap_at(i * 30.0) != Vector2.ZERO:
				p.y -= CHASM
			_line.append(p)
			_turns.append(kinds.find(kind_on(layout, lerpf(road.from_s, road.to_s, i * 30.0 / road.length))))
			_bounds = _bounds.expand(Vector2(p.x, p.z))


const SQUARE := 330.0
## Further from the road than this, the road doesn't hold the land down (m).
const HELD := 400.0
## The squares that share a list of clumps (m), how often two clumps become one, so that the
## largest has 32 points, and how wide one may be for how far off it is.
const FAR_SQUARE := 495.0
const CLUMP_SIZES := 5
const CLUMPED := 0.15


## Sorts the points of the road, as a map has too many for every spot to ask them all.
func _sort_road() -> void:
	var highest := -INF
	var wide := PackedFloat32Array()
	var many := PackedFloat32Array()
	for i in _line.size():
		var here := Vector2(_line[i].x, _line[i].z)
		_finder.add_point(i, here)
		_all.append(i)
		var square := Vector2i((here / SQUARE).floor())
		if not _points.has(square):
			_points[square] = []
		_points[square].append(i)
		highest = maxf(highest, _line[i].y)
		wide.append(0.0)
		many.append(1.0)
	_needs_level = not _cave.is_empty() or highest - (_sea_at - SEA if _has_sea else 0.0) > HIGH_UP
	_clumps = [{"at": _line, "wide": wide, "many": many, "turns": _turns}]
	for size in CLUMP_SIZES:
		var points: PackedVector3Array = _clumps[-1].at
		var reach: PackedFloat32Array = _clumps[-1].wide
		var count: PackedFloat32Array = _clumps[-1].many
		var kind: PackedInt32Array = _clumps[-1].turns
		if points.size() < 2:
			break
		var at := PackedVector3Array()
		var turns := PackedInt32Array()
		wide = PackedFloat32Array()
		many = PackedFloat32Array()
		for i in range(0, points.size(), 2):
			var k := mini(i + 1, points.size() - 1)
			many.append(count[i] + (count[k] if k > i else 0.0))
			at.append(points[i].lerp(points[k], 1.0 - count[i] / many[-1]))
			wide.append(maxf(points[i].distance_to(at[-1]) + reach[i], points[k].distance_to(at[-1]) + reach[k]))
			# One with two kinds in it is never used whole.
			turns.append(kind[i] if kind[i] == kind[k] else -1)
		_clumps.append({"at": at, "wide": wide, "many": many, "turns": turns})


## The points of the road that can be within `room` of a spot (m), by number, and a few more.
func _points_near(x: float, z: float, room := HELD) -> PackedInt32Array:
	if room > HELD:
		return _all
	var square := Vector2i(floori(x / SQUARE), floori(z / SQUARE))
	if not _close.has(square):
		var corner := Vector2(square) * SQUARE
		var found := PackedInt32Array()
		for by in 25:
			for i: int in _points.get(square + Vector2i(by % 5 - 2, by / 5 - 2), []):
				var here := Vector2(_line[i].x, _line[i].z)
				if here.distance_squared_to(here.clamp(corner, corner + Vector2.ONE * SQUARE)) < HELD * HELD:
					found.append(i)
		_close[square] = found
	return _close[square]


## The whole road as seen from a square of the land: [places, how many points each stands for,
## kinds]. Far off, a stretch of it counts as one place, as it pulls like one.
func _clumps_near(x: float, z: float) -> Array:
	var square := Vector2i(floori(x / FAR_SQUARE), floori(z / FAR_SQUARE))
	if not _near.has(square):
		var middle := (Vector2(square) + Vector2.ONE * 0.5) * FAR_SQUARE
		var places := PackedVector3Array()
		var many := PackedFloat32Array()
		var turns := PackedInt32Array()
		var next := range(_clumps[-1].at.size())
		for size in range(_clumps.size() - 1, -1, -1):
			var at: PackedVector3Array = _clumps[size].at
			var wide: PackedFloat32Array = _clumps[size].wide
			var count: PackedFloat32Array = _clumps[size].many
			var kind: PackedInt32Array = _clumps[size].turns
			# How many there are of the next smaller ones.
			var most: int = _clumps[size - 1].at.size() if size > 0 else 0
			var smaller := []
			for i: int in next:
				# From the nearest corner of the square to the nearest of its points, at least.
				var away := Vector2(at[i].x, at[i].z).distance_to(middle) - FAR_SQUARE * 0.7072 - wide[i]
				if size == 0 or kind[i] >= 0 and wide[i] < CLUMPED * away:
					places.append(at[i])
					many.append(count[i])
					turns.append(kind[i])
				else:
					smaller.append(i * 2)
					if i * 2 + 1 < most:
						smaller.append(i * 2 + 1)
			next = smaller
		_near[square] = [places, many, turns]
	return _near[square]


## The square of how far a spot is from the road, where the points close by don't tell.
func _far_from_road(x: float, z: float) -> float:
	var found := _finder.get_closest_point(Vector2(x, z))
	if found < 0:
		return INF
	var p := _line[found]
	return (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)


## How far a spot is from the road.
func _away(x: float, z: float) -> float:
	var nearest := INF
	for i in _points_near(x, z):
		var p := _line[i]
		var dx := p.x - x
		var dz := p.z - z
		nearest = minf(nearest, dx * dx + dz * dz)
	return sqrt(nearest if nearest < HELD * HELD else _far_from_road(x, z))


## How far a spot is from the road, the highest the ground may be there, and how much of each
## kind it has. `level` is how high the road is round there, where that matters: see
## _needs_level. In a cave, `roof` is how low the ceiling may be.
func _look(x: float, z: float) -> Dictionary:
	var nearest := INF
	var ceiling := INF
	var roof := -INF
	var rise := 2.2 if _cave else RISE
	for i in _points_near(x, z):
		var p := _line[i]
		var dx := p.x - x
		var dz := p.z - z
		var square := dx * dx + dz * dz
		nearest = minf(nearest, square)
		if square < HELD * HELD:
			ceiling = minf(ceiling, p.y - BELOW_ROAD + maxf(0.0, sqrt(square) - BESIDE_ROAD) * rise)
			if _cave:
				roof = maxf(roof, _tops[i] + _cave[2] - maxf(0.0, sqrt(square) - BESIDE_ROAD) * 0.5)
	if nearest >= HELD * HELD:
		nearest = _far_from_road(x, z)
	var share := _whole
	var level := 0.0
	if _needs_level or kinds.size() > 1:
		# Every point of the road pulls, the near ones by far the most.
		share = PackedFloat32Array()
		share.resize(kinds.size())
		share.fill(0.0)
		var near := _clumps_near(x, z)
		var places: PackedVector3Array = near[0]
		var many: PackedFloat32Array = near[1]
		var turns: PackedInt32Array = near[2]
		var total := 0.0
		for i in places.size():
			var p := places[i]
			var dx := p.x - x
			var dz := p.z - z
			var square := dx * dx + dz * dz + 900.0
			var pull := many[i] / (square * square)
			share[turns[i]] += pull
			total += pull
			level += pull * p.y
		for i in share.size():
			share[i] /= total
		level /= total
		if kinds.size() == 1:
			share = _whole
	return {"away": sqrt(nearest), "ceiling": ceiling, "share": share, "level": level, "roof": roof}


func _bumps(x: float, z: float, size: float) -> float:
	return clampf(_noise.get_noise_2d(x / size, z / size) * 1.6, -1.0, 1.0)


# --- Inside the rock ---

## How wide open the cave is round a spot, from 0 for a tunnel to 1 for a hall. It is open
## round the start, where the stands are.
func _open(x: float, z: float) -> float:
	var start := layout.point(110.0, 0.0, 0.0)
	return maxf(smoothstep(-0.25, 0.45, _bumps(x + 900.0, z - 300.0, 560.0)), 1.0 - smoothstep(430.0, 700.0, Vector2(start.x - x, start.z - z).length()))


## How far inside the cave a spot is from its walls (m), or less than 0 in the rock.
func _inside(here: Dictionary, x: float, z: float) -> float:
	var room: float = lerpf(_cave[0], _cave[1], _open(x, z)) * (1.0 + 0.12 * _bumps(x, z, 110.0)) - here.away
	if _hall:
		room = maxf(room, _hall.reach - Vector2(_hall.at.x - x, _hall.at.z - z).length())
	if _lode:
		room = maxf(room, MotherLode.room(_lode, x, z))
	return room


func _roof_height(here: Dictionary, x: float, z: float) -> float:
	var high: float = here.level + lerpf(_cave[2], _cave[3], _open(x, z)) + _bumps(z, x, 95.0) * 13.0 + _bumps(x, z, 260.0) * 18.0
	if _hall:
		high = lerpf(high, maxf(high, _hall.at.y + _hall.high), 1.0 - smoothstep(_hall.reach * 0.75, _hall.reach * 1.3, Vector2(_hall.at.x - x, _hall.at.z - z).length()))
	if _lode:
		high = maxf(high, MotherLode.roof(_lode, x, z) + _bumps(x, z, 260.0) * 30.0 + _bumps(z, x, 95.0) * 16.0)
	return maxf(high, here.roof)


## Room for the landmark, before the land is made: the hall it stands in.
func _find_hall() -> void:
	var id: String = kinds[0]
	var mark: Array = Life.LANDMARKS.get(id, [])
	if mark.is_empty():
		return
	var size: AABB = (models_in(files_of(id))[mark[0]] as Mesh).get_aabb()
	var reach: float = maxf(size.size.x, size.size.z) * 0.5 * mark[1] * BIGGER
	var at := landmark_spot(reach, id)
	if at == Vector3.INF:
		return
	at.y = _look(at.x, at.z).level + _height_of(id, 0.0, 0.0, 0.0) * BIGGER
	_hall = {"at": at, "reach": reach + 70.0, "high": size.end.y * float(mark[1]) * BIGGER + 40.0}


## How high the ceiling is over a spot.
func _roof_at(x: float, z: float) -> float:
	return _on_grid(_roofs, x, z) if _cave and not _roofs.is_empty() else INF


## No two faces of the rock are quite as bright, as there is no sun in there to tell them apart.
static func _facet(color: Color, at: Vector3) -> Color:
	var dice := fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 437.585, 1.0) - 0.5
	return color.lightened(dice * 0.16) if dice > 0.0 else color.darkened(-dice * 0.34)


## The ceiling, seen from below. It ends where the walls have reached it.
func _add_roof() -> void:
	var wide := _xs.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var ground: Array = KINDS[kinds[0]].ground
	for a in (_zs.size() - 1) * wide:
		if a % wide == wide - 1:
			continue
		for half in 2:
			# A square's corner, the one below and the next one, and then the other three.
			var i := a + half
			var j := a + wide
			var k := a + 1 + half * wide
			if _heights[i] > _roofs[i] + 6.0 and _heights[j] > _roofs[j] + 6.0 and _heights[k] > _roofs[k] + 6.0:
				continue
			var p := Vector3(_xs[i % wide], _roofs[i], _zs[i / wide])
			var q := Vector3(_xs[j % wide], _roofs[j], _zs[j / wide])
			var r := Vector3(_xs[k % wide], _roofs[k], _zs[k / wide])
			var normal := (r - p).cross(q - p).normalized()
			var middle := (p + q + r) / 3.0
			var color := _facet((ground[1] as Color).lerp(ground[0], _bumps(middle.z, middle.x, 120.0) * 0.5 + 0.5), middle).srgb_to_linear()
			verts.append(p)
			verts.append(q)
			verts.append(r)
			for corner in 3:
				normals.append(normal)
				colors.append(color)
				uvs.append(Vector2(0.94, 0.0))
	# It would leave everything below it in the dark.
	_add_faces(verts, normals, colors, uvs).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_faces(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	mesh.surface_set_material(0, land)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	return node


## What hangs from the ceiling, clear of whoever flies below.
func _add_hanging(id: String) -> void:
	var models := models_in(files_of(id))
	for thing: Array in KINDS[id].hang:
		var mesh: Mesh = models[thing[0]]
		var box := mesh.get_aabb()
		var spots: Array[Transform3D] = []
		var find := func() -> Array[Transform3D]:
			var size := _rng.randf_range(thing[2], thing[3]) * BIGGER
			var around := maxf(box.size.x, box.size.z) * 0.5 * size
			for attempt in 12:
				var from := _line[_rng.randi() % _line.size()]
				var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, thing[4] * BIGGER)
				var at := Vector2(from.x + off.x, from.z + off.y)
				var here := _look(at.x, at.y)
				# The hall of the mother lode is too high for it, and stays calm.
				if _lode and MotherLode.roof(_lode, at.x, at.y) > here.level + _cave[3]:
					continue
				var roof := minf(minf(_roof_at(at.x + around, at.y), _roof_at(at.x - around, at.y)), minf(_roof_at(at.x, at.y + around), minf(_roof_at(at.x, at.y - around), _roof_at(at.x, at.y))))
				var low := roof + box.position.y * size
				if _inside(here, at.x, at.y) < around or here.away < ROAD_EDGE + around and low < here.roof - _cave[2] + 42.0 or low < ground_at(at.x, at.y) + 12.0:
					continue
				if spots.any(func(other: Transform3D) -> bool: return Vector2(other.origin.x - at.x, other.origin.z - at.y).length() < around * 1.6):
					continue
				# Its upper end goes into the rock where that slopes, instead of hanging below it.
				return [Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, maxf(roof, _roof_at(at.x, at.y)), at.y))]
			return []
		for i in roundi(thing[1] * layout.length / 1000.0):
			spots.append_array(find.call())
		_keep_apart(mesh, spots, find)
		if not spots.is_empty():
			scatter(self, mesh, spots, material)
			_note_props(_file_with(thing[0], files_of(id)) + "/" + thing[0], spots)
			placed[thing[0]] = {"spots": spots.duplicate(), "top": box.end.y}


# --- The land ---

## How high each kind of land is, before making room for the road, all of it still
## without BIGGER.
func _height_of(id: String, x: float, z: float, away: float) -> float:
	match id:
		"city", "neon":
			return _plain_at / BIGGER
		"peaks":
			var ridge := 1.0 - absf(_bumps(x, z, 420.0))
			return -26.0 + ridge * ridge * (50.0 + 330.0 * smoothstep(120.0, 1100.0, away)) + _bumps(z, x, 130.0) * 10.0
		"forest":
			return -18.0 + _bumps(x, z, 260.0) * 20.0 + 110.0 * smoothstep(150.0, 1300.0, away) * (0.6 + 0.4 * _bumps(z, x, 500.0))
		"park":
			# Lawns as flat as a table, and low hills all round.
			return -16.0 + 60.0 * smoothstep(800.0, 1700.0, away) * (0.5 + 0.5 * _bumps(z, x, 420.0))
		"canyon":
			var t := (_bumps(x, z, 330.0) * 0.5 + 0.35 + 0.6 * smoothstep(50.0, 420.0, away)) * 3.0
			return -34.0 + 42.0 * (floorf(t) + smoothstep(0.7, 1.0, t - floorf(t)))
		"refinery":
			return -30.0 + _bumps(x, z, 200.0) * 2.0 + 50.0 * smoothstep(500.0, 1500.0, away) * (0.5 + 0.5 * _bumps(z, x, 400.0))
		"ruins":
			return -20.0 + _bumps(x, z, 280.0) * 15.0 + 80.0 * smoothstep(200.0, 1400.0, away) * (0.6 + 0.4 * _bumps(z, x, 450.0))
		"sea":
			return _sea_at / BIGGER - 24.0 + _bumps(x, z, 240.0) * 34.0 * (1.0 - smoothstep(300.0, 900.0, away))
		"crystal":
			var ridge := 1.0 - absf(_bumps(x, z, 380.0))
			return -24.0 + ridge * 22.0 + ridge * ridge * 150.0 * smoothstep(150.0, 1200.0, away)
		"reef":
			# The sea bed: sand flats, with reef walls further out.
			return -22.0 + _bumps(x, z, 200.0) * 12.0 + 90.0 * smoothstep(250.0, 1200.0, away) * (0.5 + 0.5 * _bumps(z, x, 420.0))
		"moon":
			# Dust plains that roll gently, and crater walls far off.
			var ridge := 1.0 - absf(_bumps(x, z, 520.0))
			return -20.0 + _bumps(x, z, 340.0) * 10.0 + ridge * ridge * 110.0 * smoothstep(300.0, 1300.0, away)
		"swamp":
			# Almost level, just above the black water.
			return -19.0 + _bumps(x, z, 170.0) * 3.0
		"gorge":
			# The road runs along the bottom: the walls go up as steeply as they may.
			return -22.0 + _bumps(x, z, 150.0) * 6.0 + 300.0 * smoothstep(130.0, 480.0, away) * (0.75 + 0.25 * _bumps(z, x, 300.0))
		"volcano":
			var ridge := 1.0 - absf(_bumps(x, z, 300.0))
			return -24.0 + ridge * 16.0 + ridge * ridge * 130.0 * smoothstep(200.0, 1300.0, away)
		"dunes":
			# Long dunes that all run the same way.
			return -22.0 + _bumps(x * 0.35 + z, z * 0.2, 210.0) * 24.0 + _bumps(z, x, 90.0) * 4.0 + 40.0 * smoothstep(500.0, 1500.0, away)
		"clouds":
			# The top of the clouds, far below the road.
			return -107.0 + _bumps(x, z, 260.0) * 10.0 + _bumps(z, x, 90.0) * 5.0
		"toxic":
			return -28.0 + _bumps(x, z, 200.0) * 3.0 + 45.0 * smoothstep(500.0, 1500.0, away) * (0.5 + 0.5 * _bumps(z, x, 400.0))
		"glow":
			return -18.0 + _bumps(x, z, 240.0) * 18.0 + 100.0 * smoothstep(150.0, 1300.0, away) * (0.6 + 0.4 * _bumps(z, x, 500.0))
		"icemoon":
			# A frozen lake that the road crosses, with pressure ridges far out.
			var ridge := 1.0 - absf(_bumps(x, z, 420.0))
			return -20.0 + _bumps(x, z, 300.0) * 3.0 + ridge * ridge * 130.0 * smoothstep(350.0, 1300.0, away)
		"wrecks":
			# A salt flat with long, low drifts.
			return -22.0 + _bumps(x * 0.4 + z, z * 0.25, 230.0) * 9.0 + 34.0 * smoothstep(700.0, 1700.0, away) * (0.5 + 0.5 * _bumps(z, x, 420.0))
		"wrecks_tide":
			# Sand bars that just come out of the shallow water.
			return -23.5 + _bumps(x, z, 210.0) * 4.5 + _bumps(z, x, 70.0) * 1.0
		"canopy":
			# The mist, far below the road.
			return -105.0 + _bumps(x, z, 280.0) * 11.0 + _bumps(z, x, 100.0) * 4.0
		"canopy_floor":
			# The ground among the roots, with banks of earth that run along them.
			var ridge := 1.0 - absf(_bumps(x, z, 150.0))
			return -24.0 + _bumps(z, x, 260.0) * 7.0 + ridge ** 4.0 * 13.0 + 70.0 * smoothstep(350.0, 1300.0, away) * (0.6 + 0.4 * _bumps(z, x, 480.0))
		"rigs":
			return _sea_at / BIGGER - 40.0
		"rigs_ice":
			# Ice floes that have been pushed over each other, with ridges between them.
			var ridge := 1.0 - absf(_bumps(x, z, 190.0))
			return -31.0 + roundf(_bumps(z, x, 160.0) * 2.0) * 2.2 + ridge ** 7.0 * 24.0
		"asteroid":
			return -22.0 + _bumps(x, z, 170.0) * 5.0
		"asteroid_pit":
			# An open pit: wide steps that go up all round.
			var t := smoothstep(70.0, 640.0, away) * 5.0 + _bumps(x, z, 380.0) * 0.45
			return -24.0 + 36.0 * (floorf(t) + smoothstep(0.72, 1.0, t - floorf(t)))
	return 0.0


## up: 1 for level ground, 0 for a cliff.
func _color_of(id: String, height: float, up: float, patch: float) -> Color:
	match id:
		"peaks":
			return Color("e9f0fb") if up > 0.74 else Color("7d889e") if up > 0.6 else Color("566076")
		"forest":
			return Color("5e5a4c") if up < 0.7 else Color("35603a").lerp(Color("4c7a3e"), patch)
		"canyon":
			return Color("cf9558").lerp(Color("b97842"), patch) if up > 0.8 else [Color("8f4527"), Color("b05c30"), Color("9c4a29"), Color("c97a42")][posmod(int(height / 9.0), 4)]
		"refinery":
			return Color("4a4a50").lerp(Color("6a5444"), patch)
		"ruins":
			return Color("6f6e68") if up < 0.75 else Color("556345").lerp(Color("7a7458"), patch)
		"sea":
			return Color("4c5563") if up < 0.8 else Color("4a6a4c")
		"crystal":
			return Color("241f38") if up < 0.75 else Color("332c50").lerp(Color("28505a"), patch * patch)
	if KINDS[id].has("ground"):
		var ground: Array = KINDS[id].ground
		return ground[1] if up < 0.72 else (ground[0] as Color).lerp(ground[2], patch)
	return Color("262a3c")


func _axis(from: float, to: float) -> PackedFloat32Array:
	var middle := PackedFloat32Array()
	var steps := ceili((to - from) / _cell)
	for i in steps + 1:
		middle.append(from + i * _cell)
	var before := PackedFloat32Array()
	var step := _cell
	var out := 0.0
	while out < 5200.0:
		step *= 1.5
		out += step
		before.append(out)
	var all := PackedFloat32Array()
	for i in range(before.size() - 1, -1, -1):
		all.append(from - before[i])
	all.append_array(middle)
	for more in before:
		all.append(middle[-1] + more)
	_first = Vector2i.ONE * before.size()
	return all


## The ground, as flat-shaded squares cut in two, kept clear of the road.
func _add_land() -> void:
	var area := _bounds.grow(MARGIN if not _cave else 620.0)
	if _lode:
		area = area.merge(Rect2(Vector2(_lode.at.x, _lode.at.z), Vector2.ZERO).grow(MotherLode.WIDE.y * 1.2))
	_xs = _axis(area.position.x, area.end.x)
	_zs = _axis(area.position.y, area.end.y)
	var wide := _xs.size()
	var waves := PackedFloat32Array()
	var ponds := PackedByteArray()
	var corners := PackedVector3Array()
	var falls := layout.lap().falls()
	var with_sea := range(kinds.size()).filter(func(i: int) -> bool: return KINDS[kinds[i]].has("sea"))
	var with_pond := range(kinds.size()).filter(func(i: int) -> bool: return KINDS[kinds[i]].has("pond"))
	for z in _zs:
		for x in _xs:
			var here := _look(x, z)
			var height := _land_height(here, x, z)
			var sea := 0.0
			var pond := -INF
			for i: int in with_sea:
				sea += here.share[i]
			for i: int in with_pond:
				if here.share[i] > 0.5 and KINDS[kinds[i]].pond[0] * BIGGER < here.ceiling:
					pond = KINDS[kinds[i]].pond[0] * BIGGER
			for home in homes:
				# Only close to one is the land made level.
				var at: Vector3 = home.at
				if absf(at.x - x) < 110.0 and absf(at.z - z) < 110.0:
					height = lerpf(at.y, height, smoothstep(CELL * 0.75, 110.0, Vector2(at.x, at.z).distance_to(Vector2(x, z))))
			for fall in falls:
				height = minf(height, GreatFalls.basin(fall, x, z))
			ponds.append(1 if height < pond else 0)
			height = maxf(height, pond)
			var drowned := height < _sea_at and sea > 0.08
			waves.append(clampf((_sea_at - height) / 8.0, 0.0, 1.0) if drowned else 0.0)
			_heights.append(_sea_at if drowned else height)
			corners.append(Vector3(x, _heights[-1], z))
			if _cave:
				_roofs.append(_roof_height(here, x, z))
			_shares.append(here.share)
	if _only_land:
		return
	var deep := Color("14506e")
	var shallow := Color("1f6f86")
	for id: String in kinds:
		if KINDS[id].has("water"):
			deep = KINDS[id].water[0]
			shallow = KINDS[id].water[1]
	var sky := Weather.kind_of(Weather.plan_of(layout)[1])
	if sky.has("water"):
		deep = sky.water[0]
		shallow = sky.water[1]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	# Room for every square's two halves, and `made` counts what is used of it.
	var most := (_zs.size() - 1) * (wide - 1) * 6
	verts.resize(most)
	normals.resize(most)
	colors.resize(most)
	uvs.resize(most)
	var made := 0
	var wet := _sea_at + 0.01
	# In a stormy sea, what comes up under a high road is a swell of it and no hill.
	var stormy := kinds.find_custom(func(id: String) -> bool: return KINDS[id].has("swell"))
	for a in (_zs.size() - 1) * wide:
		if a % wide == wide - 1:
			continue
		for half in 2:
			# A square's corner, the next one and the one below, and then the other three.
			var i := a + half
			var j := a + 1 + half * wide
			var k := a + wide
			if _cave and _heights[i] > _roofs[i] + 6.0 and _heights[j] > _roofs[j] + 6.0 and _heights[k] > _roofs[k] + 6.0:
				continue
			var p := corners[i]
			var q := corners[j]
			var r := corners[k]
			var normal := (r - p).cross(q - p).normalized()
			var middle := (p + q + r) / 3.0
			var color := Color(0, 0, 0)
			var does := 0.94 if _cave else 1.0
			if ponds[i] + ponds[j] + ponds[k] == 3:
				color = deep.lerp(shallow, _bumps(middle.x, middle.z, 90.0) * 0.5 + 0.5)
				for kind: int in with_pond:
					if _shares[a][kind] > 0.5:
						color = (KINDS[kinds[kind]].pond[1] as Color).lightened(0.06 * (_bumps(middle.x, middle.z, 90.0) + 1.0))
				does = 0.75
			elif p.y <= wet and q.y <= wet and r.y <= wet and waves[i] + waves[j] + waves[k] > 0.0 or stormy >= 0 and _shares[a][stormy] > 0.5:
				color = deep.lerp(shallow, _bumps(middle.x, middle.z, 90.0) * 0.5 + 0.5)
				does = 0.75
			else:
				var patch := _bumps(middle.z, middle.x, 150.0) * 0.5 + 0.5
				for kind in kinds.size():
					color += _color_of(kinds[kind], middle.y, normal.y, patch) * _shares[a][kind]
			if _cave:
				color = _facet(color, middle)
			color = color.srgb_to_linear()
			color.a = 1.0
			verts[made] = p
			verts[made + 1] = q
			verts[made + 2] = r
			uvs[made] = Vector2(does, waves[i] if ponds[i] == 0 else 0.0)
			uvs[made + 1] = Vector2(does, waves[j] if ponds[j] == 0 else 0.0)
			uvs[made + 2] = Vector2(does, waves[k] if ponds[k] == 0 else 0.0)
			for corner in 3:
				normals[made + corner] = normal
				colors[made + corner] = color
			made += 3
	verts.resize(made)
	normals.resize(made)
	colors.resize(made)
	uvs.resize(made)
	land_seen = [verts, colors]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	if "park" in kinds:
		ThemePark.split_ground(mesh, arrays, land, func(x: float, z: float) -> float: return _look(x, z).share[kinds.find("park")] if kinds.size() > 1 else 1.0)
	else:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		ToCard.sent_arrays(arrays)
		mesh.surface_set_material(0, land)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	if _cave:
		_add_roof()


## What the road is made of where it is the ground: its color, whether it is liquid, and how
## much it glows.
static func ground_road(id: String) -> Dictionary:
	var own: Dictionary = GROUND_ROADS.get(id, {})
	if own.has("liquid"):
		return {"color": own.liquid, "liquid": true, "glow": own.get("glow", 0.0)}
	if own.has("dry"):
		return {"color": own.dry, "liquid": false, "glow": 0.0}
	var ground: Array = KINDS[id].get("ground", [])
	const OLD := {"peaks": Color("e6edf8"), "forest": Color("6e5b3c"), "canyon": Color("cf9558"), "ruins": Color("8a7d58"), "sea": Color("4a6a4c")}
	return {"color": OLD.get(id, ground[0] if ground else Color("6b5a4c")), "liquid": false, "glow": 0.0}


static func feel_of(id: String) -> String:
	return GROUND_FEELS.get(id, "sand")


## The kind of scenery a lap has at a spot. The same as _kind_at, before anything is built.
static func kind_on(lap: TrackLayout, s: float) -> String:
	var has := kinds_of(lap.scenery)
	if has.size() == 1:
		return has[0]
	# Where a piece says which kind starts there, going back round the lap to find it.
	var at := lap.piece_index(fposmod(s, lap.length))
	for back in lap.pieces.size():
		var named: Variant = lap.pieces[posmod(at - back, lap.pieces.size())].get("scenery", "")
		if named in has:
			return named
	# Two turns each, so a lap isn't just one half and then the other.
	return has[int(fposmod(s, lap.length) / lap.length * has.size() * 2) % has.size()]


## The stretches where the road fades out into the ground, with banks for walls that run
## out into the land, and stakes with lights along them.
func _add_ground_roads() -> void:
	var stakes: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	for part in layout.grounds():
		var rows := maxi(ceili((part.y - part.x) / 10.0), 2)
		for first in range(0, rows, 40):
			_add_ground_part(part, first, mini(first + 40, rows), rows)
		for i in int((part.y - part.x) / 36.0):
			var s := part.x + (i + 0.5) * 36.0
			if layout.ground_at(s) < 0.55:
				continue
			for side: int in [-1, 1]:
				var foot := layout.point(s, side * 37.0, 0.0)
				var lean := Basis(Vector3.BACK, side * -0.12)
				stakes.append(Transform3D(layout.frame_at(s).basis * lean * Basis.from_scale(Vector3(0.45, 13.0, 0.45)), foot + Vector3.UP * 5.0))
				lights.append(Transform3D(layout.frame_at(s).basis * lean * Basis.from_scale(Vector3(0.8, 2.6, 0.8)), foot + layout.frame_at(s).basis * lean * Vector3(0.0, 11.0, 0.0) + Vector3.UP * 1.5))
				_reserved.append(Vector3(foot.x, foot.z, 14.0))
				var out := layout.point(s, side * 66.0, 0.0)
				_placed.append(Vector3(out.x, out.z, 34.0))
	for boxes: Array in [[stakes, Color(0.07, 0.07, 0.09), 0.0], [lights, look_of(layout.scenery).posts, 2.4]]:
		if boxes[0].is_empty():
			continue
		var box := BoxMesh.new()
		box.material = Track._light(boxes[1], boxes[2])
		if boxes[2] == 0.0:
			box.material.emission_enabled = false
			box.material.albedo_color = boxes[1]
		scatter(self, box, boxes[0])


func _add_ground_part(part: Vector2, first: int, last: int, rows: int) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var far := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var across := PackedFloat32Array()
	for i in range(BANK.size() - 1, 0, -1):
		across.append(-BANK[i].x)
	for i in 13:
		across.append(-30.0 + i * 5.0)
	for i in range(1, BANK.size()):
		across.append(BANK[i].x)
	var wide := across.size() + 4
	var laps := int(layout.length / 30.0)
	var shines := 0.0
	for row in range(first, last + 1):
		var s := lerpf(part.x, part.y, float(row) / rows)
		var gone := layout.ground_at(s)
		var kind := _kind_at(minf(s, layout.length - 1.0))
		var made := ground_road(kind)
		shines = maxf(shines, made.glow)
		var land := _color_of(kind, 0.0, 1.0, 0.5)
		if made.liquid and _has_sea:
			land = Color("c2b184")
		elif not made.liquid:
			land = (made.color as Color).lerp(land, 0.35)
		var line: Array[Vector3] = []
		for side: int in [-1, 1]:
			# Its foot stands on the land, or else there is a cliff down to it. Another road
			# close by leaves no room for either.
			var foot := layout.point(s, side * BANK_FOOT, 0.0)
			var middle := layout.point(s, 0.0, 0.0)
			var tight := false
			# How far out the bank may go there: up to the wall of a road at its own height.
			var most := 52.0
			for i in _points_near(foot.x, foot.z):
				var apart := absf(i * 30.0 - s)
				if (i >= laps or minf(apart, layout.length - apart) > 260.0) and Vector2(_line[i].x - foot.x, _line[i].z - foot.z).length_squared() < 5600.0:
					tight = true
					if absf(_line[i].y - middle.y) < 25.0:
						most = clampf(Vector2(_line[i].x - middle.x, _line[i].z - middle.z).length() - ROAD_EDGE - 8.0, 34.0, most)
			var ends: Array[Vector3] = []
			if tight:
				ends = [layout.point(s, side * (most + 4.0), -5.0), layout.point(s, side * (most - 2.0), -9.0)]
			else:
				var land_at := ground_at(foot.x, foot.z)
				foot.y = clampf(land_at - 1.0, foot.y - 30.0, foot.y + 24.0)
				ends = [foot, Vector3(foot.x, minf(land_at, foot.y) - 4.0, foot.z)]
			var bank: Array[Vector3] = []
			for i in range(1, BANK.size()):
				var rough := _bumps(s * 1.0 + i * 37.0, side * 50.0 + i * 9.0, 34.0)
				bank.append(layout.point(s, side * (BANK[i].x if not tight else minf(BANK[i].x, most)), (BANK[i].y * (1.0 + 0.5 * rough) + (rough * 1.2 if i > 2 else 0.0)) * smoothstep(0.1, 0.75, gone) - 3.0 * (1.0 - smoothstep(0.0, 0.3, gone))))
			bank.append_array(ends)
			if side < 0:
				bank.reverse()
				line.append_array(bank)
				for i in 13:
					var x := -30.0 + i * 5.0
					line.append(layout.point(s, x, 0.1 + 0.12 * absf(_bumps(s, x * 6.0, 40.0))))
			else:
				line.append_array(bank)
		for i in wide:
			verts.append(line[i])
			normals.append(Vector3.UP)
			var x := -BANK_FOOT if i < 2 else BANK_FOOT if i >= wide - 2 else across[i - 2]
			uvs.append(Vector2(x, s))
			far.append(Vector2(gone, 0.0))
			var color: Color = made.color if absf(x) < 31.0 else land.lerp(land.darkened(0.25), _bumps(s, x * 3.0, 60.0) * 0.5 + 0.5)
			color = color.srgb_to_linear()
			color.a = 1.0 if made.liquid else 0.0
			colors.append(color)
			if row > first and i > 0:
				var v := verts.size() - 1
				indices.append_array([v - 1 - wide, v - 1, v - wide, v - wide, v - 1, v])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = far
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	var paint := ShaderMaterial.new()
	paint.shader = GROUND_SHADER
	paint.set_shader_parameter("glow", shines)
	mesh.surface_set_material(0, paint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)


## Straight, level road round the start line has room for people beside it.
func _find_stands() -> void:
	for s: float in [36.0, 98.0, 160.0, layout.length - 36.0, layout.length - 98.0]:
		var frame := layout.frame_at(s)
		if [-30.0, 30.0].any(func(more: float) -> bool: return layout.frame_at(fposmod(s + more, layout.length)).basis.z.dot(frame.basis.z) < 0.9999):
			continue
		for turn: float in [0.0, PI]:
			# A race track has its own there.
			if not Venue.at(layout, s, 1 if turn == 0.0 else -1).is_empty():
				continue
			var stand := frame * Transform3D(Basis(Vector3.UP, turn), Vector3((ROAD_EDGE + 6.0) * cos(turn), 0.0, 0.0))
			var middle := stand * Vector3(14.0, 0.0, 0.0)
			# Another road may come by here, at either end of it as well.
			if [-34.0, 0.0, 34.0].all(func(z: float) -> bool: return _look((stand * Vector3(14.0, 0.0, z)).x, (stand * Vector3(14.0, 0.0, z)).z).away > ROAD_EDGE + 12.0):
				stands.append(stand)
				sealed.append(KINDS[_kind_at(s)].get("airless", false))
				_placed.append(Vector3(middle.x, middle.z, 52.0))
				_reserved.append(_placed[-1])


## Where a race track's strip, wall and audience are, nothing else stands: see Venue.
func _keep_venue_clear() -> void:
	var plan := layout.venue()
	if plan.is_empty():
		return
	for side: int in [-1, 1]:
		for i: int in plan.count:
			var here: Dictionary = plan.sides[side][i]
			if here.is_empty():
				continue
			var far: float = maxf(here.out0, here.out1) + (Venue.REACH if here.crowd else 4.0)
			# In squares of the road's own width at most, one behind the other.
			for part in ceili(far / 30.0):
				var x := Venue.EDGE + minf(15.0 + part * 30.0, far - 5.0)
				var at := layout.point((i + 0.5) * plan.long, side * x, 0.0)
				_venue.append(Vector3(at.x, at.z, 24.0))
				_placed.append(Vector3(at.x, at.z, 46.0))
				_reserved.append(_placed[-1])


## Nothing else stands where the great waterfalls are, nor between them and the road.
func _keep_falls_clear() -> void:
	for fall in layout.lap().falls():
		for at in GreatFalls.ground_of(fall):
			_venue.append(Vector3(at.x, at.y, GreatFalls.PART * 0.5))
			_placed.append(Vector3(at.x, at.y, GreatFalls.PART * 0.6))
			_reserved.append(_placed[-1])


## Nothing else stands where the mother lode is.
func _keep_lode_clear() -> void:
	_lode = layout.lap().lode().duplicate()
	if _lode:
		if not _cave:
			# Nothing there for pillars to hold up.
			_lode.pillars = PackedVector3Array()
		_placed.append(Vector3(_lode.at.x, _lode.at.z, MotherLode.MOUND_OUT))
		_reserved.append(_placed[-1])
		for pillar: Vector3 in _lode.pillars:
			_placed.append(Vector3(pillar.x, pillar.z, pillar.y * 2.0))


## Nor where the mountains of acid pools are.
func _keep_pools_clear() -> void:
	for one in layout.lap().pools():
		for at in AcidPools.ground_of(one):
			_venue.append(Vector3(at.x, at.y, AcidPools.PART * 0.5))
			_placed.append(Vector3(at.x, at.y, AcidPools.PART * 0.7))
			_reserved.append(_placed[-1])


## Nothing stands in the way of a roller coaster, see CoasterWay.
func _keep_rail_clear() -> void:
	var way := layout.coaster()
	if way == null:
		return
	for i in range(0, way.count, 4):
		_placed.append(Vector3(way.points[i].x, way.points[i].z, 9.0))


## Whether a spot is in a race track's stands or beside its road.
func in_venue(at: Vector2, around: float) -> bool:
	return _venue.any(func(one: Vector3) -> bool: return absf(one.x - at.x) < one.z + around and absf(one.y - at.y) < one.z + around)


## How high something may be here: under the sky highways there is a limit.
func _headroom(x: float, z: float, around: float) -> float:
	while _lanes_sorted < _lanes.size():
		var one := _lanes[_lanes_sorted]
		_lane_squares.get_or_add(Vector2i(floori(one.x / SQUARE), floori(one.z / SQUARE)), []).append(one)
		_lanes_sorted += 1
	var room := INF
	var reach := around + 55.0
	for square in _squares_at(Vector2(x, z), reach):
		for lane: Vector3 in _lane_squares.get(square, []):
			if absf(lane.x - x) < reach and absf(lane.z - z) < reach:
				room = minf(room, lane.y - Life.LANE)
	return room


## A spot near the road, between `near` and `far` metres from the middle of it, at the
## height of the road. INF if there is no room. With an id, only in that kind.
func beside_road(rng: RandomNumberGenerator, near: float, far: float, id := "") -> Vector3:
	for attempt in 8:
		var from := _line[rng.randi() % _line.size()]
		var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		var here := _look(from.x + off.x, from.z + off.y)
		if here.away >= near and (id == "" or here.share[kinds.find(id)] > 0.5):
			return Vector3(from.x + off.x, from.y, from.z + off.y)
	return Vector3.INF


## How much further the birds of a flock are out than its circle, and how far above and
## below it (m).
const SPREAD := {"wedge": Vector2(41.0, 5.0), "school": Vector2(8.0, 8.0), "loose": Vector2(16.0, 13.0), "birds": Vector2(23.0, 5.0)}
## The least there is between a flock and a road or the land under it, and the most it may
## be lifted for that before it goes elsewhere.
const OVER_ROAD := 30.0
const OVER_LAND := 8.0
const LIFTED := 70.0
## How much of a big tunnel is higher than OVER_ROAD (m).
const TUNNEL_TOP := 20.0


func _find_flyways() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	# The upper edge of the road, where it leans, and the roofs of big tunnels and of the stands.
	var tops := PackedVector3Array()
	for road: TrackLayout in layout.roads():
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0.0, 0.0)
			p.y = maxf(p.y, maxf(road.point(i * 30.0, -ROAD_EDGE, 0.0).y, road.point(i * 30.0, ROAD_EDGE, 0.0).y))
			if road == layout and layout.bigs().any(func(big: Vector2) -> bool: return i * 30.0 > big.x - 30.0 and i * 30.0 < big.y + 30.0):
				p.y += TUNNEL_TOP
			tops.append(p)
	for stand in stands:
		for z: float in [-24.0, 0.0, 24.0]:
			tops.append(stand * Vector3(13.0, 12.0, z))
	for one in _venue:
		tops.append(Vector3(one.x, _road_height(one.x, one.y) + Venue.TOP - 14.0, one.y))
	for id: String in kinds:
		var animals: Dictionary = Creatures.KINDS.get(id, {})
		for i in ceili(animals.get("flocks", 0) / float(kinds.size())):
			_add_flyway(rng, id, "flock", animals.wide, SPREAD[animals.form] + animals.get("wings", Vector2.ZERO), Vector2(48.0, 90.0), rng.randf_range(20.0, 38.0), tops)
		for i: int in Life.KINDS[id].get("flocks", 0):
			_add_flyway(rng, id, "birds", Life.BIRDS_WIDE, SPREAD.birds, Vector2(36.0, 62.0), 13.0, tops)
		if animals.get("giant", "") == "round":
			var around := Creatures.round_of(self, id)
			# Its middle, and to both sides of that for one with wide wings.
			var tips: Vector2 = animals.get("tips", Vector2.ZERO)
			for aside: float in [0.0] if tips == Vector2.ZERO else [-tips.x, 0.0, tips.x]:
				var marks := ceili(128.0 * layout.big)
				for i in marks:
					var a := i * TAU / marks
					_lanes.append(Vector3(around.middle.x + cos(a) * (around.wide.x + aside), around.low - tips.y + Life.LANE, around.middle.z + sin(a) * (around.wide.y + aside)))


func _add_flyway(rng: RandomNumberGenerator, id: String, who: String, wide: float, spread: Vector2, away: Vector2, up: float, tops: PackedVector3Array) -> void:
	var steps := ceili(TAU * wide / 40.0)
	var apart: float = Creatures.KINDS.get(id, {}).get("apart", 0.0)
	for attempt in 12:
		var at := beside_road(rng, away.x, away.y, id)
		if at == Vector3.INF or flyways.any(func(other: Dictionary) -> bool: return Vector2(other.at.x - at.x, other.at.z - at.z).length() < apart):
			continue
		var low := at.y + up - spread.y
		for p in tops:
			if absf(Vector2(p.x - at.x, p.z - at.z).length() - wide) < spread.x + ROAD_EDGE + 6.0:
				low = maxf(low, p.y + OVER_ROAD)
		for i in steps:
			var a := i * TAU / steps
			if not KINDS[id].has("floats"):
				low = maxf(low, ground_at(at.x + cos(a) * wide, at.z + sin(a) * wide) + OVER_LAND)
		if low + spread.y > at.y + up + LIFTED:
			continue
		at.y = low + spread.y
		flyways.append({"id": id, "who": who, "at": at})
		for i in steps:
			var a := i * TAU / steps
			_lanes.append(Vector3(at.x + cos(a) * wide, low + Life.LANE - 4.0, at.z + sin(a) * wide))
		return


func flyways_of(id: String, who: String) -> Array[Dictionary]:
	return flyways.filter(func(one: Dictionary) -> bool: return one.id == id and one.who == who)


## Whether a spot is this far from every road, with nothing standing there.
func is_free(at: Vector3, room: float) -> bool:
	return _look(at.x, at.z).away >= room and not _taken(Vector2(at.x, at.z), 12.0) and _headroom(at.x, at.z, 15.0) == INF


## Open water with this much room round it, or INF.
func open_water(rng: RandomNumberGenerator, near: float, far: float, room: float) -> Vector3:
	for attempt in 120:
		var at := beside_road(rng, near, far, "sea")
		if at == Vector3.INF or _taken(Vector2(at.x, at.z), room):
			continue
		var wet := func(turn: float) -> bool: return ground_at(at.x + cos(turn) * room, at.z + sin(turn) * room) <= _sea_at + 0.5
		if ground_at(at.x, at.z) <= _sea_at + 0.5 and range(8).all(func(i: int) -> bool: return wet.call(i * TAU / 8.0)) and _look(at.x, at.z).away > KEEP_OUT + room:
			_placed.append(Vector3(at.x, at.z, room))
			return Vector3(at.x, _sea_at, at.z)
	return Vector3.INF


## Room for something big that is seen from the start, or from `s`: as near the road as it
## fits. Taken from then on. With an id, only in that kind. `apart`: how much of the room
## others may not share, more for what walks about in it.
func landmark_spot(reach: float, id := "", s := -1.0, apart := 1.0) -> Vector3:
	var best := INF
	var found := Vector3.INF
	var seen := layout.point(minf(layout.length * 0.5, 900.0) if s < 0.0 else s, 0.0, 0.0)
	var area := _bounds.grow(reach + KEEP_OUT + 200.0)
	var step := int(80.0 * vast)
	for x in range(int(area.position.x), int(area.end.x), step):
		for z in range(int(area.position.y), int(area.end.y), step):
			# The same choice as asking everything of every spot: what can't be better than the
			# best so far is left out, and what takes longest to find out comes last.
			var least := reach + KEEP_OUT + 10.0
			var far := 0.2 * Vector2(x - seen.x, z - seen.z).length()
			if least + far >= best:
				continue
			var away := _away(x, z)
			if away < least or away + far >= best or _headroom(x, z, reach) != INF or _taken(Vector2(x, z), reach * apart):
				continue
			if id == "" or _look(x, z).share[kinds.find(id)] >= 0.6:
				best = away + far
				found = Vector3(x, 0.0, z)
	if found != Vector3.INF:
		_placed.append(Vector3(found.x, found.z, reach * apart))
		_reserved.append(_placed[-1])
	return found


## How high the water is at a spot in the sea, or the ground anywhere else.
func surface_at(x: float, z: float) -> float:
	return maxf(ground_at(x, z), _sea_at) if _has_sea else ground_at(x, z)


## Picks where the animals on the ground live, see Creatures.HOMES: places on the land that
## are level enough, spread over the lap. The land is made flat there, at the height it has.
func _find_homes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var corner := _bounds.grow(MARGIN).position
	for id: String in kinds:
		var has: Dictionary = Creatures.HOMES.get(id, {})
		for i in ceili(has.get("count", 0) / float(kinds.size())):
			for attempt in 60:
				var at := beside_road(rng, KEEP_OUT + 45.0, 300.0, id)
				if at == Vector3.INF:
					continue
				# The middle of one of the squares that the land is made of.
				var spot := ((Vector2(at.x, at.z) - corner) / CELL).floor() * CELL + Vector2.ONE * CELL * 0.5 + corner
				var here := _look(spot.x, spot.y)
				if here.away < KEEP_OUT + 45.0 or here.share[kinds.find(id)] < 0.5 or _taken(spot, 48.0):
					continue
				var height := _land_height(here, spot.x, spot.y)
				if KINDS[id].has("pond"):
					height = maxf(height, KINDS[id].pond[0] * BIGGER + 1.0)
				if _has_sea and height < _sea_at + 2.0:
					continue
				var level := func(turn: int) -> bool:
					var by := spot + Vector2.from_angle(turn * TAU / 4.0) * 60.0
					return absf(_land_height(_look(by.x, by.y), by.x, by.y) - height) < 16.0
				if homes.any(func(home: Dictionary) -> bool: return Vector2(home.at.x, home.at.z).distance_to(spot) < 260.0) or not range(4).all(level):
					continue
				var road := _nearest_road(spot.x, spot.y)
				# Every other one has only something to eat, where that is enough.
				homes.append({"id": id, "at": Vector3(spot.x, height, spot.y), "to_road": atan2(road.z - spot.y, road.x - spot.x), "dry": has.get("dry", false) and i % 2 == 1})
				_placed.append(Vector3(spot.x, spot.y, 62.0))
				_reserved.append(_placed[-1])
				break


## Where the road is further up than this (m), the land comes up after it. No map of the game
## itself is that high.
const HIGH_UP := 330.0


## How high the land is here, all kinds together.
func _land_height(here: Dictionary, x: float, z: float) -> float:
	var height := 0.0
	for i in kinds.size():
		height += here.share[i] * _height_of(kinds[i], x / BIGGER, z / BIGGER, here.away / BIGGER) * BIGGER
	if _cave:
		# The walls go up steeply all the way to the ceiling and into it.
		height += maxf(0.0, -_inside(here, x, z)) * 2.6
	if _needs_level:
		var up: float = here.level - (_sea_at - SEA if _has_sea else 0.0)
		height += clampf((up - HIGH_UP) * 3.0, 0.0, maxf(up, 0.0))
	if _lode:
		height = minf(height, MotherLode.ground(_lode, x, z, _bumps(x, z, 190.0)))
	return minf(height, here.ceiling)


## Water, plants and grass for the animals of one home.
func dress_home(rng: RandomNumberGenerator, home: Dictionary) -> void:
	var has: Dictionary = Creatures.HOMES[home.id]
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(a: Vector3, b: Vector3, c: Vector3, color: Color, does: float) -> void:
		var normal := (c - a).cross(b - a).normalized()
		for point: Vector3 in [a, b, c]:
			to.set_color(color.srgb_to_linear())
			to.set_uv(Vector2(does, 0.0))
			to.set_normal(normal)
			to.add_vertex(point)
	var wide: float = 0.0 if home.dry else has.pool
	var water := PackedVector3Array()
	var bank := PackedVector3Array()
	var foot := PackedVector3Array()
	for i in 11:
		var way := Vector3(cos(i * TAU / 11.0), 0.0, sin(i * TAU / 11.0)) * wide * rng.randf_range(0.82, 1.12)
		water.append(way + Vector3.UP * 0.12)
		bank.append(way * 1.05 + Vector3.UP * 0.5)
		foot.append(way * (1.0 + 4.5 / maxf(wide, 1.0)) - Vector3.UP * 0.3)
	for i in 0 if home.dry else 11:
		var next := (i + 1) % 11
		face.call(Vector3.UP * 0.12, water[i], water[next], has.water.lightened(rng.randf() * 0.06), has.get("glows", 0.75))
		for pair: Array in [[water, bank], [bank, foot]]:
			face.call(pair[0][i], pair[1][i], pair[1][next], has.bank, 1.0)
			face.call(pair[0][i], pair[1][next], pair[0][next], has.bank, 1.0)
	for i: int in has.get("grass", 0):
		# A tuft: a few blades that lean outwards.
		var tuft := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(wide + 5.0, 31.0)
		for blade in 6:
			var lean := Vector3.RIGHT.rotated(Vector3.UP, blade * TAU / 6.0 + rng.randf())
			var side := lean.cross(Vector3.UP) * 0.34
			var from := tuft + lean * 0.35
			var tip := tuft + lean * rng.randf_range(0.9, 1.7) + Vector3.UP * rng.randf_range(1.5, 2.8)
			var color: Color = has.green.lightened(rng.randf() * 0.12)
			face.call(from - side, tip, from + side, color, 1.0)
			face.call(from + side, tip, from - side, color, 1.0)
	if not home.dry or has.has("grass"):
		var middle: Array[Transform3D] = [Transform3D(Basis(), home.at)]
		scatter(self, to.commit(), middle, material)
	var models := models_in(files_of(home.id))
	# Where they stand, and how thick they are near the ground, for the animals to walk round.
	home.plants = [] as Array[Vector3]
	for plant: Array in has.get("plants", []):
		var spots: Array[Transform3D] = []
		for i: int in plant[1]:
			# On the far side, where they hide nobody.
			var a: float = home.to_road + PI + (((i + 0.5) / plant[1]) * 2.0 - 1.0) * 1.9 + rng.randf_range(-0.15, 0.15)
			var at: Vector3 = home.at + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(plant[2], plant[3])
			at.y = ground_at(at.x, at.z) - 0.1
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * plant[4] * rng.randf_range(0.85, 1.15)), at))
		var model: Mesh = models[plant[0]]
		var faces := ToCard.faces_of(model)
		for spot in spots:
			var size := spot.basis.get_scale().x
			var thick := 0.0
			for point in faces:
				if point.y * size < 5.0:
					thick = maxf(thick, Vector2(point.x, point.z).length() * size)
			home.plants.append(Vector3(spot.origin.x - home.at.x, spot.origin.z - home.at.z, thick))
		scatter(self, model, spots, _paint_for(plant[0]))
		_solids.append({faces = faces, spots = spots, reach = model.get_aabb().size.length() * 0.5})


## The way the road nearest to a spot runs, as a turn round the upright.
func heading_near(at: Vector3) -> float:
	var nearest := 0
	for i in _line.size():
		if _line[i].distance_squared_to(at) < _line[nearest].distance_squared_to(at):
			nearest = i
	var ahead := _line[(nearest + 1) % _line.size()] - _line[nearest]
	return atan2(-ahead.x, -ahead.z)


func kind_at(s: float) -> String:
	return _kind_at(s)


## Whether a camp of locals fits beside the road here, see Creatures.
func has_camp_room(s: float, side: int, id: String) -> bool:
	return _kind_at(s) == id and s > 300.0 and _has_room(s, side, AABB(Vector3(0.0, -70.0, -13.0), Vector3(12.0, 90.0, 26.0)), 13.0)


func beside(s: float, side: int) -> Transform3D:
	return _beside(s, side)


## Puts models that Creatures picked the spots for beside the road, with feet that reach
## the ground, for ships to hit.
func add_beside(mesh: Mesh, spots: Array[Transform3D]) -> void:
	if spots.is_empty():
		return
	mesh = _with_longer_legs(mesh, spots)
	scatter(self, mesh, spots, material)
	_solids.append({faces = ToCard.faces_of(mesh), spots = spots, reach = 18.0})


## Lets ships hit something that Life put here.
func add_solid(mesh: PrimitiveMesh, spots: Array[Transform3D], reach: float) -> void:
	_solids.append({faces = _faces_of(mesh), spots = spots, reach = reach})


## The corners of a simple shape: get_faces() would fetch them back from the graphics card.
static func _faces_of(mesh: PrimitiveMesh) -> PackedVector3Array:
	var corners := mesh.get_mesh_arrays()
	var faces := PackedVector3Array()
	for index: int in corners[Mesh.ARRAY_INDEX]:
		faces.append(corners[Mesh.ARRAY_VERTEX][index])
	return faces


## The height of the ground as drawn. Cities stand on a plain.
func ground_at(x: float, z: float) -> float:
	var ground := _plain_at if _heights.is_empty() else _on_grid(_heights, x, z)
	for lid: Array in _lids:
		if (lid[0] as Rect2).has_point(Vector2(x, z)):
			ground = maxf(ground, Underground.over(lid[1], x, z))
	return ground


## The height at a spot, from the heights of the corners of the ground's squares, which are
## larger far out.
func _on_grid(from: PackedFloat32Array, x: float, z: float) -> float:
	var column := clampi(_xs.bsearch(x, false) - 1, 0, _xs.size() - 2)
	var row := clampi(_zs.bsearch(z, false) - 1, 0, _zs.size() - 2)
	var u := clampf((x - _xs[column]) / (_xs[column + 1] - _xs[column]), 0.0, 1.0)
	var v := clampf((z - _zs[row]) / (_zs[row + 1] - _zs[row]), 0.0, 1.0)
	var a := row * _xs.size() + column
	var b := a + _xs.size()
	if u + v < 1.0:
		return from[a] + (from[a + 1] - from[a]) * u + (from[b] - from[a]) * v
	return from[b + 1] + (from[b] - from[b + 1]) * (1.0 - u) + (from[a + 1] - from[b + 1]) * (1.0 - v)


## The earth over the road where it runs under the ground, see Underground.
func _add_lids() -> void:
	if kinds.any(func(id: String) -> bool: return KINDS[id].has("floats") or KINDS[id].has("cave")):
		return
	for part in Underground.parts(layout):
		var lid := Underground.rows(layout, part)
		var kind := _kind_at((part.x + part.y) * 0.5)
		var node := MeshInstance3D.new()
		node.mesh = Underground.mesh(layout, part, lid, func(height: float, up: float, patch: float) -> Color: return _color_of(kind, height, up, patch), look_of(layout.scenery).posts)
		node.material_override = material
		add_child(node)
		var area := Rect2(lid[0].at.x, lid[0].at.z, 0.0, 0.0)
		for row in lid:
			area = area.expand(Vector2(row.at.x, row.at.z))
		_lids.append([area.grow(Underground.LID[-1].x), lid])


## What hangs in the sky of this track: see LOOKS.
func _add_sky() -> void:
	if MapList.planet_of(layout.scenery) == MapList.RING_PLANET:
		add_child(RingArch.over(layout.track_name))
	var look := layout.look()
	if not look.has("sky") and not look.has("stars"):
		return
	var sky := SkyBodies.new()
	add_child(sky)
	sky.build(look.get("sky", []), look.low, look.get("stars", 0))


## What spans the road, and what stands in a row right behind its walls. These go by the
## road itself, so they rush past close by, and at a steady beat.
func _add_roadside() -> void:
	var models := {}
	for id: String in kinds:
		if KINDS[id].has("over") or KINDS[id].has("edge"):
			# Two kinds may have a model of the same name.
			var found := models_in(beside_files(id))
			for key: String in found:
				models[id + "/" + key] = found[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots := {}
	var sizes := {}
	# The stretches of road that something spans already.
	var spanned: Array[Vector2] = []
	if screen >= 0.0:
		spanned.append(Vector2(screen - 20.0, screen + 20.0))
	# And those that nothing may hang over, as they look at the mother lode.
	var kept: Array[Vector2] = []
	for what: String in ["over", "edge"]:
		if what == "edge":
			if _lode:
				for i in int(layout.length / 50.0):
					if MotherLode.is_ahead(_lode, layout.point(i * 50.0, 0.0, 0.0)):
						kept.append(Vector2(i * 50.0, i * 50.0 + 50.0))
			_add_overheads(spanned, kept)
		var owed := {}
		var s := OPEN_START.x if what == "over" else 0.0
		while s < layout.length - (OPEN_START.y if what == "over" else 0.0):
			var id := _kind_at(s)
			var rows: Array = KINDS[id].get(what, [])
			if rows.is_empty():
				s += 60.0
				continue
			# They take turns, each as often as its row asks for.
			var total := 0.0
			for row: Array in rows:
				total += row[1]
			var next: String = id + "/" + rows[0][0]
			for row: Array in rows:
				var key: String = id + "/" + row[0]
				owed[key] = owed.get(key, 0.0) + row[1] / total
				if owed[key] > owed[next]:
					next = key
			owed[next] -= 1.0
			var step := 1000.0 / total
			if not sizes.has(next):
				sizes[next] = (models[next] as Mesh).get_aabb()
				spots[next] = [] as Array[Transform3D]
			var size: AABB = sizes[next]
			var deep := maxf(-size.position.z, size.end.z)
			if what == "edge":
				for side: int in [-1, 1]:
					if not spanned.any(func(at: Vector2) -> bool: return s > at.x and s < at.y) and _has_room(s, side, size, deep):
						spots[next].append(_beside(s, side))
						_beside_road += 1
						if _beside_road % HEARD_ONE_IN == 0:
							passes.append(Vector3(s, side, 0.0))
				s += step
				continue
			# A little further on, if there is no room right here.
			for attempt in 8:
				var at := s + attempt * step * 0.08
				if _lode and MotherLode.is_ahead(_lode, layout.point(at, 0.0, 0.0)):
					continue
				if at < layout.length - OPEN_START.y and _has_room(at, 0, size, deep):
					spots[next].append(_across_road(at))
					passes.append(Vector3(at, 0.0, 1.0))
					spanned.append(Vector2(at - deep - 14.0, at + deep + 14.0))
					var half := maxf(-size.position.x, size.end.x)
					for side: int in [-1, 1]:
						var leg := layout.point(at, side * (OPENING + half) * 0.5, 0.0)
						_placed.append(Vector3(leg.x, leg.z, maxf((half - OPENING) * 0.5, deep)))
						_reserved.append(_placed[-1])
					break
			s += step * rng.randf_range(0.75, 1.25)
	for key: String in spots:
		var here: Array[Transform3D] = spots[key]
		if KINDS[key.get_slice("/", 0)].get("edge", []).any(func(row: Array) -> bool: return row[0] == key.get_slice("/", 1)):
			_keep_apart(models[key], here)
		else:
			_stand(models[key], here)
		if here.is_empty():
			continue
		var mesh := _with_longer_legs(models[key], here)
		scatter(self, mesh, here, material)
		_note_props(_file_with(key.get_slice("/", 1), beside_files(key.get_slice("/", 0))) + "/" + key.get_slice("/", 1), here)
		placed[key] = {"spots": here.duplicate(), "top": sizes[key].end.y}
		var reach := 0.0
		for corner in 8:
			var at: Vector3 = sizes[key].get_endpoint(corner)
			reach = maxf(reach, Vector2(at.x, at.z).length())
		_solids.append({faces = ToCard.faces_of(mesh), spots = here, reach = reach})


## What passes close over the road, a few in a row, see Overheads. Their stretches are added to
## those that something spans.
func _add_overheads(spanned: Array[Vector2], kept: Array[Vector2] = []) -> void:
	var spots := {}
	for one in Overheads.places(self, spanned + kept):
		var spot := _across_road(one.s)
		spot.origin += spot.basis.y * float(one.up)
		if one.turned:
			spot.basis = spot.basis.rotated(spot.basis.y, PI)
		if Overheads.is_wide(layout, one.s):
			spot.basis.x *= Overheads.WIDER
			# This far out, other things have to keep away from its feet.
			for side in [-1.0, 1.0]:
				var foot := spot * Vector3(side * OverheadLooks.OUT, 0.0, 0.0)
				_placed.append(Vector3(foot.x, foot.z, 8.0))
		overheads.append(spot)
		passes.append(Vector3(one.s, 0.0, 2.0))
		spots.get_or_add([one.id, one.what], [] as Array[Transform3D]).append(spot)
		spanned.append(Vector2(one.s - Overheads.DEEP - 8.0, one.s + Overheads.DEEP + 8.0))
	for kind: Array in spots:
		var here: Array[Transform3D] = spots[kind]
		var mesh: Mesh = OverheadLooks.model(kind[0], kind[1]).mesh
		_stand(mesh, here)
		mesh = _with_longer_legs(mesh, here, OverheadLooks.OUT)
		scatter(self, mesh, here, material)
		_solids.append({faces = ToCard.faces_of(mesh), spots = here, reach = Overheads.REACH})


## Models side by side along both sides of the road, such as the walls of a gorge.
func _add_rows(id: String) -> void:
	var row: Array = KINDS[id].row
	var models := models_in(files_of(id))
	var spots := {}
	var owed := {}
	var total := 0.0
	for thing: Array in row[0]:
		spots[thing[0]] = [] as Array[Transform3D]
		total += thing[1]
	for thing: Array in row[0]:
		owed[thing[0]] = thing[1] / total
	var mine := kinds.find(id)
	var large := BIGGER * vast
	# They are deeper then, and stand that much further out, to come as close as ever.
	var front := 0.0
	for key: String in spots:
		front = maxf(front, (models[key] as Mesh).get_aabb().end.z)
	var away := float(row[1]) + front * (large - BIGGER)
	for side: int in [-1, 1]:
		var s := 0.0
		# Where the last one stands: the next comes as soon as it has room beside it.
		var last := Vector2.INF
		while s < layout.length:
			s += 20.0
			if _kind_at(s) != id:
				continue
			var frame := layout.frame_at(s)
			var out := Vector2(frame.basis.x.x, frame.basis.x.z).normalized() * side
			var at := Vector2(frame.origin.x, frame.origin.z) + out * away
			var along := Vector2(-out.y, out.x)
			if last != Vector2.INF and at.distance_to(last) < ROW_NEAR * vast or _look(at.x, at.y).share[mine] < 0.5:
				continue
			# The one that is most overdue, or the next one that fits here.
			var order: Array = row[0].map(func(thing: Array) -> String: return thing[0])
			order.sort_custom(func(a: String, b: String) -> bool: return owed[a] > owed[b])
			var next := ""
			var half := 0.0
			for key: String in order:
				var size: AABB = (models[key] as Mesh).get_aabb()
				half = size.size.x * 0.5 * large
				if last != Vector2.INF and at.distance_to(last) < half * 1.88:
					if row.size() > 2:
						break
					continue
				var clear := ROAD_EDGE + 6.0 + size.end.z * large
				var fits := func(part: float) -> bool:
					var spot := at + along * half * part
					if homes.any(func(home: Dictionary) -> bool: return Vector2(home.at.x, home.at.z).distance_to(spot) < 62.0 + half * 0.35):
						return false
					return not in_venue(spot, half * 0.3) and _look(spot.x, spot.y).away > clear and _headroom(spot.x, spot.y, half * 0.3) == INF
				if [-1.0, -0.5, 0.0, 0.5, 1.0].all(fits):
					next = key
					break
			if next == "":
				continue
			last = at
			owed[next] -= 1.0
			for thing: Array in row[0]:
				owed[thing[0]] += thing[1] / total
			var ground := minf(ground_at(at.x, at.y), minf(ground_at(at.x + along.x * half, at.y + along.y * half), ground_at(at.x - along.x * half, at.y - along.y * half)))
			spots[next].append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)).scaled(Vector3.ONE * large), Vector3(at.x, ground, at.y)))
			for part: float in [-0.7, 0.0, 0.7]:
				var spot := at + along * half * part
				_placed.append(Vector3(spot.x, spot.y, half * 0.4))
	for key: String in spots:
		var here: Array[Transform3D] = spots[key]
		if here.is_empty():
			continue
		scatter(self, models[key], here, material)
		_stand(models[key], here)
		_note_props(_file_with(key, files_of(id)) + "/" + key, here)
		placed[key] = {"spots": here.duplicate(), "top": (models[key] as Mesh).get_aabb().end.y}
		_solids.append({faces = ToCard.faces_of(models[key]), spots = here, reach = (models[key] as Mesh).get_aabb().size.x * 0.6})


## The kind a spot of the lap belongs to.
func _kind_at(s: float) -> String:
	return kinds[_turns[clampi(int(s / 30.0), 0, int(layout.length / 30.0) - 1)]]


## The road's direction at a spot, but standing upright: X to the right. Where there is no
## ground, up is wherever the road says.
func _across_road(s: float) -> Transform3D:
	var frame := layout.frame_at(s)
	if KINDS[_kind_at(s)].has("floats"):
		return frame
	var right := Vector3(frame.basis.x.x, 0.0, frame.basis.x.z).normalized()
	return Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), frame.origin)


## Right behind the wall on one side, X pointing away from the road.
func _beside(s: float, side: int) -> Transform3D:
	var spot := _across_road(s)
	# Where the road leans, the wall's top leans out over its foot.
	var out := ROAD_EDGE + BEHIND_WALL + absf(layout.frame_at(s).basis.x.y) * 5.0 + Venue.out_at(layout, s, side)
	spot.origin = layout.point(s, side * out, 0.0)
	return spot if side > 0 else spot * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


## Whether something as big as `size` fits over the road or beside it, for Spectators.
func has_room(s: float, side: int, size: AABB) -> bool:
	return _has_room(s, side, size, maxf(-size.position.z, size.end.z))


func across(s: float) -> Transform3D:
	return _across_road(s)


func roof_at(x: float, z: float) -> float:
	return _roof_at(x, z)


## Whether there is no ground here to stand on.
func floats() -> bool:
	return KINDS[kinds[0]].has("floats")


static func is_for(model: String, how: String) -> bool:
	return _stands(model, how)


## Everything that stands beside the road, as pairs of [x, z, how far out it reaches] and
## [its foot, its top, 0], for what flies about to keep clear of (m).
func standing() -> PackedVector3Array:
	var found := PackedVector3Array()
	for solid in _solids:
		var wide := 0.0
		var low := INF
		var top := -INF
		for point: Vector3 in solid.faces:
			wide = maxf(wide, point.x * point.x + point.z * point.z)
			low = minf(low, point.y)
			top = maxf(top, point.y)
		for spot: Transform3D in solid.spots:
			var size := spot.basis.get_scale()
			found.append(Vector3(spot.origin.x, spot.origin.z, sqrt(wide) * maxf(size.x, size.z)))
			found.append(Vector3(spot.origin.y + low * size.y, spot.origin.y + top * size.y, 0.0))
	return found


## The solid things that reach within `far` of a place and are wider than `thin` both ways (m),
## each as [its box, the way from the world into it], for telling what hides what.
func solid_near(place: Vector3, far: float, thin: float) -> Array[Array]:
	var found: Array[Array] = []
	for solid in _solids:
		var faces: PackedVector3Array = solid.faces
		var box := AABB(faces[0], Vector3.ZERO)
		for point in faces:
			box = box.expand(point)
		for spot: Transform3D in solid.spots:
			var size := spot.basis.get_scale() * box.size
			if minf(size.x, size.z) > thin and spot.origin.distance_to(place) - size.length() * 0.5 < far:
				found.append([box, spot.affine_inverse()])
	return found


## How near sky highways and the ways of animals come to a height here (m).
func lanes_near(x: float, y: float, z: float, room: float) -> float:
	var nearest := INF
	for lane in _lanes:
		if absf(lane.x - x) < room and absf(lane.z - z) < room:
			nearest = minf(nearest, absf(lane.y - y))
	return nearest


## Whether a model fits at a spot of the road: over it (side 0), or beside it.
func _has_room(s: float, side: int, size: AABB, deep: float) -> bool:
	var frame := layout.frame_at(s)
	if layout.coaster() and not layout.coaster().leaves_room(s, side, deep):
		return false
	if not KINDS[_kind_at(s)].has("floats") and (absf(frame.basis.x.y) > (0.5 if side else 0.3) or frame.basis.y.y < 0.86):
		return false
	for at: float in [s - deep - 12.0, s, s + deep + 12.0]:
		at = fposmod(at, layout.length)
		var piece := layout.piece_at(at)
		if piece.get("tunnel", false) or TrackLayout.keeps_shape(piece) or layout.gap_at(at) != Vector2.ZERO or side and layout.open_at(at):
			return false
		if layout.seam_at(at, -1.0) < TrackLayout.FAR or layout.seam_at(at, 1.0) < TrackLayout.FAR:
			return false
		for flat: Dictionary in layout.flats:
			if minf(absf(at - float(flat.a)), absf(at - float(flat.b))) < float(flat.reach) + 40.0:
				return false
	# Nothing stands in the audience of a race track, nor in its wall. What spans the road has
	# its feet on the strip.
	for on: int in [side] if side else [-1, 1]:
		var venue := Venue.at(layout, s, on)
		if venue.get("crowd", false) and side or not venue.is_empty() and not side and maxf(-size.position.x, size.end.x) > Venue.EDGE + minf(venue.out0, venue.out1) - 1.0:
			return false
	if (camps + decks).any(func(camp: Vector2) -> bool: return (side == 0 or side == int(camp.y)) and absf(camp.x - s) < deep + 24.0):
		return false
	if screen >= 0.0 and absf(screen - s) < deep + 24.0 or side and flags.any(func(flag: Vector2) -> bool: return side == int(flag.y) and absf(flag.x - s) < deep + 5.0):
		return false
	var spot := _beside(s, side) if side else _across_road(s)
	# Where its parts stand, seen from above: the legs, or all of it.
	var parts: Array[Vector3] = []
	var around := maxf(size.end.x * 0.5, deep)
	if side:
		parts.append(spot * Vector3(size.end.x * 0.5, 0.0, 0.0))
	else:
		around = maxf((maxf(-size.position.x, size.end.x) - OPENING) * 0.5, deep)
		parts.append(spot * Vector3(size.position.x * 0.5 - OPENING * 0.5, 0.0, 0.0))
		parts.append(spot * Vector3(size.end.x * 0.5 + OPENING * 0.5, 0.0, 0.0))
		if stands.any(func(stand: Transform3D) -> bool: return stand.origin.distance_to(spot.origin) < 110.0):
			return false
	var lap_points := int(layout.length / 30.0)
	for part in parts:
		if part.y + size.end.y > _headroom(part.x, part.z, around):
			return false
		if side and stands.any(func(stand: Transform3D) -> bool: return (stand * Vector3(14.0, 0.0, 0.0)).distance_to(part) < 48.0):
			return false
		var room := ROAD_EDGE + 4.0 + around
		# As far as the corners of a box that wide.
		for i in _points_near(part.x, part.z, room * 1.4143):
			if i < lap_points:
				var apart := absf(i * 30.0 - s)
				if minf(apart, layout.length - apart) < 150.0:
					continue
			var p := _line[i]
			if absf(p.x - part.x) < room and absf(p.z - part.z) < room:
				return false
	return true


## The same model with feet that reach the ground at every one of these spots. `out` is how
## far to both sides they stand, if that counts.
func _with_longer_legs(mesh: Mesh, spots: Array[Transform3D], out := 0.0) -> Mesh:
	var deepest := 0.0
	for spot in spots:
		if not KINDS[kinds[0]].has("floats"):
			for foot: Vector3 in [spot * Vector3(-out, 0.0, 0.0), spot * Vector3(out, 0.0, 0.0)] if out > 0.0 else [spot.origin]:
				deepest = maxf(deepest, spot.origin.y - ground_at(foot.x, foot.z))
	if deepest <= FOOT:
		return mesh
	var longer := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			if verts[i].y < SHIN:
				verts[i].y = -deepest - 8.0
		arrays[Mesh.ARRAY_VERTEX] = verts
		longer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		ToCard.sent_arrays(arrays)
	return longer


## The same model with its lower edge drawn down into the land, if at any of these spots the
## slope falls away under it.
func _with_deeper_edge(mesh: Mesh, spots: Array[Transform3D]) -> Mesh:
	var edge := mesh.get_aabb().position.y + 0.5
	# What starts above the ground is meant to float.
	if edge > 1.0:
		return mesh
	var feet := {}
	for point in ToCard.faces_of(mesh):
		if point.y < edge:
			feet[point] = true
	var deepest := 0.0
	for spot in spots:
		for foot: Vector3 in feet:
			var at := spot * foot
			deepest = maxf(deepest, (at.y - ground_at(at.x, at.z)) / spot.basis.y.length())
	if deepest < 1.0:
		return mesh
	var deeper := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			if verts[i].y < edge:
				verts[i].y -= deepest + 2.0
		arrays[Mesh.ARRAY_VERTEX] = verts
		deeper.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		ToCard.sent_arrays(arrays)
		deeper.surface_set_material(surface, mesh.surface_get_material(surface))
	return deeper


## The models in some files of assets/scenery, by name.
static func models_in(files: Array) -> Dictionary:
	var models := {}
	for file: String in files:
		_model_lock.lock()
		var known: Dictionary = _models_kept.get(file, {})
		_model_lock.unlock()
		if known.is_empty():
			var scene: Node = (load("res://assets/scenery/%s.glb" % file) as PackedScene).instantiate()
			for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				known[String(node.name)] = node.mesh
			scene.free()
			_model_lock.lock()
			_models_kept[file] = known
			_model_lock.unlock()
		models.merge(known, true)
	return models


## What models_in() has taken apart so far, by file.
static var _models_kept := {}
static var _model_lock := Mutex.new()


## Open space between two groups on the same side of the road.
const GROUP_GAP := 260.0


func _add_groups(id: String) -> void:
	var groups: Array = KINDS[id].groups
	var models := models_in(files_of(id))
	var reaches := {}
	for key: String in models:
		var box: AABB = (models[key] as Mesh).get_aabb()
		reaches[key] = Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)).length()
	var spots := {}
	var next := 0
	# Up to where each side is taken.
	var taken := {-1: 120.0, 1: 380.0}
	var s := 0.0
	while s < layout.length - 200.0:
		s += 20.0
		for side: int in [-1, 1]:
			for turn in groups.size():
				var group: Array = groups[(next + turn) % groups.size()]
				if s - group[1] < taken[side] or _kind_at(s) != id:
					continue
				var frame := layout.frame_at(s)
				var out := Vector3(frame.basis.x.x, 0.0, frame.basis.x.z).normalized() * side
				# Level, x along the road and z towards it.
				var flat := Basis(Vector3.UP.cross(-out), Vector3.UP, -out)
				var middle := frame.origin + out * float(group[0])
				# None of its things may reach over a road, this one or another that comes past.
				var fits := func(thing: Array) -> bool:
					var at := middle + flat * Vector3(thing[1], 0.0, -thing[3])
					var room: float = reaches[thing[0]] * thing[4] * BIGGER
					return _look(at.x, at.z).away > ROAD_EDGE + 12.0 + room and not _taken(Vector2(at.x, at.z), room * 0.7)
				if not group[3].all(fits):
					continue
				for thing: Array in group[3]:
					if not spots.has(thing[0]):
						spots[thing[0]] = [] as Array[Transform3D]
					var basis := flat * Basis(Vector3.UP, deg_to_rad(thing[5]))
					spots[thing[0]].append(Transform3D(basis.scaled_local(Vector3.ONE * thing[4] * BIGGER), middle + flat * Vector3(thing[1], thing[2], -thing[3])))
				_placed.append(Vector3(middle.x, middle.z, maxf(group[1], group[2])))
				taken[side] = s + group[1] + GROUP_GAP
				next = (next + turn + 1) % groups.size()
				break
	for key: String in spots:
		var mesh: Mesh = models[key]
		var faces := ToCard.faces_of(mesh)
		var reach := 0.0
		for point in faces:
			reach = maxf(reach, Vector2(point.x, point.z).length())
		scatter(self, mesh, spots[key], material)
		_stand(mesh, spots[key])
		_note_props(id + "/" + key, spots[key])
		placed[id + "/" + key] = {"spots": spots[key].duplicate(), "top": mesh.get_aabb().end.y}
		_solids.append({faces = faces, spots = spots[key], reach = reach})


## Tall things grow the further they stand from the road, so that the world feels big and
## what is close still fits. Measured from the road's edge in m.
const TALL := 45.0
const GROWS := Vector2(120.0, 700.0)
const GIANT := 2.3
const GIANT_TOWER := 2.0
## Where the track is longer than the road the ships think they are on, a few things of a
## world are massive, by this power of how much longer it is, 2.1 times as large at 3.1: its
## landmark, its cliffs, and those of its things that are in MASSIVE, few of each. All the
## rest keeps its size, as that is what tells how large those are, and makes the speed felt.
const VAST := 0.65
const MASSIVE := ["arcology", "needle", "horn", "mesa", "cooling_tower", "ziggurat",
	"cliff_arch", "great_crystal", "wheel_miner", "vein_pillar", "world_tree", "disc_tree",
	"balcony_tree", "fork_tree", "cloud_big", "airship", "buried_hull", "sunk_colossus",
	"elder_cap", "gorge_span", "ice_geyser", "seracs", "moon_drill", "moon_arch", "shipwreck",
	"mega_rig", "icebreaker", "cut_iceberg", "hab_ring", "great_mangrove", "slab_tower",
	"antenna_spire", "outfall_pipe", "rust_stacks", "crater_cone", "broken_flagship",
	"nose_down_ship", "drowned_prow", "giant_tree"]
## Where people live and work. These stay small, however far off they are.
const SMALL := ["chalet", "observatory", "lift_tower", "stilt_hut", "sled_camp", "ice_outpost",
	"crew_modules", "airlock_domes", "moon_domes", "nomad_tents", "cutter_rig", "salvage_stilts",
	"hollow_stump", "lantern_row"]
## How far off the largest of them may stand (m), so that they can still be seen.
const IN_SIGHT := 3000.0
## How wide a grove and the open land beside it are together, roughly.
const GROVE := 330.0


static func _growth(away: float, most: float) -> float:
	return lerpf(1.0, most, smoothstep(GROWS.x, GROWS.y, away))


func _add_things(id: String) -> void:
	var models := models_in(files_of(id) + BORROWED.get(id, []))
	var mine := kinds.find(id)
	var at_sea: bool = KINDS[id].has("sea")
	var floats: bool = KINDS[id].has("floats")
	var streets: bool = id == "neon" or KINDS[id].has("plain")
	var groves: bool = KINDS[id].has("groves")
	var apart: float = KINDS[id].get("apart", 0.75)
	var steady: bool = KINDS[id].has("steady")
	# A cave has only so much room.
	var wider := 1.0 if _cave else vast
	for thing: Array in KINDS[id].things:
		var massive: bool = thing[0] in MASSIVE and vast > 1.0
		var mesh: Mesh = models[thing[0]]
		var reach := 0.0
		var top := 0.0
		var faces := ToCard.faces_of(mesh)
		for point in faces:
			reach = maxf(reach, Vector2(point.x, point.z).length())
			top = maxf(top, point.y)
		# Every other kind of thing keeps to the other groves, so that few kinds mix.
		var family := 1.0 if KINDS[id].things.find(thing) % 2 == 0 else -1.0
		var spots: Array[Transform3D] = []
		if Life.LANDMARKS.get(id, [""])[0] == thing[0]:
			var size: float = Life.LANDMARKS[id][1] * BIGGER * wider
			var at: Vector3 = _hall.at if _hall else landmark_spot(reach * size, id)
			if at != Vector3.INF:
				at.y = _road_height(at.x, at.z) - 60.0 * wider if floats else ground_at(at.x, at.z)
				spots.append(Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * size), at))
				if KINDS[id].has("apart"):
					_placed.append(Vector3(at.x, at.z, reach * size))
		var find := func() -> Array[Transform3D]:
			var size := _rng.randf_range(thing[2], thing[3]) * BIGGER * (wider if streets and massive else 1.0)
			var around := reach * size
			# What is tall stands further out too.
			var tall := top * size > TALL or floats
			var out: float = thing[4] * BIGGER
			if tall and massive:
				out = maxf(out, minf(out * wider, IN_SIGHT))
			# A few tries each, as the first spot may be taken or on the road.
			for attempt in 40 if groves else 5:
				var from := _line[_rng.randi() % _line.size()]
				var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(KEEP_OUT + around, maxf(out, KEEP_OUT + around * 1.6))
				var at := Vector2(from.x + off.x, from.z + off.y)
				if streets:
					at = _on_lot(at, around)
				if groves and _bumps(at.x, at.y, GROVE) * family < 0.08:
					continue
				var away := _away(at.x, at.y)
				if away < KEEP_OUT + around:
					continue
				if _lode and not MotherLode.may_stand(_lode, at.x, at.y, away - around, _rng.randf()):
					continue
				# How much wider and how much taller.
				var grown := Vector2.ONE
				if floats:
					grown = Vector2.ONE * _growth(away, wider if massive else 1.0)
				elif tall:
					grown = Vector2(1.0, _growth(away, GIANT_TOWER)) if streets else Vector2.ONE * _growth(away, (wider if massive else 1.0) * (1.0 if steady or thing[0] in SMALL else 0.85 * GIANT if massive else GIANT))
				var wide := around * grown.x
				# How much of this kind there is here takes longest to find out, so that comes last.
				if away < KEEP_OUT + wide:
					continue
				var least := _rng.randf_range(0.3, 0.7)
				if _taken(at, wide, apart) or kinds.size() > 1 and _look(at.x, at.y).share[mine] < least:
					continue
				if floats:
					# Anywhere beside the road, above it or below.
					var up := _road_height(at.x, at.y) + _rng.randf_range(-1.0, 0.7) * minf(off.length() * 0.55, 420.0)
					# Where another world has land, it floats over that instead of sticking in it.
					if not _heights.is_empty():
						up = maxf(up, ground_at(at.x, at.y) - mesh.get_aabb().position.y * size * grown.y + 20.0)
					var there := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size * grown.y), Vector3(at.x, up, at.y))
					_placed.append(Vector3(at.x, at.y, wide))
					return [there]
				var ground := ground_at(at.x, at.y)
				if ground + top * size * grown.y > _headroom(at.x, at.y, wide):
					continue
				if _flower and NightFlower.hidden_by(_flower, at, wide, ground + top * size * grown.y):
					continue
				if _cave and (_inside({"away": away}, at.x, at.y) < wide * 0.7 or thing[0] not in KINDS[id].get("pillars", []) and ground + top * size * grown.y > _roof_at(at.x, at.y) - 6.0):
					continue
				if at_sea != (_has_sea and ground <= _sea_at + 0.5) and not KINDS[id].has("anywhere"):
					continue
				var turn := _rng.randf() * TAU
				if thing[0] in KINDS[id].get("face", []):
					var road := _nearest_road(at.x, at.y)
					turn = atan2(road.x - at.x, road.z - at.y)
				elif thing[0] in KINDS[id].get("wind", []):
					turn = WIND + turn * 0.05
				if streets:
					turn = snappedf(turn, PI / 2.0)
				elif not at_sea:
					# Its lowest edge goes into the slope, instead of hanging over it.
					var foot := wide * 0.7 if KINDS[id].has("ground") else minf(wide * 0.5, 30.0 * grown.x)
					ground = minf(ground, minf(minf(ground_at(at.x + foot, at.y), ground_at(at.x - foot, at.y)), minf(ground_at(at.x, at.y + foot), ground_at(at.x, at.y - foot))))
				_placed.append(Vector3(at.x, at.y, wide))
				return [Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(grown.x, grown.y, grown.x) * size), Vector3(at.x, ground, at.y))]
			return []
		var landmark := spots.size()
		# Larger ones need more room.
		for i in roundi(thing[1] * layout.length / 1000.0 / (wider if streets and massive else 1.0)):
			spots.append_array(find.call())
		_keep_apart(mesh, spots, find, landmark)
		if not spots.is_empty():
			if not floats and reach * thing[3] * BIGGER > 40.0:
				mesh = _with_deeper_edge(mesh, spots)
			scatter(self, mesh, spots, _paint_for(thing[0]))
			_note_props(_file_with(thing[0], files_of(id) + BORROWED.get(id, [])) + "/" + thing[0], spots)
			# A copy, as spots leave the list below once they are solid.
			placed[thing[0]] = {"spots": spots.duplicate(), "top": top}
			_solids.append({faces = faces, spots = spots, reach = reach})


# --- Scenery placed by hand ---

## A thing as the text it is saved as: model, x, y, z, turn (degrees), how wide and how high,
## and how it leans if it doesn't stand upright.
static func prop_as_text(model: String, at: Transform3D) -> String:
	var turned := at.basis.orthonormalized().get_euler()
	var size := at.basis.get_scale()
	var text := "%s %d %d %d %d %s %s" % [model, roundi(at.origin.x), roundi(at.origin.y), roundi(at.origin.z), roundi(rad_to_deg(turned.y)), String.num(size.x, 2), String.num(size.y, 2)]
	if absf(turned.x) > 0.01 or absf(turned.z) > 0.01:
		text += " %d %d" % [roundi(rad_to_deg(turned.x)), roundi(rad_to_deg(turned.z))]
	return text


## The other way round, as {model, at}, or {} for a text that isn't one or a model there isn't.
static func prop_from_text(text: String) -> Dictionary:
	var parts := text.split(" ", false)
	if parts.size() not in [7, 9] or not has_model(parts[0]):
		return {}
	for part in parts.slice(1):
		if not part.is_valid_float() or absf(part.to_float()) > 40000.0:
			return {}
	var lean := Vector2(parts[7].to_float(), parts[8].to_float()) if parts.size() == 9 else Vector2.ZERO
	var basis := Basis.from_euler(Vector3(deg_to_rad(lean.x), deg_to_rad(parts[4].to_float()), deg_to_rad(lean.y)))
	var wide := clampf(parts[5].to_float(), 0.05, 20.0)
	return {"model": parts[0], "at": Transform3D(basis.scaled_local(Vector3(wide, clampf(parts[6].to_float(), 0.05, 20.0), wide)), Vector3(parts[1].to_float(), parts[2].to_float(), parts[3].to_float()))}


## The files that scenery comes from.
static func model_files() -> Array[String]:
	var files: Array[String] = []
	for id: String in KINDS:
		for file: String in [KINDS[id].get("beside", "")] + (files_of(id) if KINDS[id].has("things") else []):
			if file != "" and file not in files:
				files.append(file)
	return files


static func has_model(model: String) -> bool:
	return model.get_slice("/", 0) in model_files() and _models_of(model.get_slice("/", 0)).has(model.get_slice("/", 1))


static func _models_of(file: String) -> Dictionary:
	_files_lock.lock()
	if not _files.has(file):
		_files[file] = models_in([file])
	var found: Dictionary = _files[file]
	_files_lock.unlock()
	return found


static func names_in(file: String) -> Array:
	return _models_of(file).keys()


static func _file_with(name: String, files: Array) -> String:
	for i in range(files.size() - 1, -1, -1):
		if _models_of(files[i]).has(name):
			return files[i]
	return files[0]


static func size_of(model: String) -> AABB:
	return (_models_of(model.get_slice("/", 0))[model.get_slice("/", 1)] as Mesh).get_aabb()


static func faces_of(model: String) -> PackedVector3Array:
	_files_lock.lock()
	var known := _faces.has(model)
	var found: PackedVector3Array = _faces.get(model, PackedVector3Array())
	_files_lock.unlock()
	if known:
		return found
	# Not under the lock: reading them waits for the main thread, which may want the lock too.
	found = ToCard.faces_of(_models_of(model.get_slice("/", 0))[model.get_slice("/", 1)])
	_files_lock.lock()
	_faces[model] = found
	_files_lock.unlock()
	return found


## Whether a model spans the road ("over"), stands right behind its wall ("edge") or comes
## down from a ceiling ("hang").
static func _stands(model: String, how: String) -> bool:
	for id: String in KINDS:
		if model.get_slice("/", 0) in beside_files(id):
			for row: Array in KINDS[id].get(how, []):
				if row[0] == model.get_slice("/", 1):
					return true
	return false


## How large a model is when it is new.
static func first_size(model: String) -> float:
	return 1.0 if _stands(model, "over") or _stands(model, "edge") else BIGGER


## Writes down what was just drawn, for the editor. It is the last thing that was added.
func _note_props(model: String, spots: Array[Transform3D]) -> void:
	var node := get_child(get_child_count() - 1)
	for i in spots.size():
		props.append({"model": model, "at": spots[i], "gone": false, "node": node, "slot": i})


func props_as_text() -> Array:
	return props.filter(func(one: Dictionary) -> bool: return not one.gone).map(func(one: Dictionary) -> String: return prop_as_text(one.model, one.at))


func move_prop(index: int, to: Transform3D) -> void:
	props[index].at = to
	(props[index].node as MultiMeshInstance3D).multimesh.set_instance_transform(props[index].slot, to)


func remove_prop(index: int) -> void:
	props[index].gone = true
	(props[index].node as MultiMeshInstance3D).multimesh.set_instance_transform(props[index].slot, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), props[index].at.origin))


## Puts one more down, and gives its place in the list.
func add_prop(model: String, at: Transform3D) -> int:
	_draw_props(model, [at] as Array[Transform3D])
	return props.size() - 1


## Where a thing goes that is moved from `was` towards a place: over the road or right beside
## it if that is what it is made for, and else onto the ground, as high above it as it was.
func settle(model: String, was: Transform3D, to: Vector3) -> Transform3D:
	var size := was.basis.get_scale()
	var over := _stands(model, "over")
	if over or _stands(model, "edge"):
		var nearest := INF
		var s := 0.0
		for i in int(layout.length / 30.0):
			var away := Vector2(_line[i].x - to.x, _line[i].z - to.z).length_squared()
			if away < nearest:
				nearest = away
				s = i * 30.0
		if over or nearest < 6400.0:
			s = fposmod(s + (to - layout.frame_at(s).origin).dot(-layout.frame_at(s).basis.z), layout.length)
			var side := 1 if layout.frame_at(s).basis.x.dot(to - layout.frame_at(s).origin) > 0.0 else -1
			var spot := _across_road(s) if over else _beside(s, side)
			return Transform3D(spot.basis.scaled_local(size), spot.origin)
	var up := 0.0 if KINDS[kinds[0]].has("floats") else ground_at(to.x, to.z) - ground_at(was.origin.x, was.origin.z)
	return Transform3D(was.basis, Vector3(to.x, was.origin.y + up, to.z))


## What the player put down, except for what the road has run into since.
func _add_props() -> void:
	var spots := {}
	var things: Array[Dictionary] = []
	for text: String in layout.props:
		var one := prop_from_text(text)
		if one:
			things.append(one)
	if layout.big != 1.0:
		things = PlacedScenery.moved(things, self)
	for one in things:
		if may_stand(one.model, one.at):
			if not spots.has(one.model):
				spots[one.model] = [] as Array[Transform3D]
			spots[one.model].append(one.at)
			_placed.append(Vector3(one.at.origin.x, one.at.origin.z, size_of(one.model).size.x * one.at.basis.get_scale().x * 0.5))
	for model: String in spots:
		_draw_props(model, spots[model])


func _draw_props(model: String, spots: Array[Transform3D]) -> void:
	var name := model.get_slice("/", 1)
	var mesh: Mesh = _models_of(model.get_slice("/", 0))[name]
	# What hangs from a ceiling has no feet.
	if not _stands(model, "hang"):
		mesh = _with_longer_legs(mesh, spots)
	scatter(self, mesh, spots, _paint_for(name))
	_note_props(model, spots)
	# Smoke and lights go by the name alone, or with the kind in front.
	for key: String in [name, model]:
		if not placed.has(key):
			placed[key] = {"spots": [], "top": size_of(model).end.y}
		placed[key].spots.append_array(spots)
	var faces := ToCard.faces_of(mesh)
	var reach := 0.0
	for point in faces:
		reach = maxf(reach, Vector2(point.x, point.z).length())
	_solids.append({faces = faces, spots = spots, reach = reach})


## Whether a thing may be where it is: not in the road, unless it is made to go over it.
func may_stand(model: String, at: Transform3D) -> bool:
	return _stands(model, "over") or not _in_the_road(model, at)


## Whether a corner of a thing, or its middle, is on a road at the road's own height.
func _in_the_road(model: String, at: Transform3D) -> bool:
	if not _venue.is_empty() and in_venue(Vector2(at.origin.x, at.origin.z), 0.0):
		return true
	var size := size_of(model)
	var corners: Array[Vector3] = [at * Vector3(size.get_center().x, 0.0, size.get_center().z)]
	for i: int in [0, 1, 4, 5]:
		var corner := size.get_endpoint(i)
		corners.append(at * Vector3(corner.x, 0.0, corner.z))
	var reach := size.size.length() * at.basis.get_scale().x + 60.0
	var foot := at.origin.y + size.position.y * at.basis.get_scale().y
	var top := at.origin.y + size.end.y * at.basis.get_scale().y
	for p in _line:
		if absf(p.x - at.origin.x) > reach or absf(p.z - at.origin.z) > reach or top < p.y - 4.0 or foot > p.y + 22.0:
			continue
		for corner in corners:
			if Vector2(p.x - corner.x, p.z - corner.z).length_squared() < 1100.0:
				return true
	return false


## The place on the road that is nearest to a spot, and how high that is.
func _nearest_road(x: float, z: float) -> Vector3:
	var found := _finder.get_closest_point(Vector2(x, z))
	return _line[found] if found >= 0 else Vector3.ZERO


func _road_height(x: float, z: float) -> float:
	return _nearest_road(x, z).y


## The race never touches the scenery until a ship comes off the track, so only what
## is near one becomes solid, and only then.
func make_solid(place: Vector3, speed: Vector3) -> void:
	var from := Vector2(place.x, place.z)
	var to := from + Vector2(speed.x, speed.z) * SOLID_TIME
	if creatures:
		creatures.make_solid(from, to)
	for solid in _solids:
		for i in range(solid.spots.size() - 1, -1, -1):
			var spot: Transform3D = solid.spots[i]
			var at := Vector2(spot.origin.x, spot.origin.z)
			var room: float = SOLID_REACH + solid.reach * spot.basis.get_scale().x
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, from, to)) > room * room:
				continue
			solid.spots.remove_at(i)
			if not solid.has("shape"):
				solid.shape = ConcavePolygonShape3D.new()
				solid.shape.backface_collision = true
				solid.shape.set_faces(solid.faces)
			var shape := CollisionShape3D.new()
			shape.shape = solid.shape
			var body := StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			body.add_child(shape)
			body.transform = Transform3D(Basis(), spot.origin)
			shape.transform = Transform3D(spot.basis, Vector3.ZERO)
			add_child(body)


## The middle of the building lot at a spot, or of the whole block for something big.
static func _on_lot(at: Vector2, around: float) -> Vector2:
	var corner := (at / BLOCK).floor() * BLOCK
	if around > LOT * 0.75:
		return corner + Vector2.ONE * BLOCK * 0.5
	var lot := ((at - corner) / (BLOCK * 0.5)).floor()
	return corner + Vector2.ONE * (STREET + LOT) * 0.5 + lot * LOT


## `share` is how much of their two reaches has to lie between two things: rocks may lean on
## each other, what was built may not. See "apart" in KINDS.
func _taken(at: Vector2, around: float, share := 0.75) -> bool:
	# What is new goes into every square that it reaches.
	while _sorted < _placed.size():
		var one := _placed[_sorted]
		for square: Vector2i in _squares_at(Vector2(one.x, one.y), one.z):
			if not _squares.has(square):
				_squares[square] = [] as Array[Vector3]
			_squares[square].append(one)
		_sorted += 1
	for square: Vector2i in _squares_at(at, around):
		for other: Vector3 in _squares.get(square, []):
			var room := (other.z + around) * share
			if absf(other.x - at.x) < room and absf(other.y - at.y) < room:
				return true
	return false


## How many boxes a model's longest side is cut into to tell what it fills, how many of
## them are looked at, and the share of them that may be in something else.
const FILL_BOXES := 14.0
const FILL_LOOKS := 160
const MOST_SHARED := 0.03
## How often something gets another spot before it is left out.
const TRIES := 5
## By model: {cell, low, boxes, points, reach, volume}. Every map with the same world needs them again.
static var _fills := {}


## The boxes that a model fills. What is closed in on both sides, front and back and above
## counts as filled too, so an arch is open and a hut isn't.
static func _fill_of(mesh: Mesh) -> Dictionary:
	_files_lock.lock()
	var known := _fills.has(mesh)
	_files_lock.unlock()
	# Not under the lock, as in faces_of().
	var faces := PackedVector3Array() if known else ToCard.faces_of(mesh)
	_files_lock.lock()
	if not _fills.has(mesh):
		var size := mesh.get_aabb()
		var cell := maxf(size.get_longest_axis_size() / FILL_BOXES, 0.5)
		var boxes := {}
		var reach := 0.0
		for i in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i + 1] - a
			var c := faces[i + 2] - a
			reach = maxf(reach, maxf(Vector2(a.x, a.z).length(), maxf(Vector2(faces[i + 1].x, faces[i + 1].z).length(), Vector2(faces[i + 2].x, faces[i + 2].z).length())))
			var n := ceili(maxf(b.length(), maxf(c.length(), (b - c).length())) / (cell * 0.8))
			for u in n + 1:
				for v in n + 1 - u:
					boxes[Vector3i(((a + (b * u + c * v) / maxi(n, 1) - size.position) / cell).floor())] = true
		var across := {}
		var along := {}
		var above := {}
		for box: Vector3i in boxes:
			for side: Array in [[across, Vector2i(box.y, box.z), box.x], [along, Vector2i(box.x, box.y), box.z], [above, Vector2i(box.x, box.z), box.y]]:
				var ends: Vector2i = side[0].get(side[1], Vector2i(side[2], side[2]))
				side[0][side[1]] = Vector2i(mini(ends.x, side[2]), maxi(ends.y, side[2]))
		for row: Vector2i in across:
			for x in range(across[row].x + 1, across[row].y):
				var front: Vector2i = along.get(Vector2i(x, row.x), Vector2i.ZERO)
				if row.y > front.x and row.y < front.y and row.x < above[Vector2i(x, row.y)].y if above.has(Vector2i(x, row.y)) else false:
					boxes[Vector3i(x, row.x, row.y)] = true
		var points := PackedVector3Array()
		var every := maxf(boxes.size() / float(FILL_LOOKS), 1.0)
		var keys := boxes.keys()
		for i in mini(boxes.size(), FILL_LOOKS):
			points.append(size.position + (Vector3(keys[int(i * every)]) + Vector3.ONE * 0.5) * cell)
		_fills[mesh] = {"cell": cell, "low": size.position, "boxes": boxes, "points": points, "reach": reach, "volume": boxes.size() * cell * cell * cell}
	var found: Dictionary = _fills[mesh]
	_files_lock.unlock()
	return found


## Notes that these stand there, for whatever comes after them.
func _stand(mesh: Mesh, spots: Array[Transform3D]) -> void:
	var fill := _fill_of(mesh)
	for at in spots:
		var one := {"fill": fill, "at": at, "back": at.affine_inverse(), "volume": fill.volume * absf(at.basis.determinant())}
		for square: Vector2i in _squares_at(Vector2(at.origin.x, at.origin.z), fill.reach * at.basis.x.length()):
			if not _standing.has(square):
				_standing[square] = []
			_standing[square].append(one)


## Whether it would stand in something. What is under the ground doesn't matter.
func _stands_in(fill: Dictionary, at: Transform3D) -> bool:
	var reach: float = fill.reach * at.basis.x.length()
	var volume: float = fill.volume * absf(at.basis.determinant())
	var back := at.affine_inverse()
	for square: Vector2i in _squares_at(Vector2(at.origin.x, at.origin.z), reach):
		for other: Dictionary in _standing.get(square, []):
			var there: Transform3D = other.at
			if Vector2(there.origin.x - at.origin.x, there.origin.z - at.origin.z).length() > reach + other.fill.reach * there.basis.x.length():
				continue
			# The smaller one's boxes are looked for in the bigger one.
			var small: bool = volume < other.volume
			var points: PackedVector3Array = fill.points if small else other.fill.points
			var into: Transform3D = (other.back if small else back) * (at if small else there)
			var out: Transform3D = at if small else there
			var big: Dictionary = other.fill if small else fill
			var most := points.size() * MOST_SHARED
			var shared := 0
			for point in points:
				if big.boxes.has(Vector3i(((into * point - big.low) / big.cell).floor())):
					var spot := out * point
					if _heights.is_empty() or spot.y > ground_at(spot.x, spot.z) + 3.0:
						shared += 1
						if shared > most:
							return true
	return false


## Gives whatever stands in something else another spot, or takes it out if there is none.
## The first few, such as a landmark, stay where they are.
func _keep_apart(mesh: Mesh, spots: Array[Transform3D], find := Callable(), fixed := 0) -> void:
	var fill := _fill_of(mesh)
	var usual := _rng
	_rng = _spare
	var good: Array[Transform3D] = []
	for i in spots.size():
		var here: Array[Transform3D] = [spots[i]]
		var free := i < fixed or not _stands_in(fill, here[0])
		for attempt in TRIES if find.is_valid() and not free else 0:
			var before := _placed.size()
			here = find.call()
			if here.is_empty():
				continue
			# Only noted once all have been placed, or it would push the others around.
			var noted := _placed.slice(before)
			_placed.resize(before)
			free = not _stands_in(fill, here[0])
			if free:
				_moved.append_array(noted)
				break
		if free:
			good.append(here[0])
			_stand(mesh, here)
	_rng = usual
	spots.assign(good)


func _squares_at(at: Vector2, around: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for x in range(floori((at.x - around) / SQUARE), floori((at.x + around) / SQUARE) + 1):
		for z in range(floori((at.y - around) / SQUARE), floori((at.y + around) / SQUARE) + 1):
			found.append(Vector2i(x, z))
	return found


func _add_city() -> void:
	var box := BoxMesh.new()
	var walls := ShaderMaterial.new()
	walls.shader = BUILDING_SHADER
	box.material = walls
	var area := _bounds.grow(700.0 * BIGGER)
	var mine := kinds.find("city")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var built := {}
	var spots: Array[Transform3D] = []
	# As many for the same land, however large it is.
	for i in int(1100.0 * maxf(1.0, area.get_area() / 1.5e7)):
		var at := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var size := Vector3(rng.randf_range(30, 70), rng.randf_range(60, 260), rng.randf_range(30, 70)) * BIGGER
		at = _on_lot(at, 0.0)
		if at in built:
			continue
		built[at] = true
		var here := _look(at.x, at.y)
		size.y *= _growth(here.away, GIANT_TOWER)
		# One in a few takes up a whole block, and stands high over the rest.
		if vast > 1.0 and here.away > 260.0 and rng.randf() < 0.07:
			var block := (at / BLOCK).floor() * BLOCK + Vector2.ONE * (STREET + BLOCK) * 0.5
			var lots := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)].map(func(way: Vector2) -> Vector2: return _on_lot(block + way * LOT, 0.0))
			if lots.all(func(lot: Vector2) -> bool: return lot == at or lot not in built):
				for lot: Vector2 in lots:
					built[lot] = true
				at = block
				size = Vector3(rng.randf_range(150, 200), size.y * 1.8, rng.randf_range(150, 200))
		if here.away < ROAD_EDGE + 50.0 * BIGGER:
			# Under the road, however low that is here.
			size.y = minf(rng.randf_range(20, 75) * BIGGER, here.ceiling - _plain_at)
		var room := _headroom(at.x, at.y, maxf(size.x, size.z) * 0.5) - _plain_at
		size.y = minf(size.y, room)
		var in_the_way := _reserved.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < other.z + 40.0)
		if here.share[mine] > 0.5 and not in_the_way and size.y > 6.0:
			spots.append(Transform3D(Basis.from_scale(size), Vector3(at.x, size.y * 0.5 + _plain_at, at.y)))
			_placed.append(Vector3(at.x, at.y, maxf(size.x, size.z) * 0.5))
	scatter(self, box, spots)
	_solids.append({faces = _faces_of(box), spots = spots, reach = 0.71})


func _add_plain() -> void:
	var plane := PlaneMesh.new()
	# Far enough out on every side that its edge is past what the camera sees.
	plane.size = Vector2.ONE * maxf(12000.0, maxf(_bounds.size.x, _bounds.size.y) + 14000.0)
	var paint := ShaderMaterial.new()
	paint.shader = STREETS
	paint.set_shader_parameter("grid", BLOCK)
	paint.set_shader_parameter("street_width", STREET)
	var ground: Array = KINDS[kinds[0]].get("ground", [Color("1b1e33"), Color("0c0d18"), Color("23263f")])
	plain_ground = ground
	paint.set_shader_parameter("block", ground[0])
	paint.set_shader_parameter("street", (ground[2] as Color).darkened(0.35))
	paint.set_shader_parameter("paved", ground[2])
	paint.set_shader_parameter("night", 0.0 if KINDS[kinds[0]].has("ground") else 1.0)
	plane.material = paint
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(_bounds.get_center().x, _plain_at, _bounds.get_center().y)
	add_child(node)


## Many copies of one mesh, drawn in one go.
static func scatter(parent: Node3D, mesh: Mesh, spots: Array[Transform3D], paint: Material = null) -> void:
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, mesh, spots)
	node.set_meta("spots", spots)
	node.material_override = paint
	parent.add_child(node)
