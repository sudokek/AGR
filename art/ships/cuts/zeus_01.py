"""Solomon: a king's ship. A long blade of a prow with steps up to the seat, pillars along the hull, a throne and talons."""
from kit import *

INFO = {
    "nose": {"name": "King's stairs", "good": ["speed"], "bad": ["handling"]},
    "body": {"name": "Pillar hall", "seat": [0, .18, -1.6], "side": .25, "back": .1, "good": ["armor", "boost"], "bad": ["strafe"]},
    "cockpit": {"name": "Throne", "good": ["armor"], "bad": ["handling"]},
    "wings": {"name": "Talons", "tip": [3.05, -.9, 2.9], "good": ["handling"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-7.5, .08, .26, .1, -.44, -.56, -.72, .02), (-6.5, .36, .72, .46, -.26, -.52, -.86, .04), (-4.6, .48, .9, .6, -.04, -.44, -.9, .06), SEAM], skin((2,)))
    s.panel(h(1, 1), LIGHT, .16)
    s.panel(h(1, 3), DARK, .14)
    # steps, each a little higher
    for i in range(4):
        z = -4.4 + i * .39
        y = -.04 + (z + 4.6) * .092
        s.box(0, y + .02 + i * .03, z, .84, .12 + i * .06, .37, ACCENT if i % 2 else BODY, mirror=False)
        s.box(0, y + .02 + i * .03, z - .195, .85, .07 + i * .06, .03, DARK, mirror=False)


def body(s):
    h = s.hull([SEAM, (-1.4, .64, 1.14, .78, .26, -.38, -.92, .08), (1.4, .7, 1.24, .84, .36, -.34, -.94, .1), (3.0, .62, 1.08, .76, .32, -.32, -.86, .1), (3.55, .42, .76, .52, .18, -.32, -.68, .07)], skin())
    s.tail()
    s.panel(h(1, 1), LIGHT, .2)
    s.panel(h(2, 1), LIGHT, .16)
    # a pillar with base and capital along each lower edge
    ribs = [(0, .06), (.04, .2), (.2, .24), (.34, .24), (.36, .18), (.5, .17), (4.0, .17), (4.02, .24), (4.2, .24), (4.24, .1)]
    s.lathe(.86, -.86, -1.7, ribs, [ACCENT, ACCENT, ACCENT, DARK, DARK, LIGHT, DARK, ACCENT, ACCENT], sides=8)


def cockpit(s):
    s.cab([(-1.85, .26, .54, .08, .0), (-1.1, .4, .64, .58, .04), (-.3, .4, .64, .64, .06), (.1, .36, .6, .6, .06), (1.0, .26, .46, .18, .04)], [GLASS, GLASS, BODY, BODY], -.3)
    # the high back of the throne
    leaf(s, [(.2, .1), (1.3, .0), (1.72, .5), (1.55, .92), (1.05, .64)], 0, .06, 0, .07, BODY, ACCENT, False)
    leaf(s, [(.35, .1), (1.2, .0), (1.6, .4), (1.4, .72), (.95, .5)], .3, .04, .3, .05, BODY, ACCENT)


def wings(s):
    s.plate([(.75, -.38, -.6, 2.8, .18), (2.1, -.55, 1.1, 3.2, .13), (3.05, -.9, 2.4, 3.8, .06)], BODY, ACCENT)
    for x, y, z in ((2.1, -.57, 3.0), (2.5, -.71, 3.25), (2.88, -.85, 3.5)):
        horn(s, [(x, y, z, .11), (x + .03, y - .06, z + .5, .09), (x + .02, y - .24, z + .95, .02)], [DARK, LIGHT], 5)
