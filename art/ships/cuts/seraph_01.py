"""Seraph: the burning angel. A lance with flames for canards, a fire down its spine and wings like tongues of fire."""
from kit import *

INFO = {
    "nose": {"name": "Flame canards", "good": ["boost", "handling"], "bad": ["armor"]},
    "body": {"name": "Fire spine", "seat": [0, .2, -1.6], "side": .35, "back": .3, "good": ["boost"], "bad": ["armor"]},
    "cockpit": {"name": "Flame collar", "good": ["speed", "boost"], "bad": ["handling"]},
    "wings": {"name": "Flame wings", "tip": [3.08, -.42, 2.1], "good": ["boost", "strafe"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-8.0, .06, .13, .08, -.34, -.42, -.5, .02), (-6.5, .26, .42, .28, -.1, -.38, -.66, .05), (-4.6, .42, .68, .46, .06, -.36, -.76, .07), SEAM], skin((0,)))
    s.panel(h(1, 1), ACCENT, .1, -.05)
    flat(s, [(.2, -.38, -6.6), (.82, -.4, -5.5), (.72, -.4, -5.4), (1.24, -.42, -4.1), (.98, -.41, -4.25), (1.12, -.42, -3.2), (.7, -.4, -3.9), (.4, -.38, -3.8)], .05, ACCENT, SHADE)


def body(s):
    h = s.hull([SEAM, (-1.7, .62, .98, .68, .32, -.34, -.92, .1), (.0, .72, 1.12, .8, .38, -.32, -.96, .12), (.9, .92, 1.42, 1.0, .36, -.3, -.98, .13), (2.4, .9, 1.38, .98, .3, -.28, -.94, .13), (3.3, .6, .96, .68, .12, -.28, -.7, .1)], skin((0,)))
    s.tail()
    s.panel(h(3, 1), DARK, .2)
    # the fire, half sunk into its back and held by iron hoops
    y = .34
    s.lathe(0, y, .1, [(0, .08), (.4, .34), (.62, .42), (.66, .34)], [BODY, BODY, DARK], sides=10, mirror=False)
    s.lathe(0, y, .7, [(0, .32), (.5, .36), (1.2, .35), (1.7, .31)], [GLOW, GLOW, GLOW], sides=10, mirror=False)
    s.lathe(0, y, 2.3, [(0, .34), (.05, .42), (.45, .34), (1.1, .06)], [DARK, BODY, BODY], sides=10, mirror=False)
    for z in (1.02, 1.5, 1.98):
        s.arc(0, y, z, [(a, .39, .035, .045) for a in range(-100, 101, 40)], METAL, METAL, plane="up")


def cockpit(s):
    s.cab([(-1.9, .28, .5, .08, 0), (-1.05, .4, .58, .6, .02), (.05, .42, .58, .72, .04), (.6, .38, .54, .7, .04), (1.7, .16, .34, .2, .02)], [GLASS, GLASS, ACCENT, BODY], -.3)
    # flames that lick up behind the pilot's head
    leaf(s, [(-.05, .02), (.12, .5), (.3, .78), (.33, .56), (.58, 1.02), (.62, .66), (1.05, .7), (.95, .42), (1.5, .36), (1.3, .02)], .5, .1, .12, .035, ACCENT, SHADE)


def wings(s):
    s.plate([(.72, -.34, -.6, 2.0, .16), (1.9, -.38, .5, 2.0, .1)], BODY, SHADE)
    flat(s, [(1.5, -.38, .1), (2.4, -.4, .75), (3.08, -.42, 1.8), (2.75, -.41, 1.7), (3.05, -.42, 3.1), (2.45, -.4, 2.35), (2.4, -.4, 3.6), (1.75, -.38, 2.5), (1.4, -.37, 2.0)], .06, ACCENT, SHADE)
    leaf(s, [(.8, -.15), (1.3, .5), (1.75, 1.05), (1.95, .85), (2.7, 1.5), (4.1, 1.95), (3.4, 1.25), (4.6, 1.15), (3.5, .6), (4.0, .3), (2.9, -.15)], .5, .15, .42, .05, ACCENT, SHADE)
