"""Eos: a long, very narrow needle with a slim teardrop canopy, and an open diamond of swept wings around the tail.
The diamond comes back small on every part."""
from kit import *

INFO = {
    "nose": {"name": "Stiletto", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Spindle", "seat": [0, .22, -1.6], "side": 0.0, "back": .05, "good": ["speed", "accel"], "bad": ["armor"]},
    "cockpit": {"name": "Halo canopy", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Diamond ring", "tip": [3.08, .2, 2.0], "root": .72, "roof": 1.3, "high": .9, "good": ["handling", "boost"], "bad": ["speed"]},
}


def nose(s):
    # the accent cap, a dark joint, then the long pink part with its sunken accent panels
    h = s.hull([(-8.0, .08, .17, .11, -.36, -.44, -.52, .025), (-6.3, .3, .5, .35, -.1, -.41, -.69, .06), (-6.22, .27, .46, .32, -.13, -.41, -.66, .055), (-6.14, .31, .52, .37, -.08, -.41, -.7, .06), SEAM],
               lambda i, j: DARK if j == 2 or i in (1, 2) else SHADE if j > 2 else ACCENT if i == 0 else BODY)
    s.panel(h(3, 1), ACCENT, .1, -.05)


def body(s):
    h = s.hull([SEAM, (-1.4, .58, .94, .66, .31, -.35, -.91, .1), (.5, .6, .97, .68, .4, -.33, -.94, .13), (2.3, .52, .86, .6, .32, -.32, -.86, .12), (3.55, .3, .5, .34, .1, -.32, -.64, .08)], skin())
    s.tail()
    s.panel(h(0, 1), ACCENT, .1, -.05)
    s.panel(h(1, 1), ACCENT, .1, -.05)
    s.panel(h(3, 1), ACCENT, .1, -.05)
    # the diamond lying on its back
    for m in (1, -1):
        s.loft([[(m * (x - w), y - .06, z), (m * (x - w * .6), y + .05, z), (m * (x + w * .6), y + .05, z), (m * (x + w), y - .06, z)] for x, y, z, w in ((.0, .4, .5, .1), (.46, .37, 1.4, .1), (.0, .28, 2.7, .1))], lambda i, j: ACCENT, (ACCENT, ACCENT))
    s.vents(0, .37, 1.15, .42, .6, 4, -.03)


def cockpit(s):
    s.canopy(-1.9, 1.6, .46, 0, .64, .7, BODY)
    # a small diamond ring behind the glass, like the one round the ship's tail
    s.plate([(.25, .14, -.5, .15, .05), (.7, .14, .12, .5, .035)], BODY, ACCENT)
    s.plate([(0, .7, .72, 1.18, .035), (.7, .58, .2, .55, .03)], BODY, ACCENT)
    s.plate([(.7, .12, .1, .52, .03, UP), (.71, .59, .18, .57, .025, UP)], ACCENT, DARK)
    s.plate([(0, .3, .7, 1.2, .06, UP), (0, .7, .74, 1.18, .04, UP)], SHADE, ACCENT, mirror=False)


def wings(s):
    s.plate([(.72, -.38, -.7, 1.0, .13), (3.0, -.62, 1.2, 2.35, .09)], BODY, ACCENT)
    s.plate([(0, 1.45, 3.15, 4.65, .1), (3.0, 1.05, 1.6, 2.75, .08)], BODY, ACCENT)
    s.plate([(3.0, -.66, 1.15, 2.4, .07, UP), (3.05, 1.08, 1.55, 2.8, .06, UP)], ACCENT, DARK)
    s.plate([(0, .2, 1.7, 3.6, .13, UP), (0, 1.45, 3.25, 4.65, .1, UP)], SHADE, ACCENT, mirror=False)
