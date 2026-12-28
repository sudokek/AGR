"""Hermes: a small shuttle. A beak with long windows, a humped cowl with dark corner vents, a short wide delta with little fins."""
import bmesh
from kit import *

INFO = {
    "nose": {"name": "Window nose", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Shuttle", "seat": [0, .22, -1.6], "side": .5, "back": .45, "good": ["boost", "armor"], "bad": ["strafe"]},
    "cockpit": {"name": "Flight deck", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Short delta", "tip": [3.1, -.42, 1.9], "root": .75, "good": ["accel"], "bad": ["handling"]},
}


def window(s, faces, tone, inset=.08, depth=-.04):
    """one pane over several faces that touch"""
    for f in faces:
        if f in s.skin:
            s.skin.remove(f)
    rim = {f: f[s.tone] for f in faces}
    for r in bmesh.ops.inset_region(s.bm, faces=faces, thickness=inset, depth=depth)["faces"]:
        r[s.tone] = rim[faces[0]]
    for f in faces:
        f[s.tone] = tone


def solid(s, rings, tone, m=1, caps=None):
    """a loft of rings of points, mirrored by m = -1"""
    return s.loft([[(m * x, y, z) for x, y, z in r] for r in rings], tone if callable(tone) else lambda i, j: tone, caps or ((tone, tone) if not callable(tone) else (DARK, DARK)))


def nose(s):
    f = s.hull([(-7.45, .36, .44, .36, -.4, -.48, -.58, .02), (-5.75, .62, 1.16, .84, .04, -.32, -.9, .045), (-3.5, .64, 1.2, .86, .16, -.3, -.92, .05), SEAM],
               lambda i, j: SHADE if j > 2 else BODY, caps=(ACCENT, DARK))
    for k in (0, 1):
        s.panel([f(1, 1)[k]], GLASS, .11, -.04)
        window(s, [f(0, 3)[k], f(1, 3)[k]], GLASS, .085)
    # the raised plate down the middle, from the tip to the cockpit
    rings = [[(-a, y - .1, z), (-a, y + .045, z), (a, y + .045, z), (a, y - .1, z)] for z, a, y in ((-7.35, .16, -.375), (-5.75, .28, .04), (-3.5, .36, .16), (-3.25, .36, .135))]
    s.loft(rings, lambda i, j: ACCENT if j == 1 else DARK, (DARK, DARK))


def body(s):
    top = [SEAM, (-1.7, .62, 1.42, 1.02, .3, -.27, -.95, .1), (.2, .66, 1.55, 1.14, .38, -.27, -1.04, .1), (2.4, .66, 1.55, 1.14, .38, -.27, -1.04, .1), (3.35, .6, 1.38, 1.0, .26, -.27, -.9, .1)]
    s.hull(top, lambda i, j: SHADE if j > 2 else BODY, caps=(DARK, BODY))
    # the stern: a painted frame around a dark hole, and a grating in the middle of it
    s.tail(DARK, .1, -.16, plain=True)
    for x in (.24, .7):
        s.box(x, -.32, 3.27, .07, 1.0, .1, BODY)
    s.box(0, -.32, 3.27, 1.4, .07, .1, BODY, mirror=False)
    # the cowl's hump, dark vents in its four corners
    st = ((.22, .28, .5, .54, .42, .37), (.85, .36, .62, .74, .8, .52), (2.1, .38, .64, .78, .86, .54), (2.75, .26, .56, .72, .56, .42), (3.05, .22, .46, .6, .36, .3))
    f = s.loft([[(-a, t, z), (a, t, z), (b, h, z), (c, .1, z), (-c, .1, z), (-b, h, z)] for z, a, b, c, t, h in st], lambda i, j: ACCENT if j == 0 and i == 1 else BODY if j in (0, 1, 5) else SHADE, (BODY, BODY))
    for i in (0, 2):
        for j in (1, 5):
            s.panel([f[i, j]], DARK, .06, -.05)
    for m in (1, -1):
        # three dark slots on each side of the cockpit
        for z in (-1.25, -.8, -.35):
            y = lambda x: .36 - (x - .64) * .6 + (z + .35) * .045
            solid(s, [[(.95, y(.95) - .1, a), (.95, y(.95) + h, a), (1.27, y(1.27) + h, a), (1.27, y(1.27) - .1, a)] for a, h in ((z - .15, .07), (z + .15, .02))], DARK, m)
        # and a dark intake in each shoulder, narrow at its outer end
        def spot(t, u, out):
            a, b = top[0], top[1]
            p, q = [[r[2], r[5] - r[7]] for r in (a, b)], [[r[3], r[6]] for r in (a, b)]
            hi, lo = [p[0][k] + (p[1][k] - p[0][k]) * t for k in (0, 1)], [q[0][k] + (q[1][k] - q[0][k]) * t for k in (0, 1)]
            return (hi[0] + (lo[0] - hi[0]) * u + out, hi[1] + (lo[1] - hi[1]) * u, a[0] + (b[0] - a[0]) * t)
        solid(s, [[spot(t, u, o) for u, o in ((lo, .025), (hi, .025), (hi, -.12), (lo, -.12))] for t, lo, hi in ((.18, .12, .85), (.93, .1, .2))], DARK, m)


def cockpit(s):
    # a low wedge of glass, and behind it the cowl's shoulders with a dark vent in each corner
    st = [(-1.85, .42, .48, .05, .0), (-.8, .44, .56, .58, .02), (.05, .44, .58, .68, .04), (.55, .42, .82, .9, .26), (1.2, .4, .8, .45, .22), (1.78, .36, .66, .4, .14)]
    f = s.loft([[(-a, t, z), (a, t, z), (b, h, z), (min(b, .54), -.28, z), (-min(b, .54), -.28, z), (-b, h, z)] for z, a, b, t, h in st],
               lambda i, j: DARK if j == 3 or (i < 2 and j in (2, 4)) else ACCENT if j == 0 and i == 3 else BODY if j in (0, 1, 5) else SHADE, (DARK, DARK))
    s.panel([f[0, 0]], GLASS, .06, -.03)
    for j in (1, 5):
        window(s, [f[0, j], f[1, j]], GLASS, .05, -.03)
        s.panel([f[2, j]], DARK, .05, -.05)
    s.panel([f[3, 0]], ACCENT, .07, .03)


def wings(s):
    # thick, with a long bevel under the front edge and an open back
    st = ((.75, -.14, -.8, 3.65, .36, .7), (2.75, -.27, .7, 3.15, .3, .5), (3.1, -.36, 1.05, 2.95, .14, .15))
    for m in (1, -1):
        f = solid(s, [[(x, y, a), (x, y - .07, a - .02), (x, y - t, a + c), (x, y - t, b - .12), (x, y, b)] for x, y, a, b, t, c in st],
                  lambda i, j: (ACCENT if j == 0 else SHADE if j in (1, 2) else BODY) if i == 0 else (SHADE if j in (1, 2) else BODY), m, (DARK, ACCENT))
        s.panel([f[0, 1]], DARK, .1, -.05)
        s.panel([f[0, 3]], DARK, .07, -.08)
        # dark thrusters on the back corners
        solid(s, [[(x0, y0, z), (x0, y1, z), (x1, y1 - .06, z), (x1, y0, z)] for z, x0, x1, y0, y1 in ((2.35, 2.62, 3.04, -.4, -.24), (2.6, 2.55, 3.06, -.58, -.1), (3.28, 2.55, 3.06, -.6, -.12))], DARK, m)
    s.box(2.8, -.34, 3.27, .3, .16, .08, METAL)
    s.plate([(1.95, -.3, .95, 3.05, .07, UP), (2.12, .32, 1.95, 3.05, .05, UP), (2.18, .52, 2.4, 2.95, .03, UP)], ACCENT, SHADE)
