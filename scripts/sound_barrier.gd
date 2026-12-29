class_name SoundBarrier
extends Node3D
## What happens when the ship that is looked at gets faster than sound, and again at every Mach
## after that up to the last one: a skirt of vapor stands round it for a moment and is then left
## behind, and there is a boom. The last one is the big one. Each happens only on the way up, and
## again only after the ship was clearly slower. Whoever shoots through more than one gets a
## single boom that is bigger.

signal broken(size: float)

## Sound's own speed on the speedometer, 1,235 km/h, in m/s.
const SPEED := 1235.0 / ShipFacts.KMH
## The last Mach there is a boom for, 6,175 km/h.
const LAST := 5
## How much of a Mach below one the ship has to drop before that one can come again.
const SLOW_AGAIN := 0.5
## And so many seconds have to go by between two of the same Mach.
const APART := 5.0
## And between two of any. Only the last one is worth waiting for that, the others are left out.
const CLOSEST := 1.8
## If the next Mach will come within so many seconds, the boom waits for it.
const SOON := 1.8
## Machs a second that a boost is taken to bring until it shows how much it does, and how long that is.
const BOOST_GAINS := 0.7
const BOOST_SHOWS := 0.3
## How much bigger each more Mach makes a boom, and how big one gets at most.
const MORE := 0.2
const BIGGEST := 1.3
## Seconds the ring lasts, and how long it stays with the ship.
const LASTS := 0.62
const STAYS := 0.2
## Meters across at first and at the end.
const GROWS := Vector2(2.2, 7.5)

var _ring := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
## The last Mach the ship has got to, those that had no boom yet, and the highest of them.
var _passed := 0
var _waiting := 0
var _highest := 0
## Seconds since the ship got to each Mach, and since the last boom.
var _ago := PackedFloat32Array()
var _since := 100.0
## The ship's speed in Machs, and how many more it gets a second.
var _mach := 0.0
var _gains := 0.0
var _size := 1.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.62
	skirt.bottom_radius = 1.0
	skirt.height = 0.5
	skirt.radial_segments = 48
	skirt.rings = 4
	skirt.cap_top = false
	skirt.cap_bottom = false
	_paint.shader = preload("res://shaders/vapor_ring.gdshader")
	skirt.material = _paint
	_ring.mesh = skirt
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_ago.resize(LAST + 1)
	_ago.fill(100.0)


## Looks how fast it is now. Another ship to look at never starts with a boom, and as long as
## `quiet` is on there is none.
func watch(ship: Ship, delta: float, quiet: bool) -> void:
	_since += delta
	for i in _ago.size():
		_ago[i] += delta
	var was := _mach
	_mach = ship.real_speed() / SPEED if ship.alive else 0.0
	var now := mini(int(_mach), LAST)
	if quiet:
		_passed = now
		_waiting = 0
		_gains = 0.0
	else:
		_gains = lerpf(_gains, (_mach - was) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_passed = mini(_passed, int(_mach + SLOW_AGAIN))
	while _passed < now:
		_passed += 1
		if _ago[_passed] > APART and (_since > CLOSEST or _passed == LAST):
			_waiting += 1
			_highest = _passed
			_ago[_passed] = 0.0
	if _waiting and (ship.finished or _mach < _highest - SLOW_AGAIN):
		_waiting = 0
	if _waiting and _since > CLOSEST and not _more_soon(ship.boosting):
		_size = minf((1.0 if _highest == LAST else 0.4 + 0.08 * _highest) + MORE * (_waiting - 1), BIGGEST)
		_waiting = 0
		_since = 0.0
		broken.emit(_size)
	_ring.visible = _since < LASTS and ship.alive
	if not _ring.visible:
		return
	var age := _since / LASTS
	var behind := maxf(_since - STAYS, 0.0)
	var at := ship.get_global_transform_interpolated()
	var wide := lerpf(GROWS.x, GROWS.y * _size, 1.0 - pow(1.0 - age, 2.0)) * 0.5
	# It opens to the back, and ever faster it falls behind.
	_ring.global_transform = at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(wide, 2.6, wide)), Vector3(0.0, 0.3, 0.4 + 90.0 * behind * behind))
	_paint.set_shader_parameter("age", age)


## The same for somebody who sits in the ship: thin, and over them from the front to the back, 0 to 1.
func over(at: Transform3D, share: float) -> void:
	_ring.visible = share >= 0.0 and share < 1.0
	if not _ring.visible:
		return
	var wide := lerpf(1.8, 4.2, share)
	_ring.global_transform = at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(wide, 3.4, wide)), Vector3(0.0, 0.9, lerpf(-10.0, 3.0, share)))
	_paint.set_shader_parameter("age", lerpf(0.5, 0.82, share))


## Whether the ship is about to get to the next Mach too.
func _more_soon(boosting: bool) -> bool:
	var next := _highest + 1
	var gains := maxf(_gains, BOOST_GAINS) if boosting and _ago[_highest] < BOOST_SHOWS else _gains
	return next <= LAST and _ago[next] > APART and _ago[_highest] < SOON and gains > 0.0 and next - _mach < gains * SOON


## Nothing left of it, as when a race starts over.
func clear() -> void:
	_since = 100.0
	_passed = 0
	_waiting = 0
	_mach = 0.0
	_gains = 0.0
	_ago.fill(100.0)
	_ring.visible = false
