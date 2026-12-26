"""The airless moon: black sky, hard sun, no air. All rock and ground are pure greys, from
near black to near white. Colour comes only from small lights on what people built there.
No window:
  blender -b --factory-startup -P art/scenery/worlds/moon.py -- <folder for the .glb> [<folder for pictures>]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Rock and dust, from near black to near white. Red, green and blue are equal in every one.
INK, COAL, SLATE, STONE, DUST, ASH, CHALK = "141414", "2c2c2c", "484848", "6a6a6a", "8e8e8e", "b6b6b6", "e4e4e4"
RAMP = [COAL, SLATE, STONE, DUST, ASH, CHALK]
# What people built: greys too.
HULL, PLATE, STEEL, FRAME, CELL = "eeeeee", "c4c4c4", "808080", "3c3c3c", "1c1c1c"
# The only colour in this world: small lights.
AMBER, CYAN, RED = "ffab2e", "35e6ff", "ff3a2a"


def skin(m, rings, caps=True):
    """Rings of points skinned together, like Model.shape, but not painted yet.
    Returns the faces: band by band, then the two caps."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rows[0])
    faces = [m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])) for i in range(len(rows) - 1) for j in range(n)]
    if caps:
        faces += [m.bm.faces.new(rows[0]), m.bm.faces.new(rows[-1])]
    return faces


def stone(m, faces, lift=0):
    """Paints rock by how each face lies: pale dust on what looks up, darker the steeper.
    lift: this many steps lighter (or darker, below 0) on the whole."""
    faces = bmesh.ops.triangulate(m.bm, faces=faces)["faces"]
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    painted = []
    for f in faces:
        f.normal_update()
        up = f.normal.y
        i = 4 if up > .72 else 3 if up > .42 else 2 if up > .08 else 1 if up > -.4 else 0
        wobble = noise.noise(f.calc_center_median() * .09)
        i += 1 if wobble > .22 else -1 if wobble < -.22 else 0
        painted.append((f, RAMP[max(0, min(len(RAMP) - 1, i + lift))], PLAIN))
    m.finish_faces(painted)


def lump(m, x, y, z, rx, ry, rz, detail=1, rough=.3, lift=0):
    """A boulder, like Model.rock, painted as stone."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=detail, radius=1)["verts"]
    shift = Vector([m.rng.uniform(0, 99) for _ in range(3)])
    for v in made:
        v.co *= 1 + rough * 1.6 * noise.noise(v.co * 1.3 + shift)
        v.co = Vector((x + v.co.x * rx, y + v.co.y * ry, z + v.co.z * rz))
    stone(m, list({f for v in made for f in v.link_faces}), lift)


def frame(axis):
    """An axis and the two directions square to it."""
    axis = Vector(axis).normalized()
    side = axis.cross(UP if abs(axis.y) < .9 else Vector((1, 0, 0))).normalized()
    return axis, side, axis.cross(side)


def spin(m, at, axis, profile, n, colors, kind=PLAIN, cap_color=None):
    """Like Model.lathe, but round any axis. profile: (radius, how far along the axis)."""
    axis, side, other = frame(axis)
    at = Vector(at)
    m.shape([[at + axis * d + (side * math.cos(a) + other * math.sin(a)) * max(r, .01) for i in range(n) for a in [math.tau * (i + .5) / n]] for r, d in profile], colors, kind, True, cap_color)


def slab(m, at, across, along, half_across, half_along, thick, color, face=None, kind=PLAIN):
    """A flat box lying at any angle. face: the colour of its two large faces; kind: what the upper one does."""
    at, across, along = Vector(at), Vector(across).normalized(), Vector(along).normalized()
    out = across.cross(along)
    corners = [across * a * half_across + along * b * half_along for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.shape([[at + out * s * thick / 2 + c for c in corners] for s in (-1, 1)], color, PLAIN, True, face or color, kind)


# --- The landmark ------------------------------------------------------------

def moon_drill(m):
    """A mining derrick over its bore hole, with its spoil heap. Lights on every deck."""
    def spread(y): return 46 - 31 * (y - 7) / 229
    levels = (7, 70, 130, 185, 236)
    m.lathe([(92, -12), (78, 4)], 11, STONE, rough=.06, cap_color=DUST)
    m.lathe([(56, 4), (54, 7)], 8, FRAME, cap_color=STEEL)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tube((sx * 46, 5, sz * 46), (sx * 15, 238, sz * 15), 6, STEEL, 4, 3.6)
    for y in levels[1:]:
        s = spread(y)
        for side in (-1, 1):
            m.box(0, y - 2, side * s, 2 * s + 7, 5, 6, STEEL)
            m.box(side * s, y - 2, 0, 6, 5, 2 * s + 7, STEEL)
            m.box(0, y - .6, side * (s + 3.3), 2 * s + 4, 2.2, 1.2, AMBER, GLOW)
            m.box(side * (s + 3.3), y - .6, 0, 1.2, 2.2, 2 * s + 4, AMBER, GLOW)
    for low, high in zip(levels[1:], levels[2:]):
        a, b = spread(low), spread(high)
        for s in (-1, 1):
            for t in (-1, 1):
                m.tube((t * a, low, s * a), (-t * b, high, s * b), 2, STEEL, 4)
                m.tube((s * a, low, t * a), (s * b, high, -t * b), 2, STEEL, 4)
    # The bore: its housing, the drill string and the block that rides on it.
    m.lathe([(20, 7), (16, 30)], 8, PLATE, cap_color=FRAME)
    m.lathe([(20.6, 12), (20.2, 15.5)], 8, CYAN, kind=GLOW)
    m.tube((0, 30, 0), (0, 240, 0), 5, PLATE, 8)
    m.box(0, 150, 0, 15, 16, 15, FRAME)
    # The crown, and a beacon on its mast.
    m.box(0, 238, 0, 40, 26, 40, PLATE, top=.8, cap_color=STEEL)
    m.box(0, 264, 0, 22, 18, 22, STEEL, top=.7)
    m.tube((0, 282, 0), (0, 326, 0), 2.2, FRAME, 5, .7)
    m.box(0, 322, 0, 6, 6, 6, RED, GLOW)
    # The belt that carries the spoil out, and the heap it drops.
    m.tube((16, 22, 0), (92, 60, 0), 4.2, STEEL, 4)
    m.box(70, 0, 0, 5, 49, 5, FRAME, top=.6)
    stone(m, skin(m, [m.ring(98, 0, -12, 40, 9, rough=.1), m.ring(98, 0, 8, 29, 9, rough=.12), m.ring(97, 0, 28, 14, 9, rough=.14), m.ring(96, 0, 42, 3, 9, rough=.1)]))
    # The crew's cabin and two tanks.
    m.box(0, 3, -62, 26, 12, 16, HULL, cap_color=PLATE)
    m.box(0, 8.5, -62, 26.8, 3, 16.8, AMBER, GLOW)
    for x, z in ((-64, 10), (-62, -14)):
        m.lathe([(10, 3), (10, 24), (5, 29)], 9, [PLATE, STEEL], x, z, cap_color=STEEL)


# --- Rock --------------------------------------------------------------------

def moon_arch(m):
    """A natural arch through a fin of rock, big enough to read as a tunnel mouth."""
    side = Vector((0, 0, 1))
    points, radii, bends = [], [], []
    for i in range(13):
        s = i / 12
        a = math.pi * s
        c = math.cos(a)
        points.append(Vector((-96 * math.copysign(abs(c) ** .8, c) + 8 * math.sin(a), 122 * math.sin(a) ** .7 - 14, m.rng.uniform(-5, 5))))
        radii.append((44 - 19 * math.sin(a) + 6 * (1 - s)) * m.rng.uniform(.9, 1.12))
        bends.append(.35 + .65 * math.sin(a))
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, 12)] - points[max(i - 1, 0)]).normalized()
        outward = side.cross(along)
        ring = []
        for j in range(8):
            a = math.tau * j / 8
            k = radii[i] * (1 + m.rng.uniform(-.14, .14))
            c = math.cos(a)
            # Thicker from front to back than it is tall, with a ragged crest along the outside of the bend.
            crest = 1 + (.3 + m.rng.uniform(0, .4)) * bends[i] if c > .5 else 1
            ring.append(p + outward * c * k * crest + side * math.sin(a) * k * 1.5)
        rings.append(ring)
    stone(m, skin(m, rings))
    for x, z, r in ((-40, 78, 12), (30, -80, 14), (-120, 82, 10), (112, -84, 11)):
        lump(m, x, r * .2, z, r, r * .8, r, 1, .34)


def crater(m, x, z, across, high, n, notch=None, up=0.0):
    """A bowl crater: a raised rim, bright on its crest, dark inside. across: the radius of its crest."""
    shape = [m.rng.uniform(.9, 1.1) for _ in range(n)]
    crest = [high * m.rng.uniform(.75, 1.2) for _ in range(n)]
    if notch is not None:
        crest[notch] *= .35
        crest[(notch + 1) % n] *= .6
    def ring(k, y_of):
        return [Vector((x + math.cos(a) * across * k * shape[j], y_of(crest[j]), z + math.sin(a) * across * k * shape[j])) for j in range(n) for a in [math.tau * j / n]]
    rings = [ring(1.55, lambda c: -10), ring(1.16, lambda c: up + c * .62), ring(1.0, lambda c: up + c), ring(.9, lambda c: up + c * .82),
             ring(.68, lambda c: up + c * .2), ring(.3, lambda c: up + 2.5), ring(.02, lambda c: up + 3)]
    faces = skin(m, rings)
    painted = []
    for i in range(6):
        for j in range(n):
            ray = j % 3 == 0
            color = (ASH if ray else DUST, CHALK if ray else ASH, CHALK, COAL if ray else SLATE, COAL, COAL)[i]
            painted.append((faces[i * n + j], color, PLAIN))
    painted += [(faces[-2], STONE, PLAIN), (faces[-1], COAL, PLAIN)]
    m.finish_faces(painted)


def moon_crater(m):
    """A crater rim with a younger, smaller crater punched into its side."""
    crater(m, -6, 0, 38, 20, 18, 4)
    crater(m, 40, 26, 14, 8, 10, None, 6)
    for a, r in ((.4, 7), (2.6, 5), (4.4, 6)):
        lump(m, -6 + math.cos(a) * 40, 16, math.sin(a) * 40, r, r * .8, r, 1, .34, 1)


def moon_wall(m):
    """A stretch of broken crater wall along an arc: great blocks of it stand at different
    heights, one has caved in. A bench runs along the inside of the arc (+z), fallen rock
    slopes away outside."""
    bend = 150
    blocks = [(10, 9, 22), (20, 43, 50), (14, 31, 26), (13, 12, 8), (22, 57, 49), (16, 35, 42), (11, 24, 8)]
    def section(s, h):
        a = s / bend
        out = Vector((math.sin(a), 0, -math.cos(a)))
        at = Vector((0, 0, bend)) + out * bend
        ring = []
        for off, y in ((26, -10), (10, h * .32), (5, h), (-4, h * .96), (-7, h * .42), (-17, h * .37), (-21, -10)):
            ring.append(at + out * (off + m.rng.uniform(-1.3, 1.3)) + UP * (y * m.rng.uniform(.95, 1.05) if y > 0 else y))
        return ring
    rings, s = [], -sum(b[0] for b in blocks) / 2
    for length, start, end in blocks:
        rings += [section(s + .6, start), section(s + length - .6, end)]
        s += length
    stone(m, skin(m, rings))
    for x, z, r in ((3, -22, 8), (-6, 14, 6), (10, 28, 7), (-42, 30, 6), (40, 34, 7)):
        lump(m, x, r * .25, z, r, r * .8, r, 1, .34)


def moon_spires(m):
    """Needles of rock, taller and thinner than they could stand in more gravity."""
    for x, z, h, r, lean_x, lean_z in ((0, 0, 118, 12.5, 12, -5), (27, 13, 84, 10, -15, 9), (-22, 15, 58, 8.5, 5, 8), (8, -24, 37, 7, -5, -6)):
        rings = []
        for i, (k, t) in enumerate(((2.0, 0), (1.3, .05), (1.0, .2), (.9, .4), (.66, .58), (.72, .74), (.4, .88), (.05, 1.0))):
            rings.append(m.ring(x + lean_x * t * t, z + lean_z * t * t, h * t if i else -10, max(r * k, .3), 6, i * .42, rough=.15))
        stone(m, skin(m, rings), 1)
    for x, z, r in ((-10, -12, 7), (20, -8, 5), (38, 26, 6)):
        lump(m, x, r * .25, z, r, r * .8, r, 1, .34)


def moon_boulders(m):
    """A field of half-buried blocks."""
    for x, z, r, squash in ((-2, 0, 8.5, .8), (11, 5, 5.5, .9), (-12, -7, 4.6, .75), (5, -11, 3.6, 1), (-9, 9, 3.2, .9), (14, -6, 2.6, .8), (1, 12, 2.4, .9)):
        lump(m, x, r * squash * .28, z, r * m.rng.uniform(.9, 1.2), r * squash, r * m.rng.uniform(.9, 1.2), 2 if r > 8 else 1, .36)


# --- What people built -------------------------------------------------------

def moon_domes(m):
    """Three habitat domes joined by tunnels, with lit windows, an airlock and a beacon."""
    def dome(x, z, r, n):
        m.lathe([(r * 1.03, -8), (r, 2), (r * .9, r * .36), (r * .66, r * .62), (r * .34, r * .78), (r * .06, r * .84)], n, [STEEL, HULL, PLATE, HULL, PLATE], x, z, cap_color=HULL)
        reach = r * .955 * math.cos(math.pi / n)
        for i in range(n):
            a = math.tau * i / n
            m.box(x + math.cos(a) * reach, r * .1 + 2, z + math.sin(a) * reach, max(r * .2, 4), max(r * .13, 2.8), 2.4, AMBER, GLOW, a - math.pi / 2)
    big, mid, small, lock = (-26, 3, -2), (20, 3, 12), (10, 3, -28), (47, 3, 17)
    for a, b in ((big, mid), (big, small), (mid, small), (mid, lock)):
        m.tube(a, b, 4, PLATE, 6)
    dome(big[0], big[2], 26, 12)
    dome(mid[0], mid[2], 17, 10)
    dome(small[0], small[2], 11, 8)
    m.box(lock[0], -4, lock[2], 11, 12, 12, STEEL, turn=.18, cap_color=PLATE)
    m.box(lock[0] + 5.6, 1, lock[2] + 1, .9, 5, 6, CYAN, GLOW, .18)
    m.tube((-26, 21, -2), (-26, 38, -2), .9, FRAME, 4, .4)
    m.box(-26, 36.5, -2, 2.6, 2.6, 2.6, RED, GLOW)


def moon_lander(m):
    """A cargo lander standing on its pad, with two containers set down beside it."""
    m.lathe([(25, -8), (22, 1.4)], 8, STONE, cap_color=SLATE, turn=math.pi / 8)
    for i in range(4):
        a = math.tau * i / 4
        c, s = math.cos(a), math.sin(a)
        m.lathe([(3.2, .8), (2.6, 2.6)], 6, PLATE, c * 16.5, s * 16.5)
        m.tube((c * 8.5, 13.5, s * 8.5), (c * 16.5, 2.4, s * 16.5), 1.2, STEEL, 4, .9)
        m.tube((c * 7, 8.5, s * 7), (c * 15.5, 3, s * 15.5), .7, STEEL, 3)
        b = a + math.pi / 8
        m.box(math.cos(b) * 20.5, 1.4, math.sin(b) * 20.5, 2.4, 1.6, 2.4, CYAN, GLOW)
    m.lathe([(5, 3.2), (2.2, 8.5)], 8, FRAME, cap_color=INK)
    m.lathe([(7.5, 8), (10.5, 10.5), (10.5, 17), (8, 19.5)], 8, [STEEL, HULL, PLATE], cap_color=PLATE)
    m.box(0, 19.5, 0, 12, 7.5, 12, HULL, top=.85, cap_color=PLATE)
    m.box(0, 22, 0, 11.9, 1.7, 11.9, AMBER, GLOW)
    m.tube((3, 27, 3), (3, 34, 3), .5, FRAME, 4, .3)
    m.box(3, 33, 3, 1.7, 1.7, 1.7, RED, GLOW)
    m.box(12.5, 1.4, 12.5, 5, 4.6, 8.5, PLATE, turn=.6)
    m.box(-13, 1.4, 11.5, 5, 4.6, 8.5, STEEL, turn=-.5)


def moon_panels(m):
    """A field of solar panels, all turned the same way, with a marker light on a pole."""
    tilt = math.radians(36)
    along = Vector((0, math.sin(tilt), -math.cos(tilt)))
    out = Vector((0, math.cos(tilt), math.sin(tilt)))
    for z in (-8.5, 8.5):
        for x in (-9.6, 0, 9.6):
            m.box(x, -6, z, 1.5, 13, 1.5, FRAME)
            at = Vector((x, 7.6, z))
            slab(m, at, (1, 0, 0), along, 4.4, 3.5, .5, HULL, PLATE)
            for k in (-1, 0, 1):
                slab(m, at + Vector((k * 2.88, 0, 0)) + out * .4, (1, 0, 0), along, 1.28, 3.1, .4, CELL, CELL, SOFT)
    m.box(0, -6, 0, 1.2, 19, 1.2, FRAME)
    m.box(0, 12.6, 0, 2.2, 2.2, 2.2, CYAN, GLOW)


def moon_dish(m):
    """A dish antenna on its pedestal, with a red light on the feed."""
    m.lathe([(7.5, -6), (5.5, 2.5), (3, 4), (2.4, 12)], 8, [DUST, STEEL, PLATE], cap_color=STEEL)
    m.box(0, 11, 0, 6.5, 4, 5.5, STEEL)
    aim, side, other = frame((.5, .72, -.35))
    neck = Vector((0, 13, 0))
    hub = neck + aim * 4.5
    m.tube(neck, hub + aim * .6, 1.7, FRAME, 6)
    spin(m, hub, aim, [(.8, -.6), (6.5, .9), (11, 3.6), (13, 6.8), (12.3, 6.9), (10.2, 4.4), (5.8, 2.2), (.5, 1.5)], 12, [STEEL, PLATE, STEEL, HULL, HULL, PLATE, HULL])
    focus = hub + aim * 15.5
    for i in range(3):
        a = math.tau * i / 3 + .5
        m.tube(hub + aim * 6.6 + (side * math.cos(a) + other * math.sin(a)) * 12, focus, .45, STEEL, 3)
    m.box(focus.x, focus.y - 1.2, focus.z, 2.4, 2.4, 2.4, RED, GLOW)


# --- Over the road and at the wall -------------------------------------------
# True size, placed by the road: x = 0 is its middle, y = 0 its surface, z runs along it.
# Nothing comes nearer than x = 38 below y = 30. The edge models lie at x = 0 to 14.

def moon_gate(m):
    """A fin of rock right across the road, holed through like the mouth of a tunnel, with
    lamps bolted round the hole on both faces."""
    hole = [(45, -70), (43.5, -40), (42, -12), (41, 12), (39.5, 31), (34, 42), (23, 51), (9, 55), (-6, 56), (-21, 51.5), (-33, 43), (-39.5, 31), (-41, 10), (-42, -14), (-43.5, -42), (-45, -70)]
    thick = [27, 25, 23, 21, 19, 17, 21, 16, 19, 24, 18, 21, 25, 25, 27, 28]
    rings, outs = [], []
    for i, (x, y) in enumerate(hole):
        ahead, behind = hole[min(i + 1, len(hole) - 1)], hole[max(i - 1, 0)]
        along = Vector((ahead[0] - behind[0], ahead[1] - behind[1], 0)).normalized()
        out = Vector((along.y, -along.x, 0))
        outs.append(out)
        half = 15.5 + 2 * abs(x) / 45
        ring = []
        for far, z in ((0, -.82), (0, .82), (.32, 1), (.72, .84), (1.08, .3), (1, -.34), (.7, -.86), (.3, -1)):
            k = m.rng.uniform(0, .16) if far else m.rng.uniform(0, .05)
            crest = m.rng.uniform(.95, 1.5) if far >= 1 and y > 30 else 1
            ring.append(Vector((x, y, z * half * m.rng.uniform(.94, 1.06))) + out * thick[i] * (far * crest + k))
        rings.append(ring)
    stone(m, skin(m, rings))
    for i in (2, 3, 4, 5, 6, 8, 10, 11, 12, 13):
        for side in (-1, 1):
            at = Vector((hole[i][0], hole[i][1], side * (15.5 + 2 * abs(hole[i][0]) / 45) * .95)) + outs[i] * 4
            m.box(at.x, at.y - 1.7, at.z, 3.4, 3.4, 3.4, AMBER, GLOW)


def moon_ore_bridge(m):
    """The mine's conveyor on its way across the road: a covered belt on a truss, on two
    trestles, with a line of lights along each lower edge."""
    low, high, half = 38, 50, 6
    for z in (-half, half):
        for y in (low, high):
            m.box(0, y - 1.2, z, 132, 2.4, 2.4, STEEL)
        for i in range(8):
            x = -56 + i * 16
            m.tube((x - 8, low, z), (x, high, z), 1, STEEL, 3)
            m.tube((x, high, z), (x + 8, low, z), 1, STEEL, 3)
        m.box(0, low - 1.1, z + math.copysign(1.7, z), 76, 2.2, 1, AMBER, GLOW)
    # The belt in its cover, brighter panels on it, and a drum at each end.
    m.tube((-68, high + 3.5, 0), (68, high + 3.5, 0), 6.4, PLATE, 8)
    for x in (-48, -16, 16, 48):
        m.tube((x - 5, high + 3.5, 0), (x + 5, high + 3.5, 0), 7.1, HULL if abs(x) > 20 else FRAME, 8)
    for s in (-1, 1):
        m.box(s * 66, low - 4, 0, 13, 24, 17, FRAME, cap_color=STEEL)
        m.box(s * 66, high + 8, 0, 3, 3, 3, RED, GLOW)
        # The trestle: four legs that spread down to the ground, tied together.
        for z in (-1, 1):
            m.tube((s * 46, low, z * 6), (s * 44, -70, z * 15), 2, STEEL, 4, 2.6)
            m.tube((s * 61, low, z * 6), (s * 72, -70, z * 15), 2, STEEL, 4, 2.6)
            m.tube((s * 46, 8, z * 8.6), (s * 64, 8, z * 8.6), 1.2, STEEL, 4)
            m.tube((s * 45.5, -28, z * 11.6), (s * 67.7, -28, z * 11.6), 1.2, STEEL, 4)
            m.tube((s * 46, 8, z * 8.6), (s * 61, low, z * 6), 1, STEEL, 4)
            m.tube((s * 45.5, -28, z * 11.6), (s * 64, 8, z * 8.6), 1, STEEL, 4)
        for x, y, z in ((46, 8, 8.6), (64, 8, 8.6)):
            m.tube((s * x, y, -z), (s * x, y, z), 1.2, STEEL, 4)
        m.box(s * 58, -74, 0, 40, 8, 38, DUST, top=.86, cap_color=ASH)


def moon_needle(m):
    """A needle of pale rock, with a lamp strapped to the side of the road."""
    rings = []
    for i, (y, r, x, z) in enumerate(((-70, 6.6, 7, 0), (-24, 5.6, 6.8, 1), (0, 5, 6.2, 0), (16, 5.4, 6.4, -1), (30, 3.7, 6.8, .5), (43, 4.1, 7.4, 1.5), (57, 2.3, 8.2, 3), (72, .1, 9.4, 4.5))):
        rings.append([Vector((min(max(p.x, .3), 13.7), p.y, p.z)) for p in m.ring(x, z, y, r, 6, i * .45, rough=.14)])
    stone(m, skin(m, rings), 1)
    m.box(1.4, 11, -1, 2.4, 6, 2.6, AMBER, GLOW)


def moon_marker(m):
    """A marker post in bands of near white and near black, with a light the length of its head."""
    bands = [(-70, 2.6), (0, 2.1), (5, 2), (10, 1.9), (15, 1.8), (20, 1.7), (25, 1.6), (34, 1.3)]
    m.lathe([(r, y) for y, r in bands], 4, [STEEL, HULL, COAL, HULL, COAL, HULL, COAL], 3, 0, turn=0)
    m.box(3, 34, 0, 3, 1.4, 4.4, FRAME)
    m.box(3, 35.4, 0, 2, 9, 3, CYAN, GLOW)
    m.box(3, 44.4, 0, 3, 1.4, 4.4, FRAME)


run("moon", [moon_drill, moon_arch, moon_crater, moon_wall, moon_spires, moon_domes, moon_lander, moon_panels, moon_dish, moon_boulders, moon_gate, moon_ore_bridge, moon_needle, moon_marker])
