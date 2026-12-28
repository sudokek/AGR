"""What every cut file imports: the modeling tools, colors, the seam and the two paint helpers."""
import math
import bmesh
from mathutils import Vector
from make_ships import Ship, BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT
UP = (1, 0)   # as 6th value of a plate section it stands the plate up: thickness goes sideways
# Every nose ends in this ring and every body starts with it, so that any two fit.
SEAM = (-3.0, .553, .883, .613, .107, -.367, -.827, .083)
def skin(bands=(), strip=DARK):
    """hull tones: bands are the gaps between stations painted in the accent color"""
    return lambda i, j: strip if j == 2 else SHADE if j > 2 else ACCENT if i in bands else BODY


# Shapes that plates and hulls can't make.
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
    _cut_out(s, [(x + lean * h, y + h, z) for z, h in outline], (thick, 0, 0), tone, edge, mirror, rim)


def flat(s, outline, thick, tone, edge=ACCENT, mirror=True, rim=.07):
    """A flat wing of any outline, given as (x, y, z) points."""
    _cut_out(s, outline, (0, thick, 0), tone, edge, mirror, rim)


def _cut_out(s, points, thick, tone, edge, mirror, rim):
    for m in ((1, -1) if mirror else (1,)):
        sides = [[s.vert((m * (p[0] + k * thick[0]), p[1] + k * thick[1], p[2])) for p in points] for k in (1, -1)]
        n = len(points)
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
        # In triangles, as a face with a notch in it is taken for one without by whatever looks for overlaps.
        bmesh.ops.triangulate(s.bm, faces=faces[:2])


def eye(s, x, y, z, way, r, mirror=True, sides=6):
    """A round lamp on the skin at x, y, z that looks along way."""
    d = Vector(way).normalized()
    at = lambda q: (x + d.x * q, y + d.y * q, z + d.z * q)
    horn(s, [(*at(-.12), r * 1.25), (*at(.05), r * 1.15), (*at(.05 + r * .6), r * .55)], [DARK, GLASS], sides, mirror, (DARK, GLASS))


def tooth(s, x, y, z, long, wide, mirror=True):
    """A pointed tooth. long below 0 hangs it down."""
    s.lathe(x, y, z, [(0, wide), (long, .012)], [LIGHT], axis="y", sides=4, mirror=mirror)
