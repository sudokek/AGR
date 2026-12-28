"""Sleipnir: the fastest horse of all. An arrow, with barbs in front, feathers at its end, and eight legs."""
from kit import *

INFO = {
    "nose": {"name": "Barbed needle", "good": ["speed", "handling"], "bad": ["armor"]},
    "body": {"name": "Fletched tail", "seat": [0, .2, -1.6], "side": 0.0, "back": .1, "good": ["speed", "handling"], "bad": ["boost"]},
    "cockpit": {"name": "Arrow cabin", "good": ["speed"], "bad": ["strafe"]},
    "wings": {"name": "Eight legs", "tip": [3.14, -.5, 2.3], "good": ["accel"], "bad": ["armor"]},
}


def nose(s):
    h = s.hull([(-8.0, .04, .08, .05, -.42, -.47, -.52, .01), (-6.7, .2, .34, .22, -.2, -.42, -.64, .04), (-4.6, .4, .62, .44, .04, -.37, -.76, .07), SEAM], skin((0,)))
    s.panel(h(2, 1), ACCENT, .12, -.05)
    # two barbs a side, swept back so that it slips through the air
    s.plate([(.16, -.42, -7.1, -5.9, .07), (1.1, -.52, -5.5, -4.95, .03)], ACCENT, SHADE)
    s.plate([(.4, -.38, -5.0, -3.9, .06), (1.02, -.44, -3.85, -3.4, .025)], BODY, ACCENT)


def body(s):
    h = s.hull([SEAM, (-1.5, .6, .92, .66, .32, -.36, -.9, .09), (.6, .58, .99, .66, .36, -.34, -.86, .1), (2.4, .5, .94, .6, .24, -.3, -.7, .08), (3.5, .2, .34, .24, .06, -.28, -.52, .05)], skin())
    s.tail()
    s.panel(h(1, 1), ACCENT, .13, -.05)
    s.panel(h(2, 1), ACCENT, .13, -.05)
    # three feathers, as at the end of an arrow
    s.plate([(0, .1, 1.7, 3.3, .07, UP), (0, .75, 2.5, 3.55, .06, UP), (0, .95, 3.0, 3.6, .02, UP)], ACCENT, SHADE, mirror=False)
    n = (.62, .78)
    s.plate([(.3, -.5, 1.6, 3.2, .06, n), (.78, -.95, 2.4, 3.5, .05, n), (.9, -1.08, 2.9, 3.55, .02, n)], ACCENT, SHADE)


def cockpit(s):
    s.cab([(-1.9, .16, .44, .05, 0), (-.7, .34, .56, .56, .02), (.35, .3, .52, .7, .04), (1.7, .06, .26, .3, .02)], [GLASS, GLASS, BODY], -.3)
    # its corners are swept back like the barbs of an arrow
    flat(s, [(.36, .3, -.25), (.86, .12, 1.0), (.8, .12, 1.12), (.42, .24, .72), (.3, .3, .72)], .05, ACCENT, SHADE, rim=.05)
    s.plate([(0, .4, -.05, 1.5, .09, UP), (0, .8, .55, 1.12, .03, UP)], ACCENT, SHADE, mirror=False)


def wings(s):
    # four legs a side in full gallop, every other one reaching ahead
    for i in range(4):
        z, up = -.45 + .92 * i, i % 2
        x, y, e = (3.02, -.5, z + .95) if not up else (2.55, -.86, z + .3)
        horn(s, [(.68, -.32, z, .3, .15), (1.5, .06 if up else -.08, z + .3, .2, .12), (1.72, .04 if up else -.1, z + .42, .22, .14), (x, y, e, .11, .08)], [BODY, DARK, ACCENT if up else BODY], sides=6)
        s.box(x, y - .06, e + .02, .26, .2, .46, DARK if up else ACCENT, .7)
