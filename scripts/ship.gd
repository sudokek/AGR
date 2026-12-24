class_name Ship
extends Node3D
## The player's ship. It lives in track space: how far along (s), how far right
## of the centre line (x) and how high above the road (h). The track bends
## underneath it, so it holds the road through loops at any speed and can never
## pass through a wall.

signal hit_wall(strength: float)
signal lap_line_crossed
signal died(speed: Vector3)
signal took_off
## miss: degrees between the nose and the road. lost: share of the speed it cost.
signal landed(miss: float, lost: float)
## Left a ramp without the speed to get across.
signal fell_short
## Past the edge of a road without walls, with a moment left to get back.
signal went_over_edge
## It is now going by another path of a split. Says how far its place across the
## road and its heading changed with that; its place in the world did not.
signal changed_road(aside: float, turned: float)

## Every driving number lives here. See docs/STATS.md.
@export var stats: ShipStats = preload("res://data/apollo_01.tres")

const HALF_WIDTH := 3.1
## Everything drawn on the ship also sits on this layer, so the 1st person view
## can leave it out.
const LAYER := 1 << 9
## Seconds of burning and spinning between the fatal hit and the explosion.
const SPIN_TIME := 0.55
const WALL_X := Track.ROAD_HALF_WIDTH - HALF_WIDTH
## A landing this far past the edge of the road still counts.
const LANDING_SLACK := 1.0
## Nobody makes it back from this far out over a gap.
const TOO_FAR_OUT := 90.0
## Seconds a fall can last, if there is no ground to hit before then.
const LONGEST_FALL := 2.5

var layout: TrackLayout
var s := 0.0
var x := 0.0
var h := 1.6
## Angle between the nose and the track's direction, positive to the right.
var heading := 0.0
## Speed along (x) and across (y) the track.
var velocity := Vector2.ZERO
var energy := 100.0
var boosting := false
## Boost is locked until the first lap is done.
var boost_ready := false
var recharging := false
var controls_enabled := true
## False once the ship is destroyed, until the race restarts.
var alive := true
## A hit has emptied the energy bar. One more, after the grace time, is fatal.
var critical := false
var turn_input := 0.0
## Over a gap, with no road below.
var airborne := false
## In the air: the nose's own angle to the horizon in radians, up being positive.
## Whoever flies the ship has to bring it to the landing's slope.
var nose := 0.0
## How far the nose points above or below where the ship is going.
var nose_tilt := 0.0
var _nose_speed := 0.0
## Falling, or lying in pieces after it.
var fell := false
var fall_velocity := Vector3.ZERO
## Says how high the ground is at a place.
var ground := Callable()
var _fall_left := 0.0
var _off_edge := 0.0
## Where the walls stop the ship. After an open stretch or a jump it starts from
## where the ship is, so it gets eased back between them.
var _wall := WALL_X

## How fast the camera carries on after the ship is destroyed, in m/s.
var _coast := 0.0
## The pieces the ship breaks into, worked out once while loading.
var parts: Array[Dictionary] = []
var _spin_left := 0.0
var _spin_side := 1.0
var _fire: CPUParticles3D
var _smoke: CPUParticles3D
var _grace_left := 0.0
## Sideways speed from the airbrakes, in m/s, positive to the right.
var _strafe := 0.0
## How far the strafe has built up, from -1 (full left) to 1 (full right).
var _strafe_build := 0.0
var _blocked_side := 0.0
## Seconds both airbrakes have been held together.
var _both_held := 0.0
## How far into a drift the ship is, 0 to 1.
var _drift := 0.0
var _yaw_rate := 0.0
var _climb := 0.0
var _lean := 0.0
var _model: Node3D
var _flames: Array[MeshInstance3D] = []
## Where each flame starts, front to back.
var _flame_starts: Array[float] = []
var _flame_size := 0.0


func _ready() -> void:
	var choice := ShipBuild.load_choice()
	_model = ShipBuild.model(choice)
	add_child(_model)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(0.3, 0.75, 1.0)
	for spot in ShipBuild.flames(choice):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.0
		cone.height = 1.0
		cone.material = material
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.rotation.x = PI / 2.0
		flame.position = spot.place
		# The cone lies on its side, so its own z is the flame's height.
		flame.scale = Vector3(spot.size.x, 1.0, spot.size.y)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_model.add_child(flame)
		_flames.append(flame)
		_flame_starts.append(spot.place.z)
	_smoke = ShipWreck._particles(Color(0.2, 0.17, 0.2, 0.85), 70, 0.6, 1.0, 2.0, 7.0, false)
	_smoke.position = Vector3(0.0, 0.6, 1.5)
	_smoke.emitting = false
	add_child(_smoke)
	_fire = ShipWreck._particles(Color(1.0, 0.5, 0.12, 0.9), 90, 0.4, 0.9, 4.0, 14.0, false)
	_fire.emitting = false
	add_child(_fire)
	for part: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		part.layers = LAYER
	parts = ShipBuild.wreck_parts(choice, stats)


func reset(start_s: float) -> void:
	if layout.parent:
		layout = layout.parent
	s = fposmod(start_s, layout.length)
	x = 0.0
	h = stats.hover_height
	heading = 0.0
	velocity = Vector2.ZERO
	energy = stats.max_energy
	boosting = false
	boost_ready = false
	alive = true
	critical = false
	_smoke.emitting = false
	_fire.emitting = false
	_spin_left = 0.0
	_grace_left = 0.0
	visible = true
	_strafe = 0.0
	_strafe_build = 0.0
	_blocked_side = 0.0
	_both_held = 0.0
	_drift = 0.0
	_yaw_rate = 0.0
	_climb = 0.0
	airborne = false
	nose_tilt = 0.0
	_nose_speed = 0.0
	fell = false
	_fall_left = 0.0
	_off_edge = 0.0
	_wall = WALL_X
	_place(0.0)


func speed() -> float:
	return velocity.length()


func _physics_process(delta: float) -> void:
	if layout == null:
		return
	if not alive:
		if _fall_left > 0.0:
			_fall_on(delta)
		elif _spin_left > 0.0:
			_spin_out(delta)
		elif not fell:
			_follow_wreck(delta)
		return
	_grace_left = maxf(_grace_left - delta, 0.0)
	var throttle := 0.0
	var brake := 0.0
	var left := 0.0
	var right := 0.0
	var steer := 0.0
	var wants_boost := false
	var wants_drift := false
	var tilt := 0.0
	if controls_enabled:
		brake = Input.get_action_strength("brake")
		throttle = Input.get_action_strength("accelerate")
		if Settings.of("auto_throttle") and brake == 0.0:
			throttle = 1.0
		left = Input.get_action_strength("airbrake_left")
		right = Input.get_action_strength("airbrake_right")
		steer = Input.get_axis("steer_left", "steer_right")
		wants_boost = Input.is_action_pressed("boost")
		wants_drift = Input.is_action_pressed("drift")
		tilt = Input.get_axis("nose_down", "nose_up")
	turn_input = clampf(steer, -1.0, 1.0)
	boosting = wants_boost and boost_ready and energy > 1.0
	_drift = lerpf(_drift, float(wants_drift), 1.0 - exp(-stats.drift_response * delta))
	if airborne:
		# Nothing to brake against.
		brake = 0.0
		_both_held = 0.0
	_steer(steer, delta)
	_slide(right - left, delta)
	_push(throttle, brake, left, right, delta)
	_move(delta)
	_fly(tilt, delta)
	if alive and _lost(delta):
		_fall()
	if fell:
		return
	_update_energy(delta)
	_hover(delta)
	_place(delta)
	_animate_flames(throttle, delta)
	_smoke.emitting = critical


func _steer(steer: float, delta: float) -> void:
	var target := steer * lerpf(stats.steer_rate, stats.drift_steer_rate, _drift)
	# Less bite when nearly stopped, so it doesn't spin on the spot.
	target *= clampf(speed() / 30.0, 0.15, 1.0)
	_yaw_rate = lerpf(_yaw_rate, target, 1.0 - exp(-stats.steer_response * delta))
	heading = clampf(heading + _yaw_rate * delta, -1.2, 1.2)


## One airbrake moves the ship straight sideways without turning it.
func _slide(input: float, delta: float) -> void:
	# After hitting a wall, that side is off until the button is let go, so
	# holding it doesn't hammer the ship against the wall.
	if input * _blocked_side <= 0.0:
		_blocked_side = 0.0
	var target := 0.0 if _blocked_side != 0.0 else input
	# Swapping sides stops the old strafe first, at the quicker rate.
	var building := target * _strafe_build >= 0.0 and absf(target) > absf(_strafe_build)
	_strafe_build = move_toward(_strafe_build, target, delta / (stats.strafe_build_time if building else stats.strafe_stop_time))
	_strafe = signf(_strafe_build) * smoothstep(0.0, 1.0, absf(_strafe_build)) * stats.strafe_speed


## Speed gained per second at full throttle. Strong off the line, then much
## weaker past `punch_until`, so the last part of top speed has to be earned.
func _engine_push(pace: float) -> float:
	if pace > 1.0:
		return stats.thrust * (1.0 - pace)
	var climb := remap(pace, stats.punch_until, 1.0, stats.climb_thrust, stats.final_thrust)
	return lerpf(stats.thrust * (1.0 - pace), climb, smoothstep(stats.punch_until, stats.punch_until + 0.05, pace))


## One airbrake slows the ship a little. Both together brake hard, hardest at
## high speed, but only once they have been held for a moment.
func _push(throttle: float, brake: float, left: float, right: float, delta: float) -> void:
	var one := absf(right - left)
	var both := minf(left, right)
	_both_held = _both_held + delta if both > 0.0 else 0.0
	var both_drag := stats.airbrake_both_drag if _both_held > stats.both_brake_delay else stats.airbrake_drag
	# In the ship's own directions: x forward, y to its right.
	var own := velocity.rotated(-heading)
	var pace := own.x / stats.top_speed
	if boosting:
		var most := stats.boost_top_speed / stats.top_speed
		own.x += stats.thrust * (most * most - pace * pace) * delta
	else:
		own.x += (_engine_push(pace) * throttle - stats.thrust * stats.coast_drag * pace * (1.0 - throttle)) * delta
	if own.x > stats.top_speed and not boosting:
		own.x = lerpf(own.x, stats.top_speed, 1.0 - exp(-0.8 * delta))
	own.x -= own.x * (absf(turn_input) * (stats.turn_drag + _drift * stats.drift_drag) + one * stats.airbrake_drag + both * both_drag) * delta
	own.x = maxf(own.x - brake * stats.brake_force * delta, 0.0)
	# Grip swings the slide round to where the nose points, keeping most of the speed.
	var before := own.length()
	own.y *= exp(-lerpf(stats.grip, stats.drift_grip, _drift) * delta)
	if own.x > 1.0:
		own.x = lerpf(own.x, sqrt(maxf(before * before - own.y * own.y, 0.0)), stats.turn_speed_kept)
	velocity = own.rotated(heading)


func _move(delta: float) -> void:
	var curve := layout.turn_curve(s)
	var step := velocity.x / maxf(1.0 - curve * x, 0.3) * delta
	# The road turns under the ship, so holding straight means drifting wide.
	heading -= curve * step
	velocity = velocity.rotated(-curve * step)
	var was := absf(x)
	x += (velocity.y + _strafe) * delta
	if _advance(step):
		lap_line_crossed.emit()
	var seam := layout.seam_at(s, x)
	if absf(x) > seam + 0.2 and not airborne:
		_change_road()
		seam = layout.seam_at(s, x)
	if airborne or layout.open_at(s) or seam < Track.ROAD_HALF_WIDTH:
		_wall = clampf(absf(x), WALL_X, Track.ROAD_HALF_WIDTH + LANDING_SLACK)
		return
	_wall = move_toward(_wall, WALL_X, 40.0 * delta)
	# From further out it is already on the wrong side of the wall.
	if absf(x) > _wall and was < _wall + 0.5:
		var side := signf(x)
		x = side * _wall
		var impact := (velocity.y + _strafe) * side
		if impact > 0.0:
			if _strafe * side > 0.0:
				_strafe = 0.0
				_strafe_build = 0.0
				_blocked_side = side
			velocity.y = -side * impact * stats.wall_bounce
			if heading * side > 0.0:
				heading *= 0.6
			# Below this it is only leaning on the wall, which counts as scraping.
			if impact > 2.0:
				velocity.x *= 1.0 - minf(impact * stats.wall_speed_loss, 0.5)
				hit_wall.emit(impact)
				take_hit(impact)
				if not alive:
					return
		# Scraping wears energy down but can't kill.
		energy = maxf(energy - stats.scrape_damage * delta, minf(energy, 1.0))
		velocity.x -= velocity.x * stats.scrape_drag * delta


## Moves along the road, from a path back onto the lap at its end. True if that
## took it over the start line.
func _advance(step: float) -> bool:
	s += step
	if layout.parent and s >= layout.length:
		s += layout.to_s - layout.length
		layout = layout.parent
	if s < layout.length or layout.parent:
		return false
	s -= layout.length
	return true


## Goes over to the path beside this one, if that is nearer.
func _change_road() -> void:
	var next := layout.neighbour(s, x)
	if next.is_empty():
		return
	var here := layout.frame_at(s).basis
	var there: Basis = next.road.frame_at(next.s).basis
	var ahead := here * Vector3(sin(heading), 0.0, -cos(heading))
	var turned := atan2(ahead.dot(there.x), -ahead.dot(there.z)) - heading
	changed_road.emit(next.x - x, turned)
	layout = next.road
	s = next.s
	x = next.x
	heading += turned
	velocity = velocity.rotated(turned)


## Leaving a ramp too slowly means dropping short. With enough speed, the ship
## follows its line of flight over the gap by itself. The nose stays where
## the ramp left it until it is tilted, and how well it matches the road on the
## way down decides how much speed the landing costs.
func _fly(tilt: float, delta: float) -> void:
	var flying := layout.gap_at(s) != Vector2.ZERO
	if flying:
		var path := layout.climb_at(s)
		var needed := layout.jump_speed(s)
		if not airborne:
			if velocity.x < needed:
				fell_short.emit()
				_fall()
				return
			airborne = true
			nose = path
			_nose_speed = 0.0
			took_off.emit()
		_nose_speed = lerpf(_nose_speed, tilt * stats.nose_rate, 1.0 - exp(-stats.nose_response * delta))
		nose = clampf(nose + _nose_speed * delta, -1.2, 1.2)
		nose_tilt = nose - path
		# Letting off the throttle on the way over doesn't undo the jump.
		velocity.x = maxf(velocity.x, needed)
	elif airborne:
		airborne = false
		if absf(x) > Track.ROAD_HALF_WIDTH + LANDING_SLACK:
			# Missed the road altogether.
			_off_edge = stats.edge_grace
			return
		var miss := rad_to_deg(absf(nose - layout.climb_at(s)))
		var lost := stats.landing_loss * smoothstep(stats.perfect_angle, stats.worst_angle, miss)
		velocity.x *= 1.0 - lost
		_climb -= 6.0 + miss * 0.5
		landed.emit(miss, lost)
	else:
		nose_tilt = lerpf(nose_tilt, 0.0, 1.0 - exp(-12.0 * delta))


## Whether there is no saving the ship: too far out over a gap, past the end of a
## wall, or off the edge for longer than the moment it gets to steer back.
func _lost(delta: float) -> bool:
	if airborne:
		return absf(x) > TOO_FAR_OUT
	if absf(x) <= Track.ROAD_HALF_WIDTH:
		_off_edge = 0.0
		return false
	if _off_edge == 0.0:
		went_over_edge.emit()
	_off_edge += delta
	return _off_edge > stats.edge_grace or not layout.open_at(s) and absf(x) > _wall


func _fall() -> void:
	alive = false
	fell = true
	boosting = false
	recharging = false
	critical = false
	airborne = false
	turn_input = 0.0
	_fall_left = LONGEST_FALL
	var frame := layout.frame_at(s)
	fall_velocity = frame.basis.x * (velocity.y + _strafe) - frame.basis.z * velocity.x


## Out of track space and into the world, where there is gravity after all.
func _fall_on(delta: float) -> void:
	_fall_left -= delta
	fall_velocity.y -= stats.fall_gravity * delta
	position += fall_velocity * delta
	rotate(fall_velocity.normalized(), signf(x) * 1.6 * delta)
	rotate(basis.x.normalized(), -0.9 * delta)
	if _fall_left <= 0.0 or ground.is_valid() and position.y < ground.call(position) + 1.5:
		_fall_left = 0.0
		_explode()


## Damage from a wall, or later another ship, by how hard the hit was in m/s.
## It always takes several: one hit can only do so much, a hit that empties the
## bar leaves the ship critical, and only another one after that kills it.
func take_hit(strength: float) -> void:
	if _grace_left > 0.0:
		return
	_grace_left = stats.hit_grace
	if critical:
		_die()
		return
	energy -= minf(strength * stats.hit_damage, stats.max_hit_damage)
	if energy <= 0.0:
		energy = 0.0
		critical = true


## The fatal hit. The ship is out of control from here and blows up shortly after.
func _die() -> void:
	alive = false
	boosting = false
	recharging = false
	turn_input = 0.0
	velocity.y += _strafe
	_strafe = 0.0
	_spin_left = SPIN_TIME
	# Spins away from the wall it hit.
	_spin_side = -signf(x) if x != 0.0 else 1.0
	_fire.emitting = true


func _spin_out(delta: float) -> void:
	_spin_left -= delta
	velocity.y *= exp(-2.0 * delta)
	_advance(velocity.x * delta)
	x = clampf(x + velocity.y * delta, -WALL_X, WALL_X)
	heading = lerpf(heading, 0.0, 1.0 - exp(-4.0 * delta))
	_place(delta)
	# One full turn, so the ship points up the road again as it goes.
	var turn := 1.0 - maxf(_spin_left, 0.0) / SPIN_TIME
	_model.rotation.y -= _spin_side * TAU * turn
	_model.rotation.z -= _spin_side * sin(turn * PI) * 0.6
	if _spin_left <= 0.0:
		_explode()


func _explode() -> void:
	visible = false
	_smoke.emitting = false
	_fire.emitting = false
	var frame := layout.frame_at(s)
	var speed := frame.basis.x * velocity.y - frame.basis.z * velocity.x
	_coast = velocity.x * 0.75
	velocity = Vector2.ZERO
	if fell:
		# Most of the speed is gone once it has hit the ground.
		speed = Vector3(fall_velocity.x, absf(fall_velocity.y) * 0.5, fall_velocity.z) * 0.4
	died.emit(speed)


## Glides on up the road, so the camera keeps up with the flying parts.
func _follow_wreck(delta: float) -> void:
	_advance(_coast * delta)
	_coast *= exp(-0.9 * delta)
	x = lerpf(x, 0.0, 1.0 - exp(-2.0 * delta))
	_place(delta)


func body() -> MeshInstance3D:
	return _model.find_children("*", "MeshInstance3D", true, false)[0]


## With an empty bar the ship still drives, but can't boost until it recharges.
func _update_energy(delta: float) -> void:
	if not alive:
		return
	var side := layout.recharge_side(s)
	recharging = side != 0 and x * side > 1.0
	if recharging:
		energy += stats.recharge_rate * delta
		critical = false
	if boosting:
		energy = maxf(energy - stats.boost_drain * delta, minf(energy, 1.0))
	energy = minf(energy, stats.max_energy)


## A spring holds the ship at its height. Hills and loops never pull on it.
func _hover(delta: float) -> void:
	# Past the edge there is less and less road to push against.
	var wanted := stats.hover_height - 3.0 * pow(minf(_off_edge / stats.edge_grace, 1.0), 2.0)
	_climb += ((wanted - h) * stats.hover_spring - _climb * stats.hover_damping) * delta
	h = maxf(h + _climb * delta, minf(h, 0.7))
	if _off_edge > 0.0:
		h = minf(h, wanted + 0.2)


func _place(delta: float) -> void:
	var frame := layout.frame_at(s)
	transform = frame * Transform3D(Basis(Vector3.UP, -heading), Vector3(x, h, 0.0))
	_lean = lerpf(_lean, turn_input, 1.0 - exp(-16.0 * delta))
	_model.rotation = Vector3(clampf(_climb * 0.015, -0.15, 0.15) + nose_tilt, -_lean * (0.12 + _drift * 0.3), -_lean * (0.5 + _drift * 0.15) - _strafe / stats.strafe_speed * 0.35
			- signf(x) * 0.6 * minf(_off_edge / stats.edge_grace, 1.0))


func _animate_flames(throttle: float, delta: float) -> void:
	var target := 5.5 if boosting else 0.3 + throttle * 2.0
	_flame_size = lerpf(_flame_size, target * randf_range(0.85, 1.15), 1.0 - exp(-14.0 * delta))
	for i in _flames.size():
		_flames[i].scale.y = _flame_size
		_flames[i].position.z = _flame_starts[i] + _flame_size * 0.5
