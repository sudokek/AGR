class_name GarageWork
extends Node3D
## What is being done to the player's ship in the campaign's race hall, and who does it: the
## player in person, alone in the corner, and later on with a crew. It is always what is really
## the matter with the ship: whatever the last race broke is welded right where it broke, what
## was bought since then is bolted on, and a ship with nothing wrong is made ready.
##
## GarageCareer makes one and calls refresh() when something changed. Where somebody can stand is
## worked out from the ship's own shape, so that it suits every ship: beside it and not inside,
## and not in front of it for whoever looks from the first view. Whoever works on the ship stands
## on what it stands on and turns along with it. There, x is right of the ship and -z ahead.

enum Mode { WORK, BACK, TILTED, LEAVING }

## What the corner, the bay and the middle have:
##   crew    who is there beside the player, and which of them are women
##   floors  how far out each step of the stand goes and how high it is (m)
##   rides   how far out somebody on the stand can be (m)
##   step    the least height of the step under whoever works: the corner's cart has no room on it
##   watch   where those stand who only look: the player, and in the middle the engineer too
##   aside   where big things stand around the ship, as x, z and which way they are turned
##   engine  the same for an engine that is out
##   back    where everybody waits while the parts shop is open
const PLACES: Array[Dictionary] = [
	{
		"crew": [], "floors": [], "rides": 4.2, "step": 0.3, "watch": [], "idle": [Vector2(4.2, -3.8)],
		"aside": [Vector3(4.9, 0.9, -0.5), Vector3(3.0, -4.9, 0.7), Vector3(5.2, -0.9, -0.9)], "engine": Vector3(5.2, 1.0, -1.79),
		"back": [Vector2(-3.0, -4.9)]},
	{
		"crew": [false, true, false], "floors": [Vector2(4.36, 0.3)], "rides": 4.05, "step": 0.0, "watch": [Vector2(4.7, 3.2)], "idle": [Vector2(4.2, -3.75), Vector2(2.9, -4.7)],
		"aside": [Vector3(5.8, 0.2, -0.5), Vector3(2.5, -5.2, 0.7), Vector3(5.4, -1.6, -0.9)], "engine": Vector3(5.9, 0.3, 0.5),
		"back": [Vector2(-3.5, -4.4), Vector2(-2.3, -5.1), Vector2(-4.5, -3.3), Vector2(-1.1, -5.6)]},
	{
		"crew": [true, false, true, false, true, false], "floors": [Vector2(5.06, 0.82), Vector2(7.24, 0.42)], "rides": 4.75, "step": 0.0, "watch": [Vector2(4.6, 3.6), Vector2(5.5, 3.1)], "idle": [Vector2(4.6, -4.0), Vector2(3.4, -5.1)],
		"aside": [Vector3(6.3, 0.9, -0.5), Vector3(2.6, -5.8, 0.7), Vector3(6.2, -1.2, -0.9)], "engine": Vector3(6.3, 0.2, 0.3),
		"back": [Vector2(-3.7, -4.8), Vector2(-4.7, -3.9), Vector2(-2.6, -5.5), Vector2(-5.5, -2.9), Vector2(-1.4, -5.9), Vector2(-3.4, -6.1), Vector2(-4.7, -5.2)]},
]
## Career.show_damage() draws this many marks at most.
const MOST_MARKS := 7.0
## How tall somebody is with room over the head, standing and kneeling, and half how wide (m).
const TALL := 1.86
const KNEELING := 1.34
const HALF := 0.26
## How far from the work they stand, and how much room each has beside the next (m).
const REACH: Array[float] = [0.6, 0.74]
const APART := 1.05
## More of somebody than this must not be in front of the ship in the views below.
const MOST_COVER := 0.13
const VIEWS: Array[String] = ["door", "ship"]
## Between these shares of the picture in the last of them there are no words, and it isn't over.
const CLEAR := Vector2(0.05, 0.66)
## Where each upgrade goes on a ship made of parts.
const GOES_ON := {"speed": "engine", "accel": "engine", "boost": "body", "handling": "nose", "strafe": "wings", "armor": "body"}
const WALK := 1.35
const RUN := 3.6
## Seconds until the player is in the cockpit when the ship sets off.
const BOARD := 0.5
## How far the ship is tilted by hand before they step back from it (radians).
const TILT := 0.14
const IRON := Color("4a4d52")
const WOOD := Color("8a7a58")

static var _races := -1
## What each of the player's ships was like when they came back from the last race.
static var _before := {}

var place: GaragePlace
var ship: GarageShip
var _step := 0
var _here := {}
var _mode := Mode.WORK
## Everybody, the player first: {node, way, pace, speed, job, holds}. A job is {act, stand, at,
## rides, holds}: what they do, where they stand and what they do it to.
var _people: Array[Dictionary] = []
var _jobs: Array[Dictionary] = []
var _crew_color := Color.WHITE

# The ship's shape in the space of its stand, and what follows from it.
var _hull := TriangleMesh.new()
var _shape := ""
var _boxes := {}
var _middle := 2.0
var _wide := 4.0
## Where the player looks from in VIEWS, and which way in the last one.
var _eyes: Array[Vector3] = []
var _view := Basis.IDENTITY
var _view_wide := 1.0
var _spots: Array[Dictionary] = []

## What lies and stands around: on the ship's skin, on its stand and on the floor.
var _on_ship := Node3D.new()
var _on_stand := Node3D.new()
var _on_floor := Node3D.new()
var _ship_kit: PlaceKit
var _stand_kit: PlaceKit
var _floor_kit: PlaceKit
var _paint := Color.WHITE
## The spots for big things that are still free.
var _aside: Array = []
var _engine_out := -1
var _bumps: Array[Node] = []


static func make(at: GaragePlace) -> GarageWork:
	var made := GarageWork.new()
	made.place = at
	made.ship = at.ship
	return made


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_step = mini(GaragePlace.LOOKS.keys().find(place.kind), 2)
	_here = PLACES[_step]
	add_child(_on_floor)
	ship.table.add_child(_on_stand)
	ship.body.add_child(_on_ship)
	for i in 1 + (_here.crew as Array).size():
		_people.append({"node": null, "way": [] as Array[Vector3], "pace": 0.0, "speed": WALK, "job": {}, "holds": null})


# --- Who it is ---

## The player as others see them, so with the helmet or mask on.
static func _player() -> Dictionary:
	return {"pilot": Career.now.pilot, "woman": Career.now.woman, "head": Career.now.head, "covered": true}


func _dress() -> void:
	var changed := _crew_color != place.color
	_crew_color = place.color
	for i in _people.size():
		var who := _player() if i == 0 else {"crew": _crew_color, "woman": _here.crew[i - 1], "seed": i + 3}
		var node: PilotFigure = _people[i].node
		if node == null:
			node = PilotFigure.make(who)
			_people[i].node = node
			add_child(node)
		elif i == 0 and (node.look.pilot != who.pilot or node.look.woman != who.woman) or i > 0 and changed:
			node.wear(who)


# --- What the ship is like ---

## Where the ship's own space is in that of its stand, while nobody tilts it.
func _rest() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * GarageShip.SIZE), Vector3(0, ship.high - ship._low * GarageShip.SIZE, 0))


## Takes the ship's shape, for finding out where there is room and what can be reached.
func _measure() -> void:
	if _shape == ship._shape_shown:
		return
	_shape = ship._shape_shown
	var rest := _rest()
	var faces := PackedVector3Array()
	_boxes.clear()
	for slot: String in ship._slots:
		var whole := AABB()
		for piece: MeshInstance3D in ship._slots[slot]:
			var at := rest * piece.transform
			faces.append_array(at * piece.mesh.get_faces())
			var box := at * piece.get_aabb()
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
		_boxes[slot] = whole
	_hull = TriangleMesh.new()
	_hull.create_from_faces(faces)
	_middle = rest.origin.y
	_wide = 0.0
	for box: AABB in _boxes.values():
		_wide = maxf(_wide, maxf(-box.position.z, box.end.z))
	_eyes.clear()
	for id in VIEWS:
		var view: Dictionary = place.look.spots[id]
		var turn := Basis(Vector3.UP, -float(view.turn))
		_eyes.append(turn * ((view.eye as Vector3) - ship.position))
		_view = turn * Basis.looking_at((view.aim as Vector3) - (view.eye as Vector3))
		_view_wide = tan(deg_to_rad(float(view.fov) * 0.5)) * 16.0 / 9.0
	_find_spots()


## Whether a line goes through the ship.
func _hits(from: Vector3, till: Vector3) -> bool:
	return not _hull.intersect_segment(from, till).is_empty()


func _floor_at(far: float) -> float:
	for ring: Vector2 in _here.floors:
		if far < ring.x:
			return ring.y
	return 0.0


## Whether somebody this tall fits there without touching the ship or what it stands on.
func _is_free(stand: Vector3, high: float) -> bool:
	if _step == 0 and (absf(stand.x) < 1.55 and absf(stand.z) < 3.1 or absf(stand.x + 0.5) < 1.1 and stand.z > 0.0 and stand.z < 4.1):
		return false
	for k in 9:
		var out := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * HALF if k else Vector3.ZERO
		if _hits(stand + out + Vector3.UP * 0.05, stand + out + Vector3.UP * high):
			return false
	for share: float in [0.35, 0.65, 0.92]:
		var at := stand + Vector3.UP * high * share
		if _hits(at - Vector3(HALF, 0, 0), at + Vector3(HALF, 0, 0)) or _hits(at - Vector3(0, 0, HALF), at + Vector3(0, 0, HALF)):
			return false
	return true


## How much of the ship somebody there hides, and how much of them the ship hides: 0 to 1 each,
## for the worse of the views and for both together.
func _seen_from_views(stand: Vector3, high: float) -> Vector2:
	var covers := 0.0
	var hidden := 0.0
	for eye in _eyes:
		var side := (stand - eye).cross(Vector3.UP).normalized() * 0.18
		var front := 0
		for share: float in [0.3, 0.6, 0.8, 0.96]:
			for way: float in [-1.0, 1.0]:
				var at := stand + side * way + Vector3.UP * high * share
				if _hits(eye, at):
					hidden += 0.125 / _eyes.size()
				elif not _hull.intersect_ray(at, (at - eye).normalized()).is_empty():
					front += 1
		covers = maxf(covers, front / 8.0)
	return Vector2(covers, hidden)


## Whether whoever looks at the ship sees them, and not only words about it.
func _is_in_view(stand: Vector3) -> bool:
	var there := (stand + Vector3.UP - _eyes[-1]) * _view
	var share := 0.5 + 0.5 * there.x / maxf(-there.z, 0.01) / _view_wide
	return share > CLEAR.x and share < CLEAR.y


## How somebody can work at a spot on the ship from that way: {act, stand, at, rides, step, cost},
## or {} if they can't. `way` leads from the spot to them.
func _try(at: Vector3, way: Vector3, far: float, low: bool) -> Dictionary:
	var stand := (at + way * far) * Vector3(1, 0, 1)
	if stand.length() > _here.rides:
		return {}
	var least := _floor_at(stand.length())
	var step: float = _here.step
	if low:
		if at.y - least - step > 1.12 or at.y - least - step < 0.35:
			return {}
	else:
		step = maxf(step, ceilf((at.y - least - 1.5) / 0.3 - 0.01) * 0.3)
		if step > 0.95 or at.y - least - step < 0.85:
			return {}
	stand.y = least + step
	var high := KNEELING if low else TALL
	# Their arms have to get there without going through the ship.
	var from := Vector3(stand.x, clampf(at.y, stand.y + high * 0.55, stand.y + high * 0.82), stand.z)
	if _hits(from, at + (from - at).normalized() * 0.07) or not _is_free(stand, high):
		return {}
	var seen := _seen_from_views(stand, high)
	if seen.x > MOST_COVER:
		return {}
	return {"act": "kneel" if low else "wrench", "stand": stand, "at": at, "rides": true, "step": step, "cost": seen.x * 3.0 + seen.y * 2.0 + absf(far - 0.6) + step * 0.3 + (0.0 if _is_in_view(stand) else 0.6)}


## Whether nobody else is too close to that place.
func _is_alone(stand: Vector3, room := APART) -> bool:
	return not _jobs.any(func(job: Dictionary) -> bool: return job.rides and Vector2(job.stand.x - stand.x, job.stand.z - stand.z).length() < room)


## How crowded it is there: 1 right beside somebody who works at the ship already.
func _crowd(stand: Vector3) -> float:
	var most := 0.0
	for job in _jobs:
		if job.rides:
			most = maxf(most, 1.0 - stand.distance_to(job.stand) / 3.5)
	return most


## The best way to work at one spot on the ship.
func _place_at(at: Vector3) -> Dictionary:
	var best := {}
	for k in 20:
		var way := Vector3(sin(TAU * k / 20.0), 0, cos(TAU * k / 20.0))
		for far in REACH:
			var found := _try(at, way, far, false)
			if found and _is_alone(found.stand) and (best.is_empty() or found.cost < best.cost):
				best = found
	return best


## Spots all round the ship where somebody could work at it.
func _find_spots() -> void:
	_spots.clear()
	var low := INF
	for box: AABB in _boxes.values():
		low = minf(low, box.position.y)
	var sizes: AABB = AABB(Vector3(-2.4, 0, -_wide), Vector3(4.8, 0, _wide * 2.0))
	for high: float in [low + 0.12, _middle - 0.3, _middle, _middle + 0.3]:
		# From both sides along the ship, and from behind.
		for k in 60:
			var from := Vector3.ZERO
			var way := Vector3.ZERO
			if k < 52:
				way = Vector3.RIGHT if k % 2 else Vector3.LEFT
				from = Vector3(0, high, lerpf(sizes.position.z, sizes.end.z, (k / 2 + 0.5) / 26.0)) + way * 5.0
			else:
				way = Vector3.BACK
				from = Vector3((k - 55.5) * 0.45, high, 8.0)
			var hit := _hull.intersect_ray(from, -way)
			if hit.is_empty():
				continue
			var found := _try(hit.position, way, 0.6, high < low + 0.2)
			if found:
				_spots.append(found)


## The best of those near a part of the ship, or anywhere. `low` for whether to kneel there.
func _spot_near(slot := "", low := false, room := APART) -> Dictionary:
	var best := {}
	var least := INF
	var box: AABB = _boxes.get(slot, AABB())
	for spot in _spots:
		if (spot.act == "kneel") != low or not _is_alone(spot.stand, room):
			continue
		var cost: float = spot.cost + _crowd(spot.stand)
		if box.size:
			cost += box.position.max(box.end.min(spot.at)).distance_to(spot.at) * 3.0
		if cost < least:
			least = cost
			best = spot
	return best.duplicate()


## The mark that can be worked at best of these, as a job with its number as "mark".
func _best_mark(marks: Array, left: Array[int]) -> Dictionary:
	var best := {}
	var least := INF
	for i in left:
		var job := _place_at((marks[i] as Transform3D).origin)
		if job and job.cost + _crowd(job.stand) < least:
			least = job.cost + _crowd(job.stand)
			best = job.merged({"mark": i})
	return best


## The part of the ship a spot is on.
func _slot_of(at: Vector3) -> String:
	var found := ""
	var least := INF
	for slot: String in _boxes:
		var box: AABB = _boxes[slot]
		var far := box.position.max(box.end.min(at)).distance_to(at)
		if far < least:
			least = far
			found = slot
	return found


# --- What is the matter with it ---

func _key() -> String:
	return "%s %s" % [ship.choice.get("ship", ""), ship.choice.get("name", "")]


## The marks the last race left, on the ship as it stands.
func _marks_now() -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for mark in ship._marks.get_children():
		if mark is Decal and not mark.is_queued_for_deletion():
			found.append(_rest() * (mark as Decal).transform.orthonormalized())
	return found


func _parts_now() -> Dictionary:
	var parts := {}
	if not GarageShip.is_ready_made(ship.choice):
		for slot: String in ShipTune.PARTS:
			parts[slot] = ship.choice[slot]
	return parts


## Keeps what the ship was like after the race, to know later on what was done to it since.
func _remember(marks: Array[Transform3D]) -> void:
	if Career.now.races != _races:
		_races = Career.now.races
		_before.clear()
	var was: Dictionary = _before.get(_key(), {})
	if was and ShipTune.STATS.keys().any(func(stat: String) -> bool: return Career.now.upgrades[stat] < was.upgrades[stat]):
		was = {}
	if was.is_empty():
		_before[_key()] = {"upgrades": (Career.now.upgrades as Dictionary).duplicate(), "parts": _parts_now(), "marks": marks, "shape": _shape}
	elif marks.size() > was.marks.size() or was.shape != _shape:
		was.marks = marks
		was.shape = _shape


## What was bought for it since the race: {slot, stat}, with no stat for a part of the ship.
func _new_things() -> Array[Dictionary]:
	var was: Dictionary = _before[_key()]
	var found: Array[Dictionary] = []
	for stat: String in ShipTune.STATS:
		if Career.now.upgrades[stat] > was.upgrades[stat]:
			found.append({"slot": GOES_ON[stat], "stat": stat})
	var parts := _parts_now()
	for slot: String in parts:
		if was.parts.get(slot) != parts[slot]:
			found.append({"slot": slot, "stat": ""})
	return found


# --- Who does what ---

## How many hands there are to work on the ship.
func _hands() -> int:
	return maxi(_people.size() - (_here.watch as Array).size(), 1)


func _has_room() -> bool:
	return _jobs.size() < _hands()


## Shows the ship's state again: at once where the player looks, as whoever works there only
## starts to do something else, and walks where there is something else to do.
func refresh() -> void:
	var first: bool = _people[0].node == null
	_dress()
	_measure()
	_plan()
	var mode := _mode_now()
	if mode == Mode.WORK or first:
		_mode = Mode.WORK
		_show_work(true)
		_all_to_work(first)


func _plan() -> void:
	_jobs.clear()
	_aside = (_here.aside as Array).duplicate()
	_put_engine_back()
	for node: Node3D in [_on_ship, _on_stand, _on_floor]:
		GarageCareer._wipe(node)
	_on_ship.transform = _rest().affine_inverse()
	_ship_kit = PlaceKit.new()
	_stand_kit = PlaceKit.new()
	_floor_kit = PlaceKit.new()
	_paint = ShipPaint.main_of(ship.choice)
	var marks := _marks_now()
	_remember(marks)
	var old: Array = _before[_key()].marks
	if Career.now.wrecked:
		_take_apart(marks)
	elif marks:
		_mend(marks, ceili(_hands() * marks.size() / MOST_MARKS))
	for thing in _new_things():
		if _aside:
			_bolt_on(thing)
	if old.size() > marks.size():
		_clean(old.slice(marks.size()))
	_make_ready(marks.is_empty())
	for job in _jobs:
		if job.rides and job.step > 0.0:
			_draw_step(job)
	if _ship_kit._points:
		GarageKit.put(_ship_kit, _on_ship)
	if _stand_kit._points:
		GarageKit.put(_stand_kit, _on_stand)
	if _floor_kit._points:
		GarageKit.put(_floor_kit, _on_floor)


## Welding at the marks, with new plates held up between, and the bent ones on the floor.
func _mend(marks: Array[Transform3D], most: int) -> void:
	var done := 0
	var left: Array[int] = []
	left.assign(range(marks.size()))
	while done < most and left and _has_room():
		var job := _best_mark(marks, left)
		if job.is_empty() or _crowd(job.stand) > 0.55:
			# Nobody gets to the others, or there is no room. They work at the same part then.
			job = _spot_near(_slot_of(marks[left[0]].origin))
			if job.is_empty() or _crowd(job.stand) > 0.55:
				break
			job.mark = left[0]
		left.erase(job.mark)
		job.act = ["weld", "lift", "weld", "wrench", "weld"][done % 5]
		if done == 0:
			_draw_bottles(job)
		if job.act == "lift":
			# Held up in front of its place.
			var way := ((job.at as Vector3) - (job.stand as Vector3)) * Vector3(1, 0, 1)
			job.at = (job.stand as Vector3) + way.normalized() * 0.3 + Vector3.UP * clampf(job.at.y - job.stand.y, 1.15, 1.7)
			job.holds = "plate"
		_jobs.append(job)
		done += 1
	if done == 0 and _has_room():
		# None of the marks can be reached. Then they work next to them.
		var job := _spot_near()
		if job:
			job.act = "weld"
			_jobs.append(job)
	_scatter_plates(1 + marks.size())
	_add_toolbox()


## A wreck: open to the bone where it was hit, its plates on a rack, and an engine out.
func _take_apart(marks: Array[Transform3D]) -> void:
	# The engine and the rack need the room of the first two.
	_aside = _aside.slice(2)
	_take_engine_out()
	marks = marks.filter(func(mark: Transform3D) -> bool: return not _was_on_engine(_rest().affine_inverse() * mark.origin))
	for i in marks.size():
		if i % 2 == 0:
			_draw_opening(marks[i])
	_draw_rack()
	_mend(marks, _hands())


## Bolts on something that is new, its crate standing open.
func _bolt_on(thing: Dictionary) -> void:
	var spot := {}
	if _has_room():
		spot = _spot_near(thing.slot)
		if spot:
			_jobs.append(spot)
	else:
		spot = _spot_near(thing.slot, false, 0.0)
	if thing.stat != "" and spot:
		_draw_device(thing.stat, spot)
	_draw_crate(_next_aside(), thing.stat == "")


## New plates where the marks were, somebody who wipes them, and the torn ones in a bin.
func _clean(marks: Array) -> void:
	var left: Array[int] = []
	left.assign(range(marks.size()))
	for mark: Transform3D in marks:
		_draw_new_plate(mark)
	for i in 2:
		var job := _best_mark(marks, left) if _has_room() else {}
		if job:
			left.erase(job.mark)
			_add_job(job, "wipe")
	if _aside.is_empty():
		return
	var bin := _next_aside()
	_draw_bin(bin)
	if _has_room() and _hands() > 1:
		var out := Vector3(bin.origin.x, 0, bin.origin.z).normalized()
		var stand := bin.origin + out.cross(Vector3.UP) * 1.0
		_jobs.append({"act": "lift", "stand": stand, "at": stand - out.cross(Vector3.UP) * 0.3 + Vector3.UP * 1.12, "rides": false, "holds": "torn"})


## Nothing is wrong, or somebody has nothing else to do: a hose, a rag and a look at everything.
func _make_ready(whole: bool) -> void:
	if _step == 0 and _has_room():
		_add_job(_spot_near("nose"), "wipe")
		if _jobs:
			_draw_bucket(_jobs[0])
	if whole:
		_add_hose()
	_add_job(_spot_near("nose"), "wipe")
	_add_idle()
	_add_job(_spot_near("", true), "kneel")
	_add_job(_spot_near("body"), "wipe")
	while _has_room():
		_add_idle()


func _add_job(job: Dictionary, act: String) -> void:
	if job and _has_room():
		job.act = act
		_jobs.append(job)


## Somebody beside the ship who goes through everything on a tablet.
func _add_idle() -> void:
	if not _has_room():
		return
	var number := _jobs.filter(func(job: Dictionary) -> bool: return job.has("idle")).size()
	var spots: Array = _here.idle
	_jobs.append(_beside(spots[number % spots.size()], "tablet" if number % 2 == 0 else "stand").merged({"idle": true}))


## Standing on the floor there and looking at the ship.
func _beside(at: Vector2, act: String) -> Dictionary:
	return {"act": act, "stand": Vector3(at.x, _floor_at(at.length()), at.y), "at": Vector3(0, _middle, 0), "rides": false}


## What those do who only look: worried, or content.
func _watch(number: int) -> Dictionary:
	if number == 1:
		return _beside(_here.watch[1], "tablet")
	if Career.now.wrecked and _step == 1:
		return _at_engine(true)
	return _beside(_here.watch[0], "think" if Career.repair_price() > 0 else "stand").merged({"at": Vector3(-1.5, _middle, 0.8)}, true)


## Sends everybody to what there is to do, whoever is nearest. `at_once` puts them there.
func _all_to_work(at_once := false) -> void:
	var watch: int = (_here.watch as Array).size()
	var free: Array[int] = []
	for i in _people.size():
		if i < watch:
			_send(i, _watch(i), at_once)
		else:
			free.append(i)
	for job in _jobs:
		var best := free[0]
		var there := (ship.table if job.rides else self as Node3D).global_transform * (job.stand as Vector3)
		for i in free:
			if (_people[i].node as Node3D).global_position.distance_to(there) < (_people[best].node as Node3D).global_position.distance_to(there):
				best = i
		free.erase(best)
		_send(best, job, at_once)
	_tell_bumps()


# --- Getting there ---

func _mode_now() -> Mode:
	if place.is_leaving():
		return Mode.LEAVING
	if place.look.hand:
		return Mode.BACK
	return Mode.TILTED if absf(ship._tilt) > TILT else Mode.WORK


func _process(delta: float) -> void:
	if _people[0].node == null:
		return
	var mode := _mode_now()
	if mode != _mode:
		var was := _mode
		_mode = mode
		match mode:
			Mode.WORK:
				if was != Mode.TILTED:
					_measure()
					_plan()
				_show_work(true)
				_all_to_work(was == Mode.LEAVING)
			Mode.TILTED:
				_step_back()
			Mode.BACK:
				_show_work(false)
				for i in _people.size():
					_send(i, _beside(_here.back[i], ["stand", "tablet", "think"][i % 3]), false)
			Mode.LEAVING:
				_set_off()
	for i in _people.size():
		_move(_people[i], delta)
	if mode == Mode.LEAVING:
		_climb_in(delta)
	if _bumps.is_empty() and place.look.bumps and place.look.bumps.is_whole:
		_tell_bumps()


## Sends one of them to a job: on foot, or `at_once`.
func _send(number: int, job: Dictionary, at_once: bool, speed := WALK) -> void:
	var one := _people[number]
	var node: PilotFigure = one.node
	var under: Node3D = ship.table if job.rides else self as Node3D
	if node.get_parent() != under:
		node.reparent(under)
	node.show()
	one.job = job
	one.speed = speed
	one.way = [] as Array[Vector3]
	_hold(one, "")
	if at_once or node.position.distance_to(job.stand) < 0.12:
		_arrive(one)
	else:
		one.way = _way_to(node.position, job.stand, job.rides)
		node.act("stand")


func _arrive(one: Dictionary) -> void:
	var node: PilotFigure = one.node
	var job: Dictionary = one.job
	node.position = job.stand
	one.pace = 0.0
	node.ground = ship.table if job.rides else null
	node.act(job.act, job.at)
	_hold(one, job.get("holds", ""))


## Puts a plate in their hands, or takes it away.
func _hold(one: Dictionary, what: String) -> void:
	if one.holds:
		(one.holds as Node).queue_free()
		one.holds = null
	if what == "":
		return
	var job: Dictionary = one.job
	var kit := PlaceKit.new()
	var far := Vector2(job.at.x - job.stand.x, job.at.z - job.stand.z).length()
	kit.to = Transform3D(Basis.IDENTITY, Vector3(0, job.at.y - job.stand.y, -far))
	if what == "plate":
		_new_plate(kit, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.14, -0.03)), Vector2(0.66, 0.46))
	else:
		_torn_plate(kit, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.05, -0.04)), 0.3)
	one.holds = GarageKit.put(kit, one.node)


## The way there: straight if the ship isn't between, or else round it.
func _way_to(from: Vector3, till: Vector3, rides: bool) -> Array[Vector3]:
	var way: Array[Vector3] = []
	# The ship as it is turned now, for whoever isn't on its stand.
	var turned := Transform3D.IDENTITY if rides else ship.table.transform.affine_inverse()
	if not _is_open(turned * from, turned * till):
		var far := maxf(_wide * 0.62, 3.5)
		var a := atan2(from.x, from.z)
		var by := angle_difference(a, atan2(till.x, till.z))
		var steps := maxi(ceili(absf(by) / 0.4), 1)
		for k in steps + 1:
			var b := a + by * k / steps
			way.append(Vector3(sin(b), 0, cos(b)) * far)
	way.append(till)
	return way


## Whether somebody can walk there in a straight line.
func _is_open(from: Vector3, till: Vector3) -> bool:
	var side := (till - from).cross(Vector3.UP).normalized() * HALF
	for high: float in [0.5, 1.1, 1.7]:
		for way: float in [-1.0, 1.0]:
			if _hits(from + side * way + Vector3.UP * high, till + side * way + Vector3.UP * high):
				return false
	return true


func _move(one: Dictionary, delta: float) -> void:
	var way: Array[Vector3] = one.way
	if way.is_empty():
		return
	var node: PilotFigure = one.node
	var left := way[0] - node.position
	left.y = 0.0
	var far := left.length()
	var last := way.size() == 1
	var most: float = minf(one.speed, sqrt(8.0 * far) + 0.1) if last else one.speed
	one.pace = move_toward(one.pace, most, (4.0 if one.speed <= WALK else 14.0) * delta)
	var step: float = one.pace * delta
	if far <= maxf(step, 0.01 if last else 0.3):
		way.remove_at(0)
		if last:
			_arrive(one)
		return
	node.position += left / far * step
	var high: float = one.job.stand.y if last and far < 0.5 else _floor_at(Vector2(node.position.x, node.position.z).length())
	node.position.y = move_toward(node.position.y, high, 3.0 * delta)


## Whoever stands beside the ship steps back while it is tilted by hand, and it swings freely.
func _step_back() -> void:
	for i in _people.size():
		var one := _people[i]
		if not one.job.rides:
			continue
		var out := (one.job.stand as Vector3) * Vector3(1, 0, 1)
		out = out.normalized() * (maxf(out.length(), 2.6) + 1.3)
		var job := {"act": "stand", "stand": out + Vector3.UP * _floor_at(out.length()), "at": Vector3(0, _middle, 0), "rides": true}
		_send(i, job, false, 2.4)


## Everybody runs out of the way of the ship, and looks after it. The player gets in.
func _set_off() -> void:
	_put_engine_back()
	var way := (place.hall.from_hall(Vector3.ZERO) - ship.position) * Vector3(1, 0, 1)
	way = way.normalized()
	var across := way.cross(Vector3.UP)
	for i in range(1, _people.size()):
		var node: PilotFigure = _people[i].node
		if node.get_parent() != self:
			node.reparent(self)
		var at := node.position * Vector3(1, 0, 1)
		var aside := at.dot(across)
		var stand := at + across * (maxf(absf(aside), 4.2 + 0.35 * (i % 3)) * (1.0 if aside > 0.0 else -1.0) - aside)
		stand.y = _floor_at(stand.length())
		_send(i, {"act": ["wave", "stand", "wave"][i % 3], "stand": stand, "at": way * 60.0 + Vector3.UP * 6.0, "rides": false}, false, RUN)
		node.act("stand", way * 60.0)


## The player jumps into the cockpit, and is gone once the ship flies.
func _climb_in(delta: float) -> void:
	var one := _people[0]
	var node: PilotFigure = one.node
	if not node.visible:
		return
	if node.get_parent() != self:
		node.reparent(self)
	one.way.clear()
	var left: float = BOARD - place._leaving
	var seat := to_local(ship.body.to_global(ship.spots.get("cockpit", Vector3.ZERO))) - Vector3.UP * 0.9
	if left <= delta:
		node.hide()
		return
	node.position = node.position.lerp(seat, delta / left)
	node.position.y += delta * 2.4 * clampf(left / BOARD, 0.0, 1.0)


## Shows what lies about for the work, or only the ship as it is.
func _show_work(on: bool) -> void:
	_on_ship.visible = on
	_on_stand.visible = on
	_on_floor.visible = on
	if not on:
		_put_engine_back()


## Tells the camera where somebody or something stands beside the ship. What is on the stand
## turns, and the camera never comes that close.
func _tell_bumps() -> void:
	for old in _bumps:
		old.queue_free()
	_bumps.clear()
	var bumps := place.look.bumps
	if bumps == null or not bumps.is_whole:
		return
	for one in _people:
		if one.job.rides:
			continue
		var body := CapsuleShape3D.new()
		body.radius = GarageBumps.PERSON.x
		body.height = GarageBumps.PERSON.y
		var here := CollisionShape3D.new()
		here.shape = body
		bumps.add_child(here)
		here.global_position = to_global((one.job.stand as Vector3) + Vector3.UP * GarageBumps.PERSON.y * 0.5)
		_bumps.append(here)


# --- The engine ---

## Takes an engine off, the one on the side the player sees, and opens it on a cart.
func _take_engine_out() -> void:
	var engines: Array = ship._slots.get("engine", [])
	for i in engines.size():
		if _engine_out < 0 or (engines[i] as Node3D).position.x > (engines[_engine_out] as Node3D).position.x:
			_engine_out = i
	_show_engine(false)
	_draw_engine_cart()
	if _step != 1 and _has_room():
		_jobs.append(_at_engine(false))
	if _step == 2 and _has_room():
		_jobs.append(_at_engine(true))


func _put_engine_back() -> void:
	_show_engine(true)
	_engine_out = -1


func _show_engine(on: bool) -> void:
	var engines: Array = ship._slots.get("engine", [])
	if _engine_out < 0 or _engine_out >= engines.size():
		return
	(engines[_engine_out] as Node3D).visible = on
	if _engine_out < ship._flames.size():
		ship._flames[_engine_out].visible = on
	# What the race did to it goes with it.
	for mark: Node3D in ship._marks.get_children():
		if mark is MeshInstance3D:
			_strip(mark as MeshInstance3D, on)
		elif _was_on_engine(mark.position):
			mark.visible = on


## Whether a spot in the ship's own space is on the engine that is out.
func _was_on_engine(at: Vector3) -> bool:
	var engines: Array = ship._slots.get("engine", [])
	if _engine_out < 0 or _engine_out >= engines.size():
		return false
	var piece: MeshInstance3D = engines[_engine_out]
	return (piece.transform * piece.get_aabb()).grow(0.12).has_point(at)


## Takes the bent plates and patches off that were on the engine, or puts them back.
func _strip(plates: MeshInstance3D, whole: bool) -> void:
	if whole:
		if plates.has_meta("whole"):
			plates.mesh = plates.get_meta("whole")
		return
	plates.set_meta("whole", plates.mesh)
	var arrays := plates.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(0, points.size(), 3):
		if _was_on_engine((points[i] + points[i + 1] + points[i + 2]) / 3.0):
			points[i + 1] = points[i]
			points[i + 2] = points[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	var left := ArrayMesh.new()
	left.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	plates.mesh = left


func _engine_cart() -> Transform3D:
	var at: Vector3 = _here.engine
	return Transform3D(Basis(Vector3.UP, at.z), Vector3(at.x, _floor_at(Vector2(at.x, at.y).length()), at.y))


## Working at the engine on its cart: standing behind it, or down at its end.
func _at_engine(stands: bool) -> Dictionary:
	var cart := _engine_cart()
	if stands:
		return {"act": "wrench", "stand": cart * Vector3(-1.02, 0, -0.35), "at": cart * Vector3(-0.38, 1.12, -0.3), "rides": false}
	return {"act": "kneel", "stand": cart * Vector3(0.05, 0, 1.62), "at": cart * Vector3(0.05, 0.82, 1.04), "rides": false}


# --- Things to work with ---

func _next_aside() -> Transform3D:
	var at: Vector3 = _aside.pop_front()
	return Transform3D(Basis(Vector3.UP, at.z), Vector3(at.x, _floor_at(Vector2(at.x, at.y).length()), at.y))


## A torn plate with a bend in it, black where it burnt. Its up is away from what it lies on.
func _torn_plate(kit: PlaceKit, at: Transform3D, bent: float) -> void:
	# Two halves that meet at the bend, and what burnt lies on both.
	var halves: Array[PackedVector2Array] = [
		[Vector2(0, -0.24), Vector2(0, 0.23), Vector2(-0.31, 0.25), Vector2(-0.36, 0.06), Vector2(-0.3, -0.02), Vector2(-0.38, -0.2), Vector2(-0.18, -0.22)],
		[Vector2(0, -0.24), Vector2(0, 0.23), Vector2(0.13, 0.18), Vector2(0.27, 0.22), Vector2(0.23, 0.02), Vector2(0.3, -0.09), Vector2(0.14, -0.21)]]
	var burns: Array[PackedVector2Array] = [
		[Vector2(0, -0.16), Vector2(0, 0.14), Vector2(-0.09, 0.1), Vector2(-0.18, 0.02), Vector2(-0.11, -0.1)],
		[Vector2(0, -0.16), Vector2(0, 0.14), Vector2(0.1, 0.06), Vector2(0.14, -0.03), Vector2(0.07, -0.13)]]
	for i in 2:
		var turn := at.basis * Basis(Vector3.BACK, bent * (0.75 if i else -0.25)) * Basis(Vector3.RIGHT, -PI * 0.5)
		kit.cut(halves[i], at.origin, 0.022, _paint.darkened(0.4) if i == 0 else IRON, PlaceKit.SATIN, turn)
		kit.cut(burns[i], at.origin + turn * Vector3(0, 0, 0.012), 0.012, Color("171616"), PlaceKit.MATTE, turn)


func _new_plate(kit: PlaceKit, at: Transform3D, size: Vector2) -> void:
	var paint := _paint.lerp(Color.WHITE, 0.4)
	kit.box(at.origin, Vector3(size.x, 0.035, size.y), paint, PlaceKit.SATIN, at.basis, 0.012)
	kit.box(at * Vector3(0, 0.012, 0), Vector3(size.x * 0.62, 0.03, size.y * 0.5), paint.lightened(0.25), PlaceKit.SATIN, at.basis, 0.012)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(at * Vector3(x * (size.x * 0.5 - 0.05), 0.022, z * (size.y * 0.5 - 0.05)), Vector3(0.05, 0.03, 0.05), Color("e8c25a"), PlaceKit.METAL, at.basis)


func _draw_new_plate(mark: Transform3D) -> void:
	_new_plate(_ship_kit, mark.translated_local(Vector3(0, 0.02, 0)), Vector2(0.62, 0.52))


## Bent plates on the floor on the side the player sees: the more, the worse it is.
func _scatter_plates(count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var kit := _floor_kit if _step == 0 else _stand_kit
	var laid: Array[Vector3] = []
	for go in count * 12:
		if laid.size() >= count:
			return
		var turn := rng.randf_range(-0.7, 1.1)
		var far := rng.randf_range(3.95, 4.7) if _step == 0 else rng.randf_range(2.3, _here.rides + 0.15)
		# On the stand they turn along, so there it is the ship's right side.
		var at := Vector3(sin(turn), 0, cos(turn)) * far if _step == 0 else Vector3(cos(turn), 0, sin(turn)) * far
		if _step == 0 and at.distance_to(Vector3(3.0, 0, 3.7)) < 0.8:
			continue
		if not _is_alone(at, 0.6) and _step > 0 or laid.any(func(other: Vector3) -> bool: return other.distance_to(at) < 0.62):
			continue
		laid.append(at)
		_torn_plate(kit, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3.UP * (_floor_at(far) + 0.02)), rng.randf_range(0.25, 0.9))


## A step under whoever works too high up for their arms. In the corner it is on wheels and
## hooked to the cart, and so it goes round with it.
func _draw_step(job: Dictionary) -> void:
	var kit := _stand_kit
	var stand: Vector3 = job.stand
	var high: float = job.step
	var low := stand.y - high
	var way := (stand - (job.at as Vector3)) * Vector3(1, 0, 1)
	kit.to = Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP), Vector3(stand.x, low, stand.z))
	var top := WOOD if _step == 0 else GarageKit.STEEL
	var iron := GarageKit.RUST if _step == 0 else GarageKit.AMBER
	kit.box(Vector3(0, high - 0.03, 0), Vector3(0.95, 0.06, 0.66), top, PlaceKit.MATTE if _step == 0 else PlaceKit.SATIN, Basis.IDENTITY, 0.015)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.26, 0.26]:
			kit.bar(Vector3(x, high - 0.05, z), Vector3(x * 1.08, 0.06, z * 1.1), 0.05, iron)
			kit.tube(Vector3(x * 1.08 - 0.03, 0.06, z * 1.1), Vector3(x * 1.08 + 0.03, 0.06, z * 1.1), 0.06, 8, GaragePlace.BLACK)
		if high > 0.4:
			kit.bar(Vector3(x, high * 0.5, 0.26), Vector3(x, high * 0.5, 0.56), 0.05, iron)
			kit.bar(Vector3(x, high * 0.5, 0.56), Vector3(x, 0.02, 0.56), 0.05, iron)
	if high > 0.4:
		kit.box(Vector3(0, high * 0.5, 0.45), Vector3(0.9, 0.05, 0.26), top)
	kit.to = Transform3D.IDENTITY
	if _step == 0:
		var hook := Vector3(clampf(stand.x, -1.1, 1.1), 0.42, clampf(stand.z, -2.65, 2.65))
		kit.bar(hook, Vector3(stand.x, low + minf(high - 0.08, 0.3), stand.z), 0.05, GarageKit.RUST)


## Two bottles of gas on a little cart behind whoever welds, and the hose to their torch.
func _draw_bottles(job: Dictionary) -> void:
	var stand: Vector3 = job.stand
	var out := (stand - (job.at as Vector3)) * Vector3(1, 0, 1)
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	for way: Vector3 in [side * 0.85 + out * 0.15, side * -0.85 + out * 0.15, out * 0.95, side * 0.7 + out * 0.8, side * -0.7 + out * 0.8]:
		var at := (stand + way) * Vector3(1, 0, 1)
		at.y = _floor_at(at.length())
		if at.length() > _here.rides + 0.1 or not _is_free(at, 1.2) or _seen_from_views(at, 1.1).x > MOST_COVER:
			continue
		var kit := _stand_kit
		kit.to = Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), at)
		kit.box(Vector3(0, 0.12, 0), Vector3(0.52, 0.05, 0.3), GarageKit.RUST if _step == 0 else GarageKit.STEEL)
		for x: float in [-0.12, 0.12]:
			kit.tube(Vector3(x, 0.14, 0), Vector3(x, 0.9, 0), 0.105, 10, Color("a83a2c") if x < 0.0 else Color("3c6a86"), PlaceKit.SATIN)
			kit.tube(Vector3(x, 0.9, 0), Vector3(x, 0.98, 0), 0.105, 10, Color("c8ced8"), PlaceKit.SATIN, 0.04)
			kit.tube(Vector3(x, 0.98, 0), Vector3(x, 1.05, 0), 0.03, 6, Color("b08a4a"), PlaceKit.METAL)
			kit.tube(Vector3(x * 2.4 - 0.02, 0.1, 0.1), Vector3(x * 2.4 + 0.02, 0.1, 0.1), 0.1, 10, GaragePlace.BLACK)
		kit.bar(Vector3(-0.26, 0.55, 0.12), Vector3(0.26, 0.55, 0.12), 0.03, Color("2c2e33"))
		kit.to = Transform3D.IDENTITY
		kit.cable(at + Vector3(0, 1.0, 0), stand + side * 0.22 * signf(way.dot(side) + 0.01) + Vector3.UP * 0.98, 0.3, 0.03, Color("1c1d20"))
		return


## An open box of tools next to the first who works at the ship.
func _add_toolbox() -> void:
	for job in _jobs:
		if not job.rides:
			continue
		var stand: Vector3 = job.stand
		for k in 8:
			var at := stand * Vector3(1, 0, 1) + Vector3(sin(k * 0.8), 0, cos(k * 0.8)) * 0.85
			if at.length() > _here.rides + 0.1 or not _is_alone(at, 0.6) or _step == 0 and absf(at.x) < 1.6 and absf(at.z) < 3.0:
				continue
			_draw_toolbox(_stand_kit, Transform3D(Basis(Vector3.UP, k * 0.8 + 0.4), at + Vector3.UP * _floor_at(at.length())))
			return


func _draw_toolbox(kit: PlaceKit, at: Transform3D) -> void:
	kit.to = at
	var red := Color("8a4634") if _step == 0 else Color("b8402e")
	kit.box(Vector3(0, 0.02, 0), Vector3(0.52, 0.04, 0.28), red)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.12, side * 0.13), Vector3(0.52, 0.2, 0.025), red, PlaceKit.SATIN)
		kit.box(Vector3(side * 0.25, 0.12, 0), Vector3(0.025, 0.2, 0.26), red, PlaceKit.SATIN)
	kit.box(Vector3(0, 0.29, -0.2), Vector3(0.52, 0.025, 0.24), red.lightened(0.1), PlaceKit.SATIN, Basis(Vector3.RIGHT, 1.15))
	for i in 5:
		kit.bar(Vector3(-0.18 + i * 0.09, 0.1, -0.05), Vector3(-0.2 + i * 0.1, 0.27 + 0.03 * (i % 2), 0.05), 0.03, [Color("b8bec8"), GarageKit.AMBER, Color("8a93a5")][i % 3], PlaceKit.METAL)
	kit.to = Transform3D.IDENTITY


## Where a plate is off a wreck: a dark hole with pipes in it, and what is left of its edge.
func _draw_opening(mark: Transform3D) -> void:
	var kit := _ship_kit
	kit.to = mark
	kit.box(Vector3.ZERO, Vector3(0.56, 0.05, 0.44), Color("08090b"))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.012, side * 0.225), Vector3(0.6, 0.045, 0.03), GarageKit.IRON, PlaceKit.METAL)
		kit.box(Vector3(side * 0.285, 0.012, 0), Vector3(0.03, 0.045, 0.44), GarageKit.IRON, PlaceKit.METAL)
	kit.tube(Vector3(-0.27, 0.022, -0.1), Vector3(0.27, 0.022, -0.04), 0.03, 6, Color("b0693a"), PlaceKit.METAL)
	kit.tube(Vector3(-0.27, 0.022, 0.1), Vector3(0.27, 0.022, 0.12), 0.02, 6, Color("8a93a5"), PlaceKit.METAL)
	kit.cable(Vector3(-0.12, 0.03, 0.04), Vector3(0.16, 0.05, 0.34), -0.07, 0.022, Color("a83a2c"), 5)
	kit.cable(Vector3(0.0, 0.03, -0.1), Vector3(0.3, 0.02, -0.3), -0.08, 0.018, Color("c8a030"), 5)
	kit.to = Transform3D.IDENTITY


## What came off a wreck, leaning on a rack.
func _draw_rack() -> void:
	var spot: Vector3 = _here.aside[1]
	var kit := _floor_kit
	kit.to = Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, _floor_at(Vector2(spot.x, spot.y).length()), spot.y))
	var iron := GarageKit.RUST if _step == 0 else GarageKit.STEEL
	for x: float in [-0.95, 0.95]:
		kit.bar(Vector3(x, 0, 0.34), Vector3(x, 1.5, 0), 0.06, iron)
		kit.bar(Vector3(x, 0, -0.34), Vector3(x, 1.5, 0), 0.06, iron)
		kit.bar(Vector3(x, 0.14, 0.42), Vector3(x, 0.14, -0.42), 0.06, iron)
	kit.bar(Vector3(-0.95, 1.5, 0), Vector3(0.95, 1.5, 0), 0.06, iron)
	kit.bar(Vector3(-0.95, 0.16, 0.36), Vector3(0.95, 0.16, 0.36), 0.05, iron)
	var lean := Basis(Vector3.RIGHT, -0.22)
	for i in 3:
		var at := Vector3(-0.62 + i * 0.6, 0.78 - 0.06 * (i % 2), 0.32 + 0.05 * i)
		var turn := lean * Basis(Vector3.BACK, [0.05, -0.07, 0.1][i])
		var size: Vector2 = [Vector2(0.62, 1.15), Vector2(0.7, 0.95), Vector2(0.56, 1.05)][i]
		kit.box(at, Vector3(size.x, size.y, 0.05), [_paint, _paint.darkened(0.3), Color(0.8, 0.8, 0.8)][i], [PlaceKit.SATIN, PlaceKit.SATIN, GarageKit.YOURS][i], turn, 0.015)
		kit.box(at + turn * Vector3(0.05, -0.2 + 0.25 * i, 0.028), Vector3(size.x * 0.6, 0.34, 0.01), Color("1b1a1a"), PlaceKit.MATTE, turn * Basis(Vector3.BACK, 0.5))
	kit.to = Transform3D.IDENTITY


## The inside of an engine on a cart, and its lid on the floor in front of it.
func _draw_engine_cart() -> void:
	var kit := _floor_kit
	kit.to = _engine_cart()
	var iron := GarageKit.RUST if _step == 0 else GarageKit.STEEL
	kit.box(Vector3(0, 0.3, 0), Vector3(0.86, 0.08, 2.0), WOOD if _step == 0 else GarageKit.PANEL, PlaceKit.MATTE, Basis.IDENTITY, 0.02)
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.78, 0.78]:
			kit.tube(Vector3(x - 0.05, 0.13, z), Vector3(x + 0.05, 0.13, z), 0.13, 10, GaragePlace.BLACK)
	for z: float in [-0.6, 0.55]:
		for x: float in [-0.34, 0.34]:
			kit.bar(Vector3(x, 0.32, z), Vector3(x * 0.75, 0.72, z), 0.07, iron)
		kit.box(Vector3(0, 0.55, z), Vector3(0.6, 0.08, 0.1), iron)
	# The fan in front, the drums behind it, cans round the fire, and the nozzle.
	var high := 0.92
	var metal := Color("a8b0bd")
	kit.tube(Vector3(0, high, 0.98), Vector3(0, high, 0.72), 0.42, 14, metal, PlaceKit.METAL)
	for k in 10:
		var a := TAU * k / 10.0
		kit.bar(Vector3(cos(a) * 0.1, high + sin(a) * 0.1, 1.0), Vector3(cos(a) * 0.37, high + sin(a) * 0.37, 1.0), 0.06, Color("dfe3ea"), PlaceKit.METAL)
	kit.tube(Vector3(0, high, 1.1), Vector3(0, high, 0.95), 0.03, 10, GarageKit.AMBER, PlaceKit.SATIN, 0.12)
	kit.tube(Vector3(0, high, 0.72), Vector3(0, high, 0.1), 0.36, 12, metal.darkened(0.25), PlaceKit.METAL, 0.25)
	for z: float in [0.55, 0.38, 0.21]:
		kit.tube(Vector3(0, high, z + 0.03), Vector3(0, high, z - 0.03), 0.4 - (0.55 - z) * 0.2, 12, metal, PlaceKit.METAL)
	kit.tube(Vector3(0, high, 0.1), Vector3(0, high, -0.62), 0.2, 10, Color("6a5a50"), PlaceKit.METAL)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var out := Vector3(cos(a), sin(a), 0) * 0.27
		kit.tube(Vector3(0, high, 0.06) + out, Vector3(0, high, -0.5) + out, 0.085, 8, Color("b0693a"), PlaceKit.METAL)
	kit.tube(Vector3(0, high, -0.6), Vector3(0, high, -1.02), 0.3, 12, Color("4a4448"), PlaceKit.METAL, 0.4)
	kit.box(Vector3(0.05, high + 0.33, 0.2), Vector3(0.24, 0.12, 0.4), Color(0.9, 0.9, 0.9), GarageKit.YOURS, Basis.IDENTITY, 0.03)
	kit.cable(Vector3(0.1, high + 0.36, 0.05), Vector3(0.38, high - 0.1, -0.6), -0.1, 0.03, Color("a83a2c"), 6)
	kit.cable(Vector3(-0.05, high + 0.36, 0.05), Vector3(-0.36, 0.34, -0.7), -0.06, 0.03, Color("c8a030"), 6)
	# Half of its shell.
	for k in 5:
		var a := lerpf(0.35, PI - 0.35, k / 4.0)
		var b := lerpf(0.35, PI - 0.35, (k + 1) / 4.0)
		if k < 4:
			var middle := Vector3(1.15, -0.12, -0.25) + Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0) * 0.46
			kit.box(middle, Vector3(0.36, 0.035, 1.2), _paint if k % 3 else _paint.darkened(0.3), PlaceKit.SATIN, Basis(Vector3.BACK, (a + b) * 0.5 - PI * 0.5))
	kit.to = Transform3D.IDENTITY
	GarageKit.lamp(_on_floor, _engine_cart() * Vector3(1.6, 3.0, 1.4), _engine_cart() * Vector3(0, 0.8, 0), Color("ffe2b8"), 2.4, 5.0, 38.0)


## The new thing itself, on the ship at the spot where they bolt it on.
func _draw_device(stat: String, spot: Dictionary) -> void:
	var at: Vector3 = spot.at
	var out := ((spot.stand as Vector3) - at) * Vector3(1, 0, 1)
	out = out.normalized()
	# It stands on the skin, its foot in it.
	var across := out.cross(Vector3.UP).normalized()
	var size := 0.62
	_ship_kit.to = Transform3D(Basis(across, out, across.cross(out)).scaled(Vector3.ONE * size), at - out * 0.17 * size)
	GarageCareer._draw_device(_ship_kit, stat, Color("9aa3b5"), true)
	_ship_kit.box(Vector3(0, 0.19, 0), Vector3(0.62, 0.08, 0.62), GarageKit.STEEL, PlaceKit.METAL, Basis.IDENTITY, 0.02)
	_ship_kit.to = Transform3D.IDENTITY
	if spot.act != "kneel":
		spot.at = at + out * 0.2 + across * 0.16


## An open crate with its lid beside it. Parts of the ship come in a longer one.
func _draw_crate(at: Transform3D, long: bool) -> void:
	var kit := _floor_kit
	kit.to = at
	var size := Vector3(1.5 if long else 0.95, 0.62, 0.8)
	var wood := Color("9a7d4e")
	kit.box(Vector3(0, 0.05, 0), Vector3(size.x, 0.06, size.z), wood.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			kit.box(Vector3(0, 0.14 + k * 0.2, side * size.z * 0.5), Vector3(size.x, 0.18, 0.045), wood.darkened(0.06 * (k % 2)))
			kit.box(Vector3(side * size.x * 0.5, 0.14 + k * 0.2, 0), Vector3(0.045, 0.18, size.z), wood.darkened(0.06 * ((k + 1) % 2)))
		for x: float in [-1.0, 1.0]:
			kit.box(Vector3(x * size.x * 0.5, 0.34, side * size.z * 0.5), Vector3(0.08, 0.68, 0.08), wood.darkened(0.25))
	# What it was packed in.
	for i in 9:
		kit.box(Vector3((i % 3 - 1) * size.x * 0.28, 0.42 + 0.05 * (i % 2), (i / 3 - 1) * size.z * 0.26), Vector3(size.x * 0.3, 0.12, size.z * 0.28), Color("d8c890").darkened(0.07 * (i % 3)), PlaceKit.MATTE, Basis(Vector3(1, 0, 1).normalized(), 0.3 - 0.15 * (i % 4)))
	var lid := Basis(Vector3.BACK, 1.22)
	for k in 3:
		kit.box(Vector3(size.x * 0.5 + 0.26, 0.36, (k - 1) * 0.26), Vector3(0.78, 0.04, 0.24), wood.lightened(0.06), PlaceKit.MATTE, lid)
	kit.box(Vector3(size.x * 0.5 + 0.3, 0.37, 0), Vector3(0.1, 0.04, 0.78), wood.darkened(0.25), PlaceKit.MATTE, lid)
	kit.box(Vector3(0, 0.34, size.z * 0.5 + 0.03), Vector3(0.5, 0.16, 0.02), Color.WHITE, GarageKit.YOURS)
	kit.to = Transform3D.IDENTITY


## An open bin with what was torn off.
func _draw_bin(at: Transform3D) -> void:
	var kit := _floor_kit
	kit.to = at
	var paint := GarageKit.RUST if _step == 0 else Color("4d5a4c")
	kit.box(Vector3(0, 0.1, 0), Vector3(1.2, 0.08, 0.8), paint.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.45, side * 0.43), Vector3(1.3, 0.72, 0.05), paint, PlaceKit.MATTE, Basis(Vector3.RIGHT, side * 0.1))
		kit.box(Vector3(side * 0.63, 0.45, 0), Vector3(0.05, 0.72, 0.84), paint, PlaceKit.MATTE, Basis(Vector3.BACK, side * -0.1))
		kit.box(Vector3(0, 0.82, side * 0.47), Vector3(1.4, 0.07, 0.08), GarageKit.AMBER)
		kit.box(Vector3(side * 0.67, 0.82, 0), Vector3(0.08, 0.07, 1.0), GarageKit.AMBER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 5:
		var turn := Basis.from_euler(Vector3(rng.randf_range(0.9, 2.0), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		_torn_plate(kit, Transform3D(turn, Vector3(-0.4 + i * 0.2, 0.74 + 0.05 * (i % 2), rng.randf_range(-0.18, 0.18))), 0.7)
	kit.to = Transform3D.IDENTITY


## A pump on the ship's stand with a hose to it, and somebody who holds on to its end.
func _add_hose() -> void:
	var spot := _spot_near("engine")
	if spot.is_empty():
		return
	if _has_room():
		spot.act = "wrench"
		_jobs.append(spot)
	var stand: Vector3 = spot.stand
	var at: Vector3 = spot.at
	var out := ((stand - at) * Vector3(1, 0, 1)).normalized()
	var side := out.cross(Vector3.UP)
	for way: Vector3 in [side * 1.0, side * -1.0, side * 0.8 + out * 0.7, side * -0.8 + out * 0.7, side * 1.2 - out * 0.6, side * -1.2 - out * 0.6]:
		var there := (stand + way) * Vector3(1, 0, 1)
		if there.length() > _here.rides or not _is_free(there + Vector3.UP * _floor_at(there.length()), 0.75) or not _is_alone(there, 0.8):
			continue
		there.y = _floor_at(there.length())
		_draw_pump(there, atan2(-out.x, -out.z))
		var plug := at + side * 0.12 * signf(way.dot(side) + 0.01)
		_stand_kit.tube(plug - out * 0.03, plug + out * 0.14, 0.075, 10, GarageKit.AMBER, PlaceKit.SATIN)
		_stand_kit.cable(plug + out * 0.12, there + Vector3(0, 0.6, 0), 0.42, 0.06, Color("1c1d20"), 12)
		return


func _draw_pump(at: Vector3, turn: float) -> void:
	var kit := _stand_kit
	kit.to = Transform3D(Basis(Vector3.UP, turn), at)
	if _step == 0:
		# A can and a hand pump.
		kit.box(Vector3(0, 0.24, 0), Vector3(0.4, 0.42, 0.2), Color("5a6a4a"), PlaceKit.MATTE, Basis.IDENTITY, 0.03)
		kit.bar(Vector3(-0.08, 0.5, 0), Vector3(0.1, 0.5, 0), 0.04, Color("46523a"))
		kit.tube(Vector3(0.12, 0.44, 0), Vector3(0.12, 0.6, 0), 0.035, 8, GarageKit.RUST)
	else:
		kit.box(Vector3(0, 0.34, 0), Vector3(0.74, 0.42, 0.44), Color(0.9, 0.9, 0.9), GarageKit.YOURS, Basis.IDENTITY, 0.05)
		kit.box(Vector3(0, 0.12, 0), Vector3(0.78, 0.06, 0.48), GarageKit.DARK)
		for x: float in [-0.28, 0.28]:
			for z: float in [-0.2, 0.2]:
				kit.tube(Vector3(x - 0.03, 0.07, z), Vector3(x + 0.03, 0.07, z), 0.07, 8, GaragePlace.BLACK)
		kit.tube(Vector3(0, 0.55, 0), Vector3(0, 0.62, 0), 0.08, 10, GarageKit.AMBER)
		kit.box(Vector3(0.2, 0.4, 0.23), Vector3(0.2, 0.12, 0.02), Color("9ad8b0"), PlaceKit.glow(1.6))
		kit.box(Vector3(-0.16, 0.36, 0.23), Vector3(0.28, 0.2, 0.02), GarageKit.DARK)
	kit.to = Transform3D.IDENTITY


## A bucket of water at the feet of whoever washes the ship alone.
func _draw_bucket(job: Dictionary) -> void:
	var stand: Vector3 = job.stand
	var out := ((stand - (job.at as Vector3)) * Vector3(1, 0, 1)).normalized()
	var at := stand + out.cross(Vector3.UP) * 0.33 + out * 0.1
	_stand_kit.tube(at, at + Vector3.UP * 0.22, 0.09, 10, Color("6d7f8c"), PlaceKit.SATIN, 0.13)
	_stand_kit.tube(at + Vector3.UP * 0.2, at + Vector3.UP * 0.225, 0.11, 10, Color("9ac4d8"), PlaceKit.SATIN)
