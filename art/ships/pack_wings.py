"""Wings out of two packs by Dark Palette: the four spoilers of the racing pack, and the wings and the
hoop of the three spaceships of the sci-fi pack. make_parts.py runs this last, and goes without where
the packs aren't. What comes out is as much the packs' as the packs themselves, so the .glb files stay
out of the public repository (see .gitignore).
Pieces keep their shape. Only where they go, how big they are and what slants to get there is set here.
"""
import bpy, bmesh, math, os
from mathutils import Matrix, Vector
from make_ships import BODY, SHADE, DARK, ACCENT, METAL, LIGHT

PACKS = r"D:\Claude\Shared Assets\3D models"
SHIPS = os.path.join(PACKS, "Space bases", "Dark Palette - Sci-Fi Assets (ships too)", "gltf", "space")
SPOILERS = os.path.join(PACKS, "Race tracks", "Dark Palette - Racing Pack Japan", "glb", "cars", "spoilers")
# Which of the game's paints takes the place of which color, ship by ship.
FIGHTER = {"ff3d00": BODY, "ffffff": ACCENT, "101010": DARK, "ffeb3c": LIGHT}
GUARD = {"1e3a79": ACCENT, "005eb8": BODY, "000000": DARK}
RACER = {"d32f2e": BODY, "ffffff": ACCENT, "b7b9b6": METAL, "ff3d00": ACCENT, "101010": DARK}
PLUG = 20  # how many triangles such a piece in a pod has


def load(file):
    """The loose pieces of a model as lists of (corners, color), with its nose to -z as in the game."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=file)
    added = [o for o in bpy.data.objects if o not in before]
    found = []
    for o in (o for o in added if o.type == "MESH"):
        mesh, uv = o.data, o.data.uv_layers.active.data
        image = next(n.image for n in o.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
        wide, high = image.size
        pixels = image.pixels[:]
        spots, parent = {}, []

        def top(i):
            while parent[i] != i:
                i = parent[i]
            return i
        at = []
        for v in mesh.vertices:
            p = o.matrix_world @ v.co
            at.append(Vector((-p.x, p.z, p.y)))
            key = tuple(round(q * 1000) for q in p)
            if key not in spots:
                spots[key] = len(parent)
                parent.append(len(parent))
        key_of = [spots[tuple(round(q * 1000) for q in (o.matrix_world @ v.co))] for v in mesh.vertices]
        for f in mesh.polygons:
            for a in f.vertices[1:]:
                parent[top(key_of[a])] = top(key_of[f.vertices[0]])
        groups = {}
        for f in mesh.polygons:
            u = sum(uv[i].uv.x for i in f.loop_indices) / f.loop_total
            v = sum(uv[i].uv.y for i in f.loop_indices) / f.loop_total
            i = (min(int(v % 1 * high), high - 1) * wide + min(int(u % 1 * wide), wide - 1)) * 4
            color = "".join("%02x" % round(q * 255) for q in pixels[i:i + 3])
            groups.setdefault(top(key_of[f.vertices[0]]), []).append(([at[i] for i in f.vertices], color))
        found += groups.values()
    for o in added:
        bpy.data.objects.remove(o)
    return [pointed(p) if len(p) == PLUG and box(p)[0].z < 1 else p for p in found]


def pointed(piece):
    """What closes a pod in front is flat in the pack. Nothing on a ship may be, so it comes to a point."""
    low, high = box(piece)
    c, r = (low + high) / 2, (high.x - low.x) / 2

    def move(p):
        return Vector((c.x + (p.x - c.x) * .12, c.y + (p.y - c.y) * .12, p.z - r * 1.5)) if p.z < low.z + .05 else p
    return [([move(p) for p in corners], color) for corners, color in piece]


def box(piece):
    points = [p for corners, _ in piece for p in corners]
    return [Vector(pick(p[i] for p in points) for i in range(3)) for pick in (min, max)]


def middle(piece):
    low, high = box(piece)
    return (low + high) / 2


def add(s, piece, move, tone, fine=0):
    """Puts a piece of the right side on both sides, each of its points where `move` says."""
    for m in (1, -1):
        known, faces = {}, []
        for corners, color in piece:
            verts = []
            for p in corners:
                key = tuple(round(q * 1000) for q in p)
                if key not in known:
                    to = move(p)
                    known[key] = s.vert((m * to[0], to[1], to[2]))
                verts.append(known[key])
            if len(set(verts)) == len(verts) and not s.bm.faces.get(verts):
                faces.append(s.face(verts, tone(color, corners) if callable(tone) else tone[color]))
        if fine:
            # The garage only takes a piece with enough faces for what holds the others.
            bmesh.ops.subdivide_edges(s.bm, edges=list({e for f in faces for e in f.edges}), cuts=fine, use_grid_fill=True)


def rigid(piece, to, by, turned=0.0, about=None):
    """Puts the middle of a piece at `to`, or the point `about`, turned by so many degrees seen from behind."""
    c = about or middle(piece)
    turn = Matrix.Rotation(math.radians(turned), 3, "Z")

    def move(p):
        q = turn @ (p - c)
        return [to[i] + q[i] * by[i] for i in range(3)]
    return move


def right(pieces, *spans):
    """The pieces on the right side whose middle is between these in x."""
    return [p for p in pieces if spans[0] <= middle(p).x <= spans[1]]


def arm(s, piece, from_x, to, tones, high, long, fine=0):
    """What carries a pod. Its middle goes straight from the hull at `from_x` to `to`."""
    low, top = box(piece)
    ends = []
    for near in (low.x, top.x):
        there = [p for corners, _ in piece for p in corners if abs(p.x - near) < .12]
        ends.append(sum(there, Vector()) / len(there))

    def move(p):
        k = (p.x - low.x) / (top.x - low.x)
        line = ends[0].lerp(ends[1], k)
        root = Vector((from_x, -.26, to[2]))
        on = root.lerp(Vector(to), k)
        return on.x, on.y + (p.y - line.y) * high, on.z + (p.z - line.z) * long
    add(s, piece, move, tones, fine)


def fighter(s):
    """Two wings cross at a pod on each side."""
    pieces = load(os.path.join(SHIPS, "fighter_spaceship.glb"))
    by, to = (.655, .655, .8), Vector((1.9, -.3, 1.4))
    pod = max(right(pieces, 2.3, 2.9), key=len)
    c = middle(pod)
    arm(s, next(p for p in right(pieces, 1.5, 1.8) if p[0][1] == "ff3d00"), .72, to - Vector((.1, 0, 0)), FIGHTER, .5, .8)
    for p in right(pieces, 2.3, 4.0):
        add(s, p, rigid(p, [to[i] + (middle(p)[i] - c[i]) * by[i] for i in range(3)], by), FIGHTER)


def guard(s):
    """A big open pod on each side, and a small one beside it at the end of a short flat wing."""
    pieces = load(os.path.join(SHIPS, "guardspace_ship.glb"))
    to = Vector((1.78, -.3, 1.5))
    pod = max(right(pieces, 2.5, 3.0), key=len)
    c = middle(pod)
    arm(s, next(p for p in right(pieces, 1.5, 1.8) if p[0][1] == "1e3a79" and middle(p).y < 1.5), .72, to - Vector((.1, 0, 0)), GUARD, .5, .8, 1)
    for p in right(pieces, 2.5, 6.0):
        m = middle(p)
        if abs(m.x - c.x) < .3 and abs(m.y - c.y) < .3:
            add(s, p, rigid(p, [to[i] + (m[i] - c[i]) * .56 for i in range(3)], (.56, .56, .56)), GUARD)
        elif m.y > c.y:
            # The upper of the two wings with its pod, laid flat.
            k = (.32, .5, .56) if m.x < 5 else (.5, .5, .5)
            q = Matrix.Rotation(math.radians(-30.3), 3, "Z") @ (m - c)
            add(s, p, rigid(p, (to.x + q.x * .32, to.y + q.y * .5, to.z + q.z * .56), k, -30.3), GUARD)


def racer(s):
    """A forked arm with a pipe at each end. The blade on the upper one stands up, that on the lower one lies flat."""
    pieces = load(os.path.join(SHIPS, "racer_spaceship.glb"))
    by, to = (.75, .75, .95), Vector((1.92, -.14, 1.5))
    low, high = box(next(p for p in right(pieces, 1.3, 1.45) if p[0][1] in ("d32f2e", "ffffff") and len(p) >= 12))
    fork = next(p for p in right(pieces, 1.3, 1.45) if p[0][1] in ("d32f2e", "ffffff") and len(p) >= 12)
    inner = [p for corners, _ in fork for p in corners if p.x - low.x < .12]
    root = sum(inner, Vector()) / len(inner)

    def along(p):
        k = (p.x - low.x) / (high.x - low.x)
        y = (p.y - root.y) * .6 * (1 - k) + (p.y - .61) * .46 * k
        return .72 + k * (to.x - .06 - .72), -.24 * (1 - k) + to.y * k + y, to.z + (p.z - 1.1) * .95
    add(s, fork, along, RACER)
    for up in (True, False):
        own = [p for p in right(pieces, 2.0, 3.0) if (middle(p).y > .6) == up]
        pipe = Vector((2.235, 1.43 if up else -.2, 1.2))
        for p in own:
            add(s, p, rigid(p, (to.x, to.y + (.37 if up else -.37), to.z), by, 40 if up else 26, pipe), RACER)


def hoop(s):
    """A black bar that rises out of the back of the hull and leans behind it."""
    pieces = load(os.path.join(SHIPS, "racer_spaceship.glb"))
    bar = next(p for p in pieces if abs(middle(p).x) < .05 and len(p) >= 20 and box(p)[1].x < 1.7 and box(p)[0].y > .8)
    low, high = box(bar)
    half = [(corners, color) for corners, color in bar]

    def move(p):
        k = (p.y - low.y) / (high.y - low.y)
        return p.x * (.36 + .5 * k), .0 + k * 1.5, 1.7 + (p.z - low.z) * 1.05
    known = {}
    for corners, _ in half:
        verts = []
        for p in corners:
            key = tuple(round(q * 1000) for q in p)
            if key not in known:
                known[key] = s.vert(move(p))
            verts.append(known[key])
        if len(set(verts)) == len(verts) and not s.bm.faces.get(verts):
            # Dark as it was, with the top of the bar in the ship's second color.
            s.face(verts, ACCENT if min(q.y for q in corners) > low.y + .8 * (high.y - low.y) else DARK)


def spoiler(number, wide, high, across, thick, deep, back, foot, ends, flare=1.0, sweep=0.0):
    """`wide` is half of how wide it is, `high` how high its middle is, `across` from where its ends
    have the main color, `thick` and `deep` how much bigger it is that way, `back` where its middle is,
    `foot` where its posts begin and end on the hull. `flare` is how much bigger its very ends are and
    `sweep` how far back they go."""
    def make(s):
        piece = [q for p in load(os.path.join(SPOILERS, f"spoiler_{number}.glb")) for q in p]
        out = box(piece)[1].x
        is_post = lambda corners: number != 3 and any(p.y < .03 for p in corners) or number != 3 and max(p.y for p in corners) < .0475 and all(.17 < abs(p.x) < .26 for p in corners)
        blade = [q for q in piece if not is_post(q[0])]
        mid = .0565
        known = {}
        for corners, _ in blade:
            verts = []
            for p in corners:
                key = tuple(round(q * 10000) for q in p)
                if key not in known:
                    k = abs(p.x) / out
                    big = 1 + (flare - 1) * max(k - .64, 0) / .36
                    known[key] = s.vert((p.x / out * wide, high + (p.y - mid) * thick * big, back + p.z * deep * big + sweep * max(k - .1, 0) / .9))
                verts.append(known[key])
            if len(set(verts)) < len(verts) or s.bm.faces.get(verts):
                continue
            x = sum(abs(p.x) for p in corners) / len(corners) / out
            n = (corners[1] - corners[0]).cross(corners[2] - corners[0])
            s.face(verts, ends if x > across else SHADE if n.y < 0 and abs(n.y) > n.length * .6 else ACCENT)
        # Two slim posts from one foot, that bend back from the hull up to the blade. On an engine they
        # stand on its ridge, so the foot has to be narrow.
        for m in (1, -1):
            rings = []
            for k in (0, .45, 1):
                x = m * (.06 + .24 * k)
                y = .02 + (high - .02) * k
                a = foot[0] + (back - .24 - foot[0]) * k ** 1.25
                b = foot[1] + (back + .2 - foot[1]) * k ** .8
                t = .058 - .013 * k
                rings.append([(x + d, y, z) for d, z in ((0, a), (t, a + .2 * (b - a)), (t, b - .2 * (b - a)), (0, b), (-t, b - .2 * (b - a)), (-t, a + .2 * (b - a)))])
            s.loft(rings, lambda i, j: BODY if i == 0 and j in (1, 4) else DARK)
    return make


# The .glb's name, and what makes it.
WINGS = {
    "crossed": fighter,
    "long_pods": guard,
    "forked": racer,
    "hoop": hoop,
    "bow_tie": spoiler(1, 2.6, 1.5, .62, 9.0, 13.0, 3.0, (1.3, 2.9), BODY, flare=2.1),
    "paddles": spoiler(2, 3.0, 1.3, .8, 9.0, 13.0, 2.2, (.8, 2.5), BODY, sweep=1.15),
    "hooked_ends": spoiler(3, 2.5, 1.52, .84, 10.0, 15.0, 3.0, (1.3, 2.9), BODY),
    "surfboard": spoiler(4, 2.05, .98, .8, 9.0, 21.0, 2.75, (1.0, 2.8), BODY),
}


def make(new, out):
    if not os.path.isdir(SHIPS) or not os.path.isdir(SPOILERS):
        print("The packs aren't here, so their wings are left out")
        return
    for name, maker in WINGS.items():
        s = new(("wings_" if name in ("crossed", "long_pods", "forked") else "extra_") + name)
        maker(s)
        s.finish(out, 300, False)
