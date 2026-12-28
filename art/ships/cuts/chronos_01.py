"""Chronos: a hot rod. A long hood with an open piston engine, a grille, exhaust stacks, a chopped top and a rear wing."""
from kit import *

INFO = {
    "nose": {"name": "Hot rod", "good": ["boost"], "bad": ["handling"]},
    "body": {"name": "Exhausts", "seat": [0, .2, -1.6], "side": .35, "back": 0.0, "good": ["boost", "accel"], "bad": ["strafe"]},
    "cockpit": {"name": "Chopped top", "good": ["speed"], "bad": ["handling"]},
    "wings": {"name": "Drag wing", "tip": [2.95, -.5, 1.0], "root": .45, "roof": 1.2, "good": ["handling"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-7.3, .52, .72, .56, -.24, -.48, -.76, .05), (-6.85, .6, .82, .64, -.08, -.46, -.84, .08), SEAM], skin((0,)))
    s.panel(h(1, 1), SHADE, .09, -.03)
    # the grille
    for i in range(4):
        s.box(0, -.31 - i * .13, -7.33, 1.0, .08, .16, DARK, mirror=False)
    # the engine: block, four cylinders and four stacks a side, and the scoop
    s.box(0, .16, -4.95, .66, .48, 2.5, METAL, .9, mirror=False)
    for i in range(4):
        z = -5.95 + i * .64
        s.box(.48, .17, z, .44, .22, .32, DARK)
        s.box(.76, -.06, z + .08, .18, .46, .22, METAL)
    s.box(0, .56, -5.3, .56, .38, 1.15, ACCENT, .8, mirror=False)
    s.box(0, .57, -5.9, .42, .26, .12, DARK, mirror=False)
    # the front wings
    s.plate([(.62, -.5, -6.75, -5.1, .15), (1.0, -.54, -6.45, -5.1, .1), (1.25, -.57, -6.2, -5.2, .05)], ACCENT)


def body(s):
    h = s.hull([SEAM, (-1.0, .74, 1.2, .82, .3, -.36, -.98, .11), (.4, .84, 1.4, .94, .36, -.35, -1.02, .13), (3.1, .78, 1.28, .86, .28, -.34, -.9, .12)], skin())
    s.panel(h(1, 1), DARK, .1, -.07)
    s.panel(h(2, 1), SHADE, .12, -.04)
    s.tail(METAL, .16)
    # stacks down the flanks, as on the hood
    for i in range(4):
        t = i / 3
        s.box(1.0 + .14 * t, -.2 + .05 * t, -2.55 + i * .5, .2, .56, .24, METAL)


def cockpit(s):
    s.cab([(-1.85, .4, .5, .08, -.02), (-1.1, .48, .72, .64, .0), (.1, .5, .8, .72, .02), (1.8, .28, .62, .1, .0)], [GLASS, GLASS, BODY], sill=-.3)
    s.box(0, .82, .05, .46, .3, .8, ACCENT, .8, mirror=False)
    s.box(0, .84, -.38, .34, .2, .1, DARK, mirror=False)
    for i in range(4):
        s.box(0, .53 - i * .095, .72 + i * .26, .56 - i * .05, .12, .12, DARK, mirror=False)


def wings(s):
    s.plate([(.75, -.34, -.7, 1.9, .18), (2.0, -.42, -.2, 1.9, .13), (2.95, -.5, .35, 1.7, .06)], ACCENT)
    s.vents(1.75, -.3, .5, .4, .6, 3)
    s.plate([(.45, .12, 1.3, 3.0, .1, UP), (.6, 1.3, 2.7, 3.9, .07, UP)], ACCENT, DARK)
    s.plate([(0, 1.36, 2.7, 4.0, .08), (2.4, 1.28, 3.0, 4.2, .06)], BODY, ACCENT)
