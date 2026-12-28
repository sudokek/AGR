"""Better looks for eight of the first 32: same racers, same colors, about the same size, same stats.
make_ships.py builds them with "better <names>" into assets/ships/better, next to the ones they would replace."""
import math
from make_ships import palette, BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT
from fleet import paint, UPRIGHT
from twelve import Rich, horn, leaf, sheet, stern, eye, tooth


def at(stations, z, k):
    """What number k of a hull's stations is at z."""
    for a, b in zip(stations, stations[1:]):
        if a[0] <= z <= b[0]:
            return a[k] + (b[k] - a[k]) * (z - a[0]) / (b[0] - a[0])
    return stations[0 if z < stations[0][0] else -1][k]


def rotor(s, x, y, z, r, tone, blades=7):
    """A fan lying flat in a deep ring."""
    s.lathe(x, y, z, [(-.2, r * .82), (-.24, r * .98), (-.1, r * 1.08), (.12, r * 1.08), (.2, r), (.17, r * .86), (-.2, r * .82)], [DARK, SHADE, ACCENT, BODY, METAL, DARK], axis="y", sides=14)
    s.lathe(x, y, z, [(-.12, r * .24), (.08, r * .24), (.16, r * .08)], [DARK, METAL], axis="y", sides=8)
    for m in (1, -1):
        for i in range(blades):
            a = math.tau * i / blades
            ring = []
            for q, w in ((r * .2, .1), (r * .86, .2)):
                ox, oz, sx, sz = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
                ring.append([(m * (x + ox * q + sx * d * w * r), y + e, z + oz * q + sz * d * w * r) for d, e in ((-1, .06), (1, -.04), (1, -.07), (-1, .03))])
            s.loft(ring, lambda i, j: tone, (tone, tone))


def stroke(s, points, wide, tone):
    """A painted line along (x, z) points."""
    for (a, b), (c, d) in zip(points, points[1:]):
        l = math.hypot(c - a, d - b)
        nx, nz = -(d - b) / l * wide, (c - a) / l * wide
        s.mark([(a + nx, b + nz), (c + nx, d + nz), (c - nx, d - nz), (a - nx, b - nz)], tone)


def hephaestus():
    """A smith's ship: an anvil for a ram, a furnace burning behind its ribs, and two chimneys."""
    s = Rich("hephaestus", palette("b04a22", "74301a", "26272d", glass="8fe6ff", glow="ff4a12", light="ffd9a8"))
    st = [(-2.7, .74, 1.12, .8, .3, -.4, -1.0, .1), (-2.2, .95, 1.5, 1.05, .62, -.4, -1.3, .14), (-.9, 1.0, 1.72, 1.2, .8, -.4, -1.5, .18), (1.5, 1.0, 1.72, 1.2, .8, -.4, -1.5, .18), (2.5, .85, 1.4, 1.0, .62, -.38, -1.3, .15), (2.95, .66, 1.08, .8, .42, -.34, -1.05, .1)]
    h = s.hull(st, paint(strip=ACCENT))
    # the furnace: fire behind a row of iron ribs, on both sides
    s.panel(h(2, 1), DARK, .1, -.05)
    s.panel(h(2, 1), GLOW, .12, -.1)
    n = (.9 / 1.24, .72 / 1.24)
    for i in range(6):
        z = -.72 + i * .4
        s.plate([(1.0, .82, z, z + .17, .07, n), (1.74, -.2, z, z + .17, .07, n)], METAL, DARK)
    # thick plates on the lower sides and the shoulders
    for i in (1, 2, 3):
        s.panel(h(i, 3), BODY, .1, .05)
    for i in (1, 3):
        s.panel(h(i, 1), BODY, .09, .05)
    # the anvil: horn, face, waist and foot
    s.lathe(0, .0, -3.35, [(-.66, .06), (-.42, .19), (0, .36)], [METAL, METAL], sides=8, squash=.6, mirror=False)
    s.box(0, .02, -2.95, 1.7, .42, .84, METAL, mirror=False)
    s.box(0, .25, -2.95, 1.5, .06, .7, LIGHT, mirror=False)
    s.box(0, -.42, -2.9, .9, .5, .7, DARK, mirror=False)
    s.box(0, -.84, -2.95, 1.9, .36, .9, METAL, .86, mirror=False)
    s.cab([(-2.05, .34, .62, .74, .62), (-1.35, .46, .7, 1.36, .74), (-.55, .46, .7, 1.4, .78), (-.1, .42, .66, 1.36, .78), (.55, .34, .56, .92, .78)], [GLASS, GLASS, BODY, BODY])
    # chimneys
    s.lathe(.58, .7, 1.05, [(0, .3), (.12, .24), (.52, .21), (.53, .28), (.72, .28), (.72, .19), (.6, .17)], [DARK, METAL, DARK, METAL, DARK, GLOW], axis="y", sides=8)
    s.box(0, .82, 1.05, .8, .16, .5, SHADE, mirror=False)
    # stub wings with skids at their ends
    s.plate([(1.5, -.4, -.7, 1.9, .2), (2.2, -.5, .0, 1.9, .16), (2.7, -.56, .5, 1.8, .13)], BODY, METAL)
    s.box(2.74, -.6, 1.1, .22, .5, 2.0, ACCENT, .7)
    s.plate([(1.1, -1.2, 1.0, 2.6, .12), (1.7, -1.75, 1.9, 2.9, .07)], BODY, METAL)
    s.engine(0, -.2, 1.9, 3.85, .74, SHADE, kind="barrel")
    s.engine(1.2, -.72, 1.6, 3.4, .4, DARK)
    s.emblem(0, 1.95, .26, 4, .5, ACCENT)
    return s


def zeus_01():
    """A king's ship: a long blade of a prow, steps up to the seat, and a pillar of fire on either side."""
    s = Rich("zeus_01", palette("1e3a77", "142a5a", "e8f0ff", glow="35e0ff"))
    st = [(-6.0, .08, .26, .1, -.46, -.58, -.74, .02), (-5.0, .36, .72, .46, -.28, -.56, -.9, .04), (-3.2, .5, .96, .62, -.06, -.5, -1.0, .06), (-2.9, .52, 1.0, .64, -.02, -.5, -1.0, .06), (-.6, .62, 1.12, .76, .2, -.44, -1.02, .08), (1.8, .72, 1.2, .86, .4, -.38, -1.0, .1), (3.6, .6, 1.0, .74, .34, -.34, -.86, .1), (4.3, .36, .7, .46, .16, -.34, -.66, .07)]
    h = s.hull(st, paint((2,)))
    stern(s, METAL)
    s.panel(h(1, 1), LIGHT, .2)
    s.panel(h(3, 1), LIGHT, .24)
    s.panel(h(1, 3), DARK, .16)
    s.panel(h(3, 3), DARK, .2)
    # the steps
    for i in range(6):
        z = -2.55 + i * .52
        s.box(0, at(st, z, 4) + .02 + i * .025, z + .05, .98 - i * .02, .1 + i * .05, .5, ACCENT if i % 2 else BODY, mirror=False)
        s.box(0, at(st, z, 4) + .03 + i * .025, z - .21, .99 - i * .02, .06 + i * .05, .04, DARK, mirror=False)
    s.cab([(.55, .28, .56, .56, .42), (1.25, .4, .66, 1.05, .46), (2.0, .4, .66, 1.1, .5), (2.4, .36, .62, 1.06, .5), (3.1, .24, .46, .62, .42)], [GLASS, GLASS, BODY, BODY])
    # the high back of the throne
    leaf(s, [(2.5, .1), (3.9, .0), (4.4, .68), (4.15, 1.04), (3.6, .73)], 0, .4, 0, .08, BODY, ACCENT, False)
    leaf(s, [(2.7, .1), (3.8, .0), (4.2, .5), (3.95, .85), (3.45, .55)], .42, .3, .3, .06, BODY, ACCENT)
    # the pillars, base and capital, that burn at their ends
    ribs = [(-.1, .1), (.0, .34), (.14, .4), (.3, .4), (.32, .3), (.5, .29), (.52, .35), (.62, .35), (.64, .29), (2.5, .33), (2.52, .4), (2.66, .4), (2.68, .34), (2.9, .36), (3.1, .46), (3.4, .46), (3.44, .36), (3.8, .44), (3.72, .3)]
    s.lathe(1.42, .12, 1.7, ribs, [DARK, ACCENT, ACCENT, ACCENT, DARK, DARK, ACCENT, DARK, BODY, DARK, ACCENT, DARK, SHADE, DARK, ACCENT, DARK, METAL, GLOW], sides=10)
    s.fire(1.42, .12, 5.42, .32, .32)
    for m in (.95, 2.9):
        s.box(1.1, .02, 1.7 + m, .5, .2, .34, DARK)
    # talons
    s.plate([(.95, -.45, .0, 3.4, .18), (2.1, -.6, 1.7, 3.8, .13), (3.05, -.95, 3.0, 4.4, .06)], BODY, ACCENT)
    for x, y, z in ((2.1, -.62, 3.6), (2.5, -.76, 3.85), (2.88, -.9, 4.1)):
        horn(s, [(x, y, z, .11), (x + .03, y - .06, z + .5, .09), (x + .02, y - .24, z + .95, .02)], [DARK, LIGHT], 5)
    return s


def zeus_02():
    """A thunder beast: two long rails with lightning jumping from one to the other."""
    s = Rich("zeus_02", palette("3b3f4a", "2a2d37", "ffe81f", glow="fff27a"))
    st = [(-6.5, .05, .14, .07, .06, -.1, -.28, .02), (-5.0, .24, .42, .28, .34, -.04, -.46, .05), (-2.0, .32, .54, .38, .54, .02, -.56, .08), (1.4, .38, .6, .44, .74, .08, -.62, .1), (2.6, .34, .54, .4, .72, .1, -.54, .1), (2.95, .26, .42, .3, .56, .1, -.36, .08)]
    for m in (1, -1):
        h = s.hull(st, paint(strip=DARK), x=m * 1.4)
        s.panel(h(1, 1), SHADE, .1)
        s.panel(h(2, 1), SHADE, .12)
    bolt = lambda z, k: [(z, .1 * k), (z + .9 * k, .3 * k), (z + .8 * k, .08 * k), (z + 1.7 * k, .24 * k), (z + .95 * k, -.26 * k), (z + 1.0 * k, -.04 * k)]
    leaf(s, bolt(-4.3, 1.0), 1.86, -.02, 0, .08, ACCENT, ACCENT, rim=0)
    leaf(s, bolt(-1.6, 1.3), 1.94, .02, 0, .08, ACCENT, ACCENT, rim=0)
    # the pod between them
    h = s.hull([(-2.5, .1, .24, .12, -.02, -.14, -.28, .02), (-1.5, .36, .7, .44, .22, -.12, -.46, .05), (1.4, .5, .92, .6, .4, -.06, -.56, .08), (2.7, .4, .9, .5, .34, -.06, -.46, .08)], paint(strip=DARK))
    stern(s, METAL)
    s.canopy(-1.75, .75, .5, .24, .62, .68, BODY)
    s.vents(0, .42, 1.0, .5, 1.1, 5, -.02)
    # coils on the inside of the rails, and what jumps between them
    for z, w in ((-4.7, .96), (-3.5, .92)):
        s.lathe(w, .02, z, [(-.2, .12), (-.16, .22), (-.06, .22), (-.05, .14), (.05, .14), (.06, .22), (.16, .22), (.2, .12)], [DARK, METAL, DARK, GLOW, DARK, METAL, DARK], sides=8)
        k = 1 if z < -4 else -1
        horn(s, [(-w + .1, .02, z, .05), (-.45, .16 * k, z - .16, .055), (-.3, -.1 * k, z + .06, .055), (.12, .14 * k, z - .1, .055), (.24, -.12 * k, z + .14, .055), (w - .1, .02, z, .05)], [GLOW], 4, False, (GLOW, GLOW))
    s.box(0, -.18, -2.75, 1.9, .14, .3, DARK, mirror=False)
    # haunches, ears and a tail in zigzags
    s.plate([(1.85, .0, -.3, 2.5, .2), (2.5, -.2, .9, 2.9, .13), (3.08, -.5, 2.2, 3.5, .06)], BODY, ACCENT)
    leaf(s, [(.8, 0), (2.7, 0), (3.5, .45), (3.05, .45), (4.0, .89), (2.0, .68), (2.4, .43), (1.35, .32)], 1.45, .62, .3, .06, ACCENT, ACCENT, rim=0)
    s.engine(1.4, .1, 2.3, 4.5, .6, DARK, kind="coil")
    return s


def iris():
    """The smallest of all, with four wings that carry a rainbow."""
    s = Rich("iris", palette("5a12a8", "3d0c78", "2ff0c8", glass="8fe9ff", glow="d04dff", light="ffd84a"))
    st = [(-3.4, .06, .18, .08, -.16, -.24, -.34, .02), (-2.5, .28, .52, .34, -.02, -.24, -.5, .04), (-.9, .42, .76, .52, .16, -.2, -.56, .06), (.7, .42, .74, .5, .2, -.18, -.52, .06), (1.5, .28, .5, .34, .12, -.18, -.4, .05)]
    h = s.hull(st, paint((0,), strip=ACCENT))
    stern(s, METAL)
    s.panel(h(2, 1), SHADE, .14)
    s.canopy(-2.15, .3, .5, .08, .6, .76, BODY)
    s.plate([(0, .2, .1, 1.5, .1, UPRIGHT), (0, .62, .9, 1.9, .04, UPRIGHT)], BODY, ACCENT, mirror=False)
    # each wing is one skin, with the bands of the rainbow across it
    def wing(root, tip, cuts, tones):
        spots = [[a + (b - a) * c for a, b in zip(r, t)] for c in cuts for r, t in zip(root, tip)]
        sheet(s, [tuple(p) for p in spots], [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(len(cuts) - 1)], .035, tones)
    cuts, bands = (0, .36, .47, .58, .69, .8, 1), (BODY, LIGHT, ACCENT, GLASS, GLOW, BODY)
    wing([(.55, -.16, -1.3), (.55, -.16, .35)], [(2.95, .2, -1.55), (2.75, .2, -.75)], cuts, bands)
    wing([(.55, -.22, .45), (.55, -.22, 1.45)], [(2.35, -.42, 1.25), (2.05, -.42, 2.05)], cuts, bands)
    horn(s, [(.6, -.16, -1.25, .11, .08), (1.8, .04, -1.42, .08, .06), (2.98, .21, -1.56, .03, .03)], [BODY], 5)
    horn(s, [(.6, -.22, .48, .09, .07), (1.5, -.32, .88, .06, .05), (2.37, -.42, 1.26, .025, .025)], [BODY], 5)
    s.engine(.62, .02, .35, 2.1, .36, SHADE)
    return s


def ascelpius():
    """A rescue ship: two padded arms to carry a wreck home, a fan on each side, and a light bar."""
    s = Rich("ascelpius", palette("8fe3c0", "5fae90", "c8203f", glass="7fd4ff", glow="7dffc0"))
    st = [(-1.7, .66, 1.2, .84, .1, -.22, -.56, .07), (-1.1, .95, 1.62, 1.15, .28, -.2, -.68, .09), (1.6, 1.0, 1.66, 1.2, .38, -.18, -.7, .1), (2.5, .8, 1.3, .95, .28, -.18, -.6, .09), (2.75, .66, 1.1, .8, .2, -.18, -.5, .08)]
    h = s.hull(st, paint(strip=ACCENT))
    s.panel(h(1, 3), DARK, .2)
    # the arms: a joint, a beam and a soft red pad, with a hook on its inner side
    for m in (1, -1):
        a = s.hull([(-3.05, .2, .3, .22, .02, -.18, -.38, .05), (-2.3, .24, .38, .28, .1, -.18, -.46, .06), (-1.3, .26, .42, .3, .16, -.18, -.5, .06), (-.6, .2, .34, .24, .16, -.18, -.46, .06)], paint(strip=SHADE), x=m * 1.42)
        s.panel(a(1, 1), LIGHT, .07, -.03)
    s.box(1.42, -.18, -3.18, .74, .56, .32, ACCENT, .84)
    s.box(1.42, -.18, -2.98, .8, .62, .1, DARK)
    s.box(1.0, -.18, -3.06, .3, .36, .24, ACCENT)
    s.lathe(1.42, .1, -1.55, [(0, .24), (.12, .24), (.16, .12)], [METAL, DARK], axis="y", sides=8)
    # the winch between them
    s.box(0, -.12, -1.8, .7, .3, .4, DARK, mirror=False)
    horn(s, [(0, -.14, -1.95, .05), (0, -.16, -2.3, .05), (0, -.32, -2.44, .05), (0, -.4, -2.3, .04)], [METAL], 5, False, (METAL, METAL))
    s.cab([(-1.45, .34, .6, .36, .22), (-.75, .46, .7, .98, .3), (.05, .46, .7, 1.04, .34), (.45, .42, .66, 1.0, .36), (1.1, .34, .56, .6, .36)], [GLASS, GLASS, BODY, BODY])
    s.box(0, 1.0, .06, .84, .1, .2, DARK, mirror=False)
    s.box(.25, 1.11, .06, .3, .2, .18, ACCENT)
    s.box(0, 1.11, .06, .18, .2, .18, LIGHT, mirror=False)
    # the fans that push it sideways
    rotor(s, 2.14, -.14, .55, .78, METAL)
    s.box(1.5, -.14, .1, .5, .2, .3, SHADE)
    s.box(1.5, -.14, 1.0, .5, .2, .3, SHADE)
    s.plate([(1.3, -.1, 1.7, 2.7, .12), (2.0, -.05, 2.4, 3.2, .08), (2.3, .35, 2.9, 3.5, .04)], BODY, ACCENT)
    s.engine(.62, .06, 1.7, 3.5, .5, SHADE)
    stroke(s, [(-.8, 1.62), (-.34, 1.62), (-.2, 1.38), (.0, 1.92), (.16, 1.48), (.26, 1.62), (.8, 1.62)], .032, ACCENT)
    return s


def apollo_02():
    """A golden show car. From behind, the fins stand like the rays of a rising sun."""
    s = Rich("apollo_02", palette("ffd21f", "c79a08", "1d1e24", glow="ff7a1f", light="fff6d0"))
    st = [(-7.9, .3, .62, .36, -.56, -.62, -.72, .01), (-6.4, .56, 1.16, .74, -.32, -.54, -.82, .03), (-4.0, .66, 1.42, .96, -.04, -.46, -.88, .05), (-1.7, .72, 1.5, 1.04, .18, -.4, -.88, .07), (-.2, .8, 1.86, 1.24, .32, -.34, -.88, .12), (1.3, .8, 1.9, 1.26, .36, -.32, -.84, .13), (2.2, .6, 1.5, 1.0, .22, -.32, -.7, .1)]
    h = s.hull(st, paint(strip=DARK))
    s.tail(DARK, plain=True)
    # two black lines from the nose to the cockpit, lamps under a black brow, and scoops ahead of the haunches
    stroke(s, [(.2, -7.0), (.3, -3.6)], .05, ACCENT)
    stroke(s, [(-.2, -7.0), (-.3, -3.6)], .05, ACCENT)
    s.box(.78, -.4, -6.5, .5, .09, .5, DARK, .5)
    s.box(.78, -.43, -6.78, .36, .07, .12, LIGHT)
    s.panel(h(2, 1), DARK, .22, -.1)
    s.panel(h(3, 1), DARK, .1, -.16)
    s.canopy(-3.3, .2, .56, .12, .62, .66, ACCENT)
    s.panel(h(1, 1), BODY, .1, 0)
    s.panel(h(4, 1), BODY, .1, 0)
    s.vents(0, .4, .35, .8, 1.3, 6, .0)
    # the rays
    for deg, long, w in ((0, 1.02, .1), (52, 1.4, .09)):
        a = math.radians(deg)
        ox, oy, n = math.sin(a), math.cos(a), (math.cos(a), -math.sin(a))
        ray = [(.0 + ox * r, -.04 + oy * r, f, b, t, n) for r, f, b, t in ((.3, .9, 2.5, w), (.3 + long * .55, 1.7, 2.9, w * .8), (.3 + long, 2.7, 3.2, .03))]
        s.plate(ray, BODY, ACCENT, mirror=deg > 0)
    s.plate([(1.5, -.5, -2.6, 1.9, .14), (2.4, -.56, -.6, 2.2, .1), (3.04, -.5, .9, 2.5, .05)], BODY, ACCENT)
    s.plate([(2.98, -.62, .7, 2.6, .05, UPRIGHT), (3.02, -.1, 1.5, 2.8, .03, UPRIGHT)], ACCENT, ACCENT)
    s.plate([(.5, -.62, -7.4, -6.3, .06), (1.75, -.66, -6.5, -5.9, .03)], ACCENT, BODY)
    s.engine(.62, -.3, 1.2, 3.0, .46, DARK)
    s.engine(1.36, -.36, 1.3, 2.8, .34, DARK)
    return s


def triton():
    """A shark with its mouth open, eyes, and gills that let the hot air out."""
    s = Rich("triton_01", palette("4aa3a8", "e8f4f2", "15505a", glass="10262e", glow="8ffcff"))
    st = [(-6.9, .2, .42, .24, -.02, -.16, -.3, .02), (-5.8, .46, .86, .54, .2, -.16, -.46, .03), (-4.4, .62, 1.12, .74, .38, -.18, -.62, .04), (-2.9, .72, 1.28, .84, .5, -.2, -.96, .04), (-.4, .76, 1.34, .88, .58, -.2, -1.04, .04), (2.0, .48, .88, .56, .42, -.16, -.76, .03), (3.6, .2, .36, .24, .2, -.1, -.4, .03)]
    h = s.hull(st, lambda i, j: DARK if j == 4 and i < 3 else BODY if j < 2 else SHADE)
    s.hull([(-6.0, .18, .34, .2, -.9, -.97, -1.05, .02), (-5.0, .42, .66, .44, -.84, -.97, -1.12, .03), (-3.6, .56, .9, .6, -.7, -.92, -1.11, .04), (-2.5, .5, .8, .6, -.6, -.8, -1.0, .03)], lambda i, j: DARK if j == 0 else SHADE)
    for i in range(8):
        z = -6.6 + i * .34
        tooth(s, at(st, z, 3) - .05, at(st, z, 6) + .05, z, -.3, .1)
    for i in range(5):
        tooth(s, .3 + i * .055, -.86 + i * .03, -5.6 + i * .36, .24, .085)
    eye(s, .8, .1, -5.35, (1, .42, -.3), .13)
    s.canopy(-4.2, -1.5, .54, .42, .54, .7, BODY)
    # gills: five flaps, each open and dark behind
    for i in range(5):
        z = -1.75 + i * .42
        for m in (1, -1):
            rings = []
            for x, y, back in ((1.0, .24, 0), (1.34, -.18, -.08), (1.14, -.62, -.02)):
                k = at(st, z, 2) / 1.34
                rings.append([(m * (x * k + a), y, z + back + b) for a, b in ((-.05, 0), (.13, .3), (-.08, .34))])
            s.loft(rings, lambda i, j: DARK if j == 1 else ACCENT, (DARK, DARK))
    s.box(.47, -.03, -6.35, .12, .08, .22, DARK)
    s.panel(h(1, 1), BODY, .1, 0)
    s.panel(h(2, 1), BODY, .1, 0)
    # fins that curve back like a shark's
    leaf(s, [(-1.3, 0), (1.5, 0), (1.45, .26), (1.75, .62), (2.25, 1.0), (1.35, .87), (.4, .55)], 0, .5, 0, .08, BODY, ACCENT, False)
    s.plate([(1.1, -.4, -2.1, .4, .18), (2.0, -.62, -1.3, .8, .13), (2.7, -.84, -.1, 1.15, .08), (3.1, -.98, .9, 1.6, .03)], BODY, ACCENT)
    leaf(s, [(2.4, 0), (3.5, 0), (4.05, .5), (4.75, 1.25), (3.95, 1.03), (3.1, .55)], 0, .12, 0, .06, BODY, ACCENT, False)
    leaf(s, [(2.5, 0), (3.5, 0), (3.9, -.4), (4.35, -.95), (3.7, -.8), (3.05, -.4)], 0, -.12, 0, .05, BODY, ACCENT, False)
    s.engine(1.06, -.14, .9, 3.55, .42, ACCENT)
    s.number("11", .4, .1, .36)
    s.number("11", -.4, .1, .36)
    return s


def athena():
    """A round shield of riveted plates, with a helmet's crest along its back."""
    s = Rich("athena_01", palette("f0c24a", "a97b1f", "3a4fd0", glass="8fe0ff", glow="9fb4ff"))
    st = [(-5.8, .26, .56, .3, -.36, -.5, -.66, .03), (-5.0, .7, 1.5, .8, -.14, -.46, -.86, .06), (-4.9, .66, 1.42, .76, -.2, -.46, -.82, .05), (-3.5, 1.05, 2.36, 1.3, .08, -.42, -.96, .08), (-1.6, 1.25, 2.9, 1.6, .34, -.38, -1.02, .1), (.5, 1.15, 2.7, 1.5, .42, -.36, -1.0, .11), (1.5, .8, 1.9, 1.1, .32, -.36, -.86, .1), (2.5, .36, .8, .5, .14, -.36, -.68, .08)]
    h = s.hull(st, lambda i, j: DARK if i == 1 else ACCENT if i == 0 and j < 3 or j == 2 else SHADE if j > 2 else BODY)
    s.tail(DARK)
    s.panel(h(2, 1), SHADE, .16)
    s.panel(h(3, 1), SHADE, .26)
    s.panel(h(4, 1), SHADE, .26)
    s.panel(h(5, 1), SHADE, .2)
    # the rim of the shield, thick and bright, in three pieces a side
    for m in (1, -1):
        rim = [(m * (at(st, z, 2) + .02), -.42 + q, z) for q, z in ((0, -4.7), (.0, -3.5), (.02, -1.6), (.03, .5), (.02, 1.5))]
        horn(s, [(*p, w, .15) for p, w in zip(rim, (.06, .13, .15, .14, .07))], [ACCENT], 6, False)
    s.canopy(-3.2, .1, .58, .16, .62, .7, ACCENT)
    # the crest: a comb of plumes
    leaf(s, [(-.5, 0), (2.4, 0), (2.7, .26), (3.6, .46), (2.9, .6), (3.5, .86), (2.6, .86), (2.9, 1.12), (1.9, 1.02), (.9, .83), (.0, .46)], 0, .32, 0, .09, ACCENT, LIGHT, False)
    s.plate([(1.4, -.36, .9, 2.3, .14), (2.4, -.2, 1.8, 3.1, .08), (2.95, .15, 2.6, 3.6, .04)], ACCENT, LIGHT)
    s.engine(1.12, .22, 1.5, 3.9, .66, SHADE, kind="ring")
    s.lathe(1.12, .22, 2.9, [(0, .54), (.05, .54)], [GLOW], sides=14)
    s.box(.8, -.1, 2.2, .7, .36, .7, SHADE)
    s.number("1", .82, 1.0, .6, DARK)
    s.number("1", -.82, 1.0, .6, DARK)
    return s


SHIPS = {f.__name__: f for f in (hephaestus, zeus_01, zeus_02, iris, ascelpius, apollo_02, triton, athena)}
