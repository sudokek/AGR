"""The Underwater kit: what stands beside a track that runs along the sea bed. No window:
  blender -b --factory-startup -P art/scenery/worlds/reef.py -- <folder for the .glb> [<folder for pictures>]
How the game should use it is in reef.json.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# One palette. Rock is dark teal and blue, plants are green and gold, corals are pink,
# orange and purple, the wreck is rust, and only what lives (and the vents) glows.
ROCK, ROCK2, DEEP = "14454f", "1d5c7a", "08222c"
WEED, WEED2 = "2fae62", "9ad84a"
KELP, KELP2, KELP3 = "4f7a22", "8fae2a", "cbd64e"
PINK, PINK2, ROSE = "ff4f96", "c92a72", "ff8fbe"
ORANGE, ORANGE2, AMBER = "ff7a2a", "d6481c", "ffc24a"
PURPLE, PURPLE2, LILAC = "7a2fd6", "5a22a8", "c47aff"
SHELL, SHELL2, NACRE, PEARL = "ead8b4", "c7a988", "f3e2f5", "f2fbff"
AQUA, HEAT, SULPHUR = "6affea", "ffa040", "c9b23a"
HULL, BOTTOM, RUST, DECK, PALE, GROWN, SOOT, BRASS = "34505c", "7a3028", "a05a32", "6a5a48", "a9b2a2", "2f8a6a", "0b1a22", "c99a3a"
BACK, BACK2, FLANK, BELLY, MOUTH = "1c3a78", "2a5a9c", "7fb6d0", "d8f0f2", "0e2248"


def skin(m, rings, paint, cap=None):
    """Rings of points skinned together, like Model.shape, but paint(band, face) gives
    every face its own colour, or its colour and what it does. cap: the colours of the two ends."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rings[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            got = paint(i, j)
            color, kind = got if isinstance(got, tuple) else (got, PLAIN)
            faces.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])), color, kind))
    if cap:
        faces += [(m.bm.faces.new(rows[0]), cap[0], PLAIN), (m.bm.faces.new(rows[-1]), cap[1], PLAIN)]
    m.finish_faces(faces)


def limb(m, points, radii, colors, n=6, kind=PLAIN, flat=1.0, twist=0.0, turn=0.0, cap_color=None, cap_kind=PLAIN):
    """One limb through all the points, with no gaps where it bends. flat: how much
    thinner it is one way. turn and twist: how its flat side lies, and how it winds."""
    points = [Vector(p) for p in points]
    rings, side = [], None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
        else:
            side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        c, s = math.cos(turn + twist * i), math.sin(turn + twist * i)
        ring = []
        for j in range(n):
            a = math.tau * (j + .5) / n
            u, v = math.cos(a) * radii[i], math.sin(a) * radii[i] * flat
            ring.append(p + side * (u * c - v * s) + other * (u * s + v * c))
        rings.append(ring)
    m.shape(rings, colors, kind, True, cap_color, cap_kind)


def moved(m, make, matrix):
    """Builds a part where it is easy to build, and then puts it in its place."""
    old = set(m.bm.verts)
    make()
    for v in m.bm.verts:
        if v not in old:
            v.co = matrix @ v.co


def centre(m):
    """Puts the middle of the model on x = z = 0, and says by how much it moved."""
    xs, zs = [v.co.x for v in m.bm.verts], [v.co.z for v in m.bm.verts]
    off = Vector(((min(xs) + max(xs)) / 2, 0, (min(zs) + max(zs)) / 2))
    for v in m.bm.verts:
        v.co -= off
    return off


# --- Small things, in numbers ----------------------------------------------
def reef_rocks(m):
    """Sea bed rocks with weed on them."""
    m.rock(0, 3, 0, 12, 9, 10, ROCK, ROCK2, 2)
    m.rock(12, 1, 6, 7, 5.5, 6, ROCK2, ROCK, 1)
    m.rock(-11, 1, -5, 6.5, 5, 6, ROCK, ROCK2, 1)
    for i in range(6):
        a, d, h = i * 1.05 + .3, 2.5 + (i % 3) * 2.2, m.rng.uniform(9, 17)
        x, z = math.cos(a) * d, math.sin(a) * d
        limb(m, [(x, 4, z), (x * 1.4 + 1, 5 + h * .55, z * 1.4), (x * 1.9, 5 + h, z * 1.9 + 1)], [2.0, 1.7, .3], [WEED, WEED2], 4, flat=.3, turn=a)


def brain(m, x, z, r, h, a, b, n=12):
    """A dome with grooves that zigzag up it."""
    rings = []
    for i, (k, y) in enumerate(((1.0, -.35), (1.06, .22), (.9, .62), (.56, .9), (.15, 1.0))):
        rings.append([Vector((x + math.cos(t) * r * k * w, h * y, z + math.sin(t) * r * k * w)) for j in range(n) for t in [math.tau * (j + .5 * (i % 2)) / n] for w in [1.0 if j % 2 else .84]])
    skin(m, rings, lambda i, j: a if j % 2 else b, (b, a))


def brain_coral(m):
    brain(m, -5, -1, 13.5, 14.5, "ff8a3a", "b3361a")
    brain(m, 13, 6, 8.5, 9.5, PINK, "a81f5c")
    brain(m, 6, -13, 6.5, 7.5, LILAC, PURPLE2)


def anemone(m):
    """A stalk with a crown of arms that glow."""
    for x, z, k, arms, n in ((-3, 0, 1.0, 10, 4), (12, 8, .58, 6, 3)):
        m.lathe([(5.4 * k, -4), (4.4 * k, 3 * k), (4.8 * k, 7.5 * k), (6.4 * k, 10 * k)], 7, [PURPLE2, PURPLE, PINK2], x, z, cap_color=PURPLE2)
        for i in range(arms):
            a = math.tau * i / arms + .2
            reach = (9 + (i % 2) * 3.5) * k
            c, s = math.cos(a), math.sin(a)
            limb(m, [(x + c * 3.4 * k, 9 * k, z + s * 3.4 * k), (x + c * (4.4 * k + reach * .45), 10 * k + reach * .7, z + s * (4.4 * k + reach * .45)), (x + c * (4.4 * k + reach), 10 * k + reach * .86, z + s * (4.4 * k + reach))],
                [1.9 * k, 1.5 * k, .7 * k], [PINK, AQUA], n, kind=[SOFT, GLOW])


# --- Middle-sized things ---------------------------------------------------
def kelp(m):
    """Strands of 40 to 90 m from one foot, with blades. The current moves it."""
    m.rock(0, -1, 0, 14, 6, 13, ROCK, ROCK2, 1)
    for i, h in enumerate((88, 73, 61, 52, 45, 40)):
        a, d = i * 2.4 + .5, 2.5 + i * 2.0
        x0, z0 = math.cos(a) * d, math.sin(a) * d
        steps = max(5, round(h / 10))
        phase, wide = m.rng.uniform(0, math.tau), m.rng.uniform(3, 5)
        line = []
        for s in range(steps + 1):
            y = -3 + (h + 3) * s / steps
            k = wide * min(1, .15 + max(y, 0) / 20)
            line.append(Vector((x0 + math.sin(y * .1 + phase) * k, y, z0 + math.cos(y * .083 + phase * 1.7) * k)))
        limb(m, line, [4.6 - 2.8 * (s / steps) ** 1.4 for s in range(steps + 1)], [KELP if s % 2 else "416a20" for s in range(steps)], 4, flat=.24, twist=.55, turn=a)
        for s in range(2, steps):
            b = a + s * 2.3
            way = Vector((math.cos(b), .5, math.sin(b))).normalized()
            long = 21 - 8 * s / steps
            limb(m, [line[s], line[s] + way * long * .5 + Vector((0, 1.5, 0)), line[s] + way * long - Vector((0, 1, 0))], [1.0, 3.7, .4], [KELP2, KELP3], 4, flat=.2, turn=math.pi / 2)


def coral_tower(m):
    """A tall coral that forks and forks again, from magenta at the foot to tips that glow."""
    shades = (PINK2, PINK, "ff6a6a", ORANGE)

    def grow(p, way, long, r, level):
        side = way.cross(Vector((.3, .2, 1))).normalized()
        other = way.cross(side)
        bend = (side * m.rng.uniform(-1, 1) + other * m.rng.uniform(-1, 1)) * long * .08
        q = p + way * long
        limb(m, [p, p.lerp(q, .5) + bend, q], [r, r * .86, r * .74], shades[level], 6 if level < 2 else 5)
        if level == 3:
            m.rock(q.x, q.y, q.z, r * 1.35, r * 1.35, r * 1.35, AMBER, None, 1, .1, SOFT)
            return
        count = 3 if level == 0 else 2
        start = m.rng.uniform(0, math.tau)
        for c in range(count):
            az = start + math.tau * c / count + m.rng.uniform(-.3, .3)
            lean = .62 if level == 0 else .55
            new = way * math.cos(lean) + (side * math.cos(az) + other * math.sin(az)) * math.sin(lean)
            grow(q - way * r * .3, (new + UP * .35).normalized(), long * .78, r * .72, level + 1)

    grow(Vector((0, -8, 0)), Vector((.04, 1, .03)).normalized(), 44, 10.5, 0)
    m.rock(0, -2, 0, 26, 9, 24, ROCK, ROCK2, 2)


def fan(m, x, z, turn, reach, web, rib, y0=5.0, spread=1.0, count=9, dish=.3):
    """A sea fan: ribs that spread from a foot in one plane, with a web between them.
    It is bent like a dish, so it shows from the side as well."""
    c, s = math.cos(turn), math.sin(turn)

    def at(t, k, off=0.0):
        u, v = math.sin(t) * reach * k, math.cos(t) * reach * k
        w = dish * u * u / reach + off
        return Vector((x + u * c - w * s, y0 + v, z + u * s + w * c))

    def edge(t):
        return 1 - .16 * (t / spread) ** 2

    steps, rings = (count - 1) * 2, []
    for i in range(steps + 1):
        t = spread * (2 * i / steps - 1)
        k = edge(t) * (.92 if i % 2 else 1.0)
        rings.append([at(t, .16, -.7), at(t, k, -.7), at(t, k, .7), at(t, .16, .7)])
    m.shape(rings, web)
    for i in range(count):
        t = spread * (2 * i / (count - 1) - 1)
        limb(m, [at(t, .05), at(t, edge(t) * .55), at(t, edge(t) * 1.07)], [2.6, 1.9, .8], rib, 4)
    limb(m, [Vector((x, -7, z)), Vector((x, y0 + reach * .1, z))], [4.2, 3.2], rib, 6)


def fan_coral(m):
    m.rock(4, -2, 2, 22, 7, 15, ROCK, ROCK2, 1)
    fan(m, -4, -2, .15, 52, PURPLE, LILAC)
    fan(m, 15, 9, .95, 34, PINK2, ROSE, 4, count=7)


def valve(m, long, deep, top, wide=1.12, count=11):
    """Half a clam shell at the origin: its hinge on the x axis, opening towards +z,
    the bowl hanging down, or standing up for the top half."""
    cut = ((.08, .20), (.42, 1.0), (.80, .82), (1.0, .12), (.95, -.04), (.70, .50), (.36, .66), (.10, .04))
    rings = []
    for i in range(count):
        t = wide * (2 * i / (count - 1) - 1)
        flute = 1.0 if i % 2 == 0 else .85
        edge = 1 - .12 * (t / wide) ** 2
        ring = []
        for s, d in cut:
            reach = long * s * edge * (1 - (1 - flute) * s * s)
            ring.append(Vector((math.sin(t) * reach, deep * d * (1 if top else -1), math.cos(t) * reach)))
        rings.append(ring)

    def paint(i, j):
        if j < 3:
            return SHELL if i % 2 else SHELL2
        return (NACRE, PURPLE, LILAC, NACRE, SHELL2)[j - 3]
    skin(m, rings, paint, (SHELL2, SHELL2))


def giant_clam(m):
    """An open clam, with a pearl that glows softly on its flesh."""
    moved(m, lambda: valve(m, 31, 10, False), Matrix.Translation((0, 5, -15)) @ Matrix.Rotation(math.radians(-8), 4, "X"))
    moved(m, lambda: valve(m, 31, 10, True), Matrix.Translation((0, 6.5, -15)) @ Matrix.Rotation(math.radians(-62), 4, "X"))
    m.rock(0, 5.5, -1, 18, 5.5, 12, PURPLE, LILAC, 2, .2)
    m.rock(0, 13.5, -2, 6, 6, 6, PEARL, None, 2, 0, SOFT)


## Where the vents open, for bubbles later: x, y, z in the model's metres.
MOUTHS = ((0, 50, 0), (16, 33, 8), (-15, 24, 7), (5, 16, -15))


def vent(m):
    """Chimneys of rock that are hot at the mouth."""
    m.rock(0, -2, 0, 31, 9, 27, ROCK, ROCK2, 2)
    for x, h, z in MOUTHS:
        r = 4.2 + h * .1
        m.lathe([(r * 1.5, -4), (r * 1.12, h * .14), (r * .8, h * .36), (r * 1.0, h * .46), (r * .64, h * .7), (r * .84, h * .82), (r * .58, h * .95), (r * .68, h)], 7,
            [DEEP, ROCK, ROCK2, ROCK, ROCK2, SULPHUR, HEAT], x, z, kind=[PLAIN] * 6 + [SOFT], rough=.1, cap_color="ffd890", cap_kind=SOFT)


# --- Landmarks -------------------------------------------------------------
def hull_half(m, stations, beam=50.0, deep=38.0, inside=26.0):
    """Half a hull along x with its keel on y = 0, from the torn end outwards.
    stations: x, how wide, how much the keel rises, how much the deck rises, and how far
    the deck reaches past the keel."""
    def ring(station, jag=None, shrink=1.0, x=None):
        k, keel, sheer = station[1:4]
        rake = station[4] if len(station) > 4 else 0
        half, mid = beam / 2 * k, (deep + sheer + keel) / 2
        cut = [(0, keel, 0), (half * .8, keel + (deep - keel) * .1, .1), (half, keel + (deep - keel) * .42, .45), (half, deep + sheer, 1), (-half, deep + sheer, 1), (-half, keel + (deep - keel) * .42, .45), (-half * .8, keel + (deep - keel) * .1, .1)]
        return [Vector(((station[0] if x is None else x) + rake * r + (jag[j] if jag else 0), mid + (y - mid) * shrink, z * shrink)) for j, (z, y, r) in enumerate(cut)]

    out = 1 if stations[-1][0] > stations[0][0] else -1
    first = stations[0]
    jag = [k * -out for k in (3, 12, -5, 14, 2, 15, -4)]
    rings = [ring(first, None, .86, first[0] + out * inside), ring(first, jag, .86), ring(first, jag)] + [ring(s) for s in stations[1:]]

    def paint(i, j):
        if i < 2:
            return (SOOT, RUST)[i]
        luck = m.rng.random()
        if j == 3:
            return GROWN if luck < .3 else DECK
        if j in (2, 4):
            return RUST if i == 2 or luck < .12 else HULL
        return RUST if luck < .12 else BOTTOM
    skin(m, rings, paint, (DEEP, HULL))
    # Decks that show in the tear, and beams that hang out of it.
    for y in (13, 25):
        m.box(first[0] + out * 11, y, 0, 32, 1.8, beam * .84, RUST)
    for y, z, long in ((31, -13, 17), (20, 14, 13), (8, -5, 15)):
        m.tube((first[0] + out * 8, y, z), (first[0] - out * long, y - long * .45, z + 3), 1.5, RUST, 4, 1.1)


def shipwreck(m):
    """A big steamer broken in two: the stern lies listing, the bow rears up over a rock."""
    def house(x, long, y=38.0):
        m.box(x, y, 0, long, 9, 42, PALE)
        m.box(x, y + 3.2, 0, long + .8, 2.6, 42.8, SOOT)
        m.box(x, y + 9, 0, long - 12, 8, 33, "8e9a90")
        m.box(x, y + 11.8, 0, long - 11.2, 2.6, 33.8, SOOT)

    def funnel(x):
        limb(m, [(x, 54, 0), (x - 3, 70, 0), (x - 6, 87, 0)], [8.6, 8.3, 8.0], ["8a3226", SOOT], 8)

    def stern():
        hull_half(m, [(-14, 1, 0, 0), (-50, 1, 0, 0), (-95, 1, 0, 0), (-128, .94, 1, .5), (-148, .76, 7, 1.5, -3), (-158, .5, 15, 2.5, -9)])
        house(-68, 78)
        funnel(-84), funnel(-48)
        m.tube((-128, 38, 0), (-125, 84, 0), 2.5, RUST, 5, 1.1)
        m.box(-126.5, 67, 0, 2.2, 1.8, 28, RUST)
        m.box(-155, 2, 0, 11, 19, 2, RUST)
        for z in (-9, 9):
            for i in range(4):
                a = math.tau * i / 4 + .4
                limb(m, [(-147, 6, z), (-147, 6 + math.sin(a) * 4, z + math.cos(a) * 4), (-147, 6 + math.sin(a) * 8, z + math.cos(a) * 8)], [1.4, 3.2, 1.5], BRASS, 4, flat=.3, turn=.5)
        m.rock(-22, 39, 10, 8, 5.5, 8, PINK, ROSE, 1)
        m.rock(-116, 40, -9, 7.5, 5.5, 7, ORANGE, AMBER, 1)
        m.rock(-142, 41, 5, 7, 5, 7, PURPLE, LILAC, 1)

    def bow():
        hull_half(m, [(14, 1, 0, 0), (50, 1, 0, 0), (86, 1, 0, .8), (116, .9, 0, 2), (138, .64, 1.5, 4, 2), (152, .32, 5, 6, 6), (159, .05, 14, 8.5, 13)])
        house(52, 44)
        m.box(70, 47, 0, 10, 8, 50, PALE)
        m.box(70, 50, 0, 10.8, 2.6, 50.8, SOOT)
        funnel(48)
        m.box(96, 38.6, 0, 20, 3, 26, "7d6a52")
        m.tube((112, 39, 0), (116, 94, 0), 2.7, RUST, 5, 1.2)
        m.box(115.3, 78, 0, 6, 4, 6, RUST)
        m.box(114.5, 67, 0, 2.2, 1.8, 32, RUST)
        m.box(134, 41.5, 0, 22, 5, 17, HULL, top=.75, cap_color=DECK)
        m.rock(86, 40, -12, 7.5, 5.5, 7, ORANGE, AMBER, 1)
        m.rock(24, 39, -10, 7, 5, 7, PURPLE, LILAC, 1)
        m.rock(124, 41, 7, 6.5, 5, 6, PINK, ROSE, 1)

    lies = Matrix.Translation((-10, -6, 0)) @ Matrix.Rotation(math.radians(6), 4, "Y") @ Matrix.Rotation(math.radians(-2), 4, "Z") @ Matrix.Rotation(math.radians(16), 4, "X")
    rears = Matrix.Translation((10, -10, 8)) @ Matrix.Rotation(math.radians(-12), 4, "Y") @ Matrix.Rotation(math.radians(22), 4, "Z") @ Matrix.Rotation(math.radians(13), 4, "X")
    moved(m, stern, lies)
    moved(m, bow, rears)
    # What the bow lies on, and what fell out between the halves.
    under = rears @ Vector((114, 0, 0))
    m.rock(under.x, 18, under.z, 48, 30, 38, ROCK, ROCK2, 2)
    m.rock(under.x - 44, 3, under.z - 12, 30, 17, 26, ROCK2, ROCK, 1)
    m.rock(0, -1, -14, 12, 7, 10, ROCK, ROCK2, 1)
    m.rock(4, -1, 30, 9, 6, 9, ROCK2, ROCK, 1)
    # Weed that grows up from the decks.
    for where, x, z, h in ((lies, -104, -14, 30), (lies, -30, 13, 26), (lies, -150, 4, 24), (rears, 90, 12, 30), (rears, 22, 14, 24)):
        p = where @ Vector((x, 36, z))
        limb(m, [p, p + Vector((2, h * .35, 1)), p + Vector((-1, h * .7, -2)), p + Vector((1, h, 0))], [3.4, 3, 2.3, .6], [KELP, KELP2, KELP3], 4, flat=.25, twist=.6)
    centre(m)


def smooth(rows, cuts=2):
    """More rows between the given ones, on a curve through them."""
    out = []
    for i in range(len(rows) - 1):
        a, b, c, d = rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, len(rows) - 1)]
        for k in range(cuts):
            t = k / cuts
            out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return out + [rows[-1]]


def leviathan(m):
    """A whale-like giant that swims in an arch, high over the sea bed, with a row of
    lights along each side. It floats: its lowest point is some 45 m up."""
    spine = smooth([(190, 60, 5, 8), (178, 67, 14, 18), (158, 80, 24, 27), (128, 98, 31, 32), (92, 117, 35, 34), (52, 132, 34, 32), (12, 140, 30, 28),
        (-28, 138, 25, 23), (-66, 128, 19.5, 18), (-100, 111, 14.5, 13), (-130, 91, 10, 9), (-152, 73, 7, 7), (-168, 58, 4.5, 7)])
    line = [Vector((x, y, 0)) for x, y, _, _ in spine]
    # Round the body, from its right side over the back. The two narrow faces are the lines of lights.
    around = [math.radians(a) for a in (12, 50, 90, 130, 168, 192, 230, 270, 310, 348)]
    rings = []
    for i, (x, y, ry, rz) in enumerate(spine):
        along = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        up = Vector((along.y, -along.x, 0))
        rings.append([line[i] + Vector((0, 0, 1)) * math.cos(a) * rz + up * math.sin(a) * ry for a in around])

    def paint(i, j):
        if j in (1, 2):
            return BACK
        if j in (0, 3):
            return BACK2
        if j in (4, 9):
            return MOUTH if i < 6 else (AQUA, SOFT) if i % 2 and 6 < i < 22 else BACK2
        return FLANK if j in (5, 8) else BELLY
    skin(m, rings, paint, (BELLY, BACK))
    for s in (-1, 1):
        m.rock(147, 98, s * 25.5, 4, 4, 2.5, AQUA, None, 1, 0, GLOW)
        limb(m, [(108, 93, s * 25), (84, 70, s * 60), (48, 46, s * 90)], [11, 13.5, 4], [BACK2, FLANK], 4, flat=.2)
        limb(m, [(-158, 64, 0), (-184, 52, s * 30), (-200, 45, s * 64)], [9, 13, 3], [BACK, BACK2], 4, flat=.16)
    limb(m, [(-56, 139, 0), (-82, 161, 0)], [11, 2], BACK, 4, flat=.2, turn=math.pi / 2)
    centre(m)


# --- Over the road, and right at the wall -----------------------------------
# At true size: x = 0 is the middle of the road, y = 0 its surface. Nothing may come into
# the opening from x = -38 to 38 and y = -3 to 30, and what stands at the wall keeps to x = 0 to 14.
def coral_vault(m):
    """Two great corals that grew together crosswise over the road, with tips that glow."""
    shape = ((-62, -70), (-58, -34), (-55, 0), (-51, 25), (-39, 45), (-21, 56), (0, 60), (21, 56), (39, 45), (51, 25), (55, 0), (58, -34), (62, -70))
    thick = (8, 6.8, 6.4, 6.0, 5.4, 4.9, 4.6, 4.9, 5.4, 6.0, 6.4, 6.8, 8)
    shades = (PURPLE2, PINK2, PINK2, PINK, "ff6a6a", ORANGE)
    for s in (-1, 1):
        limb(m, [(x, y, s * 11 * x / 62) for x, y in shape], thick, [shades[min(i, 11 - i)] for i in range(12)], 6)
    m.rock(0, 60.5, 0, 9, 5.5, 9, ORANGE, ROSE, 1, .15)
    for side in (-1, 1):
        for x, y, z, dx, dy, dz, r in ((52, 22, 9, 15, 17, 2, 3.4), (42, 42, -8, 13, 25, -4, 3.6), (28, 53, 5, 9, 28, 5, 3.4), (9, 60, -3, 5, 31, -6, 3.4)):
            p, way = Vector((x * side, y, z * side)), Vector((dx * side, dy, dz * side))
            q = p + way
            limb(m, [p, p + way * .5 + Vector((side * 1.5, 0, 0)), q], [r, r * .8, r * .62], ["ff6a6a", ORANGE], 5)
            m.rock(q.x, q.y, q.z, r * 1.15, r * 1.15, r * 1.15, AMBER, None, 1, .1, SOFT)
        for x, y, z in ((37, 40, 6.5), (25, 48, -4.5), (12, 53, 2)):
            limb(m, [(x * side, y + 3, z), (x * side, y - 5.5, z)], [2.0, .9], AQUA, 4, kind=GLOW, cap_color=AQUA, cap_kind=GLOW)


def titan_ribs(m):
    """The back and the ribs of something huge that died across the road, with corals on them."""
    half = ((2, 65), (20, 66), (39, 57), (52, 38), (57, 14), (56, -14), (52, -42), (45, -70))
    thick = (2.6, 3.0, 3.1, 3.0, 2.8, 2.5, 2.1, 1.6)
    for i, z in enumerate((-13, 0, 13)):
        for side in (-1, 1):
            k = (1.0, 1.05, .98)[i]
            limb(m, [(x * k * side, y * (k if y > 0 else 1), z + (y - 60) * .03 * (i - 1)) for x, y in half], thick, [SHELL, SHELL, SHELL, SHELL2, SHELL2, GROWN, GROWN], 5, flat=1.5)
            x, y = ((52, 38), (39, 57), (52, 38))[i]
            m.rock((x + 2.5) * k * side, y * k + 4, z, 4.2, 4.2, 3.8, (PINK, PURPLE, ORANGE)[(i + (side > 0)) % 3], (ROSE, LILAC, AMBER)[(i + (side > 0)) % 3], 1, .15)
            x, y = ((30, 64), (55, 25), (30, 64))[i]
            m.rock((x - .5) * k * side, y * k - (3.6 if y > 40 else 0), z, 2.6, 2.6, 4.4, AQUA, None, 1, 0, GLOW)
        y = (65, 68, 64)[i]
        m.lathe([(5.5, y - 4), (6.9, y), (6.2, y + 4)], 6, SHELL, 0, z)
        m.box(0, y + 3, z, 4.5, 17, 9, SHELL2, top=.45, lean=(0, 4))
    limb(m, [(0, 65, -19), (0, 66.5, 0), (0, 64, 19)], [3.8, 4.4, 3.4], SHELL2, 6)


def coral_pole(m):
    """One slim coral behind the wall, with tips that glow."""
    line = [Vector(p) for p in ((7, -70, 0), (5.6, -20, 1), (7.4, 12, -.6), (6, 36, .8), (7, 54, 0))]
    limb(m, line, [3.4, 2.7, 2.4, 2.0, 1.6], [PURPLE2, PINK2, PINK, "ff6a6a"], 5)
    for y, dx, dz, up in ((18, 5, 5, 13), (28, -3.6, -4.5, 14), (39, 5.4, -4, 14), (50, -4, 3, 14)):
        p = Vector((6.6, y, 0))
        limb(m, [p, p + Vector((dx, up * .55, dz)), p + Vector((dx * 1.12, up, dz * 1.12))], [1.5, 1.4, 1.1], [ORANGE, AMBER], 4, kind=[PLAIN, GLOW], cap_color=AMBER, cap_kind=GLOW)
    m.rock(7, 56, 0, 2.6, 3.6, 2.6, AMBER, None, 1, 0, GLOW)


def kelp_mast(m):
    """One strand of kelp behind the wall, taller than the rest. Its blades end in light."""
    line = [Vector((4.4 + math.sin(y * .075) * 1.4, y, math.cos(y * .06) * 1.8)) for y in (-70, -20, 14, 32, 50, 67, 84)]
    limb(m, line, [2.6, 2.6, 2.5, 2.3, 2.0, 1.6, .5], [KELP, "416a20", KELP2, KELP, KELP2, KELP], 4, flat=.5, twist=.5)
    for i, up, dx, dz in ((2, 0, 7, 5), (3, 0, 5, -9), (4, 0, 7.5, 4), (4, 9, 4, -9), (5, 2, 6.5, 7)):
        p = line[i] + Vector((0, up, 0))
        limb(m, [p, p + Vector((dx * .55, 5.5, dz * .55)), p + Vector((dx, 15, dz))], [.9, 3.7, .4], [KELP2, KELP3], 4, kind=[PLAIN, SOFT], flat=.22, turn=.25)


run("reef", [shipwreck, leviathan, coral_tower, kelp, fan_coral, giant_clam, vent, brain_coral, anemone, reef_rocks,
            coral_vault, titan_ribs, coral_pole, kelp_mast])
