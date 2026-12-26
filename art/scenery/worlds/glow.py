"""Glowing forest at night: a kit of models that stand beside the tracks and light
themselves. Giant mushrooms in several shapes, trees hung with lantern fruit, pods, ferns
and arches of vine. Run it as kit.py says:
  blender -b --factory-startup -P art/scenery/worlds/glow.py -- <folder for the .glb> [<folder for pictures>]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Near-black wood, deep indigo caps and leaves, and three glows: cyan, magenta and lime.
NIGHT, BARK, BARK2 = "0d0a1c", "171230", "261d4d"
STEM, STEM2 = "2f2562", "463a9a"
INDIGO, INDIGO2, DUSK = "22186a", "3526a0", "5b49d0"
LEAF, LEAF2, LEAF3 = "08222e", "0c3344", "125468"
CROWN, CROWN2 = "121a48", "1d2c72"
CYAN, CYAN2, CYAN3 = "2ff0ff", "17a4cf", "c8fbff"
MAGENTA, MAGENTA2 = "ff36d2", "ff8cea"
LIME, LIME2, LIME3 = "b4ff38", "e2ff96", "7cc81e"
# Under the shelves: much darker than their rims, as there are hundreds of them.
UNDER, UNDER2 = "2a6b3c", "1d5038"


def skin(m, rings, paint, bottom=(NIGHT, PLAIN), top=(NIGHT, PLAIN)):
    """Rings from one end to the other, skinned together like Model.shape. paint(band, side)
    gives the colour and the kind of each face, so that a cap can have stripes. bottom and
    top are the colour and kind of the two ends."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, faces = len(rows[0]), []
    for i in range(len(rows) - 1):
        for j in range(n):
            k = (j + 1) % n
            faces.append((m.bm.faces.new((rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j])),) + tuple(paint(i, j)))
    faces += [(m.bm.faces.new(rows[0]),) + tuple(bottom), (m.bm.faces.new(rows[-1]),) + tuple(top)]
    m.finish_faces(faces)


def spin(base, axis, profile, n, turn=0.0, shape=None, gap=.5):
    """Rings around any axis, for skin. profile: (radius, how far along the axis).
    shape(ring, point, angle) may bend a ring: it gives (times the radius, added distance).
    gap under .5 makes every other side narrow, for seams."""
    base, axis = Vector(base), Vector(axis).normalized()
    side = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < .9 else Vector((1, 0, 0))).normalized()
    other = axis.cross(side)
    rings = []
    for i, (r, d) in enumerate(profile):
        ring = []
        for j in range(n):
            a = turn + math.tau * (j - j % 2 + (j % 2) * gap * 2) / n
            k, more = shape(i, j, a) if shape else (1, 0)
            ring.append(base + axis * (d + more) + (side * math.cos(a) + other * math.sin(a)) * max(r, .01) * k)
        rings.append(ring)
    return rings


def hose(m, points, radii, paint, n=6):
    """One unbroken tube through the points, so that a bend has no gap. paint: (colour, kind),
    or what skin takes."""
    points = [Vector(p) for p in points]
    rings, side = [], None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0)))
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * radii[i] for j in range(n) for a in [math.tau * (j + .5) / n]])
    flat = paint if callable(paint) else (lambda i, j: paint)
    skin(m, rings, flat, flat(0, 0), flat(len(points) - 2, 0))


def bend(a, b, c, d, steps):
    """Points on a curve from a to d that leans towards b and then c."""
    a, b, c, d = Vector(a), Vector(b), Vector(c), Vector(d)
    return [a * (1 - t) ** 3 + b * 3 * t * (1 - t) ** 2 + c * 3 * t * t * (1 - t) + d * t ** 3 for t in [i / steps for i in range(steps + 1)]]


def lump(m, p, q, r, r2, paint, n=6):
    """A stub from p to q that is one colour and kind all over, its ends too."""
    p, q = Vector(p), Vector(q)
    skin(m, spin(p, q - p, [(r, 0), (r2, (q - p).length)], n), lambda i, j: paint, paint, paint)


def toadstool(m, x, z, h, r, lean, n=10):
    """A broad mushroom: glowing gills and rim under a dome that glows softly."""
    top = Vector((x + lean[0], h * .8, z + lean[1]))
    hose(m, [(x, -14, z), (x + lean[0] * .2, h * .35, z + lean[1] * .2), top], [r * .2, r * .12, r * .14], (STEM, PLAIN), 6)
    rings = spin(top, UP, [(r * .1, -h * .02), (r * .93, -h * .09), (r, -h * .03), (r * .9, h * .07), (r * .6, h * .16), (r * .22, h * .2)], n)
    skin(m, rings, lambda i, j: ((CYAN if j % 2 else CYAN2, GLOW), (CYAN3, GLOW), (DUSK, SOFT), (INDIGO2, SOFT), (INDIGO, PLAIN))[i], top=(INDIGO, PLAIN))


def elder_cap(m):
    """The landmark: one enormous mushroom with a skirt, glowing spots and hanging threads,
    and two young ones at its foot."""
    def mid(y): return 11 * math.sin(y / 90), 8 * (1 - math.cos(y / 80))
    stem = ((42, -14), (31, 6), (22, 36), (17.5, 84), (15.5, 140), (16.5, 190), (23, 212))
    m.shape([m.ring(*mid(y), y, r, 12, rough=.05) for r, y in stem], [BARK, BARK, BARK2, STEM, STEM, STEM2])
    for i in range(6):
        a, k = math.tau * i / 6 + .4, m.rng.uniform(.85, 1.2)
        c, s = math.cos(a), math.sin(a)
        hose(m, [(c * 12, 46, s * 12), (c * 30 * k, 22, s * 30 * k), (c * 52 * k, 4, s * 52 * k), (c * 74 * k, -12, s * 74 * k)], [7, 7.5, 5.5, 2.5], (BARK, PLAIN), 5)
    # The skirt half way up, with a ragged hem.
    x, z = mid(150)
    rings = spin((x, 0, z), UP, [(11, 147), (43, 133), (30, 146), (11, 162)], 14, shape=lambda i, j, a: (1.13, -5) if i == 1 and j % 2 else (1, 0))
    skin(m, rings, lambda i, j: ((MAGENTA, GLOW), (MAGENTA2, GLOW), (INDIGO2, PLAIN))[i], (MAGENTA, GLOW), (INDIGO2, PLAIN))
    # The cap: gills, a rim that waves, and the dome.
    n = 20
    cx, cz = mid(212)
    cap = ((16, 204), (80, 198), (126, 186), (134, 193), (127, 212), (106, 234), (74, 252), (38, 263), (8, 267))

    def wave(i, j, a):
        k = (0, .4, 1, 1, .4)[i] if i < 5 else 0
        return 1 + .05 * k * math.sin(a * 3 + 1), 6 * k * math.sin(a * 2 + .5)

    def paint(i, j):
        if i < 2:
            return (CYAN if j % 2 else CYAN2), GLOW
        return ((CYAN3, GLOW), (DUSK, SOFT), (INDIGO2, SOFT), (INDIGO2, PLAIN), (INDIGO, PLAIN), (INDIGO, PLAIN))[i - 2]
    rings = spin((cx, 0, cz), UP, cap, n, shape=wave)
    skin(m, rings, paint, top=(INDIGO, PLAIN))
    for i, j, r in ((3, 0, 9), (3, 3, 7), (3, 6, 9.5), (3, 9, 7), (3, 12, 9), (3, 15, 8), (3, 18, 7), (4, 1, 10), (4, 5, 8), (4, 8, 10), (4, 11, 7), (4, 14, 10), (4, 17, 8),
                    (5, 2, 9), (5, 6, 7), (5, 10, 9), (5, 13, 7), (5, 16, 9), (6, 0, 5.5), (6, 7, 5.5), (6, 13, 5.5)):
        a, b, c, d = rings[i][j], rings[i][(j + 1) % n], rings[i + 1][(j + 1) % n], rings[i + 1][j]
        at = (a + b + c + d) / 4
        out = (c - a).cross(d - b).normalized()
        if out.dot(at - Vector((cx, at.y, cz))) < 0:
            out = -out
        lump(m, at - out * 3, at + out * 2.5, r, r * .55, (MAGENTA, GLOW))
    for j in range(0, n, 2):
        p = rings[2][j].lerp(Vector((cx, rings[2][j].y, cz)), .05) + Vector((0, 2, 0))
        long = m.rng.uniform(34, 78)
        end = p - Vector((0, long, 0))
        hose(m, [p, p + Vector((m.rng.uniform(-3, 3), -long * .5, m.rng.uniform(-3, 3))), end], [2.6, 2.0, 1.3], (CYAN, GLOW), 4)
        skin(m, spin(end - Vector((0, 11, 0)), UP, [(.4, 0), (4.6, 4.5), (3.4, 9), (1, 12.5)], 5), lambda i, j: (MAGENTA, GLOW), (MAGENTA, GLOW), (MAGENTA, GLOW))
    toadstool(m, 88, 34, 84, 40, (8, -5))
    toadstool(m, -66, 62, 52, 27, (-6, 4))


def bonnet_cap(m):
    """Three tall bonnets: thin bent stems under striped bells that nod."""
    for x, z, h, r, lean in ((0, 0, 106, 17, (10, 5)), (27, 10, 72, 13.5, (-8, 7)), (-21, 15, 45, 10.5, (-7, -6))):
        tall = r * 1.75
        axis = Vector((lean[0] * .035, 1, lean[1] * .035)).normalized()
        rim = Vector((x + lean[0], h - tall, z + lean[1]))
        way = bend((x, -10, z), (x - lean[0] * .9, h * .3, z - lean[1] * .9), (x + lean[0] * .5, h * .62, z + lean[1] * .5), rim + axis * tall * .45, 5)
        hose(m, way, [r * (.23 - .13 * (i / 5) ** .5) for i in range(6)], (STEM2, PLAIN), 6)
        rings = spin(rim, axis, [(r * .1, tall * .34), (r * .9, -tall * .03), (r, tall * .04), (r * .84, tall * .3), (r * .64, tall * .58), (r * .4, tall * .8), (r * .15, tall * .95), (r * .03, tall)], 12)

        def paint(i, j):
            if i < 2:
                return (CYAN, GLOW) if i == 0 else (CYAN3, GLOW)
            if i < 5:
                return (CYAN, SOFT) if j % 2 else (INDIGO2, PLAIN)
            return DUSK, PLAIN
        skin(m, rings, paint, top=(DUSK, PLAIN))


def shelf(m, x, y, z, facing, r, n=8):
    """A shelf fungus: more than half a plate standing out of a trunk at (x, z), dark on
    top, glowing at the rim and softly below. Each one tips a little."""
    thick, tip = r * .2, m.rng.uniform(-.1, .08)
    edge = [m.rng.uniform(.88, 1.1) for _ in range(n)]

    def loop(k, dy):
        return [Vector((x + math.cos(a) * far, y + dy + tip * far * math.cos(a - facing), z + math.sin(a) * far)) for j in range(n) for a in [facing + math.radians(-108 + 216 * j / (n - 1))] for far in [r * k * edge[j]]]
    rings = [loop(.42, -thick * 1.15), loop(1, -thick * .2), loop(.97, thick * .15), loop(.6, thick * .6), loop(.28, thick * .85)]
    skin(m, rings, lambda i, j: ((UNDER if j % 2 else UNDER2, SOFT), (LIME, GLOW), (INDIGO2, PLAIN), (INDIGO, PLAIN))[i], (UNDER, SOFT), (INDIGO, PLAIN))


def shelf_tree(m):
    """A dead giant of a trunk that carries a whole tree of shelf fungus."""
    def mid(y): return 5 * math.sin(y / 38), 4 * math.sin(y / 30)
    rings = [m.ring(*mid(y), y, r, 9, rough=.08) for r, y in ((25, -12), (16, 6), (12.5, 36), (11, 70), (9.5, 100), (7.5, 124))]
    for p in rings[-1]:
        p.y += m.rng.uniform(-7, 12)
    m.shape(rings, [BARK, BARK, BARK2, BARK, BARK2], cap_color=NIGHT)
    hose(m, [(mid(86)[0], 86, mid(86)[1]), (15, 97, -9), (25, 112, -13)], [4.5, 3.2, 1.6], (BARK, PLAIN), 5)
    hose(m, [(mid(58)[0], 58, mid(58)[1]), (-17, 68, 10), (-24, 82, 13)], [4.5, 3, 1.5], (BARK, PLAIN), 5)
    for i, (y, r) in enumerate(((13, 35), (27, 29), (39, 32), (51, 26), (62, 27), (73, 22), (83, 23), (93, 18), (102, 17), (110, 13), (117, 10))):
        x, z = mid(y)
        shelf(m, x, y, z, i * 2.4 + .5, r)


def lantern(m, x, y, z, long, k=1.0):
    """A glowing fruit on a thread that hangs from (x, y, z)."""
    m.tube((x, y, z), (x, y - long, z), .55, BARK2, 3)
    skin(m, spin((x, y - long - 11.5 * k, z), UP, [(.3, 0), (4.4 * k, 5 * k), (4.4 * k, 8.5 * k), (1.2 * k, 12 * k)], 5, turn=x),
         lambda i, j: ((MAGENTA2, GLOW), (MAGENTA, GLOW), (BARK2, PLAIN))[i], (MAGENTA2, GLOW), (BARK2, PLAIN))


def lantern_tree(m):
    """A crooked black tree with flat crowns, hung with glowing fruit."""
    hose(m, [(0, -10, 0), (4, 14, 2), (-3, 34, -3), (3, 54, 2), (0, 74, 0), (-1, 88, 0)], [10, 5.8, 4.8, 3.8, 2.6, 1.6], (BARK, PLAIN), 7)
    m.rock(-1, 91, 0, 15, 6, 15, CROWN, CROWN2, 2, .2)
    for k in range(2):
        lantern(m, -1 + 8 * math.cos(k * 3 + 1), 88, 8 * math.sin(k * 3 + 1), m.rng.uniform(6, 14))
    for i, (a, y0, far, y1) in enumerate(((.3, 40, 31, 62), (1.7, 32, 35, 52), (2.9, 50, 28, 72), (4.2, 38, 33, 58), (5.4, 56, 25, 78))):
        c, s = math.cos(a), math.sin(a)
        hose(m, [(0, y0, 0), (c * far * .5, (y0 + y1) / 2 + 5, s * far * .5), (c * far, y1, s * far)], [3.4, 2.4, 1.5], (BARK, PLAIN), 5)
        m.rock(c * far, y1 + 3, s * far, 16, 5.5, 16, CROWN, CROWN2, 2, .2)
        for k in range(3):
            b = a + 2.1 * k + i
            lantern(m, c * far + math.cos(b) * 9.5, y1 + 1, s * far + math.sin(b) * 9.5, m.rng.uniform(6, 17), m.rng.uniform(.8, 1.15))


def vine_arch(m):
    """A vine as thick as a tree that leaps over the ground in two arches. A glowing vine
    winds around it, and a curtain of glowing threads hangs from it, each ending in a bell."""
    def arch(a, b, top, girth, turns, threads):
        a, b = Vector(a), Vector(b)
        line = (b - a).normalized()
        across = Vector((-line.z, 0, line.x))

        def at(t):
            return a.lerp(b, (1 - math.cos(math.pi * t)) / 2) + UP * (-12 + (top + 12) * math.sin(math.pi * t) ** .8) + across * 5 * math.sin(math.pi * t * 3)

        def out(t):
            return line * -math.cos(math.pi * t) + UP * math.sin(math.pi * t)

        def thick(t):
            return girth * (1 + .7 * abs(1 - 2 * t) ** 1.5)

        def twin(t):
            turn = t * math.tau * turns + top
            return at(t) + (out(t) * math.cos(turn) + across * math.sin(turn)) * (thick(t) + 2.2)
        steps = 12 if top > 60 else 10
        hose(m, [at(i / steps) for i in range(steps + 1)], [thick(i / steps) for i in range(steps + 1)], (BARK, PLAIN), 6)
        steps = turns * 6
        hose(m, [twin(i / steps) for i in range(steps + 1)], [girth * (.5 + .2 * abs(1 - 2 * i / steps)) for i in range(steps + 1)], (CYAN, GLOW), 5)
        for i in range(threads):
            t = .2 + .6 * i / (threads - 1)
            p = at(t) - UP * thick(t) * .8
            long = p.y * m.rng.uniform(.3, .6)
            end = p - UP * long
            hose(m, [p + UP * 3, p + Vector((m.rng.uniform(-2, 2), -long * .5, m.rng.uniform(-2, 2))), end], [1.4, 1.1, .8], (CYAN, GLOW), 4)
            skin(m, spin(end - UP * 7, UP, [(4.6, 0), (3.6, 3.2), (1, 7.6)], 5, turn=i), lambda i, j: (MAGENTA, GLOW), (MAGENTA2, GLOW), (MAGENTA, GLOW))
    arch((-68, 0, 16), (12, 0, -12), 72, 5, 4, 8)
    arch((19, 0, -6), (68, 0, 26), 45, 3.8, 3, 5)


def puffballs(m):
    """A huddle of fat round puffballs that glow softly, each with a dark mouth on top."""
    for x, z, r in ((0, 0, 11), (15, 6, 7.5)):
        m.lathe([(r * .5, -r * .35), (r * .96, r * .3), (r, r * .8), (r * .82, r * 1.3), (r * .45, r * 1.62), (r * .22, r * 1.7)], 8, [LIME3, LIME, LIME, LIME2, NIGHT], x, z, kind=[SOFT, SOFT, SOFT, GLOW, PLAIN], turn=x, rough=.04, cap_color=NIGHT)
    for x, z, r in ((-12, 9, 6), (5, -13, 5), (-9, -8, 4)):
        m.lathe([(r * .5, -r * .35), (r, r * .4), (r * .9, r * 1.1), (r * .4, r * 1.6), (r * .2, r * 1.68)], 6, [LIME3, LIME, LIME2, NIGHT], x, z, kind=[SOFT, SOFT, GLOW, PLAIN], turn=x, rough=.04, cap_color=NIGHT)


def spore_pods(m):
    """Three leaning pods about to burst: a dark ribbed cup with glowing seams, and a round
    glowing heart that swells out of it."""
    for x, z, h, r, tilt in ((0, 0, 22, 8.5, (.2, .08)), (13, 7, 16, 6.6, (-.3, .16)), (-11, 9, 11.5, 5.2, (.12, -.34))):
        axis = Vector((tilt[0], 1, tilt[1])).normalized()
        foot = Vector((x, -4, z))
        rings = spin(foot, axis, [(r * .5, 0), (r, h * .32), (r * .97, h * .56), (r * .8, h * .74)], 10, turn=x, gap=.22)
        skin(m, rings, lambda i, j: (BARK2, PLAIN) if i == 0 else (MAGENTA, GLOW) if j % 2 == 0 else (INDIGO2 if i == 2 else INDIGO, PLAIN), top=(MAGENTA, GLOW))
        skin(m, spin(foot, axis, [(r * .6, h * .66), (r * .77, h * .86), (r * .62, h * 1.08), (r * .2, h * 1.22)], 6, turn=x), lambda i, j: (MAGENTA2 if i == 2 else MAGENTA, GLOW), (MAGENTA, GLOW), (MAGENTA2, GLOW))


def giant_fern(m):
    """A shuttlecock of long fronds cut into leaflets, striped dark and glowing, with
    glowing tips, around two glowing fiddleheads."""
    steps, wide = (0, .12, .24, .38, .5, .64, .76, 1), (.25, 1, .36, .95, .34, .8, .3, .04)
    for f in range(7):
        a = math.tau * f / 7 + m.rng.uniform(-.18, .18)
        reach, high, w = m.rng.uniform(27, 33), m.rng.uniform(21, 28), m.rng.uniform(4.2, 5)
        side = Vector((-math.sin(a), 0, math.cos(a)))

        def spine(t):
            d = 2 + reach * t ** 1.15
            return Vector((math.cos(a) * d, high * math.sin(2.4 * t) - 3, math.sin(a) * d))
        rings = []
        for t, k in zip(steps, wide):
            p = spine(t)
            ridge = (spine(t + .02) - spine(max(t - .02, 0))).normalized().cross(side)
            if ridge.y < 0:
                ridge = -ridge
            rings.append([p - side * w * k, p + side * w * k, p + ridge * (w * k * .5 + .5)])

        def paint(i, j):
            if i == 6:
                return LIME, GLOW
            if j == 0:
                return (LEAF, PLAIN) if i < 3 else (LIME3, SOFT)
            return (LIME, SOFT) if i % 2 else (LEAF3 if i else LEAF2, PLAIN)
        skin(m, rings, paint, (LEAF, PLAIN), (LIME, GLOW))
    for x, z, tall, turn in ((1.5, 1, 21, .8), (-3, -2, 13, 3.6)):
        c, s = math.cos(turn), math.sin(turn)
        curl = tall * .2
        points, radii = [Vector((x, -3, z)), Vector((x + c * curl * .2, tall * .5, z + s * curl * .2))], [1.5, 1.3]
        for i in range(4):
            b, r = math.pi - i * 1.5, curl * (1 - i / 5)
            points.append(Vector((x + c * curl, tall, z + s * curl)) + (Vector((c, 0, s)) * math.cos(b) + UP * math.sin(b)) * r)
            radii.append(1.3 - i * .15)
        hose(m, points, radii, (LIME, GLOW), 3)


# --- Over the road, and right at the wall -----------------------------------
# At true size: x = 0 is the middle of the road, y = 0 its surface. Nothing may come into
# the opening from x = -38 to 38 and y = -3 to 30, and what stands at the wall keeps to x = 0 to 14.
def along(points, t):
    """Where a smooth curve through all the points is at t, from 0 to 1."""
    k = min(max(t, 0), 1) * (len(points) - 1)
    i = min(int(k), len(points) - 2)
    a, b, c, d = (Vector(points[min(max(i + o, 0), len(points) - 1)]) for o in (-1, 0, 1, 2))
    k -= i
    return .5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k * k + (3 * b - a - 3 * c + d) * k ** 3)


def vine_gate(m):
    """Two vines as thick as trees that cross over the road. A glowing vine winds around
    each, and bells of light hang under them on threads."""
    shape = ((-63, -70), (-59, -34), (-56, 0), (-52, 26), (-41, 47), (-22, 60), (0, 64), (22, 60), (41, 47), (52, 26), (56, 0), (59, -34), (63, -70))
    for s, girth, color in ((1, 4.6, CYAN), (-1, 3.8, LIME)):
        line = [(x, y, s * x * .17) for x, y in shape]

        def thick(t):
            return girth * (1 + .5 * abs(1 - 2 * t) ** 1.5)

        def twin(t):
            ahead = (along(line, t + .01) - along(line, t - .01)).normalized()
            over = ahead.cross(Vector((0, 0, 1)))
            a = t * math.tau * 5 + s
            return along(line, t) + (over * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)) * (thick(t) + .8)
        hose(m, [along(line, i / 12) for i in range(13)], [thick(i / 12) for i in range(13)], (BARK2 if s < 0 else BARK, PLAIN), 5)
        hose(m, [twin(.17 + .66 * i / 18) for i in range(19)], [1.0] + [2.0] * 17 + [.6], (color, GLOW), 4)
    for i, (x, low) in enumerate(((-33, 40), (-24, 43), (-15, 39), (-6, 45), (4, 40), (13, 46), (23, 40), (33, 41))):
        s = 1 if i % 2 else -1
        t = .5 + x / 63 * .29
        p = along([(q, y, s * q * .17) for q, y in shape], t)
        end = Vector((p.x, low, p.z))
        hose(m, [p, p.lerp(end, .5) + Vector((1.2, 0, 0)), end], [1.0, .9, .7], (CYAN, GLOW), 3)
        skin(m, spin(end - UP * 7, UP, [(4.8, 0), (3.7, 3.4), (1, 8)], 5, turn=i), lambda i, j: (MAGENTA, GLOW), (MAGENTA2, GLOW), (MAGENTA, GLOW))


def twin_trunks(m):
    """Two black trunks that grew together over the road, with shelves of fungus that glow
    on them and lantern fruit under the crown."""
    line = ((-64, -70, 5), (-58, -28, 6), (-55, 6, 6), (-50, 30, 5), (-34, 48, 4), (-13, 59, 4), (6, 70, 1), (13, 88, -3))
    for s in (-1, 1):
        points = [(x * s, y, z * s) for x, y, z in line]
        hose(m, points, [9, 7.6, 6.8, 6.4, 5.8, 5.2, 4.4, 2.6], (BARK if s < 0 else BARK2, PLAIN), 7)
        hose(m, [along(points, .57), Vector((-40 * s, 63, 1 * s)), Vector((-45 * s, 75, 0))], [4, 3, 2], (BARK, PLAIN), 4)
        m.rock(-46 * s, 78, 0, 24, 5.5, 16.5, CROWN, CROWN2, 1, .14)
        m.rock(16 * s, 90 + 3 * s, -2 * s, 25, 6, 16.5, CROWN2 if s < 0 else CROWN, CROWN2, 1, .14)
        for y, far, facing, r in ((14, .305, 1.35, 12), (39, .5, -1.4, 11)):
            p = along(points, far)
            shelf(m, p.x, y, p.z, facing * s, r, 6)
    for x, y, z, long, k in ((-57, 76, 8, 13, 1.3), (-37, 75, -8, 16, 1.2), (-22, 52, 3, 4, 1.0), (1, 65, 0, 14, 1.35), (21, 52, -3, 3, 1.0), (38, 75, 8, 18, 1.2), (56, 76, -7, 12, 1.3)):
        lantern(m, x, y, z, long, k)


def glow_stalk(m):
    """A slim mushroom behind the wall: a thin stem, a tall striped cap and a small one below it."""
    line = [(8, -70, 0), (6, -20, 1), (7.6, 14, 0), (6.4, 36, -.6), (7, 50, 0)]
    hose(m, line, [3.4, 2.6, 2.0, 1.6, 1.3], (STEM2, PLAIN), 5)
    skin(m, spin((7, 42, 0), UP, [(1.2, 3), (6.7, 0), (5.7, 6), (3.6, 12), (.4, 17)], 8), lambda i, j: (CYAN3, GLOW) if i == 0 else (CYAN, GLOW) if j % 2 else (INDIGO2, SOFT))
    skin(m, spin((7.4, 18, 0), UP, [(4.6, 0), (3.9, 3.6), (1.4, 7)], 6), lambda i, j: ((CYAN3, GLOW), (DUSK, SOFT))[i], (CYAN2, GLOW), (DUSK, SOFT))


def vine_post(m):
    """A black stake behind the wall with a vine of light wound around it, that ends in a bell."""
    hose(m, [(7, -70, 0), (6.4, 0, 0), (7, 34, 0), (6.6, 62, 0)], [3.2, 2.6, 2.1, .4], (BARK2, PLAIN), 4)
    way = [Vector((6.8 + math.cos(a) * r, y, math.sin(a) * r)) for i in range(13) for a, r, y in [(i * 1.25, 3.7 - i * .1, -4 + i * 4.6)]]
    hose(m, way + [Vector((9.6, 57, 4)), Vector((9.8, 52, 6.4))], [.5] + [1.35] * 13 + [.8], (LIME, GLOW), 3)
    skin(m, spin((9.8, 44, 6.4), UP, [(3.9, 0), (3.2, 4), (.9, 9)], 5), lambda i, j: (MAGENTA, GLOW), (MAGENTA2, GLOW), (MAGENTA, GLOW))


run("glow", [elder_cap, bonnet_cap, shelf_tree, lantern_tree, vine_arch, puffballs, spore_pods, giant_fern,
            vine_gate, twin_trunks, glow_stalk, vine_post])
