"""Wayland: a smith's ship. An anvil for a ram, a furnace burning behind iron ribs, and a cab with two chimneys."""
from kit import *

INFO = {
    "nose": {"name": "Anvil", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Iron hearth", "seat": [0, .3, -1.6], "side": .4, "back": .1, "good": ["armor"], "bad": ["handling"]},
    "cockpit": {"name": "Smith's cab", "good": ["handling"], "bad": ["speed"]},
    "wings": {"name": "Bolted stubs", "tip": [3.15, -.5, 1.1], "good": ["accel"], "bad": ["strafe"]},
}


def nose(s):
    s.hull([(-4.7, .46, .74, .54, -.02, -.37, -.72, .07), (-4.0, .54, .86, .6, .08, -.37, -.8, .08), SEAM], skin(strip=ACCENT))
    # horn, face, waist and foot
    s.lathe(0, -.08, -5.5, [(-1.15, .05), (-.7, .26), (0, .42)], [METAL, METAL], sides=8, squash=.6, mirror=False)
    s.box(0, -.06, -5.05, 1.8, .46, 1.1, METAL, mirror=False)
    s.box(0, .19, -5.05, 1.56, .06, .92, LIGHT, mirror=False)
    s.box(0, -.48, -5.0, .98, .44, .9, DARK, mirror=False)
    s.box(0, -.82, -5.05, 1.9, .3, 1.1, METAL, .86, mirror=False)


def body(s):
    h = s.hull([SEAM, (-2.4, .8, 1.36, 1.0, .3, -.36, -1.0, .14), (-1.0, .86, 1.5, 1.06, .42, -.36, -1.08, .16), (1.6, .86, 1.5, 1.06, .42, -.36, -1.08, .16), (2.8, .7, 1.2, .88, .32, -.34, -.94, .13), (3.3, .55, .92, .7, .2, -.32, -.76, .1)], skin(strip=ACCENT))
    s.tail()
    # the furnace: fire behind a row of iron ribs, on both sides
    s.panel(h(2, 1), DARK, .1, -.05)
    s.panel(h(2, 1), GLOW, .1, -.08)
    for i in range(6):
        z = -.82 + i * .4
        s.plate([(.88, .42, z, z + .17, .07, (.7, .72)), (1.48, -.2, z, z + .17, .07, (.7, .72))], METAL, DARK)
    for i in (1, 2, 3):
        s.panel(h(i, 3), BODY, .1, .05)
    s.panel(h(1, 1), BODY, .09, .05)
    s.panel(h(3, 1), BODY, .09, .05)


def cockpit(s):
    s.cab([(-1.85, .34, .62, .1, .0), (-1.15, .46, .7, .62, .1), (-.35, .46, .7, .68, .12), (.1, .42, .66, .64, .12), (1.3, .34, .56, .2, .06)], [GLASS, GLASS, BODY, BODY], -.3)
    s.lathe(.32, .1, .85, [(0, .2), (.3, .17), (.52, .16), (.53, .21), (.66, .21), (.66, .14), (.56, .12)], [METAL, METAL, DARK, METAL, DARK, GLOW], axis="y", sides=8)


def wings(s):
    # short thick stubs with a skid at the end of each
    s.plate([(.75, -.36, -.7, 1.9, .2), (2.0, -.46, .0, 1.9, .16), (2.7, -.52, .5, 1.8, .13)], BODY, METAL)
    s.box(2.74, -.56, 1.1, .22, .5, 2.0, ACCENT, .7)
    s.plate([(.7, -.6, 1.0, 2.6, .12), (1.5, -1.2, 1.9, 2.9, .07)], BODY, METAL)
    for x, y, z in ((1.25, -.23, .1), (1.25, -.23, 1.55), (2.1, -.32, .35), (2.1, -.32, 1.6)):
        s.box(x, y, z, .16, .1, .16, METAL, .7)
