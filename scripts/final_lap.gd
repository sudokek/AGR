class_name FinalLap
## The end of the grand final that a career starts with: the game opens with it out of the
## champion's cockpit (LastLap, Opening), and the old TV in the shed shows how it ends
## (CareerShedRace). Both ask here who is where, so it is one and the same race.
##
## The others race hard and bang into each other. The champion never touches anybody. He is exact,
## and he sets them up: he shows himself in a gap until two of them close it and hit each other,
## and is through by then, and one of them is in the wall. He comes past by a later brake, a better
## line or more speed off a corner, and one of them even gets back in front of him for a while. Two
## are at each other's throats until the heavy one puts the light one into the wall. He sees the way
## round what is left in one look, and with the next he marks the heavy one. In the end he follows that
## one for a moment, and stays beside him until he goes for him too, and hits nothing, as he
## boosts. He doesn't cheat, he is just that good. All times are seconds before he is over the line.

## The map of the final. To move it to another one, change this name. Where the corners are is
## read from the map, see learn().
const TRACK := "redline"
const CHAMPION := "nemesis_01"
## The heavy one, who comes in second, and the one who is out.
const HEAVY := "zeus_01"
const OUT := "icarus_01"
## How fast they are (m/s): as over the ground in a race, a little past Mach 5.
const PACE := 800.0
## Everybody else. Who is where is in data/final_lap.json, which tools/make_final_lap.gd writes: how far in
## front of the champion they are and how far to the right of the middle of the road, in tenths of
## a metre, every so many seconds from FROM till TILL.
const RIVALS := ["zeus_01", "icarus_01", "apollo_01", "pegasus_01", "athena_01", "sleipnir_01", "ares_01", "artemis_01", "orion_01", "nike_01"]
const DATA := "res://data/final_lap.json"
const FROM := 72.0
const TILL := -9.0
const EVERY := 0.1
## Who ends up in the wall, and when: the one the heavy one is after, and one that he has set up.
const OUTS := {OUT: IN_WALL, "nike_01": 13.9}
const IN_WALL := 20.95
## He gets to the speed that the race is flown at as the song drops, with a boom, and is still
## getting there for so many seconds before. Then when he boosts out of the way of the heavy one, who
## goes for him, and once more down to the line.
const SURGE := 66.05
const GETS_THERE := 1.6
const BOOST := 5.8
const LAST_BOOST := 1.2

static var _ways := {}
static var _hits := []
static var _passes := []
static var _boosts := {}


## Has to be called before anybody is asked for.
static func learn() -> void:
	if _ways:
		return
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for id: String in known.ways:
		_ways[id] = PackedFloat32Array(known.ways[id])
	_hits = known.hits
	_passes = known.passes
	_boosts = known.boosts


## Where somebody is `left` seconds before the champion is over the line: how far along (m, the line
## is at 0) and how far from the middle of the road.
static func at(id: String, left: float) -> Vector2:
	var way: PackedFloat32Array = _ways[id]
	var last := way.size() / 2 - 1
	var along := clampf((FROM - left) / EVERY, 0.0, last - 0.001)
	var i := int(along)
	var before := maxi(i - 1, 0) * 2
	var after := mini(i + 2, last) * 2
	var share := along - i
	i *= 2
	var ahead := cubic_interpolate(way[i], way[i + 2], way[before], way[after], share) * 0.1
	var aside := cubic_interpolate(way[i + 1], way[i + 3], way[before + 1], way[after + 1], share) * 0.1
	return Vector2(-left * PACE + ahead + (_late(left) if id == CHAMPION else 0.0), aside)


## Every hit that shows: when, between whom, and how hard. None of them is the champion's.
static func hits() -> Array:
	return _hits


## When he is level with somebody, be it that he comes past them or they past him, and how far apart
## they are then (m).
static func passes() -> Array:
	return _passes


## How hard somebody's engines burn: 1 is full throttle, which is the least that anybody does, and 2
## a boost.
static func power(id: String, left: float) -> float:
	if id == CHAMPION:
		return 1.0 + thrust(left)
	var most := 0.0
	for boost: Array in _boosts.get(id, []):
		most = maxf(most, smoothstep(boost[0], float(boost[0]) - 0.12, left) * smoothstep(float(boost[1]) - 0.45, boost[1], left))
	return 1.0 + most


## How much further on he still is before he gets to full speed, as he was slower until then (m).
static func _late(left: float) -> float:
	var x := (left - SURGE) / GETS_THERE
	if x <= 0.0:
		return 0.0
	return PACE * 0.5 * GETS_THERE * (x * x * x - x * x * x * x * 0.5 if x < 1.0 else x - 0.5)


## How hard he is pushed forward, 0 to 1: as he gets to full speed, and by his boosts.
static func thrust(left: float) -> float:
	var since := SURGE - left
	var surge := smoothstep(-GETS_THERE, 0.0, since) * 0.45 if since < 0.0 else lerpf(0.45, 1.0, minf(since / 0.1, 1.0)) * exp(-since * 0.75)
	var boost := smoothstep(BOOST + 0.05, BOOST - 0.2, left) * smoothstep(BOOST - 2.4, BOOST - 1.2, left)
	return maxf(maxf(surge, boost), smoothstep(LAST_BOOST + 0.05, LAST_BOOST - 0.2, left) * (1.0 - smoothstep(-0.2, -1.4, left)))


## Whom he looks at: from when, until when he is back on the road, how much of the way there his
## head goes, and how far at most (rad), and how much closer he looks (degrees). The rest is his eyes.
const GLANCES := [[IN_WALL + 0.95, IN_WALL - 0.5, OUT, 0.6, 0.3, 24.0], [IN_WALL - 0.6, IN_WALL - 1.6, HEAVY, 0.5, 0.1, 6.0], [15.0, 13.5, "nike_01", 0.6, 0.3, 24.0], [BOOST + 1.35, BOOST - 0.4, HEAVY, 0.72, 0.8, 0.0]]


## The crash is seen slower: how much, and where it starts to, is, and ends.
const SLOW := 0.42
const SLOWED := [0.75, 0.45, -0.42, -0.75]
const STEPS := 240.0

static var _times := PackedFloat32Array()


## How fast it is seen at a moment, as a share.
static func pace(left: float) -> float:
	var since := left - IN_WALL
	return lerpf(1.0, SLOW, smoothstep(SLOWED[0], SLOWED[1], since) * smoothstep(SLOWED[3], SLOWED[2], since))


## How many seconds before the line it is when so many real ones are left. The slow part takes longer.
static func left_at(real: float) -> float:
	if real <= 0.0:
		return real
	if _times.is_empty():
		var sum := 0.0
		_times.append(0.0)
		for i in int((IN_WALL + SLOWED[0] + 0.1) * STEPS):
			sum += 1.0 / STEPS / pace((i + 0.5) / STEPS)
			_times.append(sum)
	var last := _times.size() - 1
	if real >= _times[last]:
		return last / STEPS + real - _times[last]
	var i := _times.bsearch(real)
	return (i - inverse_lerp(_times[i], _times[i - 1], real)) / STEPS
