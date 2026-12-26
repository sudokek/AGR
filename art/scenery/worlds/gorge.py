"""Canyon and cliff faces: the walls of a deep gorge, as pieces that stand close beside
the road. Cool grey and violet-red layered rock with teal lichen, tall and sheer.
  blender -b --factory-startup -P art/scenery/worlds/gorge.py -- <folder for the .glb> [<folder for pictures>]
The five wall pieces (gorge_wall, gorge_wall_high, gorge_overhang, gorge_falls,
cliff_dwellings) are 200 m long along x and stand in a row: their face is the +z side,
and both ends are flat and alike up to 150 m, so they join without gaps.
gorge_bridge and gorge_chockstone go over the road, gorge_buttress and gorge_lamp stand
right behind its wall.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Rock: three cool greys and three violet-reds, in layers.
GREY_DARK, GREY, GREY_PALE = "434a62", "66708c", "98a3bc"
WINE, PLUM, ROSE = "9a3562", "6a2a5a", "c25c86"
# What grows on it, and the shade inside hollows.
LICHEN, LICHEN_DARK, SHADE = "25c4a8", "168a80", "2a2438"
# Water, which glows softly.
WATER, FOAM, POOL = "f2fdff", "c4eef6", "58d8d8"
# What people built.
PLASTER, PLASTER_DARK, LAMP, PAINT, ROPE = "d2cbe0", "9a90b4", "ffb04a", "d0446c", "d8cfc0"

## A wall piece: how long, how deep, and how far its foot goes into the ground.
LENGTH, DEPTH, FOOT = 200.0, 50.0, -12.0
## The layers, the same in every piece: where one starts, how far the face stands out
## there, and its colour. Violet-red layers lean out, grey ones lean back.
STRATA = [(FOOT, 0, GREY_DARK), (18, 0, WINE), (30, 4, GREY), (58, 0, PLUM), (70, 4, GREY_PALE), (100, 0, WINE), (112, 4, GREY), (142, 0, ROSE),
    (152, 4, GREY_DARK), (180, 0, WINE), (192, 4, GREY), (222, 0, PLUM), (234, 4, GREY_PALE), (262, 0, ROSE), (272, 4, GREY)]
GREYS, REDS = (GREY_DARK, GREY, GREY_PALE), (WINE, PLUM, ROSE)


def skin(m, rings, paint, first=None, last=None, more=None):
    """Rings with the same number of points, joined ring to ring and closed round each
    ring. paint(i, k) gives the colour, or (colour, kind), of the face between ring i and
    i + 1 from point k to k + 1. first and last: the colour of the end caps. more(rows):
    further faces as (points, colour). Points in one place become one, so rings may
    pinch together and the model stays closed."""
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
        if len(corners) < 3:
            return
        try:
            made = m.bm.faces.new(corners)
        except ValueError:
            return
        faces.append((made,) + (look if isinstance(look, tuple) else (look, PLAIN)))

    rows = [[point(p) for p in ring] for ring in rings]
    n = len(rows[0])
    for i in range(len(rows) - 1):
        for k in range(n):
            face((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k]), paint(i, k))
    if first:
        face(rows[0], first)
    if last:
        face(rows[-1], last)
    for points, look in (more(rows) if more else []):
        face(points, look)
    m.finish_faces(faces)


def between(table, at):
    """The value at a spot, from a list of (spot, value) in rising order."""
    if at <= table[0][0]:
        return table[0][1]
    for (a, va), (b, vb) in zip(table, table[1:]):
        if at <= b:
            return va + (vb - va) * (at - a) / (b - a)
    return table[-1][1]


def cliff(m, top, blocks, fold=None, push=None, look=None, extra=(), lichen=None, flat=(), rough=1.5):
    """A piece of cliff wall with its face on +z, made of upright blocks of rock with
    clefts between them.
    top: its height at both ends. blocks: from which x to which x one stands, how far out
    its face is, and how much higher than `top` it ends on its left and on its right. The
    first and the last block are 0, 0, 0, so that pieces join.
    fold(u): how much the layers rise along the piece, u from 0 to 1, 0 at both ends.
    push(b, y): more metres outward for block b at height y, for hollows and overhangs.
    look(side, b, cleft, low, colour): another colour, or (colour, kind), for a face of
    block b, or of the cleft to the right of it, in the layer that starts at `low`.
    extra: more layers as in STRATA. lichen: {block, or ("cleft", block): from which
    height it grows}. flat: blocks whose top is level.
    Gives back a function that tells how far out the face is at x, y."""
    cols = []
    for b, (x0, x1, out, left, right) in enumerate(blocks):
        for x in ([x0, x1] if x1 - x0 < 34 else [x0, (x0 + x1) / 2 + m.rng.uniform(-5, 5), x1]):
            cols.append((x, b, out, top + left + (right - left) * (x - x0) / (x1 - x0)))
    n, layers = len(cols), sorted(STRATA + list(extra))
    behind = [0 if b in (0, len(blocks) - 1) else m.rng.uniform(2, 12) for b in range(len(blocks))]

    def column(j, side):
        x, b, out, high = cols[j]
        edge = j in (0, n - 1)
        if side < 0 and not edge and b not in flat:
            high += m.rng.uniform(-9, 5)

        def spot(at, y, lean):
            wobble = 0 if edge else m.rng.uniform(-rough, rough)
            if side < 0:
                return Vector((x, at, -DEPTH / 2 - behind[b] - wobble))
            return Vector((x, at, DEPTH / 2 + lean + out + (push(b, y) if push else 0) + wobble))
        crown, points = spot(high, high, 0), []
        for y, lean, colour in layers:
            at = y + (fold((x + LENGTH / 2) / LENGTH) if fold and y > FOOT else 0)
            points.append(crown if at > high - 4 else spot(at, y, lean))
        return points + [crown]

    front, back = [column(j, 1) for j in range(n)], [column(j, -1) for j in range(n)]
    rings = [[front[j][i] for j in range(n)] + [back[j][i] for j in reversed(range(n))] for i in range(len(layers) + 1)]

    def paint(i, k):
        low, colour = layers[i][0], layers[i][2]
        if k in (n - 1, 2 * n - 1):
            return colour
        side, j = ("front", k) if k < n else ("back", 2 * n - 2 - k)
        b, cleft = cols[j][1], cols[j][1] != cols[j + 1][1]
        other = look(side, b, cleft, low, colour) if look else None
        if other:
            return other
        grows = (lichen or {}).get(("cleft", b) if cleft else b)
        if side == "front" and grows is not None and low >= grows:
            return LICHEN_DARK if colour in REDS else LICHEN
        return colour

    def lid(rows):
        return [((rows[-1][j], rows[-1][j + 1], rows[-1][2 * n - 2 - j], rows[-1][2 * n - 1 - j]),
            GREY if cols[j][1] != cols[j + 1][1] else (LICHEN, GREY_PALE, LICHEN_DARK)[cols[j][1] % 3]) for j in range(n - 1)]

    skin(m, rings, paint, first=GREY_DARK, more=lid)

    def face_at(x, y):
        j = max(k for k in range(n - 1) if cols[k][0] <= x)
        u = (x - cols[j][0]) / (cols[j + 1][0] - cols[j][0])
        i = max(k for k in range(len(layers)) if front[j][k].y <= y)
        v = min((y - front[j][i].y) / max(front[j][i + 1].y - front[j][i].y, .01), 1)
        low = front[j][i].z + (front[j + 1][i].z - front[j][i].z) * u
        high = front[j][i + 1].z + (front[j + 1][i + 1].z - front[j][i + 1].z) * u
        return low + (high - low) * v
    return face_at


def gorge_wall(m):
    """A plain piece of wall, 180 m tall."""
    cliff(m, 180, [(-100, -74, 0, 0, 0), (-69, -38, 12, 10, 18), (-33, -14, -7, -18, -10), (-9, 34, 9, 4, 14), (39, 68, 16, 24, 12), (73, 100, 0, 0, 0)],
        lambda u: 6 * math.sin(math.pi * u), lichen={2: 112, ("cleft", 1): 58, ("cleft", 3): 100, 4: 152})


def gorge_wall_high(m):
    """A piece of wall 290 m tall, with a ledge two thirds of the way up."""
    def push(b, y):
        return -15 if y > 180.5 else 0

    def look(side, b, cleft, low, colour):
        return LICHEN if side == "front" and low == 180 else None
    cliff(m, 290, [(-100, -76, 0, 0, 0), (-71, -44, 10, -12, -4), (-39, -10, -8, 14, 26), (-5, 30, 17, 4, -10), (35, 54, -10, -30, -22), (59, 78, 6, 12, 18), (83, 100, 0, 0, 0)],
        lambda u: -7 * math.sin(math.pi * u), push, look, [(181, 0, WINE)], {2: 222, ("cleft", 2): 70, 4: 112, ("cleft", 4): 30})


def gorge_overhang(m):
    """A piece of wall whose upper half hangs 55 m out over what is in front of it."""
    shape = [(18, 0), (30, -7), (100, -11), (112, 36), (142, 52), (152, 55), (180, 52), (192, 50), (230, 40)]

    def push(b, y):
        return between(shape, y) if 1 <= b <= 3 else 0

    def look(side, b, cleft, low, colour):
        if side == "front" and low == 100 and 1 <= b <= 3 and not (cleft and b == 3):
            return (LICHEN, SOFT) if b == 2 and not cleft else SHADE if cleft else PLUM
        if side == "front" and 1 <= b <= 3 and 30 <= low < 100 and not (cleft and b == 3):
            return SHADE if colour in GREYS else PLUM
    cliff(m, 212, [(-100, -80, 0, 0, 0), (-75, -30, 8, 6, 14), (-25, 20, 3, 18, 8), (25, 74, 9, -6, 6), (79, 100, 0, 0, 0)],
        lambda u: 5 * math.sin(math.tau * u), push, look, lichen={("cleft", 1): 142, 3: 180, ("cleft", 2): 152})


def gorge_falls(m):
    """A piece of wall with a notch in its rim and a waterfall in two drops."""
    def push(b, y):
        return 14 if b == 3 and y <= 100 else 0

    def look(side, b, cleft, low, colour):
        if side == "front" and b == 3 and not cleft:
            return SHADE if colour in GREYS else PLUM
    cliff(m, 240, [(-100, -78, 0, 0, 0), (-73, -38, 12, 12, 20), (-33, -13, -6, -20, -26), (-8, 8, -24, -44, -44), (13, 33, -7, -24, -18), (38, 73, 13, 22, 10), (78, 100, 0, 0, 0)],
        lambda u: 6 * math.sin(math.tau * u), push, look, lichen={2: 70, ("cleft", 2): 18, ("cleft", 3): 18, 4: 100, ("cleft", 1): 142}, flat=(3,), rough=1.2)
    # The water: along the notch, over the lip, down to a shelf and down again.
    course = [(197.5, -26, 11, 1.5, 0), (197.5, -1, 12, 1.5, 0), (194.5, 6, 12, 1.2, 1.2), (160, 8.5, 12.5, 0, 1.6), (115, 10.5, 14, 0, 1.6),
        (107, 16, 15, 1.2, 1.2), (99, 22.5, 15.5, .6, 1.6), (50, 25, 17, 0, 1.8), (-3, 28, 20, 0, 2.0)]
    rings = []
    for y, z, w, up, out in course:
        across = (-w / 2, -w / 6, w / 6, w / 2)
        rings.append([Vector((x, y + up, z + out)) for x in across] + [Vector((x, y - up, z - out)) for x in across[::-1]])
    skin(m, rings, lambda i, k: (WATER if (i + k) % 2 == 0 else FOAM, SOFT), (FOAM, SOFT), (FOAM, SOFT))
    m.shape([m.ring(0, 33, -5, 33, 10, rz=14, rough=.06), m.ring(0, 33, 1.2, 31, 10, rz=13, rough=.06)], POOL, SOFT)
    m.rock(0, 2, 30, 19, 8, 9, FOAM, None, 1, .2, SOFT)
    m.rock(-27, 1, 41, 8, 6, 7, GREY, LICHEN), m.rock(25, 0, 43, 10, 6, 7, PLUM, LICHEN)


def cliff_dwellings(m):
    """A piece of wall with a great hollow in it, and houses with lit windows inside."""
    def push(b, y):
        return -27 if b == 2 and 58.3 < y < 111.7 else 0

    def look(side, b, cleft, low, colour):
        if side != "front" or not (b == 2 or cleft and b == 1):
            return None
        if low == 58 and not cleft:
            return GREY_PALE
        if 58 < low < 111 or low == 111.4:
            return PLUM if cleft or low == 111.4 else SHADE
    face_at = cliff(m, 190, [(-100, -78, 0, 0, 0), (-73, -52, 12, 14, 6), (-47, 47, 8, 10, 0), (52, 76, 14, 20, 8), (81, 100, 0, 0, 0)],
        None, push, look, [(58.6, 0, PLUM), (111.4, 0, WINE)], {("cleft", 0): 100, 3: 152, ("cleft", 3): 70})

    def window(x, y, z, w=3.0, h=4.2):
        m.box(x, y, z, w, h, .9, LAMP, GLOW)

    floor = 58.4
    # The back row, against the rock, and a round tower.
    for x, z, w, d, h in ((-31, 15, 22, 16, 25), (-8, 14, 18, 16, 37), (13, 15, 20, 16, 29)):
        m.box(x, floor, z, w, h, d, PLASTER, cap_color=PLASTER_DARK)
        m.box(x, floor + h, z, w + 1.6, 1.4, d + 1.6, PLASTER_DARK)
        for storey in range(1, int(h // 11)):
            for i in range(int(w // 7)):
                window(x + (i - (int(w // 7) - 1) / 2) * 6.4, floor + 4.5 + storey * 11, z + d / 2 + .1)
    m.lathe([(8, floor), (7, floor + 42), (8.6, floor + 43), (8.6, floor + 46)], 8, PLASTER, 34, 18, cap_color=PLASTER_DARK)
    for y in (floor + 16, floor + 27, floor + 38):
        window(34, y, 18 + 7.2, 2.6, 3.6)
    # The front row, lower, with doors.
    for x, z, w, d, h in ((-23, 28, 20, 9, 12), (4, 28, 24, 9, 14), (25, 29, 11, 8, 10)):
        m.box(x, floor, z, w, h, d, PLASTER, cap_color=PLASTER_DARK)
        for i in range(int(w // 8)):
            window(x + (i - (int(w // 8) - 1) / 2) * 7, floor + 5.5, z + d / 2 + .1)
        window(x + w / 2 - 2.6, floor + .2, z + d / 2 + .1, 2.6, 4.6)
    # Rooms cut straight into the wall beside and above the hollow.
    for x, y in ((-66, 76), (-58, 90), (-70, 92), (60, 80), (68, 94), (-30, 124), (-10, 126), (12, 124), (30, 127)):
        m.box(x, y, face_at(x, y + 2.5) - 1.2, 3.4, 5, 3.4, LAMP, GLOW)


def fin(m, stations, under, over, thick, levels, thin=.35, tall=150, below=None):
    """A fin of rock along x with a hole worn through it, in layers. stations: where it is
    cut across. under, over, thick: its underside, its top and half its depth, as lists of
    (x, value). levels: the layers, as in STRATA. thin: how much thinner it is at the
    height `tall`. below: the look of the underside, instead of rock in the shade."""
    rings = []
    for x in stations:
        low, high, half = between(under, x), between(over, x), between(thick, x)
        edge = x in (stations[0], stations[-1])
        near, far = [], []
        for y, out, colour in levels:
            if edge and y > high:
                near.append(Vector((x, high, half * .5))), far.append(Vector((x, high, -half * .5)))
                continue
            y = min(max(y, low), high)
            lean = 1 - thin * max(y, 0) / tall
            near.append(Vector((x, y, (half + out * .7) * lean + (0 if edge else m.rng.uniform(-2, 2)))))
            far.append(Vector((x, y, -(half + out * .7) * lean - (0 if edge else m.rng.uniform(-2, 2)))))
        near.append(Vector((x, high, half * .5)))
        far.append(Vector((x, high + (0 if edge else m.rng.uniform(-6, 3)), -half * .5)))
        rings.append(near + far[::-1])
    count = len(levels) + 1

    def paint(i, k):
        if k == count - 1:
            return (LICHEN, LICHEN_DARK, GREY_PALE)[i % 3]
        if k == 2 * count - 1:
            return below or (SHADE if i % 2 else PLUM)
        return levels[k if k < count else 2 * count - 2 - k][2]
    skin(m, rings, paint, GREY_DARK, GREY_DARK)


def gorge_span(m):
    """A natural bridge: a fin of rock with a hole 140 m wide worn through it."""
    fin(m, [-150, -134, -112, -92, -76, -70, -56, -34, -10, 14, 36, 56, 69, 75, 92, 110, 130, 146],
        [(-76, FOOT), (-70, 34), (-56, 66), (-34, 84), (-10, 93), (14, 92), (36, 82), (56, 62), (69, 30), (75, FOOT)],
        [(-150, 44), (-134, 98), (-112, 132), (-92, 146), (-70, 142), (-34, 128), (-10, 122), (14, 121), (36, 124), (69, 130), (92, 128), (110, 112), (130, 80), (146, 38)],
        [(-150, 13), (-134, 20), (-92, 26), (-70, 23), (-34, 17), (0, 15), (36, 17), (69, 22), (92, 25), (130, 19), (146, 12)],
        [s for s in STRATA if s[0] < 152])
    # What fell out of the hole.
    m.rock(-52, 1, 30, 15, 10, 12, GREY, LICHEN), m.rock(-30, 0, 42, 9, 6, 8, WINE, LICHEN), m.rock(48, 0, -34, 13, 9, 11, GREY_PALE, LICHEN)


def stacked_pillars(m):
    """Three pillars of stacked blocks, thick grey ones and thin violet-red plates."""
    for x, z, h, r, n in ((-28, 4, 148, 15, 6), (14, -9, 102, 12, 5), (42, 12, 64, 10, 6)):
        y, i = -10.0, 0
        while y < h - 14:
            k = 1 - .32 * max(y, 0) / h
            block = m.rng.uniform(15, 24)
            m.lathe([(r * k * 1.04, y), (r * k * .93, y + block)], n, GREYS[(i + n) % 3], x + m.rng.uniform(-2, 2), z + m.rng.uniform(-2, 2), turn=m.rng.uniform(0, 6), rough=.07)
            y += block - .6
            plate = m.rng.uniform(4.5, 7)
            m.lathe([(r * k * 1.2, y), (r * k * 1.32, y + plate)], n, REDS[i % 3], x + m.rng.uniform(-2.5, 2.5), z + m.rng.uniform(-2.5, 2.5), turn=m.rng.uniform(0, 6), rough=.07)
            y += plate - .6
            i += 1
        k = 1 - .32 * y / h
        m.lathe([(r * k * .8, y), (r * k * 1.25, y + 7), (r * k * 1.1, y + 13), (r * k * .5, y + 17)], n, [GREY_PALE, GREY, LICHEN], x + 1.5, z, turn=1.0, rough=.07, cap_color=LICHEN)


def wedged_boulder(m):
    """Two fins of rock with a slot between them, and a boulder stuck in it high up."""
    for s, top in ((-1, 104), (1, 88)):
        levels = [l for l in STRATA if l[0] < top - 12]
        wobble = [(m.rng.uniform(-3, 3), m.rng.uniform(-3, 3)) for _ in range(7)]
        rings = []
        for y in [l[0] for l in levels] + [top]:
            inner = between([(FOOT, 19), (58, 14), (80, 12), (110, 17)], y)
            outer = inner + between([(FOOT, 40), (60, 30), (110, 20)], y)
            long = between([(FOOT, 40), (110, 30)], y)
            plan = [(inner, long * .8), (inner + 5, long), (outer - 7, long * .9), (outer, long * .2), (outer - 4, -long * .7), (inner + 8, -long), (inner, -long * .7)]
            rings.append([Vector((s * (px + wx), y, pz + wz + m.rng.uniform(-1.5, 1.5))) for (px, pz), (wx, wz) in zip(plan, wobble)])
        skin(m, rings, lambda i, k: levels[i][2], GREY_DARK, LICHEN)
    m.rock(0, 67, 3, 25, 19, 27, ROSE, LICHEN, 2, .3)
    m.rock(2, 33, -17, 20, 11, 13, GREY_PALE, LICHEN, 1, .3)


def cable_pylons(m):
    """The head of a cable bridge: two painted masts on a stone foot, with their cables."""
    m.box(0, -9, 0, 38, 12, 15, GREY_DARK, top=.84, cap_color=GREY)
    for s in (-1, 1):
        m.tube((s * 12.5, 2, 0), (s * 5.5, 33, 0), 1.8, PAINT, 6, 1.3)
        for back in (-1, 1):
            m.path([(s * 5.8, 31, 0), (s * 8, 17, back * 15), (s * 11, 0, back * 29)], [.6, .6, .6], ROPE, 4)
            m.rock(s * 11, .5, back * 29, 4.5, 3.2, 4.5, GREY, LICHEN)
        m.tube((s * 11.5, 26, 0), (s * 11.5, 21.5, 0), .3, ROPE, 4)
        m.box(s * 11.5, 17.6, 0, 3, 4, 3, LAMP, GLOW)
    m.box(0, 25.4, 0, 28, 2.2, 2.8, PAINT)
    m.box(0, 31.6, 0, 19, 2.6, 3.4, PAINT)


def gorge_talus(m):
    """Slabs that have come off the wall."""
    for x, z, w, h, d, turn, lean, colour, cap in ((-12, 2, 17, 15, 11, .5, (5, 2), GREY, LICHEN), (6, -5, 13, 10, 15, 1.9, (-3, 3), WINE, GREY_PALE),
            (15, 8, 10, 7, 9, 1.1, (2, -2), GREY_PALE, LICHEN), (-3, 12, 9, 5, 12, 2.6, (-2, -1), PLUM, LICHEN_DARK)):
        m.box(x, -4, z, w, h + 4, d, colour, turn=turn, top=.62, cap_color=cap, lean=lean)
    m.rock(22, 1, -6, 6, 4, 5, GREY_DARK, LICHEN)


# --- By the road itself, at true size: x = 0 is its middle, or the wall, and y = 0 its
# surface. Their feet go down to y = -70. What faces the road glows softly. -----------
## The layers down to the foot of what stands at the road.
DEEP = [(-70, 0, GREY_DARK), (-46, 2, WINE), (-38, 0, GREY), (-12, 2, PLUM), (-5, 0, GREY_PALE), (14, 2, WINE), (21, 0, GREY), (39, 2, ROSE), (46, 0, GREY_PALE), (62, 2, PLUM), (69, 0, GREY)]


def gorge_bridge(m):
    """Over the road: a natural rock bridge, with lichen that shines on its underside."""
    fin(m, [-74, -66, -56, -46, -42.5, -39.5, -24, -8, 10, 26, 39.5, 43, 47, 58, 68, 76],
        [(-46, -70), (-42.5, 12), (-39.5, 32), (-24, 41), (-8, 45), (10, 44), (26, 40), (39.5, 32), (43, 10), (47, -70)],
        [(-74, 26), (-66, 58), (-56, 78), (-46, 84), (-24, 74), (-8, 66), (10, 65), (26, 70), (43, 80), (58, 72), (68, 48), (76, 18)],
        [(-74, 9), (-56, 16), (-46, 17), (-8, 11), (10, 11), (47, 17), (58, 16), (76, 9)],
        DEEP, .3, 90, (LICHEN, SOFT))


def gorge_chockstone(m):
    """Over the road: a great boulder stuck between two buttresses."""
    for s, top in ((-1, 92), (1, 80)):
        levels = [l for l in DEEP if l[0] < top - 8]
        wobble = [m.rng.uniform(-2, 2) for _ in range(6)]
        rings = []
        for y in [l[0] for l in levels] + [top]:
            inner = between([(-70, 42), (21, 40.5), (39, 39), (62, 35), (92, 38)], y)
            outer = between([(-70, 78), (14, 70), (92, 54)], y)
            long = between([(-70, 19), (92, 12)], y)
            plan = [(inner, long * .6), (inner + 6, long), (outer - 5, long * .8), (outer, -long * .1), (outer - 7, -long), (inner, -long * .7)]
            rings.append([Vector((s * (px + (m.rng.uniform(0, 1.5) if y < top else 0)), y, pz * (1 + w * .04))) for (px, pz), w in zip(plan, wobble)])

        def paint(i, k):
            return (LICHEN, SOFT) if k == 0 and -12 <= levels[i][0] < 39 else levels[i][2]
        skin(m, rings, paint, GREY_DARK, LICHEN)
    m.rock(-1, 56, 0, 47, 20, 15, ROSE, LICHEN, 2, .16)


def gorge_buttress(m):
    """At the wall: a rib of rock, sheer towards the road, with lichen down its corners."""
    levels = [l for l in DEEP if l[0] < 60]
    rings = []
    for y in [l[0] for l in levels] + [76]:
        k = between([(-70, 1.25), (0, 1), (76, .62)], y)
        deep = 13.6 * between([(-70, 1), (20, 1), (76, .6)], y)
        rings.append([Vector((x, y + (rise if y == 76 else 0), z * k)) for x, z, rise in ((.2, -4.5, 0), (.2, 4.5, 3), (4.5, 7.5, -5), (deep, 5, -14), (deep, -5, -18), (4.5, -7.5, -8))])
    skin(m, rings, lambda i, k: (LICHEN, SOFT) if k in (1, 5) and levels[i][0] >= -12 and levels[i][2] in GREYS else levels[i][2], GREY_DARK, LICHEN)


def gorge_lamp(m):
    """At the wall: a painted mast on a pillar of rock, with two lamps, like cable_pylons."""
    m.shape([m.ring(7, 0, y, r, 5, rough=.06) for y, r in ((-70, 6.2), (-38, 5.2), (-12, 5.6), (-3, 4.6))], [GREY_DARK, WINE, GREY], cap_color=LICHEN)
    m.tube((7, -4, 0), (7, 41, 0), 1.3, PAINT, 5, .9)
    m.box(7, 37, 0, 13.4, 2, 2.2, PAINT)
    m.box(7, 31, 0, 10, 1.4, 1.6, PAINT)
    for x in (2.6, 11.4):
        m.tube((x, 37.4, 0), (x, 28, 0), .3, ROPE, 3)
        m.box(x, 22, 0, 3.6, 6, 3.6, LAMP, GLOW)


run("gorge", [gorge_wall, gorge_wall_high, gorge_overhang, gorge_falls, cliff_dwellings, gorge_span, stacked_pillars, wedged_boulder, cable_pylons, gorge_talus,
    gorge_bridge, gorge_chockstone, gorge_buttress, gorge_lamp])
