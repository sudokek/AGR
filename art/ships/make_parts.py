"""Builds the garage's swappable parts into assets/parts. No window:
  blender -b --factory-startup -P make_parts.py -- <folder for the .glb files>
Where each part goes on the ship is in scripts/ship_build.gd.
Engines are made 6 m long (z -3 to 3) with a radius of 1.6, and the game scales them to the mount.
"""
import bpy, itertools, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from mathutils.geometry import intersect_point_tri_2d
from make_ships import Ship, palette, BODY, SHADE, DARK, ACCENT, GLASS, METAL, LIGHT

UP = (1, 0)
# How long one unit of the models is in the game, in meters.
M = .6
# Where a body has its full width again behind the joint with the nose, and how far apart surfaces
# have to be not to flicker.
FLARE_END = -2.25
# How far back the end of a cockpit goes for each unit that it goes down.
RUN_OUT = 1.9
# Flat walls that would stand in the wind, and get a point in front: how far back they are, how far
# the point goes ahead, and what is left of the wall's width and height there.
POINTS = {
    "body_side_pods": [(-1.9, .6, .4, .25)],
    "nose_fork": [(-4.3, .9, .35, .2)],
    "nose_ares_01": [(-7.1, .45, .8, .2)],
    "nose_artemis_01": [(-4.7, .6, .35, .25)],
    "nose_ascelpius": [(-4.3, .5, .5, .3)],
    "nose_asterion_01": [(-6.3, .35, .7, .3)],
    "nose_atlas_01": [(-5.28, .5, .7, .3)],
    "nose_bayard_01": [(-7.6, .3, .4, .35)],
    "nose_boreas_01": [(-5.5, .4, .5, .2)],
    "nose_hephaestus": [(-5.45, .3, .8, .5), (-5.6, .35, .8, .4)],
    "nose_hermes_01": [(-4.5, .5, .5, .2)],
    "nose_pegasus_01": [(-7.7, .3, .4, .35)],
    "nose_yaksha_01": [(-4.9, 1.1, .3, .2)],
    "nose_zeus_02": [(-4.5, .6, .35, .25)],
}
SAFE = .013
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)


def new(name):
    return Ship(name, palette("9aa3b5", "6d7588", "ff8a1f", glass="35d0f0", glow="ffd27a"))


def skin(bands=(), strip=DARK):
    return lambda i, j: strip if j == 2 else SHADE if j > 2 else ACCENT if i in bands else BODY


# Every nose ends in this ring and every body starts with it, so that any two fit.
SEAM = (-3.0, .553, .883, .613, .107, -.367, -.827, .083)


def dart(s):
    s.hull([(-5.6, .2, .4, .26, -.3, -.42, -.56, .03), (-4.0, .5, .8, .56, .0, -.38, -.78, .07), SEAM], skin())


def needle(s):
    s.hull([(-7.6, .05, .09, .06, -.42, -.48, -.54, .02), (-6.5, .18, .3, .2, -.28, -.45, -.62, .04), (-6.1, .22, .37, .25, -.24, -.44, -.65, .05), (-4.5, .4, .64, .44, -.05, -.4, -.75, .07), SEAM], skin((0,)))
    s.plate([(.3, -.44, -5.3, -4.3, .05), (1.1, -.5, -4.5, -4.0, .03)], ACCENT, SHADE)


def hammerhead(s):
    s.hull([(-5.3, .3, .46, .34, -.2, -.42, -.64, .06), (-4.2, .42, .68, .46, -.04, -.4, -.75, .07), SEAM], skin())
    h = s.hull([(-6.2, .84, 1.02, .86, -.3, -.42, -.56, .03), (-5.8, 1.0, 1.18, 1.02, -.16, -.42, -.68, .06), (-5.3, 1.0, 1.18, 1.02, -.16, -.42, -.68, .06), (-4.9, .8, 1.0, .84, -.26, -.42, -.6, .04)], skin((0,)))
    s.panel(h(1, 0), DARK, .1)
    s.box(.86, -.42, -6.2, .24, .1, .1, LIGHT)


def shovel(s):
    h = s.hull([(-5.4, 1.0, 1.18, 1.1, -.56, -.64, -.78, .03), (-4.9, 1.0, 1.2, 1.06, -.2, -.54, -.88, .07), (-3.9, .8, 1.08, .86, .02, -.42, -.86, .08), SEAM], skin((0,)))
    s.panel(h(1, 0), DARK, .14)
    for x in (.3, .85):
        s.plate([(x - .2, -.7, -5.5, -5.0, .05), (x, -.72, -6.0, -5.0, .06), (x + .2, -.7, -5.5, -5.0, .05)], METAL)


def fork(s):
    s.hull([(-4.3, .86, 1.12, .92, -.06, -.4, -.78, .07), SEAM], skin())
    for m in (1, -1):
        s.hull([(-6.7, .05, .09, .06, -.44, -.5, -.56, .02), (-5.9, .17, .28, .2, -.24, -.46, -.68, .05), (-5.6, .19, .31, .22, -.2, -.45, -.7, .05), (-4.2, .27, .38, .3, -.07, -.42, -.77, .07)], skin((0,)), .74 * m)
    s.box(0, -.42, -4.32, .5, .3, .12, METAL, mirror=False)


def open_intake(s):
    s.hull([(-5.1, .6, .84, .64, .1, -.36, -.84, .1), (-4.8, .66, .92, .7, .16, -.36, -.92, .11), (-4.5, .66, .92, .7, .16, -.36, -.92, .11), SEAM], skin((1,)))
    front = min((f for f in s.bm.faces if len(f.verts) > 4), key=lambda f: -f.calc_center_median().y)
    s.panel([front], DARK, .1, -.7)
    s.lathe(0, -.36, -5.1, [(-.42, .03), (.1, .2), (.62, .34)], [ACCENT, METAL], sides=8, mirror=False)


def beak(s):
    s.hull([(-6.4, .05, .09, .06, -1.0, -1.06, -1.12, .02), (-5.8, .2, .32, .24, -.68, -.84, -1.02, .04), (-5.4, .28, .46, .33, -.46, -.7, -.96, .05), (-4.2, .48, .76, .53, -.02, -.42, -.82, .07), SEAM], skin((0, 1)))
    s.plate([(0, -.3, -5.2, -3.3, .06, UP), (0, .34, -4.1, -3.3, .03, UP)], ACCENT, SHADE, mirror=False)


def bullet(s):
    s.hull([(-5.1, .1, .16, .12, -.24, -.36, -.48, .04), (-4.95, .3, .46, .34, -.08, -.36, -.62, .07), (-4.5, .46, .72, .5, .05, -.36, -.76, .08), (-3.9, .53, .84, .58, .1, -.36, -.82, .09), (-3.7, .54, .86, .6, .11, -.365, -.825, .09), SEAM], skin((3,)))


def intakes(s, h):
    """Where a body widens right behind the joint, the slope is an air intake."""
    s.panel(h(0, 1), DARK, .08, -.1)


def slim(s):
    s.hull([SEAM, (-1.0, .66, 1.05, .72, .32, -.34, -.92, .11), (1.8, .62, 1.0, .68, .36, -.32, -.92, .12), (3.2, .44, .72, .48, .16, -.32, -.76, .1)], skin())
    s.tail()
    s.vents(0, .31, .7, .6, .9, 5)


def barrel(s):
    h = s.hull([SEAM, (-2.0, .78, 1.24, .84, .3, -.32, -1.06, .15), (-.6, .86, 1.4, .92, .36, -.3, -1.16, .18), (-.3, .86, 1.4, .92, .36, -.3, -1.16, .18), (1.2, .84, 1.36, .9, .36, -.3, -1.14, .18), (1.45, .82, 1.32, .88, .35, -.3, -1.12, .18), (3.2, .5, .82, .55, .16, -.32, -.82, .12)], skin((2, 4)))
    intakes(s, h)
    s.tail()
    s.vents(0, .32, .2, .7, .8, 4)


def wide_deck(s):
    h = s.hull([SEAM, (-2.1, .96, 1.36, 1.0, .18, -.4, -.86, .08), (.6, 1.16, 1.65, 1.2, .26, -.38, -.9, .1), (2.3, 1.08, 1.5, 1.12, .24, -.38, -.86, .1), (3.2, .9, 1.24, .94, .12, -.38, -.72, .08)], skin())
    s.panel(h(1, 1), ACCENT, .2)
    intakes(s, h)
    s.tail()
    s.vents(.72, .21, 1.0, .5, 1.1, 5)


def wasp_waist(s):
    h = s.hull([SEAM, (-2.0, .82, 1.3, .88, .24, -.36, -.98, .12), (-1.2, .8, 1.26, .86, .3, -.36, -.98, .13), (.3, .5, .84, .56, .3, -.34, -.82, .1), (1.8, .8, 1.24, .86, .34, -.34, -.96, .13), (3.2, .52, .84, .56, .16, -.34, -.78, .1)], skin())
    s.panel(h(2, 1), DARK, .12)
    s.panel(h(1, 1), ACCENT, .12)
    intakes(s, h)
    s.tail()
    s.vents(0, .28, 1.4, .8, .8, 4)


def hunchback(s):
    h = s.hull([SEAM, (-1.2, .6, 1.02, .72, .26, -.34, -.92, .11), (-.1, .46, 1.06, .74, .5, -.32, -.94, .12), (.7, .44, 1.06, .74, .92, -.32, -.94, .12), (1.6, .4, 1.0, .7, .92, -.32, -.92, .12), (3.3, .26, .7, .48, .4, -.34, -.76, .1)], skin())
    s.panel(h(2, 0), DARK, .1, -.12)
    s.panel(h(3, 1), ACCENT, .18)
    s.tail()


def side_pods(s):
    slim(s)
    for m in (1, -1):
        s.hull([(-1.9, .28, .44, .32, -.04, -.4, -.8, .1), (-.2, .36, .54, .4, .1, -.38, -.9, .13), (.1, .36, .54, .4, .1, -.38, -.9, .13), (2.7, .24, .38, .28, -.1, -.4, -.76, .09)], skin((1,)), 1.32 * m)
        s.box(1.32 * m, -.42, -1.92, .5, .5, .1, METAL, mirror=False)


def twin_hull(s):
    s.hull([SEAM, (-2.0, .5, .8, .55, .12, -.4, -.82, .08), (.9, .4, .6, .45, .02, -.42, -.72, .07)], skin())
    for m in (1, -1):
        s.hull([(-2.9, .1, .16, .12, -.16, -.36, -.6, .05), (-1.7, .3, .46, .34, .22, -.34, -.88, .1), (-1.4, .32, .5, .36, .26, -.34, -.9, .1), (1.6, .34, .52, .38, .34, -.32, -.92, .12), (3.3, .22, .36, .26, .14, -.32, -.74, .09)], skin((1,)), .78 * m)
        s.tail(METAL, .07)
    s.plate([(0, .24, 1.7, 3.0, .1), (.8, .2, 1.7, 3.0, .1)], SHADE)
    s.box(0, -.4, 1.1, .8, .24, .5, METAL, mirror=False)


def stripped_frame(s):
    s.hull([SEAM, (-2.4, .5, .8, .55, .12, -.38, -.8, .08), (-2.0, .36, .56, .42, .06, -.38, -.72, .08), (1.3, .34, .52, .4, .06, -.38, -.72, .08), (1.6, .44, .7, .5, .32, -.36, -.78, .1), (3.1, .4, .62, .44, .28, -.36, -.74, .1)], skin())
    s.tail()
    for y in (.02, -.66):
        s.box(.9, y, .2, .14, .14, 5.0, ACCENT)
    for z in (-1.9, -.5, .9, 2.4):
        s.box(.92, -.32, z, .12, .6, .14, DARK)
        s.box(.66, -.32, z, .5, .12, .12, DARK)
    s.lathe(.72, -.32, -1.5, [(0, .06), (.12, .22), (1.0, .22), (1.12, .06)], [METAL, METAL, METAL], sides=8)
    s.lathe(.72, -.32, .1, [(0, .06), (.12, .22), (.7, .22), (.82, .06)], [METAL, BODY, METAL], sides=8)


# Cockpits stand on the body's seat, their own middle.
def bubble(s):
    s.canopy(-1.8, 1.8, .54, 0, .66, .64, BODY)


def visor(s):
    s.cab([(-1.5, .44, .7, .0, -.1), (-1.0, .56, .84, .36, .06), (.1, .6, .82, .46, .06), (1.7, .28, .5, .14, .02)], [GLASS, SHADE, BODY], -.3)
    s.box(0, .5, -.4, .3, .08, .9, ACCENT, .8, mirror=False)


def greenhouse(s):
    s.cab([(-1.7, .3, .58, .04, -.08), (-1.1, .46, .72, .48, .0), (-.4, .5, .74, .64, .02), (.3, .48, .72, .62, .04), (1.0, .38, .62, .46, .04), (1.7, .22, .4, .16, .02)], [GLASS, GLASS, GLASS, GLASS, SHADE], -.3)


def dome(s):
    s.lathe(0, -.3, -.4, [(0, .76), (.34, .8), (.4, .72), (.62, .68), (.86, .5), (1.0, .16)], [DARK, ACCENT, GLASS, GLASS, GLASS], axis="y", sides=10, mirror=False)
    s.cab([(.1, .34, .6, .42, .0), (1.0, .28, .5, .3, .0), (1.7, .16, .34, .1, .0)], [BODY, SHADE], -.3)


def tandem(s):
    # one bubble for one pilot, and a closed fairing behind it
    s.canopy(-1.9, .35, .48, 0, .58, .7, SHADE)
    s.canopy(-.5, 1.7, .44, 0, .46, 0, BODY)


def twin_bubbles(s):
    # one cabin for one pilot, with a groove down the middle of its roof
    rings, n = [], 9
    for i in range(n):
        t = i / (n - 1)
        a = .62 * max(math.sin(math.pi * min(t * .85 + .06, 1.0)) ** .7, .12)
        b = .62 * max(math.sin(math.pi * (t * .8 + .05)) ** .8, .1)
        groove = 1 - .34 * math.sin(math.pi * t) ** .7
        half = [(.07 * a, b * groove), (.3 * a, b), (.62 * a, .95 * b), (.9 * a, .56 * b), (a, 0), (.7 * a, -.25)]
        ring = [(0, b * groove)] + half + [(0, -.25)] + [(-p, q) for p, q in reversed(half)]
        if i == 0:
            ring = [(p * .4, -.25 + (q + .25) * .25) for p, q in ring]
        rings.append([(p, q, -1.7 + 3.2 * t) for p, q in ring])
    s.loft(rings, lambda i, j: GLASS if i == 0 else DARK if min(j, 13 - j) >= 5 or min(j, 13 - j) == 0 or i == 5 else GLASS if i < 5 else SHADE, (GLASS, DARK))


def armoured(s):
    s.cab([(-1.6, .42, .74, .04, -.08), (-1.0, .54, .8, .46, .02), (.7, .54, .78, .5, .04), (1.6, .34, .54, .18, .02)], [BODY, SHADE, BODY], -.3)
    s.box(0, .3, -1.26, .84, .1, .24, GLASS, mirror=False)
    s.box(.6, .3, -.5, .14, .1, .5, GLASS)
    s.box(.6, .3, .08, .14, .1, .4, GLASS)
    s.lathe(0, .44, .1, [(0, .2), (.12, .2), (.16, .12)], [ACCENT, METAL], axis="y", sides=8, mirror=False)


def wedge(s):
    s.cab([(-1.9, .05, .3, -.04, -.1), (-.3, .4, .7, .6, .02), (.3, .44, .72, .6, .04), (1.7, .16, .36, .12, .02)], [GLASS, ACCENT, BODY], -.3)


def snug(s):
    """Brings a cockpit to the size one pilot needs, about 1.40 to 1.80 m long, 0.60 to 0.80 m
    wide and 0.38 to 0.50 m above its rim. It shrinks toward its seat."""
    glass = [abs(v.co.x) for f in s.bm.faces if f[s.tone] == GLASS for v in f.verts]
    wide, clear = (2 * M * max(xs) for xs in ([abs(v.co.x) for v in s.bm.verts], glass))
    high = M * max(v.co.z for v in s.bm.verts)
    # Fins and frames are part of the width, and the glass between them has to leave room for a head.
    x = max((.6 + .4 * (wide - .58)) / wide, min(.44 / clear, 1.0))
    z = (.38 + .35 * (high - .32)) / high
    for v in s.bm.verts:
        v.co.x *= min(x, 1.0)
        v.co.y *= .81
        if v.co.z > 0:
            v.co.z *= z


def run_out(s):
    """Lets a cockpit run down into the hull behind it. Its last ring would stand there as a flat
    wall: the lower a corner of that is, the further back it goes, and the slope has the color of
    what it belongs to."""
    s.bm.normal_update()
    for f in list(s.bm.faces):
        high = [v.co.z for v in f.verts]
        if len(high) < 5 or f.normal.y > -.9 or min(high) > 0 or max(high) < .04:
            continue
        top = max(high)
        beside = [g for e in f.edges for g in e.link_faces if g is not f and max(v.co.z for v in g.verts) > top + 1e-4]
        if beside:
            f[s.tone] = max(beside, key=lambda g: g.calc_center_median().z)[s.tone]
        for v in f.verts:
            v.co.y -= (top - v.co.z) * RUN_OUT


def pointed(s):
    """Closes the walls named above with a point, each side of it in the color of the side behind it."""
    s.bm.normal_update()
    for z, reach, wide, high in POINTS.get(s.name, []):
        walls = [f for f in s.bm.faces if f.normal.y > .9 and abs(f.calc_center_median().y + z) < .012 and f.calc_area() > .1]
        if not walls:
            print(f"NO WALL {s.name} {z}")
        for f in walls:
            mid = f.calc_center_bounds()
            row = list(f.verts)
            tones = [next((g[s.tone] for g in e.link_faces if g is not f), DARK) for e in (l.edge for l in f.loops)]
            tip = [s.vert((mid.x + (v.co.x - mid.x) * wide, mid.z + (v.co.z - mid.z) * high, z - reach)) for v in row]
            s.bm.faces.remove(f)
            for i, tone in enumerate(tones):
                k = (i + 1) % len(row)
                s.face([row[i], row[k], tip[k], tip[i]], tone)
            s.face(tip, DARK)


def flared(s):
    """Lets a body widen from the joint with the nose. Side pieces that begin right behind it, further
    out than any nose reaches, would show a flat front there."""
    a, b, c, top, middle, low, strip = SEAM[1:]
    ring = [(a, top), (b, middle + strip), (b, middle - strip), (c, low)]
    y0 = -.36

    def reach(x, y):
        """how far the joint reaches in this direction from its middle"""
        for (x0, h0), (x1, h1) in zip(ring, ring[1:]):
            h0, h1 = h0 - y0, h1 - y0
            det = x * (h1 - h0) - y * (x1 - x0)
            if abs(det) < 1e-9:
                continue
            t = (x0 * (h1 - h0) - h0 * (x1 - x0)) / det
            u = (x0 * y - h0 * x) / det
            if t > 0 and -1e-6 <= u <= 1 + 1e-6:
                return t * math.hypot(x, y)
        return None
    for v in s.bm.verts:
        x, y, z = abs(v.co.x), v.co.z - y0, -v.co.y
        far = math.hypot(x, y)
        most = reach(x, y) if far > 1e-6 and z < FLARE_END else None
        if most is None or far <= most:
            continue
        t = max(0.0, min((z - SEAM[0]) / (FLARE_END - SEAM[0]), 1.0))
        k = (most + (far - most) * t * t * (3 - 2 * t)) / far
        v.co.x *= k
        v.co.z = y0 + y * k


def apart(s):
    """Moves surfaces that lie on top of each other so far apart that they never flicker."""
    s.bm.normal_update()
    s.bm.faces.ensure_lookup_table()
    groups = {}
    for f in s.bm.faces:
        if f.calc_area() > .0004:
            groups.setdefault(tuple(round(q * 3) for q in f.normal), []).append(f)
    moves = {}
    for key, faces in groups.items():
        near = [f for q in itertools.product((-1, 0, 1), repeat=3) for f in groups.get(tuple(a + b for a, b in zip(key, q)), ())]
        for f in faces:
            n = f.normal
            side = n.orthogonal().normalized()
            up = n.cross(side)
            flat = lambda p: (p.dot(side), p.dot(up))
            middle = f.calc_center_median()
            spots = [middle] + [middle.lerp(v.co, k) for v in f.verts for k in (.5, .93)]
            for g in near:
                if g is f or g[s.tone] == f[s.tone] or g.normal.dot(n) < .9985:
                    continue
                gap = [(p - g.verts[0].co).dot(n) for p in spots]
                if min(map(abs, gap)) >= SAFE:
                    continue
                corners = [flat(v.co) for v in g.verts]
                over = [d for p, d in zip(spots, gap) if abs(d) < SAFE and any(intersect_point_tri_2d(flat(p), corners[0], corners[i], corners[i + 1]) for i in range(1, len(corners) - 1))]
                if not over:
                    continue
                d = min(over, key=abs)
                if abs(d) < .0005 and f.calc_area() > g.calc_area():
                    continue
                push = SAFE + .002 - abs(d)
                move = n * (push if d >= -.0005 else -push)
                for v in f.verts:
                    if v not in moves or moves[v].length < move.length:
                        moves[v] = move
    for v, move in moves.items():
        v.co += move
    return len(moves)


def make(folder_name, budget, *makers):
    for maker in makers:
        s = new(f"{folder_name}_{maker.__name__}")
        maker(s)
        if folder_name == "cockpit":
            snug(s)
            run_out(s)
        pointed(s)
        s.finish(out, budget, False)


make("nose", 260, dart, needle, hammerhead, shovel, fork, open_intake, beak, bullet)
make("body", 520, slim, barrel, wide_deck, wasp_waist, hunchback, side_pods, twin_hull, stripped_frame)
make("cockpit", 180, bubble, visor, greenhouse, dome, tandem, twin_bubbles, armoured, wedge)

for kind in ("turbine", "barrel", "spike", "cluster", "ring", "rotor", "radial", "slab", "cage", "fan", "scoop", "claws", "coil", "hot_rod", "disc"):
    s = new("engine_" + kind)
    s.engine(0, 0, -3.0, 3.0, 1.6, ACCENT, mirror=False, kind=kind, band=SHADE)
    s.finish(out, 560, False)

# The engines of the ready-made ships, all in engines.py.
import engines
for ship, (draw, *_) in engines.ENGINES.items():
    s = new("engine_" + ship)
    draw(s)
    s.finish(out, 480, False)


# What holds the engines on. Side by side, stacked and one big one sit against the body and need nothing.
MOUNTS = {
    "straight_arms": [([(.6, -.3, .5, 1.5, .13), (2.3, -.3, .5, 1.5, .11)], True)],
    "swept_arms": [([(.5, -.3, 1.2, 2.6, .14), (2.3, -.3, 2.3, 3.4, .11)], True)],
    "on_its_back": [],
    "out_front": [([(.4, -.35, -3.8, -2.7, .11), (2.1, -.35, -5.6, -4.5, .11)], True)],
}
Ship.foot = .9
for name, plates in MOUNTS.items():
    s = new("mount_" + name)
    for sections, both in plates:
        s.plate(sections, SHADE, DARK, both)
    if name == "on_its_back":
        # A saddle that rises out of the body all along and closes round the engine from below.
        s.loft([[(-b, 0, z), (-t, .9, z + d), (t, .9, z + d), (b, 0, z)] for z, d, b, t in ((.2, .75, .1, .05), (.85, .35, .5, .2), (2.5, -.15, .5, .2), (3.2, -.45, .12, .05))],
               lambda i, j: DARK if j == 3 else SHADE, (DARK, DARK))
    s.finish(out, 150, False)

WINGS = {
    "drooping": [[(.8, -.2, -1.0, 2.4, .15), (2.2, .1, .4, 2.6, .1), (3.05, -.95, 1.6, 3.2, .05)]],
    "upturned": [[(.8, -.3, -1.0, 2.4, .15), (2.2, -.4, .4, 2.6, .1), (3.05, .8, 1.6, 3.2, .05)]],
    "swept_back": [[(.8, -.3, -1.6, 2.2, .15), (3.1, -.4, 2.0, 3.6, .05)]],
    "swept_forward": [[(.8, -.3, .4, 3.4, .15), (3.1, -.4, -2.0, -.6, .05)]],
    "double": [[(.8, -.5, -.6, 1.6, .12), (3.05, -.7, .8, 1.8, .05)], [(.6, .2, .4, 2.6, .12), (3.0, .8, 1.8, 3.0, .05)]],
    "box": [[(.8, -.4, -.4, 1.4, .13), (3.0, -.5, .8, 2.0, .09)], [(0, 1.3, 1.8, 3.2, .1), (3.0, .9, 1.4, 2.6, .08)], [(3.0, -.5, .8, 2.0, .07, UP), (3.05, .9, 1.4, 2.6, .06, UP)], [(0, .3, 1.6, 3.0, .1, UP), (0, 1.3, 1.9, 3.1, .08, UP)]],
    "stub_fins": [[(.7, -.3, -2.6, -1.4, .1), (1.8, -.4, -1.9, -1.2, .05)], [(.7, -.3, 1.2, 2.8, .12), (2.0, -.4, 2.0, 3.0, .05)]],
    "tall_tails": [[(.45, .15, .6, 3.0, .12, UP), (1.4, 1.9, 2.6, 3.9, .05, UP)]],
}
Ship.foot = 1.4
for name, plates in WINGS.items():
    s = new("wings_" + name)
    for sections in plates:
        s.plate(sections, ACCENT, SHADE, sections[0][0] > 0 or sections[0][1] == 1.3)
    s.finish(out, 300, False)

# The noses, bodies, cockpits and wings of the ready-made ships, one file for each ship.
CUTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cuts")
sys.path.insert(0, CUTS)
for file in sorted(os.listdir(CUTS)):
    ship = file.removesuffix(".py")
    if file == ship or ship == "kit":
        continue
    cut = __import__(ship)
    for kind, budget in {"nose": 260, "body": 520, "cockpit": 180, "wings": 300}.items():
        s = new(f"{kind}_{ship}")
        getattr(cut, kind)(s)
        if kind == "cockpit":
            snug(s)
            run_out(s)
        if kind == "body":
            flared(s)
        pointed(s)
        moved = apart(s)
        if moved:
            print(f"APART {kind}_{ship}: {moved}")
        s.finish(out, budget, False)

# And wings out of packs, where those are on this PC.
import pack_wings
pack_wings.make(new, out)
