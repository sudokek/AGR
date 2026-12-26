"""Deep swamp: what stands beside the tracks in a murky swamp, as assets/scenery/swamp.glb.
Huge mangroves on stilt roots, drowned trees hung with moss, giant lily pads, one huge
flower, reeds, a rotting hut, a sunken idol, logs with shelf fungus and swamp gas lamps.
  blender -b --factory-startup -P art/scenery/worlds/swamp.py -- <folder for the .glb> [<folder for pictures>]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# One palette: murky olive, wet brown, black water green, and one sickly yellow-green glow.
BARK, BARK2, ROOT = "3b2d1f", "55422b", "261d15"
DEAD, DEAD2 = "8a846c", "625c49"
LEAF, LEAF2, LEAF3 = "3a481f", "596a2b", "262f18"
MOSS, MOSS2 = "909a6c", "6a754c"
PAD, PAD2, PAD3 = "3d5a2b", "5c7a37", "4a3d22"
MUD, DARK, IRON = "29281b", "15130e", "1b1e19"
STONE, STONE2, STONE3, TOOTH = "5c6351", "474e41", "1f241c", "a3a68a"
PLANK, PLANK2, THATCH, THATCH2 = "5d4a35", "33281c", "5a5229", "3f3a1f"
STRAW, SEED, CAP = "9a9556", "5e3519", "b7a25e"
PETAL, PETAL2, PETAL3 = "dfe6ae", "b4b98a", "5f6238"
SICK, SICK2, LANTERN = "c6f23e", "e6ff8f", "e8d86a"


def limb(m, points, radii, colors, n=5, kind=PLAIN, squash=1.0):
    """One branch skinned through the points, so it has no seams where it bends."""
    points = [Vector(p) for p in points]
    rings, side = [], None
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if side is None:
            side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
        else:
            side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        rings.append([p + (side * math.cos(a) + other * math.sin(a) * squash) * radii[i] for j in range(n) for a in [math.tau * (j + .5) / n]])
    m.shape(rings, colors, kind)


def beard(m, x, y, z, length, r, n=4):
    """Moss that hangs from x, y, z. Start it inside what it hangs from."""
    drift = m.rng.uniform(-.06, .06) * length
    limb(m, [(x, y, z), (x + drift * .3, y - length * .3, z + drift * .3), (x + drift, y - length, z)], [r * .85, r, .12], [MOSS2, MOSS], n)


def shelf(m, x, y, z, turn, r, thick, kind=SOFT, top=CAP, under=SICK, top_kind=PLAIN, n=5):
    """A bracket of fungus: half a disc that sticks out towards `turn` and glows from below."""
    out, side = Vector((math.cos(turn), 0, math.sin(turn))), Vector((-math.sin(turn), 0, math.cos(turn)))
    def half(k, y, back):
        return [Vector((x, y, z)) + out * (math.cos(a) * r * k - back) + side * math.sin(a) * r * k for i in range(n) for a in [math.pi * (i / (n - 1) - .5)]]
    m.shape([half(.4, y - thick, r * .1), half(1, y, 0)], under, kind, True, top, top_kind)


def pad(m, x, z, r, rim, turn=0.0, n=10, deep=8.0):
    """A giant lily pad with a turned-up rim and a notch, on a foot that goes under water."""
    def ring(k, y):
        return [Vector((x + math.cos(a) * r * k * cut, y, z + math.sin(a) * r * k * cut)) for i in range(n) for a in [turn + math.tau * i / n] for cut in [.3 if i == 0 else 1]]
    m.shape([ring(.2, -deep), ring(.9, -.5), ring(1.03, rim), ring(.95, rim), ring(.92, 1.2)], [PAD3, PAD3, PAD, PAD], cap_color=PAD2)


def petal(m, x, y, z, turn, spine, inside, outside, kind=PLAIN):
    """A pointed petal from x, y, z towards `turn`. spine: (how far out, how far up, how wide)."""
    out, side = Vector((math.cos(turn), 0, math.sin(turn))), Vector((-math.sin(turn), 0, math.cos(turn)))
    mids = [Vector((x, y + up, z)) + out * far for far, up, wide in spine]
    rows = []
    for i, (far, up, wide) in enumerate(spine):
        along = (mids[min(i + 1, len(mids) - 1)] - mids[max(i - 1, 0)]).normalized()
        under = along.cross(side)
        rows.append([m.bm.verts.new(mids[i] - side * wide / 2), m.bm.verts.new(mids[i] + side * wide / 2), m.bm.verts.new(mids[i] + under * (wide * .2 + .4))])
    faces = [(m.bm.faces.new(rows[0]), outside, PLAIN), (m.bm.faces.new(rows[-1]), outside, PLAIN)]
    for a, b in zip(rows, rows[1:]):
        faces += [(m.bm.faces.new((a[0], a[1], b[1], b[0])), inside, kind), (m.bm.faces.new((a[1], a[2], b[2], b[1])), outside, PLAIN), (m.bm.faces.new((a[2], a[0], b[0], b[2])), outside, PLAIN)]
    m.finish_faces(faces)


def tilted(m, start, pitch=0.0, roll=0.0, about=(0, 0, 0)):
    """Leans every point made since `start` (a count of points). Gives back where a point went."""
    spin, about = Matrix.Rotation(roll, 3, "Z") @ Matrix.Rotation(pitch, 3, "X"), Vector(about)
    for v in list(m.bm.verts)[start:]:
        v.co = spin @ (v.co - about) + about
    return lambda p: spin @ (Vector(p) - about) + about


def mangrove_tree(m, k, roots, forks, under, limbs, spread, lump, crown, beards, drops, fungus, leader=False, foot=-13.0):
    """A mangrove on stilt roots. k: its size, 1 is 260 m tall. The trunk starts where the roots meet."""
    rng = m.rng
    for i in range(roots):
        a = math.tau * (i + rng.uniform(-.25, .25)) / roots
        dx, dz = math.cos(a), math.sin(a)
        reach, high = rng.uniform(74, 132) * k, rng.uniform(66, 116) * k
        arch = [Vector((dx * 5 * k, high, dz * 5 * k)), Vector((dx * reach * .44, high * rng.uniform(.9, 1.05), dz * reach * .44)), Vector((dx * reach * .82, high * .5, dz * reach * .82)), Vector((dx * reach, foot, dz * reach))]
        limb(m, arch, [6.4 * k, 5.6 * k, 4.2 * k, 2.8 * k], [BARK, BARK, ROOT], 5)
        if i % 2 == 0 and i // 2 < forks:
            b, far = a + rng.choice((-1, 1)) * rng.uniform(.28, .5), reach * rng.uniform(.9, 1.15)
            limb(m, [arch[1].lerp(arch[2], .4), (math.cos(b) * far * .86, high * .3, math.sin(b) * far * .86), (math.cos(b) * far, foot, math.sin(b) * far)], [3.6 * k, 2.8 * k, 1.9 * k], [BARK, ROOT], 4)
    for i in range(under):
        a = math.tau * i / under + 1
        limb(m, [(0, 62 * k, 0), (math.cos(a) * 12 * k, 30 * k, math.sin(a) * 12 * k), (math.cos(a) * 22 * k, foot, math.sin(a) * 22 * k)], [5 * k, 3.6 * k, 2.4 * k], [BARK, ROOT], 4)
    m.lathe([(7 * k, 50 * k), (17 * k, 76 * k), (14 * k, 112 * k), (18 * k, 146 * k), (9 * k, 160 * k)], 8, [ROOT, BARK, BARK, BARK2], rough=.1)
    tops = []
    for i in range(limbs):
        a = math.tau * (i + rng.uniform(-.2, .2)) / limbs + .5
        dx, dz = math.cos(a), math.sin(a)
        out, top = rng.uniform(*spread) * k, rng.uniform(192, 212) * k
        elbow, tip = Vector((dx * out * .5, 182 * k, dz * out * .5)), Vector((dx * out, top, dz * out))
        limb(m, [(0, 146 * k, 0), elbow, tip], [11 * k, 7.5 * k, 4 * k], [BARK, BARK2], 6)
        m.rock(tip.x * 1.06, top + 6 * k, tip.z * 1.06, lump[0] * k, lump[1] * k, lump[0] * k, LEAF3 if i % 2 else LEAF, LEAF2, 2)
        tops.append((Vector((tip.x * 1.06, top + 6 * k, tip.z * 1.06)), elbow, tip))
    m.rock(0, 230 * k, 0, crown[0] * k, crown[1] * k, crown[0] * k, LEAF, LEAF2, crown[2])
    if leader:
        limb(m, [(0, 150 * k, 0), (7 * k, 215 * k, -5 * k), (-3 * k, 276 * k, 3 * k)], [10 * k, 8 * k, 4.5 * k], [BARK, BARK2], 6)
        m.rock(-3 * k, 286 * k, 3 * k, 66 * k, 30 * k, 62 * k, LEAF3, LEAF2, 2)
    for i in range(beards):
        b, d = rng.uniform(0, math.tau), rng.uniform(.25, .6) * lump[0] * k
        at = tops[i % limbs][0]
        beard(m, at.x + math.cos(b) * d, at.y - 2 * k, at.z + math.sin(b) * d, rng.uniform(52, 96) * k, 5.2 * k)
    for i in range(drops):
        centre, elbow, tip = tops[i % limbs]
        p = elbow.lerp(tip, .6)
        limb(m, [p, (p.x * 1.04 + rng.uniform(-4, 4) * k, p.y * .5, p.z * 1.04 + rng.uniform(-4, 4) * k), (p.x * 1.12, foot, p.z * 1.12)], [2.2 * k, 2.6 * k, 2 * k], [BARK2, ROOT], 4)
    for i in range(fungus):
        a, y = i * 2.3 + .4, (86 + i * 10) * k
        shelf(m, math.cos(a) * 11 * k, y, math.sin(a) * 11 * k, a, rng.uniform(18, 24) * k, 6.5 * k, GLOW)


def great_mangrove(m):
    mangrove_tree(m, 1.0, roots=15, forks=7, under=3, limbs=5, spread=(80, 100), lump=(72, 30), crown=(98, 40, 3), beards=20, drops=5, fungus=6, leader=True)


def mangrove(m):
    mangrove_tree(m, .42, roots=9, forks=3, under=2, limbs=3, spread=(58, 78), lump=(64, 30), crown=(82, 40, 2), beards=9, drops=2, fungus=0, foot=-10.0)


def drowned_tree(m):
    """A dead tree standing in the water, hung with moss."""
    rng = m.rng
    m.lathe([(14, -11), (9.5, 3), (6.4, 16), (5.2, 34)], 7, [DEAD2, DEAD2, DEAD], rough=.1)
    trunk = [Vector(p) for p in ((0, 30, 0), (3, 52, 1), (-2, 74, -1), (1.5, 93, 0))]
    limb(m, trunk, [5.3, 4.4, 3.4, 2.2], DEAD, 6)
    limb(m, [(1.5, 91, 0), (3.5, 99, 1)], [1.6, .2], DEAD2, 4)
    for t, a, far, rise in ((.14, .3, 38, 7), (.32, 2.6, 33, 11), (.5, 4.5, 31, 5), (.66, 1.4, 27, 12), (.84, 3.6, 21, 9)):
        j = int(t * 3)
        p = trunk[j].lerp(trunk[j + 1], t * 3 - j)
        mid = p + Vector((math.cos(a) * far * .55, rise, math.sin(a) * far * .55))
        end = p + Vector((math.cos(a) * far, rise * .4, math.sin(a) * far))
        limb(m, [p, mid, end], [2.8, 2, .7], DEAD, 4)
        for q in (.4, .95, 1.5):
            at = p.lerp(mid, q) if q < 1 else mid.lerp(end, q - 1)
            beard(m, at.x, at.y, at.z, rng.uniform(17, 34), 3.6)
    limb(m, [(-15, -9, 7), (-20, 16, 9), (-28, 42, 10)], [4.6, 3.4, 1.6], [DEAD2, DEAD], 5)
    beard(m, -24.5, 30, 9.6, 22, 3.2)
    for i in range(5):
        a, d, h = i * 1.3 + .6, rng.uniform(15, 26), rng.uniform(6, 11)
        m.lathe([(2.6, -6), (1.5, h * .6), (.3, h)], 5, DEAD2, math.cos(a) * d + 4, math.sin(a) * d)


def swamp_flower(m):
    """The one huge flower, open on its leaf, with a heart that glows."""
    rng = m.rng
    pad(m, 6, 4, 62, 5, 2.2, 12, 10)
    limb(m, [(0, -10, 0), (4, 14, 3), (0, 36, 0)], [10, 8.5, 9], [PAD3, LEAF], 7)
    m.lathe([(8, 32), (24, 42), (29, 50), (20, 52)], 9, [LEAF3, LEAF, LEAF])
    for i in range(9):
        a, lift = math.tau * i / 9, rng.uniform(.7, 1.25)
        petal(m, math.cos(a) * 16, 46, math.sin(a) * 16, a, [(0, 0, 10), (22, 10 * lift, 38), (48, 13 * lift, 40), (70, 2 * lift, 5)], PETAL2, PETAL3)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        petal(m, math.cos(a) * 11, 50, math.sin(a) * 11, a, [(0, 0, 8), (15, 11, 24), (29, 27, 26), (36, 46, 3)], PETAL, PETAL2)
    m.lathe([(7, 50), (15, 64), (18, 82), (11, 94)], 8, [LEAF, SICK, SICK], kind=[PLAIN, GLOW, GLOW], cap_color=SICK2, cap_kind=GLOW)
    limb(m, [(46, -6, -30), (60, 22, -38), (56, 50, -34)], [4.5, 3.6, 3.6], [PAD3, LEAF], 5)
    m.lathe([(3.5, 48), (10, 60), (8, 76), (.5, 90)], 6, [LEAF, PETAL3, PETAL2], 56, -34)


def lily_pads(m):
    pad(m, -6, 2, 23, 4.6, .5, 10)
    pad(m, 24, -12, 14, 3.6, 2.4, 9)
    pad(m, 16, 19, 10.5, 3, 4.3, 8)
    m.tube((-27, -5, -19), (-28, 8, -20), 1.2, PAD, 4)
    m.lathe([(1, 6.5), (3.6, 9), (2.8, 12.5), (.2, 15)], 5, [LEAF, PETAL3, PETAL2], -28, -20)
    for i in range(5):
        a = math.tau * i / 5 + .3
        petal(m, -2 + math.cos(a) * 1.5, 1.4, 4 + math.sin(a) * 1.5, a, [(0, 0, 2.5), (4.5, 2.6, 6.5), (9, 3.4, .8)], PETAL, PETAL2)
    m.lathe([(1.2, 1.2), (2.4, 3.4), (1.6, 5.2)], 4, SICK2, -2, 4, kind=SOFT, cap_kind=SOFT)


def reeds(m):
    """A clump of reeds with a few cattails among them."""
    rng = m.rng
    m.lathe([(9, -5), (7, .5), (3, 1.6)], 7, MUD, rough=.12)
    for i in range(12):
        a, d, h, out = rng.uniform(0, math.tau), rng.uniform(.5, 6), rng.uniform(10, 19), rng.uniform(.1, .4)
        x, z, dx, dz = math.cos(a) * d, math.sin(a) * d, math.cos(a) * out, math.sin(a) * out
        limb(m, [(x, -1, z), (x + dx * h * .45, h * .55, z + dz * h * .45), (x + dx * h * 1.2, h, z + dz * h * 1.2)], [1.0, .8, .06], [LEAF, LEAF2] if i % 3 else [MOSS2, MOSS], 3)
    for i in range(4):
        a, d, h = i * 1.7 + .4, rng.uniform(2, 5.5), rng.uniform(15.5, 20)
        foot = Vector((math.cos(a) * d, -1, math.sin(a) * d))
        top = Vector((foot.x * 1.5, h, foot.z * 1.5))
        m.tube(foot, top, .45, STRAW, 4, .25)
        m.tube(foot.lerp(top, .64), foot.lerp(top, .9), 1.5, SEED, 6)


def fungus_log(m):
    """A fallen trunk with its plate of roots, covered in shelf fungus."""
    rng = m.rng
    spine, wide = [Vector(p) for p in ((-27, -3, 3), (-8, 4.5, 0), (10, 7, -1.5), (25, 9.5, 0))], [4.6, 5.6, 6.3, 7]
    limb(m, spine, wide, [BARK, BARK2, BARK], 7)
    m.tube((24, 9.5, 0), (28.5, 10.4, 0), 11.5, ROOT, 7, 9)
    for i in range(5):
        a = math.tau * i / 5 + .4
        m.tube((27, 10, 0), (30 + rng.uniform(0, 4), 10 + math.cos(a) * 16, math.sin(a) * 16), 2.4, ROOT, 4, .5)
    for t, s, lift, r in ((.1, 1, .2, 6), (.2, -1, .5, 5), (.34, 1, .55, 8), (.45, -1, .1, 7), (.56, 1, -.1, 5.5), (.62, -1, .6, 6), (.74, 1, .5, 8.5), (.84, -1, .3, 7), (.9, 1, -.2, 5)):
        j = min(int(t * 3), 2)
        p, w = spine[j].lerp(spine[j + 1], t * 3 - j), wide[j] + (wide[j + 1] - wide[j]) * (t * 3 - j)
        shelf(m, p.x, p.y + lift * w, p.z + s * w * .45, s * math.pi / 2 + rng.uniform(-.3, .3), r, 2.6, SOFT, SICK2, SICK, SOFT)


def stilt_hut(m):
    """A rotting hut on stilts, with a lantern that still burns."""
    rng, start, mid = m.rng, len(m.bm.verts), -3
    m.box(0, 24, 0, 46, 2.4, 36, PLANK2)
    m.box(-5, 26.2, mid, 30, 17.5, 25, PLANK, lean=(1.6, 0))
    m.box(-10, 26.4, 9.6, 8.5, 12.5, 1, DARK)
    m.box(4.5, 32, 9.6, 6.5, 6, 1, DARK)
    m.box(9.4, 31.6, 11, 1, 6.8, 4.6, PLANK2, turn=.5)
    # Thatch in three courses that sags along the ridge, with a hole in it.
    ends = ((-24, 0), (-5, -1), (15.5, 0))
    for low, wide, high, narrow, sag, color in ((40.5, 18, 47.5, 11.5, 1, THATCH), (45.5, 13.5, 55, 6.5, 2.6, THATCH2)):
        m.shape([[(x, low + dip * sag, mid - wide), (x, high + dip * sag, mid - narrow), (x, high + dip * sag, mid + narrow), (x, low + dip * sag, mid + wide)] for x, dip in ends], color)
    m.shape([[(x, 53 + dip * 4.5, mid - 8.5), (x, 63 + dip * 4.5, mid), (x, 53 + dip * 4.5, mid + 8.5)] for x, dip in ends], THATCH)
    hole = len(m.bm.verts)
    m.box(9, 56.2, mid + 4.4, 8.5, 1.4, 8, DARK)
    tilted(m, hole, pitch=.86, about=(9, 56.9, mid + 4.4))
    m.rock(-14, 47, mid + 13, 7, 3, 6, MOSS2, MOSS, 1)
    for x in (-20, 0, 20):
        for z in (-15, 15):
            limb(m, [(x + rng.uniform(-3, 3), -11, z + rng.uniform(-3, 3)), (x + rng.uniform(-1.5, 1.5), 8, z + rng.uniform(-1.5, 1.5)), (x, 24.6, z)], [2, 1.8, 1.7], [ROOT, PLANK2], 5)
    m.tube((-20, 4, 15), (0, 21, 15), .9, PLANK2, 4), m.tube((0, 4, 15), (20, 21, 15), .9, PLANK2, 4), m.tube((20, 5, -15), (20, 21, 15), .9, PLANK2, 4)
    # The porch, the ladder down to the water and a walkway that fell in.
    m.box(31, 22.6, 6, 20, 1.6, 12, PLANK2)
    limb(m, [(40, -11, 11), (38.6, 8, 10.4), (39, 23, 10)], [1.6, 1.5, 1.4], [ROOT, PLANK2], 4)
    limb(m, [(39, -11, 1), (40, 8, 2.4), (39, 23, 2)], [1.6, 1.5, 1.4], [ROOT, PLANK2], 4)
    for z in (2.5, 9.5):
        m.tube((41, 23.4, z), (49, -8, z), .7, PLANK, 4)
    for i in range(5):
        k = .12 + i * .18
        m.tube((41 + 8 * k, 23.4 - 31.4 * k, 2.5), (41 + 8 * k, 23.4 - 31.4 * k, 9.5), .55, PLANK, 4)
    fallen = len(m.bm.verts)
    m.box(-32, 23.4, 5, 18, 1.5, 10, PLANK2)
    tilted(m, fallen, roll=.75, about=(-23, 24.2, 5))
    # The lantern on its pole.
    limb(m, [(23, 24, 15), (24, 36, 17), (28, 45, 19)], [1.0, .85, .6], PLANK2, 4)
    m.tube((28, 45, 19), (33, 43.6, 20.5), .5, PLANK2, 4)
    m.tube((33, 43.6, 20.5), (33, 39.4, 20.5), .3, IRON, 3)
    m.box(33, 38.4, 20.5, 6, 1.6, 6, IRON, top=.3)
    m.box(33, 32.2, 20.5, 5, 6.2, 5, LANTERN, SOFT)
    m.box(33, 31.2, 20.5, 6, 1, 6, IRON)
    limb(m, [(-15, 52, -9), (-15.5, 63, -9), (-13.5, 69, -9.5)], [1.5, 1.5, 1.4], IRON, 5)
    m.lathe([(3.4, 68.5), (.3, 71.5)], 5, IRON, -13.5, -9.5)
    tilted(m, start, pitch=.03, roll=-.045)


def sunk_idol(m):
    """A stone idol that sank to its mouth and leans, with one hand still above the water."""
    start = len(m.bm.verts)
    m.box(0, -13, -4, 104, 16, 62, STONE2, top=.9)
    m.box(0, 0, -2, 46, 12, 42, STONE2)
    m.box(0, 10, 0, 72, 60, 56, STONE, top=.9)
    m.box(0, 47, 5, 82, 12, 58, STONE2)
    for s in (-1, 1):
        eye = len(m.bm.verts)
        m.box(s * 19, 31, 27.6, 24, 13, 4, STONE3)
        m.box(s * 19, 32.5, 29.4, 17, 4, 2, SICK, SOFT)
        tilted(m, eye, roll=s * .22, about=(s * 19, 37, 28))
        m.box(s * 41, 12, -2, 9, 40, 18, STONE2, top=.8)
        m.tube((s * 43, 21, -2), (s * 48.5, 21, -2), 11, STONE, 8)
        m.box(s * 21, 4, 31.5, 7.5, 17, 6, TOOTH, top=.15)
    m.box(0, 17, 31, 18, 27, 11, STONE, top=.45)
    m.box(0, 4.5, 28.5, 52, 9, 5, STONE3)
    m.box(0, -1, 29.5, 60, 6, 9, STONE2)
    m.box(0, 70, 0, 86, 10, 66, STONE2)
    for i in range(6):
        for z in (-33, 33):
            m.box((i - 2.5) * 13.4, 72.4, z, 7, 5, 1.4, STONE3)
    m.box(0, 80, 0, 60, 15, 46, STONE, top=.85)
    m.box(0, 95, 0, 32, 16, 28, STONE2, top=.7)
    m.box(0, 111, 0, 12, 10, 12, STONE, top=.4)
    m.box(0, 80, 20, 30, 24, 7, STONE2, top=.55)
    m.rock(-24, 81, 4, 17, 6, 15, MOSS2, LEAF2, 1)
    m.rock(20, 96, -6, 12, 5, 11, MOSS2, LEAF2, 1)
    m.rock(30, 16, -26, 16, 9, 9, MOSS2, LEAF2, 1)
    where = tilted(m, start, pitch=-.1, roll=.17)
    for p, length in (((-39, 74, 30), 36), ((38, 74, 29), 26), ((-40, 74, -28), 30), ((30, 74, -30), 24), ((0, 74, -31), 18)):
        at = where(p)
        beard(m, at.x, at.y, at.z, length, 3.6)
    # The hand.
    hand = len(m.bm.verts)
    m.box(92, -12, 14, 20, 44, 20, STONE2, top=.9)
    m.box(92, 30, 14, 28, 20, 10, STONE)
    for i in range(4):
        m.box(92 + (i - 1.5) * 7.2, 49, 14, 5.8, 15 + (3, 7, 6, 1)[i], 8, STONE)
    m.box(75, 33, 14, 6.5, 15, 8, STONE, lean=(-5, 0))
    tilted(m, hand, pitch=.12, roll=-.16, about=(92, 0, 14))


def wisp_lamp(m):
    """A swamp gas lamp: a crooked post with a cage in which the gas burns."""
    x, z = 9.5, .3
    m.lathe([(6.5, -6), (4.2, .8), (2, 2.6)], 7, MUD, rough=.12)
    limb(m, [(0, -3, 0), (1.2, 9, .4), (-.4, 18, 0), (1.6, 26, -.3)], [1.5, 1.25, 1.0, .7], [ROOT, BARK, BARK], 5)
    limb(m, [(.4, 22.5, 0), (5.5, 26.5, .3), (x, 25, z)], [.75, .6, .45], BARK, 4)
    m.tube((x, 25, z), (x, 21.6, z), .28, IRON, 3)
    m.lathe([(3.2, 20.2), (.5, 22.2)], 6, IRON, x, z)
    m.lathe([(1.4, 13.8), (2.7, 15.6), (2.1, 18.4), (.9, 20.2)], 6, [SICK, SICK2, SICK], x, z, kind=GLOW, cap_color=SICK, cap_kind=GLOW)
    m.lathe([(1, 12.4), (3.1, 13.4), (3.1, 14)], 6, IRON, x, z)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.tube((x + math.cos(a) * 2.9, 13.8, z + math.sin(a) * 2.9), (x + math.cos(a) * 2.9, 20.4, z + math.sin(a) * 2.9), .22, IRON, 3)
    shelf(m, .6, 7, 0, 2.6, 3.4, 1.4)
    shelf(m, 0, 12, 0, .6, 2.8, 1.2)


# --- Over the road, and right at the wall -----------------------------------
# At true size: x = 0 is the middle of the road, y = 0 its surface. Nothing may come into
# the opening from x = -38 to 38 and y = -3 to 30, and what stands at the wall keeps to x = 0 to 14.
def root_gate(m):
    """A mangrove that stands astride the road on its bent roots, hung with moss."""
    rng = m.rng
    arch = ((-63, -70), (-60, -32), (-56, 2), (-49, 30), (-33, 48), (-9, 57), (13, 56), (34, 47), (49, 29), (56, 0), (60, -34), (64, -70))
    thick = (4.0, 4.6, 5.0, 5.4, 6.2, 7.4, 7.4, 6.2, 5.4, 5.0, 4.6, 4.0)
    for k, lift, z0, z1, thin in ((1.0, 0, -13, 9, 1.0), (.97, -2.5, 12, -11, .72), (1.12, 5, 2, 1, .82)):
        points = [(x * k + (2 if k > 1 else 0), y + (lift if y > 0 else 0), z0 + (z1 - z0) * i / 11 + rng.uniform(-1.5, 1.5)) for i, (x, y) in enumerate(arch)]
        limb(m, points, [r * thin for r in thick], [ROOT, ROOT, BARK, BARK, BARK2, BARK2, BARK2, BARK, BARK, ROOT, ROOT], 5)
    limb(m, [(1, 54, -1), (-2, 72, 0), (3, 90, 0)], [11, 7.5, 6], [BARK, BARK2], 7)
    for x, y, rx, ry, leaf in ((-31, 85, 31, 11, LEAF3), (34, 88, 29, 11, LEAF)):
        limb(m, [(0, 72, 0), (x * .55, 78, 0), (x, y, 0)], [5.5, 4, 2.5], BARK, 4)
        m.rock(x, y, 0, rx, ry, 16.5, leaf, LEAF2, 1, .16)
    m.rock(2, 97, 0, 36, 12, 17.5, LEAF, LEAF2, 2, .16)
    for x, y, z, long in ((-44, 40, 3, 30), (-27, 52, 7, 17), (-14, 58, -7, 20), (21, 54, 5, 16), (45, 38, -4, 33), (-50, 84, 6, 34), (53, 87, -6, 36)):
        beard(m, x, y, z, long, 3.4)
    for x, y, z, a, r in ((-52, 16, -6, 1.3, 9), (-49, 27, 7, 1.5, 8), (-31, 47, -8, -1.5, 9), (6, 53, -5, -1.6, 10), (-5, 54, 6, 1.6, 10), (32, 47, 6, 1.6, 9), (51, 22, -6, -1.4, 9), (54, 8, 5, 1.7, 8)):
        shelf(m, x, y, z, a, r, 3.4, GLOW)


def fallen_giant(m):
    """A giant tree that snapped and came down across the road, onto a dead one. Fungus glows all along it."""
    m.lathe([(18, -70), (13.5, -40), (11.5, 0), (10.5, 45)], 8, [ROOT, BARK, BARK], -61, 0, rough=.08)
    for a, h in ((.4, 17), (2.0, 24), (3.6, 13), (5.2, 20)):
        x, z = -61 + math.cos(a) * 7, math.sin(a) * 7
        limb(m, [(x, 41, z), (x - 1, 45 + h, z)], [4.6, .4], STRAW, 4)
    trunk = [Vector(p) for p in ((-71, 61, 2), (-38, 55, 0), (0, 51, 1), (38, 46, -1), (78, 38, 1))]
    wide = [9.6, 9.8, 9.0, 8.2, 6.6]
    limb(m, trunk, wide, [BARK2, BARK, BARK2, BARK], 8)
    for y, z, long in ((64, -2, 8), (58, 4, 6)):
        limb(m, [(-69, y, z), (-71 - long, y + 3, z)], [4, .4], STRAW, 4)
    # Two of its own branches, broken off short.
    limb(m, [(-22, 55, 0), (-13, 70, -5), (-9, 82, -4)], [4.5, 3.2, .8], [BARK, BARK2], 5)
    limb(m, [(20, 50, 1), (30, 61, 7), (31, 71, 10)], [3.8, 2.6, .7], [BARK, BARK2], 5)
    # The dead tree that caught it: its fork holds the trunk.
    limb(m, [(62, -70, 0), (59, -30, 1), (60, 6, 0), (59, 31, 0)], [9.5, 7, 6, 6.2], [DEAD2, DEAD2, DEAD], 6)
    for s in (-1, 1):
        limb(m, [(59, 26, 0), (60, 38, s * 11), (57, 60, s * 14)], [5, 4, 1], [DEAD, DEAD2], 5)
    for x, y, z, long in ((-49, 55, 7, 38), (49, 41, -5, 26), (72, 37, 4, 28), (57.5, 52, 12.6, 22), (-10.5, 77, -4.5, 17)):
        beard(m, x, y, z, long, 3.4)
    for t, s, lift, r in ((.06, 1, .3, 8), (.16, -1, .35, 10), (.27, 1, .15, 11), (.34, -1, -.2, 8), (.46, 1, .4, 9), (.52, -1, .1, 11), (.63, 1, -.1, 10), (.7, -1, .4, 8), (.83, 1, .2, 8), (.92, -1, .1, 7)):
        j = min(int(t * 4), 3)
        p, w = trunk[j].lerp(trunk[j + 1], t * 4 - j), wide[j] + (wide[j + 1] - wide[j]) * (t * 4 - j)
        shelf(m, p.x, p.y + lift * w, p.z + s * w * .75, s * math.pi / 2 + m.rng.uniform(-.25, .25), r, 3.4, GLOW)
    m.rock(-30, 62.5, 0, 14, 4, 7.5, MOSS2, LEAF2, 1)
    m.rock(9, 58, 0, 12, 4, 7, LEAF, LEAF2, 1)


def moss_post(m):
    """A drowned trunk behind the wall, with moss on its one branch and two lights of fungus."""
    limb(m, [(9, -70, 0), (7.4, -25, .5), (8, 6, 0), (6.6, 30, -.8), (8.4, 47, .5), (7.4, 61, 0)], [4.2, 3.6, 3.1, 2.5, 1.9, .3], [DEAD2, DEAD2, DEAD, DEAD, DEAD], 5)
    limb(m, [(7.4, 39, 0), (10, 46, 6), (11.2, 45, 12.6)], [1.8, 1.3, .5], DEAD2, 3)
    for x, y, z, long, r in ((9.8, 46, 5.6, 20, 2.4), (10.8, 45.5, 11, 14, 2.0), (8, 50, -.6, 15, 2.4)):
        beard(m, x, y, z, long, r, 3)
    shelf(m, 7.2, 14, 0, -1.5, 6.8, 3, GLOW)
    shelf(m, 7, 25, 0, 1.7, 5.8, 2.6, GLOW)


def fungus_stake(m):
    """One bent root behind the wall, with glowing fungus that winds up it."""
    line = [Vector(p) for p in ((8, -70, 0), (6, -15, 0), (7.6, 14, 1), (5.8, 34, -1), (8.4, 56, 0))]
    limb(m, line, [3.8, 3.1, 2.7, 2.2, .5], [ROOT, BARK, BARK2, BARK2], 5)
    for x, y, a, r in ((7, 4, 1.3, 6.8), (7.2, 12, -.9, 6.6), (7.4, 23, 2.2, 5.6), (6, 31, -.5, 7.2), (6.3, 38, 1.6, 4.6), (7, 46, -1.2, 3.6)):
        shelf(m, x, y, 0, a, r, r * .42, GLOW)


run("swamp", [great_mangrove, swamp_flower, mangrove, drowned_tree, sunk_idol, stilt_hut, fungus_log, lily_pads, reeds, wisp_lamp,
             root_gate, fallen_giant, moss_post, fungus_stake])
