class_name RaceTape
extends RefCounted
## A race of the career as it was driven: where everybody was, ten times a second. The big
## screen in the hall plays the best seconds of it again, see RaceReplay. Only the last race
## is kept, and only in memory. The others are read from Replays, which has all of them.

## Notes in a second.
const RATE := 10
## Numbers in a note, and where each begins: where the ship is, how it is turned, which way is
## up from the road, how far it has raced, its place, and how far it is from the middle.
const SIZE := 13
const TURN := 3
const UP := 7
const RACED := 10
const PLACE := 11
const ACROSS := 12
## Seconds that are shown of somebody.
const LONG := 7.0
## Everybody passes somebody right after the start, and all in the same place, so that doesn't
## count until here.
const FIRST := 25.0
## Seconds into a finish until they are over the line.
const LINE := 5.2
## A race that was left before this many seconds is none, and nothing is noted after so many.
const SHORTEST := 20.0
const LONGEST := 900.0
## Ships this near (m) are in the picture too, but no more than so many.
const NEAR := 130.0
const MOST := 9
## A staged run: how far the others are behind the first and from the middle of the road (m),
## and how fast all of them are (m/s), all of it over the ground.
const FIELD: Array[Vector2] = [Vector2(0, -3), Vector2(13, 5), Vector2(31, -8), Vector2(52, 3), Vector2(70, -12)]
const PACE := 250.0

## The last race, or null before the first one, and whether the screen has had it on yet.
static var last: RaceTape
static var was_shown := false

## The map's file.
var path := ""
## By racer, and Career.YOU for the player: the ship as ShipBuild.model() takes it, and the
## notes. Those of somebody who was wrecked end there.
var looks := {}
var notes := {}
## Seconds from the start until they were over the line, or were wrecked.
var finished := {}
var wrecked := {}
## What race it was, and the place the player came in. Empty for the last one.
var event := ""
var place := 0


func has(id: String) -> bool:
	return notes.has(id) and (notes[id] as PackedFloat32Array).size() >= SIZE * 2


## Seconds from the start to somebody's last note.
func end_of(id: String) -> float:
	return ((notes[id] as PackedFloat32Array).size() / SIZE - 1) / float(RATE)


func is_there(id: String, time: float) -> bool:
	return has(id) and time <= end_of(id) + 0.001


## Where a ship was at a time between two notes, without its size.
func ship_at(id: String, time: float) -> Transform3D:
	var list: PackedFloat32Array = notes[id]
	var count := list.size() / SIZE
	var at := clampf(time * RATE, 0.0, count - 1.0)
	var i := mini(int(at), count - 2)
	var before := maxi(i - 1, 0)
	var after := mini(i + 2, count - 1)
	var spot := _spot(list, i).cubic_interpolate(_spot(list, i + 1), _spot(list, before), _spot(list, after), at - i)
	var turn := _turn(list, i).spherical_cubic_interpolate(_turn(list, i + 1), _turn(list, before), _turn(list, after), at - i)
	return Transform3D(Basis(turn.normalized()), spot)


## Which way is up from the road where somebody was.
func up_at(id: String, time: float) -> Vector3:
	var i := _note(id, time) + UP
	var list: PackedFloat32Array = notes[id]
	return Vector3(list[i], list[i + 1], list[i + 2])


## How far they had raced, and how far they were from the middle of the road.
func raced_at(id: String, time: float) -> float:
	return _between(id, time, RACED)


func across_at(id: String, time: float) -> float:
	return _between(id, time, ACROSS)


## A number of the notes at a time between two of them.
func _between(id: String, time: float, which: int) -> float:
	var list: PackedFloat32Array = notes[id]
	var count := list.size() / SIZE
	var at := clampf(time * RATE, 0.0, count - 1.0)
	var i := mini(int(at), count - 2)
	return lerpf(list[i * SIZE + which], list[(i + 1) * SIZE + which], at - i)


func _note(id: String, time: float) -> int:
	return clampi(roundi(time * RATE), 0, (notes[id] as PackedFloat32Array).size() / SIZE - 1) * SIZE


static func _spot(list: PackedFloat32Array, i: int) -> Vector3:
	return Vector3(list[i * SIZE], list[i * SIZE + 1], list[i * SIZE + 2])


static func _turn(list: PackedFloat32Array, i: int) -> Quaternion:
	var at := i * SIZE + TURN
	return Quaternion(list[at], list[at + 1], list[at + 2], list[at + 3]).normalized()


## When somebody's best seconds begin: those before they were wrecked, or in which they passed
## the most, or else their finish.
func best(id: String) -> float:
	var latest := maxf(end_of(id) - LONG, 0.0)
	if wrecked.has(id):
		return latest
	var list: PackedFloat32Array = notes[id]
	var span := roundi(LONG * RATE)
	var out := _count_wrecks(list.size() / SIZE)
	var most := 0
	var from := 0
	var to := 0
	for i in range(roundi(FIRST * RATE), list.size() / SIZE - span):
		# Whoever was wrecked wasn't passed.
		var passed := int(list[i * SIZE + PLACE] - list[(i + span) * SIZE + PLACE]) - out[i + span] + out[i]
		if passed > most or passed == most and i > to + 1:
			most = passed
			from = i
		if passed == most:
			to = i
	if most > 0:
		# So that it happens in the middle of them.
		return (from + to) * 0.5 / RATE
	return clampf(finished.get(id, INF) - LINE, 0.0, latest)


## How many were out by each note.
func _count_wrecks(count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	for time: float in wrecked.values():
		for i in range(ceili(time * RATE), count):
			out[i] += 1
	return out


## Who was close to somebody in the seconds from there on, the closest first.
func near(id: String, from: float) -> Array[String]:
	var closest := {}
	for other: String in notes:
		if other == id:
			continue
		for i in 5:
			var time := from + LONG * i / 4.0
			if is_there(other, time):
				var apart := _spot(notes[id], _note(id, time) / SIZE).distance_to(_spot(notes[other], _note(other, time) / SIZE))
				closest[other] = minf(closest.get(other, NEAR), apart)
	var found: Array[String] = []
	for other: String in closest:
		if closest[other] < NEAR:
			found.append(other)
	found.sort_custom(func(a: String, b: String) -> bool: return closest[a] < closest[b])
	found.resize(mini(found.size(), MOST))
	return found


## One of the career's races from Replays, or null if its map isn't what it was. Takes about a
## second, so it is for another thread.
static func from_replay(one: Dictionary) -> RaceTape:
	var road := TrackLayout.load_file(one.path)
	if not road.errors.is_empty() or road.shape() != one.get("shape"):
		return null
	var kept := RaceRecorder.read(one.file_at)
	if kept.is_empty() or int(kept.size) != RaceRecorder.SIZE:
		return null
	var tape := RaceTape.new()
	tape.path = one.path
	tape.event = str(one.get("event", ""))
	tape.place = int(one.get("place", 0)) if one.get("result") == "finished" else 0
	var from: PackedFloat32Array = kept.notes
	var ships: Array = kept.ships
	var roads := road.roads()
	# It has more notes in a second than are needed here.
	var step := maxi(roundi(float(Engine.physics_ticks_per_second) / int(kept.every) / RATE), 1)
	var width := ships.size() * RaceRecorder.SIZE
	var count := from.size() / width / step
	var raced: Array[PackedFloat32Array] = []
	for i in ships.size():
		var id: String = Career.YOU if ships[i].get("player", false) else str(ships[i].id)
		var far := PackedFloat32Array()
		var last_s := 0.0
		var alive_until := 0
		for k in count:
			var at := k * step * width + i * RaceRecorder.SIZE
			var what := int(from[at + 8])
			var layout: TrackLayout = roads[clampi(what / RaceRecorder.ROAD - 1, 0, roads.size() - 1)]
			var s := from[at + 7]
			if layout.parent:
				s = lerpf(layout.from_s, layout.to_s, s / layout.length)
			# Whoever is still behind the line on the grid has raced less than nothing.
			far.append(s - (road.length if s > road.length * 0.5 else 0.0) if k == 0 else far[k - 1] + wrapf(s - last_s, -road.length * 0.5, road.length * 0.5))
			last_s = s
			if what & RaceRecorder.ALIVE:
				alive_until = k + 1
			if what & RaceRecorder.HOME and not tape.finished.has(id):
				tape.finished[id] = k / float(RATE)
		if alive_until < count and not tape.finished.has(id):
			tape.wrecked[id] = alive_until / float(RATE)
		raced.append(far)
		tape.looks[id] = ships[i].look
		tape.notes[id] = PackedFloat32Array()
	var ids: Array = tape.notes.keys()
	for k in count:
		var order := []
		for i in ids.size():
			var home: float = tape.finished.get(ids[i], INF)
			order.append([1e9 - home if home <= k / float(RATE) else raced[i][k], i])
		order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for rank in order.size():
			var i: int = order[rank][1]
			if tape.wrecked.get(ids[i], INF) <= k / float(RATE):
				continue
			var at := k * step * width + i * RaceRecorder.SIZE
			var layout: TrackLayout = roads[clampi(int(from[at + 8]) / RaceRecorder.ROAD - 1, 0, roads.size() - 1)]
			var spot := Vector3(from[at], from[at + 1], from[at + 2])
			var under := layout.on_road(from[at + 7], 0.0)
			var turned := Quaternion(from[at + 3], from[at + 4], from[at + 5], from[at + 6])
			_write(tape.notes[ids[i]], Transform3D(Basis(turned.normalized()), spot), under.basis.y.normalized(), raced[i][k], rank + 1, (spot - under.origin).dot(under.basis.x.normalized()))
	return tape


## A race that nobody drove: a few seconds of these ships, first to last, on some good stretch
## of the road. `of` has their ships in the same order.
static func staged(ids: Array[String], of: Array[Dictionary], map: String, road: TrackLayout) -> RaceTape:
	var tape := RaceTape.new()
	tape.path = map
	var from := _stretch(road)
	for i in mini(ids.size(), FIELD.size()):
		var list := PackedFloat32Array()
		for k in roundi(LONG * RATE) + 2:
			var time := k / float(RATE)
			# The second one gets closer all the time.
			var s := from + time * PACE - FIELD[i].x * (1.0 - 0.45 * smoothstep(1.0, LONG, time) if i == 1 else 1.0)
			var x := FIELD[i].y + sin(time * 0.8 + i * 1.7) * 1.8
			var at := road.on_road(fposmod(s, road.length), x)
			var lean := clampf(-road.turn_curve(s) * 60.0, -0.5, 0.5) - cos(time * 0.8 + i * 1.7) * 0.05
			_write(list, at * Transform3D(Basis(Vector3.BACK, lean), Vector3(0, 1.1 + sin(time * 2.3 + i) * 0.08, 0)), at.basis.y, s, i + 1, x)
		tape.looks[ids[i]] = of[i]
		tape.notes[ids[i]] = list
	return tape


## Where some road begins that is long enough and has no jumps, loops or splits: anywhere on
## the lap, or else before the finish line.
static func _stretch(road: TrackLayout) -> float:
	var long := PACE * (LONG + 0.5)
	var back := FIELD[-1].x + 10.0
	var from := randf()
	for i in 40:
		var s := fposmod(from + i / 40.0, 1.0) * road.length
		if s > back and s + long < road.length and road._is_plain(s - back, s + long):
			return s
	return road.length - PACE * LINE


static func _write(list: PackedFloat32Array, there: Transform3D, up: Vector3, raced: float, place: int, across: float) -> void:
	var turned := there.basis.get_rotation_quaternion()
	list.append_array([there.origin.x, there.origin.y, there.origin.z, turned.x, turned.y, turned.z, turned.w, up.x, up.y, up.z, raced, place, across])


## Notes a race down while it is driven. Goes into the race's scene, after the racers.
class Recorder extends Node:
	var _racers: Racers
	var _ships: Array[Ship]
	var _tape: RaceTape
	var _count := 0


	func _init(racers: Racers) -> void:
		_racers = racers
		_ships = racers.everybody()
		racers.over.connect(_on_over)
		_begin()


	func _begin() -> void:
		_count = 0
		_tape = RaceTape.new()
		_tape.path = TrackLayout.current_path
		for ship in _ships:
			_tape.looks[_id(ship)] = Career.now.ship.duplicate() if ship == _racers.own() else ship.look
			_tape.notes[_id(ship)] = PackedFloat32Array()


	func _id(ship: Ship) -> String:
		return Career.YOU if ship == _racers.own() else ship.racer


	func _physics_process(delta: float) -> void:
		if not _racers.running:
			if _count:
				# Back to the grid for another one.
				_keep()
				_begin()
			return
		# In the tick that is nearest to it, so that all notes are equally far apart.
		if _racers.clock < _count / float(RATE) - delta * 0.5 or _count > LONGEST * RATE:
			return
		_count += 1
		for ship in _ships:
			if not _racers.outs.has(ship):
				RaceTape._write(_tape.notes[_id(ship)], ship.seen_at(), ship.basis.y, ship.raced(), ship.place, ship.x)


	func _on_over(ship: Ship) -> void:
		var when: Dictionary = _tape.wrecked if _racers.outs.has(ship) else _tape.finished
		when[_id(ship)] = _racers.clock


	func _exit_tree() -> void:
		_keep()


	## One that the player gave up right away leaves the race from before.
	func _keep() -> void:
		if _count > SHORTEST * RATE or _tape.finished.has(Career.YOU) or _tape.wrecked.has(Career.YOU):
			RaceTape.last = _tape
			RaceTape.was_shown = false
