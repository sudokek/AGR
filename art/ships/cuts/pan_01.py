"""Pan: one colossal radial engine out in front, a stubby capsule with a big framed window bolted on behind, caged pods."""
from kit import *

INFO = {
    "nose": {"name": "Radial drill", "good": ["accel", "boost"], "bad": ["speed"]},
    "body": {"name": "Engine block", "seat": [0, .22, -1.6], "side": .22, "back": 0.0, "good": ["accel"], "bad": ["handling"]},
    "cockpit": {"name": "Stub cabin", "good": ["handling"], "bad": ["speed"]},
    "wings": {"name": "Caged pods", "tip": [2.98, -.2, 1.5], "root": .75, "good": ["boost"], "bad": ["handling"]},
}
Y = -.22  # the middle of the big engine


def nose(s):
    # the engine's hub, drill tip first
    s.lathe(0, Y, -7.05, [(-.75, .04), (-.28, .27), (-.2, .36), (.12, .2), (.3, .42), (.6, .52), (2.3, .56)], [ACCENT, METAL, DARK, METAL, DARK, BODY], sides=8, mirror=False)
    # collar, dark waist and metal neck are the hull itself
    s.hull([(-4.95, .4, .76, .4, .46, Y, -.9, .28), (-4.82, .46, .88, .46, .56, Y, -1.0, .32), (-4.3, .46, .9, .46, .56, Y, -1.0, .32), (-3.95, .44, .8, .46, .3, -.26, -.86, .2), SEAM],
        lambda i, j: (ACCENT, ACCENT, DARK, METAL if j < 2 else DARK if j == 2 else SHADE)[i])
    for i in range(7):
        a = 360 * i / 7
        s.spoke(0, Y, a, .4, .8, -6.3, -5.2, .14, METAL)
        s.spoke(0, Y, a, .72, .93, -6.42, -5.1, .19, BODY)
        s.spoke(0, Y, a, .6, .74, -5.3, -4.75, .06, METAL)
    s.plate([(.7, -.42, -4.3, -3.02, .1), (1.22, -.47, -3.55, -3.01, .1)], DARK)


def body(s):
    h = s.hull([SEAM, (-2.5, .66, 1.06, .72, .24, -.32, -.9, .12), (-1.6, .72, 1.12, .78, .34, -.3, -.94, .13), (1.2, .74, 1.2, .82, .42, -.3, -.98, .15), (2.8, .5, .85, .56, .2, -.3, -.78, .11)], skin((0,)))
    s.panel(h(2, 1), SHADE, .1, -.05)
    s.panel(h(3, 1), SHADE, .12, -.04)
    s.tail()
    # two of the engine's fat blocks clamped to each flank, a dark running board between them
    for m in (1, -1):
        for a in (62, 122):
            s.spoke(0, -.3, m * a, .7, 1.22, -2.05, -.65, .12, DARK)
            s.spoke(0, -.3, m * a, 1.18, 1.4, -2.3, -.4, .19, BODY)
            s.spoke(0, -.3, m * a, 1.1, 1.43, -.95, -.7, .22, ACCENT)
    s.plate([(.85, -.38, -2.97, .3, .1), (1.7, -.48, -2.3, .1, .1)], DARK)
    s.vents(.42, .4, 1.5, .3, .7, 4, -.12)
    s.vents(-.42, .4, 1.5, .3, .7, 4, -.12)


def cockpit(s):
    s.cab([(-1.85, .36, .6, .1, 0), (-1.1, .48, .69, .88, 0), (.1, .48, .69, .97, 0), (1.6, .26, .5, .24, 0)], [GLASS, GLASS, BODY], sill=-.3)
    # a clamp round the back of the glass, like the engine's collar
    rings = []
    for z, w, b, h in ((.0, .53, .74, 1.03), (.28, .52, .73, .93)):
        half = [(w, h), (b, 0), (.54, -.28)]
        rings.append([(x, y, z) for x, y in half + [(-x, y) for x, y in reversed(half)]])
    s.loft(rings, lambda i, j: ACCENT, (DARK, DARK))
    # a small pair of the engine's fat blocks behind it, and slats down the back
    for m in (1, -1):
        s.spoke(0, .02, m * 52, .4, .8, .48, 1.0, .09, METAL)
        s.spoke(0, .02, m * 52, .76, .97, .34, 1.14, .14, BODY)
    s.vents(0, .73, .62, .36, .56, 4, -.27)


def wings(s):
    s.plate([(.75, -.3, -.6, 1.7, .16), (2.3, -.2, .1, 2.1, .12)], SHADE)
    for m in (1, -1):
        x, y = m * 2.55, -.2
        s.lathe(x, y, -.55, [(0, .16), (.12, .38), (.6, .43), (.78, .43), (.8, .2)], [DARK, BODY, ACCENT, DARK], sides=8, mirror=False)
        s.lathe(x, y, 2.5, [(0, .22), (.05, .42), (.45, .42), (.75, .3)], [DARK, BODY, DARK], sides=8, mirror=False)
        s.lathe(x, y, .2, [(0, .14), (.6, .22), (1.7, .22), (2.35, .12)], [LIGHT, LIGHT, LIGHT], sides=6, mirror=False)
        for i in range(6):
            s.spoke(x, y, 60 * i, .33, .4, .1, 2.6, .035, METAL)
    s.plate([(2.55, .12, -.3, .7, .09, UP), (2.9, 1.2, .8, 1.7, .04, UP)], ACCENT, DARK)
