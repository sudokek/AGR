class_name SeeThrough
extends Node
## In the near view a ship right behind the player's would hide it. So every ship between the
## camera and the player's turns see-through, for as long as it is in the way.

## How much of it is gone then: 0 is none, 1 all of it.
const GONE := 0.78
## Seconds it takes to go, and to come back.
const GOES := 0.1
const COMES := 0.25
## Further than this from the camera (m) none can be in the way.
const FAR := 16.0
## m. Half as wide and high as what has to stay in sight of the player's ship, half as high as
## the one in the way, and over how much it goes, so that it doesn't pop.
const SEEN := Vector2(2.2, 0.8)
const HALF_HIGH := 0.9
const EASES := 0.7

var _camera: ChaseCamera
var _racers: Racers
var _gone := {}


func _init(camera: ChaseCamera, racers: Racers) -> void:
	_camera = camera
	_racers = racers


func _physics_process(delta: float) -> void:
	var ship := _camera.ship
	var looks := _camera.view == ChaseCamera.View.NEAR and ship != null and ship.alive and not _camera.in_crowd()
	var wanted := {}
	if looks:
		for other in _racers.nearest(_camera.global_position, ship, FAR, 8):
			var gone := GONE * in_the_way(_camera.global_position, ship, other)
			if gone > 0.0:
				wanted[other] = gone
	for other: Ship in wanted:
		_gone.get_or_add(other, 0.0)
	for other: Variant in _gone.keys():
		if not is_instance_valid(other):
			_gone.erase(other)
			continue
		var was: float = _gone[other]
		var to: float = wanted.get(other, 0.0)
		var now := move_toward(was, to, GONE * delta / (GOES if to > was else COMES))
		if now != was:
			(other as Ship).see_through(now)
		_gone[other] = now
		if now == 0.0:
			_gone.erase(other)


## How much a ship hides another from a place, 0 to 1.
static func in_the_way(eye: Vector3, ship: Ship, other: Ship) -> float:
	var line := ship.global_position - eye
	var far := line.length()
	var at := other.global_position - eye
	var along := at.dot(line / far)
	# One beside the player's or ahead of it, or all behind the camera, hides nothing.
	if along > far - ship.long * 0.5 or along < -other.long * 0.5:
		return 0.0
	# The nearer to the camera, the less of it is enough.
	var share := clampf(along / far, 0.0, 1.0)
	var off := (at - line * share) * ship.global_basis
	var beside := absf(off.x) - other.half_wide - SEEN.x * share
	var over := absf(off.y) - HALF_HIGH - SEEN.y * share
	return 1.0 - smoothstep(0.0, EASES, maxf(beside, over))
