"""Raiju: a thunder beast. Two long rails with lightning between them, bolts down the sides, and ears in zigzags."""
from kit import *

INFO = {
    "nose": {"name": "Railgun", "good": ["speed", "boost"], "bad": ["handling"]},
    "body": {"name": "Twin beams", "seat": [0, .16, -1.6], "side": .42, "back": .1, "good": ["speed", "armor"], "bad": ["strafe"]},
    "cockpit": {"name": "Thunder ears", "good": ["speed"], "bad": ["handling"]},
    "wings": {"name": "Haunches", "tip": [3.05, -.45, 2.4], "good": ["boost", "armor"], "bad": ["accel"]},
}
BOLT = lambda z, k: [(z, .1 * k), (z + .9 * k, .3 * k), (z + .8 * k, .08 * k), (z + 1.7 * k, .24 * k), (z + .95 * k, -.26 * k), (z + 1.0 * k, -.04 * k)]


def nose(s):
    s.hull([(-4.5, .3, .56, .4, -.06, -.36, -.64, .05), SEAM], skin())
    for m in (1, -1):
        h = s.hull([(-7.9, .05, .12, .07, -.2, -.36, -.54, .02), (-6.4, .16, .28, .2, -.02, -.34, -.66, .05), (-4.2, .19, .31, .24, .08, -.35, -.74, .07), (-3.1, .16, .24, .19, .1, -.36, -.76, .07)], skin(), x=m * .62)
        s.panel(h(1, 1), SHADE, .07)
    leaf(s, BOLT(-5.7, .85), .89, -.33, 0, .06, ACCENT, ACCENT, rim=0)
    # coils on the inside of the rails, and what jumps between them
    for z, k in ((-6.5, 1), (-5.4, -1)):
        s.lathe(.36, -.34, z, [(-.18, .1), (-.12, .2), (-.04, .2), (.04, .2), (.12, .2)], [DARK, METAL, GLOW, METAL], sides=5)
        horn(s, [(-.3, -.34, z, .045), (-.14, -.34 + .14 * k, z - .14, .05), (-.05, -.34 - .1 * k, z + .08, .05), (.12, -.34 + .12 * k, z - .08, .05), (.3, -.34, z, .045)], [GLOW], 4, False, (GLOW, GLOW))


def body(s):
    h = s.hull([SEAM, (-1.4, .6, .98, .68, .22, -.34, -.86, .07), (1.8, .66, 1.06, .74, .34, -.3, -.84, .08), (3.2, .46, .84, .56, .26, -.28, -.66, .08)], skin())
    s.tail()
    s.panel(h(1, 0), SHADE, .16)
    for m in (1, -1):
        b = s.hull([(-2.6, .08, .18, .12, -.06, -.24, -.44, .04), (-1.4, .2, .34, .24, .24, -.18, -.56, .07), (2.6, .22, .36, .26, .36, -.12, -.58, .08), (3.3, .14, .24, .18, .24, -.12, -.42, .06)], skin(), x=m * 1.12)
        s.panel(b(1, 1), SHADE, .09)
    leaf(s, BOLT(-1.2, 1.2), 1.44, -.14, 0, .07, ACCENT, ACCENT, rim=0)


def cockpit(s):
    s.canopy(-1.8, 1.0, .5, 0, .62, .64, BODY)
    leaf(s, [(.0, 0), (1.1, 0), (1.5, .3), (1.2, .3), (1.75, .66), (.75, .5), (.95, .28), (.4, .2)], .4, .06, .3, .05, ACCENT, ACCENT, rim=0)


def wings(s):
    s.plate([(.75, -.16, -.4, 2.5, .2), (2.3, -.28, .9, 2.7, .13), (3.05, -.5, 2.0, 3.3, .06)], BODY, ACCENT)
    leaf(s, [(.8, 0), (2.5, 0), (3.3, .45), (2.85, .45), (3.7, .89), (1.9, .68), (2.3, .43), (1.3, .32)], 1.5, -.16, .3, .06, ACCENT, ACCENT, rim=0)
