"""Icarus: a bird. A long red needle of a nose, a slim drop of a canopy, three thin feathers a side and two tail fins."""
from kit import *

INFO = {
    "nose": {"name": "Quill", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Plumage", "seat": [0, .2, -1.6], "side": .3, "back": 0.0, "good": ["handling"], "bad": ["armor"]},
    "cockpit": {"name": "Winged canopy", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Feather wings", "tip": [3.1, -.4, 2.15], "root": .4, "good": ["handling", "strafe"], "bad": ["armor"]},
}


def feather(s, tone, *sections):
    """a thin blade with a red edge, bent back like a feather"""
    s.plate(list(sections), tone, ACCENT)


def nose(s):
    h = s.hull([(-7.95, .1, .22, .14, -.3, -.42, -.54, .03), (-6.1, .4, .66, .44, -.04, -.38, -.73, .06), SEAM], skin((0, 1)))
    s.panel(h(1, 4), DARK, .12, -.04)
    # three small feathers a side, lying back along the cheeks
    for i, tone in enumerate((BODY, SHADE, BODY)):
        z, w, y = -5.7 + i * .72, .62 + i * .07, -.4 + i * .09
        feather(s, tone, (w - .1, y, z, z + .8, .05), (w + .2, y + .04, z + .42, z + 1.05, .04), (min(w + .46, 1.24), y + .02, z + .95, z + 1.25, .02))


def body(s):
    h = s.hull([SEAM, (-1.8, .64, .96, .7, .29, -.35, -.9, .1), (2.0, .58, .96, .66, .38, -.32, -.88, .12), (3.3, .36, .62, .4, .18, -.32, -.68, .08)], skin((0,)))
    s.panel(h(2, 0), SHADE, .09, -.04)
    s.tail()
    # the two long ducts with their dark mouths
    r = .36
    s.lathe(.93, -.44, -2.62, [(.5, r * .5), (0, r * .82), (.5, r), (1.2, r * 1.05), (1.6, r * 1.05), (3.3, r * .98), (4.3, r * .45)], [DARK, DARK, SHADE, ACCENT, SHADE, SHADE], sides=8)
    # small feathers over the roots of the wings
    for i, tone in enumerate((BODY, SHADE, BODY)):
        z = -2.1 + i * .72
        feather(s, tone, (.6, .24, z, z + 1.1, .06), (1.02, .1, z + .35, z + 1.3, .05), (1.42, -.04, z + 1.0, z + 1.5, .025))


def cockpit(s):
    s.canopy(-1.85, 1.7, .5, 0, .64, .62, BODY)
    # wings as on a Greek helmet, spread up and back behind the glass
    n = (.87, -.5)
    s.plate([(.2, .42, -.2, .5, .06, n), (.42, .66, .04, .66, .05, n), (.56, .82, .36, .64, .02, n)], BODY, ACCENT)
    s.plate([(.28, .3, .35, .95, .06, n), (.5, .52, .58, 1.1, .05, n), (.64, .66, .92, 1.17, .02, n)], SHADE, ACCENT)
    s.plate([(.3, .18, .75, 1.25, .06, n), (.52, .34, .95, 1.4, .05, n), (.66, .43, 1.28, 1.5, .02, n)], BODY, ACCENT)


def wings(s):
    for z, reach, y, tone in ((-.75, 3.1, -.46, BODY), (.3, 2.85, -.32, SHADE), (1.35, 2.5, -.18, BODY)):
        feather(s, tone, (.72, y, z, z + 1.45, .12), (reach * .6, y + .12, z + 1.05, z + 2.25, .09), (reach, y + .06, z + 2.6, z + 3.25, .03))
    s.plate([(.4, .13, 1.4, 2.8, .1, UP), (1.1, 1.35, 2.9, 4.1, .05, UP)], BODY, ACCENT)
