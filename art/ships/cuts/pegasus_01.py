"""Pegasus: a slim jet. Long narrow nose with a blunt dark end, a big framed canopy with a long back, gull wings that droop, a T tail."""
from kit import *

INFO = {
    "nose": {"name": "Blunt lance", "good": ["speed"], "bad": ["strafe"]},
    "body": {"name": "Tail boom", "seat": [0, .13, -1.6], "side": 0.0, "back": 0.0, "good": ["accel", "handling"], "bad": ["armor"]},
    "cockpit": {"name": "Long canopy", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Gull wings", "tip": [3.1, -.25, 1.85], "root": .75, "roof": 1.42, "good": ["handling"], "bad": ["armor"]},
}


def nose(s):
    h = s.hull([(-7.7, .25, .4, .28, -.26, -.42, -.62, .05), (-7.45, .28, .44, .32, -.22, -.42, -.65, .05), (-4.5, .47, .75, .53, .0, -.39, -.76, .07), SEAM],
        lambda i, j: DARK if j == 2 or i == 0 else SHADE if j > 2 else ACCENT if i == 1 else BODY)
    s.panel(h(2, 1), SHADE, .09, -.03)
    s.panel(h(1, 3), DARK, .1, -.03)


def body(s):
    h = s.hull([SEAM, (-1.3, .64, 1.0, .72, .25, -.35, -.93, .1), (.4, .6, 1.02, .7, .36, -.33, -.94, .11), (2.35, .52, .88, .6, .26, -.32, -.82, .1), (2.75, .26, .4, .3, .22, -.2, -.56, .07), (3.6, .17, .27, .19, .14, -.12, -.38, .05)],
        lambda i, j: DARK if j == 2 else SHADE if j > 2 else ACCENT if i == 4 or i == 1 and j == 0 else BODY)
    s.tail()
    s.panel(h(0, 1), SHADE, .09, -.03)
    # the wing's old shoulders, and the slung pods below them
    s.plate([(.4, .2, -.5, 2.2, .1), (.68, .4, -.5, 2.2, .09), (.88, .1, -.45, 2.1, .07), (.84, -.3, -.4, 2.0, .05)], ACCENT, ACCENT)
    s.lathe(.82, -.72, 0, [(-2.1, .08), (-1.75, .19), (-1.35, .24), (.3, .24), (.6, .24), (1.9, .22), (2.3, .14), (2.75, .2)], [DARK, DARK, SHADE, ACCENT, SHADE, METAL, METAL, DARK], sides=8)


def cockpit(s):
    s.cab([(-1.9, .28, .54, .1, .0), (-1.2, .42, .64, .6, .04), (-.3, .45, .68, .74, .08), (.35, .43, .66, .72, .1), (.6, .4, .64, .68, .1), (1.75, .2, .46, .34, .08)], [GLASS, GLASS, GLASS, ACCENT, BODY], sill=-.33)
    # scoops on both sides of the collar
    s.plate([(.5, .16, .1, 1.35, .09), (.66, .34, .0, 1.2, .09), (.72, .1, .1, 1.2, .07)], SHADE, DARK)
    for i in range(3):
        s.box(0, .66 - i * .075, .82 + i * .25, .34 - i * .05, .1, .12, DARK, .8, mirror=False)


def wings(s):
    s.plate([(.75, -.22, -.7, 1.7, .16), (1.05, .3, -.7, 1.65, .14), (1.55, .74, -.55, 1.6, .12), (2.1, .66, -.2, 1.7, .1), (2.65, .32, .4, 1.95, .07), (3.1, -.25, 1.25, 2.45, .04)], BODY, ACCENT)
    s.plate([(0, .15, .8, 2.9, .13, UP), (0, .5, 2.1, 3.5, .11, UP), (0, 1.5, 3.4, 4.4, .07, UP)], BODY, ACCENT, mirror=False)
    s.plate([(0, 1.5, 3.3, 4.35, .07), (1.4, 1.45, 3.9, 4.6, .03)], ACCENT, BODY)
