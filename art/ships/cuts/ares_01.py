"""Ares: a wide brawler with a ram for a nose."""
from kit import *

INFO = {
    "nose": {"name": "Ram", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Muscle car", "seat": [0, .22, -1.6], "side": .45, "back": 0.0, "good": ["armor", "boost"], "bad": ["accel"]},
    "cockpit": {"name": "Truck cab", "good": ["armor"], "bad": ["speed"]},
    "wings": {"name": "Big spoiler", "tip": [3.0, -.5, 1.2], "root": .75, "roof": 1.4, "high": 1.1, "good": ["handling"], "bad": ["speed"]},
}


def nose(s):
    # The neck: a dark band and the orange hood before the seam.
    side = lambda i, j: DARK if j == 2 or (i == 1 and j < 2) else SHADE if j >= 3 else BODY
    h = s.hull([(-5.7, .5, .7, .52, -.2, -.44, -.82, .05), (-4.6, .57, .83, .6, .0, -.41, -.88, .08), (-4.25, .57, .85, .6, .03, -.4, -.88, .08), SEAM], side)
    s.panel(h(2, 0), ACCENT, .09, -.04)
    s.panel(h(2, 1), DARK, .08, -.04)
    # The ram, and the two rails that trail from its ends.
    s.hull([(-7.1, .84, 1.03, .84, -.36, -.57, -.82, .04), (-6.4, 1.0, 1.25, 1.0, -.08, -.5, -.96, .1), (-5.6, .96, 1.23, .96, -.1, -.5, -.94, .1), (-5.25, .7, .88, .7, -.22, -.5, -.82, .06)],
           lambda i, j: DARK if j == 2 else ACCENT if i == 0 else BODY)
    s.box(1.09, -.46, -4.85, .24, .5, 1.9, SHADE, .85)
    s.box(1.09, -.19, -4.6, .12, .06, .3, DARK)


def body(s):
    side = lambda i, j: DARK if j == 2 else SHADE if j >= 3 else BODY
    h = s.hull([SEAM, (-2.2, .86, 1.45, .95, .24, -.36, -1.0, .13), (-.7, 1.04, 1.62, 1.12, .38, -.34, -1.08, .16), (.6, 1.06, 1.52, 1.12, .42, -.32, -1.08, .17),
                (2.5, .96, 1.42, 1.02, .36, -.3, -1.0, .15), (3.2, .8, 1.22, .86, .2, -.3, -.8, .11)], side)
    s.panel(h(0, 0) + h(1, 0), ACCENT, .07, -.03)
    s.panel(h(0, 1), DARK, .08, -.1)
    s.panel(h(1, 1), DARK, .14)
    s.panel(h(2, 1), DARK, .12)
    s.panel(h(3, 1), ACCENT, .12)
    s.tail(METAL, .13, plain=True)
    for y in (.0, -.18, -.36, -.54):
        s.box(0, y, 3.14, 1.35, .08, .16, DARK, mirror=False)
    s.box(.82, .0, 3.2, .26, .15, .12, LIGHT)


def cockpit(s):
    s.cab([(-1.85, .5, .82, .06, .0), (-.95, .55, .88, .66, .04), (.2, .55, .88, .76, .06), (.75, .51, .84, .68, .06), (1.75, .35, .62, .14, .0)], [GLASS, GLASS, SHADE, DARK], sill=-.3)


def wings(s):
    # A thick deck with louvres, and the big spoiler on two raked fins.
    s.plate([(.75, -.32, -1.7, 2.9, .22), (2.45, -.42, -1.1, 2.9, .2), (3.0, -.55, -.3, 2.6, .11)], BODY)
    s.vents(2.2, -.22, -.55, .5, 1.2, 5, .02)
    s.plate([(2.6, -.4, 1.4, 2.8, .1, UP), (2.68, .5, 2.2, 3.5, .08, UP), (2.8, 1.47, 3.1, 4.3, .06, UP)], BODY, ACCENT)
    s.plate([(0, 1.47, 3.2, 4.3, .06), (3.05, 1.47, 3.2, 4.3, .06)], DARK, ACCENT)
