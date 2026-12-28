"""Apollo: a long ramp of a hull with louvers on its shoulders, a flat stubby nose wing on a black neck, a black coffin of a hood, side skirts."""
from kit import *

INFO = {
    "nose": {"name": "Nose wing", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Louvers", "seat": [0, .2, -1.6], "side": .48, "back": 0.0, "good": ["speed", "boost"], "bad": ["strafe"]},
    "cockpit": {"name": "Black hood", "good": ["armor"], "bad": ["handling"]},
    "wings": {"name": "Side skirts", "tip": [2.8, -1.0, 1.25], "root": 0, "good": ["armor"], "bad": ["strafe"]},
}


def mix(a, b, t):
    return [p + (q - p) * t for p, q in zip(a, b)]


def hatch(s, f, inset=.12, line=.035):
    """a lid with a dark line around it"""
    s.panel([f], DARK, inset, 0)
    s.panel([f], BODY, line, .015)


def nose(s):
    # red hull, black neck a step narrower, and the flat wing in front
    f = s.hull([(-7.2, .6, .7, .6, -.36, -.5, -.68, .05), (-5.55, .56, .76, .58, -.08, -.4, -.74, .07), (-5.5, .62, .84, .64, -.02, -.39, -.8, .08), SEAM],
        lambda i, j: DARK if i < 2 or j == 2 else SHADE if j > 2 else BODY)
    # across the ship: z and y of the front, the top's bend and the back
    rings = []
    for x, z0, z1, top, low, back in ((-1.24, -7.55, -7.0, -.8, -.93, -.8), (-.74, -7.95, -6.85, -.5, -.86, -.28), (.74, -7.95, -6.85, -.5, -.86, -.28), (1.24, -7.55, -7.0, -.8, -.93, -.8)):
        c = (z1 - z0) * .3
        rings.append([(x, low + .03, z0), (x, top, z0 + .06), (x, top + (back - top) * .5 + .05, z0 + c), (x, back, z1), (x, low + .06, z1), (x, low, z0 + c)])
    g = s.loft(rings, lambda i, j: SHADE if j in (4, 5) else BODY, (BODY, BODY))
    # the slot in its flat face, with a bright lip under it
    s.panel([g[1, 0]], DARK, .08, -.1)
    s.box(0, -.79, -7.93, .8, .07, .12, ACCENT, mirror=False)


def body(s):
    # the skirt's front half: flares out from the seam, black corner at the back
    k = s.hull([(-2.994, .5, .76, .5, -.44, -.54, -.68, .02), (-1.3, .8, 1.18, .86, -.3, -.64, -.92, .06), (.6, .95, 1.53, 1.2, -.26, -.74, -1.04, .1),
        (2.0, .95, 1.53, 1.2, -.26, -.76, -1.06, .1), (3.15, .85, 1.16, 1.05, -.34, -.7, -1.0, .1)], lambda i, j: DARK if i == 3 and j in (1, 2) else SHADE if j > 2 else BODY)
    for q in k(2, 1):
        hatch(s, q, .16)
    a, b, c = (-1.3, .56, .98, .7, .3, -.2, -.86, .06), (.6, .58, 1.1, .8, .4, -.16, -.9, .06), (2.7, .56, 1.08, .8, .4, -.16, -.86, .06)
    f = s.hull([SEAM, a, b, c, (3.4, .5, .96, .74, .3, -.22, -.8, .06)], lambda i, j: DARK if j == 2 else SHADE if j > 2 else BODY)
    s.tail()
    # shoulders: a stripe, then the louvers
    s.panel(f(0, 1), ACCENT, .11, -.02)
    s.panel(f(1, 1), DARK, .07, -.07)
    for i in range(6):
        z = -1.06 + i * .28
        p, q = mix(a, b, (z + 1.3) / 1.9), None
        top, low = (p[1], p[4]), (p[2], p[5] + p[7])
        u, v = mix(top, low, .12), mix(top, low, .88)
        for m in (1, -1):
            s.loft([[(m * (x - .05), y - .05, z), (m * (x + .035), y + .03, z + .02), (m * (x - .05), y - .05, z + .2)] for x, y in (u, v)], lambda i, j: SHADE, (SHADE, SHADE))


def cockpit(s):
    # one pane ahead and one on each side
    rings = [[(a, t, z), (b, 0, z), (b * .8, -.3, z), (-b * .8, -.3, z), (-b, 0, z), (-a, t, z)] for z, a, b, t in ((-1.9, .38, .47, .05), (-.55, .42, .53, .6), (.3, .36, .5, .6))]
    g = s.loft(rings, lambda i, j: DARK if i == 0 or j in (1, 2, 3) else BODY, (DARK, DARK))
    for j in (5, 0, 4):
        s.panel([g[0, j]], GLASS, .05, -.025)
    # the hood: a long black coffin whose tip lies on the glass
    st = [(-1.08, (.05, .5), (.1, .44), (.08, .38), (.05, .34)), (-.55, (.24, .78), (.46, .64), (.44, .44), (.3, .36)), (.12, (.32, .84), (.72, .5), (.52, .1), (.44, -.3)),
        (1.1, (.27, .5), (.6, .3), (.5, .02), (.42, -.3)), (1.78, (.22, .34), (.48, .18), (.42, 0), (.36, -.3))]
    rings = [[(x, y, z) for x, y in half + tuple((-x, y) for x, y in reversed(half))] for z, *half in ((z, *h) for z, *h in st) for half in [tuple(half)]]
    f = s.loft(rings, lambda i, j: DARK, (DARK, DARK))
    s.panel([f[2, 7]], METAL, .08, -.03)
    for i in (1, 2):
        for j in (0, 6):
            s.panel([f[i, j]], DARK, .05, -.03)
    # hinges at its end
    s.box(.13, .33, 1.68, .12, .09, .2, METAL)


def wings(s):
    for m in (1, -1):
        rings = []
        for x, y, z0, zc, z1, t in ((.75, -.3, -.95, 2.1, 3.0, .15), (1.8, -.44, -.5, 2.0, 2.95, .13), (2.7, -.88, .15, 1.75, 2.45, .11), (2.82, -1.1, .3, 1.7, 2.3, .1)):
            rings.append([(m * x, y - .03, z0), (m * x, y + t, z0 + .3), (m * x, y + t, zc), (m * x, y + t * .7, z1), (m * x, y - t, z1), (m * x, y - t, z0 + .3)])
        f = s.loft(rings, lambda i, j: SHADE if j == 4 else DARK if j in (0, 5) or (j in (2, 3) and i) else BODY, (BODY, BODY))
        hatch(s, f[1, 1], .17, .04)
        s.panel([f[1, 2]], DARK, .07, -.06)
        for x, z in ((2.02, .16), (2.02, 1.7), (2.5, .52), (2.5, 1.52)):
            s.box(m * x, -.44 - (x - 1.8) * .49 + .13, z, .07, .05, .07, DARK, mirror=False)
    # the two black pods over the stern, on a saddle that keeps them there beside any engine
    # (it shares a corner with each pod, so that the game takes them for one piece)
    at = lambda p, q: (.86 + p * .97 + q * .24, .62 - p * .24 + q * .97)
    x, y = at(-.27, -.17)
    half = [(.86, .57, 1.95, 3.0, .07), (x, y, 1.9, 3.0, .08), (.36, .2, 1.5, 2.9, .09)]
    s.plate([(-u, *r) for u, *r in half] + [(0, .24, 1.4, 2.9, .09)] + half[::-1], BODY, DARK, mirror=False)
    for m in (1, -1):
        rings = []
        for z, w, h in ((1.75, .2, .1), (1.9, .27, .17), (3.1, .29, .18), (3.45, .25, .13)):
            pts = [(-w, h * .4), (-w * .7, h), (w * .7, h), (w, h * .4), (w, -h), (-w, -h)]
            rings.append([(m * at(p, q)[0], at(p, q)[1], z) for p, q in pts])
        s.loft(rings, lambda i, j: DARK, (METAL, METAL))
