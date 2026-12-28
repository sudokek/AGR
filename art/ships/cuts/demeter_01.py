"""Demeter: a fat round keg with hoops round it, a spike on its nose, a radial engine's cylinders, stubby wings on pads."""
from kit import *

INFO = {
    "nose": {"name": "Spiked dome", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Keg", "seat": [0, .27, -1.6], "side": .42, "back": .12, "good": ["boost", "armor"], "bad": ["handling"]},
    "cockpit": {"name": "Hooped glass", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Four stubs", "tip": [3.12, -.62, 2.55], "root": 0, "good": ["strafe"], "bad": ["speed"]},
}
MID = -.36  # the barrel's middle, up and down
ANGLES = (21, 48, 76, 104, 132, 159)  # from the top, down one side


def at(deg, w, h, y=MID):
    a = math.radians(deg)
    return w * math.sin(a), y + h * math.cos(a)


def round_ring(z, w, h, y=MID):
    """14 points round a barrel, half as many corners again as a hull has"""
    half = [at(a, w, h, y) for a in ANGLES]
    return [(p, q, z) for p, q in [(0, half[0][1])] + half + [(0, half[-1][1])] + [(-p, q) for p, q in reversed(half)]]


def seam_ring():
    """the seam's own outline, with a point more in the middle of both slopes"""
    z, wt, wm, wb, ht, hm, hb, strip = SEAM
    half = [(wt, ht), ((wt + wm) / 2, (ht + hm + strip) / 2), (wm, hm + strip), (wm, hm - strip), ((wm + wb) / 2, (hb + hm - strip) / 2), (wb, hb)]
    return [(p, q, z) for p, q in [(0, ht)] + half + [(0, hb)] + [(-p, q) for p, q in reversed(half)]]


def barrel(s, rings, tones):
    f = s.loft(rings, lambda i, j: SHADE if tones[i] == BODY and 4 <= min(j, 13 - j) else tones[i])
    s.back = f["back"]
    return lambda i, j: [f[i, j], f[i, 13 - j]]


def hoop(s, z, w, h, rise, thick, angles, y=MID, tone=SHADE, sink=.08):
    """a band round the barrel, over these angles; all the way round if they come to 360"""
    rows = []
    for a in angles:
        (p, q), (u, v) = at(a, w - sink, h - sink, y), at(a, w + rise, h + rise, y)
        rows.append([(p, q, z - thick), (u, v, z - thick * .7), (u, v, z + thick * .7), (p, q, z + thick)])
    shut = angles[-1] - angles[0] >= 360
    s.loft(rows, lambda i, j: tone, (None, None) if shut else (tone, tone))


def cylinder(s, deg, w, h, z0, z1):
    """one of a radial engine's: metal foot, wide head"""
    for r0, r1, half, a, b, tone in ((.85, 1.14, .15, z0 + .1, z1 - .1, METAL), (1.12, 1.27, .23, z0, z1, SHADE)):
        t = math.radians(deg)
        ox, oy = math.sin(t), math.cos(t)
        rows = []
        for r in (r0, r1):
            x, y = w * r * ox, MID + h * r * oy
            rows.append([(x + oy * k * half, y - ox * k * half, z) for k, z in ((-1, a), (1, a), (1, b), (-1, b))])
        s.loft(rows, lambda i, j: tone, (tone, tone))


def nose(s):
    h = barrel(s, [round_ring(-5.45, .42, .36, -.39), round_ring(-5.1, .78, .6, -.39), round_ring(-4.35, 1.05, .76, -.38), round_ring(-3.35, 1.14, .79, -.35), seam_ring()],
               [DARK, BODY, BODY, BODY])
    for j in (1, 2):
        s.panel(h(2, j), BODY, .08, -.03)
    s.lathe(0, -.4, 0, [(-6.75, .04), (-6.15, .24), (-5.4, .36)], [ACCENT, ACCENT], sides=8, squash=.9)
    hoop(s, -4.3, 1.06, .765, .1, .13, [40, 58, 76, 104, 132, 159, 201, 228, 256, 284, 302, 320], -.35)


def body(s):
    w, h = 1.42, .86
    f = barrel(s, [seam_ring(), round_ring(-2.65, 1.2, .74), round_ring(-1.45, 1.36, .81), round_ring(.7, w, h), round_ring(2.2, 1.34, .82), round_ring(2.75, 1.06, .68), round_ring(3.35, .86, .56)],
               [BODY, BODY, ACCENT, BODY, BODY, DARK])
    s.tail()
    for j in (2, 3):
        s.panel(f(2, j), ACCENT, .1, -.04)
    # hoops: the front one is open on top, where a cockpit stands
    hoop(s, -1.45, 1.36, .81, .13, .13, [46, 76, 104, 132, 159, 201, 228, 256, 284, 314])
    hoop(s, 2.2, 1.34, .82, .1, .13, [21, 48, 76, 104, 132, 159, 201, 228, 256, 284, 312, 339, 381])
    for a in (24, 52):  # above the wings, clear of where they leave the body
        for m in (1, -1):
            cylinder(s, m * a, w, h, .85, 1.65)


def cockpit(s):
    # one huge framed glasshouse, a long solid back, and two of the barrel's hoops over it
    st = [(-1.9, .38, .76, .12, -.02), (-1.0, .46, .84, .82, .0), (.12, .47, .82, .98, .02), (1.7, .2, .5, .2, .0)]
    tones = (GLASS, GLASS, BODY)
    rings = []
    for z, a, b, top, low in st:
        half = [(a, top), (b, low), (min(b * .8, .56), low - .28)]
        rings.append([(x, y, z) for x, y in [(0, top)] + half + [(0, low - .28)] + [(-x, y) for x, y in reversed(half)]])
    f = s.loft(rings, lambda i, j: DARK if min(j, 7 - j) >= 2 else tones[i])
    for i in range(3):
        for j in (0, 1, 6, 7):
            g = f[i, j]
            if tones[i] == GLASS:
                g[s.tone] = DARK
                s.panel([g], GLASS, .05, -.03)
            else:
                s.panel([g], ACCENT if j in (1, 6) else BODY, .07, .03)
    for (z, a, b, top, low), rise in ((st[1], .045), (st[2], .08)):
        line = [(b + rise, low - .1), (a + rise * .8, top + rise), (-a - rise * .8, top + rise), (-b - rise, low - .1)]
        inner = [(b - .08, low - .1), (a - .06, top - .08), (-a + .06, top - .08), (-b + .08, low - .1)]
        s.loft([[(*q, z - .1), (*p, z - .08), (*p, z + .08), (*q, z + .1)] for p, q in zip(line, inner)], lambda i, j: SHADE, (SHADE, SHADE))


def wings(s):
    for z in (-.4, 2.5):
        s.plate([(.75, -.32, z - .9, z + .9, .17), (2.0, -.46, z - .55, z + .85, .14), (2.75, -.58, z - .25, z + .75, .1)], BODY, DARK)
        for m in (1, -1):
            # the pad: a thick sole with a sloping front
            s.loft([[(m * (2.77 + a * k), y, zz) for a, y in ((-.27, t), (.27, t), (.35, u), (.35, b), (-.35, b), (-.35, u))] for zz, k, t, u, b in ((z - .95, .62, -.56, -.6, -.72), (z - .45, 1, -.4, -.47, -.8), (z + 1.0, 1, -.4, -.47, -.8))],
                   lambda i, j: BODY if j == 0 else SHADE, (SHADE, SHADE))
    s.plate([(0, .2, .7, 2.8, .14, UP), (0, .55, 1.0, 2.9, .12, UP), (0, 1.4, 2.3, 3.6, .06, UP)], ACCENT, SHADE, mirror=False)
