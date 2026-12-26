"""Things in the sky: the bodies other worlds show far away. Not a world of its own.
Each model is centred on its own origin (it does not stand on y = 0) and is about 200 m
across; the game places it very far away and scales it up. The side meant to be seen is
+z, the side the pictures show.
  blender -b --factory-startup -P art/scenery/worlds/sky.py -- <folder for the .glb> [<folder for pictures>]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit
from kit import *

# Gas giant: warm bands, cool rings.
CREAM, PALE, AMBER, RUST, TAN, DUSK = "f1dfb8", "f8eed6", "dc9450", "a9553a", "c99b6c", "7d6878"
STORM, STORM2, CALM = "b5382a", "e8694a", "fff6e6"
RING, RING2, RING3 = "e6eef5", "b3c6d9", "7b93ad"
# Grey moon.
MOON, MOON2, MARE, PIT, WALL, RIM = "a6a9b0", "989ba3", "70737d", "55585f", "7b7e87", "d3d6db"
# Small moon: lilac.
LILAC, LILAC2, PLUM, PLUM2, FROST = "b49cf0", "9a80e0", "6a50b8", "8468cc", "e0d6fb"
# Blue planet.
SEA, SEA2, SHALLOW, LAND, LAND2, SAND, ICE, CLOUD, CLOUD2 = "1a4fb8", "2360cc", "45a0e8", "46b060", "2f8a4c", "d0b468", "f2f7ff", "ffffff", "dfe8f5"
# Red giant sun.
EMBER, FIRE, FLAME, HOT, SPOT = "a81410", "d82a16", "f0501e", "ff8a30", "5a0c0a"
# Aurora.
LIME, GREEN, GREEN2, TEAL, VIOLET2, DEEP, DEEP2 = "c9ffb8", "34e08a", "1fae74", "1f8a8c", "5a3cb4", "3a2a8a", "221a58"
# Galaxy.
CORE, CORE2, ARM, ARM2, ARM3, ARM4, HAZE, HAZE2, KNOT, STAR = "fff4d6", "ffd58a", "e2e8ff", "9db0ff", "7a70ee", "5a4cc0", "3d3d96", "2a2a6c", "ff8fd0", "ffffff"
# Comet.
HEAD, HEAD2, ICE1, ICE2, ICE3, ICE4, ION, ION2, ION3 = "f4ffff", "c4f5ff", "8fecff", "45c4ff", "2b86f0", "2450c0", "b4a4ff", "7c62ee", "48349c"


def put(m, verts, color, kind=PLAIN, out=None):
    """One painted face. out: the way its front must look, if the order of the points does not say."""
    face = m.bm.faces.new(verts)
    if out is not None:
        face.normal_update()
        if face.normal.dot(out) < 0:
            face.normal_flip()
    value = rgb(color)
    for loop in face.loops:
        loop[m.paint] = value
        loop[m.uv].uv = (kind, 0)
    return face


def fbm(p, octaves=3):
    return sum(noise.noise(p * 2 ** i + Vector((17.3 * i, 5.1 * i, 9.7 * i))) / 2 ** i for i in range(octaves))


def ball(m, r, detail, lift, paint, squash=(1, 1, 1), pull=None):
    """A ball of triangles round the origin. lift(direction) says how far out a point is
    (1 is on the ball), paint(direction of a face) gives its colour and kind, and
    pull(direction) may slide a point along the ball first."""
    made = bmesh.ops.create_icosphere(m.bm, subdivisions=detail, radius=1)["verts"]
    for v in made:
        v.co = pull(v.co.normalized()) if pull else v.co.normalized()
    faces = list({f for v in made for f in v.link_faces})
    looks = [f.calc_center_median().normalized() for f in faces]
    for v in made:
        d = v.co.copy()
        k = r * lift(d)
        v.co = Vector((d.x * k * squash[0], d.y * k * squash[1], d.z * k * squash[2]))
    bmesh.ops.recalc_face_normals(m.bm, faces=faces)
    for face, d in zip(faces, looks):
        color, kind = paint(d)
        value = rgb(color)
        for loop in face.loops:
            loop[m.paint] = value
            loop[m.uv].uv = (kind, 0)
    return made


## How much of a crater its dark floor takes up.
FLOOR = .55


def craters(rng, count, small, large, first=()):
    """Where the craters are and how wide (as angles), not lying on each other."""
    found, tries = list(first), 0
    while len(found) < count and tries < 5000:
        tries += 1
        d = Vector([rng.gauss(0, 1) for _ in range(3)]).normalized()
        a = small + (large - small) * rng.random() ** 1.6
        if all(d.angle(c) > (a + b) * 1.25 for c, b in found):
            found.append((d, a))
    return found


def dent(d, pits, deep=.22, lip=.06):
    """How far the craters push a point in or out, where the point is in the nearest
    crater (0 its middle, 1 its edge) and how wide that crater is."""
    move, near, wide = 0.0, 9.0, 1.0
    for c, a in pits:
        t = d.angle(c) / a
        if t < near:
            near, wide = t, a
        if t < 1:
            move += a * (lip * t * t - deep * (1 - t * t))
        elif t < 1.4:
            move += a * lip * (1 - (t - 1) / .4)
    return move, near, wide


def to_edges(pits, reach):
    """Slides the points that lie near the edge of a crater onto it, so that the edge
    comes out round and not jagged, and the same for the edge of its floor. reach: how
    near, as an angle."""
    def pull(d):
        for c, a in pits:
            for edge, near in ((a, reach), (a * FLOOR, reach * .8)):
                if abs(d.angle(c) - edge) < near:
                    side = (d - c * d.dot(c)).normalized()
                    return c * math.cos(edge) + side * math.sin(edge)
        return d
    return pull


def hoop(m, radii, half, colors, n=32, kind=PLAIN):
    """A flat ring round the y axis, closed on both sides. radii from the inside out,
    half: half its thickness at each (0 at the two edges), colors: one per band."""
    def row(r, y):
        return [m.bm.verts.new((math.cos(a) * r, y, math.sin(a) * r)) for i in range(n) for a in [math.tau * i / n]]
    rows = []
    for r, h in zip(radii, half):
        top = row(r, h)
        rows.append((top, row(r, -h) if h else top))
    for k, color in enumerate(colors):
        for side, up in ((0, 1), (1, -1)):
            a, b = rows[k][side], rows[k + 1][side]
            for i in range(n):
                j = (i + 1) % n
                put(m, [a[i], a[j], b[j], b[i]], color, kind, Vector((0, up, 0)))


def ribbon(m, path, low, high, levels, colors, kind, thick):
    """A curtain along a path on the ground plan, closed all round. path: (x, z), which may
    run back on itself, low and high: the bottom and the top at each point, levels: at each
    point, where the bands change, from 0 at the bottom to 1 at the top, colors: at each
    piece, one per band."""
    n, top = len(path), len(levels[0]) - 1
    grid, facing = {}, []
    for i, (x, z) in enumerate(path):
        (ax, az), (bx, bz) = path[max(i - 1, 0)], path[min(i + 1, n - 1)]
        across = Vector((az - bz, 0, bx - ax)).normalized()
        facing.append(across)
        for k, f in enumerate(levels[i]):
            at = Vector((x, low[i] + (high[i] - low[i]) * f, z))
            if i in (0, n - 1) or k in (0, top):
                grid[i, k, 1] = grid[i, k, -1] = m.bm.verts.new(at)
            else:
                for s in (1, -1):
                    grid[i, k, s] = m.bm.verts.new(at + across * thick / 2 * s)
    for i in range(n - 1):
        for k in range(top):
            for s in (1, -1):
                put(m, [grid[i, k, s], grid[i + 1, k, s], grid[i + 1, k + 1, s], grid[i, k + 1, s]], colors[i][k], kind, (facing[i] + facing[i + 1]) * s)


def gem(m, at, r, color, kind=GLOW, tall=1.7):
    """A star: two pyramids base to base."""
    c = Vector(at)
    tips = [m.bm.verts.new(c + Vector((0, r * tall * s, 0))) for s in (1, -1)]
    mid = [m.bm.verts.new(c + Vector((math.cos(a) * r, 0, math.sin(a) * r))) for a in (0, math.pi / 2, math.pi, math.pi * 1.5)]
    for i in range(4):
        a, b = mid[i], mid[(i + 1) % 4]
        for tip in tips:
            put(m, [a, b, tip], color, kind, (a.co + b.co + tip.co) / 3 - c)


def turn(m, *turns):
    """Turns the whole model: (degrees, axis), one after the other."""
    for degrees, axis in turns:
        matrix = Matrix.Rotation(math.radians(degrees), 3, axis)
        for v in m.bm.verts:
            v.co = matrix @ v.co


def centre(m):
    """Moves the whole model so the middle of its box is the origin."""
    box = [(min(v.co[i] for v in m.bm.verts) + max(v.co[i] for v in m.bm.verts)) / 2 for i in range(3)]
    for v in m.bm.verts:
        v.co -= Vector(box)


def gas_giant(m):
    r, flat, n = 52.0, .93, 32
    edges = [-84, -68, -55, -44, -32, -22, -10, 10, 21, 31, 43, 55, 68, 84]
    bands = [DUSK, TAN, CREAM, RUST, PALE, AMBER, CREAM, RUST, PALE, AMBER, CREAM, TAN, DUSK]
    m.lathe([(r * math.cos(math.radians(a)), r * flat * math.sin(math.radians(a))) for a in edges], n, bands, cap_color=DUSK)

    def on(lat, lon, k=1.0):
        lat, lon = math.radians(lat), math.radians(lon)
        return Vector((math.sin(lon) * math.cos(lat) * r * k, math.sin(lat) * r * flat * k, math.cos(lon) * math.cos(lat) * r * k))

    def oval(lat, lon, wide, high, edge, middle):
        turns = [math.tau * i / 12 for i in range(12)]
        rim = [m.bm.verts.new(on(lat + math.sin(a) * high, lon + math.cos(a) * wide, .984)) for a in turns]
        mid = [m.bm.verts.new(on(lat + math.sin(a) * high * .62, lon + math.cos(a) * wide * .62, 1.016)) for a in turns]
        top = m.bm.verts.new(on(lat, lon, 1.024))
        for i in range(12):
            j = (i + 1) % 12
            put(m, [rim[i], rim[j], mid[j], mid[i]], edge, PLAIN, on(lat, lon))
            put(m, [mid[i], mid[j], top], middle, PLAIN, on(lat, lon))

    # The rings pass in front of the lower half, so what there is to see lies above them.
    oval(27, 25, 21, 9.5, STORM, STORM2)
    oval(48, -34, 13, 4.5, TAN, CALM)
    oval(5, -46, 9, 4, PALE, CALM)
    oval(16, 150, 16, 7, STORM, STORM2)
    hoop(m, [64, 75, 86], [0, .6, 0], [RING3, RING], n)
    hoop(m, [90, 97, 104], [0, .6, 0], [RING2, RING3], n)
    # Leant towards the viewer first: from the front the rings would be a line otherwise.
    turn(m, (22, "X"), (18, "Z"))


def grey_moon(m):
    # The ones that face the viewer are placed by hand, the rest fall where they like.
    front = [(Vector(d).normalized(), a) for d, a in (((-.42, .36, .83), .4), ((.5, -.46, .74), .3), ((.5, .62, .6), .22), ((-.42, -.66, .63), .21))]
    pits = craters(m.rng, 12, .2, .4, front)
    shift = Vector((31, 7, 12))

    def lift(d):
        return 1 + dent(d, pits)[0] + .012 * noise.noise(d * 3.1 + shift)

    def paint(d):
        move, near, wide = dent(d, pits)
        if near < FLOOR * .98:
            return PIT, PLAIN
        if near < 1.0:
            return WALL, PLAIN
        if near < 1 + .09 / wide:
            return RIM, PLAIN
        if fbm(d * 1.2 + shift, 2) > .2:
            return MARE, PLAIN
        return (MOON if noise.noise(d * 5 + shift) > 0 else MOON2), PLAIN

    ball(m, 99, 4, lift, paint, pull=to_edges(pits, .069))


def small_moon(m):
    pits = craters(m.rng, 5, .3, .42, [(Vector((.45, .35, .82)).normalized(), .5)])
    shift = Vector((3, 44, 18))

    def lift(d):
        return 1 + dent(d, pits, .2, .05)[0] + .13 * noise.noise(d * 1.15 + shift)

    def paint(d):
        move, near, wide = dent(d, pits)
        if near < FLOOR * .98:
            return PLUM, PLAIN
        if near < 1.0:
            return PLUM2, PLAIN
        if near < 1 + .2 / wide:
            return FROST, PLAIN
        return (LILAC if noise.noise(d * 2.2 + shift) > -.1 else LILAC2), PLAIN

    ball(m, 66, 3, lift, paint, (1.1, .92, 1.0), to_edges(pits, .138))


def ramp(value, steps):
    """The colour at a value, blended between the steps: (value, colour) from low to high."""
    if value <= steps[0][0]:
        return Vector(rgb(steps[0][1])[:3])
    for (low, one), (high, two) in zip(steps, steps[1:]):
        if value < high:
            return Vector(rgb(one)[:3]).lerp(Vector(rgb(two)[:3]), (value - low) / (high - low))
    return Vector(rgb(steps[-1][1])[:3])


def scorched_planet(m):
    """A hot, dry world without a drop of water and without lava: burnt orange and rust
    land, long dark ridges of rock, pale salt flats, craters, and dust storms that blow
    round it in bent bands. The colours step gently from one facet to the next."""
    shift, drift = Vector((8.6, 2.0, 5.1)), Vector((3, 17, 9))
    pits = craters(m.rng, 16, .05, .2)
    # Uneven, so that its facets catch the light.
    ball(m, 98, 5, lambda d: 1 + .016 * noise.noise(d * 9 + shift) + .008 * noise.noise(d * 21 + drift), lambda d: (CLOUD, PLAIN))

    def colour(d):
        bent = d + .3 * Vector((noise.noise(d * 1.7 + drift), noise.noise(d * 1.7 + shift), noise.noise(d * 1.7 - drift)))
        fine = .3 * noise.noise(d * 5.0 + drift) + .13 * noise.noise(d * 13.0 + shift)
        ground = ramp(fbm(bent * 1.3 + shift, 2) + fine * .7, [(-.5, "8c3a1e"), (-.2, "b4522a"), (.05, "d0713a"), (.3, "dd9450"), (.6, "e8b070")])
        # Salt lies in the lowest hollows.
        salt = min(max((noise.noise(bent * 1.9 - shift) + fine * .5 - .3) / .1, 0), 1)
        ground = ground.lerp(ramp(fine, [(-.2, "e3cfae"), (.2, "f4e8d0")]), salt * .9)
        # Ridges of dark rock, where the noise crosses nought.
        ridge = 1 - abs(noise.noise(bent * 1.6 + drift)) * 7 + fine * 1.4
        ground = ground.lerp(ramp(fine, [(-.2, "3a1d1c"), (.25, "6b3428")]), min(max(ridge / .5, 0), 1) * .85 * (1 - salt))
        for middle, wide in pits:
            away = d.angle(middle) / wide
            if away < 1.25:
                ground = ground.lerp(Vector(rgb("5a2a22")[:3]), .55 * min(max((.86 - away) / .1, 0), 1))
                ground = ground.lerp(Vector(rgb("f0c48c")[:3]), .7 * math.exp(-((away - .98) / .1) ** 2))
        # Dust storms.
        band = noise.noise(Vector((bent.x * 1.1, d.y * 4.6 + bent.x * .9, bent.z * 1.1)) + drift) + .1 * noise.noise(d * 9.0 + shift)
        return ground.lerp(ramp(band, [(.15, "d9a878"), (.5, "f3dcb4")]), min(max((band - .14) / .26, 0), 1) * .8)

    for face in m.bm.faces:
        value = (*colour(face.calc_center_median().normalized()), 1.0)
        for loop in face.loops:
            loop[m.paint] = value


def red_sun(m):
    r = 74.0
    shift = Vector((9, 2, 5))
    spots = craters(m.rng, 5, .1, .2)

    def lift(d):
        return 1 + .03 * noise.noise(d * 4.2 + shift)

    def paint(d):
        if dent(d, spots)[1] < 1:
            return SPOT, GLOW
        heat = fbm(d * 2.0 + shift, 2)
        return (HOT if heat > .42 else FLAME if heat > .14 else FIRE if heat > -.2 else EMBER), GLOW

    ball(m, r, 4, lift, paint, pull=to_edges(spots, .069))
    for i in range(15):
        up = Vector([m.rng.gauss(0, 1) for _ in range(3)]).normalized()
        side = up.cross(Vector([m.rng.gauss(0, 1) for _ in range(3)])).normalized()
        if i < 5:
            # A loop of fire that leaves the sun and comes back.
            wide, high = m.rng.uniform(.2, .32), m.rng.uniform(.2, .32)
            points = [(up * math.cos(s * wide) + side * math.sin(s * wide)) * r * (.97 + high * (1 - s * s)) for s in (-1, -.6, -.2, .2, .6, 1)]
            m.path(points, [3.6] * 6, FLAME, 4, GLOW)
        else:
            # A tongue of flame, leaning.
            tip = (up + side * m.rng.uniform(.2, .5)).normalized() * r * m.rng.uniform(1.16, 1.34)
            m.tube(up * r * .93, tip, m.rng.uniform(8, 13), HOT if i % 3 else FLAME, 5, .3, GLOW)


def aurora(m):
    """Curtains of light, the long one folded back on itself like an S. A sharp bright hem,
    rays of uneven length above it, and the colour of the night at the top, so that they
    fade out."""
    def curtain(hem, tall, n, seed, back):
        """hem: the points (x, y) its lower edge runs through, as the viewer sees it. The
        higher parts hang nearer, so that each fold shows its hem in front of the one below."""
        rng, spots = random.Random(seed), [Vector((x, y, y * .6 + back)) for x, y in hem]
        spots = [spots[0] * 2 - spots[1]] + spots + [spots[-1] * 2 - spots[-2]]
        def at(t):
            i = min(int(t * (len(hem) - 1)), len(hem) - 2)
            f, (a, b, c, d) = t * (len(hem) - 1) - i, spots[i:i + 4]
            return (b * 2 + (c - a) * f + (a * 2 - b * 5 + c * 4 - d) * f ** 2 + (b * 3 - a - c * 3 + d) * f ** 3) / 2
        line = [at(i / n) for i in range(n + 1)]
        high, levels, colors = [], [], []
        for i, p in enumerate(line):
            t = i / n
            ray = rng.uniform(.95, 1.25) if i % 2 else rng.uniform(.62, .85)
            high.append(p.y + tall * (.2 + .8 * math.sin(math.pi * t) ** .6) * (.85 + .25 * math.sin(t * 19 + seed)) * ray)
            levels.append([0, .07] + [f + rng.uniform(-.05, .05) for f in (.3, .52, .74)] + [1])
        for i in range(n):
            front = line[i + 1].x > line[i].x
            colors.append([LIME, GREEN, GREEN2, VIOLET2, DEEP] if front else [GREEN, GREEN2, TEAL, DEEP, DEEP2])
        ribbon(m, [(p.x, p.z) for p in line], [p.y for p in line], high, levels, colors, GLOW, 3.0)

    curtain([(-300, -30), (-190, -66), (-50, -72), (80, -48), (118, -16), (50, 6), (-60, 8), (-104, 30), (-40, 54), (90, 58), (210, 36), (300, 58)], 78, 60, 1, 0)
    curtain([(70, -84), (150, -62), (235, -74), (300, -50)], 52, 16, 4, -70)
    curtain([(-285, 44), (-225, 60), (-160, 48)], 46, 9, 7, -40)
    centre(m)


def galaxy(m):
    # Lying flat round the y axis, and leant over at the end.
    def arm(start, sweep, r0, r1, wide0, wide1, crest, shades, steps=14):
        rows = []
        for i in range(steps + 1):
            f = i / steps
            a = start + f * sweep
            r, wide = r0 + (r1 - r0) * f ** .9, wide1 + (wide0 - wide1) * (1 - f) ** .8
            ray = Vector((math.cos(a), 0, math.sin(a)))
            rows.append([m.bm.verts.new(ray * (r - wide / 2)), m.bm.verts.new(ray * r + Vector((0, crest, 0))), m.bm.verts.new(ray * (r + wide / 2)), m.bm.verts.new(ray * r - Vector((0, crest, 0)))])
        for i in range(steps):
            a, b = rows[i], rows[i + 1]
            inner, outer = shades[min(i * len(shades) // steps, len(shades) - 1)], shades[min((i + 1) * len(shades) // steps, len(shades) - 1)]
            for top, up in ((1, 1), (3, -1)):
                put(m, [a[0], b[0], b[top], a[top]], inner, GLOW, Vector((0, up, 0)))
                put(m, [a[top], b[top], b[2], a[2]], outer, GLOW, Vector((0, up, 0)))
        put(m, rows[-1], shades[-1], GLOW, rows[-1][1].co - rows[-2][1].co)
        put(m, rows[0], shades[0], GLOW, rows[0][1].co - rows[1][1].co)
        return [(row[1].co + row[3].co) / 2 for row in rows]

    m.lathe([(1, -1.6), (34, 0), (1, 1.6)], 12, [ARM4, ARM4], kind=GLOW, cap_color=ARM4, cap_kind=GLOW)
    ball(m, 19, 2, lambda d: 1.0, lambda d: ((CORE if abs(d.y) > .45 else CORE2), GLOW), (1, .5, 1))
    for half in range(2):
        arm(half * math.pi - .3, math.tau * .84, 14, 86, 46, 12, .9, [HAZE, HAZE, HAZE2, HAZE2])
        spine = arm(half * math.pi, math.tau * .92, 15, 98, 26, 3, 2.6, [ARM, ARM2, ARM2, ARM3, ARM3, ARM4, ARM4])
        for i in (4, 8, 11):
            m.rock(spine[i].x, 0, spine[i].z, 4.4, 3.4, 4.4, KNOT, None, 1, 0, GLOW)
    for i in range(11):
        a, r = m.rng.uniform(0, math.tau), m.rng.uniform(40, 98)
        gem(m, (math.cos(a) * r, m.rng.uniform(-6, 6), math.sin(a) * r), m.rng.uniform(2.2, 3.6), STAR if i % 3 else ARM2)
    turn(m, (75, "X"), (25, "Z"))


def comet(m):
    def tail(points, radii, colors, n=8):
        rings = [[Vector((x, y + math.cos(a) * r, z + math.sin(a) * r)) for i in range(n) for a in [math.tau * (i + .5) / n]] for (x, y, z), r in zip(points, radii)]
        m.shape(rings, colors, GLOW, cap_kind=GLOW)

    ball(m, 17, 2, lambda d: 1.0, lambda d: ((HEAD if d.x < .1 else HEAD2), GLOW))
    tail([(4, 0, 0), (28, 1, 0), (64, 5, 0), (106, 13, 0), (148, 24, 0), (184, 37, 0)], [14, 16.5, 15, 11.5, 6.5, .6], [HEAD2, ICE1, ICE2, ICE3, ICE4])
    tail([(4, -4, 4), (52, -9, 6), (108, -14, 8), (168, -19, 10)], [6, 5, 3.2, .4], [ION, ION2, ION3], 6)
    turn(m, (24, "Z"))
    centre(m)


def stood_up(kind, sizes, folder, **more):
    """The pictures, for bodies that are centred on their origins and as tall as wide.
    After the .glb is saved each is lifted to stand on the floor the pictures have, and
    the picture of each one is made again with its two rows far enough apart that the
    front row does not hide the back one, and the long aurora over two squares."""
    for name, (triangles, wide, top, deep, low) in list(sizes.items()):
        for v in bpy.data.objects[name].data.vertices:
            v.co.z -= low
        sizes[name] = (triangles, wide, top - low, deep, 0.0)
    kit_pictures(kind, sizes, folder, **more)
    scene, cell, gap, tilt = bpy.context.scene, 100.0, 290.0, math.radians(68)
    for made in scene.objects:
        made.hide_render = made.type in ("MESH", "FONT") and made.name not in sizes
    names = sorted(sizes, key=lambda n: -max(sizes[n][1:4]))
    spots = [(50, 0, 2)] + [(200 + 100 * i, 0, 1) for i in range(3)] + [(50 + 100 * i, -gap, 1) for i in range(len(names) - 4)]
    for name, (x, y, squares) in zip(names, spots):
        triangles, wide, tall, deep, low = sizes[name]
        k = cell * (squares - .12) / max(wide, tall * squares, deep)
        made = bpy.data.objects[name]
        made.scale, made.location = (k, k, k), (x, y, 0)
        kit._label("%s  %.0f m wide  %.0f m tall  %d tris" % (name, wide, tall, triangles), x, y - cell * .4, 3.5)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(200, -gap / 2, -.05))
    bpy.context.object.scale = (4000, 4000, 1)
    bpy.context.object.data.materials.append(bpy.data.materials["Floor"])
    scene.camera.location = (200, -gap / 2 - math.sin(tilt) * 2000, 36.5 + math.cos(tilt) * 2000)
    scene.camera.rotation_euler = (tilt, 0, 0)
    scene.camera.data.ortho_scale = 520
    scene.render.filepath = os.path.join(folder, kind + "_each.png")
    bpy.ops.render.render(write_still=True)


kit_pictures, kit.pictures = kit.pictures, stood_up

run("sky", [gas_giant, grey_moon, small_moon, scorched_planet, red_sun, aurora, galaxy, comet])
