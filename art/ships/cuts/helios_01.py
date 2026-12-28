"""Helios: a needle through a flat sun ring with teeth. Every part carries a ring of its own size."""
from kit import *

INFO = {
    "nose": {"name": "Ringed spike", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Halo", "seat": [0, .19, -1.6], "side": .1, "back": 0.0, "good": ["handling"], "bad": ["armor"]},
    "cockpit": {"name": "Sun canopy", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Sun ring", "tip": [3.08, -.35, .6], "root": .65, "good": ["strafe", "handling"], "bad": ["armor"]},
}


def sun(s, y, z, rx, rz, w, h, teeth, tooth, a0=0, a1=360, step=15, floor=None):
    """A flat oval ring, accent all along its outer edge, with blocky teeth on it at the angles in teeth
    (0 is ahead). a0 to a1: the stretch of it on the right, doubled on the left if it isn't whole.
    floor: how far down its underside runs, if not as far as its top."""
    whole = a1 - a0 >= 360
    ring = [(-w, 0), (-w * .5, h), (w * .5, h), (w, 0), (w * .5, -h), (-w * .5, -h)]
    if floor is not None:
        ring = [(-w * .7, floor - y), (-w * .7, h), (w * .5, h), (w, 0), (w * .5, floor - y)]

    def at(deg, d):
        a = math.radians(deg)
        nx, nz = math.sin(a) / rx, -math.cos(a) / rz
        l = math.hypot(nx, nz)
        return rx * math.sin(a) + d * nx / l, z - rz * math.cos(a) + d * nz / l

    for m in (1,) if whole else (1, -1):
        rings, n = [], round((a1 - a0) / step)
        for i in range(n + 1):
            deg = a0 + (a1 - a0) * i / n
            rings.append([(m * at(deg, d)[0], y + u, at(deg, d)[1]) for d, u in ring])
        s.loft(rings, lambda i, j: ACCENT if j in (2, 3) else SHADE if j in (4, 5) else BODY, (None, None) if whole else (ACCENT, ACCENT))
    for deg in teeth:
        x, zz = at(deg, w * .7)
        s.box(x, y, zz, *tooth, ACCENT, .5)


def nose(s):
    s.hull([(-7.9, .05, .11, .07, -.35, -.41, -.48, .02), (-5.7, .2, .33, .23, -.13, -.39, -.61, .05), (-4.1, .32, .52, .37, .02, -.38, -.73, .06), SEAM], skin((0,)))
    sun(s, -.38, -4.4, 1.0, .98, .16, .1, (42, 66, 114), (.17, .26, .34), step=18)


def body(s):
    s.hull([SEAM, (-1.4, .58, .92, .64, .3, -.34, -.86, .1), (1.4, .62, 1.0, .7, .42, -.32, -.88, .12), (3.2, .44, .7, .48, .2, -.32, -.72, .09)], skin((1,)))
    s.tail()
    sun(s, -.4, -1.25, 1.58, 1.33, .23, .15, (42, 66, 114, 138), (.24, .36, .46))
    for z in (-1.8, -.7):
        s.plate([(.7, -.4, z - .2, z + .2, .08), (1.45, -.4, z - .15, z + .15, .07)], SHADE)


def cockpit(s):
    s.canopy(-1.9, 1.7, .55, 0, .72, .64, DARK)
    sun(s, .1, -.15, .7, 1.62, .13, .13, (48, 84, 122), (.15, .5, .4), step=360 / 14, floor=-.27)
    s.plate([(0, .2, .35, 1.65, .1, UP), (0, .72, .85, 1.19, .04, UP)], BODY, ACCENT, mirror=False)


def wings(s):
    sun(s, -.35, .3, 2.72, 2.5, .36, .2, (40, 63, 117, 142), (.34, .5, .7), 16, 164, 12.4)
    s.plate([(.7, -.34, -.35, .55, .12), (2.6, -.35, -1.15, -.6, .1)], SHADE)
    s.plate([(.7, -.34, 1.2, 1.9, .12), (2.5, -.35, 1.45, 2.0, .1)], SHADE)
    s.plate([(0, .2, .8, 2.7, .1, UP), (0, 1.3, 2.2, 3.5, .05, UP)], BODY, ACCENT, mirror=False)
