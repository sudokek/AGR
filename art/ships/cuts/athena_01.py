"""Athena: a round shield of riveted plates with a thick bright rim, and a helmet's crest."""
from kit import *

INFO = {
    "nose": {"name": "Shield cap", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Shield", "seat": [0, .2, -1.6], "side": .85, "back": .1, "good": ["armor"], "bad": ["accel", "strafe"]},
    "cockpit": {"name": "Crest canopy", "good": ["armor"], "bad": ["handling"]},
    "wings": {"name": "Shield wings", "tip": [2.95, .1, 2.6], "good": ["armor", "handling"], "bad": ["accel"]},
}


def nose(s):
    h = s.hull([(-7.0, .3, .62, .36, -.3, -.42, -.58, .03), (-6.2, .6, 1.08, .7, -.1, -.4, -.78, .06), (-6.1, .56, 1.03, .66, -.14, -.4, -.76, .05), (-4.5, .68, 1.12, .8, .08, -.38, -.88, .08), SEAM], lambda i, j: DARK if i == 1 else ACCENT if i == 0 and j < 3 or j == 2 else SHADE if j > 2 else BODY)
    s.panel(h(2, 1), SHADE, .14)
    s.panel(h(3, 1), SHADE, .14)
    horn(s, [(1.04, -.39, -6.0, .05, .12), (1.13, -.38, -4.5, .1, .14), (.86, -.37, -3.1, .05, .1)], [ACCENT], 6)


def body(s):
    h = s.hull([SEAM, (-2.0, .86, 1.5, 1.02, .24, -.34, -.92, .09), (-.4, 1.0, 1.74, 1.18, .36, -.32, -.96, .1), (1.4, .98, 1.71, 1.15, .4, -.3, -.94, .11), (2.6, .77, 1.38, .92, .3, -.3, -.8, .1), (3.3, .42, .92, .58, .14, -.3, -.62, .08)], lambda i, j: ACCENT if j == 2 else SHADE if j > 2 else BODY)
    s.tail(DARK)
    for i, inset in ((1, .16), (2, .2), (3, .16)):
        s.panel(h(i, 1), SHADE, inset)
    # the rim of the shield, thick and bright
    horn(s, [(1.0, -.36, -2.8, .04, .1), (1.52, -.34, -2.0, .11, .15), (1.76, -.32, -.4, .12, .16), (1.73, -.3, 1.4, .12, .16), (1.38, -.3, 2.6, .08, .13)], [ACCENT], 6)


def cockpit(s):
    s.canopy(-1.75, 1.2, .56, 0, .62, .66, ACCENT)
    leaf(s, [(-.2, .1), (1.2, .1), (1.4, .24), (1.82, .38), (1.45, .48), (1.8, .7), (1.2, .72), (.5, .6)], 0, .22, 0, .07, ACCENT, LIGHT, False)


def wings(s):
    s.plate([(.75, -.34, -.2, 2.0, .14), (2.2, -.2, 1.2, 2.6, .08), (2.95, .15, 2.2, 3.4, .04)], BODY, ACCENT)
    # a small round shield on each wing
    s.lathe(2.1, -.2, 1.5, [(-.12, .5), (-.02, .68), (.06, .68), (.14, .5), (.22, .16)], [SHADE, ACCENT, BODY, LIGHT], axis="y", sides=12)
    # the crest: a comb of plumes
    leaf(s, [(.5, 0), (2.6, 0), (2.9, .26), (3.7, .46), (3.0, .6), (3.6, .86), (2.7, .86), (2.95, 1.1), (2.0, 1.0), (1.2, .7)], 0, .24, 0, .08, ACCENT, LIGHT, False)
