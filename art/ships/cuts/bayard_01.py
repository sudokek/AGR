"""Bayard: the horse that carried four knights. A horse's head, a saddle, a mane behind the glass and a swallow's wings."""
from kit import *

INFO = {
    "nose": {"name": "Horse head", "good": ["handling"], "bad": ["speed"]},
    "body": {"name": "Saddle back", "seat": [0, .22, -1.6], "side": 0.0, "back": .35, "good": ["handling", "armor"], "bad": ["boost"]},
    "cockpit": {"name": "Mane canopy", "good": ["accel"], "bad": ["armor"]},
    "wings": {"name": "Swallow wings", "tip": [3.1, .62, 2.7], "good": ["strafe", "handling"], "bad": ["armor"]},
}


def nose(s):
    h = s.hull([(-7.6, .2, .32, .22, -.32, -.48, -.7, .04), (-7.2, .32, .48, .34, -.14, -.44, -.8, .06), (-6.5, .3, .44, .32, -.06, -.4, -.74, .06), (-5.3, .32, .5, .36, .1, -.34, -.76, .06), (-4.4, .42, .8, .5, .3, -.3, -.94, .08), (-3.7, .48, .86, .56, .24, -.34, -.92, .08), SEAM], skin((0,)))
    s.panel(h(3, 0), ACCENT, .08, -.04)
    # nostrils, the bridle and two short ears
    horn(s, [(.3, -.3, -7.32, .02, .03), (.42, -.28, -7.16, .07, .06), (.42, -.24, -6.95, .02, .03)], [DARK])
    for z, a, b, c, t, m, l in ((-6.15, .33, .48, .35, .0, -.39, -.77), (-4.72, .42, .74, .5, .25, -.31, -.92)):
        s.hull([(z, a, b, c, t, m, l, .07), (z + .16, a + .015, b + .03, c + .02, t + .025, m, l - .02, .07)], lambda i, j: METAL, 0, (METAL, METAL))
    s.plate([(.5, -.27, -6.05, -4.65, .035, UP), (.52, -.17, -6.05, -4.65, .035, UP)], METAL, METAL)
    horn(s, [(.3, .2, -4.0, .14, .08), (.34, .46, -3.95, .1, .06), (.36, .7, -3.8, .012)], [BODY, ACCENT])


def body(s):
    s.hull([SEAM, (-1.6, .62, .98, .68, .32, -.3, -.88, .1), (.1, .6, .96, .68, .38, -.28, -.9, .11), (.6, .56, .96, .68, .72, -.28, -.9, .11), (1.15, .52, .96, .66, .58, -.28, -.9, .11), (1.9, .52, .94, .64, .34, -.28, -.86, .1), (2.55, .46, .88, .56, .28, -.27, -.78, .08), (3.4, .3, .5, .36, .16, -.26, -.6, .06)], skin((3,)))
    s.tail()
    # the blanket under the saddle, its girth and the stirrups
    for m in (1, -1):
        rows = [[(m * x, y, z) for x, y in ((.42, .47 if z > .3 else .43), (.66, .4), (1.02, -.1), (1.04, -.34), (.96, -.36), (.6, .2))] for z in (.35, 1.75)]
        s.loft(rows, lambda i, j: ACCENT if j < 3 else SHADE, (SHADE, SHADE))
    s.hull([(.85, .61, 1.05, .74, .7, -.28, -.96, .12), (1.07, .59, 1.05, .74, .64, -.28, -.96, .12)], lambda i, j: METAL, 0, (METAL, METAL))
    for z in (-2.2, -1.4):
        s.plate([(.8, -.34, z, z + .7, .08), (1.12, -.4, z + .5, z + .85, .03)], SHADE, ACCENT)


def cockpit(s):
    s.canopy(-1.9, 1.5, .5, 0, .64, .58, BODY)
    # the mane: locks that lie back, each lower than the one before
    for z, y, high, tone in ((-.12, .5, 1.12, ACCENT), (.2, .5, .98, SHADE), (.52, .4, .74, ACCENT), (.86, .3, .6, SHADE)):
        s.plate([(0, y - .15, z, z + .44, .1, UP), (0, (y + high) / 2 + .06, z + .12, z + .52, .075, UP), (0, high, z + .46, z + .62, .02, UP)], tone, SHADE, mirror=False)


def wings(s):
    # long and thin, bent like a bow, and a forked tail
    s.plate([(.72, -.3, -.6, 2.0, .15), (1.7, -.38, .2, 1.9, .11), (2.55, -.3, 1.0, 2.2, .075), (2.95, .15, 1.9, 2.75, .05), (3.12, .8, 2.9, 3.4, .015)], BODY, ACCENT)
    s.plate([(0, .2, .9, 2.6, .12, UP), (0, .9, 2.0, 3.3, .09, UP)], BODY, ACCENT, mirror=False)
    flat(s, [(-.04, .86, 2.0), (.5, .92, 2.7), (.98, 1.0, 3.7), (1.12, 1.04, 4.65), (.62, .95, 3.75), (.24, .9, 3.35), (-.04, .86, 3.25)], .05, BODY, ACCENT)
