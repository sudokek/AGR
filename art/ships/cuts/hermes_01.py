"""Hermes: two long wedges side by side with an open gap between their points and the pilot slung in the middle."""
from kit import *

INFO = {
    "nose": {"name": "Long prongs", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Twin wedges", "seat": [0, .19, -1.6], "side": .72, "back": .3, "good": ["speed", "boost"], "bad": ["strafe"]},
    "cockpit": {"name": "Keyhole", "good": ["speed"], "bad": ["handling"]},
    "wings": {"name": "Side prongs", "tip": [3.08, -.3, 1.6], "root": .75, "good": ["speed", "armor"], "bad": ["handling"]},
}
INNER, BEVEL, FLANK, RIM, LOW, BELLY = range(6)


def ring(z, xi, xr, xo, xk, hi, hr, hm, hb, st):
    """one half of the ship: a steep inner wall, a ridge close to it, a long flank that falls away outward"""
    return [(xi, hb + .06, z), (xi, hi, z), (xr, hr, z), (xo, hm + st, z), (xo, hm - st, z), (xk, hb, z)]


def wedge(s, stations, m, front=DARK, bands=()):
    rings = [[(m * x, y, z) for x, y, z in ring(*st)] for st in stations]
    tone = lambda i, j: DARK if j == RIM else SHADE if j in (LOW, BELLY) else ACCENT if (i, j) in bands else BODY
    return s.loft(rings, tone, (front, DARK))


def patch(s, stations, i, side, uv, tone, m, out=.025):
    """a flat piece lying on one face of a wedge. uv: along it from station i on, and across it"""
    a, b = ring(*stations[i]), ring(*stations[i + 1])
    mix = lambda p, q, t: [p[k] + (q[k] - p[k]) * t for k in range(3)]
    pts = [mix(mix(a[side], b[side], u), mix(a[side + 1], b[side + 1], u), v) for u, v in uv]
    d, e = [pts[1][k] - pts[0][k] for k in range(3)], [pts[2][k] - pts[0][k] for k in range(3)]
    n = [d[1] * e[2] - d[2] * e[1], d[2] * e[0] - d[0] * e[2], d[0] * e[1] - d[1] * e[0]]
    size = math.sqrt(sum(c * c for c in n))
    n = [c / size * out for c in n]
    s.loft([[(m * (p[0] + n[0] * w), p[1] + n[1] * w, p[2] + n[2] * w) for p in pts] for w in (-1, 1)], lambda i, j: tone, (tone, tone))


def stern(s, f, x, y, w, h, z, m):
    """the grille in a wedge's back: bars across a dark hole"""
    s.panel([f["back"]], DARK, .08, -.14)
    for k in (-1, 0, 1):
        s.box(m * x, y + h * k, z - .06, w, h * .45, .12, METAL if k else ACCENT, mirror=False)


def nose(s):
    # the bridge between the prongs ends in a straight lip, dark underneath
    s.hull([(-4.5, .42, .5, .4, .0, -.08, -.22, .03), (-4.2, .46, .64, .47, .04, -.25, -.62, .05), SEAM], skin())
    st = [(-8.0, .44, .48, .60, .55, -.47, -.45, -.54, -.63, .02), (-6.9, .44, .56, .88, .70, -.22, -.17, -.48, -.77, .04),
          (-5.2, .42, .62, 1.12, .82, -.03, .04, -.41, -.84, .06), (-4.3, .32, .66, 1.18, .86, .03, .10, -.36, -.86, .07), (-3.006, .32, .72, 1.18, .88, .07, .14, -.3, -.85, .07)]
    for m in (1, -1):
        f = wedge(s, st, m)
        for i in (0, 1):
            s.panel([f[i, INNER]], ACCENT, .07, -.03)
        s.panel([f[1, FLANK]], ACCENT, .09, -.03)
        s.panel([f[2, FLANK], f[1, LOW]], ACCENT, .09, -.03)
        s.panel([f[3, BEVEL]], DARK, .07, -.03)
        s.panel([f["back"]], METAL, .1, -.08)


def body(s):
    # the low deck in the middle, a trench between the two wedges
    s.hull([SEAM, (-1.6, .56, .92, .62, .29, -.32, -.8, .09), (.2, .58, .92, .64, .31, -.3, -.84, .1), (2.3, .56, .92, .62, .2, -.3, -.8, .1), (3.0, .36, .7, .44, .02, -.28, -.6, .07)], skin())
    s.tail()
    st = [(-2.994, .5, .72, 1.18, .88, .07, .13, -.3, -.84, .07), (-1.4, .68, .92, 1.45, 1.05, .29, .36, -.27, -.96, .08), (.4, .66, .98, 1.68, 1.22, .44, .56, -.22, -1.02, .09),
          (2.0, .66, 1.02, 1.76, 1.26, .58, .72, -.2, -1.02, .1), (2.95, .68, 1.04, 1.70, 1.24, .60, .74, -.2, -.98, .1), (3.45, .76, 1.04, 1.42, 1.14, .42, .54, -.22, -.82, .08)]
    for m in (1, -1):
        f = wedge(s, st, m)
        s.panel([f[0, FLANK]], ACCENT, .1, -.03)
        s.panel([f[1, LOW]], ACCENT, .12, -.03)
        # the black stroke that runs from the ridge forward and down
        patch(s, st, 2, FLANK, [(.02, .98), (.95, .0), (1.0, .0), (1.0, .32), (.42, .98)], DARK, m)
        patch(s, st, 2, BEVEL, [(.45, .1), (.95, .1), (.95, .9), (.45, .9)], DARK, m)
        stern(s, f, 1.08, -.14, .42, .2, 3.45, m)
        # bumpers on the lower corners
        s.loft([[(m * x, y, z) for x, y in ((1.25, -.35), (a, -.32), (a, -.62), (b, -.9), (1.15, -.85))] for z, a, b in ((2.1, 1.72, 1.5), (2.3, 1.84, 1.6), (3.05, 1.82, 1.58), (3.3, 1.66, 1.45))], lambda i, j: DARK, (DARK, DARK))


def cockpit(s):
    # from above it is a keyhole: a narrow cabin with one flat pane, and a wide deck with cut corners behind it
    st = [(-1.85, .40, .47, .05), (-.85, .37, .53, .56), (-.1, .33, .54, .64), (.2, .36, .56, .56), (.5, .56, .74, .44), (1.25, .56, .74, .43), (1.7, .30, .48, .16)]
    rings = [[(a, t, z), (b, 0, z), (b * .74, -.3, z), (-b * .74, -.3, z), (-b, 0, z), (-a, t, z)] for z, a, b, t in st]
    f = s.loft(rings, lambda i, j: DARK if j in (1, 2, 3) or (j != 5 and i in (0, 1, 3, 5)) or (i == 0) else BODY, (DARK, DARK))
    s.panel([f[0, 5]], GLASS, .05, -.02)
    for j in (0, 4):
        s.panel([f[0, j]], GLASS, .04, -.02)
        s.panel([f[1, j]], GLASS, .05, -.02)
        s.panel([f[4, j]], ACCENT, .08, -.03)
    s.panel([f[1, 5]], BODY, .07, .03)
    # the round hatch on the deck
    s.lathe(0, .4, .86, [(-.05, .31), (.07, .31), (.07, .22), (.045, .22)], [DARK, DARK, DARK, BODY], axis="y", sides=8, mirror=False)


def wings(s):
    # the ship's two halves once more, further out: long wedges that point ahead
    st = [(-2.35, 2.12, 2.16, 2.27, 2.22, -.38, -.36, -.44, -.52, .02), (-.9, 2.08, 2.22, 2.62, 2.40, -.14, -.08, -.40, -.70, .05), (.7, 2.04, 2.3, 2.92, 2.55, .10, .20, -.34, -.82, .07),
          (2.3, 2.04, 2.34, 3.04, 2.6, .30, .42, -.30, -.84, .08), (3.2, 2.08, 2.36, 2.98, 2.58, .33, .44, -.30, -.8, .08), (3.7, 2.2, 2.4, 2.74, 2.5, .18, .28, -.32, -.66, .06)]
    for m in (1, -1):
        f = wedge(s, st, m)
        s.panel([f[0, INNER], f[1, INNER]], ACCENT, .06, -.03)
        s.panel([f[1, FLANK]], ACCENT, .09, -.03)
        patch(s, st, 2, FLANK, [(.05, .98), (.95, .0), (1.0, .0), (1.0, .36), (.5, .98)], DARK, m)
        stern(s, f, 2.42, -.2, .3, .15, 3.7, m)
        s.loft([[(m * x, y, z) for x, y in ((2.6, -.4), (a, -.38), (a, -.6), (b, -.8), (2.5, -.7))] for z, a, b in ((2.45, 3.0, 2.8), (2.6, 3.1, 2.88), (3.25, 3.08, 2.86), (3.45, 2.92, 2.74))], lambda i, j: DARK, (DARK, DARK))
    # held only at the stern, so that the gap between them and the body stays open ahead
    s.plate([(.75, -.29, 1.5, 3.35, .07), (1.3, -.3, 1.3, 3.35, .1), (2.25, -.36, .7, 3.4, .13)], BODY, SHADE)
