"""Atlas: a boxy truck. Flat black face, cargo deck with rails, a big framed windscreen, four corner pods on beams."""
from kit import *
import bmesh

INFO = {
    "nose": {"name": "Flat face", "good": ["armor"], "bad": ["speed"]},
    "body": {"name": "Cargo deck", "seat": [0, .24, -1.6], "side": .27, "back": .2, "good": ["armor", "boost"], "bad": ["handling"]},
    "cockpit": {"name": "Windscreen", "good": ["handling"], "bad": ["armor"]},
    "wings": {"name": "Corner pods", "tip": [2.86, -.5, 2.6], "root": .75, "good": ["strafe", "armor"], "bad": ["speed"]},
}


def truck(i, j):
    return SHADE if j >= 2 else BODY


def long_panel(s, faces, tone, inset, depth):
    """one sunk panel over several faces in a row"""
    rim = faces[0][s.tone]
    for f in faces:
        if f in s.skin:
            s.skin.remove(f)
    for r in bmesh.ops.inset_region(s.bm, faces=faces, thickness=inset, depth=depth)["faces"]:
        r[s.tone] = rim
    for f in faces:
        f[s.tone] = tone


def sides(h, gaps, j):
    """the same gaps on the right and on the left, each as one row"""
    pairs = [h(i, j) for i in gaps]
    return [p[0] for p in pairs], [p[1] for p in pairs]


def nose(s):
    h = s.hull([(-5.35, .84, 1.0, .84, .08, -.2, -.78, .1), (-4.9, .94, 1.2, .96, .36, -.14, -.98, .2), (-3.38, .9, 1.2, .94, .3, -.16, -1.0, .2), SEAM],
               lambda i, j: ACCENT if i == 0 and j < 2 else truck(i, j))
    s.bm.faces.ensure_lookup_table()
    s.panel([s.bm.faces[-2]], DARK, .07, -.07)
    for row in sides(h, [1], 2):
        long_panel(s, row, ACCENT, .07, -.03)


def body(s):
    h = s.hull([SEAM, (-2.58, .9, 1.28, .92, .28, -.16, -1.0, .2), (.35, .94, 1.32, .96, .38, -.14, -1.04, .22), (2.7, .94, 1.32, .96, .38, -.14, -1.04, .22), (3.3, .76, 1.08, .78, .2, -.16, -.82, .15)], truck)
    s.tail(METAL, .1, plain=True)
    for i in range(5):
        s.box(.3 * (i - 2), -.3, 3.27, .13, .66, .16, DARK, mirror=False)
    s.panel(h(0, 1), DARK, .08, -.1)
    s.panel(h(2, 0), SHADE, .16)
    for row in sides(h, [1, 2], 2):
        long_panel(s, row, ACCENT, .08, -.03)
    s.box(.6, .42, 1.55, .26, .3, 1.9, METAL, .8)
    s.box(.6, .6, 2.2, .2, .26, .34, DARK)
    s.box(0, .37, 1.55, .4, .16, 2.1, ACCENT, .8, mirror=False)


def cockpit(s):
    # the orange sill under the glass, then the tall framed screen and its glass roof
    s.cab([(-1.9, .66, .84, .0, -.04), (-1.72, .68, .88, .2, .0), (-1.05, .7, .89, .98, .03), (.02, .7, .88, 1.06, .05), (1.35, .44, .72, .3, .02)], [ACCENT, GLASS, GLASS, BODY], sill=-.29)
    # the deck's rails with black stacks, and its orange strip, small behind the glass
    s.box(.5, .44, .72, .15, .36, .8, METAL, .85)
    s.box(.5, .6, .98, .13, .18, .2, DARK)
    s.loft([[(a * .15, y + b, z) for a, b in ((-1, .05), (1, .05), (1, -.2), (-1, -.2))] for z, y in ((.12, 1.0), (1.3, .33))], lambda i, j: ACCENT, (ACCENT, ACCENT))


def wings(s):
    # Square beams. Their roots are thin (hidden in the body) so that they also fit between stacked engines,
    # and the front one ends before the engines begin.
    for a, b in ((-1.0, .14), (2.0, 3.1)):
        for m in (1, -1):
            s.loft([[(m * x, y + h * t, z) for h, z in ((1, a), (1, b), (-1, b), (-1, a))] for x, y, t in ((.75, -.4, .05), (1.0, -.42, .16), (2.3, -.5, .16))], lambda i, j: DARK, (DARK, DARK))
    x, y = 2.36, -.5
    # front pod: a drum with a spike and five paddles round it, its pipe runs back into the rear pod
    s.lathe(x, y, -1.6, [(-.35, .03), (.1, .25), (1.0, .28), (1.35, .5), (1.8, .5), (2.1, .2), (3.3, .2)], [METAL, DARK, DARK, ACCENT, METAL, DARK], sides=6)
    for m in (1, -1):
        for i in range(5):
            s.spoke(m * x, y, m * 72 * i, .2, .5, -1.35, -.4, .14, BODY)
    # rear pod: four tubes with orange tips, strapped together
    for dx in (-.23, .23):
        for dy in (-.23, .23):
            s.lathe(x + dx, y + dy, 1.05, [(0, .05), (.4, .25), (2.9, .25), (2.9, .19), (2.75, .17)], [ACCENT, BODY, METAL, GLOW], sides=5)
    for z in (1.75, 3.35):
        s.box(x, y, z, .92, .92, .2, DARK)
