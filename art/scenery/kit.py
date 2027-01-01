"""Tools for the world kits in art/scenery/worlds. Each world file there makes one kit of
models that stand beside the tracks, as assets/scenery/<kind>.glb. No window:
  blender -b --factory-startup -P art/scenery/worlds/<kind>.py -- <folder for the .glb> [<folder for pictures>]
Metres, standing on y = 0, in the game's axes (x right, y up, z back). The game makes
everything 1.4 times larger than modelled here.
Colours are painted on the faces. UV.x tells shaders/scenery.gdshader what a face does:
  1 plain (PLAIN), 0.5 a wall of lit windows (WINDOWS), 0.25 glows softly (SOFT), 0 glows (GLOW).
The class Model is the same as in make_scenery.py, which made the first nine kits.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector, noise

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
KENNEY = r"D:\Claude\Shared Assets\3D models\Nature\Kenney Nature Kit\Models\GLTF format"
PLAIN, WINDOWS, SOFT, GLOW = 1.0, .5, .25, 0.0
UP = Vector((0, 1, 0))
SEEN = {}
## How long a ship is and how wide the road, for the pictures.
SHIP, ROAD = 6.5, 60.0


def rgb(code):
    return tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))) + (1.0,)


class Model:
    def __init__(self, name, seed=1):
        self.name, self.bm, self.rng = name, bmesh.new(), random.Random(seed)
        self.paint, self.uv = self.bm.loops.layers.float_color.new("Color"), self.bm.loops.layers.uv.new("UVMap")
        # Which moving part of a creature the next faces are, see art/scenery/creatures/BRIEF.md.
        self.part = 0.0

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
            # The first end glows if the piece does, as lamps are mostly seen from below.
            low = kind[0] if isinstance(kind, list) else kind
            glows = low in (GLOW, SOFT)
            faces += [(self.bm.faces.new(rows[0]), (colors[0] if isinstance(colors, list) else colors) if glows else c, low if glows else PLAIN), (self.bm.faces.new(rows[-1]), c, cap_kind)]
        self.finish_faces(faces)

    def finish_faces(self, faces):
        bmesh.ops.recalc_face_normals(self.bm, faces=[f[0] for f in faces])
        for face, color, kind in faces:
            value = rgb(color)
            for loop in face.loops:
                loop[self.paint] = value
                loop[self.uv].uv = (kind, self.part)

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


def build(models):
    """Makes every model as an object of the scene, and returns {name: (triangles, width, height, depth)}."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sizes = {}
    for make in models:
        m = Model(make.__name__, sum(map(ord, make.__name__)))
        make(m)
        m.done()
        data = bpy.data.objects[make.__name__].data
        xs, ys, zs = zip(*[tuple(v.co) for v in data.vertices])
        triangles = sum(len(p.vertices) - 2 for p in data.polygons)
        sizes[make.__name__] = (triangles, max(xs) - min(xs), max(zs), max(ys) - min(ys), min(zs))
    return sizes


def _paint_for_pictures():
    """Face colours as painted, and glowing where the game makes them glow."""
    paint = bpy.data.materials.new("Paint")
    paint.use_nodes = True
    nodes, links = paint.node_tree.nodes, paint.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Color"
    uv = nodes.new("ShaderNodeUVMap")
    split = nodes.new("ShaderNodeSeparateXYZ")
    glow = nodes.new("ShaderNodeMath")
    glow.operation = "SUBTRACT"
    glow.inputs[0].default_value = 1.0
    strong = nodes.new("ShaderNodeMath")
    strong.operation = "MULTIPLY"
    strong.inputs[1].default_value = 3.0
    links.new(color.outputs["Color"], shader.inputs["Base Color"])
    links.new(uv.outputs["UV"], split.inputs[0])
    links.new(split.outputs["X"], glow.inputs[1])
    links.new(glow.outputs[0], strong.inputs[0])
    links.new(color.outputs["Color"], shader.inputs["Emission Color"])
    links.new(strong.outputs[0], shader.inputs["Emission Strength"])
    shader.inputs["Roughness"].default_value = .85
    return paint


def _label(text, x, y, size):
    """Standing up, facing the camera of the pictures."""
    bpy.ops.object.text_add(location=(x, y, .5), rotation=(math.radians(68), 0, 0))
    made = bpy.context.object
    made.data.body, made.data.size, made.data.align_x = text, size, "CENTER"
    flat = bpy.data.materials.new("Label")
    flat.use_nodes = True
    shader = next(n for n in flat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
    shader.inputs["Emission Color"].default_value = (1, 1, 1, 1)
    shader.inputs["Emission Strength"].default_value = 1.5
    made.data.materials.append(flat)


def pictures(kind, sizes, folder, sky="1b2233", ground="3a3f4a"):
    """Two pictures of a kit: <kind>_each.png with every model as large as its square allows,
    and <kind>_scale.png with all of them at true size next to a ship and a piece of road."""
    scene = bpy.context.scene
    names = sorted(sizes, key=lambda n: -max(sizes[n][1], sizes[n][2], sizes[n][3]))
    paint = _paint_for_pictures()
    for name in names:
        bpy.data.objects[name].data.materials.append(paint)
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = rgb(sky)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    scene.world = world
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.0, (math.radians(52), 0, math.radians(35))
    scene.collection.objects.link(sun)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type, camera.data.clip_end = "ORTHO", 100000
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    scene.render.image_settings.file_format = "PNG"
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    if scene.render.engine == "CYCLES":
        scene.cycles.samples = 16
    floor = bpy.data.materials.new("Floor")
    floor.use_nodes = True
    next(n for n in floor.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = rgb(ground)

    def plane(x, y, w, d, material, z=0.0):
        bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, z))
        made = bpy.context.object
        made.scale = (w, d, 1)
        made.data.materials.append(material)
        return made

    def look(x, y, z, width, height):
        """From the front and a little above, onto a spot, seeing this much."""
        tilt = math.radians(68)
        back = max(width, height) * 4 + 50
        camera.location = (x, y - math.sin(tilt) * back, z + math.cos(tilt) * back)
        camera.rotation_euler = (tilt, 0, 0)
        camera.data.ortho_scale = max(width, height * 16 / 9)

    # Each one as large as its square allows, with its name, its height and its triangles.
    cols = 4 if len(names) > 6 else 3
    rows = math.ceil(len(names) / cols)
    cell = 100.0
    # Seen from 22 degrees above the ground, rows have to stand this far apart for the
    # one behind to clear the one in front.
    deep = cell * 2.9
    extra = []
    for i, name in enumerate(names):
        made = bpy.data.objects[name]
        triangles, w, h, d, low = sizes[name]
        k = cell * .72 / max(w, h - low, d, .01)
        made.scale = (k, k, k)
        x, y = (i % cols) * cell, -(i // cols) * deep
        made.location = (x, y, -low * k)
        _label("%s  %.0f m tall  %d tris" % (name, h, triangles), x, y - cell * .5, 4.6)
        extra.append(bpy.context.object)
    extra.append(plane((cols - 1) * cell / 2, -(rows - 1) * deep / 2, cols * cell * 6, rows * deep * 6, floor, -.05))
    low_edge, high_edge = .375 * (-(rows - 1) * deep - cell * .62), .927 * cell * .8
    look((cols - 1) * cell / 2, (low_edge + high_edge) / 2 / .375, 0, cols * cell * 1.02, high_edge - low_edge)
    scene.render.filepath = os.path.join(folder, kind + "_each.png")
    bpy.ops.render.render(write_still=True)
    for made in extra:
        bpy.data.objects.remove(made)

    # All at true size in a row, smallest in front, with a ship and 60 m of road.
    x = 0.0
    for name in names:
        made = bpy.data.objects[name]
        triangles, w, h, d, low = sizes[name]
        made.scale = (1, 1, 1)
        made.location = (x + w / 2, 0, 0)
        x += w + max(w * .15, 6)
    total = x
    tall = max(sizes[n][2] for n in names)
    road = bpy.data.materials.new("Road")
    road.use_nodes = True
    next(n for n in road.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = rgb("15171f")
    ship = bpy.data.materials.new("Ship")
    ship.use_nodes = True
    shader = next(n for n in ship.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Emission Color"].default_value = (1, .1, .6, 1)
    shader.inputs["Emission Strength"].default_value = 4.0
    front = -max(sizes[n][3] for n in names) / 2 - ROAD
    plane(total / 2, front, total, ROAD, road, .1)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(total * .5, front, 1.2))
    bpy.context.object.scale = (SHIP, 3.2, 1.2)
    bpy.context.object.data.materials.append(ship)
    plane(total / 2, 0, total * 4, total * 4 + 4000, floor, -.05)
    look(total / 2, front * .5, tall * .42, total * 1.04, tall * 1.25 + ROAD)
    scene.render.filepath = os.path.join(folder, kind + "_scale.png")
    bpy.ops.render.render(write_still=True)


def run(kind, models):
    """Makes the kit. With a folder it is saved there as <kind>.glb, and with a second one
    the two pictures go there."""
    sizes = build(models)
    for name, (triangles, w, h, d, low) in sizes.items():
        print("MODEL %s: %d triangles, %.0f m wide, %.0f m tall, %.0f m deep, lowest point %.1f" % (name, triangles, w, h, d, low))
    if ARGS:
        bpy.ops.export_scene.gltf(filepath=os.path.join(ARGS[0], kind + ".glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_materials="NONE", export_animations=False)
        print("SAVED", os.path.join(ARGS[0], kind + ".glb"))
    if len(ARGS) > 1:
        pictures(kind, sizes, ARGS[1])
        print("PICTURES", ARGS[1])
