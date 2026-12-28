"""Boreas: a flat manta, nearly all wing, with two long horns in front."""
from kit import *

INFO = {
    "nose": {"name": "Manta horns", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Stingray", "seat": [0, .13, -1.6], "side": .75, "back": 0.0, "good": ["strafe", "handling"], "bad": ["accel"]},
    "cockpit": {"name": "Low canopy", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Manta wings", "tip": [3.14, -.9, 3.0], "root": .72, "good": ["handling", "strafe"], "bad": ["speed"]},
}

# The edge all round the ship is a thin line of accent, the belly is shaded.
SIDE = lambda i, j: ACCENT if j == 2 else SHADE if j > 2 else BODY


def sheet(s, sections, c, tone, edge):
    """a plate whose sharpened front and back keep the same depth c, however long it is"""
    out = []
    for m in (1, -1):
        rings = []
        for x, y, a, b, t in sections:
            pts = [(0, a), (t, a + c), (t, b - c), (.35 * t, b), (-.35 * t, b), (-t, b - c), (-t, a + c)]
            rings.append([(m * x, y + d, z) for d, z in pts])
        out.append(s.loft(rings, lambda i, j: edge if j in (0, 6, 3) else SHADE if j in (4, 5) else tone, (tone, edge)))
    return lambda i, j: [f[i, j] for f in out]


def nose(s):
    tone = lambda i, j: ACCENT if j == 2 else SHADE if j > 2 else DARK if i == 0 else BODY
    h = s.hull([(-5.5, .28, .52, .33, -.32, -.45, -.60, .02), (-4.7, .50, .92, .58, -.12, -.42, -.74, .04), (-3.7, .56, 1.02, .66, .05, -.38, -.82, .06), SEAM], tone)
    s.panel(h(1, 1), DARK, .1)
    s.plate([(.55, -.42, -5.2, -3.2, .12), (1.02, -.47, -6.3, -3.1, .10), (1.24, -.5, -7.6, -4.0, .04)], BODY, ACCENT)


def body(s):
    h = s.hull([SEAM, (-2.0, .66, 1.28, .86, .21, -.37, -.90, .06), (-.4, .82, 1.74, 1.12, .36, -.34, -.96, .055), (1.5, .84, 1.88, 1.18, .38, -.32, -.90, .06),
                (2.7, .78, 1.86, 1.06, .28, -.32, -.78, .06), (3.2, .64, 1.56, .92, .16, -.32, -.64, .05)], SIDE)
    s.panel(h(0, 1), DARK, .08, -.1)
    s.panel(h(1, 1), SHADE, .16, -.05)
    s.panel(h(2, 1), DARK, .2, -.05)
    s.panel(h(3, 1), SHADE, .16)
    s.panel(h(2, 3), DARK, .2)
    s.tail(DARK, .1, plain=True)
    s.box(0, -.2, 3.15, 1.0, .08, .18, LIGHT, mirror=False)
    s.box(1.2, -.32, 3.16, .55, .08, .18, ACCENT)
    s.vents(0, .4, 1.3, .8, 1.2, 6, -.08)


def cockpit(s):
    s.cab([(-1.9, .28, .60, .06, -.02), (-1.15, .46, .84, .46, .0), (-.3, .52, .88, .70, .02), (.45, .47, .80, .69, .04), (1.75, .22, .40, .22, .02)], [GLASS, GLASS, DARK, BODY], sill=-.3)


def wings(s):
    f = sheet(s, [(.72, -.33, -.75, 2.6, .13), (1.6, -.33, -.5, 2.8, .12), (2.4, -.34, .2, 3.0, .09), (2.92, -.46, 1.1, 3.4, .07), (3.14, -.92, 2.1, 4.0, .04)], .22, BODY, ACCENT)
    s.panel(f(0, 1), DARK, .16, -.04)
    s.panel(f(1, 1), SHADE, .16, -.03)
    # tail fins lean out
    s.plate([(1.72, -.38, .8, 2.7, .09, UP), (1.9, .1, 1.3, 3.0, .08, UP), (2.3, 1.05, 2.5, 3.8, .05, UP)], SHADE, ACCENT)
