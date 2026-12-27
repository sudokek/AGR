"""Open pit: the surface of the asteroid that the mine of asteroid.py is inside of. A
gigantic open mine that goes down in wide steps, under a black sky with a hard white sun.
Same machines and same turquoise ore as in the mine, but out here the rock is rust and
violet, cut straight, and its layers show, with a seam of ore in every cut.
  blender -b --factory-startup -P art/scenery/worlds/asteroid_pit.py -- <folder for the .glb> [<folder for pictures>]
ore_train_bridge goes over the road, survey_pylon and cut_tooth stand right behind its wall.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Rock, in the sun: its top, its layers, and what is deep down.
DUST, RUST, UMBER, VIOLET, DEEP = "a8674c", "8a4a3a", "673b38", "5a3352", "3c2346"
# Ore and machines are those of asteroid.py.
ORE_PALE, ORE, ORE_DEEP = "7cd8ba", "0abf98", "067468"
YELLOW, OCHRE, WHITE, WHITE_DIM, BLACK = "f7b71c", "b87c1a", "ece4d2", "aa9f90", "17131a"
STEEL, STEEL_DARK = "6d6470", "3b343f"
LAMP, RED = "ffac70", "ff3a1c"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
SEAM = (ORE, GLOW)


# --- Tools, as in asteroid.py -----------------------------------------------
def look_of(paint, i, k):
    """What a face looks like: paint is a color, a (color, kind), a list of them with one
    for each band, or a function of the band and the side."""
    got = paint(i, k) if callable(paint) else paint[i % len(paint)] if isinstance(paint, list) else paint
    return got if isinstance(got, tuple) else (got, PLAIN)


def skin(m, rings, paint, first=None, last=None):
    """Rings with the same number of points, joined and closed round each ring. first and
    last: the look of the ends. Points in one place become one."""
    seen, faces = {}, []

    def point(p):
        key = (round(p[0], 2), round(p[1], 2), round(p[2], 2))
        if key not in seen:
            seen[key] = m.bm.verts.new(p)
        return seen[key]

    def face(points, look):
        corners = []
        for v in points:
            if v not in corners:
                corners.append(v)
        if len(corners) > 2 and not m.bm.faces.get(corners):
            faces.append((m.bm.faces.new(corners),) + look)

    rows = [[point(p) for p in ring] for ring in rings]
    n = len(rows[0])
    for i in range(len(rows) - 1):
        for k in range(n):
            face((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k]), look_of(paint, i, k))
    if first:
        face(rows[0], look_of(first, 0, 0))
    if last:
        face(rows[-1], look_of(last, 0, 0))
    m.finish_faces(faces)


def stone(normal, rng):
    """The color of broken rock by how its face lies. The sun does the rest."""
    if normal.y > .6:
        return DUST
    side = .4 * normal.x + .5 * normal.y + .3 * normal.z + rng.uniform(-.5, .5)
    return RUST if side > .15 else UMBER if side > -.25 else VIOLET


def ore_look(normal, rng):
    """A face of loose ore: some sparkle, some lie in the shade of others."""
    luck = rng.random() + .25 * max(normal.y, 0)
    return (ORE_PALE, GLOW) if luck > 1.0 else (ORE, GLOW) if luck > .55 else (ORE, SOFT) if luck > .25 else (ORE_DEEP, SOFT)


def crust(m, rings, tint=None):
    """Broken rock: rings joined with triangles, each painted by how it lies. tint(i, k,
    middle, normal) may give a face another look; i is -1 and len(rings) - 1 for the ends."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, made = len(rows[0]), []
    for i in range(len(rows) - 1):
        for k in range(n):
            a, b, c, d = rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k]
            for corners in (((a, b, c), (a, c, d)) if (i + k) % 2 else ((a, b, d), (b, c, d))):
                made.append((m.bm.faces.new(corners), i, k))
    made += [(m.bm.faces.new(rows[0]), -1, 0), (m.bm.faces.new(rows[-1]), len(rows) - 1, 0)]
    bmesh.ops.recalc_face_normals(m.bm, faces=[f[0] for f in made])
    faces = []
    for f, i, k in made:
        got = tint(i, k, f.calc_center_median(), f.normal) if tint else None
        faces.append((f,) + (look_of(got, 0, 0) if got else (stone(f.normal, m.rng), PLAIN)))
    m.finish_faces(faces)


def turned(m, p, q, profile, n, paint, first=None, last=None):
    """A round piece along any line. profile: (metres from p, radius)."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    side = along.cross(Y if abs(along.y) < .9 else X).normalized()
    other = along.cross(side)
    rings = [[p + along * t + (side * math.cos(a) + other * math.sin(a)) * r for i in range(n) for a in [math.tau * (i + .5) / n]] for t, r in profile]
    skin(m, rings, paint, first or look_of(paint, 0, 0), last or look_of(paint, len(rings) - 2, 0))


def stripes(m, p, q, r, bands, n=4, r2=None):
    """A beam in bands of the same length."""
    long, r2 = (Vector(q) - Vector(p)).length, r2 or r
    turned(m, p, q, [(long * i / len(bands), r + (r2 - r) * i / len(bands)) for i in range(len(bands) + 1)], n, bands)


def hoop(m, c, u, v, inner, outer, half, n, paint):
    """A flat ring round c, in the plane of u and v. Sides: 0 and 2 the flat ones, 1 outside, 3 inside."""
    c, w = Vector(c), u.cross(v)
    skin(m, [[c + (u * math.cos(a) + v * math.sin(a)) * r + w * s for r, s in ((inner, -half), (outer, -half), (outer, half), (inner, half))]
             for a in [math.tau * (i % n + .5) / n for i in range(n + 1)]], paint)


def slab(m, outline, z0, z1, paint, ends):
    """An outline in x and y, pulled along z. paint: by edge of the outline."""
    skin(m, [[Vector((x, y, z)) for x, y in outline] for z in (z0, z1)], lambda i, k: look_of(paint, k, k), ends, ends)


def lump(m, x, y, z, rx, ry=None, rz=None, rough=.4):
    """A piece of ore."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=1, radius=1)["verts"]
    for v in made:
        v.co *= 1 + m.rng.uniform(-rough, rough) * .6
        v.co = Vector((x + v.co.x * rx, y + v.co.y * (ry or rx), z + v.co.z * (rz or rx)))
    faces = list({f for v in made for f in v.link_faces})
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    m.finish_faces([(f,) + ore_look(f.normal, m.rng) for f in faces])


def heap(m, x, z, r, h, n=9, share=1.0, foot=-6.0, y=0.0, rz=None):
    """A heap that was poured out: share of it is ore, the rest is rock."""
    k = (rz or r) / r
    rings = [m.ring(x, z, foot, r * 1.08, n, rz=r * k * 1.08), m.ring(x, z, y, r, n, rz=r * k, rough=.05), m.ring(x, z, y + h * .5, r * .64, n, rz=r * k * .64, rough=.14), m.ring(x, z, y + h, r * .16, n, rz=r * k * .16)]
    for p in rings[2]:
        p.y += m.rng.uniform(-.09, .09) * h
    crust(m, rings, lambda i, k, at, normal: ore_look(normal, m.rng) if at.y > y and m.rng.random() < share else None)


def vein(m, points, radii, n=4, paint=SEAM):
    """A seam of ore along points on a rock face, half sunk into it."""
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = along.cross(Z if abs(along.z) < .9 else X).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * radii[i] for j in range(n) for a in [math.tau * j / n]])
    skin(m, rings, paint, paint, paint)


def globe(m, x, y, z, r, n=6, hood=YELLOW):
    """A big round lamp under a hood. y is its middle."""
    m.lathe([(r * .45, y - r * .9), (r * .96, y - r * .4), (r, y + r * .3), (r * .7, y + r * .72)], n, LAMP, x, z, kind=GLOW)
    m.lathe([(r * 1.32, y + r * .5), (r * 1.2, y + r * .72), (r * .4, y + r * 1.4)], n, [BLACK, hood], x, z)


# --- Tools of this kit ------------------------------------------------------
def bar(m, p, q, r, color):
    """A thin rod with three sides. It has no ends, so both must lie inside something else."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    side = along.cross(Y if abs(along.y) < .9 else X).normalized()
    other = along.cross(side)
    skin(m, [[at + (side * math.cos(a) + other * math.sin(a)) * r for i in range(3) for a in [math.tau * (i + .5) / 3]] for at in (p, q)], color)


def crate(m, at, along, up, long, wide, high, color, band=SEAM):
    """An ore container, the same one on the launcher and in the stacks: at is the middle
    of its underside. Its ore shows through a window all round its waist."""
    at, along, up = Vector(at), Vector(along).normalized(), Vector(up).normalized()
    side = along.cross(up)
    rings = [[at + along * long * t + side * wide * a * k + up * high * (.5 + b * k) for a, b in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))]
             for t, k in ((-.5, .74), (-.5, 1), (-.13, 1), (.13, 1), (.5, 1), (.5, .74))]
    skin(m, rings, [BLACK, color, band, color, BLACK], color, color)


def cut(m, outline, levels, slope=0.0, cap=DUST, tip=0.0):
    """Rock cut with machines: straight walls in layers, stepped back where a level says so.
    outline: points in x and z. levels: (height, size, color of the layer below it), where
    size is a number or (size, dx, dz). slope: how the layers dip along x, all but the first
    and last. tip: how the top does."""
    rings, paint = [], []
    for i, (y, size, color) in enumerate(levels):
        size, dx, dz = size if isinstance(size, tuple) else (size, 0, 0)
        dip = slope if 0 < i < len(levels) - 1 else tip if i else 0
        rings.append([Vector((x * size + dx, y + dip * x * size, z * size + dz)) for x, z in outline])
        paint.append(color)
    skin(m, rings, paint[1:], paint[1], cap)


def moved(m, start, by):
    """Shifts everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = v.co + Vector(by)


# --- The landmark -----------------------------------------------------------
def ore_launcher(m):
    """A headframe with two hoist wheels, and leaning on it a rail 302 m long that throws
    containers of ore into space. The coils round the rail glow brighter on the way up."""
    # The platform it stands on, cut out of the rock. Its foot goes deep, as the pit's steps
    # may fall away under it.
    cut(m, [(-122, -34), (-104, -46), (104, -46), (126, -28), (126, 28), (104, 46), (-104, 46), (-122, 34)],
        [(-46, 1.1, UMBER), (-22, 1.06, VIOLET), (-15, 1.05, UMBER), (-11.5, 1.045, SEAM), (0, 1.03, RUST), (0, .97, DUST), (4, .96, STEEL_DARK)], .012, STEEL)

    # The rail: two chords on top, one below, laced together.
    p, q = Vector((-112, 14, 0)), Vector((31, 280, 0))
    along, long = (q - p).normalized(), (q - p).length
    up = Vector((-along.y, along.x, 0))

    def on(t, high=0.0, z=0.0):
        return p + along * long * t + up * high + Z * z
    for s in (-1, 1):
        stripes(m, on(0, 0, s * 9), on(1, 0, s * 9), 2.6, [WHITE, WHITE, WHITE, WHITE, YELLOW])
    stripes(m, on(.03, -15), on(.98, -13), 2.6, [YELLOW, YELLOW, BLACK, YELLOW, YELLOW, BLACK])
    bays = 9
    for i in range(bays):
        a, b, c = .03 + .95 * i / bays, .03 + .95 * (i + .5) / bays, .03 + .95 * (i + 1) / bays
        for s in (-1, 1):
            low = on(b, -15 + 2 * (b - .03) / .95)
            bar(m, on(a, 0, s * 9), low, 1.7, WHITE_DIM)
            bar(m, low, on(c, 0, s * 9), 1.7, WHITE_DIM)
    # The coils, in an even beat, and the muzzle.
    glow = [(ORE_DEEP, GLOW), (ORE_DEEP, GLOW), (ORE_DEEP, GLOW), SEAM, SEAM, SEAM, (ORE_PALE, GLOW), (ORE_PALE, GLOW)]
    for i, look in enumerate(glow):
        t = .1 + i * .11
        hoop(m, on(t, 8), up, Z, 15, 20, 2.6, 8, lambda i, k, look=look: look if k in (0, 3) else YELLOW if k == 1 else BLACK)
    hoop(m, on(.985, 8), up, Z, 15, 23, 5, 8, lambda i, k: (ORE_PALE, GLOW) if k in (2, 3) else WHITE if k == 1 else BLACK)
    # What it throws. The last one is on its way out.
    for t, color in ((.155, YELLOW), (.375, WHITE), (.595, YELLOW), (.815, WHITE), (1.005, YELLOW)):
        crate(m, on(t, 2.4), along, up, 25, 14, 12.5, color)
    m.box(on(.985, 31.5).x, on(.985, 31.5).y - 2, 0, 5, 7, 5, RED, GLOW)

    # The headframe: four legs, braced, with a lift up the middle.
    foot, head, high = (14, 30, 27), (9, 10, 12), 198

    def corner(y, a, b):
        t = (y - 2) / (high - 2)
        return Vector((foot[0] + (head[0] - foot[0]) * t + a * (foot[1] + (head[1] - foot[1]) * t), y, b * (foot[2] + (head[2] - foot[2]) * t)))
    around = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    levels = [2, 54, 100, 139, 171, high]
    for a, b in around:
        stripes(m, corner(2, a, b), corner(high, a, b), 3.7, [BLACK, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW], 4, 2.6)
        m.box(*(corner(2, a, b) * 1), 12, 6, 12, STEEL_DARK, top=.8)
    for i in range(5):
        for k in range(4):
            c, d = around[k], around[(k + 1) % 4]
            if (i + k) % 2:
                c, d = d, c
            bar(m, corner(levels[i], *c), corner(levels[i + 1], *d), 1.7, WHITE)
            if k % 2 == 0:
                bar(m, corner(levels[i], *d), corner(levels[i + 1], *c), 1.7, WHITE)
            if i < 4:
                bar(m, corner(levels[i + 1], *c), corner(levels[i + 1], *d), 2, OCHRE)
    m.box(12, 0, 0, 11, 196, 11, STEEL_DARK, top=.9)
    for i, y in enumerate((30, 76, 120, 155, 185)):
        m.box(12 - y * .012, y, 0, 13, 5, 13, LAMP, GLOW)
    # Its head, the saddle that holds the rail, and the hoist wheels with their ropes.
    m.box(10, high - 2, 0, 36, 5, 40, BLACK)
    m.box(10, high + 3, 0, 33, 11, 34, YELLOW)
    m.box(10, high + 5.5, 0, 34, 5, 35, LAMP, GLOW)
    m.box(12, high + 14, 0, 38, 4, 40, WHITE, top=.9)
    m.tube((-2, high + 6, 0), on((high + 14 - p.y) / (q.y - p.y), -13), 6.5, YELLOW, 4)
    wheel = Vector((30, high + 32, 0))
    for s in (-1, 1):
        c = wheel + Z * s * 10
        hoop(m, c, X, Y, 14.5, 19, 2.4, 10, lambda i, k: BLACK if k == 1 else YELLOW)
        for i in range(3):
            d = X * math.cos(i * math.pi / 3 + .3) + Y * math.sin(i * math.pi / 3 + .3)
            m.tube(c - d * 15.5, c + d * 15.5, 1.5, WHITE, 4)
        for x in (18, 42):
            m.tube((x, high + 17, s * 16), (wheel.x, wheel.y, s * 16), 2, YELLOW, 4)
        bar(m, c + Vector((14.6, 8.8, 0)), (103, 26, s * 10), .9, WHITE_DIM)
        bar(m, c + Vector((-16.4, -1, 0)), (12, high + 15.8, s * 5), .9, WHITE_DIM)
    turned(m, wheel - Z * 18, wheel + Z * 18, [(0, 3), (36, 3)], 6, STEEL)
    # Lamps that can throw a beam: two over the wheels, and one on the hoist house below.
    for s in (-1, 1):
        globe(m, wheel.x, wheel.y + 5.5, s * 16, 4)

    # The long legs behind, which take the push of the launch, and the hoist house between them.
    for s in (-1, 1):
        stripes(m, (112, 0, s * 34), (24, high + 2, s * 15), 5.4, [BLACK, YELLOW, BLACK, YELLOW, YELLOW, YELLOW, YELLOW], 4, 3.8)
        m.box(112, 2, s * 34, 18, 9, 16, STEEL_DARK, top=.75)
        m.tube((71, 98, s * 24.6), corner(100, 1, s), 2, WHITE, 4)
    for y, x, z in ((98, 71, 24), (150, 47.5, 19)):
        m.tube((x, y, -z), (x, y, z), 2.2, OCHRE, 4)
    m.box(98, 2, 0, 42, 8, 42, STEEL_DARK)
    m.box(98, 10, 0, 40, 14, 40, WHITE)
    m.box(98, 14, 0, 40.8, 5, 40.8, LAMP, GLOW)
    m.box(98, 24, 0, 44, 5, 44, YELLOW, top=.82)
    globe(m, 106, 36, 0, 3.8)
    m.box(106, 28, 0, 4, 5, 4, STEEL_DARK)

    # The loading hall over the foot of the rail, and the next containers on their way in.
    m.box(-104, 3, 0, 40, 9, 52, STEEL_DARK)
    for s in (-1, 1):
        slab(m, [(-124, 12), (-84, 12), (-84, 30), (-108, 44), (-124, 44)], s * 21 - 5, s * 21 + 5, [STEEL, WHITE, YELLOW, YELLOW, WHITE], WHITE)
        m.box(-108, 18, s * 26.4, 22, 7, 1.6, LAMP, GLOW)
        m.box(-52, 4, s * 5, 66, 3, 3, OCHRE)
    m.box(-119, 12, 0, 8, 26, 34, BLACK)
    for x, color in ((-68, WHITE), (-36, YELLOW)):
        crate(m, (x, 7, 0), X, Y, 25, 14, 12.5, color)


# --- The great machines -----------------------------------------------------
def ore_hauler(m):
    """A dump truck 49 m long on six wheels, heaped with ore. Its nose is at -x."""
    # A piece of the haul road, and the wheels, taller than a house.
    m.box(0, -7, 0, 62, 6.9, 42, UMBER, top=.93, cap_color=DUST)
    for x, wide in ((-14.5, 6.5), (4.5, 8.5), (18.5, 8.5)):
        for s in (-1, 1):
            turned(m, (x, 6.4, s * 6), (x, 6.4, s * 20), [(0, 6.6), (wide, 6.6), (wide + .5, 3.6), (wide - .4, 3)], 9, [BLACK, STEEL_DARK, YELLOW], STEEL_DARK, WHITE)
    m.box(1, 5, 0, 44, 7.5, 12.6, STEEL_DARK)
    # The tray, with the shield that reaches out over the cab.
    slab(m, [(-8, 13), (17, 13), (25.5, 20), (25.5, 27), (-12, 28.5)], -14.5, 14.5, [STEEL_DARK, STEEL, YELLOW, STEEL_DARK, YELLOW], YELLOW)
    slab(m, [(-12, 25), (-10, 28.5), (-10, 31.5), (-25.5, 31.5), (-25.5, 28.5)], -14.5, 14.5, [OCHRE, OCHRE, YELLOW, BLACK, OCHRE], YELLOW)
    for i, x in enumerate((-5, 3.5, 12, 20.5)):
        m.box(x, 14.5 + max(0, x - 17) * .9, 0, 2.6, 13 - max(0, x - 17) * .9, 31.5, WHITE)
    for s in (-1, 1):
        m.box(6.8, 26, s * 14.6, 37.4, 3, 2.2, BLACK)
    heap(m, 6.8, 0, 17.6, 11, 9, 1.0, 26, 28.6, 12.8)
    for x, z, r in ((-4, -7, 4.2), (17, 6, 4.4)):
        lump(m, x, 31, z, r, r, r)
    # The nose with its grille and lamps, and the lit cab on it.
    m.box(-17.5, 8, 0, 14, 11, 20, YELLOW)
    m.box(-24.7, 9.5, 0, 1.6, 8, 11, BLACK)
    m.box(-22, 19, 0, 7, 1.2, 28, STEEL)
    for s in (-1, 1):
        m.box(-24.8, 11.5, s * 8, 1.8, 4, 4, LAMP, GLOW)
        m.box(-25.8, 28.4, s * 10, 1.4, 2.6, 5, LAMP, GLOW)
    m.box(-18.5, 20, 3, 10.5, 2, 13, WHITE)
    m.box(-18.5, 22, 3, 10, 5, 12.4, LAMP, GLOW)
    for x in (-23.4, -13.6):
        for z in (-3, 9):
            m.box(x, 21.8, z, 1.2, 5.4, 1.2, BLACK)
    m.box(-18.5, 27, 3, 11.5, 1.6, 14, YELLOW)
    m.box(-23, 31.5, 0, 1.8, 2.4, 1.8, RED, GLOW)


def pit_dragline(m):
    """An excavator that stands on a round foot and drags a bucket in on ropes. Its boom is 88 m long."""
    # The foot, and the two shoes it walks on.
    m.lathe([(24, -10), (24, 3), (20, 4), (20, 9)], 10, [STEEL_DARK, STEEL, BLACK], 10, 0)
    for s in (-1, 1):
        slab(m, [(-16, -8), (36, -8), (36, 1), (30, 5), (-10, 5), (-16, 1)], s * 27 - 5.5, s * 27 + 5.5, [BLACK, YELLOW, YELLOW, OCHRE, YELLOW, YELLOW], YELLOW)
        turned(m, (10, 15, s * 15), (10, 15, s * 27), [(0, 8.5), (6, 8.5), (6, 3.5), (12, 3.5)], 8, [BLACK, STEEL, WHITE], None, WHITE)
        m.tube((10, 15, s * 26), (22, 4, s * 27), 2.6, WHITE, 4)
        m.tube((10, 15, s * 26), (-2, 4, s * 27), 2.6, WHITE, 4)
    # The house.
    slab(m, [(-14, 9), (36, 9), (36, 28), (30, 33), (-6, 33), (-14, 26)], -15, 15, [STEEL_DARK, BLACK, YELLOW, WHITE, YELLOW, YELLOW], YELLOW)
    m.box(11, 9.2, 0, 50.6, 4, 30.8, BLACK)
    m.box(15, 21, 0, 34, 6, 30.8, LAMP, GLOW)
    for x in (4, 12, 20, 28):
        m.box(x, 20.5, 0, 2, 7, 31.6, BLACK)
    m.shape([[Vector((x, y, z)) for y, z in ((11, -13), (11, 13), (29, 13), (29, -13))] for x in (36, 38.4, 40.8, 43.2)], [BLACK, YELLOW, BLACK], cap_color=BLACK)
    m.box(22, 33, 0, 14, 5, 20, WHITE_DIM, top=.85)
    # The cab, out at the front corner, beside the boom.
    m.box(-11, 21, 20, 14, 3, 13, WHITE)
    m.box(-11, 24, 20, 13.2, 8, 12.4, LAMP, GLOW)
    m.box(-11, 32, 20, 15.5, 2.6, 14.6, YELLOW, top=.85)
    for z in (14.2, 25.8):
        m.box(-17.2, 23.9, z, 1.5, 8.2, 1.5, BLACK)
    # The mast that holds the boom up.
    for s in (-1, 1):
        m.tube((-8, 32, s * 11), (2, 68, s * 5), 2.2, YELLOW, 4)
        m.tube((29, 32, s * 11), (2, 68, s * 5), 2.2, YELLOW, 4)
    m.tube((-3, 50, -8), (-3, 50, 8), 1.4, WHITE, 4)
    m.box(2, 65, 0, 9, 6, 15, BLACK)
    globe(m, 2, 75, 0, 4)
    # The boom.
    tip = Vector((-80, 70, 0))

    def on(t, low, s):
        """A spot on one of its four chords. The two on top have a bend."""
        a, b = Vector((-13, 11 if low else 21, s * 9)), tip + Vector((0, -1.5 if low else 1.5, s * 2.4))
        if low:
            return a.lerp(b, t)
        bend = a.lerp(b, .3) + Vector((1.32, 2.04, 0))
        return a.lerp(bend, t / .3) if t < .3 else bend.lerp(b, (t - .3) / .7)
    for s in (-1, 1):
        stripes(m, on(0, True, s), on(1, True, s), 1.5, [YELLOW, YELLOW, YELLOW, BLACK, YELLOW, BLACK])
        m.path([on(t, False, s) for t in (0, .3, 1)], [1.5, 1.5, 1.5], YELLOW, 4)
        for i in range(7):
            t = i / 7
            bar(m, on(t, i % 2 == 0, s), on(t + 1 / 7, i % 2 == 1, s), 1.1, WHITE)
        for t in (.42, 1):
            bar(m, (2, 69, s * 6), on(t, False, s), .8, WHITE_DIM)
        bar(m, (2, 69, s * 6), (33, 28.5, s * 12), .8, WHITE_DIM)
    for i in range(6):
        t = (i + 1) / 7
        for low in (True, False):
            bar(m, on(t, low, -1 if i % 2 else 1), on(t + 1 / 7, low, 1 if i % 2 else -1), 1.0, WHITE)
    turned(m, tip - Z * 4, tip + Z * 4, [(0, 6), (8, 6)], 8, BLACK, YELLOW, YELLOW)
    m.box(tip.x, tip.y + 6, 0, 4, 4, 4, RED, GLOW)
    # The bucket on its ropes, full, with its teeth towards the machine.
    c = Vector((-79, 0, 0))
    skin(m, [[c + Vector((x, y, z)) for x, z in ((-a, -w), (b, -w), (b, w), (-a, w))] for y, a, b, w in ((13, 8, 9, 7), (20, 10.5, 12, 8.5), (28, 11.5, 11, 9), (30.5, 11.5, 11, 9))],
         [OCHRE, YELLOW, BLACK], STEEL_DARK, STEEL_DARK)
    lump(m, c.x, 30, 0, 9.5, 6, 7.5)
    for z in (-6, 0, 6):
        m.tube((c.x + 8, 14.5, z), (c.x + 16, 11.5, z), 1.8, WHITE, 4, .5)
    for s in (-1, 1):
        bar(m, (tip.x, tip.y - 4, s * 3), (c.x, 46, s * 2), .8, WHITE_DIM)
        for x in (-10, 10):
            bar(m, (c.x, 46, s * 2), (c.x + x, 29, s * 8), .8, WHITE_DIM)
        bar(m, (c.x + 10, 21, s * 6), (-11.5, 14, s * 4), .8, WHITE_DIM)
    m.box(c.x, 44, 0, 5, 5, 7, YELLOW)
    # What it has pulled together.
    heap(m, c.x - 2, 0, 17, 9, 9, .55)
    moved(m, 0, (26, 0, 0))


# --- Where the crew lives ---------------------------------------------------
def pressure_dome(m, x, r):
    """A round pressure hull that swells out over its foot, with a belt of windows."""
    n = 10
    profile = [(r * .8, -9), (r * .8, 3), (r, r * .5), (r * 1.02, r * .72), (r * 1.0, r * .98), (r * .82, r * 1.42), (r * .5, r * 1.74), (r * .22, r * 1.86), (r * .22, r * 1.98)]
    looks = [STEEL_DARK, WHITE_DIM, YELLOW, 0, WHITE, WHITE, WHITE_DIM, BLACK]
    skin(m, [m.ring(x, 0, y, k, n) for k, y in profile], lambda i, k: ((LAMP, GLOW) if k % 2 else BLACK) if i == 3 else YELLOW if i in (4, 5) and k % 5 == 2 else looks[i], STEEL_DARK, YELLOW)


def airlock(m, p, way, r):
    """A lock that sticks out of a hull: a barrel, a striped collar and a lit door."""
    p, way = Vector(p), Vector(way)
    turned(m, p, p + way, [(0, r), (8, r), (8, r * 1.25), (10, r * 1.25), (12, r * 1.25), (12, r * .72)], 8, [WHITE, BLACK, YELLOW, BLACK, YELLOW], None, (LAMP, GLOW))
    m.box(p.x + way.x * 5, -9, p.z + way.z * 5, r * 1.3, p.y + 9 - r * .6, r * 1.3, STEEL_DARK)


def airlock_domes(m):
    """Three pressure domes in a row, joined by tubes, with an airlock at each end and one in front."""
    for x, r in ((-45, 18), (0, 22), (45, 18)):
        pressure_dome(m, x, r)
        m.lathe([(r * 1.36, -7), (r * .9, 5)], 10, RUST, x, 0, rough=.05)
    for s in (-1, 1):
        turned(m, (s * 19, 11, 0), (s * 31, 11, 0), [(0, 5.5), (3, 5.5), (3, 4.6), (9, 4.6), (9, 5.5), (12, 5.5)], 6, [YELLOW, YELLOW, (LAMP, GLOW), YELLOW, YELLOW])
        airlock(m, (s * 61, 10, 0), (s, 0, 0), 6)
        m.tube((s * 45, 34, 0), (s * 45, 43, 0), .8, STEEL, 4)
        m.box(s * 45, 42, 0, 2.8, 2.8, 2.8, RED, GLOW)
        airlock(m, (0, 12, s * 20), (0, 0, s), 7)
    globe(m, 0, 47.4, 0, 3.4)
    for v in m.bm.verts:
        v.co *= .87


# --- What stands about in the pit -------------------------------------------
def tethered_chunk(m):
    """A piece of the pit's wall that was blown loose and would drift off. A thick cable holds
    it to a winch on an anchor block, and four thinner ones run in to the same block."""
    # The chunk: straight cut walls and a flat top above, as the pit's steps have them, and
    # torn off underneath. It hangs at a slant.
    middle = Vector((0, 88, 0))
    lean = Matrix.Rotation(math.radians(-15), 3, "Z") @ Matrix.Rotation(math.radians(9), 3, "X")
    outline = [(-34, -9), (-23, -22), (6, -25), (27, -19), (36, 2), (24, 19), (-3, 25), (-28, 15)]
    n, rings = len(outline), []
    for h, k, dx, rough in ((-31, .16, 8, 1.5), (-21, .52, 7, 5), (-10, .84, 2, 4), (-3, 1, 0, 0), (2, .99, 0, 0), (12, .97, 0, 0), (12, .7, -10, 0), (22, .67, -11, 0)):
        rings.append([middle + lean @ Vector((x * k + dx + m.rng.uniform(-rough, rough), h + m.rng.uniform(-rough, rough) * .8, z * k + m.rng.uniform(-rough, rough))) for x, z in outline])
    skin(m, rings[3:], [SEAM, RUST, DUST, UMBER], UMBER, DUST)

    def torn(i, k, at, normal):
        """Some of what broke off along the seam."""
        if i == 0 and k in (0, 1, 4, 5):
            return ore_look(normal, m.rng)
    crust(m, rings[:4], torn)
    # The anchor: a heavy block with a winch, and the thick cable up to an eye in the rock.
    foot = [(-15, -10), (-10, -15), (10, -15), (15, -10), (15, 10), (10, 15), (-10, 15), (-15, 10)]
    cut(m, foot, [(-14, 1.1, STEEL_DARK), (4, 1, STEEL_DARK), (8, 1, YELLOW), (14, .78, WHITE_DIM)], cap=STEEL)
    turned(m, (0, 19, -9), (0, 19, 9), [(2, 6), (4, 6), (4, 4), (14, 4), (14, 6), (16, 6)], 6, [YELLOW, YELLOW, BLACK, YELLOW, YELLOW])
    eye = sum(rings[0], Vector()) / n
    stripes(m, (3, 19, 0), eye + Vector((0, 4, 0)), 1.7, [WHITE, BLACK, WHITE, BLACK, WHITE], 4)
    m.box(eye.x, eye.y - 2, eye.z, 8, 6, 8, YELLOW)
    # Four others from the rim of the chunk in to the corners of the anchor, drawn tight: it
    # pulls up, and they hold it down.
    for a, b, k in ((-1, -1, 1), (1, -1, 3), (1, 1, 5), (-1, 1, 7)):
        low, top = Vector((a * 9.5, 13, b * 11)), rings[3][k]
        bar(m, low, top, .8, WHITE_DIM)
        m.box(low.x, 7, low.z, 5, 8, 5, YELLOW, top=.8)
        m.box(top.x, top.y - 3, top.z, 6, 6, 6, YELLOW)
    # A lamp on its highest corner.
    high = max(rings[-1], key=lambda v: v.y)
    m.box(high.x * .86, high.y - 2.6, high.z * .86, 4, 5, 4, RED, GLOW)


def blast_block(m):
    """A block of rock cut free on all sides, drilled in rows, each hole with a pole and a lamp,
    and wired up for the blast."""
    cut(m, [(-25, -14), (-22, -17), (22, -17), (25, -14), (25, 14), (22, 17), (-22, 17), (-25, 14)],
        [(-9, 1.06, UMBER), (3, 1.03, VIOLET), (8, 1.015, UMBER), (10.4, 1.01, SEAM), (17, 1, RUST)], .09)
    for i in range(4):
        x = -18 + i * 12
        for z in (-11, 0, 11):
            # Dust round the hole, a rod in it, and light on its upper half.
            m.tube((x, 16.6, z), (x, 18.8, z), 3, DUST, 3, 1.2)
            turned(m, (x, 17, z), (x, 35, z), [(0, .85), (9, .85), (18, 1.0)], 3, [BLACK, (RED, GLOW)])
    for z in (-11, 0, 11):
        m.box(0 if z else 1.8, 16.8, z, 36 if z else 39.6, 1.1, 1.1, YELLOW)
    m.box(23.4, 16.8, 0, 5, 7, 8, YELLOW)
    m.box(23.4, 19.6, 0, 5.8, 2, 8.8, BLACK)


def pit_terrace(m):
    """A spur of the pit's own wall, cut straight in three steps of 36 m, as high as those of the
    land. Haul roads climb it on both sides, with a loaded truck on the one in front."""
    def level(y, x0, x1, z0, z1, c, dip=0.0):
        return [Vector((x, y + dip * x, z)) for x, z in ((x0 + c, z0), (x1 - c, z0), (x1, z0 + c), (x1, z1 - c), (x1 - c, z1), (x0 + c, z1), (x0, z1 - c), (x0, z0 + c))]
    rings = [level(-34, -154, 154, -76, 86, 27), level(14, -151, 151, -73, 83, 26, .03), level(36, -148, 148, -70, 80, 25),
             level(36, -122, 112, -48, 38, 19), level(44, -121, 111, -47, 37, 19, .035), level(50, -120, 110, -46.5, 36.5, 18, .035), level(72, -118, 108, -45, 35, 18),
             level(72, -92, 70, -24, 3, 11), level(90, -90, 68, -22.5, 1.5, 10, -.04), level(108, -88, 66, -21, 0, 10)]
    skin(m, rings, [VIOLET, RUST, DUST, UMBER, SEAM, RUST, DUST, VIOLET, UMBER], VIOLET, DUST)

    def ramp(x0, x1, low, high, foot, z0, z1):
        """A haul road from (x0, low) up to (x1, high), solid down to its foot."""
        flat = 26 if x0 > x1 else -26
        slab(m, [(x0, foot), (x0, low), (x1 + flat, high), (x1, high), (x1, foot)], z0, z1, [UMBER, DUST, DUST, UMBER, UMBER], UMBER)
    ramp(136, -40, -2, 36.3, -34, 78, 112)
    ramp(-104, 40, 34, 72.3, 34, 34, 66)
    ramp(-128, 30, -2, 36.3, -34, -104, -68)
    # The layers of the rock run on through the two in front.
    slab(m, [(-40, -34), (136, -34), (136, -3), (74, 13.4), (-40, 12.8)], 111, 112.8, VIOLET, VIOLET)
    slab(m, [(-68, 41.6), (40, 45.4), (40, 51.4), (-46, 48.4)], 65, 66.8, SEAM, SEAM)
    # The truck on its way up, as large as ore_hauler.
    start, climb = len(m.bm.verts), -math.atan2(38.3, 150)
    for x in (-15, 12):
        m.box(x, 0, 0, 13, 13, 29, BLACK)
    slab(m, [(-8, 10), (16, 10), (24, 24), (-22, 26), (-22, 22), (-9, 20)], -14, 14, [STEEL_DARK, YELLOW, YELLOW, BLACK, OCHRE, YELLOW], YELLOW)
    m.box(-17, 9, 0, 13, 9, 20, YELLOW)
    m.box(-17, 17, 2, 11, 5.5, 13, LAMP, GLOW)
    lump(m, 4, 24, 0, 18, 12, 13, .25)
    turn = Matrix.Rotation(climb, 3, "Z")
    for v in list(m.bm.verts)[start:]:
        v.co = turn @ v.co + Vector((52, 18.6, 95))
    # Lamps along the edges of the steps, in an even beat.
    for x in (-118, -78):
        m.box(x, 36, 74, 5, 7, 5, LAMP, GLOW)
    for x in (62, 92):
        m.box(x, 72, 29, 5, 7, 5, LAMP, GLOW)
    for x in (-70, -38, -6, 26):
        m.box(x, 72, -40, 5, 7, 5, LAMP, GLOW)
    moved(m, 0, (0, 0, -4))


def crate_stack(m):
    """Ore containers in a neat row, two high, ready for the launcher."""
    for z in (-7, 7):
        m.box(0, -7, z, 68, 8, 4, STEEL_DARK)
    row = [(-25.5, 0, WHITE), (-8.5, 0, YELLOW), (8.5, 0, WHITE), (25.5, 0, YELLOW), (-25.5, 1, YELLOW), (-8.5, 1, WHITE), (8.5, 1, YELLOW)]
    for x, level, color in row:
        crate(m, (x, 1 + level * 13, 0), Z, Y, 25, 14, 12.5, color)


# --- By the road itself, at true size ---------------------------------------
def ore_train_bridge(m):
    """Over the road: an ore train crosses it on a steel bridge, from a tunnel in one cut
    pillar of rock to a tunnel in the other."""
    for s in (-1, 1):
        start = len(m.bm.verts)
        shape = [(-12, -13), (9, -15), (15, -9), (15, 9), (9, 15), (-12, 13)]
        # Its steps are on the far side: the side to the road goes straight up.
        steps = [(-70, 1.3, UMBER), (-6, 1.26, VIOLET), (-6, 1.08, DUST), (8, 1.07, UMBER), (22, 1.06, RUST), (26, 1.06, SEAM), (39, 1.03, VIOLET), (39, .84, DUST), (53, .82, RUST), (65, .8, UMBER)]
        cut(m, [(x * s, z) for x, z in shape], [(y, (k, s * 12 * (k - 1), 0), color) for y, k, color in steps], .05 * s)
        moved(m, start, (s * 57, 0, 0))
        # The mouth of the tunnel, facing the road.
        m.box(s * 46, 37, 0, 3.4, 19, 16, YELLOW)
        m.box(s * 45, 39, 0, 3.4, 14.4, 12, BLACK)
        m.box(s * 44.6, 53.4, 0, 5, 1.8, 14, LAMP, GLOW)
        # The bridge: a chord below, the lacing, a striped beam above.
        z = s * 6.4
        m.tube((-47, 32.8, z), (47, 32.8, z), 1.1, WHITE, 4)
        stripes(m, (-47, 40, z), (47, 40, z), 2, [BLACK, YELLOW, YELLOW, BLACK, YELLOW, YELLOW, BLACK])
        for i in range(8):
            x = -46 + i * 11.5
            low, high = (x, 33, z), (x, 39, z)
            bar(m, low if i % 2 else high, (x + 11.5, 39 if i % 2 else 33, z), .9, WHITE)
        for x in (-24, 0, 24):
            m.box(x, 30.3, z, 7, 1.5, 3, LAMP, GLOW)
    m.box(0, 38.4, 0, 94, 3.2, 12, STEEL_DARK)
    # The train.
    for i, color in enumerate((WHITE, YELLOW, WHITE, YELLOW)):
        x = 34 - i * 16.4
        m.box(x, 42.4, 0, 15.4, 2, 5, BLACK)
        m.shape([[Vector((x + a * w, y, b * d)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w, d in ((44, 5, 3.6), (49, 7.4, 5.4))], color, cap_color=STEEL_DARK)
        lump(m, x, 49, 0, 6.8, 4, 4.8, .3)
    m.box(-32.4, 42.4, 0, 16, 2.4, 9, BLACK)
    slab(m, [(-41, 44.8), (-24.8, 44.8), (-24.8, 52.5), (-32, 52.5), (-34, 49), (-41, 48)], -4.6, 4.6, YELLOW, YELLOW)
    m.box(-28.6, 48.4, 0, 5.6, 3, 9.8, LAMP, GLOW)


def survey_pylon(m):
    """At the wall: a surveyor's rod in white and red bands, with a target that faces along
    the road and a lamp on top."""
    m.tube((8, -70, 0), (8, -4, 0), 2.6, STEEL_DARK, 4)
    stripes(m, (8, -4, 0), (8, 50, 0), 2, [WHITE, "d8431e", WHITE, "d8431e", WHITE, "d8431e", WHITE])
    m.tube((12.6, -70, 0), (9, 22, 0), 1.0, WHITE_DIM, 3)
    # The target: a diamond in four parts.
    c = Vector((7.4, 39, 0))
    for i, (a, b) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        slab(m, [(c.x, c.y), (c.x + a * 5.6, c.y), (c.x, c.y + b * 7.6)], -2.2, 2.2, YELLOW if i % 2 else BLACK, YELLOW if i % 2 else BLACK)
    m.box(8, 50, 0, 5, 6, 5, LAMP, GLOW)
    m.box(8, 56, 0, 6.6, 2, 6.6, BLACK)


def cut_tooth(m):
    """At the wall: a tooth of rock that the diggers left standing, cut back in steps, with
    the seam of ore running through it."""
    start = len(m.bm.verts)
    cut(m, [(-4.6, -5.6), (1.6, -6.8), (5, -2), (4.2, 5.8), (-4.2, 6.4)],
        [(-70, 1.05, UMBER), (-10, 1, UMBER), (7, .99, VIOLET), (9.6, .98, SEAM), (21, .97, RUST), (21, (.76, -1, 1), DUST), (36, (.72, -1.2, 1), UMBER), (39, (.71, -1.2, 1), SEAM),
         (48, (.68, -1.4, 1), RUST), (48, (.48, -2.3, 1.8), DUST), (59, (.4, -2.6, 1.8), VIOLET), (71, (.24, -3.3, 1.8), RUST)], .16, tip=-3.6)
    moved(m, start, (4.9, 0, 0))


# --- Make the kit -----------------------------------------------------------
folder = ARGS.pop() if len(ARGS) > 1 else ""
MODELS = [ore_launcher, pit_dragline, ore_hauler, airlock_domes, tethered_chunk, pit_terrace, blast_block, crate_stack, ore_train_bridge, survey_pylon, cut_tooth]
run("asteroid_pit", MODELS)
if folder:
    sizes = {}
    for name in [made.__name__ for made in MODELS]:
        data = bpy.data.objects[name].data
        xs, ys, zs = zip(*[tuple(v.co) for v in data.vertices])
        sizes[name] = (sum(len(p.vertices) - 2 for p in data.polygons), max(xs) - min(xs), max(zs), max(ys) - min(ys), min(zs))
    print("TOTAL", sum(s[0] for s in sizes.values()))
    pictures("asteroid_pit", sizes, folder, "0a0810", "4a2c30")
    print("PICTURES", folder)
