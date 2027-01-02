class_name TrackLayout
extends RefCounted
## The shape of a track: a closed ribbon worked out from a list of segments.
##
## Positions on the track are given as s (metres along the centre line),
## x (metres to the right of it) and h (metres above the road).
##
## Segment fields (all optional except length):
##   type      "straight", "turn", "hill", "loop", "corkscrew", "flip", "drop" or "stairs"
##             (the label; "loop" also adds the 360 and "corkscrew" the rolls). A flip rolls
##             half over, runs on upside down, and rolls back
##   wall      true for a flip that only rolls a quarter over: the road runs on as a wall,
##             with its lower edge as high as the road was
##   length    metres
##   auto      the game works out this straight's length so the track closes (needs two);
##             tracks from the editor have none, as it keeps every length right itself
##   turn      degrees, right is positive
##   bank      degrees of lean into the turn, or away from it if negative. Without a
##             turn, positive leans to the right. At 90 the road stands on its edge and
##             carries the ship round without steering
##   true_lean true where the road leans over by itself, so that its bends push a ship straight
##             down and never to the side: any ship gets round without steering
##   hill      metres up (or down, if negative) and back again
##   rise      metres of lasting height change; these should add up to 0
##   layer     which level the piece is on: 0 is the ground, 1 is one road up
##   layer_set true if that level was picked by hand, so the editor leaves it be
##   climb     metres of height change that lead to a layer. The editor works it out
##   hop       for a straight: metres from its start to a small jump, which takes it
##             over a road that crosses below. The editor works it out
##   dip       a hollow that takes the road under such a jump: [metres from the
##             piece's start to its lowest point, how deep, how long]. The editor
##             works it out
##   drift     metres a loop moves sideways, so its exit misses its entry
##   rolls     how often a corkscrew rolls all the way over, right is positive. After half
##             a roll the road goes on upside down, 60 m higher, until another half. After
##             a quarter it goes on as a wall. Over the lap they add up to whole rolls
##   still     true for a corkscrew that rolls over on the spot, round the road's middle, and
##             doesn't wind up or down. Nothing to steer against, so it suits a wall before a
##             corner that goes all the way round something
##   fall      metres a drop or the stairs go down. A drop with a negative one goes up
##   steep     degrees a drop tips over by, 90 for straight down
##   steps     how many falls the stairs are made of
##   humps     how many times a hill goes up and down again, like waves
##   tunnel    true to roof it over
##   big       true, with `tunnel`, for one as large as a ship's hull, which it may be: see
##             BigTunnel. Where another road is too close it is a usual one
##   under     true, with `tunnel` and `big`, for one under the ground: see Underground
##   pipe      true for a tube that ships can ride all the way round. Pieces next to each
##             other that have it are one long pipe, which opens up into road at its ends
##   glass     true for a pipe that can be seen through, and on other road for a floor of glass
##   ground    true where the road and its walls fade out, and ships race over the ground
##             of the scenery between low banks. Not for loops, jumps and the like
##   weather   weather that hangs over this piece only, such as "fog_bank" or
##             "embers": see Weather.ZONES. Not under a roof
##   scenery   the kind of scenery that starts at this piece, one of the track's own. It
##             goes on until another piece names one. Without any, the kinds take turns
##   recharge  "left" or "right" for an energy strip on that side
##   open      true to leave the walls off, so ships can fall over the edge
##   strip, strip_of, barrier, crowd   what makes a race track of it: a run-off strip, a wall
##             and an audience, each on the "left", the "right" or on "both" sides. See Venue
##   rail      where a roller coaster runs beside this piece: "left", "right", "over", "under"
##             or "weave", see CoasterWay. With it on any piece the rail goes round the lap
##   wheel     true for a Ferris wheel that the road goes through, in the scenery "park"
##   paths     for a split: two or more lists of segments to choose from. They all
##             start and end at the same place, and the first is the one the lap's
##             distance goes by. The first and last piece of each stay level, as
##             the roads run into each other there.
##
## Beside the segments, a map can have `roof_strips`: energy strips along the roof of its
## pipes, each as [which pipe of the lap, 1 being the first, and from where to where in
## metres from the pipe's start]. They aren't part of the segments, as best times, ghosts
## and what the racers have learned all go by those. A map with `no_hazards` never has any.
## `hazards` are those placed by hand, see PlacedHazards, and they are kept apart for the same reason.

const STEP := 3.0
## What a track that somebody sends may have at most: pieces, and metres in one of them and
## in all.
const MOST_PIECES := 1000
const LONGEST_PIECE := 20000.0
const FARTHEST := 100000.0
## Without auto straights, how far the end may miss the start and still be joined.
const JOIN_GAP := 3.0
## Jumps, by size: how steep the ramp and the landing are (degrees), the length of the
## ramp's curve, the gap and the landing's curve (metres), and how fast a ship has to
## leave the ramp where gravity is normal (m/s). That is the same for a size on every map.
## The massive one asks for a little less than the slowest ship there could be gets to
## one with at its top speed, and the others for as much less as they always did.
const JUMPS := {
	"small": {"name": "Small jump", "launch": 9.0, "land": 5.0, "ramp": 60.0, "gap": 150.0, "out": 60.0, "speed": 55.5},
	"medium": {"name": "Medium jump", "launch": 13.0, "land": 17.0, "ramp": 90.0, "gap": 285.0, "out": 100.0, "speed": 74.0},
	"large": {"name": "Large jump", "launch": 20.0, "land": 14.0, "ramp": 140.0, "gap": 450.0, "out": 150.0, "speed": 92.5},
	"massive": {"name": "Massive jump", "launch": 26.0, "land": 32.0, "ramp": 210.0, "gap": 780.0, "out": 240.0, "speed": 111.0},
}
## How far before a jump run_up() starts, its steps along the road (m), the share of what
## a corner allows that it is taken with, and the share of the speed worked out like that
## which ships really get to a jump with. Measured with racers on the game's own maps.
const RUN_UP := 2400.0
## A ship that comes back after a wreck: how fast it goes (m/s), how far past a gap it is put
## (m), how far ahead it looks for a jump (m), and how much more than that takes it gets.
const BACK_SPEED := 60.0
const BACK_PAST := 12.0
const BACK_LOOKS := 900.0
const BACK_SPARE := 1.2
const RUN_STEP := 8.0
const CAREFUL := 0.7
const REALLY := 0.95
## How far to the side a neighbouring path is once it no longer matters.
const FAR := 99.0
## The starting grid: rows of four, each ship a bit further back than the last.
const GRID_PLACES := 32
const GRID_ACROSS := 4
const GRID_FIRST := 8.0
const GRID_STEP := 3.0
const GRID_SPACING := 13.0
## Metres over which the road leans over into a corner, and comes level again. What the
## corner itself has no room for comes off the straights beside it.
const LEAN_OVER := 160.0
## Metres of that for each metre the middle of the road goes up by it, at the least.
const LEAN_RAMP := 6.0
## Metres before the start line and after it that such a lean stays out of.
const GRID_LEVEL := 115.0
## Metres of the curve that a drop of 90 degrees tips over in, and levels out in.
const TIP := 130.0
## The gap of one of the stairs: metres for each metre it falls, and the least and the most.
const STAIR_GAP := Vector3(5.0, 45.0, 100.0)
## Metres of road for each half roll of a flip, and the least it needs altogether.
const HALF_ROLL := 340.0
const QUARTER_ROLL := 240.0
## Where two pieces lean the same way, the road goes over from one lean to the other in this share
## of the shorter one on either side of the joint, and in no more than so many metres.
const LEANS_ON := Vector2(0.45, 200.0)
## For `true_lean`: over how far the lean is spread each way, and the bend (m) that weighs as much
## on a ship as standing still does.
const LEANS_OVER := 90.0
const LEAN_WEIGHT := 1500.0
const LEAST_FLIP := 900.0
## How wide a pipe is from its middle, and metres in which the road closes to one.
const PIPE := 22.0
const PIPE_CLOSES := 280.0
## Metres in which the road fades out into the ground.
const GROUND_FADES := 200.0
## Closer than this and two paths have no room for full walls between them.
const NEAR := Track.ROAD_HALF_WIDTH + 7.1
## Straight road at the landing's own angle, at the least.
const LANDING := 25.0
## A turn is a super tight one if a ship has to slow down to less than half its top speed for
## it, and it goes round by so many degrees: square corners. One that goes round further than
## that has no corner to cut, so it counts from a little more speed on: hairpins and 180s.
## `bend` is how sharp the road is at its sharpest (1/radius), on a road as long as ships think
## it is. At 0.0119 a ship in a full drift holds 107 m/s, and it tops out at 215.
const SQUARE := {"bend": 0.0119, "degrees": 75.0}
const HAIRPIN := {"bend": 0.0098, "degrees": 110.0}
## From where to where a turn is one, by the same measure, and the steps it is looked for in (m).
const TURNS_FROM := 0.0025
const TURN_STEP := 6.0
## Going round by so many degrees makes it a bend that a driver sees as one.
const BEND_DEGREES := 15.0
## One that goes round this far is a long curve that swings back over itself and no corner, so an
## arrow would promise a hard turn that never comes.
const ROUND := 200.0
const DEFAULT_PATH := "res://tracks/game/track_01.json"
## What a track does where its road crosses itself: one road goes over the other,
## the earlier one jumps over the later one, or they cross on the same ground.
const CROSSINGS := ["stack", "jump", "flat"]

## The track the race and the editor open. Kept between scenes.
static var current_path := DEFAULT_PATH
## True while test-driving from the track editor.
static var from_editor := false
static var _shapes := {}
## The loader works out maps in the background.
static var _shapes_lock := Mutex.new()

var track_name := ""
## Every track is raced on this many times as long as its file says, and as wide as ever.
const LONGER := 3.1
## How much bigger the track is than the road the ships think they are on: they read every length
## along it that much shorter, and so cover that much more ground.
var big := 1.0
## How hard it is, from 1 to 10, for the lists of maps. 0 is not known.
var difficulty := 0.0
## One of Weather.KINDS.
var weather := "clear"
## Other weather from a later lap on: {3: "storm"}.
var weather_on_lap := {}
## Some of Scenery.KINDS, in the order they come along the lap.
var scenery: Array = ["city"]
## Scenery that was placed by hand, one text for each thing (see Scenery.prop_as_text), or
## null for a track whose scenery the game places.
var props: Variant = null
## The most things that may be placed, and the longest text for one.
const MOST_PROPS := 2500
const LONGEST_PROP := 90
## Energy strips on the roofs of pipes, as the file has them: see at the top.
var roof_strips: Array = []
## Hazards that were placed by hand, one text for each (see PlacedHazards), or null for a map of
## the game, where they come by themselves. A track from the editor only has the ones placed on it.
var hazards: Variant = null
## The most hazards that may be placed, and the longest text for one.
const MOST_HAZARDS := 24
const LONGEST_HAZARD := 60
## True for a track that never has hazards, such as a speedway.
var no_hazards := false
## The lap runs round the inside of a ship that is a drum, as wide across as twice `radius` (in
## the file's metres), and goes round it `turns` times: 1 or 0. Up is towards the middle of the
## drum everywhere. The pieces are laid on flat ground as ever and that is then rolled up, so
## with 1 the last piece has to end where the first one starts and one time round to the right.
## With `along` it is a ring world (RingWorld) and the lap runs the other way: the start straight
## goes round the ring, so with 1 the last piece ends one time round straight ahead.
## Empty for every other track.
var drum := {}
## The same while the track is in the editor, where the lap is drawn on flat ground.
var drum_later := {}
const MOST_ROOF_STRIPS := 50
## One of CROSSINGS.
var crossings := "stack"
## Whether the road keeps leaning where two pieces that lean the same way meet, and doesn't come
## level in between. Every track from the editor has it. The maps from before it was there keep
## the road they have.
var even_leans := true
## Where the lap crosses itself on the flat, if `crossings` lets it: for each,
## {a, b: how far along the lap the two roads meet, turn: how far to the right of
## the first one the second one points (radians), reach: how far from the middle
## the walls may be missing}.
var flats: Array[Dictionary] = []
## How far the end was from the start before they were joined.
var end_miss := Vector3.ZERO
var segments: Array = []
## Solved lengths and the start distance of each segment.
var seg_length := PackedFloat64Array()
var seg_start := PackedFloat64Array()
var length := 0.0
## The segments with each split swapped for its first path, which is what the
## road is made of.
var pieces: Array = []
var piece_length := PackedFloat64Array()
var piece_start := PackedFloat64Array()
## Every path of each split, by the split's place in the list.
var splits := {}
## For a path of a split: the lap it belongs to, where on it the split starts and
## ends, and its place among the paths.
var parent: TrackLayout
var from_s := 0.0
var to_s := 0.0
var way := 0
## Its split's place in the lap's list.
var split := -1
## This path can't be driven: it doesn't reach the end of the split, never gets
## clear of the others, or isn't level with them where they part.
var blocked := false
## Problems that stop the track from closing. Empty means it can be raced.
var errors: PackedStringArray = []
## The light that comes back off this map, see BouncedLight.
var bounced := []
## How the road shines along it, and whether it is a mirror anywhere, see RoadShine.
var shines := PackedVector4Array()
var mirrors := false
## The end doesn't meet the start.
var loose := false

## By piece: how far over the road is as it begins, from the corkscrews before it (radians).
var _rolled := PackedFloat64Array()
## Where there are pipes, as (from, to).
var _pipes: Array[Vector2] = []
## Where an energy strip runs along the roof of one, as (from, to).
var _roofs: Array[Vector2] = []
## Where the road is the scenery's own ground, as (from, to).
var _grounds: Array[Vector2] = []
## Where there are big tunnels, once somebody has asked.
var _bigs: Array[Vector2] = []
var _bigs_known := false
## What stands beside the road like at a race track, once somebody has asked, see Venue.
var _venue := {}
var _venue_known := false
## How high the land is at a place, once it has been built: see Scenery.ground_at.
var ground := Callable()
## Where its great waterfalls stand, once somebody has asked, see GreatFalls.
var _falls: Array[Dictionary] = []
var _falls_known := false
var _lode := {}
var _lode_known := false
## The same for its mountains of acid pools, see AcidPools.
var _pools: Array[Dictionary] = []
var _pools_known := false
## The way of its roller coaster, once somebody has asked, see CoasterWay.
var _coaster: CoasterWay
var _coaster_known := false
## The super tight turns, once somebody asks.
var _tight: Array[Dictionary] = []
var _bends: Array[Dictionary] = []
var _marked: Array[Dictionary] = []
var _rolls: Array[Vector2] = []
var _tight_known := false
## By piece: how far its lean reaches into the one before it and the one after it, and how far into
## itself it takes until it is all there, and from its end on until it isn't any more.
var _leans := PackedVector2Array()
var _leans_in := PackedVector2Array()
## By piece: how many metres the middle of the road goes up as it leans over, and as it
## comes level again.
var _lifts := PackedVector2Array()
## The same for all the pieces before each one, added up.
var _lifted := PackedFloat64Array([0.0])
var _pos := PackedVector3Array()
var _basis: Array[Basis] = []
var _turn_curve := PackedFloat32Array()
var _pitch_curve := PackedFloat32Array()
var _ds := STEP
## How far left and right it is to the line where the next path takes over.
var _left := PackedFloat32Array()
var _right := PackedFloat32Array()


## Whether what somebody sent is a track, and not one that would take forever to build.
static func is_track(data: Variant) -> bool:
	if not data is Dictionary or not data.get("segments") is Array or not data.get("name", "") is String or not data.get("scenery", []) is Array or not data.get("weather_on_lap", {}) is Dictionary:
		return false
	for kind: Variant in [data.get("weather", "clear")] + data.get("weather_on_lap", {}).values():
		if not Weather.KINDS.has(kind):
			return false
	if data.has("props"):
		if not data.props is Array or data.props.size() > MOST_PROPS:
			return false
		for prop: Variant in data.props:
			if not prop is String or prop.length() > LONGEST_PROP:
				return false
	if data.has("hazards") and not (data.hazards is Array and data.hazards.size() <= MOST_HAZARDS and data.hazards.all(_is_hazard)):
		return false
	if data.has("drum") and not _is_drum(data.drum):
		return false
	var roof_ones: Variant = data.get("roof_strips", [])
	if not roof_ones is Array or roof_ones.size() > MOST_ROOF_STRIPS or not roof_ones.all(_is_roof_strip):
		return false
	var pieces: Array = data.segments.duplicate()
	var far := 0.0
	var i := 0
	while i < pieces.size():
		if not pieces[i] is Dictionary or pieces.size() > MOST_PIECES:
			return false
		if pieces[i].has("weather") and not (pieces[i].weather is String and Weather.is_zone(pieces[i].weather)):
			return false
		for what: String in pieces[i]:
			var value: Variant = pieces[i][what]
			if what == "paths" and value is Array:
				for path: Variant in value:
					if not path is Array:
						return false
					pieces.append_array(path)
			elif value is float or value is Array:
				for number: Variant in value if value is Array else [value]:
					if not number is float or not absf(number) <= LONGEST_PIECE:
						return false
			elif not value is String and not value is bool:
				return false
		if pieces[i].has("length"):
			if not pieces[i].length is float:
				return false
			far += pieces[i].length
		i += 1
	return far <= FARTHEST


static func _is_hazard(what: Variant) -> bool:
	return what is String and what.length() <= LONGEST_HAZARD and not PlacedHazards.from_text(what).is_empty()


static func _is_drum(what: Variant) -> bool:
	return what is Dictionary and what.get("radius") is float and what.radius >= 150.0 and what.radius <= 3000.0 and what.get("turns") is float and what.turns in [0.0, 1.0, 2.0, 3.0] and what.get("along", false) is bool


static func _is_roof_strip(strip: Variant) -> bool:
	return strip is Array and strip.size() == 3 and strip.all(func(number: Variant) -> bool: return (number is float or number is int) and absf(number) <= FARTHEST)


## `as_drawn` is for the track editor, which shows a track in the size its file has.
static func load_file(path: String, as_drawn := false) -> TrackLayout:
	var layout := TrackLayout.new()
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		layout.track_name = data.get("name", "")
		# What somebody has put up by hand goes along, see PlacedScenery.
		layout.big = 1.0 if as_drawn else LONGER
		if data.get("big") is float and not as_drawn:
			layout.big = clampf(data.big, 1.0, 6.0)
		var hard: Variant = data.get("difficulty")
		layout.difficulty = clampf(hard, 0.0, 10.0) if hard is float or hard is int else 0.0
		layout.weather = data.get("weather", "clear")
		# A file can only have text for keys.
		for lap: String in data.get("weather_on_lap", {}):
			layout.weather_on_lap[lap.to_int()] = data.weather_on_lap[lap]
		layout.scenery = Scenery.kinds_of(data.get("scenery", []))
		if data.get("props") is Array:
			layout.props = data.props
		if data.get("hazards") is Array:
			layout.hazards = data.hazards.filter(_is_hazard).slice(0, MOST_HAZARDS)
		elif layout.difficulty <= 0.0:
			# Only the game's own maps say how hard they are. This one is from the editor, from
			# before hazards could be placed there, and nobody has placed any.
			layout.hazards = []
		if data.get("roof_strips") is Array:
			layout.roof_strips = data.roof_strips.filter(_is_roof_strip)
		layout.no_hazards = data.get("no_hazards") is bool and data.no_hazards
		if _is_drum(data.get("drum")):
			if as_drawn and data.drum.turns == 0.0:
				layout.drum_later = data.drum
			else:
				layout.drum = data.drum
			layout.no_hazards = true
		layout.even_leans = as_drawn or data.get("even_leans") is bool and data.even_leans
		layout.crossings = data.get("crossings", "stack") if data.get("crossings", "stack") in CROSSINGS else "stack"
		layout.segments = data.get("segments", [])
	else:
		push_error("Could not read track file: " + path)
	layout.rebuild()
	return layout


## The same track in the size its file has.
func as_drawn() -> TrackLayout:
	var drawn := TrackLayout.new()
	drawn.scenery = scenery
	drawn.crossings = crossings
	drawn.even_leans = even_leans
	drawn.roof_strips = roof_strips
	drawn.drum = drum
	drawn.segments = segments.duplicate(true)
	drawn.rebuild()
	return drawn


func save_file(path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := {"name": track_name, "weather": weather, "weather_on_lap": weather_on_lap, "scenery": scenery, "crossings": crossings, "segments": segments}
	if props != null:
		data["props"] = props
	if hazards != null:
		data["hazards"] = hazards
	if not roof_strips.is_empty():
		data["roof_strips"] = roof_strips
	if no_hazards:
		data["no_hazards"] = true
	if drum or drum_later:
		data["drum"] = drum if drum else drum_later
	if difficulty > 0.0:
		data["difficulty"] = difficulty
	if even_leans:
		data["even_leans"] = true
	file.store_string(JSON.stringify(data, "\t", false))
	return OK


## Tells apart the versions of a map: another number for every change to its road.
func shape() -> String:
	return str((JSON.stringify(segments) + ("" if big == 1.0 else str(big)) + (JSON.stringify(drum) if drum else "") + ("even" if _has_even_leans() else "")).hash())


func total_turn() -> float:
	var sum := 0.0
	for seg in segments:
		sum += seg.get("turn", 0.0)
	return sum


func rebuild() -> void:
	errors.clear()
	_bigs.clear()
	_bigs_known = false
	_venue_known = false
	_falls_known = false
	_lode_known = false
	_pools_known = false
	_coaster_known = false
	_tight_known = false
	seg_length.clear()
	if segments.is_empty():
		segments = [{"type": "straight", "length": 200.0}]
	var autos: Array[int] = []
	for i in segments.size():
		seg_length.append(maxf(segments[i].get("length", 100.0), 10.0))
		if segments[i].get("auto", false):
			autos.append(i)
	_solve_auto_lengths(autos)

	_lay_out()
	var end := _integrate() - _once_round()
	end_miss = end
	var miss := Vector2(end.x, end.z).length()
	if errors.is_empty() and miss > JOIN_GAP:
		errors.append("The end misses the start by %d m." % ceili(miss))
	loose = not errors.is_empty()
	if errors.is_empty():
		_close_gap(end)
	if drum:
		if segments.any(func(seg: Dictionary) -> bool: return seg.has("paths")):
			errors.append("Splits don't work inside a drum.")
			loose = true
		_roll_up()
	_build_frames()
	splits.clear()
	for i in segments.size():
		if segments[i].has("paths") and not drum:
			_build_split(i)
	if big != 1.0:
		_grow()
	for i: int in splits:
		for path: TrackLayout in splits[i]:
			path._find_seams(splits[i])
	_find_roofs()
	_find_flats()
	_check_rolls()


## The lap this is a path of, or this itself.
func lap() -> TrackLayout:
	return parent if parent else self


## Every stretch of road: the lap itself, and the other paths through its splits.
func roads() -> Array[TrackLayout]:
	var all: Array[TrackLayout] = [self]
	for i: int in splits:
		all.append_array(splits[i].slice(1))
	return all


func _build_split(index: int) -> void:
	var all: Array[TrackLayout] = []
	for list: Array in segments[index].paths:
		var path := TrackLayout.new()
		path.parent = self
		path.big = big
		path.even_leans = even_leans
		path.split = index
		path.way = all.size()
		path.segments = list
		path.from_s = seg_start[index]
		path.to_s = seg_start[index] + seg_length[index]
		for seg: Dictionary in list:
			path.seg_length.append(maxf(seg.get("length", 100.0), 10.0))
		path._lay_out()
		var goal := frame_at(path.to_s)
		var miss := path._integrate() - goal.origin
		if miss.length() > JOIN_GAP * 2.0:
			errors.append("Path %d of the split misses its end by %d m." % [path.way + 1, ceili(miss.length())])
			path.blocked = true
		for k in path._pos.size():
			path._pos[k] -= miss * smoothstep(0.0, 1.0, float(k) / (path._pos.size() - 1))
		path._build_frames()
		all.append(path)
	splits[index] = all


## Makes all of it bigger, now that it is laid out. Only what goes across the road stays.
func _grow() -> void:
	var all: Array[TrackLayout] = [self]
	for i: int in splits:
		all.append_array(splits[i])
	for one in all:
		for list: PackedFloat64Array in [one.seg_length, one.seg_start, one.piece_length, one.piece_start]:
			for i in list.size():
				list[i] *= big
		for i in one._pos.size():
			one._pos[i] *= big
			one._turn_curve[i] /= big
			one._pitch_curve[i] /= big
		for part in one._pipes.size():
			one._pipes[part] *= big
		for part in one._grounds.size():
			one._grounds[part] *= big
		one.length *= big
		one._ds *= big
		one.from_s *= big
		one.to_s *= big


## Where the lines are that divide this path from the others near both ends,
## halfway between the two roads.
func _find_seams(all: Array[TrackLayout]) -> void:
	var n := _pos.size()
	_left.resize(n)
	_right.resize(n)
	_left.fill(FAR)
	_right.fill(FAR)
	for other in all:
		if other == self:
			continue
		for at_end in [false, true]:
			var found := []
			var side := 0.0
			for i in n:
				var k := n - 1 - i if at_end else i
				var s := k * _ds
				var there := other.locate(_pos[k], other.length - (length - s) if at_end else s, -_basis[k].z)
				var frame := other.frame_at(there.x)
				var aside := (frame.origin - _pos[k]).dot(_basis[k].x)
				var along := clampf(frame.basis.z.dot(_basis[k].z), 0.0, 1.0)
				var seam := aside * along / (1.0 + along)
				side = signf(seam) if absf(seam) > 0.05 else side
				found.append([k, absf(seam)])
				if absf(seam) > NEAR:
					break
				# Where the roads share their surface, it has to be at one height.
				var step := (_pos[k] + _basis[k].x * seam - frame.origin + frame.basis.x * seam).dot(_basis[k].y)
				if absf(seam) < Track.ROAD_HALF_WIDTH and (absf(step) > 1.0 or gap_at(s) != Vector2.ZERO):
					blocked = true
			blocked = blocked or found.size() == n
			for spot: Array in found:
				var line := _left if side < 0.0 else _right
				line[spot[0]] = minf(line[spot[0]], spot[1])
				if side < 0.0:
					_left = line
				else:
					_right = line


## Where a place in the world is on this road, as (distance along it, metres to
## the right), looking near `guess`. With `across`, "beside" is measured along
## that line of sight instead of along the road.
func locate(place: Vector3, guess: float, across := Vector3.ZERO) -> Vector2:
	var s := guess
	for i in 4:
		var frame := frame_at(s)
		var way_on := -frame.basis.z if across == Vector3.ZERO else across
		s += (place - frame.origin).dot(way_on) / maxf(way_on.dot(-frame.basis.z), 0.3)
	return Vector2(s, (place - frame_at(s).origin).dot(frame_at(s).basis.x))


## How far it is from the middle to the line where the next path takes over, on
## the side that x is on. FAR if there is none.
func seam_at(s: float, x: float) -> float:
	if parent:
		if s < 0.0 or s > length:
			return FAR
		return _blend(_left if x < 0.0 else _right, s / _ds)
	if splits.is_empty():
		return FAR
	var first := own_way(s)
	return first.seam_at(fposmod(s, length) - first.from_s, x) if first else FAR


## One of the roads: the lap (split -1), or a path of one of its splits.
func road(of_split: int, of_way: int) -> TrackLayout:
	return splits[of_split][of_way] if of_split >= 0 else self


## The piece a spot is on, as (split, path, place in that road's list).
func piece_spot(s: float) -> Vector3i:
	var path := own_way(s)
	if path == null:
		return Vector3i(-1, 0, segment_index(s))
	return Vector3i(path.split, path.way, path.segment_index(s if parent else fposmod(s, length) - path.from_s))


## Whether the paths of a split can't be like this, as one is blocked or two of
## them touch.
func is_blocked(index: int, clearance: float) -> bool:
	var group: Array = splits[index]
	for i in group.size():
		if group[i].blocked:
			return true
		for other in range(i + 1, group.size()):
			if not group[i]._meets(group[other], clearance).is_empty():
				return true
	return false


func _blend(values: PackedFloat32Array, f: float) -> float:
	var i := clampi(int(f), 0, values.size() - 1)
	return lerpf(values[i], values[mini(i + 1, values.size() - 1)], clampf(f - i, 0.0, 1.0))


## The path of a split that a spot is on, or null outside of splits.
func own_way(s: float) -> TrackLayout:
	if parent:
		return self
	var group: Array = splits.get(segment_index(s), [])
	return null if group.is_empty() else group[0]


## The road beside this one at a spot in a split, for a ship that has crossed over
## to it: {road, s, x}, or {} if this one is still the nearest.
func neighbour(s: float, x: float) -> Dictionary:
	var mine := own_way(s)
	if mine == null:
		return {}
	var here := s if parent else fposmod(s, length) - mine.from_s
	var place := point(s, x, 0.0)
	var best := {}
	var nearest := absf(x)
	var lap := parent if parent else self
	for other: TrackLayout in lap.splits[mine.split]:
		if other == mine:
			continue
		var spot := other.locate(place, here if here < mine.length / 2.0 else other.length - (mine.length - here))
		if absf(spot.y) < nearest and spot.x > 0.0 and spot.x < other.length:
			nearest = absf(spot.y)
			best = {"road": other, "s": spot.x, "x": spot.y}
			if other.way == 0:
				best = {"road": lap, "s": spot.x + other.from_s, "x": spot.y}
	return best


## Works out where each segment and piece starts.
func _lay_out() -> void:
	seg_start.clear()
	pieces.clear()
	piece_length.clear()
	piece_start.clear()
	length = 0.0
	for i in segments.size():
		seg_start.append(length)
		if segments[i].has("paths"):
			# The lap runs through the first path of a split.
			var list: Array = segments[i].paths[0]
			for k in list.size():
				_add_road(_kept_level(list[k]) if k == 0 or k == list.size() - 1 else list[k], maxf(list[k].get("length", 100.0), 10.0))
			seg_length[i] = length - seg_start[i]
		else:
			var at_end := parent and (i == 0 or i == segments.size() - 1)
			_add_road(_kept_level(segments[i]) if at_end else segments[i], seg_length[i])
	_spread_leans()


## Adds the road of one piece of the track. A straight with a jump in it is three
## pieces of road: the straight up to the jump, the jump, and the rest of it. Stairs are
## one piece for each fall.
func _add_road(seg: Dictionary, size: float) -> void:
	if seg.get("type", "") == "stairs":
		var steps := clampi(int(seg.get("steps", 4)), 1, 40)
		for k in steps:
			var step := seg.duplicate()
			step.merge({"type": "jump", "size": "step", "fall": seg.get("fall", 40.0) / steps, "length": size / steps}, true)
			_add_piece(step, size / steps)
		return
	if seg.get("type", "") == "flip":
		for part in flip_parts(seg, size):
			_add_piece(part, part.length)
		return
	var over := hop_piece()
	var before: float = seg.get("hop", -1.0)
	var after: float = size - before - over.length
	if before < 0.0 or after < -0.5 or seg.get("type", "") != "straight":
		_add_piece(seg, size)
		return
	if seg.get("open", false):
		over["open"] = true
	if seg.has("weather"):
		over["weather"] = seg.weather
	var parts := [before if before > 0.5 else 0.0, after if after > 0.5 else 0.0]
	for k in 2:
		if k == 1:
			_add_piece(over, size - parts[0] - parts[1])
		if parts[k] > 0.0:
			var plain := seg.duplicate()
			plain.erase("hop")
			# What the whole straight climbs is shared out over the road beside the jump.
			for key: String in ["rise", "climb"]:
				if plain.get(key, 0.0) != 0.0:
					plain[key] = plain[key] * parts[k] / (parts[0] + parts[1])
			_add_piece(plain, parts[k])


## The three pieces that a flip is made of.
static func flip_parts(seg: Dictionary, size: float) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var wall: bool = seg.get("wall", false)
	var roll := minf(QUARTER_ROLL if wall else HALF_ROLL, size * 0.4)
	var way := signf(seg.get("rolls", 1.0))
	for k in 3:
		var part := seg.duplicate()
		part["type"] = "straight" if k == 1 else "corkscrew"
		part["length"] = size - roll * 2.0 if k == 1 else roll
		# A wall comes back the way it went, and upside down goes on round.
		part["rolls"] = (0.25 if k == 0 else -0.25) * way if wall else 0.5 * way
		if k == 1:
			part.erase("rolls")
		parts.append(part)
	return parts


func _add_piece(piece: Dictionary, size: float) -> void:
	if piece.get("pipe", false):
		piece = piece.duplicate()
		piece["tunnel"] = true
	pieces.append(piece)
	piece_length.append(size)
	piece_start.append(length)
	length += size


## A piece as it can be where paths meet: with nothing that lifts or tilts it.
static func level(seg: Dictionary) -> Dictionary:
	seg = seg.duplicate()
	for key in ["hill", "humps", "rise", "climb", "bank", "true_lean", "tunnel", "big", "under", "pipe", "ground", "hop", "dip"]:
		seg.erase(key)
	return seg


## The same, for the road itself: the corner next to it can't lean into it either.
static func _kept_level(seg: Dictionary) -> Dictionary:
	return level(seg).merged({"kept_level": true})


## Works out where the road leans and what that does to its height. On the level the
## inside of a corner stays as high as the straight, and only the outside goes up and
## comes down again. Where a corner climbs, the outside goes up first and the inside
## follows as the road comes level, so that neither goes up and down on the way. What
## the lean can't climb by itself is spread over the corner (see _slope).
func _spread_leans() -> void:
	_leans.clear()
	_leans_in.clear()
	_lifts.clear()
	_lifted = PackedFloat64Array([0.0])
	_rolled = PackedFloat64Array([0.0])
	_pipes.clear()
	_grounds.clear()
	for i in pieces.size():
		_rolled.append(_rolled[i] + (roll_at(pieces[i], 1.0) if pieces[i].get("type", "") == "corkscrew" else 0.0))
		if pieces[i].get("pipe", false):
			_join_on(_pipes, i)
		elif pieces[i].get("ground", false) and not parent and not pieces[i].get("tunnel", false) and not keeps_shape(pieces[i]):
			_join_on(_grounds, i)
	for i in pieces.size():
		var reach := Vector2.ZERO
		if pieces[i].get("turn", 0.0) and pieces[i].get("bank", 0.0):
			var wanted := maxf(LEAN_OVER - 0.3 * piece_length[i], 0.0)
			reach = Vector2(minf(wanted, _room_for_lean(i - 1, false)), minf(wanted, _room_for_lean(i + 1, true)))
		var within := Vector2.ONE * 0.3 * piece_length[i]
		var on := Vector2(_leans_on(i - 1), _leans_on(i))
		for side in 2:
			if on[side]:
				reach[side] = on[side]
				within[side] = on[side]
		_leans.append(reach)
		_leans_in.append(within)
		var most := Track.ROAD_HALF_WIDTH * absf(sin(deg_to_rad(pieces[i].get("bank", 0.0)))) if _upright(i) > 0.5 else 0.0
		# A steep lean in a short corner would be a ramp, so there it stays nearer the middle.
		for side in 2:
			if not on[side]:
				most = minf(most, (reach[side] + within[side]) / LEAN_RAMP)
		var up: float = pieces[i].get("rise", 0.0) + pieces[i].get("climb", 0.0)
		# Where it goes on leaning, the whole road climbs as one.
		if on.y or up < 0.0 and not on.x:
			_lifts.append(Vector2(most if on.x else clampf(up + most, -most, most), -most))
		else:
			_lifts.append(Vector2(most, clampf(up - most, -most, most)))
		_lifted.append(_lifted[i] + _lifts[i].x + _lifts[i].y)


## How far on either side of the joint after a piece the road goes over from its lean to that of
## the next, or 0 where it comes level in between.
func _leans_on(index: int) -> float:
	if not even_leans or index < 0 or index >= pieces.size() - 1:
		return 0.0
	var side := 0.0
	for i: int in [index, index + 1]:
		var seg := pieces[i] as Dictionary
		if seg.get("bank", 0.0) == 0.0 or seg.get("true_lean", false) or keeps_shape(seg) or _upright(i) == 0.0:
			return 0.0
		var to := signf(seg.bank) * (signf(seg.get("turn", 0.0)) if seg.get("turn", 0.0) else 1.0) * _upright(i)
		if side and to != side:
			return 0.0
		side = to
	return minf(minf(piece_length[index], piece_length[index + 1]) * LEANS_ON.x, LEANS_ON.y)


func _has_even_leans() -> bool:
	return range(pieces.size()).any(func(i: int) -> bool: return _leans_on(i) > 0.0)


## Adds a piece to the stretches of its sort, as one with the piece before it.
func _join_on(stretches: Array[Vector2], index: int) -> void:
	var to := piece_start[index] + piece_length[index]
	if not stretches.is_empty() and absf(stretches[-1].y - piece_start[index]) < 0.01:
		stretches[-1].y = to
	else:
		stretches.append(Vector2(piece_start[index], to))


## 1 where a piece is the right way up, -1 where it is upside down, 0 where it is a wall.
func _upright(index: int) -> float:
	return roundf(cos(_rolled[index]))


## A lap has to end the way up it started, and nothing jumps upside down.
func _check_rolls() -> void:
	var over := wrapf(_rolled[-1], -PI, PI)
	var degrees := roundi(rad_to_deg(absf(over)))
	if absf(over) > 0.01 and degrees not in [90, 180]:
		errors.append("The road ends tilted by %d°. Add a roll of %d° to the %s." % [degrees, degrees, "left" if over > 0.0 else "right"])
	elif absf(over) > 0.01:
		errors.append("The road ends %s. Add a %s roll." % ["upside down" if degrees == 180 else "on its side", "half" if degrees == 180 else "quarter"])
	for i in pieces.size():
		if absf(wrapf(_rolled[i], -PI, PI)) > 0.01 and pieces[i].get("type", "") in ["jump", "drop"]:
			errors.append("Jumps, stairs and drops need road that is the right way up.")
			return
	for i in segments.size():
		if segments[i].has("paths") and absf(wrapf(_rolled[piece_index(seg_start[i] + 0.01)], -PI, PI)) > 0.01:
			errors.append("The road can only split where it is the right way up.")
			return


## How much of a piece the corner beside it may lean into: half of a plain straight, as
## there may be a corner at its other end. `from_start` is for a corner that comes
## before it.
func _room_for_lean(index: int, from_start: bool) -> float:
	if index < 0 or index >= pieces.size():
		return 0.0
	var seg: Dictionary = pieces[index]
	if seg.get("type", "straight") != "straight" or seg.get("bank", 0.0) or seg.get("turn", 0.0) or seg.has("kept_level"):
		return 0.0
	var room := piece_length[index] / 2.0
	if seg.has("dip"):
		# Up to the hollow, as another road goes over that.
		var middle: float = seg.dip[0] if from_start else piece_length[index] - seg.dip[0]
		room = clampf(middle - seg.dip[2] / 2.0, 0.0, room)
	if parent == null and index in [0, pieces.size() - 1]:
		room = clampf(piece_length[index] - GRID_LEVEL, 0.0, room)
	return room


## How much of its lean a piece has at a spot: coming, and going.
func _lean_share(index: int, s: float) -> Vector2:
	var from := piece_start[index]
	var to := from + piece_length[index]
	return Vector2(smoothstep(from - _leans[index].x, from + _leans_in[index].x, s), 1.0 - smoothstep(to - _leans_in[index].y, to + _leans[index].y, s))


## How far over the road leans because of one piece, in radians, right is positive.
func _lean_from(index: int, s: float) -> float:
	var seg: Dictionary = pieces[index]
	var bank: float = seg.get("bank", 0.0)
	if bank == 0.0:
		return 0.0
	var turn: float = seg.get("turn", 0.0)
	var share := _lean_share(index, s)
	return deg_to_rad(bank) * (signf(turn) if turn else 1.0) * share.x * share.y * _upright(index)


## How much higher the middle of the road is because of the lean of one piece.
func _lift_from(index: int, s: float) -> float:
	var most := absf(sin(deg_to_rad(pieces[index].get("bank", 0.0))))
	if most == 0.0:
		return 0.0
	var starts := s < piece_start[index] + piece_length[index] / 2.0
	var share := absf(sin(_lean_from(index, s))) / most if _upright(index) else 0.0
	if _upright(index) and _leans_on(index - 1 if starts else index):
		# Together with the lift of the piece next to it, which takes over.
		share = _lean_share(index, s)[0 if starts else 1]
	if starts:
		return _lifts[index].x * share
	return _lifts[index].x + _lifts[index].y * (1.0 - share)


## The jump that a "hop" puts into a straight.
static func hop_piece() -> Dictionary:
	return jump("small")


## Picks the two auto straights' lengths so that the end meets the start.
func _solve_auto_lengths(autos: Array[int]) -> void:
	var turn := total_turn()
	if absf(turn - roundf(turn / 360.0) * 360.0) > 0.01:
		errors.append("Turns add up to %d°. They need to reach 360°." % roundi(turn))
	if autos.size() not in [0, 2]:
		errors.append("Mark exactly two straights as auto (now %d)." % autos.size())
	if autos.is_empty() or not errors.is_empty():
		return
	for i in autos:
		seg_length[i] = 100.0
	_lay_out()
	var gap := _integrate() - _once_round()
	var a := _heading_at(autos[0])
	var b := _heading_at(autos[1])
	var det := a.x * b.y - a.y * b.x
	if absf(det) < 0.05:
		errors.append("The two auto straights are parallel. Pick two that point different ways.")
		return
	var add_a := (-gap.x * b.y + gap.z * b.x) / det
	var add_b := (-a.x * gap.z + a.y * gap.x) / det
	for pair in [[autos[0], add_a], [autos[1], add_b]]:
		var solved: float = 100.0 + pair[1]
		if solved < 20.0:
			errors.append("Segment %d would need a length of %d m. Lengthen the side opposite it." % [pair[0] + 1, roundi(solved)])
		else:
			seg_length[pair[0]] = solved


func _heading_at(index: int) -> Vector2:
	var yaw := 0.0
	for i in index:
		yaw += deg_to_rad(segments[i].get("turn", 0.0))
	return Vector2(sin(yaw), -cos(yaw))


## 0 to 1 with eased ends, so that turns wind on and off.
static func _ease(t: float) -> float:
	if t < 0.25:
		return t * t * 8.0 / 3.0
	if t > 0.75:
		return 1.0 - (1.0 - t) * (1.0 - t) * 8.0 / 3.0
	return (t - 0.125) / 0.75


## `lifted` is what the lean of the piece climbs already.
static func _slope(seg: Dictionary, t: float, seg_len: float, lifted := 0.0) -> float:
	if seg.get("type", "") == "jump":
		return _jump_slope(jump_shape(seg), t)
	if seg.get("type", "") == "drop":
		return _drop_slope(seg, t)
	var up := 0.0
	if seg.has("hill"):
		var humps := humps_of(seg)
		var u := t * humps - minf(floorf(t * humps), humps - 1.0)
		up = seg.hill * humps * 32.0 * u * (1.0 - u) * (1.0 - 2.0 * u)
	up += (seg.get("rise", 0.0) + seg.get("climb", 0.0) - lifted) * 30.0 * t * t * (1.0 - t) * (1.0 - t)
	if seg.has("dip"):
		# A hollow of its own length, wherever on the piece it is needed.
		var dip: Array = seg.dip
		var u: float = (t * seg_len - dip[0]) / dip[2] + 0.5
		if u > 0.0 and u < 1.0:
			up -= dip[1] * 32.0 * u * (1.0 - u) * (1.0 - 2.0 * u) * seg_len / dip[2]
	return asin(clampf(up / seg_len, -0.7, 0.7))


static func humps_of(seg: Dictionary) -> int:
	return clampi(int(seg.get("humps", 1)), 1, 40)


## Pieces that the rest of the lap has to fit round, as they don't stretch.
static func keeps_shape(seg: Dictionary) -> bool:
	return seg.get("type", "") in ["loop", "corkscrew", "jump", "split", "drop", "stairs", "flip"]


## How far over a corkscrew has rolled, in radians, right is positive.
static func roll_at(seg: Dictionary, t: float) -> float:
	return TAU * seg.get("rolls", 1.0) * _ease(t)


## Which way a corkscrew's road runs at a spot, for every metre of it: (metres
## right, up, forward). It winds round a line above it, always facing that line, so
## its lower edge never goes under where the road came from.
static func _winding(seg: Dictionary, t: float, seg_len: float, rolled := 0.0) -> Vector3:
	if seg.get("still", false):
		return Vector3(0.0, 0.0, 1.0)
	var step := 0.001
	var turning := (roll_at(seg, minf(t + step, 1.0)) - roll_at(seg, maxf(t - step, 0.0))) / ((minf(t + step, 1.0) - maxf(t - step, 0.0)) * seg_len)
	var around := clampf(turning * Track.ROAD_HALF_WIDTH, -0.9, 0.9)
	var roll := rolled + roll_at(seg, t)
	return Vector3(-cos(roll) * around, sin(roll) * around, sqrt(1.0 - around * around))


## A new drop: so many metres down, tipping over by so many degrees.
static func drop(fall: float, steep := 90.0) -> Dictionary:
	var seg := {"type": "drop", "fall": fall, "steep": steep}
	seg["length"] = roundf(drop_shape(seg).length)
	return seg


## A drop's parts: how far it tips over (radians), metres of each of its two curves and its
## length. One that is too small for that tips over less.
static func drop_shape(seg: Dictionary) -> Dictionary:
	var fall := absf(seg.get("fall", 150.0))
	var most := deg_to_rad(clampf(seg.get("steep", 90.0), 20.0, 90.0))
	var key := ["drop", fall, most]
	_shapes_lock.lock()
	if not _shapes.has(key):
		# Metres that both curves together go down, when they tip over by so much.
		var goes_down := func(over: float) -> float:
			var down := 0.0
			for i in 40:
				down += sin(over * smoothstep(0.0, 1.0, (i + 0.5) / 40.0)) / 40.0
			return down * 2.0 * TIP * over / (PI / 2.0)
		if goes_down.call(most) > fall:
			var least := 0.0
			for i in 24:
				var middle := (least + most) / 2.0
				if goes_down.call(middle) > fall:
					most = middle
				else:
					least = middle
		var curve := maxf(TIP * most / (PI / 2.0), 5.0)
		_shapes[key] = {"over": most, "curve": curve, "length": curve * 2.0 + maxf(fall - goes_down.call(most), 0.0) / sin(maxf(most, 0.01))}
	var found: Dictionary = _shapes[key]
	_shapes_lock.unlock()
	return found


static func _drop_slope(seg: Dictionary, t: float) -> float:
	var shape := drop_shape(seg)
	var at: float = t * shape.length
	return -signf(seg.get("fall", 150.0)) * shape.over * smoothstep(0.0, shape.curve, at) * (1.0 - smoothstep(shape.length - shape.curve, shape.length, at))


## A new jump piece of one of the JUMPS sizes.
static func jump(size: String, launch := 0.0, land := 0.0) -> Dictionary:
	var seg := {"type": "jump", "size": size, "launch": launch if launch else JUMPS[size].launch, "land": land if land else JUMPS[size].land}
	seg["length"] = roundf(jump_shape(seg).length)
	return seg


## A jump's parts in metres from its start: the ramp's curve, the lip where the
## road ends, where the ship touches down, where the landing starts to level out,
## and the end. The ramp or the landing is made long enough to end level with
## the start.
static func jump_shape(seg: Dictionary) -> Dictionary:
	if seg.get("size", "") == "step":
		# One of the stairs: level road, a fall, and level road again.
		var whole: float = seg.length
		var over := minf(clampf(absf(seg.fall) * STAIR_GAP.x, STAIR_GAP.y, STAIR_GAP.z), whole * 0.6)
		var lip := (whole - over) * 0.5
		return {"lip": lip, "touch": lip + over, "length": whole, "fall": seg.fall}
	var size: Dictionary = JUMPS[seg.get("size", "small")]
	var up := deg_to_rad(clampf(seg.get("launch", size.launch), 3.0, 45.0))
	var down := deg_to_rad(clampf(seg.get("land", size.land), 3.0, 45.0))
	var key := [size.name, up, down]
	_shapes_lock.lock()
	if not _shapes.has(key):
		var climb := -sin(down) * LANDING
		for i in 60:
			var t := (i + 0.5) / 60.0
			climb += sin(up * smoothstep(0.0, 1.0, t)) * size.ramp / 60.0
			climb += sin(atan(lerpf(tan(up), -tan(down), t))) * size.gap / 60.0
			climb -= sin(down * smoothstep(0.0, 1.0, t)) * size.out / 60.0
		var shape := {"up": up, "down": down, "ramp": size.ramp}
		shape["lip"] = shape.ramp + maxf(-climb, 0.0) / sin(up)
		shape["touch"] = shape.lip + size.gap
		shape["level"] = shape.touch + LANDING + maxf(climb, 0.0) / sin(down)
		shape["length"] = shape.level + size.out
		_shapes[key] = shape
	var found: Dictionary = _shapes[key]
	_shapes_lock.unlock()
	return found


## The flight is a thrown ball's curve, from the ramp's angle to the landing's.
static func _jump_slope(shape: Dictionary, t: float) -> float:
	var at: float = t * shape.length
	if shape.has("fall"):
		var u := clampf((at - shape.lip) / (shape.touch - shape.lip), 0.0, 1.0)
		return asin(clampf(-shape.fall * 30.0 * u * u * (1.0 - u) * (1.0 - u) / (shape.touch - shape.lip), -0.9, 0.9))
	if at < shape.lip:
		return shape.up * smoothstep(0.0, shape.ramp, at)
	if at < shape.touch:
		return atan(lerpf(tan(shape.up), -tan(shape.down), (at - shape.lip) / (shape.touch - shape.lip)))
	return -shape.down * (1.0 - smoothstep(shape.level, shape.length, at))


## Walks the pieces, filling _pos and _basis. Returns where the end lands.
func _integrate() -> Vector3:
	var count := maxi(int(round(length * big / STEP)), 8)
	_ds = length / count
	var start := Transform3D()
	if parent:
		# Unlike a lap, a path has a last point of its own.
		count += 1
		start = parent.frame_at(from_s)
	_pos.resize(count)
	_basis.resize(count)
	var yaw_before := PackedFloat64Array()
	var yaw := 0.0
	for seg in pieces:
		yaw_before.append(yaw)
		yaw += deg_to_rad(seg.get("turn", 0.0))
	var at := Vector3.ZERO
	var index := 0
	for k in count:
		var s := k * _ds
		_pos[k] = start * at
		_basis[k] = Basis()
		for half in 2:
			# half 0: the frame at s. half 1: the direction halfway along the step.
			var ss := s + half * _ds * 0.5
			while index < pieces.size() - 1 and ss >= piece_start[index] + piece_length[index]:
				index += 1
			var seg: Dictionary = pieces[index]
			var seg_len := piece_length[index]
			var t := clampf((ss - piece_start[index]) / seg_len, 0.0, 1.0)
			var turn: float = seg.get("turn", 0.0)
			var pitch := _slope(seg, t, seg_len)
			var side := 0.0
			if seg.get("type", "") == "loop":
				pitch += TAU * _ease(t)
				side = seg.get("drift", 0.0) * 30.0 * t * t * (1.0 - t) * (1.0 - t) / seg_len
			var heading := Basis(Vector3.UP, -(yaw_before[index] + deg_to_rad(turn) * _ease(t)))
			var tilted := heading * Basis(Vector3.RIGHT, pitch)
			var corkscrew: bool = seg.get("type", "") == "corkscrew"
			if half == 0:
				var first := maxi(index - 1, 0)
				var lean := 0.0
				_pos[k].y += _lifted[first]
				for near in range(first, mini(index + 2, pieces.size())):
					lean += _lean_from(near, s)
					_pos[k].y += _lift_from(near, s)
				_basis[k] = start.basis * tilted * Basis(Vector3.FORWARD, _rolled[index] + lean)
				if corkscrew:
					_basis[k] = start.basis * heading * Basis(Vector3.FORWARD, _rolled[index] + roll_at(seg, t))
			elif corkscrew:
				var along := _winding(seg, t, seg_len, _rolled[index])
				at += _on_floor(heading * Vector3(along.x, along.y, -along.z), at.y) * _ds
			else:
				var step := -tilted.z + heading.x * side
				var lifted := _lifts[index].x + _lifts[index].y
				if lifted != 0.0:
					# Only the height is the lean's doing. The ground it covers stays as it is.
					step.y = sin(_slope(seg, t, seg_len, lifted))
				at += _on_floor(step, at.y) * _ds
	return _pos[-1] if parent else at + Vector3.UP * _lifted[-1]


## Spreads what little gap is left (mostly height) along the whole lap.
func _close_gap(end: Vector3) -> void:
	for k in _pos.size():
		_pos[k] -= end * (float(k) / _pos.size())


## From the start of the flat lap to its end.
func _once_round() -> Vector3:
	if not drum:
		return Vector3.ZERO
	return (Vector3.FORWARD if on_ring() else Vector3.RIGHT) * TAU * float(drum.radius) * float(drum.turns)


## Whether it is on the inside of a ring world, see `drum`.
func on_ring() -> bool:
	return drum.get("along", false)


## A step of road as it is on the drum's floor laid out flat: high up, nearer the middle, the
## same step takes it further round.
func _on_floor(step: Vector3, high: float) -> Vector3:
	if drum and drum.turns > 0.0:
		var more := float(drum.radius) / maxf(float(drum.radius) - high, 1.0)
		if on_ring():
			step.z *= more
		else:
			step.x *= more
	return step


## Rolls the flat lap up into the drum: what lay to the right now lies further round.
func _roll_up() -> void:
	var wide: float = drum.radius
	for k in _pos.size():
		var at := _pos[k]
		if on_ring():
			var turned := -at.z / wide
			_pos[k] = Vector3(at.x, wide - cos(turned) * (wide - at.y), -sin(turned) * (wide - at.y))
			_basis[k] = Basis(Vector3.RIGHT, turned) * _basis[k]
			continue
		var round := at.x / wide
		_pos[k] = Vector3(sin(round) * (wide - at.y), wide - cos(round) * (wide - at.y), at.z)
		_basis[k] = Basis(Vector3.BACK, round) * _basis[k]


## How far the middle line of the drum is from its floor, in the size it is raced in.
func drum_radius() -> float:
	return float(drum.radius) * big if drum else 0.0


## Which way is up at a place: towards the middle, inside a drum.
func up_at(place: Vector3) -> Vector3:
	if not drum:
		return Vector3.UP
	var to := Vector3(0.0 if on_ring() else -place.x, drum_radius() - place.y, -place.z if on_ring() else 0.0)
	return to.normalized() if to.length() > 1.0 else Vector3.UP


## The way of its roller coaster, or null.
func coaster() -> CoasterWay:
	if not _coaster_known:
		_coaster = CoasterWay.of(self)
		_coaster_known = true
	return _coaster


## How far the road leans over at a spot: how much its right side is up, from -1 to 1.
func lean_at(s: float, x: float) -> float:
	var road := on_road(s, x)
	return road.basis.x.dot(up_at(road.origin))


## The colors of its sky, air and light, see Scenery.LOOKS.
func look() -> Dictionary:
	return RingWorld.AIR if on_ring() else Liner.LOOK if drum else Weather.dress(Scenery.look_of(scenery), self)


## Squares the frames up with the final line and measures its curves.
func _build_frames() -> void:
	var n := _pos.size()
	var closed := errors.is_empty() and parent == null
	var tangents := PackedVector3Array()
	tangents.resize(n)
	for k in n:
		var a := _pos[(k - 1 + n) % n] if closed or k > 0 else _pos[0]
		var b := _pos[(k + 1) % n] if closed or k < n - 1 else _pos[n - 1]
		tangents[k] = (b - a).normalized()
	if parent:
		tangents[0] = -parent.frame_at(from_s).basis.z
		tangents[n - 1] = -parent.frame_at(to_s).basis.z
	_turn_curve.resize(n)
	_pitch_curve.resize(n)
	for k in n:
		var right := tangents[k].cross(_basis[k].y).normalized()
		_basis[k] = Basis(right, right.cross(tangents[k]), -tangents[k])
	_lean_true(tangents)
	for k in n:
		var bend := (tangents[(k + 1) % n] - tangents[(k - 1 + n) % n]) / (2.0 * _ds)
		if parent:
			bend = (tangents[mini(k + 1, n - 1)] - tangents[maxi(k - 1, 0)]) / (2.0 * _ds)
		_turn_curve[k] = bend.dot(_basis[k].x)
		_pitch_curve[k] = bend.dot(_basis[k].y)


## Leans the pieces with `true_lean` over so that what pushes on a ship there, its bends and a
## little weight, goes straight into the road.
func _lean_true(tangents: PackedVector3Array) -> void:
	if parent or not pieces.any(func(piece: Dictionary) -> bool: return piece.get("true_lean", false)):
		return
	var n := _pos.size()
	var reach := maxi(roundi(LEANS_OVER / big / _ds), 1)
	# In a few rounds, as leaning over changes what is to the side.
	for round in 4:
		var over := PackedFloat32Array()
		over.resize(n)
		for k in n:
			if not pieces[piece_index(k * _ds)].get("true_lean", false):
				continue
			var bend := (tangents[(k + 1) % n] - tangents[(k - 1 + n) % n]) / (2.0 * _ds)
			over[k] = atan2(bend.dot(_basis[k].x), maxf(bend.dot(_basis[k].y), 0.0) + big / LEAN_WEIGHT)
		# Slowly, as a road that threw itself over would be no fun: the average of what is near.
		var sum := PackedFloat64Array([0.0])
		for k in n:
			sum.append(sum[k] + over[k])
		for k in n:
			var from := maxi(k - reach, 0)
			var to := mini(k + reach + 1, n)
			var lean := (sum[to] - sum[from]) / float(to - from)
			if lean != 0.0:
				_basis[k] = Basis(-_basis[k].z, lean) * _basis[k]


## The beams that the road goes round inside a drum, one for every turn of 300 degrees and more:
## how far round the drum (radians), where along it, and how near the middle of the road gets (m).
func beams() -> Array[Vector3]:
	var found: Array[Vector3] = []
	if not drum or on_ring():
		return found
	var middle := Vector2(0.0, drum_radius())
	for i in pieces.size():
		if absf(pieces[i].get("turn", 0.0)) < 300.0:
			continue
		var near: Array[Vector3] = []
		var best := Vector3.ZERO
		for k in 48:
			near.append(point(piece_start[i] + piece_length[i] * (k + 0.5) / 48.0, 0.0, 0.0))
			best += near[-1] / 48.0
		best = Vector3(atan2(best.x, middle.y - best.y), best.z, 0.0)
		var step := Vector2(0.12, 60.0)
		for round in 5:
			var around := best
			best.z = -1.0
			for a in range(-5, 6):
				for b in range(-5, 6):
					var spot := Vector2(around.x + a * step.x, around.y + b * step.y)
					var way := Vector2(sin(spot.x), -cos(spot.x))
					var free := INF
					var turned := 0.0
					var last := Vector2.ZERO
					for place in near:
						var from_it := Vector2((Vector2(place.x, place.y) - middle).cross(way), place.z - spot.y)
						free = minf(free, from_it.length_squared())
						turned += last.angle_to(from_it) if last else 0.0
						last = from_it
					# Only where the road goes all the way round it.
					if free > best.z and absf(turned) > 5.0:
						best = Vector3(spot.x, spot.y, free)
			step *= 0.3
		best.z = sqrt(best.z)
		found.append(best)
	return found


## Position and orientation of the road at s. Forward is -Z, right is +X.
func frame_at(s: float) -> Transform3D:
	if parent and (s < 0.0 or s > length):
		return parent.frame_at(_on_parent(s))
	var n := _pos.size()
	var f := (s if parent else fposmod(s, length)) / _ds
	var i := int(f) % n
	var j := mini(i + 1, n - 1) if parent else (i + 1) % n
	if j == 0 and not errors.is_empty():
		j = i
	var w := f - floorf(f)
	var forward := _basis[i].z.lerp(_basis[j].z, w).normalized()
	var right := _basis[i].y.lerp(_basis[j].y, w).cross(forward).normalized()
	return Transform3D(Basis(right, forward.cross(right), forward), _pos[i].lerp(_pos[j], w))


## A spot past either end of a path, as a distance along the lap.
func _on_parent(s: float) -> float:
	return from_s + s if s < 0.0 else to_s + s - length


func point(s: float, x: float, h: float) -> Vector3:
	return on_road(s, x) * Vector3(0.0, h, 0.0)


## The road's place and directions at a spot to the side of its middle. That is only not
## the same as in the middle where the road curls up into a pipe.
func on_road(s: float, x: float) -> Transform3D:
	var frame := frame_at(s)
	if _pipes.is_empty() and not parent:
		return frame.translated_local(Vector3(x, 0.0, 0.0))
	var curl := curl_at(s)
	if curl <= 0.0:
		return frame.translated_local(Vector3(x, 0.0, 0.0))
	var round := x * curl
	return frame * Transform3D(Basis(Vector3.BACK, round), Vector3(sin(round), 1.0 - cos(round), 0.0) / curl)


## How sharply the road curls up at the sides, for every metre: 0 on normal road, and up to
## 1 / PIPE where it has closed.
func curl_at(s: float) -> float:
	return _closed_at(s) / PIPE


## 0 for normal road, 1 for a closed pipe.
func _closed_at(s: float) -> float:
	if _pipes.is_empty() and not parent:
		return 0.0
	if parent and (s < 0.0 or s > length):
		return parent._closed_at(_on_parent(s))
	return _far_into(_pipes, s, PIPE_CLOSES * big)


## 0 outside of these stretches and 1 well inside one, over so many metres.
func _far_into(stretches: Array[Vector2], s: float, over: float) -> float:
	if stretches.is_empty():
		return 0.0
	if not parent:
		s = fposmod(s, length)
	for part in stretches:
		if s > part.x and s < part.y:
			var most := minf(over, (part.y - part.x) * 0.4)
			return smoothstep(0.0, most, s - part.x) * smoothstep(0.0, most, part.y - s)
	return 0.0


## 0 on built road, 1 where it has faded out into the ground of the scenery.
func ground_at(s: float) -> float:
	return _far_into(_grounds, s, GROUND_FADES * big)


## Where the road is ground, as (from, to).
func grounds() -> Array[Vector2]:
	return _grounds


## Where there are big tunnels, as (from, to).
func bigs() -> Array[Vector2]:
	if _bigs_known:
		return _bigs
	_bigs_known = true
	if parent != null or not pieces.any(func(piece: Dictionary) -> bool: return piece.get("big", false)):
		return _bigs
	# Other stretches of road it could run into: every 30 m, those of splits too.
	var others := PackedVector4Array()
	for road: TrackLayout in roads():
		for i in int(road.length / 30.0):
			var p := road.point(i * 30.0, 0.0, 0.0)
			others.append(Vector4(p.x, p.y, p.z, i * 30.0 if road == self else -9999.0))
	var from := -1.0
	var count := int(length / BigTunnel.ROWS)
	for i in count + 1:
		var s := i * BigTunnel.ROWS
		var piece := piece_at(minf(s, length - 0.1))
		var fits: bool = i < count and piece.get("big", false) and piece.get("tunnel", false) and not keeps_shape(piece) and ground_at(s) == 0.0 and not in_pipe(s)
		if fits:
			var at := point(s, 0.0, 0.0)
			for other in others:
				var apart := absf(other.w - s)
				if (other.w < -1.0 or minf(apart, length - apart) > 220.0) and absf(other.y + 6.0 - at.y) < 70.0 and Vector2(other.x - at.x, other.z - at.z).length_squared() < 8100.0:
					fits = false
					break
		if fits and from < 0.0:
			from = s
		elif not fits and from >= 0.0:
			if s - from > 90.0:
				_bigs.append(Vector2(from, s))
			from = -1.0
	return _bigs


## What a piece's strip, wall and audience come to on this lap, see Venue.plan_of.
func venue() -> Dictionary:
	if not _venue_known:
		_venue = Venue.plan_of(self)
		_venue_known = true
	return _venue


## Where its great waterfalls stand, see GreatFalls. None, unless the weather of some lap has them.
func falls() -> Array[Dictionary]:
	if drum or not ([weather] + weather_on_lap.values()).any(func(id: String) -> bool: return Weather.kind_of(id).has("falls")):
		return []
	if not _falls_known:
		_falls = GreatFalls.places(self)
		_falls_known = true
	return _falls


## Where its mother lode stands, see MotherLode. Empty, unless the weather of some lap has one.
func lode() -> Dictionary:
	if drum or not ([weather] + weather_on_lap.values()).any(func(id: String) -> bool: return Weather.kind_of(id).has("lode")):
		return {}
	if not _lode_known:
		_lode = MotherLode.place_of(self)
		_lode_known = true
	return _lode


## Where its mountains of acid pools stand, see AcidPools. None, unless the weather of some lap has them.
func pools() -> Array[Dictionary]:
	if drum or not ([weather] + weather_on_lap.values()).any(func(id: String) -> bool: return Weather.kind_of(id).has("pools")):
		return []
	if not _pools_known:
		_pools = AcidPools.places(self)
		_pools_known = true
	return _pools


## The super tight turns of this road, as {from, to, way, degrees, entry}, in the order they come.
## `way` is 1 for right and -1 for left, as the pilot sees it, so also on a wall or upside down.
## On a lap one may go on past the start line, and `to` is more than the length then.
## `entry` is the most speed (m/s) to go into it with, for whoever brakes on through it.
func tight_turns() -> Array[Dictionary]:
	if _tight_known:
		return _tight
	_tight_known = true
	_tight = []
	_bends = []
	var count := int(length / TURN_STEP)
	# From somewhere outside of a turn, so that none is cut in two.
	var first := 0
	while not parent and first < count and absf(turn_curve(first * TURN_STEP)) * big > TURNS_FROM:
		first += 1
	var from := -1
	var way := 0.0
	var turned := 0.0
	var most := 0.0
	var entry := INF
	for i in range(first, first + count + 1):
		var bend := turn_curve(i * TURN_STEP) * big if i < first + count else 0.0
		var turns := absf(bend) > TURNS_FROM
		if from >= 0 and (not turns or signf(bend) != way):
			var degrees := rad_to_deg(turned)
			var start := from * TURN_STEP
			var over := length if start >= length and not parent else 0.0
			var turn := {"from": start - over, "to": i * TURN_STEP - over, "way": int(way), "degrees": degrees, "entry": sqrt(entry)}
			if degrees >= BEND_DEGREES:
				_bends.append(turn)
			for kind: Dictionary in [SQUARE, HAIRPIN]:
				if most >= kind.bend and degrees >= kind.degrees:
					_tight.append(turn)
					break
			from = -1
		if turns:
			if from < 0:
				from = i
				way = signf(bend)
				turned = 0.0
				most = 0.0
				entry = INF
			entry = minf(entry, pow(RaceLine.TURNING / absf(bend), 2.0) + 2.0 * RaceLine.BRAKING * (i - from) * TURN_STEP / big)
			turned += absf(bend) * TURN_STEP / big
			most = maxf(most, absf(bend))
	_tight.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from < b.from)
	_marked = _tight.filter(func(turn: Dictionary) -> bool: return turn.degrees < ROUND)
	_rolls = []
	for i in pieces.size():
		if pieces[i].get("type", "") in ["loop", "corkscrew", "flip"]:
			_rolls.append(Vector2(piece_start[i], piece_start[i] + piece_length[i]))
	return _tight


## The super tight turns that get arrows.
func marked_turns() -> Array[Dictionary]:
	tight_turns()
	return _marked


## Where the road goes over the top or rolls over, as (from, to): loops, corkscrews and flips.
func rolls() -> Array[Vector2]:
	tight_turns()
	return _rolls


## All the bends that a driver sees as one, the super tight turns too, each like those.
func bends() -> Array[Dictionary]:
	tight_turns()
	return _bends


func big_at(s: float) -> bool:
	return bigs().any(func(part: Vector2) -> bool: return s >= part.x and s <= part.y)


func in_pipe(s: float) -> bool:
	return _closed_at(s) > 0.0


## Whether a ship can go all the way round here.
func goes_round(s: float) -> bool:
	return _closed_at(s) > 0.995


## Only where a pipe is closed all the way round, however it has been changed since.
func _find_roofs() -> void:
	_roofs.clear()
	for strip: Array in roof_strips:
		var pipe := int(strip[0]) - 1
		if pipe < 0 or pipe >= _pipes.size():
			continue
		var part := _pipes[pipe]
		var closes := minf(PIPE_CLOSES * big, (part.y - part.x) * 0.4)
		var roof := Vector2(part.x + maxf(strip[1] * big, closes), minf(part.x + strip[2] * big, part.y - closes))
		if roof.y > roof.x:
			_roofs.append(roof)


## Where an energy strip runs along the roof of a pipe, as (from, to).
func roofs() -> Array[Vector2]:
	return _roofs


## Whether a ship this wide is over such a strip.
func on_roof_strip(s: float, x: float, half_wide: float) -> bool:
	if _roofs.is_empty() or absf(x) < PI * PIPE - Track.ROOF_ENERGY - half_wide:
		return false
	s = fposmod(s, length)
	return _roofs.any(func(roof: Vector2) -> bool: return s >= roof.x and s < roof.y)


## Metres from the middle of the road to its edge. In a pipe that is half way round.
func half_width(s: float) -> float:
	return lerpf(Track.ROAD_HALF_WIDTH, PI * PIPE, _closed_at(s))


## How far the way is open on the side of the road that `x` is on: up to the wall round the
## strip beside it, or else to the road's own edge.
func edge_at(s: float, x: float) -> float:
	return maxf(half_width(s), strip_at(s, x).x)


## The strip on the side of the road that `x` is on, see Venue.run_off.
func strip_at(s: float, x: float) -> Vector4:
	return Vector4.ZERO if venue().is_empty() else Venue.run_off(self, s, -1 if x < 0.0 else 1)


## Where a ship is: on the road, or on the strip beside it.
func under(s: float, x: float) -> Transform3D:
	var road := on_road(s, x)
	if absf(x) <= Track.ROAD_HALF_WIDTH or venue().is_empty():
		return road
	var strip := strip_at(s, x)
	if strip.x <= 0.0:
		return road
	var rise := Venue.rise_at(strip.y, x)
	return road * Transform3D(Basis(Vector3.BACK, rise.y), Vector3(0.0, rise.x, 0.0))


## How far it is from one spot across the road to another, the short way round in a pipe.
func across(s: float, from: float, to: float) -> float:
	if _pipes.is_empty() and not parent:
		return to - from
	return wrapf(to - from, -PI * PIPE, PI * PIPE) if goes_round(s) else to - from


## Whether no part of it is a pipe, so that going across is the same everywhere.
func is_flat() -> bool:
	return _pipes.is_empty() and not parent


## How sharply the road turns for a ship that is `x` metres to the side, and how much
## longer its way is than along the middle, as (turn, share).
func bend_at(s: float, x: float) -> Vector2:
	var turn := turn_curve(s)
	if _pipes.is_empty() and not parent:
		return Vector2(turn, 1.0 - turn * x)
	var curl := curl_at(s)
	if curl <= 0.0:
		return Vector2(turn, 1.0 - turn * x)
	var pitch := pitch_curve(s)
	var round := x * curl
	return Vector2(turn * cos(round) + pitch * sin(round), 1.0 - (turn * sin(round) + pitch * (1.0 - cos(round))) / curl)


## A place on the starting grid, 1 for the front, as (s, x). It is right before the
## start line, or if there is a jump, a split or the like, right after it.
func grid_place(place: int) -> Vector2:
	var column := (place - 1) % GRID_ACROSS
	var room := GRID_FIRST + GRID_PLACES * GRID_STEP
	var front := length - GRID_FIRST
	if not _is_plain(length - room, length) and _is_plain(0.0, room):
		front = room
	return Vector2(front - (place - 1) * GRID_STEP, (column - (GRID_ACROSS - 1) / 2.0) * GRID_SPACING)


## Where a flying start begins: up to `back` metres before the start line, as far as the
## road there is straight and has nothing special about it.
func flying_place(back: float) -> float:
	var far := GRID_FIRST
	while far + 10.0 <= back and absf(turn_curve(length - far - 10.0)) < 0.001 and _is_plain(length - far - 10.0, length):
		far += 10.0
	return length - far


## Whether a stretch has only road that ships can stand on.
func _is_plain(from: float, to: float) -> bool:
	for i in range(piece_index(maxf(from, 0.0)), piece_index(minf(to, length - 0.01)) + 1):
		if keeps_shape(pieces[i]):
			return false
	return not range(segment_index(maxf(from, 0.0)), segment_index(minf(to, length - 0.01)) + 1).any(func(i: int) -> bool: return segments[i].has("paths"))


## Sideways curvature (1/radius), positive to the right.
func turn_curve(s: float) -> float:
	if parent and (s < 0.0 or s > length):
		return parent.turn_curve(_on_parent(s))
	return _sample(_turn_curve, s)


## Up-and-down curvature, positive where the road curls up, as in a loop.
func pitch_curve(s: float) -> float:
	if parent and (s < 0.0 or s > length):
		return parent.pitch_curve(_on_parent(s))
	return _sample(_pitch_curve, s)


func _sample(values: PackedFloat32Array, s: float) -> float:
	if parent:
		return _blend(values, s / _ds)
	var f := fposmod(s, length) / _ds
	var i := int(f) % values.size()
	return lerpf(values[i], values[(i + 1) % values.size()], f - floorf(f))


func segment_index(s: float) -> int:
	return _index_in(seg_start, s)


func piece_index(s: float) -> int:
	return clampi(piece_start.bsearch(s if parent else fposmod(s, length), false) - 1, 0, piece_start.size() - 1)


func _index_in(starts: PackedFloat64Array, s: float) -> int:
	return clampi(starts.bsearch(s if parent else fposmod(s, length), false) - 1, 0, starts.size() - 1)


## The piece of road at a spot. In a split that is a piece of the path.
func piece_at(s: float) -> Dictionary:
	if parent and (s < 0.0 or s > length):
		return parent.piece_at(_on_parent(s))
	return pieces[clampi(piece_start.bsearch(s if parent else fposmod(s, length), false) - 1, 0, piece_start.size() - 1)]


## Where a piece has no road, as (from, to), or zero if it isn't a jump.
func gap_of(index: int) -> Vector2:
	if pieces[index].get("type", "") != "jump":
		return Vector2.ZERO
	var shape := jump_shape(pieces[index])
	var scale: float = piece_length[index] / shape.length
	return Vector2(piece_start[index] + shape.lip * scale, piece_start[index] + shape.touch * scale)


## m/s. How fast a ship has to leave the ramp of the jump at s to get across. Only the
## jump's size and the planet's gravity count, and not how hard the track is.
func jump_speed(s: float) -> float:
	var size: String = pieces[piece_index(s)].get("size", "small")
	return 1.0 if size == "step" else JUMPS[size].speed * sqrt(gravity())


## The gravity of the planet the track is on, 1 being normal. That is where its first
## scenery is from. Only jumps go by it.
func gravity() -> float:
	return 1.0 if lap().drum else Scenery.gravity_of(lap().scenery)


## Where a ship that was lost at s comes back onto the lap, and how fast (m/s): past the gap,
## if it was over one, and quick enough for a jump that comes soon.
func back_on(s: float) -> Vector2:
	var past := gap_at(s)
	while past != Vector2.ZERO:
		s = past.y + BACK_PAST * big
		past = gap_at(s)
	var speed := BACK_SPEED
	for i in int(BACK_LOOKS / 10.0):
		if gap_at(s + i * 10.0 * big) != Vector2.ZERO:
			speed = maxf(speed, jump_speed(s + i * 10.0 * big) * BACK_SPARE)
			break
	return Vector2(s, speed)


## m/s. How fast the slowest ship there could be gets to a jump on the first lap: from a
## crawl RUN_UP before it, or from the grid if that is nearer, by way of the corners in
## between.
func run_up(index: int) -> float:
	var stats := ShipTune.slowest()
	var lip := gap_of(index).x
	var step := RUN_STEP * big
	var steps := int(minf(RUN_UP * big, lip if not parent else lip + from_s) / step)
	# How fast each spot can be taken, with time to brake for the next.
	var most := PackedFloat32Array()
	most.resize(steps + 1)
	most[steps] = 999.0
	for i in range(steps - 1, -1, -1):
		var allows := CAREFUL * RaceLine.TURNING / maxf(absf(turn_curve(lip - (steps - i) * step) * big), 0.0001)
		most[i] = minf(allows, sqrt(most[i + 1] * most[i + 1] + 2.0 * RaceLine.BRAKING * RUN_STEP))
	var v := 1.0
	for i in steps:
		var s := lip - (steps - i) * step
		v = minf(v, most[i])
		v = sqrt(maxf(v * v + 2.0 * _pulls(stats, s, v) * RUN_STEP, 1.0))
	return v * REALLY


## How much quicker a ship at full throttle gets at a spot, in m/s², as Ship has it: the
## engine and the air, the slope, a road that leans over, ground, and what turning costs.
func _pulls(stats: ShipStats, s: float, v: float) -> float:
	var frame := frame_at(s)
	var road := frame.basis
	var up := lap().up_at(frame.origin)
	var kept := 1.0
	if ground_at(s) > 0.0:
		var feel := Scenery.feel_of(Scenery.kind_on(lap(), s))
		if feel:
			kept = lerpf(1.0, stats.get(feel + "_speed"), ground_at(s))
	var free := v / kept
	var pace := free / stats.fast_speed
	var full_power := stats.air_drag * pow(stats.balance_speed, 3.0) / maxf(free, 1.0)
	var push := lerpf(stats.thrust * (1.0 - pace), full_power, smoothstep(stats.punch_until, stats.punch_until + 0.05, pace))
	push -= stats.air_drag * free * free - stats.gravity * road.z.dot(up)
	push += stats.bank_push * smoothstep(0.87, 1.0, absf(road.x.dot(up))) * smoothstep(0.0, 0.002, pitch_curve(s) * big)
	return push - v * stats.turn_drag * minf(absf(turn_curve(s)) * big * v / stats.steer_rate, 1.0)


## Whether a spot is on the stairs, which are falls and not jumps.
func on_stairs(s: float) -> bool:
	return piece_at(s).get("size", "") == "step"


## The gap a spot is over, or zero where there is road.
func gap_at(s: float) -> Vector2:
	if not parent:
		s = fposmod(s, length)
	var gap := gap_of(piece_index(s))
	return gap if s >= gap.x and s < gap.y else Vector2.ZERO


## How steeply the road climbs, in radians. In a gap it is the line of flight.
func climb_at(s: float) -> float:
	var frame := frame_at(s)
	return asin(clampf(-frame.basis.z.dot(lap().up_at(frame.origin)), -1.0, 1.0))


## Whether the road has a floor of glass at a spot.
func glass_at(s: float) -> bool:
	if parent and (s < 0.0 or s > length):
		return false
	var part := _glass_of(piece_index(s))
	var here := s if parent else fposmod(s, length)
	return here >= part.x and here <= part.y and not in_pipe(s) and ground_at(s) == 0.0


## From where to where a piece has a floor of glass. "glass_in" and "glass_out" are how much of it
## before and after that is ordinary road, in percent.
func _glass_of(index: int) -> Vector2:
	var piece: Dictionary = pieces[index]
	if not piece.get("glass", false) or piece.get("pipe", false):
		return Vector2(-1.0, -2.0)
	return Vector2(piece_start[index] + piece_length[index] * clampf(piece.get("glass_in", 0.0), 0.0, 100.0) * 0.01,
			piece_start[index] + piece_length[index] * (1.0 - clampf(piece.get("glass_out", 0.0), 0.0, 100.0) * 0.01))


## All of the road's glass, pieces that follow each other as one stretch.
func glass_stretches() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in pieces.size():
		var part := _glass_of(i)
		if part.y - part.x < 1.0:
			continue
		if found and absf(found[-1].y - part.x) < 0.1:
			found[-1].y = part.y
		else:
			found.append(part)
	return found


## Whether a spot has no walls. Tunnels always have them.
func open_at(s: float) -> bool:
	var seg := piece_at(s)
	return seg.get("open", false) and not seg.get("tunnel", false) and ground_at(s) < 0.5


## The weather that hangs over the road at a spot, or "". Never under a roof.
func zone_at(s: float) -> String:
	return zone_of(piece_at(s))


func zone_of(seg: Dictionary) -> String:
	return "" if seg.get("tunnel", false) else seg.get("weather", "")


## Every kind of weather that hangs over a piece of this track, on any path.
func zone_kinds() -> Array[String]:
	var kinds: Array[String] = []
	var left: Array = segments.duplicate()
	while not left.is_empty():
		var seg: Dictionary = left.pop_back()
		for path: Array in seg.get("paths", []):
			left.append_array(path)
		var kind: String = seg.get("weather", "")
		if Weather.is_zone(kind) and kind not in kinds:
			kinds.append(kind)
	return kinds


## -1 for an energy strip on the left, 1 for the right, 0 for none.
func recharge_side(s: float) -> int:
	return recharge_of(piece_at(s))


func recharge_of(piece: Dictionary) -> int:
	match piece.get("recharge", ""):
		"left": return -1
		"right": return 1
	return 0


## The first place where two stretches of road collide, as [road, how far along
## it, the other road, how far along that one], or [].
func find_meeting(clearance: float) -> Array:
	var all := roads()
	for a in all.size():
		for b in range(a, all.size()):
			var spot := all[a]._meets(all[b], clearance)
			if not spot.is_empty():
				return [all[a], spot[0], all[b], spot[1]]
	return []


## The segments of the first place where two stretches of road collide, or [].
func find_overlap(clearance: float) -> Array[int]:
	var met := find_meeting(clearance)
	var found: Array[int] = []
	if not met.is_empty():
		for k: int in [0, 2]:
			var road: TrackLayout = met[k]
			found.append(road.split if road.parent else segment_index(met[k + 1]))
	return found


## Where this road and another (or itself) come too close, or [].
func _meets(other: TrackLayout, clearance: float) -> Array:
	var stride := maxi(int(12.0 / _ds), 1)
	var stride_other := maxi(int(12.0 / other._ds), 1)
	var skip := 150.0
	for i in range(0, _pos.size(), stride):
		for j in range(i + int(skip / _ds) if other == self else 0, other._pos.size(), stride_other):
			var gap := other._pos[j] - _pos[i]
			if gap.length_squared() > clearance * clearance or absf(gap.dot(_basis[i].y)) > 12.0:
				continue
			if other == self:
				if not parent and length - (j - i) * _ds < skip:
					break
				if _in_flat(i * _ds, j * _ds):
					continue
			elif _may_touch(i * _ds, other, j * other._ds):
				continue
			return [i * _ds, j * other._ds]
	return []


## Finds where the lap crosses itself on straight, level road: there the two
## roads may share the ground.
func _find_flats() -> void:
	flats.clear()
	if crossings != "flat" or parent or not errors.is_empty():
		return
	var n := _pos.size()
	var stride := maxi(int(30.0 / _ds), 1)
	var skip := int(150.0 / _ds)
	for i in range(0, n - stride, stride):
		var from := Vector2(_pos[i].x, _pos[i].z)
		var along := Vector2(_pos[i + stride].x, _pos[i + stride].z) - from
		for j in range(i + skip, n - stride, stride):
			if n - (j - i) < skip:
				break
			var start := Vector2(_pos[j].x, _pos[j].z) - from
			if start.length_squared() > 8100.0:
				continue
			var other := Vector2(_pos[j + stride].x, _pos[j + stride].z) - from - start
			var both := along.cross(other)
			if absf(both) < 0.001:
				continue
			var u := start.cross(other) / both
			var v := start.cross(along) / both
			if u < 0.0 or u >= 1.0 or v < 0.0 or v >= 1.0:
				continue
			var flat := _flat((i + u * stride) * _ds, (j + v * stride) * _ds)
			if not flat.is_empty() and not _beside_flat(flat):
				flats.append(flat)


## Whether a crossing shares a stretch of road with one that is there already. Each
## stretch opens its walls for one other road only, so here one road has to go over.
func _beside_flat(flat: Dictionary) -> bool:
	for other: Dictionary in flats:
		for s: float in [flat.a, flat.b]:
			for s_other: float in [other.a, other.b]:
				if absf(s - s_other) < flat.reach + other.reach:
					return true
	return false


## The crossing of two spots on the lap, or {} if the road isn't straight, level
## and plain all the way through it for both.
func _flat(s_a: float, s_b: float) -> Dictionary:
	var first := frame_at(s_a)
	var second := frame_at(s_b)
	var turn := atan2(-first.basis.z.cross(second.basis.z).y, first.basis.z.dot(second.basis.z))
	if absf(sin(turn)) < 0.64 or absf(first.origin.y - second.origin.y) > 0.5:
		return {}
	# Far enough apart along the lap that a ship is plainly on one road or the other.
	if minf(absf(s_b - s_a), length - absf(s_b - s_a)) < 400.0:
		return {}
	var reach := (Track.ROAD_HALF_WIDTH + 7.5) * (1.0 + absf(cos(turn))) / absf(sin(turn)) + 12.0
	for pair: Array in [[s_a, first], [s_b, second]]:
		# Every 10 m or so, so that no piece is short enough to lie between two spots.
		var spots := ceili(reach / 10.0)
		for k in range(-spots, spots + 1):
			var s: float = pair[0] + reach * k / spots
			# The start line and the grid stay clear of it.
			if s < 60.0 or s > length - 140.0:
				return {}
			var frame := frame_at(s)
			var middle: Transform3D = pair[1]
			if frame.basis.y.y < 0.9995 or frame.basis.z.dot(middle.basis.z) < 0.9995 or absf(frame.origin.y - middle.origin.y) > 0.3:
				return {}
			var seg := piece_at(s)
			if keeps_shape(seg) or seg.get("tunnel", false) or seg.get("open", false) or own_way(s) != null:
				return {}
	return {"a": s_a, "b": s_b, "turn": turn, "reach": reach}


## Whether two spots on the lap are where it crosses itself on the flat.
func _in_flat(s: float, s_other: float) -> bool:
	for flat: Dictionary in flats:
		var near: float = Track.CLEARANCE / absf(sin(flat.turn)) + 15.0
		if absf(s - flat.a) < near and absf(s_other - flat.b) < near:
			return true
	return false


## The flat crossing a spot is in, seen from the road it is on: {at: its middle on
## this road, to: its middle on the other road, turn: how far to the right the
## other road points, reach}. {} if it is in none.
func flat_at(s: float) -> Dictionary:
	if parent or flats.is_empty():
		return {}
	s = fposmod(s, length)
	for flat: Dictionary in flats:
		if absf(s - flat.a) < flat.reach:
			return {"at": flat.a, "to": flat.b, "turn": flat.turn, "reach": flat.reach}
		if absf(s - flat.b) < flat.reach:
			return {"at": flat.b, "to": flat.a, "turn": -flat.turn, "reach": flat.reach}
	return {}


## The same spot, as the other road of a flat crossing sees it: (s, x). INF if
## it isn't in one.
func across_flat(s: float, x: float) -> Vector2:
	var flat := flat_at(s)
	if flat.is_empty():
		return Vector2.INF
	var along: float = fposmod(s, length) - flat.at
	var turn: float = flat.turn
	return Vector2(flat.to + x * sin(turn) + along * cos(turn), x * cos(turn) - along * sin(turn))


## Whether the edge on x's side is part of the other road at a flat crossing, so
## that there is no wall and a ship can drive across.
func flat_through(s: float, x: float) -> bool:
	var there := across_flat(s, signf(x) * Track.ROAD_HALF_WIDTH)
	return there != Vector2.INF and absf(there.y) < Track.ROAD_HALF_WIDTH - 2.0


## Two roads of the same split run side by side near its ends, and all roads run
## into the next one along the lap.
func _may_touch(s: float, other: TrackLayout, s_other: float) -> bool:
	var mine := own_way(s)
	var theirs := other.own_way(s_other)
	if mine == null or theirs == null or mine.split != theirs.split:
		var lap := parent if parent else self
		var gap := absf(_on_lap(s) - other._on_lap(s_other))
		return minf(gap, lap.length - gap) < 150.0
	for pair: Array in [[mine, s if parent else s - mine.from_s], [theirs, s_other if other.parent else s_other - theirs.from_s]]:
		for step in [-40.0, 0.0, 40.0]:
			if minf(pair[0].seam_at(pair[1] + step, -1.0), pair[0].seam_at(pair[1] + step, 1.0)) < FAR - 1.0:
				return true
	return false


## How far along the lap a spot is, measured from the nearest end of a path.
func _on_lap(s: float) -> float:
	if not parent:
		return s
	return from_s + s if s < length / 2.0 else to_s - (length - s)
