"""Sandstorm planet: a sea of pale gold sand where storms roll in. Crescent dunes, wind-cut
rock in cream and rust, a wrecked starship and a sunken colossus, and turquoise lights.
In every model the wind blows toward +z: the dunes' horns and the tails of the rock ribs
point that way."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Sand: level, lit by the sun, and in the shade of a slip face.
SAND, SAND_LIT, SAND_SHADE = "e3c588", "f4e2ae", "bf9654"
# Rock: cream sandstone, its palest tops, and the rust layers.
CREAM, PALE, RUST, RUST_DARK = "ead8b0", "f7eed6", "ab5230", "783a28"
# Turquoise: light, paint, and old inlay.
TURQ, TURQ_PAINT, TURQ_DEEP = "3ff2de", "20a89c", "176f6b"
# The wreck's metal.
HULL, HULL_LIT, HULL_DARK, CHAR = "98a2a2", "dcd6c6", "525e66", "20262a"
# Cloth and lantern light.
CLOTH, CLOTH_RED, LAMP = "f1e5c9", "b6482e", "ffc45e"
# Dry thorn.
THORN, THORN_LIT, POD = "6a593b", "c4ab76", "c4572f"


def skin(m, rings, paint, cap=None):
    """Like Model.shape, but paint(band, side, middle of the face) picks each face's colour,
    or (colour, kind)."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rings[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            quad = (rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])
            got = paint(i, j, sum((v.co for v in quad), Vector()) / 4)
            faces.append((m.bm.faces.new(quad),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    for row in (rows[0], rows[-1]):
        faces.append((m.bm.faces.new(row), cap or faces[0][1], PLAIN))
    m.finish_faces(faces)


def moved(m, start, matrix):
    """Moves everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = matrix @ v.co


def tilt(pitch=0.0, roll=0.0, yaw=0.0, at=(0, 0, 0)):
    """Nose up (about z), then rolled (about x), then turned (about y), then put somewhere."""
    return Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Y") @ Matrix.Rotation(roll, 4, "X") @ Matrix.Rotation(pitch, 4, "Z")


def oval(x, z, y, rx, rz, n, spin=0.0, wobble=None):
    c, s = math.cos(spin), math.sin(spin)
    out = []
    for i in range(n):
        a, k = math.tau * (i + .5) / n, wobble[i] if wobble else 1.0
        px, pz = math.cos(a) * rx * k, math.sin(a) * rz * k
        out.append(Vector((x + px * c - pz * s, y, z + px * s + pz * c)))
    return out


def rect(x, y, z, w, d, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    return [Vector((x + px * c - pz * s, y, z + px * s + pz * c)) for px, pz in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))]


def plate(x, y, z, w, d, cut=.25):
    """A rectangle with its corners cut off."""
    a, b, c, e = w / 2, d / 2, w / 2 * (1 - cut), d / 2 * (1 - cut)
    return [Vector((x + px, y, z + pz)) for px, pz in ((-c, -b), (c, -b), (a, -e), (a, e), (c, b), (-c, b), (-a, e), (-a, -e))]


def strata(y):
    """Cream sandstone with two rust layers, by height."""
    for top, color in ((5, RUST), (21, CREAM), (28, RUST), (47, CREAM), (52, RUST), (1e9, PALE)):
        if y < top:
            return color


# --- The big crescent dune --------------------------------------------------
def crescent_dune(m):
    """A barchan: a long gentle back into the wind, a steep shaded slip face between the horns."""
    wide, high, deep, foot, n = 250.0, 25.0, 185.0, 9.0, 19
    rings = []
    for s in range(n):
        u = (-1 + 2 * s / (n - 1)) * .985
        a = abs(u)
        tip = deep * (.45 + .07 * u)
        back = -deep * .5 + (tip + deep * .5) * a ** 2
        front = deep * .1 + (tip - deep * .1) * a ** 1.5
        h = high * (1 - a * a) ** .7 * (1 + m.rng.uniform(-.05, .05))
        crest = front - h * 1.5
        x = u * wide / 2
        rings.append([Vector(p) for p in (
            (x, -foot, back - 8), (x, -foot * .3, back), (x, h * .5, back + (crest - back) * .42), (x, h * .86, back + (crest - back) * .76),
            (x, h, crest), (x, -foot * .3, crest + (h + foot * .3) * 1.5), (x, -foot, crest + (h + foot) * 1.5))])
    skin(m, rings, lambda i, j, at: (SAND, SAND, SAND_LIT, PALE, SAND_SHADE, SAND_SHADE, SAND)[j], SAND)


# --- Wind-carved rock ribs --------------------------------------------------
def yardang(m, x, z, long, high, thick, spin=0.0):
    """A rib of rock cut by the wind: a blunt nose into it, a long tail behind."""
    c, s = math.cos(spin), math.sin(spin)
    rings = []
    for t, hk, wk in ((0, .1, .3), (.035, .7, .7), (.14, 1, 1), (.3, .94, .97), (.48, .72, .84), (.66, .5, .66), (.84, .27, .42), (1, .05, .14)):
        d, h, w = (t - .38) * long, high * hk, thick * wk
        side = [(-1.25 * w - 1, -8), (-.78 * w, h * .16), (-w, h * .46), (-.5 * w, h)]
        side += [(-px, py) for px, py in reversed(side)]
        bend = m.rng.uniform(-.12, .12) * thick
        rings.append([Vector((x + (px + bend) * c - d * s, py, z + (px + bend) * s + d * c)) for px, py in side])
    skin(m, rings, lambda i, j, at: (RUST_DARK, RUST, CREAM, PALE, CREAM, RUST, RUST_DARK, RUST_DARK)[j], RUST)


def wind_ribs(m):
    yardang(m, -38, 6, 104, 30, 8.5, .05)
    yardang(m, -10, -8, 128, 42, 10.5, -.03)
    yardang(m, 20, 10, 92, 25, 8, .06)
    yardang(m, 46, -2, 66, 17, 6.5, -.05)


# --- The wreck --------------------------------------------------------------
def drift(m, x, y, z, rx, ry, rz, detail=2, foot=10.0):
    """A heap of blown sand, flat underneath."""
    start = len(m.bm.verts)
    m.rock(x, y, z, rx, ry, rz, SAND, SAND_LIT, detail, .2)
    for v in list(m.bm.verts)[start:]:
        v.co.y = max(v.co.y, -foot)


def buried_hull(m):
    """A starship that broke its back: the bow lies in the sand, the stern stands on a dune
    with its engines in the air, and bare ribs show where it tore."""
    def octo(x, w, h, y=0.0, z=0.0):
        k = 1 / math.cos(math.pi / 8)
        return [Vector((x, y + math.sin(a) * h * k, z + math.cos(a) * w * k)) for i in range(8) for a in [math.tau * (i + .5) / 8]]

    def plating(stripe, rust, grey):
        def paint(i, j, at):
            if (i, j) in rust:
                return RUST
            if j in (4, 5, 6):
                return HULL_DARK
            if j in (3, 7):
                return TURQ_PAINT if i in stripe else HULL
            return HULL if (i, j) in grey else HULL_LIT
        return paint

    def ribs(xs, w, h, keep, near, far):
        """Bare frames past the break, held by the stringers that run through them."""
        for x in xs:
            ring = octo(x, w, h)
            for j in keep:
                m.tube(ring[j], ring[(j + 1) % 8], 2.0, HULL_DARK, 4)
        a, b = octo(near, w, h), octo(far, w, h)
        for j in range(8):
            if j in keep or (j - 1) % 8 in keep:
                m.tube(a[j], b[j], 1.5, HULL_DARK, 4)

    def nacelle(x, y, z, r, long, inward):
        """An engine pod on a short pylon."""
        m.shape([octo(x - long * .16, r * .3, r * .3, y, z), octo(x, r, r, y, z), octo(x + long * .2, r, r, y, z), octo(x + long * .29, r, r, y, z), octo(x + long * .78, r, r, y, z), octo(x + long, r * 1.3, r * 1.3, y, z)],
                [HULL, HULL_LIT, TURQ_PAINT, HULL_LIT, RUST], cap_color=CHAR)
        if inward:
            m.tube((x + long * .5, y, z), (x + long * .5, y - inward[0], z - inward[1]), r * .55, HULL_DARK, 4)

    # The bow half, from its rusted tip to the break.
    start = len(m.bm.verts)
    fore = [(0, 5, 4, -6), (24, 17, 10, -4), (54, 27, 16, -2), (88, 35, 21, -1), (122, 39, 25, 0), (150, 40, 26, 0)]
    skin(m, [octo(*row) for row in fore], plating((2, 3, 4), {(0, j) for j in range(8)} | {(3, 2)}, {(2, 1), (4, 0)}), CHAR)
    ribs((161, 174), 40, 26, (0, 1, 2, 3), 148, 178)
    m.box(96, 21, 0, 34, 10, 26, HULL, top=.75)
    moved(m, start, tilt(math.radians(5), math.radians(13), 0, (-60, 5, 0)) @ Matrix.Translation((-150, 0, 0)))

    # The stern half, from the break to the engines.
    start = len(m.bm.verts)
    aft = [(0, 40, 26), (34, 42, 28), (70, 43, 29), (106, 43, 29), (140, 41, 28), (170, 36, 25), (196, 29, 20)]
    skin(m, [octo(*row) for row in aft], plating((0, 1, 2, 3, 4), {(1, 0), (4, 2), (5, 7), (5, 3)}, {(0, 1), (2, 2), (3, 1), (5, 0)}), CHAR)
    ribs((-11, -24), 40, 26, (0, 1, 2, 7), 2, -28)
    # The core still burns in the open break, and the running lights are on.
    m.shape([octo(3, 12, 12), octo(-16, 9, 9)], TURQ, SOFT, cap_kind=SOFT)
    for z in (-43.4, 43.4):
        m.box(86, -2, z, 104, 4, 1.8, TURQ, GLOW)
    # The bridge, still lit, and its mast.
    m.box(104, 28, 0, 60, 15, 40, HULL, top=.9)
    m.box(110, 42, 0, 36, 15, 27, HULL_LIT, top=.85)
    m.box(110, 47, 0, 36.4, 5, 26.4, TURQ, GLOW)
    m.tube((118, 56, 0), (118, 100, 0), 1.6, HULL_DARK, 4, .7)
    m.box(118, 99, 0, 4, 4, 4, LAMP, GLOW)
    m.box(40, 27, 0, 46, 7, 20, HULL, top=.8)
    # Engine pods on three corners (the fourth lies in the sand) and the main engine.
    for y, z in ((20, 49), (20, -49), (-20, 49)):
        nacelle(128, y, z, 13, 72, (y * .5, z * .3))
    m.shape([octo(194, 17, 17), octo(206, 18, 18), octo(224, 25, 25)], [HULL_DARK, RUST], cap_color=CHAR)
    moved(m, start, tilt(math.radians(25), math.radians(-15), math.radians(7), (10, 3, 6)))

    # The pod that tore off.
    start = len(m.bm.verts)
    nacelle(0, 0, 0, 13, 72, None)
    moved(m, start, tilt(math.radians(-7), 0, math.radians(-38), (-58, 5, 66)))

    # The sand that took it.
    drift(m, 76, -8, 4, 92, 36, 60, 3)
    drift(m, -150, -7, -18, 96, 19, 50)
    drift(m, -62, -6, 44, 60, 14, 44)


# --- The colossus -----------------------------------------------------------
def sunk_colossus(m):
    """A giant of cream stone, sunk to its chest, one hand still holding its spear up."""
    stone, worn = CREAM, "cbb68c"
    start = len(m.bm.verts)
    # Chest, shoulders and the wide collar.
    m.shape([plate(0, -16, 0, 150, 64, .2), plate(0, 36, 0, 172, 72, .25), plate(0, 54, 0, 138, 62, .3), plate(0, 66, 0, 54, 48, .3)], [stone, TURQ_DEEP, worn])
    m.shape([plate(0, 64, 0, 44, 42, .3), plate(0, 78, 1, 40, 40, .3)], worn)
    # The head under its helmet.
    m.shape([plate(0, 74, 2, 38, 44, .3), plate(0, 90, 2, 56, 56, .3), plate(0, 106, 2, 60, 60, .3), plate(0, 124, 2, 62, 62, .3), plate(0, 142, 1, 56, 58, .3), plate(0, 152, 0, 38, 44, .3)],
            [stone, stone, stone, worn, worn])
    m.box(0, 106, 32.4, 47, 8, 3, TURQ, SOFT)
    for x in (-30.4, 30.4):
        m.box(x, 106, 21, 3, 8, 22, TURQ, SOFT)
    m.box(0, 84, 32, 9, 23, 8, stone, top=.6)
    m.box(0, 58, 27, 13, 18, 11, worn, top=1.3)
    m.box(0, 148, -2, 9, 26, 62, RUST, top=.75, lean=(0, -6))
    for s in (-1, 1):
        m.box(s * 39, 54, 0, 17, 80, 46, worn, top=.85, lean=(-s * 5, 0))
        m.box(s * 39.4, 96, 0, 18, 7, 47.5, RUST)
        m.box(s * 40.6, 72, 0, 18, 7, 48.5, RUST)
    # The arm, the fist and the spear.
    m.box(124, -14, 6, 32, 78, 32, stone, top=.8, lean=(4, 0))
    m.box(128, 62, 6, 36, 28, 36, worn)
    m.tube((128, -12, 6), (128, 182, 6), 4.6, worn, 6)
    m.shape([rect(128, 176, 6, 9, 9), rect(128, 196, 6, 34, 9), rect(128, 236, 6, 2, 2)], PALE)
    m.rock(128, 197, 6, 8, 11, 8, TURQ, None, 1, 0, SOFT)
    moved(m, start, tilt(math.radians(-5), math.radians(-6), 0, (-28, 0, 0)))
    # Sand against the windward shoulder and round the arm.
    m.rock(-86, -5, -22, 74, 21, 50, SAND, SAND_LIT, 2, .2)
    m.rock(104, -5, -12, 44, 13, 34, SAND, SAND_LIT, 2, .2)


# --- Wind and moisture tower ------------------------------------------------
def moisture_tower(m):
    white = "efe7d4"
    for i in range(3):
        a = math.tau * i / 3 + .5
        m.tube((math.cos(a) * 16, -8, math.sin(a) * 16), (math.cos(a) * 2, 27, math.sin(a) * 2), 1.6, RUST, 4, 1.0)
    m.lathe([(7, -6), (7, 7), (5.4, 9.5), (2.4, 11)], 8, [RUST, HULL_DARK, HULL_DARK])
    m.lathe([(2.6, 6), (1.7, 121)], 6, white)
    for y, r in ((41, 14), (59, 11.5), (76, 9)):
        m.lathe([(2.2, y - 5), (r, y), (r, y + 2.2), (r * .35, y + 5.5)], 10, [RUST, white, CREAM])
        m.lathe([(r + .5, y + .3), (r + .5, y + 1.9)], 10, TURQ, kind=GLOW)
    for i in range(3):
        a = math.tau * i / 3
        c, s = math.cos(a), math.sin(a)
        m.path([(c * 1.2, 96, s * 1.2), (c * 9.5, 102, s * 9.5), (c * 9.5, 113, s * 9.5), (c * 1.2, 119, s * 1.2)], [.9, .9, .9, .9], white, 4)
    m.box(0, 121, 0, 3.6, 3.6, 3.6, LAMP, GLOW)


# --- Sandstone spires -------------------------------------------------------
def spire(m, x, z, h, r, spin, lean):
    wobble = [m.rng.uniform(.86, 1.14) for _ in range(5)]
    levels = ((-.1, 1.3), (0, 1), (.2, .8), (.27, .88), (.5, .6), (.56, .68), (.78, .4), (1, .05))
    rings = [oval(x + lean[0] * max(t, 0) ** 1.5 * h, z + lean[1] * max(t, 0) ** 1.5 * h, t * h, r * k, r * k * .6, 5, spin + t * .5, wobble) for t, k in levels]
    m.shape(rings, [CREAM, CREAM, RUST, CREAM, RUST, PALE, PALE], cap_color=PALE)


def sand_spires(m):
    for x, z, h, r, spin in ((0, 0, 112, 13, .3), (24, 10, 80, 11, 1.2), (-22, 8, 64, 10, 2.1), (-6, -20, 46, 8, .8), (30, -14, 30, 7, 1.7)):
        spire(m, x, z, h, r, spin, (m.rng.uniform(-.05, .05), m.rng.uniform(-.05, .05)))
    m.rock(2, -4, -2, 46, 9, 34, RUST, CREAM, 2, .3)


# --- The sand-polished arch -------------------------------------------------
def sand_arch(m):
    """A thin ribbon of stone springing from a thick foot, worn smooth."""
    rings, n = [], 8
    points = []
    for i in range(15):
        a = math.pi * i / 14
        points.append((Vector((-math.cos(a) * 56 + 12 * math.sin(a) ** 2, 70 * math.sin(a) ** .75 - 12 * (1 - math.sin(a)), 4 * math.sin(a * 2))),
                       (18 if i < 7 else 10.5) - ((18 if i < 7 else 10.5) - 5) * math.sin(a) ** .7))
    for i, (p, r) in enumerate(points):
        along = (points[min(i + 1, 14)][0] - points[max(i - 1, 0)][0]).normalized()
        side = Vector((0, 0, 1))
        other = along.cross(side).normalized()
        rings.append([p + side * math.cos(t) * r * 1.15 + other * math.sin(t) * r * .8 for k in range(n) for t in [math.tau * (k + .5) / n]])
    skin(m, rings, lambda i, j, at: strata(at.y), CREAM)
    m.rock(-64, 0, 8, 17, 11, 14, CREAM, PALE, 2)
    m.rock(58, -1, -8, 9, 6, 8, RUST, CREAM, 1)


# --- Nomad tents ------------------------------------------------------------
def ridge_tent(m, x, z, w, d, h, color, spin):
    def loop(y, kw, kd):
        c, s = math.cos(spin), math.sin(spin)
        return [Vector((x + px * c - pz * s, y, z + px * s + pz * c)) for px, pz in ((-w / 2 * kw, -d / 2 * kd), (w / 2 * kw, -d / 2 * kd), (w / 2 * kw, d / 2 * kd), (-w / 2 * kw, d / 2 * kd))]
    m.shape([loop(-3, 1, 1), loop(h * .34, 1.04, 1.04), loop(h, .7, .04)], [CLOTH, color])


def lantern(m, x, y, z, r=1.2):
    m.lathe([(.1, y - r * 1.4), (r, y), (.1, y + r * 1.4)], 4, LAMP, x, z, kind=GLOW, cap_kind=GLOW)


def nomad_tents(m):
    # The round tent, with a lit door.
    m.lathe([(9.4, -4), (9.8, 5), (11, 5.6), (7, 8.6), (3.2, 11.6), (1, 13), (.4, 17)], 8, [CLOTH, CLOTH_RED, TURQ_PAINT, CLOTH, CLOTH_RED, RUST_DARK], -7, 0)
    m.box(-7, -1, 9.0, 4.6, 5.6, 1.2, LAMP, GLOW)
    ridge_tent(m, 11, -9, 15, 10, 8, CLOTH_RED, .35)
    ridge_tent(m, 14, 9, 12, 8.5, 6.5, TURQ_PAINT, -.5)
    # Two poles with a string of lanterns between them.
    a, b = Vector((-2, 12.5, 14)), Vector((22, 11, -1))
    for p in (a, b):
        m.tube((p.x, -3, p.z), p, .5, RUST_DARK, 4, .35)
        lantern(m, p.x, p.y + 1.6, p.z, 1.3)
    hung = [a.lerp(b, t) - Vector((0, 4 * t * (1 - t) * 3.2, 0)) for t in (0, .2, .4, .6, .8, 1)]
    m.path(hung, [.2] * 6, RUST_DARK, 3)
    for p in hung[1:-1]:
        lantern(m, p.x, p.y - 1.5, p.z, 1.1)
    # A banner in the camp's colour.
    m.tube((-20, -3, -8), (-20, 16, -8), .45, RUST_DARK, 4, .3)
    m.shape([[Vector(p) for p in ((-20, 9, -8.2), (-20, 9, -7.8), (-20, 15.6, -7.8), (-20, 15.6, -8.2))], [Vector(p) for p in ((-13, 11, -8.1), (-13, 11, -7.9), (-13, 13, -7.9), (-13, 13, -8.1))]], TURQ_PAINT)


# --- Dry thorn bushes -------------------------------------------------------
def bush(m, x, z, size, spikes, detail):
    m.rock(x, size * .26, z, size * .6, size * .36, size * .54, THORN, "8a7448", detail, .5)
    tips = []
    for i in range(spikes):
        a, up = math.tau * i / spikes + m.rng.uniform(-.3, .3), m.rng.uniform(.2, 1.15)
        d = Vector((math.cos(a) * math.cos(up), math.sin(up), math.sin(a) * math.cos(up)))
        base = Vector((x, size * .26, z)) + d * size * .3
        tips.append(base + d * size * m.rng.uniform(.5, .82))
        m.tube(base, tips[-1], size * .075, THORN_LIT, 3, size * .012)
    return tips


def thorn_bush(m):
    tips = bush(m, -2, 0, 11, 14, 2)
    tips += bush(m, 8.5, 3, 7, 9, 1)
    for p in tips[1::8]:
        m.rock(p.x, p.y, p.z, .9, .9, .9, POD, None, 1, .1)


# --- Scrap from the wreck ---------------------------------------------------
def hull_scrap(m):
    """A torn plate of hull with a band that still glows, a bare rib and a rusted piece."""
    m.shape([rect(-4, -6, 0, 17, 2.6, .2), rect(-1.5, 9, .5, 15, 2.4, .2), rect(-.4, 13, .8, 14, 2.3, .2), rect(3, 24, 2, 8, 2, .2)], [HULL_LIT, TURQ, HULL], [PLAIN, GLOW, PLAIN])
    m.path([(9, -5, -6), (12, 6, -5), (11, 14, -2), (6, 19, 2)], [1.5, 1.3, 1.1, .8], HULL_DARK, 5)
    m.box(-12, -4, 7, 10, 9, 2.2, RUST, turn=-.5, top=.7, lean=(-3, 1))
    m.rock(0, -2.5, 1, 15, 4.5, 9, SAND, SAND_LIT, 1, .2)


# --- Over the road, at true size --------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the legs go down to y = -72.
def wind_gate(m):
    """A bridge of layered sandstone on two legs that the wind has cut in, with old
    turquoise inlay in both its faces."""
    for x, k in ((-57, 1.12), (56, .92)):
        profile = [(17, -72), (13.5, -40), (14.5, -30), (10.5, -12), (14, -5), (13, 3), (9.2, 13), (12.5, 20), (11.5, 27), (14.5, 40)]
        rings = [oval(x + m.rng.uniform(-1, 1), m.rng.uniform(-1, 1), y, r * k, r * k * 1.1, 8, .2, [m.rng.uniform(.94, 1.05) for _ in range(8)]) for r, y in profile]
        m.shape(rings, [RUST_DARK, RUST, CREAM, CREAM, RUST, CREAM, CREAM, RUST, CREAM])
    rings = []
    for x, low, high, k in ((-83, 42, 56, .5), (-74, 34, 66, .85), (-56, 32, 72, 1), (-40, 33, 76, 1.05), (-22, 41, 75, .95), (0, 46, 71, .85), (22, 43, 66, .85), (40, 34.5, 64, .95), (56, 32, 62, .95), (69, 34, 57, .8), (76, 41, 50, .4)):
        low, high = low + m.rng.uniform(0, 1.2), high + m.rng.uniform(-1.5, 1.5)
        ring = [(low, 8), (low + (high - low) * .2, 14), (low + (high - low) * .42, 10.5), (low + (high - low) * .6, 16), (high - 1, 11.5)]
        ring += [(y, -z) for y, z in reversed(ring)]
        rings.append([Vector((x, y, z * k)) for y, z in ring])
    skin(m, rings, lambda i, j, at: (CREAM, RUST, RUST, PALE, PALE, PALE, RUST, RUST, CREAM, "c9ab7c")[j], CREAM)
    for x, y, r in ((-46, 57, 3.6), (-24, 60, 4.4), (0, 60.5, 5.2), (23, 56.5, 4.4), (45, 52, 3.6)):
        for s in (-1, 1):
            m.shape([[Vector((x + a * r * .8, y + b * r, s * z)) for a, b in ((0, -1), (1, 0), (0, 1), (-1, 0))] for z in (9, 17.2)], TURQ, GLOW, cap_kind=GLOW)


def sweep(m, points, wide, deep, color, z=0.0):
    """A square bar bent through points in the plane of x and y."""
    at, rings = [Vector((x, y, z)) for x, y in points], []
    for i, p in enumerate(at):
        along = (at[min(i + 1, len(at) - 1)] - at[max(i - 1, 0)]).normalized()
        out = Vector((-along.y, along.x, 0)) * wide
        rings.append([p - out + Vector((0, 0, -deep)), p + out + Vector((0, 0, -deep)), p + out + Vector((0, 0, deep)), p - out + Vector((0, 0, deep))])
    m.shape(rings, color)


def hull_frames(m):
    """Three frames of a buried starship that the road runs through, with a few plates of
    its hull still on them and its lights still on. The third frame has snapped."""
    base = [(-48, -72), (-54, -20), (-53, 18), (-45, 42), (-24, 57), (0, 62), (24, 57), (45, 42), (53, 18), (54, -20), (48, -72)]
    frames = []
    for z, k in ((-15, 1.0), (0, 1.06), (15, 1.12)):
        pts = [(x * k, y if y < 0 else y * k) for x, y in base]
        frames.append((z, pts))
        sweep(m, pts[:7] if z > 0 else pts, 2.6, 2.2, HULL_DARK, z)
    sweep(m, [(75, -72), (68, -28), (62, -2), (64, 16)], 2.6, 2.2, HULL_DARK, 15)
    def spot(f, i, more=0.0):
        z, pts = frames[f]
        x, y = pts[i]
        k = 1 + more / math.hypot(x, max(y, 0) + 20)
        return Vector((x * k, y + (max(y, 0) + 20) * (k - 1) if y > 0 else y, z))
    # What holds them together.
    for i in (2, 3, 4, 5, 6):
        m.tube(spot(0, i), spot(2, i) + Vector((0, 0, 5)), 1.5, HULL, 4)
    for i in (7, 8):
        m.tube(spot(0, i) - Vector((0, 0, 4)), spot(1, i) + Vector((0, 0, 6)), 1.5, HULL, 4)
    # Plates of the hull.
    for f, i, color in ((0, 2, HULL_LIT), (1, 2, TURQ_PAINT), (0, 3, TURQ_PAINT), (1, 3, HULL_LIT), (0, 5, HULL), (0, 6, HULL_LIT), (0, 1, RUST), (0, 8, RUST), (1, 1, HULL)):
        m.shape([[spot(f, i, d), spot(f, i + 1, d), spot(f + 1, i + 1, d), spot(f + 1, i, d)] for d in (2.4, 4.6)], color)
    # The lights along the first and the last frame, on the sides one sees when coming.
    for f, side, spans in ((0, -1, (2, 3, 4, 5, 6, 7)), (2, 1, (2, 3, 4, 5))):
        for i in spans:
            a, b = (spot(f, k) + Vector((0, 0, side * 2.6)) for k in (i, i + 1))
            m.tube(a.lerp(b, .07), a.lerp(b, .93), 1.25, TURQ, 3, kind=GLOW)


# --- Right behind the wall, at true size: x = 0 is the side to the road -----
def wind_fin(m):
    """A fin of rock with a sheer edge to the road and a tail cut away by the wind layer
    by layer, its tip hooked back over. Turquoise is set in its edge."""
    rings = []
    for y, x0, x1, t in ((-72, .3, 13.8, 3.5), (4, .5, 13.2, 3.2), (7.5, .4, 13.9, 3.4), (21, .9, 9.2, 2.7), (23.5, .8, 11.4, 2.9), (37, 1.3, 6.4, 2.0), (39.5, 1.2, 8.6, 2.2), (54, 1.6, 4.4, 1.2), (68, .4, 1.2, .2)):
        w, bend = x1 - x0, m.rng.uniform(-.4, .4)
        rings.append([Vector((x0 + w * a, y, t * b + bend)) for a, b in ((0, 0), (.13, .5), (.48, 1), (1, 0), (.48, -1), (.13, -.5))])
    def paint(i, j, at):
        if i in (2, 4, 6) and j in (0, 5):
            return TURQ, GLOW
        return (CREAM, RUST, CREAM, RUST, CREAM, RUST, PALE, PALE)[i]
    skin(m, rings, paint, CREAM)


def banner_pole(m):
    """A nomads' road mark: a pole in a cairn, with a long banner and a lantern."""
    m.lathe([(2.3, -72), (2.1, 1), (1.0, 5)], 5, [RUST, CREAM], 2.6, 0)
    m.tube((2.6, 2, 0), (2.6, 47, 0), .6, RUST_DARK, 5, .4)
    m.tube((1.4, 43, 0), (12.6, 44, 0), .4, RUST_DARK, 4)
    rows = []
    for i, y in enumerate((42.6, 36, 31, 24, 19, 12)):
        wave, out = (0, .7, 1.0, .2, -.8, -.2)[i], (0, .1, .2, .1, .3, .9)[i]
        rows.append([Vector((3.6, y, wave - .15)), Vector((11.8 + out, y + (2.5 if i == 5 else 0), wave * 1.3 - .15)), Vector((11.8 + out, y + (2.5 if i == 5 else 0), wave * 1.3 + .15)), Vector((3.6, y, wave + .15))])
    m.shape(rows, [TURQ_PAINT, CLOTH, TURQ_PAINT, CLOTH_RED, TURQ_PAINT], SOFT)
    lantern(m, 2.6, 49.4, 0, 1.9)


run("dunes", [crescent_dune, wind_ribs, buried_hull, sunk_colossus, moisture_tower, sand_spires, sand_arch, nomad_tents, thorn_bush, hull_scrap,
              wind_gate, hull_frames, wind_fin, banner_pole])
