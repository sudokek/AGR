"""Shoggoth: the big thing behind you. A heap of bubbles, with lamps like eyes all over."""
from kit import *

INFO = {
    "nose": {"name": "Bubble face", "good": ["armor", "strafe"], "bad": ["speed"]},
    "body": {"name": "Bubble back", "seat": [0, .26, -1.6], "side": .25, "back": .45, "good": ["armor", "boost"], "bad": ["handling"]},
    "cockpit": {"name": "Blister canopy", "good": ["strafe"], "bad": ["accel"]},
    "wings": {"name": "Eyeball pods", "tip": [3.08, -.3, 1.4], "good": ["armor"], "bad": ["handling"]},
}


def nose(s):
    s.hull([(-5.0, .6, .9, .66, .1, -.36, -.84, .1), (-4.0, .62, .96, .68, .18, -.36, -.88, .1), SEAM], skin())
    s.lathe(0, -.38, -7.2, [(0, .3), (.25, .68), (1.0, 1.0), (1.8, .95), (2.6, .62)], [BODY] * 4, sides=8, squash=.68, mirror=False)
    s.lathe(.72, -.5, -5.3, [(-.58, .16), (-.25, .44), (.3, .44), (.72, .16)], [BODY, BODY, SHADE], sides=6)
    s.lathe(.5, .06, -4.55, [(-.44, .12), (-.18, .34), (.22, .34), (.54, .12)], [BODY, BODY, SHADE], sides=6)
    for spot, way, r in (((.0, -.16, -7.06), (0, .4, -1), .22), ((.44, -.46, -7.0), (.4, -.1, -1), .17), ((.4, .1, -6.5), (.4, 1, -.7), .15), ((1.02, -.36, -5.62), (.8, .4, -.8), .12), ((.0, .28, -5.9), (0, 1, -.3), .16)):
        eye(s, *spot, way, r, spot[0] > 0, 5)


def body(s):
    h = s.hull([SEAM, (-2.2, .74, 1.14, .84, .3, -.34, -.98, .14), (.2, .78, 1.24, .92, .42, -.3, -1.04, .16), (1.6, .76, 1.22, .9, .42, -.3, -1.02, .15), (3.2, .52, .84, .62, .18, -.3, -.8, .1)], skin())
    s.tail(plain=True)
    for i in range(4):
        s.box(-.42 + .28 * i, -.32, 3.16, .14, .42, .14, DARK, mirror=False)
    s.panel(h(1, 1), DARK, .16)
    # bubbles on its back, no two the same
    for x, z, r, q in ((.08, .85, .56, .62), (-.52, 1.5, .44, .7), (.48, 1.68, .5, .66), (-.06, 2.35, .4, .7)):
        s.lathe(x, .3, z, [(-.15, r), (r * .32, r * .95), (r * q, r * .66), (r * (q + .2), r * .2)], [BODY, BODY, BODY], axis="y", sides=8, mirror=False)
    eye(s, -.52, .62, 1.5, (-.3, 1, .3), .14, mirror=False)
    eye(s, .52, .64, 1.74, (.4, 1, .3), .17, mirror=False)
    # and along its flanks
    for z, r in ((-1.75, .3), (-1.1, .4), (-.35, .32)):
        s.lathe(1.06, -.2, z, [(-r, r * .35), (-r * .45, r * .95), (r * .45, r * .95), (r, r * .35)], [SHADE] * 3, sides=7)


def cockpit(s):
    s.canopy(-1.9, 1.5, .5, 0, .66, .66, BODY)
    # two round windows to look out sideways, as bombers had, and bubbles behind
    for z, r in ((-.1, .24),):
        horn(s, [(.3, .34, z, r * 1.25), (.5, .4, z, r * 1.2), (.64, .45, z, r * .85), (.73, .48, z, r * .35)], [DARK, GLASS, GLASS], sides=7, caps=(DARK, GLASS))
    for x, y, z, r in ((.2, .34, .75, .34), (-.24, .28, .95, .27), (.12, .14, 1.35, .22)):
        s.lathe(x, y, z, [(-.1, r), (r * .45, r * .9), (r * .95, r * .35)], [ACCENT if x < 0 else BODY] * 2, axis="y", sides=7, mirror=False)


def wings(s):
    # thick shoulders, each with a great lamp in front
    s.plate([(.7, -.32, -.6, 2.2, .2), (1.7, -.3, -.3, 2.1, .18)], SHADE, DARK)
    s.lathe(2.3, -.28, .55, [(-1.28, .18), (-1.06, .48), (-1.02, .57), (-.62, .76), (-.1, .81), (.4, .74), (1.05, .4)], [GLASS, DARK, ACCENT, BODY, BODY, BODY], sides=8)
    s.lathe(2.42, -.3, 2.1, [(-.7, .3), (-.35, .57), (.2, .59), (.6, .46), (.92, .18)], [BODY, BODY, BODY, SHADE], sides=7)
    s.lathe(2.05, .34, 1.25, [(-.42, .12), (-.18, .36), (.2, .36), (.5, .12)], [BODY, BODY, SHADE], sides=6)
    eye(s, 2.6, .36, .75, (.3, 1, -.2), .15, sides=5)
    eye(s, 2.72, .12, 2.1, (.6, 1, .1), .12, sides=5)
