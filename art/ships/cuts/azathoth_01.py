"""Azathoth: the horror at the center of everything. A round mouth full of teeth, lamps for eyes, and arms that curl."""
from kit import *

INFO = {
    "nose": {"name": "Lamprey mouth", "good": ["boost", "accel"], "bad": ["speed"]},
    "body": {"name": "Many eyes", "seat": [0, .26, -1.6], "side": .3, "back": .1, "good": ["armor"], "bad": ["accel"]},
    "cockpit": {"name": "Tentacle hood", "good": ["armor", "strafe"], "bad": ["speed"]},
    "wings": {"name": "Tentacles", "tip": [3.0, -.62, 2.0], "good": ["handling", "strafe"], "bad": ["speed"]},
}


def nose(s):
    h = s.hull([(-6.3, .66, .88, .68, .02, -.4, -.88, .1), (-5.5, .72, 1.08, .78, .2, -.38, -.98, .13), (-4.4, .68, 1.04, .74, .24, -.36, -.96, .12), SEAM], skin())
    s.panel(h(1, 1), SHADE, .14)
    # the mouth, an air intake with teeth all the way round
    s.lathe(0, -.43, -6.9, [(.6, .16), (.2, .44), (.0, .6), (.12, .74), (.62, .86)], [DARK, DARK, ACCENT, BODY], sides=12, squash=.72, mirror=False)
    for i in range(10):
        q = math.tau * (i + .5) / 10
        horn(s, [(.5 * math.sin(q), -.43 + .36 * math.cos(q), -6.76, .1), (.32 * math.sin(q), -.43 + .23 * math.cos(q), -6.96, .01)], [LIGHT], sides=4, mirror=False, caps=(LIGHT, LIGHT))
    eye(s, .5, .1, -6.0, (.3, 1, -.7), .13)
    eye(s, .92, -.06, -5.2, (.8, .7, -.4), .17)


def body(s):
    h = s.hull([SEAM, (-2.2, .72, 1.16, .84, .3, -.36, -1.0, .13), (-.6, .8, 1.3, .94, .4, -.34, -1.08, .16), (1.4, .74, 1.24, .88, .44, -.32, -1.04, .15), (3.2, .5, .84, .6, .2, -.3, -.8, .1)], skin())
    s.tail(plain=True)
    for y in (-.5, -.28, -.06):
        s.box(0, y, 3.16, .7, .07, .14, DARK, mirror=False)
    s.panel(h(2, 0), DARK, .12)
    # lamps along both flanks, no two the same
    for x, y, z, r in ((1.05, .02, -1.85, .16), (1.12, .08, -1.1, .22), (1.16, .02, -.35, .14), (1.1, .12, .35, .18), (1.02, .2, 1.1, .13)):
        eye(s, x, y, z, (.8, .75, -.15), r)
    for x, z, r in ((.58, 2.35, .17), (.3, 2.75, .12)):
        eye(s, x, .38 - (z - 1.4) * .12, z, (.2, 1, .2), r)


def cockpit(s):
    s.canopy(-1.85, 1.5, .54, 0, .64, .62, BODY)
    # two arms that hold the glass from behind
    horn(s, [(.18, .1, 1.35, .17), (.46, .34, .95, .16), (.62, .56, .4, .13), (.6, .7, -.15, .1), (.42, .8, -.5, .07), (.24, .76, -.62, .015)], [BODY, BODY, ACCENT, ACCENT])
    eye(s, 0, .5, .95, (0, 1, .5), .13, mirror=False)


def wings(s):
    # two broad arms a side that curl up at the end, and two that rise from the back
    horn(s, [(.66, -.32, .3, .5, .15), (1.4, -.46, .35, .42, .13), (2.2, -.62, .85, .34, .11), (2.85, -.6, 1.75, .26, .1), (3.0, -.3, 2.6, .16, .09), (2.8, .1, 3.1, .1, .07), (2.45, .25, 3.05, .015)], [BODY, BODY, BODY, ACCENT, ACCENT, ACCENT])
    horn(s, [(.66, -.3, 1.7, .42, .14), (1.3, -.3, 2.2, .34, .12), (1.85, -.1, 3.0, .24, .1), (1.95, .35, 3.7, .15, .09), (1.7, .7, 3.95, .08, .06), (1.45, .72, 3.7, .015)], [SHADE, BODY, ACCENT, ACCENT])
    horn(s, [(.58, .16, .72, .19, .18), (.7, .7, 1.15, .2), (.9, 1.25, 1.65, .18), (.96, 1.72, 2.4, .14), (.78, 1.95, 3.05, .1), (.55, 1.8, 3.4, .06), (.5, 1.55, 3.3, .012)], [BODY, BODY, BODY, ACCENT, ACCENT, ACCENT])
