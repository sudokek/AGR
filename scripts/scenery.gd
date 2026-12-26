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
## each comes, and how far from the middle of the road the row is (m).
## face: things that turn their front to the road. wind: things that all point the same way.
## groups: things that belong together, set up along the road in line with it. Each group
## as [how far out its middle is, how far along it reaches, how far out it reaches, [[model,
## along the road, up, further out, size, degrees turned], ...]], in m. They take turns, on
## one side of the road and then on the other, with GROUP_GAP of open space in between.
## groves: things stand together with others of their kind, with open land in between.
## pond: still water fills the land up to this height (m, 0 is the road's), in this color.
const KINDS := {
	"city": {"name": "City", "beside": "roadside", "over": [["city_over", 1.6]], "edge": [["city_edge", 10], ["city_edge2", 8]]},
	"neon": {"name": "Neon city", "beside": "roadside", "over": [["neon_over", 1.6]], "edge": [["neon_edge", 10], ["neon_edge2", 8]], "things": [
		["arcology", 1.6, 1.0, 1.4, 600], ["needle", 1.6, 1.0, 1.3, 400], ["setback", 9, 0.8, 1.2, 500], ["twins", 8, 0.8, 1.2, 420],
		["drum", 8, 0.8, 1.3, 420], ["wedge", 8, 0.8, 1.2, 420], ["stack", 9, 0.8, 1.3, 500], ["billboards", 12, 1.6, 2.2, 260]]},
	"peaks": {"name": "Snowy mountains", "beside": "roadside", "over": [["peaks_over", 1.6]], "edge": [["peaks_edge", 10], ["peaks_edge2", 8]], "things": [
		["horn", 3.5, 0.7, 1.5, 1900], ["observatory", 0.7, 1.2, 1.5, 300], ["chalet", 3, 1.1, 1.5, 200], ["lift_tower", 4, 0.9, 1.2, 160],
		["crag", 12, 0.6, 1.5, 420], ["ice_spikes", 12, 0.7, 1.4, 240], ["pine_tall", 75, 0.7, 1.2, 380], ["pine_mid", 75, 0.7, 1.2, 380], ["pine_wide", 60, 0.7, 1.2, 300]]},
	"forest": {"name": "Forest", "beside": "roadside", "over": [["forest_over", 1.6]], "edge": [["forest_edge", 10], ["forest_edge2", 8]], "things": [
		["giant_tree", 20, 0.8, 1.4, 420], ["mushrooms", 9, 0.8, 1.6, 130], ["boulders", 12, 0.7, 1.5, 200], ["round_tree", 70, 0.9, 1.6, 420],
		["tall_tree", 75, 0.8, 1.4, 420], ["cone_tree", 75, 0.8, 1.4, 420], ["kenney_oak", 45, 0.9, 1.5, 300], ["kenney_pine", 60, 0.9, 1.5, 420]]},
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
	"crystal": {"name": "Crystal fields", "beside": "roadside", "over": [["crystal_over", 1.6]], "edge": [["crystal_edge", 10], ["crystal_edge2", 8]], "things": [
		["great_crystal", 4, 0.6, 1.3, 420], ["ribs", 3, 0.9, 1.4, 220], ["floating_rock", 7, 0.7, 1.4, 320], ["crystals_mint", 16, 0.5, 1.2, 260], ["crystals_rose", 16, 0.5, 1.2, 260], ["glow_plants", 32, 0.6, 1.3, 150]]},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"clouds": {"name": "Above the clouds", "ground": [Color("fff8f0"), Color("ffd0b0"), Color("ffe8d8")], "over": [["sky_ring", 1.4], ["wing_gate", 1]], "edge": [["sky_beacon", 10], ["sail_fin", 14]], "things": [
		["cloud_big", 2.4, 0.7, 1.1, 1500], ["cloud_mid", 9, 0.7, 1.1, 600], ["cloud_small", 18, 0.6, 1.1, 420], ["airship", 0.7, 0.9, 1.2, 1100],
		["mast", 1.6, 0.8, 1.1, 700], ["sky_platform", 3, 0.9, 1.15, 400], ["sky_island", 5, 0.8, 1.25, 450], ["kite_turbine", 6, 0.9, 1.3, 400],
		["sky_islet", 16, 0.8, 1.35, 320], ["balloon", 12, 0.85, 1.35, 380]]},
	"dunes": {"name": "Sandstorm planet", "ground": [Color("dfbf82"), Color("c79d5c"), Color("eed79f")], "over": [["wind_gate", 1], ["hull_frames", 0.8]], "edge": [["wind_fin", 9], ["banner_pole", 9]], "face": ["sunk_colossus"], "wind": ["crescent_dune", "wind_ribs"], "groves": true, "things": [
		["buried_hull", 0.8, 0.8, 1.2, 1500], ["sunk_colossus", 1, 0.8, 1.2, 1300], ["crescent_dune", 7, 0.7, 1.5, 600], ["sand_spires", 6, 0.6, 1.3, 460],
		["moisture_tower", 5, 0.7, 1.1, 340], ["sand_arch", 3, 0.7, 1.4, 420], ["wind_ribs", 8, 0.7, 1.4, 340], ["nomad_tents", 12, 0.9, 1.4, 160],
		["hull_scrap", 14, 0.7, 1.6, 260], ["thorn_bush", 48, 0.7, 1.4, 280]]},
	"glow": {"name": "Glowing forest", "ground": [Color("0d2730"), Color("1b1540"), Color("1c5a50")], "over": [["vine_gate", 1.3], ["twin_trunks", 1.1]], "edge": [["glow_stalk", 11], ["vine_post", 9]], "groves": true, "things": [
		["elder_cap", 0.9, 0.7, 1.2, 1200], ["shelf_tree", 14, 0.7, 1.4, 460], ["bonnet_cap", 14, 0.6, 1.5, 400], ["lantern_tree", 24, 0.7, 1.4, 440],
		["vine_arch", 4, 0.7, 1.2, 260], ["puffballs", 26, 0.7, 1.7, 220], ["spore_pods", 26, 0.7, 1.7, 200], ["giant_fern", 56, 0.7, 1.6, 320]]},
	"gorge": {"name": "Canyon and cliff faces", "ground": [Color("5b647f"), Color("6e4465"), Color("3a7f7c")], "over": [["gorge_bridge", 1.2], ["gorge_chockstone", 0.8]], "edge": [["gorge_buttress", 14], ["gorge_lamp", 8]], "row": [[["gorge_wall", 2.4], ["gorge_wall_high", 1.6], ["gorge_overhang", 1], ["gorge_falls", 0.9], ["cliff_dwellings", 0.9]], 175], "groves": true, "things": [
		["gorge_span", 0.7, 0.8, 1.2, 700], ["stacked_pillars", 6, 0.7, 1.4, 300], ["wedged_boulder", 4, 0.7, 1.2, 280], ["cable_pylons", 12, 0.9, 1.4, 180],
		["gorge_talus", 40, 0.6, 1.6, 260]]},
	"icemoon": {"name": "Ice moon", "ground": [Color("a9d6ec"), Color("e6f1fa"), Color("3f9fb8")], "over": [["ice_vault", 1.2], ["ice_lintel", 0.8]], "edge": [["ice_blade", 10], ["ice_beacon", 10]], "face": ["seracs", "ice_cave"], "wind": ["ice_geyser"], "groves": true, "airless": true, "things": [
		["ice_geyser", 0.7, 0.8, 1.2, 1700], ["seracs", 2.2, 0.8, 1.4, 1200], ["ice_arch", 2.5, 0.8, 1.3, 420], ["ice_cave", 2.5, 0.9, 1.5, 380],
		["frozen_ship", 1.2, 0.9, 1.2, 450], ["ice_outpost", 2, 0.9, 1.2, 420], ["lake_plates", 14, 0.8, 1.8, 260], ["pressure_ridge", 30, 0.8, 1.9, 360],
		["shelf_blocks", 28, 0.7, 1.7, 320], ["rime_rocks", 20, 0.8, 1.7, 420]]},
	"moon": {"name": "Airless moon", "ground": [Color("8a8a8a"), Color("5a5a5a"), Color("b4b4b4")], "over": [["moon_gate", 1.2], ["moon_ore_bridge", 0.8]], "edge": [["moon_marker", 12], ["moon_needle", 8]], "groves": true, "airless": true, "things": [
		["moon_drill", 0.7, 0.8, 1.2, 1700], ["moon_arch", 1.4, 0.8, 1.4, 900], ["moon_wall", 7, 0.9, 1.9, 420], ["moon_spires", 9, 0.7, 1.5, 450],
		["moon_crater", 7, 0.7, 1.6, 380], ["moon_domes", 3, 0.9, 1.3, 320], ["moon_lander", 4, 0.9, 1.3, 260], ["moon_dish", 6, 0.9, 1.5, 240],
		["moon_panels", 14, 0.9, 1.4, 180], ["moon_boulders", 60, 0.6, 1.8, 420]]},
	"reef": {"name": "Underwater", "ground": [Color("4f8c88"), Color("1f4f60"), Color("a3b48e")], "over": [["coral_vault", 1], ["titan_ribs", 1]], "edge": [["coral_pole", 11], ["kelp_mast", 9]], "groves": true, "airless": true, "things": [
		["shipwreck", 0.7, 0.8, 1.1, 900], ["coral_tower", 6, 0.6, 1.3, 340], ["kelp", 12, 0.8, 1.4, 380], ["fan_coral", 9, 0.6, 1.3, 240],
		["vent", 5, 0.7, 1.4, 300], ["giant_clam", 7, 0.7, 1.3, 220], ["brain_coral", 26, 0.7, 1.7, 220], ["anemone", 32, 0.8, 1.7, 180],
		["reef_rocks", 36, 0.7, 1.9, 400]]},
	"station": {"name": "Space station", "floats": true, "ground": [Color("1b4f9c"), Color("3d6b4a"), Color("e9eef5")], "over": [["road_ring", 1.4], ["truss_gate", 1.4]], "edge": [["light_mast", 12], ["solar_fin", 10]], "groups": [[235, 215, 75, [["dock_arm", -10, 0, 0, 1.2, 0], ["truss_beam", 140, -30, -8, 1.1, 0], ["truss_beam", -134, -34, -5, 1, 0], ["tug", 20, 34, -70, 1.2, 90], ["tug", 70, 34, -70, 1.2, 90], ["cargo_net", 70, 0, -30, 1.1, 0], ["cargo_net", 70, 0, 14, 1.1, 0], ["cargo_net", 112, 0, -30, 1.1, 0], ["cargo_net", 112, 0, 14, 1.1, 0], ["cargo_net", 154, 0, -30, 1.1, 0], ["cargo_net", 154, 0, 14, 1.1, 0], ["cargo_net", 196, 0, -30, 1.1, 0], ["cargo_net", 196, 0, 14, 1.1, 0], ["fuel_cluster", -96, 0, -26, 1.2, 0], ["fuel_cluster", -96, 0, 16, 1.2, 0], ["fuel_cluster", -134, 0, -26, 1.2, 0], ["fuel_cluster", -134, 0, 16, 1.2, 0], ["fuel_cluster", -172, 0, -26, 1.2, 0], ["fuel_cluster", -172, 0, 16, 1.2, 0]]], [215, 175, 95, [["solar_wings", -88, 0, -50, 1.1, 0], ["solar_wings", -88, 0, 10, 1.1, 0], ["solar_wings", -88, 0, 70, 1.1, 0], ["solar_wings", 88, 0, -50, 1.1, 0], ["solar_wings", 88, 0, 10, 1.1, 0], ["solar_wings", 88, 0, 70, 1.1, 0], ["truss_beam", 0, -26, 10, 1.05, 90]]], [175, 185, 60, [["control_tower", 0, 10, 0, 1.3, 0], ["dish_array", -130, 0, 0, 1.1, 0], ["dish_array", 130, 0, 0, 1.1, 0], ["truss_beam", -75, -58, 0, 1, 0], ["truss_beam", 75, -58, 0, 1, 0]]]], "airless": true, "things": [
		["hab_ring", 0.35, 1, 1.5, 1700]]},
	"swamp": {"name": "Deep swamp", "ground": [Color("1f2b22"), Color("3b3222"), Color("46522a")], "over": [["root_gate", 1.4], ["fallen_giant", 0.9]], "edge": [["moss_post", 11], ["fungus_stake", 9]], "pond": [-19.5, Color("0e1711")], "groves": true, "things": [
		["great_mangrove", 1.6, 0.6, 1.1, 1000], ["sunk_idol", 0.9, 0.9, 1.4, 700], ["swamp_flower", 2, 0.4, 0.8, 300], ["mangrove", 22, 0.7, 1.4, 480],
		["drowned_tree", 26, 0.6, 1.3, 400], ["stilt_hut", 3, 0.8, 1.2, 220], ["lily_pads", 24, 0.7, 1.7, 280], ["fungus_log", 16, 0.8, 1.6, 180],
		["reeds", 60, 0.8, 1.7, 260], ["wisp_lamp", 18, 0.8, 1.4, 130]]},
	"towers": {"name": "Tower city by day", "plain": true, "ground": [Color("8f979f"), Color("c4cacf"), Color("6a727b")], "over": [["tower_portal", 0.8], ["glass_footbridge", 1.6]], "edge": [["light_mast", 14], ["facade_fin", 10]], "things": [
		["slab_tower", 2.4, 0.8, 1.2, 1500], ["antenna_spire", 0.7, 0.9, 1.2, 1900], ["slim_tower", 10, 0.9, 2, 500], ["sky_bridge", 4, 0.8, 1.3, 420],
		["pad_tower", 5, 0.8, 1.4, 400], ["street_deck", 6, 0.9, 1.2, 260], ["big_sign", 16, 0.8, 1.5, 200]]},
	"toxic": {"name": "Acid rain world", "ground": [Color("3e3f33"), Color("5c4a34"), Color("77702e")], "over": [["leaking_bridge", 1.2], ["fallen_stack", 0.6]], "edge": [["rust_post", 10], ["split_pipe", 8]], "wind": ["rust_stacks", "gas_vent"], "groves": true, "airless": true, "things": [
		["outfall_pipe", 0.8, 0.8, 1.2, 900], ["rust_stacks", 2.4, 0.7, 1.2, 700], ["rot_tanks", 7, 0.8, 1.3, 320], ["pipe_bridge", 5, 0.8, 1.3, 260],
		["fallen_gantry", 4, 0.8, 1.2, 260], ["acid_pool", 8, 0.7, 1.5, 300], ["sludge_puddle", 24, 0.7, 1.6, 200], ["petrified_tree", 50, 0.7, 1.5, 380],
		["hazard_drums", 18, 0.8, 1.5, 150], ["gas_vent", 14, 0.8, 1.6, 260]]},
	"volcano": {"name": "Volcano", "ground": [Color("2f2a31"), Color("1f1b22"), Color("4e2320")], "over": [["basalt_gate", 1], ["lava_arch", 0.8]], "edge": [["basalt_post", 10], ["lava_fang", 8]], "face": ["lava_fall"], "groves": true, "things": [
		["crater_cone", 0.8, 0.8, 1, 1800], ["lava_fall", 2.2, 0.8, 1.3, 700], ["basalt_columns", 9, 0.7, 1.5, 320], ["smoke_vent", 8, 0.8, 1.6, 360],
		["lava_pool", 6, 0.7, 1.3, 320], ["lava_river", 5, 0.8, 1.3, 300], ["obsidian_spikes", 30, 0.7, 1.7, 260], ["charred_tree", 40, 0.7, 1.4, 360],
		["ember_boulder", 34, 0.8, 2, 220]]},
	# End of the worlds.
}
## What the air and the lights are like with each kind, going by the first one a track
## names. clear and cloudy: the top of the sky, the horizon, the haze and the sun.
## Bad weather uses cloudy, with its own thickness. low: how high the sun stands and
## where, in degrees. posts and bars: the lights on the walls and over the road.
## thick: how thick the air always is, for worlds where that isn't the player's to
## pick: 0 on a moon, and a lot under water. sky: what hangs in the sky, each as
## [model in sky.glb, degrees across, degrees above the horizon, compass direction].
## stars: how many. fill: light from everywhere, so that ships keep their colors in deep
## shadow. open: what the sky shows just below the horizon and straight down, as places in
## `clear`: the haze (2) where the land runs into it, the sky itself (1, 0) in space.
const LOOKS := {
	"city": {"clear": [Color("2a2460"), Color("ff9355"), Color("d0785c"), Color("ffb873")], "cloudy": [Color("23263c"), Color("70616c"), Color("5a5060"), Color("d8b8a0")], "bright": 1.5, "low": Vector2(-13, 150), "posts": Color(0.1, 0.75, 1.0), "bars": Color(1.0, 0.35, 0.75)},
	"neon": {"clear": [Color("05030f"), Color("3d1258"), Color("2a1040"), Color("b8a0ff")], "cloudy": [Color("07050f"), Color("341050"), Color("241038"), Color("a890ff")], "bright": 0.5, "low": Vector2(-50, 120), "posts": Color(1.0, 0.08, 0.65), "bars": Color(0.05, 1.0, 0.8)},
	"peaks": {"clear": [Color("071a3a"), Color("5fb0c8"), Color("6fa8bc"), Color("cfe6ff")], "cloudy": [Color("0a1c3c"), Color("5a94b0"), Color("5f8ea8"), Color("c0dcff")], "bright": 0.9, "low": Vector2(-32, 200), "posts": Color(0.55, 0.85, 1.0), "bars": Color(0.15, 1.0, 0.45)},
	"forest": {"clear": [Color("2f74b8"), Color("cfe8c0"), Color("a8c8a0"), Color("fff0c8")], "cloudy": [Color("4a6460"), Color("a8b8a0"), Color("8a9c86"), Color("e8f0d8")], "bright": 1.5, "low": Vector2(-42, 60), "posts": Color(1.0, 0.95, 0.55), "bars": Color(0.35, 1.0, 0.25)},
	"canyon": {"clear": [Color("7a3418"), Color("ffb45a"), Color("e08a48"), Color("ffd89a")], "cloudy": [Color("7a3a1c"), Color("f0a050"), Color("d08044"), Color("ffdca0")], "bright": 2.0, "low": Vector2(-24, 130), "posts": Color(1.0, 0.32, 0.04), "bars": Color(1.0, 0.8, 0.12)},
	"refinery": {"clear": [Color("2c2430"), Color("d8662a"), Color("9a5030"), Color("ffb080")], "cloudy": [Color("2c2628"), Color("8a5a40"), Color("6e4a38"), Color("e8b090")], "bright": 1.2, "low": Vector2(-18, 100), "posts": Color(1.0, 0.7, 0.05), "bars": Color(1.0, 0.12, 0.05)},
	"ruins": {"clear": [Color("1a3a44"), Color("d8c878"), Color("8a9a70"), Color("ffe8a8")], "cloudy": [Color("0c1a18"), Color("4f6a50"), Color("38503c"), Color("b8d8a0")], "bright": 1.1, "low": Vector2(-26, 40), "posts": Color(0.95, 1.0, 0.35), "bars": Color(1.0, 0.55, 0.1)},
	"sea": {"clear": [Color("0c3a78"), Color("9ad0e0"), Color("78a8bc"), Color("fff4e0")], "cloudy": [Color("04080f"), Color("1c3a48"), Color("14303c"), Color("90b8d0")], "bright": 1.4, "low": Vector2(-40, 170), "posts": Color(0.12, 0.3, 1.0), "bars": Color(0.85, 0.95, 1.0)},
	"crystal": {"clear": [Color("120828"), Color("8a4ab8"), Color("5a3888"), Color("e0b8ff")], "cloudy": [Color("0e0820"), Color("4a2c70"), Color("342050"), Color("c0a0f0")], "bright": 0.9, "low": Vector2(-30, 220), "posts": Color(0.65, 0.2, 1.0), "bars": Color(0.2, 1.0, 0.7)},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"clouds": {"clear": [Color("2a78dc"), Color("ffe0c4"), Color("f6dccb"), Color("fff0cc")], "cloudy": [Color("6c84ac"), Color("d9c9c6"), Color("cdc2c4"), Color("f2e4da")], "bright": 1.6, "low": Vector2(-24, 60), "posts": Color(0.25, 0.7, 1), "bars": Color(1, 0.45, 0.12), "open": [2, 2], "sky": [["gas_giant", 34, 24, -30]]},
	"dunes": {"clear": [Color("2f8296"), Color("f7e6b4"), Color("ecd3a0"), Color("fff3d2")], "cloudy": [Color("8a6a42"), Color("d6b27c"), Color("c8a670"), Color("ffe8c0")], "bright": 1.9, "low": Vector2(-36, 75), "posts": Color(0.1, 0.95, 0.85), "bars": Color(1, 0.72, 0.25), "open": [2, 2], "sky": [["gas_giant", 26, 20, -20], ["small_moon", 9, 34, 15]]},
	"glow": {"clear": [Color("040414"), Color("1c1a58"), Color("121038"), Color("8ea0ff")], "cloudy": [Color("03030c"), Color("110f38"), Color("0b0a26"), Color("6c7ac4")], "bright": 0.45, "low": Vector2(-35, 200), "posts": Color(0.7, 1, 0.2), "bars": Color(1, 0.25, 0.85), "fill": Color("7080c8"), "stars": 600, "sky": [["grey_moon", 14, 32, 110], ["small_moon", 9, 24, 80]]},
	"gorge": {"clear": [Color("2f4a9e"), Color("c9b3dc"), Color("9a93bc"), Color("ffe6d8")], "cloudy": [Color("3a4058"), Color("858aa6"), Color("6d728c"), Color("c4c8dc")], "bright": 1.3, "low": Vector2(-56, 35), "posts": Color(0.1, 0.95, 0.78), "bars": Color(1, 0.3, 0.5), "open": [2, 2]},
	"icemoon": {"clear": [Color("04102e"), Color("1e6f86"), Color("3a7f96"), Color("cfe9ff")], "cloudy": [Color("3a4c60"), Color("a9bccb"), Color("a4b8c8"), Color("dfeaf4")], "bright": 0.9, "low": Vector2(-20, 205), "posts": Color(0.25, 1, 0.9), "bars": Color(1, 0.55, 0.15), "fill": Color("80a8c8"), "stars": 450, "sky": [["gas_giant", 34, 24, 95]]},
	"moon": {"clear": [Color("000000"), Color("0b0b0b"), Color("0e0e0e"), Color("ffffff")], "cloudy": [Color("000000"), Color("070707"), Color("0a0a0a"), Color("d8d8d8")], "bright": 2.2, "low": Vector2(-24, 130), "posts": Color(1, 0.62, 0.15), "bars": Color(0.3, 0.9, 1), "thick": 0, "fill": Color("8a8a8a"), "open": [1, 0], "stars": 1100, "sky": [["grey_moon", 14, 30, -75]]},
	"reef": {"clear": [Color("3cb8bc"), Color("0f6070"), Color("0d5566"), Color("d2fff0")], "cloudy": [Color("1c6a78"), Color("0a3e4e"), Color("093542"), Color("90d2cc")], "bright": 1.2, "low": Vector2(-72, 160), "posts": Color(1, 0.3, 0.55), "bars": Color(0.35, 1, 0.9), "thick": 0.0014, "fill": Color("8fb0b0"), "open": [2, 2]},
	"station": {"clear": [Color("01020a"), Color("0b1a3a"), Color("050814"), Color("fff4e0")], "cloudy": [Color("010106"), Color("08122a"), Color("03050d"), Color("c8d8ff")], "bright": 2, "low": Vector2(-28, 140), "posts": Color(0.2, 0.9, 1), "bars": Color(1, 0.7, 0.15), "thick": 0, "fill": Color("7a86a8"), "open": [1, 0], "stars": 1300, "sky": [["scorched_planet", 75, -24, 165, 0.25], ["galaxy", 34, 40, -70, 0.5]]},
	"swamp": {"clear": [Color("18241c"), Color("56684a"), Color("42523c"), Color("dcdca8")], "cloudy": [Color("0b110d"), Color("2a382b"), Color("222e24"), Color("96a27e")], "bright": 0.75, "low": Vector2(-26, 40), "posts": Color(1, 0.6, 0.15), "bars": Color(0.75, 1, 0.3), "thick": 0.0018, "fill": Color("5a6a58"), "open": [2, 2]},
	"towers": {"clear": [Color("1f6fd0"), Color("a9d4f5"), Color("cfe3f2"), Color("fff6e0")], "cloudy": [Color("6f7f90"), Color("b4c0ca"), Color("aab6c0"), Color("e6ebf0")], "bright": 1.35, "low": Vector2(-58, 150), "posts": Color(1, 0.48, 0.1), "bars": Color(0.85, 0.95, 1), "fill": Color("7a8aa0"), "open": [2, 2]},
	"toxic": {"clear": [Color("1e2610"), Color("b0b03a"), Color("787c38"), Color("eef2a0")], "cloudy": [Color("14180c"), Color("6a6a28"), Color("505224"), Color("bcc680")], "bright": 1, "low": Vector2(-28, 215), "posts": Color(0.5, 1, 0.1), "bars": Color(1, 0.6, 0), "fill": Color("70744a"), "open": [2, 2], "sky": [["red_sun", 12, 28, -35]]},
	"volcano": {"clear": [Color("14080d"), Color("a8301c"), Color("5a1f1a"), Color("ffb486")], "cloudy": [Color("0f0b0e"), Color("5a2a26"), Color("3a2224"), Color("d8a090")], "bright": 1.3, "low": Vector2(-24, 205), "posts": Color(1, 0.16, 0.02), "bars": Color(1, 0.62, 0.08), "fill": Color("8a5a50"), "sky": [["red_sun", 18, 24, -25]]},
	# End of the worlds.
}
## What the wind moves.
const SWAYING := ["giant_tree", "round_tree", "tall_tree", "cone_tree", "kenney_oak", "kenney_pine", "pine_tall", "pine_mid", "pine_wide", "dead_tree", "glow_plants"]
## The same, for the worlds. Written by art/scenery/worlds/put_in_game.py.
const WORLD_SWAYING: Array[String] = ["charred_tree", "drowned_tree", "giant_fern", "kelp", "kelp_mast", "reeds", "thorn_bush"]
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

var material := ShaderMaterial.new()
## The same paint for what the wind moves.
var swaying := ShaderMaterial.new()
## The sky highways over this track, see Life.
var highways: Array[Dictionary] = []
## Where the stands are: frames beside the road, with X pointing away from it.
var stands: Array[Transform3D] = []
## Where every model ended up, by name: {spots, top}. top is how tall one is.
var placed := {}
var bounds: Rect2:
	get:
		return _bounds
var layout: TrackLayout
var kinds: Array = []

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Points along the road, and which kind each belongs to.
var _line := PackedVector3Array()
var _turns := PackedInt32Array()
var _bounds := Rect2()
var _xs := PackedFloat32Array()
var _zs := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _shares: Array[PackedFloat32Array] = []
var _first := Vector2i.ZERO
var _has_sea := false
var _placed := PackedVector3Array()
## The big things that were there first, which the city's blocks keep clear of too.
var _reserved: Array[Vector3] = []
## Where locals stand beside the road, as (s, side). Nothing else goes there.
var homes: Array[Dictionary] = []
var camps: Array[Vector2] = []
var creatures: Creatures
## Which of the stands are closed in with glass, as nobody can breathe out there.
var sealed: Array[bool] = []
## Points along the sky highways.
var _lanes := PackedVector3Array()
## Everything that can be hit, by model: {faces, spots, reach}. A spot leaves the
## list once it is solid.
var _solids: Array[Dictionary] = []


## The kinds a track asks for that exist. A city if it asks for none.
static func kinds_of(wanted: Array) -> Array:
	var known := wanted.filter(func(id): return KINDS.has(id))
	return known if not known.is_empty() else ["city"]


## The look of a track with these kinds. See LOOKS.
static func look_of(wanted: Array) -> Dictionary:
	return LOOKS[kinds_of(wanted)[0]]


func build(new_layout: TrackLayout) -> void:
	layout = new_layout
	kinds = kinds_of(layout.scenery)
	material.shader = SHADER
	swaying.shader = SHADER
	swaying.set_shader_parameter("sway", 1.0)
	_has_sea = kinds.any(func(id): return KINDS[id].has("sea"))
	_rng.seed = 7
	_noise.seed = 7
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0
	_trace_road()
	var highest := 0.0
	for p in _line:
		highest = maxf(highest, p.y)
	highways = Life.highways(kinds, _bounds, highest)
	for road in highways:
		for i in 128:
			_lanes.append(Vector3(road.middle.x + cos(TAU * i / 128.0) * road.wide.x, road.up, road.middle.y + sin(TAU * i / 128.0) * road.wide.y))
	_find_stands()
	_find_homes()
	if kinds.all(func(id): return id in ["city", "neon"] or KINDS[id].has("plain")):
		_add_plain()
	elif not kinds.all(func(id): return KINDS[id].has("floats")):
		_add_land()
	_add_sky()
	camps = Creatures.camps_of(self)
	_add_roadside()
	if "city" in kinds:
		_add_city()
	for id: String in kinds:
		if KINDS[id].has("row"):
			_add_rows(id)
	creatures = Creatures.new()
	add_child(creatures)
	creatures.build(self)
	for id: String in kinds:
		if KINDS[id].has("groups"):
			_add_groups(id)
	for id: String in kinds:
		if KINDS[id].has("things"):
			_add_things(id)
	var life := Life.new()
	add_child(life)
	life.build(self)


func _trace_road() -> void:
	var count := int(layout.length / 30.0)
	# Two turns each, so a lap isn't just one half and then the other.
	var turns := kinds.size() * 2 if kinds.size() > 1 else 1
	_bounds = Rect2(Vector2.ZERO, Vector2.ZERO)
	for i in count:
		var p := layout.point(i * 30.0, 0, 0)
		# The ground has to clear the lower edge, which leaning roads push down.
		p.y = minf(layout.point(i * 30.0, -ROAD_EDGE, 0).y, layout.point(i * 30.0, ROAD_EDGE, 0).y)
		if layout.gap_at(i * 30.0) != Vector2.ZERO:
			p.y -= CHASM
		_line.append(p)
		_turns.append(int(float(i) / count * turns) % kinds.size())
		_bounds = _bounds.expand(Vector2(p.x, p.z))
	for road: TrackLayout in layout.roads().slice(1):
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0, 0)
			p.y = minf(road.point(i * 30.0, -ROAD_EDGE, 0).y, road.point(i * 30.0, ROAD_EDGE, 0).y)
			if road.gap_at(i * 30.0) != Vector2.ZERO:
				p.y -= CHASM
			_line.append(p)
			_turns.append(int(lerpf(road.from_s, road.to_s, i * 30.0 / road.length) / layout.length * turns) % kinds.size())
			_bounds = _bounds.expand(Vector2(p.x, p.z))


## How far a spot is from the road, the highest the ground may be there, and how
## much of each kind it has.
func _look(x: float, z: float) -> Dictionary:
	var nearest := INF
	var ceiling := INF
	var share := PackedFloat32Array()
	share.resize(kinds.size())
	var total := 0.0
	for i in _line.size():
		var p := _line[i]
		var dx := p.x - x
		var dz := p.z - z
		var square := dx * dx + dz * dz
		nearest = minf(nearest, square)
		var pull := 1.0 / ((square + 900.0) * (square + 900.0))
		share[_turns[i]] += pull
		total += pull
		if square < 160000.0:
			ceiling = minf(ceiling, p.y - BELOW_ROAD + maxf(0.0, sqrt(square) - BESIDE_ROAD) * RISE)
	for i in share.size():
		share[i] /= total
	return {"away": sqrt(nearest), "ceiling": ceiling, "share": share}


func _bumps(x: float, z: float, size: float) -> float:
	return clampf(_noise.get_noise_2d(x / size, z / size) * 1.6, -1.0, 1.0)


## How high each kind of land is, before making room for the road, all of it still
## without BIGGER.
func _height_of(id: String, x: float, z: float, away: float) -> float:
	match id:
		"city", "neon":
			return CITY_GROUND / BIGGER
		"peaks":
			var ridge := 1.0 - absf(_bumps(x, z, 420.0))
			return -26.0 + ridge * ridge * (50.0 + 330.0 * smoothstep(120.0, 1100.0, away)) + _bumps(z, x, 130.0) * 10.0
		"forest":
			return -18.0 + _bumps(x, z, 260.0) * 20.0 + 110.0 * smoothstep(150.0, 1300.0, away) * (0.6 + 0.4 * _bumps(z, x, 500.0))
		"canyon":
			var t := (_bumps(x, z, 330.0) * 0.5 + 0.35 + 0.6 * smoothstep(50.0, 420.0, away)) * 3.0
			return -34.0 + 42.0 * (floorf(t) + smoothstep(0.7, 1.0, t - floorf(t)))
		"refinery":
			return -30.0 + _bumps(x, z, 200.0) * 2.0 + 50.0 * smoothstep(500.0, 1500.0, away) * (0.5 + 0.5 * _bumps(z, x, 400.0))
		"ruins":
			return -20.0 + _bumps(x, z, 280.0) * 15.0 + 80.0 * smoothstep(200.0, 1400.0, away) * (0.6 + 0.4 * _bumps(z, x, 450.0))
		"sea":
			return SEA / BIGGER - 24.0 + _bumps(x, z, 240.0) * 34.0 * (1.0 - smoothstep(300.0, 900.0, away))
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
	var steps := ceili((to - from) / CELL)
	for i in steps + 1:
		middle.append(from + i * CELL)
	var before := PackedFloat32Array()
	var step := CELL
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
	var area := _bounds.grow(MARGIN)
	_xs = _axis(area.position.x, area.end.x)
	_zs = _axis(area.position.y, area.end.y)
	var wide := _xs.size()
	var waves := PackedFloat32Array()
	var ponds := PackedByteArray()
	for z in _zs:
		for x in _xs:
			var here := _look(x, z)
			var height := _land_height(here, x, z)
			var sea := 0.0
			var pond := -INF
			for i in kinds.size():
				if KINDS[kinds[i]].has("sea"):
					sea = here.share[i]
				if KINDS[kinds[i]].has("pond") and here.share[i] > 0.5 and KINDS[kinds[i]].pond[0] * BIGGER < here.ceiling:
					pond = KINDS[kinds[i]].pond[0] * BIGGER
			for home in homes:
				var near: float = Vector2(home.at.x, home.at.z).distance_to(Vector2(x, z))
				height = lerpf(home.at.y, height, smoothstep(CELL * 0.75, 110.0, near))
			ponds.append(1 if height < pond else 0)
			height = maxf(height, pond)
			var drowned := height < SEA and sea > 0.08
			waves.append(clampf((SEA - height) / 8.0, 0.0, 1.0) if drowned else 0.0)
			_heights.append(SEA if drowned else height)
			_shares.append(here.share)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for row in _zs.size() - 1:
		for column in wide - 1:
			var a := row * wide + column
			for corners: Array in [[a, a + 1, a + wide], [a + 1, a + wide + 1, a + wide]]:
				var p: Array[Vector3] = []
				for i: int in corners:
					p.append(Vector3(_xs[i % wide], _heights[i], _zs[i / wide]))
				var normal := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
				var middle := (p[0] + p[1] + p[2]) / 3.0
				var water: bool = corners.all(func(i): return _heights[i] <= SEA + 0.01) and corners.any(func(i): return waves[i] > 0.0)
				var color := Color("14506e").lerp(Color("1f6f86"), _bumps(middle.x, middle.z, 90.0) * 0.5 + 0.5)
				if corners.all(func(i: int) -> bool: return ponds[i] == 1):
					for i in kinds.size():
						if KINDS[kinds[i]].has("pond") and _shares[a][i] > 0.5:
							color = (KINDS[kinds[i]].pond[1] as Color).lightened(0.06 * (_bumps(middle.x, middle.z, 90.0) + 1.0))
					water = true
				elif not water:
					var patch := _bumps(middle.z, middle.x, 150.0) * 0.5 + 0.5
					color = Color(0, 0, 0)
					for i in kinds.size():
						color += _color_of(kinds[i], middle.y, normal.y, patch) * _shares[a][i]
				color = color.srgb_to_linear()
				color.a = 1.0
				for i in 3:
					verts.append(p[i])
					normals.append(normal)
					colors.append(color)
					uvs.append(Vector2(0.75 if water else 1.0, waves[corners[i]] if ponds[corners[i]] == 0 else 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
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
			var stand := frame * Transform3D(Basis(Vector3.UP, turn), Vector3((ROAD_EDGE + 6.0) * cos(turn), 0.0, 0.0))
			var middle := stand * Vector3(14.0, 0.0, 0.0)
			# Another road may come by here.
			if _look(middle.x, middle.z).away > ROAD_EDGE + 12.0:
				stands.append(stand)
				sealed.append(KINDS[_kind_at(s)].get("airless", false))
				_placed.append(Vector3(middle.x, middle.z, 52.0))
				_reserved.append(_placed[-1])


## How high something may be here: under the sky highways there is a limit.
func _headroom(x: float, z: float, around: float) -> float:
	var room := INF
	for lane in _lanes:
		var reach := around + 55.0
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


## Whether a spot is this far from every road, with nothing standing there.
func is_free(at: Vector3, room: float) -> bool:
	return _look(at.x, at.z).away >= room and not _taken(Vector2(at.x, at.z), 12.0) and _headroom(at.x, at.z, 15.0) == INF


## Open water with this much room round it, or INF.
func open_water(rng: RandomNumberGenerator, near: float, far: float, room: float) -> Vector3:
	for attempt in 120:
		var at := beside_road(rng, near, far, "sea")
		if at == Vector3.INF or _taken(Vector2(at.x, at.z), room):
			continue
		var wet := func(turn: float) -> bool: return ground_at(at.x + cos(turn) * room, at.z + sin(turn) * room) <= SEA + 0.5
		if ground_at(at.x, at.z) <= SEA + 0.5 and range(8).all(func(i: int) -> bool: return wet.call(i * TAU / 8.0)) and _look(at.x, at.z).away > KEEP_OUT + room:
			_placed.append(Vector3(at.x, at.z, room))
			return Vector3(at.x, SEA, at.z)
	return Vector3.INF


## Room for something big that is seen from the start, or from `s`: as near the road as it
## fits. Taken from then on. With an id, only in that kind.
func landmark_spot(reach: float, id := "", s := -1.0) -> Vector3:
	var best := INF
	var found := Vector3.INF
	var seen := layout.point(minf(layout.length * 0.5, 900.0) if s < 0.0 else s, 0.0, 0.0)
	var area := _bounds.grow(reach + KEEP_OUT + 200.0)
	for x in range(int(area.position.x), int(area.end.x), 80):
		for z in range(int(area.position.y), int(area.end.y), 80):
			var here := _look(x, z)
			if here.away < reach + KEEP_OUT + 10.0 or _headroom(x, z, reach) != INF or _taken(Vector2(x, z), reach) or id != "" and here.share[kinds.find(id)] < 0.6:
				continue
			var cost: float = here.away + 0.2 * Vector2(x - seen.x, z - seen.z).length()
			if cost < best:
				best = cost
				found = Vector3(x, 0.0, z)
	if found != Vector3.INF:
		_placed.append(Vector3(found.x, found.z, reach))
		_reserved.append(_placed[-1])
	return found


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
				if _has_sea and height < SEA + 2.0:
					continue
				var level := func(turn: int) -> bool:
					var by := spot + Vector2.from_angle(turn * TAU / 4.0) * 60.0
					return absf(_land_height(_look(by.x, by.y), by.x, by.y) - height) < 16.0
				if homes.any(func(home: Dictionary) -> bool: return Vector2(home.at.x, home.at.z).distance_to(spot) < 260.0) or not range(4).all(level):
					continue
				var road := _nearest_road(spot.x, spot.y)
				# Every other one has only something to eat, where that is enough.
				homes.append({"id": id, "at": Vector3(spot.x, height, spot.y), "to_road": atan2(road.z - spot.y, road.x - spot.x), "dry": has.get("dry", false) and i % 2 == 1})
				_placed.append(Vector3(spot.x, spot.y, 48.0))
				_reserved.append(_placed[-1])
				break


## How high the land is here, all kinds together.
func _land_height(here: Dictionary, x: float, z: float) -> float:
	var height := 0.0
	for i in kinds.size():
		height += here.share[i] * _height_of(kinds[i], x / BIGGER, z / BIGGER, here.away / BIGGER) * BIGGER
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
	var models := models_in([home.id])
	for plant: Array in has.get("plants", []):
		var spots: Array[Transform3D] = []
		for i: int in plant[1]:
			# On the far side, where they hide nobody.
			var a: float = home.to_road + PI + (((i + 0.5) / plant[1]) * 2.0 - 1.0) * 1.9 + rng.randf_range(-0.15, 0.15)
			var at: Vector3 = home.at + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(plant[2], plant[3])
			at.y = ground_at(at.x, at.z) - 0.1
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * plant[4] * rng.randf_range(0.85, 1.15)), at))
		var model: Mesh = models[plant[0]]
		scatter(self, model, spots, swaying if plant[0] in WORLD_SWAYING else material)
		_solids.append({faces = model.get_faces(), spots = spots, reach = model.get_aabb().size.length() * 0.5})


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
	_solids.append({faces = mesh.get_faces(), spots = spots, reach = 18.0})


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
	if _heights.is_empty():
		return CITY_GROUND
	var column := clampi(int((x - _xs[_first.x]) / CELL) + _first.x, 0, _xs.size() - 2)
	var row := clampi(int((z - _zs[_first.y]) / CELL) + _first.y, 0, _zs.size() - 2)
	var u := clampf((x - _xs[column]) / CELL, 0.0, 1.0)
	var v := clampf((z - _zs[row]) / CELL, 0.0, 1.0)
	var a := row * _xs.size() + column
	var b := a + _xs.size()
	if u + v < 1.0:
		return _heights[a] + (_heights[a + 1] - _heights[a]) * u + (_heights[b] - _heights[a]) * v
	return _heights[b + 1] + (_heights[b] - _heights[b + 1]) * (1.0 - u) + (_heights[a + 1] - _heights[b + 1]) * (1.0 - v)


## What hangs in the sky of this track: see LOOKS.
func _add_sky() -> void:
	var look := look_of(layout.scenery)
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
			var found := models_in([KINDS[id].get("beside", id)])
			for key: String in found:
				models[id + "/" + key] = found[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots := {}
	var sizes := {}
	# The stretches of road that something spans already.
	var spanned: Array[Vector2] = []
	for what: String in ["over", "edge"]:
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
				s += step
				continue
			# A little further on, if there is no room right here.
			for attempt in 8:
				var at := s + attempt * step * 0.08
				if at < layout.length - OPEN_START.y and _has_room(at, 0, size, deep):
					spots[next].append(_across_road(at))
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
		if here.is_empty():
			continue
		var mesh := _with_longer_legs(models[key], here)
		scatter(self, mesh, here, material)
		placed[key] = {"spots": here.duplicate(), "top": sizes[key].end.y}
		var reach := 0.0
		for corner in 8:
			var at: Vector3 = sizes[key].get_endpoint(corner)
			reach = maxf(reach, Vector2(at.x, at.z).length())
		_solids.append({faces = mesh.get_faces(), spots = here, reach = reach})


## Models side by side along both sides of the road, such as the walls of a gorge.
func _add_rows(id: String) -> void:
	var row: Array = KINDS[id].row
	var models := models_in([id])
	var spots := {}
	var owed := {}
	var total := 0.0
	for thing: Array in row[0]:
		spots[thing[0]] = [] as Array[Transform3D]
		total += thing[1]
	for thing: Array in row[0]:
		owed[thing[0]] = thing[1] / total
	var mine := kinds.find(id)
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
			var at := Vector2(frame.origin.x, frame.origin.z) + out * float(row[1])
			var along := Vector2(-out.y, out.x)
			if last != Vector2.INF and at.distance_to(last) < ROW_NEAR or _look(at.x, at.y).share[mine] < 0.5:
				continue
			# The one that is most overdue, or the next one that fits here.
			var order: Array = row[0].map(func(thing: Array) -> String: return thing[0])
			order.sort_custom(func(a: String, b: String) -> bool: return owed[a] > owed[b])
			var next := ""
			var half := 0.0
			for key: String in order:
				var size: AABB = (models[key] as Mesh).get_aabb()
				half = size.size.x * 0.5 * BIGGER
				if last != Vector2.INF and at.distance_to(last) < half * 1.88:
					continue
				var clear := ROAD_EDGE + 6.0 + size.end.z * BIGGER
				var fits := func(part: float) -> bool:
					var spot := at + along * half * part
					return _look(spot.x, spot.y).away > clear and _headroom(spot.x, spot.y, half * 0.3) == INF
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
			spots[next].append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)).scaled(Vector3.ONE * BIGGER), Vector3(at.x, ground, at.y)))
			for part: float in [-0.7, 0.0, 0.7]:
				var spot := at + along * half * part
				_placed.append(Vector3(spot.x, spot.y, half * 0.4))
	for key: String in spots:
		var here: Array[Transform3D] = spots[key]
		if here.is_empty():
			continue
		scatter(self, models[key], here, material)
		placed[key] = {"spots": here.duplicate(), "top": (models[key] as Mesh).get_aabb().end.y}
		_solids.append({faces = (models[key] as Mesh).get_faces(), spots = here, reach = (models[key] as Mesh).get_aabb().size.x * 0.6})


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
	var out := ROAD_EDGE + BEHIND_WALL + absf(layout.frame_at(s).basis.x.y) * 5.0
	spot.origin = layout.point(s, side * out, 0.0)
	return spot if side > 0 else spot * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


## Whether a model fits at a spot of the road: over it (side 0), or beside it.
func _has_room(s: float, side: int, size: AABB, deep: float) -> bool:
	var frame := layout.frame_at(s)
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
	if camps.any(func(camp: Vector2) -> bool: return (side == 0 or side == int(camp.y)) and absf(camp.x - s) < deep + 24.0):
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
		for i in _line.size():
			if i < lap_points:
				var apart := absf(i * 30.0 - s)
				if minf(apart, layout.length - apart) < 150.0:
					continue
			var p := _line[i]
			if absf(p.x - part.x) < room and absf(p.z - part.z) < room:
				return false
	return true


## The same model with feet that reach the ground at every one of these spots.
func _with_longer_legs(mesh: Mesh, spots: Array[Transform3D]) -> Mesh:
	var deepest := 0.0
	for spot in spots:
		if not KINDS[kinds[0]].has("floats"):
			deepest = maxf(deepest, spot.origin.y - ground_at(spot.origin.x, spot.origin.z))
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
	return longer


## The models in some files of assets/scenery, by name.
static func models_in(files: Array) -> Dictionary:
	var models := {}
	for file: String in files:
		var scene: Node = (load("res://assets/scenery/%s.glb" % file) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			models[String(node.name)] = node.mesh
		scene.free()
	return models


## Open space between two groups on the same side of the road.
const GROUP_GAP := 260.0


func _add_groups(id: String) -> void:
	var groups: Array = KINDS[id].groups
	var models := models_in([id])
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
		var faces := mesh.get_faces()
		var reach := 0.0
		for point in faces:
			reach = maxf(reach, Vector2(point.x, point.z).length())
		scatter(self, mesh, spots[key], material)
		placed[id + "/" + key] = {"spots": spots[key].duplicate(), "top": mesh.get_aabb().end.y}
		_solids.append({faces = faces, spots = spots[key], reach = reach})


## Tall things grow the further they stand from the road, so that the world feels big and
## what is close still fits. Measured from the road's edge in m.
const TALL := 45.0
const GROWS := Vector2(120.0, 700.0)
const GIANT := 2.3
const GIANT_TOWER := 2.0
## How wide a grove and the open land beside it are together, roughly.
const GROVE := 330.0


static func _growth(away: float, most: float) -> float:
	return lerpf(1.0, most, smoothstep(GROWS.x, GROWS.y, away))


func _add_things(id: String) -> void:
	var models := models_in([id] + BORROWED.get(id, []))
	var mine := kinds.find(id)
	var at_sea: bool = KINDS[id].has("sea")
	var floats: bool = KINDS[id].has("floats")
	var streets: bool = id == "neon" or KINDS[id].has("plain")
	var groves: bool = KINDS[id].has("groves")
	for thing: Array in KINDS[id].things:
		var mesh: Mesh = models[thing[0]]
		var reach := 0.0
		var top := 0.0
		var faces := mesh.get_faces()
		for point in faces:
			reach = maxf(reach, Vector2(point.x, point.z).length())
			top = maxf(top, point.y)
		# Every other kind of thing keeps to the other groves, so that few kinds mix.
		var family := 1.0 if KINDS[id].things.find(thing) % 2 == 0 else -1.0
		var spots: Array[Transform3D] = []
		if Life.LANDMARKS.get(id, [""])[0] == thing[0]:
			var size: float = Life.LANDMARKS[id][1] * BIGGER
			var at := landmark_spot(reach * size, id)
			if at != Vector3.INF:
				at.y = _road_height(at.x, at.z) - 60.0 if floats else ground_at(at.x, at.z)
				spots.append(Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * size), at))
		for i in roundi(thing[1] * layout.length / 1000.0):
			var size := _rng.randf_range(thing[2], thing[3]) * BIGGER
			var around := reach * size
			# A few tries each, as the first spot may be taken or on the road.
			for attempt in 40 if groves else 5:
				var from := _line[_rng.randi() % _line.size()]
				var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(KEEP_OUT + around, maxf(thing[4] * BIGGER, KEEP_OUT + around * 1.6))
				var at := Vector2(from.x + off.x, from.z + off.y)
				if streets:
					at = _on_lot(at, around)
				if groves and _bumps(at.x, at.y, GROVE) * family < 0.08:
					continue
				var here := _look(at.x, at.y)
				# How much wider and how much taller.
				var grown := Vector2.ONE
				if top * size > TALL and not floats:
					grown = Vector2(1.0, _growth(here.away, GIANT_TOWER)) if streets else Vector2.ONE * _growth(here.away, GIANT)
				var wide := around * grown.x
				if here.away < KEEP_OUT + wide or here.share[mine] < _rng.randf_range(0.3, 0.7) or _taken(at, wide):
					continue
				if floats:
					# Anywhere beside the road, above it or below.
					var up := _road_height(at.x, at.y) + _rng.randf_range(-1.0, 0.7) * minf(off.length() * 0.55, 420.0)
					spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, up, at.y)))
					_placed.append(Vector3(at.x, at.y, around))
					break
				var ground := ground_at(at.x, at.y)
				if ground + top * size * grown.y > _headroom(at.x, at.y, wide):
					continue
				if at_sea != (_has_sea and ground <= SEA + 0.5):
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
				spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(grown.x, grown.y, grown.x) * size), Vector3(at.x, ground, at.y)))
				_placed.append(Vector3(at.x, at.y, wide))
				break
		if not spots.is_empty():
			scatter(self, mesh, spots, swaying if thing[0] in SWAYING or thing[0] in WORLD_SWAYING else material)
			# A copy, as spots leave the list below once they are solid.
			placed[thing[0]] = {"spots": spots.duplicate(), "top": top}
			_solids.append({faces = faces, spots = spots, reach = reach})


## The place on the road that is nearest to a spot, and how high that is.
func _nearest_road(x: float, z: float) -> Vector3:
	var nearest := INF
	var found := Vector3.ZERO
	for p in _line:
		var square := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
		if square < nearest:
			nearest = square
			found = p
	return found


func _road_height(x: float, z: float) -> float:
	return _nearest_road(x, z).y


## The race never touches the scenery until a ship comes off the track, so only what
## is near one becomes solid, and only then.
func make_solid(place: Vector3, speed: Vector3) -> void:
	var from := Vector2(place.x, place.z)
	var to := from + Vector2(speed.x, speed.z) * SOLID_TIME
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


func _taken(at: Vector2, around: float) -> bool:
	for other in _placed:
		var room := (other.z + around) * 0.75
		if absf(other.x - at.x) < room and absf(other.y - at.y) < room:
			return true
	return false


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
	for i in 1100:
		var at := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var size := Vector3(rng.randf_range(30, 70), rng.randf_range(60, 260), rng.randf_range(30, 70)) * BIGGER
		at = _on_lot(at, 0.0)
		if at in built:
			continue
		built[at] = true
		var here := _look(at.x, at.y)
		size.y *= _growth(here.away, GIANT_TOWER)
		if here.away < ROAD_EDGE + 50.0 * BIGGER:
			size.y = rng.randf_range(20, 75) * BIGGER
		var room := _headroom(at.x, at.y, maxf(size.x, size.z) * 0.5) - CITY_GROUND
		size.y = minf(size.y, room)
		var in_the_way := _reserved.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < other.z + 40.0)
		if here.share[mine] > 0.5 and not in_the_way:
			spots.append(Transform3D(Basis.from_scale(size), Vector3(at.x, size.y * 0.5 + CITY_GROUND, at.y)))
			_placed.append(Vector3(at.x, at.y, maxf(size.x, size.z) * 0.5))
	scatter(self, box, spots)
	_solids.append({faces = _faces_of(box), spots = spots, reach = 0.71})


func _add_plain() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(12000, 12000)
	var paint := ShaderMaterial.new()
	paint.shader = STREETS
	paint.set_shader_parameter("grid", BLOCK)
	paint.set_shader_parameter("street_width", STREET)
	var ground: Array = KINDS[kinds[0]].get("ground", [Color("1b1e33"), Color("0c0d18"), Color("23263f")])
	paint.set_shader_parameter("block", ground[0])
	paint.set_shader_parameter("street", (ground[2] as Color).darkened(0.35))
	paint.set_shader_parameter("paved", ground[2])
	paint.set_shader_parameter("night", 0.0 if KINDS[kinds[0]].has("ground") else 1.0)
	plane.material = paint
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(_bounds.get_center().x, CITY_GROUND, _bounds.get_center().y)
	add_child(node)


## Many copies of one mesh, drawn in one go.
static func scatter(parent: Node3D, mesh: Mesh, spots: Array[Transform3D], paint: Material = null) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = paint
	parent.add_child(node)
