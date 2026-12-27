"""Root floor: the ground under the giant trees of canopy.py. Hardly any light gets down here.
Roots as high as houses, moss, tall funnel mushrooms that glow in amber and mint, and the
lanterns of the tree people, who live in the wood.
  blender -b --factory-startup -P art/scenery/worlds/canopy_floor.py -- <folder for the .glb> [<folder for pictures>]
What stands beside the road is modelled from the ground up, with the road at y = 24.
root_vault goes over the road, root_claw and glow_sprout stand right behind its wall: those
three are at true size with the road at y = 0.
In the models with a front (root_shrine, hollow_stump, lantern_row, cracked_nut) the front is
the +z side. The colors and the tools down to `hut` are those of canopy.py, made darker.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
from mathutils.bvhtree import BVHTree

# Bark as in canopy.py, seen in the dark: copper on one flank of every ridge, plum on the other.
COPPER, COPPER_LIT, RUSSET = "94482f", "b8603c", "74352b"
PLUM, PLUM_LIT, PLUM_DARK = "4c2042", "66305a", "33152f"
# Moss, where the last of the light lands.
MOSS, MOSS_LIT, MOSS_DIM = "1f7f5e", "4fbd84", "14564a"
# Fronds: the blade, its lit half, its underside, its stem.
FROND, FROND_LIT, FROND_DARK, STEM = "1c9674", "5fd69a", "0d5a55", "0c4a45"
# Earth, which the feet go into.
EARTH, EARTH_DARK = "3a2a24", "241b1c"
# Cut wood, planks and roofs.
WOOD, WOOD_DARK, PLANK, STRAW, STRAW_DARK = "e0b27a", "9a6238", "8d6238", "c99a52", "9c6f38"
# What the mushrooms glow in, and their skin.
AMBER, AMBER_DEEP, MINT, MINT_DEEP = "ff8a24", "b8501c", "58ea98", "1a8f66"
CAP, CAP_DARK = "8a3d3a", "5a2438"
# Lights: lanterns and pods, as in canopy.py.
LAMP, POD = "ff9e38", "5cf0a0"

BARKS = ((COPPER, COPPER_LIT, RUSSET), (PLUM, PLUM_DARK, PLUM_LIT))
LIGHTS = {}


# --- Tools ------------------------------------------------------------------
def mix(a, b, t):
    return "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (0, 2, 4))


def skin(m, rings, paint, first=None, last=None, loop=False):
    """Rings with the same number of points, joined. paint(i, k, middle, normal) gives the
    color, or (color, kind), of the face between ring i and i + 1 from point k to k + 1.
    first and last: the end caps. loop: the last ring joins the first, without caps."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, made = len(rings[0]), []
    for i in range(len(rows) - (0 if loop else 1)):
        low, high = rows[i], rows[(i + 1) % len(rows)]
        for k in range(n):
            made.append((m.bm.faces.new((low[k], low[(k + 1) % n], high[(k + 1) % n], high[k])), i, k))
    ends = [] if loop else [(m.bm.faces.new(rows[0]), first or PLUM_DARK), (m.bm.faces.new(rows[-1]), last or PLUM_DARK)]
    bmesh.ops.recalc_face_normals(m.bm, faces=[f[0] for f in made + ends])
    looks = [(f, paint(i, k, f.calc_center_median(), f.normal)) for f, i, k in made] + ends
    m.finish_faces([(f,) + (look if isinstance(look, tuple) else (look, PLAIN)) for f, look in looks])


def bend(points, steps):
    """(x, y, z, r) rows as a smooth curve through all of them."""
    if steps < 2:
        return [(Vector(p[:3]), p[3]) for p in points]
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for s in range(steps):
            t = s / steps
            q = .5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3)
            out.append(q)
    out.append(p[-2])
    return [(Vector(q[:3]), max(q[3], .05)) for q in out]


def root(m, points, n=6, steps=2, moss=.5, dark=False, flute=0.0, paint=None, last=None, low=8.0):
    """A root through (x, y, z, r) rows: moss on top (where a face looks up by more than moss),
    copper on its sides, plum below. dark: the other way round, for the one that winds round it.
    low: up to which height it takes the color of the earth it comes out of."""
    rows, rings, side = bend(points, steps), [], None
    for i, (p, r) in enumerate(rows):
        along = (rows[min(i + 1, len(rows) - 1)][0] - rows[max(i - 1, 0)][0]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0)))
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * r * (1 + (flute if k % 2 else -flute * .5)) for k in range(n) for a in [math.tau * (k + .5) / n]])

    def bark(i, k, at, normal):
        if normal.y > moss:
            return MOSS_LIT if normal.y > .8 else MOSS
        color = BARKS[1 if dark else 0][(i // 5 + k) % 3]
        if normal.y < -.35:
            color = PLUM_DARK if k % 2 else PLUM
        return mix(color, EARTH, .8) if at.y < low else color
    skin(m, rings, paint or bark, EARTH_DARK, last)


def drop(m, x, y, z, r, h, color=POD, n=5, kind=GLOW, fat=.62, cap=None):
    """A pod or a lamp that hangs from (x, y, z), pointed at both ends."""
    top, tip = m.bm.verts.new((x, y, z)), m.bm.verts.new((x, y - h, z))
    belt = [m.bm.verts.new((x + math.cos(a) * r, y - h * fat, z + math.sin(a) * r)) for k in range(n) for a in [math.tau * k / n + .4]]
    faces = [(m.bm.faces.new((top, belt[k], belt[(k + 1) % n])), cap or color, PLAIN if cap else kind) for k in range(n)]
    faces += [(m.bm.faces.new((tip, belt[(k + 1) % n], belt[k])), color, kind) for k in range(n)]
    m.finish_faces(faces)
    LIGHTS.setdefault(m.name, []).append((round(x, 1), round(y - h * fat, 1), round(z, 1), color))


def rope(m, a, b, r=.6, color=PLUM_DARK, sag=0.0, parts=1, n=3):
    a, b = Vector(a), Vector(b)
    points = [a.lerp(b, t) - UP * sag * 4 * t * (1 - t) for t in [i / parts for i in range(parts + 1)]]
    root(m, [(p.x, p.y, p.z, r) for p in points], n, 1, paint=lambda *_: color, last=color)
    return points


def lantern(m, x, y, z, r=2.4, long=0.0):
    """A lamp on a rope that hangs from (x, y, z)."""
    if long:
        rope(m, (x, y, z), (x, y - long, z), r * .16)
    drop(m, x, y - long, z, r, r * 2.7, LAMP, 4, GLOW, .5)


def hut(m, x, y, z, r, n=6, turn=0.0):
    """A round hut with its floor at y: every other wall is a lit window."""
    levels = [(r * .45, y - r * .55), (r, y), (r * 1.04, y + r * .95), (r * 1.5, y + r * .8), (r * .16, y + r * 2.0)]
    rings = [[Vector((x + math.cos(a) * far, up, z + math.sin(a) * far)) for k in range(n) for a in [turn + math.tau * k / n]] for far, up in levels]

    def paint(i, k, at, normal):
        if i == 1:
            return (LAMP, GLOW) if k % 2 == 0 else COPPER_LIT
        return (PLUM_LIT, None, WOOD_DARK, STRAW if k % 2 else STRAW_DARK)[i]
    skin(m, rings, paint, PLUM, STRAW)
    LIGHTS.setdefault(m.name, []).append((round(x), round(y + r * .5), round(z), LAMP))


def arch(x, y, z, facing, w, h, out):
    """The outline of a door with a pointed top, out in front of (x, y, z)."""
    c, s = math.cos(facing), math.sin(facing)
    return [Vector((x + c * out - s * u * w, y + v * h, z + s * out + c * u * w)) for u, v in ((-.5, 0), (-.5, .62), (0, 1), (.5, .62), (.5, 0))]


def wall(tree, a, y, w, h, far=150.0):
    """How far from the middle the wall is where a door w wide and h high would stand on it:
    the outermost spot behind the door, so that no ridge comes through it."""
    c, s, best = math.cos(a), math.sin(a), 0.0
    for u in (-.5, 0, .5):
        for v in (0, .5, 1):
            hit = tree.ray_cast(Vector((c * far - s * u * w, y + v * h, s * far + c * u * w)), Vector((-c, 0, -s)))[0]
            if hit:
                best = max(best, hit.x * c + hit.z * s)
    return best


def blade(m, base, tip, broad, fold=1.0, colors=(FROND_LIT, FROND), at=.45):
    """A leaf from base to tip. broad: from its middle to its upper edge. It is folded along its
    middle, by fold m on both sides, so that its halves catch the light one after the other."""
    base, tip, broad = Vector(base), Vector(tip), Vector(broad)
    spot = base.lerp(tip, at)
    out = (tip - base).cross(broad).normalized() * fold
    edge = [m.bm.verts.new(p) for p in (base, spot + broad, tip, spot - broad * .55)]
    faces = []
    for side in (1, -1):
        rib = m.bm.verts.new(spot + broad * .22 + out * side)
        faces += [(m.bm.faces.new((edge[k], edge[(k + 1) % 4], rib)), colors[0 if k < 2 else 1], PLAIN) for k in range(4)]
    m.finish_faces(faces)


def door(m, x, y, z, facing, w, h, deep=6.0, out=3.0, color=LAMP, frame=WOOD):
    """A lit door in a wooden frame. (x, y, z) is the middle of its sill, on the wall."""
    rim = w * .17
    rings = [arch(x, y - rim, z, facing, w + rim * 2, h + rim * 2.6, -deep), arch(x, y - rim, z, facing, w + rim * 2, h + rim * 2.6, out), arch(x, y, z, facing, w, h, out), arch(x, y, z, facing, w * .94, h * .97, out * .3)]
    m.shape(rings, [WOOD_DARK, frame, AMBER_DEEP], [PLAIN, PLAIN, SOFT], True, color, GLOW)
    LIGHTS.setdefault(m.name, []).append((round(x + math.cos(facing) * out), round(y + h * .45), round(z + math.sin(facing) * out), color))


def window(m, x, y, z, facing, w, h, deep=6.0, out=2.5, color=LAMP):
    m.shape([arch(x, y, z, facing, w * 1.25, h * 1.15, -deep), arch(x, y, z, facing, w, h, out)], WOOD_DARK, PLAIN, True, color, GLOW)


def bole(m, rows, n, x=0.0, z=0.0, turn=0.0, moss=None, last=None):
    """Something that stands and has n ridges, which spread into roots at its foot.
    rows: (height, radius, how far the ridges stand out). moss: (facing, up to which height)."""
    lobes = [m.rng.uniform(.75, 1.25) for _ in range(n)]
    rings = [[Vector((x + math.cos(a) * far, y, z + math.sin(a) * far)) for k in range(n * 2) for a in [turn + math.tau * k / (n * 2)] for far in [r * (1 + out * lobes[k // 2]) if k % 2 == 0 else r * (1 - out * .42)]] for y, r, out in rows]

    def paint(i, k, at, normal):
        color = BARKS[k % 2][(k // 2 + i // 2) % 3]
        if normal.y > .62 or moss and at.y < moss[1] and math.cos(math.atan2(at.z - z, at.x - x) - moss[0]) > .5:
            color = MOSS if k % 2 else MOSS_LIT
        return mix(color, EARTH, .7) if at.y < 7 else color
    skin(m, rings, paint, EARTH_DARK, last or MOSS)


# --- The landmark -----------------------------------------------------------
def root_shrine(m):
    """A knot of roots as large as a hill. People live in it: doors on the ground, two rows of
    windows, huts on top of the knot, and above them three root ends that hold a seed of light."""
    front = math.pi / 2
    bole(m, [(-12, 98, .2), (5, 77, .17), (20, 66, .14), (42, 60, .11), (84, 54, .1), (112, 40, .1), (128, 22, .1)], 10, turn=front + math.pi / 10)
    core = BVHTree.FromBMesh(m.bm)
    # The knot: one root that goes three times up and down while it runs round twice.
    rings, steps, n = [], 39, 8

    def spot(t):
        far = 68 + 27 * math.cos(3 * t)
        return Vector((math.cos(2 * t) * far, 90 + 27 * math.sin(3 * t), math.sin(2 * t) * far))
    for i in range(steps):
        t = math.tau * i / steps
        along = (spot(t + .02) - spot(t - .02)).normalized()
        side = along.cross(UP).normalized()
        other = side.cross(along)
        thick = 17 + 2.5 * math.sin(t * 5)
        rings.append([spot(t) + (side * math.cos(a) + other * math.sin(a)) * thick * (1.08 if k % 2 else .94) for k in range(n) for a in [math.tau * (k + .5) / n]])

    def twine(i, k, at, normal):
        if normal.y > .42:
            return MOSS_LIT if normal.y > .85 else MOSS
        if normal.y < -.45:
            return PLUM_DARK if k % 2 else PLUM
        return (COPPER, COPPER_LIT, RUSSET)[(i // 6 + k) % 3]
    skin(m, rings, twine, loop=True)
    knot = BVHTree.FromBMesh(m.bm)
    # Five great roots with deep ridges come out from under it, all winding the same way round,
    # and part in two on the ground. A wide gap is left for the great door.
    gap = (math.tau - .5) / 5
    for i in range(5):
        a, far = front - .07 + i * gap, (.96, .82, 1, .86, .93)[i]
        line = [(56, 92, 0, 13), (80, 66, .2, 15.5), (97, 36, .48, 15), (116, 13, .78, 12.5), (143, 4, 1.02, 9.5), (176, -13, 1.2, 5)]
        root(m, [(math.cos(a + t) * out * k, y, math.sin(a + t) * out * k, r) for out, y, t, r in line for k in [1 + (far - 1) * min(max(out - 80, 0) / 60, 1)]], 8, 2, .74, i % 2 == 1, .17, low=15)
        root(m, [(math.cos(a + t) * out, y, math.sin(a + t) * out, r) for out, y, t, r in ((99, 28, .5, 10), (124, 10, .55, 8.5), (148, 0, .48, 6), (174, -12, .38, 2.5))], 6, 1, .74, i % 2 == 1, .17, low=15)
    # The great door and its steps, and a smaller door in each of the other gaps.
    far = wall(core, front, 6, 30, 36)
    door(m, 0, 6, far, front, 27, 35, 14, 7)
    for i in range(3):
        m.box(0, -12, far + 13 + i * 9, 46 + i * 9, 17 - i * 4.5, 14, (PLANK, WOOD_DARK, STRAW_DARK)[i], cap_color=(WOOD, STRAW, PLANK)[i])
    for x in (-31, 31):
        rope(m, (x, -8, far + 20), (x, 27, far + 20), 1.7, WOOD_DARK, n=4)
        drop(m, x, 41, far + 20, 5, 15, LAMP, 5)
    for i in range(4):
        a = front - .07 + i * gap + 1.2 + (gap - .72) / 2
        far = wall(core, a, 4, 15, 22)
        door(m, math.cos(a) * far, 4, math.sin(a) * far, a, 14, 23, 12, 4)
    # A walk of planks round it, and the windows above it.
    ring = [[Vector((math.cos(a) * far, y, math.sin(a) * far)) for k in range(16) for a in [math.tau * k / 16]] for far, y in ((58, 45), (76, 50), (76, 53))]
    skin(m, ring, lambda i, k, at, normal: (PLUM_LIT if k % 2 else PLUM, STRAW)[i], PLUM_DARK, PLANK)
    for i in range(10):
        a = front + math.tau * i / 10
        far = wall(core, a, 56, 9, 14)
        window(m, math.cos(a) * far, 56, math.sin(a) * far, a, 9, 15, 8, 3)
    # Windows along the outer side of the knot, in the three places where it swings out.
    for i in range(3):
        for j in range(5):
            t = i * math.tau / 3 + (j - 2) * .17
            a, y = 2 * t, spot(t).y - 8
            far = wall(knot, a, y, 9, 15, 200)
            window(m, math.cos(a) * far, y, math.sin(a) * far, a, 9, 15.5, 7, 2.5)
    # Huts on the three crests of the knot.
    for i in range(3):
        a = math.pi / 3 + i * math.tau * 2 / 3
        hut(m, math.cos(a) * 68, 134, math.sin(a) * 68, 14.5, 7, a)
    # Three root ends, wound round each other, and the seed they hold.
    for i in range(3):
        a = .5 + i * math.tau / 3
        line = [(26, 104, 0, 13), (22, 128, .9, 10.5), (17, 146, 1.7, 8), (24, 161, 2.2, 5.6), (15, 175, 2.5, 1.2)]
        root(m, [(math.cos(a + turn) * far, y, math.sin(a + turn) * far, r) for far, y, turn, r in line], 6, 2, .5, i == 1)
    drop(m, 0, 180, 0, 14, 42, POD, 7, GLOW, .52)


# --- What stands near the road ----------------------------------------------
def root_wall(m):
    """A buttress root, torn from its tree: at one end as high as a house of twelve floors, with
    a gate in the bare wood. From there it runs along the ground like a wall, lifts itself once
    more in a hump that one can walk under, and dives into the earth."""
    # x, how high its back is, half its width, z, how high its underside is (None: in the ground).
    rows = [(-88, -7, 4, -20, None), (-75, 10, 6.5, -15, None), (-62, 25, 8.5, -8, None), (-49, 37, 9.5, 0, -3), (-35, 44, 10, 6, 17), (-20, 44, 10, 9, 23), (-5, 38, 10, 8, 15), (8, 31, 10.5, 4, -4), (22, 31, 11.5, -2, None), (37, 41, 13, -6, None), (51, 54, 14.5, -6, None), (64, 64, 16, -3, None)]
    rings = []
    for i, (x, h, w, z, lift) in enumerate(rows):
        half = [(1.4 if lift is None else 1 if lift < 0 else .55, 0), (.72 if lift is None else .95, .24), (1, .46), (.55, .8), (.24, 1)]
        low = -12 if lift is None else lift
        def side(s, k, u, v):
            up = low if k == 0 else v * h if lift is None else low + v * (h - low)
            return Vector((x, up, z + s * u * w * (1 if s > 0 or k % 2 == 0 else .93)))
        rings.append([side(1, k, u, v) for k, (u, v) in enumerate(half)] + [side(-1, k, u, v) for k, (u, v) in reversed(list(enumerate(half)))])
    # The torn end: long splinters round the rim, and the wood inside set back from it.
    x, h, w, z, _ = rows[-1]
    middle = Vector((x, 24, z))
    for jag, k in ((1, .9), (0, .76)):
        rings.append([Vector((x + ((2, 5, 1, 9, 17, 12, 6, 1, 6, 2)[j] if jag else -1), middle.y + (p.y - middle.y) * (k if j not in (4, 5) or not jag else 1.02), middle.z + (p.z - middle.z) * k)) for j, p in enumerate(rings[len(rows) - 1])])

    def paint(i, k, at, normal):
        if i > len(rows) - 2:
            return (WOOD, WOOD_DARK)[i - len(rows) + 1]
        k = min(k, 8 - k) if k < 9 else 9
        if k == 4 or k == 3 and i % 4 != 1:
            return MOSS_LIT if k == 4 else MOSS
        up = rows[i][4] is not None and rows[i + 1][4] is not None
        color = (PLUM_DARK if up else EARTH, PLUM, (COPPER, COPPER_LIT)[i // 3 % 2], RUSSET)[k] if k < 4 else PLUM_DARK if up else EARTH_DARK
        return mix(color, EARTH, .7) if at.y < 4 else color
    skin(m, rings, paint, EARTH_DARK, STRAW_DARK)
    door(m, x - 1, 2, z, 0, 14, 25, 3, 4)
    window(m, x - 1, 36, z, 0, 7, 12, 3, 3)
    # Smaller roots that part from it and run on over the ground.
    root(m, [(46, 22, 4, 10), (30, 15, 17, 9.5), (8, 9, 27, 8), (-16, 4, 31, 6), (-40, -9, 27, 3)], 6, 2, .42)
    root(m, [(40, 16, -14, 8.5), (24, 10, -27, 8), (4, 5, -34, 6.5), (-18, -8, -34, 3)], 6, 2, .42, True)
    # Fungus on its flanks, as steps that go up to the torn end, and a lamp under the hump.
    for s, color in ((1, AMBER), (-1, MINT)):
        for i, x, r in ((8, 23, 6.5), (9, 36, 7.5), (10, 49, 8.5)):
            _, h, w, z, _ = rows[i]
            shelf(m, x, h * .68, z + s * w * .68, s * math.pi / 2, r, color)
    lantern(m, -20, 24, 9, 3.8, 4)


def shelf(m, x, y, z, facing, r, color):
    """A bracket of fungus on a wall at (x, y, z), lit from below."""
    rings = []
    for far, up in ((.25, -.72), (1, 0), (.62, .2)):
        ring = [Vector((x + math.cos(a) * r * far, y + up * r, z + math.sin(a) * r * far)) for k in range(5) for a in [facing + (k / 4 - .5) * 2.9]]
        rings.append(ring + [Vector((x - math.cos(facing) * r * .7, y + up * r, z - math.sin(facing) * r * .7))])
    skin(m, rings, lambda i, k, at, normal: ((color, GLOW if k in (1, 2) else SOFT), CAP if k % 2 else mix(CAP, WOOD, .3))[i], (color, SOFT), CAP)


def hollow_stump(m):
    """What is left of a tree that broke off long ago: a ring of wood, its rim torn, high at the
    back and low in front, so that one sees into it. Somebody has cut a gate into it, and the
    light of the lamps inside falls out."""
    n, front = 13, math.pi / 2
    tops = [44, 51, 43, 56, 47, 65, 52, 73, 53, 60, 45, 52, 44]

    def gap(y):
        """Half the width of the gate at a height, as an angle: it has a pointed top."""
        return .54 if y < 21 else 0 if y > 40 else .54 * (41 - y) / 20

    def spot(k, y, r):
        a = front + gap(y) + (math.tau - 2 * gap(y)) * k / (n - 1)
        return Vector((math.cos(a) * r, y, math.sin(a) * r))
    rings = []
    for k in range(n):
        ridge = 1 if k % 2 else -.6
        outer = [spot(k, y, r * (1 + ridge * out)) for y, r, out in ((-12, 45, .24), (4, 34, .2), (21, 28, .12), (33, 26, .1), (41, 26, .09), (tops[k], 27.5, .06))]
        inner = [spot(k, y, r) for y, r in ((tops[k] - 6 + ridge * 2, 20), (40.5, 19), (21, 19), (-12, 18))]
        rings.append(outer + inner)

    def paint(i, k, at, normal):
        if k == 5:
            return WOOD
        if k > 5:
            return ((WOOD_DARK if i % 2 else STRAW_DARK) if k == 6 else (AMBER_DEEP, SOFT)) if k < 9 else EARTH_DARK
        if k == 4 and i in (1, 2, 5, 6, 9, 10) or k == 3 and i in (2, 9):
            return MOSS_LIT if i % 2 else MOSS
        color = BARKS[i % 2][(i // 2 + k) % 3]
        return mix(color, EARTH, .7) if at.y < 1 else color
    skin(m, rings, paint, WOOD, WOOD)
    # The floor inside, the steps up to it, and the lamps.
    m.lathe([(17, -4), (18.2, 5)], 9, WOOD_DARK, cap_color=PLANK)
    lantern(m, 0, 42, 23, 3.6, 11)
    m.box(0, -10, 30, 25, 13, 16, WOOD_DARK, cap_color=PLANK)
    for x in (-19, 19):
        rope(m, (x, -8, 36), (x, 18, 36), 1.1, WOOD_DARK)
        drop(m, x, 26, 36, 3, 9, LAMP, 4)
    # Its roots, one from every ridge but the one at the back, with moss on them.
    for k, long in ((1, 26), (3, 34), (5, 25), (7, 30), (9, 36), (11, 27)):
        a = front + .54 + (math.tau - 1.08) * k / (n - 1)
        c, s, c2, s2 = math.cos(a), math.sin(a), math.cos(a + .16), math.sin(a + .16)
        root(m, [(c * 24, 24, s * 24, 6.5), (c * 35, 12, s * 35, 7), (c2 * (26 + long * .6), 3, s2 * (26 + long * .6), 5.4), (c2 * (28 + long), -11, s2 * (28 + long), 2.6)], 5, 1, .42)
    # Windows of whoever lives in the wood, and fungus on the other side.
    for k in (6, 8):
        a = front + .54 + (math.tau - 1.08) * k / (n - 1)
        window(m, math.cos(a) * 25, 23, math.sin(a) * 25, a, 7, 13, 4, 4.5)
    for k, y, r in ((2, 33, 7.5), (4, 26, 7), (10, 33, 7.5)):
        a = front + .54 + (math.tau - 1.08) * k / (n - 1)
        shelf(m, math.cos(a) * 25, y, math.sin(a) * 25, a, r, MINT)


def trumpet_caps(m):
    """Three mushrooms that open like funnels. The folds under them run down the stem and glow,
    in amber on two and in mint on the third."""
    for x, z, h, r, dx, dz, color, deep in ((-3, 0, 49, 19, -5, 2, AMBER, AMBER_DEEP), (17, 6, 36, 13.5, 7, 3, MINT, MINT_DEEP), (-15, 13, 24, 9.5, -4, 4, AMBER, AMBER_DEEP)):
        n, turn = 12, m.rng.uniform(0, 1)
        rings = []
        for t, far in ((-.22, .3), (.12, .2), (.45, .17), (.7, .3), (.87, .62), (1, 1), (1.02, .93), (.9, .5), (.78, .12)):
            lean = max(t, 0) ** 1.6
            rings.append([Vector((x + dx * lean + math.cos(a) * r * far * w, h * t + (h * .035 if k % 2 and .95 < t else 0), z + dz * lean + math.sin(a) * r * far * w)) for k in range(n) for a in [turn + math.tau * k / n] for w in [(1.05 if k % 2 else .95) if t > .8 else 1]])

        def paint(i, k, at, normal):
            if i < 2:
                return (CAP, CAP_DARK)[k % 2] if at.y > 3 else EARTH
            if i < 5:
                return (color, GLOW if i == 4 else SOFT) if k % 2 else (mix(CAP_DARK, deep, .3 + .18 * (i - 2)), PLAIN if i == 2 else SOFT)
            return ((color, GLOW), CAP if k % 2 else CAP_DARK, CAP_DARK)[i - 5]
        skin(m, rings, paint, EARTH_DARK, (deep, SOFT))
        LIGHTS.setdefault(m.name, []).append((round(x + dx), round(h * .88), round(z + dz), color))
    m.rock(4, 0, 6, 25, 6, 20, MOSS_DIM, MOSS, 1, .2)


def floor_ferns(m):
    """Two ferns as high as houses, each a crown of broad fronds with toothed edges that rise
    and bend over, and one that has not uncurled yet."""
    def fern(x, z, fronds, long, high, wide, parts, turn):
        for i in range(fronds):
            a, more = turn + math.tau * i / fronds, 1 if i % 2 else .88
            c, s = math.cos(a), math.sin(a)

            def at(t, across=0.0, up=0.0):
                out = long * more * (.05 + .95 * t ** 1.4)
                return Vector((x + c * out - s * across, high * (1.88 - more) * math.sin(t * 2.35) + up, z + s * out + c * across))
            for j in range(parts):
                t, t2 = j / parts, (j + 1) / parts
                size = wide * (math.sin(math.pi * (.05 + .85 * t2 ** 1.35)) if j < parts - 1 else 0)
                back = wide * math.sin(math.pi * (.05 + .85 * t ** 1.35)) * (.5 if j else 1)
                for side in (1, -1):
                    points = [at(t), at(t2)] + ([at(min(t2 + .06, 1), side * size, -size * .28)] if size else []) + [at(t, side * back, -back * .28)]
                    # Twice, once for each side it can be seen from.
                    for up in (True, False):
                        face = m.bm.faces.new([m.bm.verts.new(p) for p in points])
                        face.normal_update()
                        if (face.normal.dot(Vector((-c, .8, -s))) > 0) != up:
                            face.normal_flip()
                        color = (FROND_LIT if side > 0 else FROND) if up else (FROND if side > 0 else mix(FROND, FROND_DARK, .4))
                        for loop in face.loops:
                            loop[m.paint] = rgb(color)
                            loop[m.uv].uv = (PLAIN, 0)
        m.lathe([(wide * .5, -8), (wide * .24, high * .14)], 5, STEM, x, z)
    fern(-11, -4, 6, 41, 37, 10, 5, .75)
    fern(28, 7, 5, 24, 21, 7, 3, .3)
    curl = [(5, -7, 25, 2.8), (3, 13, 26, 2.5), (5, 26, 26, 2.2), (11, 32, 25.5, 1.9), (17, 29, 25, 1.6), (16.5, 22.5, 25, 1.2), (11, 23.5, 25, .6)]
    root(m, curl, 4, 1, paint=lambda i, k, at, normal: FROND_LIT if k % 2 else FROND, last=FROND_LIT)


def lantern_row(m):
    """The lamps that the tree people keep lit along their paths: five crooked posts with a rope
    from one to the next. It runs along x, so its side (+z) should face the road."""
    tops = []
    for i in range(5):
        x, z, h = -52 + i * 26, (0, 3, -2, 2, -1)[i], (35, 39, 34, 41, 36)[i]
        s = 1 if i % 2 else -1
        root(m, [(x, -10, z, 2.6), (x + s * 1.6, h * .42, z - 1, 1.9), (x - s * .8, h * .82, z, 1.6), (x + s * 1.5, h, z + 5, 1.2), (x + s * 1.8, h - 2, z + 10, .8)], 5, 1, .55, i % 2 == 1)
        lantern(m, x + s * 1.8, h - 2, z + 10, 3.3, 2.5)
        m.rock(x, 0, z, 6.5, 4.5, 6, EARTH, MOSS, 0, .2)
        tops.append((x - s * .4, h * .88, z))
    for a, b in zip(tops, tops[1:]):
        for p in rope(m, a, b, .45, STRAW_DARK, 6, 4)[1:-1]:
            drop(m, p.x, p.y, p.z, 1.3, 4, LAMP, 4)


def cracked_nut(m):
    """The shell of a seed that fell from the crown, as large as a house, split open and half
    sunk in. Its kernel still glows, and has begun to sprout."""
    rows = [(-27, 1), (-23, 8.5), (-14, 16.5), (-2, 19.5), (9, 18), (18, 12), (25, 5.5), (32, .8)]
    lift, n, rings, c, s = 13, 9, [], math.cos(.42), math.sin(.42)

    def at(x, y, z):
        """From the nut's own axis to where it lies, one end up in the air."""
        return Vector((x * c - y * s, lift + x * s + y * c, z))
    for i, (x, r) in enumerate(rows):
        gap, ring = (.05, .5, .85, 1, .9, .65, .35, .05)[i] + (.2 if i % 2 else -.1), []
        for far in (1, .82):
            half = []
            for k in range(n):
                a = 1.0 + gap + (math.tau - 2 * gap) * k / (n - 1)
                out = r * far * ((1.05 if k % 2 else .95) if far == 1 else 1)
                half.append(at(x, math.sin(a) * out, math.cos(a) * out))
            ring += half if far == 1 else half[::-1]
        rings.append(ring)

    def shell(i, k, middle, normal):
        if k in (n - 1, 2 * n - 1):
            return WOOD
        if k >= n:
            return (AMBER_DEEP, SOFT)
        if normal.y > .72:
            return MOSS_LIT if normal.y > .85 else MOSS
        return (COPPER, PLUM, COPPER_LIT, PLUM_LIT, RUSSET, PLUM)[(k + i // 4) % 6]
    skin(m, rings, shell, PLUM, PLUM)
    # The kernel, and what grows out of it.
    kernel = [[at(x, 2.5 + math.sin(a) * r, 3 + math.cos(a) * r) for k in range(8) for a in [math.tau * k / 8]] for x, r in ((-17, 2), (-9, 11), (3, 13.5), (13, 9), (20, 1.5))]
    skin(m, kernel, lambda i, k, middle, normal: ((mix(MINT, MINT_DEEP, .55), MINT, MINT, mix(MINT, MINT_DEEP, .3))[i], SOFT), (MINT_DEEP, SOFT), (MINT_DEEP, SOFT))
    root(m, [(-3, 20, 7, 2.4), (-8, 34, 12, 1.9), (-2, 43, 14, 1.4), (2, 47, 14, .7)], 4, 1, paint=lambda i, k, middle, normal: FROND_LIT if k % 2 else FROND, last=FROND_LIT)
    for side, x, y in ((1, 0, 44), (-1, -7, 36)):
        blade(m, (x, y, 13), (x + side * 27, y - 1, 17), (0, 8.5, -5), 1.6)
    # The piece that broke off, lying on its back like a bowl.
    m.shape([m.ring(-22, 27, y, r, 7, .3, rz=r * .8) for y, r in ((-5, 4), (-1, 10), (5, 12.5), (4.6, 10.6), (.6, 6))], [PLUM, COPPER, WOOD, AMBER_DEEP], [PLAIN, PLAIN, PLAIN, SOFT], True, AMBER_DEEP, SOFT)


# --- Over the road, at true size --------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the feet go down to y = -70.
def root_vault(m):
    """Two great roots that come up on either side of the road and wind round each other above
    it, one copper and one plum, with moss on their backs, lanterns under them, and the hut of
    whoever keeps the lamps on top."""
    line = [(-65, -70), (-64, -38), (-62, -6), (-58, 24), (-46, 48), (-25, 61), (0, 65), (25, 61), (46, 48), (58, 24), (62, -6), (64, -38), (65, -70)]
    smooth = bend([(x, y, 0, 1) for x, y in line], 2)
    for turn, dark in ((0, False), (math.pi, True)):
        rows = []
        for i, (p, _) in enumerate(smooth):
            along = (smooth[min(i + 1, len(smooth) - 1)][0] - smooth[max(i - 1, 0)][0]).normalized()
            across = Vector((-along.y, along.x, 0))
            t = i / (len(smooth) - 1)
            a = turn + (t - .5) * math.tau * 3.25 + math.pi / 2
            up = 4 * t * (1 - t)
            q = p + (across * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)) * (9 - up * 1.2)
            rows.append((q.x, -70 if i in (0, len(smooth) - 1) else q.y, q.z, 9.4 - up * 1.6 - (.6 if dark else 0)))
        root(m, rows, 6, 1, .36, dark, .05, low=-24)
    for v in m.bm.verts:
        if v.co.y < -61:
            v.co.y = -70
    hut(m, 0, 77, 0, 8.5, 7, .3)
    wood = BVHTree.FromBMesh(m.bm)
    for x, low in ((-30, 45), (-15, 46.5), (0, 45), (15, 46.5), (30, 45)):
        top = wood.ray_cast(Vector((x, 31, 0)), UP)[0].y + 1.5
        lantern(m, x, top, 0, 2.8, top - low)
    # Lit fungus up both sides of the opening.
    for s in (-1, 1):
        for y in (1, 19):
            # Where the wood comes closest to the road at this height.
            at = min((wood.ray_cast(Vector((0, y, z)), Vector((s, 0, 0)))[0] for z in range(-9, 10, 3)), key=lambda p: abs(p.x))
            shelf(m, at.x, y, at.z, 0 if s < 0 else math.pi, min(6.5, abs(at.x) - 39), MINT)


# --- Right behind the wall, at true size: x = 0 is the side to the road -----
def root_claw(m):
    """A claw of root that reaches over the wall: two fingers, their tips bent down towards the
    road, and a lantern that hangs between them."""
    root(m, [(10.3, -70, 0, 3.6), (10.3, -8, 0, 3.6), (10.5, 14, 0, 3.4), (10.2, 31, 0, 3.1), (7.6, 44, 0, 2.6), (3.8, 48, 0, 1.9), (1.4, 44, 0, 1.1), (.7, 37, 0, .15)], 5, 1, .1, low=-20)
    root(m, [(10.6, 2, 0, 3), (8.4, 17, 0, 2.6), (4.6, 23.5, 0, 2), (1.8, 20.5, 0, 1.1), (.8, 14, 0, .15)], 4, 1, .1, True)
    lantern(m, 4.6, 46.5, 0, 3, 7)
    shelf(m, 7.6, 1, 0, math.pi, 4.6, MINT)


def glow_sprout(m):
    """A young shoot with two pairs of broad leaves, held up to the road like hands, and a bud
    that glows."""
    root(m, [(8, -70, 0, 2.2), (8, -6, 0, 1.9), (6.2, 14, 0, 1.6), (7, 30, 0, 1.3)], 4, 1, paint=lambda i, k, at, normal: STEM if i == 0 else FROND_LIT if k % 2 else FROND, last=FROND)
    for y, s, x in ((4, 1, 7.4), (0, -1, 7.4), (18, 1, 6.4), (15, -1, 6.4)):
        blade(m, (x, y, 0), (x + s * 6.2, y + 14.5, 0), Vector((-s * .9, .42, 0)) * 4.4 if s < 0 else Vector((-.9, .42, 0)) * 4.4, 1.1, at=.55)
    # Three leaves round the foot of the bud, and the bud.
    m.lathe([(1.3, 28), (4.4, 32.5), (3.9, 41), (.3, 52)], 5, [MINT_DEEP, MINT, MINT], 7, 0, kind=[SOFT, GLOW, GLOW], cap_color=MINT, cap_kind=GLOW)
    for s in (1, -1):
        blade(m, (7, 27.5, 0), (7 + s * 6.4, 40, 0), (-s * 2.2, 1.6, 0), 1.4, (FROND_LIT, FROND), .5)
    LIGHTS.setdefault(m.name, []).append((7, 38, 0, MINT))


run("canopy_floor", [root_shrine, root_wall, hollow_stump, trumpet_caps, floor_ferns, lantern_row, cracked_nut, root_vault, root_claw, glow_sprout])
for name, spots in LIGHTS.items():
    print("LIGHTS", name, spots)
