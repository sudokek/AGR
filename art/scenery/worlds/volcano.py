"""Volcano: a world of black rock and lava. One kit of models for beside the track.
No window:
  blender -b --factory-startup -P art/scenery/worlds/volcano.py -- <folder for the .glb> [<folder for pictures>]
The tools are in art/scenery/kit.py. How the game should use the models is in volcano.json.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# The palette: black basalt, dark red rock, and a glow from red through orange to yellow.
BASALT, BASALT2, BASALT3 = "211f27", "2d2a34", "3d3a46"   # black rock: in shade, plain, where light falls
RED, RED2, RED3 = "4a1b19", "64241d", "7e3324"            # dark red rock, hotter towards a crater
ASH = "56515b"                                            # ash lying on flat tops
CRUST, CRUST2 = "17151b", "231f26"                        # cooled skin that floats on lava
CHAR = "17141a"                                           # burnt wood
GLASS, GLASS2 = "15131d", "292539"                        # obsidian
EMBER, LAVA, HOT = "d9300a", "ff6814", "ffc23c"           # what glows: red, orange, yellow


def skin(m, rows, paint, top=None, bottom=None):
    """Rings of points, bottom to top, skinned together. paint(band, column) gives every
    face its (colour, kind). top and bottom are the (colour, kind) of the caps."""
    verts = [[m.bm.verts.new(p) for p in ring] for ring in rows]
    n, faces = len(rows[0]), []
    for i in range(len(verts) - 1):
        for j in range(n):
            k = (j + 1) % n
            faces.append((m.bm.faces.new((verts[i][j], verts[i][k], verts[i + 1][k], verts[i + 1][j])),) + tuple(paint(i, j)))
    if bottom:
        faces.append((m.bm.faces.new(verts[0]),) + tuple(bottom))
    if top:
        faces.append((m.bm.faces.new(verts[-1]),) + tuple(top))
    m.finish_faces(faces)


def crater(m, profile, columns, flows, rim, lake, paints, x=0.0, z=0.0, ribs=.09, jag=0.0, mouth=.72, inside=(EMBER, SOFT), surface=(LAVA, GLOW)):
    """A cone with an open crater and lava in it, as one skin with ribs and gullies.
    profile: (radius, height) of the flank, from the foot to below the rim. rim: (radius,
    height). lake: the height of the lava. paints: two colours for every band of the flank.
    flows: lava running down a gully, each (after which column, highest row, lowest row,
    width at the top, width at the bottom). A flow whose highest row is the rim comes out
    of the crater through a notch."""
    rows = list(profile) + [rim]
    last = len(rows) - 1
    step = math.tau / columns
    rock = [{"at": step * (j + m.rng.uniform(-.1, .1)), "out": 1 + ribs * (1 if j % 2 else -1) + m.rng.uniform(-.035, .035), "flow": None} for j in range(columns)]
    order = []
    for j, slot in enumerate(rock):
        order.append(slot)
        for f, flow in enumerate(flows):
            if flow[0] == j:
                after = rock[(j + 1) % columns]
                gap = (after["at"] - slot["at"]) % math.tau
                for side in (-1, 1):
                    order.append({"at": slot["at"] + gap / 2, "out": (slot["out"] + after["out"]) / 2 - .02, "flow": f, "side": side, "room": gap * .36})

    def width(flow, i):
        column, top, low, at_top, at_low = flow
        return .6 if i > top or i < low else at_top + (at_low - at_top) * (top - i) / max(1, top - low)

    rings = []
    for i, (r, y) in enumerate(rows):
        fade = 1 - .5 * i / last
        ring = []
        for slot in order:
            a, out, f, h = slot["at"], 1 + (slot["out"] - 1) * fade, slot["flow"], y
            if f is None:
                if i == last:
                    h += m.rng.uniform(-jag, jag)
                elif i > 0:
                    h += m.rng.uniform(-.1, .1) * (rows[i + 1][1] - y)
            else:
                a += slot["side"] * min(width(flows[f], i) / 2 / r, slot["room"])
                if i == last:
                    h = lake + .03 * r if flows[f][1] >= last else y - jag * .5
            ring.append(Vector((x + math.cos(a) * r * out, h, z + math.sin(a) * r * out)))
        rings.append(ring)
    rings.append([Vector((x + (p.x - x) * mouth, lake, z + (p.z - z) * mouth)) for p in rings[-1]])

    def paint(i, j):
        a, b = order[j], order[(j + 1) % len(order)]
        if a["flow"] is not None and a["flow"] == b["flow"] and a["side"] < b["side"]:
            column, top, low = flows[a["flow"]][:3]
            if low - 1 <= i <= top:
                return (HOT, LAVA, EMBER)[min(2, int(3 * (top - i) / max(1, top - low + 1)))], GLOW
        if i == last:
            return inside
        return paints[i][j % 2], PLAIN

    skin(m, rings, paint, surface, (paints[0][0], PLAIN))


def ribbon(m, points, widths, thick, colors, across=(1, 0, 0), kind=GLOW):
    """A flat band of lava through the points."""
    points, across = [Vector(p) for p in points], Vector(across).normalized()
    rings = []
    for i, p in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        out, side = across.cross(along).normalized() * thick / 2, across * widths[i] / 2
        rings.append([p - side - out, p + side - out, p + side + out, p - side + out])
    m.shape(rings, colors, kind)


def basin(m, outline, spills=(), y=0.0):
    """Lava in a low bank of black rock. The lava bulges, so that it shows from the side
    over its bank. outline(k, more) gives the shore as (x, z) points, k times as wide and
    more metres further out. At spills (columns) the lava runs over the bank."""
    levels = ((1, 10, -9), (1, 3.2, 3.6), (1, 1.2, 3.4), (1, 0, 2.2), (.66, 0, 4.6))
    rows = [[Vector((px, y + h, pz)) for px, pz in outline(k, more)] for k, more, h in levels]
    n = len(rows[0])
    for j in spills:
        for row in rows[1:3]:
            row[j].y = row[(j + 1) % n].y = y + 2.7
    def paint(i, j):
        if j in spills:
            return (EMBER, LAVA, LAVA, LAVA)[i], GLOW
        return (BASALT if j % 2 else BASALT2, BASALT3, EMBER, LAVA)[i], (PLAIN, PLAIN, SOFT, GLOW)[i]
    skin(m, rows, paint, (HOT, GLOW), (BASALT, PLAIN))


def clip(shape, a, b, c):
    """The part of a flat shape where a * x + b * z <= c."""
    kept = []
    for i, p in enumerate(shape):
        q = shape[(i + 1) % len(shape)]
        dp, dq = a * p[0] + b * p[1] - c, a * q[0] + b * q[1] - c
        if dp <= 0:
            kept.append(p)
        if dp * dq < 0:
            t = dp / (dp - dq)
            kept.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return kept


def plate(m, shape, y, i=0):
    """One piece of dark crust lying on lava."""
    if len(shape) > 2:
        m.shape([[Vector((px, y - 1.0, pz)) for px, pz in shape], [Vector((px, y + m.rng.uniform(.5, 1.1), pz)) for px, pz in shape]], CRUST if i % 2 else CRUST2)


def crust(m, seeds, within, y, gap=4.0):
    """Crust in plates on a round pool: every seed takes what is nearest to it, and the
    gaps between them stay open as glowing cracks. within: the shore, turning from x to z."""
    for i, (sx, sz) in enumerate(seeds):
        cell = list(within)
        for j, p in enumerate(within):
            q = within[(j + 1) % len(within)]
            ex, ez = q[0] - p[0], q[1] - p[1]
            k = math.hypot(ex, ez)
            cell = clip(cell, ez / k, -ex / k, (ez * p[0] - ex * p[1]) / k - gap * .6)
        for ox, oz in seeds:
            if (ox, oz) != (sx, sz):
                k = math.hypot(ox - sx, oz - sz)
                nx, nz = (ox - sx) / k, (oz - sz) / k
                cell = clip(cell, nx, nz, nx * (sx + ox) / 2 + nz * (sz + oz) / 2 - gap / 2)
        plate(m, cell, y, i)


# --- The landmarks -----------------------------------------------------------
def crater_cone(m):
    """The volcano itself. Lava stands in the crater, runs out through notches in the rim
    and down the gullies, and a fountain of it shows over the rim from the ground."""
    flank = [(412, -14), (365, 25), (307, 75), (248, 135), (195, 200), (149, 265), (113, 325), (85, 380), (68, 416)]
    paints = [(BASALT, BASALT2), (BASALT, BASALT2), (BASALT2, BASALT), (BASALT2, BASALT3), ("33242b", BASALT2), (RED, "3a2229"), (RED, RED2), (RED2, RED), (RED3, RED2), (EMBER, EMBER)]
    lake = 398
    flows = [(4, 9, 0, 13, 44), (1, 9, 6, 8, 12), (9, 9, 4, 10, 20), (15, 6, 0, 9, 30)]
    crater(m, flank, 18, flows, (60, 438), lake, paints, jag=15, mouth=.74)
    # A smaller cone that broke out of the flank.
    side = [(74, 52), (55, 98), (38, 140), (27, 170)]
    crater(m, side, 9, [(1, 4, 0, 6, 16)], (20, 190), 176, [(BASALT, BASALT2), (BASALT2, "33242b"), (RED, RED2), (RED2, RED3), (EMBER, EMBER)], x=-186, z=146, jag=5)
    # The fountain.
    m.lathe([(24, lake - 6), (17, lake + 34), (9, lake + 78), (.8, lake + 132)], 7, [HOT, LAVA, EMBER], kind=GLOW, rough=.1)
    for i in range(3):
        a = i * 2.2 + .5
        m.tube((0, lake - 4, 0), (math.cos(a) * 34, lake + 62 + i * 14, math.sin(a) * 34), 10, LAVA, 5, .6, GLOW)


def lava_fall(m):
    """A ridge that is a sheer cliff in front (+z) and a slope behind, with a lake of lava
    on top. It falls over the cliff into a pool, and runs down the slope at the back."""
    back = -20.0
    foot = [(100, 40), (78, 66), (52, 76), (26, 70), (12, 58), (-12, 58), (-28, 72), (-56, 78), (-84, 62), (-104, 30), (-112, -40), (-84, -118), (-30, -150), (4, -152), (64, -128), (108, -52)]
    top = [(82, 30), (66, 52), (44, 60), (22, 56), (11, 46), (-11, 46), (-24, 57), (-48, 62), (-70, 48), (-84, 24), (-70, 2), (-40, -8), (-9, -12), (9, -12), (42, -8), (72, 4)]
    lake, n = 122.0, len(foot)
    spill = {4: "front", 12: "back"}
    low = {j for s in spill for j in (s, s + 1)}
    rows = []
    for y, t in ((-12, 0), (44, .4), (92, .74)):
        rows.append([Vector((fx + (tx - fx) * t + (m.rng.uniform(-3, 3) if t and j not in low else 0), y + (m.rng.uniform(-5, 5) if t else 0), fz + (tz - fz) * t - back)) for j, ((fx, fz), (tx, tz)) in enumerate(zip(foot, top))])
    rows.append([Vector((tx, lake + 1.2 if j in low else (137 + m.rng.uniform(-5, 7) if tz > 10 else 129 + m.rng.uniform(-4, 4)), tz - back)) for j, (tx, tz) in enumerate(top)])
    cx, cz = sum(p.x for p in rows[-1]) / n, sum(p.z for p in rows[-1]) / n
    rows.append([Vector((cx + (p.x - cx) * .8, lake, cz + (p.z - cz) * .8)) for p in rows[-1]])

    def paint(i, j):
        if i == 3:
            return (LAVA, GLOW) if j in spill else (EMBER, SOFT)
        if spill.get(j) == "back":
            return (EMBER, LAVA, HOT)[i], GLOW
        if spill.get(j) == "front":
            return (CRUST, RED, RED2)[i], PLAIN
        return ((BASALT, BASALT2), (RED, RED2), (BASALT2, BASALT3))[i][j % 2], PLAIN

    skin(m, rows, paint, (LAVA, GLOW), (BASALT, PLAIN))
    crust(m, [(-44, 22), (-22, 14), (-8, 30), (16, 12), (30, 27), (50, 16)], [(math.cos(a) * 60, 21 - back + math.sin(a) * 17) for a in [math.tau * i / 10 for i in range(10)]], lake + .2, 5)
    # The fall, and a thin one beside it.
    ribbon(m, [(0, lake - .8, 42 - back), (0, lake - .5, 50 - back), (0, lake - 14, 58 - back), (0, 58, 62 - back), (0, -5, 64 - back)], [20, 20, 17, 15, 19], 3.6, [HOT, HOT, LAVA, LAVA])
    # The pool it falls into.
    def shore(k, more):
        return [(math.cos(a) * (30 * r * k + more), 84 - back + math.sin(a) * (21 * r * k + more)) for a, r in zip([math.tau * i / 12 for i in range(12)], (1, .9, 1.05, .95, 1.1, .92, 1, 1.08, .9, 1, .94, 1.06))]
    basin(m, shore, spills=(3,))
    crust(m, [(-14, 92 - back), (13, 95 - back), (-2, 76 - back)], shore(.62, 0), 5.0, 3.5)


# --- Middle-sized ------------------------------------------------------------
def basalt_columns(m):
    """Six-sided columns of basalt, packed like organ pipes and stepping down outwards."""
    r = 6.4
    for q in range(-3, 4):
        for s in range(-3, 4):
            ring = max(abs(q), abs(s), abs(q + s))
            if ring > 3 or (ring == 3 and m.rng.random() < .45):
                continue
            x, z = math.sqrt(3) * r * (q + s / 2), 1.5 * r * s
            d = math.hypot(x - 9, z + 6) / 44
            h = max(9.0, 90 * max(0.0, 1 - d) ** 1.25 * m.rng.uniform(.78, 1.1))
            lean, tilt = h * .05, (m.rng.uniform(-.3, .3), m.rng.uniform(-.3, .3))
            top = m.ring(x + lean, z, h, r * .985, 6)
            for p in top:
                p.y += (p.x - x - lean) * tilt[0] + (p.z - z) * tilt[1]
            m.shape([m.ring(x, z, -9, r * .985, 6), top], m.rng.choice([BASALT, BASALT2, BASALT2, BASALT3, RED]), cap_color=ASH)


def smoke_vent(m):
    """Two cones that smoke: a soft glowing mouth, and cracks that glow down their sides.
    The smoke itself is the game's to add, at (0, 34, 0) and (25, 19, 9)."""
    paints = [(BASALT, BASALT2), (BASALT2, BASALT3), (RED, BASALT2), (RED2, RED), (LAVA, LAVA)]
    crater(m, [(27, -9), (22, 5), (16, 18), (11.5, 29)], 9, [(1, 4, 1, 2.4, 3.6), (4, 4, 0, 2.6, 5), (7, 4, 2, 2.2, 3.2)], (8.5, 37), 31, paints, jag=2.5, ribs=.1, inside=(LAVA, SOFT), surface=(HOT, SOFT))
    crater(m, [(15, -9), (11.5, 5), (8, 14)], 7, [(2, 3, 0, 1.8, 3.4), (5, 3, 1, 1.6, 2.4)], (5.6, 20), 16.5, [paints[0], paints[2], paints[3], paints[4]], x=25, z=9, jag=1.5, ribs=.1, inside=(LAVA, SOFT), surface=(HOT, SOFT))


def lava_pool(m):
    """A round pool of lava with dark plates of crust on it, running over its bank."""
    turns = sorted([math.tau * (i + m.rng.uniform(-.2, .2)) / 13 for i in range(13)] + [1.02, 1.2, 3.7, 3.86])
    wide = [m.rng.uniform(.9, 1.1) for _ in turns]
    def shore(k, more):
        return [(math.cos(a) * (43 * w * k + more), math.sin(a) * (38 * w * k + more)) for a, w in zip(turns, wide)]
    basin(m, shore, spills=(turns.index(1.02), turns.index(3.7)))
    seeds = [(m.rng.uniform(-3, 3), m.rng.uniform(-3, 3))] + [(math.cos(a) * 17 * k, math.sin(a) * 15 * k) for i in range(7) for a, k in [(math.tau * (i + m.rng.uniform(-.25, .25)) / 7, m.rng.uniform(.85, 1.2))]]
    crust(m, seeds, shore(.63, 0), 5.0, 4.0)


def lava_river(m):
    """A piece of a river of lava between black banks, with crust drifting on it."""
    count = 9
    at = [Vector((-64 + i * 16, 0, 17 * math.sin((-64 + i * 16) / 72 * math.pi))) for i in range(count)]
    wide = [5, 9, 11.5, 12.5, 11, 12.5, 11.5, 9, 5]
    ways = [(at[min(i + 1, count - 1)] - at[max(i - 1, 0)]).normalized() for i in range(count)]
    sides = [Vector((-w.z, 0, w.x)) for w in ways]
    def shore(k, more):
        left = [at[i] + sides[i] * (wide[i] * k + more) for i in range(count)]
        right = [at[i] - sides[i] * (wide[i] * k + more) for i in range(count)]
        ends = [at[0] - ways[0] * (wide[0] * k + more), at[-1] + ways[-1] * (wide[-1] * k + more)]
        return [(p.x, p.z) for p in [ends[0]] + left + [ends[1]] + right[::-1]]
    basin(m, shore, spills=(4, 15))
    # Crust: plates across the stream, some split along it, with slanting cracks between.
    slant = [m.rng.uniform(-.3, .3) for _ in range(count)]
    for i in range(1, count - 2):
        way = (at[i + 1] - at[i])
        length, way = way.length, way.normalized()
        side, half = Vector((-way.z, 0, way.x)), min(wide[i], wide[i + 1]) * .66 - 1.6
        def spot(s, u, end):
            p = at[i] + way * (s + slant[i + end] * u) + side * u
            return (p.x, p.z)
        split = m.rng.uniform(-.3, .3) * half if i % 2 else None
        for u0, u1 in ([(-half, split - 1.3), (split + 1.3, half)] if split is not None else [(-half, half)]):
            plate(m, [spot(1.7, u0, 0), spot(length - 1.7, u0, 1), spot(length - 1.7, u1, 1), spot(1.7, u1, 0)], 5.0, i + (u0 > -half))


# --- Small, to scatter in numbers --------------------------------------------
def obsidian_spikes(m):
    """Blades of black volcanic glass: thin, sharp-edged and broken off slanting."""
    def shard(foot, lean, length, wide, thin, turn, color):
        foot, up = Vector(foot), Vector(lean).normalized()
        a = Vector((math.cos(turn), 0, math.sin(turn)))
        a = (a - up * a.dot(up)).normalized()
        b = up.cross(a)
        def ring(along, k, shift):
            c = foot + up * length * along + a * wide * shift
            return [c - a * wide * k, c - b * thin * k, c + a * wide * k, c + b * thin * k]
        m.shape([ring(0, 1, 0), ring(.52, .84, .14), ring(1, .04, .72)], color, SOFT)
    shard((0, -5, 0), (.07, 1, .04), 34, 5.2, 2.2, .5, GLASS)
    for i in range(8):
        a, d = i * math.tau / 8 + m.rng.uniform(-.3, .3), m.rng.uniform(5, 11)
        out = m.rng.uniform(.3, .62)
        shard((math.cos(a) * d, -4, math.sin(a) * d), (math.cos(a) * out, 1, math.sin(a) * out), m.rng.uniform(11, 23) * (1.25 - d / 16), m.rng.uniform(2.6, 3.8), m.rng.uniform(1.1, 1.6), m.rng.uniform(0, math.tau), GLASS2 if i % 3 == 0 else GLASS)
    m.rock(0, -1.5, 0, 14, 4.5, 13, BASALT, BASALT3, 2)


def charred_tree(m):
    """A burnt tree, snapped off, that still smoulders in its trunk. With a second snag."""
    trunk = [(0, -4, 0), (.8, 8, .5), (-.6, 17, -.3), (.9, 24, .6)]
    m.path(trunk, [2.1, 1.6, 1.15, .75], CHAR, 6)
    m.tube(trunk[-1], (1.8, 29, 1.2), .75, CHAR, 5, .08)
    for x, y, z, tx, ty, tz in ((.6, 9, .4, 9, 15, 3), (-.2, 13, 0, -8, 21, -4), (-.4, 17, -.2, 5, 24.5, -6), (.2, 20, .1, -5, 27, 5)):
        m.path([(x, y, z), (tx * .62, (y + ty) / 2 - .5, tz * .62), (tx, ty, tz)], [.85, .6, .16], CHAR, 5)
    m.tube((.1, .5, 1.3), (.75, 7.5, 1.7), .7, LAVA, 4, .45, GLOW)
    m.tube((-.85, 5, .3), (-1.0, 12.5, 0), .6, EMBER, 4, .35, GLOW)
    m.path([(7.5, -4, -4.5), (8.4, 6, -5), (10.4, 12.5, -6)], [1.6, 1.15, .7], CHAR, 6)
    m.tube((10.4, 12.5, -6), (11.4, 15.5, -6.3), .7, CHAR, 5, .08)
    m.tube((7.9, 1, -3.4), (8.6, 5.5, -4.1), .55, LAVA, 4, .35, GLOW)


def ember_boulder(m):
    """A boulder thrown out by the volcano, still glowing in its cracks."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=3, radius=1)["verts"]
    shift = Vector([m.rng.uniform(0, 99) for _ in range(3)])
    seeds = [Vector([m.rng.gauss(0, 1) for _ in range(3)]).normalized() for _ in range(5)]
    piece = {}
    for v in made:
        piece[v] = max(range(len(seeds)), key=lambda s: v.co.normalized().dot(seeds[s]))
        v.co *= 1 + .4 * noise.noise(v.co * 1.3 + shift)
        v.co = Vector((v.co.x * 7.2, 3.6 + v.co.y * 5.6, v.co.z * 6.6))
    faces = list({f for v in made for f in v.link_faces})
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    painted = []
    for f in faces:
        pieces = {piece[v] for v in f.verts}
        if len(pieces) > 1:
            painted.append((f, HOT if len(pieces) > 2 else LAVA, GLOW))
        else:
            painted.append((f, BASALT3 if f.normal.y > .55 else (BASALT, BASALT2, RED)[min(pieces) % 3], PLAIN))
    m.finish_faces(painted)


# --- Over the road, at true size ---------------------------------------------
# The opening is clear from x = -38 to 38 and y = -3 to 30, the legs go down to y = -72.
def basalt_gate(m):
    """A wall of basalt columns across the road. Those over the road have broken off at the
    bottom, in an arch, and glow where they broke."""
    r = 6.6
    wide = math.sqrt(3) * r
    made = {}
    for row in (-1, 0, 1):
        for i in range(-5, 6 if row else 5):
            x, z = wide * (i if row else i + .5), row * 1.5 * r
            leg = abs(x) - wide / 2 > 38.5
            low = -72 if leg else max(32.0, 34 + 15 * (1 - (x / 40) ** 2) + m.rng.uniform(-2.5, 2.5))
            high = 56 + 34 * (1 - ((x + 16) / 72) ** 2) + m.rng.uniform(-6, 6) - (5 if row else 0)
            tilt = m.rng.uniform(-.3, .3), m.rng.uniform(-.3, .3)
            top = m.ring(x, z, high, r, 6)
            for p in top:
                p.y += (p.x - x) * tilt[0] + (p.z - z) * tilt[1]
            rock = m.rng.choice([BASALT, BASALT2, BASALT2, BASALT3, RED])
            under = (LAVA, GLOW) if m.rng.random() < .55 else (EMBER, SOFT)
            skin(m, [m.ring(x, z, low, r, 6), top], lambda i, j: (rock, PLAIN), (ASH, PLAIN), (rock, PLAIN) if leg else under)
            made[row, i] = low, high
    # Lava in the grooves between the columns, on both faces of the wall.
    for row in (-1, 1):
        for i in range(-5, 5):
            (la, ha), (lb, hb) = made[row, i], made[row, i + 1]
            low, high = max(la, lb, -30), min(ha, hb) - 3
            if (i + row) % 4 == 0 or high - low < 8:
                continue
            x, z = wide * (i + .5), row * (1.5 * r + r * .5 + .5)
            high = low + (high - low) * m.rng.uniform(.45, 1)
            m.tube((x, low - 1, z), (x, high, z), 1.35, HOT if i % 3 == 0 else LAVA, 3, .4, GLOW)


def lava_arch(m):
    """A thick natural arch of black rock, split along both faces by a crack full of lava,
    that drips over the road."""
    spine = [(-61, -72, 16), (-58, -34, 14), (-55, 0, 12.5), (-54, 27, 12), (-45, 48, 12), (-25, 60, 11.5), (-2, 64, 10.5), (22, 60, 10), (42, 48, 10.5), (52, 28, 11), (53, 0, 11.5), (56, -34, 13), (60, -72, 15)]
    last, rings = len(spine) - 1, []
    for i, (x, y, r) in enumerate(spine):
        a, b = spine[max(i - 1, 0)], spine[min(i + 1, last)]
        along = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
        inner = Vector((along.y, -along.x, 0))
        front, rear = m.rng.uniform(42, 88), m.rng.uniform(272, 318)
        half = 7.5 if 2 <= i <= last - 2 else 3
        ring = []
        for turn, k in ((-14, 1), (front - half, .97), (front + half, .97), (128, 1.08), (180, 1), (232, 1.08), (rear - half, .97), (rear + half, .97)):
            t = math.radians(turn)
            k *= r * m.rng.uniform(.95, 1.05)
            ring.append(Vector((x, y, 0)) + inner * math.cos(t) * k + Vector((0, 0, math.sin(t) * k * 1.25)))
        rings.append(ring)

    def paint(i, j):
        if j in (1, 6) and 1 <= i <= last - 2:
            return (HOT if 4 <= i <= last - 5 else LAVA if 2 < i < last - 3 else EMBER), GLOW
        return ((RED if i % 2 else RED2) if j in (0, 7) else BASALT3 if j in (3, 4) else (BASALT, BASALT2)[(i + j) % 2]), PLAIN

    skin(m, rings, paint, (BASALT, PLAIN), (BASALT, PLAIN))
    # What drips: teeth of rock with lava on their tips.
    for x, z, y, k in ((-27, 3, 49, 1.0), (-13, -5, 54, 1.3), (5, 4, 55, 1.45), (17, -4, 53, 1.0), (29, 2, 48, .8)):
        tip = y - 12 * k
        m.tube((x, y + 3, z), (x, tip + 3 * k, z), 2.6 * k, BASALT, 5, 1.25 * k)
        m.tube((x, tip + 3 * k, z), (x, tip - 3 * k, z), 1.25 * k, HOT, 5, .1, GLOW)
    # Broken columns on its shoulders.
    for x, z, h, r in ((-52, -5, 82, 5.4), (-43, 5, 94, 5.4), (-34, -4, 78, 5.0), (39, 3, 76, 4.6), (47, -4, 66, 4.6)):
        m.shape([m.ring(x, z, 45 if abs(x) > 40 else 56, r, 6), m.ring(x + .08 * (h - 50) * (1 if x > 0 else -1), z, h, r * .96, 6)], BASALT2 if x < -40 else BASALT3, cap_color=ASH)


# --- Right behind the wall, at true size: x = 0 is the side to the road ------
def basalt_post(m):
    """Three basalt columns. The tall one has cracked through twice, and glows there."""
    r = 3.6
    wide = math.sqrt(3) * r
    def broken(x, z, y, slant):
        ring = m.ring(x, z, y, r, 6)
        for p in ring:
            p.y += (p.x - x) * slant
        return ring
    m.shape([m.ring(3.3, 0, -72, r, 6), broken(3.3, 0, 15, .35), broken(3.3, 0, 18.5, .2), broken(3.3, 0, 38, -.3), broken(3.3, 0, 41, -.15), broken(3.3, 0, 62, .3)], [BASALT2, LAVA, BASALT3, HOT, BASALT2], [PLAIN, GLOW, PLAIN, GLOW, PLAIN], cap_color=ASH)
    m.shape([m.ring(3.3 + wide, 0, -72, r, 6), broken(3.3 + wide, 0, 47, -.3)], BASALT, cap_color=ASH)
    m.shape([m.ring(3.3 + wide / 2, r * 1.5, -72, r, 6), broken(3.3 + wide / 2, r * 1.5, 30, .25)], RED, cap_color=ASH)
    m.tube((3.3 + wide / 2, -20, -r * .5 - .3), (3.3 + wide / 2, 44, -r * .5 - .3), .9, LAVA, 3, .4, GLOW)
    m.tube((6.4 + wide / 2, -20, r * .5 + .9), (6.4 + wide / 2, 28, r * .5 + .9), .9, EMBER, 3, .4, GLOW)


def lava_fang(m):
    """A tall splinter of black rock, split open on its edge to the road."""
    rings = []
    for y, x, z, r, open_ in ((-72, 7.4, 0, 6.4, .05), (-14, 7, 0, 5.8, .06), (6, 6.4, .5, 5.2, .24), (24, 6.2, -.4, 4.7, .3), (43, 5.2, .5, 3.9, .32), (60, 4.7, 0, 2.8, .3), (76, 4.4, .6, .3, .1)):
        turn = math.pi + (m.rng.uniform(-.28, .28) if y > 0 else 0)
        ring = [Vector((x + math.cos(a) * r, y, z + math.sin(a) * r * .9)) for a in (turn - open_, turn + open_, math.pi * 1.5, math.tau - .5, math.tau + .5, math.pi * 2.5)]
        rings.append([Vector((max(p.x, .1), p.y, p.z)) for p in ring])
    def paint(i, j):
        if j == 0 and i > 0:
            return (EMBER, LAVA, HOT, HOT, LAVA)[i - 1], GLOW
        return (BASALT3 if j in (1, 5) else GLASS2 if j == 3 else BASALT), PLAIN
    skin(m, rings, paint, (HOT, PLAIN), (BASALT, PLAIN))
    m.shape([m.ring(9.6, 4.4, -72, 3.9, 5), m.ring(9.4, 4.6, 8, 3.4, 5), m.ring(10.4, 6, 33, .2, 5)], [BASALT, GLASS2])


run("volcano", [crater_cone, lava_fall, basalt_columns, smoke_vent, lava_pool, lava_river, obsidian_spikes, charred_tree, ember_boulder,
                basalt_gate, lava_arch, basalt_post, lava_fang])
