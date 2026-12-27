"""Frozen rigs: the pole of the ocean of the storm rigs, in a clear, still, polar night. The
sea has frozen round the rigs, floes lie pushed over each other, and an icebreaker with all
its lights on sits stuck with its bow up on the ice.
  blender -b --factory-startup -P art/scenery/worlds/rigs_ice.py -- <folder for the .glb> [<folder for pictures>]
The second map of the world of rigs.py: its steel, its lamps and its tools come from there,
and the map uses its rigs as well. y = 0 is the ice, about 30 m below the road. Seen from the
road, for what stands beside it at true size, the ice lies at about y = -43.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
sys.dont_write_bytecode = True
import kit
# The tools and the paint of the main kit, without making that kit once more.
make_kit, kit.run = kit.run, lambda kind, models: None
from rigs import *
kit.run = make_kit

# Ice from its snow down into its depths, and the black water under it.
SNOW, ICE, BLUE, DEEP, ABYSS = "ecf5fc", "b4d6ee", "5a9fdc", "1f5fae", "103668"
PALE = "86bbe6"
RIME, WATER = "dbe9f2", "060c16"
## Thin ice that the sky shines through.
CLEAR = "8fd0f6"
## Where the ice lies for what stands at the road.
ROAD_ICE = -43.0


# --- Tools --------------------------------------------------------------------
def place(x=0.0, y=0.0, z=0.0, turn=0.0, pitch=0.0, roll=0.0):
    """Where a part goes: tipped sideways (roll, about z), then forward (pitch, about x), then turned."""
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, "Y") @ Matrix.Rotation(pitch, 4, "X") @ Matrix.Rotation(roll, 4, "Z")


def chip(m, r, n=5, rz=None, turn=0.0, rough=.14):
    """An uneven outline (x, z) for a floe."""
    return [(math.cos(a) * r * k, math.sin(a) * (rz or r) * k) for i in range(n) for a in [turn + math.tau * (i + .5) / n] for k in [1 + m.rng.uniform(-rough, rough)]]


def floe(m, at, outline, thick, top=SNOW, bands=(DEEP, BLUE, ICE), under=DEEP):
    """A thick piece of sea ice, white on top and bluer the deeper it goes. outline: (x, z)."""
    levels = ((-.5, .97), (-.2, 1), (.22, 1), (.5, .985))
    loft(m, [[at @ Vector((x * k, y * thick, z * k)) for x, z in outline] for y, k in levels], list(bands), under, top)


def spike(m, base, tip, r, color=RIME, n=4, kind=PLAIN, point=None):
    """An icicle, or a splinter that stands up. Open at its foot, which is inside something."""
    base, tip = Vector(base), Vector(tip)
    along = (tip - base).normalized()
    foot = [m.bm.verts.new(p) for p in round_at(base, along, r, n)]
    neck = [m.bm.verts.new(p) for p in round_at(base.lerp(tip, .5), along, r * .52, n)]
    end = m.bm.verts.new(tip)
    lid = m.bm.faces.new(foot)
    faces = [(m.bm.faces.new((foot[i], foot[(i + 1) % n], neck[(i + 1) % n], neck[i])), color, kind) for i in range(n)]
    faces += [(m.bm.faces.new((neck[i], neck[(i + 1) % n], end)), point or color, kind) for i in range(n)]
    m.finish_faces(faces + [(lid, color, kind)])
    m.bm.faces.remove(lid)


def fringe(m, p, q, many, long, thick=1.6, color=RIME, shift=0):
    """Ice that hangs from an edge from p to q: a row of wedges side by side, long and short in turn."""
    p, q = Vector(p), Vector(q)
    step = (q - p) / many
    side = step.cross(UP).normalized() * thick / 2
    for i in range(many):
        a, b = p + step * i, p + step * (i + 1)
        tip = m.bm.verts.new((a + b) / 2 - UP * long * (.42, 1, .55, .8, .3)[(i + shift) % 5])
        foot = [m.bm.verts.new(v) for v in (a - side, b - side, b + side, a + side)]
        lid = m.bm.faces.new(foot)
        m.finish_faces([(m.bm.faces.new((foot[j], foot[(j + 1) % 4], tip)), color, PLAIN) for j in range(4)] + [(lid, color, PLAIN)])
        m.bm.faces.remove(lid)


def daub(m, faces):
    """Paints faces and leaves the way they look as it is. faces: (face, colour, kind)."""
    for face, color, kind in faces:
        for loop in face.loops:
            loop[m.paint] = rgb(color)
            loop[m.uv].uv = (kind, 0)


def strata(m, faces, low, high, step, tilt, colors):
    """Cuts flat faces into layers that lie at a slant, one colour each from the bottom up.
    tilt: how the layers slope along x."""
    normal = Vector((-tilt, 1, 0)).normalized()
    cut, y = list(faces), low
    while y < high:
        made = bmesh.ops.bisect_plane(m.bm, geom=cut + list({e for f in cut for e in f.edges}) + list({v for f in cut for v in f.verts}), plane_co=(0, y, 0), plane_no=normal, dist=.01)
        cut = [f for f in made["geom"] if isinstance(f, bmesh.types.BMFace)]
        y += step
    layer = lambda f: math.floor((f.calc_center_median().dot(normal) - low * normal.y) / (step * normal.y)) + 1
    daub(m, [(f, colors[max(0, min(layer(f), len(colors) - 1))], PLAIN) for f in cut])


# --- The landmark ---------------------------------------------------------------
## The hull: x along it, half its width at the deck, how deep its keel is, how high its deck.
HULL = [(-150, 24, 3, 33), (-137, 28, -9, 33), (-95, 30, -16, 33), (-30, 30, -16, 33), (45, 30, -15, 34), (84, 28.5, -8, 37), (112, 23.5, 4, 41), (136, 14, 19, 45.5), (152, 2.6, 36, 50)]


def icebreaker(m):
    """A great icebreaker that ran its bow up onto a floe and froze in, with every lamp lit."""
    start = len(m.bm.verts)

    def section(x, wide, keel, deck):
        low, belt = max(9, keel + (deck - keel) * .3), max(23, keel + (deck - keel) * .62)
        half = [(wide * 1.03, deck), (wide * .97, belt), (wide * .9, low), (wide * .7, keel + (low - keel) * .3), (wide * .28, keel)]
        return [Vector((x, y, z)) for z, y in half] + [Vector((x, y, -z)) for z, y in reversed(half)]
    side = (OXBLOOD, OXBLOOD, OXBLOOD_DARK, RUST_DARK, RUST_DARK)
    loft(m, [section(*s) for s in HULL], lambda i, j: RIME if j == 9 else side[min(j, 8 - j)], OXBLOOD_DARK, OXBLOOD)
    # The rail round the deck, with rime on it, and the ice that hangs from it.
    for s in (-1, 1):
        edge = [Vector((x, deck, s * wide * 1.03)) for x, wide, keel, deck in HULL]
        loft(m, [[p + UP * -.6 + Vector((0, 0, s * 1.2)), p + UP * 3.2 + Vector((0, 0, s * 1.2)), p + UP * 4.4 - Vector((0, 0, s * .6)), p - Vector((0, 0, s * .8))] for p in edge], lambda i, j: (YELLOW, RIME, RIME, STEEL)[j], RIME, RIME)
        shift = 0
        for i, many in enumerate((2, 5, 7, 8, 5, 4, 4, 3)):
            fringe(m, edge[i] + Vector((0, 0, s * 1.3)) - UP * .5, edge[i + 1] + Vector((0, 0, s * 1.3)) - UP * .5, many, 9 if i < 5 else 14, 2.2, RIME if i % 2 else ICE, shift)
            shift += many
        # Portholes.
        for i in range(15):
            x = -124 + i * 11.4
            quad(m, [(x + a, b, s * 30.25) for a, b in ((-1.6, 26), (1.6, 26), (1.6, 29), (-1.6, 29))], WARM if i % 5 != 3 else DIM, (0, 0, s), GLOW if i % 5 != 3 else PLAIN)

    # Its stern: the rail goes on there, and the boat bay stands open, lit, right over the water.
    m.box(-150.8, 32.4, 0, 2.2, 5, 51.4, YELLOW, cap_color=RIME)
    fringe(m, (-151.6, 32.6, -24), (-151.6, 32.6, 24), 6, 8, 2, ICE, 1)
    quad(m, [(-150.4, y, z) for y, z in ((17.5, -10), (17.5, 10), (26, 10), (28, 7), (28, -7), (26, -10))], "ff9c2e", (-1, 0, 0), GLOW)
    # The bridge, tier by tier, and wings that reach out over the ice.
    house(m, 30, 34, 0, 90, 50, [(3, OXBLOOD), (13, WHITE), (1.8, YELLOW)], RIME)
    panes(m, 30, 38.4, 0, 90, 50, "snew", (12, 6), 2, (4.4, 3.4), 6, WARM, .8)
    house(m, 36, 51, 0, 68, 42, [(14, WHITE), (1.8, YELLOW)], RIME)
    panes(m, 36, 52.8, 0, 68, 42, "snew", (9, 5), 2, (4.4, 3.4), 6, WARM, .8)
    house(m, 41, 66.5, 0, 48, 36, [(12, WHITE), (1.8, OXBLOOD)], RIME)
    panes(m, 41, 70.4, 0, 48, 36, "snew", (7, 5), 1, (4.4, 3.8), 1, WARM, .85)
    house(m, 47, 80, 0, 30, 78, [(3, WHITE)], RIME)
    m.box(47, 83, 0, 28, 6.5, 76, COLD, GLOW)
    house(m, 47, 89.5, 0, 33, 82, [(3, OXBLOOD), (1.5, RIME)], RIME)
    for s in (-1, 1):
        bar(m, (47, 81, s * 34), (47, 68, s * 17), 1.6, WHITE, 4)
        fringe(m, (31, 89.8, s * 41), (63, 89.8, s * 41), 6, 3.4, 1.8, RIME)
        fringe(m, (-14, 50.6, s * 25.4), (30, 50.6, s * 25.4), 7, 6, 1.6, RIME, 1)
        # Lamps along both sides that look down at the ice, and two ahead over the bow.
        for x, y, z in ((-8, 51, 25), (22, 66, 21.5), (68, 66, 21.5)):
            flood(m, (x, y + 2.2, s * z), (.1, -.65, s), 7.5, 4.6, COLD, YELLOW, 3.4)
        flood(m, (63.5, 92, s * 26), (1, -.3, s * .12), 8, 5, COLD, YELLOW, 3.4)
    # The mast, with lamps on lines from its head to the bow and to the funnels.
    levels = [(94, 6.4), (106, 5), (118, 3.7), (130, 2.5)]
    lattice(m, 44, 0, levels, 1.15, [(94, YELLOW), (118, WHITE)], lambda y: YELLOW if y < 118 else WHITE, .65, 3, chord=3)
    slab(m, 44, 129, 0, 11, 2.4, 11, lip=1.2, top=RIME)
    m.box(46, 133, 0, 3, 3, 22, WHITE)
    bar(m, (44, 131, 0), (44, 151, 0), .9, WHITE, 4, .6)
    bulb(m, 44, 153, 0, 2.4)
    for end, many in ((Vector((146, 55, 0)), 6), (Vector((-24, 90, 0)), 4)):
        top = Vector((44, 131, 0))
        sag = lambda t: top.lerp(end, t) - UP * 22 * t * (1 - t)
        points = [sag(i / 4) for i in range(5)]
        for a, b in zip(points, points[1:]):
            bar(m, a, b, .45, STEEL)
        for i in range(many):
            p = sag((i + .7) / (many + .4))
            bulb(m, p.x, p.y - 1.4, p.z, 1.5, WARM if i % 2 else SODIUM)
    # Two funnels.
    for s in (-1, 1):
        loft(m, [[Vector((-24 + x * k + lean, y, s * 13 + z * k)) for x, z in ((-9, -4), (-5, -7), (5, -7), (9, -4), (9, 4), (5, 7), (-5, 7), (-9, 4))] for y, k, lean in ((33, 1.06, 0), (62, 1, -1.5), (74, .97, -2.2), (82, .95, -2.7), (90, .93, -3.2))], [YELLOW, OXBLOOD, YELLOW, BLACK], None, BLACK)
    # The deck behind them: an open hangar lit from inside, a landing deck over the stern, cranes.
    house(m, -72, 33, 0, 38, 44, [(17, OXBLOOD), (3, WHITE), (1.8, YELLOW)], RIME)
    quad(m, [(-91.5, y, z) for y, z in ((34, -15), (34, 15), (49, 15), (49, -15))], "ff9c2e", (-1, 0, 0), GLOW)
    panes(m, -72, 43, 0, 38, 44, "sn", (5, 1), 1, (4.4, 3.8), 1, WARM, 1)
    helipad(m, -121, 47, 0, 29, [(-104, 34, -20), (-104, 34, 20), (-140, 34, -18), (-140, 34, 18)])
    for i in range(8):
        if i not in (0, 7):
            a, b = (Vector((-121 + math.cos(t) * 29.2, 46.6, math.sin(t) * 29.2)) for t in (math.tau * (i + .5) / 8, math.tau * (i + 1.5) / 8))
            fringe(m, a, b, 4, 5, 1.6, RIME, i)
    crane(m, -44, 33, -20, 4.4, 50, 44, 26, drop=.45)
    crane(m, -44, 33, 20, 1.2, 44, 52, 26, drop=.6)
    # The foredeck: winches, a hatch and a post for the lamps.
    m.box(88, 36, 0, 12, 7, 34, YELLOW, cap_color=RIME)
    m.box(106, 38, 0, 9, 7, 9, STEEL, cap_color=RIME)
    for s in (-1, 1):
        m.box(100, 38, s * 13, 9, 6, 7, OXBLOOD, cap_color=RIME)
    bar(m, (122, 40, 0), (122, 66, 0), 1.6, YELLOW, 4, 1.1, None, RIME)
    m.box(122, 60, 0, 2.4, 2.4, 16, YELLOW)
    for s in (-1, 1):
        flood(m, (123, 63, s * 5.6), (1, -.55, s * .3), 6, 5, COLD, YELLOW, 3)
    searchlight(m, 52, 94, 0, 0, 1.2)
    searchlight(m, -72, 54.3, 12, math.pi / 2, 1)
    searchlight(m, -72, 54.3, -12, -math.pi / 2, 1)
    up = Matrix.Translation((-16, 5, 0)) @ Matrix.Rotation(math.radians(7), 4, "Z") @ Matrix.Rotation(math.radians(3.5), 4, "X")
    moved(m, start, up)
    for name, at in (("bridge", (52, 102.4, 0)), ("stern, +z", (-72, 61.3, 12)), ("stern, -z", (-72, 61.3, -12))):
        print("LAMP icebreaker %s: %.1f %.1f %.1f" % ((name,) + tuple(up @ Vector(at))))

    # The ice it broke: the water it came through behind it, and a floe under its bow.
    def shore(k, far, y):
        return [Vector((x, y, z)) for x, z in ((-176 - far, -30 * k), (-120, -56 - far * .4), (-40, -60 - far * .5), (50, -62 - far * .5), (120, -54 - far * .4), (166 + far * .3, -26 * k), (166 + far * .3, 24 * k), (124, 52 + far * .4), (40, 60 + far * .5), (-50, 58 + far * .5), (-124, 55 + far * .4), (-176 - far, 26 * k))]
    loft(m, [shore(1.2, 18, -16), shore(1.1, 12, 1), shore(1, 0, 3)], [DEEP, ICE], DEEP, SNOW)
    lane = [(-187, -24), (-160, -33), (-120, -38), (-60, -36), (0, -37), (52, -34), (74, -20), (74, 18), (50, 36), (0, 35), (-60, 38), (-118, 35), (-158, 34), (-187, 26)]
    quad(m, [(x, 3.5, z) for x, z in lane], WATER, UP)
    # What comes out of the boat bay lies on the water.
    quad(m, [(x, 3.8, z) for x, z in ((-168, -9), (-168, 9), (-185, 15), (-185, -15))], "8a4a14", UP, SOFT)
    for outline, tip, y, top in (([(58, -8), (66, -44), (112, -54), (150, -40), (120, -4)], .05, 7, SNOW), ([(60, 6), (122, 3), (152, -32), (170, -6), (158, 36), (108, 50), (68, 40)], -.03, 8, ICE)):
        mid = (sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline))
        floe(m, place(mid[0], y, mid[1], 0, tip, .05), [(x - mid[0], z - mid[1]) for x, z in outline], 15, top, (DEEP, BLUE, ICE))
    # Slabs that it pushed up along its sides, all leaning on the hull.
    for s in (-1, 1):
        for i, (x, r, lean) in enumerate(((-138, 14, .3), (-104, 18, .62), (-66, 16, .4), (-28, 20, .7), (12, 17, .5), (46, 19, .75))):
            floe(m, place(x + s * 6, 6 + r * lean * .45, s * (47 + r * .1), (.12, -.1, .06)[i % 3], s * lean, 0), chip(m, r * 1.15, 5, r, .3 + i), 7.5, SNOW)


# --- In the middle ----------------------------------------------------------------
def slab_ridge(m):
    """Where two fields of ice press on each other: thick slabs, pushed up one behind the other."""
    m.shape([m.ring(0, 0, -16, 90, 12, rz=38, rough=.06), m.ring(0, 0, 0, 84, 12, rz=33, rough=.06), m.ring(0, 0, 4, 70, 12, rz=22, rough=.06)], [DEEP, ICE], cap_color=SNOW)
    # They all lean the same way, highest a little past the middle.
    row = [(-62, 30, 17), (-47, 38, 24), (-31, 46, 31), (-13, 54, 38), (7, 62, 44), (27, 52, 40), (44, 40, 33), (58, 30, 25)]
    for i, (x, long, tilt) in enumerate(row):
        deep, a = (30, 40, 34, 46, 42, 48, 36, 30)[i], math.radians(tilt)
        shape = [(-long / 2, -deep * .5), (long * .4, -deep * .5), (long * .5, -deep * (.2 if i % 2 else .02)), (long * .43, deep * .5), (-long / 2, deep * .5)]
        floe(m, place(x - math.cos(a) * long * .1, math.sin(a) * long * .5 - 4, (3, -4, 2, -1)[i % 4], (.06, -.09, .03)[i % 3], 0, a), shape, 8.5, SNOW, (DEEP, BLUE, ICE))
    # Broken pieces along both feet.
    for i, (x, r) in enumerate(((-44, 9), (-8, 12), (30, 10))):
        for s in (-1, 1):
            floe(m, place(x + s * 9, 4.6, s * (28 + r * .2), i * .9 + s, s * .3, .08), chip(m, r, 4), 5.5, (SNOW, ICE)[i % 2])


def cut_iceberg(m):
    """An iceberg that split: one side is a flat blue wall with its layers showing, and a cave in it."""
    front = [(66, -16), (63, 8), (57, 27), (46, 41), (31, 45), (15, 58), (-3, 90), (-19, 101), (-34, 82), (-45, 52), (-57, 26), (-66, -16)]
    slices = [(36, 1, 1), (12, 1.06, .92), (-9, 1.01, .77), (-31, .82, .52), (-50, .5, .22)]
    rows = []
    for k, (z, wide, high) in enumerate(slices):
        rows.append([Vector(((x + 3 * k) * wide * (1 + (m.rng.uniform(-.07, .07) if k else 0)), (y + 16) * high * (1 + (m.rng.uniform(-.06, .06) if 0 < i < 11 and k else 0)) - 16, z - (max(y, 0) * .16 if not k else 0) + (m.rng.uniform(-4, 4) if k else 0))) for i, (x, y) in enumerate(front)])
    # The cave: an arch in the wall that gets narrower, and light from the ice at its end.
    n, hx = len(front), 14.0
    def arch(z, wide, high, shift):
        return [Vector((hx + shift + wide * math.cos(math.pi * i / (n - 1)), -16 + high * max(math.sin(math.pi * i / (n - 1)), 0) ** .8, z - (max(-16 + high * math.sin(math.pi * i / (n - 1)), 0) * .16 if z > 30 else 0))) for i in range(n)]
    holes = [arch(36, 25, 46, 0), arch(22, 21, 40, -1), arch(6, 15, 32, -4), arch(-10, 10, 25, -8)]
    outer, inner = [[m.bm.verts.new(p) for p in row] for row in rows], [[m.bm.verts.new(p) for p in row] for row in holes]
    skin, wall, cave = [], [], []
    for a, b in zip(outer, outer[1:]):
        skin += [m.bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])) for i in range(n - 1)]
    for a, b, c in zip(inner, inner[1:], ((BLUE, SOFT), (DEEP, SOFT), (ABYSS, PLAIN))):
        cave += [(m.bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])), c) for i in range(n - 1)]
    wall = [m.bm.faces.new((outer[0][i], outer[0][i + 1], inner[0][i + 1], inner[0][i])) for i in range(n - 1)]
    back, end = m.bm.faces.new(outer[-1]), m.bm.faces.new(inner[-1])
    # Its foot closes it while it's worked out which way the faces look.
    lids = [m.bm.faces.new([row[0] for row in outer] + [row[-1] for row in reversed(outer)] + [row[-1] for row in inner] + [row[0] for row in reversed(inner)])]
    faces = skin + wall + [f for f, c in cave] + [back, end]
    bmesh.ops.recalc_face_normals(m.bm, faces=faces + lids)
    if sum(f.normal.dot(f.calc_center_median()) * f.calc_area() for f in faces + lids) < 0:
        bmesh.ops.reverse_faces(m.bm, faces=faces + lids)
    for f in lids:
        m.bm.faces.remove(f)
    paint = lambda f: SNOW if f.normal.y > .5 else ICE if f.normal.y > .12 or f.normal.x < -.3 else BLUE
    daub(m, [(f, paint(f), PLAIN) for f in skin + [back]] + [(f, c[0], c[1]) for f, c in cave] + [(end, CLEAR, GLOW)])
    # Its layers: blue ice, with dark lines of clear ice and pale ones of old snow in it.
    strata(m, wall, -14, 108, 5.6, .2, [DEEP, DEEP, BLUE, BLUE, BLUE, DEEP, BLUE, BLUE, BLUE, BLUE, PALE, BLUE, BLUE, DEEP, BLUE, PALE, PALE, PALE, ICE, SNOW])
    # The ice it stands in, and the pieces that fell from the wall.
    m.shape([m.ring(0, -2, -16, 88, 11, rz=66, rough=.05), m.ring(0, -2, 0, 82, 11, rz=60, rough=.05), m.ring(0, -2, 2.6, 78, 11, rz=56, rough=.05)], [DEEP, ICE], cap_color=SNOW)
    for x, z, r, turn, roll in ((-34, 47, 14, .3, .3), (-8, 53, 9, 1.2, -.2), (46, 48, 12, .7, .25)):
        floe(m, place(x, 5, z, turn, .3, roll), chip(m, r, 5), r * .75, SNOW)


def rimed_rig(m):
    """A small rig that nobody has cleared of ice: its legs stand in cones of it, its deck has a
    skirt of icicles, and more of them hang in its derrick."""
    for x in (-24, 24):
        for z in (-19, 19):
            leg(m, x, z, 4.4, 46, OXBLOOD, 6, 3.6, (x * .25, z * .25), YELLOW)
            # The ice round its foot, which leans with it.
            out = lambda y: 1 + .25 * (1 - (y + 20) / 66)
            loft(m, [m.ring(x * out(y), z * out(y), y, r, 6, x + z) for r, y in ((12, -16), (10.5, 1), (7.2, 9), (5.9, 21), (3.8, 25))], [DEEP, SNOW, ICE, RIME], None, None)
    for s in (-1, 1):
        bar(m, (-s * 28, 16, s * 22), (s * 25, 42, s * 19.5), 1.6, RUST, 4), bar(m, (s * 28, 16, s * 22), (s * 25, 42, -s * 19.5), 1.6, RUST, 4)
    slab(m, 0, 45, 0, 70, 8, 58, side=OXBLOOD, top=SNOW)
    under_light(m, 0, 45, 0, 40, 8)
    # The skirt, and drifts on the deck.
    edge = [Vector((x, 52, z)) for x, z in ((-35.6, 29.6), (35.6, 29.6), (35.6, -29.6), (-35.6, -29.6))]
    for i in range(4):
        fringe(m, edge[i], edge[(i + 1) % 4], 9 if i % 2 == 0 else 7, 20, 2.6, RIME if i % 2 else ICE, i * 2)
    loft(m, [rect(0, 52.6, 0, 72.5, 60.5), rect(0, 55, 0, 69, 57)], RIME, RIME, SNOW)
    house(m, 17, 54, 8, 28, 30, [(4, OXBLOOD), (17, WHITE), (2, YELLOW)], SNOW)
    panes(m, 17, 60, 8, 28, 30, "snew", 4, 2, (4.2, 3.4), 7.4, WARM, .85)
    m.box(17, 77, 8, 30, 3.4, 32, SNOW, top=.8)
    for z, s in ((24.4, 1), (-8.4, -1)):
        fringe(m, (2, 77.4, z), (32, 77.4, z), 5, 6, 1.8, RIME, s)
    # The derrick, with ice on every rung.
    levels = [(54, 11), (74, 8.8), (92, 6.9), (108, 5.2), (122, 3.8)]
    x, z = -14, -6
    lattice(m, x, z, levels, 1.4, [(54, YELLOW), (92, WHITE)], lambda y: YELLOW if y < 92 else WHITE, .8)
    m.box(x, 121, z, 10, 5, 10, YELLOW, cap_color=SNOW)
    bulb(m, x, 131, z, 2.2)
    for y, half in ((74, 8.8), (92, 6.9), (108, 5.2)):
        ring = [Vector((x + a * half, y, z + b * half)) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        for i in range(4):
            fringe(m, ring[i], ring[(i + 1) % 4], 3, half * 1.1, 2.2, SNOW if i % 2 else RIME, i)
    searchlight(m, 26, 54, 24, .9, .85)
    print("LAMP rimed_rig: 26.0 %.1f 24.0" % (54 + 7 * .85))


def frozen_breaker(m):
    """A breaker that froze as it fell: it rises out of the ice at one end, curls over with a
    row of fangs along its lip, and is cut off clean at the other end, where its shape shows."""
    # Seen along it, from the foot of its back over its crest to its lip, and down its hollow.
    curl = [(-52, -14), (-46, 3), (-28, 23), (-11, 39.5), (3, 48.5), (16, 50.5), (28, 46), (35, 38), (26, 41), (15, 40.5), (5, 34), (-1, 22), (3, 8), (20, -.5), (25, -14)]
    swell = [(-46, -14), (-43, 1), (-28, 9), (-13, 16), (-3, 20), (2, 20.5), (6, 19.5), (9, 17), (8.4, 15.6), (8, 14), (8.4, 12), (10, 9.5), (14, 6), (25, -.8), (29, -14)]
    many, rings = 17, []
    for i in range(many):
        t = i / (many - 1)
        x, k = -72 + 138 * t, min(1, t * 2) ** .8
        # Highest just past its middle.
        size = .3 + .73 * math.sin(math.pi / 2 * min(1, t / .55)) ** 1.1 - .17 * max(0, (t - .55) / .45)
        ring = []
        for j, ((cz, cy), (sz, sy)) in enumerate(zip(curl, swell)):
            z, y = sz + (cz - sz) * k, sy + (cy - sy) * k
            if j == 7:
                # Its lip: every other point hangs down as a fang, all in one plane with the crest.
                long = (17, 11)[i // 2 % 2] * k * k
                z, y = (z + long * .25, y - long) if i % 2 else (z - 4.5 * k, y + 3 * k)
            ring.append(Vector((x + z * .16 * k, y * size if y > 0 else y, z * (.55 + .45 * size))))
        rings.append(ring)
    back, hollow = (DEEP, BLUE, ICE, SNOW, SNOW, SNOW, RIME), ((PALE, BLUE), (PALE, BLUE), (PALE, BLUE), (BLUE, DEEP), (BLUE, DEEP))
    # Snow on its crest, and streaks that run up its hollow face.
    loft(m, rings, lambda i, j: back[j] if j < 7 else (hollow[j - 7][i % 2], SOFT) if j < 12 else (DEEP, DEEP, DEEP)[j - 12], ICE, (PALE, SOFT))
    m.shape([m.ring(2, -4, -16, 88, 10, rz=60, rough=.05), m.ring(2, -4, 0, 84, 10, rz=56, rough=.05), m.ring(2, -4, 2.2, 80, 10, rz=52, rough=.05)], [DEEP, ICE], cap_color=SNOW)
    for x, z, r in ((74, 22, 9), (60, 42, 6.5)):
        floe(m, place(x, 4, z, r, .3, .2), chip(m, r, 4), r * .9, SNOW)


# --- Small ------------------------------------------------------------------------
def standing_floes(m):
    """Slabs of ice that stand on edge, side by side, where the field broke and closed again."""
    m.shape([m.ring(0, 0, -12, 27, 9, rz=17, rough=.08), m.ring(0, 0, 0, 24, 9, rz=14, rough=.08), m.ring(0, 0, 2.6, 18, 9, rz=9, rough=.08)], [DEEP, ICE], cap_color=SNOW)
    for i, (x, high, wide) in enumerate(((-18, 14, 10), (-9.5, 26, 13), (.5, 34, 14), (10, 21, 12), (18.5, 12, 9))):
        # Its outline as seen from the front, with a broken top.
        shape = [(-wide / 2, -4), (wide / 2, -4), (wide * .46, high * (.72 if i % 2 else .9)), (wide * .1, high), (-wide * .46, high * (.84 if i % 2 else .66))]
        at = place(x, 0, (1.5, -2, 1, -1.5, 2)[i], 1.15 + (i - 2) * .1, -.16, 0)
        loft(m, [[at @ Vector((a * k, b, z)) for a, b in shape] for z, k in ((-2.6, .9), (-1.4, 1), (1.6, 1), (2.6, .92))], lambda k, j: SNOW if j in (2, 3) else (DEEP, BLUE, ICE)[k], (BLUE, SOFT), ICE)


def sled_camp(m):
    """Three warm huts on skids round a yard, a mast, and a tractor with its fuel sledge."""
    m.shape([m.ring(0, 0, -12, 53, 10, rz=45, rough=.04), m.ring(0, 0, 0, 50, 10, rz=42, rough=.04), m.ring(0, 0, 1.8, 46, 10, rz=38, rough=.04)], [DEEP, ICE], cap_color=SNOW)

    def hut(x, z, turn, long, wide, high, color, door=1):
        start = len(m.bm.verts)
        for s in (-1, 1):
            pipe(m, [(-long * .56, 2.6, s * wide * .36), (-long * .46, .5, s * wide * .36), (long * .46, .5, s * wide * .36), (long * .56, 2.6, s * wide * .36)], .75, STEEL, 3, STEEL)
        shape = [(-.5, 0), (.5, 0), (.5, .68), (.3, 1), (-.3, 1), (-.5, .68)]
        loft(m, [[Vector((a, 1.6 + y * high, b * wide)) for b, y in shape] for a in (-long / 2, -long * .3, long * .3, long / 2)], lambda i, j: DARK if j == 0 else RIME if j == 3 else ((RIME if j in (2, 4) else color) if i != 1 else (SNOW if j in (2, 4) else color)), color, color)
        for s in (-1, 1):
            for a in (-.3, 0, .3):
                quad(m, [(a * long + b, y, s * (wide / 2 + .25)) for b, y in ((-1.9, 3.9), (1.9, 3.9), (1.9, 6.6), (-1.9, 6.6))], WARM, (0, 0, s), GLOW)
        quad(m, [(door * (long / 2 + .25), y, b) for b, y in ((-1.7, 1.9), (1.7, 1.9), (1.7, 7), (-1.7, 7))], SODIUM, (door, 0, 0), GLOW)
        # What falls out of the door lies on the snow.
        quad(m, [(door * (long / 2 + a), .35, b) for a, b in ((.6, -1.8), (.6, 1.8), (7.6, 4), (7.6, -4))], "e8a25c", UP, SOFT)
        m.lathe([(1, high), (1, high + 5), (1.5, high + 5.2), (1.5, high + 6.4)], 5, [STEEL, BLACK, BLACK], -door * long * .28, 0, cap_color=RIME)
        moved(m, start, place(x, 1.7, z, turn))
    hut(-23, 2, 1.35, 23, 10, 8.4, BOAT, -1)
    hut(3, -20, 0, 26, 11, 9, YELLOW, 1)
    hut(26, 0, 1.75, 21, 10, 8.4, OXBLOOD, -1)
    # The mast, held by three lines, with lamps that light the yard.
    lattice(m, -15, -19, [(1, 2.3), (9, 1.9), (17, 1.4), (24.5, .9)], .55, [(1, YELLOW), (17, WHITE)], WHITE, .34, 3, chord=3, rungs=False)
    bulb(m, -15, 27, -19, 1.5)
    for aim in ((.5, -.6, 1), (1, -.6, .1)):
        flood(m, Vector((-15, 20, -19)) + Vector(aim) * 1.2, aim, 4.4, 3.4, COLD, YELLOW, 2)
    # The tractor and the drums it pulls.
    start = len(m.bm.verts)
    for s in (-1, 1):
        loft(m, [[Vector((x, y, s * 2.9 + b)) for x, y in ((-5, 1.2), (-4, 0), (4, 0), (5.4, 1.6), (4.4, 3), (-4.4, 3))] for b in (-1, 1)], BLACK, BLACK, BLACK)
    m.box(0, 2.2, 0, 9, 2.6, 5, YELLOW, cap_color=RIME), m.box(-1.2, 4.8, 0, 5, 3.4, 4.8, YELLOW, cap_color=SNOW)
    for s in (-1, 1):
        quad(m, [(-1.2 + a, y, s * 2.6) for a, y in ((-1.7, 5.4), (1.7, 5.4), (1.7, 7.4), (-1.7, 7.4))], WARM, (0, 0, s), GLOW)
        flood(m, (4.2, 4.2, s * 1.5), (1, -.1, 0), 1.6, 1.4, COLD, STEEL, .8)
    bar(m, (-5, 2, 0), (-9, 1.6, 0), .4, STEEL)
    for s in (-1, 1):
        bar(m, (-26, .7, s * 2.6), (-8.6, .7, s * 2.6), .7, STEEL, 3, None, STEEL, STEEL)
    m.box(-17, 1.2, 0, 17, 1.2, 7, RUST, cap_color=RIME)
    for i, x in enumerate((-22.5, -17, -11.5)):
        m.lathe([(2.5, 2.2), (2.5, 4.4), (2.5, 5), (2.5, 7.4)], 7, [OXBLOOD, WHITE, OXBLOOD] if i != 1 else [YELLOW, WHITE, YELLOW], x, 0, cap_color=SNOW)
    moved(m, start, place(14, 1.8, 20, .12))


def flag_route(m):
    """Poles that mark the way over the ice: flags and lamps in turn, on a rope full of rime.
    Tall enough for the lamps to come up to the road, 30 m above the ice."""
    many, step, tops = 6, 21.0, []
    for i in range(many):
        x, z, high = (i - (many - 1) / 2) * step, math.sin(i * 1.1) * 2.5, 28 if i % 2 else 25
        m.lathe([(6.4, -9), (1.9, 4.4)], 5, SNOW, x, z, turn=i)
        loft(m, [round_at(Vector((x, y, z)), UP, 1.15, 4) for y in (1, 13, high)], [OXBLOOD, YELLOW], None, RIME)
        if i % 2:
            loft(m, [round_at(Vector((x, y, z)), UP, r, 4) for y, r in ((high - .2, 1.7), (high + 4.4, 2.6))], (SODIUM, GLOW), (SODIUM, GLOW), None)
            m.lathe([(3.7, high + 4.2), (.7, high + 6.8)], 4, RIME, x, z, turn=.785)
        else:
            # Frozen stiff in the wind that blew that day.
            at = [Vector((x + a, high - .4 - b, z + c)) for a, b, c in ((.7, 0, 0), (12.5, 2, 1.2), (12.5, 7, 1.2), (.7, 7.8, 0))]
            loft(m, [[p + Vector((0, 0, s * .35)) for p in at] for s in (-1, 1)], BOAT, BOAT, BOAT)
            bulb(m, x, high + 1.2, z, 1.3, RED)
        tops.append(Vector((x, 15, z)))
    for a, b in zip(tops, tops[1:]):
        mid = (a + b) / 2 - UP * 2.4
        bar(m, a, mid, .5, RIME), bar(m, mid, b, .5, RIME)


# --- Over the road, at true size ------------------------------------------------
# x = 0 is the middle of the road, y = 0 its surface. Clear from x = -38 to 38 and from
# y = -3 to 30, the legs go down to y = -70.
def rime_gantry(m):
    """A covered bridge between two rigs, thick with ice, with long icicles down both its sides."""
    for s in (-1, 1):
        at = lambda y, k: (s * (53 + 6 * (1 - (y + 70) / 108)), y, k * (8 + 3.2 * (1 - (y + 70) / 108)))
        for z in (-1, 1):
            # Ice that has run down it from above, in tongues.
            drip = (0, 9, 2, 12, 5)
            rows = [round_at(Vector(at(y, z)), UP, r, 5) for y, r in ((ROAD_FOOT, 3.8), (15, 3.5), (21, 4.5), (37, 5.4))]
            loft(m, [rows[0]] + [[p - UP * d for p, d in zip(row, drip)] for row in rows[1:3]] + [rows[3]], [OXBLOOD, SNOW, ICE], None, None)
        # The ice it stands in, grown up its feet, and its braces.
        m.shape([m.ring(s * 59, 0, y, r, 7, rz=rz) for y, r, rz in ((ROAD_FOOT, 12, 19), (ROAD_ICE, 10.5, 17.5), (-29, 6, 13.5))], [DEEP, ICE], cap_color=SNOW)
        bar(m, at(-28, -1), at(4, 1), 1.3, RUST, 3), bar(m, at(4, -1), at(34, 1), 1.3, RUST, 3)
        bar(m, at(4, -1), at(4, 1), 1.3, RUST, 3)
    # Its beams, and the way across with light in its windows.
    for z in (-7.4, 7.4):
        loft(m, [rect(0, 36, z, 146, 3), rect(0, 40, z, 146, 3)], OXBLOOD, OXBLOOD_DARK, YELLOW)
    m.box(0, 38, 0, 138, 14, 11, WHITE, cap_color=RIME)
    for s in (-1, 1):
        for i in range(9):
            x = (i - 4) * 14.4
            quad(m, [(x + a, y, s * 5.8) for a, y in ((-5.2, 42), (5.2, 42), (5.2, 47.6), (-5.2, 47.6))], SODIUM if i % 4 else WARM, (0, 0, s), GLOW)
            if i < 8:
                bar(m, (x + 7.2, 39, s * 7.4), (x + 7.2, 53, s * 7.4), .9, YELLOW, 3)
    # Snow on its roof, down over its edges, and the ice below.
    rings = []
    for i in range(8):
        x, h = -73 + 146 * i / 7, (4, 7, 5, 8, 6, 8, 5.5, 4)[i]
        rings.append([Vector((x, y, z)) for z, y in ((-9.6, 50.6), (-9, 53.5), (-3, 52.4 + h), (4, 52 + h * .8), (9, 53.5), (9.6, 50.6))])
    loft(m, rings, lambda i, j: ICE if j in (0, 4) else SNOW, SNOW, SNOW)
    for z in (-9, 9):
        fringe(m, (-72, 51, z), (72, 51, z), 16, 6.5, 1.8, RIME, 0 if z < 0 else 2)
        fringe(m, (-45, 36.4, z * .82), (45, 36.4, z * .82), 12, 5.6, 2.4, ICE, 1 if z < 0 else 3)
    for s in (-1, 1):
        for x, z, long, r in ((42, 7.4, 40, 2.4), (42.5, -7.4, 27, 2.2), (47, 7.4, 20, 2), (64, -7.4, 34, 2.4), (66, 7.4, 25, 2.2), (71, 7.4, 44, 2.6), (71, -7.4, 18, 1.8)):
            spike(m, (s * x, 38, z * s), (s * x, 37 - long, z * s), r, RIME, 3, PLAIN, BLUE)
        bulb(m, s * 71, 61, 0, 2)
    for x in (-22, 0, 22):
        flood(m, (x, 38, 0), (0, -1, 0), 7, 7, COLD, YELLOW, 4.2)


# --- Right behind the wall, at true size: x = 0 is the side to the road ---------
def rime_rail(m):
    """A lamp post of the railing in a coat of ice, with a skirt of icicles under its lantern."""
    # Ice that has run down it, thicker towards the bottom.
    m.lathe([(4.2, ROAD_FOOT), (3.6, -22), (4.9, -10), (4.5, 3), (2.7, 12), (1.8, 18)], 5, [OXBLOOD, BLUE, RIME, ICE, RIME], 5, 0, cap_color=SNOW)
    loft(m, [round_at(Vector((5, y, 0)), UP, 1.5, 4) for y in (17, 24)], YELLOW, None, None)
    m.box(5, 23, 0, 9, 1.8, 9, OXBLOOD, cap_color=RIME)
    ring = [Vector((5 + a * 4.2, 23.4, b * 4.2)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        fringe(m, ring[i], ring[(i + 1) % 4], 2, 8.5, 1, ICE if i % 2 else RIME, i % 2)
    loft(m, [round_at(Vector((5, y, 0)), UP, r, 4) for y, r in ((24.6, 2.3), (27.5, 3.5), (33.5, 3.5))], (SODIUM, GLOW), None, None)
    m.lathe([(4.7, 33.3), (.7, 38.5)], 4, SNOW, 5, 0)


def glaze_blade(m):
    """A blade of ice that leans away from the road, with a bright edge towards it."""
    marks = [(-70, 1.6, 13.6, 4.6), (ROAD_ICE, 1.4, 13, 4.4), (-8, .9, 11, 3.8), (18, .8, 9.6, 3.1), (42, 2.3, 9.4, 2.2), (60, 5, 10.2, 1.3), (72, 8.6, 11, .3)]
    rings = [[Vector((a, y, 0)), Vector((a + 1.3, y, w * .34)), Vector((a + (b - a) * .55, y, w)), Vector((b, y, w * .2)), Vector((b, y, -w * .2)), Vector((a + (b - a) * .55, y, -w)), Vector((a + 1.3, y, -w * .34))] for y, a, b, w in marks]
    side = (ABYSS, DEEP, DEEP, BLUE, ICE, SNOW)
    loft(m, rings, lambda i, j: ((CLEAR, SOFT) if i < 2 else (CLEAR, GLOW)) if j in (0, 6) else side[i] if j in (1, 5) else side[max(i - 1, 0)], ABYSS, SNOW)
    # A shorter one behind it.
    small = [(-70, 7, 14, 6.5), (ROAD_ICE, 7, 13.8, 6), (0, 7.4, 13.4, 4.6), (26, 9.4, 13.4, 2.4), (38, 11.6, 13.2, .3)]
    loft(m, [[Vector((a, y, 5)), Vector(((a + b) / 2, y, 5 + w)), Vector((b, y, 5)), Vector(((a + b) / 2, y, 5 - w * .4))] for y, a, b, w in small], [ABYSS, DEEP, BLUE, SNOW], ABYSS, SNOW)


make_kit("rigs_ice", [icebreaker, rimed_rig, slab_ridge, cut_iceberg, frozen_breaker, standing_floes, sled_camp, flag_route, rime_gantry, rime_rail, glaze_blade])
