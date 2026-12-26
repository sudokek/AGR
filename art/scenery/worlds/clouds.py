"""Above the clouds: what stands beside a track on platforms high over a sea of clouds.
The ground of this world is the top of the cloud sea, about 150 m under the road. The game
makes everything 1.4 times larger, so the road is at ROAD = 107 here. Clouds stand on y = 0
and reach up to about the road. What floats carries its own height, and is around the road
or above it at size 1. sky_ring and wing_gate go round the road, sky_beacon and sail_fin
are bolted to its wall: those four are at true size, with the road at y = 0."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Cloud: lumps in the light, lumps behind them, the underside of a lump, and deep under it.
WHITE, PALE, PEACH, BLUSH = "fffaf3", "ffe6d3", "ffc8a6", "f0a288"
# Metal: cream, cream in the shade, dark trim.
CREAM, CREAM2, SLATE = "f3e5c9", "cdb99a", "46546f"
# Accents and lights.
ORANGE, SKY, LAMP, RED = "ff7a2b", "45b5ff", "ffd98a", "ff4230"
# Floating land: earth, darker earth, grass, darker green, falling water.
EARTH, EARTH2, GRASS, GRASS2, FALLS = "b3825f", "8c614a", "86cf5c", "5aa24e", "9fdcff"
## How high the road is over the cloud sea, before the game's 1.4.
ROAD = 107.0


def puff(m, x, y, z, r, tone=WHITE, detail=2, squash=1.0, low=-10.0):
    """A round lump of cloud, never deeper than `low`. Its underside is peach."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=detail, radius=1)["verts"]
    turn = Matrix.Rotation(m.rng.uniform(0, math.tau), 3, Vector([m.rng.uniform(-1, 1) for _ in range(3)]).normalized())
    shift = Vector([m.rng.uniform(0, 99) for _ in range(3)])
    rx, rz = r * m.rng.uniform(.94, 1.1), r * m.rng.uniform(.94, 1.1)
    for v in made:
        p = turn @ v.co
        p *= 1 + .09 * noise.noise(p * 1.4 + shift)
        v.co = Vector((x + p.x * rx, max(y + p.y * r * squash, low), z + p.z * rz))
    faces = list({f for v in made for f in v.link_faces})
    # The lump was turned, so its faces have to learn where they look before they are sorted.
    for f in faces:
        f.normal_update()
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    for f in faces:
        f.normal_update()
    m.finish_faces([(f, BLUSH if f.normal.y < -.55 else PEACH if f.normal.y < -.12 else tone, PLAIN) for f in faces])


def heap(m, lumps):
    """lumps: x, y, z, radius, and optionally 1 for a lump that stands behind, and its detail."""
    for x, y, z, r, *more in lumps:
        puff(m, x, y, z, r, PALE if more and more[0] else WHITE, more[1] if len(more) > 1 else 2, .9 if y < 30 else 1.0)


def skin(m, rings, paint, caps=(None, None)):
    """Rings skinned together like Model.shape, but paint(band, side) gives each face its
    (colour, kind). caps: the colours of the first and the last ring's lid."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rows[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            faces.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])),) + tuple(paint(i, j)))
    faces += [(m.bm.faces.new(rows[0]), caps[0] or paint(0, 0)[0], PLAIN), (m.bm.faces.new(rows[-1]), caps[1] or paint(len(rows) - 2, 0)[0], PLAIN)]
    m.finish_faces(faces)


def hoop(x, y, z, r, n):
    """A ring round an axis that runs along x."""
    return [Vector((x, y + math.sin(a) * r, z + math.cos(a) * r)) for i in range(n) for a in [math.tau * (i + .5) / n]]


def slab(m, root_a, root_b, tip_a, tip_b, across, t_root, t_tip, color, kind=PLAIN):
    """A flat fin from a root edge to a tip edge, as thick as told along `across`."""
    across = Vector(across).normalized()
    def ring(a, b, t): return [Vector(a) - across * t, Vector(a) + across * t, Vector(b) + across * t, Vector(b) - across * t]
    m.shape([ring(root_a, root_b, t_root), ring(tip_a, tip_b, t_tip)], color, kind)


def chunk(m, x, top, z, r, depth, rz=None, n=9, turn=0.0):
    """A piece of land torn loose: grass on top, earth hanging below it to a point.
    Returns the points of its rim."""
    rz = rz or r
    lumpy = [m.rng.uniform(.84, 1.16) for _ in range(n)]
    rings = []
    for k, dy in ((.05, -depth), (.3, -depth * .64), (.62, -depth * .36), (.9, -depth * .14), (1.02, -3), (1.05, .8), (.93, 3.2)):
        wobble = depth * .05 if dy < -4 else 0
        rings.append([Vector((x + math.cos(a) * r * k * lumpy[j], top + dy + m.rng.uniform(-wobble, wobble), z + math.sin(a) * rz * k * lumpy[j])) for j in range(n) for a in [turn + math.tau * j / n]])
    m.shape(rings, [EARTH2, EARTH, EARTH2, EARTH, GRASS2, GRASS], cap_color=GRASS)
    return rings[5]


def bush(m, x, y, z, r):
    m.rock(x, y, z, r, r * .9, r, GRASS2, GRASS, 1, .2)


def tree(m, x, y, z, h):
    m.tube((x, y, z), (x, y + h * .6, z), h * .07, EARTH2, 5, h * .045)
    bush(m, x, y + h * .72, z, h * .4)


# --- Clouds: they stand on the cloud sea and reach up to the road ----------------------

def cloud_big(m):
    """A bank 400 m wide with a tower on it."""
    heap(m, [
        (0, 14, 0, 78, 0, 3), (-85, 10, 25, 66, 1), (88, 10, -18, 68), (-30, 8, 82, 56), (48, 8, -84, 58, 1),
        (-150, 4, -10, 50), (152, 4, 22, 48, 1), (-70, 6, -62, 52, 1), (70, 6, 70, 50), (-135, 2, 62, 38), (132, 2, -70, 38),
        (-15, 70, -5, 58, 0, 3), (5, 108, 0, 42), (-70, 58, 20, 40), (62, 60, -10, 42, 1), (25, 82, 38, 32, 1),
        (-35, 96, -30, 30, 1), (110, 44, 10, 30), (-110, 40, -20, 30)])


def cloud_mid(m):
    heap(m, [
        (0, 12, 0, 52), (-48, 6, 14, 40, 1), (50, 6, -12, 40), (6, 4, 44, 34), (-10, 4, -44, 34, 1),
        (-4, 58, -2, 42, 0, 3), (6, 92, 2, 30), (-36, 44, 12, 26), (36, 46, -8, 26, 1), (10, 66, 28, 22, 1)])


def cloud_small(m):
    heap(m, [(-20, 10, 2, 34), (22, 8, -8, 31, 1), (-12, 52, 8, 29, 1), (18, 46, -10, 28), (0, 80, -2, 27)])


# --- What people built up here ----------------------------------------------------------

def sky_platform(m):
    """A deck at the height of the road, on four pylons that go down into the clouds."""
    top = ROAD
    def leg(sx, sz, t): return Vector((sx * 40, -12, sz * 40)).lerp(Vector((sx * 27, top - 6, sz * 27)), t)
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for i, (sx, sz) in enumerate(corners):
        m.tube(leg(sx, sz, 0), leg(sx, sz, 1), 3.6, CREAM2, 6, 2.8)
        for t in (.3, .55, .8):
            at = leg(sx, sz, t)
            m.box(at.x, at.y, at.z, 8.5, 3, 8.5, SKY, GLOW)
        bx, bz = corners[(i + 1) % 4]
        for a, b in ((.32, .53), (.57, .78)):
            m.tube(leg(sx, sz, a), leg(bx, bz, b), 1.1, SLATE, 4)
            m.tube(leg(bx, bz, a), leg(sx, sz, b), 1.1, SLATE, 4)
    m.lathe([(33, top - 10), (47, top - 3), (47, top + 2)], 8, [CREAM2, CREAM], cap_color=CREAM)
    m.lathe([(47.8, top - 1.6), (47.8, top + .6)], 8, ORANGE, kind=GLOW)
    # Where things land.
    m.lathe([(18, top + 1.5), (18, top + 2.6)], 12, SKY, -17, 6, kind=SOFT, cap_kind=SOFT)
    m.lathe([(12, top + 2), (12, top + 3.1)], 12, CREAM, -17, 6)
    m.lathe([(5, top + 2.5), (5, top + 3.6)], 12, ORANGE, -17, 6, kind=GLOW, cap_kind=GLOW)
    # The tower that watches over it.
    x, z = 23, -8
    m.box(x, top + 2, z, 12, 24, 12, CREAM, top=.8)
    m.box(x, top + 26, z, 17, 6.5, 17, SLATE, top=1.15)
    m.box(x, top + 27.5, z, 18.6, 3.2, 18.6, LAMP, GLOW)
    m.box(x, top + 32.5, z, 20.5, 1.8, 20.5, ORANGE)
    m.tube((x, top + 34, z), (x, top + 50, z), .8, SLATE, 4, .3)
    m.box(x, top + 49, z, 3, 3, 3, RED, GLOW)
    m.box(-2, top + 2, -30, 30, 9, 12, CREAM2, top=.9, cap_color=ORANGE)
    for i in range(4):
        a = math.tau * (i + .25) / 4
        px, pz = math.cos(a) * 43, math.sin(a) * 43
        m.tube((px, top + 2, pz), (px, top + 12, pz), .7, SLATE, 4)
        m.box(px, top + 11, pz, 3, 3, 3, LAMP, GLOW)


def mast(m):
    """An antenna mast that stands in the clouds and goes on far above the road."""
    def wide(y): return 13 - 10 * (y + 12) / 300
    ys = [-12] + [i * 36 for i in range(1, 9)]
    m.lathe([(wide(y), y) for y in ys], 4, [ORANGE if i % 2 else CREAM for i in range(8)], cap_color=SLATE)
    for y in (144, 216, 270):
        r = wide(y)
        m.lathe([(r + 7, y), (r + 9, y + 2.4)], 8, SLATE)
        m.lathe([(r + 1.2, y + 5), (r + 1.2, y + 10)], 4, RED, kind=GLOW)
        for i in range(4):
            a = math.tau * (i + .5) / 4
            m.box(math.cos(a) * (r + 8), y + 2.4, math.sin(a) * (r + 8), 2.6, 2.6, 2.6, RED, GLOW)
    for y, sx, sz in ((180, 1, 0), (192, 0, 1), (240, -1, 0), (250, 0, -1)):
        r = wide(y) * .7
        m.tube((sx * r, y, sz * r), (sx * (r + 4), y, sz * (r + 4)), 7.5, CREAM, 10)
        m.tube((sx * (r + 4), y, sz * (r + 4)), (sx * (r + 4.7), y, sz * (r + 4.7)), 6.4, SKY, 10)
    m.tube((0, 288, 0), (0, 322, 0), 1.6, SLATE, 5, .5)
    for i, y in enumerate((294, 302, 310)):
        w = 30 - i * 7
        m.box(0, y, 0, w, 1.4, 1.4, CREAM), m.box(0, y, 0, 1.4, 1.4, w, CREAM)
    m.rock(0, 324, 0, 4, 4, 4, RED, None, 1, 0, GLOW)
    for i in range(3):
        a = math.tau * i / 3 + .5
        head, foot = Vector((math.cos(a) * 8, 217, math.sin(a) * 8)), Vector((math.cos(a) * 48, -8, math.sin(a) * 48))
        m.tube(head, foot, .5, SLATE, 3)
        at = head.lerp(foot, .32)
        m.rock(at.x, at.y, at.z, 2.3, 2.3, 2.3, ORANGE, None, 1, 0, GLOW)


def airship(m):
    """The landmark: 260 m of airship, hanging well above the road. Its nose points to -x."""
    yc, n = ROAD + 80, 14
    stations = [(-130, 1.5), (-122, 11), (-104, 22), (-76, 30), (-40, 34), (0, 35), (40, 33.5), (76, 29), (104, 21), (122, 11.5), (130, 2.5)]
    def paint(i, j):
        if i < 2:
            return ORANGE, PLAIN
        if j in (6, 13) and i < 8:
            return SKY, PLAIN
        return (CREAM if j < 6 else CREAM2), PLAIN
    skin(m, [hoop(x, yc, 0, r, n) for x, r in stations], paint)
    for dy, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        slab(m, (84, yc + dy * 12, dz * 12), (126, yc + dy * 8, dz * 8), (108, yc + dy * 52, dz * 52), (132, yc + dy * 50, dz * 50), (0, -dz, dy), 2, 1, ORANGE)
    # The cabin under its belly, with a row of lit windows.
    m.box(-24, yc - 45, 0, 62, 12, 15, SLATE, top=1.12)
    m.box(-24, yc - 41, 0, 60, 3.4, 17, LAMP, GLOW)
    for sz in (-1, 1):
        for x in (-34, 44):
            m.tube((x - 9, yc - 16, sz * 43), (x + 9, yc - 16, sz * 43), 5, CREAM2, 8, 4)
            m.tube((x + 9, yc - 16, sz * 43), (x + 10.5, yc - 16, sz * 43), 4.4, ORANGE, 8, kind=GLOW)
            m.tube((x, yc - 16, sz * 43), (x, yc - 10, sz * 28), 1.3, SLATE, 4)
    m.box(-10, yc + 34, 0, 4, 3, 4, RED, GLOW)
    m.box(-24, yc - 46.5, 0, 5, 1.6, 5, SKY, GLOW)
    m.rock(-131, yc, 0, 2.6, 2.6, 2.6, LAMP, None, 1, 0, GLOW)


def kite_turbine(m):
    """A kite on a long cable out of the clouds, with a wind turbine hanging under it."""
    wind, span = Vector((1, 0, 0)), Vector((0, 0, 1))
    spine, face = Vector((-.42, .91, 0)).normalized(), Vector((-.91, -.42, 0)).normalized()
    cross = Vector((0, 152, 0))
    top, tail = cross + spine * 24, cross - spine * 40
    left, right = cross + span * 27 - face * 5, cross - span * 27 - face * 5
    made = {k: m.bm.verts.new(p) for k, p in (("t", top), ("b", tail), ("l", left), ("r", right), ("f", cross + face * 2.5), ("k", cross - face * 3))}
    faces = []
    for a, b, c in (("t", "l", ORANGE), ("l", "b", SKY), ("b", "r", ORANGE), ("r", "t", SKY)):
        faces.append((m.bm.faces.new((made[a], made[b], made["f"])), c, PLAIN))
        faces.append((m.bm.faces.new((made[a], made[b], made["k"])), c, PLAIN))
    m.finish_faces(faces)
    pod = cross + face * 20 - spine * 6
    for p in (top, tail, left, right):
        m.tube(p, pod, .3, SLATE, 3)
    m.tube(pod - wind * 4, pod + wind * 6, 2.4, CREAM2, 6, 1.2)
    hub = pod - wind * 4.5
    for i in range(3):
        a = math.tau * i / 3 + .5
        out = Vector((0, math.cos(a), math.sin(a)))
        m.tube(hub, hub + out * 4, .9, CREAM, 4, 1.8)
        m.tube(hub + out * 4, hub + out * 15, 1.8, CREAM, 4, .35)
    m.rock(hub.x - 1, hub.y, hub.z, 2.6, 2.6, 2.6, SKY, None, 1, 0, GLOW)
    anchor = Vector((-50, -8, 0))
    sag = pod.lerp(anchor, .5) + Vector((5, -6, 0))
    m.path([pod, sag, anchor], [.5, .5, .5], SLATE, 4)
    for a, b, t in ((pod, sag, .3), (pod, sag, .75), (sag, anchor, .25)):
        at = a.lerp(b, t)
        m.rock(at.x, at.y, at.z, 2.2, 2.2, 2.2, ORANGE, None, 1, 0, GLOW)
    # Its tail streams off down the wind, with bows on it.
    line = [tail, Vector((26, 106, 3)), Vector((35, 100, -3)), Vector((43, 96.5, 2)), Vector((50, 95, -2))]
    m.path(line, [.3] * 5, SLATE, 3)
    for i, at in enumerate(line[1:]):
        size = 4.6 - i * .5
        def ring(x): return [Vector((x, at.y + dy * size, at.z + dz * size * .7)) for dy, dz in ((1, 0), (0, 1), (-1, 0), (0, -1))]
        m.shape([ring(at.x - .5), ring(at.x + .5)], (ORANGE, SKY, CREAM)[i % 3])


# --- Land that floats, and what drifts between it ---------------------------------------

def sky_island(m):
    """Three chunks of land, the largest with trees and a stream that falls off its edge."""
    top = ROAD + 6
    rim = chunk(m, 0, top, 0, 40, 60, 33, 10)
    chunk(m, 58, top + 20, 22, 15, 26, n=7)
    chunk(m, -54, top - 16, -24, 12, 20, n=7)
    for x, z, h in ((-12, 10, 17), (10, -12, 21), (21, 9, 14), (0, 18, 12)):
        tree(m, x, top + 2.5, z, h)
    bush(m, 60, top + 26, 23, 6)
    bush(m, -55, top - 11, -24, 4.5)
    # A pond, the stream out of it, and the fall over the rim.
    lip = rim[5].lerp(rim[6], .5)
    out = Vector((lip.x, 0, lip.z)).normalized()
    along = out.cross(UP)
    pond, brink = Vector((-4, top + 3, -3)), Vector((lip.x, top + 3, lip.z)) + out * 2.2
    m.lathe([(8, top + 2.6), (8, top + 3.7)], 8, FALLS, pond.x, pond.z, kind=SOFT, cap_kind=SOFT)
    slab(m, pond - along * 2.5, pond + along * 2.5, brink - along * 4.5, brink + along * 4.5, UP, .6, .6, FALLS, SOFT)
    slab(m, brink - along * 4.5, brink + along * 4.5, brink + out * 3 - along * 1.6 - UP * 66, brink + out * 3 + along * 1.6 - UP * 66, out, 1.5, .7, FALLS, SOFT)


def sky_islet(m):
    top = ROAD + 2
    chunk(m, 0, top, 0, 13, 24, n=7)
    tree(m, 2, top + 2.5, -1, 15)
    bush(m, -6, top + 4.5, 4, 3.6)


def balloon(m):
    """A hot-air balloon, drifting at about the height of the road."""
    base, n = ROAD + 14, 10
    rings = [m.ring(0, 0, base + y, r, n) for r, y in ((3.4, 0), (7.5, 5), (11.8, 13), (13, 20), (11.4, 27), (6.5, 32.5), (.6, 35))]
    skin(m, rings, lambda i, j: (SKY if i == 2 else ORANGE if j % 2 else CREAM, PLAIN), (SLATE, ORANGE))
    m.box(0, base - 8.5, 0, 4.2, 3.6, 4.2, EARTH2, top=1.15)
    m.box(0, base - 4.9, 0, 1.8, 5.6, 1.8, LAMP, GLOW, top=.4)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.tube((sx * 2.3, base - 4.9, sz * 2.3), (sx * 2.3, base + .3, sz * 2.3), .22, SLATE, 3)


# --- By the road itself, at true size: x = 0 is its middle, or the wall, and y = 0 its
# surface. There is no ground near, so what goes over the road closes under it. ---------

def frame(m, inner, outer, z0, z1, paint):
    """A closed frame from z0 to z1 between two outlines of (x, y) points, the inner and
    the outer, with as many points each. paint(i): the (colour, kind) of the piece from
    point i to i + 1, or two of them, the first for its inner side only."""
    rows = [[m.bm.verts.new((x, y, z)) for x, y in line] for line, z in ((inner, z0), (inner, z1), (outer, z1), (outer, z0))]
    faces, n = [], len(inner)
    for i in range(n):
        look = paint(i)
        inside, rest = look if isinstance(look[0], tuple) else (look, look)
        for k in range(4):
            face = m.bm.faces.new((rows[k][i], rows[k][(i + 1) % n], rows[(k + 1) % 4][(i + 1) % n], rows[(k + 1) % 4][i]))
            faces.append((face,) + (inside if k == 0 else rest))
    m.finish_faces(faces)


def sky_ring(m):
    """Over the road: a ring with lights inside it, carried by two small airships."""
    cy, n = 8, 16
    def line(r): return [(math.cos(a) * r, cy + math.sin(a) * r) for i in range(n) for a in [math.tau * (i + .5) / n]]
    frame(m, line(48.5), line(56), -4, 4, lambda i: (ORANGE if i % 4 in (1, 2) else CREAM, PLAIN))
    for z in (-6, 6):
        frame(m, line(47), line(49.5), z - 1.2, z + 1.2, lambda i: (LAMP if i % 2 else SKY, GLOW))
    # The airships, one on each side, with their noses both ways.
    stations = [(-20, .8), (-16.5, 5), (-9, 8.4), (9, 8.4), (16.5, 5), (20, .8)]
    for s in (-1, 1):
        x = s * 63
        rings = [[Vector((x + math.cos(a) * r, cy + math.sin(a) * r, z)) for i in range(8) for a in [math.tau * (i + .5) / 8]] for z, r in stations]
        skin(m, rings, lambda i, j: (ORANGE if i in (0, 4) else SKY if j in (3, 7) else CREAM if j < 4 else CREAM2, PLAIN))
        for dy in (-1, 1):
            slab(m, (x, cy + dy * 6, -5), (x, cy + dy * 6, 5), (x + s * 2, cy + dy * 19, -2), (x + s * 2, cy + dy * 19, 2), (1, 0, 0), 1, .5, ORANGE)
        m.box(x + s * 8.4, cy - 1, 0, 1.6, 2, 7, LAMP, GLOW)
    m.box(0, cy + 55.5, 0, 6, 3.6, 6, SLATE)
    m.box(0, cy + 59, 0, 3.4, 3.4, 3.4, RED, GLOW)


def wing_gate(m):
    """Over the road: a six-sided gate with two pairs of wings, the upper ones 90 m high."""
    def line(w, h, side): return [(side, 8), (w, 8 + h), (-w, 8 + h), (-side, 8), (-w, 8 - h), (w, 8 - h)]
    frame(m, line(41, 27.5, 47), line(43, 33.5, 54), -5, 5, lambda i: (SLATE, PLAIN) if i in (1, 4) else (CREAM, PLAIN))
    frame(m, line(40.3, 25.8, 45.6), line(41.2, 28, 47.6), -1.4, 1.4, lambda i: (LAMP if i in (1, 4) else SKY, GLOW))
    for s in (-1, 1):
        slab(m, (s * 49, 12, 0), (s * 43, 38, 0), (s * 63, 48, 0), (s * 56, 66, 0), (0, 0, 1), 3, 2.2, ORANGE)
        slab(m, (s * 63, 48, 0), (s * 56, 66, 0), (s * 73, 82, 0), (s * 72, 90, 0), (0, 0, 1), 2.2, 1, CREAM)
        # A line of light up the outer edge of the great wing.
        edge = [Vector((s * x, y, 0)) for x, y in ((49, 12), (63, 48), (73, 82))]
        for a, b in zip(edge, edge[1:]):
            slab(m, a, b, a + Vector((s * 2, -.7, 0)), b + Vector((s * 2, -.7, 0)), (0, 0, 1), 1.4, 1.4, LAMP, GLOW)
        slab(m, (s * 51, 3, 0), (s * 44, -20, 0), (s * 66, -26, 0), (s * 62, -36, 0), (0, 0, 1), 2.6, 1, SKY)
        m.box(s * 73, 89, 0, 3.2, 3.2, 3.2, RED, GLOW)


def sky_beacon(m):
    """At the wall: a slim striped mast on a clamp, with a strip of light and a lamp."""
    m.box(5, -8, 0, 9, 9, 6, SLATE, top=.8)
    m.lathe([(2.4, 0), (2, 17), (1.6, 34), (1, 50)], 6, [CREAM, ORANGE, CREAM], 5)
    m.box(2.4, 2, 0, 1.2, 22, 1.4, SKY, GLOW)
    for y, w in ((28, 7.6), (40, 6)):
        m.box(5, y, 0, w, 1.4, 2.4, SLATE)
        for s in (-1, 1):
            m.box(5 + s * w / 2, y - .8, 0, 1.6, 3, 2.8, LAMP, GLOW)
    m.rock(5, 52.5, 0, 3, 3.6, 3, RED, None, 1, 0, GLOW)


def sail_fin(m):
    """At the wall: a tall curved sail that shows its broad side to who comes along."""
    cut = [(-1, 4.5, 9), (8, 2.6, 11), (24, 1.7, 13), (40, 2.8, 13.6), (54, 5.6, 13), (66, 9.4, 12)]
    m.shape([[Vector((a, y, -t)), Vector((b, y, -t * .5)), Vector((b, y, t * .5)), Vector((a, y, t))] for (y, a, b), t in zip(cut, (1.4, 1.4, 1.3, 1.1, .9, .5))], [ORANGE, CREAM, SKY, CREAM, ORANGE])
    # Its leading edge, which glows.
    m.shape([[Vector((a - 1.3, y, -.9)), Vector((a + .3, y, -.9)), Vector((a + .3, y, .9)), Vector((a - 1.3, y, .9))] for y, a, b in cut[1:]], LAMP, GLOW)
    m.box(6.8, -8, 0, 8, 8.5, 5.5, SLATE, top=.75)
    m.box(10.7, 65, 0, 2.6, 2.6, 2.6, RED, GLOW)


run("clouds", [cloud_big, cloud_mid, cloud_small, sky_platform, mast, airship, kite_turbine, sky_island, sky_islet, balloon,
    sky_ring, wing_gate, sky_beacon, sail_fin])
