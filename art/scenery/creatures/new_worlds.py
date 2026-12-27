"""The creatures and locals of the ship graveyard (wrecks), the giant trees (canopy) and the
storm rigs (rigs), as assets/scenery/new_worlds.glb. No window:
  blender -b --factory-startup -P art/scenery/creatures/new_worlds.py -- <folder for the .glb> [<folder for pictures>]
Axes and moving parts are in BRIEF.md, as for giants.py and small.py. It also writes
new_worlds.json: where the parts of each one are joined on, measured from what was built.
With a folder for pictures it adds new_worlds_views.png (the giants under their sky),
new_worlds_looks_*.png (the others, from the front, the side, and moved as
creature.gdshader does it) and new_worlds_coats.png (every coat in COATS below, painted by
the shader's rules). Everything is invented.
"""
import json, os, sys
import numpy
from contextlib import contextmanager
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
X, Z = Vector((1, 0, 0)), Vector((0, 0, 1))
FACTS = {}


# --- Tools -------------------------------------------------------------------
@contextmanager
def moving(m, part):
    """What is made inside belongs to this moving part."""
    was, m.part = m.part, part
    yield
    m.part = was


def full(look):
    return look if isinstance(look, tuple) else (look, PLAIN)


def close(m, faces):
    """Paints a closed piece and turns its faces outwards: Blender's own way of telling where
    that is gets thin pieces wrong now and then."""
    m.finish_faces(faces)
    room = 0.0
    for face, *_ in faces:
        at = [v.co for v in face.verts]
        room += sum(at[0].dot(at[i].cross(at[i + 1])) for i in range(1, len(at) - 1))
    if room < 0:
        bmesh.ops.reverse_faces(m.bm, faces=[face for face, *_ in faces])


def skin(m, rings, paint, ends=(None, None)):
    """Rings skinned together; a ring of one point is a tip. A look is a color or (color,
    kind). paint: one look, a list with one for each band, or paint(band, side, middle of the
    face). ends: looks for the two ends, if they differ."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, faces = max(len(r) for r in rows), []
    def ask(i, j, verts):
        if callable(paint):
            return full(paint(i, j, sum((v.co for v in verts), Vector()) / len(verts)))
        return full(paint[min(i, len(paint) - 1)] if isinstance(paint, list) else paint)
    for i in range(len(rows) - 1):
        a, b = rows[i], rows[i + 1]
        for j in range(n):
            k = (j + 1) % n
            verts = (a[0], b[k], b[j]) if len(a) == 1 else (a[j], a[k], b[0]) if len(b) == 1 else (a[j], a[k], b[k], b[j])
            faces.append((m.bm.faces.new(verts),) + ask(i, j, verts))
    for row, band, end in ((rows[0], 0, ends[0]), (rows[-1], len(rows) - 2, ends[1])):
        if len(row) > 1:
            faces.append((m.bm.faces.new(row),) + (full(end) if end else ask(band, 0, row)))
    close(m, faces)


def body(m, spine, paint, n=10, ends=(None, None)):
    """A body along the middle. spine: (z, y, half its width, half its height) from nose to
    tail. paint(band, how far up from -1 for the belly to 1 for the back, side)."""
    at = [Vector((0, y, z)) for z, y, w, h in spine]
    rings = []
    for i, (z, y, w, h) in enumerate(spine):
        up = (at[min(i + 1, len(at) - 1)] - at[max(i - 1, 0)]).normalized().cross(X)
        rings.append([at[i] + X * math.cos(a) * w + up * math.sin(a) * h for j in range(n) for a in [math.tau * (j + .5) / n]])
    skin(m, rings, lambda i, j, p: paint(i, round(math.sin(math.tau * (j + 1) / n), 2), j), ends)


def girth(spine, z):
    """How high the middle of a body is at z, and half its width and height there."""
    for a, b in zip(spine, spine[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return [a[k] + (b[k] - a[k]) * t for k in (1, 2, 3)]
    raise ValueError(z)


def on(spine, z, degrees, out=.95):
    """The point on a body at z, so many degrees up from its right side, and the way out there."""
    y, w, h = girth(spine, z)
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return Vector((c * w * out, y + s * h * out, z)), Vector((c / w, s / h, 0)).normalized()


def spot(m, at, out, r, look, n=5, long=1.0):
    """A flat stud on the skin."""
    color, kind = full(look)
    side = out.cross(Z if abs(out.z) < .9 else UP).normalized()
    other = out.cross(side)
    ring = [m.bm.verts.new(at - out * r * .15 + side * math.cos(a) * r + other * math.sin(a) * r * long) for i in range(n) for a in [math.tau * i / n]]
    top = m.bm.verts.new(at + out * r * .35)
    close(m, [(m.bm.faces.new((ring[i], ring[(i + 1) % n], top)), color, kind) for i in range(n)] + [(m.bm.faces.new(ring), color, kind)])


def limb(m, points, radii, paint, n=5, squash=1.0, side=None, ends=(None, None)):
    """One limb through the points, without gaps where it bends. A radius of 0 is a tip.
    squash: how much thinner it is one way; side: its wide way."""
    points = [Vector(p) for p in points]
    rings, side = [], Vector(side) if side else None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = along.cross(UP if abs(along.y) < .9 else X).normalized() if side is None else (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a) * squash) * radii[i] for j in range(n) for a in [math.tau * (j + .5) / n]] if radii[i] else [p])
    skin(m, rings, paint, ends)


def blade(m, sections, normal, paint):
    """A fin, a wing or a plate. sections from its root to its tip: (front edge, back edge,
    half its thickness). paint as in skin; sides 0 and 1 are the one face, 2 and 3 the other."""
    normal = Vector(normal).normalized()
    rings = []
    for front, back, thick in sections:
        front, back = Vector(front), Vector(back)
        middle = front.lerp(back, .4)
        rings.append([front, middle + normal * thick, back, middle - normal * thick] if thick else [front])
    skin(m, rings, paint)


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
            faces.append((m.bm.faces.new((rim[i], rim[(i + 1) % n], top)),) + full(look[i % len(look)] if isinstance(look, list) else look))
    close(m, faces)


def hoop(z, y, rx, ry, n=6, x=0.0):
    """A ring that stands upright across z, with a corner on top. For bodies that lie along z."""
    return [Vector((x + math.sin(a) * rx, y + math.cos(a) * ry, z)) for i in range(n) for a in [math.tau * i / n]]


def disc(y, rx, rz, n=8, x=0.0, z=0.0, turn=0.0, tilt=0.0):
    """A level ring at a height. tilt: how much higher it is on the +x side."""
    return [Vector((x + math.cos(a) * rx, y + math.cos(a) * tilt, z + math.sin(a) * rz)) for i in range(n) for a in [turn + math.tau * (i + .5) / n]]


def gem(m, p, rx, ry, rz, paint):
    x, y, z = p
    skin(m, [[Vector((x, y - ry, z))], [Vector((x + rx, y, z)), Vector((x, y, z + rz)), Vector((x - rx, y, z)), Vector((x, y, z - rz))], [Vector((x, y + ry, z))]], paint)


def stud(m, p, d, r, deep, side, front, n=6, narrow=.75):
    """A short round knob that looks along d, for eyes and lenses."""
    p, d = Vector(p), Vector(d).normalized()
    a = d.cross(UP if abs(d.y) < .9 else X).normalized()
    b = a.cross(d)
    skin(m, [[at + (a * math.cos(t) + b * math.sin(t)) * k for i in range(n) for t in [math.tau * i / n]] for at, k in ((p, r), (p + d * deep, r * narrow))], side, (side, front))


def hand(m, p, d, r, paint, spread=(1, 0, 0)):
    """A palm with three thick fingers that point along d."""
    p, d, w = Vector(p), Vector(d).normalized(), Vector(spread)
    gem(m, p + d * r * .3, r, r, r, paint)
    for s in (-1, 0, 1):
        limb(m, [p + d * r * .4 + w * s * r * .5, p + d * r * (2.3 - abs(s) * .4) + w * s * r * 1.25], [r * .5, 0], paint, 3)


def facts(m, k=1.0, middle=False, floats=False, **more):
    """Makes it all k times as large and notes for the game where its parts turn. middle:
    puts it in the middle along z; floats: along y as well. The numbers are from before that."""
    ys, zs = [v.co.y for v in m.bm.verts], [v.co.z for v in m.bm.verts]
    dy, dz = -(min(ys) + max(ys)) / 2 if floats else 0.0, -(min(zs) + max(zs)) / 2 if middle else 0.0
    for v in m.bm.verts:
        v.co = (v.co + Vector((0, dy, dz))) * k
    y, z, digits = lambda v: (v + dy) * k, lambda v: (v + dz) * k, 1 if middle else 2
    how = {"hip": y, "tail": z, "wing": lambda v: v * k, "neck": lambda v: [y(v[0]), z(v[1])], "shoulder": lambda v: [v[0] * k, y(v[1]), z(v[2])],
        "hand": lambda v: [v[0] * k, y(v[1]), z(v[2])], "arc": lambda v: [y(v[0]), z(v[1]), v[2] * k]}
    tidy = lambda v: [round(c, digits) for c in v] if isinstance(v, list) else round(v, digits)
    FACTS[m.name] = {key: tidy(how[key](more[key])) for key in ("hip", "neck", "tail", "wing", "shoulder", "hand", "arc") if key in more}
    stands = min(ys) > -.6 * k
    FACTS[m.name]["height"] = round((max(ys) if stands and not floats else max(ys) - min(ys)) * k, 1)
    FACTS[m.name]["length"] = round((max(zs) - min(zs)) * k, 1)


# --- The ship graveyard --------------------------------------------------------
def wrecks_giant(m):
    """A strider that hangs between four legs with their knees up beside its back, under five
    bent plates in the paint of the ships it lives among. A chisel of a beak pries the crust
    off the wrecks."""
    HIDE, HIDE2, STEEL, STEEL2, EDGE, CHALK, PAINT, RUST, BONE, EYE = "2a2838", "464560", "3f6f9c", "2f5479", "c9d3da", "f0e9dc", "ffb81f", "c04a2a", "f0e2c4", "3fe9ff"
    spine = [(-34, 41, 7, 7), (-25, 45, 13, 13), (-9, 48, 17, 17), (10, 48, 17, 16.5), (27, 45, 13, 12), (39, 41, 6.5, 6.5)]
    body(m, spine, lambda i, u, j: HIDE2 if u > -.4 else HIDE, 8)
    # The plates: each one's front lies under the one before it, and its back edge stands off.
    def arch(z, k, up, tip):
        y, w, h = girth(spine, z)
        out = [Vector((math.cos(a) * w * k, y + up + math.sin(a) * h * k, z + tip * max(math.sin(a), 0))) for d in (-24, 18, 64, 116, 162, 204) for a in [math.radians(d)]]
        return out + [Vector((p.x * .9, p.y - 1.8, p.z - .5)) for p in reversed(out)]
    for i, (a, b, k) in enumerate(((-32, -17, 1.34), (-21, -4, 1.36), (-8, 11, 1.36), (7, 24, 1.36), (20, 36, 1.55))):
        tone, mark = (STEEL, STEEL2)[i % 2], (RUST, CHALK, None, RUST, CHALK)[i]
        skin(m, [arch(a, 1.04, 0, 0), arch(b, k, 3.5, 9)], lambda _, j, p: ((tone, mark or tone, tone, mark or tone, tone, EDGE)[j] if j < 6 else HIDE), (HIDE, EDGE))
    # Legs: the thigh goes up and out to the knee and stays, the shin swings below it.
    for s in (-1, 1):
        for i, (root, knee, foot) in enumerate(((-20, -40, -49), (25, 46, 57))):
            limb(m, [(s * 6, 40, root), (s * 22, 50, root * .5 + knee * .5), (s * 33, 66, knee)], [7.5, 6.6, 4.8], [HIDE2, HIDE], 6)
            # A cap on the knee that ends in a horn, and a plate down the outside of the shin.
            limb(m, [(s * 30.5, 60, knee * .98), (s * 34, 68, knee), (s * 37, 75, knee * 1.03), (s * 39, 85, knee * 1.1)], [5.6, 6.8, 4.4, 0], [STEEL2, STEEL, PAINT], 6)
            with moving(m, (.1, .4)[i] if s > 0 else (.3, .2)[i]):
                at = lambda t: Vector((s * (34 + 6 * t), 66 - 66 * t, knee + (foot - knee) * t))
                limb(m, [at(0), at(.18), at(.55), at(.8), at(1)], [4.4, 4.8, 3.2, 2.7, 3.6], [HIDE2, HIDE2, HIDE, RUST], 6)
                limb(m, [at(.1) + X * s * 3.4, at(.32) + X * s * 3.8, at(.66) + X * s * 2.4], [3.6, 5.0, 0], [STEEL, STEEL2], 4, .45, side=Z)
                # Broad feet that don't break the crust.
                for turn, long in ((-1.0, 11), (.0, 13), (1.0, 11)):
                    limb(m, [at(1) + Vector((0, 2.2, 1.5)), at(1) + Vector((math.sin(turn) * long, .6, -math.cos(turn) * long))], [3.2, 1.5], RUST, 4, .6)
    with moving(m, .6):
        limb(m, [(0, 42, -24), (0, 45, -37), (0, 45, -47), (0, 41, -55)], [9.5, 7.4, 6, 5.4], [HIDE2, HIDE, HIDE2], 7)
        for z, y, r in ((-34, 47, 7.8), (-43.5, 47.2, 6.8)):
            limb(m, [(0, y + 1.5, z + 5.5), (0, y - .5, z - 5.5)], [r + 2.2, r - .4], [STEEL], 6, .8, ends=(EDGE, STEEL2))
        head = [(-88, 24, 2.4, .9), (-80, 27, 4.4, 2.8), (-69, 32.5, 7, 5.4), (-60, 38, 8.6, 7.2), (-50, 42, 5.4, 5.4)]
        body(m, head, lambda i, u, j: BONE if i == 0 else (PAINT if i == 1 else STEEL) if u > .5 else HIDE2 if u > -.4 else HIDE, 8, (BONE, None))
        for s in (-1, 1):
            # A shield that sweeps back from its brow, two eyes under it, and a hook beside the beak.
            blade(m, [((s * 1, 43, -66), (s * 1, 49, -49), 2.0), ((s * 10, 45, -62), (s * 12, 52, -44), 1.6), ((s * 18, 50, -52), (s * 20, 56, -36), 0.4)], (0, .8, -.6), [STEEL, PAINT])
            for z, y, x, r in ((-67.5, 34.5, 7.2, 2.3), (-61, 38.5, 8.5, 1.7)):
                spot(m, Vector((s * x, y, z)), Vector((s, .15, -.35)).normalized(), r, (EYE, GLOW))
            limb(m, [(s * 5.5, 28.5, -70), (s * 9.5, 22, -74), (s * 7, 15.5, -80)], [2.3, 1.8, 0], [HIDE2, BONE], 4)
    with moving(m, .7):
        limb(m, [(0, 42, 30), (0, 41, 42), (0, 43, 51), (0, 47, 58), (0, 52, 63)], [7.4, 5.6, 4.2, 2.8, 1.6], [HIDE2, STEEL2, HIDE2, STEEL2], 6)
        # It carries its tail like the rudder of a ship.
        blade(m, [((0, 42, 51), (0, 50, 69), 1.7), ((0, 61, 60), (0, 63, 75), 1.3), ((0, 78, 72), (0, 79, 81), .3)], X, [RUST, PAINT])
        blade(m, [((0, 48, 54), (0, 48, 66), 1.3), ((0, 34, 62), (0, 36, 70), .3)], X, RUST)
    facts(m, .82, middle=True, hip=66, neck=(43, -28), tail=36)


def wrecks_small(m):
    """A low, wide grazer of the salt under three hard plates. It scrapes the crust with a
    flat snout and holds the fan of its tail over its own back for shade."""
    RED, DEEP, PLUM, AMBER, CREAM, EYE = "d4342c", "8f1f33", "3c2038", "ffb02e", "f7e8cc", "fff2a0"
    def rim(z, y, w, top, low):
        return [Vector(p) for p in ((w, y, z), (w * .55, y + top, z), (-w * .55, y + top, z), (-w, y, z), (-w * .5, y - low, z), (w * .5, y - low, z))]
    skin(m, [rim(-2.1, 1.7, 1.2, .5, .35), rim(-.75, 1.7, 2.7, 1.0, .6), rim(-.7, 1.7, 1.8, .75, .6), rim(.75, 1.75, 3.2, 1.25, .6), rim(.8, 1.75, 2.1, .9, .6), rim(2.2, 1.7, 2.7, 1.0, .5), rim(2.9, 1.75, 1.0, .5, .3)],
        lambda i, j, p: PLUM if j > 2 else DEEP if i in (1, 3, 5) else RED)
    for s in (-1, 1):
        for z, foot, part in ((-1.2, -2.2, .1 if s > 0 else .3), (1.6, 2.6, .4 if s > 0 else .2)):
            with moving(m, part):
                limb(m, [(s * 1.2, 1.55, z), (s * 3.0, 2.1, (z + foot) / 2), (s * 3.7, 0, foot)], [.66, .54, .26], PLUM, 4)
    with moving(m, .6):
        # The snout: narrow at the neck, broad and flat at the front, pale where it scrapes.
        flat = lambda z, y, w, h: [Vector(p) for p in ((w, y, z), (w * .5, y + h, z), (-w * .5, y + h, z), (-w, y, z), (0, y - h * .7, z))]
        skin(m, [flat(-1.6, 1.7, .8, .55), flat(-2.7, 1.75, 1.0, .72), flat(-3.6, 1.45, 1.55, .4), flat(-4.2, 1.2, 1.75, .1)], lambda i, j, p: CREAM if i == 2 else PLUM if j > 2 else RED)
        for s in (-1, 1):
            spot(m, Vector((s * .8, 2.02, -2.8)), Vector((s * .8, .6, -.2)).normalized(), .27, (EYE, GLOW), 4)
    with moving(m, .7):
        limb(m, [(0, 1.75, 2.2), (0, 3.1, 3.5)], [.62, .36], DEEP, 4)
        # Five vanes, spread like fingers, that bend forwards over it.
        for turn, look in ((-80, AMBER), (-40, DEEP), (0, AMBER), (40, DEEP), (80, AMBER)):
            c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            way, across = Vector((d, 0, -c)), Vector((c, 0, d))
            base = Vector((0, 2.9, 3.4))
            leaf(m, [base, base + way * 1.7 + UP * 1.5 + across * .85, base + way * 3.1 + UP * 1.9, base + way * 1.7 + UP * 1.5 - across * .85], .3, look)
    facts(m, 1.0, hip=1.7, neck=(1.75, -2.3), tail=2.3)


def wrecks_local(m):
    """A lean scavenger, wound in dark cloth from head to foot under a torn amber poncho. It
    carries a piece of a ship on its back, and a sack of bolts at the hip."""
    CLOTH, CLOTH2, WRAP, SCARF, DARK, WOUND, WOUND2, LENS, HULL, CHALK, RUST = "f5a21c", "c9721a", "e2d3b0", "c23a2a", "1f1d29", "454056", "332f42", "3fe9ff", "3f6f9c", "f0e9dc", "a8412a"
    # The poncho: its hem is torn into points and hangs lower on the side of the sack.
    hem = [Vector((math.cos(a) * r, y - math.cos(a) * -.35, math.sin(a) * r * .85)) for i in range(8) for a in [math.tau * (i + .5) / 8] for r, y in [(1.5, 1.95) if i % 2 else (1.2, 2.75)]]
    skin(m, [hem, disc(3.3, 1.12, .9, 8, tilt=.12), disc(4.15, .95, .72, 8, z=-.08), disc(4.55, .42, .42, 8, z=-.15)], [CLOTH2, CLOTH, CLOTH], (DARK, None))
    limb(m, [(.75, 4.3, -.55), (.0, 3.55, -.98), (-.85, 2.75, -.95)], [.17, .17, .17], DARK, 3)
    for s, part in ((-1, .1), (1, .3)):
        with moving(m, part):
            limb(m, [(s * .4, 2.9, 0), (s * .62, 1.7, -.25), (s * .62, 1.25, -.12), (s * .6, .3, .15)], [.5, .38, .37, .27], [WOUND, WRAP, DARK], 4)
            limb(m, [(s * .6, .28, .45), (s * .64, .22, -.85)], [.36, .22], DARK, 4, .7)
    with moving(m, .6):
        # The scarf, the wound head that ends in a point, the band of the goggles and two lenses.
        skin(m, [disc(4.3, .62, .62, 5, z=-.2), disc(4.65, .8, .78, 5, z=-.25), disc(4.95, .5, .5, 5, z=-.25)], SCARF)
        skin(m, [disc(4.8, .42, .46, 6, z=-.35), disc(5.2, .54, .64, 6, z=-.35), disc(5.55, .56, .66, 6, z=-.3), disc(6.05, .42, .5, 6, z=-.1), [Vector((0, 5.95, .75))]], [DARK, WRAP, WOUND, WOUND2])
        for s in (-1, 1):
            stud(m, (s * .25, 5.38, -.84), (s * .3, -.08, -1), .22, .22, DARK, (LENS, GLOW), 5, .85)
    # The end of the scarf blows out behind it.
    leaf(m, [(.2, 4.7, .3), (.7, 4.8, 1.2), (1.1, 4.1, 2.7), (.5, 4.1, 1.6)], .16, SCARF)
    # On its back: a bent panel off some hull, higher than its head, and two lengths of pipe.
    panel = lambda y, z, w, x: [Vector(p) for p in ((x + w, y, z), (x, y + .1, z + .3), (x - w, y, z), (x, y, z + .1))]
    skin(m, [panel(2.5, 1.0, .85, 0), panel(4.6, 1.2, 1.25, .05), panel(5.4, 1.2, 1.3, .1), panel(7.2, .55, 1.0, .35)], [RUST, CHALK, HULL], (RUST, HULL))
    for a, b in (((-1.3, 2.6, 1.55), (.9, 6.7, 1.75)), ((1.2, 2.9, 1.65), (-1.5, 6.3, 1.6))):
        limb(m, [a, b], [.17, .17], WOUND, 3)
    # The left arm holds the sack.
    limb(m, [(-.75, 4.0, -.1), (-1.6, 3.2, .1), (-1.55, 2.45, -.85)], [.38, .31, .22], [CLOTH2, WOUND], 4)
    skin(m, [disc(1.0, .35, .35, 5, -1.55, -.6), disc(1.5, .8, .72, 5, -1.55, -.6), disc(2.3, .32, .3, 5, -1.55, -.7), disc(2.7, .42, .4, 5, -1.55, -.75)], [WRAP, WRAP, DARK])
    with moving(m, .8):
        limb(m, [(.7, 4.0, -.1), (1.65, 3.25, .15), (1.95, 2.0, -.3)], [.44, .34, .25], [CLOTH2, WOUND], 5)
        hand(m, (1.97, 1.85, -.34), (.05, -1, -.25), .38, DARK, (0, 0, 1))
    facts(m, .93, hip=2.8, neck=(4.5, -.15), shoulder=(.8, 4.0, -.1), hand=(2.0, 1.35, -.45))


def wrecks_throw(m):
    """A bolt as long as an arm, with its nut on."""
    PAINT, RUST, STEEL = ("ffc021", SOFT), "bd4a1e", "8fa3ad"
    m.lathe([(.4, -1.1), (.4, .5)], 6, STEEL)
    m.lathe([(.95, .45), (.95, 1.1)], 6, *PAINT[:1], kind=SOFT, cap_color="ffc021", cap_kind=SOFT)
    m.lathe([(.8, -.65), (.8, -.1)], 6, RUST, turn=.3)
    facts(m)


# --- The giant trees -------------------------------------------------------------
def canopy_giant(m):
    """A glider whose two wings are leaves, gold with dark veins and red at the ends, and
    whose tail is a frond."""
    PINE, PINE2, MINT, GOLD, HONEY, RED, WINE, EYE = "10352f", "1d5a48", "d6f2b8", "ffd02a", "ff9f1c", "e3303c", "8c1a38", "f4ffc0"
    spine = [(-46, -.5, 4, 2), (-40, 0, 8, 4.4), (-30, 1, 10.5, 6.5), (-12, 1.5, 11, 7.5), (10, 1, 9, 6.5), (28, 0, 6, 4.4), (42, -1, 3.4, 2.8)]
    body(m, spine, lambda i, u, j: PINE if u > .4 else PINE2 if u > -.4 else MINT, 8, (WINE, None))
    for s in (-1, 1):
        with moving(m, .5):
            mid = [Vector((s * x, y, z)) for x, y, z in ((3, .5, 2), (13, 7, 3), (26, 14, 6), (39, 18.5, 11), (52, 19, 18), (64, 15, 27), (77, 5, 40))]
            front = [Vector((s * x, y, z)) for x, y, z in ((3, .5, -20), (18, 6, -30), (33, 13, -29), (47, 17, -20), (59, 16.5, -6), (70, 11.5, 11))]
            back = [Vector((s * x, y, z)) for x, y, z in ((3, 0, 24), (9, 3, 37), (21, 9, 45), (35, 14, 49), (49, 14.5, 50), (62, 11, 48))]
            for edge, tones in ((front, (GOLD, HONEY)), (back, (HONEY, GOLD))):
                top, low = [m.bm.verts.new(p + UP * .8) for p in mid[:6]], [m.bm.verts.new(p - UP * .8) for p in mid[:6]]
                tip, rim = m.bm.verts.new(mid[6]), [m.bm.verts.new(p) for p in edge]
                faces = [(m.bm.faces.new((top[0], rim[0], low[0])), PINE2, PLAIN)]
                for k in range(6):
                    if k < 5:
                        notch = m.bm.verts.new(((edge[k] + edge[k + 1]) / 2).lerp((mid[k] + mid[k + 1]) / 2, .24))
                    for row in (top, low):
                        look = (RED if k > 3 else tones[k % 2], SOFT)
                        if k < 5:
                            faces += [(m.bm.faces.new(three),) + look for three in ((row[k], rim[k], notch), (row[k], notch, row[k + 1]), (row[k + 1], notch, rim[k + 1]))]
                        else:
                            faces.append((m.bm.faces.new((row[5], rim[5], tip)),) + look)
                # The seam along the middle, inside the thick vein.
                for k in range(5):
                    faces.append((m.bm.faces.new((top[k], top[k + 1], low[k + 1], low[k])), PINE, PLAIN))
                faces.append((m.bm.faces.new((top[5], tip, low[5])), PINE, PLAIN))
                close(m, faces)
                for k in range(1, 6):
                    limb(m, [mid[k - 1].lerp(mid[k], .55), edge[k]], [1.9 - k * .16, .5], PINE if k < 5 else WINE, 4, .8)
            limb(m, mid, [3.6, 3.0, 2.5, 2.1, 1.7, 1.2, 0], [PINE, PINE, PINE, PINE, PINE, WINE], 5)
        # Two feelers curl forwards beside the mouth.
        blade(m, [((s * 5, -1, -44), (s * 7, -1, -34), 1.6), ((s * 11, -2, -54), (s * 12, -3, -46), 1.2), ((s * 9, -5, -64), (s * 9, -6, -58), .3)], UP, [RED, WINE])
        m.rock(s * 8.2, 2.4, -36, 2.4, 2.0, 2.8, EYE, None, 1, 0, GLOW)
        for z in (-26, -15, -4, 7, 18):
            p, out = on(spine, z, -38 if s > 0 else 218)
            spot(m, p, out, 1.7, (EYE, GLOW))
    with moving(m, .7):
        limb(m, [(0, -1, 36), (0, -1.5, 56), (0, -1.5, 76), (0, -1, 98)], [3.2, 2.2, 1.6, 1.0], [PINE2, PINE, PINE], 5)
        for z, long, look in ((50, 19, HONEY), (63, 16, GOLD), (76, 12, HONEY)):
            for s in (-1, 1):
                blade(m, [((0, -1.5, z - 3), (0, -1.5, z + 3), .8), ((s * long * .5, .5, z + 1), (s * long * .42, .5, z + 10), .7), ((s * long, 0, z + 14), (s * long, 0, z + 14), 0)], UP, (look, SOFT))
        blade(m, [((-1, -1, 92), (1, -1, 92), .8), ((-7, -.5, 104), (7, -.5, 104), .8), ((0, 0, 124), (0, 0, 124), 0)], UP, [(RED, SOFT), (RED, SOFT)])
    facts(m, .92, middle=True, floats=True, wing=5, tail=34)


def canopy_small(m):
    """A bird with wings in two broad steps, a crest of two long blades that sweep back over
    its shoulders, and two tail wires with a flag at each end."""
    RED, BLUE, YELLOW, DARK, EYE = "e8323a", "1f6fe0", "ffd02a", "1b2233", "f4ffc0"
    skin(m, [[Vector((0, .1, -3.5))], hoop(-2.3, .4, .4, .42, 5), hoop(-1.5, .4, .6, .64, 5), hoop(-.1, .1, .8, .8, 5), hoop(1.5, 0, .34, .32, 5)], [DARK, DARK, (RED, SOFT), (RED, SOFT)])
    for s in (-1, 1):
        gem(m, (s * .4, .5, -2.0), .14, .18, .26, (EYE, GLOW))
        leaf(m, [(s * .15, .75, -2.1), (s * .5, 1.75, -.9), (s * 1.0, 2.3, 1.0), (s * .35, 1.1, -.7)], .16, (YELLOW, SOFT))
        with moving(m, .5):
            leaf(m, [(s * .3, .3, -1.3), (s * 2.2, 1.0, -2.1), (s * 2.9, 1.1, -.2), (s * 1.9, .7, 1.5), (s * .3, .1, .9)], .3, (BLUE, SOFT))
            leaf(m, [(s * 2.2, 1.0, -2.1), (s * 4.0, 1.2, -1.7), (s * 5.3, 1.0, .4), (s * 3.8, 1.0, 1.0), (s * 2.9, 1.1, -.2)], .22, [(BLUE, SOFT), (YELLOW, SOFT), (YELLOW, SOFT), (YELLOW, SOFT), (BLUE, SOFT)])
    with moving(m, .7):
        for s in (-1, 1):
            limb(m, [(s * .12, 0, 1.2), (s * .8, 0, 4.0)], [.17, .08], RED, 3)
            leaf(m, [(s * .7, 0, 3.7), (s * 1.6, .1, 4.7), (s * 1.1, 0, 5.7), (s * .55, 0, 4.8)], .18, (YELLOW, SOFT))
    facts(m, .95, wing=.3, tail=1.3)


def canopy_local(m):
    """A small climber with long arms and a tail for holding on, pale with dark hands and a
    dark face, in a cloak of gold and teal leaves from the big trees."""
    HIDE, HIDE2, DARK, TEAL, GOLD, DEEP, CREST, EYE = "f0e6c4", "cdb99a", "35142f", "1fa898", "ffc23c", "0f6a68", "ff6a2a", "86ffcc"
    skin(m, [disc(1.05, .6, .55, 6), disc(1.8, .85, .75, 6), disc(3.0, .78, .66, 6, z=-.15), disc(3.7, .45, .45, 6, z=-.3)], lambda i, j, p: HIDE if p.z < 0 else HIDE2)
    for s, part in ((-1, .1), (1, .3)):
        with moving(m, part):
            limb(m, [(s * .45, 1.65, 0), (s * 1.15, 1.45, -.8), (s * 1.0, .3, -.15)], [.5, .38, .2], [HIDE2, DARK], 5)
            for x, z in ((-.4, -1.1), (.4, -1.15), (0, .8)):
                limb(m, [(s * 1.0, .28, -.1), (s * 1.0 + x, .08, z - .1)], [.26, .1], DARK, 3)
    with moving(m, .6):
        # A narrow head that is all jaw in front and runs out into a crest behind.
        skin(m, [hoop(-1.95, 3.95, .24, .2, 5), hoop(-1.2, 4.2, .52, .5, 5), hoop(-.35, 4.4, .62, .66, 5), hoop(.55, 4.85, .2, .62, 5), [Vector((0, 5.6, 2.4))]], lambda i, j, p: DARK if i < 2 else HIDE if i == 2 else CREST)
        limb(m, [(0, 3.4, -.1), (0, 4.3, -.35)], [.44, .46], HIDE2, 5)
        for s in (-1, 1):
            stud(m, (s * .42, 4.42, -1.0), (s * .9, .25, -.8), .2, .12, DARK, (EYE, GLOW), 4, .85)
    # The cloak: long leaves over its back and shoulders, short ones round the neck.
    for a, y, low, r, long, look in ((60, 3.8, .9, 1.9, .95, DEEP), (120, 3.8, .9, 1.9, .95, DEEP), (90, 3.9, .5, 2.05, .95, TEAL), (14, 3.75, 1.5, 1.95, .9, TEAL), (166, 3.75, 1.5, 1.95, .9, TEAL)):
        c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
        way, across = Vector((c, 0, d)), Vector((-d, 0, c))
        middle = way * r * .85 + UP * (y * .55 + low * .45)
        leaf(m, [way * .3 + UP * y, middle + across * long, way * r + UP * low, middle - across * long], .3, look, DEEP)
    for a in (-62, -118, 0, 180, 60, 120):
        c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
        way, across = Vector((c, 0, d)), Vector((-d, 0, c))
        leaf(m, [way * .25 + UP * 4.0, way * .9 + UP * 3.6 + across * .74, way * 1.5 + UP * 2.6, way * .9 + UP * 3.6 - across * .74], .2, GOLD)
    with moving(m, .7):
        limb(m, [(0, 1.4, .5), (0, .7, 1.8), (0, 1.1, 2.9), (0, 2.2, 3.1), (0, 2.6, 2.3)], [.32, .26, .22, .18, 0], [HIDE2, HIDE2, DARK, DARK], 4)
    limb(m, [(-.6, 3.35, -.1), (-1.85, 2.6, -.1), (-1.6, 1.2, -.95)], [.34, .27, .19], [HIDE, DARK], 4)
    hand(m, (-1.6, 1.1, -1.0), (.1, -1, -.4), .3, DARK)
    with moving(m, .8):
        limb(m, [(.6, 3.35, -.1), (1.9, 2.7, .1), (2.15, 1.35, -.35)], [.38, .3, .22], [HIDE, DARK], 4)
        hand(m, (2.16, 1.2, -.4), (.05, -1, -.2), .38, DARK, (0, 0, 1))
    facts(m, 1.04, hip=1.65, neck=(3.7, -.2), tail=.8, shoulder=(.7, 3.35, -.1), hand=(2.2, .7, -.5))


def canopy_throw(m):
    """A nut as big as a helmet, still in half of its spiked husk."""
    HUSK, NUT, BAND = "1f9a72", ("ff8a1c", SOFT), ("ffd02a", GLOW)
    skin(m, [[Vector((0, -1.15, 0))], disc(-.55, .75, .75, 6), disc(.1, 1.0, 1.0, 6), disc(.35, 1.0, 1.0, 6)], [NUT, NUT, BAND], (None, HUSK))
    skin(m, [[Vector((math.cos(a) * r, y, math.sin(a) * r)) for i in range(6) for a in [math.tau * (i + .5) / 6] for r, y in [(1.35, .1) if i % 2 else (1.1, .55)]], disc(.95, .6, .6, 6), [Vector((.15, 1.5, 0))]], HUSK)
    facts(m)


# --- The storm rigs --------------------------------------------------------------
def rigs_giant(m):
    """A sea serpent as pale as bone with an armored head, bent to the arc of its own leap. A
    red sail runs down its whole back and long rays stream from its crown."""
    PALE, SILVER, BLUE, DEEP, RED, CORAL, MOUTH, LIGHT = "f2f6f2", "a9c6cf", "2f7391", "12384c", "e3203a", "ff5a3c", "7a1226", "58ffd8"
    long, bend = 226.0, 136.0
    half = long / bend / 2

    def at(s, up=0.0, x=0.0):
        """So many metres behind the nose, this high over the middle of the body."""
        a = s / bend - half
        return Vector((x, math.cos(a) * (bend + up), math.sin(a) * (bend + up)))

    def girth_at(s):
        t = (s - 38) / (204 - 38)
        return 13.0 * (1 - t) ** .85 * (1 + .28 * t) + 2.0

    def slice_of(s, w, top, low, n=10):
        return [at(s, (top if math.sin(a) > 0 else -low) * abs(math.sin(a)) ** .9, math.cos(a) * w) for j in range(n) for a in [math.tau * (j + .5) / n]]

    high = lambda j, n=10: round(math.sin(math.tau * (j + 1) / n), 2)
    with moving(m, .7):
        cuts = [36 + 168 * i / 14 for i in range(15)]
        def coat(i, j, p):
            u = high(j)
            if i % 4 == 2:
                return BLUE if u > -.5 else DEEP
            return PALE if u > .5 else SILVER if u > -.1 else BLUE if u > -.8 else DEEP
        skin(m, [slice_of(s, girth_at(s) * .88, girth_at(s), girth_at(s)) for s in cuts], coat)
        # The head: a heavy upper half, and a jaw that hangs open.
        skin(m, [slice_of(0, 3.5, 2.6, -.8), slice_of(7, 8.5, 6, 0), slice_of(19, 12.5, 10.5, 0), slice_of(31, 15, 15, 3), slice_of(40, 13.6, 16, 9)],
            lambda i, j, p: (MOUTH if i < 3 else DEEP) if j > 4 else (PALE if high(j) > .5 else SILVER) if i != 2 else PALE, (PALE, None))
        jaw = lambda s, w, top, low: slice_of(s, w, top, low, 8)
        skin(m, [jaw(4, 4, -6.5, 8.6), jaw(13, 9, -4.5, 9.5), jaw(26, 12, -2, 12), jaw(40, 11.5, 4, 14.5)], lambda i, j, p: MOUTH if j < 3 and i < 2 else SILVER if j in (3, 7) or i == 0 else BLUE, (SILVER, None))
        for side in (-1, 1):
            # Teeth above and below, an eye, and two plates that flare behind the cheek.
            for s, x, up, down in ((4, 5.5, .8, 6), (11, 9, .6, 5), (18, 11, .4, 4)):
                limb(m, [at(s, up, side * x), at(s - 1, up - down, side * x * .96)], [1.4, 0], PALE, 3)
            for s, x, up in ((7, 5.4, -6.4), (15, 8.6, -5)):
                limb(m, [at(s, up, side * x), at(s - 1, up + 4.6, side * x)], [1.2, 0], PALE, 3)
            p = at(24, 6.4, side * 12.6)
            m.rock(p.x, p.y, p.z, 2.6, 2.4, 3.2, LIGHT, None, 1, 0, GLOW)
            blade(m, [(at(28, 9, side * 12), at(33, -5, side * 12), 1.6), (at(38, 13, side * 18), at(42, -5, side * 18), 1.2), (at(50, 15, side * 23), at(51, 6, side * 23), .3)], X, [SILVER, RED])
            for s in range(50, 196, 13):
                r = girth_at(s)
                spot(m, at(s, r * .04, side * r * .9), Vector((side, 0, 0)), 2.4 - (s - 50) * .009, (LIGHT, GLOW))
            # Two pairs of long fins.
            for s, reach, wide in ((58, 40, 13), (128, 24, 9)):
                r = girth_at(s) * .5
                blade(m, [(at(s - 5, -3, side * r), at(s - 5 + wide, -3, side * r), 1.8), (at(s + 4, -5, side * (r + reach * .5)), at(s + 4 + wide * .8, -6, side * (r + reach * .45)), 1.2), (at(s + 21, -11, side * (r + reach)), at(s + 24, -11, side * (r + reach)), .3)], UP, [RED, CORAL])
        # The sail: high behind the head, every second ray stands out.
        rays = [(30, 8)] + [(38 + i * 9.4, (22 - i * .95) * (1.0 if i % 2 == 0 else .62)) for i in range(17)] + [(200, 3)]
        blade(m, [(at(s, girth_at(max(s, 38)) - 2.5), at(s + tall * .42, girth_at(max(s, 38)) + tall), 1.1) for s, tall in rays], X, lambda i, j, p: (CORAL, SOFT) if i % 2 else RED)
        for x, s, up, trail in ((0, 26, 13, 58), (4, 24, 12, 48), (-4, 24, 12, 48)):
            limb(m, [at(s, up, x), at(s + trail * .16, up + 16, x * 2), at(s + trail * .5, up + 27, x * 2.8), at(s + trail, up + 29, x * 3.2)], [1.7, 1.3, 1.1, 0], [RED, RED, CORAL], 4)
        # The tail: a tall crescent.
        for way, tall in ((1, 26), (-1, 19)):
            blade(m, [(at(196, 0), at(207, 0), 1.6), (at(205, way * tall * .5), at(215, way * tall * .42), 1.2), (at(222, way * tall), at(225, way * tall * .97), .3)], X, [RED, CORAL])
    facts(m, 1.0, middle=True, floats=True, tail=at(26).z, arc=(0, 0, bend))


def rigs_small(m):
    """A storm bird: a pale body between two very long, narrow wings, a short pair behind its
    head to steer with, a hooked beak and a tail split in two."""
    PALE, SLATE, RED, DARK, EYE = ("f2f6f2", SOFT), "4a6478", ("ff4524", SOFT), "161c26", "fff0a0"
    skin(m, [hoop(-2.9, .3, .3, .34, 5), hoop(-2.1, .38, .48, .52, 5), hoop(-.5, .1, .78, .8, 5), hoop(1.4, .05, .46, .42, 5), [Vector((0, .15, 2.6))]], lambda i, j, p: DARK if i == 0 and p.y > .3 else PALE)
    limb(m, [(0, .28, -2.8), (0, .2, -4.0), (0, -.35, -4.4)], [.32, .22, 0], RED, 4)
    for s in (-1, 1):
        gem(m, (s * .36, .42, -2.45), .14, .16, .24, (EYE, GLOW))
        with moving(m, .5):
            leaf(m, [(s * .3, .5, -2.0), (s * 1.9, .9, -1.9), (s * 2.2, .9, -1.2), (s * .4, .45, -1.4)], .18, RED)
            # Narrow and in two steps: up and forwards to the wrist, then far out and back.
            leaf(m, [(s * .3, .2, -.9), (s * 3.3, 1.35, -1.5), (s * 3.6, 1.3, -.3), (s * .3, .1, .9)], .3, SLATE, PALE)
            leaf(m, [(s * 3.3, 1.35, -1.5), (s * 6.6, 1.0, -.5), (s * 6.4, .95, .45), (s * 3.6, 1.3, -.3)], .24, SLATE, PALE)
            leaf(m, [(s * 6.6, 1.0, -.5), (s * 9.2, .4, 1.9), (s * 6.4, .95, .45)], .18, RED)
    with moving(m, .7):
        for s in (-1, 1):
            leaf(m, [(s * .1, .1, 1.4), (s * 1.1, .1, 3.1), (s * 1.9, .1, 5.0), (s * .5, .1, 3.3)], .22, RED)
    facts(m, .95, wing=.4, tail=1.5)


GIANTS = [wrecks_giant, canopy_giant, rigs_giant]
ANIMALS = [wrecks_small, canopy_small, rigs_small]
LOCALS = [wrecks_local, canopy_local]
THROWN = [wrecks_throw, canopy_throw]
## The coats for creatures.gd, in its format: [pattern as in the shader, body, marks, second color].
COATS = {
    "wrecks_small": {"second_was": "ffb02e", "waist": 1.9, "coats": [[0, "ffffff", "ffffff", "ffffff"],
        [1, "2f7fc4", "16233c", "f4ecd8"], [2, "e9a13b", "5a2a1c", "c8322e"], [4, "5a2f7a", "ffc021", "ff6a3c"],
        [1, "1f9a8c", "123c40", "ffc94a"], [3, "f0d9b0", "b5402a", "2f479c"]]},
    "canopy_small": {"second_was": "ffd02a", "waist": .2, "coats": [[0, "ffffff", "ffffff", "ffffff"],
        [1, "f7f3e0", "1b2233", "ff5a3c"], [2, "ff9f1c", "8c1a38", "3fc8ff"], [3, "f7f3e0", "e3303c", "1b2233"],
        [1, "5ad8ff", "1b3fa0", "ffd02a"], [4, "b03ad0", "ffd02a", "7dffb0"], [2, "ffe14a", "1b2233", "e3303c"]]},
    "rigs_small": {"second_was": "ff4524", "waist": .3, "coats": [[0, "ffffff", "ffffff", "ffffff"],
        [1, "f2f6f2", "33475a", "ffb52e"], [3, "f2f6f2", "7a2436", "ffd24a"], [2, "ffe9c4", "4a6478", "3fe0d0"]]},
}
## For the pictures: top of the sky, horizon, ground, how bright the sun is, and what is
## behind the small ones. The first four come from the world's own .json once there is one.
LOOKS = {"wrecks": ["7fb2cf", "f1e4d4", "d8cfde", 2.6, "d8cfde"], "canopy": ["8fd0c0", "f3e6c0", "bfe3cf", 2.0, "7d5a5e"], "rigs": ["0c1a1f", "64867e", "0a1c19", 0.75, "4e6c66"]}
for kind, look in LOOKS.items():
    path = os.path.join(HERE, "..", "worlds", kind + ".json")
    if os.path.exists(path):
        kit = json.load(open(path, encoding="utf-8"))
        look[:4] = kit["look"]["clear"][0], kit["look"]["clear"][1], kit["ground"].get("flat", look[2]), kit["look"]["bright"]


# --- new_worlds.json and the extra pictures ------------------------------------------
def write_facts():
    with open(os.path.join(HERE, "new_worlds.json"), "w", newline="\n") as f:
        f.write("{\n" + ",\n".join('  "%s": %s' % (n, json.dumps(FACTS[n])) for n in FACTS) + "\n}\n")
    print("SAVED", os.path.join(HERE, "new_worlds.json"))


def moved(name, beat, throwing=0.0, flap=.5, sway=.16, low=0.0):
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
            a = math.sin(beat - out / long) * flap
            y += out * math.sin(a)
            x -= math.copysign(out * (1 - math.cos(a)), x)
        elif .55 < p < .65:
            y, z = turned(math.sin(beat * .5) * .09 - low * .95, y, z, f["neck"])
        elif .65 < p < .75:
            x += math.sin(beat - z / long * 5) * max(z - f["tail"], 0) * sway
        elif p > .75 and throwing:
            a = math.sin(throwing * 5.2) * .9
            a += (-2.3 - a) * smooth(.35, .6, throwing)
            y, z = turned(-a * (1 - smooth(.75, 1, throwing)), y, z, f["shoulder"][1:])
        v.co = (x, -z, y)
    made = bpy.data.objects.new(name + "_moved", data)
    bpy.context.scene.collection.objects.link(made)
    return made


def game_paint(coat=None, second_was=None, waist=0.0):
    """Paint as the game shows it, faces seen from outside only. coat: one row of COATS, put
    on as fragment() in the shader does it."""
    paint = bpy.data.materials.new("Game")
    paint.use_nodes = True
    paint.use_backface_culling = True
    nodes, links = paint.node_tree.nodes, paint.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    color, uv, split = nodes.new("ShaderNodeVertexColor"), nodes.new("ShaderNodeUVMap"), nodes.new("ShaderNodeSeparateXYZ")
    color.layer_name = "Color"
    def do(kind, a, b=0.0):
        node = nodes.new("ShaderNodeMath")
        node.operation = kind
        for i, value in enumerate((a, b)):
            links.new(value, node.inputs[i]) if hasattr(value, "links") else setattr(node.inputs[i], "default_value", value)
        return node.outputs[0]
    def mix(on, a, b):
        node = nodes.new("ShaderNodeMix")
        node.data_type = "RGBA"
        links.new(on, node.inputs["Factor"])
        for value, socket in ((a, [s for s in node.inputs if s.name == "A" and s.type == "RGBA"][0]), (b, [s for s in node.inputs if s.name == "B" and s.type == "RGBA"][0])):
            links.new(value, socket) if hasattr(value, "links") else setattr(socket, "default_value", value)
        return [s for s in node.outputs if s.type == "RGBA"][0]
    links.new(uv.outputs[0], split.inputs[0])
    shown = color.outputs[0]
    if coat and coat[0]:
        where, xyz = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ")
        links.new(where.outputs["Object"], xyz.inputs[0])
        x, y, z = xyz.outputs[0], xyz.outputs[2], do("MULTIPLY", xyz.outputs[1], -1.0)
        if coat[0] == 1:
            on_it = do("GREATER_THAN", do("SINE", do("ADD", do("MULTIPLY", z, 3.4), .6)), .1)
        elif coat[0] == 2:
            v = do("MULTIPLY", do("ADD", y, do("MULTIPLY", do("ABSOLUTE", x), .7)), 1.25)
            u = do("ADD", do("MULTIPLY", z, 1.25), do("MULTIPLY", do("FLOORED_MODULO", do("FLOOR", v), 2.0), .5))
            u, v = [do("SUBTRACT", do("SUBTRACT", c, do("FLOOR", c)), .5) for c in (u, v)]
            on_it = do("LESS_THAN", do("SQRT", do("ADD", do("MULTIPLY", u, u), do("MULTIPLY", v, v))), .3)
        elif coat[0] == 3:
            on_it = do("GREATER_THAN", y, waist)
        else:
            on_it = do("LESS_THAN", do("ABSOLUTE", do("SUBTRACT", y, waist)), .3)
        away = nodes.new("ShaderNodeVectorMath")
        away.operation = "DISTANCE"
        links.new(color.outputs[0], away.inputs[0])
        away.inputs[1].default_value = rgb(second_was)[:3]
        dressed = mix(do("LESS_THAN", away.outputs["Value"], .12), mix(on_it, rgb(coat[1]), rgb(coat[2])), rgb(coat[3]))
        shown = mix(do("LESS_THAN", split.outputs[0], .1), dressed, color.outputs[0])
    strength = do("ADD", do("MULTIPLY", do("LESS_THAN", split.outputs[0], .1), 1.2), do("MULTIPLY", do("LESS_THAN", split.outputs[0], .4), .5))
    links.new(shown, shader.inputs["Base Color"])
    links.new(shown, shader.inputs["Emission Color"])
    links.new(strength, shader.inputs["Emission Strength"])
    shader.inputs["Roughness"].default_value = .8
    return paint


def looks(folder):
    """The sheets of pictures, see the top of this file."""
    scene = bpy.context.scene
    for o in list(bpy.data.objects):
        if o.name not in FACTS:
            bpy.data.objects.remove(o)
    plain = game_paint()
    for name in FACTS:
        o = bpy.data.objects[name]
        o.data.materials.clear()
        o.data.materials.append(plain)
        o.scale, o.location, o.hide_render = (1, 1, 1), (0, 0, 0), True
    scene.view_settings.view_transform = "Standard"
    camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
    camera.data.clip_end = 20000
    sun, fill = [bpy.data.objects.new(n, bpy.data.lights.new(n, "SUN")) for n in ("Light", "Fill")]
    for made in (camera, sun, fill):
        scene.collection.objects.link(made)
    fill.data.energy, fill.data.use_shadow, fill.rotation_euler = .9, False, (math.radians(105), 0, math.radians(60))
    scene.camera = camera

    def shot(wide, high):
        scene.render.resolution_x, scene.render.resolution_y = wide, high
        scene.render.filepath = os.path.join(folder, "_tile.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath)
        got = numpy.empty(wide * high * 4, dtype=numpy.float32)
        image.pixels.foreach_get(got)
        bpy.data.images.remove(image)
        os.remove(scene.render.filepath)
        return got.reshape(high, wide, 4)

    def sheet(name, rows):
        most = max(len(r) for r in rows)
        whole = numpy.concatenate([numpy.concatenate(r + [numpy.ones_like(r[0])] * (most - len(r)), axis=1) for r in reversed(rows)], axis=0)
        image = bpy.data.images.new(name, whole.shape[1], whole.shape[0])
        image.pixels.foreach_set(whole.ravel())
        image.filepath_raw, image.file_format = os.path.join(folder, name + ".png"), "PNG"
        image.save()
        print("PICTURES", image.filepath_raw)

    # The giants: from the side, from in front, from the road below or beside it, and moved.
    sky = bpy.data.worlds.new("Dome")
    sky.use_nodes = True
    nodes, links = sky.node_tree.nodes, sky.node_tree.links
    where, split, ramp = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeValToRGB")
    links.new(where.outputs["Generated"], split.inputs[0])
    links.new(split.outputs[2], ramp.inputs[0])
    links.new(ramp.outputs[0], nodes["Background"].inputs[0])
    seen, pick, pale = nodes.new("ShaderNodeLightPath"), nodes.new("ShaderNodeMixShader"), nodes.new("ShaderNodeBackground")
    links.new(seen.outputs["Is Camera Ray"], pick.inputs[0])
    links.new(pale.outputs[0], pick.inputs[1])
    links.new(nodes["Background"].outputs[0], pick.inputs[2])
    links.new(pick.outputs[0], next(n for n in nodes if n.type == "OUTPUT_WORLD").inputs["Surface"])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0, .6
    scene.world = sky
    bpy.ops.mesh.primitive_plane_add(size=30000)
    ground = bpy.context.object
    land = bpy.data.materials.new("Land")
    land.use_nodes = True
    ground.data.materials.append(land)
    land = next(n for n in land.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    land.inputs["Roughness"].default_value, land.inputs["Specular IOR Level"].default_value = 1.0, 0.0
    sun.rotation_euler, camera.data.angle = (math.radians(50), 0, math.radians(62)), math.radians(38)
    rows = []
    for make in GIANTS:
        name = make.__name__
        top, low, floor, bright, _ = LOOKS[name.split("_")[0]]
        ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = rgb(low), rgb(top)
        land.inputs["Base Color"].default_value = rgb(floor)
        sun.data.energy = 1.2 + bright
        pale.inputs[0].default_value = tuple(.35 + .4 * c for c in rgb(low)[:3]) + (1,)
        made, got = bpy.data.objects[name], FACTS[name]
        points = [v.co for v in made.data.vertices]
        bottom = min(p.z for p in points)
        floats = bottom < -5
        ground.location.z = bottom - 200 if floats else 0
        size = max(got["length"], got["height"] * 1.5, 2 * max(p.x for p in points))
        middle = Vector((0, 0, bottom + got["height"] / 2))
        poses = [moved(name, beat, 0, .3, .03 if "arc" in got else .12 if floats else .08) for beat in (math.pi / 2, -math.pi / 2)]
        row = []
        for show, turn, up in ((made, 90, 4), (made, 38, -20 if floats else 7), (poses[0], 140, 24), (poses[1], 62, -50 if floats else 2)):
            for thing in [made] + poses:
                thing.hide_render = thing != show
            a, b = math.radians(90 - turn), math.radians(up)
            camera.location = middle + Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))) * size * 1.8
            camera.location.z = max(camera.location.z, ground.location.z + 4)
            camera.rotation_euler = (middle - camera.location).to_track_quat("-Z", "Y").to_euler()
            row.append(shot(640, 400))
        rows.append(row)
        for thing in poses:
            bpy.data.objects.remove(thing)
        made.hide_render = True
    sheet("new_worlds_views", rows)
    bpy.data.objects.remove(ground)

    # The others, each on the color of its world.
    world = bpy.data.worlds.new("Plain")
    world.use_nodes = True
    scene.world = world
    sun.data.energy, sun.rotation_euler, camera.data.type = 2.6, (math.radians(48), 0, math.radians(200)), "ORTHO"

    def tile(o, turn, tilt=12, size=300):
        """turn: 0 from its front, 90 from its side."""
        for other in bpy.data.objects:
            other.hide_render = other.type == "MESH" and other is not o
        world.node_tree.nodes["Background"].inputs[0].default_value = rgb(LOOKS[o.name.split("_")[0]][4])
        look = Matrix.Rotation(math.pi - math.radians(turn), 3, "Z") @ Matrix.Rotation(math.pi / 2 - math.radians(tilt), 3, "X")
        points = [look.transposed() @ v.co for v in o.data.vertices]
        low, high = [[f(p[i] for p in points) for i in range(3)] for f in (min, max)]
        middle = look @ Vector([(low[i] + high[i]) / 2 for i in range(3)])
        camera.location, camera.rotation_euler = middle + look @ Vector((0, 0, 400)), look.to_euler()
        camera.data.ortho_scale = max(high[0] - low[0], high[1] - low[1]) * 1.12
        return shot(size, size)

    rows = []
    for make in ANIMALS:
        o = bpy.data.objects[make.__name__]
        flies = "wing" in FACTS[o.name]
        last = moved(o.name, -1.4) if flies else moved(o.name, 0, low=1.0)
        rows.append([tile(o, 35), tile(o, 90, 6), tile(o, 0, 8), tile(o, 60, -40 if flies else 50), tile(moved(o.name, 1.4), 65, 20), tile(last, 65, 10)])
    sheet("new_worlds_looks_animals", rows)
    rows = []
    for make in LOCALS:
        o = bpy.data.objects[make.__name__]
        rows.append([tile(o, 25), tile(o, 90, 6), tile(o, 200), tile(moved(o.name, 1.4, .3), 65), tile(moved(o.name, 1.4, .62), 65), tile(bpy.data.objects[o.name.replace("local", "throw")], 30)])
    sheet("new_worlds_looks_locals", rows)
    rows = []
    for name, has in COATS.items():
        o, row = bpy.data.objects[name], []
        for coat in has["coats"]:
            o.data.materials[0] = game_paint(coat, has["second_was"], has["waist"])
            row.append(numpy.concatenate([tile(o, 60, -30 if "wing" in FACTS[name] else 12, 260), tile(o, 60, 35, 260)], axis=0))
        rows.append(row)
    sheet("new_worlds_coats", rows)


run("new_worlds", GIANTS + ANIMALS + LOCALS + THROWN)
write_facts()
if len(ARGS) > 1:
    looks(ARGS[1])
