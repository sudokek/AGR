"""Selene: a crescent moon, horns first. Every part carries a moon of its own."""
from kit import *

INFO = {
    "nose": {"name": "Moon horns", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Crescent", "seat": [0, .2, -1.6], "side": .3, "back": 0.0, "good": ["speed"], "bad": ["accel"]},
    "cockpit": {"name": "Teardrop", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Sickle", "tip": [3.12, -.34, 0], "root": .74, "good": ["handling", "strafe"], "bad": ["accel"]},
}


def moon(s, y, z, rx, front, back, points, sides=(1,), floor=None, whole=True):
    """A crescent lying flat, horns to the front: white on top, accent all along the outer edge.
    points: (angle from ahead, half width, half height, rise), from a horn's tip to the belly.
    floor: the height its underside runs down to, or none if it is as thick below as above."""
    if whole:
        points = points + [(360 - a, *rest) for a, *rest in reversed(points) if a != 180]
    for m in sides:
        rings = []
        for deg, w, h, up in points:
            a = math.radians(deg)
            rz = front if math.cos(a) > 0 else back
            nx, nz = math.sin(a) / rx, -math.cos(a) / rz
            l = math.hypot(nx, nz)
            low = -h if floor is None else floor - y - up
            ring = [(-w, 0), (-w * .5, h), (w * .4, h), (w, 0), (w * .5, low), (-w * .5, low)]
            rings.append([(m * (rx * math.sin(a) + d * nx / l), y + up + u, z - rz * math.cos(a) + d * nz / l) for d, u in ring])
        s.loft(rings, lambda i, j: ACCENT if j in (2, 3) else SHADE if j in (4, 5) else BODY, (ACCENT, ACCENT))


def nose(s):
    # joined on at the very tip: the hull ends inside it and nothing sticks out between the horns
    moon(s, -.32, -6.4, .87, 1.68, 1.75, [(20, .02, .02, .0), (38, .13, .07, .0), (58, .23, .13, .0), (80, .32, .19, .0), (104, .39, .24, .0), (130, .45, .28, .0), (156, .5, .31, .0), (180, .52, .32, .0)])
    s.hull([(-5.0, .13, .24, .16, -.2, -.38, -.54, .03), (-4.2, .36, .56, .4, .03, -.36, -.7, .06), SEAM], skin((0, 1)))


def body(s):
    s.hull([SEAM, (-1.6, .56, .96, .64, .3, -.34, -.88, .1), (1.0, .66, 1.05, .72, .42, -.32, -.94, .12), (3.2, .5, .84, .56, .22, -.32, -.78, .1)], skin())
    s.tail()
    moon(s, -.38, -1.25, 1.5, 2.6, 1.75, [(49, .02, .02, .0), (62, .1, .08, .0), (76, .18, .15, .0), (92, .28, .22, .0), (112, .42, .29, .0), (134, .55, .34, .0), (180, .55, .35, .0)])
    s.vents(.27, .35, 1.7, .26, .6, 3, -.05)
    s.vents(-.27, .35, 1.7, .26, .6, 3, -.05)


def cockpit(s):
    s.canopy(-1.7, 1.35, .5, 0, .66, .6, SHADE)
    s.hull([(-1.9, .17, .27, .2, .13, -.04, -.28, .03), (-1.1, .3, .47, .36, .28, .02, -.3, .03)], skin((0,)))
    moon(s, .12, -.1, .68, 1.65, 1.2, [(30, .02, .02, .0), (48, .07, .06, .0), (72, .12, .1, .0), (104, .17, .14, .0), (142, .22, .18, .0), (180, .24, .2, .0)], floor=-.28)


def wings(s):
    moon(s, -.34, -.1, 2.68, 2.7, 1.8, [(33, .02, .02, .0), (46, .14, .08, .0), (60, .26, .15, .0), (77, .38, .22, .0), (96, .45, .28, .0), (118, .5, .3, .0), (142, .52, .28, .0), (163.5, .52, .22, .0)], sides=(1, -1), whole=False)
    s.plate([(2.35, -.3, -.6, 1.2, .1, UP), (2.95, .95, .9, 2.4, .05, UP)], BODY, ACCENT)
