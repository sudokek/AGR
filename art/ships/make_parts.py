"""Builds the garage's swappable parts into assets/parts. No window:
  blender -b --factory-startup -P make_parts.py -- <folder for the .glb files>
Where each part goes on the ship is in scripts/ship_build.gd.
Engines are made 6 m long (z -3 to 3) with a radius of 1.6, and the game scales them to the mount.
"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from make_ships import Ship, palette, BODY, SHADE, DARK, ACCENT

UP = (1, 0)
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)


def new(name):
    return Ship(name, palette("9aa3b5", "6d7588", "ff8a1f", glass="35d0f0", glow="ffd27a"))


s = new("body")
s.hull([(-5.6, .2, .4, .26, -.3, -.42, -.56, .03), (-4.0, .5, .8, .56, .0, -.38, -.78, .07), (-1.0, .66, 1.05, .72, .32, -.34, -.92, .11), (1.8, .62, 1.0, .68, .36, -.32, -.92, .12), (3.2, .44, .72, .48, .16, -.32, -.76, .1)],
       lambda i, j: DARK if j == 2 else SHADE if j > 2 else BODY)
s.tail()
s.canopy(-3.4, .2, .54, .12, .66, .64, BODY)
s.vents(0, .4, .7, .6, .9, 5)
s.finish(out, 900)

for kind in ("barrel", "spike", "cluster", "ring", "rotor", "radial", "slab", "cage"):
    s = new("engine_" + kind)
    s.engine(0, 0, -3.0, 3.0, 1.6, ACCENT, mirror=False, kind=kind, band=SHADE)
    s.finish(out, 560, False)

# What holds the engines on. Side by side, stacked and one big one sit against the body and need nothing.
MOUNTS = {
    "straight_arms": [([(.6, -.3, .5, 1.5, .13), (2.3, -.3, .5, 1.5, .11)], True)],
    "swept_arms": [([(.5, -.3, 1.2, 2.6, .14), (2.3, -.3, 2.8, 3.9, .11)], True)],
    "on_its_back": [([(0, .25, .5, 2.4, .16, UP), (0, .9, .5, 2.4, .16, UP)], False)],
    "out_front": [([(.4, -.35, -3.6, -2.6, .11), (2.1, -.35, -4.6, -3.5, .11)], True)],
}
for name, plates in MOUNTS.items():
    s = new("mount_" + name)
    for sections, both in plates:
        s.plate(sections, SHADE, DARK, both)
    s.finish(out, 150, False)

WINGS = {
    "drooping": [[(.8, -.2, -1.0, 2.4, .15), (2.2, .1, .4, 2.6, .1), (3.05, -.95, 1.6, 3.2, .05)]],
    "upturned": [[(.8, -.3, -1.0, 2.4, .15), (2.2, -.4, .4, 2.6, .1), (3.05, .8, 1.6, 3.2, .05)]],
    "swept_back": [[(.8, -.3, -1.6, 2.2, .15), (3.1, -.4, 2.0, 3.6, .05)]],
    "swept_forward": [[(.8, -.3, .4, 3.4, .15), (3.1, -.4, -2.0, -.6, .05)]],
    "double": [[(.8, -.5, -.6, 1.6, .12), (3.05, -.7, .8, 1.8, .05)], [(.6, .2, .4, 2.6, .12), (3.0, .8, 1.8, 3.0, .05)]],
    "box": [[(.8, -.4, -.4, 1.4, .13), (3.0, -.5, .8, 2.0, .09)], [(0, 1.3, 1.8, 3.2, .1), (3.0, .9, 1.4, 2.6, .08)], [(3.0, -.5, .8, 2.0, .07, UP), (3.05, .9, 1.4, 2.6, .06, UP)], [(0, .3, 1.6, 3.0, .1, UP), (0, 1.3, 1.9, 3.1, .08, UP)]],
    "stub_fins": [[(.7, -.3, -2.6, -1.4, .1), (1.8, -.4, -1.9, -1.2, .05)], [(.7, -.3, 1.2, 2.8, .12), (2.0, -.4, 2.0, 3.0, .05)]],
    "tall_tails": [[(.45, .15, .6, 3.0, .12, UP), (1.4, 1.9, 2.6, 3.9, .05, UP)]],
}
for name, plates in WINGS.items():
    s = new("wings_" + name)
    for sections in plates:
        s.plate(sections, ACCENT, SHADE, sections[0][0] > 0 or sections[0][1] == 1.3)
    s.finish(out, 300, False)
