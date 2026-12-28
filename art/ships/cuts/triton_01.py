"""Dagon: a shark with its mouth open, eyes, gills that let the hot air out, and fins that curve back."""
from kit import *

INFO = {
    "nose": {"name": "Shark jaw", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Gills", "seat": [0, .2, -1.6], "side": .2, "back": .1, "good": ["speed", "handling"], "bad": ["armor"]},
    "cockpit": {"name": "Gill canopy", "good": ["speed"], "bad": ["strafe"]},
    "wings": {"name": "Shark fins", "tip": [3.1, -.94, 2.0], "good": ["handling"], "bad": ["accel"]},
}


def at(stations, z, k):
    """What number k of a hull's stations is at z."""
    for a, b in zip(stations, stations[1:]):
        if a[0] <= z <= b[0]:
            return a[k] + (b[k] - a[k]) * (z - a[0]) / (b[0] - a[0])
    return stations[0 if z < stations[0][0] else -1][k]


def nose(s):
    st = [(-7.7, .2, .42, .24, -.1, -.24, -.38, .02), (-6.7, .42, .8, .5, .1, -.24, -.54, .03), (-5.0, .56, .96, .66, .18, -.28, -.66, .05), (-3.9, .57, .94, .65, .15, -.33, -.76, .07), SEAM]
    s.hull(st, lambda i, j: DARK if j == 4 and i < 3 else BODY if j < 2 else SHADE)
    s.hull([(-6.9, .18, .34, .2, -.86, -.93, -1.0, .02), (-5.9, .4, .62, .42, -.8, -.93, -1.06, .03), (-4.5, .5, .78, .54, -.66, -.84, -1.02, .04), (-3.4, .44, .68, .5, -.5, -.66, -.84, .03)], lambda i, j: DARK if j == 0 else SHADE)
    for i in range(5):
        z = -7.4 + i * .48
        tooth(s, at(st, z, 3) - .05, at(st, z, 6) + .05, z, -.27, .09)
    for i in range(5):
        tooth(s, .29 + i * .05, -.83 + i * .03, -6.5 + i * .36, .22, .08)
    eye(s, .76, -.02, -6.1, (1, .42, -.3), .13)
    s.box(.42, -.08, -7.2, .12, .08, .22, DARK)


def body(s):
    st = [SEAM, (-1.6, .66, 1.14, .76, .3, -.28, -.92, .06), (.6, .7, 1.22, .8, .42, -.26, -.96, .06), (2.5, .6, 1.02, .66, .36, -.24, -.82, .05), (3.6, .3, .5, .34, .16, -.22, -.5, .04)]
    s.hull(st, lambda i, j: BODY if j < 2 else SHADE)
    s.tail()
    # five flaps, each open and dark behind
    for i in range(5):
        z = -1.0 + i * .4
        for m in (1, -1):
            rings = []
            for x, y, back in ((.98, .08, 0), (1.32, -.26, -.08), (1.1, -.66, -.02)):
                k = at(st, z, 2) / 1.34
                rings.append([(m * (x * k + a), y, z + back + b) for a, b in ((-.06, 0), (.13, .3), (-.08, .34))])
            s.loft(rings, lambda i, j: DARK if j == 1 else ACCENT, (DARK, DARK))


def cockpit(s):
    s.canopy(-1.75, 1.2, .54, 0, .56, .66, BODY)
    for i in range(3):
        s.box(.4 - i * .03, .2, .3 + i * .2, .24, .26, .07, ACCENT, .8)


def wings(s):
    leaf(s, [(.3, 0), (2.5, 0), (2.45, .26), (2.7, .62), (3.2, 1.0), (2.3, .87), (1.5, .55)], 0, .24, 0, .08, BODY, ACCENT, False)
    s.plate([(.75, -.36, -.7, 1.5, .18), (2.0, -.6, .0, 1.8, .13), (2.7, -.82, .9, 2.1, .08), (3.1, -.96, 1.7, 2.4, .03)], BODY, ACCENT)
    # a tail on each side
    leaf(s, [(1.9, 0), (2.9, 0), (3.4, .4), (3.9, .9), (3.2, .75), (2.5, .4)], .6, -.1, .5, .06, BODY, ACCENT)
