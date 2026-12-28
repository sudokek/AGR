"""Nemesis: a stealth arrowhead, all flat facets and knife edges, with a saw-toothed tail."""
from kit import *
import bmesh

INFO = {
    "nose": {"name": "Arrowhead", "good": ["speed"], "bad": ["armor"]},
    "body": {"name": "Stealth hull", "seat": [0, .22, -1.6], "side": .75, "back": .12, "good": ["speed", "handling"], "bad": ["armor"]},
    "cockpit": {"name": "Stealth cabin", "good": ["speed"], "bad": ["handling"]},
    "wings": {"name": "Sawtooth", "tip": [3.0, -.42, 2.0], "root": .45, "good": ["speed", "handling"], "bad": ["armor"]},
}


def gem(s, outline, top, low, tones, under, y=-.42, root=None):
    """A flat jagged outline with a peak above and one below, on both sides. tones: one per edge.
    root: heights of the inner end above and below (z, top, bottom) where the last edge would be."""
    skins = []
    for m in (1, -1):
        E = [s.vert((m * x, y, z)) for x, z in outline]
        T, L = s.vert((m * top[0], top[1], top[2])), s.vert((m * low[0], low[1], low[2]))
        n = len(E)
        faces = []
        for i in range(n - (1 if root else 0)):
            a, b = E[i], E[(i + 1) % n]
            faces += [s.face((a, b, T), tones[i]), s.face((b, a, L), under[i])]
        if root:
            z, up, down = root
            x = outline[0][0]
            U, D = s.vert((m * x, up, z)), s.vert((m * x, down, z))
            faces += [s.face((E[-1], U, T), tones[-1]), s.face((U, E[0], T), tones[-1]), s.face((D, E[-1], L), under[-1]), s.face((E[0], D, L), under[-1]), s.face((E[0], U, E[-1], D), DARK)]
        bmesh.ops.recalc_face_normals(s.bm, faces=faces)
        skins += faces
    s.skin += skins


def facets(i, j):
    # the top is dark, the slopes change from facet to facet
    return DARK if j in (2, 4) else SHADE if j == 3 else BODY


def nose(s):
    s.hull([(-8.0, .01, .02, .01, -.4, -.42, -.44, .005), (-5.6, .2, .44, .26, -.12, -.41, -.62, .02), SEAM], lambda i, j: DARK if j in (2, 4) else SHADE if j == 3 else BODY)
    # the knife edges, with the first two teeth of the saw
    gem(s, [(0, -7.95), (1.24, -3.75), (.98, -4.0), (.9, -3.05), (.3, -3.05)], (.62, -.2, -3.9), (.6, -.62, -3.9), [SHADE, BODY, SHADE, BODY, BODY], [DARK, SHADE, DARK, SHADE, SHADE])
    s.plate([(.44, -.38, -6.1, -4.5, .035), (.98, -.36, -4.75, -4.25, .025)], ACCENT, ACCENT)


def body(s):
    s.hull([SEAM, (-1.0, .56, .96, .74, .34, -.4, -.92, .05), (.9, .6, 1.0, .82, .44, -.42, -.92, .03), (2.7, .48, .88, .66, .3, -.42, -.78, .03)], facets)
    s.tail()
    gem(s, [(.6, -2.95), (1.8, 1.7), (1.42, 1.35), (1.3, 3.3), (.92, 2.3), (.72, 3.55), (.4, 2.4)], (1.16, .02, .9), (1.0, -.86, .9), [SHADE, BODY, SHADE, BODY, SHADE, BODY, BODY], [DARK, SHADE, DARK, SHADE, DARK, SHADE, SHADE])
    # pink slashes along the knife edges, and a dark deck between two ridges that ends in teeth too
    s.plate([(.86, -.34, -2.3, -.5, .04), (1.56, -.36, .55, 1.25, .025)], ACCENT, ACCENT)
    gem(s, [(0, .75), (.34, .45), (.72, 1.7), (.6, 3.5), (.34, 2.75), (0, 3.3)], (.42, .56, 1.5), (.3, .1, 1.7), [DARK, BODY, SHADE, BODY, DARK, DARK], [DARK] * 6, y=.36)


def cockpit(s):
    s.cab([(-1.9, .1, .3, .12, -.02), (-1.05, .26, .5, .56, 0), (.3, .28, .52, .72, 0), (1.45, .09, .26, .42, 0)], [GLASS, GLASS, BODY], sill=-.28)
    # its collar: a pink slash along each side, then teeth like the tail's. It goes straight down, so it stands on any body
    line = [(.3, .2, -1.45), (.68, .27, .6), (.5, .32, .3), (.5, .4, 1.8), (.2, .36, 1.1), (.1, .36, 1.1)]
    tones = [ACCENT, BODY, SHADE, BODY, DARK, DARK]
    for m in (1, -1):
        up, low = [s.vert((m * x, y, z)) for x, y, z in line], [s.vert((m * x, -.28, z)) for x, y, z in line]
        top, n, one = s.vert((m * .44, .46, .4)), len(line), []
        for i in range(n):
            k = (i + 1) % n
            one += [s.face((up[i], up[k], top), tones[i]), s.face((up[i], low[i], low[k], up[k]), SHADE if i in (0, 2) else DARK)]
        one += bmesh.ops.triangulate(s.bm, faces=[s.face(low, DARK)])["faces"]
        bmesh.ops.recalc_face_normals(s.bm, faces=one)
    s.vents(0, .64, .75, .3, .5, 4, -.13)


def wings(s):
    gem(s, [(.75, -2.4), (3.12, 2.35), (2.36, 1.7), (1.95, 3.7), (1.2, 2.15), (.75, 2.4)], (1.7, -.02, .95), (1.5, -.66, .9), [BODY, BODY, SHADE, BODY, SHADE, SHADE], [DARK, SHADE, DARK, SHADE, DARK, DARK], root=(.6, -.16, -.56))
    s.plate([(.45, .12, .6, 2.5, .08, UP), (1.4, 1.2, 2.2, 3.5, .04, UP)], BODY, ACCENT)
    s.plate([(.75, -.3, -2.9, -1.6, .06), (1.75, -.2, -1.55, -.85, .03)], SHADE, ACCENT)
