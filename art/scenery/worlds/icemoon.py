"""Ice moon: a frozen moon under an aurora, around a lake that cracks. Pressure ridges, tipped
shelf blocks, glacier seracs, an ice arch, a cave, a geyser, a ship frozen in and a research
outpost with warm lights.
  blender -b --factory-startup -P art/scenery/worlds/icemoon.py -- <folder for the .glb> [<folder for pictures>]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Blue-white ice, turquoise depths, dark rock, warm orange lights.
SNOW, ICE, BLUE = "e6f1fa", "b4dcf2", "6fb4e2"
DEEP, ABYSS, CORE = "20b9b2", "0c5f72", "74f7e6"
ROCK, ROCK2 = "262b37", "3a4253"
PLUME, PLUME2 = "dcf5ff", "8fdcff"
WARM, LAMP, ORANGE = "ffa43a", "ff5626", "e2672a"
PANEL, PANEL2, STEEL = "d3dee9", "a3b4c6", "46505f"
HULL, KEEL, DECK, CABIN, DARK = "b8442c", "5c2622", "566170", "d5dfe9", "1b2230"


def place(x=0.0, y=0.0, z=0.0, turn=0.0, pitch=0.0, roll=0.0):
    """Where a part goes: tipped sideways (roll, about z), then forward (pitch, about x), then turned."""
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, "Y") @ Matrix.Rotation(pitch, 4, "X") @ Matrix.Rotation(roll, 4, "Z")


def painted(m, faces, paint):
    """Paints faces once it is known which way they look. faces: (face, what it is, ...), and
    paint(face, what it is, ...) gives a colour, or a colour and a kind."""
    bmesh.ops.recalc_face_normals(m.bm, faces=[f[0] for f in faces])
    done = []
    for face, *what in faces:
        face.normal_update()
        got = paint(face, *what)
        done.append((face,) + (got if isinstance(got, tuple) else (got, PLAIN)))
    m.finish_faces(done)


def skin(m, rings, paint):
    """Like Model.shape, but with paint(face, band, side). The caps are band -1 and the last
    band, with side -1."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, faces = len(rows[0]), []
    for i in range(len(rows) - 1):
        for j in range(n):
            faces.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])), i, j))
    faces += [(m.bm.faces.new(rows[0]), -1, -1), (m.bm.faces.new(rows[-1]), len(rows) - 1, -1)]
    painted(m, faces, paint)


def chip(m, r, n=5, rough=.18, rz=None, turn=0.0):
    """An uneven outline (x, z) for a plate or a block."""
    return [(math.cos(a) * r * k, math.sin(a) * (rz or r) * k) for i in range(n) for a in [turn + math.tau * (i + .5) / n] for k in [1 + m.rng.uniform(-rough, rough)]]


def slab(m, at, outline, levels, colors, top=SNOW, bottom=DEEP, kind=PLAIN):
    """A plate or a block: an outline pulled up through levels of (height, how much narrower),
    then put in place by at."""
    def paint(face, i, j):
        return ((bottom if i < 0 else top) if j < 0 else colors[min(i, len(colors) - 1)], kind)
    skin(m, [[at @ Vector((x * k, y, z * k)) for x, z in outline] for y, k in levels], paint)


def block(m, at, r, h, n=4, rz=None):
    """A thick piece of shelf ice in its layers: turquoise below, blue, pale, snow on top."""
    slab(m, at, chip(m, r, n, .12, rz), [(-h / 2, .94), (-h * .2, 1), (h * .2, 1), (h / 2, .96)], [DEEP, BLUE, ICE])


def crate(m, at, x, y, z, w, h, d, color, kind=PLAIN, top=1.0, cap=None):
    """A box like Model.box, put in place by at."""
    slab(m, at @ Matrix.Translation((x, y, z)), [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], [(0, 1), (h, top)], [color], cap or color, color, kind)


def berg(m, x, z, r, h, turn=0.0, lean=(0, 0), taper=.8, slant=(0, 0), n=4, colors=None, foot=-12.0):
    """A great block of glacier ice with a slanted top: turquoise at the foot, then blue, then pale."""
    uneven = [m.rng.uniform(.86, 1.14) for _ in range(n)]
    def ring(y, k, tilt):
        points = []
        for j in range(n):
            a = turn + math.tau * (j + .5) / n
            px, pz, up = math.cos(a) * r * k * uneven[j], math.sin(a) * r * k * uneven[j], max(y, 0) / h
            points.append(Vector((x + px + lean[0] * up, y + (px * slant[0] + pz * slant[1]) * tilt, z + pz + lean[1] * up)))
        return points
    m.shape([ring(foot, 1.04, 0), ring(h * m.rng.uniform(.2, .36), 1, .3), ring(h * m.rng.uniform(.64, .78), (1 + taper) / 2, .7), ring(h, taper, 1)], colors or [DEEP, BLUE, ICE], cap_color=SNOW)


def arch(m, hole, body, z0, z1, paint, steps=12, mid=.5, power=.6, wobble=1.5, base=-10.0, narrow=0.0, bulge=0.0):
    """An arch standing across x, from z0 to z1. hole and body: half the width and the height of
    the hole through it and of all of it. power under 1 makes the outside squarer. Each ring
    has six points, so paint gets these sides: 0 and 4 the walls next to the hole (at z0 and
    z1), 1 and 3 the walls next to the outside, 2 the outside, 5 the hole."""
    rings = []
    for i in range(steps + 1):
        t = math.pi * i / steps
        c, s = math.cos(t), max(math.sin(t), 0.0)
        jig = [m.rng.uniform(-wobble, wobble) * (0 < i < steps) for _ in range(4)]
        inner = Vector((hole[0] * c + jig[0], base + hole[1] * s + jig[1], 0))
        outer = Vector((body[0] * math.copysign(abs(c) ** power, c) + jig[2], base + body[1] * s ** power + jig[3], 0))
        middle = inner.lerp(outer, mid)
        half, centre = (z1 - z0) / 2, (z0 + z1) / 2
        thin = half * (1 - narrow * s)
        rings.append([Vector((p.x, p.y, centre + side * k)) for side, parts in ((-1, ((inner, half), (middle, half + bulge), (outer, thin))), (1, ((outer, thin), (middle, half + bulge), (inner, half)))) for p, k in parts])
    skin(m, rings, paint)


def tunnel(m, slices, paint):
    """A hump with a hole into it. slices: from the front to the back, each (points of the
    outside, points of the hole), both from the right foot over the top to the left foot.
    paint(face, part, slice, step), where part is "out", "in", "front", "back" or "foot"."""
    rows = [([m.bm.verts.new(p) for p in out], [m.bm.verts.new(p) for p in hole]) for out, hole in slices]
    n, faces = len(rows[0][0]), []
    for s in range(len(rows) - 1):
        (a, b), (c, d) = rows[s], rows[s + 1]
        for i in range(n - 1):
            faces.append((m.bm.faces.new((a[i], a[i + 1], c[i + 1], c[i])), "out", s, i))
            faces.append((m.bm.faces.new((b[i], b[i + 1], d[i + 1], d[i])), "in", s, i))
        for i in (0, n - 1):
            faces.append((m.bm.faces.new((a[i], b[i], d[i], c[i])), "foot", s, i))
    for part, (a, b) in (("front", rows[0]), ("back", rows[-1])):
        for i in range(n - 1):
            faces.append((m.bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])), part, 0, i))
    painted(m, faces, paint)


def icicles(m, hang, z, r=3.0, color=ICE):
    """Cones hanging from points (x, y, how long)."""
    for x, y, long in hang:
        at = z + m.rng.uniform(-.3, .3) * r * 2
        m.tube((x, y + r, at), (x, y - long, at), r, color, 5, .3)


# --- Small things, in numbers ------------------------------------------------
def pressure_ridge(m):
    """Lake ice pushed up into a line of shards that lean on each other."""
    m.shape([m.ring(0, 0, -6, 24, 9, rz=8, rough=.1), m.ring(0, 0, 1.2, 20, 9, rz=5, rough=.1), m.ring(0, 0, 3, 13, 9, rz=2)], [ICE, SNOW])
    for i in range(9):
        side = 1 if i % 2 else -1
        r = m.rng.uniform(8, 12.5) * (1 - abs(i - 4) * .07)
        shard = [(-.75, .55), (.75, .55), (m.rng.uniform(.45, .7), m.rng.uniform(-.55, -.25)), (m.rng.uniform(-.25, .25), -1.15), (-m.rng.uniform(.45, .7), m.rng.uniform(-.55, -.25))]
        at = place(-18 + i * 4.5 + m.rng.uniform(-1, 1), r * .45, side * 1.2, m.rng.uniform(-.5, .5), side * math.radians(m.rng.uniform(62, 80)), m.rng.uniform(-.25, .25))
        slab(m, at, [(x * r, z * r * side) for x, z in shard], [(-1.4, .92), (1.4, 1)], [BLUE])


def shelf_blocks(m):
    """Thick blocks broken off the shelf and tipped over."""
    for x, y, z, r, rz, h, turn, pitch, roll in ((-7, 2, 0, 17, 13, 11, .2, .1, .4), (11, 4, 4, 13, 11, 9, -.5, -.25, -.6), (3, 13, -7, 9, 8, 7, .9, .45, .15)):
        block(m, place(x, y, z, turn, pitch, roll), r, h, 4, rz)


def lake_plates(m):
    """A piece of the lake: plates with the water glowing in the cracks, two of them pushed up."""
    m.lathe([(27, -7), (28, .5)], 10, ABYSS, rough=.05, cap_color=DEEP, cap_kind=SOFT)
    hub = Vector((4.5, 0, -3))
    cuts = sorted(math.tau * (k + m.rng.uniform(-.3, .3)) / 6 for k in range(6))
    def far(t, r):
        """How far from the hub the lake reaches that way, if it is r wide around the middle."""
        b = hub.dot(Vector((math.cos(t), 0, math.sin(t))))
        return -b + math.sqrt(b * b - hub.length_squared + r * r)
    def plate(points, mid, hinge, tip, top):
        """points: (how far from the hub, which way). It is tipped up about its far edge."""
        hinge = hub + Vector((math.cos(mid), 0, math.sin(mid))) * hinge
        at = Matrix.Translation((hinge.x, 2, hinge.z)) @ Matrix.Rotation(tip, 4, Vector((-math.sin(mid), 0, math.cos(mid))))
        slab(m, at, [(hub.x + math.cos(t) * r - hinge.x, hub.z + math.sin(t) * r - hinge.z) for r, t in points], [(-1.6, 1), (1.6, 1)], [BLUE], top)
    slab(m, place(hub.x, 2, hub.z), [(math.cos(a) * 6.4, math.sin(a) * 6.4) for a in cuts], [(-1.6, 1), (1.6, 1)], [BLUE])
    for k in range(6):
        a, b = cuts[k], cuts[(k + 1) % 6] + (math.tau if k == 5 else 0)
        mid, near = (a + b) / 2, 8.8
        edge = [(far(t, m.rng.uniform(30, 33.5)), t) for t in (a, mid, b)]
        tip = {1: -.5, 4: -.24}.get(k, m.rng.uniform(-.04, .03))
        top = SNOW if k % 2 else ICE
        if k in (0, 3):
            cut = [far(t, 30) * m.rng.uniform(.5, .64) for t in (a, b)]
            plate([(near, a + 1 / near), (cut[0] - 1, a + 1 / cut[0]), (cut[1] - 1, b - 1 / cut[1]), (near, b - 1 / near)], mid, cut[0], m.rng.uniform(-.05, .05), top)
            near = cut
            top = SNOW if top == ICE else ICE
        else:
            near = [near, near]
        plate([(near[0] + (k in (0, 3)), a + 1 / near[0])] + [(r, t + (1 / r if t == a else -1 / r if t == b else 0)) for r, t in edge] + [(near[1] + (k in (0, 3)), b - 1 / near[1])], mid, far(mid, 30), tip, top)


def rime_rocks(m):
    """Dark rock standing out of a snow drift."""
    m.rock(-1, -1.5, 1, 19, 5, 15, ICE, SNOW, 1, .2)
    for x, z, r, h, lx, lz, c in ((0, 0, 8, 18, 4, 1, ROCK), (-10, 4, 6, 11, -4, 2, ROCK2), (10, -4, 6.5, 9, 3, -3, ROCK2), (4, 9, 4.5, 6, 1, 3, ROCK)):
        m.shape([m.ring(x, z, -5, r, 5, rough=.15), m.ring(x + lx * .4, z + lz * .4, h * .55, r * .82, 5, rough=.15), m.ring(x + lx, z + lz, h, r * .42, 5, rough=.1)], [c, ROCK2 if c == ROCK else ROCK], cap_color=SNOW)


# --- Middle-sized things -----------------------------------------------------
def ice_arch(m):
    """Two blocks of glacier ice, a tall one and a short one, with a span of ice between them."""
    def paint(face, i, j):
        if j == 5:
            return DEEP
        if j == 2:
            return SNOW if face.normal.y > .3 else ICE
        return BLUE if j in (0, 4) else ICE
    berg(m, -46, 0, 27, 88, .15, (7, 0), .8, (.2, .1))
    berg(m, 45, 1, 26, 54, -.15, (-4, 0), .84, (-.2, 0))
    arch(m, (30, 50), (52, 74), -11, 11, paint, 12, .45, .7, 1.5, narrow=.2, bulge=2)
    icicles(m, [(30 * math.cos(t * math.pi), -10 + 50 * math.sin(t * math.pi) + 1, long) for t, long in ((.32, 13), (.43, 21), (.53, 12), (.64, 18), (.74, 10))], 0, 3.2)
    block(m, place(-70, 3, 22, .4, .2, .5), 13, 9)
    block(m, place(66, 2, -14, -.3, -.3, -.4), 10, 7)


def ice_cave(m):
    """A mouth of ice in a hump of rock, bluer the deeper it goes, with a glow at the end."""
    n, slices = 10, []
    uneven = [m.rng.uniform(.84, 1.16) for _ in range(n + 1)]
    for z, bx, by, hx, hy in ((24, 35, 43, 22, 31), (21, 39, 47, 21, 30), (10, 49, 54, 16, 23), (-6, 52, 55, 12, 17), (-24, 45, 46, 8, 11), (-40, 30, 29, 5, 7)):
        out, hole = [], []
        for i in range(n + 1):
            c, s = math.cos(math.pi * i / n), max(math.sin(math.pi * i / n), 0.0)
            k = 1 + (uneven[i] - 1) * (.3 if z > 20 else 1) + m.rng.uniform(-.03, .03)
            out.append(Vector((bx * k * math.copysign(abs(c) ** .8, c), -8 + by * k * s ** .8, z + m.rng.uniform(-2, 2) * (z < 20 and 0 < i < n))))
            hole.append(Vector((hx * c, -8 + hy * s, z)))
        slices.append((out, hole))
    def paint(face, part, s, i):
        if part == "in":
            return (BLUE, DEEP, DEEP, ABYSS, ABYSS)[s]
        if part == "front":
            return BLUE
        if part == "out" and s < 2:
            return SNOW if face.normal.y > .45 else ICE
        if part == "out" and face.normal.y > .42:
            return SNOW
        return ROCK if (i + s) % 2 else ROCK2
    tunnel(m, slices, paint)
    m.box(0, -8, -9, 30, 24, 4, CORE, SOFT)
    m.box(0, -8, 7, 42, 8.6, 34, DEEP)
    m.rock(0, -2, -42, 29, 25, 11, ROCK, SNOW, 1, .2)
    icicles(m, [(x, -8 + 31 * math.sqrt(1 - (x / 22) ** 2) + 1, long) for x, long in ((-16, 7), (-8, 13), (1, 8), (9, 15), (17, 7))], 22.5, 2.3, SNOW)
    m.rock(-47, 1, 20, 15, 13, 13, ROCK, SNOW, 1)
    m.rock(49, 0, 17, 13, 10, 12, ROCK2, SNOW, 1)
    block(m, place(-30, 2, 36, .5, .3, .4), 9, 6)


def frozen_ship(m):
    """An old ship caught in the lake: stern under the ice, bow in the air."""
    at = place(0, -3, 0, math.pi / 2, .26, .24)
    def deck(y, k, long):
        return [at @ Vector((x * k, y, z * long if z > 0 else z * (long + (long - .94) * 1.2))) for x, z in ((-9, 58), (9, 58), (11.5, 34), (11.5, -28), (6.5, -50), (0, -64), (-6.5, -50), (-11.5, -28), (-11.5, 34))]
    m.shape([deck(-9, .5, .94), deck(0, .88, .97), deck(7, 1, 1), deck(12, 1.05, 1.02)], [KEEL, HULL, DARK], cap_color=DECK)
    slab(m, at, [(-11, -28), (11, -28), (6.6, -50), (0, -66), (-6.6, -50)], [(12, 1), (16, 1.03)], [HULL], DECK, DECK)
    crate(m, at, 0, 12, -2, 19, 8, 34, CABIN)
    crate(m, at, 0, 20, -10, 22, 6.5, 13, CABIN)
    crate(m, at, 0, 22, -10, 22.8, 2.6, 13.8, DARK)
    crate(m, at, 0, 20, 8, 8, 14, 10, ORANGE, top=.8, cap=DARK)
    crate(m, at, 0, 12, 38, 3.4, 13, 3.4, CABIN)
    m.tube(at @ Vector((0, 24, 38)), at @ Vector((0, 31, 57)), 1.1, CABIN, 5)
    m.tube(at @ Vector((0, 26, -10)), at @ Vector((0, 42, -10)), .9, CABIN, 5, .4)
    crate(m, at, 0, 36, -10, 11, 1, 1, CABIN)
    m.tube(at @ Vector((0, 16, -46)), at @ Vector((0, 34, -46)), .9, CABIN, 5, .4)
    m.shape([m.ring(14, 0, -6, 66, 11, rz=31, rough=.1), m.ring(14, 0, 2.5, 56, 11, rz=23, rough=.1), m.ring(16, 0, 5.5, 40, 11, rz=11, rough=.1)], [ICE, SNOW])
    for x, z, r, turn, pitch in ((-20, 19, 12, .2, .5), (8, 21, 14, -.2, .62), (36, 18, 12, .3, .45), (58, 9, 10, .6, .3), (-12, -20, 12, .1, -.5), (18, -21, 13, -.3, -.6), (46, -15, 11, .2, -.4), (68, -3, 9, .8, .25)):
        block(m, place(x, 4, z, turn, pitch, m.rng.uniform(-.2, .2)), r, 5.5, 5)


def ice_outpost(m):
    """Three domes with warm windows, a fuel store and a tall antenna."""
    def dome(x, z, r):
        m.lathe([(r * .94, -6), (r * .94, r * .1)], 10, STEEL, x, z)
        m.lathe([(r, r * .1), (r, r * .32), (r * .94, r * .5), (r * .72, r * .78), (r * .36, r * .95), (.5, r)], 10, [WARM, PANEL, PANEL2, PANEL, ORANGE], x, z, kind=[GLOW, PLAIN, PLAIN, PLAIN, PLAIN])
    dome(0, 0, 26), dome(-45, 9, 17), dome(34, -20, 14)
    m.tube((-22, 5, 4), (-32, 5, 7), 4.2, PANEL2, 6), m.tube((20, 5, -12), (26, 5, -16), 3.6, PANEL2, 6)
    for z in (-36, -46):
        m.tube((-24, 5, z), (0, 5, z), 5, ORANGE, 8)
        m.box(-18, -5, z, 3, 8, 8, STEEL), m.box(-6, -5, z, 3, 8, 8, STEEL)
    x, z = 38, 24
    m.box(x, -6, z, 9, 98, 9, STEEL, top=.12)
    m.box(x, 52, z, 26, 1.8, 1.8, STEEL), m.box(x, 70, z, 16, 1.6, 1.6, STEEL), m.box(x, 30, z, 1.8, 1.8, 22, STEEL)
    for dx, y in ((-13, 52), (13, 52), (-8, 70), (8, 70)):
        m.box(x + dx, y - 1, z, 2.4, 2.4, 2.4, WARM, GLOW)
    m.box(x, 91, z, 3.4, 3.4, 3.4, LAMP, GLOW)
    at = place(x - 4, 40, z + 5, -.5, 1.05, 0)
    m.shape([[at @ p for p in m.ring(0, 0, y, r, 8)] for r, y in ((1.6, 0), (10, 4), (10.6, 5.2))], [PANEL, PANEL2], cap_color=PANEL2)
    m.tube(at @ Vector((0, 4, 0)), at @ Vector((0, 11, 0)), .5, STEEL, 4)
    m.tube((x, 38, z), at @ Vector((0, .5, 0)), 1.3, STEEL, 5)


# --- Landmarks ---------------------------------------------------------------
def seracs(m):
    """The broken front of a glacier: a wall of great leaning blocks, with rock behind."""
    for x, z, r, h in ((-135, 8, 26, 62), (-100, -8, 32, 118), (-62, 12, 30, 92), (-30, -12, 38, 186), (10, 10, 34, 142), (44, -10, 28, 84), (78, 6, 36, 160), (114, -6, 30, 104), (146, 10, 24, 58), (-70, -42, 34, 140), (50, -44, 36, 124)):
        berg(m, x, z, r, h, m.rng.uniform(-.5, .5), (m.rng.uniform(-14, 14), m.rng.uniform(-10, 10)), m.rng.uniform(.68, .88), (m.rng.uniform(-.3, .3), m.rng.uniform(-.25, .25)))
    berg(m, -8, 34, 19, 90, .3, (32, -14), .8, (.3, 0))
    berg(m, 104, 30, 17, 66, -.2, (-28, -10), .8, (-.3, 0))
    berg(m, 0, -62, 46, 150, .3, (10, 0), .5, (.2, 0), 5, [ROCK, ROCK2, ROCK])
    for i in range(9):
        x, z, r = -130 + i * 32 + m.rng.uniform(-8, 8), 44 + m.rng.uniform(0, 26), m.rng.uniform(10, 18)
        block(m, place(x, r * .25, z, m.rng.uniform(0, 3), m.rng.uniform(-.5, .5), m.rng.uniform(-.5, .5)), r, r * .8)


def ice_geyser(m):
    """A vent in a cone of rock and ice, and its plume blowing off downwind."""
    m.shape([m.ring(0, 0, -12, 98, 10, rough=.1), m.ring(0, 0, 14, 70, 10, rough=.1), m.ring(0, 0, 34, 44, 10, rough=.08), m.ring(0, 0, 46, 27, 10)], [ROCK, ROCK2, ICE], cap_color=CORE, cap_kind=GLOW)
    for i in range(6):
        a, h = math.tau * i / 6 + .3, m.rng.uniform(48, 80)
        m.box(math.cos(a) * 42, 6, math.sin(a) * 42, 22, h, 16, BLUE if i % 2 else ICE, turn=a, top=.25, cap_color=SNOW, lean=(math.cos(a) * h * .4, math.sin(a) * h * .4))
    rings = [m.ring(x, 0, y, r, 8, rough=.1) for y, r, x in ((40, 11, 0), (95, 12, 0), (150, 16, 4), (200, 26, 14), (245, 40, 32), (285, 52, 56), (318, 48, 82), (345, 30, 104))]
    m.shape(rings, [PLUME2, PLUME2, PLUME2, PLUME, PLUME, PLUME, PLUME], SOFT, cap_color=PLUME, cap_kind=SOFT)
    for x, y, z, r in ((20, 226, -17, 23), (40, 262, 26, 31), (70, 298, -28, 36), (100, 330, 16, 34), (128, 350, -8, 25), (58, 318, 2, 30)):
        m.rock(x, y, z, r * 1.15, r, r, PLUME2, PLUME, 1, .25, SOFT)
    m.tube((-8, 42, 6), (-34, 118, 20), 6, PLUME2, 6, 1.5, SOFT)
    m.tube((7, 42, -8), (22, 100, -30), 5, PLUME2, 6, 1.5, SOFT)


# --- Over the road and at the wall -------------------------------------------
# True size, placed by the road: x = 0 is its middle, y = 0 its surface, z runs along it.
# Nothing comes nearer than x = 38 below y = 30. The edge models lie at x = 0 to 14.
def ice_vault(m):
    """A vault of glacier ice across the road. A groove runs all the way round its inside,
    with light from the depths of the ice in it."""
    hole = [(46, -70), (44.5, -42), (43, -14), (42, 10), (40, 31), (34, 43), (22, 51.5), (7, 55), (-8, 54), (-23, 50), (-34, 42), (-40, 31), (-42, 10), (-43, -12), (-44.5, -40), (-46, -70)]
    thick = [27, 25, 24, 23, 19, 18, 17, 19, 15, 16, 18, 21, 24, 25, 25, 26]
    outline = [(0, -.86), (0, -.62), (.42, -.3), (.42, .3), (0, .62), (0, .86), (.34, 1), (.8, .86), (1.04, .22), (1, -.36), (.78, -.88), (.34, -1)]
    rings = []
    for i, (x, y) in enumerate(hole):
        ahead, behind = hole[min(i + 1, len(hole) - 1)], hole[max(i - 1, 0)]
        along = Vector((ahead[0] - behind[0], ahead[1] - behind[1], 0)).normalized()
        out, half = Vector((along.y, -along.x, 0)), 16.5
        crest = 1.45 if y > 30 and i % 3 == 1 else m.rng.uniform(.95, 1.12)
        rings.append([Vector((x, y, z * half * m.rng.uniform(.95, 1.06) if far > .3 else z * half)) + out * thick[i] * (far * (crest if far > .7 else 1) + (m.rng.uniform(0, .08) if far > .3 else 0)) for far, z in outline])
    def paint(face, i, j):
        if j < 0:
            return DEEP
        if j in (1, 2, 3):
            return (DEEP, PLAIN) if j == 2 else (CORE, SOFT)
        if j in (0, 4):
            return DEEP
        middle = face.calc_center_median()
        if middle.y < -28:
            return DEEP
        if j in (5, 11):
            return BLUE
        if face.normal.y > .3:
            return SNOW
        return ICE if middle.y > 0 else BLUE
    skin(m, rings, paint)
    for z in (-12, 12):
        icicles(m, [(x, 52.5 - abs(x) ** 2 * .013, long) for x, long in ((-22, 7), (-13, 13), (-5, 9), (6, 16), (14, 8), (23, 9))], z, 2.4, SNOW)


def ice_lintel(m):
    """A great block of shelf ice that has come to rest across two others, and holds."""
    def leg(x, r, h, turn, lean, taper, slant):
        berg(m, x, 0, r, h, turn, lean, taper, slant, 4, [DEEP, BLUE, ICE], -70)
        # Light in a crack up the front and the back of it.
        for s in (-1, 1):
            m.box(x + lean[0] * .1, -30, s * r * .60, 3.6, 62, 5, CORE, SOFT, top=.3, lean=(lean[0] * .5, 0))
    leg(-60, 21, 52, .05, (3, 0), .86, (.1, 0))
    leg(60, 21, 40, -.05, (-3, 0), .88, (.1, 0))
    slab(m, place(0, 49, 0, 0, 0, -.085), [(-71, -13), (-30, -16), (24, -14), (70, -12), (74, 3), (66, 13), (12, 16), (-40, 14), (-74, 9)], [(-8, .97), (-3, 1), (5, 1), (10, .97)], [DEEP, BLUE, ICE])
    block(m, place(-42, 62, 2, .3, .1, -.2), 13, 12)
    block(m, place(30, 55, -3, -.4, -.1, .15), 10, 9)
    icicles(m, [(x, 41.5 - x * .085, long) for x, long in ((-32, 10), (-24, 6), (-3, 7), (8, 5), (17, 6))], 11, 1.9, SNOW)


def ice_blade(m):
    """Two upright blades of ice with the turquoise core between them bare."""
    def blade(x0, x1, half, h, lean, colors, kind=PLAIN, cap=SNOW):
        """From x0 to x1, half as wide along the road as half says, and cut off at a slant."""
        rows = []
        for y, k in ((-70, 1.0), (4, .92), (h * .6, .74), (h, .3)):
            up = max(y, 0) / h
            rows.append([Vector((x, y + (tip if y == h else 0), z * half * k + lean * up)) for x, z, tip in ((x0 + 1.4 * up, -1, 0), (x1 - 1.4 * up, -1, -5), (x1 - 1.4 * up, 1, -5), (x0 + 1.4 * up, 1, 0))])
        m.shape(rows, colors, kind, True, cap)
    blade(.2, 4.6, 5.5, 50, 2, [DEEP, BLUE, ICE])
    blade(4.2, 7.4, 4.4, 60, 3, [ABYSS, CORE, CORE], [PLAIN, SOFT, SOFT], CORE)
    blade(7, 13.6, 6.5, 76, 4, [DEEP, BLUE, ICE])


def ice_beacon(m):
    """A mast of the outpost that marks the road through a blizzard: orange bands and a warm light."""
    m.lathe([(2.6, -70), (2, 2), (1.9, 8), (1.8, 14), (1.7, 20), (1.6, 26), (1.4, 32)], 4, [STEEL, ORANGE, PANEL, ORANGE, PANEL, STEEL], 3.2, 0)
    m.box(3.2, 32, 0, 3.4, 1.4, 4.6, STEEL)
    m.box(3.2, 33.4, 0, 2.6, 7, 3.6, WARM, GLOW)
    m.box(3.2, 40.4, 0, 4, 1.4, 5.2, SNOW, top=.6)


run("icemoon", [ice_geyser, seracs, ice_arch, ice_cave, frozen_ship, ice_outpost, pressure_ridge, shelf_blocks, lake_plates, rime_rocks, ice_vault, ice_lintel, ice_blade, ice_beacon])
