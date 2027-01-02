# SCRAMJET stats

## Ship

**The plain ship** has 0 points in every stat, and these are its numbers. Every other ship trades one strength for a weakness against it. No racer flies it: it is what a ship is measured by.

Edit these in `data/apollo_01.tres` (open it in Godot and use the Inspector). The file is named after Apollo 01, which was the plain ship until 0.26. Defaults and notes live in `scripts/ship_stats.gd`.

**How speeds are counted.** The numbers below are a ship's own. What you see is about 3.6 times as fast, for two reasons:

- A ship's clock runs 1.175 times as fast as yours (`RUSH` in `scripts/ship.gd`), so all it does takes less time.
- Every track is raced on 3.1 times as long as its file says and exactly as wide (`LONGER` in `scripts/track_layout.gd`, which gives a track its `big`). Jumps, loops, hills and corners grow with it. Things put up by hand go along: each keeps its size, its place beside the road and its height above the ground, and a row of the same thing (4 or more, at most 80 m apart, 250 m if they span the road) gets two more in every gap, so that it stays as close (`scripts/placed_scenery.gd`).

So a ship's own 150 m/s are 546 m/s over the ground (`Ship.real_speed()`). The HUD shows that x 7.92, which is for show: 4,330 km/h. An average ship ends up at about 6,200 km/h without boost, five times the speed of sound, the slowest at about 6,050 and the fastest at about 6,500. Metres of a track in this file, such as the length of a turn or a jump, are those of the track's file.

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `fast_speed` | 150 | m/s | What a good run reaches (HUD: 4,330). Not a limit: the launch, camera and sound are measured against it |
| `balance_speed` | 215 | m/s | Where the air would hold the engine back completely on a flat road (HUD: 6,200). A long straight gets close to it |
| `air_drag` | 0.0000544 | per m | Air resistance: speed lost per second is this x speed². The engine is matched to it, so raising it makes everything past the launch quicker, not slower |
| `tow` | 0.5 | share | How much of the air resistance drafting takes away at its best. See [Drafting](#drafting) |
| `tow_near` | 15 | m | Drafting: up to this gap to the ship ahead you get all of it |
| `tow_far` | 70 | m | Drafting: from this gap on there is none left |
| `tow_side` | 5 | m | Drafting: this far beside the other ship's line there is none left. Within half a ship's width (1.9 m) you get all of it |
| `tow_build_time` | 0.5 | s | Drafting: how long it takes to build up |
| `tow_keep_time` | 1 | s | Drafting: how long it lasts after you pull out |
| `gravity` | 15 | m/s² | How hard slopes pull. Climbs cost speed, drops give it back. Speed only: it never affects steering |
| `bank_push` | 4 | m/s² | Extra push in a turn banked to 90°. Starts at 60°. A straight that leans gives none |
| `thrust` | 88.4 | m/s² | Push from a standstill, fading with speed |
| `punch_until` | 0.6 | share | How far up to `fast_speed` the hard launch lasts |
| `coast_drag` | 0.0246 | per s | Share of speed lost per second off the throttle, on top of air resistance |
| `boost_thrust` | 90 | m/s² | Extra push from boosting. Past `fast_speed` it soon weakens |
| `boost_fade` | 0.1 | per s | How quickly the speed a boost gave you is lost once it stops. At 0.1 most of it is still there 5 s later |
| `brake_force` | 120 | m/s² | Strength of the normal brake |
| `brake_back` | 0.4 | share | How much of the speed that braking took comes back quickly afterwards |
| `brake_back_push` | 90 | m/s² | How quickly that comes back, on top of what the engines give. As strong as a boost |
| `steer_rate` | 0.96 | rad/s | Turning speed from steering alone (55° a second) |
| `pivot_rate` | 1.6 | rad/s | Turning speed when standing still, for turning right round (92° a second) |
| `pivot_below` | 45 | m/s | Below this speed the ship starts turning quicker, up to `pivot_rate` |
| `slow_turn` | 0.35 | share | How much quicker the ship turns at low speed on top of that, less and less up to full speed |
| `strafe_speed` | 42 | m/s | Sideways speed from one airbrake |
| `strafe_build_time` | 0.25 | s | How long a strafe takes to reach full speed. It starts gently, then surges, so a tap is a nudge |
| `strafe_stop_time` | 0.12 | s | How long a full strafe takes to stop after letting go |
| `steer_response` | 28 | 1/s | How quickly steering reacts. Higher is snappier |
| `turn_build_time` | 0.22 | s | How long a turn takes to build up from straight ahead to full, like strafing does |
| `turn_stop_time` | 0.1 | s | How long it takes to go from full turn back to straight |
| `grip` | 11 | 1/s | How quickly a slide is pulled straight. Higher sticks, lower drifts |
| `turn_drag` | 0.04 | per s | Slowdown from turning: 4% of speed per second at full steering, less for gentle turns. Keep it below `airbrake_drag` |
| `turn_speed_kept` | 0.97 | share | How much of the speed lost to sliding in a turn comes back. 1 means only `turn_drag` costs speed |
| `drift_steer_rate` | 1.6 | rad/s | Turning speed while drifting (92° a second) |
| `drift_grip` | 5.2 | 1/s | Grip while drifting. Lower slides wider and longer |
| `drift_drag` | 0.36 | per s | Extra slowdown in a full drift, on top of `turn_drag`: 36% of speed per second at full steering |
| `drift_back` | 0.75 | share | How much of the speed the drift itself cost comes back quickly once you let go, as quickly as after braking (`brake_back_push`) |
| `drift_response` | 8 | 1/s | How quickly a drift starts, and grip returns after it |
| `airbrake_drag` | 0.05 | per s | Slowdown from strafing: 5% of speed per second, less at full throttle because the engine wins some back |
| `trim_angle` | 6 | degrees | How far the stick tips the nose up or down on the road |
| `trim_push` | 1.2 | m/s² | Push won with the nose down and lost with it up, at `fast_speed` |
| `trim_turn` | 0.12 | share | Turns this much tighter with the nose up, and this much wider with it down |
| `trim_response` | 10 | 1/s | How quickly the nose follows the stick on the road |
| `air_lift` | 45 | m/s² | In the air at `fast_speed`: how hard the air pushes the ship up with the nose 45° up, or down with it 45° down |
| `air_push` | 12 | m/s² | Speed won in the air with the nose 45° down, and lost with it 45° up |
| `air_coast` | 0.08 | per s | Share of speed lost per second in the air off the throttle |
| `air_sink` | 12 | m/s² | How hard the ship sinks in the air off the throttle |
| `overshoot_speed` | 175 | m/s | Faster than this over a gap (HUD: 1386), the ship flies further than the gap |
| `air_fall` | 45 | m/s² | How hard the ship is pulled down to the road once it is past the gap |
| `nose_rate` | 1.2 | rad/s | How fast the nose tilts in the air (69° a second) |
| `nose_response` | 9 | 1/s | How quickly the nose reacts in the air. Lower is heavier |
| `perfect_angle` | 4 | degrees | Land with the nose this close to the road's slope and it costs no speed. From the second lap on it also gives a push of about 230 km/h (`PERFECT_PUSH` in ship.gd) that fades like a boost, unless another jump follows right away |
| `landing_costs` | see Landing under [Track segments](#track-segments) | degrees, share, energy | What a landing costs by how far off it is, as steps with everything in between |
| `sand_speed`, `mud_speed` | 0.96 | share | Speed on sand or mud, of what the ship would do on road. See [Open ground](#open-ground) |
| `water_speed` | 0.9375 | share | The same on water |
| `snow_speed` | 1 | share | The same on snow |
| `sand_traction` | 1 | share | How much of a hard turn the ship follows on sand. It runs wide by the rest |
| `mud_traction`, `snow_traction` | 0.85 | share | The same on mud and snow |
| `water_traction` | 0.9 | share | The same on water |
| `ground_time` | 0.8 | s | How long the ground takes to slow a ship, and the road to give the speed back |
| `strip_drag` | 0.3 | share/s | Beside a race track, on grass, sand, snow or gravel: how much of its speed above `strip_speed` a ship loses there in a second. One second on the grass at full speed costs about 900 km/h, and no energy |
| `strip_speed` | 0.5 | share | Of its top speed, below which the grass takes nothing more, so nobody gets stuck |
| `dust_loss` | 0.0225 | share | Speed lost on sand right behind another ship, in its dust |
| `short_fall` | 0.45 | share | How much of the gap is behind a ship that was too slow when the screen flashes red |
| `edge_grace` | 0.55 | s | How long you have to steer back after going over an open edge |
| `fall_gravity` | 70 | m/s² | How fast a ship drops once it falls |
| `max_energy` | 1,000 | energy | Boost fuel and health in one bar. From 800 to 1,600 by the ship's armor (`ARMOR` in `scripts/ship_tune.gd`) |
| `boost_drain` | 84.6 | energy/s | Cost of boosting: a full bar lasts 10 s. A bigger bar burns as much faster, so boost uses the same share of every ship's bar |
| `boost_reach` | 1 | x `fast_speed` | Up to which speed a boost pushes with all it has. Past that it fades quickly |
| `recharge_rate` | 500 | energy/s | Gain on a green strip: empty to full in 1.7 s, for every ship |
| `hit_damage` | 0.8 | energy per m/s | Cost of a crash into a wall, by how fast you were moving sideways. Only a hit at about 1,800 km/h sideways costs the most one can. Things on the road reach their most 2.6 times as soon (`THING_SOONER` in `ship.gd`) |
| `max_hit_damage` | 154 | energy | The most one crash into a wall can take, so a full bar survives at least five |
| `bump_damage`, `max_bump_damage` | 0.93, 60 | energy per m/s, energy | Cost of a bump with another ship, and the most of it |
| `ram_damage`, `max_ram_damage` | 1.67, 140 | energy per m/s, energy | The same for a ram. Armor doesn't lower it |
| `hit_grace` | 1 | s | After a crash, how long before another does damage |
| `scrape_damage` | 30 | energy/s | Cost of rubbing along a wall. Can't kill you by itself |
| `wall_bounce` | 0.35 | share | How much sideways speed throws you back off the wall |
| `wall_speed_loss` | 0.00625 | share per m/s | Forward speed lost in a hit: a hard one (40 m/s sideways) costs a quarter |
| `most_wall_loss` | 0.625 | share | The most forward speed one hit can take |
| `scrape_drag` | 0.25 | per s | Share of speed lost each second rubbing along a wall |
| `wing_line` | 1.55 | m | How far from the middle the side wings snap off in a wreck. Measured on the model, before it is shrunk |
| `break_shares` | 0.08, 0.2, 0.59, 0.83 | share | Where the hull snaps, as shares of the ship's length from its front. A ship made of parts snaps where its nose meets the body, and at two places in the body |
| `hover_height` | 1.1 | m | Resting height above the road |
| `stair_fall` | 45 | m/s² | How fast the ship falls from step to step where the road goes down in stairs, after a small hop of 3 m/s off the edge (`STAIR_HOP` in `scripts/ship.gd`). Slower than 1,150 km/h at the edge (`STAIR_SLOW`) it drops through the gap. The camera stays level meanwhile. With 0 it is led down a line |
| `hover_spring` | 220 | 1/s² | Stiffness of the hover |
| `hover_damping` | 26 | 1/s | How fast bouncing dies away |

**There is no top speed.** The engine keeps pushing and the air pushes back harder the faster you go, so each bit takes longer than the last. From a standstill, on a flat, clean run without boost:

| After | HUD |
|---|---|
| 5 s | 3,310 km/h |
| 10 s | 3,910 km/h |
| 20 s | 4,720 km/h |
| 40 s | 5,570 km/h |

Turning, strafing, climbing and hitting walls pull it back down. A drop, a boost or a banked 180 gets you past what a flat road allows.

**Turning too hard:** a hard turn at high speed is more than the ship can hold. It lies right over into the turn, slides wide and loses a lot of speed. It takes both:

- **High speed:** more than 65% of `balance_speed`, which is 4,030 km/h for the plain ship.
- **A hard turn:** more than half steering.

With only one of them it never slides. The faster and the harder the turn, the sooner it does. A slide starts gently and picks up speed by itself, 40% quicker if the stick was thrown over instead of eased.

**Spinning out:** you can steer in a slide, and going back to half steering ends it. Hold it for too long and the ship spins round once, for 0.9 s, with no steering, strafing or engines, on the way it was going. The brake still works.

**What holds it:** strafing, to either side. A ship that strafes never slides, however fast it is, and one that starts to strafe in a slide comes out of it. Drifting holds full steering too, as it slows the ship down before it could slide, and boosting does up to 4,800 km/h. A steeply banked road helps too, one that leans a little hardly does.

The stick held to the side for 3 s, on a flat road:

| From | Stick | Slides after | Spins after | Speed after 1.5 s |
|---|---|---|---|---|
| 4,370 km/h | 100%, thrown | 1.10 s | Never, it is too slow by then | 3,980 km/h |
| 5,100 km/h | 100%, thrown | 0.97 s | 1.58 s | 4,240 km/h |
| 5,100 km/h | 100%, eased over 0.3 s | 1.17 s | 1.83 s | 4,670 km/h |
| 5,100 km/h | 60%, thrown | 1.56 s | 2.35 s | 4,990 km/h |
| 5,830 km/h | 100%, thrown | 0.88 s | 1.47 s | 4,590 km/h |
| 5,100 km/h | 50% | Never | Never | 5,020 km/h |
| 4,010 km/h | 100% | Never | Never | 3,920 km/h |
| 5,100 km/h | 100%, strafing into it | Never | Never | 4,550 km/h |
| 5,100 km/h | 100%, drifting | Never | Never | 3,960 km/h, and 4,720 km/h soon after letting go |
| 5,100 km/h | 100%, boosting | Never | Never | 5,550 km/h |

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `slide_above` | 0.65 | share | Share of `balance_speed` below which it never slides |
| `safe_steer` | 0.5 | share | Up to this much steering it never slides |
| `hold` | 84 | m/s² | The hardest pull (turning speed x speed) it holds. 84 is half steering at 5,050 km/h |
| `drift_hold` | 1.95 | share | How much more it holds while drifting |
| `boost_hold` | 0.9 | share | How much more it holds while boosting |
| `bank_hold` | 0.9 | share | How much more it holds in a turn banked to 90° |
| `bank_late` | 1.5 | | How late that comes. The higher, the less a small lean helps: a corner that leans 12° holds 16% better than a flat one, 36° 77% and 40° 88% |
| `slip_build` | 0.6 | per s² | How quickly a slide picks up speed, at twice the pull it holds |
| `most_slip` | 3.0 | per s | The quickest it can let go, however hard the pull |
| `snap_slip` | 0.4 | share | How much quicker a slide picks up when the stick was thrown over |
| `snap_time` | 0.3 | s | The stick was thrown over if it got there in a quarter of this. After three quarters it doesn't count at all |
| `spin_after` | 0.4 | s | This long in a full slide, or longer in half a one, and it spins out |
| `spin_time` | 0.9 | s | How long it spins |
| `slip_recover` | 2.5 | per s | How quickly it holds again afterwards |
| `slide_grip` | 1.6 | 1/s | Grip in a full slide. Lower slides wider |
| `slide_drag` | 0.45 | per s | Share of speed lost in a full slide |
| `slide_bank` | 48 | degrees | How much further over the ship lies |

**Leaning over:** the further a ship leans, the higher it rises, just enough that no engine or wing goes into the road: up to 1 m in a slide. That is all looks, it drives the same.

**Drift:** hold Square (X on Xbox) while steering, or Space on a keyboard, or both strafes (L1 and R1, LB and RB, Q and E). With both strafes it starts once they have been held for 0.08 s (`BOTH_DRIFT` in `scripts/ship.gd`), so swapping from one to the other isn't a drift. Another button can be picked for it on the controls page. The ship turns much sharper, slides, and loses a lot more speed than in a normal turn. Letting go grips again, and on the throttle three quarters of the speed the drift cost come back quickly (`drift_back`, `_end_drift()` in `scripts/ship.gd`), but never more than the ship had when the drift began. That makes it the way through a hairpin: 8.0 s from 1.5 km before one to 3 km after it, against 8.5 s with the drift up to 0.30.3 and 9.7 s without one. In a fast bend it is slower than just turning. The same for all ships, racers and online players.

**How a drift looks:** the ship turns about its nose by up to 31 degrees more, so the tail swings wide, a little too far and back (`DRIFT_OUT`, `DRIFT_SPRING`, `swung` in `scripts/ship.gd`). Air blows off its outer side, sparks fly under the low wing and a fine line comes off each wing tip (`scripts/drift_air.gd`). The camera goes a little round the ship and leans along (`drift_aside`, `drift_looks`, `drift_leans` in `scripts/chase_camera.gd`). From the cockpit the view leans and looks into the turn, with the sparks at the side. After a drift of 0.45 s or longer the flames flare up once you let go. Letting go for less than 0.12 s doesn't count. All ships have it, online too. Only looks: the ship drives by `_drift` as before, and near a wall the tail stays in.

**Boost:** locked for the first lap, then ready from lap 2 for as long as there is energy. Restarting locks it again. In a **Best lap** time trial it is ready from the start, and the bar is full again after every lap. The first time over the line, coming from the start, fills nothing.

**The energy bar** shows where the energy goes (`scripts/energy_bar.gd`, drawn by `shaders/energy_bar.gdshader`). The flame at its left end is the boost: in lap 1 it is gray and out, and only flickers dully when you press boost too early. Into lap 2 it catches fire in the color of the ship's flame and stays lit, livelier while you boost, a light runs along the bar, and the engines flare up once (`BOOST_FLARES` in `scripts/ship.gd`, looks only). A boost burns the bar away from its end in the color of the ship's flame, and everything that boost has cost glows on until you let go. A hit knocks a red piece off, as large as what it cost. Scraping a wall leaves its loss red for a moment.

**Low energy:** below 30% there is one double beep, the bar and its edge turn red, it says LOW ENERGY, and the screen edges glow faintly. Below 10% an alarm beeps at half speed.

**Strafing:** L1 (or Q) strafes left, R1 (or E) strafes right. They never turn the ship. Holding both cancels the strafe and drifts. If you strafe into a wall, that side stops until you let go. The brake is L2 alone (or S).

**The brake goes by how hard you press it:** half a trigger is half the brake. The S key is always all of it.

**After braking** 40% of the speed the brakes took comes back quickly, as soon as they are off and you are on the throttle (`brake_back`, `brake_back_push`). The rest takes the engines as long as ever, and it never makes you faster than you were. It goes for the brake and for both airbrakes once they brake hard, not for strafing or for a quick change from one airbrake to the other. Racers get it too. From 5,100 km/h, with a brake that gave 60% back, as it was up to 0.25:

| Brakes | Down to | After 0.25 s | After 0.5 s | After 1 s |
|---|---|---|---|---|
| 0.3 s | 4,010 km/h | 4,670 km/h | 4,680 km/h | 4,710 km/h |
| 0.7 s | 2,580 km/h | 3,330 km/h | 4,010 km/h | 4,230 km/h |

**Size:** ships are about 6.5 m long and 3.7 m wide, a bit bigger than an F1 car. The models are built larger and shrunk by `SIZE` (0.6) at the top of `scripts/ship.gd`. The road is 60 m wide (`ROAD_HALF_WIDTH` in `scripts/track.gd`).

**Nose:** on the road, left stick forward (F on a keyboard) dips the nose: a little faster, but wider turns. Back (R) lifts it: tighter turns, but a little slower. The tilt carries into a jump. That is with **Invert Y axis** on, as it is to begin with. Turned off in the settings, the stick works the other way round: forward lifts the nose. The keys stay as they are.

**Starting grid:** 32 places in rows of four. Each place is 3 m further back than the one before it, starting 8 m before the line, and 13 m to the side of its neighbor (`GRID_...` in `scripts/track_layout.gd`). The last one is 101 m back, so keep that stretch free of jumps and splits. In a time trial you start from first place.

**Driving backwards** is allowed everywhere, over jumps and through splits too. Brake and steer: a U-turn takes about 2.3 seconds. Laps only count forwards, and every time you go back over the start line, that crossing has to be made up first.

**Jumps** need speed. Leave the ramp too slowly and the ship sinks away under the line of the jump, comes in under the landing, hits the edge of it and the run is over. The screen only flashes red once nothing can save it any more. Bigger jumps need more speed, and so does more gravity: see the tables under Track segments. A ship that comes at its normal speed makes every one of them. Braking, a crash or a bad corner right before a jump can cost it.

**Flying:** in the air the engine pushes where the nose points, and the air pushes on the hull.

| In the air | What it does |
|---|---|
| Nose up | Climbs away from the line of the jump, up to 24 m, and loses speed |
| Nose down | Dives under it, up to 10 m, and gains speed. With the nose brought back to the slope of the landing in time, the ship comes back up at 13 m/s. Whoever leaves it down hits the edge of the landing |
| Off the throttle | Slows down and sinks. If that takes it below the speed the jump needs, it falls short |
| Holding the nose up when only just fast enough | Can cost it the jump the same way. Pushing the nose down in time wins the speed back |
| Over 5,050 km/h, or too high at the end | Overshoots. Flying far costs nothing by itself: only the angle of the landing counts |

On Scorch's massive jump at full throttle, going in at 160 m/s: diving early and landing straight comes out at 187 m/s, holding the nose up all the way at 134 before a rough landing.

**Landing:** in the air, left stick back lifts the nose and forward drops it (R and F on a keyboard). Match the slope you are coming down on. Nothing on screen helps, so it is done by eye.

| Nose off by | Speed lost | Energy lost |
|---|---|---|
| 4° or less | None, "PERFECT LANDING" | None |
| 10° | 2% | None |
| 20° | 15% | None |
| 30° | 35% | 80 |
| 45° or more | 60% | 200 |

The screen says "PERFECT LANDING", "GOOD LANDING", or "ROUGH LANDING" from about 17° off, without a number. A landing can't end the race by itself: with no energy left the ship is critical, and only another hit after that wrecks it.

**Falling:** there are no walls in the air, and none where a track leaves them off. Fly off the side and you have a split second to steer back. The screen only flashes red once it is too late. Then the ship falls and explodes on the first thing it hits: a building, a rock, a tree or the ground. The same goes for coming down beside the road after a jump.

**Splits:** where the road parts, pick a side before the lit arrows. The paths meet again further on.

**Rule for computer racers, once there are any:** they don't always land perfectly. They fly through the same landing code as the player, so each one gets an aiming error in degrees, smaller for better racers.

**Crashing** is any contact with a wall, down to a light bump. It bounces you back and costs speed and energy. A wingtip may dip 25 cm into a wall before it counts (`WING_GRACE` in `scripts/ship.gd`).

**Dying** takes several crashes:

1. A crash that empties the bar leaves the ship critical, with a flashing bar, pulsing red screen edges, smoke and a fast alarm.
2. Another crash while critical kills it. Using a green strip clears critical.
3. The fatal hit sends the ship into a burning spin for about half a second, then it explodes into its parts in one of eight ways. Every one is seen before any repeats. What comes then depends on the lives.

**Lives:** in Arcade races and online everybody has three, the AI racers too (`LIVES` in `scripts/racers.gd`). While one is left, the ship is back on the road where it was lost after 2.5 s (`BACK_IN`) with half a bar (`BACK_WITH` in `scripts/ship.gd`), and nothing can harm it for another 2.5 s (`BACK_SAFE`). Half a bar, because with a full one it paid to burn it all and then crash. Falling off costs one as well. With the last one gone the race is over, and the place goes by how far the ship got. The career has one life. Alone in a time trial a wreck leads straight back to the start, with a new clock and bar. Three laps start again with the countdown. In **Best lap** there is none: after a second (`FLYING_PAUSE` in `scripts/race.gd`) the picture blends over (`scripts/screen_blend.gd`), the ship already flies at the line with the same flying start as after the countdown, and the music plays on. A test lap from the editor ends in the menu. A lap with a wreck in it counts neither as a best lap nor as a ghost.

The eight explosions, each a function in `scripts/ship_wreck.gd`:

| Name | What happens |
|---|---|
| `burst` | Everything bursts outward at once |
| `snap` | Breaks its back: the front flips away, the rear skids on and blows |
| `cartwheel` | Loses its wings and goes end over end before it blows |
| `barrel_roll` | One wing tears off, it rolls, loses the other and blows |
| `tail_blast` | The engines go first, the pods rocket off and the front is shot up the road |
| `sky_high` | Parts are thrown high and rain down. Not in tunnels, loops or corkscrews |
| `chain` | Small blasts run from nose to tail |
| `eject` | The cockpit shoots clear while the rest scatters low along the road |

Boosting your bar empty doesn't make you critical, so you always survive the next crash. With an empty bar you can't boost until you use a green strip.

**Hover gear** (`scripts/ship_gear.gd`, designs in `scripts/gear_designs.gd`): the pads under a ship, looks only. 52 designs, one for each body: the 44 ships and the 8 bodies of the shed. Any gear fits any body: its places, size and depth come from the body it hangs under, its colors from the ship's paint. A build stores it as `gear`, empty is the body's own; there is no garage menu for it yet. The pads get brighter with throttle and are brightest in a boost. Size, lowest point, weight and hitbox are the same as without. `tools/bake_shapes.gd` writes the racers' ships with their gear ahead; if the way gear is built changes, `VERSION` in `ship_gear.gd` has to go up.

## Camera

On the `ChaseCamera` node in `scenes/race.tscn`. These set how fast it feels, not how fast it is.

Clicking the right stick (C on a keyboard) switches between 1st person, 3rd near, 3rd and 3rd far. Races start in the view picked in Settings, 3rd by default. The right stick looks around, and the view swings back when you let go.

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `distance` | 10 | m | How far back the 3rd far view sits |
| `height` | 3.3 | m | How high above the road the 3rd far view sits |
| `near_share` | 0.8, 0.55 | | The share of that the 3rd near view keeps, standing still and at speed |
| `middle_share` | 0.9, 0.65 | | The same for the 3rd view |
| `over_ship` | 2 | m | How far above the ship the spot is that they come closer to |
| `first_height` | 0.55 | m | How far above the ship's middle the 1st person view sits |
| `first_ahead` | 0.6 | m | How far ahead of the ship's middle the 1st person view sits |
| `look_side` | 150 | degrees | How far the right stick turns the view each way |
| `look_tilt` | 35 | degrees | How far the right stick tilts the view up and down |
| `look_response` | 12 | 1/s | How quickly the view follows the stick and swings back |
| `slow_fov` | 84 | degrees | Field of view at a standstill |
| `fast_fov` | 121 | degrees | Field of view at `fast_speed`. It widens from `slow_fov` as speed builds, and goes on to `cruise_fov` past it |
| `cruise_fov` | 127 | degrees | Field of view at `balance_speed` |
| `mach_wider` | 4 | degrees | What Mach 5 adds to all of that |
| `fov_early` | 0.6 | | How early it widens: 1 is evenly, less is sooner. At 2,910 km/h the view is 112 degrees (107 if it widened evenly) |
| `sink` | 0.25 | share | How much closer to the road both 3rd views sink by `fast_speed` |
| `boost_fov` | 139 | degrees | Field of view while boosting, up to the speed of sound |
| `mach_boost_fov` | 143 | degrees | Field of view while boosting at Mach 5 |
| `widest_fov` | 138 | degrees | Never wider than this, whatever the player's settings add |
| `draw_ahead` | 1 | m | How far the ship draws ahead of the camera by Mach 5 |
| `kick_on` | 0.3 | share | How much further a boost knocks the camera back at Mach 5 |
| `buffet` | 0.03 | m | How far the air shoves the camera about at Mach 5, and `buffet_boost` (0.02) more in a boost |
| `split_flies` | 1 | share | Where two roads part, how much the views from behind point the way the ship really flies and not where its nose points. From 150 m before a split to 200 m after the roads are apart (`PART_FROM`, `PART_ON`). 0 is as everywhere else |

One more thing makes it look fast without changing any speed. **Speed lines** begin at a quarter of `fast_speed` (1,080 km/h), are at about three quarters of their strength at 2,900 and full at about 4,150.

The player's Settings go on top of these: **Field of view** adds up to 10 degrees or takes off up to 30, and **Widening with speed**, **Screen shake** and **Speed lines** scale those effects from 0 to 100%. **Speed blur** is on the Graphics page.

### What grows from Mach 1 to Mach 5

From 1,235 to 6,175 km/h over the ground (`FROM` and `TO` in `scripts/speed_feel.gd`) all of this grows together, and a boost adds to it:

- **Speed blur:** things close beside the road smear past at the edges of the picture, the nearer the longer. The road, the ships, the sky and the middle of the picture stay sharp (`shaders/speed_blur.gdshader`). The setting has Off, Low, Medium, High, Ultra and Cinematic and goes with Quality, but Cinematic only by hand. Low and Medium have shorter smears, High and Ultra the same ones, smoother on Ultra, and Cinematic has the longest and smoothest (`LEVELS` in `scripts/speed_feel.gd`).
- **Air** streams back off the ship in thin streaks. It goes with the Speed lines setting (`shaders/speed_air.gdshader`).
- **Speed lines** get longer and quicker, but not down where the road is.
- **Sound:** wind, hiss, hum and rocket go on rising (the `FAST_` numbers in `scripts/ship_sound.gd` and `scripts/race_sounds.gd`).

### In a boost, and past the speed of sound

In a boost the view gets wider, which would shrink the ship to half its size. So the camera is knocked back 2.5 m for 0.3 s and then comes in from 8 m to about 5.7 m, and the ship stays as large as it was (`keep_size`, `kick_back` and `kick_time` on the `ChaseCamera`). The flames fade right in front of the camera.

At every Mach there is a boom and a skirt of vapor round the ship: at 1,235, 2,470, 3,705, 4,940 and 6,175 km/h, each a bit bigger than the one before. Nothing else gets quieter (`scripts/sound_barrier.gd`). Whoever goes through more than one in quick succession hears a single bigger boom, and going up and down round the same Mach gives only one: the ship has to fall half a Mach below it, and 5 s have to pass, before it comes again. From the stands every ship has its own. In the first 60 s of a race there is none of it, as all 32 go through every Mach at once then (`NO_BOOMS` in `scripts/race_sounds.gd`). From the first Mach on the front of every hull starts to glow, at its brightest from Mach 5. None of this changes how a ship drives.

### At the start only

`scripts/race_start.gd` shows something from 3 s before GO! to about 3 s after it, and never again in the race: the engines run up, a little steam comes out of the sides, and at GO! the blast of all engines rolls back over the grid. Your own engines answer to the throttle during the countdown, flames and sound. Time Trial's flying start and test laps have none. On worlds without air no dust or steam hangs in the air. None of it changes how a ship drives.

### Engine and wind

"Everything" in the settings starts at 50%, which is 10 dB lower and about half as loud as the game was up to 0.30.3. The mix is the same. At 100% it is as loud as it was then. That slider goes by ear: half the percent is half as loud (`BY_EAR` in `scripts/settings.gd`).

`scripts/ship_sound.gd` plays your own ship. No sound on it is of a car. The engine is a reactor's buzz and a hiss, which get louder and rise a little in pitch with speed. The ships near you have the same one, drop when the gas is let go. In a boost the engine is 8% louder, the wind steps back by 35% and a rocket roars behind it for as long as the boost lasts, swelling up from nothing over the first second (`ROCKET_TIMES`). When the gas comes on, the reactor surges: about 80% of the engine's loudness from a standstill, less at speed. On the grid you can rev it during the countdown.

The wind comes as gusts that hit the ship: 1.4 to 4.5 s apart, each up to about three times as loud as the calm between them, and all of it louder with speed. On maps in a storm, high wind, a sandstorm, among dust devils, in a blizzard or a salt storm there is also a steady, heavy roar in the background, just as loud at any speed and quieter than the gusts once you are fast (`wind_sound` in `scripts/weather.gd`).

### What goes by can be heard

`scripts/race_sounds.gd` plays a rush of air for what hangs low over the road and for both mouths of a tunnel, never two within 1.5 s. It starts early enough to be loudest just as the thing passes, and is silent below 1,310 km/h. The three nearest ships within 150 m are heard too, lower in pitch once they are past. In tunnels all of it echoes. After a quarter of a second in the air the music loses everything below 520 Hz until the ship is down again. How loud all this is: **Settings**, **Sound**, **Ships and things going by**.

## Track segments

Set in the track editor and stored in `tracks/`. A track is a list of these, driven in order.

**Making a track**

Open **Track Editor** on the main menu and pick how to start:

- **Draw it:** hold the left mouse button, draw one loop, let go. It becomes a track.
- **Build it:** lay the road piece by piece from the start line. Click pieces to add them, or pull the yellow arrow at the end. The blue road shows how the game would finish the lap: **Finish the lap** builds it, **Another way** shows a different ending.
- **Surprise me:** a whole new track, different every time.
- **A shape:** oval, bean, triangle, twisty or figure 8.

Then change what you like and press **Drive it** (F5). F5 again brings you back to the same spot.

| To do this | Do that |
|---|---|
| Add a piece | Drag it from the left onto the road. A see-through track shows the result before you let go. Clicking a part adds it after the selected piece |
| Move the road | Drag a dot, or drag a piece itself |
| Lean any piece, straights too | Select it and twist the orange knob round its dial, or type it in the **Lean** box |
| Make any piece climb or drop | Type it in the **Slope** box |
| Shape a corkscrew or a barrel roll | Twist the orange dial for how far it rolls, in steps of 5°. Blue arrows up or down for its length, **Roll the other way** to change its side. A barrel roll that rolls less gets shorter with it, so it stays as quick |
| Turn the road upside down | Drag in **Upside down**: the road rolls over in its first 340 m, stays that way, and rolls back in its last 340 m |
| Ride along a wall | Drag in **Wall ride**: the road rolls onto its side in its first 240 m, runs on as a wall, and rolls back in its last 240 m. **Roll the other way** changes which side the ground is on |
| Drop the road straight down | Drag in **Drop**, then type how far it **Falls** and how steep it gets |
| Make steps the ships fall off | Drag in **Stairs**, then type how far it **Falls** and the number of **Steps** |
| Run any stretch through a tunnel, a pipe or open ground | **Road** under the piece: **Road**, **Tunnel**, **Pipe**, **Glass pipe** or **Open ground**. In a pipe a ship can ride all the way round the walls. Open ground lets the road fade into the land of the map: sand, snow, mud or water, and each drives in its own way: see [Open ground](#open-ground) |
| See the map as it is in a race | Tick **Race graphics** |
| Place scenery yourself | **Place scenery**. Click a thing to pick it, drag it to move it, or pick a new one from the list. Q and E turn it, + and - resize it, Page Up and Page Down raise it, Delete removes it, Ctrl+D copies it, Ctrl+Z goes back. Hold Shift to put down several. **Automatic again** hands it all back to the game. A thing outlined in red stands in the road and is left out of races |
| Place hazards | **Place hazards**. Pick one from the list and click the road, or click one to pick it and drag it along or across the road. Q and E swap the side it comes from, + and - resize it, Delete removes it, Ctrl+D copies it, Ctrl+Z goes back. Hold Shift to put down several. **Once in every race** is on for each, and off it only comes in some. 24 at most. One outlined in red has no room there or can't work on that road, and says why |
| Shape a loop | Blue arrows up or down for its size, orange knob to lean its exit left or right |
| Make a hill or dip | Drag the blue arrows above the piece |
| Raise or lower a joint | Drag the blue arrows just above the joint at the end of the selected piece |
| Leave the walls off | Tick **No walls**, or press **Same for every piece** |
| Split the road | Drag in **Split** (two equal paths) or **Shortcut** (a long way round, and a jump without walls that saves about a second) |
| Change one path | Click it. Pieces can be dragged onto it like anywhere else, and the split grows if it needs room |
| Add or remove a path | The buttons that show up while a split is selected. Three paths fit in the standard split |
| Make the paths of a split equally long | Select the split, type a length next to **Same length** and press it. Every path gets that long, or as close as it can |
| A second road beside a stretch | **Pick several**, tick the stretch, **Road alongside**: it becomes a split with a road running next to the old one |
| Bend the road at any spot | Double-click the road. A point shows up there that you can drag. Click a point and the road from there to the next one turns gold: what you set then is for that stretch only. Press Delete, or **Delete point**, to take the point out. With **Pull whole road** ticked the whole lap gives way a little, instead of only the road next to the point |
| Change several pieces at once | **Pick several**, then tick pieces on the map or drag a box round them. Every piece shows how long it is. **Lift** raises or lowers them by the height you type, **Same length** makes each as long as you type, **Mirror** turns them left to right, **Copy mirrored** adds their mirror image right after them. With nothing ticked the buttons work on the gold piece |
| Move or repeat a stretch | **Snip** takes the ticked stretch out and remembers it, **Copy** only remembers it, **Paste** puts it in after the gold piece |
| Pull the road about freely | **Cut the lap here** opens the lap after the gold piece. **Finish the lap** joins it up again |
| Put a piece on another layer | Type it in the **Layer** box. 0 is the ground, every layer is 30 m up, and the road before and after climbs to it. **Automatic** hands the piece back to the editor. With **Pick several** on it sets every ticked piece, and the box shows the ticked pieces: Automatic is only ticked while all of them are. The first and the last piece of the lap have no Layer box, as the start line and the grid stay on the ground, and the piece next to them can only be kept on layer 0: the road needs a piece to climb on. The same goes for the ends of a split's path |
| Choose what happens where the road crosses itself | **Crossings**, under Scenery: **One goes over**, **Jump over** or **Flat crossing**. See Crossings below |
| Type exact numbers, reorder pieces, delete the track | Press **Advanced** at the top of the panel. **Simple** puts it away again |
| Undo, redo, delete a piece | Ctrl+Z, Ctrl+Y, Delete |
| Look around | Drag empty space to turn, right-drag to move, wheel to zoom |

**You can't break it.** Once it's a lap, it always stays joined: the pieces around a change stretch and bend by as little as possible. If there is no room, nothing changes. Where roads cross, the editor puts one of them on a higher layer by itself, however many pile up in one spot, and brings it back down when it's no longer needed. Every change is saved. The light above **Drive it** is green when the track can be raced, and **Fix it for me** shows up when it can't. The start line never moves.

| Setting | Unit | What it does |
|---|---|---|
| Length | m | Length along the centre line. At 4,330 km/h, 150 m takes 0.85 s |
| Turn | degrees | Right is positive, left is negative. The whole track must add up to 360 (or -360, or 0 for a figure of eight) |
| Lean | degrees | How far the road leans to its side, up to 90. Right is positive, left is negative. In a turn, leaning into it means less steering, because the road carries you round. A new turn leans 12, like many on the game's own maps. Below 25 hardly shows or helps. On twelve of the game's maps about half of the turns, mostly the big and fast ones, lean 36 to 40: Meltdown, Rush Hour, Scorch, Dust Devil, Caldera, Downpour, Night Bloom, Ghost Line, Cloudbreak, Thunderhead, Motherlode and Highbough. The inside of a turn stays level and the outside goes up, over 160 m that partly come off the straights beside it. In a turn that climbs or falls, that is part of the climb. Stored as `bank`, which is positive into the turn |
| Slope | degrees | How steep the piece is at its steepest, up to 28. Up is positive. It sets Rise |
| Roll | degrees | Corkscrews and barrel rolls only: how far the road rolls over, up to 1,080. Right is positive. Any angle works, and the road goes on that way until it is rolled back. A whole roll needs at least 240 m, less of it less, but never under 40 m. The lap has to end upright, and jumps, stairs, drops and splits need upright road. Stored as `rolls`, in whole turns |
| Falls | m | Drops and stairs only: how far down the piece ends |
| Steepest | degrees | Drops only: 20 to 90. At 90 the road goes straight down |
| Steps | - | Stairs only: 1 to 12 |
| Hill | m | Rises this much and comes back down. Negative makes a dip |
| Rise | m | Lasting height change. These should add up to 0 over the lap; any leftover is spread along the track |
| Sideways drift | m | Loops only: how far the exit sits to the right of the entry. Keep it at 75 or more either way, or the road hits itself |
| Launch angle | degrees | Jumps only: how steep the ramp is, 3 to 45 |
| Landing angle | degrees | Jumps only: how steep the landing is, 3 to 45. It doesn't have to match the launch |
| Road | - | Road, Tunnel (a roof), Pipe, Glass pipe or Open ground |
| No walls | on/off | Leaves the walls off, so ships can fall over the edge. Red lights mark it. Tunnels always have walls |
| Energy strip | none/left/right | Green recharge strip on that side of the road, green on the minimap too, from 5.1 to 25.6 m off the middle (`ENERGY` in `scripts/track.gd`). It charges while any of the ship is over it |
| Strip on a pipe's roof | not in the editor | A strip like that along the ceiling of a pipe, as wide and as quick to charge. In the map file it stands beside the segments and not in them, as `roof_strips`: a list of [which pipe of the lap, from, to], in metres from where that pipe starts. So best times, ghosts, leaderboards and what the racers have learned stay as they are. It is only there where the pipe is closed all the way round. A map that is saved in the editor keeps it |

**How tight is a turn?** Length ÷ turn is the guide. About 4 m per degree is comfortable at 4,330 km/h; around 2.5 is past what steering alone can hold, so expect to drift or slow down.

The road is 60 m wide, room for five ships side by side, and the ship is stopped when a wingtip is 25 cm into a wall. Two stretches of road need 75 m between their middles.

**Strips on pipe roofs:** every pipe on the game's own maps has one, 180 m long and 130 m on Night Bloom, at least 90 m from where the pipe closes and opens. It gives half a bar or more and costs 0.5 to 1 s against staying on the line. The racers don't use them.

**A few giants, not a giant world:** towers, arches, cliffs, wrecks, giant trees and a few other landmarks (`MASSIVE` in `scripts/scenery.gd`) stand about twice as big as before beside a track of 3.1 times the length, and up to four times far away. A few city buildings take a whole block. Huts, camps, stands and all that is beside the road keep their size (`SMALL`).

Everything beside the track is scaled by `BIGGER` (1.4) at the top of `scripts/scenery.gd`: buildings, rocks, trees, hills, how far away they stand and the drop below the road.

**Banked 180s** (**180 left** and **180 right** in the editor) stand the road on its edge. They are 900 m long, take about 6 seconds, and you gain some 950 km/h through one instead of losing speed. You only steer on the way in and out. Any turn can be banked that far. Rush Hour, Scorch, Whiteout, Undertow, Dead Quiet, High Orbit and Cliffside have one each, and Redline has two.

**Jumps** come in four sizes. Their length follows from the two angles, so it can't be set by hand. They end level with where they started.

| Jump | Gap | Whole piece | Launch | Landing | In the air at 4,330 km/h, following its line | Speed it needs |
|---|---|---|---|---|---|---|
| Small | 150 m | 354 m | 9° | 5° | 1 s | 55.5 m/s (1,600 km/h) |
| Medium | 285 m | 598 m | 13° | 17° | 1.9 s | 74 m/s (2,130 km/h) |
| Large | 450 m | 866 m | 20° | 14° | 3 s | 92.5 m/s (2,670 km/h) |
| Massive | 780 m | 1433 m | 26° | 32° | 5.2 s | 111 m/s (3,200 km/h) |

The speed is the same for a size on every map, for every ship and online. Only the gravity of the planet changes it, by its square root. A track is on the planet of its first scenery. Gravity counts for jumps and nothing else.

| Gravity | Planets | Small | Medium | Large | Massive |
|---|---|---|---|---|---|
| 0.7 | Lode, and the moon and the space station of other planets | 1,340 | 1,780 | 2,230 | 2,680 km/h |
| 0.8 | Hoar, Arbor, Zephyr | 1,430 | 1,910 | 2,390 | 2,860 km/h |
| 1 | All others | 1,600 | 2,130 | 2,670 | 3,200 km/h |
| 1.1 | Cinder, Vitra, Ossuary, Tempest | 1,680 | 2,240 | 2,800 | 3,360 km/h |

It is `gravity` in `KINDS` in `scripts/scenery.gd`. The massive jump on the heaviest planet asks for a little less than the slowest ship that parts can make gets to one with, without boost.

The track editor says how fast a jump has to be taken when it is selected, and warns when a slow ship can't get up that much speed before it.

The ground drops 45 m deeper under a gap. The sizes are in `JUMPS` at the top of `scripts/track_layout.gd`.

**Splits** hold a list of pieces for each path. All paths start and end at the same place, and their first and last pieces stay level because the roads share their surface there. Lap distance follows the first path. A split can't go inside another split.

| Map | Split |
|---|---|
| Downpour, Ghost Line, Whiteout, Undertow, Cliffside, Backwater, Overgrowth, Rootbound | One each. Both paths are as long as each other, so neither side is faster |
| The others | None |

No map has a shortcut yet.

**The game's own maps**

The laps are as long as in the map files; they are raced on 3.1 times that.

| Map | Lap | What's on it |
|---|---|---|
| Undertow | 10.4 km | Under water, in clear blue sea by day, with the bright surface high overhead. Glass pipe through the reef, sandy sea bed, a hard left and right, a split, and 925 m straight into a tight 180 |
| Caldera | 10.8 km | Volcano at night, over a lake of glowing lava that fills the whole crater, with black rock standing in it like islands. Spiral up the outside, 250 m drop into the crater, two tight 180s in the embers, a loop |
| Cloudbreak | 9.9 km | Above the clouds. Two flights of stairs, two jumps, sharp corners with hardly any walls, and a climb through a cloud |
| Caustic | 9.2 km | Poisoned land: heavy yellow-green gas lies over all of it, chimneys fume, and a black mountain of glowing acid pools stands at the end of every long straight. Two stretches through shallow acid that steams, the second one a slalom, a pipe |
| Night Bloom | 8.1 km | Glowing forest on a still blue night, with one giant pink flower open behind it, straight ahead of the start. Tight and twisty, crosses itself, a pipe |
| Dead Quiet | 9.5 km | Airless moon under Zephyr, the ringed planet it goes round: a giant blue crescent ahead of the longest stretch, with rings that pass over the whole lap. A massive, a large and a medium jump, moon dust into a tight 180, left, right and left through the rock |
| High Orbit | 8.9 km | Space station. 2300 m upside down with the planet overhead, tight corners, a loop, a corkscrew |
| Fire and Ice | 10.9 km | Half volcano, half ice moon, under a sky in two halves: fire in the east, a clear night of ice in the west. A 200 m drop between them and a glass pipe back. A tight 180 in the ember rain and one on snow |
| Rush Hour | 7.3 km | City. Upside down over the city, a loop, a climb on its own straight |
| Downpour | 7.9 km | Neon city in the rain. A glass pipe, stairs, a split, a tight 180 at the end |
| Ghost Line | 8.1 km | Ruins, forest and swamp on a cold moonlit night, standing in a silver sea of fog that lies just beside the road. Stairs, a split, and a long straight all in mud where the fog rises over the road |
| Scorch | 9.3 km | Canyon, refinery and dunes at a hot sunset, with a giant sun straight ahead of the jump. A 120 m drop, sand road, a massive jump, a loop |
| Thunderhead | 7.6 km | Sea, crystals and gorge at the edge of a storm: one giant storm cloud with an anvil stands on the sea in the last light. Upside down under the ocean, a barrel roll, a tight 180 uphill |
| Whiteout | 8.6 km | Mountains and ice moon on a blinding white winter day, with a giant ring of light round the low sun. Square corners, one of them on snow, thick fog on the climb, a 100 m drop, a split |
| Cliffside | 11.1 km | Gorge and forest on a clear early morning, with waterfalls 1,100 to 1,800 m high at the end of every straight and mist down in the gorge. Two wall rides along the cliffs, two tight 180s at the edge, a large jump, stairs, a split |
| Dust Devil | 9.3 km | Dunes and canyon in late sun, giant dust devils beside the road and a sandstorm along the horizon. Six bends left and right over the sand, two waves, four more bends through the canyon, a 120 m drop, then a massive jump that ends at a tight left |
| Backwater | 9.0 km | Swamp under a huge low moon, with still water, mist and things that glow teal and violet. Two muddy stretches, the second in fog, a pipe, a split, sharp corners and a tight 180 |
| Redline | 11.5 km | Neon city. Two banked 180s, a sharp left and right into a wall ride, a large jump, a loop, a tight 180 |
| Meltdown | 6.6 km | Refinery on a black night, lit by a burst reactor that sends a beam of light up through a hole in the clouds. All right angles: a tunnel, a pipe, stairs, a medium jump |
| Prism | 8.1 km | Crystals. All sharp corners: a barrel roll, a wall ride, a loop, a large jump and a tight 180 one after another |
| Breakwater | 6.7 km | Open sea on a bright, windy day, behind a white sea wall a kilometre high with surf bursting over its rim. Few walls, two square corners, two jumps, and a stretch over the water between sandbanks |
| Overgrowth | 8.1 km | Ruins after a shower: low golden sun on one side, a giant double rainbow on the other. Two rounds that cross their own road, a tight 180, stairs down, a split |
| Avalanche | 8.6 km | Mountains on an icy, windy evening, with white snow, blue shadows, snow driven by the wind and a giant avalanche coming down the peak at the end of the valley. Two hairpins up to 300 m along a ridge without walls, two 150 m drops, a 180 on snow, a medium jump |
| Deep Freeze | 10.5 km | Ice moon at night. A glass pipe, upside down over the ice, a slalom on snow, a tight 180, a large jump |
| Dead Fleet | 7.7 km | Ship graveyard. Through the hulls of wrecks, a tight 180, a loop, a large jump, salt ground. |
| Low Tide | 8.6 km | Drowned fleet at evening. Wet sand most of the way, through the hulls, a tight 180, a medium jump, stairs |
| Highbough | 9.8 km | High up in giant trees on a clear morning. Two scarlet trees as high as mountains stand at the two ends of the lap: the mother tree in front of the sun, ahead of both long straights, and her daughter ahead of the start and the large jump. Hardly any walls: a full circle up round a trunk, two 180s, stairs down, a large jump |
| Rootbound | 8.4 km | The dark floor under the same trees, with enormous shafts of gold sun that fall through the holes in a roof of leaves. Ten corners, one of them a tight 180, hollow trunks, a split, a small jump |
| Force Twelve | 12.2 km | Oil rigs in a hurricane, the hardest: waves as high as mountains break all along the horizon, and the greatest of them curls over the light straight ahead of the jump, which goes over a swell of the sea. Waves in the road, three 180s, a massive jump, stairs, a corkscrew |
| Icebound | 9.7 km | Rigs frozen into the ice. Few walls, a wide 180 on its edge and a tight one, ice road, a large and a medium jump, a long stretch upside down |
| Motherlode | 8.7 km | Inside an asteroid, where a mountain of golden crystal stands dead ahead on the long straight after the drop. Large tunnels nearly all the way, a 110 m drop, two 180s one after the other, a medium jump |
| Joyride | 11.9 km | A theme park at night, at the edge of Metra's city. A roller coaster keeps pace with the race: its first, golden train with whoever is in first place, two more with 11th and 21st place. Through a Ferris wheel and a haunted house, a corkscrew, a straight drop of 170 m, a loop, one and a quarter rounds up a spiral, a large jump |
| Open Cut | 10.1 km | A pit mine open to space. Two wide 180s down its steps, two tight ones, a massive jump |
| Full Circle | 49.9 km | Once round the inside of the ring that goes round Sylva, by day and by night. Along the rim, over a mountain pass, under the ring, past ruins and over the roofs of a town, a large jump over the sea, a stretch on the water, grass bends |

**How hard a map is** stands in its file as `"difficulty"`, from 1 to 10. Every map gets one. They were all rated again for 0.28, with Redline as the middle (5.6): by the turns too sharp to take without sliding, road without walls, jumps and rolls, loose ground, weather, the length, and how often 32 racers hit something. The lists of maps, in Arcade, in a lobby and on the ghost page, are sorted by planet, with the planet of the easiest map first and each planet's maps from easy to hard. Arcade has a heading for each, the lobby, the ghosts and the leaderboard have a row to go from planet to planet. At the top of the Arcade page the order can be changed to easy to hard or A to Z. Five bars show it there. The planet of a map follows from its first scenery. A moon or a space station counts as part of the planet it circles. See `PLANETS` at the top of `scripts/map_list.gd`.

| Planet | Maps |
|---|---|
| Arbor | Rootbound, Highbough |
| Cinder | Caldera, Fire and Ice |
| Hoar | Whiteout, Avalanche, Deep Freeze |
| Lode | Motherlode, Open Cut |
| Liner | The Liner. It is a ship and no planet, so the lists show a picture of the ship |
| Metra | Rush Hour, Downpour, Redline, Joyride |
| Miasma | Caustic |
| Mire | Backwater, Night Bloom |
| Ochre | Meltdown, Scorch, Dust Devil, and High Orbit on the station above it |
| Ossuary | Low Tide, Dead Fleet |
| Pelagia | Undertow, Breakwater, Thunderhead |
| Sylva | Viridian Speedway, Overgrowth, Cliffside, Ghost Line, and Full Circle on the ring that goes all the way round it. The ring stands in the sky of every map of the planet. There it is a picture of the real one (`tools/ring_picture.gd` paints it), faint and blurred by the planet's air: 82 % of it is hidden high up, 94 % near the horizon, and it fades into fog. Full Circle is always clear, has no hazards, and every lap goes from day through night to dawn |
| Tempest | Icebound, Force Twelve |
| Vitra | Prism |
| Zephyr | Cloudbreak, and Dead Quiet on its moon Umbra |

**Where the scenery changes.** With more than one kind of scenery they take turns along the lap. In a track file a piece can name the kind that starts there (`"scenery"` on the piece), as Fire and Ice and Thunderhead do.

**Crossings.** A lap may cross itself as often as you like. Every piece is on a **layer**: 0 is the ground and each layer is 30 m higher, up to 6. The editor picks the layers so that roads that cross clear each other, and a road climbs to its layer over the pieces before and after: gently where there is room (a piece climbs a sixth of its length at most, about 18° at its steepest), steeper where there isn't (a quarter, about 28°, the most the Slope box allows). A piece you gave a layer by hand keeps it, and the others work round it. If a later change leaves the road next to it too short to climb there, that piece goes back to Automatic and the editor says so. Raised pieces show their layer on the map. The **Crossings** menu says what a crossing becomes, for the whole track, and it is kept in the track file as `crossings`:

| Crossings | What you get | What it needs |
|---|---|---|
| **One goes over** (`stack`) | One road passes over the other, a layer up. This is how every track starts | Room to climb. Where there is none, **Fix it for me** shows up |
| **Jump over** (`jump`) | The road that comes first in the lap jumps the other one with a Small jump (it needs 1,600 km/h where gravity is normal), and the later road dips 14 m under it over 260 m (170 m where there is less room). A ship that falls short blows up on the road below | A plain straight of about 300 m to jump from, crossing the other road at 50° or more. Where that doesn't fit, one road goes over instead |
| **Flat crossing** (`flat`) | Both roads stay on the ground and the walls are left open where they meet. Racers go straight through. You can turn onto the other road, but that is the **wrong way**: WRONG WAY shows, your place in the race stands still, and the start line counts no lap until you are back where you left the lap, going forward | Two straight, level roads with walls, crossing at 40° or more, at least 400 m apart along the lap. Where that doesn't fit, one road goes over instead |

At a flat crossing ships on the two roads can hit each other, which is the risk of one. Both are shoved the way the other was going, lose speed and take damage, and the usual rules on who is hurt more apply. The same two ships can't hit again for 1 second. Most racers don't look out there and just fly through. Six do, as it fits who they are: Ascelpius, Athena, Chronos, Demeter, Iris and Triton (`looks_across` in their habits in `data/drivers.json`). They look over to the other road 1.1 to 1.9 seconds before it and brake a bit, never below 80 % of their speed, if they would be there just after somebody. Now and then they miss one or misjudge it (`LOOKS_ACROSS`, `MISJUDGES`, `CROSS_GAP`, `CROSS_LEAST` in `scripts/pilot.gd`). How hard it is: the `CROSS_` numbers at the top of `scripts/racers.gd`. Where a crossing goes and what it needs: the top of `scripts/track_layers.gd`.

## Weather

Picked per track with **Weather** at the top of the track editor, and saved with the track. **Lap 2** and **Lap 3** under it pick what it turns into: the weather starts to change as that lap starts and takes 15 seconds (`FADE` in `scripts/weather.gd`). In a track file, `weather_on_lap` can do that for any lap. None of the game's own maps does: each keeps one weather for the whole race. It changes looks and sound only: the ship handles the same in all of them. Nothing falls inside tunnels and the road stays dry there.

| Weather | Arcade map | What you see and hear |
|---|---|---|
| Clear | Rush Hour | The sky and sun that go with the scenery, see Scenery below |
| Rain | Downpour | 2,600 drops falling at 32 m/s, wet road with puddles and reflections, rain sound |
| Lightning storm | None | 4,200 slanted drops, a bolt and flash every 4 to 11 s, thunder 0.4 to 2 s after |
| Snow | None | 3,000 flakes, snow on the road, deepest by the walls |
| Thick fog | None | Haze about 5 times thicker than on a clear track |
| Extreme heat | None | Harsh low sun, baked road, embers, and far things ripple in the hot air |
| Giant sunset | Scorch | Hot, clear evening under a wine red sky. A sun 67 degrees wide goes down in rings of gold, and its lowest part lies in level slabs that sink slowly. The haze glows gold toward it and is red away from it. Baked road, 500 embers, and far things ripple half as much as in Extreme heat. Only to look at. Made in `scripts/great_sun.gd` and `shaders/great_sun.gdshader` |
| Scarlet morning | Highbough | A clear morning: turquoise sky that gets pale green at the horizon, sun 25 degrees up, a thin pale blue haze (0.00022) in which the far trees stand one behind the other and fade into the color of the sky behind them, and a dry road. With Light in the air on, the sun lights the mist at 35 percent of the usual strength and the mist is 0.4 times as thick, so looking toward the sun isn't white. The mother tree, 10,200 m high with a crown of scarlet leaves about 14 km wide, stands 7,600 m past the piece of road that is nearest to the sun. The sun is behind it and shines through its leaves. Her daughter, 85 percent as large, stands 7,600 m past the other end of the lap, in full sunlight. From further off both are drawn larger than they should be, so they are large from the far end of the lap too. 220 of their leaves, 3 to 7 m long, drift over the lap, always at least 7 m above the camera and never in a tunnel. Two rows of flat trees close off the land all round, and the lanterns of the forest shine half as much. Only to look at. Racers drive in it as in clear weather. Made in `scripts/mother_tree.gd` and the shaders `mother_tree`, `red_leaves` and `far_forest` |
| Still night | Night Bloom | A cobalt night with stars, 550 slow pink specks of pollen, and one night flower about 4 km high. It stands 4.6 km ahead of the start line and a little to the left, or further off if a road runs there, with its foot at least 1.9 km from any road. Its petals open and close a little, one breath in about 13 seconds, round a heart of golden threads. Its pink light lies on all that faces it. The small lights of the forest are calmer: what glowed lime is teal, what glowed pink is blue, and all of it is dimmer far off. On the straight that leads to it, only the gates over the road and the plants at its edge stand in front of it. Dry road, no sound. Only to look at. Racers drive in it as in glowing spores. Made in `scripts/night_flower.gd`, `shaders/night_flower.gdshader` and `shaders/flower_light.gdshaderinc` |
| Sunlit sea | Undertow | Clear blue water by day, with 300 slow bubbles. The surface of the sea hangs 1,600 m over the highest piece of road, seen from below: flat triangles 430 m wide that tilt with slow waves, white and aqua where the sun breaks through (33 degrees up, in the north-northeast), blue elsewhere, and lost in the water toward the horizon. The giant of the reef is a dark shape before it in two places of the sky, four times as big as the one that swims over the reef. No stretch of road sees both well. Shadows are soft, and no planets or stars are seen through the water. Only to look at. Racers drive in it as in rising bubbles. Made in `scripts/sea_light.gd` |
| Split sky | Fire and Ice | Two skies at once, and they never change. The east burns from orange to dark wine, with a red sun and long banks of dark smoke. The west is a clear night, ice blue at the horizon, with stars and a moon of ice. Between them, in the north and in the south, one tall wall of cloud boils up, cold on one side and hot on the other. It stands right ahead on the start straight and in the glass pipe. The light is white and comes from the side of the moon (33 degrees up), so snow is white with blue shadows. Dark rock in the east glows red from its sky, and far land fades into the color of its own side. Snow blows low across the land and lies on the railings on the ice half only. Ember rain and a fog bank on the road hide the sky, and the fog is pale ice blue. No wind or other sound. Only to look at. Racers drive in it as in clear weather. Made in `scripts/split_sky.gd` |
| Edge of the storm | Thunderhead | Last light (the sun 9 degrees up) under an ink blue sky with a pale turquoise horizon. One storm cloud stands in the west, about as high as it is far away: lumps of cloud that go up like stairs to a tower, and on top a level anvil about 140 degrees wide that frays into thin strands at its ends. It is apricot where the sun reaches it and violet in the shade, with a curtain of rain under it. The sea mirrors it, so on the upside-down stretch it hangs ahead. Across from the sun a rose band lies over the horizon. 1,400 short drops, wet road with reflections and a soft orange streak toward the sun. A bolt every 4 to 11 s strikes under the cloud and lights it from inside right above, and the sky overhead hardly flashes. The same sounds as in the lightning storm, and racers drive in it as in that. Only to look at. Made in `scripts/storm_cloud.gd`, its shape in `tools/storm_cloud.gd` |
| Shafts of sun | Rootbound | Deep shade under a dark roof of leaves 760 m over the road, with a green glow far behind the trees and 160 dull leaves in the air. Through holes in the roof fall slanting shafts of gold sun, about 60 to 400 m wide, always in groups of 4 (25 groups on Rootbound, at least 1,000 m apart). One group stands ahead of every bend of 45° or more that has room, one right over each jump and in the middle of every straight longer than 1,500 m, and one beside the road wherever none is in view. Where they meet the ground, the land, the trees and the road lie in gold light, with broad soft shadows of leaves in it. A shaft breaks up into finer rays from close by and fades before the camera gets into it, so it never hides the road. From above the roof, as in the track editor, the roof isn't drawn. Bare ground that is the road has pale moss along both edges. Only to look at. Racers drive in it as in falling leaves. Made in `scripts/sun_shafts.gd` and `shaders/shaft_light.gdshaderinc` |
| Bright gale | Breakwater | A clear day: sun 22 degrees up, cobalt sky, mint horizon, 500 thin streaks and the wind of High wind. The open sea is emerald, with short white crests that run with the wind and a path of glints toward the sun. A white breakwater 1,300 m high and about 10 km long stands in a wide bow where the road looks at it the most, at least 1,080 m from any road, with a red and white lighthouse at each end and a row of openings far up, which show how large it is. Surf bursts over its rim at 13 places, every 31 s each, up to about 900 m high, and the wind thins it out to mist. A third lighthouse, 2,600 m high, stands alone out at sea, for the road that leads away from the wall. Only to look at: nothing pushes a ship. Racers drive in it as in High wind. Made in `scripts/sea_wall.gd`, the sea in `shaders/sunlit_sea.gdshaderinc` |
| Hurricane | Force Twelve | Nearly black sky with one tear of gold light low in the south-east, and waves as high as mountains all along the horizon. The greatest stands 54 degrees high and curls over that light, with foam on its lip and spray flying off. 2,600 slanted drops in gusts, short at any speed, wet road, and the lightning, thunder and sounds of the lightning storm. In a fog bank the waves are gone. Only to look at: the waves never come nearer. Made in `scripts/great_waves.gd`, `shaders/great_waves.gdshader` and `shaders/torn_sky.gdshader` |
| Sulphur rain | Caustic | Dirty yellow-brown smog in layers under a nearly black sky, a dull red sun low down, a dry road and 1,200 drops, none drawn longer than 1.6 m (`scripts/storm_slit.gd`). Heavy gas fills the land up to just below the road and flows slowly, so that what stands far off loses its foot in it. Thick fumes rise 2,300 m over the mountains and 520 m over the chimneys and drift off with the wind, and steam rises from both banks wherever the acid is the road (`scripts/poison_gas.gd`). Racers take it as acid rain. Up to seven black mountains of round basins, as high as 1,875 m, stand ahead of the bends of 50° or more, those at the end of the longest straights first, at least 430 m from the middle of any road. Acid runs slowly from basin to basin, green below and yellow-green on top. Shallow acid that is the road shines in yellow-green with dark swirls, and the chimneys are black with soot. The land and the low things on it throw no shadows, as those would fall into the gas. Only to look at. The mountains stay with the weather turned off. Made in `scripts/acid_pools.gd` |
| Gold dust | Motherlode | 900 slow golden specks in clear air. The mother lode stands at the end of the longest straight, if that is over 1,200 m and there is room behind it, and lights up the rock round it. In a cave it has a hall of its own, and the ore near it turns from teal to gold |
| Ice halo | Whiteout | A clear, bitter cold day: white snow with pale blue shadows, a low sun (18 degrees up, in the south) and 1,300 slow, glittering specks of ice in the air. The ice makes a giant ring of light round the sun, 36 degrees from it on every side, a mock sun to the left and right of it, a pillar of light through it, and a pale band round the whole sky at the height of the sun, so some of it is ahead on every stretch. A fainter ring lies 66 degrees out. Inside a fog bank all of it is gone, and the fog is as white as the day. Snow on the road, piled up along the railings, and a little of it blowing low across the land. No wind or other sound. Only to look at. Racers drive in it as in snow. Made in `scripts/halo_sky.gd` |
| Lava lake | Caldera | A clear night with 900 stars, a thin band of embers along the horizon and 500 slow sparks. A lake of lava lies 8 m under the lowest piece of road, so it fills all low land: dark plates of crust about 210 m wide drift on it with bright seams between them, and wide currents of open lava wind through, with small rafts of crust on them. It shines up at the rock, which goes from glowing feet to dark tops. Three rivers of lava run down each volcano, one of them on the side the road looks at. Only to look at. Racers drive in it as in ash fall. Made in `scripts/lava_lake.gd` |
| Last light | Avalanche | A clear, icy evening: low sun (23 degrees up), cobalt sky, white snow with blue shadows and a warm glow on the top of the peak only, snow on the road and the wind of a blizzard. 5,200 flakes drive through the air, half as many between the gusts, and snow blows low across the land beside the road, never over it (`scripts/spindrift.gd`). Snow is piled up along the top of the railings in places, and the light posts have a cap of snow with icicles (`scripts/snow_banks.gd`). No flake is drawn longer than 1.6 m, so they don't fill the picture at speed. A peak 7,300 m high stands at the end of the valley, about 3.5 km behind the last turn of the road, and an avalanche about 3 km wide comes down it all the time. Its front gets a little lower over the first two minutes. On a track of the player's own the peak stands further off if the road would run through it. Only to look at: it never gets here and nothing pushes a ship. Racers who are better in a blizzard are better in it too. Made in `scripts/snow_slide.gd` |
| Dust devils | Dust Devil | Clear, late sun under a teal sky, 1,100 streaks of sand, up to 12 dust devils 560 to 900 m high that wander at least 200 m from the road, most of them straight ahead where the road turns, and a wall of storm along the horizon. Only to look at: nothing pushes a ship. Made in `scripts/dust_devils.gd` |
| Moonrise | Backwater | Clear night, indigo above and teal low down, with a moon 32 degrees wide that the light comes from, and 260 soft fireflies. In a swamp the low mud and ponds look like still black water with the moon's path on it, wide ribbons of teal and violet light drift in it and shine on the roots, a thin mist lies over it, and all that glowed yellow is teal or violet. Only to look at. Made in `scripts/moonrise.gd` and `shaders/moonlit.gdshaderinc` |
| Rainbow | Overgrowth | Low sun (14 degrees up), a rain cloud across from it and a double rainbow on that, its bands 38.6 to 43.4 and 50 to 55.6 degrees round the point opposite the sun. 2,000 drops that glitter in front of the sun, wet road with reflections and a soft gold streak toward the sun, puddles on bare ground. Made in `scripts/rainbow_sky.gd` and `shaders/rainbow_sky.gdshader` |
| Moonlit fog | Ghost Line | A clear night with a full moon, 800 stars and some light from it. A sea of fog lies over the land. It stays 2.5 m under the road, is 7 m over it 140 m to its sides and 20 m over it far off, so it never hides the road. Mist hides the foot of what is more than 100 m away. Up to 9 rows of 7 pale lights drift over it, at least 95 m from any road. A fog bank over part of the road rises 26 m over it. Only to look at. Made in `scripts/fog_sea.gd` |
| Great falls | Cliffside | Clear, low morning sun under a lilac and pink sky, a wet road, 450 specks of spray, mist in the valleys from 13 m below the road down, and a sea of cloud under the wall rides. Cliffs 1,080 to 1,280 m high, up to 1.6 times that far off, each with a river falling off it in two steps, stand straight ahead of every bend of 30° or more that has room, at least 290 m from the middle of any road. Only to look at. The cliffs stay with the weather turned off. Made in `scripts/great_falls.gd` |
| Salt storm | None | 3,600 streaks of salt blowing across, thick air |
| Evening mist | None | Glowing specks drifting up, thick air, less sun |
| Golden pollen | None | 1,700 golden specks in the air |
| Falling leaves | None | 700 leaves drifting down |
| Ice dust | None | 1,500 glittering specks, some snow on the road |
| Ore dust | None | 1,500 glowing specks |

**Weather over part of a lap:** any piece of track can have weather of its own, picked with **Weather here** in the track editor (`"weather"` on the piece in a track file). It can be any kind above but clear, or one of the two in `ZONES` in `scripts/weather.gd` that only exist this way. It starts to show half a second before a ship reaches the piece and clears half a second behind it (`ZONE_FADE`), it never reaches under a tunnel's roof, and the road itself stays as the lap's weather left it.

| Weather here | What it does |
|---|---|
| Fog bank | Air nearly four times as thick as Thick fog (haze 0.009): about 250 m of sight |
| Ember rain | Glowing embers and red air. Costs every ship in it 20 energy a second (`harm`), the player's and the racers' alike. Like scraping a wall it can't kill: it stops at 10 energy. A finished ship loses none. `boost_cost` can make boosting take more energy in it, and is 1 (no more) for now |

While weather costs the ship energy, the energy bar shows it: the bar flickers orange inside a glowing edge, sparks come off its end, and the weather's name stands over it. Ember rain shows even with weather turned off in the settings, as it costs energy either way. The 2 "works for right now" (the user, 2026-12-25), to look at again once a track uses it. Since 0.22 Caldera and Fire and Ice do.

The numbers for each are in `KINDS` at the top of `scripts/weather.gd`. The player can turn weather off in Settings, and **Screen flashes** also turns the lightning down.

### Reflections and bounced light

**How the road shines** comes from what it runs through, on editor tracks too (`PLACES` in `scripts/road_shine.gd`). Rain and snow stay as they are.

| Shine | Where |
|---|---|
| 3, polished | The Liner's crew deck, glass pipes |
| 2, soft mirror | Neon city, city, towers, space station, ice moon, rigs in the ice, crystal fields, glowing forest, airless moon, pipes |
| 1, asphalt that smears the lights | Everywhere else, tunnels too |

**Cockpit glass** mirrors 60% (`COCKPITS` in `shaders/gloss.gdshaderinc`), the Liner's glass road 70% (`GLASS`).

**Bounced light** colors walls, scenery, buildings and ships with what glows or lies in the sun beside them. It comes from a small picture of the map that is made while it loads (`scripts/bounced_light.gd`), at a strength of 0.65 (`STRENGTHS`). In a tunnel a quarter of it gets in.

**In the garages and on the multiplayer screen** the floor, the platforms and the cockpit glass mirror the room, and everything around the ship picks up the colors of what glows there (`STRENGTH` in `scripts/room_light.gd`). The ring under a ship on the multiplayer screen lights it up, green once the player is ready. The shed at the start of a career stays as it was: its floor is old and dirty.

Both are on from High on. **Bounced light** on Ultra adds the light between things that stand close together, which costs far more.

## Scenery

Picked per track with **Scenery** at the top of the track editor. Tick more than one to mix them: they take turns along the lap, in the order you ticked them.

| Map | Scenery |
|---|---|
| Rush Hour | City + Tower city by day |
| Downpour | Neon city + Tower city by day |
| Thunderhead | Open sea + Crystal fields + Canyon and cliff faces |
| Whiteout | Snowy mountains + Ice moon |
| Ghost Line | Ancient ruins + Forest + Deep swamp |
| Scorch | Desert canyon + Refinery + Sandstorm planet |
| Fire and Ice | Volcano + Ice moon |
| Cliffside | Canyon and cliff faces + Forest |
| Dust Devil | Sandstorm planet + Desert canyon |
| Redline | Neon city + Tower city by day |
| The others | One each, see the table of the game's own maps |

What stands in each, how many per km, and their sizes are in `KINDS` at the top of `scripts/scenery.gd`. The models are in `assets/scenery`. `art/scenery/make_scenery.py` builds those of the first nine sceneries, `art/scenery/worlds` those of all the later ones and of the planets in the sky, `art/scenery/roadside.py` what stands along the walls and over the road, and `art/scenery/creatures` the animals and locals. After a change to one of the lists there, `python art/scenery/worlds/put_in_game.py` writes the numbers into the scripts.

**What stands apart:** two things may lean on each other up to a quarter of their size, as rocks and trees do. In the worlds with large machines and wrecks nothing touches (`apart` in `KINDS`).

**Close overhead:** on fast, straight parts something big passes right over the road, 3 to 7 times in a row, about a third of a second to three quarters of one apart at 4,370 km/h, and then the sky is open again for at least 550 m. Its lowest edge hangs 10 to 11 m up, where the lit frames hang at 17 m. Every kind of scenery has three things for it in its own colors: pipes and trusses at rigs, branches and vines under giant trees, ribs and hull parts among wrecks, bridges of rock or ice, and so on. They stand on the ground on both sides, outside the walls, and are solid like all scenery.

They stay this low however long the track is, and are that much further apart, so they keep their beat. A lap has 2 to 5 of these bursts, more on a harder map. A map with hardly any straight and level road has fewer: Force Twelve and Thunderhead have one. There are none from 250 m before a takeoff to 250 m after the landing, none within 150 m of stairs, crests, drops, loops, corkscrews and splits, none within 70 m of a tunnel or pipe, and none where the road leans or something else hangs over it. The places go by the road of the map alone, so they are the same for everybody, also on tracks from the editor. A track with scenery placed by hand has none. Rocks, cranes and other things that go wrong on the road keep clear of them, and so do wind socks.

The numbers are at the top of `scripts/overheads.gd`, and what the things look like is in `scripts/overhead_looks.gd`.

**The sea** goes up and down, up to 31 m in the storm of the rigs (`swell`). It lies so low that even the highest wave stays 5 m under the lowest road, and at least 24 m below it on every map (`_sea_at` in `scripts/scenery.gd`). What stands in it stays where it is. What floats (`FLOATING`: cargo ships, crane barges and buoys) rides the waves in one piece and rocks a little.

The first scenery you tick also picks the colors of the sky, haze and sun, of the lights on the walls and the lines on the road, and of the frames over the road. Those are in `LOOKS` at the top of `scripts/scenery.gd`. Weather keeps them and only changes how thick the air is and how bright the sun.

**What moves.** Every scenery brings its own life, on custom tracks too. None of it is ever on the road.

| Scenery | What lives there |
|---|---|
| City | Two sky highways, blimps, drones, birds, a tower with turning rings of light |
| Neon city | Busier sky highways, blimps, drones, 44 changing signs |
| Snowy mountains | Northern lights, birds |
| Forest | Fireflies, birds, one giant tree |
| Desert canyon | Birds, a giant skeleton |
| Refinery | Sky highways with mostly freighters, steam, flames on the flares |
| Ancient ruins | Drifting lanterns, birds |
| Open sea | Boats, leaping whales, gulls |
| Crystal fields | Glowing dust |
| Underwater | One giant, schools of fish. Each school has one look of several |
| Deep swamp | One walking giant, frogs round their ponds, locals who throw things |
| Canyon and cliff faces | One gliding giant, goats grazing |
| Volcano | One walking giant, fire bats |
| Sandstorm planet | One giant that leaps out of the sand, birds at an oasis, locals who throw things |
| Above the clouds | One floating giant, flocks |
| Acid rain world | One crawling giant, crabs at the acid pools |
| Glowing forest | One walking giant, flocks, locals who throw things |
| Ice moon | One walking giant, birds close together at holes in the ice, northern lights |
| Space station | Single ships flying about, no sky highway |
| Ship graveyard | One walking giant, grazers at pink pools, dark birds, locals who throw things |
| Drowned fleet | One walking giant, grazers at small pools, dark birds, drifting lights, locals who throw things |
| Giant trees | One gliding giant, flocks, drifting lights, locals who throw things |
| Root floor | Flocks, many drifting lights, locals who throw things |
| Storm rigs | One giant that leaps out of the sea, flocks, searchlights on the rigs |
| Frozen rigs | Flocks, northern lights, searchlights |
| Asteroid mine | Glowing dust. No animals, as there is no air |
| Open pit | Three ships flying about. No animals |

**Animals** keep to their own kind and their own world: fish swim in a school that all faces one way and birds fly in a V. Those on the ground live in groups of 2 to 8, spread over the lap, where there is water and something to eat: frogs round a pond, goats grazing, ice birds close together at a hole in the ice. Not all of them can be seen from the road. The numbers are in `KINDS` and `HOMES` at the top of `scripts/creatures.gd`.

**Locals** stand on platforms beside the road and throw things at ships that come by, the player's only. Most of them hit. They bounce off and do nothing: no damage, no push. Animals and locals can't be hit.

**Where nobody can breathe** (`airless` in `scripts/scenery.gd`: Space station, Airless moon, Ice moon, Underwater, Acid rain world, Asteroid mine and Open pit), the stands are closed in with glass.

Every track has stands with a crowd and camera flashes along the start straight. Trees sway a little, more in rain and storm. Traffic on the sky highways keeps to 60 m/s (475 km/h), at least 45 m above the highest road. Birds scatter when you come close. The numbers are at the top of `scripts/life.gd`.

## Time Trial and ghosts

**Time Trial** asks what to drive for:

| | 3 lap | Best lap |
|---|---|---|
| Ends | After three laps, with the total time | When you leave |
| Boost | From lap 2, as in a race | From the start, and the energy bar is full again after every lap |
| Start | From a standstill, after the countdown | Flying: at GO! you are off 200 m before the line, at 4,040 km/h at once. The clock starts at the line, so the first lap counts as much as the next |
| Best time and ghost | Of all three laps | Of one lap |

A see-through blue ship flies your best run of the kind you picked. In **Best lap** it sets off every time you cross the line. In **3 lap** it flies the whole run beside you. It can't be hit. It is the ship you flew that run in, and a better one takes its place at once. **Settings**, **Game** turns it off. A changed track starts without one. Laps driven from the track editor leave none. The best lap itself counts for the track, whichever ship you fly.

**At the end of 3 lap** you get the finish screen of a race. It shows the total, whether that is a new best, and the time of each lap with the difference to the lap before.

**The gap** under LAP, LAST and BEST says how many seconds you are behind the ghost (red, like +2.123) or ahead of it (green, like -2.123), at the spot where you are right now. It runs with the clock, on every frame. There is none with the ghost turned off, unless you picked one.

Without a best time on the screen there is no ghost either, unless you picked one. Runs that are faster than that time are from before the best times were cleared, and aren't raced by themselves.

**After every run** the screen says whether it beat the ghost you picked, that it was saved, and that it was uploaded. It doesn't say saved for one that was slower than all those the limit keeps.

**Every finished run is kept**, up to a limit for each map: **Best lap ghosts per map** (20 to begin with) and **Three lap ghosts per map** (5) in **Settings**, **Game**. Both go 1, 2, 3 and so on to 10, then 20, 30 and so on to 100, then unlimited. There is no Off, as your best lap is always saved and sent. Online races go by the one for three laps. The ghost you race is always your fastest one, unless you pick another for that time trial. When there are too many, the slowest go. Each run is a file, about 70 KB for a lap and three times that for three, in the player's own folder:

`ghosts/3lap/<player>/<map>/ghost1 [2.20.917] 0.17.ghost`

or `ghosts/best lap/...` in the same way. The number counts up, and after it come the time and the version of the game. The first start of 0.26 or a newer version deletes the ghosts and the best times from before 0.26 on that computer, once, as the ships are far quicker since (`Ghost.clear_old`).

**Races** count for **Best lap** too, in Arcade, the campaign and online: laps 2 and 3 are saved, uploaded and can be your best lap or be on the leaderboard, with the same limit. Lap 1 begins on the grid, so it doesn't count, and neither does the total for **3 lap**. No ghost flies along in a race. Online the laps go to the server after the finish, and a race in which the autopilot had your ship leaves none.

**Upgrades and better parts** make a lap count for nothing here: a campaign ship with a single upgrade step, or with one Tuned, Race or Master part on it, leaves no ghost, no best time and nothing on the leaderboard (`Career.is_plain`). Used parts are fine, as they are only worse.

**Online races** leave one of the whole race too, for everybody who finishes, in `ghosts/online/...`. The same rules go for them: the limit is the one for three laps, counted apart, and they go to the server and to the racers' lessons like the others. Nobody races against them in Time Trial, and they don't count for the best times there, as bots and other ships' wakes change the time.

The first line of a file is JSON: whose run it is, the map and its version, the time and the date. The rest is the run, 30 times a second: which road the ship was on, how far along (`s`), to the side (`x`) and up (`h`), its heading, its speed along and across the road, its energy, and everything the player held down. A lap from a race, and an online race, also has what went wrong on the road: the number it was drawn from, what broke, when and where, and the wrecks that lay there. So a film of it shows the same rocks, cranes and holes at the same moments (`record` and `play_back` in `scripts/hazards.gd`). Time trials have none of that on the road, so their ghosts have nothing to keep, and neither do ghosts from before 0.26. `Ghost.read()` in `scripts/ghost.gd` opens one, and `drives` in it names the numbers of `drive` in order.

**Best times and ghosts go to the server** right after each run of a time trial, and what is still waiting, such as runs from online races, goes from the main menu. Three laps go apart from single ones, for the game's own maps, with the player's name from **Multiplayer**. On the main menu a small line above the small print says so, with a bar. It is there for 2 seconds before anything goes. Its **[X]** stops it and turns uploading by itself off, the same as **Send laps, ghosts and crash logs to the server** in the settings. With that off, a small button in its place sends what is waiting by hand. Leaving the menu stops it too, and whatever didn't get there goes along the next time (`scripts/upload_line.gd`). It is on while the game is being tested. The server takes a player's word for a time. It keeps the ghosts in the same folders as the game, in `ghosts` next to the server's script, and the times in `lap_times`, so both show on the FTP: the 20 fastest of each player for each map and version of the game, and 2 GB in all.

**Ghosts**, on the main menu and in Time Trial, lists every ghost on this computer for a map, 3 lap and Best lap apart: time, player, date, version of the game and code. Runs from online races are in it too.

- **Race this ghost** starts the map with it. It stays the ghost until you leave, also when you beat it or restart, and the next time trial has your fastest again. It shows even with the ghost turned off in the settings.
- **Pick ghost** in the race menu does the same without leaving: it lists the ghosts for that map and kind, asks **Race this ghost?**, and **Yes** restarts with it. **No** changes nothing.
- A run on an older version of the map can't be raced.
- **Share** sends it to the server and shows a code of 4 letters and digits. Sharing the same one again gives the same code.
- Whoever types that code in at the bottom gets the ghost. It lands in `ghosts/shared/<player>/<3lap or lap>/<map>/<code> [time].ghost`, on the server in the same place. Those count for no best time and are never the fastest one by themselves.

**Time Trial, Leaderboard** shows the 3 fastest ghosts that anybody sent to the server for a map, 3 lap and Best lap apart. One player can have all three. Each can be raced, and is fetched for that. Times carry over from one version of the game to the next. Runs from before 0.26 and on an older version of the map don't count: every change to a map's road starts its leaderboard over, by itself. The old times stay on the server. Changing only the weather or the scenery doesn't start it over. `agr reset` on the server empties it, and moves its ghosts to `ghosts/old/<date>`. Deleting files from `ghosts/3lap` and `ghosts/best lap` takes those times off it right away (`scripts/ghost_page.gd`).

**The track of the week** is the wide entry above the maps in Time Trial: one track and one ship for everybody, from Monday 00:00 UTC to the next. It shows the name, the planet and the world, the ship, how long it is still there, and the three fastest of that kind, which come from the server. Without the server there are just no times. Picking it takes the ship of the week, one of the racers' ships without any upgrades, and your own choice stays as it is for every other map. There is no career money for it. Best times, ghosts, codes and the leaderboard work as on any other map, and it comes first in **Leaderboard** and **Ghosts**. When the week is over its track is gone from the lists. Its files and ghosts stay on the disk.

No server hands the track out. Every computer makes it from the number of the week (`scripts/weekly_maker.gd`), with luck of its own that is the same everywhere, and keeps it in `user://weekly/week_<number>.json` (`scripts/weekly.gd`). A PC with a wrong date gets another week. It takes up to a few seconds in the background of the menus, once a week. The race then builds the map when you pick it, like a track from the editor, as it isn't among those built ahead.

- A lap is a ring of 8 to 12 corners that bends back in, and every third week it crosses itself. On it are 3 to 5 special pieces (jumps, a loop, a corkscrew, a flip or wall ride, a split, stairs, a drop, hills), up to 3 energy strips, and a tunnel, a pipe or open ground where the world has them.
- A lap only counts if it closes, runs into itself nowhere, has at least 2 energy strips, no corner tighter than 1.85 m for each degree and no plain road steeper than 21 degrees, is 9.2 to 15.5 km long, and has only jumps that the slowest ship there could be gets over on lap 1. Otherwise the next lap of that week is tried, up to 1000.
- All 27 worlds in the list come once, each with the weather it has on the game's own maps, before one comes again. The same goes for the racers' ships: the first 32, and all 44 from the week of 4 January 2027 on (`ALL_FROM` in `scripts/weekly.gd`).
- Anything that changes what comes out also changes the track of the week that is on, and its leaderboard: `weekly_maker.gd`, `track_shaper.gd`, `track_layers.gd`, the sizes of jumps, the names in `track_sketch.gd`, or a new ship or world. `VERSION` in `weekly_maker.gd` has to go up with it, so that everybody's file is made again. Players on an older version then have another track that week.

**Crash logs go to the server too.** A game that has crashed can't send anything, so it goes the next time the game starts, right away and without the line on the main menu. It lands in `crashes/<player>/<time> <date>.log` next to the server's script, by the player's clock. At the top it says the version, what was on the screen, how long the game had been running, the graphics card and its driver, Windows, the processor and the graphics settings, and then comes Godot's own log, without the name of the Windows user. A game that hung and was ended in the Task Manager, or was running when the computer went off, counts as well, as nobody can tell those apart. If the graphics card is lost, the game ends itself within a few seconds, as it would go on unseen on Direct3D 12. The same setting turns the sending off. The server takes 1.5 MB for one and 500 MB in all (`scripts/crash_report.gd`).

## FPS

Every track has to stay over 120 FPS on average with 32 ships racing, on Cinematic at 2560 × 1440 (RX 9070 XT). Measured on 2026-12-28, 6 seconds of a race each. The last column is how fast the slowest 1 % of the pictures came.

| Track | FPS | Slowest 1 % |
|---|---|---|
| Joyride | 175 | 106 |
| Liner | 178 | 118 |
| Backwater | 179 | 114 |
| Full Circle | 179 | 123 |
| Caustic | 184 | 109 |
| Cloudbreak | 184 | 109 |
| Undertow | 186 | 116 |
| Caldera | 187 | 120 |
| Force Twelve | 187 | 79 |
| Redline | 187 | 109 |
| Cliffside | 190 | 117 |
| Downpour | 191 | 116 |
| Night Bloom | 191 | 117 |
| Open Cut | 191 | 115 |
| Viridian Speedway | 191 | 119 |
| Whiteout | 192 | 118 |
| Avalanche | 193 | 118 |
| Motherlode | 197 | 121 |
| Thunderhead | 198 | 123 |
| Dust Devil | 199 | 94 |
| Ghost Line | 199 | 126 |
| Highbough | 199 | 124 |
| Overgrowth | 199 | 121 |
| Rootbound | 200 | 119 |
| Fire And Ice | 201 | 111 |
| Scorch | 201 | 127 |
| Dead Quiet | 202 | 122 |
| Dead Fleet | 203 | 125 |
| Deep Freeze | 203 | 121 |
| Track 01 | 204 | 127 |
| Meltdown | 205 | 128 |
| Breakwater | 206 | 118 |
| Prism | 207 | 120 |
| Low Tide | 208 | 128 |
| Icebound | 210 | 126 |
| High Orbit | 230 | 135 |

## Track map

Three ways to see where everybody is. **M** or Create/View goes to the next one in a race, and **Settings**, **Game** keeps it.

| Style | What it shows |
|---|---|
| Course map | The track from above, in the top right corner, with an arrow for you |
| Lap bar | One lap as a bar on the right, start at the bottom, with your face next to it |
| Around the screen | One lap as a line around the edge of the screen, clockwise from the bottom middle |
| Off | Nothing |

Every ship is a dot in its own main color. In Time Trial the ghost is the only other dot.

The course is drawn once per race and the dots from one ready shape (`scripts/track_map.gd`). Drawn anew every frame, as it was up to 0.27.1, the map alone took almost 4 of the 11.6 milliseconds of a frame on Full Circle.

## Racing the other 31

**Arcade**, then **Race**: 3 laps against the other 31 ships, each in its own colors. You start 16th. Every race, Time Trial and online ones too, starts with a countdown: 3, 2, 1, GO! A voice says each one on a beep, one a second. The numbers on screen, GO! and the start itself follow the beeps as they are heard, also when the game hangs for a moment. Nobody can move before GO!, and the clock starts at that same moment: the race time in a race, and the total in a 3 lap Time Trial, where the first lap counts from the grid. In Best lap the clock waits for the start line. Only test laps from the track editor go at once. The boost is locked for everybody until their second lap, the same as in Time Trial.

**Gaps.** Each racer in the list on the left has the seconds to you behind the name: red like +2.123 if they are ahead, green like -2.123 if they are behind, online too. It is how long ago the one ahead was where the one behind is now, and it runs with the race clock, on every frame (`scripts/pace.gd`).

**After each lap** the screen shows its time and the difference to your lap before: green and minus if it was faster, red and plus if it was slower. Time Trial does the same. Against the AI it also says when a lap was your best, and that it was saved and uploaded.

**Faces.** Every racer has a face, next to their name in the list on the race screen and in the results. The pictures are in `assets/portraits`, one for each ship and named after it (`apollo_01.png`), 128 pixels square. You have the face that goes with the ship you took. For a ship you built yourself you pick the pilot in the [Garage](#garage). To change a face, put another picture in its place and let Godot import it.

**The others play by your rules.** Each racer holds the same buttons you do, and its ship has the same speed, energy, boost lock and damage. They have the same three lives. They hold full throttle all race and right from GO. They only come off it to brake for a corner, for a ship right in front of them, and for a moment after a hit. The green ones on Medium also lift in corners (see below). The difficulty is how well they drive:

| | Skill | Speed in corners | Energy kept back | Mistakes | Slower in corners with a lot of clear road behind |
|---|---|---|---|---|---|
| Easy | -0.45 | 84% | x1.2 | x1.5 | up to 3% |
| Medium | -0.2 | 90% | x1 | x1 | up to 2% |
| Hard | +0.3 | 100% | x0.4 | x0.5 | never |

Skill is how close they hold to the best line, how late they brake, and how soon they catch a slide by strafing. Speed in corners is the share of what the corner allows that they take it at.

**Green racers, on Medium only** (`green` in `LEVELS`): the best 30% of the field (`SEASONED`) drive as on the table above. From there down to the last one, each is a little greener than the one before, so somebody new to the game has others near them all race and the front stays as hard as it is. They lose time the way any new player does, and nobody waits for you or has a slower ship. Who is green goes by skill, track and day, so it changes from race to race. Nemesis never is. In a career and online it is the same.

| What the last one of the field does | How much | In `scripts/pilot.gd` |
|---|---|---|
| Turns into bends too late, but out of them in time | 0.1 to 1.1 s | `GREEN_LATE`, `GREEN_LATE_BY` |
| Lifts in corners | by 30% | `GREEN_LIFTS` |
| Lifts in bends on a map without corners, such as The Liner | by 60% | `GREEN_LIFTS_IN_BENDS` |
| Goes slower into corners | by 12% | `GREEN_CORNERS` |
| Boosts less | keeps another 60% of its energy | `GREEN_KEEPS` |
| Sees the wall coming when it runs wide | stops being late and lifts by up to 70% | `GREEN_WAKES`, `GREEN_SCARED` |

Energy kept back is how much of the energy they like to save they do save when nobody is within 45 m. In a crowd everybody saves as usual, because a hit costs energy too.

Winning and 5th place times in test races without you. One racer who gets away early can be 5 seconds quicker or slower than this, so now and then the winner on Medium beats the one on Hard. The field behind is always quicker on Hard. These are from the maps and roads as they were in 0.21:

| | Easy | Medium | Hard |
|---|---|---|---|
| Thunderhead | 2:28 / 2:36 | 2:11 / 2:29 | 2:12 / 2:23 |
| Whiteout | 2:40 / 2:48 | 2:29 / 2:40 | 2:23 / 2:34 |

These are `LEVELS` at the top of `scripts/racers.gd`, next to the laps and your place on the grid.

**Their line.** The game works out the quickest line round a track from its pieces: how much of the road can be used everywhere, with walls, open edges, splits and jumps, and how fast each corner can be taken. It does so every time a track is loaded, in about 20 ms, so a track you changed in the editor always has one (`scripts/race_line.gd`).

**In the track editor** you see it on the road, and it is made again all the time while you pull a part. The colored part is the road racers use: green where even a boost isn't too fast (7,070 km/h and up), yellow to red where they have to slow down (red is 4,480 km/h or less). The white line is the way they aim for. **Show where racers can go** turns it off (`scripts/track_lane.gd`). A track you change has no practice laps yet, so its corners look slower until it has been driven.

 No two racers drive it the same. Each turns in earlier or later, uses more or less of the road and keeps a bit to one side, by its driving tags and a part of its own, and that changes a little every lap.

**Players' paths.** Racers mix the paths that players took into their own lines. `tools/Learn from ghosts.bat` gets the ghosts from the server, writes where on the road they drove to `data/paths`, and lets the racers practise again. It only runs when somebody starts it, and what it learned goes into the next build. Only the path counts, not how fast somebody was, when they braked or who they were. A map gets up to 8 paths: everybody's fastest lap first, then everybody's second one. Each lap a racer picks one of them and draws its own line towards it, by 35% on average: about 18% for the worst and 52% for the best, give or take 15%, so now and then one follows a player closely. How it takes corners stays its own. Maps without ghosts are driven on the racers' own lines. `DRAWN` in `scripts/pilot.gd` is how much they go by players.

**Practice.** How fast a corner can really be taken is learned by driving it. On the game's own six tracks 31 racers have practised, at all kinds of speeds, and what they learned is in `data/lessons` (`tools/teach_racers.gd` does it again). On any other track, 8 racers you can't see practise while you drive a time trial or a test lap there. After five minutes they know it, and until then racers go by the worked out speeds. What they learn is kept in `lessons` in the game's save folder. A track whose road changes is learned afresh (`scripts/practice.gd`).

**The menu opens at any time**, also while your ship blows up or falls. Alone, the race and its clock stop, and only your own wreck goes on behind the menu. Online everything goes on. In the career there is no Restart after a wreck.

**Fidgeting:** in loops, corkscrews, stretches that turn over or onto their side, drops and stairs, racers correct their line for no reason. Every 0.35 to 0.9 seconds the unsteady do it with odds of 95% and the steady with 50%, by about 7 m for the worst and 3 m for the best. Elsewhere it is every 1 to 3 seconds, by about 6 m and 1 m. (`FIDGETS`, `FIDGET_EVERY` and `FIDGET_BY` in `scripts/pilot.gd`)

**Crashing:** racers get corners wrong, and only corners: nothing goes wrong on a straight, and nobody ever aims for a wall. There are four mistakes (`SLIPS`, `SLIP_SPEED` in `scripts/pilot.gd`):

| Mistake | What you see | Who |
|---|---|---|
| Brakes too soon | It goes into the corner 16% too slow and loses time | The careful |
| Brakes and turns in too late | 20% too fast, 0.6 s late, then it pulls hard to make up for it and slides | The daring |
| Too wide | It misses the inside by 6 to 12 m and 8% too fast, and has to slow down in the middle of the corner | Everybody |
| Too much boost | It boosts until 6% of the energy is left, and goes into the next corners with that | The daring |

The Liner is the one map without a corner that needs the brakes. There the bends count as corners (`SLIGHT`), and braking too soon means going 16% slower than before for a bend that needs none.

How often comes from `steady`: on Medium from about 0.2 mistakes a minute (Chronos) to about 2 (Icarus, Grendel), and most are caught in time. A wall is touched when a slide runs out of road. That happens about 17 times in a Medium race among all 31, a third of it harder than a scrape. Before 0.29 it was 60 times, and a third of those steered right at the wall. Close to dying they take more care, except the daring.

**Ships hitting each other** are shoved apart and both take damage by how fast they come together. A bump costs little (`bump_damage`), a ram on purpose more (`ram_damage`), both under [Ship](#ship):

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `ship_bounce` | 0.6 | share | How much of the speed they hit each other with throws them apart again |
| `ship_speed_loss` | 0.003 | share per m/s | Forward speed lost when hit from the side |

**Ramming pays.** Who did what decides who is hurt more. These rules are the same for every ship, yours included, and the numbers are at the top of `scripts/racers.gd`:

| What happened | Who takes what | Number |
|---|---|---|
| One ship goes sideways into another (it brings 65% or more of the speed they meet with) | The one that was rammed takes 50% more damage | `RAM_BONUS` 0.5, `RAMMED_FROM` 0.65 |
| The same, with the rammer at least 1.3 m ahead of the other | The one that was rammed takes 100% more | `AHEAD_BONUS` 0.5 on top, `AHEAD_BY` |
| Both steer into each other | A bump: both take the little damage of one | `bump_damage` |
| One ship runs into the back of another | A bump. The one in front takes 50% more of it | `REAR_BONUS` 0.5 |
| Ram: the same while the one behind is boosting | Damage of a ram. The one in front takes 50% more and is nudged aside. The one behind loses 60% less speed | `BOOST_RAM_SPARED` 0.6, `BOOST_RAM_ASIDE` 24 m/s |
| Brake check: the one in front was on the brakes (half or more) with nothing to slow down for, or let go of them less than 0.5 s ago | The one that braked takes 100% more and is knocked aside. The one that ran into it takes 50% less and loses 20% less speed. The two can't hit each other again for 0.5 s, so there is a way past. With the one behind on boost it is a ram as well, and that one loses 60% less speed | `BRAKE_CHECK_BONUS` 1.0, `BRAKE_CHECK_LASTS` 0.5 s, `BRAKE_CHECK_ASIDE` 46 m/s, `BRAKE_CHECK_RELIEF` 0.5, `BRAKE_CHECK_SPARED` 0.2, `BRAKE_CHECK_AGAIN` 0.5 s, `NO_NEED` 0.8 |

**What counts as something to slow down for:** within the road a gentle stop would take (speed² / 100 in metres, 225 m at 150 m/s, never less than 60 m), a corner the ship couldn't take at that speed without drifting, a jump it would fly too far over, or a slower ship in its way. Each with a fifth to spare (`NO_NEED`), so braking early or without drifting is never a brake check. A ship that stands still, as on the grid, isn't brake-checking either.

**Your edge:** in a hit between you and a racer, you get 15% less of it and they get 15% more: speed lost, energy lost, and how hard you are shoved (`PLAYER_EDGE` 0.15). It comes on top of the rules above, and it does not count at walls.

**Grace:** after any hit a ship takes no more damage for `hit_grace` (1 s), so several ships at once can't pile it on. For 2 s after a wall (`WALL_SPARES` in `scripts/ship.gd`) bumps only shove and cost nothing, so losing your speed at a wall isn't paid for twice. Your edge moves the most a hit can take too: a bump takes 51 off you at the most and a ram 119, and a ram of yours takes up to 161 off a racer.

**Racers lift for a ship right in front.** They start to go round a slower ship 1.3 seconds before they would be on it (`ROUND`). If it is still in their lane half a second before, they come off the throttle and brake down to its speed (`LIFTS`). They brake with half the force, and with all of it when half isn't enough for the room that is left. Both come sooner the faster they come up: 1 second more for the first at 1,590 km/h of difference, and for the second at 3,170 km/h (`ROUND_BY`, `LIFTS_BY`). For a ship that was just hit it is another 0.4 seconds (`REELING_SOON`), they give it 2 m more room (`REELING_ROOM`), and nobody rams it for 4 seconds (`REELS` in `scripts/racers.gd`). Being slow off the grid no longer gets you run into from behind: with a start half a second late there is no hit at all, and a ship that never moves is nudged at about 10 m/s where it was hit at 37 before. Racers with the `stubborn` trait don't lift, and nobody does while attacking.

**Racers look after a damaged ship.** With less than 45% energy for the most careful, 15% for the boldest, a racer starts no fights and leaves 1.5 m more room (`LOOKS_AFTER` and `MORE_ROOM` in `scripts/pilot.gd`). One that needs energy steers for a recharge strip 1.4 seconds before it, and 2.4 seconds with less than half a bar (`LINES_UP`).

**When racers drift** (`DRIFTS_FROM` to `DRIFTS_FOR` in `scripts/pilot.gd`): in a bend that asks for 95% of the steering there is without a drift, showoffs a little sooner, or anywhere if it takes more than 120%. They hold it until the bend asks for less than 60%, now and 0.25 s ahead, and for 0.2 s at least, and let go once, for the whole push. On a straight within 3 seconds of a jump they don't drift at all, as the jump asks for all their speed (`DRIFTS_NO_JUMP`).

**Racers are thrown off by a hit.** For 0.25 to 0.8 seconds, longer for a harder hit, a racer neither steers back to its line nor pushes on: it lets off the throttle and drifts where the hit sent it. Steady drivers get over it sooner, and so does everybody on Hard (x0.7), later on Easy (x1.2). The one that went in on purpose is ready for it and needs half the time.

**Racers go for each other, not just for you.** In a race they pick a fight about 120 times, nearly all of them with another racer, and most of those in the first lap while the field is still together. An attacker pulls up beside its target and goes sideways into it. Cool-headed ones wait until they are a little ahead first, because that hurts more.

**After the finish** your ship goes on with its laps by itself while the others race to the line. Who comes home fills in on the left (`scripts/after_finish.gd`), and the results open by themselves when the intro of the finish song is over (5.6 s), or before that at the press of a button. That is for places 1 to 3 (`BEST`), from 4th down the results are there at once, with the same song, and their buttons work after 1.2 s. Whoever is still racing by then fills in there. After **3 lap** the times come the same way. Nothing can happen to a ship then: no damage from hits or from scraping a wall, it can't fall off the road or drop short on a jump, and the low energy alarm and warnings stop. Hits on your finished ship make no sound, flash or rumble, and racers no longer pick a finished ship to go for.

**The starting grid in a cup:** you start 16th in the first cup race of a career. From then on every cup race starts the other way round from how the last one ended: who won starts last, and who came last starts first. Online it is the same from the second race in a lobby on (`Racers.turned`).

**What the results say:** how long each of your laps took, and where the winner got away from you, or where you were quicker (`scripts/race_story.gd`).

**The starting grid** is right before the start line. On a track with a jump, a split, a loop or a corkscrew there, it is right after the line instead.

### Open ground

Where the road fades out into the land of the map, the land decides how a ship drives. The speeds are for one that would do 4,370 km/h on road. The road gives the speed back within a second. The numbers are under [Ship](#ship), and which map has which is `GROUND_FEELS` in `scripts/scenery.gd`.

| Ground | Speed | In a hard turn | Where |
|---|---|---|---|
| Sand | 4,190 km/h | As on road | Dunes, canyon, sea bed, and all dirt, ash and dust |
| Mud | 4,190 km/h | Turns 15% less | Swamp, acid rain world |
| Water | 4,100 km/h | Turns 10% less | Open sea, neon city, glowing forest |
| Snow | 4,370 km/h | Turns 15% less | Mountains, ice moon, above the clouds |

Turning less means the nose goes round as always, but the ship keeps going the old way for longer. It is not a slide, which is the tail coming round, and a slide starts exactly when it does on road. A space station's plates drive like road.

On sand every ship leaves a wake of dust that hangs for 2.8 to 3.2 seconds, and there is no drafting. Right behind somebody you lose about 90 km/h instead and see less, both less the further back you are. The view clears a second after you leave their line.

These are half of the first numbers, to be tried out and moved up or down from there.

### What goes wrong on the road

Now and then something happens to the road in a race, in Arcade, in cups and online. Not in Time Trial, and not in the career's learning races. Online the host can turn it off for everybody in the lobby (**Hazards**, on at first); then wrecks don't stay on the road either. Where it can happen is part of the map, and what it comes from stands there in every race. Whether it does, when, and which place is drawn anew each time. Nobody is aimed at, the racers are hit by it like you, and online it is the same for everybody (`scripts/hazards.gd`).

On a quiet world about one race in three has nothing, half have one thing, the rest two or more. On a wild one, such as the storm rigs or a volcano, one in eight has nothing, and one in five has four things. Nothing happens in the first 22 seconds, within 500 m of the start, or where you couldn't see it from 260 to 330 m away. The road's own light posts blink there at least 1.5 seconds before. A map with fewer than eight such places gets more behind easy bends for gusts, lightning, rocks and lumps (`ENOUGH`, `FAIR_IN_BENDS`).

| What | Where | Running into it |
|---|---|---|
| Rocks come down on one side, and lie there for 75 s | Canyons, mountains, asteroids, wreck fields, forests of giants, volcanoes | 150 energy and 30% of your speed |
| A crane's load hangs too low and swings over the road | Cities, mines, refineries, storm rigs | 150 energy and 30% |
| A tunnel door sticks halfway | Cities, stations, mines, reefs | 180 energy and 35% |
| Lumps thrown by a volcano, a geyser or a gas vent, for 9 s | Volcano, ice moon, swamp, acid world, reef | 100 energy and 15% |
| Lightning, only in a storm | Any map with one | 100 energy and 15% |
| Loose cargo drifts across | Space station | 135 energy and 25% |
| A wreck lies where somebody blew up, for 45 s, four at most | Everywhere | 120 energy and 25% |
| A gust pushes sideways at up to 11 m/s for 3.4 s. It lets go near the wall, and wind socks show where it blows | Dunes, sea, clouds, mountains, storm rigs | |
| A piece of the road cracks for 3 s, then drops out for good. Rare, and never twice in a race | Ice, clouds, ruins, crystal, acid world, station, storm rigs | You fall, unless you go round it |

Energy is for a ship with plain armor. Rocks, lumps and wrecks break when somebody hits them. These are first numbers.

**Tracks from the editor** only have the hazards that were placed on them, and none without any (`scripts/placed_hazards.gd`). Each one happens once in every race, at a moment that is drawn anew. With **Once in every race** off it comes in about half of the races (`CHANCE` 0.5). Only one breaking road goes in each race, however many are placed. Rocks, vents and cranes may stand up to 60 m (as drawn) further along, or on the other side, if there is no room where they were put. A hazard stays with its piece of road when the lap is changed. Best times and ghosts don't start over when only hazards change.

### Drafting

A ship drags air along behind it. Sit in that and there is less air to push through, so you gain speed for nothing and can swing out past it. It works the same for you, the racers and other players. The numbers are the `tow` ones under [Ship](#ship).

- The ship ahead has to be moving: it starts to count at 2,160 km/h and counts fully from 3,890 km/h (`WAKE_FROM`, `WAKE_FULL` in `scripts/racers.gd`).
- Several ships ahead don't add up. The best one counts.
- What it is worth, with both ships flat out on a flat straight and you 40 m behind:

| Speed of both | After 5 s | After 8 s | You reach the ship ahead |
|---|---|---|---|
| 4,370 km/h | 60 km/h faster | 110 km/h faster | after 12.5 s, 210 km/h faster |
| 5,460 km/h | 90 km/h faster | 180 km/h faster | after 10.4 s, 250 km/h faster |

**What you see:** ships ahead trail thin streaks of air, along the way they really came. They are faint until you get something from them, then they light up, and the speed lines at the edge of the screen get stronger. Your own ship and those behind you show none. The Speed lines setting only changes the ones at the edge.

**The racers** move in behind a ship on a straight if it is no more than 10 m off their line, the good ones more exactly than the rest, and pull out to pass once they are close.

### How each one drives

It is all in `data/drivers.json`: who they are, their tags, and `habits`, which are numbers of their own. Change a tag and the driving follows. A driver starts from the plain numbers, then every driving tag shifts them:

| Number | Plain | What it does |
|---|---|---|
| `skill` | 0.6 | How close to the best line it drives, how late it brakes and how soon it catches a slide |
| `steady` | 0.6 | Fewer mistakes in corners and better landings |
| `nerve` | 0.5 | Later braking, boosting in tighter places, and less care when close to dying |
| `luck` | 0.03 | How much its skill changes from race to race. Only half of it counts (`LUCK` in `scripts/pilot.gd`) |
| `push` | 0.12 | How often it goes after somebody beside it |
| `grudge` | 0 | Seconds it wants revenge after being hit |
| `block` | 0 | How much it moves over in front of whoever is behind |
| `tail` | 0 | How likely it is to sit behind somebody and wait for a chance |
| `room` | 2 | Metres it leaves beside others |
| `boost_from` | 2 | The lap it starts boosting in |
| `keep` | 0.4 | Share of its energy it won't spend on boosting |
| `start`, `finish` | 0 | Extra effort in the first and the last lap |
| `flair` | 0 | How easily it drifts: from 95% of the steering at 0, from 70% at 1 |
| `late` | 0 | Seconds it turns into corners later than the quickest line does (less than 0 is earlier) |
| `wide` | 0 | How much more of the road it uses than usual (less than 0 is less) |

| Driving tag | What it shifts |
|---|---|
| all-rounder | Nothing: it is the plain driver |
| fair | `push` -0.12, `room` +1.5 |
| ruthless | `push` +0.55, `room` -0.8, `late` +0.04 |
| vengeful | `grudge` +12, `push` +0.1, `late` +0.03 |
| blocker | `block` +0.8, `wide` -0.25 |
| sneaky | `tail` +0.8, `room` -0.8, `late` -0.05, `wide` -0.08 |
| showoff | `flair` +0.6, `keep` -0.1, `late` +0.05, `wide` +0.12 |
| reckless | `nerve` +0.4, `steady` -0.3, `keep` -0.1, `late` +0.12, `wide` +0.1 |
| daredevil | `nerve` +0.35, `steady` -0.05, `late` +0.08, `wide` +0.12 |
| careful | `nerve` -0.3, `steady` +0.2, `room` +2, `keep` +0.2, `late` -0.1, `wide` -0.2 |
| patient | `boost_from` +1, `start` -0.06, `finish` +0.12, `late` +0.05, `wide` +0.05 |
| fast starter | `start` +0.18, `finish` -0.1, `late` -0.04 |
| booster | `keep` -0.28, `wide` +0.08 |
| precise | `steady` +0.25, `nerve` +0.1 |
| consistent | `steady` +0.35 |
| gambler | `luck` +0.12, `steady` -0.15, `keep` -0.15, `late` +0.06 |
| nimble | `nerve` +0.15, `steady` +0.05, `late` +0.06, `wide` -0.12 |

The other habits belong to one or two racers each, such as `hates_passing` (Solomon), `daydream` (Eos), `studies` (Athena) or `respect` (Tyr). `scripts/pilot.gd` has them all.

**Good and bad tracks.** A track suits some racers and not others, by up to 0.12 skill either way (`TASTE`). Most of it comes from their tags (`TASTES`): the nimble like bends, boosters like straights, daredevils like jumps, and the careful don't like open edges. What a track has of each is measured against the game's other tracks (`Racers.asks_of`). A part is their own, and always the same for the same racer on the same track.

**Good and bad days**, in cups only: in each race three racers are 0.08 better and three are 0.08 worse (`DAYS`, `DAY` in `scripts/career.gd`). Nothing tells you before or during the race. Now and then the booth brings it up afterwards.

**Human eyes.** Each racer judges a corner once, on the way there, and gets the speed wrong by 1% (the best) to 3% (the worst), at most 5% too slow or 2.5% too fast (`JUDGES`). It takes them 0.04 to 0.14 s to catch a slide (`REACTS`). In thick weather both get worse, and they see strips and hazards later, down to 60% of the distance (`HAZE`, `LEAST_SIGHT`).

**Mistakes come under pressure.** There are about as many as before, but a racer with nobody behind makes only 40% of them (`ALONE`). With somebody within 90 m behind for more than 2 s it starts to tell, and fully 4 s later. Who cracks depends on `nerve` and `steady`. The timid also move over now and then and let you by. Nemesis never cracks (`cold`).

**One who overdoes it.** In one race out of four, one of the first three pushes far too hard somewhere in lap 2 or 3, for 35 seconds (`OVERDOES` in `scripts/racers.gd` and `scripts/pilot.gd`). All energy goes into the boost, every strip is left out, and corners are taken 15% too fast. Once the energy is nearly gone they try to make up for it in the corners: 35% too fast, and too late into each. What becomes of it is up to the corners: three out of four touch a wall, and about one in three blows up, as the second touch with no energy left does it. The rest lose places or get away with it. It is never Nemesis.

**Feuds.** Four pairs can't stand each other and go for each other whenever they meet: Tyr and Athena, Solomon and Grani, Jericho and Lilith, Poseidon and Dagon (`rivals` in both of their entries). Ram anybody hard twice in a race and you have a feud with them until the race is over, also if you wreck in between.

**Who you are to them.** In the career nobody bothers with an unknown driver: they go for you and block you a quarter as often. That grows with your fame, up to half again as often once everybody knows you (`CARES` in `scripts/racers.gd`).

**Who rams:** only those with a `push` of 0.3 or more run into others for no reason (`RAMS`): Tyr, Poseidon, Grendel, Wayland and Medusa. The rest need one: a rival, somebody who hit them, or a ship they can finish off, and they leave each other 1 m more room (`KEEPS_OFF`). On the first lap the rammers do it 60% less (`FIRST_LAP`), and the rest leave another 1 m (`FIRST_ROOM`).

**Corners without a wall** are taken at 82% of the speed they would allow (`OPEN_CARE` in `scripts/race_line.gd`), and 3% slower for each ship close by, 12% at most (`CROWDED` in `scripts/pilot.gd`). Nobody follows another over an edge to ram them.

## Garage

**Garage** on the main menu, and in the multiplayer lobby. What you make here is for Arcade and Multiplayer. It is a bay in the big hall, with no pages: everything is done on the thing itself (`scripts/garage.gd` and the `garage_...` scripts next to it).

**Picking a ship:** the ship on the stand is the one you race. Left and right, or the mouse wheel, bring the next one: the 44 ready-made ones, the ones you made, and an empty stand for a new one. It opens on the ship you flew last. Its driver, name and stats stand next to it. Nobody has to build a ship.

**Changing a ship you made:** go to it and press the first button, or go up to the parts wall. Left and right go along the ship, from its engines to its nose, then its paint, pilot, name and **Save**. Up and down go through what fits there. A part hangs from the crane over its place, in two yellow straps on the hook, with the stats before and after, until you put it on. A body lifts the whole ship with it (`scripts/garage_crane.gd` and `garage_ship.gd`; the straps go round any part by themselves). The parts hang on the wall too, and can be clicked there. Leaving with changes asks whether to save them. A ready-made ship only has its colors to change. The page for **Save** has **Delete** too (triangle, Y or the Delete key), once the ship has been saved. It asks first.

**Paint:** down from the ship is a shelf with cans for the main, the accent and the cockpit color and bottles for the flame. A click on one is all it takes. Where colors are pictures, in the lobby and the career, a click puts them on too.

**The pilot** of a ship you made is one of the 40 in `PILOTS` at the top of `scripts/portraits.gd`. All hide their faces, and others see yours online. The second button (Square on a controller, Tab on a keyboard) changes between **M** and **F**. Those in `WOMEN` are under F, those in `ANYBODY`, such as the robots, are under both, and all others are under M.

**In the multiplayer lobby** the Garage button takes you to your own pad in the hall, with the lobby going on around you. It works the same there, only without the wall and the shelf (`scripts/garage_lobby.gd`).

**Your racing number** is painted on the floor, below the paint. It goes from 00 to 99 and starts at 33 (`NUMBER` in `scripts/ship_build.gd`). It is the same in every ship of yours and in the career, where you pick it with your ship's name. The 44 racers have 1 to 44, in the order of the garage. Take one of theirs and that racer gets the next one up, and so does everybody after them: with 33, the racer who had 33 becomes 34 and the last one becomes 45. With 00, or anything from 45 up, nobody moves. There is room for 31 of the 44 beside you, so 13 sit out, others in every race, and it changes nobody's number. Numbers show in the results, the standings and the lobby. Online, everybody has the number they picked, and of two players with the same one the second gets the next free one for that race.

**Turning the ship:** drag it with the mouse or push the right stick. Left alone for 4 seconds, it picks its slow spin up again over the next 5. **Spin** (C, or R3 on a controller) stops the spin for good, or starts it again.

**Ships and parts change how it drives.** There are six stats, shown as bars under the ship's name. A ship's points always add up to 0: what it is better at, it pays for somewhere else. The plain ship has 0 in everything, and all numbers under Ship above are its. The 32 ready-made ships stay between -5 and 5 in every stat. A ship you build can go past that, as far as its parts add up to (about 9 either way), and every point past 5 counts the same as the ones before it. Each part says what it does while you look at it.

**Past +5 and -5 online:** a lobby only takes such ships as they are when its host sets **Ships past +5 and -5** to Allowed. It starts on Not allowed. Then every point past the limit moves to the ship's weakest stat (and the other way round for points below -5), so the sum stays 0 and the ship is never worse off for it (`ShipTune.in_bounds`, `Net.keeps_in_bounds`). In Arcade and Time Trial it is the same as in a lobby that doesn't allow it, and the garage on the main menu shows a ship's points like that, with bars that end at 5. In the career a ship drives as built.

**The [?] marks:** each stat and Weight has a [?] in front of it. With the mouse on it, or the highlight (Square on a controller or Tab jumps to the stats and back), a box under the stats says in a few words what the stat does and what this ship gets from it.

**Advanced** under the stats (E, or Triangle on a controller) opens the advanced page, and the garage remembers it. The ship moves over to the left, the driver's picture goes, and every stat lists what it comes to in driving: top speed, 4,000 to 5,500 km/h, 0 to 4,000 km/h, push off the line, boost push, how long a full bar lasts and where it takes you from 4,000 km/h, turning, turning in a drift, time to full turn, how many g it holds before it slides, sideways speed, time to full strafe, speed lost strafing, the energy bar, a wall hit at 300 km/h and the speed it costs, the most a wall and a bump can cost, how far it is shoved and shoves others, and scraping. The last column is how far the figure is from the plain ship's, green where that is better. Each line says what it means next to it with the mouse or the highlight on it. While you change a part, each line shows the figure before and after: before is the ship as it was when you got to that part's row. A ship you built also lists its parts with what each gives. The figures are worked out with the ship's own sums on a flat straight (`scripts/ship_facts.gd`).

A point below 0 costs less than one above gives, so a ship with a weakness can still win with what it is good at (`POINT` and `LESS` in `scripts/ship_tune.gd`).

| Stat | One point above 0 | One point below 0, the other way round |
|---|---|---|
| Top speed | 1% on the top speeds | the same with 0.5% |
| Acceleration | 9% on the thrust and the push from banked turns, and the strong start lasts 1.8% longer | the same with 5%, 1% |
| Boost | 11% on the thrust from the boost, which holds up to a 3.5% higher speed, and it uses 7% less energy | the same with 5%, 1.5%, 2% |
| Handling | 3.3% faster turning and drifting, 6% more hold on the road, and full turning 6% sooner | the same with 1.6%, 3%, 5% |
| Strafe | 10% faster strafing, full strafing 10% sooner, and 15% less drag from it | the same with 6%, 6%, 8% |
| Armor | 11% less speed lost at walls and 14% less in hits with ships, and what the next table says | the same with 5%, 5% |

**What armor does to health and hits** (`ARMOR` in `scripts/ship_tune.gd`):

| Armor | -5 | -4 | -3 | -2 | -1 | 0 | +1 | +2 | +3 | +4 | +5 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Energy bar | 800 | 840 | 880 | 920 | 960 | 1,000 | 1,080 | 1,170 | 1,280 | 1,420 | 1,600 |
| Share of the damage from walls, scraping and bumps it takes | 1 | 1 | 1 | 1 | 1 | 1 | 0.95 | 0.88 | 0.78 | 0.62 | 0.4 |
| How far other ships shove it | 1.2 | 1.16 | 1.12 | 1.08 | 1.04 | 1 | 0.92 | 0.84 | 0.75 | 0.55 | 0.3 |
| How far it shoves other ships | 1 | 1 | 1 | 1 | 1 | 1 | 1.1 | 1.2 | 1.3 | 1.5 | 1.7 |

A ram hurts every ship the same, and nobody deals more damage for having armor. Past +5 each point adds 60 to the bar, below -5 each takes 30 (`PAST`).

**Weight** is the seventh bar. It isn't picked and doesn't count for the sum of 0: it is half of Armor minus Acceleration, rounded (`weight_of`), so a ship you build gets it from its parts. Seven ready-made ships look heavier or lighter than that says and weigh what they look like (`LOOKS_WEIGH`): Dagon, Solomon and Bacchus +2, Samaritan +1, Apollo 02 -1, Medusa -2, Chronos -3. The ready-made ships go from -5 to 5. Each point heavier, on top of the stats above:

| What | One point heavier |
|---|---|
| Acceleration | 2% less thrust and push from banked turns, and the strong start ends 0.4% sooner |
| Top speed | 0.2% more |

A point lighter is the other way round. Weight has no part in hits: how far ships shove each other is up to their armor. Strafing into the side of a ship at 35 m/s costs you 50 energy and it 101, whatever the two are, but Wayland (+5) throws Nemesis (-4) twice as far as the other way round it would be thrown.

**Estimated weight** on the advanced page is about what the ship would weigh for real with its pilot, in kg, or in pounds and US tons where speed is shown in mph. It is only for show. `scripts/ship_weight.gd` works it out from the size of the hull, the wings and the engines as they are on the ship. The hull is titanium over titanium honeycomb with carbon fiber inside, the wings are carbon fiber with titanium edges, and the engines are small jets with ceramic in their hottest parts. Each point of Weight makes everything but the pilot 7% heavier, on the hull a quarter of a millimeter more titanium. The 32 ships go from 730 kg (Iris) to 2,260 kg (Atlas).

Over a 3-lap race 5 points of top speed, acceleration, boost or handling are worth about 6 to 9 seconds each, and 5 below 0 cost about 2 to 6. Strafe and armor help you stay alive more than they save time. Even the slowest ship gets fast enough for the jumps on the built-in tracks. The numbers are in `scripts/ship_tune.gd`. The guide ships in the track editor all drive like the plain ship.

**The 44 ships.** The last 12 can be flown, but no racer comes to the start in them yet:

| Ship | Top speed | Acceleration | Boost | Handling | Strafe | Armor | Weight |
|---|---|---|---|---|---|---|---|
| Apollo 01 | +2 | 0 | 0 | 0 | -1 | -1 | -1 |
| Apollo 02 | +3 | +3 | +2 | -4 | -3 | -1 | -2 |
| Samaritan | -2 | -1 | -4 | +2 | +3 | +2 | +2 |
| Wayland | -2 | -4 | +2 | +3 | -4 | +5 | +5 |
| Hermes | +2 | +1 | -3 | -1 | +4 | -3 | -2 |
| Mammon | +3 | -5 | +5 | -2 | -1 | 0 | +3 |
| Iris | 0 | +3 | -4 | +4 | +2 | -5 | -4 |
| Solomon | +4 | -3 | -3 | -2 | +1 | +3 | +3 |
| Raiju | +4 | -1 | +3 | -3 | -5 | +2 | +2 |
| Shambhala | -3 | +1 | -2 | +3 | +5 | -4 | -3 |
| Tyr | -3 | -3 | +1 | +4 | -2 | +3 | +3 |
| Valkyrie | +3 | -1 | +1 | 0 | +2 | -5 | -2 |
| Athena | -3 | -2 | +3 | -3 | +2 | +3 | +3 |
| Atlas | +1 | -2 | +5 | -5 | -3 | +4 | +3 |
| Skadi | +2 | -3 | -4 | +4 | +2 | -1 | +1 |
| Chronos | +3 | +5 | -2 | +1 | -5 | -2 | -4 |
| Sif | -4 | +1 | +3 | +2 | -4 | +2 | +1 |
| Bacchus | +2 | -4 | +4 | +3 | -1 | -4 | 0 |
| Eos | +2 | +4 | -3 | +2 | 0 | -5 | -5 |
| Abaddon | +2 | -4 | +2 | 0 | -3 | +3 | +4 |
| Hecate | -2 | 0 | +1 | +3 | +3 | -5 | -3 |
| Jericho | +3 | 0 | +3 | -4 | +2 | -4 | -2 |
| Icarus | +3 | -1 | +3 | +3 | -3 | -5 | -2 |
| Medusa | +3 | +1 | +5 | -1 | -4 | -4 | -3 |
| Nemesis | +5 | -2 | -1 | +3 | -1 | -4 | -1 |
| Grani | -1 | +5 | -3 | +4 | -1 | -4 | -5 |
| Orion | +3 | +3 | -1 | +5 | -5 | -5 | -4 |
| Grendel | -4 | -2 | +3 | +1 | -1 | +3 | +3 |
| Pegasus | -3 | +1 | +3 | +3 | 0 | -4 | -3 |
| Poseidon | +4 | -5 | +2 | -4 | +1 | +2 | +4 |
| Lilith | +2 | -5 | +1 | +3 | +3 | -4 | +1 |
| Dagon | +5 | -3 | -2 | +1 | -5 | +4 | +4 |
| Asterion | +1 | +3 | 0 | -4 | -5 | +5 | +1 |
| Azathoth | -5 | -4 | +2 | +2 | +1 | +4 | +4 |
| Bayard | 0 | +3 | -3 | +4 | -3 | -1 | -2 |
| Fenrir | +1 | +5 | -3 | -2 | -4 | +3 | -1 |
| Gungnir | +5 | -1 | +3 | +1 | -5 | -3 | -1 |
| Kanthaka | +3 | +1 | +1 | +2 | -4 | -3 | -2 |
| Mjolnir | +3 | -5 | +5 | -4 | -3 | +4 | +5 |
| Roc | +2 | -3 | +5 | -1 | +1 | -4 | -1 |
| Seraph | +4 | +3 | +3 | -4 | -1 | -5 | -4 |
| Shoggoth | +3 | -4 | +1 | -5 | 0 | +5 | +5 |
| Sleipnir | +5 | +1 | -3 | +2 | -1 | -4 | -3 |
| Yaksha | -2 | -5 | -1 | +2 | +1 | +5 | +5 |

**The parts:**

| Slot | Part | What it does |
|---|---|---|
| Body | Slim | +1 Top speed, -1 Armor |
| Body | Barrel | +1 Boost, -1 Handling |
| Body | Wide deck | +1 Strafe, -1 Top speed |
| Body | Wasp waist | +1 Handling, -1 Armor |
| Body | Hunchback | +1 Armor, -1 Strafe |
| Body | Side pods | +2 Armor, -1 Acceleration, -1 Top speed |
| Body | Twin hull | +1 Strafe, +1 Armor, -1 Boost, -1 Handling |
| Body | Stripped frame | +2 Acceleration, -2 Armor |
| Nose | Dart | +1 Top speed, -1 Strafe |
| Nose | Needle | +2 Top speed, -1 Handling, -1 Armor |
| Nose | Hammerhead | +1 Handling, -1 Top speed |
| Nose | Shovel | +1 Armor, -1 Top speed |
| Nose | Fork | +1 Strafe, -1 Armor |
| Nose | Open intake | +1 Boost, -1 Armor |
| Nose | Beak | +1 Handling, -1 Boost |
| Nose | Bullet | +1 Armor, -1 Handling |
| Cockpit | Bubble | +1 Handling, -1 Armor |
| Cockpit | Visor | +1 Top speed, -1 Acceleration |
| Cockpit | Greenhouse | +1 Handling, -1 Top speed |
| Cockpit | Dome | +1 Strafe, -1 Boost |
| Cockpit | Tandem | +1 Boost, -1 Acceleration |
| Cockpit | Twin bubbles | +1 Strafe, -1 Top speed |
| Cockpit | Armored | +2 Armor, -1 Acceleration, -1 Handling |
| Cockpit | Wedge | +1 Acceleration, -1 Strafe |
| Engine | Barrel | +1 Acceleration, -1 Boost |
| Engine | Spike | +2 Top speed, -2 Acceleration |
| Engine | Rocket cluster | +2 Boost, -2 Handling |
| Engine | Ring | +1 Top speed, +1 Boost, -1 Acceleration, -1 Armor |
| Engine | Rotor | +2 Acceleration, -2 Top speed |
| Engine | Radial | +1 Armor, +1 Acceleration, -1 Boost, -1 Top speed |
| Engine | Slab | +2 Strafe, -1 Acceleration, -1 Boost |
| Engine | Glowing core | +2 Boost, -2 Armor |
| Engine | Big fan | +1 Acceleration, +1 Handling, -2 Top speed |
| Engine | Ram scoop | +1 Top speed, -1 Acceleration |
| Engine | Claws | +2 Acceleration, -1 Strafe, -1 Armor |
| Engine | Coil stack | +2 Boost, -1 Top speed, -1 Acceleration |
| Engine | Hot rod | +2 Acceleration, -2 Handling |
| Engine | Disc | +2 Handling, -1 Top speed, -1 Boost |
| Mount | Side by side | +1 Armor, -1 Handling |
| Mount | Straight arms | +1 Handling, -1 Armor |
| Mount | Swept arms | +1 Top speed, -1 Handling |
| Mount | Wingtips | +2 Strafe, -2 Armor |
| Mount | On its back | +1 Acceleration, -1 Strafe |
| Mount | Stacked | +2 Acceleration, -1 Top speed, -1 Handling |
| Mount | Out front | +2 Handling, -1 Armor, -1 Boost |
| Mount | One big one | +2 Boost, -2 Strafe |
| Wings | Drooping | +1 Handling, -1 Acceleration |
| Wings | Upturned | +1 Strafe, -1 Handling |
| Wings | Swept back | +1 Top speed, -1 Strafe |
| Wings | Swept forward | +1 Handling, +1 Strafe, -1 Top speed, -1 Armor |
| Wings | Double | +2 Handling, -2 Top speed |
| Wings | Box | +1 Armor, -1 Top speed |
| Wings | Stub fins | +1 Top speed, +1 Acceleration, -2 Handling |
| Wings | Tall tails | +1 Strafe, +1 Boost, -1 Acceleration, -1 Armor |

**Parts of the ready-made ships.** Every ship gives its body, nose, cockpit, engine and wings, and they fit on everything else. They are called after their shape, not after the ship:

| Slot | Part | From | What it does |
|---|---|---|---|
| Body | Flank fans | Shambhala | +2 Strafe, +1 Acceleration, -1 Boost, -2 Armor |
| Body | Louvers | Apollo 01 | +1 Top speed, -1 Strafe |
| Body | Black scoops | Apollo 02 | +2 Top speed, -2 Strafe |
| Body | Muscle car | Tyr | +2 Handling, -2 Acceleration |
| Body | Catamaran | Valkyrie | +2 Top speed, -2 Armor |
| Body | Heartbeat deck | Samaritan | +1 Strafe, +1 Armor, -2 Boost |
| Body | Shield | Athena | +2 Boost, -1 Top speed, -1 Acceleration |
| Body | Cargo deck | Atlas | +2 Boost, +1 Armor, -1 Strafe, -2 Handling |
| Body | Stingray | Skadi | +2 Handling, -2 Boost |
| Body | Exhausts | Chronos | +2 Acceleration, +1 Handling, -1 Armor, -2 Strafe |
| Body | Keg | Sif | +2 Boost, -2 Strafe |
| Body | Side drum | Bacchus | +2 Boost, +1 Top speed, -1 Strafe, -2 Acceleration |
| Body | Spindle | Eos | +2 Acceleration, -2 Armor |
| Body | Spiked armor | Abaddon | +2 Armor, -2 Acceleration |
| Body | Torpedo bay | Hecate | +1 Strafe, +1 Boost, -2 Armor |
| Body | Halo | Jericho | +1 Top speed, +1 Strafe, -2 Handling |
| Body | Iron hearth | Wayland | +2 Armor, +1 Boost, -1 Top speed, -2 Acceleration |
| Body | Twin wedges | Hermes | +2 Strafe, -2 Boost |
| Body | Shuttle | Mammon | +2 Boost, -2 Acceleration |
| Body | Plumage | Icarus | +2 Boost, +1 Handling, -1 Strafe, -2 Armor |
| Body | Rainbow back | Iris | +2 Handling, +1 Strafe, -1 Boost, -2 Armor |
| Body | Tube bundle | Medusa | +2 Boost, +1 Top speed, -1 Handling, -2 Strafe |
| Body | Stealth hull | Nemesis | +2 Top speed, -2 Armor |
| Body | Vented deck | Grani | +2 Acceleration, +1 Handling, -1 Top speed, -2 Boost |
| Body | Racing tub | Orion | +2 Top speed, +1 Handling, -1 Armor, -2 Strafe |
| Body | Engine block | Grendel | +2 Armor, -1 Top speed, -1 Strafe |
| Body | Tail boom | Pegasus | +2 Boost, -2 Armor |
| Body | Trident deck | Poseidon | +2 Boost, +1 Armor, -1 Handling, -2 Acceleration |
| Body | Crescent | Lilith | +2 Strafe, +1 Boost, -1 Armor, -2 Acceleration |
| Body | Gills | Dagon | +2 Top speed, +1 Armor, -1 Boost, -2 Strafe |
| Body | Pillar hall | Solomon | +2 Top speed, -2 Acceleration |
| Body | Twin beams | Raiju | +2 Top speed, +1 Armor, -1 Acceleration, -2 Strafe |
| Body | Wolf pelt | Fenrir | +2 Armor, +1 Acceleration, -1 Strafe, -2 Handling |
| Body | Clawed stern | Roc | +2 Boost, +1 Top speed, -1 Armor, -2 Acceleration |
| Body | Strongbox | Yaksha | +2 Armor, +1 Boost, -1 Acceleration, -2 Top speed |
| Body | Fire spine | Seraph | +2 Boost, +1 Top speed, -1 Handling, -2 Armor |
| Body | Many eyes | Azathoth | +2 Armor, +1 Boost, -1 Strafe, -2 Acceleration |
| Body | Fletched tail | Sleipnir | +2 Top speed, +1 Handling, -1 Acceleration, -2 Boost |
| Body | Bull hump | Asterion | +2 Top speed, +1 Acceleration, -1 Handling, -2 Strafe |
| Body | Saddle back | Bayard | +2 Armor, +1 Handling, -1 Strafe, -2 Boost |
| Body | Bubble back | Shoggoth | +1 Top speed, +1 Boost, +1 Armor, -1 Strafe, -2 Handling |
| Body | Saddle scoops | Kanthaka | +2 Boost, +1 Acceleration, -1 Armor, -2 Strafe |
| Body | Leather grip | Mjolnir | +2 Boost, +1 Top speed, -1 Acceleration, -2 Strafe |
| Body | Spear shaft | Gungnir | +2 Top speed, +1 Boost, -1 Handling, -2 Strafe |
| Nose | Bow fan | Shambhala | +1 Strafe, +1 Handling, -2 Armor |
| Nose | Nose wing | Apollo 01 | Nothing |
| Nose | Show hood | Apollo 02 | +1 Top speed, +1 Boost, -2 Handling |
| Nose | Ram | Tyr | +2 Armor, -2 Top speed |
| Nose | Twin prows | Valkyrie | +1 Strafe, -1 Armor |
| Nose | Padded arms | Samaritan | +2 Handling, -2 Boost |
| Nose | Shield cap | Athena | +1 Boost, +1 Strafe, -2 Top speed |
| Nose | Truck face | Atlas | +1 Boost, +1 Armor, -1 Handling, -1 Acceleration |
| Nose | Manta horns | Skadi | +2 Handling, -2 Boost |
| Nose | Hot rod | Chronos | +2 Acceleration, -2 Strafe |
| Nose | Spiked dome | Sif | +1 Boost, +1 Armor, -2 Top speed |
| Nose | Crooked fin | Bacchus | +2 Handling, -2 Acceleration |
| Nose | Stiletto | Eos | +2 Acceleration, -2 Armor |
| Nose | Spikes | Abaddon | +2 Top speed, -2 Acceleration |
| Nose | Duckbill | Hecate | +2 Handling, -2 Armor |
| Nose | Ringed spike | Jericho | +2 Top speed, -2 Handling |
| Nose | Anvil | Wayland | +2 Armor, -2 Strafe |
| Nose | Long prongs | Hermes | +2 Strafe, -1 Boost, -1 Armor |
| Nose | Window nose | Mammon | +2 Boost, -2 Acceleration |
| Nose | Quill | Icarus | +2 Top speed, -2 Armor |
| Nose | Petal snout | Iris | +2 Acceleration, -2 Armor |
| Nose | Rocket stairs | Medusa | +2 Boost, -2 Armor |
| Nose | Arrowhead | Nemesis | +2 Top speed, -2 Armor |
| Nose | Canard nose | Grani | +2 Acceleration, -2 Armor |
| Nose | Front wing | Orion | +2 Handling, +1 Acceleration, -1 Boost, -2 Strafe |
| Nose | Radial drill | Grendel | +2 Boost, -2 Top speed |
| Nose | Blunt lance | Pegasus | +1 Boost, +1 Handling, -2 Top speed |
| Nose | Spearhead | Poseidon | +2 Top speed, -2 Acceleration |
| Nose | Moon horns | Lilith | +2 Handling, -1 Acceleration, -1 Armor |
| Nose | Shark jaw | Dagon | +2 Top speed, -1 Acceleration, -1 Boost |
| Nose | King's stairs | Solomon | +2 Top speed, -1 Acceleration, -1 Handling |
| Nose | Railgun | Raiju | +2 Top speed, -2 Strafe |
| Nose | Wolf jaw | Fenrir | +2 Acceleration, -2 Handling |
| Nose | Hooked beak | Roc | +2 Top speed, +1 Armor, -1 Strafe, -2 Handling |
| Nose | Vault prow | Yaksha | +2 Armor, -2 Boost |
| Nose | Flame canards | Seraph | +2 Top speed, +1 Acceleration, -1 Strafe, -2 Armor |
| Nose | Lamprey mouth | Azathoth | +1 Acceleration, +1 Boost, -2 Top speed |
| Nose | Barbed needle | Sleipnir | +1 Top speed, +1 Handling, -2 Armor |
| Nose | Bull horns | Asterion | +2 Acceleration, +1 Armor, -1 Strafe, -2 Handling |
| Nose | Horse head | Bayard | +2 Handling, +1 Acceleration, -1 Strafe, -2 Top speed |
| Nose | Bubble face | Shoggoth | +2 Armor, -2 Acceleration |
| Nose | Boomerang | Kanthaka | +2 Boost, +1 Handling, -1 Acceleration, -2 Armor |
| Nose | War hammer | Mjolnir | +2 Boost, +1 Armor, -1 Handling, -2 Acceleration |
| Nose | Leaf blade | Gungnir | +2 Boost, +1 Top speed, -1 Strafe, -2 Armor |
| Cockpit | Fan canopy | Shambhala | +2 Handling, -1 Top speed, -1 Boost |
| Cockpit | Black hood | Apollo 01 | Nothing |
| Cockpit | Sun visor | Apollo 02 | +2 Acceleration, -2 Handling |
| Cockpit | Truck cab | Tyr | +1 Armor, +1 Boost, -1 Top speed, -1 Strafe |
| Cockpit | Slung pod | Valkyrie | +1 Boost, -1 Armor |
| Cockpit | Light bar | Samaritan | +1 Armor, -1 Top speed |
| Cockpit | Crest canopy | Athena | +2 Armor, -2 Handling |
| Cockpit | Windscreen | Atlas | +1 Armor, +1 Top speed, -2 Strafe |
| Cockpit | Low canopy | Skadi | +2 Top speed, -2 Acceleration |
| Cockpit | Chopped top | Chronos | +1 Acceleration, +1 Top speed, -1 Strafe, -1 Armor |
| Cockpit | Hooped glass | Sif | +2 Handling, -2 Strafe |
| Cockpit | Sidecar | Bacchus | +2 Boost, -2 Armor |
| Cockpit | Halo canopy | Eos | +2 Top speed, -1 Armor, -1 Boost |
| Cockpit | Bunker | Abaddon | +1 Boost, -1 Strafe |
| Cockpit | Eight panes | Hecate | +1 Handling, -1 Top speed |
| Cockpit | Sun canopy | Jericho | +2 Boost, -2 Armor |
| Cockpit | Smith's cab | Wayland | +2 Handling, -1 Strafe, -1 Top speed |
| Cockpit | Keyhole | Hermes | +1 Acceleration, -1 Handling |
| Cockpit | Flight deck | Mammon | +1 Boost, +1 Top speed, -1 Acceleration, -1 Strafe |
| Cockpit | Winged canopy | Icarus | +1 Top speed, +1 Handling, -1 Armor, -1 Acceleration |
| Cockpit | Dewdrop | Iris | +2 Handling, -1 Armor, -1 Boost |
| Cockpit | Strapped in | Medusa | +1 Boost, +1 Acceleration, -2 Armor |
| Cockpit | Stealth cabin | Nemesis | +1 Top speed, +1 Handling, -2 Acceleration |
| Cockpit | Finned canopy | Grani | +1 Acceleration, +1 Handling, -2 Armor |
| Cockpit | Airbox | Orion | +1 Top speed, +1 Acceleration, -2 Armor |
| Cockpit | Stub cabin | Grendel | +1 Armor, -1 Top speed |
| Cockpit | Long canopy | Pegasus | +1 Acceleration, -1 Top speed |
| Cockpit | Trident glass | Poseidon | +2 Top speed, -1 Acceleration, -1 Handling |
| Cockpit | Teardrop | Lilith | +2 Top speed, -2 Armor |
| Cockpit | Gill canopy | Dagon | +1 Top speed, +1 Armor, -2 Strafe |
| Cockpit | Throne | Solomon | +2 Armor, -2 Boost |
| Cockpit | Thunder ears | Raiju | +1 Boost, +1 Armor, -1 Strafe, -1 Handling |
| Cockpit | Wolf ears | Fenrir | +2 Handling, +1 Armor, -1 Boost, -2 Strafe |
| Cockpit | Plumed canopy | Roc | +2 Strafe, +1 Boost, -1 Acceleration, -2 Armor |
| Cockpit | Wheel hatch | Yaksha | +2 Armor, +1 Handling, -1 Strafe, -2 Acceleration |
| Cockpit | Flame collar | Seraph | +2 Top speed, +1 Boost, -1 Armor, -2 Handling |
| Cockpit | Tentacle hood | Azathoth | +2 Armor, +1 Strafe, -1 Top speed, -2 Acceleration |
| Cockpit | Arrow cabin | Sleipnir | +2 Top speed, -2 Strafe |
| Cockpit | Horned cab | Asterion | +2 Armor, -2 Strafe |
| Cockpit | Mane canopy | Bayard | +2 Acceleration, -1 Strafe, -1 Armor |
| Cockpit | Blister canopy | Shoggoth | +2 Strafe, +1 Top speed, -1 Handling, -2 Acceleration |
| Cockpit | Draped canopy | Kanthaka | +2 Acceleration, +1 Top speed, -1 Boost, -2 Strafe |
| Cockpit | Wound canopy | Mjolnir | +2 Top speed, +1 Armor, -1 Strafe, -2 Handling |
| Cockpit | Blade canopy | Gungnir | +2 Top speed, +1 Handling, -1 Armor, -2 Boost |
| Engine | Wolf pack | Fenrir | +1 Acceleration, +1 Boost, -1 Handling, -1 Strafe |
| Engine | Talon egg | Roc | +2 Boost, -1 Handling, -1 Strafe |
| Engine | Vault door | Yaksha | +2 Armor, -1 Top speed, -1 Boost |
| Engine | Burning heart | Seraph | +2 Boost, -1 Handling, -1 Armor |
| Engine | Hungry throat | Azathoth | +1 Boost, +1 Armor, -2 Handling |
| Engine | Feathered bolt | Sleipnir | +1 Top speed, +1 Handling, -2 Armor |
| Engine | Bull's lungs | Asterion | +1 Acceleration, +1 Armor, -1 Top speed, -1 Strafe |
| Engine | Mill wheel | Bayard | +1 Acceleration, +1 Strafe, -2 Top speed |
| Engine | Bubble heap | Shoggoth | +2 Armor, -2 Top speed |
| Engine | Saddled spike | Kanthaka | +2 Top speed, -1 Acceleration, -1 Boost |
| Engine | Hammerhead | Mjolnir | +1 Boost, +1 Armor, -1 Handling, -1 Strafe |
| Engine | Spear thrower | Gungnir | +2 Top speed, -1 Acceleration, -1 Strafe |
| Engine | Twin winds | Shambhala | +2 Strafe, -1 Top speed, -1 Armor |
| Engine | Quad pipes | Apollo 01 | +1 Top speed, +1 Handling, -1 Acceleration, -1 Boost |
| Engine | Sunburst | Apollo 02 | +1 Top speed, +1 Boost, -1 Handling, -1 Armor |
| Engine | War drum | Tyr | +1 Acceleration, +1 Armor, -2 Handling |
| Engine | Bow and arrow | Valkyrie | +1 Top speed, +1 Strafe, -2 Armor |
| Engine | Air bottles | Samaritan | +1 Strafe, +1 Armor, -1 Top speed, -1 Boost |
| Engine | Shield jet | Athena | +2 Armor, -1 Handling, -1 Strafe |
| Engine | Hauler engines | Atlas | +1 Acceleration, +1 Armor, -2 Top speed |
| Engine | Ice crystal | Skadi | +1 Top speed, +1 Handling, -2 Boost |
| Engine | Clockwork | Chronos | +1 Acceleration, +1 Handling, -1 Top speed, -1 Boost |
| Engine | Big bell | Sif | +2 Boost, -2 Acceleration |
| Engine | Wine jar | Bacchus | +2 Boost, -2 Strafe |
| Engine | Diamond needle | Eos | +2 Top speed, -2 Armor |
| Engine | Furnace | Abaddon | +1 Boost, +1 Armor, -1 Acceleration, -1 Strafe |
| Engine | Three rotors | Hecate | +1 Handling, +1 Strafe, -1 Top speed, -1 Boost |
| Engine | Trumpets | Jericho | +2 Boost, -1 Top speed, -1 Armor |
| Engine | Forge | Wayland | +2 Armor, -2 Acceleration |
| Engine | Winged heel | Hermes | +1 Acceleration, +1 Handling, -2 Armor |
| Engine | Money cage | Mammon | +1 Boost, +1 Armor, -2 Acceleration |
| Engine | Feather coat | Icarus | +2 Handling, -2 Armor |
| Engine | Prism | Iris | +1 Handling, +1 Strafe, -2 Boost |
| Engine | Snake pit | Medusa | +1 Acceleration, +1 Boost, -2 Armor |
| Engine | Saw slot | Nemesis | +1 Top speed, +1 Strafe, -1 Acceleration, -1 Boost |
| Engine | Double jet | Grani | +1 Top speed, +1 Acceleration, -1 Strafe, -1 Armor |
| Engine | Racing slick | Orion | +2 Handling, -1 Strafe, -1 Armor |
| Engine | Drill radial | Grendel | +2 Acceleration, -1 Boost, -1 Handling |
| Engine | Prop star | Pegasus | +1 Acceleration, +1 Handling, -2 Boost |
| Engine | Trident | Poseidon | +1 Top speed, +1 Boost, -1 Handling, -1 Strafe |
| Engine | Crescent jet | Lilith | +2 Strafe, -2 Armor |
| Engine | Shark mouth | Dagon | +1 Top speed, +1 Acceleration, -1 Handling, -1 Armor |
| Engine | Temple | Solomon | +1 Handling, +1 Armor, -1 Top speed, -1 Acceleration |
| Engine | Caught bolt | Raiju | +1 Acceleration, +1 Boost, -1 Top speed, -1 Armor |
| Wings | Lift fans | Shambhala | +2 Strafe, -2 Top speed |
| Wings | Side skirts | Apollo 01 | +1 Top speed, -1 Armor |
| Wings | Sun rays | Apollo 02 | +1 Acceleration, +1 Boost, -1 Strafe, -1 Armor |
| Wings | Big spoiler | Tyr | +2 Handling, -1 Acceleration, -1 Strafe |
| Wings | Outriggers | Valkyrie | +1 Top speed, +1 Strafe, -1 Armor, -1 Acceleration |
| Wings | Side fans | Samaritan | +2 Strafe, -1 Top speed, -1 Acceleration |
| Wings | Shield wings | Athena | +1 Armor, +1 Strafe, -1 Handling, -1 Acceleration |
| Wings | Corner pods | Atlas | +2 Boost, +1 Armor, -1 Acceleration, -2 Handling |
| Wings | Manta wings | Skadi | +2 Strafe, -1 Acceleration, -1 Armor |
| Wings | Drag wing | Chronos | +2 Top speed, -2 Boost |
| Wings | Four stubs | Sif | +1 Armor, +1 Acceleration, -2 Top speed |
| Wings | Odd wings | Bacchus | +1 Handling, +1 Top speed, -2 Armor |
| Wings | Diamond ring | Eos | +2 Handling, -2 Boost |
| Wings | Spiked pods | Abaddon | +1 Armor, +1 Boost, -2 Strafe |
| Wings | Finned pods | Hecate | +2 Strafe, -1 Armor, -1 Top speed |
| Wings | Sun ring | Jericho | +1 Boost, +1 Strafe, -2 Armor |
| Wings | Bolted stubs | Wayland | +1 Armor, +1 Handling, +1 Boost, -1 Strafe, -2 Acceleration |
| Wings | Side prongs | Hermes | +2 Top speed, -2 Armor |
| Wings | Short delta | Mammon | +2 Top speed, -2 Handling |
| Wings | Feather wings | Icarus | +1 Boost, +1 Handling, -2 Strafe |
| Wings | Rainbow wings | Iris | +1 Acceleration, +1 Strafe, -2 Boost |
| Wings | Rocket rack | Medusa | +2 Top speed, -2 Strafe |
| Wings | Sawtooth | Nemesis | +2 Handling, -1 Boost, -1 Strafe |
| Wings | Sickle wings | Grani | +2 Handling, -1 Boost, -1 Strafe |
| Wings | Open wheels | Orion | +2 Handling, +1 Acceleration, -1 Strafe, -2 Armor |
| Wings | Caged pods | Grendel | +1 Boost, +1 Handling, -2 Acceleration |
| Wings | Gull wings | Pegasus | +2 Handling, -2 Armor |
| Wings | Spear booms | Poseidon | +1 Armor, +1 Strafe, -2 Handling |
| Wings | Moon wings | Lilith | +1 Handling, +1 Strafe, -2 Acceleration |
| Wings | Shark fins | Dagon | +2 Armor, +1 Handling, -1 Strafe, -2 Acceleration |
| Wings | Talons | Solomon | +1 Armor, +1 Strafe, -1 Boost, -1 Handling |
| Wings | Haunches | Raiju | +2 Boost, -2 Handling |
| Wings | Wolf tail | Fenrir | +2 Acceleration, +1 Top speed, -1 Strafe, -2 Boost |
| Wings | Eagle wings | Roc | +2 Boost, +1 Handling, -1 Top speed, -2 Armor |
| Wings | Arch tail | Yaksha | +2 Strafe, +1 Handling, -1 Armor, -2 Acceleration |
| Wings | Flame wings | Seraph | +2 Acceleration, -1 Top speed, -1 Handling |
| Wings | Tentacles | Azathoth | +2 Handling, +1 Strafe, -1 Acceleration, -2 Top speed |
| Wings | Eight legs | Sleipnir | +2 Acceleration, +1 Strafe, -1 Boost, -2 Armor |
| Wings | Longhorns | Asterion | +2 Armor, -1 Top speed, -1 Handling |
| Wings | Swallow wings | Bayard | +2 Top speed, +1 Handling, -1 Boost, -2 Armor |
| Wings | Eyeball pods | Shoggoth | +2 Armor, +1 Top speed, -1 Strafe, -2 Handling |
| Wings | W wings | Kanthaka | +2 Top speed, +1 Handling, -1 Acceleration, -2 Boost |
| Wings | Hammer pods | Mjolnir | +2 Armor, +1 Boost, -1 Handling, -2 Acceleration |
| Wings | Blade fins | Gungnir | +2 Boost, +1 Handling, -1 Acceleration, -2 Strafe |
| Wings | Crossed wings | a pack | +1 Top speed, +1 Handling, -1 Boost, -1 Armor |
| Wings | Long pods | a pack | +2 Boost, +1 Armor, -1 Top speed, -2 Strafe |
| Wings | Forked wings | a pack | +2 Strafe, +1 Acceleration, -1 Top speed, -2 Armor |
| Extra | Roll hoop | a pack | +2 Armor, -1 Boost, -1 Strafe |
| Extra | Bow tie | a pack | +2 Handling, -1 Top speed, -1 Acceleration |
| Extra | Paddles | a pack | +1 Handling, +1 Strafe, -2 Boost |
| Extra | Hooked ends | a pack | +2 Handling, +1 Armor, -1 Boost, -2 Top speed |
| Extra | Surfboard | a pack | +2 Acceleration, -2 Armor |

The other parts, by slot:

| Body | Nose | Cockpit | Engine | Engine position | Wings |
|---|---|---|---|---|---|
| Slim | Dart | Bubble | Barrel | Side by side | Drooping |
| Barrel | Needle | Visor | Spike | Straight arms | Upturned |
| Wide deck | Hammerhead | Greenhouse | Rocket cluster | Swept arms | Swept back |
| Wasp waist | Shovel | Dome | Ring | Wingtips (follows the wings you pick) | Swept forward |
| Hunchback | Fork | Tandem | Rotor | On its back | Double |
| Side pods | Open intake | Twin bubbles | Radial | Stacked (four engines) | Box |
| Twin hull | Beak | Armored | Slab | Out front | Stub fins |
| Stripped frame | Bullet | Wedge | Glowing core | One big one | Tall tails |
| | | | Big fan | | |
| | | | Ram scoop | | |
| | | | Claws | | |
| | | | Coil stack | | |
| | | | Hot rod | | |
| | | | Disc | | |

Every part fits every other: 458,752 ships before colors. In a wreck the nose, body, cockpit, engines and wings come off as separate pieces.

**Colors:** every ship, ready-made or your own, has a main color, an accent color and a cockpit color for the glass (24 each) and an engine flame (13). **Standard** is the ship's own paint, and each racer's ship has a set of three no other ship has. They are kept per ship. The lists are at the top of `scripts/ship_paint.gd`. **Revert** gives a ready-made ship its own paint back.

**The camera in the garage** goes along with the part you change, also when you turn the ship. It stands far enough back to show the crane too (`FARTHER` in `scripts/garage_shop.gd`). **Reset camera** (L3 or F) shows the whole ship, and pressed again goes back to the part. **Zoom** (R2 and L2, + and -, or Ctrl with the mouse wheel) goes from 0.7 to 1.45 times that distance (`ZOOM` in `scripts/garage_look.gd`), and never through a wall.

**Saved in** `garage.cfg` in the player's own folder: the ships you made, the colors of every ship, and which one you race. Ships saved before there were noses, bodies, cockpits and colors keep their old look.

**Extra** is what a ship has on top of its wings: a spoiler, a roll hoop or **None**. None is what every ship has until the player picks one, also those saved before there were extras, and it costs nothing. Engines and wings stay where they are with an extra, and its posts get longer until it is clear of them. The list is `EXTRAS` in `scripts/ship_build.gd`, the files are `assets/parts/extra_*.glb`. The first ship, put together in the shed, has none to pick, and they don't hang on the parts walls. In the career an extra is bought new or used, never made better and never a rare find, so that a ship with None can be just as good: 24 points more at most, with or without one.

**Adding a part:** model it in `art/ships/make_parts.py`, run that, then add a line to the lists at the top of `scripts/ship_build.gd`. Those lists also hold where each engine and cockpit sits, how big it is, and the size of its flame and where it starts. Nothing may end in a flat wall across the wind: cockpits run down into the hull behind them by themselves (`RUN_OUT`), and a wall at the front gets a point with a line in `POINTS`.

**Engines and wings make room for each other:** no wing goes through an engine or its fire. The engines move up, down, in or out, and get up to 40% smaller if that isn't enough. On **Wingtips** they sit on the ends of the wings. That is all looks. `scripts/ship_fit.gd` works it out for any mix of parts, new ones too, except how each cockpit sits on each body: how wide, how low and how tilted is a list, `SEATS`. A cockpit without a line there sits as it was made.

**Engine fire:** a flame is 0.5 long when you let go, 4.3 at full throttle and 10.8 in a boost, and shoots up further for a moment whenever you ask for more. The brake makes it smaller. In a turn the outer flames are up to 30% longer. An opening about twice as wide as high, like that of the Slab and the Disc, gives a flat sheet of fire instead of a round flame. The engines glow brighter and whiter along with it, and your own light up the road behind you. That is all looks: `_animate_flames` in `scripts/ship.gd` and `shaders/engine_fire.gdshader`.

**Small burners:** 19 hulls have one or more in the stern (`HULL_FIRES` in `scripts/ship_build.gd`), and so have Chronos, Orion and Lilith (`MORE_FLAMES` in `scripts/fleet.gd`). They burn in the ship's own color, shorter the smaller they are, and push nothing. An engine that sits over one, as with One big one, covers it.

**Adding a ready-made ship:** model it in `art/ships/fleet.py` and run `make_ships.py` into `assets/ships`. That also writes `fleet.json`, with its colors and flames, and the garage lists it by itself. Give it a face in `assets/portraits`, or it gets the masked driver.

**Ship shapes are written down ahead of time.** `tools/bake_shapes.gd` reads every ship model and part once and keeps its triangles next to it as a `.shape.res` file, so the game never has to fetch them back from the graphics card while it starts. `Export AGR.bat` runs it before every build. After changing a model while working on the game, run it yourself (`godot --headless --path . --script tools/bake_shapes.gd`); until then the game warns and reads the model the slow way.

## Career

Campaign in the main menu. Everything about it is at the top of `scripts/career.gd`, and it is saved in `user://career.json` after everything that changes it. To start over, go to the locker under the red RESTART sign, by the way out of the garage.

You start by making your racer at the mirror of your shed, and put your last credits into a first ship. Then you race three small races that teach the driving, and pay your way into six cups: three small, two middle and the top one. Winning the top cup makes you champion, which gets a page of its own, and then the career goes on.

**The shed** (`scripts/career_shed.gd` and the `career_shed_...` scripts) is where a career starts. First you make your racer at the mirror: the portrait, the face under a full helmet, your own name, which nobody else gets to hear, and a racer name of up to 12 letters, which is what the TV, the headlines and the booth call you. None of the racers has that name. Signing it is for good: portrait, face and names can't be changed later, only the number and the ship's name (`scripts/career_shed_sign.gd`). A career from before that is asked for the names once. Then Nemesis wins the last race of the season on an old TV, with Solomon right behind, while a bare frame waits for your parts. Left and right go along the ship, up and down through what fits, and the parts hang on the wall too. The first ship can only be built, as nobody who builds one could pay for a ready-made one. The parts cost nothing there and show no price, so pick any and swap them as often as you like. **Any parts for the rest** fills what is still empty. The ship's name and number are picked there as well. When all parts are on, you fly to the race hall, and your purse is empty: the last of it went into the ship. The three learning races are free and pay 400 credits each, enough for the first cup.

**The broadcast:** a race of a cup, and a duel, begins with an intro of about 13 to 18 seconds, as long as the booth has to say something (`scripts/race_intro.gd`): all of them fly round to the grid at about 1,070 km/h, seen from the audience with the name of the map, then a drone overtakes whoever leads the season (the reigning champion before the first cup, the other one in a duel), and a camera beside the road sees the player come past, by their racer name. Drones, cameras beside the road and chasers film from about 30 to 50 m away (`scripts/race_film.gd`), also for the replays in the hall and the race on the shed's TV. Any button skips the intro, and the countdown and the race's song wait for it. The small races have none. Afterwards up to 3 headlines come first on the hall's big screen (`scripts/career_news.gd`), until the next race. The big screen is only about you once you are famous (30 of 100, `UNKNOWN` in `scripts/announcers.gd`), or after a race you came in first in: your ship, headlines, the booth's talks and your line in the short standings (`shows_you()`). From 65 on, or right after a win, you come first. The whole table, which you walk up to, always has you. It plays the race you just drove. After that, or once the game was closed, it plays your last campaign race from [Replays](#replays), and when you are famous one of your five best. How many billions watch stands in the intro, on the hall's screen and, every other 6 seconds, on the big screen over the road: 1.2 in the Dirt Cup up to 38 in the Galactic Grand Prix (`VIEWERS` in `scripts/garage_feed.gd`).

**The announcers** (`scripts/announcers.gd`, words in `data/tv_booth.json` and `data/tv_lines.json`): two booths of two, one of them for each race. They talk to each other in the three parts of the intro, and on the hall's screen after the race, between the headlines. Before it one may bet on a winner, and afterwards they come back to it. Runs they talk about: 2 wins, 3 podiums, 2 wrecks or 3 races outside the top 20 in a row, or 3 races each better than the one before. Everybody's last 12 places are kept for that. Nothing is said twice until all lines for it were used.

**The champion** is Nemesis when a career begins (`CHAMPION` in `scripts/career.gd`), three years running and booed everywhere. He never says a word. Both booths have talks of their own about him, before a race and after he won or lost one, and so do the headlines. Duke and Sal never bet on him. Whoever wins the Galactic Grand Prix has the title after that, and is called the reigning champion in the intro (`crown` in the career's file).

**Fame**, 0 to 100, is hidden. It changes the words, and how much the racers care about you (see [How each one drives](#how-each-one-drives)). Nemesis starts at 95, Solomon at 88, Grani at 80, the unknown ones between 12 and 48, the player at 0. A win gives 7, a podium 3.5, the first ten 1.5, anything else takes 0.6 and a wreck 1.5, times 0.7 in the Dirt Cup up to 2 in the Galactic Grand Prix, and winning a cup 8 more. The more famous, the less a gain is worth. From 12 the player is no newcomer, from 65 a star. Announcers make the player a favorite of theirs at 10 (Sal), 30 (Duke), 55 (Roxy) and 75 (Finch).

**The race hall** (`scripts/career_hub.gd`) is where you go on from. It has no pages either: every direction turns you to a real thing, and what can be done stands next to it. Clicking the thing does the same.

| Where | What is there |
|---|---|
| Your ship | The next race, and repairs |
| Parts wall and bench | Parts and paint, and the upgrades |
| Cup shelf | The cups, what they cost and pay, and which you have won |
| Calls | What drivers say after a race, and offers for a duel, which turn the button yellow |
| The TV under the roof | The standings, with a click or the button next to your place on the top line |
| Beside your ship | Your other ships, and room for another one |
| The door | Main menu, difficulty, and starting over |

How big your place is follows how far you have come: a corner of the hall in the Dirt Cup, a bay from the next cup on, and the middle of the hall once you have been in the top one (`Career.garage_look`). A transport ship and a flagship of your own are built too, but can't be bought yet.

**Looking around:** at the next race, the right stick or a drag with the mouse swings the camera round your ship, up to 49 degrees high. It stays 0.55 m away from everything that stands there: it comes closer or rises over what is in the way (`GarageBumps`, and `CLOSER` to `AHEAD` in `scripts/garage_look.gd`). In front of anything else they turn the ship.

**Your own portrait** only shows where you pick it. Ships and cloths of yours have your number and name. The racers have their portraits on their banners and on the TV.

| What | Credits |
|---|---|
| Money to begin with | 1,000 (`START_MONEY`) |
| A part whose best stat is +1 | 2,000 (`PART_PRICES`) |
| A part whose best stat is +2 | 3,500 |
| The same as old parts, for the first ship only | 140 and 300 (`FIRST_PRICES`) |
| The ship of one of the 44 racers | 25,000 (`RACER_SHIP_PRICE`): about 15,000 of parts and 10,000 for its GravCore, the heart of every ship |
| The five steps of an upgrade | 400, 700, 1,200, 2,000, 3,200 |
| Repairs | The first quarter of the bar lost in a race is fixed for free (`FREE_REPAIR` 25), so light damage never shows up in the garage. Beyond that they grow with the race, up to 40% of what winning it pays for a whole bar lost to hits, scraping, landings and embers (`REPAIR` 0.4): half a bar costs 13%. Boost is not damage |
| Repairing a wreck | Half of what winning that race pays (`WRECK` 0.5) |
| What the parts are worth | Changes both of those: x 0.7, and 1 more for every 165,000 credits of parts on the ship (`WORTH`). Used parts count half, Tuned, Race and Master parts with what the upgrade cost, a racer's ship as 15,000. Starter parts x 0.77, all Master x 1.35 |
| Used parts | Half the price of a new one, with 1 point less in what the part is worst at (`USED`). One for each slot is on offer, and two of the seven change after every race |
| Making a part of yours better | Tuned 2,250, then Race 4,500 more, then Master 9,000 more (`GRADE_PRICES`) |
| A rare find | The part's price and 3,750 for a Race one, or 9,000 for a Master one (`RARE`) |
| Fastest lap, clean race, beating your rival | 150, 100, 125 |
| Each racer your own hit finishes off | 200 |

Six old +1 parts for the first ship cost 840. The parts of the first ship are free in the shed, and the purse is empty after it: three learning races at 12th, 8th and 4th without a wreck then leave about 750.

| Cup | Entry | Winning a race | Winning the cup | Drawn from |
|---|---|---|---|---|
| Learning races | Free | 400 | | Viridian Speedway, Rush Hour, Scorch |
| Dirt Cup | 500 | 1,000 | 4,000 more | 3 of: The Liner, Meltdown, Dust Devil, Undertow, Backwater |
| Frost Cup | 1,500 | 1,400 | 6,000 more | 3 of: Overgrowth, Joyride, Whiteout, Dead Fleet, Deep Freeze, Avalanche |
| Neon Cup | 3,000 | 1,800 | 8,000 more | 3 of: Night Bloom, Full Circle, Dead Quiet, Prism, Caldera, Redline |
| Tide Cup (middle) | 6,000 | 2,400 | 12,000 more | 4 of: Low Tide, Downpour, High Orbit, Motherlode, Cliffside |
| Titan Cup (middle) | 10,000 | 3,200 | 16,000 more | 4 of: Cloudbreak, Ghost Line, Thunderhead, Breakwater, Icebound |
| Galactic Grand Prix (top) | 20,000 | 4,500 | 40,000 more | 5 of: Open Cut, Caustic, Highbough, Rootbound, Fire and Ice, and always Force Twelve last |

**Every career draws its own maps** for each cup when it begins, and keeps them (`Career._draw_maps`, `maps` in `career.json`). A cup always goes from easy to hard, and all 36 maps are in the campaign. The more a cup is worth, the harder its maps are, by the difficulty in the map files. A career from before 0.28 that is in a cup, or has raced it this season, keeps that cup as it was until the season is over. Fees and prizes are a first try.

**Prize money by place**, in a race that pays the winner 1,000: 2nd 935, 4th 820, 8th 615, 12th 445, 16th 310, 24th 145, last 100. A cup pays its first eight the same way.

**Points:** 30, 25, 21, 18, 16, 14, 12, 10, 8, 7, 6, 5, 4, 3, 2, 1 for the first sixteen. Wrecked or left: none, and the cup goes on. Leaving a learning race costs nothing. A race of a cup can't be started again.

**Moving up:** win more than half of the season's races and the next cup is half price, 85% or more and it is free.

**Not repaired:** what is missing after the free quarter is missing from the bar at the next start, but never more than half of it. A wreck starts with half. Repairs you can't pay can be done at once and owed. Debt adds up and comes out of your prize money first.

**Upgrades** go on top of what the parts give, for this ship and in the career only. Five steps each:

| Upgrade | Each step |
|---|---|
| Top speed | 4% more (`fast_speed`, `balance_speed`) |
| Acceleration | 10% more push |
| Boost | 5% more push for 5% less energy |
| Handling | 4% tighter corners and 4% more hold |
| Strafe | 6% faster, and it builds up 6% sooner |
| Armor | 6% less damage |

All thirty steps take about 20 seconds off a lap of 2:00. Measured with the same drivers: Meltdown 45.2 to 37.3 s, Dust Devil (on its road until 0.30.4) 59.8 to 49.7 s. The worst ship without any needs 56.3 and 73.2 s there on Medium, so a ship with everything passes it a second time around the end of lap three.

**The others** upgrade too. In their first season the best of them has none in the Dirt Cup, 4 steps in the Frost Cup, 8 in the Neon Cup, 13 in the Tide Cup, 18 in the Titan Cup and 24 in the Galactic Grand Prix, the worst always none, and the rest in between by how well they drive. After a season each gets 1 to 4 more, the most for whoever won it. They put them on what their ship is good at first.

**Your rival** is whoever is right in front of you in the season, or right behind if you lead it.

**Catching up:** nobody ever waits for you, in Arcade neither. A racer with a lot of clear road behind looks after the ship and takes corners a little slower, whoever it is that is behind (`ease` above, [How each one drives](#how-each-one-drives)).

**Duels:** after about one race in three (`DUEL_CHANCE` 0.35) a driver who finished near you asks for one, if you can pay for it. The stake is half of what winning a race pays in the best cup you have been in (`DUEL_STAKE`), on one of that cup's maps, with only the two of you. Win and you get their stake, lose, wreck or leave and yours is gone. It gives no points. The offer stands until your next cup race. After the last race of a cup it is always the duel below instead.

**The duel after a cup:** when a cup is over, the best driver in it apart from you always calls and wants a race of two on one of its maps. If you won the cup they want to get even, and if you didn't, its winner gives you a chance. Here the most there is to bet is all of what winning a race in that cup pays (`LAST_DUEL_STAKE` 1.0). In both kinds you choose how much of the most you bet, a quarter, half, three quarters or all of it (`BETS`), and the other one bets the same. Turning it down costs nothing, and the offer is gone when you enter the next cup.

**Who races:** there is room for 31 of the 44 racers beside you. When you enter a cup, 13 are drawn who sit it out, and they are out of all of its races, so the points are fair (`_draw_out` in `scripts/career.gd`). Your rival and the champion are always in it, and nobody sits out two cups in a row. The season's table has all 44. In a career from before there were 44, a cup that has begun goes on without the twelve new ones, and all of them are in the next one.

**Hangar:** up to four ships (`MOST_SHIPS`). Another one of your own costs 10,000 (`SHIP_PRICE`), which is the price of its GravCore, and starts as a copy of the one you fly. Parts are bought once and fit all of them. Upgrades and damage stay with each ship. The ships of the 44 racers are sold there too, for 25,000 (`RACER_SHIP_PRICE`), and only there. Whoever's ship you fly can't race meanwhile.

**Better parts** (`GRADES`, `ShipTune.graded`): in the parts shop of the hall, the third button (E, or triangle or Y) makes a part you have better (any but an extra), one grade at a time, and it is better on all your ships. A better part has more points in all than a plain one: 1 more when Tuned, 2 when it is Race and 4 when it is Master. What it is worst at gets better first, then what it is best at, and then both again; without a weakness left all of it goes to what it is best at.

| Needle nose | Top speed | Handling | Armor |
|---|---|---|---|
| Plain | +2 | -1 | -1 |
| Tuned | +2 | -1 | 0 |
| Race | +3 | -1 | 0 |
| Master | +4 | 0 | 0 |

Now and then the part on offer in a slot is a **rare find** instead of a used one, and is Race or Master already: about 1 in 8 is Race from the Neon Cup on, and about 1 in 25 is Master from the Titan Cup on. A used part can't be made better, only replaced by a new one. All this is only in the career: in arcade and online every part is a plain one, and the racers have their ships as they are.

**Used parts** (`USED` in `scripts/career.gd`): the parts shop of the hall has one part for each slot used as well, for part of the price and with a point less in one stat, and some of them change after every race. The third button (E, or triangle or Y) buys it used. A used part counts as yours, looks dusty in the hall, and a new one can be bought in its place for the full price. The first shed, new ships and the racers' ships have none.

**Deals over the radio**, in the career only: up to twice a race, from 25 s on, somebody close behind you asks to be let past, and keeps the others off you in return. Say yes within 5 s with X on the keyboard or Y/Triangle on a controller (**Say yes on the radio** in the settings), and let them by within 9 s. Those who mean it leave you alone for 25 s and go for whoever comes close to you. Some don't mean it: the sneaky and the ruthless keep their word one time in three, the fair always (`HONEST` in `scripts/radio.gd`). Doing nothing is a no, and nobody minds.

**What drivers say:** `data/driver_lines.json` has lines of their own for all 44: at the start, passing, being passed, being hit, knocking somebody out, winning, losing, duels and the end of a cup (`cup_won` if they won it, `cup_lost` if you did). In a race they come over the radio (`scripts/radio.gd`): one line at a time with a face, 3.5 seconds long, then at least 7 seconds of quiet. Your rival always has something to say, others about one time in three. The last three messages are in the garage.

**Lessons** (`scripts/runt_school.gd`): one line at the top of the race screen at a time, when its moment comes. It goes once you have done it or after 14 seconds. The controls on the race screen and the steering help are switched on at the start of a career and off again once the three learning races are done (`SHOWN_FIRST` in `scripts/career.gd`), unless you had them on already.

**Steering help** (`scripts/steer_help.gd`): only in the three learning races, until you have done them. When you are about to touch a wall or go over an edge within the next second (`BEGINS`), it moves the stick a bit towards the middle of the road, and all it can from 0.4 seconds before (`ALL_OF_IT`): 0.6 of the way in the first race, 0.4 in the second and 0.2 in the third (`MOST`). On top of a full stick it turns the ship at most as quickly as a drift does, and where a ship would slide it stops at half the stick. It never brakes, does nothing in the air, over a gap or in a pipe, and leaves you alone once you hold the stick the other way. It lets go while you drive cleanly and is gone after 100 seconds without a wall (`LETS_GO`). Each wall takes back 12 of those (`WALL_COSTS`). The racers never have it. Measured alone on the track over three laps, a driver who steers too little hits 30 walls instead of 41 in the first race and 41 instead of 48 in the third. A clean driver's time stays the same.

Career races count for best laps only with a ship without any upgrades or better parts, as those would make it unfair (see **Time Trial and ghosts**).

## Multiplayer

**Multiplayer** on the main menu, then **Play online**. There are no codes: everybody lands on server 1, which holds 32. When it is full, the next player goes to the lowest-numbered server that has a place left, and another one opens only when all are full. So with 1, 2 and 4 open and 1 and 2 full, they go to 4. A server closes when the last player leaves it. Whoever is on a server first is its host, and when the host leaves, whoever has been there longest takes over. The host picks the track, whether to **Add bots** (on to begin with), and how good the bots are. Holding left or right on one of those goes on by one every 0.35 seconds. Bots take every place on the grid of 32 that no player has. Without them only the players race. You race the ship you picked in the Garage. **Garage** is on the Multiplayer page and in the lobby, and leads back there. Going to it from the lobby takes your Ready off, the others see the new ship as you pick it, and a race that starts takes you along from the garage. The host also sets **Ships past +5 and -5** (see Garage).

**The lobby** is the race hall: everybody's ship stands on a pad of its own under their number and name, with a green ring and stripe once they are ready (the `place_...` scripts). The big screen shows the track that is picked.

- The players start next to each other in the middle of the grid, in a new order each time.
- Bots only take ships that no player is using. Two players may pick the same ship.
- The race can't be paused or started again. The menu opens on top of it, and the ship rolls on without you.
- Once the first 3 are home, bots or not, everybody else has 45 seconds, and the time left stands under the race time. Whoever isn't home by then is out of time and shows as DSQ, placed by how far they got. With 3 or fewer left in the race the 45 seconds begin when the first is home (`FIRST_HOME`, `TIME_LEFT` in `scripts/online_racers.gd`).
- Players are even when they hit each other. Against bots they keep the slight edge they have in a race alone.
- A player's name shows over their ship within 160 m.
- Everybody has to press **Ready**, the host too. It shows next to their name, and **Start race** says how many are. With somebody not ready it does nothing, unless the host presses it 3 times, each within 0.6 seconds of the last (`FORCE_PRESSES`, `FORCE_WITHIN` in `scripts/online.gd`). A host who is alone there can start right away.
- The countdown begins once everybody has loaded the track, or after 45 seconds. The host can begin it sooner with **Start now** in the menu. Whoever is still loading then watches this race.
- Nobody gets into a race once its countdown has begun, but anybody can get on the server. They watch from behind any ship until the next race. L1 and R1, or Q and E, go to the ship ahead or behind.
- **Change view** has a fourth view for whoever only watches: from the audience (`scripts/crowd_seats.gd`). The camera is in the last row of a deck or a stand, turns after the ship and zooms in while it is far away. It sees a ship from 430 m before a seat to 250 m behind it, or less where something is in the way. Where no seat sees the road (about half to two thirds of a lap) the ship is seen from behind, for at least 1.2 s.
- From there ships sound as they do beside the road: higher as they come and lower as they go. Whoever is faster than sound (1,235 km/h) isn't heard until they are past, and then with a double boom, at most one each 0.45 s. The big screen in the race hall has a shot from the audience too, 2.6 s long, if the ship comes past a seat in those seconds.
- Race times go by the host's clock, so a computer that hangs for a moment gains nothing.
- Whoever is destroyed or falls off watches the rest of the race 2.6 seconds later, from behind any ship they like. The results come up once no player is racing any more, bots or not. The way out before that is **Leave race** in the menu, which leaves the server.
- Whoever leaves is out of the race. When the host goes back to the lobby, the race ends for everybody. When the host leaves the game, the race goes on: the next host's computer flies the bots on from where they are.
- **A lost connection** isn't leaving. The ship rolls on for 2 seconds, or for 1 if it is nearly standing, and then the host's computer flies it as well as the bots, or as on Hard without bots. The player's own game keeps flying meanwhile and tries to get back for 45 seconds, and as soon as it has, they have their ship again, from where it is by then. After less than those 2 seconds nothing has changed for anybody. It works after a crash or a restart of the game too: **Play online** leads right back into the race until it is over. A race that was partly flown for somebody gives no ghost. Somebody who just stops flying isn't flown for.
- Only the same version of the game, handling numbers included, can race together. Everybody races on exactly the same track: see Custom tracks.

**Only the newest version gets on the server**, with every file as it came that decides how the game plays. The game shows the server one sum of those files, and the server compares that with the newest build. When a new version comes out, whoever has an older one is sent out of the lobby and asked to update. A race is always finished first. Those are `AGR.exe`, all scripts (ship handling and netcode included), `data.pak`, the game's own tracks, scenes, and the models of ships, parts and scenery, as those decide what gets hit. Textures, shaders, sounds, music and the models of the road and the start arch can be changed. Files that were added count too, as the engine would load some of them on top of the game. Only textures, shaders, sounds, music and new tracks can be added. The text files and the shortcut to the saves may be changed or thrown away. None of this matters for playing alone. A changed copy of the game could still send the right sum, so it keeps out mistakes and simple edits, not somebody who is set on it.

**Which version:** the main menu writes it, as V0.21, over the start of the small print at the bottom. It is read from the build's `data/build.json`, so the project itself, which has none, shows nothing there.

**Sorting the maps:** L1 and R1 (Q and E on the keyboard) go through the orders under **Sort maps** in Arcade: by planet, easy to hard, by name. The picked map stays picked.

**A newer version:** the game looks for one as soon as everything is loaded, then every 15 minutes, after every race, every time you open Multiplayer, and again when you go online (`scripts/update_watch.gd`, `scripts/online.gd`). If the map you just raced has another road in the newer version, the ghosts of that run are deleted. If it finds one, a small notice at the top of the screen says so, also in a race. There it waits with getting it until the race is over. If there is one, the game gets it by itself while you do something else, and a line above the small print says how far that is. It goes in when you close the game, so the next start is the new version, or at once with **[Restart now]**. Nothing changes while you race. **[Not now]** stops that and keeps the version you have, until there is an even newer one. All that is left then is **[Update to play online]**, as only the newest version can go online, small updates included. Playing alone works with any version. The game gets it from GitHub and checks it, and from 0.26.1 on only the files that changed, from whichever older version (see **Small updates** under Builds). Ships, settings and times stay. If the game is ended before the new version could go in, that happens at the next start. If it can't be done, the line says **[Update]**, which leads to the page to download it from. If a file was changed, going online offers to put it back the same way. If one was added, it says which, and taking it out is up to you. Versions up to 0.26 ask before they get anything. A version from Steam shouldn't do any of this: see Builds.

**Custom tracks:** the host can pick any track in their game, their own ones too. Whoever doesn't have exactly the same one gets it from the host by itself. It is kept in `tracks_from_others` next to their saves, only for playing online, and never replaces a track of theirs. **Custom tracks from hosts**, a small button in the lower right corner of the lobby, turns that off and on. It is on at first. With it off, the lobby shows **no custom tracks** next to the player, and they sit out races on tracks they don't have. A track can have up to 1,000 pieces and 100 km of road, and has to fit in 150,000 letters once it is packed. The game's own ones take about 1,000.

**Your name** begins as what Steam calls you, read from what Steam keeps on the computer. Nothing checks it. Type another in **Multiplayer**, or turn off **Use my Steam name until I type one** in **Settings**, **Game**.

### Chat and commands

**T** opens the chat in the lobby and in a race, and **/** opens it for a command. Enter sends and Esc closes. In a race a line fades after 12 seconds. **Settings**, **Controls** can change the key.

| Command | Who | What it does |
|---|---|---|
| `/players` | Everybody | Who is here, each with a number |
| `/laps` | Everybody | Lap times of this race, or the last one |
| `/records` | Everybody | Best laps sent in from Time Trial on the map that is picked |
| `/kick NAME` | Host | Sends somebody away, who can come back |
| `/ban NAME` | Host | Sends somebody away for as long as that server is open. They get on another one |
| `/unban NAME`, `/bans` | Host | Lets them back in, shows who is banned |
| `/help` | Everybody | This list |

A number from `/players` works instead of a name. Bans go by internet address, so they count for everybody on that connection, and a new address gets round one.

**Whoever has the key** can do what a host can on every server, also when somebody else is the host: all commands, picking the map and the bots, starting, not waiting, and ending a race. **Claim host** in the lobby makes them the host, and whoever was it becomes a player like the others. That can't be done during a race, as the host's computer flies the bots. No host can kick or ban them. The key is `host.key` in the player's own folder on their computer, and next to the server. It is never in a build or in the code, and it isn't sent: the game only proves that it has it.

**On the server's own machine**, `agr` shows the chat of all servers as it happens, and what you type there goes to everybody. The commands work there too, or straight away as `agr players`. There they count for all servers, and a ban is for good. Three more only work there: `agr reset`, which empties the leaderboard and puts its ghosts aside, `agr say TEXT`, and `agr forget NAME`, which takes somebody's times out of the records. The script is `server/agr`. `agr health` says in one go whether all is well: the server, the processor, the memory, the disk, errors and crash logs of the last days, and when the last backup was made. Everything players sent in is backed up once a day at 05:30 into `/var/backups/agr-server`, and the last 7 are kept (`server/agr-backup`). As with `zomboid`, `agr status`, `agr log`, `agr start`, `agr restart` and `agr stop` are for the server itself.

**How it works.** Each computer flies its own player's ship, and the host's flies the bots. Your ship's place is sent 30 times a second and each bot's 15 times, and in between a ship is taken to carry on as it was. Falls, wrecks and finish times are sent apart from that, so they always arrive. `scripts/online_racers.gd` does the race, `scripts/net.gd` the lobby, and `scripts/net_relay.gd` the connection. Steam can take over the connection by adding another script like that last one.

**The server** (`server/agr_server.py`) only passes messages on, so nobody has to open a port at home and nobody sees where the others are. It writes down four things: who is banned everywhere (`bans.json`, with names and addresses), the lap times players sent in (`records.json`, with names), their ghosts (`ghosts`, with names) and the logs of their crashes (`crashes`, with names). Which version it lets in is in `newest.json`. Without that file it lets in any. Reports that come in within a 60th of a second go out together. A full server of 32 takes about 5% of one processor core, and each player gets about 30 KB a second. `server/agr-server.service` runs it on Linux and puts it before the machine's other servers when that is busy. One needs Python 3.8 or newer and port 24680 open for TCP and UDP. The game finds it with `data/server.json`, which isn't in the public code:

    {"host": "your.server", "port": 24680}

**Trying out a full server:** go to **Play online** yourself, then double-click `Fake players.bat`. 31 pretend players join, get ready and race whenever you start. Each has its own connection to the server, a random ship and a random way of driving, and sends its own ship's place. All 31 share your internet connection, about 7 Mbit/s down. Closing the window sends them home. The script is `tools/fake_players.gd`, and it isn't in the builds.

| Limit | |
|---|---|
| Servers open at once | 200 |
| Players on a server | 32 |
| Connections from one address | 40 |
| Messages from one player | 20 a second |
| Chat from one player | 1 a second, 6 at once, 200 letters each |
| Best laps kept | 500 players for each map |
| Ship reports from one player | 90 a second |
| Without a word | Out after 30 seconds, or 10 in a race |

## Replays

**Every race is kept**, in Arcade, the campaign, online and time trials (`scripts/race_recorder.gd`): all ships from the start until 12 seconds after you are home or out. A race you leave early is kept from the first full lap on. Test drives from the editor aren't. They are in `user://tapes`, each with its map as it was, and stay on this computer. They are not in the daily backups.

| | Size |
|---|---|
| Campaign race, 32 ships, 2 minutes | 2.5 MB |
| Force Twelve, 32 ships, 4.5 minutes | 5.2 MB |
| Time trial | under 0.1 MB |

**Replays**, under Ghosts, lists them by date, map, kind, place, best lap and size. One of them can be watched, kept for good or deleted. Watching has six cameras (TV, behind, beside the road, drone, nose, from above), 0.1x to 4x, a time line, and any ship to follow.

**Logo Designer**, on the main menu, makes logos out of up to 500 shapes. They are saved by themselves in `logos` in the player's own folder. **Get a share code** puts one on the server under four letters and digits, and **Type in a code** gets somebody else's, which can be changed like one's own. On the server they are in `logos/<player>/<code> <name>.logo`: at most 20 KB each and 200 MB for all. Deleting a file there and restarting the server takes its code away.

**Replay ghosts** in Settings, Game, turns them off: races aren't kept then. The campaign still keeps a few temporary ones in `user://tapes/campaign`, for the hall's big screen: the last race and the best five of that career. They are marked Temporary on the page, and any of them can be kept for good. Replays from before stay.

**Space limit for all ghosts**, with the other ghost settings in Settings, Game, which the Settings button under Ghosts and Replays opens by themselves: no limit to begin with, or 250 MB to 100 GB for ghosts and replays together. It is never passed: before a race is saved, the worst replays go until it fits, low places, many crashes and slow laps first (`scripts/replays.gd`). Ghosts count, but only replays are deleted for it, and never one you keep for good. If those fill it, new races aren't saved. Setting a limit that is too small for what is there asks before it deletes any.

## Turn arrows

Super tight turns are announced, so that nobody has to look at the map for them. Which turns count is worked out from the road, on every track (`tight_turns()` in `scripts/track_layout.gd`):

- **Square corners** (`SQUARE`): at least 75 degrees, and so sharp that a ship has to slow down to less than half its top speed.
- **Hairpins and 180s** (`HAIRPIN`): at least 110 degrees. They count from about 60% of the top speed on, as there is no corner to cut.

Left and right are as the pilot sees them, also upside down. A curve that goes round 200 degrees or more (`ROUND`) gets no arrows of either kind: it is long and wide, and no hard turn.

- **Beside the road** (`scripts/turn_boards.gd`): glowing arrows on masts along the outside of the turn, and two more on the straight before it. They can't be hit. In a tunnel they are small and hang from the roof near the outer wall. A pipe has none, as all of it is road. One that would stand in something else is left out.
- **On the screen** (`scripts/turn_sign.gd`): one arrow on the side the turn goes to. It means "turn now": the game works out the next moment from the ship's own speed, turning and place on the road, and it only comes once somebody who takes 0.25 s to react (`REFLEX`) and then steers all the way gets into the turn and not into the wall before it. Somebody quicker (`QUICK` 0.15 s) doesn't hit that wall either. It also waits until it is time to brake, and where no braking is needed until 0.5 s before the turn (`STAYS`). That makes about 0.55 s before the turn while boosting, 0.35 s at normal speed and 0.25 s when slow. It stays until the ship has been in the turn for 0.35 s (`INTO`), or until just before the end of a shorter one, and for 0.5 s at least. While there is still another bend, a loop or a corkscrew before the turn, it waits until that is over.

Each has a switch in **Settings**, **Game**: **Turn arrows beside the road** and **Turn arrow on the screen**.

## Settings

Everything here is saved in `settings.cfg` in the player's own folder. The list lives in `PAGES` at the top of `scripts/settings.gd`; adding a line there adds it to the screen.

**Settings** is on the main menu and in the pause menu. In a race everything takes effect at once, except the difficulty, which waits for a restart.

| Page | Options |
|---|---|
| Display | Window, window size, monitor (with two or more), V-Sync, frame rate limit (starts at the monitor's refresh rate), brightness, menu and HUD size (automatic to begin with, or a slider from 50 to 150%), show frame rate |
| Graphics | Quality (Low, Medium, High, Ultra, Cinematic), render scale, anti-aliasing, shadows, how far and how soft they are, shading in corners, bounced light, light in the air, fine detail, smoke, speed blur, glow, distance haze, weather effects, reflections, upscaling (off, AMD FSR 1, AMD FSR 2), color, contrast |
| Sound | Everything, music, engine, wind, effects, low energy alarm, rain and thunder, mute when in another window |
| Camera | Starting view, field of view, widening with speed, screen shake, speed lines, screen flashes, flip look |
| Controls | Vibration, stick dead zone, invert Y axis (on to begin with: pull the stick back to lift the nose), accelerate by itself, controller icons, and a key and a button for every action |
| Game | km/h or mph, show controls on the race screen (off to begin with), steering help (off to begin with, only does something in the career's learning races), pause when in another window, clear best times, difficulty, order of the maps, track map, turn arrows beside the road and on the screen, ghost of your best run, both ghost limits, what goes on behind the main menu, send best laps and ghosts to the server, use the Steam name |

If a key or button is already used, the two actions swap, so nothing is left without one. **Quality** sets everything on its page together, except distance haze, weather effects, color and contrast, and shows Custom once you change one of them. **Cinematic** is Ultra with shadows farther out but less soft, the longest speed blur, no upscaling, and Fine detail, which works out corner shading, bounced light, light in the air, lamp shadows, slanted textures and far models as finely as it goes.

**Smoke** comes from a ship that is nearly gone and from one blowing up. **Low** draws it as blocks, **Normal** as ragged puffs and **Volumetric** as clouds that light and shadow fall into. The rest of an explosion is the same on all three. It is in `scripts/smoke.gd` and `shaders/smoke.gdshader`.

**Size of menus and HUD:** by itself it is 100% up to a height of 900, 95% at 1080, 85% at 1440 and 70% at 2160, so that a bigger screen shows more instead of only bigger letters.

**Typing with a controller in hand:** go to a text box and type. It doesn't have to be clicked or picked first.

**Behind the main menu** the game's own tracks go by, 15 seconds each, in a random order. If you have ghosts, 6 out of 10 clips are one of them flying its run, for 30 seconds, with the camera always above the road. `scripts/menu_show.gd` does it, and **Behind the main menu**, in **Settings**, **Game**, can show only your ghosts, only tracks, or nothing. Without any ghosts it shows tracks.

## Music

Thirteen songs for races, which the main menu and the track editor play in full too, and four calm ones for everything else, all by Mettlesmith. Of the ten songs of the first versions, the four calm ones play in every menu too, and the six old race songs only in the track editor. All of them are in `assets/music`.

| By | Races | Menus | Track editor |
|---|---|---|---|
| Mettlesmith | Brighter: Azure, Carmine, Cerulean, Indigo, Ochre, Periwinkle, Ultramarine. Darker: Cinnabar, Obsidian, Sable, Umber, Vermillion, Viridian | Celadon, Lavender, Onyx, Turquoise | |
| Of Far Different Nature | | Jellyfish, Control, Temples, Evolution | The same four, Another Step Back |
| Red Antennae | | | Cloud Ride, Tree, Adrenaline Hillbilly |
| Rephix | | | Klock Theory, OverKlocked |

Every menu plays the same 21 songs: the main menu, the garages, the career between races and the multiplayer lobby. A song goes on from one into the other. Lavender suits the arcade garage and Celadon the career: half the time they start when you come in, and they come up more often there, about 1 song in 5. In the lobby everybody hears the host's. How often each kind comes up (`SHARES` in `scripts/music.gd`):

| Songs | Menus | Track editor |
|---|---|---|
| The four calm ones: Celadon, Lavender, Onyx, Turquoise | 55% | |
| The thirteen race songs in full | 27% | 57% |
| The four calm ones of the first versions: Jellyfish, Control, Temples, Evolution | 18% | 17% |
| The six old race songs | | 26% |

Changing it by hand goes through all of them. In any garage **L1 / R1** or **M** changes the song. The six old race songs in the track editor were made to loop, so each fades out over its last 6 seconds.

Each race gets one song, mixed live. Its intro builds up during the countdown, part A comes in at GO and loops, part B takes over in the final lap, on the very next beat (online for everybody as soon as the first player is in it, there on the next pair of bars). At the finish line the song is cut off, wherever it is, and the finish song plays instead (`FINISH` in `scripts/music.gd`, made for the game by Mettlesmith): half a beat of silence, its intro (5.6 s in all), then its loop (7.2 s) round and round, over the results too, until the race is left or started over. It is the same for every place. Best lap has no final lap, so there part A goes on. Whoever leaves a race or starts it over before the finish hears the song's own ending, on the next beat: then the menu music or a calm song comes on, or the song starts again from its intro.

The easier maps (difficulty below 5.8, `DARK_FROM`, 22 of 36) get the seven brighter songs, the harder ones the six darker ones, and a map without a difficulty any of them. Each half plays all its songs before one comes round again.

The menu music begins with a random song each time you come back to it, as after a race. They play one after another in a mixed order, never the same one twice in a row. **Music** on the main menu goes to the next or the last one. On a server everybody hears what the host hears, at the same place in the song. Music plays more quietly while paused.

**The track editor's player** (`scripts/editor_music.gd`) is one thin line in the bottom right corner: back, play or pause, next, the song, and how loud while the mouse is on the speaker. That is the same **Music** as in the settings. Paused it stays off until play is pressed, on test laps and after them too. A click on the song opens the list of all. An unchecked song never comes up by itself there any more, also after a restart (`unheard` in `settings.cfg`), but a click on its name still plays it once. Every checked one has the same chance, and with none checked the music is off. The menu, the garages and the races don't care about the checks.

**Your own songs:** put `.mp3`, `.ogg` or `.wav` files in `music\menu` or `music\race` in the game's folder. They play along with the game's own, shown by their file name, and one in a race goes round from its start. An update leaves them there.

**Sync music** in the lobby is for the host, and for whoever has the host key. On, which it is at first, everybody hears what they hear, and their own songs are left out, as the others don't have those. Off, everybody has their own music. If the host has it off and somebody with the host key has it on, the others hear that one's music and the host keeps their own. If both have it on, the host's counts. **Song**, right below it, is what the races are driven to: **Random**, which is another one each race, or one of the game's own race songs. With Sync music off for everybody there is nothing to pick, so the row isn't there.

To add or change one of the game's, see `LISTS` at the top of `scripts/music.gd`.

The licenses ask for a credit. It is in `docs/Credits.txt`, along with the trademarks and everybody else whose work is in the game, and every build has it as `Credits.txt`. A new song goes in there too.

## Loading screen

The game starts with a picture of one of its maps, a tip and a bar. It goes on to the main menu once every file is loaded, the ships, halls and the arcade's garage are ready, and one map is there to be seen behind the menu, another one each time. That takes about 7 seconds on a fast PC, and 10 the very first time. The other maps are built while a menu shows, one at a time so that the menu never hitches (`MAPS_AT_ONCE` in `scripts/loader.gd`), and each is drawn once out of sight. That gets 5 or 6 maps ready in 20 seconds, and a map that is picked comes first. In the menus the career's shed or garage is drawn ahead too. All maps together take about 1.8 GB on the graphics card.

All garages and the shed are drawn behind the loading screen, while the first map is built, so the main menu has nothing left of them to do. **The very first start** takes longer, about 28 instead of 11 seconds on a Radeon RX 9070 XT: one map of every world is drawn there too, as a graphics card stops the picture the first time it sees something. The same goes for the first start after an update that changes the shaders, with another graphics card or driver, and after a change of anti-aliasing or upscaling. The screen counts along. `drawn.cfg` in the saves folder remembers the last 8 it was done for (`SEEN` in `scripts/loader.gd`).

A race on a map that isn't ready yet goes through the loading screen, with that map's picture. The map then comes before all others, and the screen stays for at least 1.8 seconds, so that it never just flashes by (`LEAST` in `scripts/loading.gd`). It takes 3 to 5 seconds, once for each map. Picking a map in the lobby or a cup's next race already gets it ready ahead.

The name of the map in the picture and its planet stand at the lower right. The planets' pictures are in `assets/planets`, and `tools/planet_pictures.gd` takes them again after a model has changed. The map buttons in Arcade show them too.

The tips are `TIPS` at the top of `scripts/loading.gd`. The pictures are in `assets/loading`, one for each map, and `tools/loading_pictures.gd` takes them again after a map has changed.

## Builds

Double-click `Export AGR.bat` to make a build for a friend. It goes in `Builds`, as `SCRAMJET` and its number, under the next free number (0.3, 0.4 and so on) and never overwrites an older one. `"Export AGR.bat" small` makes a small one with a third number, like 0.25.1. Only things that no race depends on go in there: no ship handling, tracks or online changes. You get a folder to play from and a .zip of it to send. The .zip has to be extracted first, and `AGR.exe` has to stay in its folder with the rest of the files. The track editor is in there too: it saves drafts in the player's own folder, and **Put in game** adds a track to Arcade as a file in `tracks/game`.

**Saves** are in `%APPDATA%\Godot\app_userdata\SCRAMJET`: career, ships, settings, best times, ghosts and own tracks. Up to 0.25 that folder was called `AGR`. The first start of a newer version moves everything over, once, and what is in the new folder already stays as it is. A version from before that no longer finds them. The first start on each day also copies all of that into `backups/<date>` in there, and the last 7 days are kept, and the newest good career for as long as there is no newer one. If the career's file is gone or can't be read, the game goes on from the newest copy that can, and keeps the broken one as `career.json.broken` (`scripts/saves.gd`).

Every build also has `Start with Direct3D 12.bat` next to `SCRAMJET.exe`. On a PC where the game stops with a graphics error, it starts the same game on Direct3D 12 instead of Vulkan. With a Radeon RX 7000 the game does that by itself, about a second after it starts: AMD's Vulkan driver can lose those cards (`scripts/graphics_driver.gd`). `Saves and replays` opens the folder with the ships, settings, best times and ghosts of whoever is logged in, on any PC. The folder is there once the game has been started.

**The data folder** (handling numbers, how the drivers drive, where the server is, which version it is) is one file in a build, `data.pak`. Everything else stays as loose files.

**When a build is out:** once the .zip and its .json are on GitHub, double-click `tools\Set version on the server.bat`. It tells the server that the newest build in `Builds` is the one to have, and everybody with another one gets asked to update. That goes for small updates (0.26.1) too. The project itself, started without a build, only gets on the server on a computer with `host.key`.

**Small updates** (`scripts/updater.gd`): next to each .zip on GitHub there is a .json, made by `tools/list_files.py`, that says for every file what it adds up to and where in the .zip it is. The game compares its own files with that list and asks GitHub only for the parts of the .zip with files that are different. Each is checked, and only when all of them are fine do they go in place. That works from any older version, and puts right single files that were changed or damaged. It takes the whole .zip if the list is missing or doesn't fit, if more than 60 % would be needed anyway, or if parts can't be had. `python tools/list_files.py --changes Builds/0.26.json Builds/0.26.1.json` says how much an update is, and so does each release.

A new version is a **draft** on GitHub until the .zip and the list have both arrived whole. Nobody sees a draft, and no game finds it. Then it is published, and the server is told last.

To keep the downloads somewhere else, set `UPDATES_FROM` to the address of a list like GitHub's before building. Versions up to 0.26 only look on GitHub, and get the whole .zip.

**Updating by itself** is for builds people download. For Steam, build with `"Export AGR.bat" noupdates`. It isn't in any menu. Such a build has another `data.pak`, so the server only takes it if it was told about that build.