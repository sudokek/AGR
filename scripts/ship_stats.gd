class_name ShipStats
extends Resource
## Every number that decides how a ship drives. One file per ship in res://data.
## docs/STATS.md explains them all. Hover over a stat in the Inspector for its note.

@export_group("Speed")
## m/s. Flat-out speed without boost. The HUD shows this x 7.92.
@export var fast_speed := 150.0
## m/s. Flat-out speed while boosting.
@export var balance_speed := 215.0
## Air resistance: m/s² lost per (m/s)². Twice the speed means four times the
## drag. The engine is matched to it, so more drag also means a stronger engine.
@export var air_drag := 0.0000544
## m/s². How hard slopes pull: climbs cost speed and drops give it back.
@export var gravity := 15.0
## m/s². Extra push in a turn banked to 90°, where the road carries the ship round.
@export var bank_push := 4.0
## m/s². Acceleration from a standstill. It fades with speed.
@export var thrust := 88.4
## Share of fast_speed up to which the ship launches hard.
@export_range(0.0, 0.9) var punch_until := 0.6
## Fraction of speed lost per second off the throttle, on top of air resistance.
@export var coast_drag := 0.0246
## m/s². Extra push from boosting, up to fast_speed. Above that it soon weakens.
@export var boost_thrust := 90.0
## Up to how much of fast_speed a boost pushes with all it has. Past that it fades away quickly.
@export var boost_reach := 1.0
## 1/s. How quickly the speed gained by a boost is lost again once it stops. Much
## more than this feels like a brake.
@export var boost_fade := 0.1
## m/s². How hard the brake slows the ship.
@export var brake_force := 120.0
## Share of the speed taken off by braking that comes back quickly afterwards, and how
## quickly, in m/s², on top of what the engines give.
@export_range(0.0, 1.0) var brake_back := 0.4
@export var brake_back_push := 90.0

## How heavy the ship is, next to the plain one. ShipTune works it out from the other points.
@export var weight := 0

@export_group("Drafting")
## Share of the air resistance that a ship right behind another one is spared.
@export_range(0.0, 1.0) var tow := 0.5
## m. The gap to the ship ahead up to which that is all there is, and from which there is
## none left.
@export var tow_near := 15.0
@export var tow_far := 70.0
## m. How far beside the other one's line there is none left. Within half a ship's width
## there is all of it.
@export var tow_side := 5.0
## s. How long it takes to build up, and how long it lasts after pulling out.
@export var tow_build_time := 0.5
@export var tow_keep_time := 1.0

@export_group("Steering")
## radians/s. Turning speed from steering alone (0.96 = 55° a second).
@export var steer_rate := 0.96
## m/s². How hard the ship is pulled down when it falls off one of the stairs. 0 is off, and
## it is led down a line to the next step instead.
@export var stair_fall := 45.0
## How much quicker than that the ship turns when it is slow: all of it at pivot_below, none at
## fast_speed. 0 is off.
@export var slow_turn := 0.35
## 1/s. How quickly steering reacts. Higher is snappier, lower is heavier.
@export var steer_response := 28.0
## radians/s. Turning speed when standing still, to turn right round (1.6 = 92° a second).
@export var pivot_rate := 1.6
## m/s. Below this speed the ship starts turning quicker, up to pivot_rate.
@export var pivot_below := 45.0
## s. How long a turn takes to build up to full steering, from straight ahead.
@export var turn_build_time := 0.22
## s. How long a full turn takes to run out when the stick is let go or pushed the
## other way. The turn the other way builds up after that.
@export var turn_stop_time := 0.1
## 1/s. How quickly a slide is pulled straight. Higher sticks, lower drifts.
@export var grip := 11.0
## m/s. Sideways speed from holding one airbrake. The nose stays put.
@export var strafe_speed := 42.0
## s. How long a strafe takes to build to full speed. It starts gently, then surges.
@export var strafe_build_time := 0.25
## s. How long a full strafe takes to stop when the button is let go.
@export var strafe_stop_time := 0.12
## Fraction of speed lost per second while one airbrake is held.
@export var airbrake_drag := 0.05

## Fraction of speed lost per second at full steering. Keep it below airbrake_drag,
## so turning costs less than strafing.
@export var turn_drag := 0.04
## Share of the speed lost to sliding in a turn that comes back as forward
## speed (1 = turning costs nothing).
@export_range(0.0, 1.0) var turn_speed_kept := 0.97

@export_group("Sliding")
## m/s². The hardest pull to the side (turning speed x speed) the ship holds for as
## long as you like. Beyond that it starts to slide. 84 is half steering at 1386 km/h.
@export var hold := 84.0
## How much more it holds while drifting, which is a slide with the ship under control.
@export var drift_hold := 1.95
## How much more it holds while boosting.
@export var boost_hold := 0.9
## How much more it holds in a turn that is banked to 90°.
@export var bank_hold := 0.9
## How late that comes. The higher, the less a road that leans only a little helps.
@export var bank_late := 1.5
## Share of balance_speed. Below it the ship never slides.
@export_range(0.0, 1.0) var slide_above := 0.65
## A turn up to this much steering never slides, and one that does stops sliding there.
@export_range(0.0, 1.0) var safe_steer := 0.5
## 1/s². A slide starts gently and picks up speed by this much, at twice the pull the
## ship holds. 2 is a full slide after a second.
@export var slip_build := 0.6
## 1/s. The most of the way it lets go per second, however hard the pull.
@export var most_slip := 3.0
## How much quicker it picks up when the stick was thrown over: 0.4 is 40% more.
@export var snap_slip := 0.4
## s. The stick was thrown over if it got there in a quarter of this. The slower, the
## less it counts, and after three quarters not at all.
@export var snap_time := 0.3
## s. This long in a full slide, or longer in half a one, and the ship spins out.
@export var spin_after := 0.4
## s. How long it spins, with no steering, strafing or engines.
@export var spin_time := 0.9
## 1/s. How quickly it holds again once the pull is gone.
@export var slip_recover := 2.5
## 1/s. Grip in a full slide. Lower slides wider.
@export var slide_grip := 1.6
## Fraction of speed lost per second in a full slide.
@export var slide_drag := 0.45
## Degrees. How much further over the ship lies when a turn is too hard for it.
@export var slide_bank := 48.0

@export_group("Drift")
## radians/s. Turning speed while drifting.
@export var drift_steer_rate := 1.6
## 1/s. Grip while drifting. Lower slides wider and longer.
@export var drift_grip := 5.2
## Fraction of speed lost per second in a full drift, on top of turn_drag.
@export var drift_drag := 0.36
## Share of the speed the drift itself cost that comes back quickly when it is let go of, but never
## to more than the ship had when it began. How quickly is brake_back_push.
@export_range(0.0, 1.0) var drift_back := 0.75
## 1/s. How quickly a drift starts, and how quickly grip returns after it.
@export var drift_response := 8.0

@export_group("Jumps")
## m/s². In the air at fast_speed, how hard the air lifts the ship with the nose up,
## or presses it down with the nose down. It has its full effect at 45°.
@export var air_lift := 45.0
## m/s². Speed won in the air with the nose down, and lost with it up, at 45°.
@export var air_push := 12.0
## Share of speed lost per second in the air off the throttle.
@export var air_coast := 0.08
## m/s². How hard the ship sinks in the air off the throttle.
@export var air_sink := 12.0
## m/s. Faster than this off a ramp, the ship flies further than the gap.
@export var overshoot_speed := 175.0
## m/s². How hard the ship is pulled down to the road once it is past the gap.
@export var air_fall := 45.0
## radians/s. How fast the nose tilts in the air with the stick all the way over.
@export var nose_rate := 1.2
## 1/s. How quickly the nose reacts. Lower is heavier.
@export var nose_response := 9.0
## Degrees. Landing with the nose this close to the road's slope costs no speed.
@export var perfect_angle := 4.0
## What a landing further off than that costs: degrees off, the share of speed lost, and
## the energy. In between two of these it costs something in between, but energy only from
## the first that has any. Further off than the last costs no more than that one.
@export var landing_costs: Array[Vector3] = [Vector3(10, 0.02, 0), Vector3(20, 0.15, 0), Vector3(30, 0.35, 80), Vector3(45, 0.6, 200)]
## Share of the gap a jump that was too slow still gets, before the ship drops.
## Under 70% of the speed it needed, it drops sooner.
@export_range(0.0, 1.0) var short_fall := 0.45
@export_group("Ground")
## Where the road fades out into the ground: the share of its speed on road that a ship
## goes there, and the share of a hard turn that it follows. The rest it runs wide.
@export var sand_speed := 0.96
@export var sand_traction := 1.0
@export var mud_speed := 0.96
@export var mud_traction := 0.85
@export var water_speed := 0.9375
@export var water_traction := 0.9
@export var snow_speed := 1.0
@export var snow_traction := 0.85
## s. How long the ground takes to slow a ship, and the road to give the speed back.
@export var ground_time := 0.8
## Next to the road, on the strip of a race track: the share of its speed that a ship loses
## there in a second, of what it has above `strip_speed` of its top speed.
@export var strip_drag := 0.3
@export var strip_speed := 0.5
## Share of its speed a ship loses right behind another one on sand, in its dust.
@export var dust_loss := 0.0225

@export_group("Nose on the road")
## Degrees. How far the stick tips the nose up or down while driving.
@export var trim_angle := 6.0
## m/s². At fast_speed, the push won with the nose down and lost with it up.
@export var trim_push := 1.2
## Share. How much tighter the ship turns with the nose up, and wider with it down.
@export_range(0.0, 1.0) var trim_turn := 0.12
## 1/s. How quickly the nose follows the stick.
@export var trim_response := 10.0

@export_group("Edges")
## Seconds past the edge of a road without walls before it's too late.
@export var edge_grace := 0.55
## m/s². How fast a ship drops once it has fallen off.
@export var fall_gravity := 70.0

@export_group("Energy")
## Size of the energy bar. It is both health and boost fuel.
@export var max_energy := 1000.0
## Energy per second used by boosting. Boost cuts out at Ship.EMPTY.
@export var boost_drain := 84.6
## Energy per second gained on a green strip.
@export var recharge_rate := 500.0
## Energy lost in a crash into a wall, per m/s of sideways speed. Only a hit at about 1,800 km/h
## sideways, as the game shows it, costs the most one can.
@export var hit_damage := 0.8
## The most energy one crash can take.
@export var max_hit_damage := 154.0
## Energy lost when another ship bumps into this one or the other way round, per m/s they
## come together with, and the most of it.
@export var bump_damage := 0.93
@export var max_bump_damage := 60.0
## The same for a ram: from the side, or into somebody's back on boost. Armor is no help there.
@export var ram_damage := 1.67
@export var max_ram_damage := 140.0
## Seconds after a crash in which another does no more damage.
@export var hit_grace := 1.0
## Energy per second lost while touching a wall. Scraping alone can't kill.
@export var scrape_damage := 30.0
## How far this ship is shoved in a hit with another one, and how far it shoves that one.
@export var shoved := 1.0
@export var shoves := 1.0

@export_group("Walls")
## Share of sideways speed that bounces the ship back off a wall.
@export_range(0.0, 1.0) var wall_bounce := 0.35
## Share of forward speed lost per m/s of sideways speed in a hit.
@export var wall_speed_loss := 0.00625
## The most forward speed one hit can take.
@export_range(0.0, 1.0) var most_wall_loss := 0.625
## Fraction of speed lost per second while rubbing along a wall.
@export var scrape_drag := 0.25
## Share of the speed two ships hit each other with that throws them apart again.
@export_range(0.0, 1.0) var ship_bounce := 0.6
## Share of forward speed both lose per m/s of sideways speed when two ships hit.
@export var ship_speed_loss := 0.003

@export_group("Wreck")
## m. How far from the middle the side wings snap off.
@export var wing_line := 1.55
## Where the hull snaps, as shares of the ship's length from its front.
@export var break_shares: Array[float] = [0.08, 0.2, 0.59, 0.83]

@export_group("Hover")
## m. Resting height above the road.
@export var hover_height := 1.1
## 1/s². Stiffness of the hover. Higher is firmer.
@export var hover_spring := 220.0
## 1/s. How fast bouncing dies away. Higher is less floaty.
@export var hover_damping := 26.0
