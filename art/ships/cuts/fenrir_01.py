"""Fenrir: the giant wolf. Jaws that stand open, ears up behind the glass, fur along the flanks and a bushy tail."""
from kit import *

INFO = {
    "nose": {"name": "Wolf jaw", "good": ["accel"], "bad": ["speed"]},
    "body": {"name": "Wolf pelt", "seat": [0, .24, -1.6], "side": .1, "back": .1, "good": ["armor"], "bad": ["speed"]},
    "cockpit": {"name": "Wolf ears", "good": ["handling"], "bad": ["speed"]},
    "wings": {"name": "Wolf tail", "tip": [3.08, -.38, 2.2], "good": ["accel", "handling"], "bad": ["boost"]},
}


def nose(s):
    s.hull([(-5.2, .5, .84, .62, .26, -.3, -.92, .05), (-4.2, .55, .92, .66, .25, -.34, -.9, .07), SEAM], skin())
    # a short muzzle, a step up to the forehead, and a lower jaw that ends before the nose does
    s.hull([(-6.9, .22, .36, .28, .24, .02, -.1, .02), (-6.55, .32, .48, .4, .34, .02, -.14, .03), (-5.75, .36, .62, .52, .36, .0, -.18, .04), (-5.25, .52, .88, .74, .58, -.06, -.26, .05), (-4.5, .54, .9, .72, .5, -.16, -.4, .05), (-3.7, .5, .84, .6, .16, -.3, -.5, .05)],
           lambda i, j: DARK if j in (2, 4) else BODY if j < 2 else SHADE)
    s.hull([(-6.45, .2, .3, .18, -.66, -.74, -.86, .02), (-5.8, .42, .56, .38, -.68, -.8, -1.0, .03), (-5.0, .64, .84, .58, -.58, -.76, -1.08, .05), (-4.5, .64, .86, .6, -.5, -.7, -1.02, .05)],
           lambda i, j: DARK if j in (0, 2) else ACCENT if j == 1 else SHADE)
    s.box(0, .22, -6.94, .36, .22, .28, DARK, .75, mirror=False)
    for x, z, long, wide in ((.3, -6.55, -.56, .12), (.42, -6.0, -.26, .1), (.52, -5.6, -.3, .1)):
        tooth(s, x, -.1, z, long, wide)
    for x, z, long, wide in ((.23, -6.28, .46, .1), (.46, -5.55, .24, .09)):
        tooth(s, x, -.74, z, long, wide)
    horn(s, [(.46, .38, -5.75, .04, .03), (.66, .45, -5.45, .12, .08), (.84, .42, -4.95, .03, .03)], [GLASS], caps=(GLASS, GLASS))


def body(s):
    s.hull([SEAM, (-1.6, .66, 1.14, .8, .34, -.32, -.98, .08), (.4, .66, 1.12, .8, .42, -.28, -.98, .1), (2.4, .5, .9, .64, .34, -.24, -.8, .08), (3.5, .28, .46, .32, .14, -.22, -.52, .05)], skin())
    s.tail()
    # fur that lies back along the flanks, in two rows
    for i, (z, y, out, tone) in enumerate(((-2.7, .06, .34, ACCENT), (-2.05, -.02, .4, BODY), (-1.4, .06, .42, ACCENT), (-.75, -.02, .42, BODY))):
        s.plate([(.86, y, z, z + 1.1, .1), (1.02 + out, y - .14, z + 1.15, z + 1.5, .02)], tone, SHADE)
    for z in (-2.2, -1.35):
        s.plate([(.86, -.5, z, z + 1.0, .1), (1.3, -.68, z + 1.0, z + 1.35, .02)], SHADE, BODY)
    # the ridge down its back
    leaf(s, [(.35, -.1), (.75, .4), (1.0, .26), (1.4, .3), (1.55, .14), (2.0, .16), (2.2, .0), (3.1, -.14), (3.0, -.35), (1.0, -.2)], 0, .42, 0, .08, ACCENT, SHADE, mirror=False)


def cockpit(s):
    s.canopy(-1.9, 1.5, .52, 0, .62, .6, BODY)
    horn(s, [(.38, .3, .3, .13, .32), (.47, .7, .3, .1, .25), (.57, 1.2, .36, .012)], [BODY, ACCENT])
    # fur in the neck
    leaf(s, [(.35, .2), (.62, .68), (.72, .56), (1.0, .66), (1.05, .46), (1.45, .42), (1.35, .0), (.6, 0)], 0, .02, 0, .07, ACCENT, SHADE, mirror=False)


def wings(s):
    flat(s, [(.7, -.3, -.7), (1.7, -.33, .3), (3.08, -.38, 2.1), (3.05, -.38, 2.75), (2.5, -.36, 2.1), (2.45, -.36, 3.1), (1.85, -.34, 2.3), (1.7, -.33, 3.3), (1.2, -.32, 2.4), (.7, -.3, 3.0)], .08, BODY, SHADE)
    flat(s, [(.7, -.16, -.3), (1.5, -.2, .5), (2.2, -.24, 1.5), (1.75, -.22, 1.35), (1.65, -.21, 2.1), (1.2, -.19, 1.5), (1.05, -.18, 2.3), (.7, -.16, 1.7)], .09, ACCENT, SHADE)
    horn(s, [(0, .2, 1.1, .16), (0, .34, 2.0, .3), (0, .62, 2.9, .34), (0, 1.05, 3.7, .25), (0, 1.6, 4.4, .02)], [BODY, BODY, ACCENT, ACCENT], mirror=False)
