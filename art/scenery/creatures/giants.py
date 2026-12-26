"""Giants: one huge animal for each of nine worlds, as assets/scenery/giants.glb. No window:
  blender -b --factory-startup -P art/scenery/creatures/giants.py -- <folder for the .glb> [<folder for pictures>]
Metres, nose to -z. Walkers stand on y = 0, swimmers and flyers are centred on it. The game
moves the parts, see BRIEF.md; where they turn is written to giants.json beside this file.
Besides the two pictures of the kit there are giants_views_1 to 3: every giant under its own
world's sky from the side, from the front, and with its parts moved as far as they may go.
Everything is invented.
"""
import json, os, sys
from contextlib import contextmanager
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
X = Vector((1, 0, 0))
FACTS = {}


# --- Tools -------------------------------------------------------------------
@contextmanager
def moving(m, part):
    """What is made inside belongs to this moving part."""
    m.part = part
    yield
    m.part = 0.0


def skin(m, rings, paint, first=None, last=None):
    """Rings skinned together. paint(band, side) gives a colour or (colour, kind). first and
    last: the same for the two ends."""
    def look(got):
        return got if isinstance(got, tuple) else (got, PLAIN)
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rows[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            k = (j + 1) % n
            faces.append((m.bm.faces.new((rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j])),) + look(paint(i, j)))
    faces.append((m.bm.faces.new(rows[0]),) + look(first or paint(0, 0)))
    faces.append((m.bm.faces.new(rows[-1]),) + look(last or paint(len(rows) - 2, 0)))
    m.finish_faces(faces)


def body(m, spine, paint, n=10, shift=None, first=None, last=None):
    """A body along the middle. spine: (z, y, half its width, half its height) from nose to
    tail. paint(band, how far up from -1 for the belly to 1 for the back, side). shift(i, j, point)
    may move a point."""
    at = [Vector((0, y, z)) for z, y, w, h in spine]
    rings = []
    for i, (z, y, w, h) in enumerate(spine):
        up = (at[min(i + 1, len(at) - 1)] - at[max(i - 1, 0)]).normalized().cross(X)
        ring = [at[i] + X * math.cos(a) * w + up * math.sin(a) * h for j in range(n) for a in [math.tau * (j + .5) / n]]
        rings.append([shift(i, j, p) for j, p in enumerate(ring)] if shift else ring)
    skin(m, rings, lambda i, j: paint(i, round(math.sin(math.tau * (j + 1) / n), 2), j), first, last)


def on(spine, z, degrees, out=.95):
    """The point on a body at z, so many degrees up from its right side, and the way out there."""
    for a, b in zip(spine, spine[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            y, w, h = [a[k] + (b[k] - a[k]) * t for k in (1, 2, 3)]
            c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
            return Vector((c * w * out, y + s * h * out, z)), Vector((c / w, s / h, 0)).normalized()
    raise ValueError(z)


def spot(m, at, out, r, color, kind=GLOW, n=5, long=1.0):
    """A flat stud on the skin."""
    side = out.cross(Vector((0, 0, 1)) if abs(out.z) < .9 else UP).normalized()
    other = out.cross(side)
    ring = [m.bm.verts.new(at - out * r * .15 + side * math.cos(a) * r + other * math.sin(a) * r * long) for i in range(n) for a in [math.tau * i / n]]
    top = m.bm.verts.new(at + out * r * .35)
    m.finish_faces([(m.bm.faces.new((ring[i], ring[(i + 1) % n], top)), color, kind) for i in range(n)] + [(m.bm.faces.new(ring), color, kind)])


def limb(m, points, radii, paint, n=6, squash=1.0, kind=PLAIN, side=None):
    """One limb through the points, without gaps where it bends. paint: a colour, one for
    every band, or paint(band, side). squash: how much thinner it is one way; side: its wide way."""
    points = [Vector(p) for p in points]
    rings, side = [], Vector(side) if side else None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else X).normalized()
        else:
            side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a) * squash) * radii[i] for j in range(n) for a in [math.tau * (j + .5) / n]])
    if not callable(paint):
        colors = paint
        paint = lambda i, j: (colors[min(i, len(colors) - 1)] if isinstance(colors, list) else colors, kind)
    skin(m, rings, paint)


def blade(m, sections, normal, paint):
    """A fin, a wing or a plate. sections from its root to its tip: (front edge, back edge,
    half its thickness). paint as in skin; sides 0 and 1 are the one face, 2 and 3 the other."""
    normal = Vector(normal).normalized()
    rings = []
    for front, back, thick in sections:
        front, back = Vector(front), Vector(back)
        middle = front.lerp(back, .4)
        rings.append([front, middle + normal * thick, back, middle - normal * thick])
    if not callable(paint):
        colors = paint
        paint = lambda i, j: colors[min(i, len(colors) - 1)] if isinstance(colors, list) else colors
    skin(m, rings, paint)


def ball(m, x, y, z, r, color, kind=GLOW, detail=1, tall=1.0):
    m.rock(x, y, z, r, r * tall, r, color, None, detail, 0, kind)


def facts(m, hip=None, neck=None, tail=None, wing=None, floats=False, split=False, size=1.0, **more):
    """Puts the animal in the middle and notes for the game where its parts turn. split:
    in front of where the sway starts, the body is not a moving part. size: makes it all so
    much larger or smaller at the end; the other numbers are from before that."""
    ys, zs = [v.co.y for v in m.bm.verts], [v.co.z for v in m.bm.verts]
    dz, dy = -(min(zs) + max(zs)) / 2, -(min(ys) + max(ys)) / 2 if floats else 0.0
    if split:
        for face in m.bm.faces:
            for loop in face.loops:
                if abs(loop[m.uv].uv.y - .7) < .01 and loop.vert.co.z < tail - .01:
                    loop[m.uv].uv.y = 0.0
    for v in m.bm.verts:
        v.co = (v.co + Vector((0, dy, dz))) * size
    up, back = lambda y: round((y + dy) * size, 1), lambda z: round((z + dz) * size, 1)
    got = {}
    if hip is not None:
        got["hip"] = up(hip)
    if neck:
        got["neck"] = [up(neck[0]), back(neck[1])]
    if tail is not None:
        got["tail"] = back(tail)
    if wing is not None:
        got["wing"] = round(wing * size, 1)
    got["height"], got["length"] = round((max(ys) - min(ys)) * size, 1), round((max(zs) - min(zs)) * size, 1)
    for key, (y, z, r) in more.items():
        got[key] = [up(y), back(z), round(r * size, 1)]
    FACTS[m.name] = got


# --- The open sea bed ---------------------------------------------------------
def reef_giant(m):
    """A long gentle swimmer: a broad whiskered head, a sail like a fan coral all along its
    back, two pairs of wide fins and an upright leaf of a tail."""
    back, side, belly, sail, ray, dark, light = "45188f", "c92a72", "ffe3c2", "ff7a2a", "ffc24a", "1f0b4a", "6affea"
    spine = [(-92, -4, 6, 3), (-88, -3, 11.5, 7), (-76, -1, 15, 11), (-60, 1, 16.5, 14), (-40, 2, 17, 16.5), (-18, 2, 16.5, 17), (4, 1, 14, 15.5),
        (24, 0, 11, 13), (42, 0, 8, 10), (58, 0, 5, 7), (70, 0, 3, 5)]
    with moving(m, .7):
        body(m, spine, lambda i, u, j: back if u > .3 else belly if u < -.3 else dark if i < 2 else side, first=belly)
        # The sail: high and low points in turn, so that its edge is scalloped.
        crest = [(-58, 13, 14), (-48, 17, 31), (-36, 17, 27), (-24, 18, 40), (-10, 17, 33), (4, 15, 42), (18, 13, 32), (32, 11, 36), (46, 8, 24), (60, 6, 9)]
        blade(m, [((0, low, z - 2), (0, top, z + 7), 1.6) for z, low, top in crest], X, lambda i, j: ray if i % 2 else sail)
        # The tail: two leaves, the upper one larger.
        blade(m, [((0, -3, 58), (0, 3, 74), 2), ((0, 14, 66), (0, 12, 88), 1.6), ((0, 32, 80), (0, 24, 97), 1.2), ((0, 42, 95), (0, 40, 98), .3)], X, [back, side, sail])
        blade(m, [((0, 3, 58), (0, -3, 74), 2), ((0, -12, 66), (0, -11, 86), 1.6), ((0, -26, 78), (0, -20, 93), 1.2), ((0, -34, 90), (0, -32, 93), .3)], X, [back, side, sail])
        for s in (0, 180):
            for i, z in enumerate((-34, -20, -7, 6, 18, 29, 39, 48)):
                at, out = on(spine, z, s)
                spot(m, at, out, 3.0 - i * .22, light)
        for s in (-1, 1):
            ball(m, s * 13.6, 3.5, -76, 3.6, dark, PLAIN)
            ball(m, s * 15.4, 3.8, -77, 2.5, light)
            blade(m, [((s * 3, -5, 14), (s * 3, -5, 32), 2), ((s * 16, -10, 20), (s * 17, -10, 38), 1.4), ((s * 28, -16, 36), (s * 27, -16, 43), .3)], UP, [side, sail])
    for s in (-1, 1):
        # Whiskers.
        limb(m, [(s * 7, -6, -88), (s * 15, -13, -90), (s * 22, -24, -80), (s * 24, -31, -64)], [1.6, 1.3, 1, .3], [side, ray, ray], 4)
        with moving(m, .5):
            blade(m, [((s * 5, -4, -56), (s * 5, -4, -26), 3), ((s * 24, -7, -53), (s * 26, -8, -22), 2.2), ((s * 42, -12, -40), (s * 46, -13, -14), 1.4), ((s * 58, -19, -20), (s * 57, -19, -4), .5)],
                UP, lambda i, j: (back, side, sail)[i])
    facts(m, tail=-46, wing=14, floats=True)


# --- The deep swamp -----------------------------------------------------------
def swamp_giant(m):
    """A wader on six legs as thin as poles, its small body high over the mist and hung with
    moss, and a lamp that dangles before its beak."""
    bone, bone2, rust, back, moss, moss2, lamp, lamp2 = "dfe0b4", "b4b98a", "a8481e", "5e3519", "90a04c", "5f7434", "e6ff8f", "c6f23e"
    spine = [(-20, 82, 4, 4), (-13, 83, 9, 8), (-2, 83, 11.5, 9.5), (10, 81, 9.5, 8), (20, 79, 5, 5), (28, 80, 1, 1.5)]
    body(m, spine, lambda i, u, j: back if u > .5 else rust if u > -.5 else bone2, 8)
    # Moss lies on its back and hangs from its sides.
    m.rock(0, 89, 1, 9.5, 5, 13, moss2, moss, 1, .3)
    for s in (-1, 1):
        for x, z, y, long, r in ((7, -14, 82, 22, 2.2), (10, -4, 82, 36, 3), (9.5, 6, 81, 26, 2.6), (6, 16, 79, 32, 2.2)):
            limb(m, [(s * x, y, z), (s * (x + 1), y - long * .5, z + 1), (s * x, y - long, z + 2)], [r * .8, r, .2], [moss2, moss], 4)
    # Six legs, that go out to a knee and then straight down.
    for s in (-1, 1):
        for i, (z, out, foot) in enumerate(((-10, -13, -24), (2, 3, 3), (13, 17, 29))):
            with moving(m, (.1, .3, .2)[i] if s > 0 else (.3, .1, .4)[i]):
                limb(m, [(s * 4, 84, z), (s * 14, 73, out), (s * 21, 61, out * 1.3), (s * 22, 57, out * 1.35), (s * 23, 22, foot * .95), (s * 23.5, 18, foot * .96), (s * 24, 0, foot)],
                    [3.4, 2.4, 2.6, 2.6, 1.7, 2.1, 1.9], [rust, bone, rust, bone, rust, bone2], 5)
                for t in (-.7, .7):
                    limb(m, [(s * 24, 1.5, foot), (s * 24 + s * 4, .4, foot - 7 * math.cos(t) + 4 * t)], [1.6, .4], bone2, 4)
    # Neck, head and beak, and the lamp on its stalk.
    with moving(m, .6):
        limb(m, [(0, 81, -10), (0, 88, -23), (0, 98, -30), (0, 105, -40), (0, 104, -50)], [5.5, 3.8, 2.8, 2.7, 3], [back, rust, bone, rust], 6)
        head = [(-84, 95, .8, .6), (-72, 98.5, 2.2, 1.7), (-62, 101, 4.2, 3.6), (-54, 104, 5.2, 4.8), (-46, 105, 3, 3)]
        body(m, head, lambda i, u, j: (bone if u > 0 else bone2) if i < 2 else back if u > .3 else rust, 6)
        for s in (-1, 1):
            ball(m, s * 4.4, 105, -58, 1.9, lamp)
        limb(m, [(0, 106, -54), (0, 116, -68), (0, 116, -86), (0, 106, -97), (0, 90, -100)], [1.4, 1.1, .9, .8, .8], rust, 4)
        ball(m, 0, 84, -100, 6.4, lamp2, GLOW, 1, 1.2)
        limb(m, [(0, 92, -29), (0, 80, -28), (0, 70, -27)], [2.4, 2.6, .2], [moss2, moss], 4)
        limb(m, [(0, 103, -41), (0, 92, -41), (0, 84, -40)], [2, 2.2, .2], [moss2, moss], 4)
    facts(m, hip=82, neck=(82, -14), size=.94)


# --- The gorge ----------------------------------------------------------------
def gorge_giant(m):
    """A glider with four wings, banded like the walls it drifts between, and a long tail
    that ends in a kite."""
    dark, wine, rose, pale, amber = "4a1a48", "9a3562", "e0608e", "f4eafc", "ffb04a"
    spine = [(-44, 1.5, .8, .8), (-36, 2, 2.6, 2.2), (-30, 2.4, 3.4, 3.2), (-23, 2, 2.4, 2.6), (-14, 1, 5, 5), (0, .5, 7, 6), (14, .5, 5.5, 4.8), (28, .5, 3, 3)]
    body(m, spine, lambda i, u, j: pale if u < -.3 else (amber, wine, dark, pale, wine, dark, wine)[i], 8)
    # A crest that sweeps back from the head.
    blade(m, [((0, 3, -34), (0, 3, -26), 1.2), ((0, 10, -24), (0, 8, -18), .9), ((0, 14, -10), (0, 13, -8), .2)], X, [wine, amber])
    for s in (-1, 1):
        ball(m, s * 3.1, 3, -32, 1.3, amber)
        with moving(m, .5):
            # x, height, front edge, back edge: every second point of the back edge hangs out.
            front = [(2, 1, -13, 12, 2.6), (12, 6.5, -19, 9, 2.2), (22, 11, -20, 15, 1.9), (31, 13.5, -17, 5, 1.6), (40, 14, -12, 13, 1.3), (48, 12.5, -6, 6, 1.1), (56, 9.5, 2, 15, .8), (65, 4, 16, 20, .2)]
            blade(m, [((s * x, y, a), (s * x, y - 1, b), t) for x, y, a, b, t in front], UP, [dark, pale, wine, pale, wine, pale, (amber, SOFT)])
            hind = [(2, 0, 10, 26, 1.8), (11, 2.5, 12, 32, 1.5), (20, 4, 17, 29, 1.1), (28, 3.5, 24, 36, .8), (35, 1, 35, 39, .2)]
            blade(m, [((s * x, y, a), (s * x, y - 1, b), t) for x, y, a, b, t in hind], UP, [dark, pale, wine, (amber, SOFT)])
    with moving(m, .7):
        limb(m, [(0, .5, 20), (0, .5, 34), (0, 0, 48), (0, -.5, 62), (0, -1, 76), (0, -1, 90), (0, -1, 102)], [3, 2.6, 2.2, 1.9, 1.6, 1.4, 1.2], [wine, pale, wine, pale, wine, pale], 5)
        for s in (-1, 1):
            blade(m, [((0, -1, 88), (0, -1, 114), 1.4), ((s * 7, -1, 98), (s * 7, -1, 112), 1), ((s * 14, 0, 111), (s * 13, 0, 114), .2)], UP, [rose, (amber, SOFT)])
        blade(m, [((0, -1, 90), (0, -1, 108), 1), ((0, 9, 104), (0, 8, 110), .2)], X, rose)
    facts(m, tail=26, wing=5, floats=True)


# --- The volcano ---------------------------------------------------------------
def volcano_giant(m):
    """A heavy walker under plates of crust, with lava in the gaps between them and three
    small craters on its back."""
    crust, crust2, plate, plate2, ember, lava, hot, horn = "211f27", "35313c", "6b6470", "4d4852", "d9300a", "ff6814", "ffc23c", "8d8590"
    shape = [(-28, 24, 11, 10), (-19, 27, 18, 16), (-5, 29, 22.5, 20), (11, 29, 22, 19.5), (25, 26, 17, 15.5), (36, 23, 10, 10)]
    # Every joint of the shape becomes a gap with lava in it.
    spine, looks = [], []
    for i, (z, y, w, h) in enumerate(shape):
        if 0 < i < len(shape) - 1:
            spine += [(z - 1.9, y, w, h), (z - 1.1, y, w * .92, h * .92), (z + 1.1, y, w * .92, h * .92), (z + 1.9, y, w, h)]
            looks += ["plate", "edge", "gap", "edge"]
        else:
            spine.append((z, y, w, h))
            looks.append("plate")
    looks = looks[1:]
    jag = [m.rng.uniform(-3, 3) for _ in range(12)]

    def paint(i, u, j):
        if looks[i] == "gap":
            return (lava, GLOW)
        if looks[i] == "edge":
            return (ember, SOFT)
        if u < -.8:
            return (ember, SOFT)
        return (plate if (i // 4 + j) % 2 else plate2) if u > .4 else crust2 if u > -.4 else crust
    body(m, spine, paint, 12, lambda i, j, p: p + Vector((0, 0, jag[j] if 0 < i < len(spine) - 1 else 0)))
    for x, y, z, r, h in ((-3, 45, -10, 12, 12), (3, 44, 6, 15, 18), (-3, 38, 22, 10, 10)):
        m.lathe([(r, y - 5), (r * .62, y + h * .45), (r * .34, y + h * .86), (r * .3, y + h)], 7, [plate2, crust2, lava], x, z, [PLAIN, PLAIN, GLOW], cap_color=hot, cap_kind=GLOW, rough=.16)
    # Legs like pillars, with a glowing knee and three blunt claws.
    for s in (-1, 1):
        for i, z in enumerate((-15, 22)):
            with moving(m, (.1, .4)[i] if s > 0 else (.3, .2)[i]):
                limb(m, [(s * 11, 30, z), (s * 18, 19, z), (s * 20, 14.6, z), (s * 20, 12.4, z), (s * 21, 0, z - 1)], [10, 9.5, 8.2, 8.2, 9.6], lambda i, j: (lava, GLOW) if i == 2 else crust2 if i == 1 else plate2 if i == 0 else crust, 7)
                for t in (-6, 0, 6):
                    limb(m, [(s * 21 + t, 3.4, z - 7), (s * 21 + t * 1.25, .6, z - 14)], [3, .8], horn, 4)
    with moving(m, .6):
        head = [(-60, 14, 6, 4), (-55, 16, 9.5, 7), (-44, 19, 11.5, 9), (-34, 23, 11, 10), (-20, 26, 10, 10)]
        body(m, head, lambda i, u, j: (hot, GLOW) if i < 2 and -.6 < u < -.3 else plate if u > .8 else plate2 if u > .3 else crust2 if u > -.3 else crust, 10, first=crust2)
        for s in (-1, 1):
            ball(m, s * 9.4, 22.5, -47, 2.3, hot)
            # A fork on its nose, hot at the ends, and tusks at the corners of the jaw.
            limb(m, [(s * 2, 18, -51), (s * 5, 28, -57), (s * 12, 36, -61), (s * 15, 45, -59)], [5.4, 5, 4, .5], lambda i, j: (lava, GLOW) if i == 2 else horn if i else plate2, 6, .7, side=X)
            limb(m, [(s * 8, 14, -46), (s * 16, 11, -53), (s * 17, 17, -61)], [3.2, 2.4, .3], [plate2, horn], 5)
            # Plates that stand out over the neck.
            blade(m, [((s * 5, 31, -36), (s * 5, 33, -24), 2), ((s * 15, 33, -34), (s * 16, 36, -23), 1.6), ((s * 21, 27, -30), (s * 21, 28, -24), .4)], UP, [plate, plate2])
    with moving(m, .7):
        limb(m, [(0, 24, 28), (0, 20, 38), (0, 15, 47)], [8.5, 5.5, 4], [crust2, crust], 7)
        m.rock(0, 14, 52, 8, 6.5, 8, plate2, plate, 1, .2)
        limb(m, [(0, 18.4, 41.2), (0, 17.6, 42.6)], [5.6, 5.4], lava, 7, 1.0, GLOW)
    facts(m, hip=28, neck=(25, -24), tail=31, size=.8)


# --- The dunes ------------------------------------------------------------------
def dunes_giant(m):
    """A long swimmer of the sand, bent to the arc of its own leap. Its head is a flat spade
    that parts the sand, each ring of armour carries a plate, and it ends in a fan."""
    dark, rust, cream, turq, deep, glow = "5a2218", "b4512c", "fbf0d6", "20a89c", "12605c", "3ff2de"
    long, bend = 220.0, 125.0
    half = long / bend / 2

    def at(s, up=0.0, x=0.0):
        """So many metres behind the nose, this high over the middle of the body."""
        a = s / bend - half
        return Vector((x, math.cos(a) * (bend + up), math.sin(a) * (bend + up)))

    def thick(s):
        t = (s - 34) / (long - 34)
        return 13.0 * (1 - t) ** .75 * (.86 + .5 * t) + 1.4 if s > 34 else 12.6

    with moving(m, .7):
        # Rings of armour that open towards the tail.
        count, start, end = 13, 32.0, 206.0
        cuts = [start + (end - start) * (i / count) ** .93 for i in range(count + 1)]
        rows, looks = [], []
        for i in range(count):
            for s, k in ((cuts[i], .8), (cuts[i + 1] - .6, 1.04)):
                r = thick(s) * k
                rows.append([at(s, math.sin(a) * r, math.cos(a) * r * 1.08) for j in range(8) for a in [math.tau * (j + .5) / 8]])
            looks += [(dark, rust, cream if i % 4 == 2 else dark)[0 if i % 2 == 0 else 1], turq if i % 2 else deep]
            if i % 4 == 2:
                looks[-2] = cream
        skin(m, rows, lambda i, j: looks[i])
        for i in range(count):
            a, b, r = cuts[i], cuts[i + 1], thick(cuts[i] + 3)
            tall = r * (1.5 if i % 2 == 0 else 1.05) + 2
            blade(m, [(at(a + 1, r * .5), at(b + 1, r * .5), 1.5), (at(a + (b - a) * .7, r + tall * .6), at(b + 2, r + tall * .5), 1.0), (at(b + 3, r + tall), at(b + 4.5, r + tall * .97), .2)], X, [turq, turq] if i % 2 == 0 else [rust, cream])
            if i % 2 == 0:
                for side in (-1, 1):
                    middle = a + (b - a) * .55
                    spot(m, at(middle, r * .12, side * r * 1.0), Vector((side, 0, 0)), 2.6 - i * .1, glow)
        # The spade: an upper half that reaches further than the jaw under it.
        def slice_of(s, w, top, low, n=8):
            return [at(s, (top if math.sin(a) > 0 else -low) * abs(math.sin(a)) ** .8, math.cos(a) * w) for j in range(n) for a in [math.tau * (j + .5) / n]]
        skin(m, [slice_of(0, 6, 1.0, -.2), slice_of(8, 17, 4.5, -.4), slice_of(20, 23, 9, 0), slice_of(30, 17, 11, 6), slice_of(40, 10, 9, 9)],
            lambda i, j: (turq if i == 0 else rust if i != 2 else cream) if j < 3 else dark, first=turq)
        skin(m, [slice_of(6, 7, -2.6, 3.8), slice_of(16, 15, -1.6, 7), slice_of(29, 14, 0, 10.5), slice_of(40, 9, 4, 10)], lambda i, j: dark if j < 3 else (rust, turq, rust)[i])
        for side in (-1, 1):
            for s, x, up, r in ((13, 16, 5.2, 2.4), (21, 19, 6.6, 1.8)):
                p = at(s, up, side * x)
                ball(m, p.x, p.y, p.z, r, glow)
            # Swept horns behind the corners of the head, and two pairs of flat fins.
            limb(m, [at(24, 4, side * 17), at(34, 8, side * 27), at(50, 10, side * 31), at(62, 14, side * 30)], [4, 3.2, 2, .3], [dark, cream, cream], 5)
            for s, reach in ((60, 34), (118, 22)):
                r = thick(s)
                blade(m, [(at(s - 5, -2, side * r * .5), at(s + 13, -2, side * r * .5), 1.8), (at(s + 3, -3, side * (r + reach * .5)), at(s + 18, -3, side * (r + reach * .45)), 1.2), (at(s + 19, -6, side * (r + reach)), at(s + 22, -6, side * (r + reach)), .2)], UP, [rust, turq])
            blade(m, [(at(200, 0, 0), at(212, 0, 0), 1.4), (at(210, 0, side * 10), at(221, 0, side * 8), 1), (at(222, 0, side * 19), at(224, 0, side * 18), .2)], UP, [rust, turq])
        blade(m, [(at(200, 0), at(212, 0), 1.4), (at(209, 10), at(220, 8), 1), (at(221, 18), at(223, 17), .2)], X, [rust, turq])
    facts(m, tail=at(26).z, floats=True, arc=(0, 0, bend))


# --- Above the clouds -------------------------------------------------------------
def clouds_giant(m):
    """A floating animal that hangs under three bladders of gas on its own back, with small
    fins to steer and streamers that trail below and behind."""
    skin1, skin2, belly, low, mid, high, lamp, tip = "2f3a78", "46549c", "ffe6d3", "ff7a2b", "f0403c", "a8245c", "ffd98a", "ff4230"
    spine = [(-90, -9, 3.5, 2.5), (-86, -8, 8, 6), (-75, -5, 11.5, 9.5), (-58, -2, 13, 11.5), (-34, 0, 14, 12.5), (-6, 0, 13, 11.5), (18, -2, 10, 9), (38, -8, 7, 6.5), (54, -17, 4.5, 4.5), (64, -28, 2, 2)]

    def bladder(z, y, r, tall, long, lean):
        """Ribbed and round, narrow where it grows out of the back."""
        rings = []
        for up, k, wave in ((0, .42, 0), (.2, .84, .09), (.46, 1, .1), (.72, .84, .08), (.9, .5, .03), (1, .12, 0)):
            rings.append([Vector((math.cos(a) * r * k * rib, y + tall * (up + (wave if j % 2 else -wave)), z + lean * up * up + math.sin(a) * long * k * rib)) for j in range(12) for a in [math.tau * (j + .5) / 12] for rib in [1.07 if j % 2 else .92]])
        skin(m, rings, lambda i, j: (skin2, low, mid, high, high)[i])

    with moving(m, .7):
        body(m, spine, lambda i, u, j: skin1 if u > .3 else belly if u < -.3 else skin2, first=belly)
        bladder(-36, 5, 20, 46, 21, 14)
        bladder(-1, 5, 16.5, 38, 17.5, 14)
        bladder(27, 0, 11, 26, 11.5, 11)
        for s in (0, 180):
            for z in (-48, -34, -20, -6, 8, 21):
                p, out = on(spine, z, s)
                spot(m, p, out, 2.6, lamp)
        # Streamers: flat ribbons from the belly, longer towards the tail.
        for s in (-1, 1):
            for x, y, z, drop, trail in ((8, -7, -16, 32, 62), (6, -7, 10, 27, 74), (1.5, -24, 60, 14, 34)):
                limb(m, [(s * x, y, z), (s * (x + 3), y - drop * .5, z + trail * .22), (s * (x + 5), y - drop * .9, z + trail * .5), (s * (x + 3), y - drop * .85, z + trail * .78), (s * (x + 6), y - drop, z + trail)],
                    [2, 3.4, 3.2, 2.6, .2], [skin2, low, tip, high], 4, .3, side=X)
    for s in (-1, 1):
        ball(m, s * 11, -3, -76, 3.4, "151a3a", PLAIN)
        ball(m, s * 12.8, -2.8, -77, 2.3, lamp)
        limb(m, [(s * 5, -12, -86), (s * 8, -22, -86), (s * 9, -30, -78)], [1.5, 1.2, .2], [skin2, tip], 4)
        with moving(m, .5):
            blade(m, [((s * 5, -4, -58), (s * 5, -4, -38), 2.2), ((s * 22, -6, -54), (s * 24, -7, -34), 1.6), ((s * 38, -10, -38), (s * 38, -10, -29), .3)], UP, [skin2, low])
    facts(m, tail=-20, wing=12, floats=True, split=True)


# --- The acid rain ------------------------------------------------------------------
def toxic_giant(m):
    """A slow soft crawler with a frilled foot, eyes on stalks and a row of sacs on its back
    that shine through."""
    back, side, frill, frill2, collar, acid, acid2, dark = "4a1f2e", "8a3a36", "e8d9a0", "c4a22c", "33141f", "6cff2e", "c8ff50", "1c0f14"
    spine = [(-40, 11, 7, 9), (-32, 11.5, 12, 11.5), (-20, 12.5, 15, 13), (-6, 13, 16.5, 14), (10, 12.5, 16, 13), (24, 10.5, 13.5, 11), (36, 7.5, 9.5, 8), (47, 4.5, 5, 5), (56, 2, 1.2, 2)]
    flat = lambda i, j, p: Vector((p.x, max(p.y, 0), p.z))
    with moving(m, .7):
        body(m, spine, lambda i, u, j: back if u > .5 else side if u > -.5 else frill2, 10, flat)
        # The frill goes in and out all along the foot.
        for s in (-1, 1):
            edge = []
            for i, z in enumerate((-38, -31, -24, -17, -10, -3, 4, 11, 18, 25, 32, 39, 46, 54)):
                w = on(spine, z, 0, 1)[0].x
                edge.append(((s * w * .8, 6.5 if z < 30 else 3.5, z), (s * (w + (7.5 if i % 2 else 3.5) * (1 if z < 40 else .6)), .4 + (2.4 if i % 2 else 0), z + 1), 1.3))
            blade(m, edge, UP, lambda i, j: frill if i % 2 else frill2)
        for z, r in ((-25, 6.4), (-10.5, 8), (6.5, 8.6), (22, 7), (34.5, 5.2), (43.5, 3.4)):
            p = on(spine, z, 90, 1)[0]
            m.lathe([(r * 1.05, p.y - 5), (r * .9, p.y + r * .05), (r * 1.0, p.y + r * .55), (r * .8, p.y + r * 1.15), (r * .4, p.y + r * 1.5)], 8, [collar, acid, acid, acid2], 0, z, [PLAIN, SOFT, GLOW, GLOW], cap_color=acid2, cap_kind=GLOW)
        for z, r in ((-18, 3), (-3, 3.4), (12, 3.2), (26, 2.6)):
            for a in (32, 148):
                p, out = on(spine, z, a)
                spot(m, p, out, r, acid, SOFT, 6)
    with moving(m, .6):
        # The head is lifted, with a pale face, feelers and two pairs of eyes on stalks.
        head = [(-60, 17, 4.5, 4), (-56, 17.5, 8.5, 7.5), (-48, 16.5, 10.5, 9.5), (-38, 14, 10.5, 10.5), (-26, 12, 9, 9)]
        body(m, head, lambda i, u, j: back if u > .5 else side if u > -.3 else frill2, 8, first=dark)
        for s in (-1, 1):
            limb(m, [(s * 5, 22, -52), (s * 9, 33, -56), (s * 13, 41, -63)], [2.5, 1.7, 1.5], [side, side], 5)
            ball(m, s * 13.4, 42.5, -64.5, 3.3, acid2)
            limb(m, [(s * 4.5, 22, -56), (s * 5, 28, -64), (s * 6, 30, -71)], [1.8, 1.2, 1], [side, side], 5)
            ball(m, s * 6.2, 30.6, -72.4, 2.1, acid2)
            limb(m, [(s * 5, 14, -57), (s * 9, 8, -65), (s * 12, 5, -68)], [2.2, 1.6, .4], [frill2, frill], 5)
    facts(m, neck=(12, -32), tail=2, split=True, size=.77)


# --- The glowing forest ---------------------------------------------------------------
def glow_giant(m):
    """A slender walker of the night wood, lines of light down its legs and flanks, under a
    crown of shining leaves as wide as it is long."""
    night, dusk, line, crown, crown2, core = "22186a", "3526a0", "2ff0ff", "ff36d2", "ffb0f2", "e8ffff"
    spine = [(-15, 45, 3.5, 5), (-9, 44, 5.8, 8), (2, 42, 5.4, 6.8), (12, 41, 5.4, 6.6), (18, 41, 2.6, 4)]
    body(m, spine, lambda i, u, j: (line, GLOW) if u == 0 and 0 < i < 3 else dusk if u > 0 else night, 10)
    for s in (-1, 1):
        for i, z in enumerate((-10, 13)):
            with moving(m, (.1, .4)[i] if s > 0 else (.3, .2)[i]):
                knee = (-13, 17)[i]
                shine = 0 if s > 0 else 2
                limb(m, [(s * 3.2, 43, z), (s * 5, 33, z + (1 if i else -1)), (s * 5.4, 21, knee), (s * 5.4, 19, knee), (s * 5.6, 4, z - (1 if i else 0)), (s * 5.6, 0, z - 2)],
                    [4.4, 3.2, 1.9, 1.9, 1.2, 2.2], lambda i, j: (line, GLOW) if i == 2 or i == 4 else dusk if i == 0 else night, 5)
                # The line down the outside of the leg.
                limb(m, [(s * 7.4, 37, z), (s * 7.5, 30, z + (.6 if i else -.6)), (s * 7.0, 21, knee)], [.35, .9, .7], line, 4, .6, GLOW, side=(0, 0, 1))
    with moving(m, .6):
        limb(m, [(0, 43, -9), (0, 50, -16), (0, 57, -20), (0, 62, -22)], [5.2, 3.3, 2.4, 2.4], [dusk, night, dusk], 6)
        for s in (-1, 1):
            limb(m, [(s * 3.8, 45.5, -14), (s * 2.9, 52, -18), (s * 2.3, 58, -21)], [.4, .9, .5], line, 4, .6, GLOW, side=(0, 0, 1))
        head = [(-39, 56.5, 1.3, 1.3), (-33, 59, 2, 2), (-26, 62.5, 3.2, 3.4), (-19, 64, 2, 2.4)]
        body(m, head, lambda i, u, j: dusk if u > 0 else night, 6, first=(line, GLOW))
        for s in (-1, 1):
            ball(m, s * 3, 63.2, -27.4, 1.2, core)
            # The crown: a beam to each side that carries leaves, small near the head.
            beam = [(s * 1.5, 65, -23), (s * 7, 70, -21), (s * 14, 73, -19), (s * 21, 74, -17), (s * 27, 72.5, -16)]
            limb(m, beam, [1.6, 1.4, 1.2, 1, .7], core, 5, 1.0, GLOW)
            for k, (dx, dy, dz, w) in enumerate(((-3.5, 14, 3, 2.8), (0, 18, -3, 3.6), (4, 19, 3, 3.8), (8, 14, -2, 3.5), (11, 6, 2, 3.0))):
                p = Vector(beam[k])
                q = p + Vector((s * dx, dy, dz))
                limb(m, [p, p.lerp(q, .6), q], [.8, w, .1], [crown, crown2], 4, .35, GLOW, side=X if abs(dx) < 9 else UP)
        limb(m, [(0, 65, -23), (0, 76, -22), (0, 85, -21)], [.9, 3, .1], [crown, crown2], 4, .35, GLOW, side=X)
    with moving(m, .7):
        limb(m, [(0, 42, 15), (0, 39, 24), (0, 31, 31), (0, 26, 40)], [2.2, 1.3, 1, .8], [dusk, night, night], 5)
        limb(m, [(0, 26.5, 39), (0, 25, 45), (0, 27, 52)], [.8, 2.6, .1], [crown, crown2], 4, .4, GLOW)
    facts(m, hip=42, neck=(44, -12), tail=18, size=.9)


# --- The ice moon -----------------------------------------------------------------------
def icemoon_giant(m):
    """A shaggy walker with the ice of a hundred winters on its back and a pair of horns that
    sweep down and forwards like a plough."""
    fur, fur2, tufts, ice, snow, blue, core, horn, horn2, warm = "6e3430", "9a4e38", "c47a4c", "b4dcf2", "f2f8ff", "6fb4e2", "74f7e6", "ffe2ae", "d9a868", "ffa43a"
    spine = [(-27, 27, 9, 10), (-17, 31, 15, 15.5), (-3, 30, 17, 15.5), (12, 27, 15.5, 13.5), (24, 24, 12, 11.5), (32, 22, 6, 7)]
    body(m, spine, lambda i, u, j: snow if u > .9 else ice if u > .5 else fur2 if u > -.3 else fur, 10)
    # Ice that has grown out of its back.
    for x, z, h, r, lx, lz, c in ((0, -14, 21, 5.5, -3, 3, blue), (-7, -6, 15, 4.5, -7, 2, ice), (7, -3, 17, 4.6, 8, 4, core), (1, 6, 18, 5.2, 1, 7, ice), (-6, 13, 11, 3.8, -5, 5, blue), (5, 19, 11, 3.8, 4, 6, core)):
        y = on(spine, z, 90 - math.degrees(math.atan2(x, 14)))[0].y - 3
        m.crystal((x, y, z), (x + lx, y + h, z + lz), r, c, 5, SOFT if c == core else PLAIN)
    # Long fur hangs down its sides in points, two rows of it.
    for s in (-1, 1):
        for i in range(9):
            z = -22 + i * 6.2
            p = on(spine, z, -8)[0]
            drop = (20, 16)[i % 2] - abs(i - 4) * .7
            limb(m, [(s * p.x * .92, p.y + 5, z), (s * (p.x + 1.6), p.y - drop * .4, z + .6), (s * (p.x + .4), p.y - drop, z + 2)], [3, 4.2, .3], [fur2, tufts if i % 2 else fur2], 4, .6, side=(0, 0, 1))
        for i, z in enumerate((-14, 19)):
            with moving(m, (.1, .4)[i] if s > 0 else (.3, .2)[i]):
                limb(m, [(s * 8, 28, z), (s * 10, 15, z), (s * 10.5, 5, z), (s * 10.5, 0, z - 1)], [7, 5.6, 5, 6.4], [fur, fur, fur2], 6)
    with moving(m, .6):
        head = [(-47, 13, 4.5, 4), (-42, 16, 6.5, 6.5), (-34, 21, 8.5, 9.5), (-24, 26, 9, 10.5), (-15, 28, 8, 8)]
        body(m, head, lambda i, u, j: (snow if i > 1 else fur2) if u > .8 else fur2 if u > 0 else fur, 8, first="2a1420")
        for s in (-1, 1):
            ball(m, s * 7, 20.5, -38.5, 1.7, warm)
            limb(m, [(s * 5, 28, -29), (s * 15, 30, -30), (s * 23, 23, -35), (s * 25, 12, -44), (s * 20, 5.5, -55), (s * 11, 7, -64), (s * 5, 12, -69)],
                [4.4, 4.2, 3.8, 3.2, 2.5, 1.7, .3], [horn2, horn, horn, horn, horn, snow], 6)
            limb(m, [(s * 3, 12, -41), (s * 3.4, 5, -40), (s * 2.4, 1.5, -39)], [2.4, 2.8, .3], [fur2, tufts], 4)
        limb(m, [(0, 11, -43), (0, 4, -42), (0, 0, -41)], [2.6, 3, .3], [fur2, tufts], 4)
    with moving(m, .7):
        limb(m, [(0, 25, 28), (0, 19, 36), (0, 9, 38)], [3.6, 4, .4], [fur2, tufts], 5)
    facts(m, hip=27, neck=(27, -22), tail=30, size=.7)


GIANTS = [reef_giant, swamp_giant, gorge_giant, volcano_giant, dunes_giant, clouds_giant, toxic_giant, glow_giant, icemoon_giant]


# --- Pictures ----------------------------------------------------------------------------
def posed(name, out):
    """A copy with every part moved about as far as the game will, to see if gaps open."""
    data = bpy.data.objects[name].data.copy()
    got, part = FACTS[name], {}
    for loop, uv in zip(data.loops, data.uv_layers[0].data):
        part[loop.vertex_index] = round(uv.uv.y, 2)
    for v in data.vertices:
        x, y, z = v.co.x, v.co.z, -v.co.y
        p = part[v.index]
        if p in (.1, .2, .3, .4):
            z += (got["hip"] - y) * (.3 if p < .25 else -.3)
        elif p == .5:
            y += max(abs(x) - got["wing"], 0) * .4
        elif p == .6:
            ny, nz = got["neck"]
            c, s = math.cos(.14), math.sin(.14)
            y, z = ny + (y - ny) * c + (z - nz) * s, nz + (z - nz) * c - (y - ny) * s
        elif p == .7:
            x += max(z - got["tail"], 0) ** 1.4 / got["length"] ** .4 * .35
        v.co = (x, -z, y)
    made = bpy.data.objects.new(name + "_posed", data)
    bpy.context.scene.collection.objects.link(made)
    return made


def views(folder):
    """Every giant under the sky of its world: from the side, from the front, and posed."""
    import numpy
    scene = bpy.context.scene
    for made in list(bpy.data.objects):
        if made.name in FACTS:
            made.scale, made.location, made.hide_render = (1, 1, 1), (0, 0, 0), True
        else:
            bpy.data.objects.remove(made)
    scene.view_settings.view_transform = "Standard"
    camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    camera.data.clip_end, camera.data.angle = 20000, math.radians(38)
    sun = bpy.data.objects.new("Day", bpy.data.lights.new("Day", "SUN"))
    sun.rotation_euler = (math.radians(50), 0, math.radians(62))
    for made in (camera, sun):
        scene.collection.objects.link(made)
    scene.camera = camera
    bpy.ops.mesh.primitive_plane_add(size=30000, location=(0, 0, 0))
    ground = bpy.context.object
    floor = bpy.data.materials.new("Land")
    floor.use_nodes = True
    ground.data.materials.append(floor)
    land = next(n for n in floor.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    tint, land.inputs["Roughness"].default_value, land.inputs["Specular IOR Level"].default_value = land.inputs["Base Color"], 1.0, 0.0
    sky = bpy.data.worlds.new("Dome")
    sky.use_nodes = True
    nodes, links = sky.node_tree.nodes, sky.node_tree.links
    where, split, ramp = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeValToRGB")
    links.new(where.outputs["Generated"], split.inputs[0])
    links.new(split.outputs[2], ramp.inputs[0])
    links.new(ramp.outputs[0], nodes["Background"].inputs[0])
    # The land and the animal are lit by a paler sky than the one that is seen.
    seen, pick, pale = nodes.new("ShaderNodeLightPath"), nodes.new("ShaderNodeMixShader"), nodes.new("ShaderNodeBackground")
    links.new(seen.outputs["Is Camera Ray"], pick.inputs[0])
    links.new(pale.outputs[0], pick.inputs[1])
    links.new(nodes["Background"].outputs[0], pick.inputs[2])
    links.new(pick.outputs[0], next(n for n in nodes if n.type == "OUTPUT_WORLD").inputs["Surface"])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .0, .6
    scene.world = sky
    wide, high = 640, 400
    scene.render.resolution_x, scene.render.resolution_y = wide, high
    names = [g.__name__ for g in GIANTS]
    for sheet in range(3):
        page = numpy.zeros((high * 3, wide * 3, 4), dtype=numpy.float32)
        for row, name in enumerate(names[sheet * 3:sheet * 3 + 3]):
            look = json.load(open(os.path.join(HERE, "..", "worlds", name.split("_")[0] + ".json"), encoding="utf-8"))
            ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = rgb(look["look"]["clear"][1]), rgb(look["look"]["clear"][0])
            tint.default_value = rgb(look["ground"]["flat"])
            sun.data.energy = 1.2 + look["look"]["bright"]
            pale.inputs[0].default_value = tuple(.35 + .4 * c for c in rgb(look["look"]["clear"][1])[:3]) + (1,)
            got = FACTS[name]
            made = bpy.data.objects[name]
            low = min(v.co.z for v in made.data.vertices)
            floats = low < -5
            ground.location.z = low - 200 if floats else 0
            wides = [v.co.x for v in made.data.vertices]
            size = max(got["length"], got["height"] * 1.5, max(wides) - min(wides))
            middle = Vector((0, 0, low + got["height"] / 2))
            moved = posed(name, folder)
            for column, (show, turn, up) in enumerate(((made, 90, 4), (made, 38, -20 if floats else 7), (moved, 140, 24))):
                for thing in (made, moved):
                    thing.hide_render = thing != show
                # Blender's y is the game's -z, so the nose points to +y.
                a, b = math.radians(90 - turn), math.radians(up)
                away = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
                camera.location = middle + away * size * 1.8
                camera.location.z = max(camera.location.z, ground.location.z + 4)
                camera.rotation_euler = (middle - camera.location).to_track_quat("-Z", "Y").to_euler()
                scene.render.filepath = os.path.join(folder, "_one.png")
                bpy.ops.render.render(write_still=True)
                shot = bpy.data.images.load(scene.render.filepath)
                pixels = numpy.empty(wide * high * 4, dtype=numpy.float32)
                shot.pixels.foreach_get(pixels)
                page[(2 - row) * high:(3 - row) * high, column * wide:(column + 1) * wide] = pixels.reshape(high, wide, 4)
                bpy.data.images.remove(shot)
            made.hide_render = moved.hide_render = True
        picture = bpy.data.images.new("Page", wide * 3, high * 3)
        picture.pixels.foreach_set(page.ravel())
        picture.filepath_raw, picture.file_format = os.path.join(folder, "giants_views_%d.png" % (sheet + 1)), "PNG"
        picture.save()
    os.remove(os.path.join(folder, "_one.png"))


run("giants", GIANTS)
if ARGS:
    with open(os.path.join(HERE, "giants.json"), "w", encoding="utf-8") as out:
        out.write("{\n" + ",\n".join('  "%s": %s' % (name, json.dumps(got)) for name, got in FACTS.items()) + "\n}\n")
if len(ARGS) > 1:
    views(ARGS[1])
    print("PICTURES views")
