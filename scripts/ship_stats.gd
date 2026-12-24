class_name ShipStats
extends Resource
## Every number that decides how a ship drives. One file per ship in res://data.
## docs/STATS.md explains them all. Hover over a stat in the Inspector for its note.

@export_group("Speed")
## m/s. Flat-out speed without boost. The HUD shows this x 7.92.
@export var top_speed := 150.0
## m/s. Flat-out speed while boosting.
@export var boost_top_speed := 215.0
## m/s². Acceleration from a standstill. It fades with speed.
@export var thrust := 130.0
## Share of top speed up to which the ship launches hard.
@export_range(0.0, 0.9) var punch_until := 0.6
## m/s². Push just past that point, where the slower climb begins.
@export var climb_thrust := 25.0
## m/s². Push left when almost at top speed.
@export var final_thrust := 4.0
## Share of the air drag left when off the throttle. Lower glides further.
@export_range(0.0, 1.0) var coast_drag := 0.04
## m/s². How hard the brake slows the ship.
@export var brake_force := 120.0

@export_group("Steering")
## radians/s. Turning speed from steering alone (1.05 = 60° a second).
@export var steer_rate := 1.05
## 1/s. How quickly steering reacts. Higher is snappier, lower is heavier.
@export var steer_response := 28.0
## 1/s. How quickly a slide is pulled straight. Higher sticks, lower drifts.
@export var grip := 11.0
## m/s. Sideways speed from holding one airbrake. The nose stays put.
@export var strafe_speed := 35.0
## s. How long a strafe takes to build to full speed. It starts gently, then surges.
@export var strafe_build_time := 0.3
## s. How long a full strafe takes to stop when the button is let go.
@export var strafe_stop_time := 0.12
## Fraction of speed lost per second while one airbrake is held.
@export var airbrake_drag := 0.05
## s. How long both airbrakes must be held before they brake hard. Until then
## they cost the same as strafing.
@export var both_brake_delay := 1.0
## Fraction of speed lost per second while both are held. Stronger than the
## normal brake at high speed, weaker at low speed.
@export var airbrake_both_drag := 1.8

## Fraction of speed lost per second at full steering. Keep it below airbrake_drag,
## so turning costs less than strafing.
@export var turn_drag := 0.04
## Share of the speed lost to sliding in a turn that comes back as forward
## speed (1 = turning costs nothing).
@export_range(0.0, 1.0) var turn_speed_kept := 0.97

@export_group("Drift")
## radians/s. Turning speed while drifting.
@export var drift_steer_rate := 1.7
## 1/s. Grip while drifting. Lower slides wider and longer.
@export var drift_grip := 4.5
## Fraction of speed lost per second in a full drift, on top of turn_drag.
@export var drift_drag := 0.06
## 1/s. How quickly a drift starts, and how quickly grip returns after it.
@export var drift_response := 12.0

@export_group("Jumps")
## radians/s. How fast the nose tilts in the air with the stick all the way over.
@export var nose_rate := 1.75
## 1/s. How quickly the nose reacts.
@export var nose_response := 14.0
## Degrees. Landing with the nose this close to the road's slope costs no speed.
@export var perfect_angle := 4.0
## Degrees. From here on a landing costs all of landing_loss.
@export var worst_angle := 45.0
## Share of speed lost in the worst landing.
@export_range(0.0, 1.0) var landing_loss := 0.35
## m/s. The slowest a ship flies, so it always gets across.
@export var least_flight_speed := 60.0

@export_group("Edges")
## Seconds past the edge of a road without walls before it's too late.
@export var edge_grace := 0.55
## m/s². How fast a ship drops once it has fallen off.
@export var fall_gravity := 70.0

@export_group("Energy")
## Size of the energy bar. It is both health and boost fuel.
@export var max_energy := 100.0
## Energy per second used by boosting. Boost cuts out at 1.
@export var boost_drain := 13.0
## Energy per second gained on a green strip.
@export var recharge_rate := 50.0
## Energy lost in a crash, per m/s of sideways speed.
@export var hit_damage := 0.3
## The most energy one crash can take.
@export var max_hit_damage := 22.0
## Seconds after a crash in which another does no more damage.
@export var hit_grace := 1.0
## Energy per second lost while touching a wall. Scraping alone can't kill.
@export var scrape_damage := 3.0

@export_group("Walls")
## Share of sideways speed that bounces the ship back off a wall.
@export_range(0.0, 1.0) var wall_bounce := 0.35
## Share of forward speed lost per m/s of sideways speed in a hit (half at most).
@export var wall_speed_loss := 0.005
## Fraction of speed lost per second while rubbing along a wall.
@export var scrape_drag := 0.25

@export_group("Wreck")
## m. How far from the middle the side wings snap off.
@export var wing_line := 1.55
## m. Where the hull snaps, from front to back. The front is negative.
@export var break_lines: Array[float] = [-6.9, -5.6, -1.2, 1.4]

@export_group("Hover")
## m. Resting height above the road.
@export var hover_height := 1.6
## 1/s². Stiffness of the hover. Higher is firmer.
@export var hover_spring := 220.0
## 1/s. How fast bouncing dies away. Higher is less floaty.
@export var hover_damping := 26.0
