"""Models what stands beside the tracks, into assets/scenery, one .glb per kind. No window:
  blender -b --factory-startup -P make_scenery.py -- <folder for the .glb files> <Kenney Nature Kit "GLTF format" folder>
Metres, standing on y = 0, in the game's axes (x right, y up, z back).
Colours are painted on the faces. UV.x tells shaders/scenery.gdshader what a face does:
  1 plain, 0.5 a wall of lit windows, 0.25 glows softly, 0 glows.
Which ones are used where, and how many, is in scripts/scenery.gd.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector, noise

OUT, KENNEY = sys.argv[sys.argv.index("--") + 1:][:2]
PLAIN, WINDOWS, SOFT, GLOW = 1.0, .5, .25, 0.0
UP = Vector((0, 1, 0))


def rgb(code):
    return tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))) + (1.0,)


class Model:
    def __init__(self, name, seed=1):
        self.name, self.bm, self.rng = name, bmesh.new(), random.Random(seed)
        self.paint, self.uv = self.bm.loops.layers.float_color.new("Color"), self.bm.loops.layers.uv.new("UVMap")

    def shape(self, rings, colors, kind=PLAIN, caps=True, cap_color=None, cap_kind=PLAIN):
        """Rings of points, bottom to top, skinned together. colors: one per band, or one for all."""
        rows = [[self.bm.verts.new(p) for p in ring] for ring in rings]
        faces, n = [], len(rings[0])
        for i in range(len(rows) - 1):
            c = colors[i] if isinstance(colors, list) else colors
            k = kind[i] if isinstance(kind, list) else kind
            for j in range(n):
                faces.append((self.bm.faces.new((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j])), c, k))
        if caps:
            c = cap_color or (colors[-1] if isinstance(colors, list) else colors)
            faces += [(self.bm.faces.new(rows[0]), c, PLAIN), (self.bm.faces.new(rows[-1]), c, cap_kind)]
        self.finish_faces(faces)

    def finish_faces(self, faces):
        bmesh.ops.recalc_face_normals(self.bm, faces=[f[0] for f in faces])
        for face, color, kind in faces:
            value = rgb(color)
            for loop in face.loops:
                loop[self.paint] = value
                loop[self.uv].uv = (kind, 0)

    def ring(self, x, z, y, r, n, turn=0.0, rz=None, rough=0.0):
        rz = rz or r
        return [Vector((x + math.cos(a) * r * k, y, z + math.sin(a) * rz * k)) for i in range(n) for a in [turn + math.tau * (i + .5) / n] for k in [1 + self.rng.uniform(-rough, rough)]]

    def lathe(self, profile, n, colors, x=0, z=0, kind=PLAIN, turn=0.0, rough=0.0, cap_color=None, cap_kind=PLAIN):
        """profile: (radius, height) from bottom to top."""
        self.shape([self.ring(x, z, y, max(r, .01), n, turn, rough=rough) for r, y in profile], colors, kind, True, cap_color, cap_kind)

    def box(self, x, y, z, w, h, d, color, kind=PLAIN, turn=0.0, top=1.0, cap_color=None, lean=(0, 0)):
        """Centred on x, z and standing on y. top: how much narrower the top is."""
        c, s = math.cos(turn), math.sin(turn)
        def corner(px, pz, py, k, off):
            px, pz = px * w / 2 * k, pz * d / 2 * k
            return Vector((x + px * c - pz * s + off[0], py, z + px * s + pz * c + off[1]))
        at = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        self.shape([[corner(a, b, y, 1, (0, 0)) for a, b in at], [corner(a, b, y + h, top, lean) for a, b in at]], color, kind, True, cap_color)

    def tube(self, p, q, r, color, n=6, r2=None, kind=PLAIN):
        p, q = Vector(p), Vector(q)
        along = (q - p).normalized()
        side = along.cross(UP if abs(along.y) < .9 else Vector((1, 0, 0))).normalized()
        other = along.cross(side)
        self.shape([[at + (side * math.cos(a) + other * math.sin(a)) * k for i in range(n) for a in [math.tau * (i + .5) / n]] for at, k in ((p, r), (q, r2 or r))], color, kind)

    def path(self, points, radii, color, n=6, kind=PLAIN):
        for i in range(len(points) - 1):
            self.tube(points[i], points[i + 1], radii[i], color, n, radii[i + 1], kind)

    def rock(self, x, y, z, rx, ry, rz, color, top=None, detail=1, rough=.28, kind=PLAIN):
        """A lump. Faces that look up take the second colour."""
        made = bmesh.ops.create_icosphere(self.bm, subdivisions=detail, radius=1)["verts"]
        shift = Vector([self.rng.uniform(0, 99) for _ in range(3)])
        for v in made:
            v.co *= 1 + rough * 1.6 * noise.noise(v.co * 1.3 + shift)
            v.co = Vector((x + v.co.x * rx, y + v.co.y * ry, z + v.co.z * rz))
        faces = list({f for v in made for f in v.link_faces})
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        self.finish_faces([(f, top if top and f.normal.y > .55 else color, kind) for f in faces])

    def crystal(self, base, tip, r, color, n=6, kind=SOFT):
        base, tip = Vector(base), Vector(tip)
        neck = base.lerp(tip, .72)
        self.tube(base, neck, r * .8, color, n, r, kind)
        self.tube(neck, tip, r, color, n, .05, kind)

    def kenney(self, file, height, x=0, y=0, z=0, turn=0.0, colors=None, only=None):
        """One of Kenney's nature models (CC0), scaled to a height, repainted by material name."""
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(KENNEY, file + ".glb"))
        new = [o for o in bpy.data.objects if o not in before]
        parts = [(o.matrix_world.copy(), o.data) for o in new if o.type == "MESH"]
        points = [m @ v.co for m, d in parts for v in d.vertices]
        low, high = min(p.z for p in points), max(p.z for p in points)
        k = height / (high - low)
        c, s = math.cos(turn), math.sin(turn)
        faces = []
        for m, d in parts:
            verts = []
            for v in d.vertices:
                p = m @ v.co
                px, py, pz = p.x * k, (p.z - low) * k, -p.y * k
                verts.append(self.bm.verts.new((x + px * c - pz * s, y + py, z + px * s + pz * c)))
            for f in d.polygons:
                mat = d.materials[f.material_index]
                shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                plain = tuple(shader.inputs["Base Color"].default_value)[:3] + (1.0,)
                name = mat.name.split(".")[0]
                try:
                    face = self.bm.faces.new([verts[i] for i in f.vertices])
                except ValueError:
                    continue
                value = rgb(colors[name]) if colors and name in colors else plain
                SEEN.setdefault(name, set()).add(file)
                for loop in face.loops:
                    loop[self.paint] = value
                    loop[self.uv].uv = (PLAIN, 0)
        for o in new:
            bpy.data.objects.remove(o)

    def done(self):
        for v in self.bm.verts:
            v.co = Vector((v.co.x, -v.co.z, v.co.y))
        data = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(data)
        triangles = sum(len(f.verts) - 2 for f in self.bm.faces)
        self.bm.free()
        data.color_attributes.active_color_index = 0
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(self.name, data))
        print("MODEL", self.name, triangles)


SEEN = {}


def save(kind, models):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in models:
        m = Model(make.__name__, sum(map(ord, make.__name__)))
        make(m)
        m.done()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, kind + ".glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_materials="NONE", export_animations=False)


# --- Neon city -------------------------------------------------------------
WALL, WALL2, TRIM = "20263c", "2b2444", "3b4262"
CYAN, PINK, GOLD, LIME, VIOLET = "2fe6ff", "ff3fa8", "ffb347", "7dff6a", "9a5cff"


def setback(m):
    y = 0
    for w, h in ((64, 110), (50, 70), (36, 55), (20, 30)):
        m.box(0, y, 0, w, h, w, WALL, WINDOWS)
        y += h
        m.box(0, y, 0, w + 2, 2.4, w + 2, CYAN, GLOW)
        y += 2.4
    m.tube((0, y, 0), (0, y + 60, 0), 1.6, TRIM, 5, .4)
    m.box(0, y + 60, 0, 3, 3, 3, PINK, GLOW)


def twins(m):
    for x, h in ((-30, 235), (30, 200)):
        m.box(x, 0, 0, 34, h, 40, WALL2, WINDOWS)
        m.box(x, h, 0, 26, 9, 30, TRIM)
        for z in (-20.6, 20.6):
            m.box(x, 20, z, 4, h - 30, 1.6, PINK, GLOW)
    for y in (90, 165):
        m.box(0, y, 0, 28, 9, 14, TRIM)
        m.box(0, y + 3, 0, 28, 2.5, 15.5, GOLD, GLOW)


def drum(m):
    m.lathe([(34, 0), (34, 60), (30, 62), (30, 130), (26, 132), (26, 190)], 12, WALL, kind=[WINDOWS, PLAIN, WINDOWS, PLAIN, WINDOWS], cap_color=TRIM)
    for r, y in ((38, 60), (34, 130), (30, 189)):
        m.lathe([(r, y), (r, y + 3.5)], 12, LIME, kind=GLOW)
    m.lathe([(14, 190), (4, 212), (.5, 250)], 8, TRIM)


def wedge(m):
    w, d = 26, 22
    m.shape([[Vector((a * w, 0, b * d)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [Vector((a * w, 150 + (60 if a > 0 else 0), b * d)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]], WALL2, WINDOWS, True, TRIM)
    m.tube((-26, 152, -22.5), (26, 212, -22.5), 1.6, CYAN, 4, kind=GLOW)
    m.tube((-26, 152, 22.5), (26, 212, 22.5), 1.6, CYAN, 4, kind=GLOW)
    m.box(29, 60, 0, 3, 110, 26, "140d22")
    for i, c in enumerate((PINK, GOLD, CYAN, PINK)):
        m.box(31, 66 + i * 26, 0, 1.4, 20, 20, c, GLOW)


def arcology(m):
    for i in range(6):
        w = 180 - i * 27
        m.box(0, i * 24, 0, w, 24, w, WALL, WINDOWS, top=.94, cap_color=TRIM)
        m.box(0, i * 24 + 23, 0, w * .95 + 2, 1.8, w * .95 + 2, VIOLET, GLOW)
    m.lathe([(9, 144), (9, 170), (14, 172), (0, 190)], 8, GOLD, kind=SOFT)


def needle(m):
    m.lathe([(16, 0), (6, 60), (5, 230)], 8, TRIM)
    for y, r in ((120, 24), (225, 34)):
        m.lathe([(6, y - 10), (r, y), (r, y + 7), (r * .6, y + 13)], 14, [WALL, CYAN, WALL], kind=[PLAIN, GLOW, WINDOWS], cap_color=TRIM)
    m.lathe([(5, 238), (2, 270), (.3, 330)], 6, TRIM)
    m.box(0, 328, 0, 3, 3, 3, PINK, GLOW)


def billboards(m):
    m.box(0, 0, 0, 74, 78, 52, WALL2, WINDOWS, cap_color=TRIM)
    m.box(-8, 78, 0, 30, 14, 26, TRIM)
    for x, y, w, h, c in ((-18, 30, 30, 40, PINK), (20, 44, 24, 26, CYAN), (19, 22, 26, 16, GOLD)):
        for z in (-27.5, 27.5):
            m.box(x, y, z, w + 3, h + 3, 1.6, "0c0a16")
            m.box(x, y + 1.5, z * 1.03, w, h, 1.4, c, GLOW)
    m.box(22, 92, 0, 3, 34, 40, "0c0a16")
    m.box(24, 95, 0, 1.5, 28, 34, VIOLET, GLOW)
    m.box(22, 78, -14, 2, 16, 2, TRIM), m.box(22, 78, 14, 2, 16, 2, TRIM)


def stack(m):
    for i in range(5):
        m.box(m.rng.uniform(-6, 6), i * 40, m.rng.uniform(-6, 6), 46 - i * 3, 36, 46 - i * 3, WALL if i % 2 else WALL2, WINDOWS)
        m.box(0, i * 40 + 36, 0, 34 - i * 3, 4, 34 - i * 3, GOLD, GLOW)
    m.box(0, 200, 0, 16, 12, 16, TRIM)


# --- Snowy peaks -----------------------------------------------------------
STONE, SNOW, ICE = "5b6478", "eef4ff", "9fd4f2"
FIR = {"leafsDark": "2f5a52", "leafsGreen": "3f6f60", "woodBarkDark": "4a3a34", "woodBark": "5b473d", "wood": "5b473d", "woodDark": "4a3a34"}


def snowy_pine(m, layers=4, h=48, green="2f5a52"):
    m.lathe([(2.2, 0), (1.6, h * .35)], 6, "4a3a34")
    y, r = h * .16, h * .27
    for i in range(layers):
        step = h * .84 / layers
        m.lathe([(r, y), (r * .42, y + step * .78), (.1, y + step * 1.35)], 7, [green, SNOW], turn=i * .4, rough=.08)
        y += step * .84
        r *= .76


def pine_tall(m): snowy_pine(m, 5, 62)
def pine_mid(m): snowy_pine(m, 4, 46, "37665a")
def pine_wide(m): snowy_pine(m, 3, 36, "28504a")


def crag(m):
    m.rock(0, 10, 0, 30, 38, 26, STONE, SNOW, 2, .38)
    m.rock(26, 2, 8, 16, 20, 15, "4d5569", SNOW, 1)


def horn(m):
    """A mountain far off, with a ragged snow line."""
    n, rows, heights, radii = 11, [], (0, 90, 190, 290, 380, 440), (330, 245, 160, 92, 40, 3)
    for y, r in zip(heights, radii):
        rows.append([Vector((math.cos(a) * r * k, y + (m.rng.uniform(-26, 26) if 0 < y < 440 else 0), math.sin(a) * r * k)) for i in range(n) for a in [math.tau * i / n] for k in [m.rng.uniform(.78, 1.2)]])
    m.shape(rows, ["4d5569", STONE, "8792a8", SNOW, SNOW])


def ice_spikes(m):
    for i in range(9):
        a, d = m.rng.uniform(0, math.tau), m.rng.uniform(0, 14)
        h = m.rng.uniform(18, 46) * (1 - d / 24)
        m.crystal((math.cos(a) * d, -3, math.sin(a) * d), (math.cos(a) * d * 1.9, h, math.sin(a) * d * 1.9), h * .1 + 1, ICE, 5)


def chalet(m):
    m.box(0, 0, 0, 26, 12, 18, "6b4a35")
    m.box(0, 3, 0, 20, 4, 18.6, "ffcf7a", GLOW)
    m.shape([[Vector((x, 12, z)) for x, z in ((-17, -13), (17, -13), (17, 13), (-17, 13))], [Vector((x, 25, z)) for x, z in ((-17, -.2), (17, -.2), (17, .2), (-17, .2))]], SNOW)
    m.box(8, 14, 5, 4, 15, 4, STONE)


def lift_tower(m):
    m.box(0, 0, 0, 5, 58, 5, "b0483a", top=.5)
    m.box(0, 56, 0, 30, 3, 4, TRIM)
    for x in (-13, 13):
        m.tube((x, 56, 0), (x, 48, 0), .5, TRIM, 4)
        m.box(x, 38, 0, 9, 10, 14, "d8553f")
        m.box(x, 42, 0, 9.4, 4, 14.4, "ffdf9a", GLOW)


def observatory(m):
    m.lathe([(24, 0), (24, 22), (26, 23), (26, 27)], 14, "cfd8e6", cap_color=STONE)
    m.lathe([(23, 27), (21, 37), (14, 46), (4, 50)], 14, "f4f8ff")
    m.box(0, 30, -14, 6, 18, 16, "1a2236")
    m.lathe([(24.6, 13), (24.6, 16)], 14, CYAN, kind=GLOW)


# --- Forest ----------------------------------------------------------------
LEAF, LEAF2, LEAF3, BARK = "2f6b3c", "3f8a45", "24553a", "4b3527"


def giant_tree(m):
    m.lathe([(16, -6), (8, 6), (6, 30), (5, 62)], 8, BARK, rough=.12)
    for i in range(4):
        a = i * 1.7
        m.tube((0, 42 + i * 5, 0), (math.cos(a) * 24, 62 + i * 6, math.sin(a) * 24), 2.6, BARK, 5, 1.2)
        m.rock(math.cos(a) * 26, 70 + i * 6, math.sin(a) * 26, 20, 12, 20, LEAF3 if i % 2 else LEAF, LEAF2)
    m.rock(0, 92, 0, 28, 17, 28, LEAF, LEAF2)


def round_tree(m):
    m.lathe([(2.6, 0), (1.8, 20)], 6, BARK)
    m.rock(0, 28, 0, 12, 13, 12, LEAF, LEAF2)
    m.rock(6, 21, 4, 7, 7, 7, LEAF3, LEAF)


def tall_tree(m):
    m.lathe([(2.4, 0), (1.5, 26)], 6, BARK)
    m.lathe([(3, 14), (9.5, 24), (8, 42), (2, 58)], 7, [LEAF3, LEAF, LEAF2], rough=.12)


def cone_tree(m):
    m.lathe([(2.2, 0), (1.5, 14)], 6, BARK)
    m.lathe([(12, 10), (7, 24), (8.5, 23), (4.5, 37), (5.5, 36), (.2, 52)], 7, [LEAF3, LEAF3, LEAF, LEAF, LEAF2], rough=.08)


def kenney_oak(m): m.kenney("tree_oak_dark", 34, colors=GREENS)
def kenney_pine(m): m.kenney("tree_pineRoundC", 44, colors=GREENS)


GREENS = {"leafsDark": LEAF3, "leafsGreen": LEAF, "woodBarkDark": BARK, "woodBark": BARK, "woodDark": BARK, "wood": BARK, "leafsFall": "b5642c"}


def mushrooms(m):
    for x, z, h, r, c in ((0, 0, 34, 15, "d2553f"), (17, 6, 20, 9, "d98a3a"), (-12, 11, 14, 7, "d2553f")):
        m.lathe([(r * .24, -2), (r * .17, h * .5), (r * .22, h)], 7, "e6d8bd", x, z)
        m.lathe([(r * .3, h * .86), (r, h * .9), (r * .86, h * 1.1), (r * .4, h * 1.26), (.2, h * 1.3)], 9, ["8fe8d0", c, c, c], x, z, kind=[GLOW, PLAIN, PLAIN, PLAIN])


def boulders(m):
    for i in range(3):
        k = 13 - i * 3
        m.rock(i * 13 - 9, k * .3, m.rng.uniform(-6, 6), k, k * .85, k, "68706b", "5d7a4e")


# --- Desert canyon ---------------------------------------------------------
STRATA = ["8f4527", "b05c30", "9c4a29", "c97a42", "a8542e", "d39257"]


def strata(m, x, z, r, h, n=10, bands=6, rough=.1, rz=None, shrink=.72):
    rings, colors = [], []
    shape = [m.rng.uniform(1 - rough * 2, 1 + rough * 2) for _ in range(n)]
    for i in range(bands):
        k = 1 - (1 - shrink) * (i / bands) ** .8
        for y, w in ((h * i / bands, 1.0), (h * (i + .72) / bands, .94)):
            rings.append([Vector((x + math.cos(a) * r * k * w * shape[j], y - 6 * (i == 0 and w == 1), z + math.sin(a) * (rz or r) * k * w * shape[j])) for j in range(n) for a in [math.tau * j / n]])
            colors.append(STRATA[i % 6])
    m.shape(rings, colors[:-1], cap_color="d9a066")


def mesa(m): strata(m, 0, 0, 95, 120, 13, rough=.12, rz=70)
def butte(m): strata(m, 0, 0, 34, 165, 9, 7, .1)


def hoodoo(m):
    for x, z, h, r in ((0, 0, 74, 9), (20, 8, 50, 7), (-17, 10, 38, 6)):
        m.lathe([(r * 1.5, -4), (r, h * .15), (r * .62, h * .4), (r * .9, h * .52), (r * .5, h * .74), (r * 1.35, h * .82), (r * 1.1, h)], 7, STRATA[:6], x, z, rough=.14)


def rock_arch(m):
    points = [Vector((math.cos(a) * 58, math.sin(a) * 74 - 6, m.rng.uniform(-4, 4))) for a in [math.pi * i / 9 for i in range(10)]]
    for i in range(9):
        m.tube(points[i], points[i + 1], (22, 17, 14, 11, 10, 10, 11, 14, 17)[i], STRATA[i % 4], 6, (17, 14, 11, 10, 10, 11, 14, 17, 22)[i])


def desert_rocks(m):
    for i in range(4):
        k = m.rng.uniform(6, 14)
        m.rock(i * 14 - 20, k * .2, m.rng.uniform(-9, 9), k * 1.2, k, k, STRATA[i % 3], "d39257")


def cactus(m):
    g = "4f7a3a"
    m.lathe([(2.4, -1), (2.8, 14), (2.5, 28), (1, 31)], 8, g)
    for s, y, h in ((1, 11, 12), (-1, 15, 9)):
        m.path([(s * 2, y, 0), (s * 7.5, y + 1.5, 0), (s * 8, y + h, 0)], [1.7, 1.8, 1.4], g, 7)


def dead_tree(m):
    m.path([(0, -2, 0), (1, 12, 1), (-2, 24, 0)], [2, 1.4, .8], "6b4a35", 6)
    for x, y, z, tx, ty, tz in ((1, 12, 1, 11, 22, 4), (0, 17, 0, -10, 28, -5), (-2, 24, 0, 4, 36, -3)):
        m.path([(x, y, z), (tx * .6, (y + ty) / 2, tz), (tx, ty, tz)], [.9, .6, .2], "6b4a35", 5)


def skeleton(m):
    for i in range(7):
        r = 16 - abs(i - 3) * 2.2
        for s in (-1, 1):
            m.path([(0, r * 1.5, i * 9 - 27), (s * r, r * 1.15, i * 9 - 26), (s * r * .9, -2, i * 9 - 24)], [1.6, 1.3, .5], "e9dcc0", 5)
    m.path([(0, 24, -33), (0, 25, 0), (0, 16, 34), (0, 4, 56)], [1.8, 2.2, 1.5, .4], "e9dcc0", 6)
    m.rock(0, 17, -46, 10, 9, 15, "e9dcc0", "f4ecd8")


# --- Refinery --------------------------------------------------------------
STEEL, RUST, PALE, WARN = "6c7482", "9a5a36", "c9c2b2", "e0a02c"


def ladder(m, r, h, x=0, z=0):
    m.box(x + r + .6, 0, z, 1.2, h, 3, WARN)


def tanks(m):
    for x, z, r, h, c in ((0, 0, 27, 26, PALE), (56, 6, 21, 32, STEEL), (28, 46, 16, 22, RUST)):
        m.lathe([(r, 0), (r, h), (r * .5, h + 4), (1, h + 5)], 14, [c, STEEL, STEEL], x, z)
        m.lathe([(r + .4, h * .6), (r + .4, h * .74)], 14, WARN, x, z)
        ladder(m, r, h, x, z)
    m.tube((0, 8, 0), (56, 8, 6), 1.6, RUST)


def ball_tank(m):
    for x in (-24, 24):
        m.rock(x, 27, 0, 18, 18, 18, PALE, "e4decf", 2, 0)
        for i in range(6):
            a = math.tau * i / 6
            m.tube((x + math.cos(a) * 18, 0, math.sin(a) * 18), (x + math.cos(a) * 16.5, 26, math.sin(a) * 16.5), 1.1, STEEL, 5)
    m.box(0, 45, 0, 48, 1.6, 4, WARN)


def columns(m):
    for x, h, r in ((-22, 92, 7), (0, 122, 8.5), (24, 74, 9)):
        m.lathe([(r * 1.2, 0), (r * 1.2, 8), (r, 9), (r, h), (r * .4, h + 6)], 10, STEEL if x else PALE, x)
        for i in range(2, 6):
            y = h * i / 6
            m.lathe([(r + 3.5, y), (r + 3.5, y + 1.3)], 10, WARN if i % 2 else RUST, x)
            m.box(x + r + 3, y + 2, 0, 1.4, 1.4, 1.4, "ffd890", GLOW)
        m.tube((x, h * .8, 0), (x + 12, h * .8, 0), 1.5, RUST), m.tube((x + 12, h * .8, 0), (x + 12, 0, 0), 1.5, RUST)


def flare(m):
    m.box(0, 0, 0, 17, 120, 17, STEEL, top=.25)
    m.lathe([(2.4, 0), (2.2, 150)], 8, RUST)
    for y in (45, 85, 125):
        m.lathe([(2.9, y), (2.9, y + 6)], 8, PALE)
    m.lathe([(2, 150), (6, 160), (4.5, 172), (.2, 196)], 7, ["ffd45a", "ff9a2c", "ff5a1c"], kind=GLOW, rough=.2)


def cooling_tower(m):
    m.lathe([(44, 0), (36, 30), (29, 65), (28, 85), (32, 112)], 18, [PALE, "b9b2a2", PALE, "b9b2a2"], cap_color="2a2a30")
    m.lathe([(32.6, 106), (33.2, 112)], 18, "c0452f")


def pipe_rack(m):
    for x in range(-60, 61, 30):
        for z in (-8, 8):
            m.box(x, 0, z, 2.2, 34, 2.2, STEEL)
        for y in (17, 32):
            m.box(x, y, 0, 2.4, 1.8, 20, STEEL)
    for y, z, r, c in ((21, -5, 2.4, RUST), (21, 2, 1.6, PALE), (36, -4, 2.8, WARN), (36, 4, 2, PALE), (21, 6, 1.3, "4f8a8c")):
        m.tube((-66, y, z), (66, y, z), r, c, 7)


def crane(m):
    m.box(0, 0, 0, 8, 105, 8, WARN, top=.8)
    m.box(0, 105, 0, 11, 9, 11, PALE)
    m.box(32, 111, 0, 84, 5, 5, WARN), m.box(-20, 111, 0, 32, 5, 5, WARN)
    m.box(-31, 101, 0, 11, 11, 9, STEEL)
    m.tube((0, 114, 0), (0, 131, 0), 1.5, WARN), m.tube((0, 130, 0), (64, 115, 0), .6, STEEL, 4), m.tube((0, 130, 0), (-32, 115, 0), .6, STEEL, 4)
    m.tube((54, 111, 0), (54, 62, 0), .5, STEEL, 4)
    m.box(54, 52, 0, 16, 10, 8, "4f8a8c")
    m.box(0, 131, 0, 2, 2, 2, "ff4a3a", GLOW)


# --- Ruins -----------------------------------------------------------------
OLD, OLD2, MOSS = "8c8a80", "6f6e68", "5c7350"


def pillar(m, x, z, h, r=6.0, broken=True):
    m.box(x, 0, z, r * 3, 4, r * 3, OLD2)
    m.lathe([(r * 1.15, 4), (r, 7), (r * .86, h)], 9, OLD, x, z, rough=.03, cap_color=OLD2)
    if broken:
        m.rock(x, h, z, r * .8, r * .9, r * .8, OLD, MOSS, 1, .4)
    else:
        m.box(x, h, z, r * 2.6, 5, r * 2.6, OLD2)


def broken_pillars(m):
    for x, h in ((-34, 58), (-12, 34), (11, 66), (33, 20)):
        pillar(m, x, 0, h)
    m.tube((4, 5, 17), (44, 6, 26), 5, OLD, 9)


def colonnade(m):
    for i in range(5):
        pillar(m, i * 26 - 52, 0, 62, 5.5, False)
    m.box(-26, 67, 0, 76, 9, 17, OLD), m.box(38, 67, 0, 40, 9, 17, OLD2, lean=(3, 0))
    m.box(-34, 76, 0, 50, 6, 14, MOSS, top=.9)


def gate(m):
    for s in (-1, 1):
        m.box(s * 36, 0, 0, 24, 92, 24, OLD, top=.9)
        m.box(s * 36, 40, 0, 26, 4, 26, OLD2)
        m.box(s * 24, 92, 0, 26, 15, 22, OLD2, lean=(-s * 5, 0))
    m.box(-7, 104, 0, 34, 12, 19, OLD, cap_color=MOSS)
    m.rock(20, 3, 26, 12, 8, 10, OLD2, MOSS), m.rock(2, 2, 34, 8, 6, 8, OLD, MOSS)


def ziggurat(m):
    for i in range(5):
        w = 130 - i * 24
        m.box(0, i * 15, 0, w, 15, w, OLD if i % 2 else OLD2, top=.95, cap_color=MOSS if i < 3 else OLD)
    m.box(0, 0, 58, 22, 74, 30, OLD, top=.7, lean=(0, -48))
    m.box(0, 75, 0, 20, 16, 20, OLD2), m.box(0, 78, 10.2, 8, 11, 1, "7dffd8", GLOW)


def obelisk(m):
    m.box(0, 0, 0, 24, 7, 24, OLD2)
    m.box(0, 7, 0, 14, 84, 14, "3b3f4d", top=.68)
    m.box(0, 91, 0, 9.5, 11, 9.5, "3b3f4d", top=.02)
    for i in range(5):
        w = 7.4 - i * .5
        for z in (-1, 1):
            m.box(0, 18 + i * 14, z * (7.1 - i * .37), w * (.5 + .5 * (i % 2)), 2.2, .8, "7dffd8", GLOW)


def dome(m):
    """Half a great dome, broken open."""
    n, faces = 14, []
    rings = [[m.bm.verts.new((math.cos(math.tau * j / n) * r, y, math.sin(math.tau * j / n) * r)) for j in range(n)] for r, y in ((52, 0), (52, 24), (47, 44), (34, 60), (17, 69))]
    inner = [[m.bm.verts.new((v.co.x * .9, v.co.y * .95, v.co.z * .9)) for v in ring] for ring in rings]
    gone = {(3, j) for j in range(2, 9)} | {(2, j) for j in range(4, 8)} | {(1, 5), (1, 6), (3, 11), (0, 0)}
    for i in range(4):
        for j in range(n):
            if (i, j) in gone:
                continue
            k = (j + 1) % n
            cells = [(rings[i][j], rings[i + 1][j], rings[i + 1][k], rings[i][k]), (inner[i][j], inner[i][k], inner[i + 1][k], inner[i + 1][j])]
            for a, b, near in (((i, j), (i, k), (i - 1, j)), ((i + 1, j), (i + 1, k), (i + 1, j)), ((i, j), (i + 1, j), (i, (j - 1) % n)), ((i, k), (i + 1, k), (i, k))):
                if near in gone or not 0 <= near[0] < 4:
                    cells.append((rings[a[0]][a[1]], rings[b[0]][b[1]], inner[b[0]][b[1]], inner[a[0]][a[1]]))
            made = []
            for f, quad in enumerate(cells):
                try:
                    made.append(m.bm.faces.new(quad))
                except ValueError:
                    pass
            middle = sum((f.calc_center_median() for f in made), Vector()) / len(made)
            for f in made:
                f.normal_update()
                if f.normal.dot(f.calc_center_median() - middle) < 0:
                    f.normal_flip()
                for loop in f.loops:
                    loop[m.paint] = rgb(OLD if (i + j) % 3 else MOSS if i > 1 else OLD2)
                    loop[m.uv].uv = (PLAIN, 0)


def stone_head(m): m.kenney("statue_head", 62, y=-6, colors={"stone": OLD, "stoneDark": OLD2})
def stone_ring(m): m.kenney("statue_ring", 70, y=-4, colors={"stone": OLD, "stoneDark": OLD2})


# --- Open sea --------------------------------------------------------------
CLIFF, CLIFF2, GRASS = "3d4552", "4c5563", "4a6a4c"


def sea_stack(m):
    m.lathe([(26, -20), (20, 8), (22, 40), (17, 66), (19, 88), (12, 98)], 9, [CLIFF, CLIFF2, CLIFF, CLIFF2, GRASS], rough=.16, cap_color=GRASS)
    m.lathe([(13, -20), (10, 10), (8, 34), (2, 44)], 7, [CLIFF2, CLIFF, CLIFF2], 32, 10, rough=.16)


def cliff_arch(m):
    points = [(-52, -20, 0), (-46, 30, 2), (-30, 62, 0), (0, 74, 2), (28, 62, 0), (44, 30, -2), (50, -20, 0)]
    for i in range(6):
        m.tube(points[i], points[i + 1], (24, 19, 15, 13, 14, 17)[i], CLIFF if i % 2 else CLIFF2, 7, (19, 15, 13, 14, 17, 22)[i])
    m.rock(-22, 74, 0, 24, 8, 15, CLIFF, GRASS)


def turbine(m):
    m.lathe([(5, -12), (5, 6)], 8, WARN)
    m.lathe([(3.4, 6), (1.9, 118)], 8, "e2e8f0")
    m.box(0, 116, 1, 6, 6, 15, "e2e8f0")
    m.box(0, 122, 3, 1.6, 1.6, 1.6, "ff4a3a", GLOW)
    for i in range(3):
        a = math.tau * i / 3 + .35
        tip = Vector((math.cos(a) * 58, 119 + math.sin(a) * 58, -8))
        m.tube((0, 119, -8), Vector((0, 119, -8)).lerp(tip, .25), 1.4, "e2e8f0", 4, 3)
        m.tube(Vector((0, 119, -8)).lerp(tip, .25), tip, 3, "e2e8f0", 4, .4)
    m.rock(0, 119, -8, 3.2, 3.2, 3.2, "c3ccd8", None, 1, 0)


def rig(m):
    for x in (-26, 26):
        for z in (-22, 22):
            m.tube((x * 1.2, -20, z * 1.2), (x, 38, z), 3.6, WARN, 8)
    for s in (-1, 1):
        m.tube((-29, 2, s * 25), (26, 34, s * 22), 1.4, STEEL, 5), m.tube((29, 2, s * 25), (-26, 34, s * 22), 1.4, STEEL, 5)
    m.box(0, 38, 0, 72, 7, 60, STEEL)
    m.box(-20, 45, 8, 26, 20, 34, "b0483a"), m.box(-20, 50, 8, 26.6, 4, 34.6, "ffd890", GLOW), m.box(-20, 58, 8, 26.6, 3, 34.6, "ffd890", GLOW)
    m.box(14, 45, -4, 18, 74, 18, PALE, top=.25)
    m.tube((30, 45, 20), (58, 88, 32), 1.6, WARN, 5)
    m.lathe([(1.6, 88), (4, 95), (.2, 112)], 6, ["ffd45a", "ff7a24"], 58, 32, kind=GLOW)
    m.lathe([(15, 66), (15, 68)], 12, "3f8a45", -26, 8)


def lighthouse(m):
    m.rock(0, -4, 0, 32, 20, 28, CLIFF, GRASS, 2)
    for i in range(5):
        m.lathe([(9 - i, 10 + i * 13), (8 - i, 23 + i * 13)], 12, "e8ecf2" if i % 2 else "c0453a")
    m.lathe([(7, 75), (7, 77)], 12, TRIM)
    m.lathe([(3.6, 77), (3.6, 85)], 8, "fff2b0", kind=GLOW)
    m.lathe([(5.4, 85), (.3, 92)], 10, "c0453a")
    m.box(15, 11, 4, 14, 9, 11, "e8ecf2"), m.box(15, 14, 4, 14.4, 3, 11.4, "ffd890", GLOW)


def cargo_ship(m):
    def deck(k, y): return [Vector((x * k, y, z)) for x, z in ((-13, 74), (13, 74), (15, 40), (15, -50), (0, -88 - (y > 0) * 7), (-15, -50), (-15, 40))]
    m.shape([deck(.8, -14), deck(1, 4), deck(1.06, 17)], ["8e3129", "2b3950"], cap_color=STEEL)
    m.box(0, 17, 58, 26, 30, 15, "e2e8f0"), m.box(0, 38, 58, 26.6, 4, 15.6, "ffd890", GLOW), m.box(0, 47, 60, 8, 12, 7, "c0453a")
    for i in range(6):
        for x in (-8.5, 0, 8.5):
            for k in range(m.rng.randint(1, 3)):
                m.box(x, 17 + k * 7.4, 38 - i * 16, 8, 7, 15, m.rng.choice(["c0653a", "3f7f9a", "c9a23a", "5a8a55", "a34a4a", "7a7f8c"]))


# --- Crystal fields --------------------------------------------------------
ROCK, ROCK2, MINT, ROSE, BLUE = "2c2640", "3b3358", "4affc9", "ff5ad0", "5a7dff"


def cluster(m, color, second, size=1.0, count=9):
    for i in range(count):
        a, d = m.rng.uniform(0, math.tau), m.rng.uniform(0, 16) * size
        h = m.rng.uniform(28, 78) * size * (1.15 - d / (26 * size))
        lean = .25 + d / (40 * size)
        m.crystal((math.cos(a) * d, -5, math.sin(a) * d), (math.cos(a) * (d + h * lean), h, math.sin(a) * (d + h * lean)), 2.5 * size + h * .07, second if i % 3 == 0 else color)
    m.rock(0, -2, 0, 24 * size, 9 * size, 24 * size, ROCK, ROCK2)


def crystals_mint(m): cluster(m, MINT, BLUE)
def crystals_rose(m): cluster(m, ROSE, "9a5cff", .8, 8)


def great_crystal(m):
    m.crystal((0, -14, 0), (14, 190, 8), 19, BLUE)
    m.crystal((16, -10, 8), (56, 104, 24), 10, MINT)
    m.crystal((-15, -10, -4), (-44, 122, -16), 11, "9a5cff")
    m.rock(0, 0, 0, 44, 16, 40, ROCK, ROCK2, 2)


def floating_rock(m):
    y = 96
    m.lathe([(1, y - 46), (13, y - 24), (26, y - 6), (30, y + 3), (24, y + 9)], 9, [ROCK, ROCK, ROCK2, "4c8f7e"], rough=.16, cap_color="4c8f7e")
    for x, z, h in ((-6, 3, 26), (6, -5, 38), (13, 6, 18)):
        m.crystal((x, y + 6, z), (x * 1.5, y + 9 + h, z * 1.5), 3.6, MINT)
    m.crystal((0, y - 30, 0), (0, y - 66, 0), 4, ROSE)


def ribs(m):
    for i in range(4):
        z, r = i * 26 - 39, 40 - abs(i - 1.5) * 6
        for s in (-1, 1):
            m.path([(s * r, -8, z), (s * r * 1.1, 34, z + 2), (s * r * .72, 66, z + 5), (s * 5, 84 - abs(i - 1.5) * 8, z + 10)], [7, 5.4, 3.6, .6], ROCK2, 6)
            m.rock(s * r * 1.1, 34, z - 5, 2.4, 2.4, 2.4, ROSE, None, 1, 0, GLOW)


def glow_plants(m):
    for i in range(6):
        a, d, h = i * 1.1, 5 + i * 2.6, m.rng.uniform(16, 34)
        x, z = math.cos(a) * d, math.sin(a) * d
        m.path([(x, -2, z), (x * 1.15, h * .6, z * 1.15), (x * 1.5, h, z * 1.5)], [1, .8, .5], ROCK2, 5)
        m.rock(x * 1.5, h, z * 1.5, 4, 5, 4, MINT if i % 2 else ROSE, None, 1, .1, SOFT)


KINDS = {
    "neon": [setback, twins, drum, wedge, arcology, needle, billboards, stack],
    "peaks": [pine_tall, pine_mid, pine_wide, crag, horn, ice_spikes, chalet, lift_tower, observatory],
    "forest": [giant_tree, round_tree, tall_tree, cone_tree, kenney_oak, kenney_pine, mushrooms, boulders],
    "canyon": [mesa, butte, hoodoo, rock_arch, desert_rocks, cactus, dead_tree, skeleton],
    "refinery": [tanks, ball_tank, columns, flare, cooling_tower, pipe_rack, crane],
    "ruins": [broken_pillars, colonnade, gate, ziggurat, obelisk, dome, stone_head, stone_ring],
    "sea": [sea_stack, cliff_arch, turbine, rig, lighthouse, cargo_ship],
    "crystal": [crystals_mint, crystals_rose, great_crystal, floating_rock, ribs, glow_plants],
}
for kind, models in KINDS.items():
    save(kind, models)
print("KENNEY", SEEN)
