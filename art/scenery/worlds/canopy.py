"""Giant trees: a golden morning among trunks as thick as city blocks. The road runs at the
height of their lowest limbs, villages hang in them, and below there is only pale jade mist.
  blender -b --factory-startup -P art/scenery/worlds/canopy.py -- <folder for the .glb> [<folder for pictures>]
What stands beside the road is modelled from the mist up, with the road at y = 105.
hollow_trunk and bough_arch go over the road, lantern_sapling and bud_tendril stand right
behind its wall: those four are at true size with the road at y = 0.
In the models with a front (riven_giant, limb_bridge, balcony_tree, hanging_village,
vine_curtain, windfall_trunk, fork_tree) the front is the +z side.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
from mathutils.bvhtree import BVHTree

# Bark: copper-red plates with dark plum in the furrows between them. The plum leans to
# violet, as the low yellow sun would turn it brown otherwise.
COPPER, COPPER_LIT, RUSSET = "c04f2b", "dd7043", "9a3a2e"
PLUM, PLUM_LIT, PLUM_DARK = "70256a", "8e3684", "481a4c"
# Dead bark, bleached to a rosy ash.
ASH, ASH_LIT, ASH_DARK = "c8a9ae", "e6d0cc", "7f5d7e"
# Leaf clouds: inside of the underside, its outer band, the rim, the top, the crown.
TEALS = ("0a4a63", "12808f", "36c8c0", "12868e", "1fa3a8")
EMERALDS = ("0a5a55", "15946e", "5fdc9a", "1c9a74", "35b98c")
GOLDS = ("a84e18", "dd8a24", "ffdf78", "f0ae38", "ffcb58")
MOSS, MOSS_LIT = "1a7f6c", "36a078"
# The mist, which the feet fade into.
MIST = "bfe3cf"
# Cut and torn wood, planks, straw roofs.
WOOD, WOOD_DARK, PLANK, STRAW, STRAW_DARK = "f3cf94", "c97f42", "b9834f", "f0dda2", "cfae6a"
# Shelf fungus: its skin, the band on it, and the gills under it.
CAP, CAP_BAND, GILLS, GILLS_DARK = "f7e6c6", "e39a62", "f0954a", "cc6a34"
# Lights: lanterns and pods.
LAMP, POD = "ffae42", "86ffcc"

LIGHTS = {}


# --- Tools ------------------------------------------------------------------
def mix(a, b, t):
    return "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (0, 2, 4))


def skin(m, rings, paint, first=None, last=None, fade=None, broken=0):
    """Rings with the same number of points, joined. paint(i, k, middle, normal) gives the
    color, or (color, kind), of the face between ring i and i + 1 from point k to k + 1.
    first and last: the end caps. fade: (from, to), the heights between which it comes out
    of the mist: the only paint that runs over a face, as mist has no edges. broken: the last
    ring is a torn edge, whose first so many points are its outside and every other one of
    them, backwards, its inside."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n, made = len(rings[0]), []
    for i in range(len(rows) - 1):
        for k in range(n):
            made.append((m.bm.faces.new((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k])), i, k))
    ends = [(m.bm.faces.new(rows[0]), first or PLUM_DARK)]
    if broken:
        edge, inside = rows[-1][:broken], rows[-1][broken:][::-1]
        for i in range(len(inside) - 1):
            a, b, c = edge[i * 2:i * 2 + 3]
            ends += [(m.bm.faces.new(p), last) for p in ((a, b, inside[i]), (b, c, inside[i + 1]), (b, inside[i + 1], inside[i]))]
    else:
        ends.append((m.bm.faces.new(rows[-1]), last or PLUM_DARK))
    outward(m, [f[0] for f in made + ends])
    dress(m, [(f, paint(i, k, f.calc_center_median(), f.normal)) for f, i, k in made] + ends, fade)


def outward(m, faces):
    """All faces to the outside. Blender guesses which side that is, and gets it wrong for a
    hollow shape now and then: a solid that is inside out has a volume below zero."""
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    if sum(f.verts[0].co.dot((f.verts[i].co).cross(f.verts[i + 1].co)) for f in faces for i in range(1, len(f.verts) - 1)) < 0:
        bmesh.ops.reverse_faces(m.bm, faces=faces)
    for f in faces:
        f.normal_update()


def dress(m, looks, fade=None):
    for f, look in looks:
        color, kind = look if isinstance(look, tuple) else (look, PLAIN)
        for loop in f.loops:
            c = color
            if fade:
                t = 1 - min(max((loop.vert.co.y - fade[0]) / (fade[1] - fade[0]), 0), 1)
                c = mix(color, MIST, .8 * t)
            loop[m.paint], loop[m.uv].uv = rgb(c), (kind, m.part)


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


def limb(m, points, n=6, steps=2, paint=None, first=None, last=None, fade=None):
    """A limb through (x, y, z, r) rows: moss on top, copper and russet along its sides,
    plum below."""
    rows, rings, side = bend(points, steps), [], None
    for i, (p, r) in enumerate(rows):
        along = (rows[min(i + 1, len(rows) - 1)][0] - rows[max(i - 1, 0)][0]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0)))
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a)) * r for k in range(n) for a in [math.tau * (k + .5) / n]])

    def bark(i, k, at, normal):
        # The moss hangs down over the side here and there.
        if normal.y > (.2 if i % 4 else .62):
            return MOSS_LIT if (i // 2 + k) % 3 == 0 else MOSS
        if normal.y < -.45:
            return PLUM if k % 2 else PLUM_DARK
        return COPPER_LIT if normal.y > .2 else COPPER if normal.y > -.2 else RUSSET
    skin(m, rings, paint or bark, first, last, fade)


def bole(m, rows, n, x=0.0, z=0.0, twist=0.0, turn=0.0, moss=None, last=None, colors=None, foot=(0, 95), jag=0.0):
    """A standing trunk with n thick plates of bark that run up it, dark furrows between
    them, and roots where they reach the mist. rows: (height, radius, how far the plates
    stand out[, x, z]). moss: (facing, up to which height). Gives back at(y): the middle and
    the radius of the trunk there."""
    rows = [(r + (0, 0))[:5] for r in rows]
    lobes = [m.rng.uniform(.8, 1.22) for _ in range(n)]
    slip = [m.rng.uniform(-.1, .1) for _ in range(n)]
    mossy = [(m.rng.uniform(.3, .55), m.rng.uniform(.62, 1.1)) for _ in range(n * 3)]
    crest, side, furrow = colors or ((COPPER_LIT, COPPER, COPPER_LIT, PLUM_LIT), (RUSSET, COPPER, RUSSET, PLUM), (PLUM, PLUM_DARK))
    step = math.tau / n
    rings = []
    for i, (y, r, out, dx, dz) in enumerate(rows):
        ring, loose = [], 0
        if 0 < i < len(rows) - 1:
            loose = min(y - rows[i - 1][0], rows[i + 1][0] - y) * .3
        for k in range(n):
            a = turn + twist * max(y, 0) + step * (k + slip[k])
            for off, far in ((-.25, 1 + out * lobes[k]), (.2, 1 + out * lobes[k] * .82), (.5, 1 - out * .42 - .05)):
                up = m.rng.uniform(-loose, loose) if i < len(rows) - 1 else m.rng.uniform(-jag, jag)
                ring.append(Vector((x + dx + math.cos(a + off * step) * r * far, y + up, z + dz + math.sin(a + off * step) * r * far)))
        rings.append(ring)

    def paint(i, k, at, normal):
        plate, part = k // 3, k % 3
        if moss and mossy[k][0] < at.y / moss[1] < mossy[k][1] and math.cos(math.atan2(at.z - z, at.x - x) - moss[0]) > .6:
            return MOSS_LIT if part == 0 else MOSS
        if part == 0:
            return crest[(plate + i // 3) % len(crest)]
        return side[(plate + i // 3) % len(side)] if part == 2 else furrow[plate % 2]
    skin(m, rings, paint, PLUM, last or RUSSET, foot)

    def at(y):
        for a, b in zip(rows, rows[1:]):
            if y <= b[0]:
                t = max((y - a[0]) / (b[0] - a[0]), 0)
                return x + a[3] + (b[3] - a[3]) * t, z + a[4] + (b[4] - a[4]) * t, a[1] + (b[1] - a[1]) * t
        return x + rows[-1][3], z + rows[-1][4], rows[-1][1]
    return at


def pad(m, x, y, z, r, tone, n=10, rz=None, thick=None, turn=None, lean=(0, 0), full=True):
    """A cloud of leaves: wide and flat, with lobes that hang at its edge, dark inside and
    bright at the rim where the sun comes through. Gold ones glow softly from below.
    (x, y, z) is the middle of its edge, lean how much it rises per metre."""
    thick, squash = thick or r * .24, (rz or r) / r
    turn = m.rng.uniform(0, 6) if turn is None else turn
    edge = [(1.04 if k % 2 == 0 else .8) * m.rng.uniform(.92, 1.06) for k in range(n)]
    levels = [(.3, -.95), (.7, -.6), (1, 0), (.74, .6), (.34, 1)] if full else [(.46, -.8), (1, 0), (.55, .8)]
    off = [(m.rng.uniform(-.1, .1) * r, m.rng.uniform(-.1, .1) * r) for _ in levels]
    rings = []
    for (far, up), (ox, oz) in zip(levels, off):
        ring = []
        for k in range(n):
            a = turn + math.tau * k / n
            px, pz = math.cos(a) * r * far, math.sin(a) * r * far * squash
            here = up
            if far == 1:
                px, pz = px * edge[k], pz * edge[k]
                here = -.3 if k % 2 == 0 else .16
            else:
                px, pz = px + ox, pz + oz
                if far == .7:
                    here += .14 if k % 2 else -.1
            ring.append(Vector((x + px, y + here * thick + px * lean[0] + pz * lean[1], z + pz)))
        rings.append(ring)
    kind = SOFT if tone is GOLDS else PLAIN
    dark, dusk = (tone[0], kind), (mix(tone[0], tone[1], .35), kind)
    shine, shade = (tone[1], kind), (mix(tone[1], tone[0], .28), kind)
    if full:
        looks = [(dark, dusk), (shine, shade), (tone[2], mix(tone[2], tone[3], .5)), (tone[3], tone[4])]
    else:
        looks = [(shine, shade), (tone[2], tone[3])]
    skin(m, rings, lambda i, k, at, normal: looks[i][(k // 2) % 2], dark, tone[4])


def crown(m, x, y, z, r, tone, second=None, turn=0.0, full=True, top=True):
    """Leaf clouds in steps, the way a crown grows: wide, then smaller and higher."""
    second = second or tone
    pad(m, x, y, z, r, tone, 10 if full else 8, full=full)
    c, s = math.cos(turn), math.sin(turn)
    pad(m, x + c * r * .5, y + r * .24, z + s * r * .5, r * .62, second, 8, full=False)
    if top:
        pad(m, x - c * r * .38, y + r * .4, z - s * r * .38, r * .46, tone, 8, full=False)


def drop(m, x, y, z, r, h, color=POD, n=5, kind=GLOW, fat=.62):
    """A pod or a lamp that hangs from (x, y, z), pointed at both ends."""
    spike(m, (x, y, z), (x, y - h, z), r, color, n, kind, fat)
    LIGHTS.setdefault(m.name, []).append((round(x), round(y - h * fat), round(z), color))


def spike(m, a, b, r, color, n=4, kind=PLAIN, fat=.62):
    """Pointed at both ends, from a to b, and r thick at fat of the way."""
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
    other, middle = along.cross(side), a.lerp(b, fat)
    top, tip = m.bm.verts.new(a), m.bm.verts.new(b)
    belt = [m.bm.verts.new(middle + (side * math.cos(t) + other * math.sin(t)) * r) for k in range(n) for t in [math.tau * k / n + .4]]
    m.finish_faces([(m.bm.faces.new((top, belt[k], belt[(k + 1) % n])), color, kind) for k in range(n)] + [(m.bm.faces.new((tip, belt[(k + 1) % n], belt[k])), color, kind) for k in range(n)])


def rope(m, a, b, r=.6, color=PLUM_DARK, sag=0.0, parts=1, n=3):
    a, b = Vector(a), Vector(b)
    points = [a.lerp(b, t) - UP * sag * 4 * t * (1 - t) for t in [i / parts for i in range(parts + 1)]]
    limb(m, [(p.x, p.y, p.z, r) for p in points], n, 1, lambda *_: color, color, color)
    return points


def lantern(m, x, y, z, r=2.4, long=0.0):
    """A lamp on a rope that hangs from (x, y, z)."""
    if long:
        rope(m, (x, y, z), (x, y - long, z), r * .16)
    drop(m, x, y - long, z, r, r * 2.7, LAMP, 4, GLOW, .5)


def window(m, at, y, a, w=5.0, h=9.0):
    """A pointed window cut into a trunk, lit from inside: somebody lives in the wood. at
    from bole, y the height of its sill, a the direction it looks, more or less: it goes
    onto the plate of bark that lies flattest there."""
    x, z, r = at(y + h * .4)
    bark, best = BVHTree.FromBMesh(m.bm), None
    for off in (0, .1, -.1, .2, -.2, .3, -.3):
        way = Vector((math.cos(a + off), 0, math.sin(a + off)))
        spot, normal, _, _ = bark.ray_cast(Vector((x, y + h * .4, z)) + way * r * 1.7, -way)
        if spot and (best is None or normal.dot(way) - abs(off) * .15 > best[0]):
            best = (normal.dot(way) - abs(off) * .15, spot, normal)
    out = Vector((best[2].x, 0, best[2].z)).normalized()
    across, middle = Vector((-out.z, 0, out.x)), Vector((best[1].x, y, best[1].z))
    shape = ((-.5, 0), (.5, 0), (.5, .58), (0, 1), (-.5, .58))
    rings = [[middle + out * far + across * w * u * wide + UP * (h * v * wide - (wide - 1) * h * .3) for u, v in shape] for far, wide in ((-3.5, 1.6), (1, 1))]
    skin(m, rings, lambda *_: STRAW, PLUM, (LAMP, GLOW))
    LIGHTS.setdefault(m.name, []).append((round(middle.x), round(y + h * .4), round(middle.z), LAMP))


def hut(m, x, y, z, r, n=6, turn=0.0, hang=None):
    """A round hut with its floor at y: every other wall is a lit window. hang: the height
    of what its rope hangs from."""
    levels = [(r * .45, y - r * .55), (r, y), (r * 1.04, y + r * .95), (r * 1.5, y + r * .8), (r * .16, y + r * 2.0)]
    rings = [[Vector((x + math.cos(a) * far, up, z + math.sin(a) * far)) for k in range(n) for a in [turn + math.tau * k / n]] for far, up in levels]

    def paint(i, k, at, normal):
        if i == 1:
            return (LAMP, GLOW) if k % 2 == 0 else COPPER
        return (PLUM_LIT, None, WOOD_DARK, STRAW if k % 2 else STRAW_DARK)[i]
    skin(m, rings, paint, PLUM, STRAW)
    LIGHTS.setdefault(m.name, []).append((round(x), round(y + r * .5), round(z), LAMP))
    if hang:
        rope(m, (x, hang, z), (x, y + r * 1.7, z), .8)


def deck(m, x, y, z, r, n=12, turn=0.0):
    """A round floor of planks with a pale edge, for a trunk to stand through."""
    rings = [[Vector((x + math.cos(a) * far, up, z + math.sin(a) * far)) for k in range(n) for a in [turn + math.tau * k / n]] for far, up in ((r * .66, y - 7), (r, y - 2.2), (r, y))]
    skin(m, rings, lambda i, k, at, normal: (PLUM_LIT if k % 2 else PLUM, STRAW)[i], PLUM_DARK, PLANK)


def around(at, y, a, more=0.0):
    """A spot beside a trunk: at from bole, at height y, in direction a."""
    x, z, r = at(y)
    return x + math.cos(a) * (r + more), z + math.sin(a) * (r + more)


def bough(m, at, y, a, long, up, r, tone, leaf, n=5, full=False):
    """A limb out of a trunk, with a leaf cloud at its end. Gives back where that is."""
    x, z, girth = at(y)
    c, s = math.cos(a), math.sin(a)
    limb(m, [(x + c * girth * f + c * long * g, y + up * h, z + s * girth * f + s * long * g, r * k) for f, g, h, k in ((.5, 0, -.3, 1.2), (.9, .5, .62, .68), (.9, 1, 1, .3))], n, 1)
    end = Vector((x + c * (girth * .9 + long), y + up, z + s * (girth * .9 + long)))
    pad(m, end.x, end.y + leaf * .1, end.z, leaf, tone, 10 if full else 8, full=full)
    return end


# --- The landmark -----------------------------------------------------------
def world_tree(m):
    """The oldest tree. Its limbs climb round it like a stair, each with its own cloud of
    leaves, a village winds up its trunk, and at the top it opens into one vast crown."""
    at = bole(m, [(-12, 60, .9), (10, 50, .8), (40, 41, .5), (78, 36.5, .3), (118, 34, .24), (170, 32, .2, 2, -1), (226, 29.5, .2, 5, -2), (284, 26, .2, 4, -1), (336, 23, .2, 1, 0), (376, 20, .24, -2, 1), (404, 13, .2, -3, 2)], 7, twist=.0022, moss=(2.2, 150))
    # Roots that arch out of the trunk before they go down into the mist.
    for i in range(5):
        a = i * math.tau / 5 + .35
        c, s, far = math.cos(a), math.sin(a), m.rng.uniform(.9, 1.12)
        limb(m, [(c * 28, 62, s * 28, 11), (c * 74 * far, 42, s * 74 * far, 9), (c * 112 * far, -12, s * 112 * far, 6)], 5, 2, lambda i, k, at, normal: MOSS if normal.y > .5 else (COPPER, PLUM, RUSSET)[k % 3], fade=(0, 80))
    # The stair of limbs, with leaf clouds in steps at the end of each.
    for i in range(9):
        a, y, long, r = .5 + i * 1.13, 94 + i * 25, 152 - i * 7.5, 15.5 - i * .85
        x, z, girth = at(y)
        points = []
        for far, up, swing, k in ((.08, -6, 0, 1.2), (.4, 12, .05, .74), (.74, 27, .16, .5), (1, 31, .3, .2)):
            points.append((x + math.cos(a + swing) * long * far, y + up, z + math.sin(a + swing) * long * far, r * k))
        limb(m, points, 6 if i < 5 else 5, 2 if i < 5 else 1)
        tone = (TEALS, EMERALDS, GOLDS)[(0, 1, 0, 2, 1, 0, 1, 2, 0)[i]]
        end, mid, wide = points[3], points[2], 60 - i * 2.2
        pad(m, end[0], end[1] + 4, end[2], wide, tone, 10 if i < 6 else 8, full=i < 6)
        pad(m, mid[0], mid[1] + wide * .32, mid[2], wide * .64, GOLDS if tone is GOLDS else (EMERALDS, TEALS)[i % 2], 8, full=False)
        if i < 5:
            b = a + .75
            px, pz = end[0] + math.cos(b) * wide * .5, end[2] + math.sin(b) * wide * .5
            rope(m, (px, end[1], pz), (px, end[1] - 26, pz), .8, MOSS)
            drop(m, px, end[1] - 24, pz, 6, 19)
    # The crown: five great boughs that hold up one roof of leaves.
    for i in range(5):
        a = .2 + i * math.tau / 5
        c, s = math.cos(a), math.sin(a)
        limb(m, [(c * 9 - 1, 338, s * 9, 9), (c * 40 - 2, 376, s * 40, 7), (c * 86 - 3, 398, s * 86, 3)], 5, 1)
        pad(m, c * 88 - 3, 400 + (i % 2) * 9, s * 88, 50, (EMERALDS, TEALS, GOLDS, EMERALDS, TEALS)[i], 8, full=False, thick=13)
    pad(m, -3, 412, 2, 84, EMERALDS, 10, thick=20)
    pad(m, 12, 432, -8, 54, GOLDS, 8, full=False, thick=16)
    # The village: a stair round the trunk, decks, and huts on both.
    steps, rise = 17, []
    for i in range(steps):
        a, y = 2.0 - i * .52, 98 + i * 7.6
        x, z, r = at(y)
        rise.append([Vector((x + math.cos(a) * far, up, z + math.sin(a) * far)) for far, up in ((r * .8, y - 4), (r + 15, y - 2.5), (r + 15, y + 1.5), (r * .8, y))])
        if i % 2:
            px, pz = x + math.cos(a) * (r + 13), z + math.sin(a) * (r + 13)
            drop(m, px, y + 8, pz, 2.6, 7, LAMP, 4, GLOW, .5)
    skin(m, rise, lambda i, k, at, normal: (PLUM, STRAW, PLANK, PLUM)[k], PLUM, PLUM)
    for y, r, huts, turn in ((136, 60, 4, .3), (222, 53, 3, 1.4)):
        x, z, girth = at(y)
        deck(m, x, y, z, r)
        for k in range(huts):
            a = turn + math.tau * k / huts
            hut(m, x + math.cos(a) * (r - 9), y + .4, z + math.sin(a) * (r - 9), 10, 6, a)
    for i in range(7):
        window(m, at, (108, 160, 182, 250)[i % 4], i * .9 + .1, 6, 12)


# --- The giants that the player flies past ----------------------------------
def disc_tree(m):
    """Straight as a mast, threaded through one wide cloud of leaves after another."""
    at = bole(m, [(-12, 34, .9), (10, 28, .7), (52, 23, .36), (112, 20, .26), (178, 17, .22), (262, 12.5, .18), (352, 4, .1)], 5, twist=.004, moss=(.6, 130))
    for i, (y, r, off, tone, full) in enumerate(((150, 74, 12, TEALS, True), (206, 57, 11, EMERALDS, True), (254, 62, 9, TEALS, False), (300, 45, 7, GOLDS, False), (346, 33, 2, EMERALDS, False))):
        a = i * 2.3
        c, s = math.cos(a), math.sin(a)
        x, z, girth = at(y)
        pad(m, x + c * off, y, z + s * off, r, tone, 10 if full else 8, thick=r * .19, full=full, lean=(c * .05, s * .05))
        if i < 3:
            for k in range(3):
                b = a + math.tau * k / 3
                limb(m, [(x + math.cos(b) * girth * .5, y - r * .5, z + math.sin(b) * girth * .5, 5), (x + math.cos(b) * r * .62, y - r * .06, z + math.sin(b) * r * .62, 2.4)], 4, 1, lambda i, k, at, normal: (COPPER, PLUM, RUSSET, COPPER)[k])
    # A smaller cloud on the other side of the lowest one, and pods at the height of the road.
    pad(m, -42, 171, -14, 33, GOLDS, 8, full=False)
    for k in range(5):
        a = math.tau * k / 5 + .3
        x, z, long = 12 + math.cos(a) * 54, math.sin(a) * 54, (16, 30)[k % 2]
        rope(m, (x, 146, z), (x, 146 - long, z), .6, MOSS)
        drop(m, x, 148 - long, z, 4.8, 15, n=4)
    bough(m, at, 92, 2.6, 46, 18, 8, EMERALDS, 21)
    for y, a in ((108, .5), (126, 3.6), (112, 5.0)):
        window(m, at, y, a, 5, 9)


def fork_tree(m):
    """A trunk that parts at the height of the road, one arm in gold and one in green, with
    a watch deck in the fork and a string of lamps between the arms."""
    base = bole(m, [(-12, 45, .85), (10, 38, .7), (46, 32, .4), (88, 31, .24), (112, 27, .2), (128, 12, .1)], 6, moss=(3.9, 110), last=PLUM)
    left = bole(m, [(62, 17, .1, -9), (96, 20, .2, -17, 0), (130, 19.5, .24, -32, -2), (172, 17.5, .22, -50, -2), (216, 14.5, .2, -61, 2), (264, 11, .18, -60, 6), (312, 5, .1, -50, 3)], 5, twist=.004, turn=.4)
    right = bole(m, [(62, 17, .1, 9), (96, 20, .2, 18, 1), (130, 18.5, .24, 33, 4), (172, 16, .22, 52, 3), (216, 12.5, .2, 68, -4), (282, 5, .1, 78, -6)], 5, twist=-.004, turn=1.1)
    crown(m, -50, 304, 3, 62, GOLDS, GOLDS, 2.4)
    crown(m, 78, 274, -6, 48, EMERALDS, TEALS, .4)
    # A lower limb on each arm, out towards the road.
    bough(m, left, 214, 2.3, 34, 22, 7, GOLDS, 31)
    bough(m, right, 168, 1.25, 40, 24, 7, TEALS, 32)
    # In the fork, a deck with two huts.
    deck(m, 0, 126, 6, 37, 10)
    hut(m, 1, 126.4, 28, 10, 6, .3)
    hut(m, 1, 126.4, -16, 9, 6, .9)
    for x in (-19, 22):
        drop(m, x, 137, 32, 2.6, 7, LAMP, 4, GLOW, .5)
    for p in rope(m, (-47, 206, 12), (56, 202, 9), 1.5, STRAW_DARK, 20, 6)[1:-1]:
        drop(m, p.x, p.y - 1, p.z, 2.8, 8, LAMP, 4, GLOW, .5)
    window(m, base, 66, 2.35, 6, 11)
    window(m, base, 96, 1.05, 5, 9)
    window(m, left, 150, 1.5, 5, 9)
    window(m, right, 140, 1.8, 5, 9)


def riven_giant(m):
    """Dead, hollow and torn open by lightning from the crown down to the height of the
    road. Somebody has moved in, and the light of their lamps falls out of the crack."""
    dead = ((ASH_LIT, ASH, ASH_LIT), (ASH, "b98d8e"), (ASH_DARK, "6f4c6a"))
    at = bole(m, [(-12, 47, .85), (10, 39, .65), (44, 34.5, .34), (86, 34, .22)], 6, colors=dead, last=PLANK, jag=6)
    # The shell above it: a ring of bark, open to the front, that ends in long splinters.
    tops = [152, 178, 169, 205, 236, 214, 268, 251, 262, 222, 238, 196, 212, 171, 158]
    n, rings = len(tops), []

    def angle(k, y):
        half = min(.1 + (y - 66) * .0062, 1)
        return math.pi / 2 + half + (math.tau - 2 * half) * k / (n - 1)
    for i, y in enumerate((79, 104, 140, 176, 999)):
        ring = []
        for k in range(n):
            high = min(y, tops[k] - (4 - i) * 14)
            a = angle(k, high)
            r = (33.5 - (high - 66) * .03) * (1.1, 1.08, .92)[k % 3]
            ring.append(Vector((math.cos(a) * r, high + (m.rng.uniform(-3, 3) if 0 < i < 4 else 0), math.sin(a) * r)))
        for k in reversed(range(0, n, 2)):
            high = min(y, tops[k] - (4 - i) * 14 - 12)
            a = angle(k, high)
            r = (33.5 - (high - 66) * .03) * .72
            ring.append(Vector((math.cos(a) * r, high, math.sin(a) * r)))
        rings.append(ring)

    def paint(i, k, at, normal):
        if k in (n - 1, n + n // 2 + 1 - 1):
            return WOOD if i % 2 else WOOD_DARK
        if k > n - 1:
            return ("e07a36", SOFT) if at.y < 150 else (RUSSET if k % 2 else WOOD_DARK)
        return dead[(0, 2, 1)[k % 3]][(k // 3 + i) % 2]
    skin(m, rings, paint, PLUM, WOOD, broken=n)
    # Floors inside, with a hut on each, and lanterns all the way up.
    for y, r in ((90, 27), (134, 25)):
        deck(m, 0, y, 2, r, 9)
    hut(m, 1, 90.4, 13, 10, 6, .2)
    hut(m, -3, 134.4, 10, 9.5, 6, .6)
    for x, y, z in ((14, 131, 17), (-15, 131, 15), (10, 178, 6), (-8, 196, -4)):
        lantern(m, x, y, z, 3.2, 6)
    # What is left of its limbs, crooked and bare, and one green one: it is not quite dead.
    bare = lambda i, k, at, normal: (ASH_LIT, ASH_DARK, ASH, ASH)[k % 4]
    for a, y, long, up in ((2.75, 120, 58, 26), (3.7, 176, 40, 26), (-.45, 150, 46, 34), (.35, 96, 52, 14)):
        c, s = math.cos(a), math.sin(a)
        knee = (c * (28 + long * .5), y + up * .2, s * (28 + long * .5))
        limb(m, [(c * 24, y - 4, s * 24, 8), knee + (5,), (c * (28 + long), y + up, s * (28 + long), .6)], 4, 1, bare)
        limb(m, [knee[:3] + (3.6,), (knee[0] + c * 12 - s * 14, knee[1] + up * .9, knee[2] + s * 12 + c * 14, .4)], 4, 1, bare)
    limb(m, [(-29, 206, 0, 5), (-52, 218, 10, 3.6), (-62, 234, 14, 1.6)], 5, 1)
    pad(m, -62, 237, 14, 25, EMERALDS, 8, full=False)
    window(m, at, 58, 1.3, 6, 11)
    window(m, at, 70, 2.2, 5, 9)
    window(m, at, 66, .5, 5, 9)


def limb_bridge(m):
    """Two old trees that have grown together: one limb, thick as a road, from trunk to
    trunk, with a street of huts on it and more hanging under it."""
    a = bole(m, [(-12, 38, .9), (10, 32, .65), (50, 26, .36), (104, 24, .26), (160, 22.5, .24), (236, 16, .18), (328, 6, .1)], 5, -74, 0, .003, moss=(1.0, 170))
    b = bole(m, [(-12, 34, .9), (10, 28, .65), (50, 23, .36), (104, 21, .26), (160, 19.5, .24), (222, 13, .16), (290, 5, .1)], 5, 74, -4, -.003, .4, moss=(2.4, 160))
    limb(m, [(-74, 126, 0, 16), (-42, 150, 3, 13), (0, 159, 5, 10.5), (42, 153, 2, 12.5), (74, 130, -4, 15)], 7, 2)
    # A second limb that has wound itself round the first.
    limb(m, [(-74, 100, 6, 9), (-48, 132, 15, 6.5), (-16, 153, 15, 4.5), (16, 171, 0, 4), (42, 163, -13, 5), (74, 120, -10, 7.5)], 5, 1, lambda i, k, at, normal: MOSS if normal.y > .5 else RUSSET if k % 2 else PLUM)
    hut(m, -30, 163, 3, 9.5, 6, .2)
    hut(m, 31, 165, 4, 9, 6, .7)
    for x, y in ((-50, 157), (0, 169), (50, 159)):
        rope(m, (x, y - 8, 9), (x, y + 9, 9), .8, PLANK)
        drop(m, x, y + 15, 9, 3, 8, LAMP, 4, GLOW, .5)
    for x, y, z, r in ((-34, 112, 6, 10), (-3, 100, 8, 11), (29, 114, 5, 9.5)):
        hut(m, x, y, z, r, 6, x, 150)
        drop(m, x, y - r * .5, z, 3, 9, POD, 4)
    crown(m, -72, 322, 0, 56, TEALS, EMERALDS, .9, top=False)
    crown(m, 74, 284, -4, 50, GOLDS, GOLDS, 2.4, False, top=False)
    bough(m, a, 214, 1.9, 38, 18, 8, EMERALDS, 34)
    bough(m, b, 196, 1.2, 36, 16, 8, TEALS, 32)
    for at, y, w in ((a, 84, 1.9), (a, 188, 1.3), (b, 92, 1.0), (b, 176, 2.0)):
        window(m, at, y, w, 5, 9)


def shelf(m, x, y, z, facing, r, n=7):
    """A shelf of fungus: a half round balcony with a pale lip and lit gills under it."""
    rings = []
    for far, up in ((.42, -.3), (.92, -.1), (1, .02), (.95, .12), (.55, .15)):
        ring = []
        for k in range(n):
            a = facing + (k / (n - 1) - .5) * 3.0
            wave = 1 + (.06 if k % 2 else -.05) * (far > .5)
            ring.append(Vector((x + math.cos(a) * r * far * wave, y + up * r, z + math.sin(a) * r * far * wave)))
        ring.append(Vector((x - math.cos(facing) * r * .12, y + up * r, z - math.sin(facing) * r * .12)))
        rings.append(ring)
    skin(m, rings, lambda i, k, at, normal: ((GILLS if k % 2 else GILLS_DARK, SOFT), CAP, CAP, CAP_BAND)[i], (GILLS_DARK, SOFT), CAP)


def balcony_tree(m):
    """A living trunk with a stair of shelf fungi round it, each as wide as a town square.
    People use them as balconies."""
    at = bole(m, [(-12, 46, .9), (10, 38, .7), (54, 31, .38), (104, 28.5, .26), (156, 27, .22), (214, 23, .2), (270, 16, .16), (318, 8, .1)], 6, twist=-.003, moss=(4.4, 150))
    for i, (y, r) in enumerate(((66, 40), (90, 50), (116, 46), (144, 43), (172, 39), (200, 33), (226, 27))):
        a = 1.55 + i * 1.75
        x, z = around(at, y, a, -9)
        shelf(m, x, y, z, a, r)
        c, s = math.cos(a), math.sin(a)
        if i in (0, 2, 4):
            hut(m, x + c * r * .6, y + r * .15, z + s * r * .6, 8.5, 6, a)
        else:
            window(m, at, y + r * .16, a, 7, 12)
        if i < 4:
            for off in (-.95, .95):
                px, pz = x + math.cos(a + off) * r * .84, z + math.sin(a + off) * r * .84
                drop(m, px, y + r * .12 + 8, pz, 2.8, 8, LAMP, 4, GLOW, .55)
    crown(m, 0, 314, 0, 56, TEALS, EMERALDS, 1.0, top=False)
    bough(m, at, 242, .3, 44, 18, 7, EMERALDS, 32)
    bough(m, at, 258, 3.0, 42, 18, 7, GOLDS, 30)


def hanging_village(m):
    """One great limb, and under it a village on ropes, hut beside hut."""
    at = bole(m, [(-12, 43, .9), (10, 36, .68), (52, 29, .38), (104, 27.5, .26), (150, 27, .24), (200, 23, .2), (276, 7, .1)], 6, -66, -4, .003, moss=(.4, 190))
    limb(m, [(-70, 150, -4, 13), (-42, 188, -1, 16), (10, 207, 3, 11), (62, 205, 0, 7.5), (98, 210, -4, 3)], 8, 2)
    crown(m, 90, 212, -2, 44, EMERALDS, TEALS, .8, top=False)
    pad(m, 20, 222, 2, 38, TEALS, 8, full=False)
    crown(m, -66, 272, -4, 62, TEALS, GOLDS, 1.0, top=False)
    bough(m, at, 204, 2.15, 42, 22, 8, GOLDS, 32)
    # The huts hang in two waves, one behind the other, joined by rope bridges.
    spots = []
    for x, y, z, r in ((-20, 142, 8, 10), (5, 119, 6, 12), (31, 147, 8, 9.5), (55, 113, 4, 11), (79, 139, 2, 10), (101, 120, -2, 9)):
        hut(m, x, y, z, r, 6, x * .1, 199 if x < 70 else 208)
        drop(m, x, y - r * .5, z, 3, 10, POD, 4)
        spots.append((x, y, z, r))
    x, z, r = at(128)
    deck(m, x, 128, z, r + 16)
    for a in (.55, 1.5, 2.5):
        drop(m, x + math.cos(a) * (r + 13), 138, z + math.sin(a) * (r + 13), 2.8, 8, LAMP, 4, GLOW, .5)
    spots.insert(0, (x + r + 6, 128, 4, 8))
    for (ax, ay, az, ar), (bx, by, bz, br) in zip(spots, spots[1:]):
        rope(m, (ax + ar * .7, ay, az), (bx - br * .7, by, bz), 1.2, STRAW, 5, 2)
    for y, a in ((131, .9), (131, 1.9), (92, 1.35), (164, 1.7)):
        window(m, at, y, a, 6, 11)


def vine_curtain(m):
    """Two giants with a curtain of vines between them, drawn up in the middle like a gate,
    a glowing pod at the end of every strand."""
    left = bole(m, [(-12, 31, .9), (10, 25, .65), (52, 20.5, .38), (110, 18.5, .28), (170, 16, .22), (262, 6, .1)], 5, -70, 0, .004, moss=(.5, 170))
    right = bole(m, [(-12, 29, .9), (10, 24, .65), (52, 19, .38), (110, 17, .28), (164, 14.5, .22), (230, 6, .1)], 5, 70, 0, -.004, .5, moss=(2.8, 150))
    crown(m, -70, 258, 0, 48, GOLDS, GOLDS, .4, top=False)
    crown(m, 70, 226, 0, 44, TEALS, EMERALDS, 2.7, top=False)

    def line(t):
        return Vector((-70 + 140 * t, 196 + 4 * t - 26 * 4 * t * (1 - t), 0))
    limb(m, [(p.x, p.y, 3 * math.sin(i * 1.6), 5) for i in range(8) for p in [line(i / 7)]], 5, 1, lambda i, k, at, normal: MOSS_LIT if normal.y > .3 else MOSS)
    limb(m, [(p.x, p.y + 1, -4 * math.sin(i * 1.6), 3.6) for i in range(8) for p in [line(i / 7)]], 3, 1, lambda i, k, at, normal: RUSSET if k % 2 else PLUM)
    # Every strand is a row of long leaves, one out of the other.
    for i in range(11):
        t = .14 + .72 * i / 10
        p, u = line(t), abs(2 * t - 1)
        end = 142 - 84 * u ** 1.4 + (6 if i % 2 else 0)
        long, z = p.y - end, 3 if i % 2 else -3
        green = (MOSS, EMERALDS[4], EMERALDS[1]) if i % 2 else (TEALS[3], TEALS[2], TEALS[1])
        limb(m, [(p.x, p.y + 1, z, 1.4), (p.x, p.y - long * .26, z, 7.5), (p.x, p.y - long * .5, z, 3.4), (p.x, p.y - long * .7, z, 6), (p.x, end, z, .7)], 3, 1, lambda i, k, at, normal: green[(i // 2 + k) % 3])
        drop(m, p.x, end + 2, z, 4.8, 14, n=4)
    bough(m, left, 206, 2.3, 26, 14, 6, EMERALDS, 26)
    for at, y, w in ((left, 98, 1.2), (left, 128, 1.9), (right, 106, 1.9)):
        window(m, at, y, w, 5, 9)


def windfall_trunk(m):
    """A giant that fell long ago and never reached the ground: two broken stumps hold it.
    Its roots stand in the air, young trees grow on its back, and people live in it."""
    ridges, rings = 6, []
    a, b = Vector((-92, 108, 2)), Vector((116, 140, -4))
    along = (b - a).normalized()
    side = along.cross(UP).normalized()
    over = side.cross(along)
    lobes = [m.rng.uniform(.85, 1.2) for _ in range(ridges)]
    rows = [(-.04, 24, .2), (0, 31, .3), (.12, 27, .26), (.4, 24, .2), (.72, 21.5, .18), (1, 19.5, .16), (1.0, 14, .0), (1.012, 13.5, 0), (1.012, 8.5, 0), (1.024, 8, 0)]
    for t, r, out in rows:
        middle, ring = a.lerp(b, t), []
        for k in range(ridges):
            for off, far in ((-.25, 1 + out * lobes[k]), (.2, 1 + out * lobes[k] * .82), (.5, 1 - out * .6)):
                c = math.tau * (k + off) / ridges + t * .8 + .3
                ring.append(middle + (side * math.cos(c) + over * math.sin(c)) * r * far + along * (m.rng.uniform(-9, 9) if .05 < t < .9 else 0))
        rings.append(ring)

    def paint(i, k, at, normal):
        if i >= 5:
            return (WOOD, WOOD_DARK)[i % 2]
        if at.y - (a + (b - a) * ((at.x - a.x) / (b.x - a.x))).y > 15:
            return MOSS_LIT if (i + k) % 3 == 0 else MOSS
        return ((COPPER_LIT, COPPER)[(k // 3 + i // 2) % 2], (PLUM, PLUM_DARK)[k // 3 % 2], (RUSSET, PLUM_LIT)[k // 3 % 2])[k % 3]
    skin(m, rings, paint, PLUM_DARK, WOOD)
    # The root plate: roots in all directions, with the soil still between them.
    for k in range(8):
        c = math.tau * k / 8 + .2
        out = side * math.cos(c) + over * math.sin(c)
        far = (78, 60, 70, 64)[k % 4]
        points = [a + out * 16 + along * 10, a + out * far * .6 - along * 10, a + out * far - along * (30 if k % 2 else 2)]
        limb(m, [tuple(p) + (r,) for p, r in zip(points, (14, 8.5, .8))], 4, 1, lambda i, k, at, normal: MOSS if normal.y > .7 else (COPPER, PLUM, RUSSET, PLUM_DARK)[k])
    # The two stumps, with splinters that hold the trunk like fingers.
    for t, h, r, turn in ((.2, 92, 27, .2), (.78, 112, 23, .9)):
        p = a.lerp(b, t)
        bole(m, [(-12, r * 1.5, .85), (10, r * 1.2, .65), (50, r, .36), (h, r * .9, .24)], 5, p.x, p.z, turn=turn, last=WOOD_DARK, jag=6)
        for dx, s, up in ((-10, 1, 32), (11, 1, 24), (0, -1, 34)):
            far = r * .84 * s
            limb(m, [(p.x + dx * .8, h - 26, p.z + far * .6, 5), (p.x + dx, h + 2, p.z + far * 1.16, 6.5), (p.x + dx * 1.2, h + up, p.z + far * 1.34, .5)], 4, 1, lambda i, k, at, normal: WOOD if i and k == 0 else (COPPER_LIT, PLUM, RUSSET, PLUM_DARK)[k])
    # Young trees on its back.
    for t, h, r, lean, tone in ((.13, 46, 27, -7, EMERALDS), (.38, 62, 33, 5, TEALS), (.9, 50, 28, 6, GOLDS)):
        p = a.lerp(b, t) + UP * 18
        limb(m, [(p.x, p.y, p.z, 4.4), (p.x + lean, p.y + h * .55, p.z, 3), (p.x + lean * .4, p.y + h, p.z, 1.6)], 4, 1, lambda i, k, at, normal: (COPPER, PLUM, RUSSET, COPPER_LIT)[k])
        pad(m, p.x + lean * .4, p.y + h, p.z, r, tone, 8, full=False, thick=r * .34)
        if h != 50:
            pad(m, p.x + lean * 3, p.y + h * .72, p.z + 6, r * .6, tone, 8, full=False, thick=r * .22)
    # The path with its lamps, a hut, and windows in the side of the trunk.
    p = a.lerp(b, .6)
    hut(m, p.x, p.y + 21, p.z, 10, 6, .4)
    for t in (.24, .48, .74):
        p = a.lerp(b, t) + UP * 20 + Vector((0, 0, 9))
        rope(m, p, p + UP * 12, .8, PLANK)
        drop(m, p.x, p.y + 19, p.z, 3, 8, LAMP, 4, GLOW, .5)
    for t in (.36, .5, .64):
        p = a.lerp(b, t)
        window(m, lambda y: (p.x, p.z, 23.4 - t * 3), p.y - 6, math.pi / 2, 7, 10)


def coil_fern(m):
    """The slim ones between the giants: two stems out of the mist that never uncurled, with
    pods in a row under each coil, at the height of the road and above it."""
    for x, z, high, r, facing, blades, turns, tone in ((12, -2, 140, 20, .2, 4, 13, EMERALDS), (-22, 4, 110, 15, 2.9, 3, 11, GOLDS)):
        c, s = math.cos(facing), math.sin(facing)

        def spot(out, y, across=0.0):
            return Vector((x + c * out - s * across, y, z + s * out + c * across))
        line = [(0, -12, 6), (-7, high * .34, 5), (-4, high * .66, 4.4)]
        for k in range(turns):
            a = -.25 + k * .68
            far = r * (1 - k * .066)
            line.append((r * -.06 + math.cos(a) * far, high + math.sin(a) * far, 4.2 - k * .24))
        limb(m, [tuple(spot(out, y)) + (g,) for out, y, g in line], 3, 1, lambda i, k, at, normal: (tone[2], tone[3], tone[4])[k] if i > 2 else (MOSS_LIT, MOSS, TEALS[3])[k], fade=(0, 80))
        # Pods under the coil, and blades up the stem.
        for k, long in ((8, 17), (9, 14), (10, 16), (11, 13)):
            out, y, g = line[k]
            p = spot(out, y - 1)
            drop(m, p.x, p.y, p.z, r * .17, long * r / 19, n=4)
        for k in range(blades):
            y, way = high * (.36 + .13 * k), -1 if k % 2 else 1
            rings = [[spot(-5 + way * far * 27, y + up + wide * w, way * far * 7 + thick) for w, thick in ((-.5, 0), (.5, 0), (0, 3))] for far, up, wide in ((0, 0, 4), (.5, 14, 13), (1, 13, .6))]
            skin(m, rings, lambda i, k, at, normal: tone[(1, 4, 3)[k]], tone[1], tone[2])


# --- Over the road, at true size --------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the feet go down to y = -70.
def hollow_trunk(m):
    """A giant that the road goes straight through. Its bark runs up past the hole, the rings
    of its wood show in the cut, and the innermost one is bright with sap. Above the road
    somebody keeps watch, and higher up the trunk is broken off."""
    # Half of everything, from the left foot to the middle: the hole, and the bark round it.
    hole = [(-42, -70), (-42, -35), (-41.5, 0), (-40.5, 28), (-35, 40.5), (-22, 49.5), (-8, 53)]
    rim = [(-49, -70), (-49.5, -35), (-49, 0), (-48, 28), (-42, 45), (-27, 57), (-9.5, 61.5)]
    hole += [(-x, y) for x, y in reversed(hole)]
    rim += [(-x, y) for x, y in reversed(rim)]
    # How far the plates of bark stand out, and where the trunk breaks, from left to right.
    front = [17.5, 14, 18.5, 13.5, 18, 14.5, 18.5, 14]
    tops = [92, 101, 87, 108, 97, 111, 93, 84, 96, 80, 88, 76]
    # The trunk as columns of points: at the hole they start at its rim, else at the feet.
    feet, flare = (-70, -35, 0, 28, 74), ((66, 80), (62, 73), (59, 68), (57, 65), (55, 61))
    at = {}

    def point(key, p):
        at[key] = m.bm.verts.new(p)
    for face in (1, -1):
        for i, (x, y) in enumerate(rim):
            point((face, i, 0), (x, y, face * (front[min(max(i - 3, 0), 7)] - (2 if y < 0 else 0))))
        for c in range(8):
            x, z = rim[c + 3][0], front[c]
            point((face, c + 3, 1), (x * 1.0, 74 + m.rng.uniform(-3, 3), face * z))
            point((face, c + 3, 2), (x * .97, tops[c + 2] + m.rng.uniform(-3, 3), face * z * .92))
        for way in (-1, 1):
            for r, y in enumerate(feet):
                point((face, "a", way, r), (way * flare[r][0], y, face * 17.5))
                point((face, "b", way, r), (way * flare[r][1], y, face * 8))
            point((face, "a", way, 5), (way * 53, tops[1 if way < 0 else 10], face * 15.5))
            point((face, "b", way, 5), (way * 58, tops[0 if way < 0 else 11], face * 7))

    def column(face, name, r):
        """A point of a column at row r: 0 to 2 below the arch, 3 beside it, 4 above it, 5 at the break."""
        if isinstance(name, tuple):
            return at[(face,) + name + (r,)]
        inner = 3 if name == 3 else 10
        return at[(face, name, 0)] if r == 3 else at[(face, name, r - 3)] if r > 3 else at[(face, r if inner == 3 else 13 - r, 0)]
    looks = []

    def face_of(points, color, kind=PLAIN):
        looks.append((m.bm.faces.new(points), color, kind))
    bark = (RUSSET, COPPER, PLUM, COPPER_LIT, RUSSET, COPPER, PLUM_DARK, COPPER_LIT, PLUM, COPPER, PLUM_LIT)
    order = [("b", -1), ("a", -1)] + list(range(3, 11)) + [("a", 1), ("b", 1)]
    for r in range(5):
        for face in (1, -1):
            for j, (p, q) in enumerate(zip(order, order[1:])):
                if r < 3 and isinstance(p, int) and isinstance(q, int):
                    continue
                shade = bark[j]
                if j < 2 and r in (2, 3):
                    shade = (MOSS, MOSS_LIT)[j]
                if r == 4 and j % 3 == 1:
                    shade = mix(shade, PLUM_DARK, .4)
                face_of((column(face, p, r), column(face, q, r), column(face, q, r + 1), column(face, p, r + 1)), shade)
        for way in (-1, 1):
            face_of([at[(f, "b", way, k)] for f, k in ((1, r), (-1, r), (-1, r + 1), (1, r + 1))], PLUM_DARK if r % 2 else PLUM)
    # The break: pale wood, and a dark hollow in the middle.
    ring = [column(1, p, 5) for p in order] + [column(-1, p, 5) for p in reversed(order)]
    inner = [m.bm.verts.new((v.co.x * .8, 72, v.co.z * .5)) for v in ring]
    for i in range(len(ring)):
        j = (i + 1) % len(ring)
        face_of((ring[i], ring[j], inner[j], inner[i]), WOOD if i % 2 else WOOD_DARK)
    face_of(inner, PLUM_DARK)
    # The cut round the hole, ring by ring, and the way through.
    cuts = {}
    for face in (1, -1):
        cuts[face] = [[at[(face, i, 0)] for i in range(14)]]
        for t, deep in ((.42, 14.5), (.8, 13), (1, 11.5)):
            cuts[face].append([m.bm.verts.new((rim[i][0] + (hole[i][0] - rim[i][0]) * t, rim[i][1] + (hole[i][1] - rim[i][1]) * t, face * deep)) for i in range(14)])
        for r, (color, kind) in enumerate(((WOOD_DARK, PLAIN), (WOOD, PLAIN), (LAMP, GLOW))):
            for i in range(13):
                tone = color if kind == GLOW or i % 2 else mix(color, RUSSET, .22)
                face_of([cuts[face][r][i], cuts[face][r][i + 1], cuts[face][r + 1][i + 1], cuts[face][r + 1][i]], tone, kind)
    for i in range(13):
        face_of([cuts[1][3][i], cuts[1][3][i + 1], cuts[-1][3][i + 1], cuts[-1][3][i]], (PLUM, PLUM_LIT, RUSSET)[i % 3])
    # The two feet.
    for way in (-1, 1):
        inner_side = [cuts[f][r][0 if way < 0 else 13] for f, order_of in ((1, (0, 1, 2, 3)), (-1, (3, 2, 1, 0))) for r in order_of]
        face_of(inner_side + [at[(-1, "a", way, 0)], at[(-1, "b", way, 0)], at[(1, "b", way, 0)], at[(1, "a", way, 0)]], PLUM)
    outward(m, [f[0] for f in looks])
    dress(m, [(f, (color, kind)) for f, color, kind in looks], (-70, -5))
    # Roots that come down over the bark on both sides of the hole.
    stripes = lambda i, k, at, normal: (COPPER_LIT, MOSS, PLUM, PLUM_DARK, COPPER)[k]
    for points in (((-20, 80, 6), (-45, 60, 5), (-57, 22, 5), (-70, -70, 7)), ((32, 72, 5), (51, 44, 4.5), (58, 6, 5), (72, -70, 7))):
        for face in (1, -1):
            limb(m, [(x, y, face * (20.5 - r), r) for x, y, r in points], 5, 1, stripes, fade=(-70, -5))
    # Leaves that still grow from its shoulders.
    for way, y, tone, r in ((-1, 58, EMERALDS, 20), (1, 48, GOLDS, 18)):
        limb(m, [(way * 57, y, 0, 6), (way * 70, y + 18, 0, 2)], 4, 1)
        pad(m, way * 65, y + 21, 0, r, tone, 8, 19, full=False, thick=6)
    # The watch: three windows over the road, and lanterns under the arch.
    for face in (1, -1):
        for x, y in ((0, 70), (-14, 66), (14, 66)):
            window(m, lambda h: (x, 0, 16.2), y, face * math.pi / 2, 5, 9)
    for x, y in ((-19, 50), (0, 52), (19, 50)):
        lantern(m, x, y + 1.5, 0, 2.8, 7)


def bough_arch(m):
    """One mossy limb that a giant holds out over the road, with leaves on its back, vines
    and a row of lanterns beneath it."""
    at = bole(m, [(-70, 17, .2), (-28, 16, .2), (14, 15.5, .22), (52, 14.5, .22), (99, 8, .14)], 5, -62, 0, .004, foot=(-70, -5), moss=(0, 70))
    limb(m, [(-68, 8, 0, 7), (-52, 39, 0, 12), (-14, 55, 1, 10.5), (24, 57, -1, 8), (52, 51, 1, 5), (69, 52, 0, 2)], 7, 2)
    limb(m, [(-16, 57, 0, 6.5), (-2, 72, 2, 4), (4, 82, 2, 2)], 5, 1)
    pad(m, 5, 84, 0, 25, TEALS, 10, 18, thick=7)
    pad(m, 53, 59, 0, 23, EMERALDS, 8, 18, thick=6, full=False)
    pad(m, 35, 64, 1, 17, GOLDS, 8, 15, full=False, thick=5)
    pad(m, -58, 98, 0, 23, EMERALDS, 8, 19, full=False, thick=7)
    limb(m, [(-60, 62, 0, 6), (-40, 78, 0, 3.4), (-31, 82, 0, 1.6)], 4, 1)
    pad(m, -31, 84, 0, 16, GOLDS, 8, 15, full=False, thick=5)
    hut(m, -36, 58, 0, 7.5, 6, .3)
    for x, y, long in ((-28, 41, 1.5), (-12, 45, 5), (4, 48, 7), (20, 50, 8), (36, 48, 7), (51, 46, 6)):
        lantern(m, x, y, 0, 2.6, long)
    # Vines, in front of the lanterns and behind them.
    for i, (x, y, end) in enumerate(((-20, 44, 33), (-4, 48, 35), (12, 50, 34), (28, 50, 36), (44, 48, 33))):
        z, green = 4 if i % 2 else -4, (MOSS_LIT, EMERALDS[1], TEALS[1]) if i % 2 else (TEALS[2], TEALS[1], MOSS)
        limb(m, [(x, y + 2, z, .8), (x, (y + end) / 2, z, 2.4), (x, end, z, .3)], 3, 1, lambda i, k, at, normal: green[k])


# --- Right behind the wall, at true size: x = 0 is the side to the road -----
def tuft(m, x, y, z, r, tone, n=6):
    pad(m, x, y, z, r, tone, n, thick=r * .6, full=False)


def lantern_sapling(m):
    """A slim young tree that holds a lantern out to the road."""
    limb(m, [(8.6, -70, 0, 2.7), (8, 0, 0, 1.9), (9.8, 30, 0, 1.6), (7.4, 58, 0, .8)], 5, 1, lambda i, k, at, normal: (COPPER_LIT, PLUM, COPPER, RUSSET, PLUM_DARK)[k], PLUM, PLUM, (-70, -10))
    limb(m, [(9.6, 26, 0, 1.0), (6, 36, 0, .8), (2.9, 35, 0, .5)], 3, 1, lambda *_: RUSSET)
    m.lathe([(1.5, 24), (2.7, 27), (2.3, 32), (.3, 35)], 4, [LAMP, LAMP, STRAW], 2.9, 0, kind=[GLOW, GLOW, PLAIN], turn=.8, cap_color=STRAW)
    tuft(m, 7.1, 59, 0, 6.6, EMERALDS)
    tuft(m, 9, 46, 1.5, 4.4, GOLDS)


def bud_tendril(m):
    """A tendril that uncurls beside the road, with a row of glowing buds."""
    points = [(8.6, -70, 0, 2.6), (7.4, -14, 0, 2.2), (9.6, 16, 0, 2.0), (11.8, 38, 0, 1.8), (11.2, 49, 0, 1.6), (8.4, 54.4, 0, 1.5), (4.6, 54.6, 0, 1.4), (2.3, 50.6, 0, 1.2), (3.4, 46.2, 0, 1.0), (7, 45.8, 0, .8), (7.6, 48.8, 0, .4)]
    limb(m, points, 4, 1, lambda i, k, at, normal: (EMERALDS[2], EMERALDS[4])[k % 2] if i > 3 else (MOSS_LIT, TEALS[3], EMERALDS[4], MOSS)[k], TEALS[0], EMERALDS[2], (-70, -10))
    # Buds that grow out of the stem towards the road, the last one under the coil.
    for a, b, r in (((8.2, 6, 0), (2.2, 1, 0), 1.7), ((9.2, 19, 0), (3.2, 14, 0), 1.7), ((10.4, 31, 0), (4.4, 26, 0), 1.8), ((3.2, 47, 0), (3, 38, 0), 2.1)):
        spike(m, a, b, r, POD, 4, GLOW, .6)
        LIGHTS.setdefault(m.name, []).append((round((a[0] + b[0]) / 2), round((a[1] + b[1]) / 2), 0, POD))


run("canopy", [world_tree, disc_tree, fork_tree, riven_giant, limb_bridge, balcony_tree, hanging_village, vine_curtain, windfall_trunk, coil_fern,
    hollow_trunk, bough_arch, lantern_sapling, bud_tendril])
for name, spots in LIGHTS.items():
    print("LIGHTS", name, spots)
