# AGR stats

## Ship

**Apollo 01 is the all-rounder**, the "Mario" of the racers. Its numbers are the baseline: other ships should trade one strength for a weakness against it.

Edit these in `data/apollo_01.tres` (open it in Godot and use the Inspector). Defaults and notes live in `scripts/ship_stats.gd`.

The HUD speed is for show: real m/s x 7.92, so 150 m/s reads 1188 km/h.

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `top_speed` | 150 | m/s | Flat-out speed without boost (HUD: 1188) |
| `boost_top_speed` | 215 | m/s | Flat-out speed while boosting (HUD: 1703) |
| `thrust` | 130 | m/s² | Push from a standstill, fading with speed. Also sets boost's push |
| `punch_until` | 0.6 | share | How far up to top speed the hard launch lasts |
| `climb_thrust` | 25 | m/s² | Push just past that point. Lower makes 60 to 90% slower |
| `final_thrust` | 4 | m/s² | Push left almost at top speed. Lower makes the last bit slower |
| `coast_drag` | 0.04 | share | Air drag left when off the throttle. Lower glides further |
| `brake_force` | 120 | m/s² | Strength of the normal brake |
| `steer_rate` | 1.05 | rad/s | Turning speed from steering alone (60° a second) |
| `strafe_speed` | 35 | m/s | Sideways speed from one airbrake |
| `strafe_build_time` | 0.3 | s | How long a strafe takes to reach full speed. It starts gently, then surges, so a tap is a nudge |
| `strafe_stop_time` | 0.12 | s | How long a full strafe takes to stop after letting go |
| `steer_response` | 28 | 1/s | How quickly steering reacts. Higher is snappier |
| `grip` | 11 | 1/s | How quickly a slide is pulled straight. Higher sticks, lower drifts |
| `turn_drag` | 0.04 | per s | Slowdown from turning: 4% of speed per second at full steering, less for gentle turns. Keep it below `airbrake_drag` |
| `turn_speed_kept` | 0.97 | share | How much of the speed lost to sliding in a turn comes back. 1 means only `turn_drag` costs speed |
| `drift_steer_rate` | 1.7 | rad/s | Turning speed while drifting (97° a second) |
| `drift_grip` | 4.5 | 1/s | Grip while drifting. Lower slides wider and longer |
| `drift_drag` | 0.06 | per s | Extra slowdown in a full drift, on top of `turn_drag` |
| `drift_response` | 12 | 1/s | How quickly a drift starts, and grip returns after it |
| `airbrake_drag` | 0.05 | per s | Slowdown from strafing: 5% of speed per second, less at full throttle because the engine wins some back |
| `both_brake_delay` | 1 | s | How long both must be held before they brake hard. Until then they cost the same as strafing |
| `airbrake_both_drag` | 1.8 | per s | Slowdown from both once that time is up: 150 to about 53 m/s in a second at full throttle |
| `nose_rate` | 1.75 | rad/s | How fast the nose tilts in the air (100° a second) |
| `nose_response` | 14 | 1/s | How quickly the nose reacts in the air |
| `perfect_angle` | 4 | degrees | Land with the nose this close to the road's slope and it costs no speed |
| `worst_angle` | 45 | degrees | From here on, a landing costs all of `landing_loss` |
| `landing_loss` | 0.35 | share | Speed lost in the worst landing |
| `least_flight_speed` | 60 | m/s | The slowest a ship flies, so it always gets across |
| `edge_grace` | 0.55 | s | How long you have to steer back after going over an open edge |
| `fall_gravity` | 70 | m/s² | How fast a ship drops once it falls |
| `max_energy` | 100 | energy | Boost fuel and health in one bar |
| `boost_drain` | 13 | energy/s | Cost of boosting: a full bar lasts about 7.5 s |
| `recharge_rate` | 50 | energy/s | Gain on a green strip: empty to full in 2 s |
| `hit_damage` | 0.3 | energy per m/s | Cost of a crash, by how fast you were moving sideways |
| `max_hit_damage` | 22 | energy | The most one crash can take, so a full bar survives at least four |
| `hit_grace` | 1 | s | After a crash, how long before another does damage |
| `scrape_damage` | 3 | energy/s | Cost of rubbing along a wall. Can't kill you by itself |
| `wall_bounce` | 0.35 | share | How much sideways speed throws you back off the wall |
| `wall_speed_loss` | 0.005 | share per m/s | Forward speed lost in a hit: a hard one (40 m/s sideways) costs a fifth. Half at most |
| `scrape_drag` | 0.25 | per s | Share of speed lost each second rubbing along a wall |
| `wing_line` | 1.55 | m | How far from the middle the side wings snap off in a wreck |
| `break_lines` | -6.9, -5.6, -1.2, 1.4 | m | Where the hull snaps, front to back |
| `hover_height` | 1.6 | m | Resting height above the road |
| `hover_spring` | 220 | 1/s² | Stiffness of the hover |
| `hover_damping` | 26 | 1/s | How fast bouncing dies away |

**No gravity:** hills and loops never speed the ship up or slow it down.

**Drift:** hold Square (X on Xbox, Space on a keyboard) while steering. The ship turns much sharper, slides, and loses more speed than in a normal turn. Letting go grips again.

**Boost:** locked for the first lap, then ready from lap 2 for as long as there is energy. Restarting locks it again.

**Low energy:** below 30% the bar turns red, says LOW ENERGY, and the screen edges glow faintly. Below 10% an alarm beeps at half speed.

**Airbrakes:** the left one strafes left, the right one strafes right. They never turn the ship. Holding both cancels the strafe, and after 1 second it brakes hard, harder than the normal brake above about 67 m/s and softer below that. If you strafe into a wall, that side stops until you let go.

**Jumps:** the road ends and the ship flies along a set curve to the other side, at any speed, so nobody can fall short. Left stick back lifts the nose and forward drops it (R and F on a keyboard). The dial shows the ship from the side over a green wedge, which is the slope it will land on. Turn the ship into the wedge before the white ring runs out.

| Nose off by | Speed lost |
|---|---|
| 4° or less | None, "PERFECT LANDING" |
| 10° | 2% |
| 15° | 6% |
| 25° | 18% |
| 35° | 30% |
| 45° or more | 35% |

A bad landing never damages the ship.

**Falling:** there are no walls in the air, and none where a track leaves them off. Fly off the side and you have a split second to steer back. After that the ship falls, explodes and the run is over. The same goes for coming down beside the road after a jump.

**Splits:** where the road parts, pick a side before the lit arrows. The paths meet again further on.

**Rule for computer racers, once there are any:** they don't always land perfectly. They fly through the same landing code as the player, so each one gets an aiming error in degrees, smaller for better racers.

**Crashing** is any contact with a wall, down to a light bump. It bounces you back and costs speed and energy.

**Dying** takes several crashes:

1. A crash that empties the bar leaves the ship critical, with a flashing bar, pulsing red screen edges, smoke and a fast alarm.
2. Another crash while critical kills it. Using a green strip clears critical.
3. The fatal hit sends the ship into a burning spin for about half a second, then it explodes into its parts in one of eight ways. Every one is seen before any repeats. After that the run is over, as in F-Zero, and a menu offers Restart or Leave.

The eight explosions, each a function in `scripts/ship_wreck.gd`:

| Name | What happens |
|---|---|
| `burst` | Everything bursts outward at once |
| `snap` | Breaks its back: the front flips away, the rear skids on and blows |
| `cartwheel` | Loses its wings and goes end over end before it blows |
| `barrel_roll` | One wing tears off, it rolls, loses the other and blows |
| `tail_blast` | The engines go first, the pods rocket off and the front is shot up the road |
| `sky_high` | Parts are thrown high and rain down. Not in tunnels or loops |
| `chain` | Small blasts run from nose to tail |
| `eject` | The cockpit shoots clear while the rest scatters low along the road |

Boosting your bar empty doesn't make you critical, so you always survive the next crash. With an empty bar you can't boost until you use a green strip.

## Camera

On the `ChaseCamera` node in `scenes/race.tscn`. These set how fast it feels, not how fast it is.

Clicking the right stick (C on a keyboard) switches between 1st person, 3rd and 3rd far. Races start in the view picked in Settings, 3rd by default. The right stick looks around, and the view swings back when you let go.

| Stat | Default | Unit | What it changes |
|---|---|---|---|
| `distance` | 11.5 | m | How far back the 3rd view sits |
| `height` | 3.7 | m | How high above the road the 3rd view sits |
| `far_distance` | 18 | m | How far back the 3rd far view sits |
| `far_height` | 5.4 | m | How high the 3rd far view sits |
| `first_height` | 0.9 | m | How far above the ship's middle the 1st person view sits |
| `first_ahead` | 1 | m | How far ahead of the ship's middle the 1st person view sits |
| `look_side` | 150 | degrees | How far the right stick turns the view each way |
| `look_tilt` | 35 | degrees | How far the right stick tilts the view up and down |
| `look_response` | 12 | 1/s | How quickly the view follows the stick and swings back |
| `slow_fov` | 64 | degrees | Field of view at a standstill |
| `fast_fov` | 106 | degrees | Field of view at top speed. It widens evenly from `slow_fov` as speed builds |
| `boost_fov` | 124 | degrees | Field of view while boosting |

The player's Settings go on top of these: **Field of view** adds or takes off up to 15 degrees, and **Widening with speed** and **Screen shake** scale those effects from 0 to 100%.

## Track segments

Set in the track editor and stored in `tracks/`. A track is a list of these, driven in order.

**Making a track**

Open **Track editor** and pick how to start:

- **Draw it:** hold the left mouse button, draw one loop, let go. It becomes a track.
- **Surprise me:** a whole new track, different every time.
- **A shape:** oval, bean, triangle, twisty or figure 8.

Then change what you like and press **Drive it** (F5). F5 again brings you back to the same spot.

| To do this | Do that |
|---|---|
| Add a piece | Drag it from the left onto the road. A see-through track shows the result before you let go. Clicking a part adds it after the selected piece |
| Move the road | Drag a dot, or drag a piece itself |
| Bank a turn | Select it and twist the orange knob round its dial |
| Shape a loop | Blue arrows up or down for its size, orange knob to lean its exit left or right |
| Make a hill or dip | Drag the blue arrows above the piece |
| Raise or lower a joint | Drag the blue arrows just above the joint at the end of the selected piece |
| Leave the walls off | Tick **No walls**, or press **Same for every piece** |
| Split the road | Drag in **Split** (two equal paths) or **Shortcut** (a long way round, and a jump without walls that saves about a second) |
| Change one path | Click it. Pieces can be dragged onto it like anywhere else, and the split grows if it needs room |
| Add or remove a path | The buttons that show up while a split is selected. Three paths fit in the standard split |
| Type exact numbers, reorder pieces, delete the track | **More options** |
| Undo, redo, delete a piece | Ctrl+Z, Ctrl+Y, Delete |
| Look around | Drag empty space to turn, right-drag to move, wheel to zoom |

**You can't break it.** The lap always stays joined: the pieces around a change stretch and bend by as little as possible. If there is no room, nothing changes. Where two roads cross, one gets a bridge by itself, and loses it when it's no longer needed. Every change is saved. The light above **Drive it** is green when the track can be raced, and **Fix it for me** shows up when it can't. The start line never moves.

| Setting | Unit | What it does |
|---|---|---|
| Length | m | Length along the centre line. At top speed, 150 m takes 1 s |
| Turn | degrees | Right is positive, left is negative. The whole track must add up to 360 (or -360, or 0 for a figure of eight) |
| Bank | degrees | Lean into the turn. Looks only: it doesn't add grip yet |
| Hill | m | Rises this much and comes back down. Negative makes a dip |
| Rise | m | Lasting height change. These should add up to 0 over the lap; any leftover is spread along the track |
| Sideways drift | m | Loops only: how far the exit sits to the right of the entry. Keep it at 52 or more either way, or the road hits itself |
| Launch angle | degrees | Jumps only: how steep the ramp is, 3 to 45 |
| Landing angle | degrees | Jumps only: how steep the landing is, 3 to 45. It doesn't have to match the launch |
| Tunnel | on/off | Adds a roof |
| No walls | on/off | Leaves the walls off, so ships can fall over the edge. Red lights mark it. Tunnels always have walls |
| Energy strip | none/left/right | Green recharge strip on that side of the road |

**How tight is a turn?** Length ÷ turn is the guide. About 4 m per degree is comfortable at top speed; around 2.5 is past what steering alone can hold, so expect to drift or slow down.

The road is 36.8 m wide, and the ship is stopped 3.1 m from each wall.

**Jumps** come in four sizes. Their length follows from the two angles, so it can't be set by hand. They end level with where they started.

| Jump | Gap | Whole piece | Launch | Landing | In the air at top speed |
|---|---|---|---|---|---|
| Small | 55 m | 202 m | 9° | 5° | 0.4 s |
| Medium | 130 m | 397 m | 13° | 17° | 0.9 s |
| Large | 270 m | 623 m | 20° | 14° | 1.8 s |
| Massive | 560 m | 1146 m | 26° | 32° | 3.7 s |

The ground drops 45 m deeper under a gap. The sizes are in `JUMPS` at the top of `scripts/track_layout.gd`.

**Splits** hold a list of pieces for each path. All paths start and end at the same place, and their first and last pieces stay level because the roads share their surface there. Lap distance follows the first path. A split can't go inside another split.

| Map | Split |
|---|---|
| Downpour, Thunderhead, Whiteout, Ghost Line, Scorch | One each, two paths of 880 m, so neither side is faster |
| Track 01 | None: it would make the lap 600 m longer |

No map has a shortcut yet.

## Weather

Picked per track with **Weather** at the top of the track editor, and saved with the track. It changes looks and sound only: the ship handles the same in all of them. Nothing falls inside tunnels and the road stays dry there.

| Weather | Arcade map | What you see and hear |
|---|---|---|
| Clear | Track 01 | The dusk sky, as before |
| Rain | Downpour | 2,600 drops falling at 32 m/s, wet road with puddles and reflections, rain sound |
| Lightning storm | Thunderhead | 4,200 slanted drops, a bolt and flash every 4 to 11 s, thunder 0.4 to 2 s after |
| Snow | Whiteout | 3,000 flakes, snow on the road, deepest by the walls |
| Thick fog | Ghost Line | Haze about 12 times thicker than on a clear track |
| Extreme heat | Scorch | Harsh low sun, baked road, embers, and far things ripple in the hot air |

The numbers for each are in `KINDS` at the top of `scripts/weather.gd`. The player can turn weather off in Settings, and **Screen flashes** also turns the lightning down.

## Scenery

Picked per track with **Scenery** at the top of the track editor. Tick more than one to mix them: they take turns along the lap, in the order you ticked them.

| Map | Scenery |
|---|---|
| Track 01 | City |
| Downpour | City + Neon city |
| Thunderhead | Open sea + Crystal fields |
| Whiteout | Snowy mountains + Forest |
| Ghost Line | Ancient ruins + Forest |
| Scorch | Desert canyon + Refinery |

What stands in each, how many per km, and their sizes are in `KINDS` at the top of `scripts/scenery.gd`. The 60 models are in `assets/scenery` and are built by `art/scenery/make_scenery.py`.

## Garage

Pick **Garage** in the main menu. **Ship** goes through Apollo 01, every ship you have saved, and **+ New ship**. The one showing is the one you race. A ship has a name and three slots, and you can save as many as you like.

**Parts only change the look for now.** A custom ship drives exactly like Apollo 01, so best times stay fair.

| Engine | Engine position | Wings |
|---|---|---|
| Barrel | Side by side | Drooping |
| Spike | Straight arms | Upturned |
| Rocket cluster | Swept arms | Swept back |
| Ring | Wingtips (follows the wings you pick) | Swept forward |
| Rotor | On its back | Double |
| Radial | Stacked (four engines) | Box |
| Slab | Out front | Stub fins |
| Glowing core | One big one | Tall tails |

Every engine fits every position and all wings: 512 ships. In a wreck the engines, wings, cockpit and hull come off as separate pieces.

**Adding a part:** model it in `art/ships/make_parts.py`, run that, then add a line to the lists at the top of `scripts/ship_build.gd`. Those lists also hold where each engine sits, its size, and the size of its flame.

## Settings

Everything here is saved in `settings.cfg` in the player's own folder. The list lives in `PAGES` at the top of `scripts/settings.gd`; adding a line there adds it to the screen.

| Page | Options |
|---|---|
| Display | Window, window size, monitor (with two or more), V-Sync, frame rate limit, brightness, menu and HUD size, show frame rate |
| Graphics | Quality (Low, Medium, High, Ultra), render scale, anti-aliasing, shadows, glow, distance haze, weather effects, wet road reflections |
| Sound | Everything, engine, wind, effects, low energy alarm, rain and thunder, mute when in another window |
| Camera | Starting view, field of view, widening with speed, screen shake, speed lines, screen flashes, flip look |
| Controls | Vibration, stick dead zone, accelerate by itself, controller icons, and a key and a button for every action |
| Game | km/h or mph, show controls on the race screen (off to begin with), pause when in another window, clear best times |

If a key or button is already used, the two actions swap, so nothing is left without one. **Quality** sets render scale, anti-aliasing, shadows, glow and wet road reflections together, and shows Custom once you change one of them.
