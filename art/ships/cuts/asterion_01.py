"""Asterion: the Minotaur. Head down and horns first, with a hump on its back and longhorns for wings."""
from kit import *

INFO = {
    "nose": {"name": "Bull horns", "good": ["armor", "accel"], "bad": ["handling"]},
    "body": {"name": "Bull hump", "seat": [0, .24, -1.6], "side": .1, "back": .6, "good": ["armor", "accel"], "bad": ["strafe"]},
    "cockpit": {"name": "Horned cab", "good": ["armor"], "bad": ["speed"]},
    "wings": {"name": "Longhorns", "tip": [2.95, -.3, 1.6], "good": ["armor", "strafe"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-6.3, .42, .58, .44, -.3, -.54, -.86, .06), (-5.8, .5, .7, .52, -.12, -.5, -.94, .08), (-4.8, .6, .92, .66, .1, -.42, -.96, .1), (-4.1, .56, .88, .62, .12, -.38, -.9, .1), SEAM], skin())
    s.panel(h(1, 1), SHADE, .12)
    # one crescent across the tip, thickest where it is held
    side = [(.5, -.55, -6.32, .28, .24), (.86, -.48, -6.55, .24, .21), (1.05, -.32, -7.0, .18, .16), (1.08, -.04, -7.45, .12, .11), (.98, .34, -7.93, .015, .015)]
    horn(s, [(-x, *rest) for x, *rest in side[::-1]] + side, [ACCENT] * 4 + [DARK] + [ACCENT] * 4, mirror=False, caps=(ACCENT, ACCENT))
    # the ring in its nose, to tow it by
    ring = [(.2 * math.sin(math.tau * k / 8), -.95 + .2 * math.cos(math.tau * k / 8), -6.22, .045) for k in range(9)]
    horn(s, ring, [METAL], sides=5, mirror=False, caps=(METAL, METAL))


def body(s):
    h = s.hull([SEAM, (-1.7, .7, 1.16, .8, .36, -.34, -.98, .12), (.1, .72, 1.2, .84, .44, -.28, -1.04, .14), (.75, .6, 1.14, .82, .92, -.24, -1.04, .14), (1.7, .5, 1.06, .78, .86, -.24, -.98, .13), (3.3, .34, .6, .44, .24, -.22, -.7, .09)], skin())
    s.tail()
    s.panel(h(3, 1), SHADE, .16)
    s.panel(h(2, 0), DARK, .1)
    # spines down the hump
    leaf(s, [(.85, -.1), (1.05, .2), (1.15, .06), (1.5, .19), (1.62, .02), (2.1, .08), (2.18, -.12), (2.7, -.2), (2.5, -.6), (1.2, -.3)], 0, .92, 0, .06, ACCENT, SHADE, mirror=False)


def cockpit(s):
    s.cab([(-1.9, .3, .52, .08, 0), (-1.0, .4, .58, .66, .02), (.05, .42, .58, .8, .04), (.6, .38, .54, .74, .04), (1.7, .2, .36, .24, .02)], [GLASS, GLASS, BODY, SHADE], -.3)
    # small horns on the roof, as on a helmet
    horn(s, [(.3, .72, .3, .14, .12), (.6, .82, .28, .12, .1), (.78, .96, .0, .08, .07), (.74, 1.12, -.36, .012)], [DARK, ACCENT, ACCENT])


def wings(s):
    # a pair of great horns, and a short wing behind each that carries it
    horn(s, [(.66, -.34, .5, .46, .2), (1.4, -.5, .5, .42, .19), (2.2, -.52, .8, .33, .17), (2.8, -.34, 1.4, .24, .14), (3.0, .1, 2.1, .15, .1), (2.86, .72, 2.75, .015)], [DARK, BODY, ACCENT, ACCENT, ACCENT])
    s.plate([(.72, -.32, .5, 2.9, .13), (1.7, -.46, .8, 2.7, .09), (2.5, -.44, 1.3, 2.2, .05)], BODY, SHADE)
    s.plate([(.4, .12, 1.7, 3.2, .1, UP), (.6, .7, 2.5, 3.6, .07, UP), (.72, 1.05, 3.2, 3.9, .03, UP)], BODY, ACCENT)
