"""Drowned fleet: the coast of the ship graveyard's world at dusk. What stands here is of the
same fleet as in wrecks.py, but it has rusted from below, and weed hangs from it. The people
who take it apart live on stilts: their gear is amber, their work lamps cyan, their homes warm.
  blender -b --factory-startup -P art/scenery/worlds/wrecks_tide.py -- <folder for the .glb> [<folder for pictures>]
Everything stands in shallow, still water: its surface is at y = 0, feet go down to y = -8. weed_ribs goes over the road and net_pole stands right behind its wall, both at true
size: seen from the road the water is at about y = -31.
The tools and the livery of the hulls are those of wrecks.py.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# The fleet's paint, and the same paint after years of sun, as in wrecks.py. The blue is much
# stronger than there: the orange light here turns that one gray, and this one into it.
BLUE, BLUE_PALE, BLUE_DARK = "285cac", "5c94d6", "1d4482"
RED, RED_PALE, RED_DARK = "9c3f2b", "bf7158", "5f2722"
CHALK, CHALK_DIM, ROOF = "e9e2d5", "b6adb0", "988fa2"
RIB, FLOOR, INSIDE, DARK = "352f40", "786f86", "28222f", "14121b"
AMBER, INK, CYAN, EMBER, HOT = "f2a51c", "1c1a25", "3fe9ff", "ff6418", "ffa878"
# What the tide did to it: rust from below, browner than the amber of the gear, and weed.
RUST, RUST_LIT, RUST_DARK = "9a4c33", "c2754c", "5c2e2c"
WEED, WEED_LIT, WEED_DARK = "1f8a74", "55c08c", "154a48"
# Wet sand, dry reeds, and the lanterns of the homes.
SAND, SAND_LIT, SAND_SHADE = "4b3441", "6d4c55", "33222f"
STEM, STRAW, PLUME = "a0703a", "dcae62", "f6dcaa"
LANTERN = "ffb84a"


# --- Tools, as in wrecks.py ---------------------------------------------------------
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
                    face(m, edge, rim(i, j) if callable(rim) else rim, middle(edge) - whole)


def skin(m, rings, paint, first=DARK, last=DARK):
    """Rings joined to one closed body. paint(band, place) gives the look of a face."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, n = [], len(rings[0])
    for i in range(len(rows) - 1):
        for j in range(n):
            got = paint(i, j) if callable(paint) else paint
            faces.append((m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    for row, got in ((rows[0], first), (rows[-1], last)):
        faces.append((m.bm.faces.new(row),) + (got if isinstance(got, tuple) else (got, PLAIN)))
    m.finish_faces(faces)


def prism(m, points, off, look, side=None, back=None):
    """A flat piece of any outline, `off` thick."""
    points, off = [Vector(p) for p in points], Vector(off)
    normal = sum((a.cross(b) for a, b in zip(points, points[1:] + points[:1])), Vector())
    if normal.dot(off) < 0:
        normal = -normal
        points.reverse()
    face(m, points, look, -off)
    face(m, [p + off for p in points], back or look, off)
    for a, b in zip(points, points[1:] + points[:1]):
        face(m, [a, b, b + off, a + off], side or look, (b - a).cross(normal))


def bar(m, points, wide, thick, across, paint, cap=None):
    """A square beam bent through points. wide goes along `across`, thick square to it; both
    are one size or one per point. paint: a colour, a list for its four sides, or
    paint(band, side). The first side is the one along x across of its way, the third the other."""
    points, across = [Vector(p) for p in points], Vector(across).normalized()
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        out = along.cross(across).normalized()
        w = (wide[i] if isinstance(wide, (list, tuple)) else wide) / 2
        t = (thick[i] if isinstance(thick, (list, tuple)) else thick) / 2
        rings.append([p + across * w * a + out * t * b for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))])
    looks = paint if callable(paint) else (lambda i, j: paint[j]) if isinstance(paint, list) else lambda i, j: paint
    skin(m, rings, looks, cap or looks(0, 1), cap or looks(len(points) - 2, 1))


def turned(m, start, along, profile, n, colors, kinds=PLAIN, spin=0.0, end=None, end_kind=PLAIN):
    """A round thing about a line. profile: (radius, metres along the line)."""
    start, along = Vector(start), Vector(along).normalized()
    side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
    other = along.cross(side)
    m.shape([[start + along * d + (side * math.cos(a) + other * math.sin(a)) * max(r, .02) for i in range(n) for a in [spin + math.tau * (i + .5) / n]] for r, d in profile],
            colors, kinds, True, end, end_kind)


def lamp(m, x, y, z, size=3.0, color=CYAN, tall=None):
    m.box(x, y, z, size, tall or size, size, color, GLOW)


def moved(m, start, matrix):
    """Moves everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = matrix @ v.co


def tilt(pitch=0.0, roll=0.0, yaw=0.0, at=(0, 0, 0)):
    """+x up by pitch, top towards +z by roll, turned by yaw, all in degrees, then put somewhere."""
    return Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(roll), 4, "X") @ Matrix.Rotation(math.radians(pitch), 4, "Z")


## Half of a hull cut across, from the keel up: (sideways, up), for a hull 1 wide and high.
HALF = [(.30, -.95), (.74, -.68), (.97, -.26), (1, -.04), (1, .34), (.80, .66), (.46, .80)]
## The paint round a hull, starting right of the keel and going over the deck.
LIVERY = [RED_DARK, RED, CHALK, BLUE, BLUE, BLUE_PALE, ROOF, BLUE_PALE, BLUE, BLUE, CHALK, RED, RED_DARK, RED_DARK]
FADED = {BLUE: BLUE_PALE, RED: RED_PALE, CHALK: CHALK_DIM, BLUE_PALE: CHALK_DIM}


def around(x, w, h, k=1.0, y=0.0, slip=None):
    """The outline of a hull at x. slip: how far each point is moved along the ship."""
    points = [(a, b) for a, b in HALF] + [(-a, b) for a, b in reversed(HALF)]
    return [Vector((x + (slip[i] if slip else 0), y + b * h * k, a * w * k)) for i, (a, b) in enumerate(points)]


def vane(m, low, high, thick, colors, cuts, across=(0, 0, 1)):
    """A fin. low and high: its front and back edge at the root and at the tip."""
    across, rings = Vector(across), []
    for t in cuts:
        a, b = Vector(low[0]).lerp(Vector(high[0]), t), Vector(low[1]).lerp(Vector(high[1]), t)
        half = across * thick * (1 - .6 * t) / 2
        rings.append([a, a.lerp(b, .3) + half, b, a.lerp(b, .3) - half])
    m.shape(rings, colors)


def gun_house(m, x, y, z, k, turn, lift, lengths):
    """A gun turret of the fleet: a faceted house on a drum, with two barrels."""
    start = len(m.bm.verts)
    m.lathe([(17, -3), (17, 4), (15.5, 5)], 8, [RIB, RIB], cap_color=RIB)
    plan = [(-20, -9), (-12, -17), (12, -15), (21, -8), (21, 8), (12, 15), (-12, 17), (-20, 9)]
    rings = [[Vector((px * a + b, h, pz * a)) for px, pz in plan] for h, a, b in ((4, .96, 0), (8, 1.06, 0), (13, 1.0, -1), (18, .72, -3))]
    skin(m, rings, lambda i, j: (RIB, CHALK if j in (2, 4) else RED, BLUE if j != 3 else BLUE_DARK)[i], RIB, BLUE_PALE)
    along = Vector((math.cos(math.radians(lift)), math.sin(math.radians(lift)), 0))
    for side, long in zip((-6.5, 6.5), lengths):
        turned(m, Vector((14, 11, side)), along, [(3.6, 0), (2.3, 12), (2.2, long)], 5, [RIB, CHALK_DIM], end=DARK)
    moved(m, start, tilt(yaw=turn, at=(x, y, z)) @ Matrix.Scale(k, 4))


# --- What only this shore has -------------------------------------------------------
def tongue(m, a, b, out, tip, light=WEED_LIT, dark=WEED, back=WEED_DARK):
    """One tongue of weed: it holds on along the line a to b, sticks out in the middle and
    ends in a point, hanging or climbing."""
    a, b, tip = Vector(a), Vector(b), Vector(tip)
    c = (a + b) / 2 + Vector(out)
    whole = middle([a, b, c, tip])
    for points, color in (((a, b, c), back), ((a, b, tip), back), ((a, c, tip), light), ((c, b, tip), dark)):
        face(m, points, color, middle(points) - whole)


def strand(m, a, b, out, long, turn=0.0):
    """A long rag of weed that hangs down from the line a to b: full at first, then thin."""
    a, b, out = Vector(a), Vector(b), Vector(out)
    mid = (a + b) / 2
    low, tip = mid + (b - a) * turn - UP * long * .55, mid + (b - a) * turn * .4 + out * .3 - UP * long
    top = [m.bm.verts.new(p) for p in (a, b, mid + out)]
    ring = [m.bm.verts.new(low + d) for d in ((a - mid) * .62, (b - mid) * .5, out * .8)]
    end, made = m.bm.verts.new(tip), [(m.bm.faces.new(top), WEED_DARK, PLAIN)]
    for i, (color, under) in enumerate(((WEED_DARK, WEED_DARK), (WEED, WEED_DARK), (WEED_LIT, WEED))):
        k = (i + 1) % 3
        made += [(m.bm.faces.new((top[i], top[k], ring[k], ring[i])), color, PLAIN), (m.bm.faces.new((ring[i], ring[k], end)), under, PLAIN)]
    m.finish_faces(made)


def fringe(m, points, out, longs, wider=1.15, full=False):
    """Weed that hangs down from an edge, a tongue for each piece of it, or a full strand.
    longs: how long they are, 0 for a gap."""
    points = [Vector(p) for p in points]
    for i, (a, b) in enumerate(zip(points, points[1:])):
        mid, long, o = (a + b) / 2, longs[i % len(longs)], Vector(out)
        if long and full:
            strand(m, mid.lerp(a, wider), mid.lerp(b, wider), o, long, (.12, -.16, .05, -.08)[i % 4])
        elif long:
            tongue(m, mid.lerp(a, wider), mid.lerp(b, wider), o, mid + o * .4 - UP * long)


def collar(m, low, high, look=(WEED_LIT, WEED)):
    """Weed that has grown up something from the water: a belt with a ragged upper edge. low and
    high: its two edges, point by point and going round. Its lower edge stands out."""
    for i in range(len(low)):
        k = (i + 1) % len(low)
        out = (low[i] + low[k]) / 2 - sum(low, Vector()) / len(low)
        face(m, [low[i], low[k], high[k], high[i]], look[i % 2], Vector((out.x, 0, out.z)))


def hull_piece(m, matrix, k, long, looks, rag=(0, 2, -2.5, 1.5, 0)):
    """A piece cut out of a hull, bent as the hull was, its outside towards +z. It hangs from its
    upper edge, which is at the place the matrix gives."""
    curve = [(.74, -.68), (.97, -.26), (1, -.04), (1, .34), (.80, .66)]
    net = [[[matrix @ Vector((x + (rag[j] * k if i == 0 else 0), (b * f - .66) * 41 * k, (a * f - .80) * 42 * k)) for j, (a, b) in enumerate(curve)] for i, x in enumerate((-long / 2, long / 2))] for f in (1, .92)]
    shell(m, net[0], net[1], lambda i, j: looks[j], INSIDE, CHALK_DIM, closed=False)


def skiff(m, x, z, turn, color=RED, light=LANTERN):
    """A small work boat with a cabin and a lamp on it, afloat."""
    start = len(m.bm.verts)
    plan = [(-8, -2), (-7, -3), (3, -3), (9, 0), (3, 3), (-7, 3), (-8, 2)]
    skin(m, [[Vector((px * k, y, pz * k)) for px, pz in plan] for k, y in ((.8, -1.5), (1, 2.4))], color, INSIDE, CHALK)
    m.box(-3, 2, 0, 5, 4.4, 4, CHALK, top=.85, cap_color=INK)
    m.box(-3, 6.4, 0, 1.8, 1.8, 1.8, light, GLOW)
    moved(m, start, tilt(yaw=turn, at=(x, 0, z)))


def cable(m, points, r, color=INK, n=3):
    """A rope or cable through points, in one piece."""
    points = [Vector(p) for p in points]
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = along.cross(Vector((.13, .2, .97)) if abs(along.z) < .8 else UP).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * r for j in range(n) for a in [math.tau * j / n]])
    skin(m, rings, color, color, color)


def sag(p, q, down, steps=4):
    """Points of a rope between two places that hangs through by `down`."""
    p, q = Vector(p), Vector(q)
    return [p.lerp(q, t) - UP * down * 4 * t * (1 - t) for i in range(steps + 1) for t in [i / steps]]


def lantern(m, x, y, z, r, color=LANTERN, n=4, hang=0.0):
    """A lantern whose hook is at y, `hang` below where its rope starts."""
    if hang:
        cable(m, [(x, y + hang, z), (x, y - r * .3, z)], max(.28, r * .16))
    m.lathe([(r * .45, y - r * 2.3), (r, y - r * 1.4), (r * .95, y - r * .6), (r * .2, y)], n, [color, color, INK], x, z, [GLOW, GLOW, PLAIN], cap_color=INK)


def ribbon(m, p, q, wide, normal, color):
    """A flat strip with two sides, for nets."""
    p, q, normal = Vector(p), Vector(q), Vector(normal).normalized()
    half = (q - p).cross(normal).normalized() * wide / 2
    for s in (1, -1):
        off = normal * .02 * s
        face(m, [p - half + off, p + half + off, q + half + off, q - half + off], color, normal * s)


def net(m, at, cols, rows, wide, normal, color=STRAW, rope=None):
    """A net from strips. at(u, v): where it is, with u along it and v from its upper edge down."""
    for i in range(cols + 1):
        ribbon(m, at(i / cols, 0), at(i / cols, 1), wide, normal, color)
    for j in range(rows + 1):
        for k in range(cols):
            ribbon(m, at(k / cols, j / rows), at((k + 1) / cols, j / rows), wide * (1.6 if j in (0, rows) else 1), normal, (rope or color) if j in (0, rows) else color)


def stake(m, p, q, r, r2=None, n=5, wet=5.0, paint=RUST, foot=WEED_DARK, bands=()):
    """A leg from the bottom at p up to q, overgrown up to y = wet. bands: (how far up its dry
    part from 0 to 1, colour from there on)."""
    p, q = Vector(p), Vector(q)
    r2 = r2 or r
    t = (wet - p.y) / (q.y - p.y)
    marks = [(0, foot), (t, paint)] + [(t + (1 - t) * a, c) for a, c in bands] + [(1, None)]
    rings = []
    for k, _ in marks:
        at, rr = p.lerp(q, k), r + (r2 - r) * k
        rings.append([at + Vector((math.cos(a) * rr, 0, math.sin(a) * rr)) for j in range(n) for a in [math.tau * (j + .5) / n]])
    skin(m, rings, lambda i, j: marks[i][1], foot, marks[-2][1])


def shoal(m, x, z, rx, rz, high, n=10, spin=0.0):
    """A low bank of wet sand."""
    wobble = [m.rng.uniform(.9, 1.1) for _ in range(n)]
    c, s = math.cos(spin), math.sin(spin)
    rings = []
    for k, y in ((1.12, -8), (1, 0), (.62, high * .75), (.24, high)):
        rings.append([Vector((x + px * c - pz * s, y, z + px * s + pz * c)) for j in range(n) for a in [math.tau * (j + .5) / n] for px, pz in [(math.cos(a) * rx * k * wobble[j], math.sin(a) * rz * k * wobble[j])]])
    skin(m, rings, lambda i, j: (SAND_SHADE, SAND, SAND_LIT)[i], SAND_SHADE, SAND_LIT)


# --- The landmark ---------------------------------------------------------------
def drowned_prow(m):
    """A sister of the flagship in wrecks.py that sank stern first and leans there: its stern
    deep in the sand, its bow in the sky, the lower jaw of it torn off and hanging. One side is
    torn open over a hundred metres and the decks lie bare. Seen from +z that side is in front."""
    # Built lying down as in wrecks.py: x runs from the tip of the bow to the stern, y is up
    # to its deck, z across. `place` then stands it up, its deck towards +x.
    high = 296.0
    lean = 14
    place = tilt(lean, -4, 0, (14, 0, 0)) @ Matrix.Translation((0, high, 0)) @ Matrix.Rotation(math.radians(-90), 4, "Z")
    at = lambda x, y, z: place @ Vector((x, y, z))
    start = len(m.bm.verts)

    # Rust climbs up it from the water, on each side to another height.
    line = [222, 208, 232, 218, 236, 220, 240, 222, 234, 246, 220, 206, 226, 212]
    luck = {}

    def paint(xs, stripes=None):
        def look(i, j):
            x = (xs[i] + xs[i + 1]) / 2
            if x > line[j]:
                return RUST_DARK if x > line[j] + 38 else RUST if j % 2 else RUST_LIT
            if (round(x), j) not in luck:
                luck[round(x), j] = m.rng.random()
            color = stripes[i] if stripes and i in stripes and j in (3, 4, 5, 7, 8, 9) else CHALK if 130 < x < 144 and j in (0, 12, 13) else LIVERY[j]
            return FADED.get(color, color) if luck[round(x), j] < .13 else color
        return look

    # The bow: two jaws, as all ships of the fleet have. The lower one broke off its hinge and
    # hangs down from it.
    upper, lower = [(1, .06), (1, .34), (.80, .66), (.46, .80)], [(.30, -.95), (.74, -.68), (.97, -.30)]

    def jaw(half, stations, colors):
        rings = [[Vector((x, y + b * h, a * w)) for a, b in half + [(-a, b) for a, b in reversed(half)]] for x, w, h, y in stations]
        skin(m, rings, lambda i, j: colors[i][j] if isinstance(colors[i], list) else colors[i], CHALK_DIM, DARK)
    top = [BLUE, BLUE, BLUE_PALE, ROOF, BLUE_PALE, BLUE, BLUE, DARK]
    jaw(upper, [(0, 9, 11, 9), (7, 16, 18, 6.5), (26, 24, 26, 3), (62.5, 31, 31, 0)], [[CHALK] * 7 + [DARK], [RED] * 7 + [DARK], top])
    bent = len(m.bm.verts)
    jaw(lower, [(12, 9, 12, -12), (20, 14, 17, -11), (40, 24, 26, -5), (60, 30, 30, 0)], [CHALK, RED, [RED_DARK, RED, DARK, RED, RED_DARK, RED_DARK]])
    # What was inside it: its frames, and a deck cut across.
    prism(m, [(60, -4, z) for z in (-26, 26)] + [(60, -12, z) for z in (25.6, -25.6)], (1.2, 0, 0), CHALK_DIM)
    for z in (-11, 11):
        bar(m, [(61, -1, z), (61, -27, z * .8)], 3, 2.4, (0, 0, 1), RIB)
    moved(m, bent, Matrix.Translation((60, -29, 0)) @ Matrix.Rotation(math.radians(138), 4, "Z") @ Matrix.Translation((-60, 29, 0)))
    for z in (-15, 15):
        bar(m, [(66, -16, z), (52, -22, z), (46, -40, z * .9)], 3.4, 3.4, (0, 0, 1), RIB)
    # The frames under the upper jaw, and three lamps that show the break.
    bar(m, [(12, 8.6, 0), (26, 4.4, 0), (61, 1, 0)], 4, 3, (0, 0, 1), RIB)
    for x, y, half in ((22, 5.2, 19), (35, 3.4, 24), (48, 2, 27)):
        bar(m, [(x, y, -half), (x, y, half)], 3.4, 2.6, (1, 0, 0), CHALK_DIM)
    for z in (-17, 0, 17):
        lamp(m, 61.6, -5, z, 4)
    fore = [(62, 31, 31), (78, 35.4, 35), (88, 38, 37.4), (104, 40.6, 40), (116, 42, 41)]
    skin(m, [around(*s) for s in fore], paint([s[0] for s in fore], {1: CHALK}))
    gun_house(m, 96, 29, 0, .85, 194, 16, (40, 40))

    # The torn part: skin, frames, and a deck every eleven metres.
    marks = [116, 130, 144, 158, 172, 186, 200, 214]
    gone = {0: {3, 4}, 1: {2, 3, 4}, 2: {1, 2, 3, 4, 5, 8}, 3: {1, 2, 3, 4, 5, 8, 9}, 4: {1, 2, 3, 4, 5, 9}, 5: {1, 2, 3, 4}, 6: {2, 3}}
    slips = [[(m.rng.uniform(-5, 5) if 1 <= j <= 6 else m.rng.uniform(-1.5, 1.5)) if 0 < i < 7 else 0 for j in range(14)] for i in range(8)]
    shell(m, [around(x, 42, 41, 1, 0, s) for x, s in zip(marks, slips)], [around(x, 42, 41, .93, 0, s) for x, s in zip(marks, slips)],
          paint(marks), keep=lambda i, j: j not in gone[i], rim=CHALK_DIM)
    for x, spans in ((123, ((1, 6),)), (146, ((0, 3), (5, 7))), (167, ((0, 2), (4, 7))), (188, ((0, 3), (5, 7))), (207, ((1, 6),))):
        ring = around(x, 42, 41, .925)
        for a, b in spans:
            bar(m, ring[a:b + 1], 3.6, 3.4, (1, 0, 0), RIB)
    # Each deck: how far it still reaches, at five places from the belly to the back.
    reach = {126: (.76, .95, .95, .9, .78), 137: (.7, .5, .62, .8, .74), 148: (.5, .3, .42, .7, .7), 159: (.72, .42, .2, .5, .74),
             170: (.74, .74, .3, .34, .66), 181: (.7, .86, .6, .42, .72), 192: (.62, .72, .84, .7, .76), 203: (.76, .95, .95, .9, .78)}
    for x, far in reach.items():
        ring = around(0, 42, 41, .92)
        front = [Vector((0, y, f * 41)) for y, f in zip((-25, -12, 1, 14, 26), far)]
        outline = [ring[13], ring[0]] + front + [ring[6], ring[7], ring[9], ring[11]]
        for dx, color in ((-1.1, FLOOR), (1.1, INSIDE)):
            face(m, [p + Vector((x + dx, 0, 0)) for p in outline], color, Vector((dx, 0, 0)))
        for i, (a, b) in enumerate(zip(outline, outline[1:] + outline[:1])):
            # The far edges are only seen through the hole in its back.
            if not 0 < i < 7 and not 140 < x < 195:
                continue
            face(m, [a + Vector((x - 1.1, 0, 0)), b + Vector((x - 1.1, 0, 0)), b + Vector((x + 1.1, 0, 0)), a + Vector((x + 1.1, 0, 0))], CHALK_DIM if x < 165 else RUST_LIT, Vector((0, (a + b).y, (a + b).z)) if not 0 < i < 7 else Vector((0, 0, 1)))
    # The trunk that ran through the whole ship, and what is left of the rooms round it.
    turned(m, (112, 4, -10), (1, 0, 0), [(8, 0), (8, 26), (6.4, 28), (6.4, 74), (8, 76), (8, 104)], 7, [CHALK_DIM, RIB, RUST_DARK, RIB, CHALK_DIM], end=RIB)
    for x, y, h, z, look in ((131.5, -22, 18, 12, RED_DARK), (131.5, 12, 14, 20, BLUE_DARK), (142.5, 10, 16, 6, FLOOR), (153.5, -30, 16, 2, FLOOR), (164.5, 16, 12, 2, RED_DARK), (175.5, -24, 14, 16, BLUE_DARK), (186.5, -6, 14, 14, FLOOR), (197.5, 12, 15, 16, RED_DARK), (197.5, -28, 15, 18, FLOOR)):
        m.box(x, y, z, 9, h, 2, look)
    for x, y, h, z in ((142.5, -24, 10, 9), (175.5, 8, 9, -2), (197.5, -8, 10, 22)):
        m.box(x, y, z, 9, h, 2.4, LANTERN, GLOW)
    for x, y, z in ((128.6, 0, 33), (150.6, 24, 24), (161.6, -22, 24), (183.6, -14, 30), (194.6, 8, 30)):
        lamp(m, x, y, z, 3.6)

    # The stern: hull, frames that stand out, armour. It goes on under the sand.
    aft = [(214, 42, 41), (232, 42, 41), (250, 41.8, 40.8), (268, 40, 39), (288, 37, 36), (318, 34, 33)]
    skin(m, [around(*s) for s in aft], paint([s[0] for s in aft]), DARK, RUST_DARK)
    for x, w, h, color in ((104, 40.4, 39.6, CHALK_DIM), (258, 41, 40, RUST_LIT)):
        rings = [around(x, w, h, .99), around(x, w, h, 1.06), around(x + 6, w, h, 1.06), around(x + 6, w, h, .99)]
        skin(m, rings, color, color, color)
    # The command tower stands out over the water, its mast broken down.
    y, off = 32.6, 118
    m.box(112 + off, y - 2, 0, 52, 13, 42, CHALK, top=.92, cap_color=ROOF)
    m.box(114 + off, y + 10, 0, 36, 17, 30, BLUE, top=.88, lean=(-3, 0), cap_color=ROOF)
    m.box(111 + off, y + 26, 0, 22, 4, 64, INK, top=1.06)
    m.box(111 + off, y + 30, 0, 23, 7, 68, CHALK, top=.9, cap_color=ROOF)
    m.box(113 + off, y + 36.5, 0, 15, 11, 22, RED, top=.8)
    for s in (-1, 1):
        m.tube((114 + off, y + 12, s * 13), (112 + off, y + 27, s * 29), 1.8, RIB, 4)
        lamp(m, 100 + off, y + 26.6, s * 27, 3.2)
    cable(m, [(112 + off, y + 46, 0), (112 + off, y + 62, 1), (124 + off, y + 70, 2)], 1.6, RIB, 4)
    lamp(m, 126 + off, y + 69, 2, 4)
    gun_house(m, 181, 30, 0, .85, 14, 6, (40, 24))
    # The keel, with the doors of two holds in it. Somebody lives behind one of them.
    bar(m, [(66, -39, 0), (112, -40.6, 0), (290, -38, 0)], 6, 4, (0, 0, 1), CHALK_DIM)
    for x, look, kind in ((165, LANTERN, GLOW), (205, DARK, PLAIN)):
        m.box(x, -42.6, 0, 28, 3.6, 30, RIB)
        m.box(x, -43.4, 0, 21, 2, 23, DARK)
        m.box(x + 5, -43.9, 0, 5, 1.4, 19, look, kind)
    for s in (-1, 1):
        rings = [[Vector((x, a * k, s * b)) for a, b in ((-9, 38), (-7, 47 * k + 41 * (1 - k)), (9, 47 * k + 41 * (1 - k)), (13, 38))] for x, k in ((216, .55), (223, 1), (238, 1), (247, 1), (254, .55))]
        skin(m, rings, lambda i, j: (CHALK_DIM, RUST, RUST_LIT, RUST_DARK)[i], CHALK_DIM, RUST_DARK)
    # Its fins, half under water. One has snapped off.
    vane(m, ((240, 24, 0), (312, 18, 0)), ((282, 92, 0), (340, 86, 0)), 9, [BLUE, CHALK, RUST, WEED], (0, .42, .56, .82, 1))
    for s, k in ((1, 1), (-1, .5)):
        vane(m, ((242, -2, s * 36), (312, -4, s * 30)), ((242 + 38 * k, -2 + 12 * k, s * (36 + 50 * k)), (312 + 12 * k, -4 + 10 * k, s * (30 + 54 * k))), 9, [BLUE, CHALK, RUST, WEED] if k == 1 else [RUST, RIB], (0, .42, .56, .82, 1) if k == 1 else (0, .85, 1), (0, 1, 0))
    # Streaks of rust that ran down from the frame, the gash and the jaws.
    for x, j, u, wide, long in ((111, 5, .5, 5, 34), (112, 8, .5, 6, 44), (112, 10, .4, 5, 30), (112, 1, .5, 6, 22), (216, 4, .3, 5, 30), (218, 1, .6, 6, 34), (158, 11, .5, 5, 36), (170, 7, .5, 4, 28)):
        def on(xx, uu, j=j):
            ring = around(xx, 42, 41, 1.006)
            return ring[j].lerp(ring[(j + 1) % 14], uu)
        side = around(0, 1, 1)[j] + around(0, 1, 1)[(j + 1) % 14]
        w = wide / (around(0, 42, 41)[j] - around(0, 42, 41)[(j + 1) % 14]).length / 2
        face(m, [on(x, u - w), on(x, u + w), on(x + long, u)], RUST, side)
    moved(m, start, place)

    # Weed has grown up its stern from the water, all round and to a ragged edge, and hangs from
    # the frame above.
    def belt(f, heights):
        got = []
        for i in range(28):
            j, u = i // 2, (i % 2) / 2
            # As far down the hull as its height over the water asks for, however it leans.
            x = 270
            for _ in range(4):
                p = at(x, *(around(0, 41 - (x - 260) * .12, 40 - (x - 260) * .12, f)[j].lerp(around(0, 41 - (x - 260) * .12, 40 - (x - 260) * .12, f)[(j + 1) % 14], u)).yz)
                x += (p.y - heights[i % len(heights)]) / math.cos(math.radians(lean))
            got.append(p)
        return got
    high = belt(1.0, (24, 13, 33, 17, 27, 11, 38, 20, 29, 14, 42, 19, 25))
    collar(m, belt(1.16, (-7,)), [a.lerp(b, .55) for a, b in zip(belt(1.13, (0,)), high)], (WEED, WEED_DARK))
    collar(m, [a.lerp(b, .55) for a, b in zip(belt(1.13, (0,)), high)], high, (WEED_LIT, WEED))
    hoop = [at(264, *p.yz) for p in around(0, 41, 40, 1.05)]
    for j, long in ((0, 24), (2, 17), (3, 27), (6, 21), (9, 26), (11, 18), (13, 25)):
        a, b = hoop[j], hoop[(j + 1) % 14]
        out = (a + b) / 2 - at(264, 0, 0)
        strand(m, a.lerp(b, .15), a.lerp(b, .7), Vector((out.x, 0, out.z)).normalized() * 3.4, long, .1)

    # What hangs, hangs straight down however the ship leans.
    plumb = lambda p, long: [p, p + Vector((1.2, -long * .5, .8)), p + Vector((.4, -long, 0))]
    for p, long, r in ((at(126.5, -10, 37), 66, 1.1), (at(126.5, 14, 36), 44, 1.0), (at(137.5, 23, 29), 54, 1.0), (at(181.5, -14, 32), 22, .9), (at(170.5, -20, 29), 40, 1.0)):
        cable(m, plumb(p, long), r, INK if r > .95 else RIB)
    cable(m, sag(at(146, 26, 30), at(176, -20, 32), 20, 5), 1.3, RIB)
    cable(m, sag(at(160, 27, 28), at(190, -16, 34), 16, 5), 1.0, INK)
    # Weed hangs from the torn edge below, and from the bridge.
    for p, q, o, longs in ((at(203, -26, 32), at(203, 28, 34), (0, 0, 4), (15, 24, 0, 20, 13)), (at(120 + off, y + 36, 34), at(120 + off, y + 36, -34), (3, 0, 0), (13, 24, 17, 0, 21))):
        fringe(m, [p.lerp(q, i / len(longs)) for i in range(len(longs) + 1)], o, longs, 1, True)
    # A piece of hull on its way down, on the salvagers' cable.
    p = at(181, -14, 34)
    cable(m, [p, p + Vector((0, -48, 5))], .8, AMBER)
    hull_piece(m, tilt(4, 0, 12, p + Vector((0, -48, 5))), .62, 17, [RED, CHALK, BLUE, BLUE_PALE])
    # Their lights lead from its broken mast down to the pole where their boat lies.
    foot, pole = at(126 + off, y + 70, 2), Vector((112, 17, 34))
    stake(m, (113, -8, 35), pole, 2.0, 1.6, 4, 4, RUST, WEED, ((.72, CHALK),))
    string = sag(foot, pole, 5, 5)
    cable(m, string, .6, INK)
    for q in string[1:5]:
        lantern(m, q.x, q.y, q.z, 2.6)
    skiff(m, 101, 43, 24)
    # One of its engine bells came off, and lies in the shallows with the sand it stirred up.
    turned(m, (-50, 1, 40), (-.55, .16, .82), [(7, -4), (8, 2), (13.5, 13), (17, 25), (19, 33), (16.5, 32.6), (11, 14), (4, 5)], 10, [RIB, RUST_LIT, RUST, CHALK_DIM, CHALK_DIM, RUST_DARK, DARK], end=DARK)
    shoal(m, -42, 6, 52, 42, 7), shoal(m, 56, -24, 54, 34, 5), shoal(m, 20, 52, 44, 16, 3.6, 8)


# --- Middle-sized ------------------------------------------------------------------
def salvage_stilts(m):
    """Where the salvagers live: a deck of hull plate on stilts, with a house made of an
    engine bell, one of a piece of hull, a derrick with its winch, and nets hung out to dry."""
    top = 24.0
    for i, (x, z) in enumerate((a, b) for a in (-28, 0, 28) for b in (-17, 17)):
        stake(m, (x * 1.13, -8, z * 1.22), (x, top - 2, z), 2.4, 2.0, 4, 5.5 + i % 3, RUST, WEED, ((.72, CHALK_DIM),))
    for x in (-28, 0, 28):
        s = 1 if x < 5 else -1
        m.tube((x * 1.08, 7, -19.4 * s), (x * 1.01, top - 4, 17.4 * s), .8, RIB, 3)
    for z in (-18, 18):
        m.tube((-29.4, 7, z), (-1, top - 4, z), .8, RIB, 3), m.tube((29.4, 7, z), (1, top - 4, z), .8, RIB, 3)
    prism(m, [(-36, top - 2.8, -13), (-26, top - 2.8, -23), (21, top - 2.8, -23), (36, top - 2.8, -12), (36, top - 2.8, 13), (25, top - 2.8, 23), (-25, top - 2.8, 23), (-36, top - 2.8, 12)], (0, 2.8, 0), INSIDE, AMBER, FLOOR)
    # The house in an engine bell, mouth down, with windows all round and its lamp mast.
    n = 10
    profile = [(16.5, 0), (16.5, 2.4), (15.2, 4), (14, 9), (12.6, 14), (9, 21), (6.2, 25), (6.2, 28), (7.4, 28.6), (7.4, 31.4), (2.5, 33)]
    looks = [CHALK, RUST_DARK, RED, None, RED, RUST, RIB, RIB, AMBER, INK]
    rings = [[Vector((-13 + math.cos(a) * r, top + y, -3 + math.sin(a) * r)) for i in range(n) for a in [math.tau * (i + .5) / n]] for r, y in profile]
    skin(m, rings, lambda i, j: looks[i] or ((LANTERN, GLOW) if j % 2 else RED), RIB, INK)
    m.box(-13, top, 12.6, 6, 9, 3, INK)
    m.box(-13, top + 1, 13.4, 3.8, 6.8, 2, LANTERN, GLOW)
    m.tube((-13, top + 32, -3), (-13, top + 44, -3), .9, RIB, 4, .5)
    lamp(m, -13, top + 42, -3, 3.6)
    # The house in a piece of hull, its open end to the front.
    curve = [(-10, 0), (-10.4, 5), (-7.4, 10.4), (0, 13), (7.4, 10.4), (10.4, 5), (10, 0)]
    skin(m, [[Vector((18 + x, top + y, z)) for x, y in curve] for z in (-19, -8, -3, 5)], lambda i, j: (BLUE, CHALK, BLUE)[i] if j != 6 else RIB, FLOOR, INK)
    m.box(18, top + 1.4, 4.4, 14, 7.4, 1.4, LANTERN, GLOW, top=.8)
    m.box(18, top + 1.0, 5.2, 1.4, 9.5, 1.2, INK), m.box(18, top + 4.6, 5.2, 14, 1.2, 1.2, INK)
    # Freight boxes on its roof and beside it, lived in as well.
    m.box(18, top + 10.6, -10, 11, 9, 10, RED_PALE, cap_color=ROOF)
    m.box(18, top + 14, -4.8, 7, 3.6, .8, LANTERN, GLOW)
    m.box(31, top, -4, 7, 8, 9, CHALK_DIM, cap_color=RUST)
    # A room that hangs under the deck.
    m.box(15, top - 13.4, 3, 15, 10.8, 13, BLUE_PALE, cap_color=INSIDE), m.box(15, top - 14.6, 3, 17, 1.4, 15, AMBER)
    m.box(15, top - 10, 9.7, 9, 4.2, .8, LANTERN, GLOW)
    # The derrick over the edge, its winch, and what it has just pulled out.
    tip = Vector((52, top + 25, 13))
    for z in (8, 19):
        m.tube((32, top, z), tip, 1.1, AMBER, 4, .8)
    m.tube((20, top, 17), (25, top + 21, 13.5), 1.0, AMBER, 4)
    cable(m, [(25, top + 21, 13.5), tip], .4)
    turned(m, (25, top + 3.6, 10), (0, 0, 1), [(4.2, 0), (4.2, 1), (2.7, 1.2), (2.7, 7.8), (4.2, 8), (4.2, 9)], 7, [AMBER, AMBER, INK, AMBER, AMBER], end=AMBER)
    cable(m, [(25, top + 6, 14), (25, top + 21, 13.5)], .4)
    lamp(m, tip.x, tip.y - 1, tip.z, 3)
    cable(m, [tip, (tip.x, 21, tip.z)], .4)
    hull_piece(m, tilt(5, 0, -14, (tip.x, 21, tip.z)), .3, 11, [RED, CHALK, BLUE, BLUE_PALE])
    # Nets over the edge of the deck, and one on poles.
    net(m, lambda u, v: Vector((-24 + 22 * u, top - 1.4 - v * 15 * (.55 + .45 * math.sin(math.pi * u)), 23.02 + 1.2 * v)), 4, 3, .75, (0, 0, 1), STRAW, AMBER)
    for z in (-17, 9):
        m.tube((-32, top, z), (-32, top + 17, z), .7, RIB, 3)
    net(m, lambda u, v: Vector((-32 - 2 * v, top + 16 - v * 12 - 3.5 * math.sin(math.pi * u) * (1 - v), -17 + 26 * u)), 4, 3, .75, (1, 0, 0), STRAW, RUST_LIT)
    # Lanterns on a rope from the mast to a pole.
    m.tube((31, top, 20), (31, top + 13, 20), .6, RIB, 3)
    string = sag((-13, top + 37, -3), (31, top + 12.6, 20), 5, 5)
    cable(m, string, .35)
    for q in string[1:]:
        lantern(m, q.x, q.y, q.z, 1.5)
    # Weed that hangs from the edge of the deck.
    for x, z, o, long in ((4, 22.6, 2, 9), (12, 22.6, 2, 13), (20, -22.6, -2, 11), (-10, -22.6, -2, 14)):
        strand(m, (x - 2.2, top - 2.6, z), (x + 2.2, top - 2.6, z), (0, 0, o), long, .12)
    # A lower deck of its own a little way off, with a hut, and the plank between the two.
    low, x0, z0 = 15.0, -58, 6
    for a in (.4, 2.5, 4.6):
        c, s = math.cos(a), math.sin(a)
        stake(m, (x0 + c * 11, -8, z0 + s * 11), (x0 + c * 8.4, low - 1, z0 + s * 8.4), 1.7, 1.4, 4, 5, RUST, WEED)
    m.lathe([(11.4, low - 2), (12, low)], 7, AMBER, x0, z0, cap_color=FLOOR)
    n = 6
    rings = [[Vector((x0 - 1 + math.cos(a) * r, low + y, z0 + math.sin(a) * r)) for i in range(n) for a in [math.tau * i / n]] for r, y in ((6.6, 0), (6.6, 7.6), (7.8, 7.6), (1.2, 13.4))]
    skin(m, rings, lambda i, j: (BLUE, INK, CHALK if j % 2 else RED)[i], INK, INK)
    m.box(x0 - 1, low + 2.2, z0 + 5.4, 4.4, 3.8, 1.6, LANTERN, GLOW)
    lantern(m, x0 - 1, low + 17.6, z0, 2.0, CYAN)
    prism(m, [(-47.4, low - 1.2, 4), (-47.4, low - 1.2, 9), (-34, top - 2.4, 9), (-34, top - 2.4, 4)], (0, 1.1, 0), RIB, STRAW, STRAW)
    # Their boat.
    skiff(m, -34, 30, 160, CHALK)


def cutout_barge(m):
    """A flat barge with a crane, aground on a sand bar, and on it a piece that was cut out of
    a hull: the skin with its livery, three frames, and one edge still hot."""
    deck = 7.0
    curve = [(-16, deck), (-16, 3.4), (-14, -8), (14, -8), (16, 3.4), (16, deck)]
    stations = [(-46, .3), (-38, 1), (36, 1), (45, .3)]
    rings = [[Vector((x, deck - (deck - y) * k, z)) for z, y in curve] for x, k in stations]
    skin(m, rings, lambda i, j: (RUST, RUST_DARK, RUST_DARK, RUST_DARK, RUST, FLOOR)[j] if i == 1 else (RUST_DARK, RUST_DARK, RUST_DARK, RUST_DARK, RUST_DARK, FLOOR)[j], RUST_DARK, RUST_DARK)
    for z in (-15.4, 15.4):
        m.box(-.5, deck - 1.2, z, 90, 2.6, 1.6, AMBER)
    for x in (-45.4, 44.4):
        m.box(x, deck - 1.2, 0, 1.6, 2.6, 32.4, AMBER)
    # Weed along the waterline.
    for s in (-1, 1):
        edge = [Vector((-38 + 74 * i / 12, (2.2, 3.4, 2.7, 1.6, 3.9, 2.9, 2.0)[(i + (3 if s < 0 else 0)) % 7], 16.3 * s)) for i in range(13)]
        for i, (a, b) in enumerate(zip(edge, edge[1:])):
            face(m, [a, b, Vector((b.x, -4, 16.6 * s)), Vector((a.x, -4, 16.6 * s))], WEED_LIT if i % 3 == 1 else WEED, Vector((0, 0, s)))
    # Four legs that hold it where it is, each with a lamp.
    for x, z, h in ((-40, 13, 21), (-40, -13, 17), (39, 13, 15), (39, -13, 21)):
        stake(m, (x, -8, z), (x, h, z), 1.3, None, 4, 6.4, RIB, WEED_DARK, ((.62, AMBER),))
        lantern(m, x, h + 4.2, z, 1.9, CYAN)
    # The piece of hull, its outside to the front, on two amber blocks.
    k, foot = .52, Vector((16, deck + 18.6, -8))
    shape = [(.30, -.95), (.74, -.68), (.97, -.26), (1, -.04), (1, .34), (.80, .66), (.46, .80)]
    xs = (-15, -5, 5, 14)
    rag = [0, 1.5, -2.5, 1, 2.5, -1.5, 0]
    outer = [[foot + Vector((x + (rag[j] if i == 0 else 0), b * 41 * k, a * 42 * k)) for j, (a, b) in enumerate(shape)] for i, x in enumerate(xs)]
    inner = [[foot + Vector((x + (rag[j] if i == 0 else 0), b * 41 * k * .93, a * 42 * k * .93)) for j, (a, b) in enumerate(shape)] for i, x in enumerate(xs)]
    livery = [RED_DARK, RED, CHALK, BLUE, BLUE, BLUE_PALE]
    shell(m, outer, inner, lambda i, j: RUST if (i, j) in ((0, 1), (2, 0)) else RED if i == 1 and j > 2 else livery[j], INSIDE, lambda i, j: (EMBER, GLOW) if i < 2 else CHALK_DIM, lambda i, j: (i, j) not in ((0, 5), (0, 4)), False)
    # The cut is still hot: a line of light down its outside.
    for i, js in ((0, range(0, 4)), (1, range(4, 6))):
        for j in js:
            a, b = outer[i][j], outer[i][j + 1]
            out = Vector((0, (a + b).y / 2 - foot.y, (a + b).z / 2 - foot.z)).normalized() * .12
            w = Vector((1.5, 0, 0))
            face(m, [a + out, b + out, b + w + out, a + w + out], (HOT, GLOW), out)
    a, b = outer[0][4], outer[1][4]
    face(m, [a + Vector((0, -1.5, .2)), b + Vector((1.5, -1.5, .2)), b + Vector((1.5, 0, .2)), a + Vector((0, 0, .2))], (HOT, GLOW), Vector((0, 0, 1)))
    for x in (-10, 0, 10):
        bar(m, [foot + Vector((x, b * 41 * k * .88, a * 42 * k * .88)) for a, b in shape[:5 if x < -5 else 7]], 2.2, 2.2, (1, 0, 0), RIB)
    for x in (6, 26):
        m.box(x, deck, 3, 5, 4.6, 17, AMBER, top=.8, cap_color=INK)
    # Struts that keep it up, behind it.
    for x in (8, 25):
        m.tube((x, deck, -13), (x, deck + 27, 7), 1.1, AMBER, 4)
    # The crane: a house with its winch, two legs that lean out over the load, and stays.
    m.box(-28, deck, -3, 15, 13, 15, AMBER, top=.94, cap_color=CHALK_DIM)
    m.box(-28, deck + 6.4, 4.4, 11, 4.4, 1.4, LANTERN, GLOW)
    m.box(-28, deck + 13, -5, 8, 5, 8, RED, top=.85)
    turned(m, (-14, deck + 4, -7), (0, 0, 1), [(4.4, 0), (4.4, 1.2), (2.8, 1.4), (2.8, 8.6), (4.4, 8.8), (4.4, 10)], 7, [AMBER, AMBER, INK, AMBER, AMBER], end=AMBER)
    tip, back = Vector((16, 58, 2)), Vector((-34, 44, -2))
    legs = [Vector((-17, deck, z)) for z in (-13, 11)]
    for p in legs:
        m.tube(p, tip, 1.6, AMBER, 4, 1.1)
        m.tube((-36, deck, p.z), back, 1.2, AMBER, 4, 1.0)
    for i, t in enumerate((.16, .33, .5, .66, .82)):
        m.tube(legs[i % 2].lerp(tip, t), legs[1 - i % 2].lerp(tip, t + .14), .7, INK, 3)
    for z in (-1.2, 1.2):
        cable(m, [back + Vector((0, 0, z)), tip + Vector((0, 0, z))], .5)
        cable(m, [back + Vector((0, 0, z)), (-43, deck, z * 6)], .5)
    m.box(tip.x, tip.y - 2, tip.z, 5, 4.6, 5, INK)
    lamp(m, tip.x, tip.y + 2.4, tip.z, 3.6)
    # Its hook, and the two slings that hold the load.
    cable(m, [(-14, deck + 6, -2), tip - Vector((1, 1, 0))], .45)
    cable(m, [tip, (tip.x, 48, tip.z)], .6)
    m.box(tip.x, 44.4, tip.z, 3.4, 4.4, 3, AMBER)
    for x in (13, 28):
        cable(m, [(tip.x, 45, tip.z), (x, deck + 18.6 + 14, 9)], .5)
    # Plates cut to size, stacked.
    for i, color in enumerate((BLUE, RED, CHALK)):
        m.box(35 - i * .7, deck + i * 1.7, 3, 7, 1.7, 17 - i * 2, color, turn=.06 * i, cap_color=RUST if i == 2 else None)
    shoal(m, 2, -6, 50, 24, 2.2, 9)


# --- Small ones to scatter ----------------------------------------------------------
def mooring_posts(m):
    """A row of piles where the barges tie up, each with a lamp that hangs from its arm, and a
    chain low over the water from one to the next."""
    feet = []
    for x, h, lean in ((-28, 26, -1.6), (-15, 30, .9), (-1, 25, -.7), (12, 32, 1.4), (26, 27, -.9)):
        stake(m, (x, -8, 0), (x + lean, h, 0), 2.3, 1.8, 4, 4.6, RUST, WEED, ((.8, CHALK),))
        cable(m, [(x + lean, h - 1.8, 0), (x + lean + 7, h - 1.8, 0)], .65)
        lantern(m, x + lean + 5.8, h - 2.2, 0, 2.5, CYAN)
        feet.append(Vector((x + lean * .5, 11, 0)))
    for p, q in zip(feet, feet[1:]):
        cable(m, sag(p, q, 4.2, 3), .6, RIB)


def plate_shoal(m):
    """Plates of hull that came down in one line and stuck, all leaning the same way, like the
    fins of a shoal."""
    schemes = ([WEED, RED, CHALK], [WEED, BLUE, BLUE_PALE], [WEED, RED, BLUE], [WEED, CHALK, BLUE], [WEED, BLUE, CHALK], [WEED, RUST, RED])
    spots = ((-29, 5, 12, 10), (-19, -1, 18, 13), (-6, -4, 27, 17), (8, -3, 21, 15), (20, 1, 15, 12), (30, 6, 10, 9))
    for (x, z, h, w), colors in zip(spots, schemes):
        start = len(m.bm.verts)
        front, back = [], []
        # Rows from the foot up: how high, and where its two edges are. It runs out in a point.
        for y, a, b in ((-8, -.5, .5), (h * .2, -.36, .52), (h * .62, .0, .56), (h, .42, .66)):
            row = []
            for u in (0, .5, 1):
                row.append(Vector(((a + (b - a) * u) * w, y + (h * .09 if y == h and u == 0 else h * (.1, -.05, .06)[int(u * 2)] if y == h * .2 else 0), 1.6 * (1 - (2 * u - 1) ** 2))))
            front.append(row), back.append([p - Vector((0, 0, 1.5)) for p in row])
        shell(m, front, back, lambda i, j: (WEED_LIT if j else WEED) if i == 0 else colors[i] if j or i != 1 else FADED.get(colors[i], RUST_LIT), lambda i, j: RIB if i else WEED_DARK, CHALK_DIM, closed=False)
        if h > 12:
            bar(m, [(w * .1, -7, -1.6), (w * .34, h * .8, -1.2)], 1.5, 1.6, (1, 0, 0), INSIDE)
        moved(m, start, tilt(-10, -4, -16 - x * .5, (x, 0, z)))
    shoal(m, 0, 0, 36, 10, 1.4, 6)


def blade(m, foot, knee, tip, wide, looks, belly=.8, turn=0.0):
    """A long leaf with a ridge that starts at the foot, bends at the knee and ends in a point.
    belly: how wide it is at the knee against its foot. looks: below and above the knee, each
    as (its lit side, its other sides)."""
    foot, knee, tip = Vector(foot), Vector(knee), Vector(tip)
    side = Vector((math.cos(turn), 0, math.sin(turn))) * wide / 2
    ridge = Vector((-math.sin(turn), 0, math.cos(turn))) * wide * .45
    spots = [(-side, ridge * -.4), (side, ridge * -.4), (ridge, Vector())]
    low = [m.bm.verts.new(foot + a + b) for a, b in spots]
    mid = [m.bm.verts.new(knee + (a + b) * belly) for a, b in spots]
    end, made = m.bm.verts.new(tip), []
    for i in range(3):
        k = (i + 1) % 3
        made += [(m.bm.faces.new((low[i], low[k], mid[k], mid[i])), looks[0][0 if i == 1 else 1], PLAIN), (m.bm.faces.new((mid[i], mid[k], end)), looks[1][0 if i == 1 else 1], PLAIN)]
    m.finish_faces(made)


def scrap_reeds(m):
    """A clump of dry sea reeds, taller than a house, round two plates of a hull that caught the
    sand they grow in. Green at the foot, straw above, and the wind has bent them all one way."""
    # The scrap: a torn plate that leans in the middle of the clump.
    start = len(m.bm.verts)
    prism(m, [(-5, -9, 0), (5, -9, 0), (5.4, 6, 0), (3, 14, 0), (.6, 11, 0), (-2.4, 17, 0), (-4.6, 7, 0)], (0, 0, 1.5), BLUE, CHALK_DIM, RUST)
    prism(m, [(-4.9, 1, -.3), (5.4, 1, -.3), (5.6, 5.4, -.3), (-4.9, 5.4, -.3)], (0, 0, 2.1), CHALK, CHALK_DIM, CHALK)
    moved(m, start, tilt(9, -13, 24, (1, 0, -1)))
    # The leaves fan out from the middle, the tallest there.
    for i in range(23):
        a = math.tau * i * .382
        out = math.sqrt((i + .5) / 23)
        x, z = math.cos(a) * out * 7.4, math.sin(a) * out * 6.4
        h = 25 - 11 * out * out + (i * 7 % 5 - 2) * 1.3
        knee = Vector((x * 1.45 + h * .08, h * .52, z * 1.45))
        tip = Vector((x * 2.0 + h * .33, h * (1 - .1 * out), z * 2.0))
        blade(m, (x, -4, z), knee, tip, 1.05, ((WEED_LIT, WEED), (STRAW, STEM)) if i % 3 else ((STRAW, STEM), (PLUME, STRAW)), 1.45, a + 1.2)
    # Six stalks stand over them, each with a long plume that nods in the wind.
    for i, (x, z, h) in enumerate(((-4.6, 1.4, 25), (-2, -2.4, 30), (.6, 1.8, 33), (3, -2, 28), (5, 2, 30), (6.8, -.8, 24))):
        neck = Vector((x * 1.6 + h * .13, h * .7, z * 1.9))
        way = Vector((h * .2, h * .32, z * .3))
        m.tube((x, -3, z), neck, .55, STEM, 3, .36)
        blade(m, neck - way * .04, neck + way * .5, neck + way + Vector((h * .1, -h * .05, 0)), .8, ((PLUME, STRAW), (PLUME, STRAW)), 3.0, 1.2 + .5 * (i % 2))


# --- Over the road, at true size --------------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the feet go down to y = -70.
def weed_ribs(m):
    """Two frames of a ship so large that the road runs between them. They meet high over it,
    lashed together, hung with weed and with the salvagers' lanterns."""
    half = [(56, -70), (61, -40), (63, -24), (63.5, -4), (60, 18), (51, 39), (36, 55), (18, 66), (-4, 72)]
    for s in (-1, 1):
        points = [Vector((x * s, y, s * (2.4 if y > 60 else 0))) for x, y in half]
        # What looks along the road has the paint, dark below, and a pale end.
        looks = [WEED_DARK, WEED_DARK, RUST_DARK, RUST, RUST, RED, BLUE, BLUE_PALE]
        bar(m, points, [13, 12, 12, 11.5, 11, 10, 9, 7.4, 5.6], [11, 11, 11, 10.4, 9.6, 8.6, 7.4, 6, 4.4], (0, 0, 1),
            lambda i, j: looks[i] if j % 2 else WEED_DARK if i < 2 else RIB, CHALK)
        # Stumps of the beams that ran from frame to frame.
        for x, y in ((63.6, -10), (61.6, 11), (53, 35.4), (35.5, 55.6)):
            m.tube((x * s, y, -10), (x * s, y, 10), 2.0, CHALK_DIM, 4)
        # Cyan work lights where the ships fly past.
        for a, b in (((57.2, -14), (57.0, -1)), ((56.2, 4), (54.0, 16)), ((52.6, 22), (48.6, 32))):
            m.tube((a[0] * s, a[1], 0), (b[0] * s, b[1], 0), 1.1, CYAN, 3, kind=GLOW)
        # Weed: long rags at the sides, shorter ones towards the middle, with gaps between them.
        under = [Vector((x * s, y, 0)) for x, y in ((50, 34), (45, 41), (39.5, 47), (33, 53), (26, 58.4), (19, 63), (12, 66.6))]
        front = [p + Vector((0, 0, 2.6 + (s * 2.4 if p.y > 62 else 0))) for p in under]
        back = [p - Vector((0, 0, 2.6 - (s * 2.4 if p.y > 62 else 0))) for p in under]
        fringe(m, front, (0, 0, 3.4), (26, 15, 0, 21, 11, 0), .8, True)
        fringe(m, back, (0, 0, -3.4), (17, 0, 16, 12, 0, 13), .8, True)
        # And from the stumps, outside the opening.
        for x, y, long in ((63.6, -10, 15), (61.6, 11, 19), (53, 35.4, 22)):
            for z in (-9, 9):
                strand(m, (x * s - 1.4, y - .3, z), (x * s + 1.4, y - .3, z), (0, 0, math.copysign(2.4, z)), long, .1)
        # The bank of weed where the feet stand in the water.
        for z in (-6, 6):
            tongue(m, (s * 53, -36, z), (s * 68, -36, z), (0, 0, math.copysign(3, z)), (s * 63, -17, z * .95), WEED_LIT, WEED)
    # Where they meet: a lashing, and the largest lantern.
    m.box(0, 65.4, 0, 7.4, 10.6, 13, AMBER)
    m.box(0, 68.6, 0, 8.2, 3.8, 13.8, INK)
    for x, y, r, hang in ((0, 49, 4.8, 17), (-22.5, 46.6, 3, 13), (22.5, 46.6, 3, 13)):
        lantern(m, x, y, 0, r, LANTERN, 5, hang)


# --- Right behind the wall, at true size: x = 0 is the side to the road ----------------
def net_pole(m):
    """A mooring pole with a lamp on an arm, and a net hung up to dry on the other side."""
    m.lathe([(2.6, -70), (2.4, -28), (1.9, -24), (1.7, 8), (1.6, 16), (1.4, 42)], 5, [WEED_DARK, WEED, RUST, CHALK, RUST_DARK], 5.4, 0, cap_color=INK)
    m.tube((1.4, 41.2, 0), (13.6, 41.2, 0), .8, INK, 4)
    m.lathe([(1.0, 32.2), (1.9, 34), (1.8, 38.6), (.6, 40.8)], 4, [CYAN, CYAN, INK], 2.3, 0, [GLOW, GLOW, PLAIN], cap_color=INK)
    # A line of light down the side to the road.
    m.box(3.2, 6, 0, 1.0, 15, 1.4, CYAN, GLOW)
    # The net: two ropes, crossed strips between them, and a pale rope along its foot.
    at = lambda u, v: Vector((6.9 + (6.4 - 2.2 * v) * u, 40.6 - 26 * v, 0))
    for u in (0, 1):
        ribbon(m, at(u, 0), at(u, 1), .7, (0, 0, 1), STRAW)
        for i in range(4):
            ribbon(m, at(u, i / 4), at(1 - u, (i + 1) / 4), .55, (0, 0, 1), STRAW)
    ribbon(m, at(-.05, 1), at(1.05, 1), 1.1, (0, 0, 1), PLUME)
    tongue(m, (3, 9, 0), (8, 9, 0), (0, 0, 2.6), (5.6, -4, 1))


run("wrecks_tide", [drowned_prow, salvage_stilts, cutout_barge, mooring_posts, plate_shoal, scrap_reeds, weed_ribs, net_pole])
