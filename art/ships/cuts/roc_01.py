"""Roc: the giant bird. A hooked beak, a crest behind the glass, claws round the stern and wings spread like fingers."""
from kit import *

INFO = {
    "nose": {"name": "Hooked beak", "good": ["armor", "speed"], "bad": ["handling"]},
    "body": {"name": "Clawed stern", "seat": [0, .24, -1.6], "side": .1, "back": .2, "good": ["boost"], "bad": ["accel"]},
    "cockpit": {"name": "Plumed canopy", "good": ["strafe"], "bad": ["armor"]},
    "wings": {"name": "Eagle wings", "tip": [3.12, -.16, .6], "good": ["strafe", "handling"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-7.95, .03, .08, .04, -.84, -.92, -1.02, .02), (-7.7, .16, .28, .18, -.42, -.64, -.92, .03), (-6.9, .34, .56, .36, .0, -.4, -.7, .04), (-5.7, .46, .76, .5, .16, -.34, -.76, .06), (-4.6, .52, .82, .56, .16, -.34, -.8, .07), SEAM], skin((0, 1)))
    # the lower half of the beak, and nostrils
    s.hull([(-7.3, .1, .2, .14, -.86, -.92, -1.0, .02), (-6.5, .24, .38, .24, -.74, -.84, -1.02, .03), (-5.4, .34, .5, .34, -.6, -.76, -.98, .04)], lambda i, j: DARK if j < 1 else ACCENT if i == 0 else SHADE)
    horn(s, [(.24, -.02, -7.1, .02, .03), (.31, .03, -6.85, .06, .05), (.37, .06, -6.55, .02, .03)], [DARK])
    eye(s, .62, .0, -5.45, (1, .6, -.3), .22)


def body(s):
    h = s.hull([SEAM, (-1.5, .66, 1.12, .76, .34, -.36, -1.06, .1), (.2, .68, 1.12, .78, .4, -.34, -1.08, .12), (1.2, .6, .98, .68, .4, -.28, -.98, .1)], skin((0,)))
    s.panel(h(1, 1), SHADE, .16)
    # a round stern, and four claws closed round it
    y = -.24
    s.lathe(0, y, .9, [(0, .78), (.25, .9), (.9, .94), (1.2, .94), (1.25, .86), (1.5, .86), (1.55, .92), (2.0, .8), (2.4, .62)], [SHADE, BODY, BODY, DARK, DARK, ACCENT, BODY, BODY], sides=12, mirror=False)
    s.lathe(0, y, 3.2, [(-.1, .52), (.18, .5), (.18, .37), (.115, .33)], [DARK, METAL, DARK, GLOW], sides=12, mirror=False)
    for a in (50, 130):
        ox, oy = math.sin(math.radians(a)), math.cos(math.radians(a))
        horn(s, [(ox * r, y + oy * r, z, w, t) for r, z, w, t in ((.78, .7, .2, .1), (.98, 1.3, .2, .12), (1.06, 2.2, .15, .1), (.99, 2.35, .17, .12), (.94, 2.85, .11, .09), (.72, 3.5, .02, .02))], [SHADE, BODY, DARK, ACCENT, ACCENT])


def cockpit(s):
    s.canopy(-1.9, 1.6, .5, 0, .64, .62, BODY)
    # the crest: three feathers a side that lie back
    for d, z, high, tone in ((.1, -.25, 1.18, ACCENT), (.26, .0, .98, BODY), (.34, .34, .72, ACCENT)):
        s.plate([(d, .3, z, z + .7, .06, UP), (d + .14, high * .74, z + .5, z + .84, .045, UP), (d + .22, high, z + .82, z + .9, .02, UP)], tone, SHADE)


def wings(s):
    # a strong arm, and seven feathers spread like fingers
    s.plate([(.72, -.3, -.7, 1.7, .17), (1.6, -.12, -.55, .9, .14), (2.15, -.12, -.3, .5, .09)], BODY, SHADE)
    for i in range(7):
        a = math.radians(8 + 13.5 * i)
        x, z, long = 2.05 - .19 * i, .0 + .17 * i, (1.1, 1.3, 1.55, 1.85, 2.1, 2.3, 2.4)[i]
        dx, dz = math.cos(a), math.sin(a)
        out = lambda q, drop, w: (x + dx * long * q, -.14 - .03 * i - drop, z + dz * long * q, w, .035)
        horn(s, [out(-.1, 0, .2), out(.45, -.05, .24), out(.76, .04, .2), out(1.0, .2, .03)], [SHADE if i % 2 else BODY, SHADE if i % 2 else BODY, ACCENT], sides=4, caps=(SHADE, ACCENT))
