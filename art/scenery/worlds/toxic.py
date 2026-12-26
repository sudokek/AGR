"""The acid rain world: a poisoned industrial waste under green rain. Ten models to scatter
and four for over the road and at its wall, as assets/scenery/toxic.glb. No window:
  blender -b --factory-startup -P art/scenery/worlds/toxic.py -- <folder for the .glb> [<folder for pictures>]
Unlike the refinery kit, everything here is ruined: rust, dirty yellow and grey concrete,
and only one colour glows, the green of the sludge and of the burning gas."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Rust, dirty yellow, grey concrete, soot, the green that glows, and petrified wood.
RUST, RUST2, RUST3 = "8a4322", "b5622c", "5a2a1a"
YELLOW, YELLOW2 = "c4a22c", "8e7524"
CONC, CONC2, CONC3 = "8b8d85", "696b65", "494b47"
SOOT = "211f1c"
ACID, ACID2, SLIME = "6cff2e", "c8ff50", "4d7a20"
BONE, BONE2 = "a39e8c", "726e60"


def pipe(m, points, radii, colors, n=8, kind=PLAIN, cap_color=None, cap_kind=PLAIN, mouth=0.0):
    """One bent pipe through the points, mitred at each so that it keeps its width.
    mouth: the far end is open this deep, which takes two more colours."""
    at = [Vector(p) for p in points]
    radii = list(radii) if isinstance(radii, (list, tuple)) else [radii] * len(at)
    rings, side = [], None
    for i, p in enumerate(at):
        a = (p - at[i - 1]).normalized() if i else (at[1] - p).normalized()
        b = (at[i + 1] - p).normalized() if i < len(at) - 1 else a
        along = (a + b).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((0, 0, 1))).normalized()
        else:
            side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        bend, more = b - a, 1 / max(along.dot(a), .4) - 1
        if bend.length > 1e-6:
            bend.normalize()
        ring = []
        for j in range(n):
            t = math.tau * (j + .5) / n
            off = (side * math.cos(t) + other * math.sin(t)) * radii[i]
            ring.append(p + off + bend * off.dot(bend) * more)
        rings.append(ring)
    if mouth:
        rings.append([at[-1].lerp(v, .84) for v in rings[-1]])
        rings.append([v - along * mouth for v in rings[-1]])
    m.shape(rings, colors, kind, True, cap_color, cap_kind)


def rod(m, p, q, profile, colors, n=8, kind=PLAIN, cap_color=None, cap_kind=PLAIN):
    """Straight from p to q, as wide as the profile says: (how far along, from 0 to 1, and the radius there)."""
    p, q = Vector(p), Vector(q)
    pipe(m, [p.lerp(q, t) for t, r in profile], [r for t, r in profile], colors, n, kind, cap_color, cap_kind)


def slab(m, x, y, z, w, d, tops, color, turn=0.0, top=1.0, cap_color=None):
    """Broken concrete: a box whose four corners stand to different heights."""
    c, s = math.cos(turn), math.sin(turn)
    def corner(a, b, h):
        k = 1 - (1 - top) * h / max(tops)
        px, pz = a * w / 2 * k, b * d / 2 * k
        return Vector((x + px * c - pz * s, y + h, z + px * s + pz * c))
    at = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    m.shape([[corner(a, b, 0) for a, b in at], [corner(a, b, h) for (a, b), h in zip(at, tops)]], color, PLAIN, True, cap_color)


def pool(m, x, z, rx, rz, n=11, rim=4.5, rough=.15):
    """Glowing sludge in a crusted basin. It lies flat, with a skirt that goes into the ground."""
    wobble = [m.rng.uniform(1 - rough, 1 + rough) for _ in range(n)]
    def ring(y, k):
        return [Vector((x + math.cos(a) * rx * k * w, y, z + math.sin(a) * rz * k * w)) for j, w in enumerate(wobble) for a in [math.tau * j / n]]
    m.shape([ring(-9, 1.2), ring(rim * .45, 1.09), ring(rim, 1.0), ring(rim, .9), ring(rim - 1.6, .86)], [CONC3, RUST3, YELLOW2, SOOT], cap_color=ACID, cap_kind=GLOW)


def bubble(m, x, y, z, r, color=ACID2, kind=GLOW, n=6):
    """A dome on the sludge."""
    m.lathe([(r, y - .6), (r * .78, y + r * .42), (r * .34, y + r * .66)], n, color, x, z, kind=kind, turn=m.rng.uniform(0, 1), cap_kind=kind)


def green_flame(m, x, y, z, r, h, lean=.42, n=7):
    """Burning gas, blown to one side."""
    rings = [m.ring(x + d * h * lean, z, y + t * h, r * k, n, rough=.13) for k, t, d in ((.7, 0, 0), (1.25, .2, .08), (1.0, .48, .32), (.52, .76, .64), (.04, 1, 1))]
    m.shape(rings, [ACID2, ACID2, ACID, ACID], GLOW, cap_kind=GLOW)


def chimney(m, x, z, h, r0, r1, lean, colors, n=12, flame=1.0, broken=False, collars=()):
    """A thick stack that leans, wider at the foot. With a flare, or broken off and glowing inside."""
    def at(y):
        t = (y + 10) / (h + 10)
        return x + lean[0] * t, z + lean[1] * t, r1 + (r0 - r1) * (1 - t) ** 1.7
    k = len(colors)
    rings = [m.ring(cx, cz, y, r, n) for y in [-10 + (h + 10) * i / k for i in range(k + 1)] for cx, cz, r in [at(y)]]
    tx, tz = x + lean[0], z + lean[1]
    if broken:
        for v in rings[-1]:
            v.y += m.rng.uniform(-.1, .1) * h
        rings.append(m.ring(tx, tz, h * .84, r1 * .74, n))
        m.shape(rings, colors + [SOOT], cap_color=ACID, cap_kind=SOFT)
    else:
        rings += [m.ring(tx, tz, h, r1 * 1.2, n), m.ring(tx, tz, h + 6, r1 * 1.2, n), m.ring(tx, tz, h + 6, r1 * .76, n), m.ring(tx, tz, h - 3, r1 * .76, n)]
        m.shape(rings, colors + [SOOT] * 4, cap_color=ACID if flame else SOOT, cap_kind=GLOW if flame else PLAIN)
        if flame:
            green_flame(m, tx, h - 2, tz, r1 * 1.12, 84 * flame)
    for y, c in collars:
        cx, cz, r = at(y)
        m.lathe([(r + 4, y), (r + 4, y + 3.5)], n, c, cx, cz)


def truss(m, p, q, deep, chord, web, bays=5, r=1.9, across=0.0):
    """A lattice girder from p to q: two chords, `deep` apart, with a zigzag between them.
    across: two of them this far apart, tied together along the top."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    side = along.cross(UP).normalized()
    rise = side.cross(along).normalized()
    for s in ((-.5, .5) if across else (0,)):
        low = [p.lerp(q, i / bays) + side * across * s for i in range(bays + 1)]
        high = [v + rise * deep for v in low]
        m.tube(low[0], low[-1], r, chord, 4), m.tube(high[0], high[-1], r, chord, 4)
        m.tube(low[0], high[0], r * .8, chord, 4), m.tube(low[-1], high[-1], r * .8, chord, 4)
        for i in range(bays):
            a, b = (low[i], high[i + 1]) if i % 2 == 0 else (high[i], low[i + 1])
            m.tube(a, b, r * .62, web, 4)
    if across:
        for i in range(bays + 1):
            v = p.lerp(q, i / bays) + rise * deep
            m.tube(v - side * across / 2, v + side * across / 2, r * .6, web, 4)


def drum(m, x, y, z, color=YELLOW, lid=RUST3, kind=PLAIN, r=2.7, h=7.4):
    m.lathe([(r, y), (r, y + h * .36), (r, y + h * .64), (r, y + h)], 6, [color, SOOT, color], x, z, turn=m.rng.uniform(0, 1), cap_color=lid, cap_kind=kind)


DRUM = [(0, 2.7), (.36, 2.7), (.64, 2.7), (1, 2.7)]


def centre(m):
    """Moves the model so that its middle is over x = z = 0."""
    xs, zs = [v.co.x for v in m.bm.verts], [v.co.z for v in m.bm.verts]
    dx, dz = (min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2
    for v in m.bm.verts:
        v.co.x -= dx
        v.co.z -= dz


# --- Landmarks ---------------------------------------------------------------
def outfall_pipe(m):
    """A huge pipe out of a block of headworks, pouring sludge into a pool."""
    bx, y0, r = -112, 126, 20
    slab(m, bx, -12, 0, 96, 84, (150, 178, 172, 160), CONC, top=.84, cap_color=CONC3)
    for s in (-1, 1):
        for x in (-30, 0, 30):
            m.box(bx + x, -12, s * 44, 9, 142 + x * .3, 13, CONC2, lean=(0, -s * 8.5))
    m.box(bx, 98, 0, 89.5, 10, 79, YELLOW2, top=.99)
    m.box(bx + 12, 146, 4, 42, 30, 38, CONC2, cap_color=CONC3)
    m.lathe([(5.5, 170), (4.5, 204)], 7, RUST3, bx + 4, -4, cap_color=SOOT)
    m.box(bx + 46, y0 - 28, 0, 14, 56, 58, CONC2)
    for s in (-1, 1):
        m.box(bx + 15, 10, s * 41.4, 15, 70, 1.6, SOOT, lean=(0, -s * 2.65))
    slab(m, bx - 56, -8, -10, 9, 46, (40, 30, 22, 34), CONC2, turn=.12, top=.5, cap_color=CONC3)
    m.rock(bx - 50, 0, 34, 14, 9, 12, CONC2, CONC, 1), m.rock(bx - 62, -1, -44, 10, 7, 11, CONC3, CONC2, 1)
    # A smaller one in its side, that dribbles.
    sx = bx - 15
    m.tube((sx, 70, 30), (sx, 70, 54), 7.5, RUST3, 8)
    pipe(m, [(sx, 69, 52), (sx, 60, 57), (sx, 30, 58), (sx, -3, 59)], [4, 4.2, 4.6, 6.5], ACID, 6, GLOW, cap_kind=GLOW)
    pool(m, sx, 68, 22, 16, 9, 4)
    # The pipe, on two piers. The far one has cracked and leans.
    line = [(bx + 30, y0, 0), (-10, y0 - 1, 0), (48, y0 - 4, 0), (104, y0 - 12, 0)]
    pipe(m, line, r, [RUST, RUST2, RUST, RUST3, SOOT], 14, cap_color=SOOT, mouth=16)
    for x, y in ((-10, y0 - 1), (48, y0 - 4), (90, y0 - 10)):
        m.tube((x - 3, y, 0), (x + 3, y, 0), r + 3, YELLOW2, 14)
    m.box(-10, -12, 0, 20, 121, 44, CONC, top=.66, cap_color=CONC3)
    m.box(48, -12, 0, 20, 116, 44, CONC2, top=.66, cap_color=CONC3, lean=(6, 0))
    m.rock(64, 0, 16, 11, 7, 9, CONC2, CONC, 1), m.rock(38, -1, -22, 8, 6, 9, CONC3, CONC2, 1)
    # The sludge, and the pool it has made.
    pipe(m, [(88, y0 - 19, 0), (106, y0 - 23, 0), (119, y0 - 44, 0), (125, y0 - 80, 0), (127, -4, 0)], [8, 8.5, 8, 9, 13], [ACID2, ACID2, ACID, ACID], 8, GLOW, cap_kind=GLOW)
    pool(m, 130, 0, 50, 40, 13, 5)
    bubble(m, 127, 3.4, 0, 19)
    for x, z, k in ((152, 16, 6), (112, -18, 5), (146, -20, 7), (108, 20, 4.5)):
        bubble(m, x, 3.4, z, k)
    centre(m)


def rust_stacks(m):
    """Three stacks on what is left of a boiler house: two still burn green, one has broken
    off and lies beside it in pieces."""
    slab(m, 4, -10, 0, 112, 70, (44, 66, 56, 36), CONC, top=.93, cap_color=CONC3)
    chimney(m, -34, 10, 250, 28, 13.5, (-12, 0), [CONC2, RUST3, RUST, RUST, RUST2, RUST, YELLOW2, RUST, YELLOW2, RUST3], 14, collars=((112, RUST3), (192, YELLOW2)))
    chimney(m, 42, -10, 178, 22, 12, (9, 3), [CONC2, RUST, RUST2, RUST, RUST3, RUST2, YELLOW2, RUST3], 14, flame=.85)
    chimney(m, 8, 40, 100, 20, 15, (2, 5), [CONC2, RUST3, RUST, RUST2, RUST], 14, broken=True)
    pipe(m, [(-2, 30, -10), (-2, 70, -10), (-30, 92, 4)], 7, [RUST3, RUST], 8)
    pipe(m, [(20, 40, -14), (20, 60, -14), (40, 72, -10)], 6, [RUST3, RUST], 8)
    rod(m, (36, 7, 62), (74, 6, 80), [(0, 12.5), (.3, 12), (.7, 11.5), (1, 11)], [RUST, YELLOW2, RUST2], 12, cap_color=SOOT)
    rod(m, (84, 5, 84), (104, 5, 100), [(0, 10.5), (.5, 10), (1, 9.5)], [RUST3, RUST], 12, cap_color=SOOT)
    centre(m)


# --- Middle-sized ------------------------------------------------------------
def rot_tanks(m):
    """A tank farm gone bad: an open vat that runs over, one bullet tank on its saddles, one fallen off, one crushed."""
    vx, vz = -32, 6
    m.lathe([(26, -8), (24.6, 9), (24, 19), (24, 28), (25.6, 29.5), (25.6, 32), (21, 32), (21, 24.5)], 12, [RUST3, RUST, RUST2, YELLOW2, YELLOW2, SOOT, SOOT], vx, vz, cap_color=ACID, cap_kind=GLOW)
    m.box(vx, -3, vz + 25.4, 6.5, 36, 1.6, ACID, GLOW)
    m.box(vx, 31.2, vz + 23, 6.5, 1.6, 5.5, ACID, GLOW)
    pool(m, vx + 3, vz + 37, 14, 10, 8, 3)
    rod(m, (-2, 17, -24), (52, 17, -24), [(0, 3.5), (.05, 8), (.14, 9.5), (.42, 9.5), (.6, 9.5), (.86, 9.5), (.95, 8), (1, 3.5)], [YELLOW2, YELLOW2, YELLOW, RUST2, YELLOW, YELLOW2, YELLOW2], 10, cap_color=RUST3)
    for x in (10, 40):
        m.box(x, -6, -24, 6, 17, 21, CONC2, top=.75)
    rod(m, (2, 6.5, 20), (46, 17, 8), [(0, 3), (.05, 7), (.14, 8.5), (.5, 8.5), (.86, 8.5), (.95, 7), (1, 3)], [RUST3, RUST, RUST2, RUST, RUST, RUST3], 10, cap_color=RUST3)
    m.box(40, -6, 9.5, 6, 15, 20, CONC2, turn=.27, top=.75)
    slab(m, 8, -6, 34, 7, 18, (9, 12, 7, 8), CONC2, turn=.27)
    tx, tz = 50, 30
    m.shape([m.ring(tx + o, tz, y, r, 10) for r, y, o in ((10.5, -6, 0), (10, 22, 3.4), (7.5, 25, 3.8), (6, 23.5, 3.9))], [RUST2, YELLOW2, SOOT], cap_color=SOOT)
    centre(m)


def pipe_bridge(m):
    """Pipes carried over between two concrete portals. One has broken and hangs, dripping."""
    for x in (-34, 34):
        for z, tops in ((-18, (76, 74, 75, 77)), (21, (75, 77, 76, 74) if x < 0 else (58, 66, 62, 54))):
            slab(m, x, -10, z, 9, 9, tops, CONC, cap_color=CONC3)
        m.box(x, 38, 1.5, 10, 6, 47, CONC2)
    m.box(-34, 58, 1.5, 10, 6, 47, CONC2)
    m.box(34, 58, -9, 10, 6, 26, CONC2)
    m.box(0, 44, -3, 78, 3.4, 14, YELLOW2, cap_color=RUST3)
    for s in (-1, 1):
        m.tube((s * 31, 22, -3), (s * 12, 45, -3), 2.2, RUST3, 4)
    z = -7
    pipe(m, [(-50, -8, z), (-50, 43.8, z), (-43, 50.8, z), (43, 50.8, z), (50, 43.8, z), (50, -8, z)], 3.4, [RUST, RUST3, RUST, RUST3, RUST], 8)
    z = .4
    pipe(m, [(-45, -8, z), (-45, 44, z), (-39, 50, z), (39, 50, z), (45, 44, z), (45, -8, z)], 2.6, [YELLOW, YELLOW2, YELLOW, YELLOW2, YELLOW], 8)
    z = 10
    pipe(m, [(-55, -8, z), (-55, 40.2, z), (-47, 48.2, z), (-6, 48.2, z)], 4.2, [RUST2, RUST3, RUST2], 8, cap_color=SOOT)
    pipe(m, [(55, -8, z), (55, 40.2, z), (47, 48.2, z), (28, 48.2, z), (17, 44, z + 1), (10, 34, z + 2), (7.5, 22, z + 3)], 4.2, [RUST2, RUST3, RUST2, RUST, RUST2, SLIME], 8, cap_color=SOOT)
    pipe(m, [(7.5, 25, z + 3), (7, 10, z + 3), (6.6, -3, z + 3)], [2.2, 1.8, 2.8], ACID, 6, GLOW, cap_kind=GLOW)
    pool(m, 6.6, z + 4, 12, 9, 8, 3)
    centre(m)


def fallen_gantry(m):
    """A gantry crane that has come down: one leg stands, the girder has buckled, the other leg lies flat."""
    for s in (-1, 1):
        m.tube((-50, -8, s * 19), (-42, 54, s * 4.5), 3, YELLOW, 4)
        m.box(-50, -8, s * 19, 10, 12, 10, CONC2, cap_color=CONC3)
    m.tube((-46.2, 22, -12), (-46.2, 22, 12), 2, RUST, 4)
    m.box(-42, 52, 0, 9, 7, 16, YELLOW2, cap_color=RUST3)
    truss(m, (-42, 47, 0), (8, 27, 1.5), 9.5, YELLOW, RUST, 5, 1.9, 8)
    truss(m, (8, 27, 1.5), (52, -1, 7), 9.5, YELLOW, RUST, 5, 1.9, 8)
    m.tube((44, 4, 2), (30, 1.5, 44), 3, YELLOW, 4), m.tube((54, 4, 2), (59, 1.5, 44), 3, YELLOW, 4)
    m.tube((38, 2.6, 21), (56.2, 2.6, 21), 2, RUST, 4)
    slab(m, 30, -6, 46, 10, 10, (9, 12, 10, 8), CONC2, turn=.3), slab(m, 60, -6, 46, 10, 10, (11, 8, 9, 12), CONC2, turn=-.2)
    m.box(-20, 22, 0, 13, 11, 12, RUST2, cap_color=RUST3), m.box(-20, 26, 0, 13.6, 3.4, 12.6, SOOT)
    m.tube((-20, 33, 0), (-20, 40, 0), 2, RUST3, 4)
    m.tube((-20, 22, 0), (-17, 3, 3), 1, SOOT, 4)
    m.box(-17, -3, 3, 7, 8, 5, YELLOW2, cap_color=SOOT)
    centre(m)


def acid_pool(m):
    """A flat piece: a wide pool of sludge, fed by a pipe, with a drum going under."""
    pool(m, 0, 0, 44, 31, 13, 5)
    for x, z, r in ((-14, 6, 8), (16, -9, 6), (22, 12, 4.5), (-4, -14, 4)):
        bubble(m, x, 3.4, z, r)
    bubble(m, 4, 3.2, 14, 6, CONC3, PLAIN)
    m.box(-50, -7, 10, 9, 15, 9, CONC2, cap_color=CONC3)
    rod(m, (-58, 11, 11), (-33, 10, 8), [(0, 3.6), (1, 3.6)], RUST, 8, cap_color=SOOT)
    pipe(m, [(-36, 9.6, 8.4), (-30, 8, 7.6), (-27.5, 3, 7.4)], [2.4, 2.4, 3.4], ACID, 6, GLOW, cap_kind=GLOW)
    rod(m, (20, 2, -2), (23, 8.5, .5), DRUM, [YELLOW, SOOT, YELLOW], 7, cap_color=YELLOW2)
    centre(m)


# --- Small, to scatter -------------------------------------------------------
def sludge_puddle(m):
    """A flat piece: a small pool with a drum in it."""
    pool(m, 0, 0, 13.5, 10, 9, 3.6, .18)
    bubble(m, -3, 2, 1.5, 3.6)
    bubble(m, 4.5, 2, -2.5, 2.2)
    rod(m, (5, 1.4, 4), (7.4, 7.6, 5.4), DRUM, [YELLOW, SOOT, YELLOW], 7, cap_color=YELLOW2)
    centre(m)


def petrified_tree(m):
    """A dead tree turned to stone: thick, pale, with its limbs snapped off."""
    m.lathe([(7.5, -5), (4.6, 1.5), (3.8, 6)], 6, BONE2, rough=.18)
    pipe(m, [(0, 2, 0), (1.2, 11.5, .6), (-1.6, 21, 0), (-.6, 29, -1.2)], [3.9, 3.2, 2.5, 1.9], [BONE2, BONE, BONE], 6, cap_color=CONC3)
    pipe(m, [(1, 11, .5), (8, 16.5, 2.5), (11.5, 25, 4)], [2.2, 1.7, 1.2], BONE, 5, cap_color=CONC3)
    pipe(m, [(-1.4, 19, 0), (-8.5, 23, -3), (-11, 30, -5)], [1.9, 1.4, 1.0], BONE, 5, cap_color=CONC3)
    pipe(m, [(.4, 15, 0), (-6, 16.5, 4.5)], [1.7, 1.3], BONE2, 5, cap_color=CONC3)


def hazard_drums(m):
    """A pile of drums on a slab. One on top stands open, one on the ground has leaked."""
    slab(m, -.6, -4, .2, 20.5, 15, (5.4, 5, 5.6, 5.2), CONC3, turn=.06)
    for x, z, c in ((-6.4, .6, YELLOW), (-.6, 3.6, YELLOW), (-.8, -3.2, RUST2), (5.2, .4, YELLOW)):
        drum(m, x, 1, z, c)
    drum(m, -2.8, 8.4, .4, YELLOW, ACID, GLOW)
    rod(m, (11.6, 2.3, -3.6), (16.4, 2.3, 2), DRUM, [YELLOW, SOOT, YELLOW], 6, cap_color=RUST3)
    rod(m, (-15.6, 2.3, 3.4), (-12.6, 2.3, 9.4), DRUM, [RUST2, SOOT, RUST2], 6, cap_color=SOOT)
    m.lathe([(6.6, -3), (6.2, .7)], 7, SLIME, -10.6, 12.4, rough=.12, cap_color=ACID, cap_kind=GLOW)
    centre(m)


def gas_vent(m):
    """A bent pipe out of a broken cap, burning off what comes up."""
    slab(m, 0, -5, 0, 14, 13, (8.5, 6.5, 9.5, 7.5), CONC2, top=.86, cap_color=CONC3)
    pipe(m, [(0, 0, 0), (0, 9.5, 0), (2, 14.5, .5), (2.6, 19, .7)], [2.3, 2.3, 2.2, 2.2], [RUST3, RUST, RUST2], 7, cap_color=SOOT)
    m.lathe([(3.3, 7.5), (3.3, 9.5)], 7, YELLOW2)
    green_flame(m, 2.6, 18.5, .7, 3.8, 11.5)
    pipe(m, [(-4.2, 0, 2.4), (-5.6, 9, 3.6)], 1.6, RUST3, 6, cap_color=SOOT)


# --- Over the road, at true size ---------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the legs go down to y = -72.
def leaking_bridge(m):
    """Corroded pipes carried across the road on two rusted towers. The thick one has
    split: it pours down outside the wall and drips where it crosses."""
    for s in (-1, 1):
        for z in (-9, 9):
            m.tube((s * 60, -72, z * 1.25), (s * 48, 62 if s < 0 else 54, z), 2.4, RUST3 if z < 0 else RUST, 4, 1.9)
        for y0, y1, flip in ((-34, 2, 1), (2, 36, -1)):
            x0, x1 = s * (57.4 - (y0 + 40) * .09), s * (57.4 - (y1 + 40) * .09)
            m.tube((x0, y0, -11 * flip), (x1, y1, 10 * flip), 1.3, YELLOW2, 4)
        m.box(s * 49, 35, 0, 7, 3.4, 25, YELLOW2, cap_color=RUST3)
    # The girder, sagging, and the pipes on it.
    for z in (-9, 9):
        low = [(-52, 37, z), (-26, 35.8, z), (0, 35, z), (26, 35.8, z), (52, 37, z)]
        high = [(-50, 57, z), (-26, 54, z), (0, 53, z), (26, 52.5, z), (50, 53, z)]
        pipe(m, low, 1.5, YELLOW, 4)
        pipe(m, high, 1.5, YELLOW, 4)
        for i in range(4):
            a, b = (low[i], high[i + 1]) if i % 2 else (high[i], low[i + 1])
            m.tube(a, b, 1.1, RUST3, 4)
    pipe(m, [(-74, -72, 1), (-74, 38, 1), (-66, 46, 1), (-30, 45, 1), (4, 43.6, 1), (36, 45, 1), (60, 46, 1)], 5.4, [RUST3, RUST, RUST2, RUST, RUST2, RUST, SOOT, SOOT], 8, cap_color=SOOT, mouth=5)
    pipe(m, [(70, -72, -6), (70, 50, -6), (64, 56, -6), (-44, 60, -6), (-54, 52, -6), (-56, 30, -6)], 2.6, [YELLOW2, YELLOW, YELLOW, YELLOW2, SLIME], 6, cap_color=SOOT)
    # What comes out: the pour past the wall, the split along the pipe, and the drips.
    pipe(m, [(57, 45, 1), (62.5, 42.5, 1), (65, 34, 1), (66, 0, 1), (66.5, -72, 1)], [3.6, 3.8, 3.4, 3.0, 5], [ACID2, ACID2, ACID, ACID], 6, GLOW, cap_kind=GLOW)
    for s in (-1, 1):
        pipe(m, [(-31, 43.2, 1 + s * 5.2), (-12, 41.4, 1 + s * 5.6), (4, 40.4, 1 + s * 5.4)], [.5, 1.7, .6], ACID, 4, GLOW)
    for x, z, y, h in ((-20, 6, 41, 8.5), (-12, -4.6, 41, 6), (-5, 5.8, 41, 9.5), (2, -4.4, 40.6, 7), (22, 2, 39.4, 7)):
        m.lathe([(.12, y - h), (1.15, y - h + 2.6), (.5, y)], 4, ACID2, x, z, kind=GLOW)


def fallen_stack(m):
    """A smoke stack that came down across the road and caught on what was left of two
    walls. It still glows inside, where it broke."""
    slab(m, -56, -72, 0, 26, 34, (134, 125, 121, 137), CONC, top=.86, cap_color=CONC3)
    slab(m, 57, -72, 0, 27, 32, (113, 119, 109, 115), CONC2, top=.86, cap_color=CONC3)
    slab(m, -66, -72, 13, 18, 14, (96, 88, 82, 92), CONC2, top=.9, cap_color=CONC3)
    a, b = Vector((-78, 70, 1)), Vector((86, 41, -1))
    def along(t):
        return a.lerp(b, t)
    n, rows = 12, []
    line = (b - a).normalized()
    side = Vector((0, 0, 1))
    rise = side.cross(line).normalized()
    if rise.y < 0:
        rise = -rise
    def ring(t, r, jag=0.0):
        return [along(t) + (side * math.cos(k) + rise * math.sin(k)) * r + line * m.rng.uniform(-jag, jag) for i in range(n) for k in [math.tau * (i + .5) / n]]
    rows = [ring(.03, 8.4), ring(.03, 10.6, 3.5), ring(.16, 10.6), ring(.3, 10.4), ring(.43, 10.0), ring(.57, 9.5), ring(.71, 9.0), ring(.85, 8.6), ring(.985, 8.2, 2.5), ring(.985, 6.6), ring(.95, 6.5)]
    m.shape(rows, [SOOT, RUST, RUST2, YELLOW2, RUST, RUST2, YELLOW2, RUST, SOOT, SOOT], cap_color=ACID, cap_kind=GLOW)
    m.shape([ring(.028, 8.3), ring(.02, 7.2)], ACID, GLOW, cap_kind=GLOW)
    for t in (.3, .71):
        m.shape([ring(t - .012, 11.6 - t * 1.6), ring(t + .012, 11.6 - t * 1.6)], RUST3)
    # Cracks that let the glow out, on both sides and underneath.
    for s in (-1, 1):
        points = []
        for t, u in ((.33, .42), (.38, -.1), (.42, .12), (.48, -.42), (.53, -.2), (.6, -.75)):
            points.append(along(t) + (side * s * math.cos(u) + rise * math.sin(u)) * (11.2 - t * 2.3))
        m.path(points, [.4, 1.5, 1.1, 1.6, 1.0, .3], ACID, 4, GLOW)


# --- Right behind the wall, at true size: x = 0 is the side to the road ------
def rust_post(m):
    """A bent I-beam with a green lamp on it, and a sheet of rusted iron still hanging on."""
    def beam(y, x, w, d):
        return [Vector((x + px * w, y, pz * d)) for px, pz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.shape([beam(-72, 3.4, 2.2, 1.6), beam(9, 3.4, 2.0, 1.5), beam(31, 3.0, 1.8, 1.4), beam(46, 5.4, 1.6, 1.2)], [RUST3, RUST, RUST2], cap_color=RUST3)
    m.tube((12, -72, 0), (4.4, 26, 0), 1.1, RUST3, 4)
    m.box(3.2, 20, 0, 5.4, 2.2, 4.6, YELLOW2)
    m.shape([[Vector((x, y, z)) for x, z in ((4.6, -.9), (12.6, -.4), (12.6, 0), (4.6, -.5))] for y in (7, 19)], RUST2)
    m.box(2.0, 32, 0, 3.4, 6.5, 4.4, ACID, GLOW)
    m.box(2.0, 38.5, 0, 3.8, 1.2, 5.2, SOOT)
    m.box(2.0, 30.8, 0, 3.8, 1.2, 5.2, SOOT)


def split_pipe(m):
    """A standing pipe, burst open at the top, with sludge running down the side to the road."""
    x, r = 6.6, 4.4
    n = 7
    rows = [m.ring(x, 0, y, k, n) for y, k in ((-72, r), (12, r), (14, r + 1.1), (17, r + 1.1), (19, r), (34, r))]
    top = m.ring(x, 0, 45, r * 1.12, n)
    for p in top:
        p.y += m.rng.uniform(-5, 7) + (p.x - x) * 1.1
    rows += [top, [p.lerp(Vector((x, p.y, 0)), .2) for p in top], m.ring(x, 0, 36, r * .78, n)]
    m.shape(rows, [RUST3, YELLOW2, YELLOW2, YELLOW2, RUST, RUST2, SOOT, SOOT], cap_color=ACID, cap_kind=GLOW)
    pipe(m, [(x - r * 1.0, 42, .4), (x - r * .98, 30, -.3), (x - r - .55, 17, .3), (x - r - .3, 11, .2), (x - r * .9, -30, 0)], [1.5, 1.25, 1.3, 1.2, .3], ACID, 4, GLOW)


run("toxic", [outfall_pipe, rust_stacks, rot_tanks, pipe_bridge, fallen_gantry, acid_pool, sludge_puddle, petrified_tree, hazard_drums, gas_vent,
              leaking_bridge, fallen_stack, rust_post, split_pipe])
