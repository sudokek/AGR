class_name GarageArcadeNumber
extends GarageHand
## The racing number, painted on the floor of the bay behind the ship. Left and right pick one
## of its digits, up and down count it, and a keyboard's digits go right in.

## The middle of the number on the floor and how big a digit is (m), as GaragePlace paints it.
const AT := Vector3(0, 0.03, 8.3)
const DIGIT := Vector2(2.04, 2.75)

## The number is another one now.
signal counted

var frames: Array[MeshInstance3D] = []
## What back does, as a Callable.
var leave := Callable()
var digit := 0


func _init(place: Node3D) -> void:
	hold_step = 0.13
	for i in 2:
		frames.append(_frame(place, AT + Vector3((i - 0.5) * DIGIT.x, 0, 0)))


## A bright line on the floor round one digit.
static func _frame(place: Node3D, at: Vector3) -> MeshInstance3D:
	var kit := PlaceKit.new()
	var half := DIGIT * 0.5
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0, side * half.y), Vector3(DIGIT.x + 0.03, 0.02, 0.06), GarageKit.GOLD, PlaceKit.glow(1.9))
		kit.box(Vector3(side * (half.x - 0.03), 0, 0), Vector3(0.06, 0.02, DIGIT.y), GarageKit.GOLD, PlaceKit.glow(1.9))
	var made := GarageKit.put(kit, place, false)
	made.position = at
	made.hide()
	return made


func open(with: GarageLook) -> void:
	digit = 0
	with.take(self)


func begin() -> void:
	_mark()


func end() -> void:
	for frame in frames:
		frame.hide()


func _mark() -> void:
	for i in frames.size():
		frames[i].visible = i == digit


func move(way: Vector2i) -> void:
	if way.x:
		digit = clampi(digit + way.x, 0, 1)
		_mark()
		look.follow_hand(true)
	else:
		_set_digit(posmod(_digits()[digit] - way.y, 10))


static func _digits() -> Array[int]:
	return [ShipBuild.number() / 10, ShipBuild.number() % 10]


func _set_digit(to: int) -> void:
	var now := _digits()
	now[digit] = to
	ShipBuild.set_number(now[0] * 10 + now[1])
	counted.emit()
	look.follow_hand(true)


## A digit was typed. The next one goes into the other place.
func type(number: int) -> void:
	_set_digit(number)
	digit = 1 - digit
	_mark()
	look.follow_hand(true)


func select() -> void:
	back()


func back() -> void:
	if leave.is_valid():
		leave.call()
	else:
		super()


## A click on a digit picks it, and on the picked one it counts up.
func click(at: Vector2) -> void:
	var under := _digit_under(at)
	if under == digit:
		move(Vector2i.UP)
	elif under >= 0:
		digit = under
		_mark()
		look.follow_hand(true)


func _digit_under(at: Vector2) -> int:
	for i in frames.size():
		var box := AABB(Vector3(-DIGIT.x * 0.5, -0.1, -DIGIT.y * 0.5), Vector3(DIGIT.x, 0.2, DIGIT.y))
		if GarageLook.ray_to(frames[i], box, look.camera.project_ray_origin(at), look.camera.project_ray_normal(at)) < INF:
			return i
	return -1


func pose() -> Dictionary:
	return {"eye": Vector3(-1.5, 6.0, 14.2), "aim": Vector3(-1.5, 0.0, 7.3), "fov": 46.0, "turn": GarageArcadeShips.NOSE, "soft": 30.0}


func tell() -> void:
	var notes := look.notes
	var note := notes.begin()
	notes.text(note, "Racing number", GarageNotes.SMALL, GarageNotes.SOFT)
	notes.text(note, ShipBuild.plate(ShipBuild.number()), GarageNotes.BIG)
	notes.text(note, "The same on every ship", GarageNotes.SMALL, GarageNotes.SOFT)
	var now: int = _digits()[digit]
	notes.act(note, "select", "Done", "select")
	notes.steps(note, str((now + 1) % 10), str(posmod(now - 1, 10)))
