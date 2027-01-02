class_name Weather
extends Node3D
## A track's weather: sky, haze, what falls, the state of the road, and sound.
## Looks and sound only. It doesn't change how the ship drives. It can turn into
## another kind on a later lap, by fading. Pieces of the track can have weather of
## their own, which only hangs over them: see ZONES. What that costs a ship is taken
## by the ship itself.

## fall: how many flakes, how they move (m/s), how wide they are, how long a
## streak (seconds of movement) and their colour. haze is how thick the air is, and sun
## how bright it still is. The colors come from the scenery. A kind may have more of its own:
## - sky: its colors instead, [top, horizon, haze, sun], and curve: how far up the light of the
##   horizon reaches. under: the sky right below the horizon and straight down, where no land hides it.
##   bank: the same four for a fog bank on the road under it, if not those of its sky.
## - water: the two colors of the sea, deep and where it is shallow.
## - wet, snow, heat: what the road is like. shimmer: how much the hot air wavers, if not as much as heat.
## - sun_shows: the sun is out, with gleam: how much of its spot is left on the road, and disc: how
##   wide the light round it is (degrees).
## - over: what it changes in Scenery.LOOKS, such as low (where the sun stands), stars, sky (what
##   hangs there), fill and by_sky, or shade: how dark the shadows are, 0 to 1. That counts for the
##   whole race, by the weather of the first lap.
## - far: the script of one big thing on the horizon or in the sky, see FarThing.
## - strikes_at: its lightning is that far thing's alone: which way it strikes, how wide round that
##   (degrees), and how far off (m). The sky overhead hardly flashes then.
## - spindrift: how much snow the wind blows low across the land, 0 to 1, see Spindrift. In `fall`,
##   "gusts": how much less falls between the gusts, 0 to 1, and "nearest": how close to the
##   camera a flake can be, and where it is seen in full (m). "longest": no streak gets longer (m),
##   so that they don't fill the picture at speed.
## - banks: snow piled up against the railings and frost on the light posts, see SnowBanks.
## - snow_on: the one kind of scenery of the lap that has these two, if not all of it.
## - mist: it lies in the valleys, [how far below the road it begins, how thick it is].
## - lit_mist: the mist that the sun lights up with Light in the air on, [how brightly, how thick it is],
##   by the weather of the first lap. Without it: LIT_MIST, where it can be changed for all tracks.
## - into_sky: how far what is far away takes on the color of the sky behind it, and not of the haze, 0 to 1.
## - sunlit: 1 for an open sea with white crests and a path of glints toward the sun, see
##   shaders/sunlit_sea.gdshaderinc.
## - like: the older kind it is to those who race, as some are better in the rain than others.
const KINDS := {
	"clear": {"name": "Clear"},
	"rain": {
		"name": "Rain", "wet": 0.85, "rain_sound": 0.15,
		"haze": 0.0014, "sun": 0.45,
		"fall": {"count": 2600, "speed": Vector3(4, -32, 2), "width": 0.03, "shutter": 0.022, "color": Color(0.75, 0.87, 1.0, 0.42)},
	},
	"storm": {
		"name": "Lightning storm", "wet": 1.0, "rain_sound": 0.2, "wind_sound": 0.09, "lightning": true,
		"haze": 0.002, "sun": 0.35,
		"fall": {"count": 4200, "speed": Vector3(14, -38, 6), "width": 0.03, "shutter": 0.026, "color": Color(0.72, 0.82, 1.0, 0.46)},
	},
	"snow": {
		"name": "Snow", "snow": 1.0,
		"haze": 0.0016, "sun": 0.7,
		"fall": {"count": 3000, "speed": Vector3(3, -5, 2), "width": 0.11, "shutter": 0.007, "color": Color(1, 1, 1, 0.85), "round": 1.0, "flutter": 0.7},
	},
	"fog": {
		"name": "Thick fog", "wet": 0.35,
		"haze": 0.0024, "sun": 0.6,
	},
	"heat": {
		"name": "Extreme heat", "heat": 1.0, "sun_shows": true,
		"haze": 0.0011, "sun": 2.1,
		"fall": {"count": 700, "speed": Vector3(9, 1.5, 4), "width": 0.07, "shutter": 0.006, "color": Color(1.0, 0.5, 0.15, 0.9), "round": 1.0, "flutter": 1.2, "shine": 2.2},
	},
	# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py.
	"ore_dust": {"name": "Ore dust", "haze": 0.0016, "sun": 0.8, "fall": {"count": 1500, "speed": Vector3(0.7, -0.6, 0.4), "width": 0.08, "shutter": 0.004, "color": Color(0.42, 1, 0.82, 0.8), "round": 1, "flutter": 0.7, "shine": 2.2}},
	"golden_pollen": {"name": "Golden pollen", "haze": 0.0011, "sun": 0.95, "fall": {"count": 1700, "speed": Vector3(2.4, -0.5, 1.4), "width": 0.13, "shutter": 0.004, "color": Color(1, 0.82, 0.36, 0.9), "round": 1, "flutter": 1.3, "shine": 2}},
	"leaf_fall": {"name": "Falling leaves", "haze": 0.0016, "sun": 0.8, "fall": {"count": 700, "speed": Vector3(1.4, -1.8, 0.8), "width": 0.28, "shutter": 0.004, "color": Color(1, 0.66, 0.24, 0.9), "round": 0.7, "flutter": 2, "shine": 1.5}},
	"high_wind": {"name": "High wind", "wind_sound": 0.13, "haze": 0.0012, "sun": 0.9, "fall": {"count": 1300, "speed": Vector3(34, -2, 12), "width": 0.05, "shutter": 0.03, "color": Color(1, 0.96, 0.9, 0.4), "round": 0, "flutter": 0.3, "shine": 1.2}},
	"sandstorm": {"name": "Sandstorm", "wind_sound": 0.13, "haze": 0.0038, "sun": 0.65, "fall": {"count": 4200, "speed": Vector3(40, -3, 14), "width": 0.04, "shutter": 0.026, "color": Color(0.95, 0.78, 0.5, 0.5), "round": 0, "flutter": 0.25, "shine": 1}},
	"spores": {"name": "Glowing spores", "haze": 0.0014, "sun": 0.8, "fall": {"count": 1500, "speed": Vector3(0.8, 0.9, 0.5), "width": 0.14, "shutter": 0.004, "color": Color(0.45, 1, 0.95, 0.9), "round": 1, "flutter": 1.4, "shine": 2.6}},
	"falls_mist": {"name": "Falls mist", "wet": 0.5, "haze": 0.002, "sun": 0.7, "fall": {"count": 1600, "speed": Vector3(2, -4, 1.5), "width": 0.06, "shutter": 0.01, "color": Color(0.78, 0.95, 1, 0.5), "round": 1, "flutter": 1, "shine": 1.1}},
	"blizzard": {"name": "Blizzard", "wind_sound": 0.13, "snow": 1, "haze": 0.0034, "sun": 0.55, "fall": {"count": 4600, "speed": Vector3(40, -7, 14), "width": 0.08, "shutter": 0.014, "color": Color(0.95, 0.98, 1, 0.85), "round": 0.5, "flutter": 0.5, "shine": 1}},
	"bubbles": {"name": "Rising bubbles", "haze": 0.0018, "sun": 0.85, "fall": {"count": 1600, "speed": Vector3(1.5, 4, 1), "width": 0.16, "shutter": 0.005, "color": Color(0.78, 1, 0.98, 0.6), "round": 1, "flutter": 1, "shine": 1.3}},
	"ice_dust": {"name": "Ice dust", "snow": 0.6, "haze": 0.0006, "sun": 0.9, "fall": {"count": 1500, "speed": Vector3(0.7, -0.9, 0.4), "width": 0.06, "shutter": 0.004, "color": Color(0.86, 0.96, 1, 0.9), "round": 1, "flutter": 1.3, "shine": 3}},
	"fireflies": {"name": "Fireflies in the murk", "haze": 0.0028, "sun": 0.55, "fall": {"count": 800, "speed": Vector3(0.8, 0.4, 0.6), "width": 0.13, "shutter": 0.004, "color": Color(0.8, 1, 0.25, 0.95), "round": 1, "flutter": 1.8, "shine": 3}},
	"sun_shower": {"name": "Sun shower", "haze": 0.0006, "sun": 1.1, "fall": {"count": 1500, "speed": Vector3(3, -30, 2), "width": 0.03, "shutter": 0.02, "color": Color(1, 0.96, 0.82, 0.5), "round": 0, "flutter": 0, "shine": 1.8}},
	"acid_rain": {"name": "Acid rain", "haze": 0.0018, "sun": 0.5, "fall": {"count": 3000, "speed": Vector3(5, -30, 2), "width": 0.035, "shutter": 0.024, "color": Color(0.45, 1, 0.2, 0.5), "round": 0, "flutter": 0, "shine": 1.6}},
	"ash": {"name": "Ash fall", "haze": 0.002, "sun": 0.5, "fall": {"count": 2200, "speed": Vector3(3, -5, 2), "width": 0.13, "shutter": 0.007, "color": Color(0.42, 0.39, 0.4, 0.9), "round": 1, "flutter": 0.9, "shine": 1}},
	"salt_storm": {"name": "Salt storm", "wind_sound": 0.13, "haze": 0.0028, "sun": 0.7, "fall": {"count": 3600, "speed": Vector3(14, -1.2, 50), "width": 0.035, "shutter": 0.024, "color": Color(0.96, 0.92, 1, 0.5), "round": 0, "flutter": 0.2, "shine": 1.1}},
	"tide_mist": {"name": "Evening mist", "haze": 0.0022, "sun": 0.6, "fall": {"count": 900, "speed": Vector3(2.2, 0.3, 1.2), "width": 0.12, "shutter": 0.004, "color": Color(1, 0.72, 0.42, 0.8), "round": 1, "flutter": 1.6, "shine": 2}},
	# End of the worlds.
	# The storm stays on the horizon, and only its dust devils come near: see DustDevils. Its sky is
	# its own: [top, horizon, haze, sun].
	"dust_devils": {"name": "Dust devils", "wind_sound": 0.1, "haze": 0.0005, "sun": 1.75, "sun_shows": true, "devils": 12, "sky": [Color("0f6f92"), Color("ffb56a"), Color("f0b27a"), Color("ffd09a")], "fall": {"count": 1100, "speed": Vector3(36, -2, 13), "width": 0.04, "shutter": 0.026, "color": Color(1.0, 0.84, 0.56, 0.5), "round": 0, "flutter": 0.25, "shine": 1.2}},
	# The fog lies low over the land, and the air over it is clear: see FogSea. Far out the sky goes on
	# below the horizon.
	"moon_fog": {"name": "Moonlit fog", "like": "fog", "far": "res://scripts/fog_sea.gd", "wet": 0.35, "haze": 0.0004, "sun": 0.5, "sun_shows": true, "gleam": 0.2, "sky": [Color("040818"), Color("3c5481"), Color("41588a"), Color("a2beff")], "under": [Color("3c5481"), Color("02040c")], "bank": [Color("8fa5c8"), Color("8fa5c8"), Color("8fa5c8"), Color("a2beff")]},
	# The lower the sun stands, the higher the bow: its top is 42 degrees from the point across from
	# the sun. Its own spot on the wet road would be white and blind, so a gold streak is laid over the
	# road instead. glint: how much the drops in front of the sun light up. See RainbowSky.
	"rainbow": {"name": "Rainbow", "like": "sun_shower", "far": "res://scripts/rainbow_sky.gd", "wet": 0.85, "haze": 0.00026, "sun": 2.3, "sun_shows": true, "gleam": 0.0, "disc": 34.0, "over": {"low": Vector2(-14, 171), "fill": Color("5fb4b8"), "by_sky": 0.25}, "sky": [Color("7fa79c"), Color("ffcb74"), Color("4d8078"), Color("ffd592")], "fall": {"count": 2000, "speed": Vector3(3, -30, 2), "width": 0.028, "shutter": 0.02, "color": Color(1, 0.93, 0.74, 0.5), "round": 0, "flutter": 0, "shine": 1.3, "glint": 4.0}},
	# Early morning in clear air. The falls stand in the land, see GreatFalls, and stay with weather off.
	"great_falls": {"name": "Great falls", "like": "falls_mist", "wet": 0.5, "haze": 0.00014, "sun": 1.4, "sun_shows": true, "gleam": 0.4, "falls": true, "mist": [13.0, 0.06], "over": {"low": Vector2(-29, 2)}, "sky": [Color("454db4"), Color("ffb2ba"), Color("f8d6e8"), Color("ffe0c4")], "fall": {"count": 450, "speed": Vector3(1.5, -1.2, 1), "width": 0.05, "shutter": 0.008, "color": Color(1, 0.96, 0.98, 0.6), "round": 1, "flutter": 1, "shine": 1.4}},
	# A big moon low over still water, see Moonrise and shaders/moonlit.gdshaderinc. moon: how wide it
	# is, in degrees. The light comes from it.
	"moonrise": {"name": "Moonrise", "haze": 0.0007, "sun": 1.1, "moon": 32.0, "over": {"low": Vector2(-20, 195)}, "moonlit": 1.0, "curve": 0.2, "sky": [Color("0c0f3a"), Color("3f989c"), Color("1e4f5e"), Color("ffe2bc")], "fall": {"count": 260, "speed": Vector3(0.8, 0.4, 0.6), "width": 0.12, "shutter": 0.004, "color": Color(0.95, 0.95, 0.45, 0.8), "round": 1, "flutter": 1.8, "shine": 1.8}},
	# Poisoned air: smog, and heavy gas on the land, see StormSlit and PoisonGas. The mountains of acid
	# pools stand in the land, see AcidPools, and stay with weather off.
	"sulphur_rain": {"name": "Sulphur rain", "like": "acid_rain", "pools": true, "far": "res://scripts/storm_slit.gd", "haze": 0.00022, "sun": 0.6, "sun_shows": true, "gleam": 0.12, "disc": 0.0, "over": {"low": Vector2(-9, 205), "fill": Color("6e6448"), "sky": [["red_sun", 14, 8, -25]]}, "sky": [Color("150f1c"), Color("66601e"), Color("6e6c1c"), Color("ecc88c")], "fall": {"count": 1200, "nearest": Vector2(8, 18), "longest": 1.6, "speed": Vector3(5, -30, 2), "width": 0.035, "shutter": 0.024, "color": Color(0.8, 1, 0.3, 0.5), "round": 0, "flutter": 0, "shine": 1.5}},
	# Calm air in a cave, lit from the far end by the mother lode, see MotherLode. That stands in the rock
	# and stays with weather off.
	"gold_dust": {"name": "Gold dust", "like": "ore_dust", "lode": true, "haze": 0.0005, "sun": 0.5, "fall": {"count": 900, "nearest": Vector2(6, 15), "longest": 1.6, "speed": Vector3(0.7, -0.5, 0.4), "width": 0.08, "shutter": 0.004, "color": Color(1, 0.76, 0.34, 0.8), "round": 1, "flutter": 0.7, "shine": 2}},
	# Waves as high as mountains all along the horizon, see GreatWaves. The light comes from a tear in
	# the clouds behind the greatest of them.
	"hurricane": {"name": "Hurricane", "like": "storm", "far": "res://scripts/great_waves.gd", "wet": 1.0, "rain_sound": 0.2, "wind_sound": 0.09, "lightning": true, "haze": 0.0008, "sun": 0.65, "sun_shows": true, "gleam": 0.04, "over": {"low": Vector2(-15, 54), "fill": Color("5f8f92"), "by_sky": 0.3}, "water": [Color("0b2c30"), Color("1d5552")], "sky": [Color("0a0f1c"), Color("2f5f5e"), Color("1c4244"), Color("ffd596")], "fall": {"count": 2600, "gusts": 0.3, "nearest": Vector2(10, 20), "longest": 2.2, "speed": Vector3(14, -38, 6), "width": 0.03, "shutter": 0.026, "color": Color(0.72, 0.82, 1.0, 0.4)}},
	# Open sea on a bright, windy day, in the shelter of a breakwater a kilometre high: see SeaWall.
	"bright_gale": {"name": "Bright gale", "like": "high_wind", "far": "res://scripts/sea_wall.gd", "sunlit": 1.0, "wind_sound": 0.13, "haze": 0.00019, "sun": 1.7, "sun_shows": true, "gleam": 0.035, "disc": 24.0, "curve": 0.2, "water": [Color("0a8a78"), Color("17a58e")], "over": {"low": Vector2(-22, 15), "fill": Color("a3bfe4"), "by_sky": 0.25}, "sky": [Color("0f4fb0"), Color("a4ece0"), Color("66cdbd"), Color("ffe9c4")], "under": [Color("62c8b8"), Color("38ad9d")], "fall": {"count": 500, "speed": Vector3(34, -2, 12), "width": 0.035, "longest": 1.6, "nearest": Vector2(6, 15), "shutter": 0.03, "color": Color(1, 1, 1, 0.4), "round": 0, "flutter": 0.3, "shine": 1.2}},
	# One storm cloud in the west with the last sun beside it, see StormCloud. The storm is there and
	# not over the track, so its lightning stays there too.
	"thunderhead": {"name": "Edge of the storm", "like": "storm", "far": "res://scripts/storm_cloud.gd", "water": [Color("0c3350"), Color("17566e")], "wet": 1.0, "rain_sound": 0.2, "wind_sound": 0.09, "lightning": true, "strikes_at": [270.0, 60.0, 5200.0], "haze": 0.0006, "sun": 1.9, "sun_shows": true, "gleam": 0.0, "disc": 24.0, "curve": 0.16, "over": {"low": Vector2(-9, -15), "fill": Color("8272b8"), "by_sky": 0.25}, "sky": [Color("10183f"), Color("8fd0d8"), Color("437f93"), Color("ffb078")], "under": [Color("437f93"), Color("1f4a5e")], "fall": {"count": 1400, "nearest": Vector2(6, 15), "longest": 1.6, "speed": Vector3(14, -38, 6), "width": 0.028, "shutter": 0.024, "color": Color(0.8, 0.88, 1.0, 0.4)}},
	# The last sun on the snow under a cobalt sky, and the avalanche at the end of the valley: see SnowSlide.
	"last_light": {"name": "Last light", "like": "blizzard", "far": "res://scripts/snow_slide.gd", "wind_sound": 0.13, "snow": 1, "spindrift": 1.0, "banks": true, "haze": 0.0003, "sun": 1.5, "sun_shows": true, "gleam": 0.3, "disc": 17.0, "over": {"low": Vector2(-23, 230), "fill": Color("46609c"), "by_sky": 0.05}, "curve": 0.32, "sky": [Color("0b2f78"), Color("96c2ee"), Color("7ea6dc"), Color("f4f6ff")], "fall": {"count": 5200, "gusts": 0.5, "nearest": Vector2(6, 15), "longest": 1.6, "speed": Vector3(46, -6, 16), "width": 0.075, "shutter": 0.018, "color": Color(0.97, 0.98, 1.0, 0.75), "round": 0.4, "flutter": 0.5, "shine": 1.1}},
	# Night over a lake of lava, which is all the light there is: see LavaLake. Its lower sky is where
	# the far end of the lake fades out.
	"lava_lake": {"name": "Lava lake", "like": "ash", "far": "res://scripts/lava_lake.gd", "haze": 0.0005, "sun": 0.5, "over": {"low": Vector2(-50, 205), "fill": Color("5a6080"), "by_sky": 0.3, "stars": 900, "sky": []}, "curve": 0.03, "sky": [Color("060b22"), Color("b8401c"), Color("34161a"), Color("a8baf0")], "under": [Color("8c3018"), Color("160808")], "fall": {"count": 500, "speed": Vector3(1.6, 1.8, 1), "width": 0.08, "shutter": 0.0025, "color": Color(1, 0.48, 0.12, 0.9), "round": 1, "flutter": 1.4, "shine": 1.9}},
	# A black night with one light in it: a burst reactor, see Reactor. All light comes from there. The
	# road is as baked as in the heat, but the air is still.
	"reactor": {"name": "Meltdown", "like": "heat", "far": "res://scripts/reactor.gd", "heat": 1.0, "shimmer": 0.0, "haze": 0.0005, "sun": 1.0, "sun_shows": true, "gleam": 1.6, "disc": 0.0, "over": {"low": Vector2(-15, 181), "fill": Color("4a6066"), "by_sky": 0.2}, "sky": [Color("0f0d10"), Color("2a2428"), Color("2a2428"), Color("b0eaf6")], "fall": {"count": 300, "nearest": Vector2(6, 15), "longest": 1.0, "speed": Vector3(0.8, 0.9, 0.5), "width": 0.07, "shutter": 0.004, "color": Color(0.72, 0.95, 1.0, 0.8), "round": 1, "flutter": 1.2, "shine": 1.8}},
	# A hot, clear evening. The giant sun and its sky are painted by GreatSun, and the light comes from there.
	"great_sun": {"name": "Giant sunset", "like": "heat", "far": "res://scripts/great_sun.gd", "heat": 1.0, "shimmer": 0.5, "haze": 0.0004, "sun": 2.0, "sun_shows": true, "gleam": 0.5, "disc": 50.0, "over": {"low": Vector2(-20, 12), "fill": Color("884a62"), "by_sky": 0.3}, "sky": [Color("4a0f24"), Color("ffcf5a"), Color("b8432e"), Color("ff9450")], "bank": [Color("b8432e"), Color("b8432e"), Color("b8432e"), Color("ff9450")], "fall": {"count": 500, "speed": Vector3(9, 1.5, 4), "width": 0.07, "shutter": 0.006, "color": Color(1.0, 0.5, 0.15, 0.9), "round": 1.0, "flutter": 1.2, "shine": 2.2}},
	# A white day in air full of ice crystals, and the giant ring of light they make round a low sun:
	# see HaloSky. The fog bank on the road is as white as the day.
	"ice_halo": {"name": "Ice halo", "like": "snow", "far": "res://scripts/halo_sky.gd", "snow": 1.0, "spindrift": 0.6, "banks": true, "haze": 0.0005, "sun": 1.6, "sun_shows": true, "gleam": 0.4, "disc": 20.0, "over": {"low": Vector2(-18, -12), "fill": Color("84b0ea"), "by_sky": 0.15}, "curve": 0.15, "sky": [Color("4b86b4"), Color("f0f5fa"), Color("a2c8ee"), Color("f4f8ff")], "bank": [Color("dfeaf4"), Color("eef4f9"), Color("e6eff7"), Color("f4f8ff")], "fall": {"count": 1300, "nearest": Vector2(6, 15), "longest": 0.5, "speed": Vector3(2.5, -1.6, 1.5), "width": 0.065, "shutter": 0.006, "color": Color(0.95, 0.98, 1.0, 0.85), "round": 1.0, "flutter": 1.2, "shine": 1.2, "glint": 2.5}},
	# The sun falls through the holes of a dark roof of leaves, see SunShafts. Its haze is lighter than
	# the trunks, so that one row of giants stands out from the next.
	"sun_shafts": {"name": "Shafts of sun", "like": "leaf_fall", "far": "res://scripts/sun_shafts.gd", "haze": 0.0005, "sun": 0.6, "over": {"low": Vector2(-52, 135), "fill": Color("3f7f78"), "by_sky": 0.3}, "curve": 0.12, "sky": [Color("06211d"), Color("4fa97c"), Color("19594c"), Color("d4ecc4")], "under": [Color("19594c"), Color("06211d")], "fall": {"count": 160, "nearest": Vector2(6, 15), "longest": 1.6, "speed": Vector3(1.4, -1.8, 0.8), "width": 0.28, "shutter": 0.004, "color": Color(0.72, 0.62, 0.3, 0.85), "round": 0.7, "flutter": 2, "shine": 1.0}},
	# Fire in the east, ice in the west, and the seam over the start line, see SplitSky. The light is white
	# and comes from the side of the moon, so that snow is white and only the fire itself is red.
	"split_sky": {"name": "Split sky", "like": "clear", "far": "res://scripts/split_sky.gd", "haze": 0.00028, "sun": 0.7, "sun_shows": true, "gleam": 0.3, "over": {"low": Vector2(-33, 219), "fill": Color("8499d0"), "by_sky": 0.05, "sky": [["red_sun", 22, 27, 34]]}, "snow_on": "icemoon", "spindrift": 0.8, "banks": true, "curve": 0.2, "sky": [Color("160e30"), Color("4a4a80"), Color("2a2440"), Color("e8ecff")], "bank": [Color("94bfe6"), Color("bcdcf4"), Color("a6cbee"), Color("e8f2ff")]},
	# Clear blue water by day. The surface is seen from below, far above the reef, with the sun on it: see
	# SeaLight. All the light comes down through that.
	"sunlit_sea": {"name": "Sunlit sea", "like": "bubbles", "far": "res://scripts/sea_light.gd", "haze": 0.0011, "sun": 1.4, "sun_shows": true, "gleam": 0.1, "disc": 0.0, "over": {"low": Vector2(-33, 150), "fill": Color("94b8e6"), "by_sky": 0.3, "shade": 0.6, "stars": 0, "sky": []}, "sky": [Color("1f9fd8"), Color("0c3fa0"), Color("0c3fa0"), Color("e6fff6")], "under": [Color("0c3fa0"), Color("08286c")], "fall": {"count": 300, "nearest": Vector2(6, 15), "longest": 0.5, "speed": Vector3(0.8, 5, 0.5), "width": 0.26, "shutter": 0.004, "color": Color(0.8, 1, 0.98, 0.6), "round": 1, "flutter": 1, "shine": 1.3}},
	# A blue night that is lit by one flower as high as a mountain, see NightFlower. The light comes from there.
	"still_night": {"name": "Still night", "like": "spores", "flower": true, "far": "res://scripts/night_flower.gd", "haze": 0.0007, "sun": 0.4, "sun_shows": true, "gleam": 0.25, "disc": 0.0, "over": {"low": Vector2(-25, 187), "fill": Color("5666c0"), "by_sky": 0.3, "sky": []}, "curve": 0.2, "sky": [Color("050722"), Color("2b3aa8"), Color("1a2468"), Color("c0a8ff")], "fall": {"count": 550, "nearest": Vector2(8, 20), "longest": 0.8, "speed": Vector3(0.8, 0.9, 0.5), "width": 0.14, "shutter": 0.004, "color": Color(1, 0.55, 0.78, 0.9), "round": 1, "flutter": 1.4, "shine": 2.0}},
	# A clear morning, the mother tree in front of the sun, and her daughter at the other end of the lap:
	# see MotherTree. A few of their red leaves drift over the whole lap.
	"scarlet_morning": {"name": "Scarlet morning", "like": "clear", "far": "res://scripts/mother_tree.gd", "lit_mist": [0.35, 0.001], "into_sky": 0.45, "haze": 0.00022, "sun": 1.7, "sun_shows": true, "gleam": 0.4, "disc": 24.0, "over": {"low": Vector2(-25, -8), "fill": Color("7fa8ac"), "by_sky": 0.3}, "curve": 0.14, "sky": [Color("1584a2"), Color("dff8ee"), Color("86c0da"), Color("ffe2cc")]},
	# For viridian_speedway:
	# For track_01:
	# For prism:
	# For downpour:
}
## Weather that only ever hangs over part of a lap. A piece of track names one of
## these, or any kind above but clear, as its "weather". harm is the energy a second
## it costs a ship that is in it, boost_cost how many times as much energy boosting
## takes there, and glow the colour the air takes.
const ZONES := {
	"fog_bank": {"name": "Fog bank", "haze": 0.009, "sun": 0.5},
	"embers": {
		"name": "Ember rain", "harm": 20.0, "boost_cost": 1.0, "glow": Color(0.62, 0.2, 0.06),
		"haze": 0.004, "sun": 0.55,
		"fall": {"count": 1800, "speed": Vector3(5, -16, 3), "width": 0.16, "shutter": 0.012, "color": Color(1.0, 0.42, 0.08, 0.95), "round": 1.0, "flutter": 0.9, "shine": 3.0},
	},
}
## Seconds before a ship reaches such weather that it starts to show, and that it
## takes to clear behind it.
const ZONE_FADE := 0.5
const BOX := 60.0
## Seconds between flashes of lightning.
const STRIKES := Vector2(4.0, 11.0)
## Faster than this is a jump back to the start, not flying.
const JUMP := 600.0

## What the weather does to the road and the land. Their shaders have a number for each.
const STATES := ["wet", "snow", "heat", "moonlit", "sunlit"]

## What a kind of weather puts up besides what falls, as it is called in KINDS, and the sounds it has.
const BIG: Array[String] = ["devils", "spindrift", "banks", "far", "mist", "moon"]
const SOUNDS := {"rain_sound": "res://assets/audio/rain.wav", "wind_sound": "res://assets/audio/high_wind.wav", "lightning": "res://assets/audio/thunder.wav"}
## The mountains of acid pools stay with the weather turned off.
const POOLS := {"far": "res://scripts/acid_pools.gd"}

## Seconds it takes for one kind of weather to fade into another.
const FADE := 15.0

## How often along the lap it is known how low the mist in the valleys has to lie (m), and how far
## ahead and behind the road has to be out of it.
const MIST_STEP := 50.0
const MIST_AHEAD := 2400.0
const MIST_BEHIND := 500.0

## The mist that the sun lights up, as "lit_mist" in KINDS, for every track without one of its own.
const LIT_MIST := [1.0, 0.0025]
## The air of the Liner, which is made for it: a light haze at its far end, from and to (m).
const SHIP_AIR := Color(0.55, 0.72, 0.95)
const SHIP_HAZE := 0.45
const SHIP_FAR := Vector2(200.0, 5000.0)
## Under water, how strongly light from the surface dances over things.
const RIPPLES := 2.0

## Without sound, for getting it ready out of sight.
var silent := false
## The kind there is, or that it is fading to.
var now := ""
## The kind of weather from each lap on: {1: "rain", 3: "storm"}.
var plan := {}
var _camera: Camera3D
var _ship: Ship
## How much of the haze there is: less for a view from far away.
var haze := 1.0
var _sun: DirectionalLight3D
## Inside a drum the light comes from the lamps along its middle.
var _in_drum := false
## On a ring world it comes from its star, and half of the ring is in the night.
var _on_ring := false
## How light it is there, and how much darker by now because the camera is below deck.
var _bright := 1.0
var _ambient := 1.0
var _below := 0.0
var _sky: Environment
var _outside: Array[ShaderMaterial] = []
## How the sky, the air, the sun and the road look: with nothing falling, now, and
## when the fade began.
var _clear := {}
## The colors that go with the scenery, see Scenery.LOOKS.
var _air := {}
## The light from everywhere on maps that don't name a color for it.
var _plain_fill := []
var _look := {}
var _from := {}
var _fade := 1.0
var _seconds := FADE
## How much there is of each kind, 0 to 1.
var _share := {}
## Weather over part of the lap: the kinds this track has that show, the one the ship
## is in or about to reach, and how much of that there is, 0 to 1.
var _zones: Array[String] = []
var _zone := ""
var _in_zone := 0.0
## What falls, and the shimmer, by kind.
var _falls := {}
## How long the wind has blown, for its gusts (s).
var _windy := 0.0
var _drifts := {}
var _shimmer: ShaderMaterial
var _things := {}
## The map it is over, which has most of them already, see build_for().
var _map: Track
## The one big thing of the scenery itself.
var _far: FarThing
var _eye := Vector3.ZERO
var _going := Vector3.ZERO
var _amount := 1.0
var _next_strike := 3.0
var _thunder_in := -1.0
var _flash := 0.0
var _flash_light: DirectionalLight3D
var _bolt: MeshInstance3D
## How high the mist in the valleys reaches, at every MIST_STEP of the lap.
var _mist := PackedFloat32Array()
var _rain_sound: AudioStreamPlayer
## The steady roar of a windy world, in the background and under the gusts of ShipSound.
var _wind_sound: AudioStreamPlayer
var _thunder: AudioStreamPlayer
## The thread that make_ahead() has at it.
var _task := -1


## The weather a track is raced in, from each lap on. The player can turn it off.
static func plan_of(layout: TrackLayout) -> Dictionary:
	var laps := {1: "clear"}
	if layout.on_ring():
		return laps
	if Settings.of("weather"):
		for lap: int in layout.weather_on_lap:
			if KINDS.has(layout.weather_on_lap[lap]):
				laps[lap] = layout.weather_on_lap[lap]
		if KINDS.has(layout.weather):
			laps[1] = layout.weather
	return laps


## The sky, air and light of a scenery, with what the track's weather changes in them.
static func dress(look: Dictionary, layout: TrackLayout) -> Dictionary:
	var own: Dictionary = kind_of(plan_of(layout)[1])
	return look.merged(own.over, true) if own.has("over") else look


## The kind of weather it is to a racer.
static func like(id: String) -> String:
	return kind_of(id).get("like", id)


## Any kind of weather, for whole laps or for part of one.
static func kind_of(id: String) -> Dictionary:
	return KINDS.get(id, ZONES.get(id, {}))


## Whether a piece of track can have this as its own weather.
static func is_zone(id: String) -> bool:
	return id != "clear" and (KINDS.has(id) or ZONES.has(id))


## Energy a second that the weather over a piece of track costs a ship in it.
static func harm_of(id: String) -> float:
	return ZONES.get(id, {}).get("harm", 0.0)


## How many times as much energy boosting takes in the weather over a piece of track.
static func boost_cost_of(id: String) -> float:
	return ZONES.get(id, {}).get("boost_cost", 1.0)


## Whether the weather over a piece of track costs a ship energy, one way or the other.
static func wears(id: String) -> bool:
	return harm_of(id) > 0.0 or boost_cost_of(id) > 1.0


func start(laps: Dictionary, world: WorldEnvironment, sun: DirectionalLight3D, camera: Camera3D, ship: Ship, outside: Array[ShaderMaterial], air: Dictionary) -> void:
	plan = laps
	_air = air
	now = plan[1]
	_camera = camera
	_ship = ship
	_sun = sun
	_outside = outside
	var all_clear := plan.values().all(func(id: String) -> bool: return id == "clear")
	if all_clear:
		# The road may have been in other weather before.
		for state in STATES:
			for material in outside:
				material.set_shader_parameter(state, 0.0)
	_map = null
	for node in get_parent().get_children():
		if node is Track and (node as Track).layout == _ship.layout.lap():
			_map = node
	if _map:
		for thing: Node3D in _map.ahead.values():
			thing.process_mode = Node.PROCESS_MODE_DISABLED
	# A copy, as every other scene shares the original.
	_sky = world.environment.duplicate(true)
	world.environment = _sky
	var lit: Array = kind_of(now).get("lit_mist", LIT_MIST)
	_sun.light_volumetric_fog_energy = lit[0]
	_sky.volumetric_fog_density = lit[1]
	_plain_fill = [_sky.ambient_light_color, _sky.ambient_light_sky_contribution]
	_clear = _read_look()
	_take_air(air)
	_in_drum = air.has("drum")
	_on_ring = air.has("ring")
	if _on_ring:
		_sun.basis = Basis.looking_at(-RingWorld.STAR)
		# The other side of the ring is fourteen kilometres up.
		camera.far = maxf(camera.far, _ship.layout.lap().drum_radius() * 3.0)
		_sky.fog_sun_scatter = 0.0
		_sky.volumetric_fog_density = 0.0
		_ambient = _sky.ambient_light_energy
	if _in_drum:
		_sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_sky.fog_sun_scatter = 0.0
		# Mist would glow white all round the lamps, and make it darker for whoever has it on.
		_sky.volumetric_fog_density = 0.0
		_sky.ambient_light_energy *= 0.5
		_ambient = _sky.ambient_light_energy
	_sky.fog_enabled = true
	if air.has("far"):
		_far = _put_up("far", "", air)
	elif _ship.layout.lap().pools():
		_far = _put_up("far", "pools", POOLS)
	for id: String in plan.values():
		if not _share.has(id):
			_share[id] = 0.0
			_add_kind(id)
	follow_settings()
	_find_zones()
	set_process(not all_clear or not _zones.is_empty() or _in_drum or _on_ring)
	turn_to(plan[1], 0.0)
	if _map:
		for thing: Node3D in _map.ahead.values():
			# What other weather showed before, as when the player has turned it off since.
			if thing.process_mode == Node.PROCESS_MODE_DISABLED:
				thing.hide()
				if thing is FarThing:
					thing.show_sky(0.0, _sky.sky.sky_material, _look.haze)


## Where the sun stands, and the light from everywhere, so that the ships keep their colors in the
## deepest shadow. by_sky: how much of that the sky gives, and not the color called fill.
func _take_air(air: Dictionary) -> void:
	_air = air
	_sun.rotation_degrees = Vector3(air.low.x, air.low.y, 0.0)
	_sun.shadow_opacity = air.get("shade", 1.0)
	_sky.ambient_light_color = air.get("fill", _plain_fill[0])
	_sky.ambient_light_sky_contribution = air.get("by_sky", 0.5) if air.has("fill") else _plain_fill[1]


## The weather that hangs over parts of this track. What costs ships energy shows even
## with weather turned off, as it would be there all the same.
func _find_zones() -> void:
	_zones.clear()
	_in_zone = 0.0
	for id: String in _ship.layout.lap().zone_kinds():
		if Settings.of("weather") or wears(id):
			_zones.append(id)
			if not _share.has(id):
				_share[id] = 0.0
				_add_kind(id)


## How much of a kind there is, whether it is the lap's or hangs over this part of it.
func _shown(id: String) -> float:
	return maxf(_share[id], _in_zone if id == _zone else 0.0)


## Another plan in the middle of a race, as when the player turns weather off.
func change_plan(laps: Dictionary, lap: int) -> void:
	plan = laps
	if not _in_drum and not _on_ring:
		_take_air(_ship.layout.lap().look())
	for id: String in plan.values():
		if not _share.has(id):
			_share[id] = 0.0
			_add_kind(id)
	_find_zones()
	var since := 1
	for from: int in plan:
		if from <= lap:
			since = maxi(since, from)
	set_process(true)
	turn_to(plan[since], 0.0)


## Whether this map isn't where the player is: only drawn ahead, unseen, or in a film on a screen in
## the hall or the shed. The light that all shaders share stays with the place they are in then.
func _is_ahead() -> bool:
	return is_inside_tree() and (get_viewport() is WarmUp or _is_film())


func _is_film() -> bool:
	return is_inside_tree() and get_viewport() is RaceView


func _exit_tree() -> void:
	if _ship and not _is_ahead() and BouncedLight.leave(_ship.layout.lap()):
		RenderingServer.global_shader_parameter_set("gloss", Vector4())
		RenderingServer.global_shader_parameter_set("ripples", 0.0)


## Takes over the glow, haze, brightness and reflections the player picked.
func follow_settings() -> void:
	if not _is_ahead():
		BouncedLight.use(_ship.layout.lap())
	_sky.glow_enabled = Settings.world.glow_enabled
	_sky.adjustment_enabled = Settings.world.adjustment_enabled
	_sky.adjustment_brightness = Settings.world.adjustment_brightness
	_sky.adjustment_saturation = Settings.world.adjustment_saturation
	_sky.adjustment_contrast = Settings.world.adjustment_contrast
	_sky.ssao_enabled = Settings.world.ssao_enabled
	_sky.ssil_enabled = Settings.world.ssil_enabled
	_sky.volumetric_fog_enabled = Settings.world.volumetric_fog_enabled
	# Some worlds have air of their own: none on a moon, a lot under water.
	_clear.thick = float(_air.get("thick", Settings.world.fog_density if Settings.world.fog_enabled else 0.0))
	_show_look()


## For somebody who looks at another ship, which may be on any lap.
func look_at_ship(ship: Ship) -> void:
	_ship = ship
	var begun := plan.keys().filter(func(lap: int) -> bool: return lap <= maxi(ship.lap, 1))
	reach_lap(begun.max())


## Brings the weather of a lap, fading if that is another kind.
func reach_lap(lap: int) -> void:
	if plan.has(lap) and plan[lap] != now:
		turn_to(plan[lap], FADE)


## Back to the weather of the first lap, at once.
func restart() -> void:
	if _sky and (now != plan[1] or _fade < 1.0 or _in_zone > 0.0):
		_in_zone = 0.0
		turn_to(plan[1], 0.0)


func turn_to(id: String, seconds: float) -> void:
	now = id
	_from = _look
	_seconds = seconds
	_fade = 0.0 if seconds > 0.0 else 1.0
	if seconds <= 0.0:
		for other: String in _share:
			_share[other] = float(other == id)
	_show_look()


func _add_kind(id: String) -> void:
	var kind: Dictionary = kind_of(id)
	_things[id] = []
	if kind.has("fall"):
		_add_fall(id, kind.fall)
	if kind.get("shimmer", kind.get("heat", 0.0)) > 0.0:
		_add_shimmer(id)
	for what in BIG:
		if kind.has(what):
			var thing := _put_up(what, id, kind)
			if thing:
				_things[id].append(thing)
			if what == "mist":
				_mist = thing.get_meta("heights")
	if kind.has("rain_sound") and not _rain_sound:
		_rain_sound = _sound(SOUNDS.rain_sound)
		var rain: AudioStreamWAV = _rain_sound.stream
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain.loop_end = int(rain.get_length() * rain.mix_rate)
	if kind.has("wind_sound") and not _wind_sound:
		_wind_sound = _sound(SOUNDS.wind_sound)
		_wind_sound.bus = "Wind"
	if kind.has("lightning"):
		_thunder = _sound(SOUNDS.lightning)
		_thunder.max_polyphony = 2
		_add_lightning()


## Builds all that the weather puts up round a map, together with the map. It is a lot of work, and the
## loader does that on a thread of its own, so the picture never stops for it. start() only shows it.
static func build_for(map: Track) -> void:
	var lap := map.layout.lap()
	if lap.drum:
		return
	var air := lap.look()
	var sun := (Basis.looking_at(-RingWorld.STAR) if air.has("ring") else Basis.from_euler(Vector3(deg_to_rad(air.low.x), deg_to_rad(air.low.y), 0.0))).z
	# What it has already may be for other weather, with the sun elsewhere.
	if not sun.is_equal_approx(map.ahead_sun):
		for one: String in map.ahead.keys():
			map.ahead[one].free()
		map.ahead.clear()
		map.ahead_sun = sun
	# The same as in start() and _find_zones().
	if air.has("far"):
		_make_one(map, "far", "", air)
	elif lap.pools():
		_make_one(map, "far", "pools", POOLS)
	var ids: Array = plan_of(lap).values()
	for id in lap.zone_kinds():
		if Settings.of("weather") or wears(id):
			ids.append(id)
	for id: String in ids:
		var kind := kind_of(id)
		for what in BIG:
			if kind.has(what):
				_make_one(map, what, id, kind)
		for what: String in SOUNDS:
			if kind.has(what):
				map.ahead_sounds.append(load(SOUNDS[what]))


static func _make_one(map: Track, what: String, id: String, kind: Dictionary) -> void:
	if map.ahead.has(what + " " + id):
		return
	var thing := _make(what, kind, map.layout.lap(), map, map, map.ahead_sun)
	thing.process_mode = Node.PROCESS_MODE_DISABLED
	thing.hide()
	map.add_child(thing)
	map.ahead[what + " " + id] = thing
	# Its models go to the graphics card a little at a time, like the rest of the map.
	for node in [thing] + thing.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D and node.mesh is ArrayMesh and node.mesh.get_surface_count() > 0:
			ToCard.sent(node.mesh.surface_get_array_len(0) * 36)


## Builds on another thread what a map doesn't have yet, for whoever shows it while the picture has to
## go on. Most of it came with the map, but not if weather was turned on since. Call it before start()
## and before the map is in the scene. It is done once builds() says no.
func make_ahead(_laps: Dictionary, map: Track, _for_ship: Ship, _its_air: Dictionary) -> void:
	_task = WorkerThreadPool.add_task(build_for.bind(map))


func builds() -> bool:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return _task >= 0


## Waits for that, as the map is needed somewhere else or this goes away. Call it before either.
func leave_off() -> void:
	# It may itself be waiting for the graphics card's queue, which this thread runs, or for the next
	# frame, which doesn't come before this is done.
	ToCard.be_gentle(false)
	while builds():
		RenderingServer.force_sync()
		OS.delay_usec(200)


## One of the things in BIG, on any thread. `scene` is what the map is in, or the map itself.
static func _make(what: String, kind: Dictionary, lap: TrackLayout, map: Track, scene: Node, sun: Vector3) -> Node3D:
	match what:
		"devils":
			var devils := DustDevils.new()
			devils.build(lap, kind.devils, lap.ground, sun)
			return devils
		"spindrift":
			var blown := Spindrift.new()
			blown.build(lap, kind.spindrift, kind.get("snow_on", ""))
			return blown
		"banks":
			if map == null:
				return null
			var banks := SnowBanks.new()
			banks.build(lap, map, kind.get("snow_on", ""))
			return banks
		"mist":
			var top := GreatFalls.mist_over(lap, lap.ground, kind.sky[2] if kind.has("sky") else lap.look().cloudy[2], kind.haze)
			top.set_meta("heights", _mist_of(lap))
			return top
		"moon":
			var moon := Moonrise.new()
			moon.build(kind.moon, sun)
			return moon
	var far: FarThing = load(kind.far).new()
	far.scene = scene
	far.build(lap, kind, sun)
	return far


## The one that was built together with the map, or a new one where there is none, as in the track
## editor and right after weather was turned on.
func _put_up(what: String, id: String, kind: Dictionary) -> Node3D:
	var thing: Node3D
	# The pools are the same under any sun. The rest is made again if the sun stands elsewhere.
	if _map and _map.ahead.has(what + " " + id) and (id == "pools" or _map.ahead_sun.is_equal_approx(_sun.basis.z)):
		thing = _map.ahead[what + " " + id]
		thing.process_mode = Node.PROCESS_MODE_INHERIT
		thing.show()
	else:
		thing = _make(what, kind, _ship.layout.lap(), _map, get_parent(), _sun.basis.z)
		if thing == null:
			return null
		add_child(thing)
	if thing is FarThing:
		thing.weather = self
	if thing.has_method("begin"):
		thing.begin()
	return thing


## Mist fills the valleys up to below the road. Where the road goes down into one, the mist is low
## enough well before, so that the way ahead is always seen.
static func _mist_of(lap: TrackLayout) -> PackedFloat32Array:
	var count := ceili(lap.length / MIST_STEP)
	var road := PackedFloat32Array()
	for i in count:
		road.append(minf(lap.point(i * MIST_STEP, -Track.ROAD_HALF_WIDTH, 0.0).y, lap.point(i * MIST_STEP, Track.ROAD_HALF_WIDTH, 0.0).y))
	var lowest := PackedFloat32Array()
	for i in count:
		var low := INF
		for k in range(-int(MIST_BEHIND / MIST_STEP), int(MIST_AHEAD / MIST_STEP) + 1):
			low = minf(low, road[posmod(i + k, count)])
		lowest.append(low)
	var mist := PackedFloat32Array()
	mist.resize(count)
	for i in count:
		var sum := 0.0
		for k in range(-10, 11):
			sum += lowest[posmod(i + k, count)] / 21.0
		mist[i] = sum
	return mist


## Lays it round the ship, as high as it may be there.
func _show_mist() -> void:
	var at := fposmod(_ship.s, _ship.layout.lap().length) / MIST_STEP
	var i := int(at) % _mist.size()
	var thick := 0.0
	var below := 0.0
	for id: String in _share:
		if kind_of(id).has("mist"):
			thick = kind_of(id).mist[1] * _shown(id)
			below = kind_of(id).mist[0]
	_sky.fog_height = lerpf(_mist[i], _mist[(i + 1) % _mist.size()], fposmod(at, 1.0)) - below
	_sky.fog_height_density = thick * minf(haze, 1.0)


## How it looks with nothing falling: the scenery's own colors. Its numbers can be whole ones, which
## don't fade into others.
func _read_look() -> Dictionary:
	var paint: ProceduralSkyMaterial = _sky.sky.sky_material
	return {
		"top": _air.clear[0], "horizon": _air.clear[1], "land": _air.clear[_air.open[0]] if _air.has("open") else _air.clear[1].darkened(0.3), "below": _air.clear[_air.open[1]] if _air.has("open") else _air.clear[0].darkened(0.5),
		"curve": paint.sky_curve, "haze": _air.clear[2], "thick": _air.get("thick", _sky.fog_density if _sky.fog_enabled else 0.0), "over_sky": _sky.fog_sky_affect,
		"sun": _air.clear[3], "bright": float(_air.bright), "shine": _sun.light_specular, "disc": _air.get("disc", paint.sun_angle_max),
		"wet": 0.0, "snow": 0.0, "heat": 0.0, "moonlit": 0.0, "sunlit": 0.0, "shimmer": 0.0,
	}


func _look_of(id: String) -> Dictionary:
	if id == "clear":
		return _clear
	var kind: Dictionary = kind_of(id)
	# Behind the clouds the sun still lights the scene, softly.
	var out: bool = kind.get("sun_shows", false)
	var glow: Color = kind.get("glow", _air.cloudy[2])
	var top: Color = _air.cloudy[0].lerp(glow, 0.25 if kind.has("glow") else 0.0)
	var horizon: Color = _air.cloudy[1].lerp(glow, 0.7 if kind.has("glow") else 0.0)
	var shines: Color = _air.cloudy[3]
	# Fog over part of a lap has the colors of the sky it lies under.
	var own: Array = kind.get("sky", kind_of(now).get("bank", kind_of(now).get("sky", _air.get("bank", []))) if ZONES.has(id) and not kind.has("glow") else [])
	if own:
		top = own[0]
		horizon = own[1]
		glow = own[2]
		shines = own[3]
	var under: Array = [[top, horizon, glow][_air.open[0]], [top, horizon, glow][_air.open[1]]] if _air.has("open") else [horizon.darkened(0.3), top.darkened(0.5)]
	if kind.has("under"):
		under = kind.under
	return {
		"top": top, "horizon": horizon, "land": under[0], "below": under[1],
		"curve": kind.get("curve", _clear.curve), "haze": glow, "thick": kind.haze, "over_sky": 0.0 if kind.has("sky") else clampf(kind.haze * 200.0, 0.0, 0.9),
		"sun": shines, "bright": kind.sun, "shine": _clear.shine * kind.get("gleam", 1.0) if out else 0.0, "disc": kind.get("disc", _clear.disc) if out else 0.0,
		"wet": kind.get("wet", 0.0), "snow": kind.get("snow", 0.0), "heat": kind.get("heat", 0.0), "moonlit": kind.get("moonlit", 0.0), "sunlit": kind.get("sunlit", 0.0),
		"shimmer": kind.get("shimmer", kind.get("heat", 0.0)),
	}


## Sets the sky, the air, the sun and the road to where the fade is, and to the
## weather that hangs over this part of the lap.
func _show_look() -> void:
	var goal := _look_of(now)
	var along := smoothstep(0.0, 1.0, _fade)
	_look = goal
	if _fade < 1.0:
		_look = {}
		for part: String in goal:
			_look[part] = lerp(_from[part], goal[part], along)
	var seen := _look
	var shimmer: float = _look.shimmer
	if _in_zone > 0.0:
		var over := _look_of(_zone)
		var deep := smoothstep(0.0, 1.0, _in_zone)
		seen = _look.duplicate()
		# The road itself stays as the lap's weather left it.
		for part: String in ["top", "horizon", "curve", "land", "below", "haze", "thick", "over_sky", "sun", "bright", "shine", "disc"]:
			seen[part] = lerp(_look[part], over[part], deep)
		shimmer = maxf(shimmer, over.shimmer * deep)
	var paint: ProceduralSkyMaterial = _sky.sky.sky_material
	paint.sky_top_color = seen.top
	paint.sky_horizon_color = seen.horizon
	paint.ground_horizon_color = seen.land
	paint.ground_bottom_color = seen.below
	paint.sun_angle_max = seen.disc
	paint.sky_curve = seen.curve
	_sky.fog_light_color = seen.haze
	_sky.volumetric_fog_albedo = seen.haze.lerp(Color.WHITE, 0.4)
	_sky.fog_density = seen.thick * haze
	_sky.fog_sky_affect = seen.over_sky
	_sky.fog_aerial_perspective = kind_of(now).get("into_sky", 0.0)
	_sky.ssr_enabled = Settings.of("reflections") and not _is_film() and (_ship.layout.lap().mirrors or maxf(goal.wet, _from.wet if _fade < 1.0 else 0.0) > 0.5)
	_sun.light_color = seen.sun
	_sun.light_energy = seen.bright
	_bright = seen.bright
	_sun.light_specular = seen.shine
	_show_gloss()
	if not _is_ahead():
		RenderingServer.global_shader_parameter_set("ripples", RIPPLES if _ship.layout.lap().scenery == ["reef"] else 0.0)
	if _in_drum:
		_sky.fog_mode = Environment.FOG_MODE_DEPTH
		_sky.fog_depth_begin = SHIP_FAR.x
		_sky.fog_depth_end = SHIP_FAR.y
		_sky.fog_depth_curve = 0.8
		_sky.fog_density = SHIP_HAZE * haze
		_sky.fog_light_color = SHIP_AIR
		_sky.fog_sky_affect = 0.0
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY if seen.disc > 0.0 else DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	for state in STATES:
		for material in _outside:
			material.set_shader_parameter(state, _look[state])
	# What hangs there is gone once the air of a fog bank lies over the sky.
	var open := 1.0 - clampf((seen.over_sky - _look.over_sky) / SkyBodies.GONE, 0.0, 1.0)
	for id: String in _things:
		for thing: Node3D in _things[id]:
			thing.visible = _shown(id) > 0.0
			if thing is FarThing:
				thing.show_sky(_shown(id) * open, paint, seen.haze)
	if _far:
		_far.show_sky(open, paint, seen.haze)
	if _shimmer:
		_shimmer.set_shader_parameter("strength", shimmer)


## Tells the shaders whether things are glossy, and where the sun is, see shaders/gloss.gdshaderinc.
func _show_gloss() -> void:
	var sun := _sun.basis.z.normalized()
	if not _is_ahead():
		RenderingServer.global_shader_parameter_set("gloss", Vector4(sun.x, sun.y, sun.z, 1.0 if Settings.of("reflections") else 0.0))


## As loud as there is of that weather now, and a quarter of it under a roof.
func _sound_out(player: AudioStreamPlayer, what: String) -> void:
	if not player:
		return
	var loud := 0.0
	for id: String in _share:
		loud += _shown(id) * float(kind_of(id).get(what, 0.0))
	player.volume_db = linear_to_db(maxf(loud * lerpf(0.25, 1.0, _amount), 0.0001))
	if player.playing != (loud > 0.0 and not silent):
		player.playing = not player.playing


func _sound(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.bus = "Weather"
	add_child(player)
	return player


func _add_fall(id: String, fall: Dictionary) -> void:
	var paint := ShaderMaterial.new()
	_falls[id] = paint
	_drifts[id] = Vector3.ZERO
	paint.shader = preload("res://shaders/weather_fall.gdshader")
	paint.set_shader_parameter("box", BOX)
	paint.set_shader_parameter("width", fall.width)
	paint.set_shader_parameter("shutter", fall.shutter)
	paint.set_shader_parameter("tint", fall.color)
	paint.set_shader_parameter("round_shape", fall.get("round", 0.0))
	paint.set_shader_parameter("flutter", fall.get("flutter", 0.0))
	paint.set_shader_parameter("shine", fall.get("shine", 1.0))
	paint.set_shader_parameter("glint", fall.get("glint", 0.0))
	paint.set_shader_parameter("nearest", fall.get("nearest", Vector2(1.5, 5.0)))
	paint.set_shader_parameter("longest", fall.get("longest", 1000.0))
	paint.set_shader_parameter("sun", _sun.basis.z)
	var quad := QuadMesh.new()
	quad.material = paint
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = quad
	multi.instance_count = fall.count
	for i in fall.count:
		multi.set_instance_transform(i, Transform3D())
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	_everywhere(id, node)


func _add_shimmer(id: String) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/heat_shimmer.gdshader")
	# Drawn before the flames and embers, which would vanish under it.
	material.render_priority = -100
	var quad := QuadMesh.new()
	quad.material = material
	var node := MeshInstance3D.new()
	node.mesh = quad
	_shimmer = material
	_everywhere(id, node)


## The shaders place these around the camera, so they must never be left out for
## seeming to be somewhere else.
func _everywhere(id: String, node: GeometryInstance3D) -> void:
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_things[id].append(node)


func _process(delta: float) -> void:
	if _on_ring:
		var watched := get_viewport().get_camera_3d()
		if watched:
			var day := RingWorld.day_at(watched.global_position, _ship.layout.lap().drum_radius())
			_sun.light_energy = maxf(_bright * day, 0.01)
			_sky.ambient_light_energy = _ambient * lerpf(RingWorld.NIGHT, 1.0, day)
			_sky.ambient_light_color = RingWorld.LAMPS.lerp(RingWorld.AIR.fill, day)
			if not _is_ahead():
				BouncedLight.daylight(_ship.layout.lap(), day)
	if _in_drum:
		var seen_from := get_viewport().get_camera_3d()
		if seen_from:
			var place := seen_from.global_position
			_sun.basis = Liner.light_at(_ship.layout.up_at(place))
			_show_gloss()
			var deep := Vector2(place.x, _ship.layout.lap().drum_radius() - place.y).length() - _ship.layout.lap().drum_radius()
			_below = lerpf(_below, smoothstep(6.0, 26.0, deep), 1.0 - exp(-9.0 * delta))
			_sun.light_energy = _bright * lerpf(1.0, 0.42, _below)
			_sky.ambient_light_energy = _ambient * lerpf(1.0, 0.7, _below)
			if not _is_ahead():
				BouncedLight.daylight(_ship.layout.lap(), lerpf(1.0, 0.42, _below))
	var under_roof: bool = _ship.layout.piece_at(_ship.s).get("tunnel", false)
	_amount = move_toward(_amount, 0.0 if under_roof else 1.0, delta * 4.0)
	var changed := _follow_zone(delta)
	if _fade < 1.0:
		_fade = minf(_fade + delta / _seconds, 1.0)
		for id: String in _share:
			_share[id] = move_toward(_share[id], float(id == now), delta / _seconds)
		if _fade == 1.0:
			for id: String in _share:
				_share[id] = float(id == now)
		changed = true
	if changed:
		_show_look()
	if _mist:
		_show_mist()
	_move_falls(delta)
	_sound_out(_rain_sound, "rain_sound")
	_sound_out(_wind_sound, "wind_sound")
	if _thunder:
		_storm(delta)


## Weather over part of the lap comes up as the ship nears it, and clears behind it.
## True if there is more or less of it than before.
func _follow_zone(delta: float) -> bool:
	if _zones.is_empty():
		return false
	var was := _in_zone
	var here := _ship.layout.zone_at(_ship.s)
	if here not in _zones:
		here = _ship.layout.zone_at(_ship.s + _ship.velocity.x * Ship.RUSH * _ship.layout.big * ZONE_FADE)
	# One kind has to clear before the next comes up.
	var near: bool = here in _zones and (here == _zone or _in_zone == 0.0)
	if near:
		_zone = here
	_in_zone = move_toward(_in_zone, float(near), delta / ZONE_FADE)
	return _in_zone != was


func _move_falls(delta: float) -> void:
	var seen := _camera.get_global_transform_interpolated()
	var moved := (seen.origin - _eye) / maxf(delta, 0.001)
	_eye = seen.origin
	if moved.length() < JUMP:
		_going = _going.lerp(moved, 1.0 - exp(-14.0 * delta))
	_windy += delta
	for id: String in _falls:
		if _shown(id) == 0.0:
			continue
		var fall: Vector3 = kind_of(id).fall.speed
		var paint: ShaderMaterial = _falls[id]
		# Kept small, as big numbers would make the flakes jitter.
		_drifts[id] = (_drifts[id] + fall * delta).posmod(BOX)
		paint.set_shader_parameter("eye", _eye)
		paint.set_shader_parameter("middle", _eye - seen.basis.z * BOX * 0.3)
		paint.set_shader_parameter("drift", _drifts[id])
		paint.set_shader_parameter("passing", fall - _going)
		var blows: float = lerpf(1.0, Spindrift.gust(_windy), kind_of(id).fall.get("gusts", 0.0))
		paint.set_shader_parameter("amount", _amount * _shown(id) * blows)


## Lightning lights up everything for a moment, and thunder follows it.
func _storm(delta: float) -> void:
	# Only once most of the storm is there.
	if KINDS[now].has("lightning") and _share[now] > 0.6:
		_next_strike -= delta
	if _next_strike <= 0.0:
		_next_strike = randf_range(STRIKES.x, STRIKES.y)
		strike()
	if _thunder_in > 0.0:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			_thunder.pitch_scale = randf_range(0.85, 1.15)
			if not silent:
				_thunder.play()
	var bright := _flash * Settings.share("flash")
	# Lightning far off leaves the sky overhead as it is, and lights the land only a little.
	var near := 0.06 if kind_of(now).has("strikes_at") else 1.0
	_sky.background_energy_multiplier = 1.0 + bright * 9.0 * near
	_sky.fog_light_energy = 1.0 + bright * 4.0 * near
	_flash_light.light_energy = bright * lerpf(0.4, 1.6, near)
	_flash_light.visible = bright > 0.01
	_bolt.visible = bright > 0.01
	_bolt.material_override.albedo_color.a = minf(bright * 1.5, 1.0)
	if near < 1.0 and _bolt.visible:
		# So far off that it goes along with whoever looks.
		var seen_from := get_viewport().get_camera_3d()
		if seen_from:
			_bolt.position = seen_from.get_global_transform_interpolated().origin * Vector3(1, 0, 1)
	for thing: Node3D in _things[now]:
		if thing is FarThing:
			thing.flash(bright)


func _add_lightning() -> void:
	_flash_light = DirectionalLight3D.new()
	_flash_light.light_color = Color(0.75, 0.82, 1.0)
	_flash_light.light_specular = 0.0
	_flash_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_flash_light.visible = false
	add_child(_flash_light)
	_bolt = MeshInstance3D.new()
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.albedo_color = Color(2.2, 2.4, 3.0)
	_bolt.material_override = material
	add_child(_bolt)


## A jagged line from the clouds to the ground, with branches, facing the camera.
func _draw_bolt() -> void:
	var seen := _camera.global_transform
	var ahead := -seen.basis.z
	ahead.y = 0.0
	ahead = (ahead.normalized() if ahead.length() > 0.1 else Vector3.FORWARD).rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var ground := seen.origin + ahead * randf_range(900.0, 1800.0)
	var high := 1000.0
	var thick := 1.0
	var far: Array = kind_of(now).get("strikes_at", [])
	if far:
		var compass: float = far[0] + randf_range(-0.5, 0.5) * far[1]
		for thing: Node3D in _things[now]:
			if thing is FarThing:
				thing.struck = compass
		ahead = FarThing.way_to(compass)
		ground = ahead * far[2]
		high = far[2] * 0.3
		thick = far[2] / 450.0
	var side := ahead.cross(Vector3.UP)
	ground.y = Scenery.CITY_GROUND
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := ground + Vector3.UP * high
	while at.y > ground.y:
		var next := at + Vector3.DOWN * randf_range(35.0, 80.0) + side * randf_range(-45.0, 45.0)
		_add_stroke(mesh, at, next, side * 4.0 * thick)
		if randf() < 0.3:
			var lean := side * randf_range(25.0, 60.0) * (1.0 if randf() < 0.5 else -1.0)
			var tip := next
			for i in 3:
				var on := tip + lean * randf_range(0.6, 1.4) + Vector3.DOWN * randf_range(20.0, 60.0)
				_add_stroke(mesh, tip, on, side * (2.2 - i * 0.6) * thick)
				tip = on
		at = next
	_bolt.mesh = mesh.commit()
	_bolt.position = Vector3.ZERO
	_flash_light.basis = Basis.looking_at(Vector3.DOWN * 0.9 - ahead * 0.5, ahead)


func _add_stroke(mesh: SurfaceTool, from: Vector3, to: Vector3, half: Vector3) -> void:
	for corner: Vector3 in [from - half, from + half, to + half, from - half, to + half, to - half]:
		mesh.add_vertex(corner)


func strike() -> void:
	_draw_bolt()
	var tween := create_tween()
	for peak: float in [1.0, 0.25, 0.8, 0.0]:
		tween.tween_property(self, "_flash", peak, 0.05 if peak > 0.5 else 0.12 if peak > 0.0 else 0.5)
	_thunder_in = randf_range(0.4, 2.0)
	_thunder.volume_db = linear_to_db(randf_range(0.6, 1.0))
