"""What rushes past in the first nine worlds: for each one model that goes over the road
(<world>_over) and two slim ones that stand right behind its wall (<world>_edge and
<world>_edge2), all in assets/scenery/roadside.glb. No window:
  blender -b --factory-startup -P art/scenery/roadside.py -- <folder for the .glb> [<folder for pictures>]
At true size, the game does not enlarge them. y = 0 is the surface of the road and the
feet go down to y = -70. over: x = 0 is the middle of the road, and from x -38 to 38 and
y -3 to 30 nothing is in the way. edge: x = 0 is the side to the road, and the model lies
at x = 0 to 14. The colours are those of make_scenery.py.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from kit import *

FOOT = -70
RED_LIGHT, LAMP = "ff4a3a", "ffd890"


# --- Tools -------------------------------------------------------------------
def skin(m, rings, paint, tip=None, cuts=(), kind=PLAIN):
    """Rings of points skinned together, with a point on the last one if there is a tip.
    paint: a colour, or what gives one from the middle and the normal of a face, or a
    colour and what the face does. cuts: heights to cut the faces at, so that a colour can
    end there in a straight line."""
    bm = m.bm
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rows[0])
    faces = [bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j])) for a, b in zip(rows, rows[1:]) for j in range(n)]
    faces.append(bm.faces.new(rows[0]))
    if tip:
        top = bm.verts.new(tip)
        faces += [bm.faces.new((rows[-1][j], rows[-1][(j + 1) % n], top)) for j in range(n)]
    else:
        faces.append(bm.faces.new(rows[-1]))
    for y in cuts:
        parts = {e for f in faces for e in [f, *f.edges, *f.verts]}
        made = bmesh.ops.bisect_plane(bm, geom=list(parts), dist=.01, plane_co=(0, y, 0), plane_no=(0, 1, 0))
        faces = [e for e in made["geom"] if isinstance(e, bmesh.types.BMFace)]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    done = []
    for f in faces:
        c = paint(f.calc_center_median(), f.normal) if callable(paint) else paint
        done.append((f, *c) if isinstance(c, tuple) else (f, c, kind))
    m.finish_faces(done)


def block(m, x0, x1, y0, y1, z0, z1, color, kind=PLAIN, top=None):
    """A box between two corners. One that glows does so on all its sides, as the lights
    over the road are seen from below."""
    x0, x1 = sorted((x0, x1))
    rings = [[Vector((x, y, z)) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))] for y in (y0, y1)]
    if kind == GLOW:
        skin(m, rings, color, kind=GLOW)
    else:
        m.shape(rings, color, kind, True, top or color)


def prism(m, points, z0, z1, color, kind=PLAIN):
    """A flat outline of (x, y) points, as thick as from z0 to z1."""
    skin(m, [[Vector((x, y, z)) for x, y in points] for z in (z0, z1)], color, kind=kind)


def sweep(m, path, n, paint, rough=0.0, flat=1.0, cuts=(), kind=PLAIN):
    """Round, along a path of (x, y, z, radius) that runs in the picture plane. An end at
    the foot is cut off level."""
    rings = []
    for i, (x, y, z, r) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        along = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
        side = Vector((-along.y, along.x, 0))
        rings.append([Vector((x, y, z)) + (side * math.cos(t) + Vector((0, 0, flat)) * math.sin(t)) * r * (1 + m.rng.uniform(-rough, rough))
            for j in range(n) for t in [math.tau * (j + .5) / n]])
        if y == FOOT:
            for p in rings[-1]:
                p.y = FOOT
    skin(m, rings, paint, cuts=cuts, kind=kind)


def arch(m, stations, paint, rough=0.0, cuts=()):
    """Rock over the road. stations, from the left foot to the right one: x and y of the
    inner side, x and y of the outer side, and how deep it is. It only gets rough away
    from the opening."""
    rings, u = [], m.rng.uniform
    for ix, iy, ox, oy, deep in stations:
        inner, outer = Vector((ix, iy, 0)), Vector((ox, oy, 0))
        ends = iy == FOOT
        def at(k, z, wild):
            return inner.lerp(outer, k + (0 if ends else u(0, rough) if k < .1 else u(-rough, rough) * wild)) + Vector((0, 0, z * deep / 2 * u(1 - rough, 1 + rough)))
        rings.append([at(0, -.6, 1), at(0, .6, 1), at(.45, 1, 1), at(1, .62, 1), at(1, -.62, 1), at(.45, -1, 1)])
    skin(m, rings, paint, cuts=cuts)


def panes(m, wall, at, u0, u1, y0, y1, cols, rows, share, colors):
    """Lit windows: flat pieces a hand in front of a wall, some of them two wide. wall: "x"
    or "z" and which way it looks, at: where the wall is, u0 to u1: from where to where."""
    axis, out = wall[0], 1 if wall[1] == "+" else -1
    w, h = (u1 - u0) / cols, (y1 - y0) / rows
    for r in range(rows):
        c = 0
        while c < cols:
            wide = 2 if c < cols - 1 and m.rng.random() < .3 else 1
            if m.rng.random() < share:
                a, b = u0 + (c + .17) * w, u0 + (c + wide - .17) * w
                low, high = y0 + (r + .25) * h, y0 + (r + .75) * h
                d = at + out * .25
                corners = [(a, low), (b, low), (b, high), (a, high)]
                face = m.bm.faces.new([m.bm.verts.new((u, y, d) if axis == "z" else (d, y, u)) for u, y in corners])
                face.normal_update()
                if (face.normal.z if axis == "z" else face.normal.x) * out < 0:
                    face.normal_flip()
                value = rgb(m.rng.choice(colors))
                for loop in face.loops:
                    loop[m.paint] = value
                    loop[m.uv].uv = (GLOW, 0)
            c += wide


def gem(m, base, tip, r, color, n=6, bright=(), neck=.74, foot=.8, turn=0.0):
    """A crystal. bright: which of its sides glow in full."""
    base, tip = Vector(base), Vector(tip)
    along = (tip - base).normalized()
    side = along.cross(Vector((0, 0, 1))).normalized()
    other = along.cross(side)
    rows = [[m.bm.verts.new(at + (side * math.cos(a) + other * math.sin(a)) * k) for j in range(n) for a in [turn + math.tau * (j + .5) / n]] for at, k in ((base, r * foot), (base.lerp(tip, neck), r))]
    top = m.bm.verts.new(tip)
    faces = [(m.bm.faces.new(rows[0]), color, SOFT)]
    for j in range(n):
        k = (j + 1) % n
        kind = GLOW if j in bright else SOFT
        faces += [(m.bm.faces.new((rows[0][j], rows[0][k], rows[1][k], rows[1][j])), color, kind), (m.bm.faces.new((rows[1][j], rows[1][k], top)), color, kind)]
    m.finish_faces(faces)


# --- City at night -------------------------------------------------------------
# The game's own blocks here are drawn by shaders/building.gdshader: these are its wall
# and its two window colours.
CITY, CITY2, SILL = "33364d", "2a2d42", "4a4e6b"
WARM, COLD, LINE = "ffc389", "95ccff", "35cfff"


def city_over(m):
    """Two towers and a building between them, right across the road."""
    lit = [WARM, WARM, COLD]
    for x0, x1, top, z in ((-69, -41, 86, 15), (41, 66, 68, 13)):
        block(m, x0, x1, FOOT, top, -z, z, CITY)
        block(m, x0 - .8, x1 + .8, top, top + 2.5, -z - .8, z + .8, SILL)
        for s in "+-":
            panes(m, "z" + s, z if s == "+" else -z, x0 + 1, x1 - 1, -50, top - 2, 4, round((top + 48) / 7), .42, lit)
        inner, out = (x1, "x+") if x1 < 0 else (x0, "x-")
        panes(m, out, inner, -z + 1, z - 1, -22, 33, 4, 8, .45, lit)
        panes(m, out, inner, -z + 1, z - 1, 60, top - 2, 4, max(1, round((top - 62) / 7)), .5, lit)
    block(m, -63, -47, 88.5, 98, -8, 8, CITY2)
    m.box(-55, 98, 0, 1.4, 9, 1.4, SILL)
    m.box(-55, 106, 0, 2.6, 2.6, 2.6, RED_LIGHT, GLOW)
    m.box(56, 70.5, -3, 10, 5, 10, CITY2)
    # The part over the road, with a line of light under both its edges.
    block(m, -42, 42, 34.5, 59, -10, 10, CITY2)
    for y0, y1 in ((33, 35), (58.5, 61)):
        block(m, -41.5, 41.5, y0, y1, -11, 11, SILL)
    for s in (-1, 1):
        block(m, -41, 41, 31.6, 33.4, s * 10 - .8, s * 10 + .8, LINE, GLOW)
        panes(m, "z" + ("+" if s > 0 else "-"), s * 10, -40, 40, 36, 58, 12, 3, .62, lit)
    m.box(12, 61, 0, 20, 5, 12, CITY2)


def city_edge(m):
    """A slim block with lit windows, and a line of light on its corner to the road."""
    lit = [WARM, WARM, COLD]
    block(m, 1.2, 13.4, FOOT, 60, -6.5, 6.5, CITY)
    block(m, .6, 14, 60, 62, -7.1, 7.1, SILL)
    block(m, 4, 11, 62, 68, -4, 4, CITY2)
    block(m, 0, 1.4, -4, 60, -.8, .8, LINE, GLOW)
    for s in "+-":
        panes(m, "z" + s, 6.5 if s == "+" else -6.5, 1.8, 12.8, -36, 59, 2, 15, .62, lit)
    panes(m, "x-", 1.2, 1.2, 6.2, -1, 59, 1, 9, .6, lit)
    panes(m, "x-", 1.2, -6.2, -1.2, -1, 59, 1, 9, .6, lit)


def city_edge2(m):
    """A thin tower where whole floors are lit, with a mast and a red light."""
    rows, colors, kinds = [FOOT], [], []
    for y, color in ((-30, WARM), (2, WARM), (18, COLD), (34, WARM), (50, WARM), (66, COLD)):
        rows += [y, y + 3.2]
        colors += [CITY, color]
        kinds += [PLAIN, GLOW]
    rows.append(78)
    m.shape([[Vector((x, y, z)) for x, z in ((2, -5), (11.5, -5), (11.5, 5), (2, 5))] for y in rows], colors + [CITY], kinds + [PLAIN], True, SILL)
    block(m, 10.8, 13.8, FOOT, 83, -2.4, 2.4, CITY2)
    m.box(6.5, 78, 0, 1, 9, 1, SILL)
    m.box(6.5, 87, 0, 2.2, 2.2, 2.2, RED_LIGHT, GLOW)


# --- Neon city -----------------------------------------------------------------
WALL, WALL2, TRIM, BOARD = "20263c", "2b2444", "3b4262", "0c0a16"
CYAN, PINK, GOLD, LIME, VIOLET = "2fe6ff", "ff3fa8", "ffb347", "7dff6a", "9a5cff"


def neon_over(m):
    """Two towers, a bridge of light between them, and a sign with arrows on it."""
    block(m, -70, -42, FOOT, 62, -15, 15, WALL, WINDOWS)
    block(m, -71, -40.5, 62, 64.6, -16, 16, CYAN, GLOW)
    block(m, -66, -46, 64.6, 92, -11, 11, WALL, WINDOWS)
    block(m, -67, -45, 92, 94.4, -12, 12, CYAN, GLOW)
    m.box(-56, 94.4, 0, 2.4, 12, 2.4, TRIM, top=.4)
    m.box(-56, 106, 0, 3, 3, 3, PINK, GLOW)
    block(m, 42, 68, FOOT, 80, -13, 13, WALL2, WINDOWS)
    block(m, 45, 65, 80, 87, -10, 10, TRIM)
    for s in (-1, 1):
        block(m, 53, 57, -20, 76, s * 13.6 - 1, s * 13.6 + 1, PINK, GLOW)
        # The light on the way in, up both towers and across.
        block(m, -43, -40.4, -10, 36, s * 12 - 1, s * 12 + 1, CYAN, GLOW)
        block(m, 40.4, 43, -10, 36, s * 12 - 1, s * 12 + 1, PINK, GLOW)
        block(m, -42, 42, 32.4, 34.4, s * 7 - 1, s * 7 + 1, VIOLET, GLOW)
    block(m, -43, 43, 34, 47, -8, 8, WALL2, WINDOWS, TRIM)
    block(m, -42.5, 42.5, 38.6, 41.6, -9, 9, GOLD, GLOW)
    block(m, -42.5, 42.5, 46, 48, -9, 9, TRIM)
    for x in (-24, 0, 24):
        m.box(x, 47, 0, 2.4, 8, 2.4, TRIM)
    block(m, -33, 33, 53, 80, -1.6, 1.6, BOARD)
    for y in (52, 79):
        block(m, -34, 34, y, y + 2.4, -2.6, 2.6, PINK, GLOW)
    for x in (-34, 31.6):
        block(m, x, x + 2.4, 54.4, 79, -2.6, 2.6, PINK, GLOW)
    for x in (-19, 0, 19):
        prism(m, [(x - 8, 76), (x - 8, 68), (x, 57), (x + 8, 68), (x + 8, 76), (x, 65)], -2.6, 2.6, CYAN, GLOW)


def neon_edge(m):
    """A pylon with a blade of light to the road and rings of light around it."""
    def ring(x0, x1, z, y):
        return [Vector((x, y, s)) for x, s in ((x0, -z), (x1, -z), (x1, z), (x0, z))]
    m.shape([ring(1.4, 13.4, 6, FOOT), ring(1.4, 12.4, 5, 0), ring(1.4, 8.4, 2.8, 70)], WALL, WINDOWS, True, TRIM)
    block(m, 0, 1.6, -6, 72, -1, 1, CYAN, GLOW)
    for y, x, z in ((14, 12.6, 5.4), (32, 11.4, 4.8), (50, 10.4, 4.2)):
        block(m, .8, x, y, y + 2.2, -z, z, PINK, GLOW)
    m.shape([ring(3, 7, 2, 70), ring(4.4, 5.2, .4, 87)], TRIM)


def neon_edge2(m):
    """A tall sign on a mast: panels of light one above the other."""
    block(m, 10.6, 13.4, FOOT, 74, -1.5, 1.5, TRIM)
    block(m, .8, 11.4, 4, 70, -1.4, 1.4, BOARD)
    for i, color in enumerate((PINK, GOLD, CYAN, PINK, VIOLET)):
        block(m, 2.2, 9.8, 6.5 + i * 12.6, 16.7 + i * 12.6, -2.2, 2.2, color, GLOW)
    block(m, 0, .9, 2, 72, -1, 1, LIME, GLOW)
    m.box(12, 74, 0, 2, 2, 2, PINK, GLOW)


# --- Snowy peaks ---------------------------------------------------------------
STONE, STONE2, SNOW, ICE, PINE, WOOD = "5b6478", "4d5569", "eef4ff", "9fd4f2", "2f5a52", "4a3a34"


def spike(m, x, y, z, r, tip, color, n=4, kind=SOFT):
    """A pointed thing from a ring at a place to its tip."""
    skin(m, [m.ring(x, z, y, r, n, m.rng.uniform(0, 1))], color, Vector(tip), kind=kind)


def peaks_over(m):
    """An arch of rock and ice with snow on it, and icicles under it."""
    def paint(c, n):
        if n.y > .42:
            return SNOW
        if abs(c.x) < 47 and c.y > -45 and (n.y < -.35 or n.x * c.x < 0 and abs(n.z) < .5):
            return ICE, SOFT
        return STONE if n.z > -.2 else STONE2
    top = [(-63, 40, 29), (-46, 66, 27), (-20, 71, 23), (5, 63, 20), (26, 64, 23), (46, 60, 26), (62, 34, 28)]
    arch(m, [(-46, FOOT, -78, FOOT, 38), (-43, -34, -71, -30, 34), (-41, -4, -66, 4, 31), (-42.5, 27, -63, 40, 28), (-34, 40, -46, 66, 26), (-15, 45, -20, 71, 21),
        (4, 46, 5, 63, 18), (20, 43, 26, 64, 21), (33.5, 39.5, 46, 60, 25), (42.5, 26, 62, 34, 27), (41, -6, 63, 0, 29), (43, -36, 70, -34, 34), (45, FOOT, 76, FOOT, 38)], paint, .09)
    # The snow lies thick on it, and hangs over the edge to both sides.
    rows = []
    for i, (x, y, deep) in enumerate(top):
        a, b = top[max(i - 1, 0)], top[min(i + 1, 6)]
        up = Vector((a[1] - b[1], b[0] - a[0], 0)).normalized()
        thick = 2 if i in (0, 6) else m.rng.uniform(5.5, 7.5)
        hang = [m.rng.uniform(5, 13) for _ in "ab"]
        rows.append([Vector((x, y, 0)) + up * k + Vector((0, 0, z * deep / 2)) for k, z in ((-hang[0], -1.02), (-1, 0), (-hang[1], 1.02), (thick * .5, .96), (thick, .4), (thick, -.4), (thick * .5, -.96))])
    skin(m, rows, SNOW)
    # Two horns that grow out of its legs.
    for x, y, z, r, tip in ((-59, 40, 2, 12.5, (-62, 97, 3)), (56, 34, -2, 11, (61, 80, -4))):
        ring = m.ring(x, z, y, r, 6, .3, rough=.1)
        neck = [p.lerp(Vector(tip), .42) for p in ring]
        skin(m, [[Vector((x + (p.x - x) * .4, y - 46, z + (p.z - z) * .4)) for p in ring], ring, neck], lambda c, n, y=y: SNOW if c.y > y + 24 else STONE if n.z > 0 else STONE2, Vector(tip))
    for x, z, long in ((-27, 5, 11), (-21, -5, 9), (-14, 2, 13.5), (-8, -4, 8), (-3, 4, 11), (3, -2, 14.5), (9, 3, 9), (14, -4, 12), (20, 2, 10.5), (27, -3, 8), (29, 5, 7)):
        spike(m, x, 47, z, 2.3, (x, 46 - long, z), ICE)


def peaks_edge(m):
    """A spire of rock with snow on its ledges and ice down the side to the road."""
    rings = []
    for y, x, r, z in ((FOOT, 7.2, 6.4, 8), (8, 7.2, 6, 7), (14, 7.6, 4.6, 5.4), (36, 7.6, 4.6, 5.2), (42, 8, 3.2, 3.8), (56, 8.2, 2.7, 3)):
        rings.append([Vector((min(max(p.x, .4), 13.9), p.y + (m.rng.uniform(-2.5, 2.5) if y > 0 else 0), p.z)) for p in m.ring(x, 0, y, r, 6, .5, z, .07)])
    skin(m, rings, lambda c, n: SNOW if 5 < c.y < 17 and n.y > .12 or 34 < c.y < 45 and n.y > .12 or c.y > 57 else STONE if n.z > 0 else STONE2, Vector((8.4, 78, 0)))
    for y, z, top in ((-24, 2.6, 36), (-10, -2.6, 24)):
        gem(m, (4, y, z), (1.6, top, z * .8), 2.1, ICE, 5, (0, 1))


def peaks_edge2(m):
    """A pine, tall and thin, with snow on every layer."""
    skin(m, [m.ring(7, 0, y, r, 5) for y, r in ((FOOT, 2.4), (30, 1.3))], WOOD)
    y, r = -28, 6.6
    for i in range(6):
        up = 25 - i * 2.2
        base = m.ring(7, 0, y, r, 6, i * .5, rough=.05)
        skin(m, [base, [Vector((7 + (p.x - 7) * .62, y + up * .5, p.z * .62)) for p in base]], lambda c, n, y=y, up=up: SNOW if c.y > y + up * .5 else PINE, Vector((7, y + up * 1.3, 0)))
        y += up * .62
        r *= .86


# --- Forest --------------------------------------------------------------------
LEAF, LEAF2, LEAF3, BARK, BARK2, MOSSY = "2f6b3c", "3f8a45", "24553a", "4b3527", "5b4331", "5d7a4e"
CAP, GILLS = "d2553f", "8fe8d0"


def shelf(m, x, y, z, r, n=6):
    """A mushroom that grows out of a trunk, glowing underneath."""
    skin(m, [m.ring(x, z, y, r * .55, n), m.ring(x, z, y + r * .3, r, n)], lambda c, nn: (GILLS, GLOW) if nn.y < .2 else CAP, Vector((x, y + r * .75, z)))


def forest_over(m):
    """A giant trunk that grew over the road and down again, with moss, ferns and mushrooms."""
    def paint(c, n):
        return BARK if c.y < 10 and n.z > 0 else BARK2 if c.y < 10 else LEAF2 if n.y > .72 else MOSSY if n.y > .3 else BARK if n.z > 0 else BARK2
    sweep(m, [(-62, FOOT, 0, 17), (-57, -44, 0, 12), (-54, -8, 1, 10.5), (-53, 22, 1, 10.5), (-43, 43, 0, 10.5), (-22, 54, -1, 10), (2, 57, 0, 9.5), (24, 52, 1, 9), (42, 41, 1, 9), (51, 20, 0, 9.5), (52, -14, -1, 10),
        (56, -46, 0, 11), (62, FOOT, 0, 16)], 8, paint, .08)
    # A second, thinner one, wound around the first.
    sweep(m, [(-72, FOOT, 8, 6), (-66, -20, 11, 5), (-61, 18, 12, 4.6), (-48, 48, 11, 4.4), (-26, 64, 3, 4.2), (0, 66, -7, 4), (22, 57, -11, 3.6), (42, 49, -11, 3.2), (62, 56, -6, 2.4)], 5, paint, .05)
    for x, y, z, rx, ry, rz in ((-58, 88, 1, 21, 10, 17), (-42, 74, -5, 15, 7, 13), (64, 63, -6, 15, 8, 13)):
        m.rock(x, y, z, rx, ry, rz, LEAF, LEAF2)
    sweep(m, [(-52, 32, 0, 5.5), (-56, 56, 0, 4), (-60, 80, 0, 2.6)], 6, BARK)
    # What hangs from it, down to 31 m over the road at the lowest.
    for x, z, low in ((-32, 6, 34), (-24, -6, 35), (-13, 5, 32), (-4, -5, 38), (6, 6, 33), (15, -5, 36), (25, 5, 34), (31, -5, 35)):
        spike(m, x, 56 - abs(x) * .28, z, 2.3, (x, low, z), LEAF2 if z > 0 else LEAF, 3, PLAIN)
    for x, y, z, r in ((-46, 4, 8, 5.5), (-45, 16, -7, 4.6), (-47, -8, -8, 5), (45, 8, 7, 5), (44.6, 19, -6, 4.2), (46, -6, -8, 5.4)):
        shelf(m, x, y, z, r)


def forest_edge(m):
    """A tall straight trunk, with its leaves up high and glowing mushrooms on its side."""
    skin(m, [m.ring(7.4, 0, y, r, 6, rough=.06) for y, r in ((FOOT, 6), (-30, 4.2), (66, 2.2))], lambda c, n: BARK if n.z > 0 else BARK2)
    for y, z, r, deep in ((36, -3, 6.6, 9.5), (49, 3.4, 6.2, 8.6), (62, -.6, 6.4, 8)):
        wide = m.ring(7, z, y + 3.4, r, 6, y * .1, deep, .04)
        skin(m, [[Vector((7 + (p.x - 7) * .5, y, z + (p.z - z) * .5)) for p in wide], wide], lambda c, n: LEAF2 if n.y > .3 else LEAF3 if n.y < -.3 else LEAF, Vector((7, y + 12, z)))
    for y, z, r in ((4, 1.6, 2.7), (15, -1.4, 2.3), (25, 1.2, 2)):
        shelf(m, 3.2, y, z, r, 5)


def forest_edge2(m):
    """A tree like a flame, pointed and dark at the bottom."""
    skin(m, [m.ring(7, 0, y, r, 5) for y, r in ((FOOT, 2.8), (0, 1.8))], BARK)
    for y, r, top, low, high in ((-22, 6.7, 20, LEAF3, LEAF), (2, 6, 40, LEAF3, LEAF), (24, 4.8, 62, LEAF, LEAF2)):
        base = m.ring(7, 0, y, r, 7, y * .2, rough=.04)
        skin(m, [base, [Vector((7 + (p.x - 7) * .72, y + (top - y) * .45, p.z * .72)) for p in base]], lambda c, n, y=y, top=top, low=low, high=high: high if c.y > y + (top - y) * .45 else low, Vector((7, top, 0)))


# --- Desert canyon -------------------------------------------------------------
STRATA, SAND, CACTUS = ["8f4527", "b05c30", "9c4a29", "c97a42", "a8542e", "d39257"], "d9a066", "4f7a3a"
## Where one band of the rock over the road ends and the next begins.
LAYERS = [-57, -47, -34, -24, -11, -1, 12, 22, 34, 41, 51, 58]


def layer(y):
    return STRATA[sum(y > end for end in LAYERS) % 6]


def cactus(m, x, y, z, h):
    m.lathe([(h * .09, y - 2), (h * .1, y + h * .5), (h * .06, y + h)], 5, CACTUS, x, z)
    for s, a, b in ((1, .32, .72), (-1, .45, .9)):
        sweep(m, [(x, y + h * a, z, h * .05), (x + s * h * .24, y + h * (a + .03), z, h * .06), (x + s * h * .26, y + h * b, z, h * .05)], 4, CACTUS)


def canyon_over(m):
    """A bridge of rock in bands, as wind and water leave it."""
    arch(m, [(-46, FOOT, -80, FOOT, 40), (-42, -36, -76, -36, 36), (-43, -4, -71, -4, 34), (-45, 22, -73, 26, 34), (-36, 38, -69, 60, 33), (-18, 45, -28, 65, 27),
        (2, 47, 2, 63, 22), (21, 43, 25, 66, 25), (35, 37.5, 60, 63, 31), (43, 23, 66, 28, 30), (41, 0, 61, 2, 28), (42, -34, 66, -36, 32), (46, FOOT, 74, FOOT, 38)],
        lambda c, n: SAND if n.y > .6 else layer(c.y), .07, LAYERS)
    # A loose block that stayed on top, and two cactuses.
    m.lathe([(7, 58), (4.6, 68), (8.6, 72), (7.4, 80)], 7, [STRATA[2], STRATA[5], STRATA[1]], -56, 0, rough=.12, cap_color=SAND)
    cactus(m, 14, 63, 3, 13)
    cactus(m, 44, 64, -4, 17)


def canyon_edge(m):
    """A pillar in bands with ledges."""
    n, shape = 7, [m.rng.uniform(.88, 1.0) for _ in range(7)]
    rings, colors = [], []
    for y, r, color in ((FOOT, 6.9, STRATA[0]), (-24, 6.4, STRATA[3]), (-10, 6.6, STRATA[1]), (6, 5.4, STRATA[5]), (14, 6, STRATA[0]), (30, 4.8, STRATA[3]), (38, 5.4, STRATA[2]), (54, 4.2, STRATA[5]), (60, 4.4, STRATA[0]), (69, 3.4, None)):
        rings.append([Vector((7 + math.cos(a) * r * shape[j], y, math.sin(a) * r * 1.15 * shape[j])) for j in range(n) for a in [math.tau * (j + .5) / n]])
        colors.append(color)
    m.shape(rings, colors[:-1], cap_color=SAND)


def canyon_edge2(m):
    """A needle of rock with a boulder balanced on it."""
    m.lathe([(6.6, FOOT), (5.2, -16), (3.4, 6), (4.6, 12), (2.8, 24), (2.2, 34), (5.6, 38), (6.3, 43), (4, 49)], 7, [STRATA[0], STRATA[1], STRATA[5], STRATA[2], STRATA[3], STRATA[0], STRATA[5], STRATA[1]], 7.1, 0, rough=.07, cap_color=SAND)


# --- Refinery ------------------------------------------------------------------
STEEL, RUST, PALE, WARN, TEAL, RED = "6c7482", "9a5a36", "c9c2b2", "e0a02c", "4f8a8c", "c0452f"


def refinery_over(m):
    """A bridge for pipes on two towers of steel, with lamps under it and a flare beside it."""
    for s in (-1, 1):
        for z in (-8, 8):
            for x in (43, 56):
                m.box(s * x, FOOT, z, 2.6, 120, 2.6, STEEL)
            for i, y in enumerate((-66, -32, 2)):
                a, b = (43, 56) if i % 2 else (56, 43)
                m.tube((s * a, y, z), (s * b, y + 32, z), 1, WARN, 3)
        for x in (43, 56):
            m.box(s * x, 0, 0, 2, 2, 16, STEEL)
        for y in (-34, 0):
            for z in (-8, 8):
                m.box(s * 49.5, y, z, 13, 2, 2, STEEL)
    for z in (-8, 8):
        block(m, -62, 62, 33.5, 36, z - 1.3, z + 1.3, WARN)
        block(m, -62, 62, 48, 50.4, z - 1.3, z + 1.3, WARN)
        for i in range(8):
            x = i * 11 - 44
            a, b = (35, 49) if i % 2 else (49, 35)
            m.tube((x, a, z), (x + 11, b, z), .9, WARN, 3)
        for x in (-28, 0, 28):
            block(m, x - 5, x + 5, 31.4, 33.4, z - 1.5, z + 1.5, LAMP, GLOW)
    for x in (-42, -14, 14, 42):
        m.box(x, 50.4, 0, 2.4, 2, 19, STEEL)
    # Two pipes that come up out of the ground, and one that lies in the middle.
    for z, r, y, out, color in ((-4.6, 3.6, 56, 74, RUST), (4, 2.9, 55.2, 70, PALE)):
        sweep(m, [(-out, FOOT, z, r), (-out, y - 8, z, r), (-out + 7, y, z, r), (out - 7, y, z, r), (out, y - 8, z, r), (out, FOOT, z, r)], 6, color)
    m.tube((-60, 40, 0), (60, 40, 0), 3, TEAL, 6)
    m.lathe([(2.4, 50), (1.9, 86)], 6, STEEL, -49.5)
    m.lathe([(1.8, 86), (4.8, 92), (3.6, 99), (.2, 109)], 6, ["ffd45a", "ff9a2c", "ff5a1c"], -49.5, kind=GLOW, rough=.15)
    m.box(56, 50, 8, 2.6, 3, 2.6, RED_LIGHT, GLOW)
    m.box(56, 50, -8, 2.6, 3, 2.6, RED_LIGHT, GLOW)


def refinery_edge(m):
    """A chimney in red and pale bands, with a ring of red light."""
    m.lathe([(6.4, FOOT), (5, 0), (4.6, 22), (4.2, 44), (3.9, 62), (3.6, 80), (4.2, 81), (4.2, 85)], 7, [PALE, RED, PALE, RED, PALE, RED, STEEL], 7, 0, cap_color="2a2a30")
    m.lathe([(5, 52), (5, 54.4)], 7, RED_LIGHT, 7, 0, kind=GLOW)
    block(m, 1.2, 2.6, -8, 50, -1.2, 1.2, WARN)


def refinery_edge2(m):
    """A tank as tall as a tower, with platforms and a strip of lamps."""
    m.lathe([(5.2, FOOT), (5.2, -6), (4.4, -4), (4.4, 42), (1.6, 47)], 7, [RUST, STEEL, PALE, STEEL], 7, 0)
    for y in (12, 30):
        m.lathe([(6.6, y), (6.6, y + 1.8)], 7, WARN, 7, 0)
    block(m, 1.4, 3, 1, 40, -1, 1, LAMP, GLOW)
    m.tube((12.6, FOOT, 0), (12.6, 38, 0), 1.2, RUST, 3)
    m.box(7, 46, 0, 1.6, 9, 1.6, STEEL)
    m.box(7, 55, 0, 2.4, 2.4, 2.4, RED_LIGHT, GLOW)


# --- Ruins ---------------------------------------------------------------------
OLD, OLD2, MOSS, IVY, DARK, GLYPH = "8c8a80", "6f6e68", "5c7350", "3f8a45", "3b3f4d", "7dffd8"


def bow(x, y, r, n, start=180, end=0, tall=1.0):
    """Points along a round arch, from one side to the other."""
    return [(x + math.cos(a) * r, y + math.sin(a) * r * tall) for i in range(n + 1) for a in [math.radians(start + (end - start) * i / n)]]


def ruins_over(m):
    """What is left of an aqueduct: one great arch, and half of the small ones on top."""
    for s in (-1, 1):
        block(m, s * 42, s * 63, FOOT, 17, -10, 10, OLD)
        block(m, s * 41, s * 66, FOOT, -34, -12, 12, OLD2)
        block(m, s * 40.5, s * 65, 16, 20, -11.5, 11.5, OLD2)
    prism(m, [(-63, 20)] + bow(0, 20, 45, 9) + [(63, 20), (63, 44), (56, 49), (53, 60), (44, 62), (40, 71), (-63, 71)], -8, 8, OLD)
    # The stones of the arch, one lighter and one darker, and a sign on the middle one.
    inner, outer = bow(0, 20, 42, 11), bow(0, 20, 49.5, 11)
    for i in range(11):
        prism(m, [inner[i], outer[i], outer[i + 1], inner[i + 1]], -9.6, 9.6, OLD2 if i % 2 else "a19e92")
    prism(m, [(0, 63), (3.4, 67), (0, 71), (-3.4, 67)], -10.2, 10.2, GLYPH, GLOW)
    block(m, -65, 36, 71, 74, -10, 10, OLD2, PLAIN, MOSS)
    prism(m, [(-62, 74), (-55, 74), (-55, 83)] + bow(-45, 83, 10, 5)[1:] + [(-35, 74), (-28, 74), (-28, 83)] + bow(-18, 83, 10, 5)[1:] + [(-8, 74), (-1, 74), (-1, 83), (2, 89), (7, 92), (3, 97), (-62, 97)], -5.5, 5.5, OLD)
    block(m, -64, -3, 97, 102, -7.5, 7.5, OLD2, PLAIN, MOSS)
    prism(m, [(19, 74), (26.5, 74), (26, 86), (22, 83), (19.5, 88)], -5.5, 5.5, OLD)
    m.box(31, 74, 3, 6, 4, 6, OLD2, turn=.5)
    # Ivy down its face, never lower than 31 m over the road.
    for x, y, w, long, color in ((-57, 73, 13, 34, LEAF), (-37, 73, 17, 21, MOSS), (-12, 73, 13, 10, LEAF), (24, 73, 20, 24, LEAF), (54, 58, 13, 30, MOSS)):
        for z in (-1, 1):
            hang = [(0, 0), (1, 0), (.94, -.42), (.8, -.3), (.62, -1), (.46, -.36), (.28, -.72), (.1, -.24)]
            prism(m, [(x + (a - .5) * w * z, y + b * long) for a, b in hang], z * 9.9 - .5, z * 9.9 + .5, color)
    m.rock(55, 52, 0, 10, 7, 9, LEAF, LEAF2)


def ruins_edge(m):
    """A broken column of stone drums, with ivy that winds up around it."""
    block(m, .4, 13.6, FOOT, -5, -6.6, 6.6, OLD2)
    n, rows = 8, []
    for i, (y, r) in enumerate(((-5, 6.6), (-1, 6.4), (1, 5.2), (13, 5.1), (25, 5), (37, 4.9), (49, 4.8), (58, 4.7))):
        rows.append([Vector((p.x, y + (-(p.x - 7) * .9 + m.rng.uniform(-3, 3) if i == 7 else 0), p.z)) for p in m.ring(7, 0, y, r, n, i * .36)])
    verts, faces = [[m.bm.verts.new(p) for p in row] for row in rows], []
    for i in range(7):
        for j in range(n):
            k = (j + 1) % n
            color = (LEAF, IVY)[i % 2] if j in (1, 5) and i > 1 and not (j == 5 and i > 4) else OLD2 if i < 2 else OLD if i % 2 else "7f7d74"
            faces.append((m.bm.faces.new((verts[i][j], verts[i][k], verts[i + 1][k], verts[i + 1][j])), color, PLAIN))
    faces += [(m.bm.faces.new(verts[0]), OLD2, PLAIN), (m.bm.faces.new(verts[-1]), "a19e92", PLAIN)]
    m.finish_faces(faces)


def ruins_edge2(m):
    """A dark standing stone, with its signs still glowing."""
    block(m, .3, 13.7, FOOT, -3, -6, 6, OLD2)
    m.box(7, -3, 0, 11, 62, 8, DARK, top=.68)
    m.box(7, 59, 0, 7.48, 8, 5.44, DARK, top=.02)
    for i in range(5):
        y = 4 + i * 11
        k = 1 - .32 * (y + 4) / 62
        w = 11 * k * (.62 if i % 2 else .3)
        block(m, 7 - w / 2, 7 + w / 2, y, y + 3, -4 * k - .4, 4 * k + .4, GLYPH, GLOW)
        block(m, 7 - 5.5 * k - .5, 8, y + 5, y + 7.6, -.9, .9, GLYPH, GLOW)


# --- Open sea ------------------------------------------------------------------
CLIFF, CLIFF2, WHITE, SIGNAL, BEAM = "3d4552", "4c5563", "e2e8f0", "c0453a", "fff2b0"


def sea_over(m):
    """A red bridge that hangs from white cables, right across the road."""
    for s in (-1, 1):
        x = s * 47
        block(m, x - 8 if s > 0 else x - 7, x + 7 if s > 0 else x + 8, FOOT, -36, -16, 16, CLIFF2)
        for z in (-11, 11):
            m.box(x, -36, z, 7, 140, 6, SIGNAL, top=.62)
            m.box(x, 104, z, 3.4, 3.4, 3.4, RED_LIGHT, GLOW)
        for y, h in ((24, 6), (66, 5), (94, 6)):
            m.box(x, y, 0, 4.4, h, 20, SIGNAL)
        m.box(s * 76.5, FOOT, 0, 5, 104, 16, CLIFF2)
    block(m, -80, 80, 34, 37, -8, 8, STEEL)
    for z in (-1, 1):
        block(m, -80, 80, 33, 38.6, z * 8.6 - 1, z * 8.6 + 1, WHITE)
        block(m, -39, 39, 31.4, 33.2, z * 8.6 - .8, z * 8.6 + .8, BEAM, GLOW)
        # The great cable, and what hangs from it.
        path = [(-79, 39)] + [(-63, 66)] + [(-47, 102)] + [(x, 43 + 59 * (x / 47) ** 2) for x in (-35, -23, -11, 0, 11, 23, 35)] + [(47, 102), (63, 66), (79, 39)]
        sweep(m, [(x, y, z * 9.4, .95) for x, y in path], 3, WHITE)
        for x, y in path[1:-1]:
            if abs(x) != 47 and x:
                m.tube((x, 37, z * 9.4), (x, y, z * 9.4), .45, WHITE, 3)


def sea_edge(m):
    """A pillar that ships steer by, in red and white, with its lamp lit."""
    m.lathe([(6.4, FOOT), (5.4, -6), (4.8, 8), (4.3, 22), (3.9, 36), (3.5, 48), (5.4, 49.5), (5.4, 51), (2.9, 51.2), (2.9, 58), (4.4, 58.4), (.05, 65)], 6,
        [CLIFF2, SIGNAL, WHITE, SIGNAL, WHITE, TRIM, TRIM, TRIM, BEAM, SIGNAL, SIGNAL], 7, 0, kind=[PLAIN] * 8 + [GLOW] + [PLAIN] * 2)


def sea_edge2(m):
    """A sea mast on a yellow pile, with two yards, flags and lamps."""
    m.lathe([(5, FOOT), (5, 2), (6.4, 3), (6.4, 5)], 6, [WARN, STEEL, WARN], 7, 0)
    m.box(7, 5, 0, 2.6, 66, 2.6, WHITE, top=.5)
    m.box(7, 71, 0, 2.2, 2.2, 2.2, RED_LIGHT, GLOW)
    for y, x0, x1 in ((34, .6, 13.4), (54, 2, 12)):
        block(m, x0, x1, y, y + 1.4, -.7, .7, WHITE)
    block(m, 0, 1.8, 33.4, 36, -1, 1, BEAM, GLOW)
    block(m, 1.6, 5.4, 45, 54, -.3, .3, SIGNAL)
    prism(m, [(8.6, 54), (12, 54), (10.3, 44)], -.3, .3, WARN)
    block(m, 1.4, 5.4, 25, 34, -.3, .3, "3f7f9a")
    block(m, 8.8, 13, 26, 34, -.3, .3, SIGNAL)


# --- Crystal fields ------------------------------------------------------------
ROCK, ROCK2, MINT, ROSE, BLUE = "2c2640", "3b3358", "4affc9", "ff5ad0", "5a7dff"


def crystal_over(m):
    """Two giant crystals that lean over the road from both sides and meet above it."""
    rocky = lambda c, n: ROCK2 if n.y > .3 or n.z > .55 else ROCK
    for s in (-1, 1):
        rings = []
        for y, x, r, z in ((FOOT, 61, 18, 18), (-30, 60, 17, 17), (0, 61, 17, 16), (22, 64, 15.5, 15), (33, 69, 9, 10)):
            rings.append([Vector((s * min(max(p.x, 41.5), 79.5), p.y, p.z)) for p in m.ring(x, 0, y, r, 7, .2, z, .1)])
        skin(m, rings, rocky)
    gem(m, (-65, 23, 0), (6, 88, -1), 12.6, BLUE, 6, (1,), .78, .7)
    gem(m, (65, 22, 1), (-5, 86, 1), 11.8, ROSE, 6, (4,), .78, .7)
    # Smaller ones around their feet, away from the road or beside it.
    for x, y, z, tx, ty, tz, r, color in ((-62, 18, 9, -57, 74, 15, 5.4, MINT), (-71, 20, -8, -75, 60, -14, 4.6, VIOLET), (63, 18, -9, 55, 68, -15, 5, MINT), (71, 20, 8, 76, 54, 14, 4.2, BLUE),
            (-52, -14, 12, -43.4, 26, 15, 4, MINT), (52, -12, 12, 43, 20, 15.5, 3.6, BLUE), (-52, -18, -12, -43, 16, -15.5, 3.6, ROSE), (52, -16, -12, 43.4, 27, -15, 4, MINT)):
        gem(m, (x, y, z), (tx, ty, tz), r, color, 5, (0,))
    # One more that grew where they touch.
    gem(m, (0, 74, 0), (1, 108, 0), 4.6, MINT, 6, (1, 4), .5)


def crystal_edge(m):
    """One tall crystal on a foot of rock."""
    skin(m, [m.ring(7, 0, y, r, 6, .2, rough=.05) for y, r in ((FOOT, 6.6), (-14, 5.8), (2, 3))], lambda c, n: ROCK2 if n.z > 0 else ROCK)
    gem(m, (7.4, -8, 0), (6, 74, 0), 4.8, MINT, 6, (4,), .8)
    gem(m, (4, -8, 2.5), (2.6, 30, 5), 2.2, BLUE, 5, (0,))


def crystal_edge2(m):
    """Two crystals out of one foot, a violet one and a rose one."""
    skin(m, [m.ring(7, 0, y, r, 6, .2, rough=.05) for y, r in ((FOOT, 6.6), (-14, 5.8), (0, 3))], lambda c, n: ROCK2 if n.z > 0 else ROCK)
    gem(m, (8, -8, -1), (9.4, 58, -4), 3.8, VIOLET, 6, (4,), .8)
    gem(m, (5, -8, 1), (3.4, 42, 4), 3, ROSE, 6, (4,), .8)


MODELS = [city_over, city_edge, city_edge2, neon_over, neon_edge, neon_edge2, peaks_over, peaks_edge, peaks_edge2, forest_over, forest_edge, forest_edge2,
    canyon_over, canyon_edge, canyon_edge2, refinery_over, refinery_edge, refinery_edge2, ruins_over, ruins_edge, ruins_edge2, sea_over, sea_edge, sea_edge2,
    crystal_over, crystal_edge, crystal_edge2]
if __name__ == "__main__":
    run("roadside", MODELS)
