"""Gungnir: the spear that never misses. A leaf of a blade in front, its shaft along the back, and blades for tails."""
from kit import *

INFO = {
    "nose": {"name": "Leaf blade", "good": ["speed", "strafe"], "bad": ["armor"]},
    "body": {"name": "Spear shaft", "seat": [0, .22, -1.6], "side": .25, "back": .15, "good": ["speed"], "bad": ["handling"]},
    "cockpit": {"name": "Blade canopy", "good": ["speed", "strafe"], "bad": ["boost"]},
    "wings": {"name": "Blade fins", "tip": [2.75, -.32, 1.3], "good": ["speed", "handling"], "bad": ["accel"]},
}


def nose(s):
    # the blade is flat and widest in the middle, and sits in a socket
    s.hull([(-8.0, .01, .04, .01, -.42, -.44, -.46, .01), (-7.3, .1, .62, .12, -.3, -.43, -.56, .015), (-6.75, .13, .8, .15, -.26, -.43, -.6, .015), (-6.1, .15, .6, .17, -.24, -.42, -.6, .02), (-5.4, .16, .24, .18, -.22, -.42, -.62, .04)], lambda i, j: SHADE if j > 2 else ACCENT)
    s.hull([(-5.75, .2, .32, .22, -.16, -.41, -.66, .04), (-5.4, .24, .38, .26, -.1, -.41, -.7, .05), (-5.3, .2, .32, .22, -.14, -.41, -.66, .04), (-4.4, .38, .58, .42, .04, -.38, -.75, .06), SEAM], lambda i, j: METAL if i == 0 else DARK if i == 1 else skin()(i, j))
    s.plate([(.5, -.36, -4.6, -3.5, .06), (1.05, -.42, -3.75, -3.15, .02)], ACCENT, SHADE)


def body(s):
    h = s.hull([SEAM, (-1.5, .62, 1.06, .68, .32, -.34, -.88, .07), (.3, .7, 1.32, .76, .4, -.32, -.94, .07), (2.0, .6, 1.06, .66, .32, -.3, -.86, .07), (3.4, .3, .48, .34, .1, -.28, -.56, .05)], skin())
    s.tail()
    s.panel(h(1, 1), ACCENT, .2, -.05)
    s.panel(h(2, 1), SHADE, .14)
    # the shaft of the spear, bound to its back
    s.lathe(0, .42, .35, [(0, .05), (.35, .15), (2.6, .15), (2.75, .21), (3.05, .21), (3.2, .08)], [ACCENT, METAL, DARK, ACCENT, ACCENT], sides=8, mirror=False)
    for z in (.95, 1.65, 2.35):
        s.lathe(0, .42, z, [(0, .15), (.02, .2), (.18, .2), (.2, .15)], [DARK, ACCENT, DARK], sides=8, mirror=False)
        s.box(0, .27, z + .1, .5, .16, .2, SHADE, mirror=False)


def cockpit(s):
    s.canopy(-1.9, 1.6, .5, 0, .64, .62, BODY)
    # a blade on each side, behind the glass, that points back
    leaf(s, [(.2, .04), (.5, .32), (.8, .46), (1.1, .5), (1.75, .34), (1.4, .16), (1.05, .04)], .4, .06, .22, .035, ACCENT, SHADE)
    s.box(.38, .1, .62, .1, .22, .5, DARK, .8)


def wings(s):
    s.plate([(.72, -.32, -.7, 2.0, .18), (1.9, -.32, .2, 1.9, .13), (2.75, -.32, .7, 1.9, .06)], BODY, ACCENT)
    # curved blades, cut like the one in front: one on each wing and one in the middle
    leaf(s, [(.6, -.1), (1.1, .4), (1.9, .9), (3.0, 1.35), (4.2, 1.6), (3.4, 1.0), (2.8, .5), (2.4, -.1)], 1.95, -.26, .3, .05, ACCENT, BODY)
    leaf(s, [(.8, -.2), (1.4, .45), (2.3, 1.0), (3.4, 1.45), (4.6, 1.7), (3.8, 1.05), (3.3, .5), (3.0, -.2)], 0, .3, 0, .06, ACCENT, BODY, mirror=False)
    for m in (1, -1):
        s.lathe(m * 1.95, -.3, .4, [(0, .05), (.25, .15), (1.9, .15), (2.15, .05)], [SHADE, SHADE, DARK], sides=6, mirror=False)
