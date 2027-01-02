# World kits: how to make one

AGR is an anti-gravity racing game (Godot). Ships are 6.5 m long, the road is 60 m wide, and
ships pass the scenery at 800 to 1,700 km/h. Scenery is low poly with flat colours painted
on the faces, no textures. At that speed only big, clear shapes and strong colour read, so
build bold silhouettes, not fine detail.

A kit is the set of models that stand beside the track in one kind of world. The game
scatters them along the lap by itself. You make ONE kit.

## What you write, and nothing else

- `art/scenery/worlds/<kind>.py`  the Blender script that makes the models
- `art/scenery/worlds/<kind>.json` how the game should use them (format below)
- by running your script: `assets/scenery/<kind>.glb` and two pictures in
  `art/scenery/worlds/pictures/`

Do not change any other file. Other agents are making other kits in this folder at the
same time. Do not run git. Do not download anything. Do not open or read anything in
`D:\Claude\Shared Assets\3D models\Cities\Lukami Ch. - Low Poly Futuristic City Pack (not for AI)` or any "Modular Hover Racers"
pack.

## Rules of this project that you must keep

- Use the Blender that is installed on this PC, in the background only. Never use Patch's
  cloud Blender or any Patch tool: that would spend the user's credits, and for this game
  they chose their own Blender.
- Never open a window and never make a sound: no Godot, no game, no Blender without `-b`.
- One Blender process at a time.

## How to build

Read `art/scenery/kit.py` first: it has the `Model` class with `shape`, `ring`, `lathe`,
`box`, `tube`, `path`, `rock`, `crystal`, `kenney` and `finish_faces`. Then skim
`art/scenery/make_scenery.py`, which made the nine kits the game has: copy its way of
working and its scale. `art/scenery/worlds/moon.py` is a working example, and
`art/scenery/worlds/pictures/moon_each.png` shows what its pictures look like.

Your file starts like `moon.py` and ends with `run("<kind>", [model_a, model_b, ...])`.
Each model is a function that takes `m` (a `Model`); its name is the model's name in the
game, so use short plain lowercase names with underscores that no existing kit uses (see
`KINDS` at the end of make_scenery.py).

Run it from `D:/Claude/AGR` in Git Bash:

    "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup -P art/scenery/worlds/<kind>.py -- "D:/Claude/AGR/assets/scenery" "D:/Claude/AGR/art/scenery/worlds/pictures" 2>&1 | grep -E "MODEL|SAVED|PICTURES|Error|Traceback|line [0-9]+"

That takes a few seconds and writes `<kind>.glb`, `<kind>_each.png` (every model as big as
its square, with name, height and triangles) and `<kind>_scale.png` (all at true size, with
a pink ship and a strip of road in front).

## What a good kit is

- 8 to 10 models: 1 or 2 landmarks (150 to 450 m tall or wide, seen from far away), 3 or 4
  middle-sized things (30 to 120 m), 3 or 4 small ones to scatter in numbers (8 to 30 m).
  Nothing under 6 m: it would not be seen.
- Triangles: small ones up to 400, middle ones up to 1,500, a landmark up to 5,000, the
  whole kit under 16,000.
- Metres. x right, y up, z back. A model stands on y = 0, centred on x = z = 0, with its
  foot going 3 to 15 m below 0 so it does not float on sloping ground. Floating things carry
  their own height, like `floating_rock` in make_scenery.py.
- Colours as six-digit hex strings. Pick one palette for the kit and name the colours at
  the top of the file. Each world must look unlike the others at a glance.
- Glow: pass `SOFT` (glows softly) or `GLOW` (glows) or `WINDOWS` (a wall of lit windows) as
  the `kind` of a face. Glow is what reads best at speed, use it on purpose, not everywhere.
- Every model must be solid from all sides: no holes, no faces missing, nothing hanging in
  the air by accident.
- Do not remake what a kit already has (pines, mesas, cactus, city towers, crystals, oil
  rig, lighthouse and so on are taken).

## Check your own work

After every run, open both pictures with the Read tool and look at them. Fix what is wrong
and run again: shapes that do not read, colours that turn to mud, black faces (they are
inside out), parts that float, sizes that are off next to the ship and the road. Keep going
until you would put it in the game.

## The .json

    {
      "kind": "volcano",
      "name": "Volcano",
      "about": "one sentence on what this world is",
      "things": [["cone", 0.8, 1.0, 1.4, 1800], ["vent", 14, 0.7, 1.3, 260]],
      "landmark": "cone",
      "sways": ["charred_tree"],
      "floats": false,
      "look": {
        "clear":  ["top of the sky", "horizon", "haze", "sun"],
        "cloudy": ["top of the sky", "horizon", "haze", "sun"],
        "bright": 1.2, "low": [-20, 120],
        "posts": [1.0, 0.3, 0.05], "bars": [1.0, 0.8, 0.1]
      },
      "ground": {"flat": "hex", "steep": "hex", "patch": "hex", "shape": "in words: how the land lies"},
      "weather": {"id": "ash", "name": "Ash fall", "haze": 0.002, "sun": 0.5,
                  "fall": {"count": 2000, "speed": [3, -6, 2], "width": 0.1, "shutter": 0.008,
                           "color": [0.2, 0.2, 0.2, 0.9], "round": 1.0, "flutter": 0.8, "shine": 1.0}},
      "dangers": ["in words: what on this world could hurt a ship or get in its way"],
      "notes": "anything the person who puts it into the game should know"
    }

- `things`: one row per model: name, how many per km of lap, smallest size, largest size
  (the game picks a size between the two for each one), and how far from the road it may
  stand at most, in m. For feel: landmarks 0.7 to 3.5 per km and up to 400 to 1,900 m away;
  middle things 3 to 12 per km, up to 200 to 500 m; small things 12 to 75 per km, up to 130
  to 420 m.
- `sways`: the models the wind should move (plants, cloth, kelp).
- `look`: six-digit hex colours for a clear day and for bad weather. `bright` is the
  strength of the sun (0.4 night, 1 dull day, 2 harsh day). `low` is the sun's angle down
  and its compass direction in degrees. `posts` and `bars` are the colours of the lights on
  the track walls and over the road, as red, green, blue from 0 to 1.
- `ground`: the colour of level ground, of slopes, and of patches on level ground.
- `weather`: the kind of weather this world should bring, if it needs a new one. `speed` is
  metres a second (y down is negative), `width` the size of a flake in m, `shutter` how long
  a streak it leaves, `color` red, green, blue, alpha, `round` 1 for round flakes and 0 for
  streaks, `flutter` how much they wander, `shine` how strongly they glow. Leave `weather`
  out if the world needs none.

## Over the road and right at the wall (added later: every world needs these)

The user says the game doesn't feel fast enough yet. What makes speed felt is what rushes
past close by and overhead, at an even beat. So every world kit (not `sky`) also has:

- **1 or 2 models that go over the road** (`over`): a natural arch, giant ribs, a pipe
  bridge, a coral vault, a fallen trunk, whatever that world would have. They are placed by
  the road itself: x = 0 is the middle of the road, y = 0 its surface, z runs along it. The
  game does NOT enlarge these, so model them at true size. This opening must stay
  completely empty: from x = -38 to x = 38 and from y = -3 to y = 30. The legs stand outside
  it and go down to y = -70, as the ground lies far below the road. 90 to 160 m wide, 40 to
  110 m tall, 6 to 40 m deep, up to 900 triangles. A world without ground closes it into a
  ring under the road instead, clear from y = -14 down to there.
- **1 or 2 models that stand right behind the wall** (`edge`): slim and tall, so that a row
  of them flickers past. True size too, not enlarged. The side to the road is x = 0, and the
  model lies wholly at x = 0 to 14. 25 to 90 m above y = 0, foot down to y = -70 (a world
  without ground: down to -8, as if bolted to the road). Up to 160 triangles, as there will be
  hundreds. A light or a bright edge on it helps a lot.

In the .json:

    "over": [["rock_arch_road", 1.6]],
    "edge": [["basalt_post", 14]]

Each row is the model and how many per km of road (`over` 0.8 to 3, `edge` 8 to 24). They do
not go into `things`, and they come on top of the 8 to 10 other models. In the pictures they
look odd next to the rest, as their legs go down 70 m: that is right.

## What you hand back

The models with their triangles and height, the files you wrote, and anything that is not
right yet. Plain facts, no praise.
