"""Apollo 02: a golden show car. Black lines over a low hood, black scoops, and fins like the rays of a rising sun."""
from kit import *

INFO = {
    "nose": {"name": "Show hood", "good": ["armor"], "bad": ["handling"]},
    "body": {"name": "Black scoops", "seat": [0, .14, -1.6], "side": .55, "back": .1, "good": ["speed", "armor"], "bad": ["strafe"]},
    "cockpit": {"name": "Sun visor", "good": ["armor"], "bad": ["handling"]},
    "wings": {"name": "Sun rays", "tip": [3.04, -.5, 1.7], "good": ["armor"], "bad": ["accel"]},
}


def nose(s):
    s.hull([(-7.9, .28, .6, .34, -.42, -.5, -.62, .01), (-6.4, .44, .98, .62, -.22, -.44, -.74, .03), (-4.4, .52, 1.0, .66, -.02, -.39, -.82, .06), SEAM], skin())
    for m in (1, -1):
        s.mark([(m * .12, -7.2), (m * .22, -7.2), (m * .34, -3.3), (m * .24, -3.3)], ACCENT)
    # lamps under a black brow
    s.box(.64, -.3, -6.45, .42, .09, .5, DARK, .5)
    s.box(.64, -.34, -6.72, .32, .07, .12, LIGHT)
    s.plate([(.5, -.5, -7.4, -6.3, .06), (1.23, -.53, -6.65, -6.0, .03)], ACCENT, BODY)


def body(s):
    h = s.hull([SEAM, (-1.6, .68, 1.26, .84, .2, -.34, -.86, .07), (.2, .76, 1.6, 1.06, .32, -.32, -.88, .12), (1.9, .76, 1.64, 1.08, .36, -.3, -.84, .13), (3.1, .58, 1.3, .86, .24, -.3, -.7, .1)], skin())
    s.tail(DARK)
    s.panel(h(1, 1), DARK, .12, -.12)
    s.panel(h(2, 1), BODY, .1, .03)
    s.panel(h(3, 1), BODY, .1, 0)
    s.vents(0, .36, 1.5, .8, 1.2, 6)


def cockpit(s):
    s.canopy(-1.8, 1.3, .54, 0, .6, .6, ACCENT)
    # a gold brow over the glass, like the peak of a cap
    s.plate([(0, .5, -.75, .3, .06), (.4, .36, -.55, .3, .05)], BODY, ACCENT)


def wings(s):
    for deg, r0, long, w in ((0, .25, 1.1, .1), (52, .5, 1.25, .09)):
        a = math.radians(deg)
        ox, oy, n = math.sin(a), math.cos(a), (math.cos(a), -math.sin(a))
        s.plate([(ox * r, -.06 + oy * r, f, b, t, n) for r, f, b, t in ((r0, .9, 2.5, w), (r0 + long * .55, 1.8, 3.0, w * .8), (r0 + long, 2.8, 3.4, .03))], BODY, ACCENT, mirror=deg > 0)
    s.plate([(.75, -.42, -.6, 1.9, .14), (2.2, -.52, .2, 2.2, .1), (3.04, -.5, 1.1, 2.5, .05)], BODY, ACCENT)
    s.plate([(2.98, -.62, .9, 2.6, .05, UP), (3.02, -.1, 1.6, 2.8, .03, UP)], ACCENT, ACCENT)
