"""nike_01: a needle with forward-swept wings."""
from kit import *

INFO = {
    "nose": {"name": "Canard nose", "good": ["speed", "handling"], "bad": ["armor"]},
    "body": {"name": "Vented deck", "seat": [0, .28, -1.6], "side": .35, "back": .12, "good": ["speed"], "bad": ["strafe"]},
    "cockpit": {"name": "Finned canopy", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Sickle wings", "tip": [3.05, -.4, -1.2], "root": .5, "good": ["handling", "strafe"], "bad": ["armor"]},
}


def nose(s):
    h = s.hull([(-7.95, .12, .30, .18, -.42, -.52, -.62, .03), (-6.65, .34, .62, .42, -.18, -.45, -.74, .06),
                (-6.1, .39, .69, .47, -.11, -.43, -.77, .07), SEAM], lambda i, j: ACCENT if i == 1 and j < 2 else skin()(i, j))
    s.panel(h(2, 1), DARK, .1)
    s.plate([(.3, -.5, -7.35, -6.35, .06), (1.22, -.6, -6.75, -6.15, .04)], ACCENT)


def body(s):
    h = s.hull([SEAM, (-1.2, .82, 1.24, .88, .42, -.31, -.98, .12), (1.2, .90, 1.40, .98, .50, -.27, -1.0, .15),
                (2.7, .80, 1.25, .88, .42, -.25, -.88, .13), (3.3, .62, 1.05, .70, .26, -.25, -.72, .10)], skin())
    s.panel(h(0, 1), ACCENT, .13)
    s.panel(h(1, 1), DARK, .17)
    s.panel(h(0, 3), DARK, .16)
    s.tail(DARK, plain=True)
    s.box(0, -.12, 3.26, .9, .1, .16, LIGHT, mirror=False)
    s.box(0, -.42, 3.26, .7, .1, .16, ACCENT, mirror=False)
    s.vents(.5, .50, 1.05, .36, 1.4, 5, -.05)


def cockpit(s):
    s.canopy(-1.9, 1.8, .5, 0, .56, .66, BODY)
    s.plate([(0, .2, -.15, 1.78, .12, UP), (0, .74, .66, 1.18, .05, UP)], BODY, ACCENT, mirror=False)


def wings(s):
    s.plate([(.75, -.3, .6, 3.4, .17), (2.0, -.41, -.65, 1.8, .12), (3.0, -.50, -2.0, -.35, .07)], BODY)
    s.plate([(2.98, -.56, -2.38, -.05, .05, UP), (3.04, .06, -1.8, -.15, .04, UP)], ACCENT)
    s.plate([(.5, .13, 1.2, 3.2, .1, UP), (1.0, 1.3, 2.7, 3.8, .05, UP)], BODY, ACCENT)
