"""Ship graveyard: a fleet that came down on a pale salt desert, broken, half buried and
picked clean. Its ships are naval blue with a chalk line and an oxide red belly, dark
inside. What the salvagers brought is amber, and their lamps are cyan.
  blender -b --factory-startup -P art/scenery/worlds/wrecks.py -- <folder for the .glb> [<folder for pictures>]
The wind blows towards +z: every drift has its steep, shaded side there.
hull_passage and engine_ring go over the road, bent_rib and salvage_beacon stand right
behind its wall. Those four are at true size.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Salt: level, in the sun, and in the shade of a drift.
SALT, SALT_LIT, SALT_SHADE = "d8cfde", "f3eeee", "ac9fc0"
# The fleet's paint, and the same paint after years of sun.
BLUE, BLUE_PALE, BLUE_DARK = "3c5c80", "7f9ab2", "283d59"
RED, RED_PALE, RED_DARK = "9c3f2b", "bf7158", "5f2722"
CHALK, CHALK_DIM, ROOF = "e9e2d5", "b6adb0", "c6bccb"
# Inside: bones, floors, and the dark. Burnt metal, plain and still hot.
RIB, FLOOR, INSIDE, DARK = "352f40", "786f86", "28222f", "14121b"
SCORCHED, SCORCH = "4d4452", "a8381a"
# The salvagers' gear, and all that still glows.
AMBER, INK, CYAN, EMBER = "f2a51c", "1c1a25", "3fe9ff", "ff6418"


# --- Tools --------------------------------------------------------------------
def face(m, points, look, out):
    """One face that looks towards `out`. look: a colour, or (colour, kind)."""
    corners = []
    for p in points:
        if all((p - q).length > .01 for q in corners):
            corners.append(p)
    if len(corners) < 3:
        return
    made = m.bm.faces.new([m.bm.verts.new(p) for p in corners])
    made.normal_update()
    if made.normal.dot(out) < 0:
        made.normal_flip()
    color, kind = look if isinstance(look, tuple) else (look, PLAIN)
    value = rgb(color)
    for loop in made.loops:
        loop[m.paint] = value
        loop[m.uv].uv = (kind, 0)


def middle(points):
    return sum(points, Vector()) / len(points)


def shell(m, outer, inner, paint, inside=INSIDE, rim=CHALK_DIM, keep=None, closed=True):
    """A skin with a thickness, from two nets of points [row][place]. keep(row, place) says
    which plates are still there; every torn edge gets a rim, so it stays solid. closed:
    whether the last place joins the first. paint, inside and rim: a colour or a function."""
    n, rows = len(outer[0]), len(outer) - 1
    last = n if closed else n - 1

    def there(i, j):
        if not 0 <= i < rows or not (closed or 0 <= j < last):
            return False
        return keep is None or keep(i, j % n)

    for i in range(rows):
        for j in range(last):
            if not there(i, j):
                continue
            net = ((i, j), (i, (j + 1) % n), (i + 1, (j + 1) % n), (i + 1, j))
            a, b = [outer[r][k] for r, k in net], [inner[r][k] for r, k in net]
            out, whole = middle(a) - middle(b), middle(a + b)
            face(m, a, paint(i, j) if callable(paint) else paint, out)
            face(m, b, inside(i, j) if callable(inside) else inside, -out)
            for k, (r, c) in enumerate(((i - 1, j), (i, j + 1), (i + 1, j), (i, j - 1))):
                if not there(r, c):
                    edge = [a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]]
                    face(m, edge, rim(r, c) if callable(rim) else rim, middle(edge) - whole)


def skin(m, rings, paint, first=DARK, last=DARK):
    """Rings joined to one closed body. paint(band, place) gives the look of a face."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rings[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            got = paint(i, j)
            faces.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    for row, got in ((rows[0], first), (rows[-1], last)):
        faces.append((m.bm.faces.new(row),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    m.finish_faces(faces)


def prism(m, points, off, look, side=None, back=None):
    """A flat piece of any outline, `off` thick."""
    points, off = [Vector(p) for p in points], Vector(off)
    normal = sum((a.cross(b) for a, b in zip(points, points[1:] + points[:1])), Vector())
    face(m, points, look, -off)
    face(m, [p + off for p in points], back or look, off)
    for a, b in zip(points, points[1:] + points[:1]):
        face(m, [a, b, b + off, a + off], side or look, (b - a).cross(normal))


def bar(m, points, wide, thick, across, paint, cap=None):
    """A square beam bent through points. wide goes along `across`, thick square to it; both
    are one size or one per point. paint: a colour, or [one side, along, other side, along]."""
    points, across = [Vector(p) for p in points], Vector(across).normalized()
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        out = along.cross(across).normalized()
        w = (wide[i] if isinstance(wide, (list, tuple)) else wide) / 2
        t = (thick[i] if isinstance(thick, (list, tuple)) else thick) / 2
        rings.append([p + across * w * a + out * t * b for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))])
    looks = paint if isinstance(paint, list) else [paint] * 4
    skin(m, rings, lambda i, j: looks[j], cap or looks[1], cap or looks[1])


def turned(m, start, along, profile, n, colors, kinds=PLAIN, spin=0.0, end=None, end_kind=PLAIN):
    """A round thing about a line. profile: (radius, metres along the line), and it may go
    out and come back inside, for something hollow."""
    start, along = Vector(start), Vector(along).normalized()
    side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
    other = along.cross(side)
    m.shape([[start + along * d + (side * math.cos(a) + other * math.sin(a)) * max(r, .02) for i in range(n) for a in [spin + math.tau * (i + .5) / n]] for r, d in profile],
            colors, kinds, True, end, end_kind)


def bell(m, at, along, r, long, n=12, hot=False, body=RED, band=RED, lip=CHALK, spin=0.0):
    """An engine bell, hollow, with or without a glow left in its throat."""
    profile = [(.38, -.12), (.44, .08), (.74, .4), (.95, .78), (1.04, .93), (1.0, 1.0), (.91, .985), (.60, .42), (.30, .16)]
    turned(m, at, along, [(r * a, long * b) for a, b in profile], n, [RIB, body, band, lip, lip, FLOOR, INSIDE, SCORCH if hot else DARK],
           [PLAIN] * 7 + [SOFT if hot else PLAIN], spin, EMBER if hot else DARK, GLOW if hot else PLAIN)


def lamp(m, x, y, z, size=3.0, color=CYAN, tall=None):
    m.box(x, y, z, size, tall or size, size, color, GLOW)


def moved(m, start, matrix):
    """Moves everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = matrix @ v.co


def tilt(pitch=0.0, roll=0.0, yaw=0.0, at=(0, 0, 0)):
    """+x up by pitch, top towards +z by roll, turned by yaw, all in degrees, then put somewhere."""
    return Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(roll), 4, "X") @ Matrix.Rotation(math.radians(pitch), 4, "Z")


def drift(m, x, z, rx, rz, high, foot=12.0, n=8, spin=0.0):
    """Salt blown against a wreck: a dune with one sharp crest along x, a long lit back that
    runs out flat on the ground, and a steep shaded front towards +z. Its ends trail off
    with the wind. n: how many cuts across it."""
    c, s = math.cos(spin), math.sin(spin)
    top, rings = m.rng.uniform(-.28, .28), []
    for i in range(n):
        u = 2 * i / (n - 1) - 1
        v = (u - top) / (1 - top if u > top else 1 + top)
        h = high * max(1 - v * v, .02) * m.rng.uniform(.93, 1.05)
        wide, back = max(1 - u * u, .05) ** .5, .38 * u * u
        # From the foot of its back over the crest to the foot of its front.
        edge = [(-1 * wide, 0), (-.42 * wide, .30), (.02 * wide, .74), (.34 * wide, 1), (.92 * wide, 0)]
        edge = [(edge[0][0] * 1.04, None)] + edge + [(edge[-1][0] * 1.04, None)]
        ring = []
        for pz, y in edge:
            px, pz = u * rx, (pz + back) * rz
            ring.append(Vector((x + px * c - pz * s, -foot if y is None else y * h, z + px * s + pz * c)))
        rings.append(ring)
    skin(m, rings, lambda i, j: (SALT, SALT, SALT_LIT, SALT_LIT, SALT_SHADE, SALT, SALT)[j], SALT, SALT)


# --- What the fleet's ships have in common --------------------------------------
## Half of a hull cut across, from the keel up: (sideways, up), for a hull 1 wide and high.
HALF = [(.30, -.95), (.74, -.68), (.97, -.26), (1, -.04), (1, .34), (.80, .66), (.46, .80)]
## The paint round a hull, starting right of the keel and going over the deck.
LIVERY = [RED_DARK, RED, CHALK, BLUE, BLUE, BLUE_PALE, ROOF, BLUE_PALE, BLUE, BLUE, CHALK, RED, RED_DARK, RED_DARK]
FADED = {BLUE: BLUE_PALE, RED: RED_PALE, CHALK: CHALK_DIM, BLUE_PALE: CHALK_DIM}


def around(x, w, h, k=1.0, y=0.0, slip=None):
    """The outline of a hull at x. slip: how far each point is moved along the ship."""
    points = [(a, b) for a, b in HALF] + [(-a, b) for a, b in reversed(HALF)]
    return [Vector((x + (slip[i] if slip else 0), y + b * h * k, a * w * k)) for i, (a, b) in enumerate(points)]


def worn(m, stripes=None, chance=.12):
    """The livery, a little of it faded, with stripes round the hull: {band: colour}."""
    seen = {}

    def paint(i, j):
        if (i, j) not in seen:
            color = LIVERY[j]
            if stripes and i in stripes and j in (3, 4, 5, 7, 8, 9):
                color = stripes[i]
            seen[i, j] = FADED[color] if color in FADED and m.rng.random() < chance else color
        return seen[i, j]
    return paint


def hoop(m, x, long, w, h, color=CHALK_DIM):
    """A frame that stands out round the hull."""
    shell(m, [around(x, w, h, 1.055), around(x + long, w, h, 1.055)], [around(x, w, h, .98), around(x + long, w, h, .98)], color, rim=color)


def deck(m, x0, x1, y, w, rag, thick=1.8, look=FLOOR):
    """A floor between the sides of a hull, torn off at x1."""
    s = 1 if x1 > x0 else -1
    ends = [(x1 + s * m.rng.uniform(-rag, rag), z * w) for z in (-1, -.62, -.2, .25, .6, 1)]
    prism(m, [(x0, y, -w)] + [(x, y, z) for x, z in ends] + [(x0, y, w)], (0, thick, 0), INSIDE, CHALK_DIM, look)


def vane(m, low, high, thick, colors, cuts, across=(0, 0, 1)):
    """A fin. low and high: its front and back edge at the root and at the tip."""
    across, rings = Vector(across), []
    for t in cuts:
        a, b = Vector(low[0]).lerp(Vector(high[0]), t), Vector(low[1]).lerp(Vector(high[1]), t)
        half = across * thick * (1 - .6 * t) / 2
        rings.append([a, a.lerp(b, .3) + half, b, a.lerp(b, .3) - half])
    m.shape(rings, colors)


def gun_house(m, x, y, z, k, turn, lift, lengths, fine=False):
    """A gun turret: a faceted house on a drum, with two barrels. lengths: of the barrels;
    a short one has snapped off."""
    start = len(m.bm.verts)
    m.lathe([(17, -3), (17, 4), (15.5, 5)], 12 if fine else 8, [AMBER if fine else RIB, RIB], cap_color=RIB)
    plan = [(-20, -9), (-12, -17), (12, -15), (21, -8), (21, 8), (12, 15), (-12, 17), (-20, 9)]
    rings = [[Vector((px * a + b, h, pz * a)) for px, pz in plan] for h, a, b in ((4, .96, 0), (8, 1.06, 0), (13, 1.0, -1), (18, .72, -3))]
    skin(m, rings, lambda i, j: (RIB, RED if j == 3 else BLUE, BLUE_DARK if j == 3 else BLUE)[i], RIB, BLUE_PALE)
    along = Vector((math.cos(math.radians(lift)), math.sin(math.radians(lift)), 0))
    for side, long in zip((-6.5, 6.5), lengths):
        at, whole = Vector((14, 11, side)), long > 30
        if fine and whole:
            turned(m, at, along, [(4.4, 0), (3.8, 11), (2.7, 12), (2.2, long - 7), (3.3, long - 6), (3.3, long), (1.8, long), (1.7, long - 3)], 7, [RIB, CHALK_DIM, CHALK_DIM, RIB, RIB, INK, INK], end=DARK)
        elif fine:
            # Snapped: a ragged end, and dark inside.
            turned(m, at, along, [(4.4, 0), (3.8, 11), (2.7, 12), (2.5, long)], 7, [RIB, CHALK_DIM, CHALK_DIM], end=DARK)
            for a in (0, 2.2, 4.1):
                side_, up_ = math.cos(a) * 1.9, math.sin(a) * 1.9
                m.tube(at + along * (long - 1) + Vector((-along.y * up_, along.x * up_, side_)), at + along * (long + 4) + Vector((-along.y * up_, along.x * up_, side_)) * 1.6, .8, CHALK_DIM, 3, .1)
        else:
            turned(m, at, along, [(3.6, 0), (2.3, 12), (2.2, long)], 5, [RIB, CHALK_DIM], end=DARK)
    if fine:
        # The range finder across its roof, with a dead eye at each end.
        m.tube((-9, 20.5, -19), (-9, 20.5, 19), 2.3, CHALK, 6)
        for s in (-1, 1):
            m.tube((-9, 20.5, s * 19), (-9, 20.5, s * 21), 3.0, RIB, 6)
        m.box(-9, 16, 0, 7, 5, 9, BLUE_DARK)
    moved(m, start, tilt(yaw=turn, at=(x, y, z)) @ Matrix.Scale(k, 4))


# --- The landmark ---------------------------------------------------------------
def broken_flagship(m):
    """A capital ship that broke in two. The bow ploughed up a bank of salt and rests on
    it with its jaws open, the stern lies level and sunk, and the decks show in the break."""
    # The bow half, from the tip of its upper jaw at x = 0 to the break at x = 195.
    start = len(m.bm.verts)
    fore = [(62, 31, 31), (76, 35, 34.5), (92, 38.8, 38.3), (106, 41, 40), (118, 42, 41)]
    skin(m, [around(*s) for s in fore], worn(m, {1: CHALK, 2: RED}))
    upper = [(1, .06), (1, .34), (.80, .66), (.46, .80)]
    lower = [(.30, -.95), (.74, -.68), (.97, -.30)]

    def jaw(half, stations, colors):
        rings = [[Vector((x, y + b * h, a * w)) for a, b in half + [(-a, b) for a, b in reversed(half)]] for x, w, h, y in stations]
        skin(m, rings, lambda i, j: colors[i][j] if isinstance(colors[i], list) else colors[i], CHALK_DIM, DARK)
    top = [BLUE, BLUE, BLUE_PALE, ROOF, BLUE_PALE, BLUE, BLUE, DARK]
    jaw(upper, [(0, 11, 13, 9), (7, 17, 19, 6.5), (26, 24, 26, 3), (44, 28.5, 29.5, 1), (62.5, 31, 31, 0)], [[CHALK] * 7 + [DARK], top, top, top])
    jaw(lower, [(20, 13, 15, -13), (27, 19, 21, -9), (44, 26, 27, -4), (62.5, 31, 31, 0)], [CHALK, RED, [RED_DARK, RED, DARK, RED, RED_DARK, RED_DARK]])
    for z in (-17, 0, 17):
        lamp(m, 60.6, -4.5, z, 3.4)
    hoop(m, 111, 6, 41.6, 40.6)
    for x in (82, 89, 96, 103, 124):
        m.box(x, 4, 0, 3.4, 4.4, {82: 74, 89: 77.4, 96: 80.4, 103: 82.4, 124: 85.4}[x], INK)
    m.box(98, 29, 0, 26, 7, 26, CHALK_DIM, top=.85, cap_color=ROOF)
    gun_house(m, 98, 36, 0, .85, 196, 16, (42, 42))
    # The torn part of the bow: skin, frames, decks and what stood on them.
    at = [118, 134, 150, 165, 180, 194]
    gone = {1: {5, 6}, 2: {3, 4, 5, 6, 7}, 3: {2, 3, 4, 5, 6, 7, 8}, 4: {2, 3, 4, 5, 6, 7, 8, 9, 10}}
    slips = [[m.rng.uniform(-6, 6) if i > 1 else 0 for _ in range(14)] for i in range(6)]
    shell(m, [around(x, 42, 41, 1, 0, s) for x, s in zip(at, slips)], [around(x, 42, 41, .93, 0, s) for x, s in zip(at, slips)],
          worn(m), keep=lambda i, j: j not in gone.get(i, ()))
    for x, spans in ((142, ((4, 9),)), (158, ((2, 10),)), (174, ((1, 5), (6, 11))), (189, ((0, 4), (8, 13)))):
        ring = around(x, 42, 41, .955)
        for a, b in spans:
            bar(m, ring[a:b + 1], 3.2, 3.4, (1, 0, 0), RIB)
    for y, w, end in ((19, 36, 172), (5, 38.5, 186), (-10, 36.5, 181), (-24, 29.5, 196)):
        deck(m, 117, end, y, w, 7)
    for x, y, z, w, h, d, color in ((146, 6.8, 0, 2, 12.2, 74, BLUE_PALE), (162, -8.2, 6, 2, 13.2, 58, CHALK_DIM), (156, -22.2, -4, 2, 12.2, 56, RED_PALE), (172, 6.8, -14, 22, 12.2, 2, CHALK_DIM), (136, 20.8, 4, 18, 9, 26, RED)):
        m.box(x, y, z, w, h, d, color)
    lamp(m, 168, 15.4, 20, 3.4), lamp(m, 176, 1.4, 27, 3.4), lamp(m, 174, -13.6, 18, 3.4), lamp(m, 178, 1.4, -22, 3.4)
    moved(m, start, tilt(-13.5, 15, 7, (-22, 15, -6)) @ Matrix.Translation((-195, 0, 0)))

    # The stern half, from the break at x = 0, over a waist, to the great engine block.
    start = len(m.bm.verts)
    aft = [(66, 42, 41), (82, 42, 41), (98, 41.5, 40.5), (112, 40, 39), (122, 40, 39), (131, 49, 46), (152, 50, 47), (170, 48.5, 45.5), (179, 42, 40)]
    skin(m, [around(*s) for s in aft], worn(m, {1: CHALK, 2: RED, 7: SCORCHED}), DARK, RIB)
    at = [-6, 8, 22, 36, 50, 66]
    gone = {0: {2, 3, 4, 5, 6, 7, 8, 9, 10}, 1: {2, 3, 4, 5, 6, 7, 8, 9}, 2: {3, 4, 5, 6, 7, 8, 9}, 3: {4, 5, 6, 7}, 4: {6}}
    slips = [[m.rng.uniform(-6, 6) if i < 4 else 0 for _ in range(14)] for i in range(6)]
    shell(m, [around(x, 42, 41, 1, 0, s) for x, s in zip(at, slips)], [around(x, 42, 41, .93, 0, s) for x, s in zip(at, slips)],
          worn(m), keep=lambda i, j: j not in gone[i])
    for x, spans in ((0, ((0, 4), (9, 13))), (15, ((0, 5), (7, 13))), (30, ((2, 11),)), (44, ((3, 10),))):
        ring = around(x, 42, 41, .955)
        for a, b in spans:
            bar(m, ring[a:b + 1], 3.2, 3.4, (1, 0, 0), RIB)
    for y, w, end in ((19, 36, 24), (5, 38.5, 6), (-10, 36.5, 14), (-24, 29.5, -6)):
        deck(m, 68, end, y, w, 7)
    for x, y, z, w, h, d, color in ((42, 6.8, 0, 2, 12.2, 74, BLUE_PALE), (32, -8.2, 0, 2, 13.2, 70, CHALK_DIM), (26, -22.2, 8, 2, 12.2, 44, RED_PALE), (26, 6.8, 14, 30, 12.2, 2, CHALK_DIM)):
        m.box(x, y, z, w, h, d, color)
    # Two holds still burn.
    m.box(24, -22.2, -13, 12, 11.8, 28, EMBER, SOFT), m.box(37, 6.8, 16, 7, 12, 26, EMBER, SOFT)
    lamp(m, 14, 1.4, -24, 3.4), lamp(m, 28, 15.4, 25, 3.4), lamp(m, 20, -13.6, 26, 3.4)
    hoop(m, 72, 6, 42, 41), hoop(m, 138, 7, 50, 47)
    # The command tower, with wings out over both sides, and the sail behind it.
    top = 32.6
    m.box(100, top - 3, 0, 46, 14, 40, CHALK_DIM, top=.9, cap_color=ROOF)
    m.box(101, top + 10, 0, 32, 19, 26, BLUE, top=.86, lean=(-4, 0), cap_color=ROOF)
    m.box(97, top + 28, 0, 21, 4.4, 66, INK, top=1.06)
    m.box(97, top + 32.4, 0, 22.4, 8, 70, CHALK, top=.86, cap_color=ROOF)
    for s in (-1, 1):
        m.tube((101, top + 12, s * 12), (98, top + 29, s * 30), 1.9, RIB, 4)
    vane(m, ((93, top + 40, 0), (110, top + 40, 0)), ((122, top + 86, 0), (131, top + 84, 0)), 7, [RED, RED, CHALK_DIM], (0, .5, .9, 1))
    lamp(m, 126, top + 84, 0, 4.4)
    lamp(m, 88, top + 28.4, 27, 3.4)
    gun_house(m, 152, top + 3, 0, .85, 24, 20, (42, 27))
    # Ports along both sides, vents in the engine block, the fins and the engines.
    for x in (54, 61, 86, 93, 100, 107):
        m.box(x, 4, 0, 3.4, 4.4, 85.4, INK)
    for x in (150, 157, 164):
        m.box(x, 1, 0, 3.6, 15, 100.6, INK)
    vane(m, ((156, -4, 48), (177, -6, 44)), ((184, 14, 86), (196, 12, 84)), 7, [BLUE, CHALK, RED], (0, .5, .66, 1), (0, 1, 0))
    vane(m, ((156, -4, -48), (177, -6, -44)), ((170, 2, -66), (184, 1, -64)), 7, [BLUE, RIB], (0, .8, 1), (0, 1, 0))
    for y, z, r, hot in ((13, 0, 21.5, True), (-13, -28, 16.5, False), (-13, 28, 16.5, False)):
        bell(m, (178, y, z), (1, 0, 0), r, r * 2.0, 12, hot)
    moved(m, start, tilt(-4.5, -9, 4, (8, 28, 4)))

    # The keel between the halves, and the salt that took them.
    bar(m, [(-26, -8, 0), (-12, 3, 4), (0, 1, 6), (12, -9, 4)], 5, 5, (0, 0, 1), RIB)
    drift(m, -128, 14, 94, 62, 27)
    drift(m, -34, -30, 62, 40, 15)
    drift(m, 86, -36, 92, 40, 22)
    drift(m, 192, 16, 40, 48, 15)
    drift(m, 60, 50, 60, 26, 10)


def nose_down_ship(m):
    """A cruiser of the same fleet that came down on its nose and stands there, its engines
    in the sky and its command tower out sideways. Amidships the wind blows through it."""
    start = len(m.bm.verts)
    skin(m, [around(*s) for s in ((-18, 7, 8), (2, 13, 15), (24, 18.5, 21.5), (46, 22, 26), (64, 24, 28), (80, 25, 29), (94, 25, 29))], worn(m, {3: CHALK, 4: RED}, .1))
    # Amidships: frames, floors, and skin only here and there.
    at = [94, 108, 122, 136, 150]
    gone = {0: {3, 4, 8, 9}, 1: {1, 2, 3, 4, 5, 7, 8, 9, 10, 11}, 2: {1, 2, 3, 4, 5, 7, 8, 9, 10, 11}, 3: {3, 4, 5, 8, 9}}
    slips = [[m.rng.uniform(-5, 5) if 0 < i < 4 else 0 for _ in range(14)] for i in range(5)]
    shell(m, [around(x, 25, 29, 1, 0, s) for x, s in zip(at, slips)], [around(x, 25, 29, .91, 0, s) for x, s in zip(at, slips)], worn(m), keep=lambda i, j: j not in gone[i])
    for x in (101, 115, 129, 143):
        bar(m, around(x, 25, 29, .91), 2.8, 3, (1, 0, 0), RIB)
    for x0, x1, y, w in ((92, 117, -9, 21.5), (152, 126, 7, 22)):
        deck(m, x0, x1, y, w, 5)
    for x, y, z, w, h, d, look in ((108, -7.2, 0, 1.8, 28, 40, CHALK_DIM), (137, 8.8, 0, 1.8, 14, 40, BLUE_PALE), (110, -19, 0, 1.8, 9, 18, RED_PALE)):
        m.box(x, y, z, w, h, d, look)
    # Its core runs through from end to end, and still smolders.
    m.tube((92, -1, 0), (152, -1, 0), 5, RIB, 7)
    m.tube((116, -1, 0), (131, -1, 0), 6.4, EMBER, 7, kind=SOFT)
    for x, y, z in ((110, 14, 17), (112, -6, -17), (139, 12, 16)):
        lamp(m, x, y, z, 3.6)
    skin(m, [around(*s) for s in ((150, 25, 29), (166, 24.5, 28.5), (178, 24, 28), (186, 31, 34), (204, 32, 35), (214, 30, 33), (219, 25, 28))], worn(m, {5: SCORCHED}, .1), DARK, RIB)
    hoop(m, 192, 6, 32, 35)
    # The command tower and a gun turret stand out sideways.
    m.box(162, 21, 0, 30, 9, 26, CHALK_DIM, top=.9, cap_color=ROOF)
    m.box(163, 29.5, 0, 20, 14, 17, BLUE, top=.86, cap_color=ROOF)
    m.box(161, 43, 0, 13, 3.4, 42, INK, top=1.06)
    m.box(161, 46.4, 0, 14, 6, 45, CHALK, top=.86, cap_color=ROOF)
    lamp(m, 156, 43.4, 16, 3)
    gun_house(m, 72, 23, 0, .62, 14, 24, (42, 26))
    # Fins, one of them broken off, and the engines.
    for across, a, b, c, k in (((0, 0, 1), (0, 30, 0), (0, 27, 0), (0, 74, 0), 1), ((0, 1, 0), (0, 0, 30), (0, -1, 27), (0, 8, 70), 1), ((0, 1, 0), (0, 0, -30), (0, -1, -27), (0, 3, -46), .42)):
        lead, tail, tip = Vector((186, 0, 0)) + Vector(a), Vector((212, 0, 0)) + Vector(b), Vector((214 if k == 1 else 197, 0, 0)) + Vector(c)
        vane(m, (lead, tail), (tip, tip + Vector((16 if k == 1 else 18, -2, 0))), 6.5, [BLUE, CHALK, RED] if k == 1 else [BLUE, RIB], (0, .5, .66, 1) if k == 1 else (0, .8, 1), across)
    bell(m, (218, 10, 0), (1, 0, 0), 14, 36, 11, True)
    for z in (-1, 1):
        bell(m, (218, -9, z * 16), (1, .02, z * .05), 10.5, 26, 9)
    lamp(m, 219, 24, 0, 4.4)
    moved(m, start, tilt(80, 0, 24, (0, -4, 0)) @ Matrix.Rotation(math.radians(6), 4, "X"))
    # The ring of salt it threw up.
    rings = []
    for k, y in ((62, -12), (56, 0), (43, 9), (33, 11), (22, 5), (15, -6)):
        rings.append([Vector((math.cos(a) * k * q + 3, y * (1.25 + .5 * math.cos(a)) if y > 0 else y, math.sin(a) * k * q)) for i in range(13) for a, q in [(math.tau * i / 13, 1 + .07 * math.sin(i * 2.4))]])
    skin(m, rings, lambda i, j: (SALT, SALT, SALT_LIT, SALT_LIT, SALT_SHADE)[i], SALT, SALT_SHADE)
    # A plate that fell off it.
    prism(m, [(44, -6, 34), (64, -6, 20), (69, 16, 21), (60, 25, 27), (49, 20, 34)], (-1.5, .5, -2), RED, CHALK_DIM, INSIDE)


# --- Middle-sized wrecks ----------------------------------------------------------
def bell_cluster(m):
    """The stern of a ship that broke off with all its engines and rolled on its side. The
    bells point to +z; one has come off and lies in front."""
    start = len(m.bm.verts)
    skin(m, [around(*s) for s in ((-6, 46, 41), (8, 46, 41), (22, 45, 40), (28, 40, 36))], worn(m, {0: CHALK}, .1), DARK, RIB)
    at = [-40, -24, -6]
    slips = [[m.rng.uniform(-8, 5) if i == 0 else m.rng.uniform(-4, 4) if i == 1 else 0 for _ in range(14)] for i in range(3)]
    gone = {0: {3, 4, 6, 7, 8, 11}, 1: {4, 7}}
    shell(m, [around(x, 46, 41, 1, 0, s) for x, s in zip(at, slips)], [around(x, 46, 41, .93, 0, s) for x, s in zip(at, slips)], worn(m), keep=lambda i, j: j not in gone[i])
    for x, a, b in ((-32, 2, 9), (-17, 3, 9)):
        bar(m, around(x, 46, 41, .955)[a:b + 1], 3.2, 3.4, (1, 0, 0), RIB)
    deck(m, -5, -32, 0, 41, 6)
    # The plate the engines push on, and the struts that hold the middle one.
    skin(m, [around(27.5, 37, 33), around(31, 35.5, 31.5)], lambda i, j: CHALK_DIM, RIB, FLOOR)
    for a in (.6, 3.9):
        m.tube((30, -3 + math.sin(a) * 26, math.cos(a) * 26), (44, -3 + math.sin(a) * 13, math.cos(a) * 13), 1.7, RIB, 4)
    # A large bell in the middle and four round it: the lowest is wholly under the salt, so
    # it isn't made, and where one is gone the socket glows.
    bell(m, (30, -3, 0), (1, 0, 0), 17.5, 40, 10, True)
    where = tilt(5, 33, -84, (-4, 21, -8))
    for y, z in sorted(((18, 27), (-22, 27), (-22, -27)), key=lambda p: (where @ Vector((27, *p))).y)[1:]:
        bell(m, (30, y, z), (1, 0, 0), 12.5, 29, 8)
    turned(m, (30, 18, -25), (1, 0, 0), [(8, 0), (8, 6), (6, 6.4), (5, 3)], 9, [RIB, CHALK_DIM, DARK], end=EMBER, end_kind=GLOW)
    moved(m, start, where)
    bell(m, (54, 3, 42), (.8, .10, .55), 12.5, 29, 7)
    drift(m, -12, -38, 60, 28, 21), drift(m, -8, 40, 40, 17, 7), drift(m, 60, 57, 28, 17, 6, n=6), drift(m, -44, 24, 30, 24, 10, n=6)


def keel_ribs(m):
    """The bones of a ship: its frames stand in two rows like the ribs of a whale."""
    count = 10

    def size(i):
        return math.sin(math.pi * (.14 + .80 * i / (count - 1))) ** .8

    def spot(i, z, y):
        return Vector(((i / (count - 1) - .5) * 148 + max(y - .5, 0) * 10, max(y * 70 * size(i), -9), z * 34 * size(i)))
    for i in range(count):
        for s in (-1, 1):
            curve = [(.50, -.3), (.84, .02), (1.06, .28), (1.05, .56), (.79, .82), (.28, 1.0)]
            # Three have snapped.
            left = {(2, 1): 4, (6, -1): 4, (8, 1): 5}.get((i, s), 6)
            points = [spot(i, s * z, y) for z, y in curve[:left]]
            k = [(1 - .13 * j) * (.55 + .5 * size(i)) for j in range(left)]
            # The outer flange still has some paint.
            looks = [CHALK_DIM, RIB, INSIDE, RIB] if s > 0 else [INSIDE, RIB, CHALK_DIM, RIB]
            bar(m, points, [7.4 * a for a in k], [6.6 * a for a in k], (1, 0, 0), looks, RIB)
    # The keel comes out of the salt at one end, and two long beams still tie the frames.
    bar(m, [(-86, 9, 0), (-74, 1, 0), (-50, -3, 0), (40, -4, 0), (70, -4, 0)], 6, 5, (0, 0, 1), [RED, RED_DARK, RED, RED_DARK])
    for a, b, z, y in ((1, 5, -1.06, .30), (2, 6, 1.06, .28), (3, 5, 1.05, .56)):
        bar(m, [spot(i, z, y) for i in range(a, b + 1)], 2.8, 2.8, (0, 1, 0), RIB)
    # A few plates that nobody has cut off yet: red below, blue above.
    for i, s, k in ((3, -1, 3), (4, -1, 4), (4, 1, 3)):
        net = [[spot(r, s * z * q, y) for z, y in ((.84, .02), (1.06, .28), (1.05, .56), (.79, .82))[:k]] for q in (1.12, 1.05) for r in (i, i + 1)]
        shell(m, net[:2], net[2:], lambda r, j: (RED, BLUE, BLUE_PALE)[j], closed=False)
    lamp(m, spot(5, 0, 0).x, 0, spot(5, 1, .3).z - 8, 3.4, tall=5)
    drift(m, -30, -24, 58, 20, 11, n=6), drift(m, 44, 24, 48, 18, 8, n=6)


def sunk_turret(m):
    """A gun turret as they stand on the flagship, sunk to its deck ring. One barrel still
    points at the sky, the other has snapped and its end stands in the salt."""
    start = len(m.bm.verts)
    m.lathe([(25, -16), (25, -2), (28, -1), (28, 3), (22, 4)], 14, [RED, RIB, CHALK, RIB], cap_color=FLOOR)
    gun_house(m, 0, 3, 0, 1.5, 0, 24, (50, 25), True)
    moved(m, start, tilt(5, 13, 0, (-12, 4, 0)))
    m.tube((56, -8, 24), (47, 19, 21), 3.3, CHALK_DIM, 7, 3.6)
    m.tube((57.7, -13, 24.6), (56, -8, 24), 4.9, RED, 7)
    lamp(m, 47, 18.6, 21, 2.6)
    drift(m, -22, -22, 40, 24, 13), drift(m, 42, 22, 30, 15, 6, n=6), drift(m, 6, 27, 32, 15, 9, n=6)


def torn_fin(m):
    """The tail fin of a ship as large as the flagship, stuck in the salt by its root. Its
    back edge is torn open to the spars."""
    start = len(m.bm.verts)
    rows, cols = 7, 5

    def net(side):
        out = []
        for i in range(rows + 1):
            t = i / rows
            a, b = Vector((-34 + 46 * t, -14 + 122 * t, 0)), Vector((36 + 9 * t, -14 + 113 * t, 0))
            half = 5.4 * (1 - .62 * t)
            out.append([a.lerp(b, u) + Vector((0, 0, side * half * k)) for u, k in ((0, .12), (.16, .8), (.36, 1), (.58, .9), (.8, .6), (1, .15))])
        return out
    gone = {(1, 4), (2, 4), (2, 3), (3, 4), (3, 3), (4, 4), (0, 4)}
    front, back = net(1), net(-1)
    for i in range(1, 6):
        for j in (3, 4, 5):
            shift = Vector((m.rng.uniform(-2.5, 2.5), m.rng.uniform(-2.5, 2.5), 0))
            front[i][j] += shift
            back[i][j] += shift
    # A chalk front edge and one broad stripe, as on the flagship's fins.
    look = lambda i, j: CHALK if j == 0 or i == 4 else RED if i > 4 else BLUE_PALE if (i, j) in ((2, 1), (3, 1), (3, 2)) else BLUE
    shell(m, front, back, look, look, CHALK_DIM, lambda i, j: (i, j) not in gone, False)
    whole = net(0)
    for j in (3, 4):
        m.tube(whole[0][j], whole[5][j], 2.0, RIB, 4)
    for i, end in ((1, .97), (2, .86), (3, 1.0), (4, .9)):
        m.tube(whole[i][2], whole[i][2].lerp(whole[i][5], end), 1.7, RIB, 4)
    # The hinge it hung from.
    m.tube((-22, -3, -9), (-22, -3, 9), 5, RIB, 8)
    m.tube((14, -4, -9), (14, -4, 9), 5, RIB, 8)
    lamp(m, whole[rows][0].x + 3, whole[rows][0].y - 1, 0, 3.4, tall=5)
    moved(m, start, tilt(5, 11, 12, (0, 2, 0)))
    drift(m, -8, -13, 46, 20, 14), drift(m, 14, 13, 40, 15, 9, n=6)


def cutter_rig(m):
    """The salvagers' gantry, straddling a length of hull and slicing it up with a cyan beam.
    The cut still glows, and the last slices lie in front."""
    # The hull, along z, with its fresh cut under the gantry.
    start = len(m.bm.verts)
    at = [-48, -32, -16, 0]
    slips = [[m.rng.uniform(-5, 5) if i == 0 else 0 for _ in range(14)] for i in range(4)]
    gone = {0: {2, 3, 4, 5, 9}, 1: {4}}
    shell(m, [around(x, 21, 21, 1, 0, s) for x, s in zip(at, slips)], [around(x, 21, 21, .89, 0, s) for x, s in zip(at, slips)], worn(m, {1: CHALK}, .1), INSIDE,
          lambda r, c: (EMBER, GLOW) if r == 3 else CHALK_DIM, lambda i, j: j not in gone.get(i, ()))
    for y, w in ((6, 18.5), (-6, 18.5)):
        prism(m, [(-38, y, -w), (-1, y, -w), (-1, y, w), (-38, y, w)], (0, 1.6, 0), FLOOR, CHALK_DIM)
    m.box(-20, -4.4, 0, 1.6, 10.4, 36, BLUE_PALE), m.box(-14, 6.6, 0, 1.6, 7, 23, RED_PALE)
    moved(m, start, tilt(0, 0, -90, (0, 14, 0)))
    for z, x, pitch, lift in ((9, 2, 5, 13), (30, -9, 76, 3)):
        start = len(m.bm.verts)
        shell(m, [around(0, 21, 21), around(6, 21, 21)], [around(0, 21, 21, .86), around(6, 21, 21, .86)], lambda i, j: LIVERY[j], INSIDE, CHALK_DIM)
        moved(m, start, tilt(pitch, 0, -90, (x, lift, z)))
    # Two crawlers, two legs on each, and the beam over the top.
    for s in (-1, 1):
        skin(m, [[Vector((s * (35 + d), y, z)) for z, y in ((-20, 4), (-15, -4), (15, -4), (20, 4), (14, 10), (-14, 10))] for d in (-5, 5)], lambda i, j: INK if j in (0, 1, 2) else FLOOR, INK, INK)
        for z in (-11, 0, 11):
            m.box(s * 40.2, 1.4, z, .9, 5.4, 6, AMBER)
        for z in (-1, 1):
            m.tube((s * 35, 8, z * 12), (s * 29, 60, z * 3.4), 2.4, AMBER, 4, 1.8)
        m.box(s * 33.2, 24, 0, 3, 3, 18, INK), m.box(s * 31.2, 42, 0, 2.6, 2.6, 11, INK)
        m.box(s * 30, 58, 0, 13, 9, 12, INK)
        lamp(m, s * 30, 67, 0, 4.4)
    m.box(0, 60, 0, 48, 5, 7, AMBER, cap_color=INK)
    m.box(0, 65, 0, 48, 1.4, 2.4, INK)
    # The cutting head on its trolley, and the cabin beside it.
    m.box(2, 57, 0, 13, 11, 11, AMBER, cap_color=INK)
    m.lathe([(1.6, 41), (4, 44), (4, 52), (6, 57)], 6, [INK, CHALK_DIM, INK], 2, 0)
    m.lathe([(.9, 29), (1.3, 41.4)], 5, CYAN, 2, 0, kind=GLOW)
    m.box(-15, 49.4, 0, 10, 11, 10, CHALK, cap_color=INK)
    m.box(-15, 52.4, 0, 10.8, 4, 10.8, CYAN, SOFT)
    drift(m, -2, -34, 40, 22, 10, n=6), drift(m, 24, 8, 20, 13, 5, n=6)


# --- Small ones to scatter ----------------------------------------------------------
def curved_plate(m, w, h, bend, thick, look, gone, rows=4, cols=5):
    """A bent plate of hull that stands on y = -6, with a torn upper edge."""
    front, back = [], []
    for i in range(rows + 1):
        a, b = [], []
        for j in range(cols + 1):
            u = j / cols - .5
            y = -6 + (h + 6) * i / rows + (m.rng.uniform(-2.2, 2.2) if i == rows else 0)
            z = bend * (1 - (2 * u) ** 2)
            a.append(Vector((u * w * (1 - .1 * i / rows), y, z)))
            b.append(Vector((u * w * (1 - .1 * i / rows) * .97, y, z - thick)))
        front.append(a), back.append(b)
    shell(m, front, back, look, INSIDE, CHALK_DIM, lambda i, j: (i, j) not in gone, False)


def stuck_plate(m):
    """A plate of hull that fell from the sky on its edge."""
    start = len(m.bm.verts)
    curved_plate(m, 27, 29, 5, 1.6, lambda i, j: (RED, CHALK, BLUE, BLUE)[i], {(3, 0), (3, 4), (2, 4)})
    for x, top in ((-6.6, 24), (5.4, 29.5)):
        bar(m, [(x, -6, .8), (x, 10, 1.0), (x, top, 1.0)], 1.7, 2.4, (1, 0, 0), RIB)
    bar(m, [(-11.4, 13, -2.6), (0, 13, 1.6), (8, 13, -.6)], 1.6, 1.8, (0, 1, 0), RIB)
    moved(m, start, tilt(-7, -12, 14, (0, 0, 0)))
    start = len(m.bm.verts)
    curved_plate(m, 12, 13, 2, 1.3, lambda i, j: (AMBER if j else INK, RED)[i], {(1, 1)}, 2, 2)
    moved(m, start, tilt(11, 16, -38, (19, 0, 5)))
    drift(m, -1, -7, 19, 9, 6.5, 8, 6), drift(m, 10, 6.5, 16, 6.5, 4, 8, 6)


def spilled_cargo(m):
    """Freight that fell out of a hold and slid down a drift, one box burst open."""
    def freight(long, wide, color, matrix, open_=False):
        start = len(m.bm.verts)
        a, c = wide / 2, wide / 2 * .72
        rings = [[Vector((x, y * k + a, z * k)) for y, z in ((-a, -c), (-a, c), (-c, a), (c, a), (a, c), (a, -c), (c, -a), (-c, -a))] for x, k in ((-long / 2, 1), (-long / 2 + 2, 1), (long / 2 - 2, 1), (long / 2, 1))]
        skin(m, rings, lambda i, j: color if i == 1 else INK if j % 2 else CHALK_DIM, FLOOR, DARK if open_ else FLOOR)
        if open_:
            m.box(long / 2 - .5, 1.5, 0, 1.2, wide - 3, wide - 3, EMBER, SOFT)
            m.box(long / 2 + 3.6, .8, wide / 2 + 1, 7.4, wide - 1.6, 1, color, turn=.5)
        moved(m, start, matrix)
    freight(20, 10, BLUE, tilt(-9, 0, 24, (-12, -2.4, -4)))
    freight(20, 10, RED, tilt(5, 8, -14, (12, -2, -8)))
    freight(20, 10, CHALK, tilt(12, 0, 62, (3, 6.4, -4)))
    freight(17, 9, RED_PALE, tilt(-6, 20, -32, (-4, -2, 13)), True)
    freight(17, 9, BLUE_PALE, tilt(28, 0, 8, (23, -3.5, 10)))
    drift(m, -4, -11, 27, 11, 5.5, 8, 5)


def escape_pod(m):
    """An escape pod that ploughed in nose first, its door open and its light still on."""
    start = len(m.bm.verts)
    turned(m, (0, 0, 0), (1, 0, 0), [(3, -11), (6.4, -8), (7.4, -3), (7.4, 4), (6.2, 9), (4.4, 12), (5, 12.6), (5, 15.4), (3, 14)], 8, [INK, RED_DARK, CHALK, BLUE, BLUE, RIB, CHALK_DIM, INK], end=EMBER, end_kind=SOFT)
    for a in (.55, 2.6, 4.7):
        d = Vector((0, math.sin(a), math.cos(a)))
        vane(m, (Vector((3, 0, 0)) + d * 6, Vector((12, 0, 0)) + d * 4), (Vector((11, 0, 0)) + d * 13.5, Vector((17, 0, 0)) + d * 12.5), 1.6, [RED, CHALK], (0, .7, 1), (0, -d.z, d.y))
    # The doorway towards +z, warm inside, its door swung up like a wing.
    m.box(-.2, -3.6, 5.6, 7.4, 8, 3.6, INK), m.box(-.2, -2.8, 6.2, 5.6, 6.4, 3.4, AMBER, SOFT)
    prism(m, [(-3.6, 4.6, 7.2), (3.2, 4.6, 7.2), (3.2, 9.6, 14), (-3.6, 9.6, 14)], (0, .9, -.6), INK, INK, CHALK)
    lamp(m, -1, 7, 0, 2.6)
    moved(m, start, tilt(27, 6, 14, (0, 4.6, 0)))
    # The step from the door, and the salt it pushed up.
    prism(m, [(-4, 2.6, 8.4), (2, 2.6, 7.4), (3.4, -1.4, 15), (-2.6, -1.4, 16)], (0, .8, .2), INK, INK, CHALK_DIM)
    drift(m, -9, -3, 11, 12, 4.8, 8, 5), drift(m, 8, -7, 14, 8, 3.4, 8, 5)


# --- Over the road, at true size --------------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the feet go down to y = -70.
def hull_passage(m):
    """A slice of a ship's hull that stands where the road goes, through its old hangar. Its
    ends are torn off, so its decks lie open on both sides of the road like the floors of a
    house, some of them lit by the salvagers. The hangar's own lights still burn."""
    # Half of it seen along the road, from the ground up, with a corner at every deck:
    # the skin at its widest, the skin at the torn ends, and the wall of the hangar with its back.
    wide = [(57, -70), (67.5, -38), (71.5, -13), (71, 10), (65.5, 32), (50, 51), (24, 62)]
    ends = [(51, -70), (58.5, -38), (61.5, -13), (61, 10), (56.5, 30), (44, 44), (21.5, 52.5)]
    wall = [(44, -70), (44.5, -38), (45, -13), (45, 10), (44, 32), (34, 41.5), (15, 45.5)]
    back = [(45.7, -70), (46.2, -38), (46.7, -13), (46.7, 10.4), (45.6, 32.8), (34.9, 43.2), (15.3, 47.3)]
    both = lambda side: side + [(-x, y) for x, y in reversed(side)]
    net = lambda side, z, k=1.0: [Vector((x * k, y * (k if y > 0 else 1), z)) for x, y in both(side)]
    # The skin, thin and torn, narrower at its ends so that its paint shows from the road.
    rag = [[m.rng.uniform(-3, 3) for _ in range(14)] for _ in range(2)]
    outer = [net(ends, -17), net(wide, -7), net(wide, 7), net(ends, 17)]
    inner = [net(ends, -17, .967), net(wide, -7, .972), net(wide, 7, .972), net(ends, 17, .967)]
    for r, slip in ((0, rag[0]), (3, rag[1])):
        for j in range(14):
            outer[r][j].z += slip[j]
            inner[r][j].z += slip[j]
    livery = [RED_DARK, RED, RED, CHALK, BLUE, BLUE_PALE, ROOF, BLUE_PALE, BLUE, CHALK, RED, RED, RED_DARK]
    faded = {(0, 4): BLUE_PALE, (2, 8): BLUE_PALE, (0, 10): RED_PALE, (2, 2): RED_PALE, (2, 9): CHALK_DIM}
    gone = {(0, 9), (0, 5), (2, 4), (2, 7), (2, 11)}
    shell(m, outer, inner, lambda i, j: CHALK if i == 1 and j in (4, 5, 7, 8) else faded.get((i, j), livery[j]), INSIDE, CHALK_DIM, lambda i, j: (i, j) not in gone, False)
    # The back walls of the rooms, 10 m in from the torn ends. The amber ones are lit.
    lit = (AMBER, SOFT)
    rooms = {-1: [INSIDE, FLOOR, RED_PALE, lit, INSIDE, BLUE_PALE, FLOOR, INSIDE, RED_PALE, FLOOR, lit, INSIDE, INSIDE],
             1: [INSIDE, INSIDE, lit, BLUE_PALE, FLOOR, INSIDE, RED_PALE, FLOOR, INSIDE, lit, FLOOR, INSIDE, INSIDE]}
    for s in (-1, 1):
        a, b = net(back, s * 7, .99), net(wide, s * 7, .98)
        for j in range(13):
            face(m, [a[j], a[j + 1], b[j + 1], b[j]], rooms[s][j], Vector((0, 0, s)))
    # The decks between them, and the bulkheads overhead.
    for (x0, y), x1 in zip(wall[1:5], (59, 61, 60.5, 57)):
        for s in (-1, 1):
            m.box(s * (x0 + x1) / 2, y - .9, 0, x1 - x0, 1.8, 33, CHALK_DIM)
    for (xa, ya), (xb, yb) in ((wall[5], (44.5, 45.6)), (wall[6], (22, 54))):
        for s in (-1, 1):
            bar(m, [(s * xa, ya, 0), (s * xb, yb, 0)], 31, 1.6, (0, 0, 1), CHALK_DIM)
    # The wall of the hangar, with a hoop of light round both of its mouths. Two lamps are dead.
    dead = {(-1, 4), (1, 8), (1, 7)}
    shell(m, [net(back, z) for z in (-16, 16)], [net(wall, z) for z in (-16, 16)], INSIDE, lambda i, j: RIB if j % 2 else FLOOR,
          lambda r, c: INK if (r, c) in dead or not 0 <= c < 13 else (CYAN, GLOW), closed=False)
    # Two frames inside it, lit on the sides that look along the road.
    for z in (-5.5, 5.5):
        bar(m, [(x, y, z) for x, y in both([(42.6, -20), (42.7, 9), (41.9, 30.8), (32.8, 39.6), (14.4, 43.4)])], 1.6, 2, (0, 0, 1), [RIB, (CYAN, GLOW), RIB, (CYAN, GLOW)], RIB)
    # What is left of the deck house on top, with a bent sail behind it.
    m.box(25, 57, 0, 34, 7, 20, CHALK_DIM, top=.9, cap_color=ROOF)
    m.box(26, 64, 0, 24, 4, 24, INK)
    m.box(26, 68, 0, 26, 6, 26, CHALK, top=.84, cap_color=ROOF)
    vane(m, ((20, 73, 0), (37, 73, 0)), ((44, 101, 0), (53, 99, 0)), 5, [RED, CHALK_DIM], (0, .7, 1))
    lamp(m, 48, 99, 0, 3.4)


def engine_ring(m):
    """The bell of the largest engine of the fleet, stood on edge in a salvagers' cradle, with
    its pumps still strapped to its neck. Its throat still glows."""
    n, cy = 20, 10

    def loop(z, r, rag=None):
        return [Vector((math.cos(a) * r, cy + math.sin(a) * r, z + (rag[j] if rag else 0))) for j in range(n) for a in [math.tau * (j + .5) / n]]
    # The lip is torn at the top, and one plate is missing at the side.
    gone = {(3, 3), (3, 4), (3, 5), (2, 4), (3, 11)}
    rag = [m.rng.uniform(-1.8, 1.8) if 2 <= j <= 7 or 10 <= j <= 13 else 0 for j in range(n)]
    outer = [loop(-16, 52), loop(-9, 50.5), loop(-1, 57), loop(8, 66, rag), loop(18, 74)]
    inner = [loop(-16, 50), loop(-9, 46.5), loop(-1, 51), loop(8, 60, rag), loop(18, 70)]
    scorched, cold = {1, 2, 8, 12, 16}, {3, 8, 14}
    # Inside: hot at the throat, then burnt, then bare metal towards the lip.
    within = lambda i, j: (SCORCHED if j in cold else (EMBER, GLOW)) if i < 2 else ((SCORCH, SOFT) if j not in cold else SCORCHED) if i == 2 else FLOOR if j % 2 else INSIDE
    shell(m, outer, inner, lambda i, j: (RIB, RIB, RED_DARK if j in scorched else RED, CHALK_DIM if j in (8, 9, 15) else CHALK)[i],
          within, CHALK_DIM, lambda i, j: (i, j) not in gone)
    # Four pumps round its neck, and the pipe that joins them two by two.
    around_it = lambda degrees, r, z: Vector((math.cos(math.radians(degrees)) * r, cy + math.sin(math.radians(degrees)) * r, z))
    for a in (14, 64, 116, 166):
        turned(m, around_it(a, 57.5, -20), (0, 0, 1), [(3.4, 0), (5.6, 2.4), (5.6, 13), (3.4, 21)], 6, [BLUE_PALE, BLUE, RIB], end=RIB)
    for a, b in ((14, 64), (116, 166)):
        bar(m, [around_it(a + (b - a) * i / 4, 53.5, -11) for i in range(5)], 4, 4, (0, 0, 1), [BLUE_PALE, BLUE, BLUE_PALE, BLUE], RIB)
    # The cradle: on each side two legs and a beam, down to the ground.
    for s in (-1, 1):
        for z in (-11, 11):
            m.tube((s * 67, -70, z * 1.5), (s * 68, -14, z * .8), 2.6, AMBER, 5, 2.0)
        m.box(s * 68, -17, 0, 11, 6, 25, AMBER, cap_color=INK)
        m.box(s * 67.4, -44, 0, 3, 3, 32, INK)
        m.tube((s * 72, -14, -3), (s * 77, 15, -3), 1.6, INK, 4, 1.2)
        lamp(m, s * 77, 14, -3, 3.4, tall=5)


# --- Right behind the wall, at true size: x = 0 is the side to the road ----------------
def bent_rib(m):
    """One frame of a hull, bent over towards the road. Its inside is worn bright, and two
    lamps of the ship's own light still burn on it."""
    points = [(10.4, -70), (11.4, -26), (11.8, 2), (11.0, 22), (8.6, 40), (5.2, 54), (1.6, 64)]
    bar(m, [(x, y, 0) for x, y in points], [6, 5.4, 5, 4.6, 4, 3.2, 1.8], [4, 4, 3.8, 3.4, 2.9, 2.2, 1.2], (0, 0, 1), [RED, RIB, CHALK, RIB], RIB)
    for (xa, ya), (xb, yb) in (((9.4, 6), (9.1, 15)), ((7.3, 34), (5.7, 42))):
        m.tube((xa, ya, 0), (xb, yb, 0), 1.0, CYAN, 3, kind=GLOW)
    # Stumps of the beams that ran on to the next frame, and a scrap of skin.
    for y, x in ((13, 11.6), (33, 9.8)):
        m.tube((x, y, -5.2), (x, y, 5.6), 1.0, RIB, 4)
    prism(m, [(12.4, 14, -5), (12.4, 14, 3), (12.0, 27, 5), (11.4, 32, -1), (11.9, 26, -5.6)], (.9, .3, 0), INSIDE, CHALK_DIM, BLUE)


def salvage_beacon(m):
    """The salvagers' road mark: a banded pole with a lamp, and a scrap of hull for a flag."""
    m.lathe([(3.4, -70), (2.8, 0), (1.5, 3)], 4, [RIB, CHALK_DIM], 6, 0)
    m.lathe([(1.5, 2), (1.5, 8), (1.5, 14), (1.5, 20), (1.5, 26), (1.5, 32)], 4, [AMBER, INK, AMBER, INK, AMBER], 6, 0)
    m.box(4.2, 31, 0, 7.6, 1.6, 4.4, INK)
    m.lathe([(1.4, 32.6), (2.0, 33.8), (2.0, 37.4), (1.4, 38.6)], 5, CYAN, 3, 0, kind=GLOW, cap_kind=GLOW)
    m.box(3, 38.4, 0, 3.8, 1, 3.8, INK)
    m.tube((7.4, 32, 0), (7.4, 50, 0), .5, INK, 3, .3)
    prism(m, [(7.4, 12, -.5), (13.4, 14, -.5), (12.8, 24, -.5), (9.6, 27, -.5), (7.4, 25, -.5)], (0, 0, 1), RED, CHALK_DIM)


run("wrecks", [broken_flagship, nose_down_ship, bell_cluster, keel_ribs, sunk_turret, torn_fin, cutter_rig, stuck_plate, spilled_cargo, escape_pod,
    hull_passage, engine_ring, bent_rib, salvage_beacon])
