"""Samaritan: a rescue ship. Two padded arms to carry a wreck home, a heartbeat on its deck, a light bar and a fan on each side."""
from kit import *

INFO = {
    "nose": {"name": "Padded arms", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Heartbeat deck", "seat": [0, .2, -1.6], "side": .5, "back": .1, "good": ["armor"], "bad": ["handling"]},
    "cockpit": {"name": "Light bar", "good": ["boost", "armor"], "bad": ["speed"]},
    "wings": {"name": "Side fans", "tip": [3.05, -.2, .9], "good": ["strafe"], "bad": ["accel"]},
}


def rotor(s, x, y, z, r, blades=5, n=11):
    """A fan lying flat in a deep ring."""
    s.lathe(x, y, z, [(-.2, r * .82), (-.24, r * .98), (-.1, r * 1.08), (.12, r * 1.08), (.2, r), (.17, r * .86), (-.2, r * .82)], [DARK, SHADE, ACCENT, BODY, METAL, DARK], axis="y", sides=n)
    s.lathe(x, y, z, [(-.12, r * .24), (.08, r * .24), (.16, r * .08)], [DARK, METAL], axis="y", sides=6)
    for m in (1, -1):
        for i in range(blades):
            a = math.tau * i / blades
            ring = []
            for q, w in ((r * .2, .12), (r * .88, .24)):
                ox, oz, sx, sz = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
                ring.append([(m * (x + ox * q + sx * d * w * r), y + e, z + oz * q + sz * d * w * r) for d, e in ((-1, .06), (1, -.04), (1, -.07), (-1, .03))])
            s.loft(ring, lambda i, j: METAL, (METAL, METAL))


def nose(s):
    s.hull([(-4.3, .48, .78, .56, .02, -.36, -.74, .08), SEAM], skin(strip=ACCENT))
    for m in (1, -1):
        a = s.hull([(-6.9, .2, .3, .22, -.1, -.34, -.58, .05), (-5.6, .24, .36, .28, .0, -.34, -.68, .06), (-4.3, .25, .38, .28, .08, -.35, -.74, .06), (-3.2, .14, .22, .18, .08, -.36, -.74, .06)], skin(strip=SHADE), x=m * .7)
        s.panel(a(1, 1), LIGHT, .07, -.03)
        s.panel(a(0, 1), LIGHT, .07, -.03)
    # a soft red pad on the end of each arm
    s.box(.7, -.34, -7.06, .7, .54, .32, ACCENT, .84)
    s.box(.7, -.34, -6.86, .76, .6, .1, DARK)
    # the winch between them
    s.box(0, -.34, -4.4, .5, .3, .4, DARK, mirror=False)
    horn(s, [(0, -.34, -4.5, .05), (0, -.36, -4.95, .05), (0, -.52, -5.1, .05), (0, -.6, -4.95, .04)], [METAL], 5, False, (METAL, METAL))


def body(s):
    h = s.hull([SEAM, (-2.3, .9, 1.36, 1.08, .22, -.3, -.86, .12), (-1.2, 1.08, 1.56, 1.26, .3, -.26, -.88, .14), (1.9, 1.08, 1.56, 1.26, .36, -.24, -.88, .14), (3.0, .86, 1.24, 1.0, .28, -.24, -.74, .12), (3.3, .7, 1.0, .8, .18, -.24, -.6, .1)], skin(strip=ACCENT))
    s.tail()
    s.panel(h(2, 3), DARK, .16)
    s.panel(h(3, 1), LIGHT, .08, -.03)
    # its heartbeat, across the deck
    beat = [(-.95, 1.4), (-.36, 1.4), (-.2, 1.14), (.0, 1.72), (.17, 1.24), (.28, 1.4), (.95, 1.4)]
    for (a, b), (c, d) in zip(beat, beat[1:]):
        l = math.hypot(c - a, d - b); nx, nz = -(d - b) / l * .04, (c - a) / l * .04
        s.mark([(a + nx, b + nz), (c + nx, d + nz), (c - nx, d - nz), (a - nx, b - nz)], ACCENT)


def cockpit(s):
    s.cab([(-1.85, .34, .6, .1, .0), (-1.1, .46, .7, .6, .06), (-.3, .46, .7, .66, .08), (.15, .42, .66, .62, .08), (1.3, .34, .56, .2, .06)], [GLASS, GLASS, BODY, BODY], -.3)
    s.box(0, .66, -.1, .9, .1, .2, DARK, mirror=False)
    s.box(.27, .78, -.1, .32, .18, .18, ACCENT)
    s.box(0, .78, -.1, .2, .18, .18, LIGHT, mirror=False)


def wings(s):
    s.plate([(.75, -.2, .0, 1.8, .14), (1.62, -.2, .4, 1.4, .13)], SHADE, DARK)
    rotor(s, 2.2, -.2, .9, .78)
    s.plate([(.75, -.18, 1.95, 3.0, .12), (1.9, -.08, 2.4, 3.3, .08), (2.3, .35, 2.9, 3.6, .04)], BODY, ACCENT)
