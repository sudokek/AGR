"""Medusa: nine rocket tubes strapped together with dark bands, a staircase of blunt yellow tips in front."""
from kit import *

INFO = {
    "nose": {"name": "Rocket stairs", "good": ["boost"], "bad": ["handling"]},
    "body": {"name": "Tube bundle", "seat": [0, .22, -1.6], "side": .48, "back": 0.0, "good": ["boost", "armor"], "bad": ["handling"]},
    "cockpit": {"name": "Strapped in", "good": ["boost"], "bad": ["armor"]},
    "wings": {"name": "Rocket rack", "tip": [3.12, -.24, 2.75], "root": .45, "good": ["boost"], "bad": ["strafe"]},
}


def tube(s, x, y, a, b, r, k=1.0, bell=True, neck=True, sides=8):
    """One rocket: a blunt accent tip from z a, an accent ring, a long pipe and a bare metal bell at z b. k: length of the tip."""
    steps = [(a, .34, ACCENT), (a + .26 * k, .78, BODY), (a + .72 * k, 1, ACCENT), (a + .98 * k, 1, BODY)]
    if bell:
        steps += [(b - .52, 1, DARK), (b - .4, .8, METAL), (b, .98, METAL)] if neck else [(b - .45, 1, METAL), (b, .8, METAL)]
    else:
        steps += [(b, 1, BODY)]
    for m in ((1, -1) if x else (1,)):
        rings = [[(m * x + r * q * math.cos(math.tau * (i + .5) / sides), y + r * q * math.sin(math.tau * (i + .5) / sides), z) for i in range(sides)] for z, q, _ in steps]
        f = s.loft(rings, lambda i, j: steps[i][2], (ACCENT, METAL if bell else None))  # without a bell it ends inside the strap
        if bell:
            s.panel([f["back"]], GLOW, r * .16, -r * .3)


def nose(s):
    # the dark strap that holds the tubes is the hull itself, and narrows into the seam
    strap = (.6, 1.17, .66, .19, -.46, -.92, .17)
    s.hull([(-3.72, *strap), (-3.34, *strap), SEAM], lambda i, j: DARK if i == 0 else BODY if j < 2 else DARK if j == 2 else SHADE)
    tube(s, 0, -.53, -7.9, -3.6, .35, bell=False)
    tube(s, .5, -.52, -7.05, -3.6, .31, bell=False)
    tube(s, .88, -.47, -5.95, -3.6, .26, bell=False, sides=6)
    tube(s, .29, -.09, -5.25, -3.6, .26, .85, bell=False)


def body(s):
    s.hull([SEAM, (-1.6, .56, .9, .62, .28, -.36, -.86, .1), (1.2, .56, .92, .62, .36, -.36, -.88, .1), (3.1, .5, .86, .56, .26, -.36, -.8, .1)], skin())
    s.tail()
    tube(s, .66, .06, -2.85, 3.3, .29, .8)
    tube(s, .82, -.52, -2.9, 3.0, .36, .9)
    tube(s, 1.25, -.44, -2.3, 3.5, .29, .8)
    for z in (-1.1, 1.75):
        s.hull([(z - .22, .84, 1.58, .98, .0, -.42, -.94, .2), (z + .22, .84, 1.58, .98, .0, -.42, -.94, .2)], lambda i, j: DARK)


def cockpit(s):
    s.canopy(-1.9, 1.7, .5, 0, .64, .56, DARK)
    tube(s, .52, .21, -1.15, 1.6, .19, .66, neck=False)
    strap = (.32, .77, .42, .72, .22, -.2, .15)
    s.hull([(.0, *strap), (.34, *strap)], lambda i, j: DARK)


def wings(s):
    for a, b in ((-.6, .1), (1.7, 2.35)):
        s.plate([(.72, -.36, a, b, .17), (2.88, -.48, a + .05, b - .05, .36)], DARK)
    tube(s, 1.86, -.42, -2.2, 3.2, .28, .9, neck=False)
    tube(s, 2.5, -.47, -1.3, 3.6, .3, .9)
    s.plate([(2.6, -.42, 1.0, 3.0, .08), (3.12, -.24, 2.1, 3.4, .04)], ACCENT)
    s.plate([(.45, .12, 1.1, 2.9, .1, UP), (.9, 1.35, 2.7, 3.8, .04, UP)], BODY, ACCENT)
