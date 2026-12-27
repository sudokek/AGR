class_name SoundBarrier
extends Node3D
## What happens when the ship that is looked at gets faster than sound: a skirt of vapor
## stands round it for a moment and is then left behind, and everything but the boom drops
## away for about a second. It happens again only after the ship was clearly slower.

signal broken

## Sound's own speed on the speedometer, 1,235 km/h, in m/s.
const SPEED := 1235.0 / ShipFacts.KMH
## The share of it the ship has to drop below first.
const SLOW_AGAIN := 0.87
## And so many seconds have to go by between two.
const APART := 8.0
## Seconds that all is quiet, how long it takes to come back, and what is left meanwhile.
const HUSH := 1.05
const BACK := 0.9
const LEFT := 0.1
## Seconds the ring lasts, and how long it stays with the ship.
const LASTS := 0.62
const STAYS := 0.2
## Meters across at first and at the end.
const GROWS := Vector2(2.2, 7.5)

var _ring := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _ready_again := false
var _since := 100.0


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


## 1 as usual, and far less while all is quiet.
func loudness() -> float:
	if _since > HUSH + BACK:
		return 1.0
	return lerpf(LEFT, 1.0, smoothstep(0.0, 1.0, (_since - HUSH) / BACK)) if _since > HUSH else lerpf(1.0, LEFT, minf(_since / 0.06, 1.0))


## Looks how fast it is now. Another ship to look at never starts with a boom.
func watch(ship: Ship, delta: float, new_ship: bool) -> void:
	_since += delta
	var speed := ship.speed() if ship.alive else 0.0
	if new_ship:
		_ready_again = false
	elif speed < SPEED * SLOW_AGAIN:
		_ready_again = true
	elif speed > SPEED and _ready_again and _since > APART and not ship.finished:
		_ready_again = false
		_since = 0.0
		broken.emit()
	_ring.visible = _since < LASTS and ship.alive
	if not _ring.visible:
		return
	var age := _since / LASTS
	var behind := maxf(_since - STAYS, 0.0)
	var at := ship.get_global_transform_interpolated()
	var wide := lerpf(GROWS.x, GROWS.y, 1.0 - pow(1.0 - age, 2.0)) * 0.5
	# It opens to the back, and ever faster it falls behind.
	_ring.global_transform = at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(wide, 2.6, wide)), Vector3(0.0, 0.3, 0.4 + 90.0 * behind * behind))
	_paint.set_shader_parameter("age", age)


## Nothing left of it, as when a race starts over.
func clear() -> void:
	_since = 100.0
	_ready_again = false
	_ring.visible = false
