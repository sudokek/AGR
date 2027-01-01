class_name PilotGait
extends Node
## Lets one of the racers in the hall walk as people do. A PilotFigure can stand, sit and work, but its
## walk is made up. So on the way, a PilotPerson with the same body takes over from where the figure
## stands, with what it has in its hands, and the figure goes on from where that one comes to rest.

const B := PilotRig.Bone
## Seconds somebody stands still before the figure goes on.
const RESTS := 0.8

var figure: PilotFigure
var person: PilotPerson
var _route: Array[Vector3] = []
var _face := INF
var _then := Callable()
var _rests := -1.0


## How one of the racers walks: one of PilotMoves.GAITS, "easy", or "" if they have no walk of their own yet.
static func of(who: Dictionary) -> String:
	return str(RacerLooks.WALKS.get(str(who.get("racer", "")), ""))


## Makes the body of one of the racers ahead, on any thread.
static func make_ahead(racer: String) -> void:
	if of({"racer": racer}) != "":
		PilotPerson.make_ahead([{"racer": racer}])


func _init(who: PilotFigure) -> void:
	figure = who


## Along these corners, and then looking that way (rad, or INF).
func go(route: Array[Vector3], face: float, then: Callable) -> void:
	_route = route
	_face = face
	_then = then
	_rests = -1.0
	set_process(true)
	if is_on():
		_set_off()


func is_on() -> bool:
	return is_instance_valid(person) and person.visible


func _process(delta: float) -> void:
	if not is_on():
		# They finish getting up first.
		if figure.is_settled():
			_take_over()
			_set_off()
		return
	figure.position = person.position
	figure.rotation.y = person.rotation.y
	if _rests >= 0.0:
		_rests -= delta
		if _rests < 0.0 or not person.is_seen():
			_give_back()


func _set_off() -> void:
	person.treads = figure.treads
	person.go(_route, _face, 1.0, func() -> void: _rests = RESTS)


## The person is where the figure is now, and just like it.
func _take_over() -> void:
	if not is_instance_valid(person):
		person = PilotPerson.make(figure.look)
		var kind := of(figure.look)
		person.gait = kind if kind in PilotMoves.GAITS else ""
		figure.get_parent().add_child(person)
		if figure._face.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			for part: GeometryInstance3D in person.find_children("*", "GeometryInstance3D", true, false):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.show()
	person.process_mode = Node.PROCESS_MODE_INHERIT
	person.be_at(figure.position, figure.rotation.y)
	person.begin_like(figure)
	figure.lend(true)


func _give_back() -> void:
	_rests = -1.0
	set_process(false)
	figure.position = person.position
	figure.rotation.y = person.rotation.y
	figure.go_on_like(person)
	person.hide()
	person.process_mode = Node.PROCESS_MODE_DISABLED
	figure.lend(false)
	if _then.is_valid():
		var then := _then
		_then = Callable()
		then.call()
	# Right away, or they would be seen for a moment as they were before they left.
	figure._process(0.0001)


func _exit_tree() -> void:
	if is_instance_valid(person) and not person.is_queued_for_deletion():
		person.queue_free()
