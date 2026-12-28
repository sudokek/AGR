"""Hecate: three of everything. A slim body, a big framed canopy, and finned pods in threes."""
from kit import *

INFO = {
    "nose": {"name": "Duckbill", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Torpedo bay", "seat": [0, .22, -1.6], "side": .15, "back": 0.0, "good": ["speed"], "bad": ["armor"]},
    "cockpit": {"name": "Eight panes", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Finned pods", "tip": [3.1, -.66, 1.0], "root": 0, "good": ["boost", "strafe"], "bad": ["armor"]},
}


def blade(s, x, y, deg, r0, r1, z, deep, lean, thick, tone):
    """One bare swept blade: three-sided, wide at its foot, its tip pushed back."""
    a = math.radians(deg)
    ox, oy, sx, sy = math.sin(a), math.cos(a), math.cos(a), -math.sin(a)
    rings = [[(x + ox * r + sx * d * thick, y + oy * r + sy * d * thick, z + p + e) for d, e in ((0, 0), (1, deep), (-1, deep))] for r, p in ((r0, 0), (r1, lean))]
    s.loft(rings, lambda i, j: tone, (None, tone))


def pod(s, x, y, z, l, r, front=7, back=3, sides=8):
    """A slim torpedo with a dark tip and an accent band, and bare blades round its tail."""
    s.lathe(x, y, z, [(0, r * .2), (l * .12, r * .8), (l * .33, r), (l * .42, r), (l * .66, r * .88), (l, r * .5)], [DARK, SHADE, ACCENT, SHADE, DARK], sides=sides, mirror=False)
    for n, at, out, tone in ((front, .62, 2.25, ACCENT), (back, .8, 1.95, METAL)):
        for i in range(n):
            blade(s, x, y, 360 * i / n, r * .5, r * out, z + l * at, l * .1, l * .12, r * .12, tone)


def nose(s):
    h = s.hull([(-6.3, .32, .52, .32, -.24, -.37, -.53, .04), (-5.2, .5, .86, .54, -.02, -.35, -.68, .06), SEAM], skin((0,)))
    s.panel(h(1, 1), DARK, .1)
    s.plate([(.45, -.38, -6.0, -4.95, .08), (1.23, -.58, -5.3, -4.5, .04)], ACCENT, DARK)
    s.vents(.2, -.17, -5.95, .16, .4, 3, .08)


def body(s):
    h = s.hull([SEAM, (-2.5, .62, 1.05, .7, .2, -.34, -.85, .1), (.5, .66, 1.06, .72, .4, -.3, -.88, .12), (3.2, .42, .7, .46, .22, -.28, -.7, .1)], skin())
    s.tail()
    s.panel(h(0, 1), DARK, .08, -.1)
    s.panel(h(1, 1), DARK, .13)
    s.panel(h(2, 1), ACCENT, .13)
    # three pods slung under the belly
    for x, y, z in ((0, -.95, -2.5), (.9, -.76, -2.0), (-.9, -.76, -2.0)):
        s.lathe(x, y, z, [(0, .05), (.5, .22), (1.5, .28), (1.85, .28), (3.4, .24), (4.7, .13)], [DARK, SHADE, ACCENT, SHADE, DARK], sides=8, mirror=False)
        for deg in (180, 90, 270) if not x else (180, 90 if x > 0 else 270):
            blade(s, x, y, deg, .12, .34 if deg == 180 and not x else .48, z + 3.5, .4, .45, .04, ACCENT)


def cockpit(s):
    s.cab([(-1.88, .36, .68, .12, .0), (-1.0, .48, .74, .78, .02), (.4, .48, .74, .92, .04), (1.75, .16, .38, .16, .02)], [GLASS, GLASS, BODY], sill=-.3)
    # three blades behind the glass
    for deg in (0, 62, -62):
        blade(s, 0, .3, deg, .2, .45 if not deg else .8, .55, .55, .15, .06, ACCENT)


def wings(s):
    # thin at the root (hidden in the body), so that it also passes between stacked engines
    s.plate([(.72, -.39, -.65, 2.3, .03), (1.6, -.3, -.3, 2.15, .11), (2.5, -.66, .45, 2.0, .1)], BODY, ACCENT)
    s.plate([(0, .2, .6, 3.0, .14, UP), (0, 1.46, 1.9, 3.3, .1, UP)], BODY, ACCENT, mirror=False)
    pod(s, 0, 1.46, 1.2, 3.2, .27)
    pod(s, 2.5, -.66, -.35, 3.2, .27)
    pod(s, -2.5, -.66, -.35, 3.2, .27)
