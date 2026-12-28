"""Kanthaka: the white horse that ran all night. A bent wing across the tip, blankets over its flanks and wings like a W."""
from kit import *

INFO = {
    "nose": {"name": "Boomerang", "good": ["handling", "strafe"], "bad": ["armor"]},
    "body": {"name": "Saddle scoops", "seat": [0, .22, -1.6], "side": .5, "back": 0.0, "good": ["boost", "accel"], "bad": ["strafe"]},
    "cockpit": {"name": "Draped canopy", "good": ["accel"], "bad": ["boost"]},
    "wings": {"name": "W wings", "tip": [2.5, -.85, 1.7], "good": ["handling", "speed"], "bad": ["boost"]},
}


def nose(s):
    h = s.hull([(-7.4, .22, .36, .26, -.24, -.42, -.6, .04), (-5.4, .4, .62, .44, .04, -.38, -.74, .06), SEAM], skin())
    s.panel(h(1, 1), ACCENT, .13, -.05)
    s.plate([(0, -.44, -7.75, -6.75, .1), (.7, -.46, -7.95, -7.0, .085), (1.24, -.52, -7.3, -6.6, .03)], ACCENT, SHADE)
    s.plate([(0, -.5, -6.9, -6.0, .06, UP), (0, -.86, -6.6, -6.1, .03, UP)], SHADE, ACCENT, mirror=False)


def body(s):
    s.hull([SEAM, (-1.6, .62, .92, .66, .32, -.34, -.9, .1), (1.2, .6, .92, .64, .4, -.3, -.9, .12), (2.55, .54, .88, .58, .32, -.29, -.84, .11), (3.4, .36, .56, .4, .14, -.28, -.66, .08)], skin())
    s.tail()
    # a scoop on each flank that takes air in, with a blanket over it, and a slot where it comes out again
    for m in (1, -1):
        before = set(s.bm.faces)
        s.hull([(-2.3, .26, .42, .3, .2, -.2, -.66, .05), (-2.0, .36, .58, .4, .36, -.16, -.78, .06), (-.8, .4, .62, .42, .46, -.14, -.84, .08), (.9, .34, .54, .38, .4, -.18, -.8, .08), (2.4, .2, .34, .24, .16, -.24, -.6, .05)], lambda i, j: DARK if j == 2 else SHADE if j >= 3 else ACCENT if i in (1, 2) else BODY, 1.12 * m, (METAL, METAL))
        ends = [f for f in s.bm.faces if f not in before and f[s.tone] == METAL]
        s.panel([f for f in ends if f.calc_center_median().y > 0], DARK, .06, -.4)
        s.panel([f for f in ends if f.calc_center_median().y < 0], DARK, .06, -.2)
        for d in (-.13, .13):
            s.box(1.12 * m + d, -.2, -2.1, .04, .56, .24, METAL, mirror=False)


def cockpit(s):
    s.canopy(-1.9, 1.6, .5, 0, .64, .58, BODY)
    # a blanket over the back of it, with a hem
    for w, z0, z1, tone in ((0, .3, 1.32, ACCENT), (.02, 1.2, 1.36, METAL), (.02, .24, .36, METAL)):
        rows = []
        for z, h, x in ((z0, 0, 0), (z1, 0, 0)):
            t = (z + 1.9) / 3.5
            a, b = .5 * max(math.sin(math.pi * min(t * .85 + .06, 1)) ** .7, .12), .64 * max(math.sin(math.pi * (t * .8 + .05)) ** .8, .1)
            half = [(.45 * a + .03, b + .05 + w), (.85 * a + .06 + w, .66 * b + .03 + w), (a + .07 + w, .02)]
            ring = [(0, b * 1.03 + .05 + w)] + half + [(a - .1, .02), (0, .02)] + [(-p, q) for p, q in ([(a - .1, .02)] + half[::-1])]
            rows.append([(p, q, z) for p, q in ring])
        s.loft(rows, lambda i, j: tone, (tone, tone))
    s.plate([(0, .55, .3, 1.25, .05, UP), (0, .9, .62, 1.0, .03, UP)], BODY, ACCENT, mirror=False)


def wings(s):
    s.plate([(.72, -.24, -.7, 1.9, .16), (1.75, -.9, .3, 2.0, .12), (2.5, -.86, 1.1, 2.4, .08)], BODY, ACCENT)
    s.plate([(2.42, -.95, 1.0, 2.5, .08, (.95, -.3)), (2.75, .1, 1.7, 2.9, .07, (.95, -.3)), (3.1, 1.3, 2.8, 3.6, .025, (.95, -.3))], BODY, ACCENT)
    s.plate([(0, .2, .8, 2.6, .13, UP), (0, 1.0, 2.2, 3.3, .08, UP), (0, 1.3, 2.9, 3.5, .03, UP)], BODY, ACCENT, mirror=False)
