"""What is outside the window of the player's flagship (scripts/garage_flagship.gd): every planet
of the game as a globe of radius 60 with a few large shapes that run softly into each other, each
in a file of its own because only one is seen at a time, and the touring ship of a great driver.
  blender -b --factory-startup -P art/scenery/flagship.py -- <folder for the .glb files>
UV.x is as in kit.py. On the ship, UV.y 0 marks the faces that take their driver's color, see
shaders/flagship_ship.gdshader."""
import bmesh, bpy, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import *
R = 60.0


def lin(code):
    return Vector(rgb(code)[:3])


def soft(low, high, x):
    """0 below low, 1 above high, and an even slope between them. Also with low above high."""
    t = min(max((x - low) / (high - low), 0), 1)
    return t * t * (3 - 2 * t)


def ramp(value, steps):
    if value <= steps[0][0]:
        return lin(steps[0][1])
    for (low, one), (high, two) in zip(steps, steps[1:]):
        if value < high:
            return lin(one).lerp(lin(two), soft(low, high, value))
    return lin(steps[-1][1])


def flow(d, s, size=1.1, swirl=.35):
    """A slow, bent noise from about -0.6 to 0.6: the few large shapes of a planet."""
    b = d + swirl * Vector((noise.noise(d * 1.3 + s), noise.noise(d * 1.3 + s * 2.1), noise.noise(d * 1.3 - s)))
    return noise.noise(b * size + s) + .25 * noise.noise(b * size * 2.1 - s)


def ball(m, r, lift, paint, squash=(1, 1, 1)):
    """paint(direction) gives (linear color, kind) for a corner. The corners are shared, so all
    colors run into each other. Nothing painted may be narrower than two or three faces (0.1),
    or the triangles show in it."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=6, radius=1)["verts"]
    faces = list({f for v in made for f in v.link_faces})
    looks = {}
    for v in made:
        d = v.co.normalized()
        looks[v] = paint(d)
        k = r * lift(d)
        v.co = Vector((d.x * k * squash[0], d.y * k * squash[1], d.z * k * squash[2]))
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    for face in faces:
        face.smooth = True
        for loop in face.loops:
            color, kind = looks[loop.vert]
            loop[m.paint] = (*color, 1.0)
            loop[m.uv].uv = (kind, 0)


def even(d):
    return 1


def pits(rng, count, small, large):
    found, tries = [], 0
    while len(found) < count and tries < 4000:
        tries += 1
        d = Vector([rng.gauss(0, 1) for _ in range(3)]).normalized()
        a = small + (large - small) * rng.random() ** 1.6
        if all(d.angle(c) > (a + b) * 1.25 for c, b in found):
            found.append((d, a))
    return found


def near(d, holes):
    best, wide = 9.0, 1.0
    for c, a in holes:
        t = d.angle(c) / a
        if t < best:
            best, wide = t, a
    return best, wide


def dent(d, holes, deep=.2, lip=.07):
    t, a = near(d, holes)
    return a * (lip * t * t - deep * (1 - t * t)) if t < 1 else a * lip * max(1 - (t - 1) / .4, 0)


def ice(color, d, s, edge=.9, code="f1f7fc"):
    """Polar caps with a soft rim."""
    return color.lerp(lin(code), soft(edge - .05, edge + .04, abs(d.y) + .06 * noise.noise(d * 2.2 + s)))


def metra(m):
    """A planet that is one city: its great centers shine."""
    s = Vector((4, 9, 2))
    def paint(d):
        color = ramp(flow(d, s), [(-.4, "1a2560"), (-.1, "33306a"), (.15, "56447f"), (.5, "7d66a4")])
        shine = soft(.02, .6, flow(d, s * 1.7, 1.35, .5))
        return color.lerp(lin("f7ac66"), shine * .85), 1 - shine * .6
    ball(m, R, even, paint)


def hoar(m):
    s = Vector((3, 1, 8))
    def paint(d):
        return ramp(flow(d, s, 1.3, .5), [(-.42, "4f9fd0"), (-.22, "8cc6e6"), (-.02, "d3e8f5"), (.3, "f4f9ff")]), PLAIN
    ball(m, R, lambda d: 1 + .02 * flow(d, s, 1.3, .5), paint)


def ochre(m):
    s = Vector((8.6, 2, 5.1))
    def paint(d):
        v = flow(d, s, 1.1) + .2 * math.sin(d.y * 8 + 2.2 * noise.noise(d * 1.4 + s))
        color = ramp(v, [(-.55, "8c3d1f"), (-.25, "b65a2b"), (.05, "d88040"), (.35, "e9a860"), (.65, "f2c791")])
        return ice(color, d, s, .95, "f6e6d0"), PLAIN
    ball(m, R, lambda d: 1 + .014 * flow(d, s), paint)


def cinder(m):
    """Dark rock, and a few broad rivers of lava."""
    s = Vector((1, 7, 3))
    def paint(d):
        rock = ramp(flow(d, s * 1.9), [(-.45, "2b1c21"), (0, "43292c"), (.45, "654345")])
        hot = abs(flow(d, s, .95, .45))
        glow = soft(.2, .03, hot)
        color = rock.lerp(lin("8c2212"), soft(.3, .15, hot)).lerp(lin("f04a1a"), glow).lerp(lin("ffae3a"), soft(.08, .0, hot))
        return color, 1 - glow
    ball(m, R, lambda d: 1 + .02 * noise.noise(d * 1.6 + s), paint)


def land(m, s, level, low, high, edge, size=1.1, rough=.02):
    """Seas and land: low is the ramp of the water, high that of the land, both from the coast."""
    def paint(d):
        h = flow(d, s, size) - level
        color = ramp(h, low).lerp(ramp(h, high), soft(-.03, .07, h))
        return ice(color, d, s, edge), PLAIN
    ball(m, R, lambda d: 1 + rough * soft(0, .3, flow(d, s, size) - level), paint)


def sylva(m):
    land(m, Vector((5, 2, 9)), -.08, [(-.45, "1b5788"), (-.12, "2f86b2"), (0, "5cbcc0")], [(0, "a5bd6c"), (.12, "64a550"), (.32, "3b8547"), (.6, "2f7045")], .92)


def pelagia(m):
    land(m, Vector((2, 11, 4)), .2, [(-.75, "11479a"), (-.35, "1a68b8"), (-.1, "2f97d0"), (0, "62cdd2")], [(0, "e2d9a4"), (.12, "8fc471"), (.3, "57995f")], .94, 1.35, .014)


def mire(m):
    s = Vector((6, 6, 1))
    def paint(d):
        return ramp(flow(d, s, 1.2, .55), [(-.45, "143a3c"), (-.18, "22564c"), (.05, "44733f"), (.28, "71914a"), (.55, "9dab62")]), PLAIN
    ball(m, R, lambda d: 1 + .012 * flow(d, s, 1.2, .55), paint)


def vitra(m):
    s = Vector((9, 3, 3))
    def paint(d):
        return ramp(flow(d, s, 1.15, .6), [(-.45, "4d2f8e"), (-.18, "7449c0"), (.1, "a273e2"), (.35, "cda2f6"), (.6, "f0d2ff")]), PLAIN
    ball(m, R, lambda d: 1 + .02 * flow(d, s, 1.15, .6), paint)


def miasma(m):
    s = Vector((2, 2, 7))
    def paint(d):
        swirl = .42 * math.sin(d.y * 7.5 + 3.4 * noise.noise(d * 1.3 + s)) + .5 * flow(d, s)
        return ramp(swirl, [(-.6, "66741f"), (-.2, "8f9a2c"), (.15, "b9bd44"), (.55, "dfda7c")]), PLAIN
    ball(m, R, even, paint)


def hoop(m, r1, r2, half, color, n=96, kind=PLAIN):
    def row(r, y):
        return [m.bm.verts.new((math.cos(a) * r, y, math.sin(a) * r)) for i in range(n) for a in [math.tau * i / n]]
    a, b, c, d = row(r1, half), row(r2, half), row(r2, -half), row(r1, -half)
    faces = []
    for one, two in ((a, b), (b, c), (c, d), (d, a)):
        for i in range(n):
            j = (i + 1) % n
            faces.append((m.bm.faces.new((one[i], one[j], two[j], two[i])), color, kind))
    m.finish_faces(faces)


def zephyr(m):
    """Bands of cloud, and rings."""
    s = Vector((3, 3, 3))
    def paint(d):
        y = d.y + .07 * noise.noise(d * 1.6 + s)
        band = .62 * math.sin(y * 10) + .22 * math.sin(y * 21 + 1)
        return ramp(band, [(-.75, "4c84ce"), (-.25, "8db8e8"), (.25, "f1e3d2"), (.75, "f0bd94")]), PLAIN
    ball(m, R * 1.12, even, paint, (1, .95, 1))
    hoop(m, 84, 98, .5, "cfdcee")
    hoop(m, 101, 107, .5, "8ea6c8")
    hoop(m, 110, 118, .5, "b9cbe4")
    turn = Matrix.Rotation(math.radians(16), 3, "X") @ Matrix.Rotation(math.radians(-14), 3, "Z")
    for v in m.bm.verts:
        v.co = turn @ v.co


def umbra(m):
    """A gray moon with wide, worn craters."""
    s = Vector((31, 7, 12))
    holes = pits(m.rng, 15, .17, .42)
    def paint(d):
        t, a = near(d, holes)
        color = ramp(flow(d, s), [(-.4, "7d7f87"), (.05, "9d9fa7"), (.45, "bcbec5")])
        color = color.lerp(lin("cfd1d8"), .7 * soft(1.35, 1.0, t))
        return color.lerp(lin("62646d"), .85 * soft(1.0, .6, t)), PLAIN
    ball(m, R * .8, lambda d: 1 + dent(d, holes, .16, .05), paint)


def ossuary(m):
    s = Vector((5, 8, 2))
    def paint(d):
        h = flow(d, s, 1.15, .5)
        dune = .09 * math.sin((d.x * .5 + d.y) * 11 + 3 * noise.noise(d * 1.3 + s))
        sand = ramp(h + dune, [(-.3, "bd8f94"), (0, "dab0a7"), (.25, "eecdb9"), (.55, "fae8d6")])
        return sand.lerp(ramp(h, [(-.55, "35717f"), (-.28, "77b5b6")]), soft(-.2, -.32, h)), PLAIN
    ball(m, R, lambda d: 1 + .012 * flow(d, s, 1.15, .5), paint)


def arbor(m):
    """Woods all over, from the deep green lowlands to the light crowns of the highlands."""
    s = Vector((7, 1, 6))
    def paint(d):
        return ramp(flow(d, s, 1.2, .5), [(-.3, "12585a"), (-.16, "17695c"), (-.04, "35955c"), (.14, "4aa65f"), (.28, "8fcb6c"), (.55, "b9dd84")]), PLAIN
    ball(m, R, lambda d: 1 + .025 * flow(d, s, 1.2, .5), paint)


def tempest(m):
    """Dark seas under two great storms."""
    s = Vector((4, 4, 9))
    storms = [(Vector((.38, .28, .88)).normalized(), .8), (Vector((-.66, -.3, .69)).normalized(), .55), (Vector((-.2, .35, -.9)).normalized(), .8)]
    def paint(d):
        color = ramp(flow(d, s), [(-.45, "173643"), (0, "265260"), (.4, "3f7480")])
        for c, wide in storms:
            a = d.angle(c) / wide
            if a < 1:
                side = d - c * d.dot(c)
                u = c.cross(Vector((0, 1, 0))).normalized()
                turn = math.atan2(side.dot(c.cross(u)), side.dot(u))
                arm = .5 + .5 * math.sin(turn * 2 + a * 7)
                # An eye in the middle, and thin at the rim.
                color = color.lerp(lin("d9e6ec"), .85 * soft(.15, .85, arm) * soft(1, .5, a) * soft(.04, .24, a))
        return color, PLAIN
    ball(m, R, even, paint)


def lode(m):
    """A mined-out lump of rock. In its three widest pits the ore glows."""
    s = Vector((12, 5, 5))
    holes = pits(m.rng, 9, .2, .46)
    wide = sorted(a for c, a in holes)[-3]
    def lift(d):
        return .98 + .26 * noise.noise(d * 1.15 + s) + .06 * noise.noise(d * 2.4) + dent(d, holes, .3, .08)
    def paint(d):
        t, a = near(d, holes)
        color = ramp(flow(d, s * 1.3), [(-.4, "634947"), (.05, "8a685e"), (.45, "b28f7a")])
        color = color.lerp(lin("46322f"), .9 * soft(1.05, .65, t))
        glow = soft(.6, .15, t) if a >= wide else 0
        return color.lerp(lin("ffb04a"), glow), 1 - glow
    ball(m, R * .92, lift, paint, (1.18, .92, 1))


# --- The ship that comes along ---

def tint(m, on=True):
    m.part = 1.0 if on else 0.0


def slab(m, x0, x1, y0, y1, z0, z1, color, kind=PLAIN, cap=None):
    m.box((x0 + x1) / 2, y0, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, color, kind, cap_color=cap)


def liner(m):
    """The touring ship of a great team, 110 m long, in its color. It flies along x, and there
    is room for the name on each flank between x -14 and 30, y 1 to 7."""
    def cut(x, lo, hi, w, c=.3):
        """Six corners: flat top and bottom, straight flanks."""
        k = (hi - lo) * c
        return [Vector((x, lo, -w * .55)), Vector((x, lo + k, -w)), Vector((x, hi - k * .6, -w)), Vector((x, hi, -w * .6)), Vector((x, hi, w * .6)), Vector((x, hi - k * .6, w)), Vector((x, lo + k, w)), Vector((x, lo, w * .55))]
    tint(m)
    m.shape([cut(-46, -3, 9, 7.0), cut(-18, -5, 11, 8.2), cut(30, -4, 10, 7.6), cut(47, -1, 7, 4.4), cut(60, 1.6, 3.6, .8)], ["ffffff"] * 4)
    tint(m, False)
    # A dark keel, and a light roof with the bridge on it.
    m.shape([cut(-40, -8.5, -4.4, 4.2), cut(-14, -10, -4.8, 5.0), cut(22, -8.5, -3.9, 4.0), cut(36, -5, -2.6, 1.6)], "262a33")
    m.shape([cut(-42, 9, 12, 4.4), cut(-34, 10.4, 17.5, 4.8), cut(-14, 10.8, 17, 4.6), cut(-4, 11, 13.4, 3.6), cut(20, 10.2, 11.6, 2.4)], "dfe4ec")
    slab(m, -13.4, -8.4, 14.2, 15.4, -4.3, 4.3, "bfe4ff", SOFT)
    for side in (-1, 1):
        # Two decks of windows, small as they are on something this large, and a line of light.
        for y, a, b, w in ((-1.6, -38, 26, 8.12), (8.3, -40, 26, 7.5)):
            n = int((b - a) / 2.0)
            for k in range(n):
                if (k * 7 + int(y * 3)) % 9 in (2, 3, 7):
                    continue
                x = a + (b - a) * (k + .5) / n
                slab(m, x - .42, x + .42, y, y + .42, side * w - .35, side * w + .12, "ffdfa8" if (k * 5 + int(y)) % 5 else "a9d8ff", SOFT)
        # A stripe along the flank, over the name.
        slab(m, -44, 30, 7.35, 7.7, side * 7.9 - .3, side * 7.9 + .28, "f4f6fa")
        # Engines on arms, one on each side.
        m.shape([[Vector((x, y, side * z)) for x, y in ((-40, 1), (-26, 1), (-26, 4), (-40, 4))] for z in (6.5, 12)], "9aa4b2")
        m.shape([[Vector((x, 2.5 + math.cos(a) * r, side * 13.6 + math.sin(a) * r)) for a in [math.tau * (i + .5) / 10 for i in range(10)]] for x, r in ((-14, 1.6), (-20, 3.0), (-44, 3.2), (-52, 2.5))], ["2b2f38", "dfe4ec", "2b2f38"])
        m.tube((-52.05, 2.5, side * 13.6), (-52.7, 2.5, side * 13.6), 2.0, "8fe0ff", 10, kind=GLOW)
    for z in (-3, 3):
        m.shape([[Vector((x, 3.4 + math.cos(a) * r, z + math.sin(a) * r)) for a in [math.tau * (i + .5) / 10 for i in range(10)]] for x, r in ((-45, 2.4), (-53, 2.9))], "2b2f38")
        m.tube((-53.05, 3.4, z), (-53.8, 3.4, z), 2.3, "8fe0ff", 10, kind=GLOW)
    m.tube((-30, 17, 0), (-30, 24, 0), .2, "9aa4b2", 4)
    slab(m, -30.4, -29.6, 24, 24.8, -.4, .4, "ff5a4a", GLOW)


for one in (metra, hoar, ochre, cinder, mire, vitra, zephyr, umbra, ossuary, arbor, lode, sylva, pelagia, miasma, tempest, liner):
    kit.run("flagship_" + one.__name__, [one])
