"""Asteroid mine: a hollowed-out asteroid, umber and violet-black rock with veins of
turquoise-green ore, dug out by machines in worn signal yellow, off-white and black.
There is no sun in there: light comes from warm work lamps, from the ore, and from the
molten metal of the smelter and the hot teeth of the great wheel.
  blender -b --factory-startup -P art/scenery/worlds/asteroid.py -- <folder for the .glb> [<folder for pictures>]
ore_stalactites, hook_crane and work_lamps hang from the ceiling: y = 0 is where they touch
it, and what is above that is inside the rock. shoring_frame and ore_conveyor go over the
road, mine_lamp and vein_fang stand right behind its wall.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Rock: umber, from the faces that look up to those that look down.
DUST, UMBER, UMBER_DARK, VIOLET, DEEP = "8a5a48", "673f3a", "4e2f38", "3d284a", "2a1c38"
# Ore: its fresh faces, its body and its shaded side. Darker than they look in the game,
# as what glows is drawn at nearly twice its color.
ORE_PALE, ORE, ORE_DEEP = "7cd8ba", "0abf98", "067468"
# Machines.
YELLOW, OCHRE, WHITE, WHITE_DIM, BLACK = "f7b71c", "b87c1a", "ece4d2", "aa9f90", "17131a"
STEEL, STEEL_DARK, GLASS = "6d6470", "3b343f", "2a2632"
# Lamps, and metal from white hot to nearly cold.
LAMP, HOT, MOLTEN, COOLING = "ffac70", "ffa62e", "f55a10", "b02410"
HAZARD = [YELLOW, BLACK]
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


# --- Tools ------------------------------------------------------------------
def look_of(paint, i, k):
    """What a face looks like: paint is a color, a (color, kind), a list of them with
    one for each band, or a function of the band and the side."""
    got = paint(i, k) if callable(paint) else paint[i % len(paint)] if isinstance(paint, list) else paint
    return got if isinstance(got, tuple) else (got, PLAIN)


def skin(m, rings, paint, first=None, last=None):
    """Rings with the same number of points, joined and closed round each ring. first and
    last: the look of the ends. Points in one place become one, so a skin may close on
    itself."""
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
    """The color of rock by how its face lies, as if lit softly from above, one end and both sides.
    There is no sun in the mine, so the shape has to be in the paint."""
    if normal.y > .6:
        return DUST
    side = .5 * normal.x + .45 * normal.y + .7 * abs(normal.z) - .1 + rng.uniform(-.34, .34)
    return UMBER if side > .35 else UMBER_DARK if side > -.1 else VIOLET if side > -.6 else DEEP


def ore_look(normal, rng):
    """A face of loose ore: some sparkle, some lie in the shade of others."""
    luck = rng.random() + .25 * max(normal.y, 0)
    return (ORE_PALE, GLOW) if luck > 1.0 else (ORE, GLOW) if luck > .55 else (ORE, SOFT) if luck > .25 else (ORE_DEEP, SOFT)


def crust(m, rings, tint=None):
    """Rock: rings joined with triangles, each painted by how it lies. tint(i, k, middle,
    normal) may give a face another look; i is -1 and len(rings) - 1 for the ends."""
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
    """A round piece along any line. profile: (meters from p, radius)."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    side = along.cross(Y if abs(along.y) < .9 else X).normalized()
    other = along.cross(side)
    rings = [[p + along * t + (side * math.cos(a) + other * math.sin(a)) * r for i in range(n) for a in [math.tau * (i + .5) / n]] for t, r in profile]
    skin(m, rings, paint, first or look_of(paint, 0, 0), last or look_of(paint, len(rings) - 2, 0))


def stripes(m, p, q, r, bands, n=4, r2=None):
    """A beam in bands of the same length. Neighbors of one color become one band."""
    long, r2, count = (Vector(q) - Vector(p)).length, r2 or r, len(bands)
    cuts = [i for i in range(count + 1) if i in (0, count) or bands[i] != bands[i - 1]]
    turned(m, p, q, [(long * i / count, r + (r2 - r) * i / count) for i in cuts], n, [bands[i] for i in cuts[:-1]])


def panes(m, a, b, up, out, count, gap=.35, dark=.1):
    """A row of small lit windows in a black frame on a wall, from a to b along its middle.
    up: half its height, out: how far it stands out of the wall, both as vectors. gap: the
    share of it that is frame, dark: the share of the windows with nobody in."""
    a, b = Vector(a), Vector(b)
    frame, pane = gap / (count + 1), (1 - gap) / count
    at = [0]
    for i in range(count):
        at += [at[-1] + frame, at[-1] + frame + pane]
    at.append(1)
    top, low = [[m.bm.verts.new(a.lerp(b, t) + out + up * s) for t in at] for s in (1, -1)]
    start, end = m.bm.verts.new(a - out), m.bm.verts.new(b - out)
    faces = [(m.bm.faces.new((start, top[0], low[0])), BLACK, PLAIN), (m.bm.faces.new((end, low[-1], top[-1])), BLACK, PLAIN)]
    for i in range(len(at) - 1):
        lit = m.rng.random() > dark
        faces.append((m.bm.faces.new((low[i], low[i + 1], top[i + 1], top[i])), (LAMP if lit else GLASS) if i % 2 else BLACK, GLOW if i % 2 and lit else PLAIN))
        faces += [(m.bm.faces.new((start, top[i + 1], top[i])), BLACK, PLAIN), (m.bm.faces.new((start, low[i], low[i + 1])), BLACK, PLAIN)]
    faces += [(m.bm.faces.new((start, end, top[-1])), BLACK, PLAIN), (m.bm.faces.new((start, low[-1], end)), BLACK, PLAIN)]
    m.finish_faces(faces)


def hoop(m, c, u, v, inner, outer, half, n, paint):
    """A flat ring round c, in the plane of u and v. Sides: 0 and 2 the flat ones, 1 outside, 3 inside."""
    c, w = Vector(c), u.cross(v)
    skin(m, [[c + (u * math.cos(a) + v * math.sin(a)) * r + w * s for r, s in ((inner, -half), (outer, -half), (outer, half), (inner, half))]
             for a in [math.tau * (i % n) / n for i in range(n + 1)]], paint)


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


def heap(m, x, z, r, h, n=9, share=1.0, foot=-6.0):
    """A heap that was poured out: share of it is ore, the rest is rock."""
    rings = [m.ring(x, z, foot, r * 1.12, n), m.ring(x, z, 0, r, n, rough=.08), m.ring(x, z, h * .42, r * .66, n, rough=.14), m.ring(x, z, h * .8, r * .3, n, rough=.2), m.ring(x, z, h, r * .07, n)]
    for ring in rings[2:4]:
        for p in ring:
            p.y += m.rng.uniform(-.07, .07) * h
    crust(m, rings, lambda i, k, at, normal: ore_look(normal, m.rng) if at.y > 0 and m.rng.random() < share else None)


def vein(m, points, radii, n=4, jag=0.0, deep=1.0):
    """A seam of ore along points on a rock face, half sunk into it. jag: how far it
    strays, in meters, half way from one point to the next. deep: how much of that along z."""
    if jag:
        finer, wide = [points[0]], [radii[0]]
        for p, q, a, b in zip(points, points[1:], radii, radii[1:]):
            finer += [p.lerp(q, m.rng.uniform(.4, .6)) + Vector([m.rng.uniform(-jag, jag) * k for k in (1, 1, deep)]), q]
            wide += [(a + b) / 2 * m.rng.uniform(.6, .8), b]
        points, radii = finer, wide
    rings = []

    def paint(i, k):
        luck = m.rng.random()
        return (ORE, GLOW) if luck < .62 else (ORE, SOFT) if luck < .86 else (ORE_PALE, GLOW)
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = along.cross(Z if abs(along.z) < .9 else X).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * radii[i] for j in range(n) for a in [math.tau * j / n]])
    skin(m, rings, paint, (ORE, GLOW), (ORE, GLOW))


def belt(m, p, q, wide, deep=3.0, step=8.0, high=3.4, under=STEEL_DARK, sides=YELLOW):
    """A conveyor from p to q, heaped with ore."""
    p, q = Vector(p), Vector(q)
    along, long = (q - p).normalized(), (q - p).length
    side = along.cross(Y).normalized()
    up = side.cross(along)
    count = max(int(long / step), 2)

    def at(t, s, h):
        return p + along * t + side * s + up * h
    cuts = len(under) if isinstance(under, list) else 1
    skin(m, [[at(long * i / cuts, -wide / 2, -deep), at(long * i / cuts, wide / 2, -deep), at(long * i / cuts, wide / 2 + .9, .8), at(long * i / cuts, -wide / 2 - .9, .8)] for i in range(cuts + 1)],
         lambda i, k: look_of(under, i, 0) if k == 0 else STEEL_DARK if k == 2 else sides, STEEL_DARK, STEEL_DARK)
    rings = []
    for i in range(count + 1):
        t, k = long * i / count, m.rng.uniform(.62, 1.15) * high * (.35 if i in (0, count) else 1)
        rings.append([at(t, -wide * .42, .5), at(t, -wide * .2, .5 + k * m.rng.uniform(.55, .9)), at(t, wide * m.rng.uniform(.02, .16), .5 + k), at(t, wide * .42, .5)])
    ore = [(ORE, GLOW), (ORE, GLOW), (ORE_DEEP, SOFT), (ORE_PALE, GLOW), VIOLET]
    skin(m, rings, lambda i, k: ore[m.rng.randrange(5)], ore[2], ore[2])


def tracks(m, x0, x1, y0, h, z, w, links=7, wheels=4):
    """A crawler track, with a yellow cover on the outside."""
    c, long = h * .32, x1 - x0
    low = [(x0 + c + (long - 2 * c) * i / links, y0) for i in range(links + 1)]
    outline = low + [(x1, y0 + c), (x1, y0 + h - c)] + [(x1 - c - (long - 2 * c) * i / links, y0 + h) for i in range(links + 1)] + [(x0, y0 + h - c), (x0, y0 + c)]
    slab(m, outline, z - w / 2, z + w / 2, lambda i, k: STEEL if k % 2 else BLACK, STEEL_DARK)
    out = 1 if z > 0 else -1
    face = z + out * w / 2
    m.box((x0 + x1) / 2, y0 + h * .56, face, long - h * 1.1, h * .26, h * .16, YELLOW)
    for i in range(wheels):
        x = x0 + h * .55 + (long - h * 1.1) * i / (wheels - 1)
        turned(m, (x, y0 + h * .34, face - out), (x, y0 + h * .34, face + out), [(0, h * .24), (1 + h * .07, h * .24)], 6, WHITE_DIM)


def globe(m, x, y, z, r, n=8, hood=YELLOW, cage=False):
    """A big round work lamp under a hood. cage: with a black band round its middle."""
    if cage:
        m.lathe([(r * .45, y - r * .9), (r * .98, y - r * .38), (r * 1.05, y - r * .1), (r, y + r * .3), (r * .7, y + r * .72)], n, [LAMP, BLACK, LAMP, LAMP], x, z, kind=[GLOW, PLAIN, GLOW, GLOW])
    else:
        m.lathe([(r * .45, y - r * .9), (r * .96, y - r * .4), (r, y + r * .3), (r * .7, y + r * .72)], n, LAMP, x, z, kind=GLOW)
    m.lathe([(r * 1.32, y + r * .5), (r * 1.2, y + r * .72), (r * .4, y + r * 1.4)], n, [BLACK, hood], x, z)


def moved(m, start, matrix):
    """Moves everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = matrix @ v.co


# --- The landmark -----------------------------------------------------------
def wheel_miner(m):
    """A mining machine on crawler tracks whose toothed wheel, 184 m across, is eating its
    way into a hill of ore. The teeth in the cut are hot, those on their way up are full."""
    hub, half = Vector((-52, 88, 0)), 9.0

    def spot(angle, r, z=0.0):
        a = math.radians(angle)
        return Vector((hub.x + math.cos(a) * r, hub.y + math.sin(a) * r, z))

    # The hill, with the round cut in it.
    cut = [242, 226, 210, 194, 178, 162, 147]
    behind = [(-138, 166), (-160, 171), (-181, 146), (-190, 112), (-206, 70), (-212, 28), (-222, -14)]
    rings = []
    for z in (-46, -31, -14, 14, 31, 46):
        far = abs(z) / 46
        reach = 97 + 10 * far ** 3
        ring = [Vector((-94 - 14 * far, -14, z))] + [spot(a, reach + m.rng.uniform(-1.5, 1.5), z) for a in cut]
        for x, y in behind:
            drop = (1 - .16 * far ** 2) if y > 0 else 1
            ring.append(Vector((x + 6 * far ** 2 + m.rng.uniform(-5, 5), y * drop + (m.rng.uniform(-5, 5) if y > 0 else 0), z)))
        rings.append(ring)
    for ring, z in ((rings[0], -62), (rings[-1], 62)):
        middle = Vector((-168, 54, z))
        inner = [middle + (Vector((p.x, p.y, z)) - middle) * m.rng.uniform(.45, .6) for p in ring]
        for p, q in zip(inner, ring):
            p.y = min(p.y, q.y) if q.y < 0 else p.y
        rings.insert(0 if z < 0 else len(rings), inner)

    def fresh(i, k, at, normal):
        """What the wheel has just laid bare is ore, in the middle of the cut."""
        if 1 <= k <= 6 and 2 <= i <= 4 and (i == 3 or (i + k) % 3 == 0):
            return ore_look(normal, m.rng) if m.rng.random() < .75 else (ORE_DEEP, SOFT)
    crust(m, rings, fresh)
    for edge, side in ((rings[1], rings[0]), (rings[6], rings[7])):
        # One seam across it, and one that branches off to the top.
        fork = side[3].lerp(side[12], .4) + Vector((0, 9, 0))
        vein(m, [edge[3], side[3], fork, side[3].lerp(side[12], .75) - Vector((0, 4, 0)), side[12], edge[12]], [2.6, 4, 4.8, 3.4, 3, .8], 4, 2)
        vein(m, [fork, side[6].lerp(side[11], .55), side[8], edge[8]], [3.2, 3.4, 2.6, .8], 4, 2)
    m.rock(-112, 2, 52, 17, 11, 13, UMBER, DUST, 1)
    m.rock(-150, 1, 58, 11, 8, 10, UMBER_DARK, DUST, 1)
    lump(m, -92, 3, 40, 8, 6, 7)
    lump(m, -128, 2, 66, 6, 5, 6)
    m.rock(-120, 1, -55, 15, 10, 12, UMBER, DUST, 1)
    lump(m, -98, 3, -42, 8, 6, 7)

    # The wheel: rim, spokes, hub.
    n = 32
    hoop(m, hub, X, Y, 60, 73, half, n, lambda i, k: STEEL_DARK if k == 1 else STEEL if k == 3 else BLACK if i % 4 == 0 else YELLOW)
    hoop(m, hub, X, Y, 30, 35, half * .6, 16, lambda i, k: STEEL if k in (1, 3) else WHITE)
    for i in range(8):
        a = 360 * (i + .5) / 8
        m.tube(spot(a, 10), spot(a, 62), 6, WHITE, 4, 4)
        for z in (-half - 1.2, half + 1.2):
            p = spot(a + 22.5, 66.5, z)
            m.box(p.x, p.y - 2.2, z, 4.4, 4.4, 3, LAMP, GLOW)
    turned(m, hub - Z * 27, hub + Z * 27, [(0, 7), (4, 13), (14, 13), (14, 18), (40, 18), (40, 13), (50, 13), (54, 7)], 10, [WHITE, BLACK, YELLOW, YELLOW, YELLOW, BLACK, WHITE], (LAMP, GLOW), (LAMP, GLOW))
    # Its teeth lean the way it turns: up out of the hill, over the top and down again.
    for i in range(16):
        a = 360 * i / 16
        hot, full = 158 < a < 232, 40 < a < 165

        def edge(first, last, r, wide):
            return [spot(a - first, r, -wide), spot(a - last, r, -wide), spot(a - last, r, wide), spot(a - first, r, wide)]
        m.shape([edge(-8, 7, 71, half - .5), edge(-2, 9, 82, half + .5), edge(6.5, 9, 92, half - 1.5)], [YELLOW if not hot else STEEL, WHITE if not hot else MOLTEN], [PLAIN, GLOW if hot else PLAIN], cap_color=HOT if hot else WHITE, cap_kind=GLOW if hot else PLAIN)
        if full:
            p = spot(a + 7.5, 77)
            lump(m, p.x, p.y, 0, 7, 6, 7.5)

    # The arms that hold it, and the mast with its stays.
    for s in (-1, 1):
        stripes(m, (52, 62, s * 21), (hub.x, hub.y, s * 21), 9.5, [YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, BLACK, YELLOW, BLACK], 4, 6)
        m.tube((52, 40, s * 21), (4, 74, s * 21), 3.4, STEEL, 4)
        for x in (20, -20):
            y = 62 + (52 - x) / 104 * 26
            m.box(x, y + 5, s * 21, 5, 4, 5, STEEL_DARK)
            m.box(x - 1, y + 8, s * 20, 8, 6, 6, LAMP, GLOW)
        m.tube((60, 74, s * 23), (82, 172, s * 9), 4.4, WHITE, 4, 3)
        m.tube((112, 74, s * 23), (84, 172, s * 9), 3.6, WHITE, 4, 2.6)
        m.tube((82, 170, s * 9), (hub.x, hub.y + 5, s * 22), 1.1, STEEL, 4)
        m.tube((84, 170, s * 9), (168, 101, s * 14), 1.1, STEEL, 4)
    for y, w in ((108, 34), (140, 25)):
        m.box(82, y, 0, 26 - (y - 108) * .35, 3.4, w, STEEL)
    m.box(83, 168, 0, 13, 8, 27, YELLOW, top=.8)
    m.box(83, 176, 0, 5, 5, 5, LAMP, GLOW)

    # The hull on its crawlers.
    for s in (-1, 1):
        tracks(m, 30, 146, -8, 30, s * 40, 24, 9, 5)
    m.box(88, 20, 0, 116, 9, 62, STEEL_DARK)
    m.box(88, 29, 0, 124, 3.5, 74, OCHRE)
    slab(m, [(42, 32), (142, 32), (142, 64), (128, 76), (50, 76), (42, 66)], -27, 27, [STEEL, YELLOW, YELLOW, STEEL_DARK, YELLOW, YELLOW], YELLOW)
    for s in (-1, 1):
        m.box(92, 36, s * 27, 96, 5, 1.6, BLACK)
        for y in (48.5, 60):
            panes(m, (48, y, s * 27), (122, y, s * 27), Y * 2.3, Z * s * .8, 13)
        m.box(131, 41, s * 27, 11, 27, 1.8, STEEL_DARK)
        panes(m, (28, 30.8, s * 37), (148, 30.8, s * 37), Y * 1.2, Z * s * .7, 9, .8, 0)
    # The bridge: one lit room across the front, seen from both sides.
    m.box(59, 76, 0, 26, 7, 46, WHITE)
    m.box(57.5, 83, 0, 24, 9, 43, LAMP, GLOW)
    for x in (45, 53.5, 62, 70):
        for s in (-1, 1):
            m.box(x, 82.5, s * 21.6, 1.8, 10, 1.4, BLACK)
    for z in (-14, 0, 14):
        m.box(45.4, 82.5, z, 1.4, 10, 1.8, BLACK)
    m.box(57.5, 86.7, 0, 24.8, 1.5, 43.8, BLACK)
    m.box(58, 92, 0, 30, 4.5, 50, YELLOW, top=.86)
    m.box(103, 76, 0, 40, 12, 32, WHITE, top=.9)
    for s in (-1, 1):
        turned(m, (118, 74, s * 9), (118, 112, s * 9), [(0, 3.6), (28, 3.6), (28, 4.4), (38, 4.4)], 6, [STEEL, BLACK, BLACK], None, (MOLTEN, SOFT))
    # The counterweight behind.
    m.tube((128, 72, 0), (172, 92, 0), 9, OCHRE, 4, 7)
    m.shape([[Vector((x, y, z)) for y, z in ((80, -17), (80, 17), (103, 17), (103, -17))] for x in (156, 162, 168, 174, 180, 186)], [BLACK, YELLOW, BLACK, YELLOW, BLACK], cap_color=BLACK)
    # The arm that carries the ore away, and the heap it makes.
    belt(m, (126, 44, 0), (206, 66, 0), 15, 4, 8, 4.5)
    turned(m, (207, 64.5, -8), (207, 64.5, 8), [(0, 4.5), (16, 4.5)], 8, STEEL, BLACK, BLACK)
    for s in (-1, 1):
        m.tube((146, 26, s * 9), (178, 56, s * 7), 1.8, STEEL, 4)
    rings = [m.ring(211 + d, 0, y, r, 6, rz=r * 1.3, rough=.15) for y, r, d in ((16, 6.5, 3), (32, 5, 2.4), (48, 4.4, 1.6), (62, 3.6, 0))]
    skin(m, rings, lambda i, k: (ORE_PALE, GLOW) if (i + k) % 3 == 0 else (ORE, GLOW), (ORE, GLOW), (ORE, GLOW))
    heap(m, 214, 0, 34, 24, 10, .8)


# --- The smelter ------------------------------------------------------------
def ore_smelter(m):
    """A furnace fed with ore on one side; a great pot on two pylons pours the metal into a
    pool, and from there it runs along a line of molds, cooling as it goes."""
    m.shape([plate(-2, y, 4, w, d, .16) for y, w, d in ((-12, 122, 106), (3, 122, 106))], STEEL_DARK, cap_color=STEEL)
    m.shape([plate(-2, y, 4, 124, 108, .16) for y in (.6, 2.6)], OCHRE)
    # The furnace, a bottle with glowing tap holes.
    ring = [(19, 2), (19, 12), (23, 18), (23, 27), (19, 41), (14, 60), (12, 74), (16, 78), (16, 83), (7, 90)]
    skin(m, [m.ring(-30, -14, y, r, 8) for r, y in ring], lambda i, k: ((MOLTEN, GLOW) if k % 2 else BLACK) if i == 2 else (WHITE_DIM, BLACK, 0, WHITE, WHITE, OCHRE, WHITE, BLACK, YELLOW)[i], STEEL, (MOLTEN, SOFT))
    # Its chimneys, one lower than the other.
    for x, h, r in ((8, 118, 7), (29, 103, 6.4), (49, 88, 5.8)):
        turned(m, (x, 2, -34), (x, h, -34), [(0, r * 1.5), (h * .3, r * 1.12), (h * .68, r), (h * .75, r), (h * .82, r), (h * .89, r), (h * .89, r * 1.25), (h - 2, r * 1.2)], 6,
               [STEEL, WHITE, YELLOW, BLACK, YELLOW, (MOLTEN, GLOW), STEEL_DARK], None, (MOLTEN, GLOW))
    m.box(27, 3, -34.5, 56, 9, 18, STEEL_DARK, top=.94)
    # The hall, whose saw-tooth roof shows the fire inside.
    roof = [(-8, 2), (60, 2), (60, 26)]
    paint = [STEEL, WHITE]
    for x in (60, 37, 14):
        roof += [(x, 42), (x - 22, 28)] + ([(x - 23, 27)] if x > 14 else [])
        paint += [(MOLTEN, GLOW), STEEL_DARK] + ([STEEL_DARK] if x > 14 else [])
    slab(m, roof, -28, -2, paint + [WHITE], WHITE)
    for z, s in ((-28, -1), (-2, 1)):
        panes(m, (-4, 17, z), (57, 17, z), Y * 2.2, Z * s * .8, 7, .35, 0)
    # The pot between its pylons, tipped forward.
    pot = Vector((14, 43, 20))
    for s in (-1, 1):
        x = pot.x + s * 24
        for z in (6, 34):
            turned(m, (x, 0, z), (x, 58, pot.z + (z - pot.z) * .2), [(0, 3.4), (9, 3.3), (18, 3.2), (27, 3.1), (60, 2.6)], 4, [BLACK, YELLOW, BLACK, YELLOW])
        m.box(x, 22, pot.z, 4, 3, 18, YELLOW)
        m.box(x, 38.5, pot.z, 9, 9, 9, STEEL)
        m.tube((x, 43, pot.z), (pot.x + s * 13, 43, pot.z), 3.2, STEEL_DARK, 6)
        m.box(x, 62, pot.z, 5, 5, 5, LAMP, GLOW)
    m.box(pot.x, 56, pot.z, 58, 6, 9, YELLOW)
    m.box(pot.x, 55.4, pot.z, 14, 7.2, 10, BLACK)
    start = len(m.bm.verts)
    skin(m, [m.ring(0, 0, y, r, 8) for y, r in ((-15, 9), (-11, 13), (1, 15.6), (6, 16.4), (12, 17), (12, 14.5), (9.5, 14))],
         [STEEL_DARK, STEEL, OCHRE, STEEL, (MOLTEN, GLOW), (MOLTEN, GLOW)], STEEL_DARK, (HOT, GLOW))
    moved(m, start, Matrix.Translation(pot) @ Matrix.Rotation(math.radians(38), 4, "X"))
    # What it pours, the pool, the channel and the molds.
    rings = [[Vector((pot.x + dx * w, y, z + dz)) for dx, dz in ((-1, -d), (1, -d), (1, d), (-1, d))] for y, z, w, d in ((42.6, 33, 5, 1.2), (42.9, 41, 5, 1.6), (37, 45, 4, 1.8), (22, 46, 3.2, 1.8), (3, 46, 4, 2.4))]
    skin(m, rings, lambda i, k: (HOT, GLOW) if k in (0, 2) else (MOLTEN, GLOW), (HOT, GLOW), (HOT, GLOW))
    m.shape([plate(pot.x, 2, 45, 32, 17, .3), plate(pot.x, 6.5, 45, 30, 15, .3)], STEEL_DARK, cap_color=STEEL)
    m.shape([plate(pot.x, 6, 45, 25, 10.5, .3), plate(pot.x, 7.2, 45, 24, 10, .3)], MOLTEN, GLOW, cap_kind=GLOW, cap_color=HOT)
    m.box(-22, 2, 45, 42, 4, 8, STEEL_DARK)
    m.box(-20, 5.4, 45, 46, 1.4, 4, MOLTEN, GLOW)
    for i, (color, kind) in enumerate(((HOT, GLOW), (MOLTEN, GLOW), (COOLING, GLOW), (COOLING, SOFT))):
        x = -8 - i * 13
        m.box(x, 2, 34, 9, 5, 9, STEEL)
        m.box(x, 6.4, 34, 6.4, 3, 6.4, color, kind, cap_color=None, top=.8)
        # The top of a block of metal glows like its sides.
        for f in list(m.bm.faces)[-6:]:
            for loop in f.loops:
                loop[m.uv].uv = (kind, 0)
    # The ore comes up from a heap on the left.
    belt(m, (-92, 9, -14), (-42, 85, -14), 9, 2.4, 10, 3)
    for x, y in ((-76, 31), (-60, 55)):
        for s in (-1, 1):
            m.tube((x + 4, -10, -14 + s * 9), (x, y, -14 + s * 4), 1.5, STEEL, 4)
    m.box(-38, 80, -14, 16, 13, 13, YELLOW, top=.8)
    heap(m, -94, -14, 19, 15, 8, .8)
    moved(m, 0, Matrix.Translation((27, 0, -4)))


def plate(x, y, z, w, d, cut=.25):
    """A rectangle with its corners cut off."""
    a, b, c, e = w / 2, d / 2, w / 2 * (1 - cut), d / 2 * (1 - cut)
    return [Vector((x + px, y, z + pz)) for px, pz in ((-c, -b), (c, -b), (a, -e), (a, e), (c, b), (-c, b), (-a, e), (-a, -e))]


# --- Rock from the floor to the ceiling -------------------------------------
def vein_pillar(m):
    """What the miners left standing to hold the roof up, thick at both ends, with seams of
    ore running up it and a lit gallery round its waist."""
    n = 12
    levels = [(-14, 62), (4, 52), (20, 41), (40, 32), (62, 26), (88, 21.5), (116, 20), (144, 21.5), (168, 26), (188, 33), (206, 43), (222, 56), (236, 66)]
    wobble = [m.rng.uniform(.86, 1.16) for _ in range(n)]
    rings = []
    for i, (y, r) in enumerate(levels):
        ring = m.ring(7 * math.sin(y * .021), 5 * math.sin(y * .017 + 1), y, r, n, turn=i * .1, rough=.09)
        middle = sum(ring, Vector()) / n
        rings.append([middle + (p - middle) * w + Vector((0, 0 if i in (0, 12) else m.rng.uniform(-3, 3), 0)) for p, w in zip(ring, wobble)])
    crust(m, rings)

    def seam(points, wide):
        """points: (level, side) from the bottom to the top."""
        vein(m, [rings[i][k % n] for i, k in points], [max(wide * (1 - abs(j / (len(points) - 1) - .45) * 1.1), .5) for j in range(len(points))], 4, 1.8)
    seam([(1, 1), (2, 1), (3, 2), (4, 2), (5, 3), (6, 3), (7, 2), (8, 2), (9, 1), (10, 1), (11, 0)], 4.4)
    seam([(4, 2), (5, 1), (6, 1), (7, 0), (8, 0)], 2.8)
    seam([(8, 2), (9, 3), (10, 3), (11, 4)], 3.2)
    seam([(1, 7), (2, 7), (3, 6), (4, 7), (5, 7), (6, 8), (7, 8), (8, 7), (9, 7), (10, 8), (11, 8)], 4.2)
    seam([(3, 6), (4, 5), (5, 5), (6, 6), (7, 6)], 2.6)
    seam([(2, 10), (3, 10), (4, 9), (5, 10), (6, 10), (7, 11)], 3.2)
    # Lumps where seams meet.
    for i, k, r in ((4, 2, 6), (8, 2, 6.5), (3, 6, 6.5), (1, 1, 8), (1, 7, 7), (10, 8, 7)):
        p = rings[i][k]
        lump(m, p.x, p.y, p.z, r)
    # The gallery, with lamps round it, and the lift down to the floor.
    x, z = 7 * math.sin(74 * .021), 5 * math.sin(74 * .017 + 1)
    hoop(m, (x, 74, z), Z, X, 18, 36, 1.4, 12, lambda i, k: YELLOW if k == 1 else STEEL if k == 0 else STEEL_DARK)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        c, s = math.cos(a), math.sin(a)
        m.tube((x + c * 21, 56, z + s * 21), (x + c * 33, 73, z + s * 33), 1.6, STEEL, 4)
        m.box(x + c * 34, 75, z + s * 34, 4.4, 6, 4.4, LAMP, GLOW)
    stripes(m, (x + 40, -8, z), (x + 40, 92, z), 6.4, [STEEL_DARK, YELLOW, YELLOW, YELLOW, BLACK, YELLOW, BLACK, YELLOW])
    m.box(x + 40, 92, z, 11, 5, 11, BLACK)
    for y in (18, 44, 66):
        m.box(x + 40, y, z, 9.8, 5, 9.8, LAMP, GLOW)


# --- Where the miners live --------------------------------------------------
def module(m, p, q, r, bays):
    """A pressure hull with a row of lit windows on both sides and an airlock at each end."""
    p, q = Vector(p), Vector(q)
    along, long = (q - p).normalized(), (q - p).length
    turned(m, p, q, [(0, r * .42), (2.5, r * .42), (5, r), (6.2, r), (long - 6.2, r), (long - 5, r), (long - 2.5, r * .42), (long, r * .42)], 8,
           lambda i, k: (BLACK, YELLOW, BLACK, WHITE_DIM if k < 3 else WHITE, BLACK, YELLOW, BLACK)[i], (LAMP, GLOW), (LAMP, GLOW))
    for s in (-1, 1):
        side = along.cross(Y) * s
        wall = side * r * math.cos(math.pi / 8)
        panes(m, p + along * 7.6 + wall, q - along * 7.6 + wall, Y * 2, side * .7, bays)


def crew_modules(m):
    """Five pressure hulls in a steel rack on legs, with a lift, a lock at its foot and a mast."""
    for z in (-10, 10):
        module(m, (-31, 21, z), (31, 21, z), 8, 5)
    for x in (-13, 11):
        module(m, (x, 38.5, -26), (x, 38.5, 26), 8, 5)
    module(m, (-29, 56, 0), (21, 56, 0), 8, 5)
    # The rack.
    for x in (-23.5, 21.5):
        for z in (-20.5, 20.5):
            m.tube((x * 1.12, -10, z * 1.12), (x, 48, z), 2.0, YELLOW, 4, 1.6)
            m.box(x * 1.12, -8, z * 1.12, 9, 10, 9, STEEL_DARK, top=.8)
        for y in (11, 47):
            m.tube((x, y, -20.5), (x, y, 20.5), 1.5, YELLOW if y > 40 else STEEL, 4)
    for z in (-20.5, 20.5):
        for y in (11, 47):
            m.tube((-24, y, z), (22, y, z), 1.5, YELLOW if y > 40 else STEEL, 4)
    # The lift shaft, its doors, and the lock at the bottom.
    m.box(38, -8, 0, 12, 76, 12, STEEL, cap_color=BLACK)
    m.box(38, 68, 0, 14, 4, 14, YELLOW)
    for y in (26, 42, 58):
        m.box(38, y, 0, 12.8, 3.4, 12.8, LAMP, GLOW)
    for y, x in ((21, 28), (56, 20)):
        m.box((x + 34) / 2, y - 3, 0, 34 - x, 6, 7, WHITE_DIM)
    m.box(38, -8, 14, 15, 20, 18, WHITE, top=.86)
    m.box(38, 0, 22.6, 7, 8.5, 2, LAMP, GLOW)
    m.box(38, 9, 23, 11, 1.8, 4, YELLOW)
    # The mast.
    m.tube((-10, 62, 0), (-10, 92, 0), 1.3, STEEL, 4, .7)
    m.box(-10, 78, 0, 12, 1.4, 1.4, STEEL)
    m.box(-10, 91, 0, 4, 4, 4, MOLTEN, GLOW)


# --- The conveyor on its trestles -------------------------------------------
def belt_trestle(m):
    """A conveyor that climbs on trestles from a hopper to a heap of ore."""
    p, q = Vector((-70, 13, 0)), Vector((62, 47, 0))

    def high(x):
        return p.y + (q.y - p.y) * (x - p.x) / (q.x - p.x)
    belt(m, p, q, 13, 3.6, 8, 4.6)
    xs = (-44, -12, 20, 52)
    for i, x in enumerate(xs):
        y = high(x) - 3.6
        for s in (-1, 1):
            stripes(m, (x, -10, s * (7 + y * .28)), (x, y, s * 5), 1.9, [STEEL_DARK, YELLOW, YELLOW], 4, 1.5)
            if i < 3:
                m.tube((x, 1, s * (7 + y * .24)), (xs[i + 1], high(xs[i + 1]) - 4, s * 5.4), 1.0, STEEL, 4)
        if y > 15:
            m.box(x, y * .46, 0, 2.4, 2, 12 + y * .3, STEEL)
        # Lamps, by turns on one side and the other.
        s = 1 if i % 2 else -1
        m.tube((x, y + 2, s * 8.4), (x, y + 17, s * 8.4), .7, STEEL, 4)
        globe(m, x, y + 17, s * 8.4, 2.6, 6)
    for s in (-1, 1):
        m.tube(p + Vector((14, 6.5, s * 8.2)), q + Vector((-4, 6, s * 8.2)), .6, WHITE_DIM, 4)
    # The hopper at the low end, full.
    m.shape([[Vector((-70 + a * w, y, b * w)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w in ((14, 6), (26, 13), (32, 13))], HAZARD, cap_color=STEEL_DARK)
    lump(m, -72, 32, -2, 9, 5, 8)
    lump(m, -65, 32, 4, 6.5, 5, 6)
    for a in (-1, 1):
        for b in (-1, 1):
            m.tube((-70 + a * 13, -10, b * 13), (-70 + a * 11, 27, b * 11), 1.6, STEEL, 4)
    # The drum at the high end, the ore that drops off it, and its heap.
    turned(m, q + Vector((1, -1.4, -8)), q + Vector((1, -1.4, 8)), [(0, 4), (16, 4)], 8, STEEL, BLACK, BLACK)
    m.box(q.x + 1, q.y + 7, 0, 13, 4, 17, YELLOW, top=.8)
    for s in (-1, 1):
        m.box(q.x + 1, q.y - 1, s * 9, 3, 9, 1.4, YELLOW)
    rings = [m.ring(67 + d, 0, y, r, 5, rz=r * 1.6, rough=.15) for y, r, d in ((9, 4, 2), (24, 3, 1.4), (45, 2.4, 0))]
    skin(m, rings, lambda i, k: (ORE_PALE, GLOW) if (i + k) % 2 else (ORE, GLOW), (ORE, GLOW), (ORE, GLOW))
    heap(m, 70, 0, 21, 15, 9, .8)


# --- Small things -----------------------------------------------------------
def ore_heap(m):
    """Two heaps, one of ore and one of rock with some ore left in it, and a lamp on a pole."""
    heap(m, -5, 0, 16, 12, 9, .85)
    heap(m, 14, 6, 11, 7, 7, .15)
    for x, y, z, r in ((-20, 1.5, 10, 4), (-3, 1.5, 17, 3.6), (8, 1.6, -13, 4.4), (-21, 1, -8, 3.2)):
        lump(m, x, y, z, r, r * .9, r)
    m.rock(20, 1, -8, 6, 4.4, 5, UMBER, DUST, 1)
    m.tube((11, -5, -4), (11, 21, -4), .8, OCHRE, 4, .6)
    globe(m, 11, 21, -4, 2.6, 6)


def drill_crawler(m):
    """A drill on tracks, its auger driven at a slant into the rock."""
    for s in (-1, 1):
        tracks(m, -16, 32, -4, 15, s * 14, 10, 5, 3)
    m.box(8, 8, 0, 50, 5, 24, STEEL_DARK)
    slab(m, [(-8, 13), (34, 13), (36, 20), (32, 33), (4, 33), (-8, 26)], -12, 12, [STEEL, BLACK, YELLOW, YELLOW, YELLOW, YELLOW], YELLOW)
    m.box(22, 33, 0, 20, 5, 17, WHITE, top=.85)
    for s in (-1, 1):
        m.box(20, 17, s * 12, 24, 9, 1.4, BLACK)
        turned(m, (27, 36, s * 5), (27, 47, s * 5), [(0, 1.7), (11, 1.7)], 6, STEEL, None, (MOLTEN, SOFT))
    # The cab, lit all round.
    m.box(-2, 28, 0, 14, 4, 15, WHITE)
    m.shape([[Vector((-2 + a * 6.5, y, b * 7)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (32, 35.4, 36.7, 40)], [LAMP, BLACK, LAMP], [GLOW, PLAIN, GLOW])
    for x in (-8.4, 4.4):
        for z in (-6.8, 6.8):
            m.box(x, 31.6, z, 1.8, 8.8, 1.8, BLACK)
    m.box(-2, 40, 0, 17, 3, 18, YELLOW, top=.85)
    for z in (-5, 5):
        m.box(-9.5, 43, z, 3.4, 3.4, 4.4, LAMP, GLOW)
    # Legs that hold it still.
    for x, s in ((-12, -1), (-12, 1), (30, -1), (30, 1)):
        m.path([(x, 11, s * 11), (x, 12, s * 25), (x, -1, s * 28)], [1.8, 1.6, 1.4], OCHRE, 4)
        m.box(x, -5, s * 28, 8, 5, 8, STEEL_DARK, top=.8)
    # The mast with the auger, made upright and then leaned back over the machine.
    start = len(m.bm.verts)
    for s in (-1, 1):
        stripes(m, (3, 2, s * 7.6), (3, 86, s * 7.6), 2.2, [BLACK, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, BLACK])
    for y in (14, 33, 52, 71):
        m.box(4.6, y, 0, 2.4, 2.4, 15, STEEL)
    m.box(1, 85, 0, 12, 7, 21, YELLOW, top=.8)
    m.box(1, 92, 0, 4, 4, 4, LAMP, GLOW)
    m.box(-3, 60, 0, 13, 11, 12, WHITE)
    m.box(-3, 71, 0, 9, 4, 9, BLACK)
    rings = []
    for i in range(17):
        y, k = -10 + i * 4.3, min(1, .25 + i * .3)
        rings.append([Vector((-3 + math.cos(a) * r * k, y, math.sin(a) * r * k)) for j in range(6) for a in [math.tau * j / 6 + i * .62] for r in [(6.4, 2.6)[j % 2]]])
    skin(m, rings, lambda i, k: (MOLTEN, SOFT) if i < 4 else STEEL if k % 2 else WHITE, STEEL, STEEL)
    moved(m, start, Matrix.Translation((-37, 0, 0)) @ Matrix.Rotation(math.radians(-14), 4, "Z"))
    for s in (-1, 1):
        m.tube((-2, 22, s * 9), (-24, 41, s * 7.6), 1.7, STEEL, 4)
    m.path([(18, 38, 9), (4, 60, 11), (-14, 66, 8), (-22, 63, 4)], [1, 1, 1, 1], BLACK, 4)
    # The hole it makes.
    heap(m, -40, 0, 18, 8, 9, .3)
    for x, z, r in ((-56, 9, 4.4), (-47, -17, 4), (-33, 19, 3.6)):
        lump(m, x, 2, z, r)


def ore_wagons(m):
    """A small train on its rails: an engine and three tubs of ore."""
    m.box(0, -7, 0, 80, 7.6, 15, UMBER_DARK, top=.92, cap_color=UMBER)
    for i in range(6):
        m.box(-32.5 + i * 13, .4, 0, 3, 1, 13, OCHRE)
    for z in (-3.6, 3.6):
        m.box(0, 1.2, z, 73, 1.2, 1.2, STEEL)

    def wheels(xs):
        for x in xs:
            m.tube((x, 4, -4.6), (x, 4, 4.6), 1.9, BLACK, 5)
    for i, color in enumerate((YELLOW, WHITE, YELLOW)):
        x = 25.5 - i * 18
        m.shape([[Vector((x + a * w, y, b * d)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w, d in ((6, 5.4, 3.4), (11.4, 7.6, 6), (12.8, 7.6, 6))], [color, BLACK], cap_color=STEEL_DARK)
        lump(m, x, 12.6, 0, 7, 4.4, 5.4, .3)
    m.box(7, 4.8, 0, 55, 1.6, 4, STEEL_DARK)
    # The tubs share an axle where they meet.
    wheels((32, 16.5, -1.5, -18, -26, -34.5))
    m.box(-29, 4.8, 0, 19, 2, 9, BLACK)
    slab(m, [(-39, 6.6), (-19.5, 6.6), (-19.5, 12), (-30, 12.6), (-39, 11)], -5, 5, YELLOW, YELLOW)
    m.box(-25, 12, 0, 9.4, 4.6, 9, LAMP, GLOW)
    m.box(-25, 16.4, 0, 11.4, 1.8, 11, BLACK)
    m.box(-39.2, 7.8, 0, 1.6, 2.6, 6, LAMP, GLOW)


# --- From the ceiling: y = 0 is where they touch it -------------------------
def ore_stalactites(m):
    """Five stalactites whose tips are ore, and more ore in the rock they grow from."""
    rings = [m.ring(0, 0, y, r, 9, rz=r * .8, rough=.1) for y, r in ((15, 47), (2, 45), (-7, 30), (-10, 12))]
    crust(m, rings)
    for x, z, long, r, n in ((-4, 2, 90, 17, 7), (23, -6, 66, 13, 6), (-28, 9, 57, 12, 6), (12, 21, 44, 10, 5), (-17, -20, 36, 9, 5)):
        lean, turn = (m.rng.uniform(-.05, .05), m.rng.uniform(-.05, .05)), m.rng.uniform(0, 6)
        levels = [(-.08, 1.3), (.06, 1.0), (.2, .72), (.36, .54), (.52, .4), (.68, .27), (.84, .14), (1, .02)]
        rings = [m.ring(x + lean[0] * t * long, z + lean[1] * t * long, -t * long, r * k, n, turn + t * 2, rough=.1 if t < 1 else 0) for t, k in levels]

        def tip(i, k, at, normal):
            if i >= 5:
                return ore_look(normal, m.rng)
            if i == 4 and k % 2 or i == 3 and k == 1:
                return ORE, GLOW
        crust(m, rings, tip)
    for x, y, z, r in ((8, -8, 9, 7), (-16, -8, 13, 6), (31, -5, 8, 6), (4, -8, -18, 6)):
        lump(m, x, y, z, r, r * .8, r)


def hook_crane(m):
    """A crane that runs on a girder under the ceiling, its hook let down 50 m."""
    # The hangers, and the plates they are bolted on with.
    for x in (-42, -14, 14, 42):
        m.box(x, -1.5, 0, 12, 4, 20, STEEL_DARK)
        for s in (-1, 1):
            m.tube((x, 12, s * 7), (x, -17, s * 4.5), 1.7, STEEL, 4)
    # The girder.
    for s in (-1, 1):
        stripes(m, (-54, -19, s * 5), (54, -19, s * 5), 3.6, [BLACK, YELLOW, BLACK, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, BLACK, YELLOW, BLACK])
    for x in (-54, 54):
        m.box(x, -23, 0, 5, 8, 18, STEEL_DARK)
        globe(m, x, -28.4, 0, 3.8, 6)
    for x in (-32, -8, 34):
        m.box(x, -20, 0, 3, 2.4, 9, STEEL)
    # Work lamps under it.
    for x in (-32, -8, 34):
        m.shape([m.ring(x, 0, y, r, 6) for y, r in ((-29, 5.4), (-24.4, 2.4), (-21, 1.4))], [BLACK, STEEL], cap_color=STEEL)
        m.lathe([(3.4, -30.6), (4.8, -28.8)], 6, LAMP, x, 0, kind=GLOW, cap_kind=GLOW)
    # The trolley with its winch and its cab.
    m.box(12, -16, 0, 20, 6.5, 19, YELLOW, top=.9)
    turned(m, (12, -9.5, -6), (12, -9.5, 6), [(0, 4.4), (12, 4.4)], 8, STEEL, BLACK, BLACK)
    m.box(12, -29, 0, 14, 6, 14, STEEL_DARK)
    m.box(25, -37, 0, 11, 13, 11, WHITE, top=1.0)
    m.box(25.4, -34.4, 0, 11.6, 6, 11.8, LAMP, GLOW)
    m.box(25, -24, 0, 8, 3, 13, YELLOW)
    # The cables, the block and the hook.
    for a in (-1, 1):
        for b in (-1, 1):
            m.tube((12 + a * 3.4, -28, b * 3.4), (12 + a * 2.4, -55, b * 2.4), .55, STEEL, 4)
    m.box(12, -65, 0, 11, 11, 9, YELLOW, top=.8)
    m.box(12, -62, 0, 11.6, 3, 9.6, BLACK)
    m.tube((12, -64, 0), (12, -70, 0), 2, STEEL, 6)
    path, sizes = [], []
    for i in range(9):
        a = math.radians(95 - i * 33)
        path.append(Vector((12 + math.cos(a) * 7, -77 + math.sin(a) * 7, 0)))
        sizes.append((1.8, 2.2, 2.6, 2.9, 3, 2.8, 2.3, 1.7, .5)[i])
    m.shape([[p + (r * math.cos(t) * (p - Vector((12, -77, 0))).normalized() + Z * math.sin(t) * r) for j in range(6) for t in [math.tau * j / 6]] for p, r in zip(path, sizes)],
            [YELLOW, YELLOW, BLACK, YELLOW, BLACK, YELLOW, BLACK, YELLOW])


def work_lamps(m):
    """Five round lamps on a cable that is slung from the ceiling between three bolts."""
    bolts = [(-58, 0), (0, 0), (58, 0)]
    for x, z in bolts:
        m.shape([m.ring(x, z, y, r, 6) for y, r in ((12, 2), (0, 2), (0, 6), (-4, 5), (-7, 2))], [STEEL, STEEL_DARK, YELLOW, BLACK])
    for a, b in ((-58, 0), (0, 58)):
        points = [Vector((a + (b - a) * t, -6 - 4 * t * (1 - t) * 13, 0)) for t in (0, .17, .33, .5, .67, .83, 1)]
        m.path(points, [.9] * 7, BLACK, 3)
    drops = [(-48.3, 13, 5.2), (-29, 13, 6.4), (0, 21, 7.4), (29, 13, 6.4), (48.3, 13, 5.2)]
    for x, down, r in drops:
        t = (x % 58) / 58
        y = -6 - 4 * t * (1 - t) * 13
        m.tube((x, y + .4, 0), (x, y - down, 0), .8, BLACK, 3)
        low = y - down - r * 1.3
        globe(m, x, low, 0, r, 8, YELLOW, True)


# --- By the road itself, at true size ---------------------------------------
def shoring_frame(m):
    """Over the road: steel mine shoring that holds up an arch of rock."""
    # The rock, between an inner and an outer line, wedged behind the steel.
    line = [((51, -70), (84, -70)), ((52, -34), (76, -34)), ((51, 2), (75, 0)), ((52, 34), (77, 36)), ((49, 45.5), (62, 66)), ((25, 45), (33, 76)), ((2, 45.5), (2, 71))]
    line = [((-a[0], a[1]), (-b[0], b[1])) for a, b in line] + line[-2::-1]
    rings = []
    for i, (a, b) in enumerate(line):
        a, b, end = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0)), i in (0, len(line) - 1)
        b += (b - a) * (0 if end else m.rng.uniform(-.14, .14))
        d = m.rng.uniform(11.5, 13.5)
        near, far = a.lerp(b, m.rng.uniform(.3, .42)), a.lerp(b, m.rng.uniform(.62, .74))
        rings.append([a + Z * d * .8, near + Z * d * m.rng.uniform(1, 1.3), far + Z * d * m.rng.uniform(.9, 1.15), b + Z * d * .5,
            b - Z * d * .5, far - Z * d * m.rng.uniform(.9, 1.15), near - Z * d * m.rng.uniform(1, 1.3), a - Z * d * .8])
    crust(m, rings)
    vein(m, [rings[i][k] + Z * .3 for i, k in ((2, 2), (3, 1), (4, 1), (5, 2), (6, 1), (7, 1), (8, 2))], [.6, 2.8, 2.2, 3.0, 2.2, 2.6, 1.2], 4, 2.4, 0)
    vein(m, [rings[i][k] - Z * .3 for i, k in ((11, 5), (10, 6), (9, 6), (8, 6), (7, 6), (6, 6), (5, 6))], [.6, 2.8, 2.2, 3.0, 2.2, 2.6, 1.2], 4, 2.4, 0)
    # Two frames of steel: posts, beam, and braces in the corners.
    for z in (-10, 10):
        for s in (-1, 1):
            turned(m, (s * 45.5, -70, z), (s * 45.5, 41, z), [(0, 5.4), (66, 4.8), (72, 4.8), (78, 4.8), (84, 4.8), (90, 4.8), (111, 4.8)], 4, [STEEL_DARK, YELLOW, BLACK, YELLOW, BLACK, YELLOW])
            m.tube((s * 44.5, 27, z), (s * 25.5, 43, z), 2.4, WHITE, 4)
            # The lamps in the corners.
            m.box(s * 38.8, 37.4, z * 1.42, 7.6, 1.8, 6, BLACK)
            m.box(s * 38.8, 32.6, z * 1.42, 6, 5, 4.6, LAMP, GLOW)
        stripes(m, (-55, 43, z), (55, 43, z), 5.2, [YELLOW, BLACK, YELLOW, YELLOW, YELLOW, BLACK, YELLOW], 4)
    # What ties them.
    for s in (-1, 1):
        m.tube((s * 45.5, 20, -10), (s * 45.5, 20, 10), 1.8, STEEL, 4)
    for x in (-19, 19):
        m.tube((x, 43, -10), (x, 43, 10), 2, STEEL, 4)


def ore_conveyor(m):
    """Over the road: a conveyor on two towers that carries ore across it into a bin."""
    glow = [STEEL_DARK, (ORE, GLOW), STEEL_DARK, (ORE, GLOW), (ORE, GLOW), STEEL_DARK, (ORE, GLOW), STEEL_DARK]
    p, q = Vector((-76, 40, 0)), Vector((62, 58, 0))

    def high(x):
        return p.y + (q.y - p.y) * (x - p.x) / (q.x - p.x)
    belt(m, p, q, 13, 4, 8.6, 4.6, glow, YELLOW)
    # A rail on struts along both sides.
    for s in (-1, 1):
        m.tube(p + Vector((4, 9, s * 8.4)), q + Vector((-6, 9, s * 8.4)), 1.1, WHITE, 4)
        for i in range(5):
            x = -68 + i * 29
            m.tube((x, high(x) - 1, s * 7.6), (x, high(x) + 9, s * 8.4), .9, BLACK, 4)
    # The towers.
    for x, out in ((-51, -1), (51, 1)):
        top = high(x) - 4
        for s in (-1, 1):
            m.tube((x + out * 13, -70, s * 16), (x + out * 4.5, -4, s * 11), 2.6, STEEL_DARK, 4)
            stripes(m, (x + out * 4.5, -4, s * 11), (x, top, s * 6), 2.6, [BLACK, YELLOW, BLACK, YELLOW, YELLOW], 4, 2.2)
        for y, w, dx in ((-36, 27, 8.6), (16, 18, 2.8)):
            m.box(x + out * dx, y, 0, 3, 3, w, STEEL)
        # Lamps that hang over the edges of the road.
        for s in (-1, 1):
            m.tube((x - out * 1, top - 2, s * 9.4), (x - out * 9, top - 2, s * 9.4), .9, STEEL, 4)
            m.box(x - out * 9, top - 5.4, s * 9.4, 6.4, 1.8, 6.4, BLACK)
            m.box(x - out * 9, top - 10, s * 9.4, 5, 5, 5, LAMP, GLOW)
    # The bin it ends in, which shows how full it is.
    turned(m, q + Vector((2, -1.6, -8)), q + Vector((2, -1.6, 8)), [(0, 4), (16, 4)], 8, STEEL, BLACK, BLACK)
    m.shape([[Vector((71 + a * w, y, b * w)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w in ((4, 4), (17, 11), (30, 11), (38, 11), (43, 11))], [STEEL, YELLOW, ORE, BLACK], [PLAIN, PLAIN, GLOW, PLAIN], cap_color=STEEL_DARK)
    lump(m, 71, 43, 0, 9.4, 7, 9.4)
    for a in (-1, 1):
        for b in (-1, 1):
            # Clear of the tower, which spreads toward them.
            m.tube((76 + a * 6, -70, b * 13), (71 + a * 9.6, 18, b * 9.6), 1.8, STEEL_DARK, 4)


def mine_lamp(m):
    """At the wall: a banded post with a big round lamp, and a small one lower down."""
    turned(m, (8.4, -70, 0), (8.4, 41, 0), [(0, 3.2), (68, 2.5), (75, 2.5), (82, 2.5), (89, 2.5), (96, 2.5), (111, 2.1)], 4, [STEEL_DARK, YELLOW, BLACK, YELLOW, BLACK, YELLOW])
    m.tube((10.4, 40, 0), (3.6, 40, 0), 1.5, STEEL, 4)
    m.tube((8.4, 28, 0), (4.6, 39, 0), 1, STEEL, 3)
    globe(m, 4.7, 33, 0, 3.5, 6, WHITE)
    m.box(5.6, 3.5, 0, 2.4, 13, 2.6, LAMP, GLOW)


def vein_fang(m):
    """At the wall: a fang of rock that leans to the road, a smaller one at its side, and a
    seam of ore that runs up to its point."""
    def fang(levels, n, z, tip):
        rings = []
        for i, (y, x, r) in enumerate(levels):
            still = i in (0, len(levels) - 1)
            rings.append([Vector((min(max(x + math.cos(a) * r * k, .05), 13.9), y + (0 if still else m.rng.uniform(-2.5, 2.5)), z + math.sin(a) * r * 1.2 * k))
                          for j in range(n) for a in [math.tau * (j + .5) / n + i * .1] for k in [1 if still else m.rng.uniform(.84, 1.08)]])
        crust(m, rings, lambda i, k, at, normal: ore_look(normal, m.rng) if i == tip else None)
        return rings
    rings = fang(((-70, 7, 6.8), (-10, 7, 6.8), (8, 7.3, 6.4), (26, 6.6, 5), (45, 5, 3.2), (66, 1.6, .4)), 6, -2, 4)
    fang(((-46, 8.4, 1), (-12, 9, 4.2), (6, 9.6, 3.6), (20, 9.4, 2.4), (36, 7.6, .3)), 5, 8, 3)
    vein(m, [rings[i][k] + Vector((max(1.5 - rings[i][k].x, 0), 0, 0)) for i, k in ((1, 2), (2, 2), (3, 3), (4, 2))], [.4, 1.6, 1.1, 1.5], 3, .8)


# --- Make the kit -----------------------------------------------------------
HANGS = ["ore_stalactites", "hook_crane", "work_lamps"]
folder = ARGS.pop() if len(ARGS) > 1 else ""
MODELS = [wheel_miner, ore_smelter, vein_pillar, crew_modules, belt_trestle, ore_heap, drill_crawler, ore_wagons,
    ore_stalactites, hook_crane, work_lamps, shoring_frame, ore_conveyor, mine_lamp, vein_fang]
run("asteroid", MODELS)
if folder:
    # For the pictures only: what hangs from the ceiling stands on its lowest point, as the
    # floor would hide it otherwise.
    sizes = {}
    for name in [made.__name__ for made in MODELS]:
        data = bpy.data.objects[name].data
        if name in HANGS:
            low = min(v.co.z for v in data.vertices)
            for v in data.vertices:
                v.co.z -= low
        if name in ("mine_lamp", "vein_fang"):
            for v in data.vertices:
                v.co.x -= 7
        xs, ys, zs = zip(*[tuple(v.co) for v in data.vertices])
        sizes[name] = (sum(len(p.vertices) - 2 for p in data.polygons), max(xs) - min(xs), max(zs), max(ys) - min(ys), min(zs))
    # The pillar is so deep that it needs more room than its height for its picture.
    sizes["vein_pillar"] = sizes["vein_pillar"][:1] + (310,) + sizes["vein_pillar"][2:]
    pictures("asteroid", sizes, folder, "120b10", "2b1c22")
    print("PICTURES", folder)
