class_name ChaseCamera
extends Camera3D
## Follows the ship, and does most of the work of making it feel fast.
## Three views to switch between, and the right stick looks around in all of them.

const WALLED := Track.ROAD_HALF_WIDTH - 0.3

enum View { FIRST, THIRD, FAR }

@export var distance := 8.0
@export var height := 2.7
@export var far_distance := 13.0
@export var far_height := 4.0
## Where the 1st person view sits on the ship: up, and ahead of its middle.
@export var first_height := 0.55
@export var first_ahead := 0.6
@export var slow_fov := 64.0
@export var fast_fov := 106.0
@export var boost_fov := 124.0
## How early the view widens: 1 is evenly up to `fast_speed`, less is sooner.
@export var fov_early := 0.6
## How much closer to the road the 3rd person views sink by `fast_speed`, as a share of
## their height. The road rushes past faster the closer it is.
@export var sink := 0.25
## A boost widens the view so far that the ship would shrink to half its size. So the camera
## is only knocked back for a moment and then comes in as the view widens: 1 keeps the ship as
## big as it is at `fast_speed`, 0 stays out.
@export var keep_size := 1.0
## m and s. How far a boost knocks the camera back, and for how long.
@export var kick_back := 2.5
@export var kick_time := 0.3
## How far the right stick turns the view, in degrees.
@export var look_side := 150.0
@export var look_tilt := 35.0
## How quickly the view follows the stick, and swings back when it is let go.
@export var look_response := 12.0

var ship: Ship
var view: View = Settings.of("view")
var _x := 0.0
var _heading := 0.0
## How far along the road it is from where it belongs, right after the ship went
## over to a road that points another way.
var _along := 0.0
## Follows the ship's height above its jump a little late, so climbing shows.
var _lift := 0.0
var _shake := 0.0
var _pull_back := 0.0
## Seconds since the boost began.
var _boosted := 0.0
var _sunk := 0.0
var _look := Vector2.ZERO
## How far to either side the camera may go: as far as the walls, if there are any.
var _room := WALLED
var _fall_from := Vector3.ZERO
var _fall_way := Vector3.FORWARD
var _was_falling := false
var _was_first := false


func snap() -> void:
	settle()
	_shake = 0.0
	_look = Vector2.ZERO
	fov = _fov(slow_fov)


## Right behind the ship, wherever it was before.
func settle() -> void:
	_x = ship.x
	_along = 0.0
	_heading = ship.heading
	_lift = ship.lift


func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount * Settings.share("shake"), 1.0)


## The ship went over to another path, which it is somewhere else across.
func change_road(aside: float, turned: float) -> void:
	# What it lagged behind by to the side is partly along the new road.
	var behind := _x - ship.x
	_x = ship.x + aside + behind * cos(turned)
	_along -= behind * sin(turned)
	_heading += turned
	# Seen from the new road the camera may be further out than its walls allow. It
	# stays where it is and is eased back in from there.
	_room = maxf(_room, 40.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("change_view"):
		view = ((view + 1) % View.size()) as View


func _physics_process(delta: float) -> void:
	if ship == null or ship.layout == null:
		return
	if ship.fell:
		_watch_fall(delta)
		return
	_was_falling = false
	var pace := clampf(ship.speed() / ship.stats.fast_speed, 0.0, 1.0)
	# Keeps widening past the usual speeds, up to where a boost takes it.
	var beyond := clampf(inverse_lerp(ship.stats.fast_speed, ship.stats.balance_speed, ship.speed()), 0.0, 1.0)
	var target_fov := boost_fov if ship.boosting else lerpf(lerpf(slow_fov, fast_fov, pow(pace, fov_early)), boost_fov, beyond)
	fov = lerpf(fov, _fov(target_fov), 1.0 - exp(-4.0 * delta))
	_sunk = lerpf(_sunk, sink * pace, 1.0 - exp(-3.0 * delta))
	_boosted = _boosted + delta if ship.boosting else 0.0
	var kicked := ship.boosting and (_boosted < kick_time or keep_size == 0.0)
	_pull_back = lerpf(_pull_back, kick_back if kicked else 0.0, 1.0 - exp(-(9.0 if kicked else 4.0) * delta))
	# In a pipe the ship may just have come past the top.
	_x = ship.x - ship.layout.across(ship.s, _x, ship.x) * exp(-20.0 * delta)
	_along = lerpf(_along, 0.0, 1.0 - exp(-20.0 * delta))
	_heading = lerp_angle(_heading, ship.heading, 1.0 - exp(-14.0 * delta))
	_lift = lerpf(_lift, ship.lift, 1.0 - exp(-12.0 * delta))
	_shake = maxf(_shake - delta * 2.0, 0.0)
	var free := ship.airborne or ship.layout.in_pipe(ship.s) or ship.layout.open_at(ship.s) or ship.layout.seam_at(ship.s, _x) < TrackLayout.NEAR
	_room = lerpf(_room, absf(_x) + 40.0, 1.0 - exp(-6.0 * delta)) if free else lerpf(minf(_room, 40.0), WALLED, 1.0 - exp(-10.0 * delta))
	var stick := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	stick *= Vector2(-1.0 if Settings.of("look_flip_x") else 1.0, -1.0 if Settings.of("look_flip_y") else 1.0)
	_look = _look.lerp(stick, 1.0 - exp(-look_response * delta))

	var yaw := _look.x * deg_to_rad(look_side)
	var tilt := _look.y * deg_to_rad(look_tilt)
	var up := ship.global_basis.y
	var ahead := (-ship.global_basis.z).rotated(up, -yaw)
	ahead = ahead.rotated(ahead.cross(up).normalized(), tilt)
	# A destroyed ship is always watched from outside, and so is somebody else's.
	var first := view == View.FIRST and ship.alive and not ship.remote
	if first:
		# From the cockpit, tilting the nose tilts the view.
		ahead = ahead.rotated(ship.global_basis.x, ship.nose_tilt)
	var eye: Vector3
	var target: Vector3
	if first:
		eye = ship.global_position + up * first_height - ship.global_basis.z * first_ahead
		target = eye + ahead * 18.0
	else:
		eye = _orbit(yaw, tilt)
		target = ship.global_position + ahead * 18.0 + up * 1.0
	var rattle := _shake * 0.9 + (pace * 0.08 + (0.1 if ship.boosting else 0.0)) * Settings.share("shake")
	if first:
		rattle *= 0.4
	eye += (global_basis.x * randf_range(-1, 1) + global_basis.y * randf_range(-1, 1)) * rattle * 0.5
	look_at_from_position(eye, target, up.rotated(-ahead, ship.turn_input * 0.03))
	set_cull_mask_value(10, not first)
	if first != _was_first:
		_was_first = first
		reset_physics_interpolation()


## Keeps up with the falling ship, but stays above it and looks down.
func _watch_fall(delta: float) -> void:
	if not _was_falling:
		_was_falling = true
		_fall_from = ship.position
		_fall_way = Vector3(ship.fall_velocity.x, 0.0, ship.fall_velocity.z).normalized()
		if _was_first:
			_was_first = false
			set_cull_mask_value(10, true)
			look_at_from_position(ship.position - _fall_way * distance + Vector3.UP * height, ship.position)
			reset_physics_interpolation()
	_shake = maxf(_shake - delta * 2.0, 0.0)
	var drop := maxf(_fall_from.y - ship.position.y, 0.0)
	var wanted := ship.position - _fall_way * (distance + 3.0) + Vector3.UP * (height + minf(drop * 0.5, 18.0))
	position = position.lerp(wanted, 1.0 - exp(-14.0 * delta)) + (basis.x * randf_range(-1, 1) + basis.y * randf_range(-1, 1)) * _shake * 0.45
	var down := ship.position - position
	if down.cross(Vector3.UP).length() > 1.0:
		basis = basis.orthonormalized().slerp(Basis.looking_at(down), 1.0 - exp(-9.0 * delta))


## A field of view with the player's own settings on top.
func _fov(wanted: float) -> float:
	return slow_fov + (wanted - slow_fov) * Settings.share("widening") + Settings.of("fov")


## The share of its distance at which the camera sees the ship as big as at `fast_speed`,
## however wide the view is by now.
func _nearer() -> float:
	var usual := tan(deg_to_rad(_fov(fast_fov)) * 0.5)
	return lerpf(1.0, minf(usual / tan(deg_to_rad(fov) * 0.5), 1.0), keep_size)


## Where the camera sits outside the ship. Being placed on the track itself, it
## can't cut through hills or loops.
func _orbit(yaw: float, tilt: float) -> Vector3:
	var far := view == View.FAR
	var near := _nearer()
	var back := (far_distance if far else distance) * near + _pull_back
	var angle := _heading + yaw
	var wanted := _x - sin(angle) * back
	var side := clampf(wanted, -_room, _room)
	var rise := (far_height if far else height) * (1.0 - _sunk) * near
	# Looking up drops the camera and looking down lifts it. When a wall leaves
	# no room beside the ship it goes over the top instead of into the hull.
	rise += -tilt * back * 0.4 + absf(wanted - side) * absf(sin(angle)) * 0.4
	return ship.layout.point(ship.s - cos(angle) * back + _along, side, clampf(rise, 1.2, 9.5) + _lift)
