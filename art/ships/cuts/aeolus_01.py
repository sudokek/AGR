"""Aeolus: a slim body with ducted fans. Four big ones as wings, small ones let into its nose, flanks and canopy."""
from kit import *

INFO = {
    "nose": {"name": "Bow fan", "good": ["handling"], "bad": ["armor"]},
    "body": {"name": "Flank fans", "seat": [0, .2, -1.6], "side": .23, "back": 0.0, "good": ["strafe"], "bad": ["armor"]},
    "cockpit": {"name": "Fan canopy", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Lift fans", "tip": [3.09, -.42, 1.4], "root": .4, "good": ["strafe", "handling"], "bad": ["speed"]},
}


def fan(s, at, axis, r, deep, sides=12, blades=6, mirror=True, start=.5):
    """A ducted fan: white shell, accent band, white lip, dark inside, metal blades and hub.
    It opens along axis (x, y, z); deep is half its height. Gives back the corners of the right one's widest ring."""
    d = math.sqrt(sum(a * a for a in axis))
    u = [a / d for a in axis]
    # e lies across the ship, f is square to both
    e = [u[1], -u[0], 0.0]
    d = math.hypot(*e)
    e = [a / d for a in e]
    f = [e[1] * u[2] - e[2] * u[1], e[2] * u[0] - e[0] * u[2], e[0] * u[1] - e[1] * u[0]]
    if f[2] < 0:
        f = [-a for a in f]
    for m in ((1, -1) if mirror else (1,)):
        def p(ang, rad, h):
            c, q = rad * math.cos(ang), rad * math.sin(ang)
            x, y, z = (at[i] + e[i] * c + f[i] * q + u[i] * h for i in range(3))
            return (m * x, y, z)
        ring = lambda rad, h: [p(math.tau * (k + start) / sides, rad, h) for k in range(sides)]
        steps = [(r * .93, -deep), (r, 0), (r * .94, deep), (r * .8, deep), (r * .75, deep * .05)]
        tones = [BODY, ACCENT, BODY, DARK]
        s.loft([ring(*q) for q in steps], lambda i, j: tones[i], (SHADE, DARK))
        for k in range(blades):
            a = math.tau * k / blades
            v = [s.vert(p(a + g, rad, deep * h)) for g, rad, h in ((-.5, r * .16, .6), (-.3, r * .76, .62), (.3, r * .76, .14), (.6, r * .16, .1))]
            for i, j, n in ((0, 1, 2), (0, 2, 3), (0, 1, 3), (1, 2, 3)):
                s.face([v[i], v[j], v[n]], METAL)
        foot, top = [s.vert(p(math.tau * k / 5, r * .24, deep * .06)) for k in range(5)], s.vert(p(0, 0, deep * 1.05))
        s.face(foot, METAL)
        for k in range(5):
            s.face([foot[k], foot[(k + 1) % 5], top], METAL)


def nose(s):
    s.hull([(-6.0, .2, .4, .26, -.3, -.42, -.56, .03), (-4.5, .54, .88, .6, .0, -.38, -.77, .07), SEAM], skin((0,)))
    fan(s, (0, .06, -3.82), (0, 1, -.07), .46, .1, mirror=False)


def body(s):
    s.hull([SEAM, (-1.0, .72, 1.1, .78, .34, -.34, -.92, .11), (1.8, .7, 1.08, .76, .4, -.32, -.92, .12), (3.2, .5, .8, .54, .2, -.32, -.76, .1)], skin())
    s.tail()
    s.box(1.0, -.4, -.1, .56, .4, 4.2, SHADE, .8)
    for z in (-.4, .95):
        fan(s, (.96, .094, z), (.83, .56, 0), .33, .1, sides=10)


def cockpit(s):
    def ring(z, a, b, k=1.0):
        half = [(.45 * a, b), (.85 * a, .62 * b), (a, 0.0), (.7 * a, -.25)]
        pts = [(0.0, b * 1.03)] + half + [(0.0, -.25)] + [(-x, y) for x, y in reversed(half)]
        return [(x * k, y * k if y > 0 else y, z) for x, y in pts]
    line = [(-1.9, .12, .03), (-1.68, .23, .17), (-1.0, .47, .5), (-.4, .57, .68), (.2, .59, .73), (.5, .56, .71), (.74, .51, .65), (1.25, .35, .38), (1.8, .1, .08)]
    s.loft([ring(*q) for q in line], lambda i, j: DARK if min(j, 9 - j) >= 3 or i in (0, 5) else GLASS if i < 5 else BODY)
    s.loft([ring(.58, .555, .69, 1.05), ring(.7, .53, .66, 1.05)], lambda i, j: ACCENT, (ACCENT, ACCENT))
    fan(s, (0, .5, 1.02), (0, .8, .6), .31, .09, sides=10, blades=6, mirror=False)


FRONT, REAR = (2.09, -.42, -1.32), (2.12, -.42, 1.4)


def wings(s):
    fan(s, FRONT, (0, 1, 0), 1.05, .3, blades=6)
    fan(s, REAR, (0, 1, 0), .97, .3, sides=10, blades=6)
    # The arm shares a corner with each fan, so that all three are one piece and move as one.
    a, b = math.tau * 3.5 / 12, math.tau * 7.5 / 10
    for m in (1, -1):
        root = [(m * .75, -.42, -.66), (m * .75, -.42, 1.8), (m * .75, -.54, 1.8), (m * .75, -.54, -.66)]
        end = [(m * (FRONT[0] + 1.05 * math.cos(a)), -.42, FRONT[2] + 1.05 * math.sin(a)), (m * (REAR[0] + .97 * math.cos(b)), -.42, REAR[2] + .97 * math.sin(b)), (m * 2.0, -.58, .7), (m * 1.7, -.58, -.6)]
        s.loft([root, end], lambda i, j: SHADE if j in (0, 2) else DARK, (SHADE, SHADE))
        rings = []
        for x, y, z0, z1, t in ((.4, .12, .9, 3.0, .06), (.98, 1.4, 2.45, 3.95, .03)):
            c = (z1 - z0) * .2
            rings.append([(m * (x + q), y, z) for q, z in ((0, z0), (t, z0 + c), (t, z1 - c), (0, z1), (-t, z1 - c), (-t, z0 + c))])
        s.loft(rings, lambda i, j: BODY if j in (1, 4) else ACCENT, (BODY, ACCENT))
