"""Poseidon: a flat trident. Long neck with a gold spearhead, wide deck, long glass drop, two spear booms."""
from kit import *

INFO = {
    "nose": {"name": "Spearhead", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Trident deck", "seat": [0, .24, -1.6], "side": .6, "back": .15, "good": ["armor", "boost"], "bad": ["accel"]},
    "cockpit": {"name": "Trident glass", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Spear booms", "tip": [3.13, -.2, 2.9], "root": .75, "good": ["speed", "strafe"], "bad": ["handling"]},
}


def rib(s, x, base, steps, head=2):
    """A spear lying on the deck. steps: (z, half width, height). The first gaps are its gold head."""
    for m in ((1, -1) if x else (1,)):
        rings = [[(m * x - w, base(z) - .1, z), (m * x - w * .55, base(z) + h, z), (m * x + w * .55, base(z) + h, z), (m * x + w, base(z) - .1, z)] for z, w, h in steps]
        s.loft(rings, lambda i, j: DARK if j == 3 else ACCENT if i < head else SHADE, (ACCENT, DARK))


def nose(s):
    s.hull([(-8.0, .06, .12, .08, -.4, -.48, -.56, .02), (-6.8, .33, .58, .37, -.15, -.45, -.76, .05), (-6.15, .21, .35, .23, -.22, -.45, -.68, .05),
            (-3.95, .33, .54, .37, -.01, -.4, -.82, .075), SEAM], skin((0, 1)))


A, B, C = (-1.5, .8, 1.4, .92, .36, -.34, -.95, .11), (1.1, .94, 1.65, 1.08, .46, -.32, -1.0, .14), (3.0, .78, 1.36, .88, .32, -.3, -.84, .11)


def deck(z):
    a, b = (A, B) if z < B[0] else (B, C)
    return a[4] + (b[4] - a[4]) * (z - a[0]) / (b[0] - a[0])


def body(s):
    s.hull([SEAM, A, B, C], skin())
    s.tail()
    rib(s, .76, deck, [(-.75, .03, .02), (-.1, .19, .12), (.25, .11, .09), (2.9, .13, .11)])
    rib(s, 0, deck, [(.35, .03, .02), (1.0, .19, .14), (1.35, .11, .1), (2.9, .13, .12)])
    # slats on both shoulders
    for i in range(3):
        z = -2.45 + i * .27
        t = (z + 3) / 1.5
        p, q = [[SEAM[k] + (A[k] - SEAM[k]) * t for k in ks] for ks in ((1, 4), (2, 5))]
        q[1] += .1
        a, b = [[p[k] + (q[k] - p[k]) * f for k in (0, 1)] for f in (.25, .8)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        nx, ny = (a[1] - b[1]) / d, (b[0] - a[0]) / d
        for m in (1, -1):
            s.loft([[(m * (x + nx * n), y + ny * n, z + c) for x, y in (a, b)] + [(m * (x + nx * n), y + ny * n, z + c + .13) for x, y in (b, a)] for n, c in ((-.06, 0), (.045, .02))], lambda i, j: DARK, (DARK, DARK))


def cockpit(s):
    z0, z1, w, h = -1.9, 1.75, .6, .64
    s.canopy(z0, z1, w, 0, h, .55, DARK)

    def skinpoint(t, up):
        a = w * math.sin(math.pi * min(t * .85 + .06, 1)) ** .7
        b = h * math.sin(math.pi * (t * .8 + .05)) ** .8
        return ((0, b * 1.03), (0, 1)) if up else ((.85 * a, .62 * b), (.8, .6))
    # three gold tines hold the glass
    for up, start in ((True, .16), (False, .26)):
        for m in ((1,) if up else (1, -1)):
            rings = []
            for t, wide, rise in ((start, .012, .02), (start + .15, .13, .07), (start + .22, .055, .06), (.6, .06, .08), (.75, .07, .1), (.9, .06, .09)):
                (x, y), (nx, ny) = skinpoint(t, up)
                rings.append([(m * (x + nx * n - ny * k), y + ny * n + nx * k, z0 + (z1 - z0) * t) for n, k in ((-.05, -wide), (rise, -wide * .5), (rise, wide * .5), (-.05, wide))])
            s.loft(rings, lambda i, j: ACCENT if i < 3 else BODY, (ACCENT, BODY))


def wings(s):
    X = 2.38
    for m in (1, -1):
        s.hull([(-2.38, .05, .1, .06, -.44, -.5, -.56, .02), (-1.45, .27, .47, .31, -.22, -.48, -.75, .05), (-.95, .18, .3, .2, -.27, -.48, -.71, .05),
                (1.2, .26, .43, .3, -.12, -.45, -.84, .07), (3.0, .32, .52, .37, .0, -.42, -.88, .09), (4.2, .26, .43, .28, -.1, -.42, -.76, .08)], skin((0, 1)), X * m)
        s.tail(METAL, .06)
    s.plate([(.75, -.16, -.7, 2.4, .03), (1.3, -.18, -.5, 2.5, .03), (1.8, -.3, -.3, 2.6, .07), (2.3, -.42, -.1, 2.7, .1)], SHADE)
    s.plate([(2.7, -.42, .9, 3.5, .1), (3.13, -.2, 2.2, 4.3, .05)], ACCENT)
