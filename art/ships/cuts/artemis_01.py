"""Artemis: two long hulls with the pilot slung between them."""
from kit import *

INFO = {
    "nose": {"name": "Twin prows", "good": ["speed", "boost"], "bad": ["armor"]},
    "body": {"name": "Catamaran", "seat": [0, .16, -1.6], "side": .62, "back": 0.0, "good": ["speed", "armor"], "bad": ["handling"]},
    "cockpit": {"name": "Slung pod", "good": ["speed"], "bad": ["armor"]},
    "wings": {"name": "Outriggers", "tip": [3.12, -.7, 2.8], "root": .75, "roof": 1.46, "high": 1.0, "good": ["strafe", "speed"], "bad": ["accel"]},
}


def boom(s, stations, tones, m, front=DARK):
    """A long hull like s.hull, but each station has its own x: (x, z, then as in a hull)."""
    rings = []
    for x, z, wt, wm, wb, ht, hm, hb, strip in stations:
        half = [(wt, ht), (wm, hm + strip), (wm, hm - strip), (wb, hb)]
        rings.append([(m * x + a, b, z) for a, b in [(0.0, ht)] + half + [(0.0, hb)] + [(-a, b) for a, b in reversed(half)]])
    faces = s.loft(rings, lambda i, j: tones(i, min(j, 9 - j)), (front, DARK))
    s.front, s.back = faces["front"], faces["back"]
    return lambda i, side: [faces[i, side], faces[i, 9 - side]]


def nose(s):
    # The pilot's pod ends blunt between two far longer bows.
    c = s.hull([(-4.7, .2, .36, .24, -.12, -.3, -.5, .03), (-4.0, .38, .6, .42, .02, -.32, -.68, .06), SEAM], skin())
    s.panel(c(1, 1), ACCENT, .1)
    for m in (1, -1):
        h = boom(s, [(.86, -8.0, .08, .17, .10, -.47, -.56, -.66, .03), (.86, -6.45, .22, .34, .25, -.19, -.5, -.8, .05), (.86, -5.85, .25, .37, .28, -.13, -.48, -.83, .06),
                     (.86, -4.3, .27, .39, .30, .0, -.42, -.87, .08), (.86, -3.006, .27, .39, .30, .06, -.39, -.85, .09)], skin((1,)), m)
        s.panel(h(2, 0), DARK, .07)
        s.panel(h(3, 0), ACCENT, .07)
        s.panel([h(3, 1)[0 if m > 0 else 1]], DARK, .09)
        s.panel([s.back], METAL, .1, -.1)
    s.plate([(0, -.36, -6.5, -5.75, .08), (.86, -.44, -6.5, -5.75, .08)], ACCENT)


def body(s):
    c = s.hull([SEAM, (-1.8, .55, .92, .62, .25, -.3, -.74, .1), (.6, .62, .96, .68, .38, -.26, -.78, .11), (2.2, .52, .9, .6, .32, -.24, -.7, .1), (3.0, .34, .6, .4, .14, -.24, -.54, .06)], skin())
    s.tail()
    s.panel(c(1, 1), ACCENT, .12)
    for m in (1, -1):
        h = boom(s, [(.91, -2.994, .21, .32, .24, .03, -.36, -.74, .08), (1.10, -1.6, .34, .51, .38, .24, -.40, -.98, .11), (1.14, .5, .36, .53, .40, .32, -.36, -1.02, .13),
                     (1.14, 1.6, .36, .53, .40, .32, -.36, -1.0, .13), (1.14, 2.05, .34, .50, .38, .28, -.36, -.96, .13), (1.13, 3.2, .26, .40, .30, .1, -.36, -.76, .09)], skin((3,)), m, SHADE)
        s.panel([s.front], DARK, .06, -.2)
        s.tail(METAL, .08)
        s.panel(h(0, 0), DARK, .08)
        s.panel(h(1, 0), ACCENT, .13)
        s.panel([h(1, 1)[0 if m > 0 else 1]], DARK, .14)
    s.vents(1.14, .32, .72, .48, .7, 4)


def cockpit(s):
    c = s.hull([(-1.9, .2, .38, .28, -.02, -.12, -.28, .02), (-1.1, .44, .74, .52, .14, -.06, -.3, .04), (.7, .48, .8, .56, .18, -.06, -.3, .05), (1.8, .26, .46, .34, .04, -.1, -.28, .03)], skin())
    s.panel(c(1, 1), ACCENT, .07, -.03)
    s.canopy(-1.6, 1.25, .47, .12, .62, .6)


def wings(s):
    # Two more long hulls far out, held by bridges, with the gate standing on their sterns.
    for m in (1, -1):
        h = boom(s, [(2.72, -2.35, .07, .14, .09, -.40, -.46, -.53, .02), (2.72, -.9, .18, .29, .21, -.16, -.44, -.70, .05), (2.72, -.4, .20, .31, .23, -.12, -.43, -.73, .06),
                     (2.72, 1.5, .22, .32, .25, .0, -.40, -.78, .08), (2.72, 2.5, .22, .32, .25, .0, -.38, -.76, .08), (2.72, 2.85, .20, .30, .23, -.03, -.38, -.73, .08), (2.72, 4.0, .16, .25, .18, -.14, -.38, -.6, .06)], skin((1, 4)), m)
        s.panel(h(2, 0), DARK, .06)
        s.panel(h(3, 0), ACCENT, .07)
        s.panel([h(2, 1)[0 if m > 0 else 1]], DARK, .08)
    s.plate([(.75, -.34, -1.3, -.4, .08), (2.72, -.44, -1.0, -.3, .08)], ACCENT)
    s.plate([(.75, -.32, .5, 2.2, .12), (2.72, -.38, 1.0, 2.5, .11)], SHADE)
    # Low fin and gate leg in one: they stay with the gate, so they run right through the hull, which big engines push out.
    s.plate([(3.09, -.74, 1.9, 3.7, .05, UP), (2.86, -.3, 1.3, 3.5, .1, UP), (2.3, 1.55, 3.2, 4.3, .06, UP)], BODY, ACCENT)
    s.plate([(0, 1.53, 3.3, 4.15, .06), (2.32, 1.53, 3.3, 4.15, .06)], BODY, ACCENT)
