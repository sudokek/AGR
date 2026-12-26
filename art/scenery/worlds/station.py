"""The space station kit: what floats beside a track that circles a station, with a planet
far below. There is no ground in this world, so every model is centred on its own origin
instead of standing on y = 0, but for the ones at the road at the end of this file. Made to read from 200 to 1,500 m away: large plain shapes,
few colours, light strips where they help.
  blender -b --factory-startup -P art/scenery/worlds/station.py -- <folder for the .glb> [<folder for pictures>]
Lit windows only show on walls that stand upright (see shaders/scenery.gdshader), so the
window walls here are upright while the model is: turn these models around y only.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit
from kit import *

# White and light grey metal, gold foil, blue solar cells, and the wall behind lit windows.
WHITE, PALE, GREY, DARK = "eef1f5", "cdd5e0", "97a2b4", "39414f"
FOIL, FOIL2 = "e2a93a", "b9811f"
SOLAR, SOLAR2 = "1a47ad", "2e6ee8"
GLASS = "17243f"
# Light strips and lamps, and the glow in an engine.
CYAN, AMBER, RED, GREEN, JET = "38e4ff", "ffb22e", "ff3848", "4dff8a", "8fd2ff"
X, Z = Vector((1, 0, 0)), Vector((0, 0, 1))


def floating(make):
    """Moves a finished model so that the middle of its box is its origin."""
    def made(m):
        make(m)
        low = Vector([min(v.co[i] for v in m.bm.verts) for i in range(3)])
        high = Vector([max(v.co[i] for v in m.bm.verts) for i in range(3)])
        for v in m.bm.verts:
            v.co -= (low + high) / 2
        print("MODEL %s moved by %s, box %s" % (make.__name__, tuple(round(-c, 1) for c in (low + high) / 2), tuple(round(c, 1) for c in high - low)))
    made.__name__ = make.__name__
    return made


class Part:
    """Everything made inside is turned, moved or made larger afterwards (never mirrored)."""
    def __init__(self, m, matrix):
        self.m, self.matrix = m, matrix

    def __enter__(self):
        self.before = set(self.m.bm.verts)

    def __exit__(self, *error):
        for v in self.m.bm.verts:
            if v not in self.before:
                v.co = self.matrix @ v.co


def square_to(axis):
    along = Vector(axis).normalized()
    side = along.cross(UP if abs(along.y) < .9 else X).normalized()
    return along, side, along.cross(side)


def spin(m, base, axis, profile, n, colors, kind=PLAIN, cap_color=None, cap_kind=PLAIN, turn=0.0, squash=1.0):
    """A lathe along any axis. profile: (radius, how far along the axis), first to last."""
    along, side, other = square_to(axis)
    base = Vector(base)
    m.shape([[base + along * d + (side * math.cos(a) + other * math.sin(a) * squash) * max(r, .01) for i in range(n) for a in [turn + math.tau * (i + .5) / n]] for r, d in profile], colors, kind, True, cap_color, cap_kind)


def slab(m, middle, ax, ay, az, color, kind=PLAIN, faces=None):
    """A box around a point, by its three half sizes as vectors. faces: {"x+": (color, kind)} for single sides."""
    middle, ax, ay, az = Vector(middle), Vector(ax), Vector(ay), Vector(az)
    v = {(i, j, k): m.bm.verts.new(middle + ax * i + ay * j + az * k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)}
    sides = {"x-": [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)], "x+": [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)],
             "y-": [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)], "y+": [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)],
             "z-": [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)], "z+": [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]}
    m.finish_faces([(m.bm.faces.new([v[c] for c in corners]),) + (faces or {}).get(key, (color, kind)) for key, corners in sides.items()])


def cube(m, middle, half, color, kind=GLOW):
    slab(m, middle, X * half, UP * half, Z * half, color, kind)


def sweep(m, frames, section, paint, cap=GREY):
    """A flat outline of (a, b) points pulled along frames of (origin, a's direction, b's direction).
    paint(stretch, side) gives the colour and kind of one face."""
    rows = [[m.bm.verts.new(o + u * a + v * b) for a, b in section] for o, u, v in frames]
    n, made = len(section), []
    for i in range(len(rows) - 1):
        for j in range(n):
            made.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])),) + tuple(paint(i, j)))
    made += [(m.bm.faces.new(rows[0]), cap, PLAIN), (m.bm.faces.new(rows[-1]), cap, PLAIN)]
    m.finish_faces(made)


def dish(m, at, to, r, light=RED):
    """A dish with its back at a point, looking along a direction: foil behind, white inside, a lamp on the feed."""
    at, to, k = Vector(at), Vector(to).normalized(), r / 22
    spin(m, at, to, [(1.5 * k, 0), (10 * k, 1.6 * k), (22 * k, 7.5 * k), (22 * k, 9 * k), (10 * k, 3.6 * k), (1.5 * k, 2.4 * k)], 12 if r > 12 else 8, [FOIL, FOIL, WHITE, WHITE, PALE], cap_color=GREY)
    m.tube(at + to * 2 * k, at + to * 17 * k, .5 + .6 * k, GREY, 4)
    cube(m, at + to * 18 * k, .7 + .9 * k, light)


def berth(m, at, to, lamp=GREEN):
    """A docking collar that starts at a point and reaches 9.5 m along a direction, with a lit ring."""
    spin(m, at, to, [(5, 0), (5, 5), (8, 6.5), (8, 9.5)], 8, [GREY, DARK, DARK], cap_color=DARK)
    spin(m, Vector(at) + Vector(to).normalized() * 6.8, to, [(9, 0), (9, 2)], 8, lamp, GLOW, cap_color=DARK)


# --- The landmark ------------------------------------------------------------
@floating
def hab_ring(m):
    """A slice of the great wheel: the hub, three spokes and 150 degrees of the ring people live
    in, with window walls on both sides and a light strip round the rim."""
    R, half, thick, steps = 200.0, 22.0, 15.0, 30
    first, last = math.radians(15), math.radians(165)
    def out(a): return Vector((math.cos(a), math.sin(a), 0))
    def along(a): return Vector((-math.sin(a), math.cos(a), 0))
    section = [(-half, thick), (-3, thick), (3, thick), (half, thick), (half, thick - 5), (half, 5 - thick), (half, -thick), (-half, -thick), (-half, 5 - thick), (-half, thick - 5)]

    def paint(i, j):
        hull = WHITE if i % 2 else PALE
        return [(hull, PLAIN), (CYAN, GLOW), (hull, PLAIN), (WHITE, PLAIN), (GLASS, WINDOWS), (WHITE, PLAIN), (GREY, PLAIN), (WHITE, PLAIN), (GLASS, WINDOWS), (WHITE, PLAIN)][j]
    sweep(m, [(out(a) * R, Z, out(a)) for i in range(steps + 1) for a in [first + (last - first) * i / steps]], section, paint)
    # Where the slice is cut: a foil collar and a green lamp bar on each end.
    for a, s in ((first, -1), (last, 1)):
        slab(m, out(a) * R + along(a) * s * 5, along(a) * s * 6, Z * (half - 5), out(a) * (thick - 4), FOIL, faces={"x+": (DARK, PLAIN)})
        slab(m, out(a) * R + along(a) * s * 11.4, along(a) * s * .6, Z * (half - 9), out(a) * 2, GREEN, GLOW)
    # Spokes, each in a collar round the ring, with an amber bar on the rim.
    for a in (math.radians(40), math.radians(90), math.radians(140)):
        slab(m, out(a) * R, along(a) * 9, Z * (half + 3), out(a) * (thick + 3), GREY)
        slab(m, out(a) * (R + thick + 3.5), along(a) * 2.4, Z * (half + 3.6), out(a) * .9, AMBER, GLOW)
        m.tube(out(a) * 30, out(a) * (R - thick - 2), 13, WHITE, 6, 8.5)
        m.tube(out(a) * 92, out(a) * 124, 13.4, GREY, 6, 12)
    # A walkway between the spokes, half way out.
    hexagon = [(math.cos(math.tau * i / 6) * 5, math.sin(math.tau * i / 6) * 5) for i in range(6)]
    sweep(m, [(out(a) * 108, Z, out(a)) for i in range(21) for a in [math.radians(40 + 5 * i)]], hexagon, lambda i, j: (PALE if i % 2 else GREY, PLAIN))
    # The hub, with a light band and a lit ring round each port.
    spin(m, (0, 0, -44), Z, [(15, 0), (15, 8), (34, 13), (34, 75), (15, 80), (15, 88)], 12, [DARK, GREY, WHITE, GREY, DARK], cap_color=DARK)
    spin(m, (0, 0, -2.5), Z, [(35.4, 0), (35.4, 5)], 12, CYAN, GLOW, cap_color=DARK)
    for z in (-45, 43.5):
        spin(m, (0, 0, z), Z, [(17, 0), (17, 1.5)], 12, AMBER, GLOW, cap_color=DARK)


# --- Middle-sized ------------------------------------------------------------
@floating
def control_tower(m):
    """A spindle with a wide cab of windows near the top, offices half way, foil fins and a tank below."""
    with Part(m, Matrix.Scale(.87, 4)):
        m.lathe([(.6, -84), (3, -66), (10, -62), (13, -50), (10, -40), (6, -36), (6, -6), (11, -3), (11, 19), (6, 22), (6, 32), (25, 44), (31, 58), (32.5, 60.5), (27, 63), (11, 68), (13.5, 78), (4, 82), (1.2, 84), (.5, 104)], 12,
                [GREY, GREY, FOIL, FOIL2, GREY, WHITE, GREY, GLASS, GREY, WHITE, WHITE, GLASS, CYAN, WHITE, GREY, GLASS, WHITE, GREY, GREY],
                kind=[PLAIN] * 7 + [WINDOWS, PLAIN, PLAIN, PLAIN, WINDOWS, GLOW, PLAIN, PLAIN, WINDOWS, PLAIN, PLAIN, PLAIN], cap_color=GREY)
        m.lathe([(14.4, -51.2), (14.4, -48.8)], 12, AMBER, kind=GLOW, cap_color=DARK)
        for i in range(3):
            a = math.tau * i / 3 + .4
            way = Vector((math.cos(a), 0, math.sin(a)))
            slab(m, way * 15 + UP * -22, way * 10, UP * 11, way.cross(UP) * .5, FOIL)
        dish(m, (17, 65.5, 4), (.5, .8, .2), 9)
        cube(m, (0, 105, 0), 1.6, RED)


@floating
def solar_wings(m):
    """Two wings of solar cells on a core wrapped in foil, each wing turned a little the other way."""
    spin(m, (0, -17, 0), UP, [(3, 0), (7.5, 4), (7.5, 30), (3, 34)], 8, [GREY, FOIL, GREY])
    spin(m, (0, -2, 0), UP, [(8.7, 0), (8.7, 4)], 8, WHITE)
    for s in (-1, 1):
        with Part(m, Matrix.Rotation(s * math.radians(24), 4, "X")):
            m.tube((s * 6, 0, 0), (s * 55, 0, 0), 1.4, GREY, 4)
            for i in range(4):
                for up in (-1, 1):
                    blue = SOLAR if (i + (up > 0)) % 2 else SOLAR2
                    slab(m, (s * (13.5 + i * 11.6), up * 10.2, 0), X * 5.4, UP * 9, Z * .5, WHITE, faces={"z+": (blue, PLAIN), "z-": (blue, PLAIN)})
            cube(m, (s * 56.5, 0, 0), 1.6, RED if s < 0 else GREEN)


@floating
def dock_arm(m):
    """A boom from the station, cut off at its root, with one empty berth and a freighter held by its side at the end."""
    spin(m, (-58, 0, 0), X, [(11, 0), (11, 8), (7, 12), (7, 16)], 8, [WHITE, GREY, FOIL], cap_color=DARK)
    spin(m, (-55, 0, 0), X, [(12.2, 0), (12.2, 2.6)], 8, AMBER, GLOW, cap_color=DARK)
    sweep(m, [(X * x, UP, Z) for x in (-44, -24, -4, 16)], [(-4.2, -4.2), (4.2, -4.2), (4.2, 4.2), (-4.2, 4.2)], lambda i, j: ((WHITE, PALE, WHITE)[i], PLAIN))
    for y in (-1, 1):
        slab(m, (-14, y * 4.5, 0), X * 28, UP * .5, Z * 1.1, CYAN, GLOW)
    berth(m, (-14, 0, -4), -Z)
    spin(m, (18, 0, -7), Z, [(6.5, 0), (6.5, 14)], 8, GREY, cap_color=FOIL)
    berth(m, (22, 0, 0), X)
    # The freighter, nose to -z.
    x = 31.5 + 10.9
    spin(m, (x, 0, -52), Z, [(1.5, 0), (7, 10), (12, 26), (12, 46), (12, 50), (12, 70), (9.5, 84), (8, 92)], 8, [WHITE, WHITE, FOIL, WHITE, FOIL, WHITE, GREY], squash=.7, cap_color=DARK)
    slab(m, (x, 8.6, -31), X * 5, UP * 2.6, Z * 8, WHITE, faces={"z-": (CYAN, SOFT), "x-": (CYAN, SOFT), "x+": (CYAN, SOFT)})
    for s in (-1, 1):
        spin(m, (x + s * 5, 0, 38), Z, [(3.4, 0), (3.4, 3), (5.2, 10)], 6, DARK, cap_color=JET, cap_kind=SOFT)
        slab(m, (x + s * 15.5, 0, 26), X * 6, UP * .7, Z * 8, GREY)
        cube(m, (x + s * 22.6, 0, 26), 1.6, RED if s < 0 else GREEN)
    slab(m, (x, 12.5, 28), X * .7, UP * 6, Z * 8, WHITE)


@floating
def truss_beam(m):
    """A long three-sided truss with a foil pipe through it, two modules on it, a light strip along the top and a lamp on each end."""
    n, bay, r = 8, 15.0, 7.5
    def corner(i, k): return Vector(((i - n / 2) * bay, math.sin(math.tau * k / 3 + math.pi / 2) * r, math.cos(math.tau * k / 3 + math.pi / 2) * r))
    for k in range(3):
        m.tube(corner(0, k), corner(n, k), 1.2, WHITE, 4)
        for i in range(n + 1):
            m.tube(corner(i, k), corner(i, (k + 1) % 3), .8, PALE, 3)
        for i in range(n):
            a, b = (i, i + 1) if (i + k) % 2 else (i + 1, i)
            m.tube(corner(a, k), corner(b, (k + 1) % 3), .8, GREY, 3)
    reach = n / 2 * bay
    m.tube((-reach, 0, 0), (reach, 0, 0), 2.6, FOIL, 6)
    slab(m, (0, r + 2, 0), X * (reach - 2), UP * .6, Z * .9, CYAN, GLOW)
    slab(m, (-22.5, 0, 0), X * 6.5, UP * 9, Z * 9, FOIL)
    slab(m, (30, 0, 0), X * 6.5, UP * 9, Z * 9, PALE, faces={"z+": (GLASS, WINDOWS), "z-": (GLASS, WINDOWS)})
    for s in (-1, 1):
        spin(m, (s * reach, 0, 0), X * s, [(9.5, 0), (9.5, 6)], 6, WHITE, cap_color=GREY)
        spin(m, (s * (reach + 5), 0, 0), X * s, [(5, 0), (5, 2)], 6, AMBER, GLOW, cap_color=AMBER, cap_kind=GLOW)


@floating
def dish_array(m):
    """One large dish and two small ones on a foil node, with three whip aerials below."""
    spin(m, (0, -8, 0), UP, [(4, 0), (8, 3), (8, 13), (4, 16)], 8, [GREY, FOIL, GREY])
    spin(m, (0, -1, 0), UP, [(9.1, 0), (9.1, 2)], 8, AMBER, GLOW, cap_color=DARK)
    m.tube((0, 6, 0), (0, 27, 0), 1.6, WHITE, 6)
    cube(m, (0, 27, 0), 2.8, GREY, PLAIN)
    dish(m, (0, 28, 0), (.55, .8, .25), 22)
    for end, to in (((-26, -3, 4), (-.8, .25, -.55)), ((24, -6, -6), (.5, -.45, .75))):
        m.tube(Vector(end) * .25, end, 1.0, WHITE, 4)
        dish(m, end, to, 10, AMBER)
    for start, end, lamp in (((0, -8, 0), (0, -38, 0), RED), ((-3, -6, 3), (-15, -32, 13), AMBER), ((3, -6, -3), (13, -34, -11), AMBER)):
        m.tube(start, end, 1.0, WHITE, 4, .35)
        cube(m, end, 1.3, lamp)


# --- Small, to scatter in numbers --------------------------------------------
@floating
def fuel_cluster(m):
    """Four fuel tanks strapped round a spine, with a foil ball tank on top."""
    for i, c in enumerate((WHITE, FOIL, WHITE, PALE)):
        a = math.tau * (i + .5) / 4
        spin(m, (math.cos(a) * 6.6, -10, math.sin(a) * 6.6), UP, [(2, 0), (4.6, 3), (4.6, 17), (2, 20)], 8, [GREY, c, GREY])
    m.tube((0, -12, 0), (0, 12, 0), 1.6, GREY, 4)
    for y in (-5, 5):
        slab(m, (0, y, 0), X * 9.6, UP * .7, Z * 9.6, GREY)
    m.rock(0, 13, 0, 4, 4, 4, FOIL, None, 2, 0)
    cube(m, (0, -12.6, 0), 1.4, RED)


@floating
def cargo_net(m):
    """Seven containers bundled in a net bag, with a lamp on its tether."""
    colors = [WHITE, FOIL, SOLAR2, PALE, GREY, WHITE, FOIL2]
    for n, (i, j, k) in enumerate([(i, j, k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)][:7]):
        turn = Matrix.Rotation(m.rng.uniform(-.3, .3), 3, "Y") @ Matrix.Rotation(m.rng.uniform(-.25, .25), 3, "X")
        middle = Vector((i * 3.35 + m.rng.uniform(-.6, .6), j * 2.05 + m.rng.uniform(-.4, .4), k * 2.05 + m.rng.uniform(-.4, .4)))
        slab(m, middle, turn @ (X * 3.2), turn @ (UP * 1.9), turn @ (Z * 1.9), colors[n])
    ball = bmesh.new()
    bmesh.ops.create_icosphere(ball, subdivisions=1, radius=11)
    knots = {v: Vector((v.co.x, v.co.z if v.co.z < 10 else 14, v.co.y)) for v in ball.verts}
    for e in ball.edges:
        m.tube(knots[e.verts[0]], knots[e.verts[1]], .4, FOIL, 3)
    ball.free()
    m.tube((0, 14, 0), (0, 17.5, 0), .5, GREY, 3)
    cube(m, (0, 17.7, 0), 1.3, AMBER)


@floating
def tug(m):
    """A small tug, nose to -z: a glass nose, a foil tank, two engines, a pod each side, a push plate in front."""
    def rect(z, w, h, y=0.0): return [Vector((-w, y - h, z)), Vector((w, y - h, z)), Vector((w, y + h, z)), Vector((-w, y + h, z))]
    m.shape([rect(-12, 2.0, 1.2, .6), rect(-7, 4.4, 3.2), rect(-1, 4.6, 3.4), rect(1, 3.0, 2.4)], [CYAN, WHITE, GREY], [SOFT, PLAIN, PLAIN], cap_color=DARK)
    spin(m, (0, 0, 0), Z, [(2.4, 0), (3.8, 1.5), (3.8, 6.5), (2.4, 8)], 8, FOIL)
    slab(m, (0, 0, 10), X * 5.2, UP * 3.2, Z * 2.6, GREY)
    for s in (-1, 1):
        spin(m, (s * 2.6, 0, 12), Z, [(1.6, 0), (2.4, 3.4)], 6, DARK, cap_color=JET, cap_kind=GLOW)
        slab(m, (s * 5.8, 0, 6), X * 1.8, UP * .6, Z * 2.2, GREY)
        spin(m, (s * 8.2, 0, 1.2), Z, [(1.2, 0), (2, 1.6), (2, 8), (1.3, 9.6)], 6, WHITE, cap_color=DARK)
        cube(m, (s * 8.2, 0, .6), .9, RED if s < 0 else GREEN)
        m.tube((s * 3, -2.4, -6), (s * 4.2, -3.2, -13.5), .7, GREY, 4)
    slab(m, (0, -3.2, -14), X * 6, UP * 1.8, Z * .8, GREY, faces={"z-": (FOIL, PLAIN)})
    m.tube((0, 3, 2), (0, 7, 2), .35, GREY, 4)
    cube(m, (0, 7.6, 2), 1.0, AMBER)


# --- Round the road and at the wall ------------------------------------------
# True size and not centred, placed by the road: x = 0 is its middle, y = 0 its surface, z
# runs along it. Nothing comes nearer than x = 38 between y = -14 and y = 30. The edge models
# lie at x = 0 to 14 and are bolted to the road, so their feet end at y = -8.
def hoop(m, middle, n, turn, section, paint):
    """A closed ring of n flat stretches round z. section: (distance from the middle to a flat
    side, z). paint(stretch, side) gives the colour and kind of one face."""
    corner = 1 / math.cos(math.pi / n)
    rows = [[m.bm.verts.new((math.cos(a) * r * corner, middle + math.sin(a) * r * corner, z)) for r, z in section] for i in range(n) for a in [turn + math.tau * i / n]]
    k = len(section)
    m.finish_faces([(m.bm.faces.new((rows[i][j], rows[i][(j + 1) % k], rows[(i + 1) % n][(j + 1) % k], rows[(i + 1) % n][j])),) + tuple(paint(i, j)) for i in range(n) for j in range(k)])


def road_ring(m):
    """A ring of the station that the road runs through: windows on both faces, a light strip
    round the opening, foil collars, and a cradle under the road."""
    y, n = 8, 16
    section = [(47, -9), (47, 9), (49, 11), (51, 11), (60, 11), (63, 8), (63, -8), (60, -11), (51, -11), (49, -11)]
    def paint(i, j):
        hull = WHITE if i % 2 else PALE
        return [(GREY, PLAIN), (CYAN, GLOW), (hull, PLAIN), (GLASS, WINDOWS), (hull, PLAIN), (hull, PLAIN), (hull, PLAIN), (GLASS, WINDOWS), (hull, PLAIN), (CYAN, GLOW)][j]
    hoop(m, y, n, math.pi / n, section, paint)
    for i in range(8):
        a = math.tau * i / 8
        out, along = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        big = i % 2 == 0
        slab(m, UP * y + out * 56.5, along * (6 if big else 3.5), Z * 13, out * 8.4, FOIL if big else GREY)
        for z in (-1, 1):
            slab(m, UP * y + out * 56.5 + Z * 13.4 * z, along * (1.6 if big else 1), Z * .6, out * 6, AMBER if big else RED, GLOW)
    # The cradle that carries the road.
    slab(m, (0, -18, 0), X * 27, UP * 2.6, Z * 7, GREY)
    for s in (-1, 1):
        m.tube((s * 20, -19, 0), (s * 24, -36, 0), 3, WHITE, 6)
        slab(m, (s * 27.4, -18, 0), X * .6, UP * 1.6, Z * 6, GREEN if s > 0 else RED, GLOW)


def truss_gate(m):
    """An open six-sided truss round the road, with a lamp bar along each of its inner edges
    and a blue panel on two sides."""
    y = 8
    def at(i, r, z, f=0.0):
        a, b = [Vector((math.cos(t), math.sin(t), 0)) * r / math.cos(math.pi / 6) for t in (math.tau * i / 6, math.tau * (i + 1) / 6)]
        return UP * y + a.lerp(b, f) + Z * z
    chords = ((51, -8), (51, 8), (63, 0))
    for i in range(6):
        for r, z in chords:
            m.tube(at(i, r, z), at(i, r, z, 1), 1.5, WHITE, 4)
        for c, (a, b) in enumerate((((51, -8), (63, 0)), ((51, 8), (63, 0)), ((51, -8), (51, 8)))):
            for k in range(3):
                p, q = (a, b) if (k + c) % 2 else (b, a)
                m.tube(at(i, *p, k / 3), at(i, *q, (k + 1) / 3), .9, PALE if c < 2 else GREY, 3)
        for z in (-1, 1):
            p, q = at(i, 51, z * 9.7, .22), at(i, 51, z * 9.7, .78)
            slab(m, (p + q) / 2, (q - p) / 2, (p - UP * y + q - UP * y).normalized() * .8, Z * .7, AMBER if i in (1, 4) else CYAN, GLOW)
        corner = at(i, 57, 0)
        cube(m, corner, 5.4, FOIL, PLAIN)
    slab(m, (0, -21.5, 0), X * 25, UP * 2.2, Z * 6, GREY)
    for s in (-1, 1):
        m.tube((s * 18, -22, 0), (s * 20, -44, 0), 2.4, WHITE, 4)


def light_mast(m):
    """A slim mast with a light strip down the side of the road, a foil collar and a red lamp."""
    slab(m, (4.4, -4.5, 0), X * 4.2, UP * 3.5, Z * 3.4, GREY)
    m.lathe([(2.6, -2), (2.2, 8), (1.3, 50)], 4, WHITE, 4.4, 0, turn=0)
    slab(m, (2.5, 23, 0), X * .8, UP * 17 + X * .32, Z * 1.1, CYAN, GLOW)
    slab(m, (4.4, 5, 0), X * 2.9, UP * 1.6, Z * 2.9, FOIL)
    slab(m, (4.4, 42, 0), X * 2.4, UP * 1.2, Z * 2.4, FOIL)
    cube(m, (4.4, 51, 0), 1.5, RED)


def solar_fin(m):
    """A fin of solar cells across the way the ships go, so that each one flashes past flat on."""
    slab(m, (4, -4.5, 0), X * 3.8, UP * 3.5, Z * 2.8, FOIL)
    m.lathe([(1.9, -1), (1.7, 40)], 4, WHITE, 3, 0)
    for k, y in enumerate((11, 20.6, 30.2)):
        blue = SOLAR2 if k % 2 else SOLAR
        slab(m, (8.6, y, 0), X * 4.9, UP * 4.3, Z * .7, WHITE, faces={"z+": (blue, PLAIN), "z-": (blue, PLAIN)})
    slab(m, (7.4, 36.4, 0), X * 6.2, UP * .9, Z * 1.2, AMBER, GLOW)


def each_picture(kind, sizes, folder):
    """kit.py puts the rows of its picture of each model so close behind one another that with
    more than four models they hide each other. This makes that picture again, with room
    between the rows and the labels turned to the camera."""
    scene = bpy.context.scene
    camera, tilt, cell, cols = scene.camera, math.radians(68), 100.0, 3
    for made in list(scene.objects):
        if made.type == "MESH" and made.name not in sizes and made.data.materials[0].name.startswith(("Road", "Ship")):
            bpy.data.objects.remove(made)
    names = sorted(sizes, key=lambda n: -max(sizes[n][1:4]))
    rows = math.ceil(len(names) / cols)
    high = cols * cell * 1.02 * 9 / 16 * .97 / rows
    step = high / math.cos(tilt)
    for i, name in enumerate(names):
        triangles, w, h, d, low = sizes[name]
        k = min(cell * .88 / w, (high - 10) / (h * math.sin(tilt) + d * math.cos(tilt)))
        x, y = (i % cols) * cell, -(i // cols) * step
        bpy.data.objects[name].scale, bpy.data.objects[name].location = (k, k, k), (x, y + d * k / 2, 0)
        kit._label("%s  %.0f m tall  %.0f m wide  %d tris" % (name, h, w, triangles), x, y - 16, 3.6)
        bpy.context.object.rotation_euler = (tilt, 0, 0)
    middle = (high - 10 - (rows - 1) * high - 6) / 2 / math.cos(tilt)
    camera.location = ((cols - 1) * cell / 2, middle - math.sin(tilt) * 3000, math.cos(tilt) * 3000)
    camera.rotation_euler, camera.data.ortho_scale = (tilt, 0, 0), cols * cell * 1.02
    scene.render.filepath = os.path.join(folder, kind + "_each.png")
    bpy.ops.render.render(write_still=True)


def standing_pictures(kind, sizes, folder, made=kit.pictures):
    """The pictures show things on a floor. These models are centred on their origin, so for
    the pictures only (the .glb is saved before this) each one is lifted to stand on it."""
    lifted = {}
    for name, (triangles, w, h, d, low) in sizes.items():
        for v in bpy.data.objects[name].data.vertices:
            v.co.z -= low
        lifted[name] = (triangles, w, h - low, d, 0.0)
    made(kind, lifted, folder, sky="070a14", ground="262b36")
    each_picture(kind, lifted, folder)


kit.pictures = standing_pictures
run("station", [hab_ring, control_tower, solar_wings, dock_arm, truss_beam, dish_array, fuel_cluster, cargo_net, tug, road_ring, truss_gate, light_mast, solar_fin])
