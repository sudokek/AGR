class_name GarageShips
extends GarageHand
## Going through ships on a stand: the player's own, the place of a new one, and all the
## ready-made ones. Left and right bring the next one, up and down go on to the next kind. A
## ready-made ship says nothing about changing parts, as nothing on it can be changed.

## The id of a ship that isn't made yet.
const NEW := ""
const NOTE := Vector2(0.68, 0.14)

## Another ship is on the stand now.
signal shown(id: String)

var ship: GarageShip
## The ships to go through, by their ids in ShipBuild. NEW is one of them if the player may make
## one here.
var ids := []
var index := 0
## All of them, while only those of a group are gone through.
var every := []
## Where the groups stand (px).
var groups_at := Vector2(GarageNotes.EDGE + 34.0, 84.0)
## The group that was picked last, so that it is still there after painting a ship.
static var group := ""
## What the first button does with a ship, as a Callable (id), and what that is called. Left out,
## there is no such button.
var pick := Callable()
var pick_words := "Race this one"
## The same for the second button on one of the player's own.
var change := Callable()
var change_words := "Change it"
## The same for the second button on a ready-made one, whose colors can be changed and nothing
## else. Left out, it has no such button.
var paint := Callable()
var paint_words := "Change its colors"
## What the first button does at the place of a new one, as a Callable.
var make := Callable()
## What back does, as a Callable. Left out, it gives the buttons back.
var leave := Callable()
## Writes more under the numbers, as a Callable (note, id).
var more := Callable()
## Where the camera is, from the foot of the stand. `reach` below 1 brings it closer, and with
## `from_front` it is ahead of the ship and not behind it, where the place wants that.
var eye := Vector3(3.8, 3.1, 8.5)
var aim := Vector3(1.75, 2.0, 0.1)
var turn := -0.95
var reach := GarageShip.NEARER
var from_front := false


func _init(on_ship: GarageShip) -> void:
	ship = on_ship
	ids = all()
	hold_step = 0.12


## All there are: the player's own, a new one, the ready-made ones.
static func all() -> Array:
	return ShipBuild.ships().keys() + [NEW] + Fleet.all().keys()


## The ship that was picked last, or NEW for somebody who never picked one.
static func last_used() -> String:
	var id := str(ShipBuild._read("flying", NEW))
	return id if Fleet.has(id) or ShipBuild.ships().has(id) else NEW


static func choice_of(id: String) -> Dictionary:
	return GarageShop.new_ship() if id == NEW else ShipBuild.choice_of(id)


## Starts at this ship, or at the last one that was used.
func open(with: GarageLook, id := last_used()) -> void:
	index = maxi(ids.find(id), 0)
	with.take(self)


## The id of the ship on the stand.
func id_now() -> String:
	return ids[index]


func begin() -> void:
	every = ids
	if group:
		var good := _of_group(group)
		if id_now() in good:
			index = good.find(id_now())
			ids = good
		else:
			group = ""
	_show()


func end() -> void:
	look.notes.groups.hide()
	var id := id_now()
	ids = every
	index = maxi(ids.find(id), 0)


func groups() -> bool:
	return every.size() >= GarageGroups.WORTH_IT


func _of_group(which: String) -> Array:
	if which == "":
		return every
	return GarageGroups.of(every.filter(func(id: String) -> bool: return id != NEW), which, func(id: String) -> Dictionary: return ShipTune.points_of(choice_of(id)))


## The ship that is there stays if it is one of them. Otherwise the best one comes.
func pick_group(to: String) -> void:
	var id := id_now()
	var good := _of_group(to)
	if good.is_empty():
		return
	group = to
	ids = good
	index = maxi(ids.find(id), 0)
	if id_now() != id:
		_show()
	look.follow_hand(true)


func _show_groups() -> void:
	if groups():
		look.notes.groups.show_at(group, groups_at)


func move(way: Vector2i) -> void:
	if way.x:
		index = posmod(index + way.x, ids.size())
	else:
		_next_kind(way.y)
	_show()
	look.follow_hand(true)


## On to the first ship of the next kind.
func _next_kind(by: int) -> void:
	var was := _kind_of(ids[index])
	for i in ids.size():
		index = posmod(index + by, ids.size())
		if _kind_of(ids[index]) != was:
			break
	was = _kind_of(ids[index])
	while by < 0 and index > 0 and _kind_of(ids[index - 1]) == was:
		index -= 1


static func _kind_of(id: String) -> int:
	return 1 if id == NEW else 2 if Fleet.has(id) else 0


func _show() -> void:
	ship.show_ship(choice_of(id_now()))
	var ahead := []
	for by: int in [1, -1, 2, -2, 3, -3]:
		ahead.append(choice_of(ids[posmod(index + by, ids.size())]))
	GarageShip.prepare(ahead)
	shown.emit(id_now())


func select() -> void:
	if id_now() == NEW:
		if make.is_valid():
			make.call()
	elif pick.is_valid():
		pick.call(id_now())


func extra() -> void:
	var does := _second()
	if does.is_valid():
		does.call(id_now())


## What the second button does with this ship.
func _second() -> Callable:
	return Callable() if id_now() == NEW else change if _is_own() else paint


func _is_own() -> bool:
	return _kind_of(id_now()) == 0


func back() -> void:
	if leave.is_valid():
		leave.call()
	else:
		look.give_back()


## A click on the ship is the first button.
func click(at: Vector2) -> void:
	var box := AABB(Vector3(-2.6, 0, -4.2), Vector3(5.2, 4.0, 8.4))
	if GarageLook.ray_to(ship, box, look.camera.project_ray_origin(at), look.camera.project_ray_normal(at)) < INF:
		select()


func pose() -> Dictionary:
	var stand := look.space.global_transform.affine_inverse() * ship.global_transform
	var ahead := Vector3(1, 1, -1) if from_front else Vector3.ONE
	var beside := Vector3(-1, 1, -1) if from_front else Vector3.ONE
	var up := Vector3(0, ship.high * (1.0 - GarageShip.NEARER), 0)
	return {"eye": stand * (eye * ahead * reach + up), "aim": stand * (aim * beside * reach + up), "fov": 46.0, "turn": -turn if from_front else turn, "soft": 14.0, "spin": true}


func tell() -> void:
	_show_groups()
	var notes := look.notes
	var note := notes.begin(NOTE)
	if id_now() == NEW:
		notes.text(note, "New ship", GarageNotes.BIG)
		notes.text(note, "Put together from parts", GarageNotes.MID, GarageNotes.SOFT)
		notes.space(note, 6)
		if make.is_valid():
			notes.act(note, "select", "Make it", "select")
		return
	var choice := choice_of(id_now())
	var line := notes.row(note, 16)
	if not _is_own():
		notes.face(line, Portraits.in_ship(choice), 84)
	var words := notes.column(line, -4)
	notes.text(words, "Your own ship" if _is_own() else "Ready-made", GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(words, choice.name, GarageNotes.NAME)
	notes.space(note, 6)
	var points := ShipTune.points_of(choice, Net.keeps_in_bounds())
	notes.stats(note, points, points, ShipTune.MOST if Net.keeps_in_bounds() else ShipTune.FURTHEST)
	if more.is_valid():
		more.call(note, id_now())
	notes.space(note, 8)
	var acts := notes.row(note, 26)
	if pick.is_valid():
		notes.act(acts, "select", pick_words, "select")
	if _second().is_valid():
		notes.act(acts, "stats", change_words if _is_own() else paint_words, "extra")


func names() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for by: int in [-1, 1]:
		var id: String = ids[posmod(index + by, ids.size())]
		found.append({"spot": str(by), "text": "New ship" if id == NEW else str(choice_of(id).name), "way": "left" if by < 0 else "right", "at": Vector3.DOWN * 500.0})
	return found
