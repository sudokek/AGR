"""Yaksha: the guardian of hidden treasure. One side is the ship, and the other its golden vault."""
from kit import *

INFO = {
    "nose": {"name": "Vault prow", "good": ["armor"], "bad": ["handling"]},
    "body": {"name": "Strongbox", "seat": [0, .24, -1.6], "side": .3, "back": 0.0, "good": ["armor", "boost"], "bad": ["speed"]},
    "cockpit": {"name": "Wheel hatch", "good": ["armor"], "bad": ["accel"]},
    "wings": {"name": "Arch tail", "tip": [3.05, -.2, 1.6], "good": ["strafe"], "bad": ["accel"]},
}


def wheel(s, x, y, z, r, axis="z"):
    """A round door with a wheel to open it."""
    at = (lambda a, b, c: (x + a, y + b, z - c)) if axis == "z" else (lambda a, b, c: (x + a, y + c, z + b))
    ring = lambda r, c, n=10: [at(r * math.cos(math.tau * (q + .5) / n), r * math.sin(math.tau * (q + .5) / n), c) for q in range(n)]
    s.loft([ring(r, -.1), ring(r, .06), ring(r * .86, .1), ring(r * .3, .1), ring(r * .24, .2)], lambda i, j: (METAL, METAL, DARK, METAL)[i], (METAL, METAL))
    for k in range(3):
        a = math.tau * k / 6 + .26
        c, d, w = math.cos(a), math.sin(a), r * .07
        s.loft([[at(q * c + u * d, q * d - u * c, h) for u, h in ((-w, .14), (w, .14), (w, .2), (-w, .2))] for q in (-r * .8, r * .8)], lambda i, j: ACCENT, (ACCENT, ACCENT))


def nose(s):
    s.hull([(-4.9, .4, .7, .5, .0, -.36, -.72, .06), (-4.2, .5, .84, .58, .1, -.36, -.82, .08), SEAM], skin())
    s.hull([(-7.9, .08, .14, .1, -.32, -.42, -.52, .02), (-7.0, .24, .38, .26, -.1, -.38, -.68, .05), (-5.4, .34, .54, .38, .08, -.34, -.8, .07), (-4.0, .34, .54, .38, .1, -.34, -.82, .07), (-3.1, .24, .4, .3, .02, -.36, -.74, .06)], skin((0,)), .66)
    # the vault: strapped, and narrower toward the door in front
    s.hull([(-6.75, .2, .38, .26, -.02, -.35, -.7, .05), (-6.2, .34, .54, .38, .08, -.34, -.8, .07), (-6.0, .38, .58, .42, .13, -.34, -.86, .07), (-4.0, .38, .58, .42, .13, -.34, -.86, .07), (-3.1, .26, .42, .3, .02, -.36, -.76, .06)], lambda i, j: DARK if j == 2 else SHADE if j > 2 else ACCENT, -.66)
    for z in (-5.6, -4.5):
        s.hull([(z, .41, .61, .45, .16, -.34, -.89, .08), (z + .22, .41, .61, .45, .16, -.34, -.89, .08)], lambda i, j: METAL, -.66, (METAL, METAL))
    wheel(s, -.66, -.36, -6.75, .34)


def body(s):
    s.hull([SEAM, (-1.6, .64, 1.0, .74, .34, -.34, -.92, .1), (.4, .66, 1.0, .74, .42, -.3, -.92, .12), (2.5, .52, .9, .64, .32, -.28, -.82, .1), (3.4, .36, .6, .42, .14, -.28, -.6, .07)], skin())
    s.tail()
    # the ship's own side
    h = s.hull([(-2.8, .1, .2, .12, -.06, -.34, -.6, .04), (-1.9, .3, .5, .32, .18, -.32, -.82, .08), (1.0, .32, .52, .34, .24, -.3, -.86, .08), (3.0, .03, .06, .03, -.16, -.3, -.42, .02)], skin((0,)), .84)
    s.panel([h(1, 1)[0]], SHADE, .1)
    # the box, with straps and a lock on its lid
    s.hull([(-2.6, .3, .5, .34, .16, -.32, -.8, .08), (-2.4, .34, .56, .38, .24, -.32, -.86, .08), (2.4, .34, .56, .38, .28, -.3, -.86, .08), (2.6, .3, .5, .34, .2, -.3, -.8, .08)], lambda i, j: DARK if j == 2 else SHADE if j > 2 else ACCENT, -.84, (DARK, METAL))
    for z in (-1.7, -.2, 1.6):
        s.hull([(z, .37, .59, .41, .31, -.31, -.9, .09), (z + .26, .37, .59, .41, .31, -.31, -.9, .09)], lambda i, j: METAL, -.84, (METAL, METAL))
    wheel(s, -.84, .3, .85, .24, "y")


def cockpit(s):
    s.cab([(-1.85, .3, .54, .1, .0), (-1.15, .42, .6, .6, .02), (.0, .44, .6, .74, .04), (.95, .4, .56, .7, .04), (1.7, .26, .42, .32, .02)], [GLASS, GLASS, BODY, SHADE], -.3)
    # the hatch the pilot climbs in through
    s.box(0, .72, .46, .62, .1, .66, SHADE, .9, mirror=False)
    wheel(s, 0, .8, .46, .26, "y")
    s.box(.5, .36, .5, .12, .3, .5, ACCENT, .9)


def wings(s):
    s.plate([(.72, -.32, -.6, 2.2, .16), (2.3, -.28, .5, 2.2, .12), (3.05, -.2, 1.1, 2.1, .06)], BODY, ACCENT)
    # two tails that lean on each other
    s.plate([(.5, .1, 1.2, 3.2, .11, UP), (.32, .85, 2.0, 3.6, .1, UP), (.06, 1.75, 3.0, 4.2, .07, UP)], BODY, ACCENT)
    s.box(0, 1.76, 3.6, .3, .2, 1.3, ACCENT, .8, mirror=False)
    s.plate([(2.98, -.55, 1.3, 2.2, .05, UP), (2.98, .2, 1.2, 2.5, .05, UP)], ACCENT, SHADE)
