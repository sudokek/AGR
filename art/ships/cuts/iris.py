"""Iris: the smallest ship. Four light wings that carry the bands of a rainbow, and the same bands over its back."""
from kit import *

INFO = {
    "nose": {"name": "Petal snout", "good": ["accel"], "bad": ["armor"]},
    "body": {"name": "Rainbow back", "seat": [0, .16, -1.6], "side": .1, "back": .05, "good": ["handling"], "bad": ["armor"]},
    "cockpit": {"name": "Dewdrop", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Rainbow wings", "tip": [3.2, .2, -.5], "good": ["strafe"], "bad": ["speed"]},
}
CUTS, BANDS = (0, .36, .47, .58, .69, .8, 1), (BODY, LIGHT, ACCENT, GLASS, GLOW, BODY)


def wing(s, root, tip, thick=.035):
    """One thin skin from a root edge to a tip edge, with the bands across it."""
    for m in (1, -1):
        rows = [[(m * (a[0] + (b[0] - a[0]) * c), a[1] + (b[1] - a[1]) * c, a[2] + (b[2] - a[2]) * c) for a, b in zip(root, tip)] for c in CUTS]
        s.loft([[(x, y + d, z) for (x, y, z), d in ((front, -thick), (front, thick), (back, thick), (back, -thick))] for front, back in rows], lambda i, j: BANDS[i] if j in (1, 3) else DARK, (DARK, DARK))


def nose(s):
    s.hull([(-6.4, .06, .2, .08, -.3, -.4, -.5, .02), (-5.2, .28, .54, .34, -.1, -.39, -.68, .04), (-3.9, .44, .76, .52, .04, -.37, -.8, .06), SEAM], skin((0,), strip=ACCENT))
    wing(s, [(.5, -.36, -4.7), (.6, -.36, -3.6)], [(1.23, -.22, -4.45), (1.17, -.22, -3.8)], .03)


def body(s):
    s.hull([SEAM, (-1.2, .6, 1.04, .7, .22, -.32, -.84, .07), (1.2, .62, 1.08, .72, .28, -.3, -.8, .07), (2.6, .52, .98, .62, .2, -.28, -.68, .06), (3.1, .34, .64, .42, .1, -.28, -.52, .05)], skin(strip=ACCENT))
    s.tail()
    for i, tone in enumerate((LIGHT, ACCENT, GLASS, GLOW)):
        z = .75 + i * .27
        for m in (1, -1):
            s.mark([(0, z), (m * .5, z + .3), (m * .5, z + .5), (0, z + .2)], tone)


def cockpit(s):
    s.canopy(-1.7, 1.0, .5, 0, .62, .76, BODY)
    s.plate([(0, .1, .3, 1.6, .1, UP), (0, .58, 1.05, 1.85, .04, UP)], BODY, ACCENT, mirror=False)


def wings(s):
    wing(s, [(.72, -.16, -.7), (.72, -.16, .7)], [(3.05, .2, -1.0), (2.85, .2, -.2)])
    wing(s, [(.72, -.24, .8), (.72, -.24, 1.9)], [(2.4, -.44, 1.6), (2.1, -.44, 2.4)])
    horn(s, [(.72, -.16, -.68, .11, .08), (1.8, .01, -.84, .08, .06), (3.07, .21, -1.02, .03, .03)], [BODY], 5)
    horn(s, [(.72, -.24, .82, .09, .07), (1.5, -.34, 1.2, .06, .05), (2.42, -.44, 1.6, .025, .025)], [BODY], 5)
