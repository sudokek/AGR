"""Mjolnir: the hammer. A blunt iron head in front, and a handle wound with leather that ends in a knob."""
from kit import *

INFO = {
    "nose": {"name": "War hammer", "good": ["armor", "boost"], "bad": ["speed"]},
    "body": {"name": "Leather grip", "seat": [0, .24, -1.6], "side": 0.0, "back": 0.0, "good": ["handling", "boost"], "bad": ["armor"]},
    "cockpit": {"name": "Wound canopy", "good": ["accel"], "bad": ["handling"]},
    "wings": {"name": "Hammer pods", "tip": [3.1, -.32, 1.5], "good": ["armor", "boost"], "bad": ["strafe"]},
}


def block(s, x0, x1, y, z, high, long, cut, bands=()):
    """The head of a hammer, lying across from x0 to x1: square, with its edges cut off and its ends drawn in."""
    d = .16 if x1 - x0 > 1 else .1
    steps = [(x0, .74), (x0 + d, 1)] + [(x, k) for a, b in bands for x, k in ((a, 1), (a, 1.05), (b, 1.05), (b, 1))] + [(x1 - d, 1), (x1, .74)]
    ring = lambda x, k: [(x, y + a * k, z + b * k) for a, b in ((high, long - cut), (high - cut, long), (cut - high, long), (-high, long - cut), (-high, cut - long), (cut - high, -long), (high - cut, -long), (high, cut - long))]
    band = {2 + 4 * n + q for n in range(len(bands)) for q in (0, 1, 2)}
    s.loft([ring(x, k) for x, k in steps], lambda i, j: ACCENT if i in band else SHADE if j in (2, 3, 4) or i in (0, len(steps) - 2) else BODY, (SHADE, SHADE))


def nose(s):
    s.hull([(-6.2, .46, .7, .5, -.06, -.4, -.76, .07), (-4.6, .48, .72, .52, .04, -.38, -.78, .07), SEAM], skin())
    # the socket, where the handle goes through the head
    s.hull([(-5.05, .56, .82, .6, .16, -.38, -.88, .08), (-4.6, .54, .8, .58, .13, -.38, -.86, .08)], lambda i, j: METAL, 0, (METAL, METAL))
    block(s, -1.24, 1.24, -.36, -6.0, .62, .96, .2, ((-.86, -.66), (.66, .86)))
    s.box(0, -.36, -7.02, 1.0, .5, .14, METAL, .9, mirror=False)
    for y in (-.5, -.36, -.22):
        s.box(0, y, -7.1, .84, .05, .1, DARK, mirror=False)


def body(s):
    # leather wound round it from behind the cockpit to the knob
    rows = [SEAM, (-1.8, .66, 1.0, .72, .34, -.32, -.94, .12), (.1, .66, 1.0, .72, .42, -.28, -.94, .13)]
    for i in range(5):
        z = .22 + .52 * i
        rows += [(z, .57, .93, .64, .36, -.28, -.86, .11), (z + .06, .64, .99, .7, .42, -.28, -.92, .12), (z + .44, .64, .99, .7, .42, -.28, -.92, .12), (z + .48, .57, .93, .64, .36, -.28, -.86, .11)]
    rows += [(2.84, .66, 1.02, .74, .46, -.28, -.98, .13), (3.3, .66, 1.02, .74, .44, -.28, -.98, .13), (3.55, .44, .7, .5, .24, -.28, -.74, .09)]
    wound = lambda i: 3 <= i < 22
    s.hull(rows, lambda i, j: (ACCENT if (i - 3) % 4 == 1 else DARK) if wound(i) and j != 2 else skin()(i, j))
    s.tail()
    for m in (1, -1):
        s.plate([(m * .84, -.34, -2.3, -.5, .07), (m * 1.14, -.38, -1.9, -.8, .04)], METAL, DARK, mirror=False)


def cockpit(s):
    # a short canopy, and behind it the leather begins
    s.canopy(-1.9, .9, .5, 0, .62, .72, BODY)
    for i, (z, k) in enumerate(((.36, .98), (.78, .86), (1.2, .7))):
        a, b = .47 * k, .6 * k ** 1.6
        ring = lambda z, g: [(x * a * g, y, z) for x, y in ((-1, -.25), (-1, b * .35), (-.72, b * .85 * g), (-.3, b * 1.04 * g), (.3, b * 1.04 * g), (.72, b * .85 * g), (1, b * .35), (1, -.25))]
        s.loft([ring(z, .9), ring(z + .06, 1.04), ring(z + .32, 1.02), ring(z + .42, .86)], lambda i, j: ACCENT if i == 1 else DARK, (DARK, DARK))
    s.arc(0, .06, .3, [(d, .6, .05, .06) for d in range(-90, 91, 45)], METAL, METAL, plane="up")


def wings(s):
    # strong arms with an iron block on each end, and two short tails
    s.plate([(.72, -.32, -.2, 2.2, .18), (2.4, -.32, .5, 2.2, .15)], BODY, ACCENT)
    for m in (1, -1):
        block(s, *sorted((m * 2.2, m * 3.12)), -.32, 1.5, .52, 1.05, .16, ((m * 2.72 - .07, m * 2.72 + .07),))
        for z in (.55, 1.5, 2.45):
            s.box(m * 2.72, .22, z, .16, .08, .16, METAL, .7, mirror=False)
    s.plate([(.42, .1, 1.7, 3.2, .11, UP), (.9, 1.3, 3.0, 4.0, .04, UP)], BODY, ACCENT)
