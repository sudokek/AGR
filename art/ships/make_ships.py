"""Builds AGR's own ships. Run in the background, no window:
  blender -b --factory-startup -P make_ships.py -- <folder for the .glb files> <folder for pictures>
It also writes fleet.json there, with every ship's colours and flames for the game.
Coordinates are the game's: x right, y up, z back (the nose points to -z), in metres.
"""
import bpy, bmesh, json, math, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT = range(8)
# How wide and high each kind of engine burns, as shares of its radius, and how far
# along the engine that starts, if not near its end.
FIRE = {"turbine": (.7, .7), "barrel": (.7, .7), "spike": (.82, .82, .61), "cluster": (.85, .85), "ring": (.84, .84, .87), "rotor": (.3, .3), "radial": (.65, .65), "slab": (1.1, .35), "cage": (.8, .8)}
HERE = os.path.dirname(os.path.abspath(__file__))
sys.modules.setdefault("make_ships", sys.modules[__name__])


# How long one unit of the models is in the game, in meters.
M = .6


def fit_pilot(long, wide, high, glass=9.0):
    """What a cockpit of this size, in units, is made smaller by to be one for a single pilot:
    1.40 to 1.80 m long with at least 1.10 m of it glass, 0.60 to 0.90 m wide and up to 0.50 m
    above its rim."""
    long, wide, high, glass = long * M, wide * M, high * M, glass * M
    return (min(1.0, max(max(1.4, min(.81 * long, 1.8)) / long, 1.1 / glass)), min(1.0, min(.6 + .4 * (wide - .58), .9) / wide),
            min(1.0, (.38 + .35 * (high - .32)) / high))


class Ship:
    snug = False  # whether cockpits are brought to the size of one pilot
    foot = 0.0  # wings at least this long at their root get thicker there

    def __init__(self, name, colours):
        self.name, self.colours = name, colours
        self.bm = bmesh.new()
        self.tone = self.bm.faces.layers.int.new("tone")
        self.marks = []
        self.skin = []  # faces that finish() may still give panel lines and hatches
        self.tails, self.tail_of = sum(map(ord, name)), {}
        self.fires = []  # where fire comes out: x, y, z, half width, half height

    def vert(self, p):
        return self.bm.verts.new((p[0], -p[2], p[1]))

    def face(self, verts, tone):
        f = self.bm.faces.new(verts)
        f[self.tone] = tone
        return f

    def loft(self, rings, tones, caps=(DARK, DARK)):
        """Skins a list of rings. tones(i, j) colours side j between ring i and i+1."""
        rows = [[self.vert(p) for p in ring] for ring in rings]
        n, faces = len(rows[0]), {}
        for i in range(len(rows) - 1):
            for j in range(n):
                k = (j + 1) % n
                faces[i, j] = self.face([rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j]], tones(i, j))
        for row, tone, end in ((rows[0], caps[0], "front"), (rows[-1], caps[1], "back")):
            if tone is not None:
                faces[end] = self.face(row, tone)
        # Outward normals now, so that panels sink in rather than stick out.
        bmesh.ops.recalc_face_normals(self.bm, faces=list(faces.values()))
        self.skin += [f for k, f in faces.items() if not isinstance(k, str)]
        return faces

    def hull(self, stations, tones, x=0.0, caps=(DARK, DARK)):
        """A mirrored body. Each station: z, half width at top / middle / bottom,
        then height of top / middle / bottom, then half height of the side strip.
        Sides, both ways round: 0 top, 1 upper slope, 2 side strip, 3 lower slope, 4 belly."""
        rings = []
        for z, wt, wm, wb, ht, hm, hb, strip in stations:
            half = [(wt, ht), (wm, hm + strip), (wm, hm - strip), (wb, hb)]
            ring = [(0.0, ht)] + half + [(0.0, hb)] + [(-a, b) for a, b in reversed(half)]
            rings.append([(x + a, b, z) for a, b in ring])
        side = lambda j: min(j, 9 - j)
        faces = self.loft(rings, lambda i, j: tones(i, side(j)), caps)
        self.back = faces.get("back")
        return lambda i, s: [faces[i, s], faces[i, 9 - s]]

    def panel(self, faces, tone, inset=0.12, depth=-0.06):
        """Sinks a coloured panel into faces."""
        for f in faces:
            if f in self.skin:
                self.skin.remove(f)
            rim = f[self.tone]
            for r in bmesh.ops.inset_region(self.bm, faces=[f], thickness=inset, depth=depth)["faces"]:
                r[self.tone] = rim
            f[self.tone] = tone

    def plate(self, sections, tone, edge=DARK, mirror=True):
        """A wing or fin. Each section: (x, y, z front, z back, thickness), root to tip.
        Its front and back edges are sharpened."""
        if mirror and self.foot:
            sections = self._footed(sections)
        for m in ((1, -1) if mirror else (1,)):
            rings = []
            for x, y, a, b, t, *up in sections:
                c = (b - a) * 0.2
                ux, uy = up[0] if up else (0.0, 1.0)
                pts = [(0, a), (t, a + c), (t, b - c), (0.35 * t, b), (-0.35 * t, b), (-t, b - c), (-t, a + c)]
                rings.append([(m * (x + ux * d), y + uy * d, z) for d, z in pts])
            self.loft(rings, lambda i, j: edge if j in (0, 6, 3) else tone, (tone, edge))

    def _footed(self, sections):
        """Makes a side wing thicker and longer in front where it leaves the body."""
        (x, y, a, b, t, *up), (x1, y1, a1, b1, t1, *_) = sections[:2]
        if up or not .3 <= x <= 1.3 or x1 - x < .9 or b - a < self.foot or not .08 <= t < .24:
            return sections
        k = min(.8 / (x1 - x), .7)
        thin = [p + (q - p) * k for p, q in zip((x, y, a, b, t), (x1, y1, a1, b1, t1))]
        return [(x, y, a - .3, b, min(t * 2, .24)), tuple(thin), *sections[1:]]

    def canopy(self, z0, z1, w, y, h, glass=0.55, tail=DARK, x=0.0):
        """A cockpit bubble: glass in front, solid behind. Its front runs down into the body."""
        if self.snug:
            a, b, c = fit_pilot(z1 - z0, w * 2, h)
            middle, half = (z0 + z1) / 2, (z1 - z0) / 2 * a
            z0, z1, w, h = middle - half, middle + half, w * b, h * c
        rings, n = [], 9
        for i in range(n):
            t = i / (n - 1)
            size = max(math.sin(math.pi * min(t * 0.85 + 0.06, 1.0)) ** 0.7, 0.12)
            rise = max(math.sin(math.pi * (t * 0.8 + 0.05)) ** 0.8, 0.1)
            a, b, z = w * size, h * rise, z0 + (z1 - z0) * t
            half = [(0.45 * a, b), (0.85 * a, 0.62 * b), (a, 0.0), (0.7 * a, -0.25)]
            ring = [(0.0, b * 1.03)] + half + [(0.0, -0.25)] + [(-p, q) for p, q in reversed(half)]
            if i == 0:
                ring = [(p * .4, -.25 + (q + .25) * .25) for p, q in ring]
            rings.append([(x + p, y + q, z) for p, q in ring])
        cut = round(glass * (n - 1))
        self.loft(rings, lambda i, j: GLASS if i == 0 else DARK if min(j, 9 - j) >= 3 or i == cut else GLASS if i < cut else tail, (GLASS, DARK))

    def cab(self, stations, tones, sill=-.25):
        """An angular cockpit of framed windows. Each station: z, half width at the
        roof, half width at the sill, roof height, sill height. tones has one colour
        per gap between stations: GLASS gets a frame, anything else is solid."""
        if self.snug:
            k, q, c = fit_pilot(stations[-1][0] - stations[0][0], max(s[2] for s in stations) * 2, max(s[3] - s[4] for s in stations), stations[tones.index(next(t for t in tones if t != GLASS))][0] - stations[0][0])
            middle = (stations[0][0] + stations[-1][0]) / 2
            stations = [(middle + (z - middle) * k, a * q, b * q, low + (top - low) * c, low) for z, a, b, top, low in stations]
        rings = []
        for z, a, b, top, low in stations:
            half = [(a, top), (b, low), (b * .8, low + sill)]
            rings.append([(x, y, z) for x, y in [(0.0, top)] + half + [(0.0, low + sill)] + [(-x, y) for x, y in reversed(half)]])
        faces = self.loft(rings, lambda i, j: DARK if min(j, 7 - j) >= 2 else tones[i])
        for (i, j), f in [(k, f) for k, f in faces.items() if not isinstance(k, str)]:
            if tones[i] == GLASS and min(j, 7 - j) < 2:
                f[self.tone] = DARK
                self.panel([f], GLASS, .055, -.03)
            elif min(j, 7 - j) < 2:
                self.panel([f], tones[i], .07, .03)

    def tail(self, tone=METAL, inset=.14, depth=-.12, plain=False):
        """Sinks the flat back of the last hull made."""
        spots = [v.co.copy() for v in self.back.verts]
        self.panel([self.back], tone, inset, depth)
        if plain:
            return
        xs, ys, z = [p.x for p in spots], [p.z for p in spots], -spots[0].y
        x, y, w, h = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, max(xs) - min(xs), max(ys) - min(ys)
        style = self.tail_of.setdefault((round(abs(x), 2), round(w, 2)), (self.tails + len(self.tail_of)) % 4)
        z -= .05
        if w < .9 or style == 0:
            self.lathe(x, y, z, [(-.1, h * .36), (.08, h * .36), (.08, h * .24), (-.02, h * .2)], [DARK, METAL, DARK, GLOW], sides=8, mirror=False)
        elif style == 1:
            for i in range(5):
                self.box(x + w * .15 * (i - 2), y, z, w * .06, h * .5, .16, DARK, mirror=False)
        elif style == 2:
            for i in range(3):
                self.box(x, y + h * .19 * (i - 1), z, w * .5, h * .08, .16, DARK, mirror=False)
        else:
            self.box(x, y + h * .14, z, w * .5, h * .12, .16, LIGHT, mirror=False)
            self.box(x, y - h * .14, z, w * .4, h * .1, .16, ACCENT, mirror=False)

    def engine(self, x, y, z0, z1, r, tone=DARK, sides=10, squash=1.0, intake=True, mirror=True, band=ACCENT, kind="turbine"):
        """Any engine, on the same mount: centre x, y, from z0 back to z1, radius r.
        kinds: turbine, barrel, spike, cluster, ring, rotor, radial, slab, cage, fan,
        scoop, claws, coil, hot_rod, disc."""
        if kind in FIRE:
            wide, high, start = (*FIRE[kind], .96)[:3]
            self.fire(x, y, z0 + (z1 - z0) * start, r * wide, r * high * squash, mirror)
        if kind != "turbine":
            for m in ((1, -1) if mirror else (1,)):
                getattr(self, "_" + kind)(m * x, y, z0, z1 - z0, r, tone, band)
            return
        l = z1 - z0
        steps = ([(0.12, 0.55), (0.0, 0.8)] if intake else [(0.0, 0.25)]) + [(0.12, 1.0), (0.3, 1.04), (0.38, 1.04), (0.72, 0.98), (0.8, 0.82), (0.87, 0.93), (0.9, 0.8), (1.0, 0.92), (1.0, 0.74), (0.86, 0.6)]
        for m in ((1, -1) if mirror else (1,)):
            rings = [[(m * x + r * k * math.cos(math.tau * (q + 0.5) / sides), y + r * k * squash * math.sin(math.tau * (q + 0.5) / sides), z0 + l * t)
                      for q in range(sides)] for t, k in steps]
            o = 2 if intake else 1
            look = {o: tone, o + 1: band, o + 2: tone, o + 3: DARK, o + 4: METAL, o + 5: DARK, o + 6: METAL, o + 7: METAL, o + 8: GLOW}
            self.loft(rings, lambda i, j: look.get(i, DARK), (DARK, GLOW))
            if intake and r >= .4:
                self.lathe(m * x, y, z0 + l * .13, [(-l * .1, r * .06), (0, r * .3)], [METAL], sides=6, squash=squash, mirror=False)

    def fire(self, x, y, z, w, h, mirror=True):
        for m in ((1, -1) if mirror and x else (1,)):
            self.fires.append([round(v, 2) for v in (m * x, y, z, w, h)])

    def spoke(self, x, y, angle, r0, r1, z0, z1, thick, tone, lean=0.0, tip=1.0):
        """A bar pointing out from an engine's middle. lean pushes its tip back."""
        a = math.radians(angle)
        ox, oy, sx, sy = math.sin(a), math.cos(a), math.cos(a), -math.sin(a)
        rings = []
        for q, push, k in ((r0, 0, 1), (r1, lean, tip)):
            rings.append([(x + ox * q + sx * d * thick * k, y + oy * q + sy * d * thick * k, zz + push) for d, zz in ((-1, z0), (1, z0), (1, z1), (-1, z1))])
        self.loft(rings, lambda i, j: tone, (tone, tone))

    def _spin(self, x, y, z, l, r, steps, tones, sides=10):
        self.lathe(x, y, z, [(a * l, b * r) for a, b in steps], tones, sides=sides, mirror=False)

    def _barrel(self, x, y, z, l, r, tone, band):
        """Short and very fat."""
        self._spin(x, y, z, l, r, [(.1, .56), (.0, .82), (.12, 1.08), (.36, 1.2), (.44, 1.2), (.66, 1.1), (.82, .84), (.87, .9), (1.0, .76), (.94, .56)], [DARK, DARK, tone, band, tone, DARK, METAL, METAL, GLOW], 14)

    def _spike(self, x, y, z, l, r, tone, band):
        """Fire runs down a bare metal spike instead of out of a bell."""
        self._spin(x, y, z, l, r, [(.1, .6), (.0, .84), (.1, 1.0), (.24, 1.04), (.32, 1.04), (.56, 1.0), (.64, .9), (.6, .66)], [DARK, DARK, tone, band, tone, METAL, GLOW])
        self._spin(x, y, z, l, r, [(-.16, .04), (.1, .5)], [METAL], 8)
        self._spin(x, y, z, l, r, [(.61, .54), (.7, .5), (.74, .43), (.86, .26), (1.0, .05)], [METAL, GLOW, METAL, DARK])

    def _cluster(self, x, y, z, l, r, tone, band):
        """Five thin rockets strapped together."""
        for i in range(5):
            a = math.tau * i / 4 + math.pi / 4
            q, back = (0, .0) if i == 4 else (.58 * r, .08)
            self._spin(x + q * math.sin(a), y + q * math.cos(a), z + back * l, l * (1 - back), r * .4, [(0, .3), (.14, 1), (.76, 1), (.82, .7), (1, 1.05), (.94, .7)], [band, tone, DARK, METAL, GLOW], 6)
        for at in (.26, .62):
            self._spin(x, y, z, l, r, [(at, .6), (at + .01, 1.02), (at + .08, 1.02), (at + .09, .6)], [DARK, DARK, DARK], 8)

    def _ring(self, x, y, z, l, r, tone, band):
        """A hollow hoop that burns on the inside, with a core on struts."""
        rings, n = [], 14
        for a, b in ((.1, .8), (.0, .92), (.16, 1.12), (.5, 1.14), (.6, 1.14), (.9, 1.0), (.88, .84), (.5, .8), (.1, .8)):
            rings.append([(x + r * b * math.cos(math.tau * (q + .5) / n), y + r * b * math.sin(math.tau * (q + .5) / n), z + a * l) for q in range(n)])
        look = [DARK, DARK, tone, band, tone, METAL, GLOW, DARK]
        self.loft(rings, lambda i, j: look[i], (None, None))
        self._spin(x, y, z, l, r, [(-.08, .05), (.16, .32), (.6, .36), (.8, .22), (1.0, .26), (.95, .16)], [METAL, tone, DARK, METAL, GLOW], 8)
        for a in (30, 150, 270):
            self.spoke(x, y, a, r * .28, r * .84, z + l * .3, z + l * .52, r * .07, DARK)

    def _rotor(self, x, y, z, l, r, tone, band):
        """Two rows of bare swept blades behind a slim pod."""
        self._spin(x, y, z, l, r, [(.0, .12), (.1, .42), (.3, .56), (.36, .56), (.6, .5), (.8, .4), (1.0, .3), (.95, .2)], [DARK, tone, band, tone, DARK, METAL, GLOW], 8)
        for row, count, out in ((.62, 7, 1.3), (.78, 5, 1.12)):
            for i in range(count):
                self.spoke(x, y, 360 * i / count + row * 90, r * .36, r * out, z + l * row, z + l * (row + .09), r * .05, band if row < .7 else METAL, l * .13, .6)

    def _radial(self, x, y, z, l, r, tone, band):
        """Seven fat cylinders round a crankcase."""
        self._spin(x, y, z, l, r, [(.0, .1), (.08, .34), (.16, .5), (.5, .56), (.56, .8), (.66, .84), (.78, .62), (1.0, .8), (1.0, .64), (.9, .52)], [METAL, DARK, tone, band, band, DARK, METAL, METAL, GLOW], 10)
        for i in range(7):
            a = 360 * i / 7
            self.spoke(x, y, a, r * .42, r * .92, z + l * .2, z + l * .44, r * .17, METAL)
            self.spoke(x, y, a, r * .9, r * 1.12, z + l * .17, z + l * .47, r * .21, tone)

    def _slab(self, x, y, z, l, r, tone, band):
        """A wide flat burner with a slot of fire."""
        def ring(at, w, h):
            w, h = w * r, h * r
            return [(x + a * w, y + b * h, z + at * l) for a, b in ((-1, .4), (-.8, 1), (.8, 1), (1, .4), (1, -.4), (.8, -1), (-.8, -1), (-1, -.4))]
        look = [DARK, tone, band, tone, DARK, METAL]
        faces = self.loft([ring(0, 1.05, .4), ring(.06, 1.25, .56), ring(.3, 1.3, .62), ring(.38, 1.3, .62), ring(.72, 1.2, .56), ring(.78, 1.05, .46), ring(1, 1.25, .5)], lambda i, j: look[i])
        self.panel([faces["back"]], GLOW, r * .1, -r * .12)
        self.panel([faces["front"]], DARK, r * .1, -r * .2)
        for d in (-.5, 0, .5):
            self.box(x + d * r, y, z + l, r * .09, r * .8, r * .2, METAL, mirror=False)

    def _cage(self, x, y, z, l, r, tone, band):
        """A bare burning core inside a frame of rods."""
        self._spin(x, y, z, l, r, [(.0, .3), (.06, .86), (.2, .98), (.24, .98), (.26, .5)], [DARK, tone, band, DARK], 8)
        self._spin(x, y, z, l, r, [(.2, .3), (.3, .46), (.42, .34), (.54, .46), (.7, .3)], [GLOW, GLOW, GLOW, GLOW], 8)
        self._spin(x, y, z, l, r, [(.66, .5), (.7, .96), (.78, .96), (.84, .7), (1.0, .9), (.94, .66)], [DARK, tone, DARK, METAL, GLOW], 8)
        for i in range(6):
            self.spoke(x, y, 60 * i, r * .8, r * .94, z + l * .2, z + l * .72, r * .07, METAL)

    def _fan(self, x, y, z, l, r, tone, band):
        """One huge fan in a short duct, and a slim core behind it."""
        rings, n = [], 14
        for a, b in ((.03, 1.1), (.0, 1.2), (.1, 1.3), (.2, 1.3), (.26, 1.3), (.42, 1.14), (.4, 1.04), (.03, 1.1)):
            rings.append([(x + r * b * math.cos(math.tau * (q + .5) / n), y + r * b * math.sin(math.tau * (q + .5) / n), z + a * l) for q in range(n)])
        look = [METAL, tone, tone, band, tone, DARK, DARK]
        self.loft(rings, lambda i, j: look[i], (None, None))
        self._spin(x, y, z, l, r, [(-.04, .04), (.06, .3), (.2, .4), (.44, .62), (.5, .62), (.74, .54), (.82, .4), (.86, .5), (1.0, .64), (.95, .46)], [band, METAL, DARK, tone, band, tone, DARK, METAL, GLOW], 10)
        for i in range(10):
            self.spoke(x, y, 36 * i, r * .28, r * 1.08, z + l * .1, z + l * .15, r * .11, METAL, l * .05, 1.3)

    def _scoop(self, x, y, z, l, r, tone, band):
        """A tall open mouth that leans forward to ram the air in, narrowing to a round burner."""
        lean = lambda b, top, low: (top + low) / 2 + (top - low) / 2 * b
        def ring(top, low, w, h, cut, up=0.0):
            # A box with its corners cut off. Its top is as far forward as top says, its bottom as low.
            spots = [(-w + cut, h), (w - cut, h), (w, h - cut), (w, cut - h), (w - cut, -h), (cut - w, -h), (-w, cut - h), (-w, h - cut)]
            return [(x + a * r, y + (b + up) * r, z + lean(b / h, top, low) * l) for a, b in spots]
        self.loft([ring(.36, .4, .5, .5, .29), ring(.12, .27, .9, .9, .2, .06), ring(.0, .17, .98, 1.0, .2, .08), ring(.0, .17, 1.12, 1.14, .26, .08), ring(.05, .21, 1.18, 1.2, .3, .08), ring(.2, .3, 1.16, 1.18, .34, .07),
                   ring(.25, .34, 1.13, 1.15, .36, .06), ring(.5, .52, .96, .96, .5), ring(.64, .64, .8, .8, .47), ring(.66, .66, .6, .6, .35)],
                  lambda i, j: [DARK, DARK, METAL, METAL, tone, band, tone, tone, DARK][i], (GLOW, DARK))
        for at in (-.32, .32):
            # Blades that split the air.
            blade = lambda push, thick: [(x + (at + d * thick) * r, y + (b * .93 + .07) * r, z + (lean(b, .05, .21) + push) * l) for d, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
            self.loft([blade(.0, .012), blade(.03, .045), blade(.16, .045)], lambda i, j: METAL, (METAL, DARK))
        for i in range(3):
            # Gills on both sides let out what is too much.
            for side in (1, -1):
                self.box(x + side * 1.0 * r, y + .02 * r, z + (.42 + i * .05) * l, r * .16, r * (.9 - i * .14), l * .022, DARK, mirror=False)
        self._spin(x, y, z, l, r, [(.62, .5), (.66, .84), (.78, .88), (.83, .72), (1.0, .92), (1.0, .8), (.86, .6)], [DARK, METAL, DARK, METAL, METAL, GLOW], 12)

    def _claws(self, x, y, z, l, r, tone, band):
        """Four talons closing round the fire."""
        self._spin(x, y, z, l, r, [(.06, .3), (.0, .5), (.1, .8), (.3, .88), (.36, .88), (.5, .74), (.62, .56), (.6, .4)], [DARK, DARK, tone, band, tone, METAL, GLOW], 8)
        self._spin(x, y, z, l, r, [(.56, .3), (.72, .22), (.92, .04)], [GLOW, GLOW], 6)
        for i in range(4):
            a = math.tau * i / 4 + math.pi / 4
            ox, oy, sx, sy = math.sin(a), math.cos(a), math.cos(a), -math.sin(a)
            rings = []
            for at, rad, w, h in ((.16, .84, .26, .12), (.4, 1.12, .3, .16), (.66, 1.22, .24, .15), (.86, 1.0, .15, .11), (1.0, .66, .03, .03)):
                rings.append([(x + r * (ox * (rad + q * h) + sx * p * w), y + r * (oy * (rad + q * h) + sy * p * w), z + at * l) for p, q in ((-1, -1), (-.6, 1), (.6, 1), (1, -1))])
            self.loft(rings, lambda i, j: [tone, tone, band, METAL][i] if j < 3 else DARK, (DARK, METAL))

    def _coil(self, x, y, z, l, r, tone, band):
        """Rings of bare coil that glow between the windings."""
        steps, tones = [(.0, .34), (.05, .66), (.1, .7)], [DARK, tone]
        for i in range(5):
            a = .13 + i * .125
            steps += [(a, .66), (a + .01, .98 + .05 * (i % 2)), (a + .065, .98 + .05 * (i % 2)), (a + .075, .66)]
            tones += [GLOW, METAL if i % 2 else band, METAL if i % 2 else tone, METAL if i % 2 else band]
        steps += [(.78, .66), (.84, .78), (1.0, .92), (.94, .66)]
        tones += [GLOW, DARK, METAL, GLOW]
        self._spin(x, y, z, l, r, steps, tones, 8)
        for i in range(3):
            self.spoke(x, y, 120 * i + 60, r * .9, r * 1.14, z + l * .1, z + l * .82, r * .1, DARK)

    def _hot_rod(self, x, y, z, l, r, tone, band):
        """A V8 with a blower on top and open pipes down the sides."""
        self.box(x, y - r * .3, z + l * .42, r * 1.1, r * .9, l * .72, DARK, mirror=False)
        self.box(x, y + r * .42, z + l * .4, r * .8, r * .5, l * .44, tone, mirror=False)
        self.box(x, y + r * .86, z + l * .34, r * .9, r * .42, l * .24, band, .8, mirror=False)
        self.box(x, y + r * .9, z + l * .21, r * .7, r * .2, l * .04, DARK, mirror=False)
        for m in (1, -1):
            rings = [[(x + m * r * a, y + r * b, zz) for a, b in ((.34, .42), (.7, .66), (.98, .34), (.62, .02))] for zz in (z + l * .08, z + l * .72)]
            self.loft(rings, lambda i, j: tone, (METAL, METAL))
            for i in range(4):
                zz = z + l * (.16 + .15 * i)
                rings = [[(x + m * r * (a + p * .1), y + r * (b + q * .1), zz + l * c + d * l * .025) for p, q, d in ((-1, 1, -1), (1, 1, -1), (1, -1, 1), (-1, -1, 1))] for a, b, c in ((.7, .2, 0), (1.06, .0, .02), (1.18, -.2, .11))]
                self.loft(rings, lambda i, j: METAL, (METAL, GLOW))
        self._spin(x, y - r * .1, z, l, r, [(-.02, .1), (.0, .46), (.05, .46), (.06, .2)], [METAL, band, DARK], 10)
        self._spin(x, y - r * .1, z, l, r, [(.74, .4), (.8, .62), (.86, .5), (1.0, .72), (.95, .5)], [DARK, METAL, METAL, GLOW], 10)

    def _disc(self, x, y, z, l, r, tone, band):
        """A turbine lying flat, with a wide slot of fire behind it."""
        c, n, rings = z + l * .4, 14, []
        for b, h in ((.36, -.3), (.9, -.42), (1.24, -.2), (1.26, 0), (1.24, .2), (.92, .42), (.6, .46), (.5, .34), (.2, .5)):
            rings.append([(x + r * b * math.cos(math.tau * (q + .5) / n), y + h * r, c + l * .31 * b * math.sin(math.tau * (q + .5) / n)) for q in range(n)])
        look = [DARK, tone, band, band, tone, tone, DARK, METAL]
        self.loft(rings, lambda i, j: look[i], (DARK, METAL))
        def ring(at, w, h):
            return [(x + a * w * r, y + b * h * r, z + at * l) for a, b in ((-1, .5), (-.8, 1), (.8, 1), (1, .5), (1, -.5), (.8, -1), (-.8, -1), (-1, -.5))]
        faces = self.loft([ring(.62, .9, .24), ring(.8, .94, .28), ring(.84, .8, .22), ring(1.0, 1.0, .32)], lambda i, j: [tone, DARK, METAL][i])
        self.panel([faces["back"]], GLOW, r * .08, -r * .12)

    def box(self, x, y, z, sx, sy, sz, tone, taper=1.0, mirror=True):
        for m in ((1, -1) if mirror and x else (1,)):
            rings = [[(m * x + a * sx * k / 2, y + b * sy * (k if b > 0 else 1) / 2, zz) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
                     for zz, k in ((z - sz / 2, taper), (z + sz / 2, 1.0))]
            self.loft(rings, lambda i, j: tone, (tone, tone))

    def vents(self, x, y, z, w, l, n, rise=0.0):
        """A row of dark slats, following a surface that climbs by rise."""
        for i in range(n):
            t = i / max(n - 1, 1)
            self.box(x, y + rise * t, z + l * t, w, 0.12, l / n * 0.55, DARK, 0.8)

    def lathe(self, x, y, z, steps, tones, axis="z", sides=12, squash=1.0, mirror=True):
        """A turned shape. steps: (distance along the axis, radius). axis "y" stands it up."""
        for m in ((1, -1) if mirror and x else (1,)):
            rings = []
            for along, rad in steps:
                ring = [(rad * math.cos(math.tau * (q + .5) / sides), rad * squash * math.sin(math.tau * (q + .5) / sides)) for q in range(sides)]
                rings.append([(m * x + a, y + b, z + along) if axis == "z" else (m * x + a, y + along, z + b) for a, b in ring])
            self.loft(rings, lambda i, j: tones[i], (tones[0], tones[-1]))

    def arc(self, x, y, z, points, tone, edge=ACCENT, plane="flat", mirror=False):
        """A curved beam. points: (angle in degrees, radius, half width, half height).
        0 degrees is ahead and 90 is right. plane "up" stands it across the ship, 0 being up."""
        for m in ((1, -1) if mirror else (1,)):
            rings = []
            for deg, rad, w, h in points:
                a, ring = math.radians(deg), []
                for d, u in ((-w, 0), (-w * .5, h), (w * .5, h), (w, 0), (w * .5, -h), (-w * .5, -h)):
                    q = rad + d
                    ring.append((m * (x + q * math.sin(a)), y + u, z - q * math.cos(a)) if plane == "flat" else (m * (x + q * math.sin(a)), y + q * math.cos(a), z + u))
                rings.append(ring)
            closed = abs(points[-1][0] - points[0][0]) >= 360
            self.loft(rings, lambda i, j: edge if j in (2, 3) else tone, (None, None) if closed else (edge, edge))

    def mark(self, points, tone):
        """A flat painted shape, (x, z) points seen from above, laid on the hull."""
        self.marks.append((points, tone))

    def number(self, text, x, z, size, tone=LIGHT):
        """A racing number, readable from behind."""
        w, l, t = size * .5, size, size * .15
        bars = {"a": (0, 0, w, t), "g": (0, (l - t) / 2, w, t), "d": (0, l - t, w, t), "f": (0, 0, t, l / 2), "b": (w - t, 0, t, l / 2), "e": (0, l / 2, t, l / 2), "c": (w - t, l / 2, t, l / 2)}
        lit = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
        left = x - (len(text) * w * 1.35 - w * .35) / 2
        for i, digit in enumerate(text):
            for bar in lit[digit]:
                a, b, bw, bl = bars[bar]
                a, b = left + i * w * 1.35 + a, z - l / 2 + b
                self.mark([(a, b), (a + bw, b), (a + bw, b + bl), (a, b + bl)], tone)

    def emblem(self, x, z, size, points=5, inner=.45, tone=LIGHT, back=None):
        """A star badge, on a disc if back is a tone. inner 1 makes a plain shape."""
        if back is not None:
            self.mark([(x + size * 1.25 * math.sin(math.tau * i / 16), z - size * 1.25 * math.cos(math.tau * i / 16)) for i in range(16)], back)
        self.mark([(x + size * (inner if i % 2 else 1) * math.sin(math.pi * i / points), z - size * (inner if i % 2 else 1) * math.cos(math.pi * i / points)) for i in range(points * 2)], tone)

    def _paint_marks(self):
        self.bm.normal_update()
        tree = BVHTree.FromBMesh(self.bm)
        for n, (points, tone) in enumerate(self.marks):
            cx, cz = sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points)
            spots = []
            for x, z in points + [(cx, cz)]:
                hit = tree.ray_cast(Vector((x, -z, 9)), Vector((0, 0, -1)))[0]
                spots.append(None if hit is None else self.bm.verts.new((x, -z, hit.z + .03 + .008 * (n % 3))))
            if None in spots:
                print(f"SHIP {self.name}: a mark at {cx:.1f},{cz:.1f} misses the hull")
                continue
            for i in range(len(points)):
                f = self.face([spots[i], spots[(i + 1) % len(points)], spots[-1]], tone)
                f.normal_update()
                if f.normal.z < 0:
                    f.normal_flip()

    def detail(self, budget=2050):
        """Panel lines and hatches on the biggest plain faces, those seen from above
        first, until the ship is as detailed as the Lowpoly Sci-Fi Racer ones."""
        self.bm.normal_update()
        groups = {}
        for f in self.skin:
            c = f.calc_center_median()
            if f[self.tone] in (BODY, SHADE, ACCENT):
                groups.setdefault((round(abs(c.x), 2), round(c.y, 2), round(c.z, 2)), []).append(f)
        worth = lambda g: g[0].calc_area() * (1.4 + g[0].normal.z)
        used = sum(len(f.verts) - 2 for f in self.bm.faces) + sum(len(m[0]) for m in self.marks)
        for n, group in enumerate(sorted(groups.values(), key=worth, reverse=True)):
            if used >= budget:
                break
            for f in group:
                thin = f.calc_area() / max(e.calc_length() for e in f.edges)
                if thin < .16:
                    continue
                tone = f[self.tone]
                rim, line = min(.11, thin * .16), min(.035, thin * .07)
                self.panel([f], tone, rim, 0)
                self.panel([f], DARK, line, -.015)
                for e in f.edges:
                    for q in e.link_faces:
                        if q != f:
                            q[self.tone] = DARK
                f[self.tone] = {BODY: BODY, SHADE: SHADE, ACCENT: ACCENT}[tone]
                used += 16
                if self.marked(f):
                    continue
                if n % 3 == 1 and thin > .4:  # a hatch
                    self.panel([f], {BODY: SHADE, SHADE: BODY, ACCENT: ACCENT}[tone], thin * .2, -.02)
                    used += 8
                elif n % 3 == 2 and thin > .3:  # louvres, across the longer way
                    self.louvres(f, thin)
                    used += 36

    def marked(self, f):
        """Whether a number or badge is painted over this face."""
        xs, zs = [v.co.x for v in f.verts], [-v.co.y for v in f.verts]
        return f.normal.z > .2 and any(min(xs) < max(p[0] for p in m) and max(xs) > min(p[0] for p in m) and min(zs) < max(p[1] for p in m) and max(zs) > min(p[1] for p in m) for m, _ in self.marks)

    def louvres(self, f, thin):
        c, up = f.calc_center_median(), f.normal.copy()
        along = max(f.edges, key=lambda e: e.calc_length())
        along = (along.verts[1].co - along.verts[0].co)
        along = (along - up * along.dot(up)).normalized()
        if along.y > 0:
            along = -along
        across = up.cross(along)
        w, step = thin * .22, thin * .15
        for i in (-1, 0, 1):
            m = c + along * (step * i)
            corner = lambda a, b, u: self.bm.verts.new(m + across * (w * a) + along * (step * .3 * b) + up * u)
            low = [corner(a, b, -.02) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            top = [corner(a, b, .05 if b < 0 else .015) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for k in range(4):
                self.face([low[k], low[(k + 1) % 4], top[(k + 1) % 4], top[k]], DARK)
            self.face(top, DARK)

    def finish(self, folder, budget=2050, paint=True):
        """Writes the .glb. budget is how many triangles panel lines may take it up
        to. paint=False leaves the material out: the game paints ships itself."""
        self.detail(budget)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self._paint_marks()
        bmesh.ops.triangulate(self.bm, faces=self.bm.faces)
        uv = self.bm.loops.layers.uv.new("UVMap")
        for f in self.bm.faces:
            f.smooth = False
            for loop in f.loops:
                loop[uv].uv = ((f[self.tone] + 0.5) / 8, 0.5)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        mat = bpy.data.materials.new(self.name)
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Roughness"].default_value = 0.55
        shader.inputs["Metallic"].default_value = 0.1
        for socket, lit in (("Base Color", False), ("Emission Color", True)):
            image = bpy.data.images.new(f"{self.name}_{'glow' if lit else 'paint'}", 64, 8)
            px = []
            for _ in range(8):
                for cx in range(64):
                    tone = cx // 8
                    c = self.colours[tone]
                    k = {GLOW: 1.0, GLASS: 0.12, LIGHT: 0.9}.get(tone, 0.0) if lit else 1.0
                    px += [c[0] * k, c[1] * k, c[2] * k, 1.0]
            image.pixels = px
            image.pack()
            tex = nodes.new("ShaderNodeTexImage")
            tex.image, tex.interpolation = image, "Closest"
            links.new(tex.outputs["Color"], shader.inputs[socket])
        shader.inputs["Emission Strength"].default_value = 1.0
        mesh.materials.append(mat)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=os.path.join(folder, self.name + ".glb"), use_selection=True, export_format="GLB", export_yup=True, export_materials="EXPORT" if paint else "NONE")
        d = obj.dimensions
        print(f"SHIP {self.name} tris={len(mesh.polygons)} wide={d.x:.1f} long={d.y:.1f} high={d.z:.1f}")
        return obj


def rgb(text):
    return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))


def palette(body, shade, accent, glass="35d0f0", glow="6fd8ff", light="ffffff"):
    return [rgb(c) for c in (body, shade, "23242a", accent, glass, glow, "7d828c", light)]


def nike():
    """A needle with forward-swept wings."""
    s = Ship("nike_01", palette("18a07a", "0f6f58", "fff4c2", glow="6fffd0"))
    side = lambda i, j: DARK if j == 2 else SHADE if j >= 3 else ACCENT if i == 1 and j < 2 else BODY
    h = s.hull([(-7.9, .12, .30, .18, -.42, -.52, -.62, .03), (-6.6, .34, .62, .42, -.18, -.45, -.74, .06), (-6.1, .40, .70, .48, -.10, -.43, -.78, .07),
                (-3.6, .62, 1.02, .70, .22, -.36, -.92, .10), (-1.2, .85, 1.30, .92, .46, -.30, -1.0, .13), (1.2, .92, 1.42, 1.0, .52, -.26, -1.0, .15),
                (2.7, .80, 1.25, .88, .42, -.24, -.86, .13), (3.2, .62, 1.05, .70, .26, -.24, -.70, .10)], side)
    s.panel(h(2, 1), DARK, .14)
    s.panel(h(3, 1), ACCENT, .2)
    s.panel(h(4, 1), DARK, .2)
    s.panel(h(3, 3), DARK, .2)
    s.tail(DARK, plain=True)
    s.box(0, -.12, 3.16, .9, .1, .16, GLOW, mirror=False)
    s.box(0, -.42, 3.16, .7, .1, .16, DARK, mirror=False)
    s.canopy(-3.4, .4, .5, .30, .56, .7, BODY)
    s.plate([(0, .5, -.9, 2.9, .13, (1, 0)), (0, 1.0, .5, 2.6, .05, (1, 0))], BODY, ACCENT, mirror=False)
    s.plate([(1.0, -.32, .6, 3.3, .17), (2.1, -.42, -.7, 1.7, .12), (3.0, -.50, -2.1, -.4, .07)], BODY)
    s.plate([(2.98, -.50, -2.5, -.1, .05, (1, 0)), (3.02, .02, -1.9, -.2, .04, (1, 0))], ACCENT)
    s.plate([(.95, .35, 1.3, 3.2, .09, (1, 0)), (1.25, 1.25, 2.6, 3.7, .05, (1, 0))], BODY, ACCENT)
    s.plate([(.3, -.5, -7.3, -6.4, .06), (1.25, -.6, -6.7, -6.2, .04)], ACCENT)
    s.engine(1.0, -.28, .3, 3.9, .46, SHADE)
    s.vents(.5, .55, 1.0, .34, 1.3, 5, -.05)
    s.number("7", 0, -4.6, .9)
    return s


def ares():
    """A wide brawler with a ram for a nose."""
    s = Ship("ares_01", palette("727c3e", "4f5729", "f4a11a", glass="ffd23e", glow="ff7a2a"))
    side = lambda i, j: DARK if j == 2 or (i == 1 and j < 2) else SHADE if j >= 3 else BODY
    h = s.hull([(-5.3, .95, 1.25, 1.0, -.30, -.52, -.86, .05), (-4.4, 1.25, 1.62, 1.3, .02, -.46, -1.0, .09), (-4.0, 1.28, 1.66, 1.32, .06, -.45, -1.02, .09),
                (-1.6, 1.45, 1.95, 1.5, .46, -.36, -1.1, .14), (.8, 1.45, 2.0, 1.5, .62, -.32, -1.1, .17), (2.6, 1.25, 1.8, 1.3, .52, -.3, -1.0, .15), (3.3, 1.0, 1.5, 1.05, .3, -.3, -.8, .11)], side)
    s.number("88", 0, -3.1, 1.3, DARK)
    s.panel(h(2, 0), ACCENT, .22, -.05)
    s.panel(h(2, 1), DARK, .2)
    s.panel(h(3, 1), DARK, .24)
    s.panel(h(4, 1), ACCENT, .2)
    s.tail(METAL, .16, plain=True)
    for y in (.05, -.15, -.35, -.55):
        s.box(0, y, 3.24, 1.7, .08, .16, DARK, mirror=False)
    s.box(1.02, .05, 3.3, .3, .16, .12, GLOW)
    # The ram.
    s.hull([(-6.5, 1.9, 2.3, 1.9, -.42, -.62, -.86, .04), (-5.9, 2.2, 2.75, 2.2, -.16, -.55, -.98, .1), (-5.2, 2.1, 2.7, 2.1, -.18, -.55, -.96, .1), (-4.9, 1.5, 1.9, 1.5, -.3, -.55, -.85, .06)],
           lambda i, j: DARK if j == 2 else ACCENT if i == 0 else BODY)
    s.box(2.35, -.5, -4.6, .5, .55, 2.6, SHADE, .85)
    s.cab([(-1.9, .55, .9, .44, .40), (-.9, .62, 1.0, 1.06, .52), (.4, .62, 1.0, 1.16, .60), (1.4, .58, .95, 1.10, .60), (2.7, .4, .7, .62, .50)], [GLASS, GLASS, SHADE, DARK])
    s.plate([(1.7, -.3, -1.6, 2.9, .3), (2.6, -.42, -1.0, 2.9, .24), (3.05, -.55, -.3, 2.6, .12)], BODY)
    s.vents(2.2, -.08, -.6, .62, 1.3, 5, .02)
    s.engine(2.1, .12, .9, 4.1, .66, SHADE, squash=.82)
    s.plate([(2.1, .55, 1.5, 3.5, .1, (1, 0)), (2.35, 1.35, 2.7, 3.9, .06, (1, 0))], BODY, ACCENT)
    s.plate([(0, 1.34, 2.75, 3.75, .06), (2.33, 1.34, 2.75, 3.75, .06)], DARK, ACCENT)
    return s


def artemis():
    """Two long hulls with the pilot slung between them."""
    s = Ship("artemis_01", palette("e9edf2", "a9b4c4", "e0245e", glass="2b6cff", glow="ff5f9a"))
    side = lambda i, j: DARK if j == 2 else SHADE if j >= 3 else ACCENT if i in (1, 5) and j < 2 else BODY
    for m in (1, -1):
        h = s.hull([(-7.4, .10, .20, .12, -.52, -.62, -.72, .03), (-5.6, .30, .48, .34, -.20, -.52, -.86, .06), (-5.0, .34, .54, .38, -.14, -.50, -.90, .07), (-2.4, .46, .74, .52, .12, -.44, -1.0, .1),
                    (.4, .54, .84, .60, .28, -.38, -1.02, .13), (1.6, .54, .84, .60, .28, -.36, -1.0, .13), (2.0, .50, .80, .56, .24, -.36, -.96, .13), (3.1, .40, .62, .44, .06, -.36, -.76, .09)], side, 2.1 * m)
        s.panel(h(2, 0), DARK, .12)
        s.panel(h(3, 1), DARK, .16)
        s.panel(h(3, 0), ACCENT, .2)
        s.tail(METAL, .08)
    c = s.hull([(-3.5, .22, .42, .26, -.12, -.28, -.46, .03), (-2.2, .5, .82, .55, .14, -.22, -.62, .07), (.6, .66, 1.0, .7, .36, -.18, -.7, .1), (2.2, .55, .85, .6, .3, -.18, -.62, .09), (2.9, .36, .6, .4, .12, -.18, -.48, .06)],
               lambda i, j: DARK if j == 2 else SHADE if j >= 3 else BODY)
    s.panel(c(1, 1), ACCENT, .16)
    s.canopy(-2.6, 1.5, .56, .2, .66, .6)
    # Bridges between the hulls.
    s.plate([(.4, -.15, -1.0, 1.0, .3), (1.85, -.3, -.4, 1.4, .3)], SHADE)
    s.plate([(0, -.42, -5.3, -4.5, .08), (2.0, -.48, -5.3, -4.5, .08)], ACCENT)
    s.plate([(2.75, -.38, -.4, 2.6, .12), (3.15, -.75, 1.0, 3.2, .06)], BODY, ACCENT)
    s.plate([(2.1, .2, .9, 2.8, .1, (1, 0)), (1.7, 1.15, 2.2, 3.3, .06, (1, 0))], BODY, ACCENT)
    s.plate([(0, 1.12, 2.3, 3.15, .06), (1.72, 1.12, 2.3, 3.15, .06)], BODY, ACCENT)
    s.engine(2.1, -.38, 2.2, 4.3, .56, DARK, kind="spike")
    s.engine(0, -.16, 1.6, 3.7, .42, DARK, intake=False, mirror=False)
    s.vents(2.1, .3, .6, .7, .8, 4)
    s.emblem(2.1, -4.0, .2, 4, .35, ACCENT)
    s.emblem(-2.1, -4.0, .2, 4, .35, ACCENT)
    return s


def boreas():
    """A flat manta: nearly all wing."""
    s = Ship("boreas_01", palette("2b3f8f", "1d2a63", "39e6d0", glass="b8f4ff", glow="7dfff0"))
    side = lambda i, j: ACCENT if j == 2 else SHADE if j >= 3 else DARK if i == 0 else BODY
    h = s.hull([(-5.2, .30, .62, .35, -.34, -.46, -.60, .02), (-4.4, .62, 1.15, .70, -.12, -.42, -.76, .03), (-2.6, .85, 1.75, 1.05, .16, -.38, -.90, .04), (-.4, .95, 2.35, 1.25, .36, -.34, -.96, .05),
                (1.6, .95, 2.75, 1.3, .38, -.32, -.90, .06), (2.7, .85, 2.7, 1.15, .28, -.32, -.78, .06), (3.1, .7, 2.3, 1.0, .16, -.32, -.64, .05)], side)
    s.panel(h(1, 1), DARK, .2)
    s.panel(h(2, 1), SHADE, .26, -.09)
    s.panel(h(3, 1), DARK, .3, -.09)
    s.panel(h(4, 1), SHADE, .18)
    s.panel(h(2, 3), DARK, .25)
    s.tail(DARK, .1, plain=True)
    s.box(0, -.2, 3.05, 1.0, .08, .18, LIGHT, mirror=False)
    s.box(1.85, -.32, 3.0, .7, .08, .2, ACCENT)
    s.cab([(-3.9, .30, .72, .08, .03), (-3.0, .46, 1.0, .43, .1), (-2.0, .52, 1.05, .62, .16), (-.8, .5, .95, .68, .28), (1.1, .26, .5, .48, .34)], [GLASS, GLASS, DARK, BODY])
    # Horns.
    s.plate([(.75, -.42, -4.9, -3.2, .12), (1.5, -.48, -6.0, -3.0, .10), (1.75, -.5, -6.6, -3.6, .04)], BODY, ACCENT)
    # Wing tips curl down, tail fins lean out.
    s.plate([(2.4, -.33, -.2, 2.9, .10), (2.95, -.42, .7, 3.2, .08), (3.15, -.85, 1.7, 3.6, .04)], BODY, ACCENT)
    s.plate([(1.75, .1, .9, 2.9, .09, (1, 0)), (2.25, 1.0, 2.3, 3.6, .05, (1, 0))], SHADE, ACCENT)
    s.engine(1.15, -.12, .5, 3.7, .56, DARK, kind="slab")
    s.vents(0, .4, 1.3, .8, 1.2, 6, -.08)
    s.emblem(1.75, .5, .34, 6, .4, ACCENT)
    s.emblem(-1.75, .5, .34, 6, .4, ACCENT)
    return s


def picture(objs, path, views, size=(640, 420)):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples = "CPU", 16
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.20, .17, .30, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.2, (math.radians(40), math.radians(-28), 0)
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    for obj in objs:
        for other in objs:
            other.hide_render = other != obj
        for view, (eye, look, lens) in views.items():
            cam.location, cam.data.lens = eye, lens
            cam.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(path, f"{obj.name}_{view}.png")
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out, pictures, wanted = args[0], args[1], args[2:]
    sys.path.insert(0, HERE)
    sys.dont_write_bytecode = True
    import fleet
    import twelve
    import better
    Ship.snug, Ship.foot = True, 1.6
    makers = {f.__name__: f for f in (nike, ares, artemis, boreas)} | fleet.SHIPS | twelve.SHIPS | better.SHIPS
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ships = [makers[name]() for name in (wanted or makers) if name in makers]
    made = [ship.finish(out, paint=False) for ship in ships]
    hexed = lambda c: "%02x%02x%02x" % tuple(round(v * 255) for v in c)
    listing = os.path.join(out, "fleet.json")
    known = json.load(open(listing, encoding="utf-8")) if os.path.exists(listing) else {}
    known.update({ship.name: {"paint": [hexed(c) for c in ship.colours], "flames": ship.fires} for ship in ships})
    with open(listing, "w", encoding="utf-8", newline="\n") as f:
        f.write("{\n" + ",\n".join(f'"{name}": {json.dumps(known[name])}' for name in sorted(known)) + "\n}\n")
    if "save" in wanted or not wanted:
        for n, obj in enumerate(made):
            obj.location.x = n * 9.0
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "agr_ships.blend"), check_existing=False)
        for obj in made:
            obj.location.x = 0.0
    if pictures != "-":
        picture(made, pictures, {"front": ((-9.0, 15.5, 6.8), (0, 1.8, -.2), 48), "chase": ((0, -14.0, 5.0), (0, 1.5, 0), 42)})
