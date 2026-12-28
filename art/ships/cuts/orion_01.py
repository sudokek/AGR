"""Orion: an open-wheel racer. Needle nose with a front wing, slim tub with side intakes, airbox, pods on bare struts, a high rear wing."""
from kit import *

INFO = {
    "nose": {"name": "Front wing", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Racing tub", "seat": [0, .17, -1.6], "side": .6, "back": .1, "good": ["speed", "accel"], "bad": ["armor"]},
    "cockpit": {"name": "Airbox", "good": ["accel"], "bad": ["armor"]},
    "wings": {"name": "Open wheels", "tip": [3.08, -.62, 2.95], "root": .45, "roof": 1.24, "good": ["handling", "strafe"], "bad": ["armor"]},
}


def bar(s, a, b, w, h, tone=METAL):
    """a bare strut from a to b, w long in z and h thick (six sides: the game takes pieces under 20 triangles for details)"""
    for m in (1, -1):
        s.loft([[(m * x, y + q, z + p) for p, q in ((-w, 0), (-w * .4, h), (w * .5, h), (w, 0), (w * .5, -h), (-w * .4, -h))] for x, y, z in (a, b)], lambda i, j: tone)


def nose(s):
    s.hull([(-7.75, .15, .23, .17, -.5, -.6, -.7, .03), (-5.0, .32, .48, .36, -.14, -.46, -.8, .065), SEAM], skin((0,)))
    # front wing: main plane, a flap behind and above it, end plates
    s.plate([(0, -.67, -7.9, -7.0, .05), (1.2, -.74, -7.45, -6.6, .05)], ACCENT, BODY)
    s.plate([(.1, -.52, -6.95, -6.5, .035), (1.2, -.56, -6.6, -6.15, .035)], ACCENT, DARK)
    s.plate([(1.2, -.98, -7.7, -5.95, .04, UP), (1.21, -.3, -7.4, -5.8, .04, UP)], BODY, ACCENT)
    # turning vanes
    s.plate([(.42, -.6, -4.7, -4.0, .06), (.86, -.66, -4.4, -3.75, .05)], METAL)
    s.plate([(.86, -.98, -4.6, -3.6, .03, UP), (.9, -.36, -4.35, -3.4, .03, UP)], BODY, ACCENT)


def body(s):
    s.hull([SEAM, (-1.7, .56, 1.0, .7, .25, -.38, -.92, .09), (.4, .6, .92, .7, .42, -.4, -.98, .12), (2.2, .48, .88, .62, .48, -.38, -.94, .12), (3.55, .24, .42, .32, .24, -.34, -.76, .09)], skin())
    s.tail()
    s.vents(0, .45, .75, .56, .8, 5, .03)
    # side pods with a deep square mouth, pinched in behind
    for m in (1, -1):
        def ring(z, a, b, top, low, k=0):
            c = (b - a) * .16
            return [(m * x, y, z) for x, y in ((a + k, top - k), (b - c - k, top - k), (b - k, top - .2 - k * .6), (b - k, low + .24 + k * .6), (b - c * 1.6 - k, low + k), (a + k, low + k))]
        s.loft([ring(.05, .75, 1.62, -.06, -.88, .09), ring(-.7, .75, 1.6, -.1, -.86, .07), ring(-.78, .75, 1.6, -.1, -.86), ring(.35, .75, 1.66, .05, -.94), ring(1.5, .7, 1.45, .0, -.92), ring(2.7, .6, .95, -.14, -.84)],
               lambda i, j: DARK if i == 0 else ACCENT if i == 1 else DARK if j == 2 else SHADE if j > 2 else ACCENT if i == 2 else BODY)
    s.vents(1.12, .03, .62, .4, .6, 4, -.02)
    # the floor
    s.plate([(.5, -.92, -2.3, 3.0, .05), (1.3, -.95, -1.5, 2.8, .04), (1.72, -.95, -.6, 2.3, .03)], DARK, ACCENT)


def cockpit(s):
    # tub, slim bubble, and the airbox standing behind the head
    s.hull([(-1.85, .1, .2, .16, -.04, -.12, -.26, .02), (-1.1, .4, .52, .46, .12, -.02, -.26, .04), (.3, .46, .56, .5, .2, .02, -.26, .05), (1.75, .16, .3, .26, .06, -.04, -.26, .03)], skin((0,)))
    s.canopy(-1.7, .75, .41, .08, .6, .7, DARK)
    out = [(.05, .2, .24, .3, 1.02, .5), (.5, .2, .25, .34, 1.0, .1), (.62, .17, .25, .36, .73, .1), (1.7, .04, .06, .16, .2, .05)]
    ring = lambda z, a, b, c, top, low, k=0: [(-a + k, top - k, z), (a - k, top - k, z), (b - k, (top + low) / 2, z), (c - k, low + k, z), (-c + k, low + k, z), (-b + k, (top + low) / 2, z)]
    s.loft([ring(.3, *out[0][1:], .06), ring(.05, *out[0][1:], .045)] + [ring(*o) for o in out], lambda i, j: DARK if i == 0 or j == 3 else ACCENT if i == 1 or i == 3 else BODY)


def wings(s):
    # four pods where wheels would be, each on two bare struts. The front pair: a low one ahead of any engine beside the
    # body, and a high one that runs level between two stacked engines
    for z in (-2.3, 1.95):
        s.lathe(2.6, -.62, z, [(0, .28), (.5, .5), (.75, .5), (1.75, .42), (2.15, .29), (2.15, .22), (2.0, .18)], [DARK, ACCENT, DARK, METAL, DARK, GLOW], sides=8)
    bar(s, (.75, -.34, .04), (2.3, -.58, -1.65), .13, .045)
    bar(s, (.74, -.15, .66), (2.5, -.3, -.7), .13, .035)
    bar(s, (.75, -.34, 2.2), (2.3, -.58, 2.05), .13, .045)
    bar(s, (.75, -.34, 2.42), (2.3, -.58, 2.95), .13, .045)
    # the supports share a corner (.95, 1.24, 3.17) with the rear wing: one piece, so an engine below never parts them
    s.plate([(.45, .13, 1.5, 2.5, .06, UP), (.95, 1.24, 3.17, 3.95, .05, UP)], DARK, ACCENT)
    s.plate([(x, 1.3, 2.95, 4.05, .06) for x in (-2.2, -.95, .95, 2.2)], ACCENT, BODY, mirror=False)
    s.plate([(2.2, 1.14, 2.9, 4.1, .035, UP), (2.2, 1.72, 3.05, 4.35, .035, UP)], BODY, ACCENT)
