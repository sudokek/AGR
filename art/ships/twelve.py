"""The twelve racers who came later. Run make_ships.py, which picks these up."""
import math
import bmesh
from mathutils import Vector
from make_ships import Ship, palette, FIRE, BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT
from fleet import paint, UPRIGHT

# The engines only these ships have: how wide and high they burn, and from where along them.
for kind, burn in {"coil": (.75, .75), "scoop": (.75, .75), "disc": (.9, .24), "fan": (.5, .5), "claws": (.5, .5, .61)}.items():
    FIRE.setdefault(kind, burn)


class Rich(Ship):
    """One with so many shapes of its own that it needs more triangles before it gets panel lines."""

    def finish(self, folder, budget=2420, paint=True):
        return super().finish(folder, budget, paint)


def horn(s, path, tones, sides=6, mirror=True, caps=(DARK, DARK)):
    """A curved piece that follows a path of (x, y, z, half width[, half height]). tones has one
    color per gap, and the last one goes on for the rest."""
    for m in ((1, -1) if mirror else (1,)):
        spots, rings = [Vector((m * p[0], p[1], p[2])) for p in path], []
        for i, p in enumerate(spots):
            t = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]).normalized()
            a = t.cross(Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((0, 0, 1))).normalized()
            b, w, h = a.cross(t), path[i][3], path[i][4] if len(path[i]) > 4 else path[i][3]
            rings.append([tuple(p + a * (w * math.cos(math.tau * (q + .5) / sides)) + b * (h * math.sin(math.tau * (q + .5) / sides))) for q in range(sides)])
        s.loft(rings, lambda i, j: tones[min(i, len(tones) - 1)], caps)


def leaf(s, outline, x, y, lean, thick, tone, edge=ACCENT, mirror=True, rim=.07):
    """An upright fin of any outline, given as (z, height) points. lean pushes it out with height."""
    for m in ((1, -1) if mirror else (1,)):
        sides = [[s.vert((m * (x + lean * h + d), y + h, z)) for z, h in outline] for d in (thick, -thick)]
        n = len(outline)
        faces = [s.face(sides[0], tone), s.face(sides[1][::-1], tone)]
        faces += [s.face([sides[0][i], sides[1][i], sides[1][(i + 1) % n], sides[0][(i + 1) % n]], edge) for i in range(n)]
        bmesh.ops.recalc_face_normals(s.bm, faces=faces)
        if rim:
            for f in faces[:2]:
                s.panel([f], tone, rim, 0)
                for e in f.edges:
                    for q in e.link_faces:
                        if q != f:
                            q[s.tone] = edge


def sheet(s, points, faces, thick, tones, edge=DARK):
    """A thin skin stretched over points, on both sides. faces are lists of point numbers."""
    for m in (1, -1):
        top, low = [[s.vert((m * x, y + d, z)) for x, y, z in points] for d in (thick, -thick)]
        made, rim = [], {}
        for f, tone in zip(faces, tones):
            made += [s.face([top[i] for i in f], tone), s.face([low[i] for i in f[::-1]], tone)]
            for a, b in zip(f, f[1:] + f[:1]):
                rim[tuple(sorted((a, b)))] = rim.get(tuple(sorted((a, b))), 0) + 1
        made += [s.face([top[a], top[b], low[b], low[a]], edge) for (a, b), n in rim.items() if n == 1]
        bmesh.ops.recalc_face_normals(s.bm, faces=made)


def stern(s, *how, **more):
    """Like Ship.tail, with a flame for the small nozzle where that makes one."""
    before = set(s.bm.faces)
    s.tail(*how, **more)
    hot = [f for f in s.bm.faces if f not in before and f[s.tone] == GLOW]
    if hot:
        spots = [v.co for f in hot for v in f.verts]
        xs, ys = [p.x for p in spots], [p.z for p in spots]
        s.fire((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, max(-p.y for p in spots) - .02, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2, False)


def sealed(s, make, tone, trim=DARK):
    """Runs make, and turns all the glass it built into plating."""
    before = set(s.bm.faces)
    make()
    for f in s.bm.faces:
        if f not in before and f[s.tone] == GLASS:
            f[s.tone] = tone


def tooth(s, x, y, z, long, wide, mirror=True):
    """A pointed tooth. long below 0 hangs it down."""
    s.lathe(x, y, z, [(0, wide), (long, .012)], [LIGHT], axis="y", sides=4, mirror=mirror)


def eye(s, x, y, z, way, r, mirror=True):
    """A bulging eye on the skin at x, y, z that looks along way."""
    d = Vector(way).normalized()
    at = lambda q: (x + d.x * q, y + d.y * q, z + d.z * q)
    horn(s, [(*at(-.12), r * 1.2), (*at(.05), r * 1.2), (*at(.05 + r * .45), r * .8), (*at(.05 + r * .7), r * .2)], [DARK, GLASS], mirror=mirror, caps=(DARK, GLASS))


def fenrir():
    """The giant wolf: jaws that never close, ears up, fur on end."""
    s = Rich("fenrir_01", palette("4f5b70", "2a3140", "e4edf7", glass="ffc23e", glow="ff3355"))
    mouth = lambda skin, inside: lambda i, j: GLOW if j == inside else DARK if j == 2 else skin if j < 2 else SHADE
    # A wolf's head: a short muzzle, a steep step up to the forehead, and a lower jaw that ends before the nose does.
    s.hull([(-6.05, .24, .38, .3, .34, .1, -.02, .02), (-5.75, .32, .48, .4, .42, .1, -.06, .03), (-5.0, .36, .62, .54, .46, .08, -.1, .04), (-4.55, .56, 1.0, .84, .7, .04, -.18, .05), (-4.0, .66, 1.16, .92, .74, -.04, -.3, .06)], mouth(BODY, 4))
    s.hull([(-5.6, .22, .32, .2, -.6, -.68, -.8, .02), (-5.0, .42, .56, .38, -.62, -.74, -.96, .03), (-4.2, .76, .96, .66, -.54, -.72, -1.08, .05), (-3.6, .9, 1.12, .8, -.4, -.68, -1.06, .05)], mouth(ACCENT, 0))
    s.box(0, .32, -6.08, .4, .24, .3, DARK, .8, mirror=False)  # the nose
    h = s.hull([(-4.1, .62, 1.12, .9, .48, -.12, -1.0, .06), (-2.4, .74, 1.3, .95, .64, -.12, -1.04, .08), (0, .68, 1.18, .85, .62, -.1, -.98, .1), (2.2, .44, .76, .56, .4, -.06, -.76, .08), (3.6, .2, .34, .24, .16, -.04, -.36, .04)], paint())
    s.panel(h(1, 1), SHADE, .16)
    # Fangs in front, and only a few teeth behind them.
    for x, z, long, wide in ((.32, -5.75, -.6, .13), (.42, -5.2, -.26, .1), (.52, -4.85, -.3, .11)):
        tooth(s, x, -.04, z, long, wide)
    for x, z, long, wide in ((.24, -5.45, .5, .11), (.48, -4.75, .26, .1)):
        tooth(s, x, -.68, z, long, wide)
    horn(s, [(.5, .5, -5.0, .05, .04), (.72, .58, -4.7, .14, .09), (.98, .62, -4.2, .04, .04)], [GLASS], caps=(GLASS, GLASS))  # narrow eyes
    s.canopy(-4.0, -1.5, .56, .34, .62, .72, BODY)
    # Ears, and the fur that stands up behind them.
    horn(s, [(.62, .45, -1.5, .17, .42), (.74, 1.02, -1.5, .13, .32), (.86, 1.78, -1.42, .012)], [BODY, ACCENT])
    leaf(s, [(-1.0, -.05), (-.35, .74), (-.1, .56), (.35, .62), (.5, .4), (1.0, .4), (1.2, .18), (2.2, .02), (2.2, -.25), (1.0, -.2)], 0, .56, 0, .09, ACCENT, SHADE, mirror=False)
    for i, (z, out) in enumerate(((-2.5, 1.15), (-1.55, 1.7), (-.6, 2.15))):
        s.plate([(.9 - .05 * i, .22 - .1 * i, z, z + 1.5, .13), (.95 + out, .12 - .2 * i, z + 1.9, z + 2.3, .02)], ACCENT if i == 1 else BODY, SHADE)
    s.engine(1.9, -.5, -.5, 3.1, .54, SHADE, kind="cluster", band=DARK)
    s.box(1.3, -.36, .7, .9, .36, 1.6, DARK)
    horn(s, [(0, -.08, 3.1, .22), (0, -.04, 3.7, .38), (0, .12, 4.3, .4), (0, .42, 4.9, .27), (0, .85, 5.4, .02)], [BODY, BODY, ACCENT, ACCENT], mirror=False)  # a bushy tail
    s.number("66", .42, .5, .36)
    s.number("66", -.42, .5, .36)
    return s


def roc():
    """The giant bird: beak first, wings spread, one engine in its claws."""
    s = Ship("roc_01", palette("3b2f55", "241b38", "f0dcb0", glass="ffb84d", glow="b07cff"))
    h = s.hull([(-6.7, .04, .10, .05, -.66, -.74, -.84, .02), (-6.45, .16, .28, .18, -.26, -.48, -.74, .03), (-5.7, .34, .56, .36, .1, -.3, -.6, .04), (-4.7, .5, .82, .54, .32, -.2, -.68, .06), (-3.5, .5, .8, .54, .34, -.2, -.76, .08),
                (-1.5, .78, 1.25, .86, .5, -.16, -.94, .11), (.7, .84, 1.3, .92, .56, -.12, -.96, .13), (1.9, .66, 1.02, .72, .44, -.08, -.8, .1)], paint((0, 1)))
    s.panel(h(4, 1), SHADE, .16)
    s.panel(h(5, 1), ACCENT, .3)
    s.canopy(-5.0, -2.5, .54, .2, .64, .72, BODY)
    y = .1
    s.lathe(0, y, 1.5, [(0, .8), (.3, 1.0), (1.0, 1.06), (1.35, 1.0), (1.9, .78), (2.1, .84), (2.6, .7), (2.4, .5)], [SHADE, BODY, ACCENT, BODY, DARK, METAL, GLOW], sides=12, mirror=False)
    s.fire(0, y, 4.0, .6, .6)
    for a in (48, 132):
        ox, oy = math.sin(math.radians(a)), math.cos(math.radians(a))
        horn(s, [(ox * r, y + oy * r, z, w, t) for r, z, w, t in ((.9, 1.2, .3, .16), (1.34, 2.0, .34, .2), (1.6, 2.9, .24, .17), (1.52, 3.1, .3, .2), (1.4, 3.9, .2, .15), (1.02, 4.7, .03, .03))], [SHADE, BODY, DARK, ACCENT, ACCENT])
    # Arms, then feathers spread like fingers.
    s.plate([(.7, .34, -2.7, .3, .2), (1.55, .74, -2.6, .1, .14), (2.0, .72, -2.3, -.5, .09)], BODY, SHADE)
    for i in range(7):
        a = math.radians(-4 + 15 * i)
        x, z, long = 1.86 - .1 * i, -2.0 + .36 * i, (1.28, 1.42, 1.62, 1.9, 2.1, 2.2, 2.2)[i]
        dx, dz = math.cos(a), math.sin(a)
        out = lambda q, drop, w: (x + dx * long * q, .66 - .055 * i - drop, z + dz * long * q, w, .035)
        horn(s, [out(-.12, 0, .3), out(.45, .06, .33), out(.74, .2, .27), out(1.0, .42, .05)], [SHADE if i % 2 else BODY, SHADE if i % 2 else BODY, ACCENT], sides=4, caps=(SHADE, ACCENT))
    for d, e in ((.3, 1.1), (.52, .7)):  # the crest
        s.plate([(d, .3, -3.2, -2.3, .06, UPRIGHT), (d + .16, .3 + e * .75, -2.2, -1.6, .02, UPRIGHT)], ACCENT, SHADE)
    s.number("15", 0, -.4, .7)
    return s


def yaksha():
    """The guardian of hidden treasure: the pilot in one hull, and the other a golden vault."""
    s = Ship("yaksha_01", palette("138a3e", "0b4526", "e9b233", glass="c9f2ff", glow="ffd84a"))
    sink = s.panel  # hatches in another color would look like patches
    s.panel = lambda faces, tone, inset=.12, depth=-.06: sink(faces, faces[0][s.tone] if depth == -.02 else tone, inset, depth)
    for m, top, trim in ((1, BODY, ACCENT), (-1, ACCENT, BODY)):
        s.hull([(-6.7, .12, .22, .14, -.22, -.36, -.5, .03), (-6.1, .34, .54, .36, .04, -.34, -.7, .06), (-4.6, .46, .74, .5, .26, -.3, -.86, .09), (-2.6, .5, .8, .54, .36, -.28, -.92, .11), (.2, .44, .68, .48, .3, -.26, -.86, .11), (2.6, .28, .44, .3, .14, -.24, -.6, .07), (3.9, .18, .28, .2, .02, -.22, -.44, .04)],
               lambda i, j, top=top, trim=trim: DARK if j == 2 else SHADE if j >= 3 else trim if i == 0 else top, 1.08 * m)
        stern(s, METAL, .05, -.08)
        shell = lambda m=m, top=top: s.canopy(-4.9, -2.3, .52, .18, .62, .72, top, 1.08 * m)
        shell() if m > 0 else sealed(s, shell, ACCENT)
    s.plate([(0, -.24, -2.4, 1.0, .2), (.8, -.24, -2.0, 1.2, .2)], DARK, ACCENT)
    s.plate([(.98, .08, 1.7, 3.6, .1, UPRIGHT), (.075, 1.62, .3, 1.5, .07, UPRIGHT)], BODY, ACCENT)
    s.plate([(1.5, -.24, -1.2, 1.4, .16), (2.4, -.14, -.2, 1.4, .1)], BODY, ACCENT)
    s.engine(2.36, -.1, -.6, 3.0, .62, BODY, kind="disc")
    s.number("30", 1.08, -.9, .46, ACCENT)
    s.lathe(-1.08, .28, -1.2, [(0, .34), (.12, .34), (.16, .2), (.24, .14)], [DARK, METAL, DARK], axis="y", sides=10, mirror=False)  # the lock of the vault
    return s


def seraph():
    """The burning angel: six wings of flame, and a fire down its spine."""
    s = Ship("seraph_01", palette("f0461a", "8f2410", "ffcf3a", glass="35d0f0", glow="ffb52e"))
    h = s.hull([(-7.6, .08, .16, .1, -.34, -.42, -.5, .02), (-6.0, .28, .44, .3, -.08, -.36, -.66, .05), (-3.2, .46, .7, .5, .22, -.3, -.84, .08), (-1.2, .54, .82, .58, .36, -.28, -.9, .1), (.5, .98, 1.5, 1.05, .42, -.26, -.98, .13), (2.0, 1.0, 1.56, 1.08, .38, -.26, -.96, .13), (3.1, .66, 1.05, .74, .2, -.26, -.72, .1)], paint((0,)))
    stern(s)
    s.panel(h(3, 1), DARK, .14)
    s.panel(h(4, 1), SHADE, .24)
    s.cab([(-4.6, .32, .56, .1, .0), (-3.7, .44, .66, .72, .1), (-2.6, .46, .66, .8, .18), (-1.5, .3, .54, .56, .24)], [GLASS, GLASS, BODY])
    # The fire, half sunk into its back.
    y = .4
    s.lathe(0, y, -1.0, [(0, .1), (.4, .4), (.75, .5), (.8, .4)], [BODY, BODY, DARK], sides=10, mirror=False)
    s.lathe(0, y, -.3, [(0, .4), (.6, .44), (1.2, .42), (1.7, .38)], [GLOW, GLOW, GLOW], sides=10, mirror=False)
    s.lathe(0, y, 1.35, [(0, .4), (.05, .5), (.5, .42), (1.3, .08)], [DARK, BODY, BODY], sides=10, mirror=False)
    for z in (.15, .6, 1.05):
        s.arc(0, y, z, [(a, .46, .04, .05) for a in range(-100, 101, 40)], METAL, METAL, plane="up")
    s.engine(1.95, -.02, .1, 3.9, .66, SHADE, kind="cage")
    s.box(1.35, -.1, 1.0, .6, .42, 1.0, DARK)
    # Three pairs of wings like tongues of fire.
    leaf(s, [(.4, -.1), (1.0, .35), (1.3, .85), (2.0, 1.05), (3.5, 1.75), (2.9, 1.05), (4.4, 1.15), (3.3, .5), (3.9, .3), (2.6, -.1)], 1.95, .56, .22, .05, ACCENT, SHADE)
    sheet(s, [(2.4, -.05, .1), (3.12, -.1, 1.6), (2.8, -.08, 1.55), (3.12, -.12, 3.0), (2.4, -.05, 2.3)], [[0, 1, 2], [0, 2, 4], [2, 3, 4]], .05, [ACCENT] * 3, SHADE)
    sheet(s, [(.3, -.3, -5.7), (1.3, -.32, -4.3), (1.05, -.31, -4.35), (1.8, -.34, -3.0), (1.15, -.31, -3.4), (.5, -.3, -2.9)], [[0, 1, 2], [0, 2, 4, 5], [2, 3, 4]], .05, [ACCENT] * 3, SHADE)
    s.number("60", 0, -5.0, .42)
    return s


def azathoth():
    """The horror at the center of everything: a round mouth, too many eyes, and arms that curl."""
    s = Rich("azathoth_01", palette("7b1f70", "480f42", "f2a83a", glass="d8ff6a", glow="6dff5a"))
    h = s.hull([(-5.6, .8, 1.0, .82, -.2, -.46, -.82, .08), (-5.0, 1.0, 1.28, 1.05, .06, -.42, -.98, .12), (-3.2, 1.12, 1.5, 1.15, .42, -.34, -1.06, .17), (-1.0, 1.06, 1.4, 1.05, .54, -.3, -1.04, .18), (1.4, .8, 1.06, .8, .46, -.28, -.94, .15), (3.2, .56, .78, .58, .24, -.28, -.74, .11)], paint())
    s.tail(plain=True)
    s.panel(h(1, 1), SHADE, .16)
    s.panel(h(3, 1), DARK, .2)
    s.canopy(-3.9, -1.4, .62, .3, .66, .72, ACCENT)
    for path in ([(.75, .3, -1.0, .28), (1.08, .82, -.85, .27), (1.28, 1.32, -.4, .24), (1.28, 1.7, .3, .2), (1.08, 1.86, 1.0, .16), (.8, 1.72, 1.5, .11), (.7, 1.42, 1.55, .06), (.78, 1.26, 1.3, .015)],
                 [(.42, .0, 2.3, .28), (.58, .1, 3.2, .27), (.7, .42, 3.95, .23), (.68, .88, 4.4, .17), (.52, 1.22, 4.45, .11), (.38, 1.3, 4.15, .06), (.36, 1.18, 3.9, .015)]):
        horn(s, path, [BODY, BODY, BODY, ACCENT])
    # Arms that reach out to the sides: the front ones curl ahead, the others lie over the engines and hang down outside.
    for path in ([(1.0, -.2, -2.5, .36), (1.9, -.1, -2.65, .31), (2.62, .04, -3.2, .26), (2.92, .16, -4.05, .21), (2.74, .26, -4.85, .16), (2.3, .3, -5.1, .1), (2.05, .28, -4.75, .055), (2.16, .26, -4.45, .015)],
                 [(.8, .2, -.5, .32), (1.8, .66, -.3, .29), (2.62, .5, .35, .24), (2.92, .12, 1.25, .19), (2.88, -.2, 2.2, .14), (2.72, -.24, 2.9, .09), (2.66, -.02, 3.15, .05), (2.68, .16, 2.95, .013)]):
        horn(s, path, [BODY, BODY, BODY, ACCENT], sides=5)
    x, y, w, t = 1.9, -.32, .5, .5
    corner = lambda w, t, z, c=.18: [(a * w - (c if a > 0 else -c) * k, b * t - (c if b > 0 else -c) * (1 - k), z) for a, b, k in ((-1, 1, 1), (1, 1, 1), (1, 1, 0), (1, -1, 0), (1, -1, 1), (-1, -1, 1), (-1, -1, 0), (-1, 1, 0))]
    for m in (1, -1):
        rings = [[(m * x + a, y + b, z) for a, b, z in corner(w * k, t * k, z, .18 * k)] for z, k in ((-1.7, .86), (-1.45, 1), (-.7, 1), (-.6, 1.08), (-.2, 1.08), (-.1, 1), (1.7, .96), (1.8, 1.05), (2.2, 1.05), (2.3, .9), (3.0, .82), (3.1, .9), (3.7, 1.0))]
        look = [DARK, BODY, DARK, ACCENT, DARK, BODY, DARK, ACCENT, DARK, DARK, METAL, METAL]
        faces = s.loft(rings, lambda i, j: look[i])
        s.panel([faces["front"]], DARK, .1, -.3)
        s.panel([faces["back"]], GLOW, .12, -.12)
        for d in (-.22, .22):
            s.box(m * x, y + d, -1.58, .8, .08, .18, METAL, mirror=False)
        s.box(m * x, y, 3.68, .08, .82, .12, METAL, mirror=False)
    s.fire(x, y, 3.55, w * .82, t * .82)
    for z in (-.9, .9):
        s.box(1.2, -.3, z, .8, .5, .9, SHADE)
    # The mouth, with teeth all the way round.
    s.lathe(0, -.46, -5.95, [(.5, .2), (.12, .5), (.0, .62), (.14, .76), (.5, .8)], [DARK, DARK, ACCENT, BODY], sides=12, squash=.72, mirror=False)
    for i in range(10):
        q = math.tau * (i + .5) / 10
        horn(s, [(.53 * math.sin(q), -.46 + .38 * math.cos(q), -5.86, .1), (.36 * math.sin(q), -.46 + .25 * math.cos(q), -6.02, .01)], [LIGHT], sides=4, mirror=False, caps=(LIGHT, LIGHT))
    for spot, way, r in (((.78, .12, -4.75), (.3, 1, -.6), .15), ((1.2, .1, -4.0), (.7, .8, -.3), .2), ((1.36, .1, -2.0), (.8, .8, 0), .22), ((1.9, .2, -2.65), (0, 1, 0), .17), ((.86, .44, .6), (.4, 1, 0), .19)):
        eye(s, *spot, way, r)
    s.number("12", 0, 1.2, .54, ACCENT)
    return s


def sleipnir():
    """The fastest horse of all: an arrow on eight legs."""
    s = Ship("sleipnir_01", palette("16c4d2", "0b7683", "ffbe2e", glass="2a2f45", glow="ffeeb0"))
    h = s.hull([(-7.9, .04, .08, .05, -.42, -.47, -.52, .01), (-6.4, .2, .34, .22, -.22, -.42, -.62, .04), (-4.0, .42, .64, .46, .08, -.36, -.78, .07), (-1.4, .54, .82, .58, .28, -.32, -.88, .09), (.6, .4, .64, .44, .2, -.3, -.76, .08), (2.3, .14, .24, .16, .0, -.26, -.46, .04)], paint((0,)))
    stern(s, METAL, .04, -.06)
    s.panel(h(2, 1), ACCENT, .13)
    s.cab([(-4.5, .3, .54, .13, .07), (-3.2, .4, .64, .69, .17), (-1.6, .3, .54, .8, .28), (.2, .1, .3, .46, .27)], [GLASS, GLASS, BODY])
    s.plate([(.18, -.42, -6.9, -5.6, .07), (1.2, -.52, -5.2, -4.6, .03)], ACCENT, SHADE)
    # Four legs a side, in full gallop, and the engines for hooves.
    for i in range(4):
        z, knee = -2.5 + .85 * i, .16 if i % 2 else -.06
        horn(s, [(.4, -.3, z, .24, .24), (1.1, knee, z + .95, .2, .2), (1.32, knee, z + 1.3, .22, .22), (2.2, -.26, 1.95 + .42 * i, .11, .13)], [BODY, DARK, ACCENT if i % 2 else BODY], sides=5)
    s.engine(2.42, -.26, 1.5, 4.7, .52, BODY, kind="spike")
    for m in (1, -1):  # feathers, as on an arrow
        for a in (0, 120, 240):
            q = math.radians(a)
            ox, oy = math.sin(q), math.cos(q)
            spot = lambda r: (m * 2.42 + ox * r, -.26 + oy * r)
            s.plate([(*spot(.46), 1.7, 3.1, .05, (oy, -ox)), (*spot(1.0 if a == 0 else .82), 2.7, 3.5, .02, (oy, -ox))], ACCENT, SHADE, mirror=False)
    s.plate([(0, .08, -.5, 1.5, .08, UPRIGHT), (0, .95, 1.6, 2.4, .03, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.number("8", 0, -5.0, .42)
    return s


def asterion():
    """The Minotaur: head down, horns first."""
    s = Rich("asterion_01", palette("5a3222", "351b12", "fff0d2", glass="ffcf5a", glow="ff4a38"))
    h = s.hull([(-6.1, .42, .58, .44, -.36, -.58, -.86, .06), (-5.4, .5, .7, .52, -.18, -.54, -.94, .08), (-4.6, .74, 1.02, .74, .06, -.44, -.98, .1), (-3.7, .7, 1.0, .72, .16, -.38, -1.0, .12), (-2.1, 1.0, 1.55, 1.05, .7, -.26, -1.06, .16), (-.6, .94, 1.6, 1.05, 1.22, -.2, -1.06, .18), (1.4, .62, 1.12, .8, .86, -.18, -.98, .16), (3.2, .34, .62, .44, .3, -.18, -.7, .1)], paint())
    stern(s)
    s.panel(h(4, 1), SHADE, .2)
    s.panel(h(5, 1), SHADE, .24)
    s.cab([(-4.7, .4, .66, .1, .02), (-3.9, .48, .72, .8, .12), (-2.8, .48, .72, .98, .3), (-1.5, .4, .66, .98, .6)], [GLASS, GLASS, BODY])
    # One crescent across the very tip of the nose, so that nothing sticks out between the horns.
    side = [(.62, -.6, -6.24, .4, .32), (1.3, -.54, -6.5, .35, .29), (1.8, -.38, -7.05, .27, .23), (1.98, -.08, -7.7, .17, .15), (1.8, .3, -8.35, .02, .02)]
    horn(s, [(-x, *rest) for x, *rest in side[::-1]] + side, [ACCENT] * 4 + [DARK] + [ACCENT] * 4, mirror=False, caps=(ACCENT, ACCENT))
    for y in (.4, -.52):
        s.engine(1.86, y, .4, 4.0, .47, SHADE, kind="cage")
    s.box(1.45, -.06, 1.0, .8, 1.1, .8, DARK)
    s.box(1.2, -.06, 3.0, .7, .5, .4, DARK)
    # Spines down the hump.
    leaf(s, [(-1.6, -.1), (-.5, .42), (-.3, .22), (.6, .5), (.8, .26), (1.7, .42), (1.8, .16), (2.8, .14), (2.6, -.6), (1.2, -.3)], 0, 1.02, 0, .06, SHADE, ACCENT, mirror=False)
    s.plate([(1.1, -.4, -3.0, -1.0, .16), (2.3, -.7, -1.7, -.6, .06)], BODY, ACCENT)
    s.number("29", .62, -.4, .5)
    return s


def bayard():
    """The horse that carried four knights: a long head, a slim back and one great fan."""
    s = Ship("bayard_01", palette("bd5f43", "6b2c1f", "1f6a45", glass="fff3a6", glow="ffe6d0"))
    h = s.hull([(-7.3, .2, .32, .22, -.3, -.42, -.6, .03), (-6.7, .34, .5, .36, -.16, -.4, -.68, .05), (-5.8, .27, .42, .3, -.08, -.38, -.64, .05), (-4.7, .36, .56, .4, .04, -.34, -.66, .06), (-3.6, .46, .72, .5, .12, -.3, -.7, .07), (-1.6, .58, .9, .62, .34, -.24, -.84, .1), (.0, .46, .72, .5, .4, -.1, -.66, .1), (1.1, .2, .32, .22, .52, .34, .12, .06)], paint((0,)))
    s.panel(h(5, 1), ACCENT, .2)
    s.canopy(-3.7, -1.2, .54, .16, .64, .72, BODY)
    s.engine(0, .34, 1.0, 4.7, 1.08, BODY, mirror=False, kind="fan")
    s.plate([(.4, -.24, -5.2, -4.1, .09), (1.45, -.12, -4.1, -3.6, .02)], ACCENT, SHADE)
    # Arms that hold the hoop.
    horn(s, [(.6, -.3, -1.2, .3, .16), (1.3, -.36, .2, .24, .14), (1.42, -.3, 1.6, .2, .14), (1.3, -.26, 2.9, .06, .05)], [SHADE, SHADE, SHADE])
    s.plate([(1.4, -.32, -.6, 1.8, .13), (2.4, -.22, .3, 2.3, .1), (3.0, .2, 1.4, 2.9, .06), (3.14, .75, 2.4, 3.4, .02)], BODY, ACCENT)
    s.plate([(0, 1.66, 1.0, 2.2, .07, UPRIGHT), (0, 2.02, 1.8, 2.8, .02, UPRIGHT)], ACCENT, SHADE, mirror=False)
    s.number("4", 0, -5.3, .4)
    return s


def shoggoth():
    """The big thing behind you: a heap of bubbles with eyes everywhere."""
    s = Rich("shoggoth_01", palette("0f5650", "072f30", "ff5f78", glass="ffe08a", glow="46ffb0"))
    h = s.hull([(-4.6, .7, .95, .74, .06, -.36, -.84, .12), (-3.4, 1.0, 1.3, 1.04, .36, -.3, -1.0, .16), (1.4, 1.0, 1.3, 1.04, .44, -.3, -1.02, .16), (3.1, .7, .94, .74, .2, -.3, -.82, .12)], paint())
    s.tail(plain=True)
    for i in range(4):
        s.box(-.48 + .32 * i, -.3, 3.06, .16, .5, .16, DARK, mirror=False)
    s.panel(h(1, 1), DARK, .2)
    # The front: one big bubble, and smaller ones against it.
    s.lathe(0, -.36, -6.9, [(0, .3), (.2, .72), (.7, 1.06), (1.5, 1.2), (2.3, 1.08), (3.0, .8)], [BODY] * 5, sides=10, squash=.62, mirror=False)
    s.lathe(1.05, -.42, -5.5, [(-.7, .12), (-.5, .42), (0, .62), (.5, .52), (.9, .2)], [BODY, BODY, SHADE, SHADE], sides=9)
    for spot, way, r in (((.0, -.1, -6.78), (0, .4, -1), .26), ((.52, -.42, -6.72), (.4, -.1, -1), .2), ((.42, .14, -6.2), (.4, 1, -.7), .17), ((.98, -.26, -5.98), (.8, .4, -.8), .15), ((.0, .32, -5.5), (0, 1, -.3), .19), ((1.5, -.22, -5.3), (1, .5, -.3), .19)):
        eye(s, *spot, way, r, mirror=spot[0] > 0)
    s.canopy(-3.6, -1.1, .6, .36, .66, .74, BODY)
    # Bubbles on its back, no two the same.
    for x, z, r in ((.1, -.05, .72), (-.5, .95, .52), (.5, 1.2, .6), (-.1, 1.95, .46)):
        s.lathe(x, .36, z, [(-.2, r), (r * .3, r * .95), (r * .62, r * .66), (r * .8, r * .2)], [BODY, BODY, BODY], axis="y", sides=8, mirror=False)
    eye(s, -.5, .72, .95, (-.3, 1, .4), .15, mirror=False)
    eye(s, .62, .8, 1.3, (.4, 1, .4), .19, mirror=False)
    # Shoulders that stare, and what pushes them.
    s.lathe(2.16, -.06, -1.75, [(-.98, .1), (-.9, .36), (-.72, .5), (-.68, .58), (-.3, .84), (-.12, .9), (.3, .84), (.72, .5), (.9, .12)], [GLASS, GLASS, DARK, BODY, BODY, BODY, BODY, DARK], sides=10)
    s.box(1.4, -.1, -1.75, .7, .7, .8, DARK)
    for y in (.32, -.5):
        s.engine(2.3, y, -1.3, 3.7, .46, BODY, sides=8, intake=False)
    for z in (.1, 1.9):
        s.box(1.6, -.1, z, .9, .7, .5, SHADE)
    s.number("40", 0, 2.65, .4)
    return s


def kanthaka():
    """The white horse that ran all night: blankets on its flanks, and wings bent like a W."""
    s = Ship("kanthaka_01", palette("f4f1e8", "27347a", "2f55e0", glass="ffb347", glow="fff0a0"))
    h = s.hull([(-6.6, .26, .44, .3, -.2, -.42, -.62, .04), (-4.8, .46, .7, .5, .16, -.36, -.78, .07), (-2.0, .6, .9, .64, .34, -.3, -.9, .1), (1.2, .56, .86, .6, .38, -.28, -.9, .12), (3.3, .36, .56, .4, .16, -.28, -.68, .09)], paint())
    stern(s)
    s.canopy(-4.4, -1.9, .54, .18, .64, .72, BODY)
    s.plate([(0, -.42, -7.2, -6.1, .1), (1.1, -.44, -7.3, -6.3, .08), (2.05, -.5, -6.7, -5.9, .03)], ACCENT, SHADE)
    for m in (1, -1):
        g = s.hull([(-2.9, .34, .56, .4, .34, -.14, -.6, .05), (-2.5, .5, .78, .5, .66, -.06, -.74, .06), (-1.0, .54, .84, .54, .82, -.02, -.8, .08), (.6, .42, .68, .46, .62, -.06, -.74, .08), (1.6, .3, .5, .36, .36, -.1, -.62, .06)], lambda i, j: DARK if j == 2 else SHADE if j >= 3 else ACCENT if i in (1, 2) else BODY, 1.5 * m, (METAL, DARK))
        s.panel([f for f in s.bm.faces if f[s.tone] == METAL and len(f.verts) == 10 and f.calc_center_median().y > 0], DARK, .07, -.45)  # the air goes in here
        for d in (-.22, .22):
            s.box(1.5 * m + d, -.12, -2.62, .05, .8, .3, METAL, mirror=False)
    s.plate([(2.1, -.16, -1.5, 1.2, .14), (2.62, -.86, -.5, 1.7, .11), (3.12, 1.5, 2.3, 3.6, .03)], BODY, ACCENT)
    s.engine(1.28, -.1, .9, 4.4, .5, BODY, kind="spike")
    s.plate([(0, .3, .6, 2.4, .1, UPRIGHT), (0, .8, 1.9, 3.0, .03, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.number("22", 0, -5.5, .45, ACCENT)
    return s


def mjolnir():
    """Thor's hammer: a blunt split head in front, and the pilot at the top of the handle."""
    s = Rich("mjolnir_01", palette("b3bdcc", "717d90", "a33c17", glass="3a57d6", glow="9fe8ff"))
    # The handle: the cockpit first, then leather wound round it, then a knob.
    stations = [(-4.6, .5, .72, .52, .06, -.34, -.76, .07), (-3.5, .7, .98, .72, .28, -.32, -.92, .1), (-.5, .72, 1.02, .74, .44, -.28, -.98, .13), (.5, .44, .62, .46, .3, -.26, -.76, .09)]
    for i in range(5):
        z = .55 + .5 * i
        stations += [(z, .52, .72, .54, .38, -.24, -.84, .1), (z + .4, .52, .72, .54, .38, -.24, -.84, .1), (z + .42, .42, .6, .44, .28, -.24, -.74, .08), (z + .48, .42, .6, .44, .28, -.24, -.74, .08)]
    stations += [(3.1, .58, .82, .6, .42, -.24, -.88, .12), (3.7, .58, .82, .6, .42, -.24, -.88, .12), (4.0, .42, .6, .44, .26, -.24, -.7, .09)]
    wrap = lambda i: ACCENT if 3 < i < 24 and (i - 4) % 4 in (0, 1) else DARK
    s.hull(stations, lambda i, j: paint()(i, j) if i < 3 or i >= 24 else wrap(i))
    stern(s)
    s.canopy(-3.4, -.8, .58, .32, .64, .72, BODY)
    # The head: two blunt blocks that burn, and an iron bar through both.
    s.hull([(-6.3, 1.05, 1.18, 1.05, .1, -.2, -.56, .1), (-6.0, 1.14, 1.26, 1.14, .28, -.2, -.72, .16), (-4.3, 1.34, 1.46, 1.34, .28, -.2, -.72, .16), (-4.0, 1.2, 1.36, 1.2, .1, -.2, -.56, .1)], lambda i, j: DARK if j == 2 else SHADE if j > 2 else BODY)
    s.engine(2.12, -.08, -7.0, -3.0, .82, BODY, kind="scoop")
    s.mark([(-.1, -5.85), (.34, -5.85), (.12, -5.3), (.36, -5.3), (-.22, -4.45), (-.02, -5.08), (-.3, -5.08)], ACCENT)  # a bolt of lightning
    s.plate([(.5, .24, 2.9, 3.9, .09, UPRIGHT), (1.0, 1.25, 3.8, 4.4, .03, UPRIGHT)], BODY, ACCENT)
    return s


def gungnir():
    """The spear that never misses: a long lance with a leaf of a blade."""
    s = Ship("gungnir_01", palette("d9c39a", "95805a", "0f6076", glass="ffa93d", glow="e6f6ff"))
    h = s.hull([(-8.6, .02, .05, .02, -.42, -.45, -.48, .01), (-7.2, .2, .86, .24, -.24, -.42, -.6, .02), (-6.3, .15, .24, .17, -.24, -.42, -.6, .03), (-4.7, .3, .44, .3, .05, -.4, -.66, .04), (-2.8, .54, .82, .56, .2, -.34, -.82, .06), (.2, .74, 1.3, .8, .42, -.3, -.92, .07), (2.2, .54, .92, .62, .3, -.28, -.78, .07), (3.2, .28, .48, .32, .1, -.28, -.56, .05)], paint((0, 1)))
    stern(s)
    s.panel(h(4, 1), SHADE, .16)
    s.panel(h(5, 1), ACCENT, .3)
    s.canopy(-3.9, -1.4, .54, .16, .64, .72, BODY)
    s.plate([(.9, -.28, -1.0, 1.9, .2), (2.3, -.28, -.1, 1.7, .13)], BODY, ACCENT)
    s.engine(2.55, -.28, -1.0, 3.3, .5, BODY)
    # Blades on the engines and one on the back, cut like the one in front.
    leaf(s, [(-.3, -.1), (.7, .5), (1.9, .95), (3.4, 1.35), (2.7, .6), (2.3, -.1)], 2.6, .1, .3, .05, ACCENT, BODY)
    leaf(s, [(.6, -.1), (1.5, .55), (2.6, 1.0), (4.1, 1.45), (3.4, .65), (3.0, -.2)], 0, .32, 0, .06, ACCENT, BODY, mirror=False)
    s.number("19", 0, .5, .6, ACCENT)
    return s


SHIPS = {f.__name__: f for f in (fenrir, roc, yaksha, seraph, azathoth, sleipnir, asterion, bayard, shoggoth, kanthaka, mjolnir, gungnir)}
