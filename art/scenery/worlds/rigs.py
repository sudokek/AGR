"""Storm rigs: old drilling platforms in a black sea under a storm that never ends.
Oxblood and rust steel with sea-worn yellow and white, wet concrete with salt lines,
sodium-yellow and cold white lamps, and gas flares.
  blender -b --factory-startup -P art/scenery/worlds/rigs.py -- <folder for the .glb> [<folder for pictures>]
Everything stands in or floats on water: y = 0 is the sea, feet go down to y = -20, and
waves reach up to 9 m, so every leg is thick and dark with weed there, with a line of salt
above it. The road runs at about y = 34. The flames lean halfway between +x and +z.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Steel: painted, rusted, bare, and in the shade.
OXBLOOD, OXBLOOD_DARK, RUST, RUST_DARK = "96222a", "5a151b", "c65a1e", "7a3216"
YELLOW, WHITE, STEEL, DARK, BLACK = "e6ac1e", "dcdccd", "42525a", "232e33", "14191b"
DECK, GREEN = "54655f", "1d6452"
# Wet concrete, and what the sea leaves on everything.
CONCRETE, CONCRETE_LIT, CONCRETE_DARK, WEED, SALT = "66766f", "93a398", "3f4d4a", "1c4136", "d3dcd0"
# Light: sodium lamps, floodlights, warning lamps, windows.
SODIUM, COLD, RED, WARM, DIM = "ffb02a", "e6f5ff", "ff2614", "ffcb70", "33302a"
# A flame, from the burner to its tip.
FLAME = ("fff0b0", "ffc83c", "ff8a1c", "ff6214", "e23a10")
BOAT = "ff7420"

## How deep the feet go, and how high up the sea keeps things wet. Seen from the road, for
## what stands beside it at true size.
FOOT, TIDE, ROAD_FOOT, ROAD_TIDE = -20.0, 9.0, -70.0, -38.0
## Which way the storm blows.
BLOWS = Vector((.707, 0, .707))


# --- Tools --------------------------------------------------------------------
def loft(m, rings, paint, low=None, high=None):
    """Rings of points skinned together. paint: one look, a list with one for each band, or
    paint(band, side). A look is a colour or (colour, kind). An end without a look stays
    open, as it's inside something else."""
    rows = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    faces, ends, n = [], [], len(rings[0])

    def look(face, what):
        faces.append((face,) + (what if isinstance(what, tuple) else (what, PLAIN)))
    for i in range(len(rows) - 1):
        for j in range(n):
            what = paint(i, j) if callable(paint) else paint[i] if isinstance(paint, list) else paint
            look(m.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])), what)
    for row, end in ((rows[0], low), (rows[-1], high)):
        look(m.bm.faces.new(row), end or DARK)
        if end is None:
            ends.append(faces[-1][0])
    m.finish_faces(faces)
    for face in ends:
        m.bm.faces.remove(face)


def quad(m, points, color, facing, kind=PLAIN):
    """One flat face that looks one way, to lie on something solid."""
    face = m.bm.faces.new([m.bm.verts.new(p) for p in points])
    face.normal_update()
    if face.normal.dot(Vector(facing)) < 0:
        face.normal_flip()
    value = rgb(color)
    for loop in face.loops:
        loop[m.paint] = value
        loop[m.uv].uv = (kind, 0)


def moved(m, start, matrix):
    """Moves everything made since there were `start` points."""
    for v in list(m.bm.verts)[start:]:
        v.co = matrix @ v.co


def round_at(p, along, r, n, high=None):
    """A ring of n points round a spot, across a direction. high: another half height."""
    side = along.cross(UP if abs(along.y) < .95 else Vector((1, 0, 0))).normalized()
    other = side.cross(along).normalized()
    return [p + side * math.cos(a) * r + other * math.sin(a) * (high or r) for i in range(n) for a in [math.tau * (i + .5) / n]]


def bar(m, p, q, r, color, n=3, r2=None, low=None, high=None):
    """A straight bar, open at the ends unless they get a look."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    loft(m, [round_at(p, along, r, n), round_at(q, along, r2 or r, n)], color, low, high)


def pipe(m, points, r, color, n=6, end=None):
    """A pipe with bends, as thick behind a bend as before it. color: one, or a list with one
    for each length of it."""
    at = [Vector(p) for p in points]
    ways = [(b - a).normalized() for a, b in zip(at, at[1:])]
    rim = [p - at[0] for p in round_at(at[0], ways[0], r, n)]
    rings = [[at[0] + p for p in rim]]
    for i, way in enumerate(ways):
        # Cut where the two lengths meet, and carried on along the next one, so it never twists.
        after = ways[min(i + 1, len(ways) - 1)]
        flat = (way + after).normalized()
        rim = [p - way * (p.dot(flat) / way.dot(flat)) for p in rim]
        rings.append([at[i + 1] + p for p in rim])
        rim = [p - after * p.dot(after) for p in rim]
    loft(m, rings, color, end, end)


def rect(x, y, z, w, d):
    return [Vector((x + a * w / 2, y, z + b * d / 2)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def slab(m, x, y, z, w, h, d, rim=YELLOW, side=STEEL, top=DECK, under=DARK, lip=1.8):
    """A deck: a plate with a painted rim."""
    loft(m, [rect(x, y, z, w - 2, d - 2), rect(x, y + h - lip, z, w, d), rect(x, y + h, z, w, d)], [side, rim], under, top)


def house(m, x, y, z, w, d, bands, roof=DECK, under=None):
    """A block on a deck, open below without `under`. bands: (height of the band, colour)
    from the bottom up."""
    rings, at = [rect(x, y - .5, z, w, d)], y
    for h, color in bands:
        at += h
        rings.append(rect(x, at, z, w, d))
    loft(m, rings, [color for h, color in bands], under, roof)


def panes(m, x, y, z, w, d, sides, cols, rows, size, step, color=WARM, lit=.8, off=.4):
    """Windows in rows on the walls of a block: y is the foot of the lowest row, step how
    far apart rows are. sides: s and n are +z and -z, e and w are +x and -x. cols: how many
    on a long wall, or one number for s and n and one for e and w."""
    cols = cols if isinstance(cols, tuple) else (cols, cols)
    for side in sides:
        long, many = (w, cols[0]) if side in "sn" else (d, cols[1])
        for row in range(rows):
            for i in range(many):
                u = ((i + .5) / many - .5) * long * .94
                on = m.rng.random() < lit
                low, high = y + row * step, y + row * step + size[1]
                a, b = u - size[0] / 2, u + size[0] / 2
                if side in "sn":
                    s = 1 if side == "s" else -1
                    at, facing = [(x + p, q, z + s * (d / 2 + off)) for p, q in ((a, low), (b, low), (b, high), (a, high))], (0, 0, s)
                else:
                    s = 1 if side == "e" else -1
                    at, facing = [(x + s * (w / 2 + off), q, z + p) for p, q in ((a, low), (b, low), (b, high), (a, high))], (s, 0, 0)
                quad(m, at, color if on else DIM, facing, GLOW if on else PLAIN)


def under_light(m, x, y, z, w, d, color=SODIUM):
    """A lamp set into the underside of a deck."""
    quad(m, rect(x, y - .4, z, w, d), color, (0, -1, 0), GLOW)


def streaks(m, spots, facing, wide=2.2, color=RUST):
    """Rust that has run down a wall: spots are (x, y, z, how long), on the wall."""
    facing = Vector(facing)
    side = Vector((facing.z, 0, -facing.x))
    for x, y, z, long in spots:
        p = Vector((x, y, z)) + facing * .35
        quad(m, [p - side * wide / 2, p + side * wide / 2, p + side * wide * .2 - UP * long], color, facing)


def patch(m, a, b, y, depths, facing, color=RUST, slope=0.0):
    """Where paint has come off a wall: rust from a to b, both (x, z), under an edge at y, with
    a ragged foot that hangs as deep as each of `depths`. slope: how far the wall goes in for
    every metre down, .16 for the side of a deck."""
    down = Vector(facing) * slope + UP
    a, b = (Vector((p[0], y, p[1])) + Vector(facing) * .35 for p in (a, b))
    n = len(depths)
    quad(m, [a, b] + [a.lerp(b, (i + .5) / n) - down * depths[i] for i in reversed(range(n))], color, facing)


def leg(m, x, z, r, top, color, n=8, r2=None, lean=(0, 0), collar=None, foot=FOOT, tide=TIDE, lid=None):
    """A round leg in the water: weed, a line of salt, paint, and a collar at the top.
    lean: how far its foot stands from under its head. lid: the colour of its top, if that
    can be seen."""
    marks = [(foot, WEED), (tide, SALT), (tide + 3, color)] + ([(top - 6, collar)] if collar else []) + [(top, None)]
    rings = []
    for y, what in marks:
        t = (y - foot) / (top - foot)
        rings.append(m.ring(x + lean[0] * (1 - t), z + lean[1] * (1 - t), y, (r + ((r2 or r) - r) * t) * (1.12 if collar and y >= top - 6 else 1), n))
    loft(m, rings, [what for y, what in marks[:-1]], WEED, lid)


def spot(levels, y, x, z, n, i, turn):
    """A corner of a lattice tower at a height."""
    if y <= levels[0][0]:
        half = levels[0][1]
    else:
        half = levels[-1][1]
        for (a, ha), (b, hb) in zip(levels, levels[1:]):
            if a <= y <= b:
                half = ha + (hb - ha) * (y - a) / (b - a)
                break
    a = turn + math.tau * (i + .5) / n
    k = half / math.cos(math.pi / n)
    return Vector((x + math.cos(a) * k, y, z + math.sin(a) * k))


def lattice(m, x, z, levels, thick, bands, brace, braces=None, n=4, turn=0.0, cross=False, rungs=True, skip=(), chord=4, brace_n=3, foot=None, high=None):
    """A lattice tower on n legs. levels: (height, half its width) wherever a panel begins.
    bands: (from which height, colour) of the legs. brace: the braces' colour, or a function
    of the height. skip: panels that are inside a deck, without braces."""
    top = levels[-1][0]
    for i in range(n):
        marks = [(y, c) for y, c in bands] + [(top, None)]
        rings = []
        for y, c in marks:
            p = spot(levels, y, x, z, n, i, turn)
            rings.append(round_at(p, UP, thick, chord))
        loft(m, rings, [c for y, c in marks[:-1]], foot, high)
    r = braces or thick * .5
    for k in range(len(levels) - 1):
        a, b = levels[k][0], levels[k + 1][0]
        color = brace((a + b) / 2) if callable(brace) else brace
        for i in range(n):
            j = (i + 1) % n
            if k not in skip:
                one = (i, j) if k % 2 else (j, i)
                bar(m, spot(levels, a, x, z, n, one[0], turn), spot(levels, b, x, z, n, one[1], turn), r, color, brace_n)
                if cross:
                    bar(m, spot(levels, a, x, z, n, one[1], turn), spot(levels, b, x, z, n, one[0], turn), r, color, brace_n)
            if rungs and k + 1 < len(levels) - 1 and k not in skip and k + 1 not in skip:
                bar(m, spot(levels, b, x, z, n, i, turn), spot(levels, b, x, z, n, j, turn), r, color, brace_n)


def truss(m, p, q, w, h, panels, thick, color, brace, w2=None, h2=None, three=False, braces=None, floor=None, chord=4, ends=None):
    """A lattice beam from p to q, which lie on the middle of its underside. three: with a
    single chord on top, like the boom of a crane. floor: the colour of a walkway in it."""
    p, q = Vector(p), Vector(q)
    along = (q - p).normalized()
    side = along.cross(UP).normalized()
    up = side.cross(along)
    w2, h2, r = w2 or w, h2 or h, braces or thick * .55
    shape = [(-.5, 0), (.5, 0), (0, 1)] if three else [(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)]

    def at(k, i):
        t = k / panels
        wide, high = w + (w2 - w) * t, h + (h2 - h) * t
        return p.lerp(q, t) + side * shape[i][0] * wide + up * shape[i][1] * high
    n = len(shape)
    for i in range(n):
        bar(m, at(0, i), at(panels, i), thick, color, chord, None, ends, ends)
    for k in range(panels):
        for i in range(n):
            j = (i + 1) % n
            if floor and i == 0:
                continue
            a, b = (i, j) if (k + i) % 2 else (j, i)
            bar(m, at(k, a), at(k + 1, b), r, brace)
    if floor:
        loft(m, [[at(k, 0) + up * .2, at(k, 1) + up * .2, at(k, 1) - up * 1.2, at(k, 0) - up * 1.2] for k in (0, panels)], floor, DARK, DARK)
    return lambda t, sideways, height: p.lerp(q, t) + side * sideways + up * height


def bulb(m, x, y, z, r=1.4, color=RED, high=1.25):
    """A lamp seen from all sides."""
    tips = [m.bm.verts.new((x, y + s * r * high, z)) for s in (-1, 1)]
    rim = [m.bm.verts.new((x + a * r, y, z + b * r)) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    m.finish_faces([(m.bm.faces.new((tip, rim[i], rim[(i + 1) % 4])), color, GLOW) for tip in tips for i in range(4)])


def chain(m, points, many, wide, color=RUST):
    """A chain along a line of points: heavy flat links with a dark eye, every other one
    turned a quarter. wide: half as wide as a link."""
    at = [Vector(p) for p in points]
    long = [(b - a).length for a, b in zip(at, at[1:])]

    def along(t):
        t *= sum(long)
        for a, b, l in zip(at, at[1:], long):
            if t <= l:
                break
            t -= l
        return a.lerp(b, min(t / l, 1))
    for i in range(many):
        a, b = along(max(i - .1, 0) / many), along(min(i + 1.1, many) / many)
        way = (b - a).normalized()
        side = way.cross(UP if abs(way.y) < .95 else Vector((1, 0, 0))).normalized()
        other = side.cross(way)
        if i % 2:
            side, other = other, side
        thick = wide * .32
        loft(m, [[p + side * c * wide + other * d * thick for c, d in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b)], color, color, color)
        for s in (-1, 1):
            quad(m, [a.lerp(b, k) + side * c * wide * .42 + other * s * (thick + .12) for c, k in ((-1, .2), (1, .2), (1, .8), (-1, .8))], BLACK, other * s)


def hook(m, x, y, z, high, size=1.0):
    """A hook under a block, on a wire that comes down from `high`. y is its lowest point."""
    s = size
    bar(m, (x, high, z), (x, y + 8 * s, z), .45 * s, STEEL)
    m.box(x, y + 5.4 * s, z, 3 * s, 4 * s, 2.4 * s, YELLOW, top=.7)
    pipe(m, [(x + a * s, y + b * s, z) for a, b in ((0, 5.8), (1.7, 3.5), (1, 1.4), (-1.2, 1.1), (-2.2, 3.4))], .8 * s, RUST, 3, RUST)


def flood(m, at, aim, w, h, color=COLD, body=YELLOW, deep=None):
    """A floodlight: a housing that widens to a flat front of light."""
    at, aim = Vector(at), Vector(aim).normalized()
    deep = deep or min(w, h) * .7
    k = math.sqrt(2)
    loft(m, [round_at(at, aim, w * .3 * k, 4, h * .3 * k), round_at(at + aim * deep, aim, w * .5 * k, 4, h * .5 * k)], body, body, color if color == STEEL else (color, GLOW))


def searchlight(m, x, y, z, turn, size=1.0, color=COLD, body=YELLOW, tip=-.12):
    """The big lamp that the game gives a moving beam: a drum in a fork on a post. Its light
    comes out 7 m above the foot, at size 1."""
    s = size
    aim = Vector((math.cos(turn), tip, math.sin(turn))).normalized()
    side = aim.cross(UP).normalized()
    mid = Vector((x, y + 7 * s, z))
    bar(m, (x, y - .3, z), (x, y + 2.8 * s, z), 1.9 * s, STEEL, 4, 1.4 * s, None, STEEL)
    for k in (-1, 1):
        bar(m, Vector((x, y + 2 * s, z)) + side * k * .8 * s, mid + side * k * 4.1 * s, .8 * s, STEEL, 3, None, None, STEEL)
    loft(m, [round_at(mid - aim * 3.4 * s, aim, 2.0 * s, 8), round_at(mid + aim * 2.4 * s, aim, 3.5 * s, 8), round_at(mid + aim * 3.2 * s, aim, 3.9 * s, 8)], [body, DARK], body, (color, GLOW))


def helipad(m, x, y, z, r, struts=(), lamps=8):
    """A landing deck: a dish with a painted ring and lamps on its rim. struts: where on
    the building below the arms that carry it start."""
    ring = lambda k, at: m.ring(x, z, at, r * k, 8)
    loft(m, [ring(.55, y - 5), ring(1, y - .8), ring(1, y + 1), ring(.72, y + 1.1), ring(.54, y + 1.1)], [STEEL, YELLOW, GREEN, WHITE], DARK, GREEN)
    quad(m, [(x + a * r * .2, y + 1.4, z + b * r * .2) for a, b in ((0, -1), (1, 0), (0, 1), (-1, 0))], YELLOW, UP)
    for i in range(lamps):
        a = math.tau * i / lamps
        k = math.cos(math.pi / 8) * r * .99
        bulb(m, x + math.cos(a) * k, y + 1.6, z + math.sin(a) * k, 1.1, SODIUM if i % 2 else COLD)
    for p in struts:
        way = Vector((p[0] - x, 0, p[2] - z))
        bar(m, p, Vector((x, y - 2.5, z)) + way * .3, 1.3, YELLOW, 4)


def crane(m, x, y, z, turn, reach, rise, high=18.0, paint=YELLOW, brace=None, drop=.5):
    """A deck crane: a pedestal, a cab and a lattice boom with its hook. turn: which way it
    looks (from +x to +z)."""
    out = Vector((math.cos(turn), 0, math.sin(turn)))
    side = Vector((-out.z, 0, out.x))
    loft(m, [m.ring(x, z, y - .5, 3.6, 6), m.ring(x, z, y + high, 3.1, 6), m.ring(x, z, y + high + 3, 5, 6)], [WHITE, YELLOW], None, STEEL)
    at = Vector((x, y + high + 3, z))
    loft(m, [[at + out * a * 5.5 + side * b * 4 + UP * c for a, b in ((-1.3, -1), (.8, -1), (.8, 1), (-1.3, 1))] for c in (-.2, 8)], OXBLOOD, DARK, DECK)
    quad(m, [at + out * 4.9 + side * a * 3.2 + UP * b for a, b in ((-1, 3.5), (1, 3.5), (1, 6.6), (-1, 6.6))], WARM, out, GLOW)
    foot, tip = at + out * 4 + UP * 2, at + out * reach + UP * rise
    truss(m, foot, tip, 5.4, 4.8, max(3, min(5, round((tip - foot).length / 16))), .85, paint, brace or paint, 1.8, 1.6, True, .55, chord=3, ends=paint)
    head = at - out * 5 + UP * 19
    for s in (-1, 1):
        bar(m, at - out * 5 + side * s * 3 + UP * 7, head, .8, STEEL)
    bar(m, head, foot.lerp(tip, .94) + UP * 2, .5, STEEL)
    hook = tip - UP * (tip.y - y) * drop
    bar(m, tip, hook, .5, STEEL)
    m.box(hook.x, hook.y - 4, hook.z, 3.8, 5, 3.8, YELLOW, top=.6)
    bulb(m, tip.x, tip.y + 2.6, tip.z, 1.4)


def boat(m, x, y, z, reach):
    """A closed lifeboat, hung by two arms from the edge of a deck. reach: how far behind it
    the arms stand on the deck, 9 m above its middle."""
    rings = []
    for t, k in ((-1, .3), (-.72, .95), (.72, .95), (1, .3)):
        rings.append([Vector((x + t * 7.5, y + b * (1 if k > .5 else .5), z + a * k * 2.7)) for a, b in ((-.7, -2.6), (.7, -2.6), (1, 0), (.55, 2.6), (-.55, 2.6), (-1, 0))])
    loft(m, rings, lambda i, j: WHITE if i == 1 and j in (2, 4) else BOAT, BOAT, BOAT)
    for s in (-4, 4):
        bar(m, (x + s, y + 8.6, z - reach), (x + s, y + 1.5, z), .9, YELLOW, 3)


def flame(m, at, size, thick, tongues=True):
    """A gas flame bent over by the storm."""
    at = Vector(at)
    across = BLOWS.cross(UP)

    def body(start, long, wide, up, n, twist, wag):
        rings = []
        for i, (t, k) in enumerate(((0, .34), (.13, .8), (.3, 1), (.52, .82), (.76, .5), (1, .04))):
            p = start + BLOWS * long * (.28 * t + .62 * t * t) + UP * long * up * (t - .28 * t * t) + across * wag * long * math.sin(t * 4.5)
            way = (BLOWS * (.28 + 1.24 * t) + UP * up * (1 - .56 * t)).normalized()
            other = way.cross(across).normalized()
            rings.append([p + across * math.cos(a) * wide * k * .85 + other * math.sin(a) * wide * k for j in range(n) for a in [twist * i + math.tau * j / n]])
        loft(m, rings, [(c, GLOW) for c in FLAME], (FLAME[0], GLOW), (FLAME[-1], GLOW))
    body(at, size, thick, .95, 7, .35, .02)
    if tongues:
        body(at + UP * size * .2 + across * thick * .5 + BLOWS * thick * .1, size * .55, thick * .42, 1.35, 4, .3, .05)
        body(at + UP * size * .06 - across * thick * .55 + BLOWS * thick * .5, size * .62, thick * .4, .62, 4, -.3, -.05)


def tetrapod(m, x, y, z, size, turn, color, tilt=(0, 0), hidden=None):
    """A concrete block with four arms, as sea walls are piled from. One arm looks up. hidden:
    an arm that lies against something, and is only a point."""
    spin = Matrix.Rotation(turn, 3, "Y") @ Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Z")
    p = Vector((x, y, z))
    for i in range(4):
        a = math.tau * i / 3
        aim = spin @ (Vector((0, 1, 0)) if i == 3 else Vector((math.cos(a) * .943, -.333, math.sin(a) * .943)))
        wet = p.y + aim.y * size * .3 < TIDE - 3
        if i == hidden:
            rim, tip = [m.bm.verts.new(q) for q in round_at(p, aim, size * .285, 5)], m.bm.verts.new(p + aim * size * .5)
            foot = m.bm.faces.new(rim)
            m.finish_faces([(foot, WEED, PLAIN)] + [(m.bm.faces.new((rim[k], rim[(k + 1) % 5], tip)), WEED, PLAIN) for k in range(5)])
            m.bm.faces.remove(foot)
            continue
        loft(m, [round_at(p, aim, size * .285, 5), round_at(p + aim * size * .68, aim, size * .155, 5)], WEED if wet else color, None, CONCRETE_DARK if wet else SALT)


def crack(m, marks, n, way, x=0, z=0, turn=0.0, color=BLACK):
    """A dark crack down a round wall. marks: (height, radius) of the wall, as it was made
    with m.ring on n sides. way: (height, how many sides round, how wide)."""
    def on(y, a):
        for (y0, r0), (y1, r1) in zip(marks, marks[1:]):
            if y0 <= y <= y1:
                break
        r = r0 + (r1 - r0) * (y - y0) / (y1 - y0) + .35
        i = math.floor(a)
        p, q = (Vector((x + math.cos(t) * r, y, z + math.sin(t) * r)) for t in (turn + math.tau * (i + .5) / n, turn + math.tau * (i + 1.5) / n))
        return p.lerp(q, a - i)
    side = math.tau / n * marks[0][1]
    for (y0, a0, w0), (y1, a1, w1) in zip(way, way[1:]):
        points = [on(y0, a0 - w0 / side / 2), on(y0, a0 + w0 / side / 2), on(y1, a1 + w1 / side / 2), on(y1, a1 - w1 / side / 2)]
        mid = sum(points, Vector()) / 4
        quad(m, points, color, (mid.x - x, 0, mid.z - z))


def drum(m, x, z, r, top, color=CONCRETE, n=7, foot=FOOT, tide=TIDE, cap=STEEL):
    """A thick foot in the water, for what is too thin to stand in the waves."""
    loft(m, [m.ring(x, z, y, k, n) for y, k in ((foot, r * 1.1), (tide, r * 1.03), (tide + 3, r * 1.01), (top, r))], [WEED, SALT, color], WEED, cap)


# --- The landmark ---------------------------------------------------------------
def mega_rig(m):
    """Three platforms joined by bridges: the drilling platform with its derrick in the
    middle, the quarters on the left, the gas plant with the flare on the right."""
    # The middle one stands on four concrete legs.
    for x in (-33, 33):
        for z in (-31, 31):
            leg(m, x, z, 13.5, 57, CONCRETE, 8, 9, collar=CONCRETE_LIT)
    for s in (-1, 1):
        bar(m, (-33, 40, s * 31), (33, 40, s * 31), 3.4, CONCRETE_DARK, 4), bar(m, (s * 33, 40, -31), (s * 33, 40, 31), 3.4, CONCRETE_DARK, 4)
        for x in (-33, 33):
            streaks(m, [(x - 3.4, 51, s * 41, 24), (x + 3.4, 51, s * 41, 15)], (0, 0, s), 2.4)
    # The wells go down between them.
    leg(m, 0, -6, 7, 57, RUST_DARK, 6)
    for x in (-13, 13):
        leg(m, x, 8, 3, 57, YELLOW if x > 0 else WHITE, 5)
    m.box(0, 27, 0, 40, 4, 34, STEEL)
    slab(m, 0, 56, 0, 104, 8, 98)
    # A storey open to the wind, lit from inside.
    house(m, 0, 63.5, 0, 82, 76, [(15, ("c4731c", SOFT))])
    for x in (-48, -24, 0, 24, 48):
        for s in (-1, 1):
            bar(m, (x, 63, s * 45), (x, 79, s * 45), 2.0, OXBLOOD, 4)
    for z in (-15, 15):
        for s in (-1, 1):
            bar(m, (s * 48, 63, z), (s * 48, 79, z), 2.0, OXBLOOD, 4)
    for s in (-1, 1):
        bar(m, (-46, 71, s * 41.5), (46, 71, s * 41.5), 2.6, YELLOW if s > 0 else WHITE, 6, None, YELLOW, YELLOW)
    slab(m, 0, 78, 0, 110, 8, 104, side=OXBLOOD)
    for x in (-36, 0, 36):
        for z in (-42, 42):
            under_light(m, x, 56, z, 12, 5)
    for s in (-1, 1):
        for x, w, deep in ((-49, 17, (3.4, 6, 4.4)), (-14, 12, (5.8, 2.6, 4.6)), (27, 20, (3, 5.4, 6))):
            patch(m, (x, s * 52), (x + w, s * 52), 84.2, deep, (0, 0, s), slope=.16)
    # The derrick, on its clad foot with the lit doors.
    top = 86.0
    loft(m, [rect(0, top - .5, -6, 50, 50), rect(0, top + 12, -6, 47, 47), rect(0, top + 18, -6, 45.5, 45.5), rect(0, top + 32, -6, 42, 42)], [OXBLOOD, WHITE, OXBLOOD], None, DECK)
    for s in (-1, 1):
        for sideways in (False, True):
            points = [(a, b, s * (25.4 - (b - top) * .125)) for a, b in ((-11, top + 1), (11, top + 1), (11, top + 11), (-11, top + 11))]
            quad(m, [(c, b, a - 6) if sideways else (a, b, c - 6) for a, b, c in points], SODIUM, (s, 0, 0) if sideways else (0, 0, s), GLOW)
    levels = [(y, 19 - (y - 116) / 186 * 14.5) for y in (116, 147, 177, 205, 231, 256, 280, 302)]
    lattice(m, 0, -6, levels, 1.8, [(116, YELLOW), (177, WHITE), (231, OXBLOOD), (280, WHITE)], lambda y: YELLOW if y < 177 else WHITE if y < 231 else OXBLOOD if y < 280 else WHITE, 1.0, cross=True)
    slab(m, 0, 203, -6, 35, 4, 35)
    m.box(0, 300, -6, 17, 9, 17, YELLOW)
    bar(m, (0, 308, -6), (0, 330, -6), 1.4, STEEL, 4, .8)
    bulb(m, 0, 332, -6, 3.2)
    for i, y in enumerate((177, 231, 256, 280)):
        for k in ((0, 2) if i % 2 else (1, 3)):
            p = spot(levels, y, 0, -6, 4, k, 0)
            bulb(m, p.x * 1.08, y, -6 + (p.z + 6) * 1.08, 2.0, COLD)
    # The block that carries the drill, on its line.
    bar(m, (0, 178, -6), (0, 301, -6), .9, STEEL)
    m.box(0, 160, -6, 10, 19, 8, YELLOW)
    bar(m, (0, 117, -6), (0, 161, -6), 1.3, WHITE, 4)
    # What stands round it on the deck.
    house(m, -38, top, 32, 28, 34, [(5, OXBLOOD), (15, WHITE), (2.5, YELLOW)])
    panes(m, -38, top + 7, 32, 28, 34, "swe", (4, 4), 2, (4.2, 3.4), 6.6)
    house(m, -39, top, -32, 26, 34, [(26, RUST), (3, RUST_DARK)])
    house(m, 38, top, -34, 28, 28, [(18, OXBLOOD), (3, WHITE)])
    for z in (-42, -34, -26):
        loft(m, [m.ring(38, z, y, 2.8, 5) for y in (top + 20, top + 34, top + 42)], [WHITE, BLACK], None, BLACK)
    for i, (x, y) in enumerate(((17, 2.2), (22, 2.2), (27, 2.2), (19.5, 6), (24.5, 6))):
        bar(m, (x, top + y, 24), (x, top + y, 50), 2.4, (WHITE, RUST, WHITE, YELLOW, WHITE)[i], 6, None, DARK, DARK)
    crane(m, 46, top, 42, .5, 78, 62, 20)
    crane(m, -47, top, -46, 3.7, 62, 40, 30, OXBLOOD, drop=.35)
    searchlight(m, 3, top, 45, math.pi / 2, 1.1)
    searchlight(m, 10, 207, 7, 1.2, 1.1)

    # The quarters, on four steel legs.
    bx, bz = -150.0, 8.0
    for x in (-30, 30):
        for z in (-24, 24):
            leg(m, bx + x, bz + z, 6.5, 51, YELLOW, 7, 5.5, (x * .25, z * .25), OXBLOOD)
    for s in (-1, 1):
        for a in (-1, 1):
            bar(m, (bx - a * 34, 16, bz + s * 27), (bx + a * 31, 44, bz + s * 25), 1.9, OXBLOOD, 4)
            bar(m, (bx + s * 34, 16, bz - a * 27), (bx + s * 31, 44, bz + a * 25), 1.9, OXBLOOD, 4)
    slab(m, bx, 50, bz, 90, 8, 74)
    for x in (-26, 26):
        under_light(m, bx + x, 50, bz, 5, 40)
    house(m, bx, 58, bz, 68, 50, [(5, OXBLOOD), (38, WHITE), (3, YELLOW)])
    panes(m, bx, 65, bz, 68, 50, "snew", (7, 5), 4, (5.8, 4.4), 9, WARM, .78)
    # Its paint has gone at the corners.
    for s, x, deep in ((1, -1, (33, 14)), (1, 1, (11, 24)), (-1, -1, (20, 9)), (-1, 1, (12, 30))):
        patch(m, (bx + min(x * 34, x * 30.6), bz + s * 25), (bx + max(x * 34, x * 30.6), bz + s * 25), 101, deep, (0, 0, s))
        patch(m, (bx + x * 34, bz + s * 25), (bx + x * 34, bz + s * 21.9), 101, (deep[0] * .8, deep[1]) if x == -1 else (deep[1] * .8, deep[0]), (x, 0, 0))
    for s in (-1, 1):
        for x, w, deep in ((-42, 15, (4, 5.6, 2.4)), (12, 22, (2.6, 5.4, 3.6))):
            patch(m, (bx + x, bz + s * 37), (bx + x + w, bz + s * 37), 56.2, deep, (0, 0, s), slope=.16)
    house(m, bx + 16, 104, bz - 8, 32, 30, [(18, OXBLOOD), (9, WHITE), (2.5, YELLOW)])
    panes(m, bx + 16, 123.5, bz - 8, 32, 30, "snew", 1, 1, (26, 5.5), 1, COLD, 1)
    lattice(m, bx + 20, bz - 12, [(133, 3.6), (147, 2.7), (160, 1.9), (172, 1)], .8, [(133, WHITE), (160, OXBLOOD)], WHITE, .5, 3, chord=3, rungs=False)
    bulb(m, bx + 20, 174, bz - 12, 2.2)
    m.rock(bx + 6, 138.5, bz, 5.5, 5.5, 5.5, WHITE, None, 1, 0)
    helipad(m, bx - 26, 121, bz + 22, 27, [(bx - 34, 104, bz - 2), (bx + 2, 104, bz + 24), (bx - 33, 78, bz + 25)])
    for x in (-28, 0, 28):
        boat(m, bx + x, 48, bz + 43, 7)
    searchlight(m, bx - 38, 58, bz - 30, 3.6, 1.1)

    # The gas plant, on a steel jacket.
    cx, cz = 148.0, -8.0
    lattice(m, cx, cz, [(FOOT, 42), (16, 37.3), (50, 33)], 3.6, [(FOOT, WEED), (TIDE, SALT), (TIDE + 3, OXBLOOD), (40, YELLOW)], OXBLOOD, 2.0, cross=True, brace_n=4, skip=(0,), foot=WEED)
    slab(m, cx, 48, cz, 88, 7, 78)
    for x in (-24, 24):
        under_light(m, cx + x, 48, cz, 5, 40)
    for x in (-40, -14, 14, 40):
        for s in (-1, 1):
            bar(m, (cx + x, 54, cz + s * 35), (cx + x, 72, cz + s * 35), 1.8, YELLOW, 4)
    house(m, cx, 54.5, cz - 4, 58, 44, [(17, ("c4731c", SOFT))])
    for y, z, color in ((58.5, 25, WHITE), (65.8, 25, RUST), (62, 31.5, YELLOW)):
        bar(m, (cx - 40, y, cz + z), (cx + 40, y, cz + z), 3.0, color, 6, None, color, color)
    slab(m, cx, 71, cz, 92, 7, 82, side=OXBLOOD)
    for x, z, h in ((-30, 24, 44), (-13, 26, 56), (4, 25, 38)):
        loft(m, [m.ring(cx + x, cz + z, y, r, 7) for r, y in ((6.5, 77.5), (6.5, 80 + h * .4), (6.5, 84 + h * .4), (6.5, 78 + h), (2.5, 83 + h))], [WHITE, RUST, WHITE, WHITE], None, YELLOW)
    pipe(m, [(cx - 30, 125, cz + 24), (cx - 30, 131, cz + 24), (cx - 13, 137, cz + 26)], 1.8, YELLOW, 4)
    house(m, cx - 20, 78, cz - 20, 42, 32, [(6, OXBLOOD), (20, RUST), (3, YELLOW)])
    panes(m, cx - 20, 86, cz - 20, 42, 32, "nsw", (4, 3), 2, (5, 4), 8, SODIUM)
    house(m, cx + 22, 78, cz - 14, 28, 38, [(14, WHITE), (3, OXBLOOD)])
    helipad(m, cx - 20, 116, cz - 24, 20, [(cx - 38, 106, cz - 8), (cx - 2, 106, cz - 8), (cx - 20, 106, cz - 35)])
    # The flare on its boom.
    foot, tip = Vector((cx + 36, 80, cz + 22)), Vector((cx + 68, 186, cz + 50))
    truss(m, foot, tip, 13, 11, 5, 1.7, YELLOW, OXBLOOD, 5, 4.5, True, 1.1, ends=YELLOW)
    bar(m, foot + Vector((-3, 0, 2)), tip + Vector((0, 4, 0)), 1.6, WHITE, 4)
    loft(m, [m.ring(tip.x, tip.z, y, r, 6) for r, y in ((2.6, 186), (4.6, 193), (4.6, 197))], BLACK, STEEL, BLACK)
    flame(m, (tip.x, 194, tip.z), 78, 13)

    # The bridges.
    for a, b in (((-51, 65, 2), (-107, 59, 8)), ((51, 65, -4), (106, 56, -8))):
        at = truss(m, a, b, 12, 13, 4, 1.5, RUST, YELLOW, floor=STEEL, braces=.9)
        bar(m, at(0, 0, -3), at(1, 0, -3), 2.2, WHITE, 5)
        for s in (-1, 1):
            bar(m, at(.04, s * 6, 14.6), at(.96, s * 6, 14.6), .9, (SODIUM, GLOW), 3, None, (SODIUM, GLOW), (SODIUM, GLOW))


# --- In the middle ----------------------------------------------------------------
def jackup_rig(m):
    """A rig that has lifted itself out of the sea on three lattice legs."""
    turns = [math.radians(d) for d in (90, 210, 330)]
    levels = [(y, 5.4) for y in (12, 49, 71, 104, 137, 170)]
    for turn in turns:
        x, z = math.cos(turn) * 41, math.sin(turn) * 41
        drum(m, x, z, 12.6, 15, YELLOW, 6)
        lattice(m, x, z, levels, 1.8, [(13, YELLOW), (71, WHITE), (104, OXBLOOD), (137, WHITE)],
            lambda y: OXBLOOD if 104 < y < 137 else WHITE if y > 70 else YELLOW, 1.1, 3, turn + math.pi / 3, cross=True, rungs=False, skip=(1,), chord=3)
        loft(m, [m.ring(x, z, y, 13, 3, turn + math.pi / 3) for y in (168.6, 171.4)], YELLOW, DARK, STEEL)
        loft(m, [m.ring(x, z, y, 8.2, 6, turn) for y in (60, 75)], YELLOW, None, OXBLOOD)
        p = spot(levels, 170, x, z, 3, 0, turn + math.pi / 3)
        bulb(m, p.x, 172.4, p.z, 2.4)

    def hull(y, k):
        out = []
        for turn in turns:
            c, s = math.cos(turn), math.sin(turn)
            for t in (-17, 17):
                out.append(Vector((c * 57 * k - s * t * k, y, s * 57 * k + c * t * k)))
        return out
    loft(m, [hull(45, .9), hull(49, 1), hull(58, 1), hull(61, 1)], [STEEL, OXBLOOD, YELLOW], DARK, DECK)
    under_light(m, 0, 45, 0, 26, 8), under_light(m, 0, 45, 16, 8, 14)
    # Quarters with a landing deck, and the drill on its own floor in the middle.
    house(m, -4, 61, 10, 32, 22, [(4, OXBLOOD), (17, WHITE), (2, YELLOW)])
    panes(m, -4, 67, 10, 32, 22, "snew", (4, 2), 2, (4.8, 3.8), 7.5)
    helipad(m, -35, 88, 22, 18, [(-18, 80, 16), (-18, 66, 20)], 4)
    house(m, 4, 61, -19, 26, 24, [(3, OXBLOOD), (5, WHITE), (1.5, YELLOW)])
    lattice(m, 4, -19, [(70.5, 10.5), (100, 6.9), (128, 3.4)], 1.4, [(70.5, YELLOW), (100, WHITE)], lambda y: YELLOW if y < 100 else WHITE, .85, cross=True, rungs=False)
    m.box(4, 127, -19, 9, 5, 9, YELLOW), bulb(m, 4, 134, -19, 1.8)
    house(m, 24, 61, 6, 18, 24, [(12, RUST), (2, WHITE)])
    searchlight(m, 2, 84, 12, 1.3, 1.0)


def flare_tower(m):
    """A tower that burns off gas, alone in the sea."""
    for x in (-19, 19):
        for z in (-19, 19):
            leg(m, x, z, 5.2, 42, RUST, 6, 4, (x * .5, z * .5), YELLOW)
    for s in (-1, 1):
        for a in (-1, 1):
            bar(m, (-a * 24.5, 16, s * 24.5), (a * 20, 38, s * 20), 1.7, RUST_DARK, 4), bar(m, (s * 24.5, 16, -a * 24.5), (s * 20, 38, a * 20), 1.7, RUST_DARK, 4)
    slab(m, 0, 41, 0, 52, 6, 52), under_light(m, 0, 41, 14, 24, 5), under_light(m, 0, 41, -14, 24, 5)
    leg(m, 0, 0, 3.6, 42, WHITE, 6)
    levels = [(47, 15), (67, 11.8), (86, 8.7), (104, 5.9), (123, 2.9)]
    lattice(m, 0, 0, levels, 1.7, [(47, OXBLOOD), (67, WHITE), (86, OXBLOOD), (104, WHITE)], lambda y: OXBLOOD if y < 67 or 86 < y < 104 else WHITE, .95, cross=True, rungs=False)
    bar(m, (0, 46, 0), (0, 124, 0), 2.0, YELLOW, 5)
    slab(m, 0, 84, 0, 25, 3, 25, lip=1.4)
    # The burner, black with soot, with a skirt that keeps the heat off the tower.
    loft(m, [m.ring(0, 0, y, r, 7) for r, y in ((2.6, 119), (8, 124), (8, 126), (3.2, 127.5), (3.4, 135), (5, 141))], [DARK, YELLOW, DARK, RUST_DARK, BLACK], DARK, BLACK)
    flame(m, (0, 138, 0), 72, 12)
    house(m, 13, 47, 12, 16, 14, [(8, WHITE), (2, YELLOW)])
    panes(m, 13, 49.5, 12, 16, 14, "se", 2, 1, (4.4, 3.6), 1, lit=1)
    loft(m, [m.ring(-15, 14, y, r, 7) for r, y in ((4.4, 46.5), (4.4, 57), (1.5, 60))], [OXBLOOD, WHITE], None, WHITE)
    for x, z in ((-25, 25), (25, -25)):
        bulb(m, x, 49.5, z, 1.8)


def tank_platform(m):
    """A low, broad platform with four round tanks."""
    for x in (-50, 0, 50):
        for z in (-32, 32):
            leg(m, x, z, 7.4, 45, CONCRETE, 6, 6.2, collar=OXBLOOD)
    for s in (-1, 1):
        for a in (-50, 0):
            bar(m, (a, 16, s * 32), (a + 50, 41, s * 32), 2.0, OXBLOOD, 4), bar(m, (a + 50, 16, s * 32), (a, 41, s * 32), 2.0, OXBLOOD, 4)
    slab(m, 0, 44, 0, 136, 9, 92, side=OXBLOOD)
    for s in (-1, 1):
        for x, w, deep in ((-64, 18, (3, 6, 4)), (-20, 13, (5.6, 2.6, 4.4)), (24, 24, (3, 4.6, 6.4))):
            patch(m, (x * s, 46 * s), ((x + w) * s, 46 * s), 51.2, deep, (0, 0, s), slope=.14)
    for x in (-25, 25):
        under_light(m, x, 44, 0, 6, 46)
    for x, z, h, band in ((-44, -22, 34, OXBLOOD), (-2, -22, 34, OXBLOOD), (-44, 22, 28, RUST), (-2, 22, 28, RUST)):
        rows = ((19, 52.5), (19, 57), (19, 57 + h * .62), (19, 62 + h * .62), (19, 53 + h), (4, 59 + h))
        loft(m, [m.ring(x, z, y, r, 10) for r, y in rows], [SALT, WHITE, band, WHITE, DECK], None, YELLOW)
        bulb(m, x, 61.5 + h, z, 1.8, SODIUM)
        # What has run down from the band, on the sides of the ring's flat faces.
        for i in (1, 3, 5, 7, 9):
            a = math.tau * i / 10
            r = 19 * math.cos(math.pi / 10)
            streaks(m, [(x + math.cos(a) * r, 57 + h * .62, z + math.sin(a) * r, 7 + i % 3 * 3)], (math.cos(a), 0, math.sin(a)), 3, band)
    # Pipes from the tanks to the arm that fills the ships.
    bar(m, (-62, 57, 0), (34, 57, 0), 2.8, YELLOW, 6, None, YELLOW, YELLOW)
    pipe(m, [(-62, 63.5, 0), (32, 63.5, 0), (38, 60, 8), (52, 56, 28)], 2.3, WHITE, 5, WHITE)
    pipe(m, [(54, 52, 30), (54, 88, 30), (62, 97, 30), (94, 97, 30), (101, 90, 30), (101, 50, 30)], 2.7, [RUST, RUST, YELLOW, BLACK, BLACK], 6, YELLOW)
    m.box(101, 44, 30, 7, 7, 7, YELLOW, top=.8)
    bar(m, (38, 52, 30), (61, 96, 30), 1.4, STEEL, 4), bar(m, (55, 74, 30), (84, 96, 30), 1.4, STEEL, 4)
    house(m, 47, 53, -22, 28, 34, [(5, OXBLOOD), (17, WHITE), (2.5, YELLOW)])
    panes(m, 47, 60, -22, 28, 34, "nsew", (3, 4), 2, (5, 4), 7.5)
    searchlight(m, 47, 77.5, -28, -.5, 1.1)
    lattice(m, 40, 38, [(52, 2.8), (68, 2.3), (84, 1.9), (102, 1.4)], .8, [(52, YELLOW), (84, WHITE)], YELLOW, .5, 3, chord=3, rungs=False)
    flood(m, (40, 104, 38), (-.75, -.45, -.4), 10, 6)
    bulb(m, 40, 109, 38, 1.6)


def linked_decks(m):
    """Two small platforms with a long truss bridge between them: wells on the left, the
    crew on the right."""
    lx, rx = -72.0, 70.0
    # The wells: one deck above the other on four legs.
    for x in (-17, 17):
        for z in (-17, 17):
            leg(m, lx + x, z, 4.8, 68, OXBLOOD, 6, 3.8, (x * .35, z * .35))
    for s in (-1, 1):
        bar(m, (lx - s * 21.5, 16, s * 21), (lx + s * 18, 41, s * 18), 1.8, RUST, 4), bar(m, (lx + s * 21.5, 16, s * 21), (lx + s * 18, 41, -s * 18), 1.8, RUST, 4)
    for x in (-6, 6):
        leg(m, lx + x, 0, 3.2, 46, YELLOW if x > 0 else WHITE, 5)
    slab(m, lx, 45, 0, 52, 6, 50), slab(m, lx, 66, 0, 48, 6, 46, side=OXBLOOD)
    under_light(m, lx, 45, 0, 28, 6)
    house(m, lx, 50.5, 0, 26, 26, [(16, ("c4731c", SOFT))])
    # Gates in the lit storey.
    for x in (-6, 6):
        for s in (-1, 1):
            quad(m, [(lx + x + a * 3.6, b, s * 13.4) for a, b in ((-1, 51), (1, 51), (1, 62), (-1, 62))], RUST_DARK, (0, 0, s))
    for x in (-10, 0, 10):
        loft(m, [m.ring(lx + x, -10, y, r, 6) for r, y in ((3.4, 71.5), (4.8, 79), (4.8, 82), (2.4, 90))], [RUST, YELLOW, WHITE], None, OXBLOOD)
    house(m, lx - 12, 72, 13, 18, 16, [(9, WHITE), (2, OXBLOOD)])
    panes(m, lx - 12, 74.5, 13, 18, 16, "sw", 2, 1, (4.8, 4), 1, lit=1)
    crane(m, lx + 14, 72, 14, 2.4, 46, 42, 13, drop=.62)
    # The crew: taller, on a jacket.
    lattice(m, rx, 0, [(FOOT, 27), (16, 22.8), (50, 18.5)], 3.2, [(FOOT, WEED), (TIDE, SALT), (TIDE + 3, YELLOW)], RUST, 1.7, cross=True, brace_n=4, skip=(0,), foot=WEED)
    slab(m, rx, 48, 0, 56, 7, 52, side=OXBLOOD), under_light(m, rx, 48, 0, 28, 6)
    house(m, rx + 4, 55, -2, 38, 34, [(4, OXBLOOD), (24, WHITE), (2.5, YELLOW)])
    panes(m, rx + 4, 61, -2, 38, 34, "snew", (4, 4), 3, (5.2, 4), 7.4)
    helipad(m, rx + 14, 98, 6, 20, [(rx - 6, 85, 10), (rx + 20, 85, 12), (rx + 16, 85, -14)], 4)
    house(m, rx - 6, 85, -8, 14, 16, [(9, OXBLOOD), (2, YELLOW)])
    bar(m, (rx - 8, 96, -10), (rx - 8, 118, -10), 1.1, WHITE, 4, .6), bulb(m, rx - 8, 120, -10, 1.8)
    searchlight(m, rx - 21, 55, 19, 2.2, 1.0)
    boat(m, rx + 6, 46, 31, 7)
    # The bridge, a little uphill.
    at = truss(m, (lx + 23, 52.6, 0), (rx - 26, 56.6, 0), 9, 11, 6, 1.4, YELLOW, RUST, floor=STEEL, braces=.85, ends=YELLOW)
    for t in (0, 1):
        for s in (-1, 1):
            bar(m, at(t, s * 4.5, 0), at(t, s * 4.5, 11), 1.2, YELLOW)
    bar(m, at(0, 0, -2.6), at(1, 0, -2.6), 2, WHITE, 5)
    for i in range(5):
        p = at((i + .5) / 5, 4.5, 13.2)
        bulb(m, p.x, p.y, p.z, 1.6, SODIUM)


def gravity_base(m):
    """A cluster of concrete cells that sits on the sea floor by its own weight. One of its
    two towers has snapped, the other leans, and a corner of its deck still hangs on."""
    cells = [(0, 0)] + [(math.cos(a) * 35, math.sin(a) * 35) for a in [math.tau * i / 6 + .26 for i in range(6)]]
    highs = (27, 24, 21, 25, 18, 23, 26)
    for i, ((x, z), h) in enumerate(zip(cells, highs)):
        r = 19.5
        if i == 4:
            # This one has been knocked open by the sea.
            rim = [m.rng.uniform(9, 20) for _ in range(9)]
            outer, inner = m.ring(x, z, 0, r, 9), m.ring(x, z, 0, r * .74, 9)
            loft(m, [[Vector((p.x, FOOT, p.z)) for p in outer], [Vector((p.x, 8, p.z)) for p in outer], [Vector((p.x, y, p.z)) for p, y in zip(outer, rim)], [Vector((p.x, y - 1, p.z)) for p, y in zip(inner, rim)], [Vector((p.x, 3, p.z)) for p in inner]],
                [WEED, CONCRETE, SALT, CONCRETE_DARK], WEED, DARK)
            continue
        loft(m, [m.ring(x, z, y, k, 9) for k, y in ((r, FOOT), (r, TIDE), (r, TIDE + 2.5), (r, h), (r * .72, h + 5))], [WEED, SALT, CONCRETE if i % 2 else CONCRETE_DARK, CONCRETE_LIT], WEED, CONCRETE)
        if i:
            # Cracked on the side that faces the sea.
            face = math.atan2(z, x) / math.tau * 9 - .5
            crack(m, [(FOOT, r), (h, r)], 9, [(h - .2, face + .3, 5), (h - 6, face + .02, 2.6), (h - 10, face + .24, 1.8), (6, face + .08, .8)], x, z)
    # The leaning tower.
    start = len(m.bm.verts)
    n, marks = 9, [(-14, 16), (24, 14), (27, 13.8), (76, 10.6), (80, 10.4), (108, 9.4), (122, 10.8)]
    rings = [m.ring(0, 0, y, r, n) for y, r in marks]
    rings[-1] = [Vector((p.x, p.y + (0, 3, -5, -9, -2, 4, 6, 1, -3)[j], p.z)) for j, p in enumerate(rings[-1])]
    loft(m, rings, [CONCRETE_DARK, SALT, CONCRETE, SALT, CONCRETE, CONCRETE_LIT], None, DARK)
    # Two cracks run down it, thinner at both ends.
    way = [(105, 0, .6), (95, .4, 3), (85, .08, 4.6), (72, .66, 5), (60, .3, 5.6), (48, .9, 4.6), (38, .55, 3), (28, .8, .6)]
    crack(m, marks, n, [(y, 1.6 + a, w) for y, a, w in way]), crack(m, marks, n, [(y - 4, 6.2 - a, w * .8) for y, a, w in way[:-1]])
    for a, w, low in ((.5, 5, 74), (3.5, 4, 84), (5, 5, 66)):
        crack(m, marks, n, [(107.5, a, w), (low + 14, a, w * .7), (low, a, .5)], color=RUST)
    # What is left of its deck, and a lamp that somebody keeps alight.
    slab(m, 9, 108, 0, 46, 6, 38, side=OXBLOOD, under=RUST_DARK)
    house(m, 19, 114, -5, 20, 22, [(4, OXBLOOD), (10, RUST), (2, YELLOW)])
    panes(m, 19, 119.5, -5, 20, 22, "sen", 2, 1, (5.4, 4.8), 1, WARM, 1)
    for z, y in ((-12, 86), (12, 82)):
        bar(m, (27, 109, z), (9, y, z * .4), 1.8, RUST, 4)
    pipe(m, [(-5, 117, 9), (-5, 134, 9), (-12, 141, 11)], 1.7, RUST_DARK, 5, BLACK)
    bar(m, (-3, 117, -7), (-6, 131, -8), 1.3, RUST, 4, None, None, BLACK)
    searchlight(m, 26, 114, 12, .6, 1.0)
    moved(m, start, Matrix.Translation((-14, 0, -6)) @ Matrix.Rotation(math.radians(-12), 4, "Z") @ Matrix.Rotation(math.radians(4), 4, "X"))
    # The other one is a stump with its rods bare.
    x, z = 27, 12
    stump = [m.ring(x, z, y, r, 8) for y, r in ((10, 12), (34, 11), (37.5, 10.9), (50, 10.3))]
    stump[-1] = [Vector((p.x, p.y + (6, -4, -9, 2, 9, 12, 4, -2)[j], p.z)) for j, p in enumerate(stump[-1])]
    loft(m, stump, [CONCRETE, SALT, CONCRETE_LIT], None, DARK)
    for j in (0, 3, 5, 6):
        p = stump[-1][j]
        bar(m, (p.x * .97 + x * .03, p.y - 3, p.z * .97 + z * .03), (p.x + (p.x - x) * .35, p.y + 9, p.z + (p.z - z) * .35), .9, RUST, 3, .6, None, RUST)


def crane_barge(m):
    """A barge with a great crane on it, laying the blocks of a sea wall."""
    start = len(m.bm.verts)

    def deck(y, k, long):
        return [Vector((x * long, y, z * k)) for x, z in ((-66, -20), (54, -20), (66, -12), (66, 12), (54, 20), (-66, 20))]
    loft(m, [deck(FOOT, .8, .86), deck(3, 1, .96), deck(6, 1, .975), deck(14, 1.02, 1), deck(17, 1.02, 1.01)], [WEED, SALT, OXBLOOD, YELLOW], WEED, DECK)
    for s in (-1, 1):
        for x, w, deep in ((-62, 17, (3.6, 6.6, 4)), (-19, 14, (6.8, 3, 5)), (22, 24, (3, 5.2, 7))):
            patch(m, (x, s * 20.2), (x + w, s * 20.2), 14, deep, (0, 0, s))
    # The wheelhouse at the back.
    house(m, -48, 17, 0, 26, 30, [(4, OXBLOOD), (14, WHITE), (2, YELLOW)])
    panes(m, -48, 22.5, 0, 26, 30, "snew", (3, 4), 2, (5, 3.6), 6.4)
    house(m, -44, 37, 0, 17, 24, [(3, WHITE), (6, OXBLOOD), (2, YELLOW)])
    panes(m, -44, 40.6, 0, 17, 24, "snew", 1, 1, (13, 4.2), 1, COLD, 1)
    loft(m, [m.ring(-56.5, -8, y, 3.2, 6) for y in (36.5, 48, 53)], [RUST, BLACK], None, BLACK)
    bar(m, (-46, 47, 0), (-46, 67, 0), 1, WHITE, 4, .6), bulb(m, -46, 69, 0, 1.8)
    # The winch house, the two booms that meet at the top, and their stays.
    house(m, -14, 17, 0, 20, 24, [(10, RUST), (2.5, YELLOW)])
    tip = Vector((74, 122, 0))
    for s in (-1, 1):
        truss(m, (27, 14, s * 15), tip + Vector((0, 0, s * 2.5)), 8, 7, 7, 1.35, YELLOW, OXBLOOD, 3, 2.6, True, .8, chord=3)
        bar(m, (-24, 16, s * 13), (-6, 78, s * 3), 1.7, OXBLOOD, 4)
        bar(m, (8, 16, s * 13), (-6, 78, s * 3), 1.7, OXBLOOD, 4)
        bar(m, (-6, 77, s * 3), tip + Vector((-2, 2, s * 2)), .7, STEEL)
        bar(m, (-62, 16, s * 16), (-6, 78, s * 3), .8, STEEL)
    m.box(-6, 75, 0, 7, 6, 12, YELLOW)
    m.box(tip.x, tip.y - 2, 0, 9, 7, 13, WHITE), bulb(m, tip.x, tip.y + 8, 0, 2.2)
    for s in (-2.6, 2.6):
        bar(m, tip + Vector((s, 0, 0)), (74 + s, 72, 0), .6, STEEL)
    m.box(74, 64, 0, 10, 10, 8, YELLOW, top=.8)
    bar(m, (74, 65, 0), (74, 55, 0), 1.0, STEEL)
    tetrapod(m, 74, 45, 0, 19, .4, CONCRETE_LIT)
    # The next ones wait on the deck.
    for x, turn in ((13, .5), (46, 1.6)):
        tetrapod(m, x, 23.5, 0, 17, turn, CONCRETE_LIT)
    searchlight(m, -30, 17, 15, 1.1, 1.0)
    flood(m, (-2, 68, 0), (.8, -.6, 0), 10, 6)
    # A wave lifts its bow.
    moved(m, start, Matrix.Rotation(math.radians(4), 4, "Z") @ Matrix.Rotation(math.radians(-4), 4, "X"))


def capsized_rig(m):
    """A platform the sea has turned over: its deck lies half under water and its legs
    stand in the air."""
    start = len(m.bm.verts)
    # Built with its underside up, y = 0 in the middle of the deck.
    slab(m, 0, -9, 0, 96, 18, 74, side=OXBLOOD, top=RUST_DARK, lip=4)
    for s in (-1, 1):
        for x in (-30, -10, 10, 30):
            quad(m, [(x + a * 7, b, s * 37.2) for a, b in ((-1, -5), (1, -5), (1, 2.5), (-1, 2.5))], OXBLOOD_DARK, (0, 0, s))
        streaks(m, [(x, 5, s * 36.9, h) for x, h in ((-20, 10), (0, 7), (20, 10), (41, 7))], (0, 0, s), 2.8)
    # Beams and pipes that used to be out of sight.
    for x in (-32, 0, 32):
        m.box(x, 8.5, 0, 5, 5, 70, STEEL)
    bar(m, (-44, 13, -14), (44, 13, -14), 3, YELLOW, 6, None, DARK, DARK), pipe(m, [(-44, 13, 12), (12, 13, 12), (20, 13, 22), (20, 13, 34)], 2.6, WHITE, 6, DARK)
    # The legs, with the weed at what used to be their feet. One has broken off short.
    for a, b, h in ((-1, -1, 92), (1, -1, 84), (-1, 1, 88), (1, 1, 46)):
        x, z = a * 34, b * 25
        marks = [(8.5, OXBLOOD), (22, RUST), (52, SALT), (56, WEED), (h, None)] if h > 50 else [(8.5, OXBLOOD), (22, RUST), (h, None)]
        rings = [m.ring(x + a * y * .07, z + b * y * .07, y, 6.6, 8) for y, c in marks]
        if h < 50:
            rings[-1] = [Vector((p.x, p.y + (5, -3, -8, 1, 7, 9, 2, -4)[j], p.z)) for j, p in enumerate(rings[-1])]
        loft(m, rings, [c for y, c in marks[:-1]], None, DARK)
        if h > 50:
            m.lathe([(9.4, h - 2), (9.4, h + 5)], 8, CONCRETE, x + a * h * .07, z + b * h * .07, cap_color=WEED)

    def on(a, b, y):
        return Vector((a * (34 + y * .07), y, b * (25 + y * .07)))
    for a, b in (((-1, -1), (1, -1)), ((-1, 1), (-1, -1))):
        bar(m, on(*a, 16), on(*b, 46), 2.1, YELLOW, 4), bar(m, on(*b, 16), on(*a, 46), 2.1, YELLOW, 4)
        bar(m, on(*a, 48), on(*b, 48), 2.1, YELLOW, 4)
    bar(m, on(-1, 1, 16), on(1, 1, 38), 2.1, YELLOW, 4)
    bar(m, on(-1, 1, 48), on(-1, 1, 48).lerp(on(1, 1, 48), .5) + Vector((0, -10, 0)), 2.1, YELLOW, 4, None, None, DARK)
    # The quarters hang below, half drowned. One room still has light.
    house(m, -22, -33, 20, 38, 26, [(17, WHITE), (3, OXBLOOD), (5, WHITE)], under=DECK)
    panes(m, -22, -23, 20, 38, 26, "sw", (4, 3), 1, (5.4, 4.6), 7, WARM, .45)
    bulb(m, -34 - 92 * .07, 100, -25 - 92 * .07, 2.6)
    moved(m, start, Matrix.Translation((0, 15, 0)) @ Matrix.Rotation(math.radians(-19), 4, "Z") @ Matrix.Rotation(math.radians(13), 4, "X"))
    # The boom of its crane sticks out of the sea beside it, with the hook still on.
    tip = Vector((90, 40, 54))
    truss(m, (52, -20, 34), tip, 8, 7, 4, 1.5, YELLOW, OXBLOOD, 3, 2.6, True, 1.0, chord=3, ends=YELLOW)
    m.box(tip.x, 38, tip.z, 5, 4.6, 5, WHITE)
    hook(m, tip.x + .5, 16, tip.z, 39, 1.5)


def mooring_buoy(m):
    """A buoy as large as a house, for ships to tie up to, with a lamp in its cage."""
    loft(m, [m.ring(0, 0, y, r, 8) for r, y in ((10, -20), (13, 4), (13, 7), (13, 12), (11, 15))], [WEED, SALT, OXBLOOD, YELLOW], WEED, DECK)
    levels = [(14, 6.9), (24, 5.1), (33, 3.4)]
    lattice(m, 0, 0, levels, 1.1, [(14, YELLOW), (24, WHITE)], lambda y: YELLOW if y < 24 else WHITE, .7)
    loft(m, [m.ring(0, 0, y, 7.4, 6) for y in (32.3, 34.5)], OXBLOOD, DARK, DECK)
    loft(m, [m.ring(0, 0, y, r, 6) for r, y in ((2.8, 34.3), (3.4, 40.5))], (SODIUM, GLOW))
    loft(m, [m.ring(0, 0, y, r, 6) for r, y in ((4.6, 40.3), (.3, 44))], OXBLOOD, DARK, OXBLOOD)
    # Rubber round its side, and two chains that hold it, as thick as a man is tall.
    for i in range(3):
        a = math.tau * i / 3 + .3
        c, s = math.cos(a), math.sin(a)
        m.box(c * 13.2, 3.5, s * 13.2, 4, 8, 8, BLACK, turn=a)
    for a in (.9, 3.6):
        c, s = math.cos(a), math.sin(a)
        chain(m, [(c * r, y, s * r) for r, y in ((10.5, 15.6), (15.6, 12.5), (20, -4), (20.6, -8))], 3, 1.9, RUST)


def tetrapod_heap(m):
    """A sea wall out in the open: a row of concrete boxes on a bank of stones, with blocks
    with four arms laid along both sides. The sea has pushed one box out of line and thrown a
    block over the top."""
    loft(m, [rect(0, -22, 0, 134, 68), rect(0, -3, 0, 124, 54), rect(0, 3, 0, 112, 36)], [WEED, "163229"], WEED, WEED)
    # Cut across: a walkway, and a wall that keeps the waves off it.
    side = ((7.6, -3), (7.3, TIDE), (7, TIDE + 3), (7, 21), (-1, 21), (-2.4, 28.5), (-6.4, 28.5), (-7, TIDE + 3), (-7.3, TIDE), (-7.6, -3))
    paint = (WEED, SALT, CONCRETE_LIT, CONCRETE, CONCRETE_LIT, SALT, CONCRETE, SALT, WEED, DARK)
    for i, x in enumerate((-41.4, -13.8, 13.8, 41.4)):
        start = len(m.bm.verts)
        loft(m, [[Vector((a, y, z)) for z, y in side] for a in (-13.4, 13.4)], lambda band, j: paint[j], CONCRETE_DARK, CONCRETE_DARK)
        if i < 3:
            bar(m, (-8, 28, -4.4), (-8, 38, -4.4), .9, YELLOW, 3)
            bulb(m, -8, 39.6, -4.4, 1.9, SODIUM)
        slipped = Matrix.Translation((0, -4.5, 3)) @ Matrix.Rotation(math.radians(-6), 4, "Z") @ Matrix.Rotation(math.radians(7), 4, "X") if i == 2 else Matrix()
        moved(m, start, Matrix.Translation((x, 0, 0)) @ slipped)
    # One arm of each leans on the wall, inside the bank.
    for s, row in ((1, (-50, -25, 0, 25, 50)), (-1, (-37.5, -12.5, 12.5, 37.5))):
        for i, x in enumerate(row):
            tetrapod(m, x, 7.5, s * 19.5, 22, (0 if s > 0 else math.pi) - math.pi / 6 + m.rng.uniform(-.12, .12), CONCRETE_LIT if i % 2 else CONCRETE,
                (m.rng.uniform(-.1, .1), m.rng.uniform(-.1, .1)), 2)
    tetrapod(m, -22, 29.5, 2.5, 20, .5, CONCRETE_LIT, (.42, -.3))
    # The light at its end.
    loft(m, [m.ring(43, 1.8, y, 4.6, 4) for y in (20.5, 25, 29.5, 34)], [YELLOW, BLACK, YELLOW])
    loft(m, [m.ring(43, 1.8, y, 6.4, 4) for y in (33.6, 35.4)], STEEL, DARK, DECK)
    loft(m, [m.ring(43, 1.8, y, r, 6) for r, y in ((3.4, 35.2), (4.2, 41))], (RED, GLOW))
    loft(m, [m.ring(43, 1.8, y, 6.4, 4) for y in (40.8, 43)], YELLOW, DARK, STEEL)


# --- Over the road, at true size ------------------------------------------------
# x = 0 is the middle of the road, y = 0 its surface. Clear from x = -38 to 38 and from
# y = -3 to 30, the legs go down to y = -70. The sea lies at about y = -48.
def pipe_gantry(m):
    """A truss bridge full of pipes, with floodlights that look down at the road."""
    def foot(s, z, y):
        t = 1 - (y + 70) / 134
        return Vector((s * (50 + 8 * t), y, z * (9 + 4.5 * t)))
    for s in (-1, 1):
        for z in (-9, 9):
            leg(m, s * 50, z, 3.8, 64, OXBLOOD, 6, 3.2, (s * 8, z * .5), WHITE, ROAD_FOOT, ROAD_TIDE, WHITE)
            bulb(m, s * 50, 66.5, z, 2)
        for a, b in ((-30, -2), (-2, 26)):
            for k in (-1, 1):
                bar(m, foot(s, k, a), foot(s, -k, b), 1.4, RUST, 3)
    # The bridge: hazard beams below, plain ones above.
    low, high, long, many = 37.0, 55.0, 72.0, 10
    for z in (-9, 9):
        loft(m, [[Vector((-long + 2 * long * i / many, low + a, z + b)) for a, b in ((-2.4, -1.5), (2.4, -1.5), (2.4, 1.5), (-2.4, 1.5))] for i in range(many + 1)], [YELLOW if i % 2 else BLACK for i in range(many)], BLACK, BLACK)
        bar(m, (-long, high, z), (long, high, z), 1.7, YELLOW, 4, None, YELLOW, YELLOW)
        for i in range(8):
            a, b = -long + 2 * long * i / 8, -long + 2 * long * (i + 1) / 8
            bar(m, (a, high if i % 2 else low, z), (b, low if i % 2 else high, z), 1.2, OXBLOOD, 3)
    for i in range(1, 8, 2):
        x = -long + 2 * long * i / 8
        bar(m, (x, high, -9), (x, high, 9), 1.2, OXBLOOD, 3)
    # Two thick pipes that come up out of the sea on one side and go down on the other, and
    # one on top that joins them.
    for z, color in ((4.2, RUST), (-4.2, WHITE)):
        pipe(m, [(-69, -70, z), (-69, ROAD_TIDE, z), (-69, 36.5, z), (-62.5, 43, z), (62.5, 43, z), (69, 36.5, z), (69, ROAD_TIDE, z), (69, -70, z)], 3.3, [WEED] + [color] * 5 + [WEED], 5, WEED)
    pipe(m, [(-54, 44, 0), (-54, 50.6, 0), (54, 50.6, 0), (54, 44, 0)], 2.7, [WHITE, GREEN, WHITE], 5, DARK)
    for x in (-27, -9, 9, 27):
        flood(m, (x, 35.6, 0), (0, -1, 0), 8, 8, COLD, YELLOW, 3.6)
        bar(m, (x, 36, -9), (x, 36, 9), 1.1, STEEL, 3)


def derrick_gate(m):
    """Two lattice legs with a deck far overhead, its lamps, and hooks on chains beside
    the opening."""
    levels = [(y, 5.6) for y in (-34, -2, 30, 64, 80, 106)]
    for s in (-1, 1):
        drum(m, s * 52, 0, 12.6, -30, YELLOW, 6, ROAD_FOOT, ROAD_TIDE)
        lattice(m, s * 52, 0, levels, 1.9, [(-31, YELLOW), (30, OXBLOOD), (80, WHITE)], lambda y: YELLOW if y < 30 else OXBLOOD if y < 66 else WHITE,
            1.05, 3, math.pi / 3 if s > 0 else 0, skip=(3,), chord=3, high=STEEL)
        loft(m, [m.ring(s * 52, 0, y, 9.4, 6) for y in (71, 84)], OXBLOOD, None, STEEL)
        p = spot(levels, 106, s * 52, 0, 3, 1, math.pi / 3 if s > 0 else 0)
        bulb(m, p.x, 108.6, p.z, 2.6)
    # The deck, with its underside lit.
    slab(m, 0, 62, 0, 138, 10, 36, side=OXBLOOD, lip=3)
    for x in (-32, -16, 0, 16, 32):
        under_light(m, x, 62, 0, 5, 28, SODIUM)
    for s in (-1, 1):
        for i in range(-2, 3):
            quad(m, [(i * 18 + a, b, s * 18.3) for a, b in ((-5, 69.4), (4, 69.4), (5, 71.8), (-4, 71.8))], BLACK, (0, 0, s))
    house(m, -20, 72, 0, 36, 24, [(4, OXBLOOD), (14, WHITE), (2, YELLOW)])
    panes(m, -20, 78, 0, 36, 24, "sn", 4, 1, (6.2, 5.4), 1, WARM, 1)
    house(m, 20, 72, 0, 26, 20, [(10, RUST), (2, YELLOW)])
    # Two chains in loops under the deck, high over the road, and hooks on wires.
    for s in (-1, 1):
        chain(m, [(s * (22 + 15 * a), 62.5 - 20 * (1 - a * a), s * -13) for a in (-1, -.6, -.2, .2, .6, 1)], 6, 2)
        hook(m, s * 42.4, 24 - s * 4, s * 13, 63, 1.2)
    hook(m, 3, 35.5, 0, 63, 1.8)


# --- Right behind the wall, at true size: x = 0 is the side to the road ---------
def flood_mast(m):
    """A lattice mast on a pile, with a bank of floodlights."""
    leg(m, 6.4, 0, 4.0, 3, OXBLOOD, 5, 3.4, foot=ROAD_FOOT, tide=ROAD_TIDE)
    m.box(6.4, 2.4, 0, 12.4, 2.6, 9, YELLOW)
    for a, b in ((2.4, 4.6), (10.4, 8.2)):
        loft(m, [round_at(Vector((x, y, 0)), UP, 1.2, 3) for x, y in ((a, 4.6), ((a + b) / 2, 31), (b, 61))], [YELLOW, WHITE])
    for i in range(6):
        s, y = 1 if i % 2 else -1, 5 + i * 9
        a, b = (Vector((6.4 + k * (4 - 2.2 * (h - 4.6) / 54.4), h, 0)) for h, k in ((y, s), (y + 9, -s)))
        bar(m, a.lerp(b, .08), b.lerp(a, .08), .8, OXBLOOD)
    # A bank of three lamps each way, and a line of light towards the road.
    for s in (-1, 1):
        aim = Vector((0, -.2, s)).normalized()
        flood(m, (6.4, 62.6, s * .2), aim, 12.6, 6, STEEL, YELLOW, 3)
        for x in (2.3, 6.4, 10.5):
            mid, up = Vector((x, 62.6, s * .2)) + aim * 3.3, Vector((0, 1, .2 * s)).normalized()
            quad(m, [mid + Vector((a * 1.65, 0, 0)) + up * b * 2.3 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], COLD, aim, GLOW)
    bulb(m, 6.4, 67.4, 0, 1.6)
    loft(m, [[Vector((1 + a * .7, y, b * .8)) for a, b in ((-1, -1), (1, 0), (-1, 1))] for y in (4.8, 27)], (SODIUM, GLOW), None, (SODIUM, GLOW))


def pipe_post(m):
    """A short walkway with a railing and a striped post with a red lamp, and two standpipes
    behind it that bend over."""
    leg(m, 7, 0, 3.6, 2, RUST_DARK, 5, 3.2, foot=ROAD_FOOT, tide=ROAD_TIDE)
    m.box(7, 1.2, 0, 13, 2.4, 18, STEEL)
    marks = (3.4, 11, 18, 25.5, 33)
    loft(m, [[Vector((2.2 + a * 1.6, y, b * 1.6)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in marks], [YELLOW if i % 2 else BLACK for i in range(4)], None, YELLOW)
    pipe(m, [(7, 3, 0), (7, 37, 0), (5, 41, 0), (1.4, 41, 0)], 1.8, [WHITE, OXBLOOD, OXBLOOD], 4, DARK)
    pipe(m, [(11.4, 3, 0), (11.4, 27, 0), (7.4, 31.8, 0)], 1.5, [OXBLOOD, RUST], 4)
    # The railing runs along the road from post to post.
    for z in (-8, 8):
        bar(m, (2.2, 3, z), (2.2, 13.6, z), .8, WHITE, 3, None, None, WHITE)
    for y in (7.6, 12.6):
        bar(m, (2.2, y, -8), (2.2, y, 8), .6, WHITE)
    bulb(m, 2.2, 35.8, 0, 2.1, RED, 1.3)


run("rigs", [mega_rig, jackup_rig, flare_tower, tank_platform, linked_decks, gravity_base, crane_barge, capsized_rig, mooring_buoy, tetrapod_heap,
    pipe_gantry, derrick_gate, flood_mast, pipe_post])
