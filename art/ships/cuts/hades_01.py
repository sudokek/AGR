"""Hades: a low plated slab with a jagged jaw. A rake of spikes, spiked shoulders, a barred bunker, pods with split tail blades."""
from kit import *

INFO = {
    "nose": {"name": "Spikes", "good": ["speed"], "bad": ["handling"]},
    "body": {"name": "Spiked armor", "seat": [0, .2, -1.6], "side": .75, "back": 0.0, "good": ["armor"], "bad": ["accel"]},
    "cockpit": {"name": "Bunker", "good": ["armor"], "bad": ["handling"]},
    "wings": {"name": "Spiked pods", "tip": [2.76, -.36, 1.3], "root": .75, "good": ["boost", "armor"], "bad": ["strafe"]},
}


def spike(s, x, y, w, tip, back, t=.12, left=None):
    """a flat spike pointing ahead: orange edges, plated middle. left: how far back its inner side begins"""
    out = tip + (back - tip) * .62
    s.plate([(x - w, y, out if left is None else left, back, t * .6), (x, y, tip, back, t), (x + w, y, out, back, t * .6)], BODY, ACCENT)


def nose(s):
    h = s.hull([(-5.6, .76, .98, .8, -.3, -.44, -.62, .03), (-4.6, .82, 1.14, .9, -.04, -.42, -.8, .06), SEAM], skin(strip=ACCENT))
    s.panel(h(1, 1), DARK, .1, -.03)
    for x, w, tip in ((.2, .2, -6.25), (.6, .2, -6.75)):
        spike(s, x, -.45, w, tip, -5.2)
    # the long outer ones lie along the flanks
    s.plate([(.76, -.45, -5.9, -4.4, .07), (1.0, -.45, -7.95, -3.9, .15), (1.24, -.45, -5.7, -3.5, .06)], BODY, ACCENT)
    s.vents(.4, -.24, -5.25, .3, .42, 4, .1)


def body(s):
    h = s.hull([SEAM, (-1.9, .86, 1.45, 1.02, .24, -.4, -.96, .07), (-.2, .96, 1.74, 1.2, .36, -.4, -1.02, .09), (1.7, .94, 1.8, 1.24, .4, -.4, -1.02, .1), (2.9, .84, 1.62, 1.1, .32, -.4, -.92, .1), (3.15, .78, 1.54, 1.04, .26, -.4, -.86, .09)],
               lambda i, j: ACCENT if j == 2 or i == 4 and j < 2 else SHADE if j > 2 else BODY)
    s.tail()
    for i in (0, 1, 2, 3):
        s.panel(h(i, 1), DARK, .1, -.04)
    # the jaw goes on down the shoulders
    for x, tip, back in ((1.08, -2.97, -1.6), (1.42, -2.4, -.8), (1.72, -1.75, .2)):
        spike(s, x, -.4, .17, tip, back, .13)
    s.vents(.5, .4, 1.0, .34, .6, 4, -.01)


def cockpit(s):
    s.cab([(-1.85, .27, .54, .05, .0), (-.9, .3, .66, .44, .04), (.4, .3, .66, .52, .06), (1.7, .16, .42, .3, .04)], [GLASS, DARK, BODY], sill=-.3)
    # bars before the glass
    for x in (-.15, 0, .15):
        s.loft([[(x + a * .022, y + b, z) for a, b in ((-1, .035), (1, .035), (1, -.04), (-1, -.04))] for z, y in ((-1.86, .05), (-.85, .45))], lambda i, j: DARK, (DARK, DARK))
    # a brow of short spikes over them
    for x, tip in ((-.44, -1.3), (-.15, -1.2), (.15, -1.2), (.44, -1.3)):
        y = .5 if abs(x) < .3 else .36
        s.plate([(x - .14, y, -.98, -.4, .03), (x, y + .02, tip, -.3, .06), (x + .14, y, -.98, -.4, .03)], BODY, ACCENT, mirror=False)
    # and a ridge behind
    s.loft([[(a * w, y + b, z) for a, b in ((-.5, .09), (.5, .09), (1, -.06), (-1, -.06))] for z, y, w in ((-.4, .48, .1), (.4, .53, .14), (1.72, .3, .07))], lambda i, j: BODY if j else ACCENT, (DARK, DARK))


def wings(s):
    # thin and far back at the root (hidden in the body), so that it also fits between stacked engines
    s.plate([(.75, -.4, 1.75, 3.1, .05), (1.0, -.4, 1.55, 3.12, .12), (2.1, -.4, .5, 3.4, .14)], SHADE, ACCENT)
    for m in (1, -1):
        h = s.hull([(.2, .28, .44, .32, .1, -.3, -.78, .08), (2.3, .34, .52, .38, .3, -.3, -.88, .1), (3.9, .28, .44, .32, .2, -.3, -.78, .08)], skin((1,)), 2.24 * m)
        back = s.back
        s.panel([back], METAL, .06, -.02)
        s.panel([back], GLOW, .08, -.12)
        s.panel(h(0, 1), DARK, .09, -.03)
    # the jaw again, at the pods' mouths
    for x, tip in ((2.04, -.75), (2.46, -1.35)):
        spike(s, x, -.32, .2, tip, .6, .13)
    # the split tail
    s.plate([(2.24, .16, 1.5, 3.7, .12, UP), (2.95, 1.35, 3.1, 4.5, .05, UP)], BODY, ACCENT)
