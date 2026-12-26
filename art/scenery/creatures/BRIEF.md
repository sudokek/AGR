# Creatures for the worlds

Read `art/scenery/worlds/BRIEF.md` first (style, tools, how to build and look at a kit) and
`art/scenery/kit.py`. The same rules hold here: low poly, flat faces, few strong colors,
background Blender only (`-b --factory-startup`), no Godot, no sound, no Patch tools. Look at
the picture of a world (`art/scenery/worlds/pictures/<world>_each.png`) and take the colors
from its script, so that a creature belongs there and still stands out from the ground.

Everything is invented. Nothing from Star Wars, Dune, Avatar or any other film, game or toy.

## Shape

- True size in m, nose to -z, standing with its feet at y = 0 and centred on x = 0, z = 0.
  Swimmers and flyers are centred on y = 0 too.
- One mesh for each creature, seen from 50 to 800 m away for one or two seconds by somebody
  who flies past at 200 m/s: one clear outline first, then two or three features. Eyes, stripes
  or spots may glow (GLOW). No fine detail.
- Triangles: giants at most 1400, small ones at most 260, locals at most 420, thrown things 60.

## Moving parts

The game moves them in a shader. Set `m.part` before you add a piece and back to 0 after it:

- 0 body
- .1 .2 legs that swing together, .3 .4 the legs that swing the other way round. They swing
  forwards and back from the hip, more the further below it.
- .5 wings, fins, ears: they beat up and down, more the further from x = 0.
- .6 head and neck: they nod slowly.
- .7 tail, or the whole body of something that swims or crawls like a snake: it sways
  sideways, more the further back it is.
- .8 the arm that throws (locals): it turns round the shoulder, forwards over the head.

A leg has to reach well into the body, so that no gap opens when it swings.

Write `art/scenery/creatures/<file>.json` with, for every model:
`{"<model>": {"hip": y of the hips, "neck": [y, z] where the neck starts, "tail": z where the
sway starts, "wing": x where a wing starts, "shoulder": [x, y, z], "height": m, "length": m}}`,
leaving out what it has not got.

## Finish

`run("<file>", [...])` saves `assets/scenery/<file>.glb` when the folder is given after `--`,
and two pictures with a second folder: use `art/scenery/creatures/pictures`. Look at the
pictures, fix what does not read at a glance, and check that `m.part` survived in the .glb
(TEXCOORD_0's second number is 1 - part there). Do not import into Godot, commit, or touch
other files than your own .py, .json, .glb and pictures. If kit.py lacks something, write
the helper in your own file.
