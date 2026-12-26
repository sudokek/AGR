"""The small creatures: one herd or flock animal for each world, the locals of three worlds,
what they throw, and the perches they stand on, as assets/scenery/small.glb. No window:
  blender -b --factory-startup -P art/scenery/creatures/small.py -- <folder for the .glb> [<folder for pictures>]
Axes and moving parts are in BRIEF.md. Animals and locals look to -z. It also writes
small.json: where the parts of each one are joined on, measured from what was built.
With a folder for pictures it adds small_looks_*.png: each one on the colour of its world's
ground, from the front, from the side, and with its parts moved as creature.gdshader does.
"""
import json, os, sys
import numpy
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
FACTS = {}


# ---------------------------------------------------------------- tools

def skin(m, rings, paint, ends=(None, None)):
    """Rings skinned together, like Model.shape, but a ring of one point is a tip, and paint
    is a colour, a (colour, kind), a list with one for each band, or paint(band, middle of the face)."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, faces = max(len(r) for r in rows), []
    def look(i, verts):
        got = paint(i, sum((v.co for v in verts), Vector()) / len(verts)) if callable(paint) else paint[i] if isinstance(paint, list) else paint
        return got if isinstance(got, tuple) else (got, PLAIN)
    for i in range(len(rows) - 1):
        a, b = rows[i], rows[i + 1]
        for j in range(n):
            k = (j + 1) % n
            verts = (a[0], b[k], b[j]) if len(a) == 1 else (a[j], a[k], b[0]) if len(b) == 1 else (a[j], a[k], b[k], b[j])
            faces.append((m.bm.faces.new(verts),) + look(i, verts))
    for row, band, end in ((rows[0], 0, ends[0]), (rows[-1], len(rows) - 2, ends[1])):
        if len(row) > 1:
            got = end or look(band, row)
            faces.append((m.bm.faces.new(row),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    m.finish_faces(faces)


def hoop(z, y, rx, ry, n=6, x=0.0):
    """A ring that stands upright across z, with a corner on top. For bodies that lie along z."""
    return [Vector((x + math.sin(a) * rx, y + math.cos(a) * ry, z)) for i in range(n) for a in [math.tau * i / n]]


def disc(y, rx, rz, n=8, x=0.0, z=0.0, turn=0.0, tilt=0.0):
    """A level ring at a height. tilt: how much higher it is on the +x side."""
    return [Vector((x + math.cos(a) * rx, y + math.cos(a) * tilt, z + math.sin(a) * rz)) for i in range(n) for a in [turn + math.tau * (i + .5) / n]]


def limb(m, points, radii, paint, n=4, ends=(None, None), squash=1.0):
    """One tube through the points without seams where it bends. A radius of 0 is a tip."""
    points = [Vector(p) for p in points]
    rings, side = [], None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized() if side is None else (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a) * squash) * radii[i] for j in range(n) for a in [math.tau * (j + .5) / n]] if radii[i] else [p])
    skin(m, rings, paint, ends)


def leaf(m, outline, thick, paint, under=None, lift=0.0):
    """A thin fin, wing or leaf: an outline with a ridge in the middle on both sides.
    paint: one look, or a list with one for each edge. lift moves the middle up."""
    points = [Vector(p) for p in outline]
    n, middle, across = len(points), sum(points, Vector()) / len(points), Vector()
    for i in range(n):
        across += (points[i] - middle).cross(points[(i + 1) % n] - middle)
    across.normalize()
    if across.y < 0:
        across.negate()
    rim = [m.bm.verts.new(p) for p in points]
    faces = []
    for sign, look in ((1, paint), (-1, under or paint)):
        top = m.bm.verts.new(middle + across * (thick * sign / 2 + lift))
        for i in range(n):
            got = look[i % len(look)] if isinstance(look, list) else look
            faces.append((m.bm.faces.new((rim[i], rim[(i + 1) % n], top)),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    m.finish_faces(faces)


def gem(m, p, rx, ry, rz, paint):
    x, y, z = p
    skin(m, [[Vector((x, y - ry, z))], [Vector((x + rx, y, z)), Vector((x, y, z + rz)), Vector((x - rx, y, z)), Vector((x, y, z - rz))], [Vector((x, y + ry, z))]], paint)


def stud(m, p, d, r, deep, side, front, n=6, narrow=.75):
    """A short round knob that looks along d, for eyes and lenses."""
    p, d = Vector(p), Vector(d).normalized()
    a = d.cross(UP if abs(d.y) < .9 else Vector((1, 0, 0))).normalized()
    b = a.cross(d)
    skin(m, [[at + (a * math.cos(t) + b * math.sin(t)) * k for i in range(n) for t in [math.tau * i / n]] for at, k in ((p, r), (p + d * deep, r * narrow))], side, (side, front))


def hand(m, p, d, r, paint, spread=(1, 0, 0)):
    """A palm with three thick fingers that point along d."""
    p, d, w = Vector(p), Vector(d).normalized(), Vector(spread)
    gem(m, p + d * r * .3, r, r, r, paint)
    for s in (-1, 0, 1):
        limb(m, [p + d * r * .4 + w * s * r * .5, p + d * r * (2.3 - abs(s) * .4) + w * s * r * 1.25], [r * .5, 0], paint, 3)


def grow(m, k, **facts):
    """Makes the whole model k times as large, and keeps its facts, enlarged as well."""
    for v in m.bm.verts:
        v.co *= k
    FACTS[m.name] = {key: [round(x * k, 2) for x in f] if isinstance(f, (list, tuple)) else round(f * k, 2) for key, f in facts.items()}


# ---------------------------------------------------------------- small animals

def reef_small(m):
    """A tall banded fish: orange and pearl against the teal sea bed."""
    ORANGE, AMBER, PEARL, PURPLE, AQUA = "ff7a2a", "ffc24a", "f2fbff", "5a22a8", "6affea"
    m.part = .7
    skin(m, [[Vector((0, -.1, -3.1))], hoop(-2.0, 0, .55, .95), hoop(-.9, .05, .85, 1.5), hoop(.5, .05, .7, 1.3), hoop(1.7, 0, .26, .5)], [(ORANGE, SOFT), (PEARL, SOFT), (ORANGE, SOFT), PURPLE])
    leaf(m, [(0, 0, 1.4), (0, 1.9, 3.3), (0, 0, 2.5), (0, -1.9, 3.3)], .3, [(AMBER, SOFT)])
    leaf(m, [(0, 1.3, -1.3), (0, 3.1, .9), (0, 1.0, 1.0)], .25, [(AMBER, SOFT)])
    leaf(m, [(0, -1.3, -.8), (0, -2.6, 1.2), (0, -1.0, .9)], .25, [(AMBER, SOFT)])
    for s in (-1, 1):
        leaf(m, [(s * .7, -.1, -1.0), (s * 1.8, -.7, .4), (s * .7, -.6, .1)], .15, PURPLE)
        stud(m, (s * .4, .3, -1.95), (s, .1, -.35), .42, .28, PEARL, (AQUA, GLOW), 5)
    grow(m, 1.0, tail=-1.6)


def swamp_small(m):
    """A pale round hopper on two huge folded legs, with two eyes like lamps."""
    PALE, PALE2, DARK, YELLOW, SICK = "dfe6ae", "b4b98a", "3b2d1f", "e8d86a", "c6f23e"
    skin(m, [[Vector((0, 2.6, -2.5))], hoop(-1.6, 2.9, 1.3, 1.15), hoop(-.1, 3.1, 1.85, 1.75), hoop(1.4, 2.9, 1.3, 1.2), [Vector((0, 2.7, 2.4))]],
         lambda i, p: (YELLOW, SOFT) if p.y > 3.7 else (PALE, SOFT))
    for s, part in ((-1, .1), (1, .2)):
        m.part = part
        limb(m, [(s * 1.0, 2.7, .3), (s * 2.3, 4.0, 2.0), (s * 2.3, .8, 1.3), (s * 2.3, .25, -.2)], [.95, .72, .42, .36], [YELLOW, YELLOW, PALE2], 5)
        leaf(m, [(s * 2.3, .2, .6), (s * 1.3, .1, -2.0), (s * 2.3, .1, -2.6), (s * 3.3, .1, -2.0)], .45, YELLOW)
    for s, part in ((-1, .3), (1, .4)):
        m.part = part
        limb(m, [(s * .7, 2.5, -1.1), (s * 1.0, 1.2, -2.0)], [.3, .16], PALE2, 3)
    m.part = .7
    limb(m, [(0, 2.8, 1.6), (0, 3.4, 3.4), (0, 5.0, 4.3)], [.32, .2, .12], PALE2, 3)
    gem(m, (0, 5.3, 4.4), .45, .75, .45, (SICK, GLOW))
    m.part = 0
    for s in (-1, 1):
        stud(m, (s * .85, 4.2, -.9), (s * .5, .2, -1), 1.05, .75, PALE2, (SICK, GLOW), 6, .92)
        limb(m, [(s * 1.17, 4.33, -1.5), (s * 1.27, 4.37, -1.76)], [.38, .34], DARK, 4)
    grow(m, 1.0, hip=2.7, tail=1.6)


def gorge_small(m):
    """A pale, thickset climber whose horns sweep out wide and glow like the lamps there."""
    PALE, SHADE, TEAL, LAMP, DARK = "f2fdff", "d2cbe0", "25c4a8", "ffb04a", "2a2438"
    skin(m, [hoop(-2.1, 3.9, .95, 1.05), hoop(-1.0, 4.0, 1.35, 1.55), hoop(.9, 3.6, 1.2, 1.25), hoop(2.2, 3.5, .8, .85)], lambda i, p: (TEAL, SOFT) if p.y > 4.3 else (PALE, SOFT))
    for x, z, part in ((-1, -1.35, .1), (1, 1.5, .2), (1, -1.35, .3), (-1, 1.5, .4)):
        m.part = part
        limb(m, [(x * .75, 3.7, z), (x * .95, 1.7, z + .25), (x * .9, 0, z)], [.62, .36, .42], [PALE, DARK], 4)
    m.part = .6
    limb(m, [(0, 4.0, -1.5), (0, 5.4, -2.7)], [.95, .7], (PALE, SOFT), 5)
    skin(m, [hoop(-2.2, 5.6, .75, .75, 5), hoop(-3.2, 5.5, .7, .7, 5), hoop(-4.4, 5.0, .4, .4, 5)], [PALE, SHADE], (None, DARK))
    for s in (-1, 1):
        limb(m, [(s * .35, 5.9, -2.6), (s * 1.6, 7.1, -2.4), (s * 2.7, 7.0, -1.3), (s * 2.9, 5.9, -.5)], [.42, .4, .3, 0], (LAMP, SOFT), 4)
        gem(m, (s * .66, 5.75, -3.1), .16, .24, .3, (LAMP, GLOW))
    m.part = .7
    leaf(m, [(0, 4.1, 1.9), (0, 4.6, 3.3), (0, 3.6, 2.5)], .3, TEAL)
    grow(m, 1.0, hip=3.7, neck=(4.0, -1.5), tail=1.9)


def volcano_small(m):
    """A black flyer whose belly glows like lava, with a glowing web between the wing bones."""
    BLACK, ASH, RED, LAVA, HOT, EMBER = "2d2a34", "56515b", "7e3324", "ff6814", "ffc23c", "d9300a"
    skin(m, [[Vector((0, .1, -3.2))], hoop(-2.2, .1, .6, .6), hoop(-.7, 0, 1.05, 1.1), hoop(1.0, 0, .75, .75), [Vector((0, .1, 2.4))]], lambda i, p: (HOT, GLOW) if p.y < .02 and i else BLACK)
    for s in (-1, 1):
        limb(m, [(s * .3, .5, -2.1), (s * .85, 1.8, -1.2)], [.26, 0], ASH, 3)
        gem(m, (s * .47, .25, -2.4), .16, .18, .28, (HOT, GLOW))
        m.part = .5
        web, bone = (LAVA, SOFT), RED
        leaf(m, [(s * .3, .3, -1.4), (s * 2.6, 1.3, -2.0), (s * 2.7, .9, 1.9), (s * 1.6, .5, .9), (s * .3, .1, 1.4)], .3, [bone, web, web, web, bone])
        leaf(m, [(s * 2.6, 1.3, -2.0), (s * 5.2, 1.7, .7), (s * 3.7, 1.1, .4), (s * 2.7, .9, 1.9)], .22, [bone, web, web, web])
        m.part = 0
    m.part = .7
    limb(m, [(0, .1, 1.6), (0, .1, 3.6)], [.25, .1], BLACK, 3)
    leaf(m, [(0, .1, 3.2), (-.75, .1, 4.2), (0, .1, 4.8), (.75, .1, 4.2)], .25, (EMBER, GLOW))
    grow(m, 1.0, wing=.3, tail=1.4)


def dunes_small(m):
    """A two-legged runner in rust, with a turquoise crest as tall as its neck."""
    RUST, DARK, TURQ, PAINT, DEEP, CREAM = "ab5230", "783a28", "3ff2de", "20a89c", "176f6b", "f7eed6"
    skin(m, [hoop(-1.4, 4.2, .6, .7), hoop(-.3, 4.0, 1.1, 1.15), hoop(1.2, 4.0, .85, .85), [Vector((0, 4.5, 2.3))]], lambda i, p: DARK if p.y > 4.5 else RUST, (DARK, None))
    for s, part in ((-1, .1), (1, .3)):
        m.part = part
        limb(m, [(s * .6, 4.0, .3), (s * .8, 2.3, 1.1), (s * .8, .3, .1)], [.65, .3, .22], [RUST, DARK], 4)
        leaf(m, [(s * .8, .35, .6), (s * .25, .1, -1.1), (s * .8, .15, -1.5), (s * 1.35, .1, -1.1)], .4, DARK)
    m.part = .5
    for s in (-1, 1):
        leaf(m, [(s * .8, 4.6, -.7), (s * 1.8, 4.4, 1.4), (s * .9, 3.6, .8)], .35, PAINT)
    m.part = .6
    limb(m, [(0, 4.0, -1.0), (0, 5.4, -2.0), (0, 6.6, -2.0)], [.6, .38, .36], [RUST, CREAM], 5)
    skin(m, [[Vector((0, 6.4, -4.4))], hoop(-2.8, 6.7, .5, .55, 5), hoop(-1.7, 6.8, .4, .45, 5)], [CREAM, RUST])
    leaf(m, [(0, 7.0, -2.9), (0, 9.2, -2.7), (0, 9.0, -1.6), (0, 9.4, -.4), (0, 8.2, -.2), (0, 8.0, 1.0), (0, 6.7, -1.5)], .5, [PAINT, (TURQ, GLOW), (TURQ, GLOW), (TURQ, GLOW), (TURQ, GLOW), PAINT, PAINT])
    for s in (-1, 1):
        gem(m, (s * .42, 6.85, -2.7), .16, .22, .26, (TURQ, GLOW))
    m.part = .7
    leaf(m, [(0, 4.4, 1.5), (0, 6.2, 3.1), (0, 5.2, 3.5), (0, 4.3, 3.4)], .5, [PAINT, (TURQ, SOFT), PAINT, PAINT])
    grow(m, .85, hip=4.0, neck=(4.2, -1.1), tail=1.6, wing=.8)


def clouds_small(m):
    """A living kite: a diamond in orange and slate with a tail of bows."""
    ORANGE, RED, SLATE, LAMP, SKY = "ff7a2b", "ff4230", "46546f", "ffd98a", "45b5ff"
    skin(m, [[Vector((0, .1, -4.2))], hoop(-3.1, .15, .42, .42, 5), hoop(-1.0, .1, .5, .5, 5), hoop(2.6, 0, .2, .2, 5)], SLATE)
    leaf(m, [(0, .3, -1.8), (0, 2.0, .3), (0, .1, 2.0)], .22, (RED, SOFT))
    leaf(m, [(0, -.1, -1.8), (0, -1.4, .4), (0, -.1, 1.6)], .22, SLATE)
    for s in (-1, 1):
        stud(m, (s * .22, .3, -3.3), (s, .4, -.6), .32, .22, SLATE, (LAMP, GLOW), 4)
        m.part = .5
        leaf(m, [(0, .1, -3.3), (s * 4.4, 1.3, -1.0), (0, .1, -.9)], .3, (ORANGE, SOFT))
        leaf(m, [(0, .1, -.9), (s * 4.4, 1.3, -1.0), (0, .1, 2.9)], .3, SLATE)
        leaf(m, [(s * 4.0, 1.18, -1.0), (s * 5.0, 1.5, -1.5), (s * 5.2, 1.5, .2)], .25, (RED, SOFT))
        m.part = 0
    m.part = .7
    limb(m, [(0, 0, 2.3), (0, -.2, 5.8)], [.14, .07], SLATE, 3)
    for z, r, c in ((3.6, .8, RED), (4.7, .7, ORANGE), (5.8, .6, RED)):
        for s in (-1, 1):
            leaf(m, [(0, -.1, z), (s * r, .1, z - .4), (s * r, .1, z + .45)], .15, (c, SOFT))
    grow(m, .98, wing=.2, tail=2.3)


def toxic_small(m):
    """A crab whose high shell glows green over a rim of rust."""
    RUST, DARK, BONE, SOOT, ACID, ACID2 = "b5622c", "5a2a1a", "a39e8c", "211f1c", "6cff2e", "c8ff50"
    skin(m, [disc(1.5, 1.6, 1.4), disc(2.2, 2.7, 2.2), disc(3.5, 2.2, 1.8), disc(4.4, .95, .8)], [RUST, (ACID, GLOW), (ACID, SOFT)], (SOOT, (ACID2, GLOW)))
    for s, tripod in ((-1, (.1, .3, .2)), (1, (.3, .1, .4))):
        for z, part in zip((-1.1, .3, 1.5), tripod):
            m.part = part
            limb(m, [(s * 1.4, 1.9, z * .8), (s * 3.6, 3.0, z * 1.5), (s * 4.3, 0, z * 1.9)], [.55, .48, 0], BONE, 3)
        m.part = 0
        limb(m, [(s * 1.4, 1.9, -1.2), (s * 2.5, 1.9, -2.9)], [.45, .4], RUST, 4)
        leaf(m, [(s * 2.2, 2.0, -2.5), (s * 3.5, 2.2, -3.6), (s * 2.3, 2.1, -5.0), (s * 2.6, 2.0, -3.6)], .9, RUST)
        leaf(m, [(s * 2.2, 1.8, -2.5), (s * 1.5, 1.8, -3.4), (s * 1.8, 1.9, -4.6)], .6, DARK)
        limb(m, [(s * .5, 2.4, -1.7), (s * .7, 3.6, -2.5)], [.16, .12], BONE, 3)
        gem(m, (s * .72, 3.8, -2.6), .34, .34, .34, (ACID2, GLOW))
    grow(m, .95, hip=2.2)


def glow_small(m):
    """A moth as bright as a lamp: cyan forewings with a spot, magenta hindwings, a dark body."""
    BODY, DUSK, CYAN, CYAN3, MAG = "3526a0", "5b49d0", "2ff0ff", "c8fbff", "ff36d2"
    skin(m, [[Vector((0, .1, -2.0))], hoop(-1.3, .15, .6, .6), hoop(-.2, .1, .8, .8), hoop(1.2, 0, .5, .5), [Vector((0, 0, 2.6))]], [DUSK, (CYAN3, SOFT), DUSK, DUSK])
    for s in (-1, 1):
        gem(m, (s * .45, .35, -1.5), .28, .3, .3, (CYAN3, GLOW))
        leaf(m, [(s * .15, .5, -1.5), (s * 1.0, 1.1, -3.2), (s * .75, .8, -2.2)], .15, (CYAN3, GLOW))
        m.part = .5
        leaf(m, [(s * .2, .3, -1.0), (s * 3.2, 1.0, -2.5), (s * 5.0, 1.4, -1.9), (s * 3.9, 1.0, .3), (s * .2, .2, .3)], .45, (CYAN, GLOW), (CYAN, SOFT))
        leaf(m, [(s * .2, .1, .1), (s * 3.2, .75, .5), (s * 3.3, .6, 2.2), (s * 1.9, .3, 3.2), (s * .2, 0, 1.2)], .4, (MAG, SOFT))
        gem(m, (s * 3.3, 1.02, -1.0), .6, .42, .6, BODY)
        m.part = 0
    grow(m, 1.0, wing=.2)


def icemoon_small(m):
    """A ball of orange fur that waddles, with a pale belly, tusks and a lamp for a nose."""
    ORANGE, DARK, SNOW, LAMP, RUST = "e2672a", "262b37", "e6f1fa", "ffa43a", "b8442c"
    def fur(i, p):
        if p.z < -1.0 and i in (0, 1) and abs(p.x) < 1.6:
            return SNOW
        return RUST if i == 3 else DARK if p.z > .3 and abs(p.x) < 1.2 else ORANGE
    skin(m, [disc(.7, 1.5, 1.4), disc(1.8, 2.35, 2.1), disc(3.2, 2.3, 2.0), disc(4.4, 1.5, 1.3), [Vector((0, 5.0, 0))]], fur)
    for s, part in ((-1, .1), (1, .3)):
        m.part = part
        limb(m, [(s * .85, 1.4, 0), (s * .95, .2, 0)], [.6, .55], DARK, 4)
        leaf(m, [(s * .95, .2, .9), (s * .2, .1, -1.6), (s * 1.0, .1, -2.3), (s * 1.8, .1, -1.6)], .6, DARK)
    for s in (-1, 1):
        m.part = .5
        leaf(m, [(s * 2.0, 3.7, -.4), (s * 3.4, 2.4, -.5), (s * 3.7, 1.5, 0), (s * 2.0, 2.5, .6)], .5, DARK)
        m.part = 0
        stud(m, (s * .75, 3.6, -1.55), (s * .3, .1, -1), .45, .35, SNOW, DARK, 5)
        limb(m, [(s * .42, 2.9, -1.8), (s * .55, 1.7, -2.6)], [.24, 0], SNOW, 4)
        leaf(m, [(s * .7, 4.4, -.2), (s * 1.5, 5.6, 0), (s * 1.4, 4.2, .3)], .4, RUST)
    gem(m, (0, 3.2, -2.1), .42, .36, .42, (LAMP, GLOW))
    m.part = .7
    leaf(m, [(0, 1.2, 1.6), (0, 2.6, 2.9), (0, 1.0, 2.7)], .6, DARK)
    grow(m, 1.0, hip=1.4, tail=1.7, wing=1.9)


# ---------------------------------------------------------------- locals

def swamp_local(m):
    """Broad and bright green like a tree frog, all mouth, under a leaf with its stem still on."""
    SKIN, SKIN2, BELLY, MOUTH = "c6f23e", "9ab53c", ("e6ff8f", SOFT), "15130e"
    LEAF, LEAF2, LAMP = "3d5a2b", "5c7a37", "e8d86a"
    def hide(i, p):
        if i == 2 and p.z < -.2:
            return MOUTH
        return BELLY if i < 2 and p.z < -.8 and abs(p.x) < 1.3 else SKIN2 if p.z > .6 else SKIN
    skin(m, [disc(1.1, 1.5, 1.1), disc(2.3, 2.3, 1.6), disc(3.7, 2.05, 1.5), disc(4.05, 2.0, 1.5), disc(5.1, 1.4, 1.1)], hide)
    for s in (-1, 1):
        stud(m, (s * 1.0, 4.85, -.75), (s * .35, .15, -1), .68, .65, SKIN, (LAMP, GLOW), 6, .85)
        limb(m, [(s * 1.2, 4.95, -1.3), (s * 1.24, 4.96, -1.5)], [.22, .2], MOUTH, 4)
    # The leaf: from over the eyes back over the head and down the back, ridge up, edges down.
    def rib(y, z, wide, drop):
        return [Vector(p) for p in ((0, y, z), (wide * .6, y - drop * .35, z), (wide, y - drop, z), (0, y - .3, z), (-wide, y - drop, z), (-wide * .6, y - drop * .35, z))]
    skin(m, [[Vector((0, 5.5, -2.9))], rib(6.2, -1.6, 1.7, .5), rib(6.5, 0, 2.6, 1.5), rib(5.5, 1.5, 2.7, 1.7), rib(3.6, 2.2, 1.9, 1.0), [Vector((0, 1.3, 2.6))]],
         lambda i, p: LEAF2 if p.x > 0 else LEAF)
    limb(m, [(0, 5.55, -2.7), (0, 6.2, -1.6), (0, 6.5, 0), (0, 5.5, 1.55), (0, 3.6, 2.25), (0, 1.5, 2.6)], [.1, .17, .2, .2, .17, .1], ("c6f23e", SOFT), 3)
    limb(m, [(0, 6.3, .1), (0, 7.2, .3), (.5, 7.6, -.3)], [.22, .17, .13], SKIN2, 3)
    for s, part in ((-1, .1), (1, .3)):
        m.part = part
        limb(m, [(s * 1.0, 1.9, 0), (s * 1.6, 1.1, -.3), (s * 1.35, .3, 0)], [.7, .5, .38], SKIN2, 5)
        leaf(m, [(s * 1.35, .3, .6), (s * .5, .1, -1.4), (s * 1.4, .1, -1.8), (s * 2.3, .1, -1.4)], .4, SKIN)
    m.part = 0
    # One arm up to cheer, and the one that throws hangs down with its hand open.
    limb(m, [(-1.7, 3.3, 0), (-3.0, 4.0, -.3), (-3.3, 5.6, -.6)], [.6, .42, .32], SKIN, 5)
    hand(m, (-3.35, 5.8, -.65), (-.1, 1, -.25), .5, SKIN)
    m.part = .8
    limb(m, [(1.7, 3.4, 0), (3.0, 2.8, .1), (3.3, 1.85, -.3)], [.66, .48, .36], SKIN, 5)
    hand(m, (3.35, 1.65, -.35), (.05, -1, -.3), .58, SKIN, (0, 0, 1))
    grow(m, .86, hip=1.9, shoulder=(1.8, 3.4, 0), hand=(3.4, .95, -.6))


def dunes_local(m):
    """Tall and thin like a bobbin, wound in teal and orange bands, with one big round goggle."""
    PAINT, DEEP, TURQ, ORANGE, CREAM, DARK = "20a89c", "176f6b", "3ff2de", "c4572f", "f1e5c9", "20262a"
    skin(m, [disc(1.3, 1.05, .9, 6), disc(1.9, .95, .8, 6, tilt=.25), disc(2.5, .85, .72, 6, tilt=-.25), disc(3.1, .8, .7, 6, tilt=.25), disc(3.7, .95, .75, 6, tilt=-.2), disc(4.4, .55, .5, 6)],
         [PAINT, ORANGE, PAINT, CREAM, PAINT])
    for s, z, c in ((-1, 2.6, ORANGE), (1, 2.1, PAINT)):
        leaf(m, [(s * .2, 4.2, .3), (s * .5, 3.6, 1.6), (s * .7, 2.4, z), (s * .1, 2.6, z - .2), (s * -.1, 3.6, 1.3)], .15, c)
    for s, part in ((-1, .1), (1, .3)):
        m.part = part
        limb(m, [(s * .5, 1.8, 0), (s * .75, 1.0, .4), (s * .7, .2, 0)], [.42, .27, .24], [ORANGE, DEEP], 4)
        leaf(m, [(s * .7, .25, .5), (s * .2, .1, -1.0), (s * .7, .1, -1.4), (s * 1.2, .1, -1.0)], .35, DEEP)
    m.part = .6
    limb(m, [(0, 4.0, 0), (0, 5.4, 0)], [.4, .36], DEEP, 5)
    skin(m, [hoop(-1.0, 5.9, .9, .9), hoop(-.2, 6.0, 1.05, 1.05), hoop(.9, 6.4, .7, .7), [Vector((0, 7.3, 2.5))]], [ORANGE, PAINT, ORANGE])
    stud(m, (0, 5.9, -.9), (0, 0, -1), 1.0, .45, DARK, (TURQ, GLOW), 8, .92)
    limb(m, [(0, 5.9, -1.3), (0, 5.9, -1.42)], [.36, .3], DARK, 4)
    for s in (-1, 1):
        leaf(m, [(s * .75, 6.4, -.3), (s * 1.7, 7.9, .6), (s * .7, 6.2, .5)], .3, [ORANGE, (TURQ, SOFT), ORANGE])
    m.part = 0
    limb(m, [(-.7, 3.7, 0), (-2.0, 3.9, -.3), (-2.5, 5.8, -.5)], [.36, .27, .2], [ORANGE, DEEP], 4)
    hand(m, (-2.55, 6.0, -.5), (-.15, 1, -.1), .38, DEEP)
    m.part = .8
    limb(m, [(.7, 3.7, 0), (1.8, 2.8, .3), (2.0, 1.6, -.2)], [.42, .3, .22], [ORANGE, DEEP], 4)
    hand(m, (2.0, 1.4, -.25), (.05, -1, -.2), .46, DEEP, (0, 0, 1))
    grow(m, .86, hip=1.8, neck=(4.3, 0), shoulder=(.8, 3.7, 0), hand=(2.05, .85, -.35))


def glow_local(m):
    """A stout stalk on two feet, with a mushroom cap for a head that lights the place up."""
    STEM, DUSK, NIGHT, MAG, MAG2, CYAN, CYAN3, LIME = "5b49d0", "3526a0", "0d0a1c", "ff36d2", "ff8cea", "2ff0ff", "c8fbff", "b4ff38"
    skin(m, [disc(.9, 1.15, 1.0, 7), disc(2.0, 1.55, 1.35, 7), disc(3.0, 1.15, 1.0, 7), disc(4.5, .85, .8, 7)], [(STEM, SOFT), (STEM, SOFT), (STEM, SOFT)])
    skin(m, [disc(2.45, 1.75, 1.55, 7), disc(2.95, 1.05, .9, 7)], (CYAN, SOFT), (NIGHT, STEM))
    for s, part in ((-1, .1), (1, .3)):
        m.part = part
        limb(m, [(s * .65, 1.7, 0), (s * .85, .2, 0)], [.6, .55], STEM, 5)
        leaf(m, [(s * .85, .25, .8), (s * .2, .1, -1.0), (s * .85, .1, -1.5), (s * 1.5, .1, -1.0)], .6, STEM)
    m.part = 0
    for s in (-1, 1):
        stud(m, (s * .5, 3.55, -.65), (s * .3, 0, -1), .5, .4, NIGHT, (CYAN3, GLOW), 6, .88)
        limb(m, [(s * .62, 3.5, -1.0), (s * .66, 3.5, -1.12)], [.2, .17], NIGHT, 4)
    limb(m, [(-.8, 2.9, 0), (-2.6, 2.7, -.2), (-3.5, 4.2, -.6)], [.42, .36, .28], (STEM, SOFT), 5)
    hand(m, (-3.6, 4.4, -.65), (-.4, 1, -.2), .45, (STEM, SOFT))
    m.part = .8
    limb(m, [(.8, 2.9, 0), (2.4, 2.5, .1), (2.9, 1.7, -.3)], [.5, .4, .3], (STEM, SOFT), 5)
    hand(m, (2.95, 1.5, -.35), (.05, -1, -.3), .55, (STEM, SOFT), (0, 0, 1))
    m.part = .6
    lean = lambda y, r, z=0.0: disc(y, r, r, 8, z=z)
    skin(m, [lean(4.2, .8), lean(4.35, 2.7), lean(4.75, 2.85), lean(5.8, 2.2, .1), lean(6.6, 1.1, .2), [Vector((0, 6.9, .25))]], [(MAG2, GLOW), (CYAN3, GLOW), (MAG, SOFT), (MAG, SOFT), (MAG, SOFT)], (NIGHT, None))
    for a, y, r, k in ((-1.95, 5.3, 2.55, .5), (-.75, 5.35, 2.5, .42), (.5, 5.3, 2.5, .5), (1.9, 5.35, 2.5, .45), (3.05, 5.3, 2.5, .42), (-1.3, 6.2, 1.65, .4)):
        gem(m, (math.cos(a) * r, y, math.sin(a) * r + .1), k, k, k, (CYAN3, GLOW))
    grow(m, .92, hip=1.6, neck=(4.2, 0), shoulder=(.9, 2.9, 0), hand=(3.0, .85, -.55))


# ---------------------------------------------------------------- what they throw

def swamp_throw(m):
    """A glowing fruit with two leaves on it."""
    sick = [("c6f23e", GLOW), ("c6f23e", SOFT), ("e6ff8f", GLOW)]
    skin(m, [[Vector((0, -1.05, 0))], disc(-.5, .8, .8, 6), disc(.35, 1.0, 1.0, 6), disc(.8, .45, .45, 6)], sick, (None, "3b2d1f"))
    for s in (-1, 1):
        leaf(m, [(0, .75, 0), (s * .8, 1.25, .35), (s * 1.15, 1.05, -.1), (s * .5, .95, -.35)], .15, "5c7a37")
    grow(m, 1.0)


def dunes_throw(m):
    """A clay pot with bright stripes."""
    skin(m, [disc(-1.0, .45, .45, 6), disc(-.35, 1.0, 1.0, 6), disc(.2, 1.0, 1.0, 6), disc(.65, .5, .5, 6), disc(1.0, .72, .72, 6)], ["c4572f", ("3ff2de", GLOW), "c4572f", "f1e5c9"], (None, "20262a"))
    grow(m, 1.0)


def glow_throw(m):
    """A bright ball of spores with eight blunt spikes."""
    phi = (1 + 5 ** .5) / 2
    at = [Vector(p).normalized() * .8 for p in ((-1, phi, 0), (1, phi, 0), (-1, -phi, 0), (1, -phi, 0), (0, -1, phi), (0, 1, phi), (0, -1, -phi), (0, 1, -phi), (phi, 0, -1), (phi, 0, 1), (-phi, 0, -1), (-phi, 0, 1))]
    sides = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))
    verts, faces = [m.bm.verts.new(p) for p in at], []
    for i, side in enumerate(sides):
        out = sum((at[k] for k in side), Vector()).normalized()
        if min(abs(x) for x in out) > .5:
            tip = m.bm.verts.new(out * 1.35)
            faces += [(m.bm.faces.new((verts[side[k]], verts[side[(k + 1) % 3]], tip)), "ff36d2", SOFT) for k in range(3)]
        else:
            faces.append((m.bm.faces.new([verts[k] for k in side]), "c8fbff", GLOW))
    m.finish_faces(faces)
    grow(m, 1.0)


# ---------------------------------------------------------------- where the locals stand

def swamp_perch(m):
    """A platform of planks on crooked stilts, three lanterns along its back, fungus under its front."""
    ROOT, BARK, BARK2, PLANK, PLANK2, IRON = "261d15", "3b2d1f", "55422b", "8a846c", "5d4a35", "1b1e19"
    SICK, LANTERN = "c6f23e", "e8d86a"
    for i in range(7):
        z = -13 + 26 / 7 * (i + .5)
        m.box((5.9, 6.1, 5.95)[i % 3], -.7, z, (11.6, 11.8, 11.5)[i % 3], .7, 26 / 7 - .15, (PLANK, PLANK2)[i % 2], cap_color=(PLANK, PLANK2)[i % 2])
    for x in (2.2, 9.8):
        m.box(x, -1.6, 0, 1.0, .95, 24.5, BARK)
    for x in (2.2, 9.8):
        for z in (-10.8, 0, 10.8):
            bend = m.rng.uniform(-1.1, 1.1)
            limb(m, [(x, -1.0, z), (x + bend, -30, z + bend), (x - bend * .4, -70, z * 1.06)], [.95, 1.15, 1.35], [BARK2, BARK], 4)
    for x, z, w in ((2.2, -10.8, 0), (2.2, 0, 10.8), (9.8, 0, -10.8), (9.8, 10.8, 0)):
        limb(m, [(x, -14, z), (x, -1.4, w)], [.45, .45], ROOT, 3)
    for z in (-11.6, 0, 11.6):
        limb(m, [(11.2, -.8, z), (11.4, 9.4, z), (8.6, 10.6, z)], [.5, .38, .25], BARK2, 4)
        skin(m, [disc(7.2, .55, .55, 5, 8.8, z), disc(8.0, 1.05, 1.05, 5, 8.8, z), disc(9.3, .85, .85, 5, 8.8, z), [Vector((8.8, 10.5, z))]], [(LANTERN, GLOW), (LANTERN, GLOW), IRON], (IRON, None))
    for z, r in ((-8.6, 2.4), (-2.6, 1.9), (3.0, 2.3), (9.2, 2.0)):
        half = lambda k, y: [Vector((2.6 - math.cos(a) * r * k, y, z + math.sin(a) * r * k * 1.1)) for i in range(5) for a in [math.pi * (i / 4 - .5)]]
        skin(m, [half(.35, -2.7), half(1, -1.7)], (SICK, GLOW), (None, "b7a25e"))
    grow(m, 1.0)


def dunes_perch(m):
    """A wind-cut pillar of rock with a flat top, and a striped awning on five poles."""
    CREAM, PALE, RUST, DARK, PAINT, TURQ, CLOTH, ORANGE, LAMP = "ead8b0", "f7eed6", "ab5230", "783a28", "20a89c", "3ff2de", "f1e5c9", "c4572f", "ffc45e"
    slab = lambda y, rx, rz: [Vector((6 + a * rx, y, b * rz)) for a, b in ((-1, -.62), (-1, .62), (-.5, 1), (.5, 1), (1, .62), (1, -.62), (.5, -1), (-.5, -1))]
    skin(m, [slab(-70, 5.9, 12), slab(-48, 4.4, 9), slab(-34, 5.0, 10), slab(-14, 3.6, 8), slab(-6, 4.8, 11), slab(-3.2, 5.9, 13), slab(-2.2, 5.9, 13), slab(0, 5.9, 13)],
         [DARK, RUST, CREAM, RUST, DARK, (TURQ, GLOW), PALE], (None, CREAM))
    for x, z, h in ((1.3, -11.0, 10.9), (1.3, 11.0, 10.9), (10.7, -11.0, 12.7), (10.7, 11.0, 12.7), (10.7, 0, 12.7)):
        limb(m, [(x, -.3, z), (x, h, z)], [.32, .24], DARK, 4)
    # The awning: strips along the road, each as wide as the roof is deep. It sags between the poles.
    def edge(z):
        sag = -.9 * (1 - abs(abs(z) - 6.5) / 6.5) if abs(z) < 13 else 0
        top = [(.2, 10.6 + sag * .6), (5.8, 11.3 + sag), (11.8, 12.7 + sag * .4)]
        return [Vector((x, y, z)) for x, y in top] + [Vector((x, y - .35, z)) for x, y in reversed(top)]
    skin(m, [edge(-13 + 26 / 6 * i) for i in range(7)], [PAINT, CLOTH, ORANGE, PAINT, CLOTH, ORANGE])
    for i in range(6):
        z = -13 + 26 / 6 * (i + .5)
        leaf(m, [(.3, 10.5 - (.5 if i in (1, 4) else .2), z - 2), (.3, 10.5 - (.5 if i in (1, 4) else .2), z + 2), (.3, 8.6, z)], .2, [PAINT, ORANGE][i % 2])
    for z in (-11.0, 11.0):
        gem(m, (2.4, 8.6, z), .7, 1.0, .7, (LAMP, GLOW))
        limb(m, [(2.4, 9.4, z), (2.4, 10.8, z)], [.1, .1], DARK, 3)
    limb(m, [(10.7, 1.9, -11.0), (10.7, 1.9, 11.0)], [.24, .24], DARK, 4)
    limb(m, [(10.7, 4.0, -11.0), (10.7, 4.0, 11.0)], [.24, .24], DARK, 4)
    grow(m, 1.0)


def glow_perch(m):
    """One giant shelf of fungus with a bright rim, on a trunk with smaller shelves, and three caps behind."""
    NIGHT, BARK, BARK2, INDIGO, DUSK, UNDER, CYAN, LIME = "0d0a1c", "171230", "261d4d", "3526a0", "5b49d0", "2a6b3c", "2ff0ff", "b4ff38"
    def shelf(x, y, z, deep, wide, thick, look, n, side=-1, wave=.05):
        """Half a disc that sticks out towards `side` along x from its straight back."""
        half = lambda k, up: [Vector((x + side * (math.cos(a) * deep * k * w - deep * .06), y + up, z + math.sin(a) * wide * k * w)) for i in range(n) for a in [math.pi * (i / (n - 1) - .5)] for w in [1 - wave * (i % 2)]]
        under, rim, top = look
        skin(m, [half(.25, -thick * 3.2), half(.8, -thick * 1.35), half(1, -thick), half(1, -thick * .3), half(.93, 0)], [under, under, rim, INDIGO], (None, top))
    shelf(11.3, 0, 0, 11.9, 13, 1.7, ((UNDER, SOFT), (CYAN, GLOW), DUSK), 12)
    limb(m, [(8.4, -3.5, 0), (7.6, -20, .6), (8.6, -44, -.6), (7.8, -70, 0)], [2.6, 2.4, 2.9, 3.6], [BARK2, BARK, NIGHT], 6)
    shelf(7.6, -12, 1.2, 6.2, 5.6, 1.1, ((UNDER, SOFT), (LIME, GLOW), INDIGO), 6)
    shelf(8.2, -26, -1.4, 5.2, 4.8, 1.0, ((UNDER, SOFT), (LIME, GLOW), INDIGO), 6)
    for x, z, h, r in ((10.0, -9.2, 7.4, 1.9), (10.0, -5.4, 4.4, 1.3), (10.0, 9.4, 9.2, 2.0)):
        limb(m, [(x, -.4, z), (x + .2, h * .5, z + .3), (x, h, z)], [.5, .38, .3], DUSK, 4)
        skin(m, [disc(h - .5, r, r, 7, x, z), disc(h + .5, r * .85, r * .85, 7, x, z), [Vector((x, h + 1.7, z))]], [(LIME, GLOW), INDIGO], ((LIME, GLOW), None))
    grow(m, 1.0)


# ---------------------------------------------------------------- small.json and the extra pictures

ANIMALS = [reef_small, swamp_small, gorge_small, volcano_small, dunes_small, clouds_small, toxic_small, glow_small, icemoon_small]
LOCALS = [swamp_local, dunes_local, glow_local]
THROWN = [swamp_throw, dunes_throw, glow_throw]
PERCHES = [swamp_perch, dunes_perch, glow_perch]
GROUND = {"reef": "4f8c88", "swamp": "1f2b22", "gorge": "5b647f", "volcano": "2f2a31", "dunes": "dfbf82", "clouds": "fff8f0", "toxic": "3e3f33", "glow": "0d2730", "icemoon": "a9d6ec"}


def write_facts():
    for name, facts in FACTS.items():
        at = [(v.co.x, v.co.z, -v.co.y) for v in bpy.data.objects[name].data.vertices]
        ys, zs = [p[1] for p in at], [p[2] for p in at]
        stands = name.endswith("_perch") or min(ys) > -.6
        facts["height"] = round(max(ys) if stands else max(ys) - min(ys), 1)
        facts["length"] = round(max(zs) - min(zs), 1)
    with open(os.path.join(HERE, "small.json"), "w", newline="\n") as f:
        f.write("{\n" + ",\n".join('  "%s": %s' % (n, json.dumps(FACTS[n])) for n in FACTS) + "\n}\n")
    print("SAVED", os.path.join(HERE, "small.json"))


def moved(name, beat, throwing=0.0):
    """A copy of a model with its parts where shaders/creature.gdshader puts them."""
    data, f = bpy.data.objects[name].data.copy(), FACTS[name]
    part = [0.0] * len(data.vertices)
    for loop, uv in zip(data.loops, data.uv_layers[0].data):
        part[loop.vertex_index] = uv.uv[1]
    long = f["length"]
    smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(max((x - a) / (b - a), 0), 1))
    def turned(a, y, z, at):
        y, z = y - at[0], z - at[1]
        return math.cos(a) * y - math.sin(a) * z + at[0], math.sin(a) * y + math.cos(a) * z + at[1]
    for v, p in zip(data.vertices, part):
        x, y, z = v.co.x, v.co.z, -v.co.y
        if .05 < p < .45:
            step, below = beat + (math.pi if p > .25 else 0), max(f["hip"] - y, 0)
            a = math.sin(step) * .38
            z += below * math.sin(a)
            y += below * (1 - math.cos(a)) + max(-math.cos(step), 0) * below * .14
        elif .45 < p < .55:
            out = max(abs(x) - f["wing"], 0)
            a = math.sin(beat - out / long) * .5
            y += out * math.sin(a)
            x -= math.copysign(out * (1 - math.cos(a)), x)
        elif .55 < p < .65:
            y, z = turned(math.sin(beat * .5) * .09, y, z, f["neck"])
        elif .65 < p < .75:
            x += math.sin(beat - z / long * 5) * max(z - f["tail"], 0) * .16
        elif p > .75 and throwing:
            a = math.sin(throwing * 5.2) * .9
            a += (-2.3 - a) * smooth(.35, .6, throwing)
            y, z = turned(-a * (1 - smooth(.75, 1, throwing)), y, z, f["shoulder"][1:])
        v.co = (x, -z, y)
    made = bpy.data.objects.new(name + "_moved", data)
    bpy.context.scene.collection.objects.link(made)
    return made


def looks(folder):
    """Sheets of tiles: every model on its ground's colour, in the colours the game gives it."""
    for o in list(bpy.data.objects):
        if o.name not in FACTS:
            bpy.data.objects.remove(o)
    scene = bpy.context.scene
    paint = bpy.data.materials.new("Game")
    paint.use_nodes = True
    paint.use_backface_culling = True
    nodes, links = paint.node_tree.nodes, paint.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    color, uv, split = nodes.new("ShaderNodeVertexColor"), nodes.new("ShaderNodeUVMap"), nodes.new("ShaderNodeSeparateXYZ")
    color.layer_name = "Color"
    def math_node(kind, a, b):
        node = nodes.new("ShaderNodeMath")
        node.operation = kind
        for i, value in enumerate((a, b)):
            links.new(value, node.inputs[i]) if hasattr(value, "links") else setattr(node.inputs[i], "default_value", value)
        return node.outputs[0]
    links.new(uv.outputs[0], split.inputs[0])
    strength = math_node("ADD", math_node("MULTIPLY", math_node("LESS_THAN", split.outputs[0], .1), 1.2), math_node("MULTIPLY", math_node("LESS_THAN", split.outputs[0], .4), .5))
    links.new(color.outputs[0], shader.inputs["Base Color"])
    links.new(color.outputs[0], shader.inputs["Emission Color"])
    links.new(strength, shader.inputs["Emission Strength"])
    shader.inputs["Roughness"].default_value = .8
    for name in FACTS:
        o = bpy.data.objects[name]
        o.data.materials.clear()
        o.data.materials.append(paint)
        o.scale, o.location = (1, 1, 1), (0, 0, 0)
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Plain")
    world.use_nodes = True
    scene.world = world
    sun = bpy.data.objects.new("Light", bpy.data.lights.new("Light", "SUN"))
    sun.data.energy, sun.rotation_euler = 2.6, (math.radians(48), 0, math.radians(200))
    scene.collection.objects.link(sun)
    fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", "SUN"))
    fill.data.energy, fill.data.use_shadow, fill.rotation_euler = .9, False, (math.radians(105), 0, math.radians(60))
    scene.collection.objects.link(fill)
    camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    camera.data.type, camera.data.clip_end = "ORTHO", 5000
    scene.collection.objects.link(camera)
    scene.camera = camera
    size = 300
    scene.render.resolution_x = scene.render.resolution_y = size
    def tile(o, turn, tilt=12, only=None, others=()):
        """turn: 0 from its front, 90 from its side. only: (lowest, highest) y to show."""
        for other in bpy.data.objects:
            other.hide_render = other.type == "MESH" and other is not o and other not in others
        background = GROUND[o.name.split("_")[0]]
        world.node_tree.nodes["Background"].inputs[0].default_value = rgb(background)
        a, t = math.radians(turn), math.radians(tilt)
        look = Matrix.Rotation(math.pi - a, 3, "Z") @ Matrix.Rotation(math.pi / 2 - t, 3, "X")
        points = [v.co for v in o.data.vertices if not only or only[0] <= v.co.z <= only[1]]
        seen = [look.transposed() @ p for p in points]
        low = [min(p[i] for p in seen) for i in range(3)]
        high = [max(p[i] for p in seen) for i in range(3)]
        middle = look @ Vector([(low[i] + high[i]) / 2 for i in range(3)])
        camera.location, camera.rotation_euler = middle + look @ Vector((0, 0, 400)), look.to_euler()
        camera.data.ortho_scale = max(high[0] - low[0], high[1] - low[1]) * 1.12
        scene.render.filepath = os.path.join(folder, "_tile.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath)
        got = numpy.empty(size * size * 4, dtype=numpy.float32)
        image.pixels.foreach_get(got)
        bpy.data.images.remove(image)
        os.remove(scene.render.filepath)
        return got.reshape(size, size, 4)
    def sheet(name, rows):
        wide = max(len(r) for r in rows)
        blank = numpy.ones((size, size, 4), dtype=numpy.float32)
        whole = numpy.concatenate([numpy.concatenate(r + [blank] * (wide - len(r)), axis=1) for r in reversed(rows)], axis=0)
        image = bpy.data.images.new(name, whole.shape[1], whole.shape[0])
        image.pixels.foreach_set(whole.ravel())
        image.filepath_raw, image.file_format = os.path.join(folder, name + ".png"), "PNG"
        image.save()
        print("PICTURES", image.filepath_raw)
    tiles = []
    for make in ANIMALS:
        o = bpy.data.objects[make.__name__]
        tiles.append([tile(o, 35), tile(o, 90, 6), tile(moved(o.name, 1.4), 65, 20)])
    sheet("small_looks_animals", [sum(tiles[i:i + 2], []) for i in range(0, 9, 2)])
    tiles = []
    for make in LOCALS:
        o = bpy.data.objects[make.__name__]
        tiles.append([tile(o, 25), tile(o, 90, 6), tile(o, 200), tile(moved(o.name, 1.4, .3), 65), tile(moved(o.name, 1.4, .62), 65), tile(bpy.data.objects[o.name.replace("local", "throw")], 30)])
    sheet("small_looks_locals", tiles)
    tiles = []
    for make in PERCHES:
        o = bpy.data.objects[make.__name__]
        crowd = []
        for z, turn, beat in ((-7, 75, 0), (0, 90, 2), (6.5, 100, 4)):
            one = moved(o.name.replace("perch", "local"), beat, .6 if z == 0 else 0)
            one.location, one.rotation_euler = (3.6, -z, 0), (0, 0, math.radians(turn))
            crowd.append(one)
        # A perch looks to -x, so 270 is how the road sees it.
        near = (-18, 14)
        tiles.append([tile(o, 300, 6), tile(o, 270, 4, near, crowd), tile(o, 320, 14, near, crowd), tile(o, 120, 14, near, crowd)])
    sheet("small_looks_perches", tiles)


run("small", ANIMALS + LOCALS + THROWN + PERCHES)
write_facts()
if len(ARGS) > 1:
    looks(ARGS[1])
