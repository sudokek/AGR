"""One engine from each of the 44 ships, for the ship editor. make_parts.py builds them like its own fifteen: 6 long, radius 1.6,
seen here in shares: a is how far back (0 to 1), and every width or height is a share of the radius. The fire comes out at a = 1."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "cuts"))
from kit import *
from kit import _cut_out
R, L = 1.6, 6.0
Z = lambda a: -3 + L * a
A, B, S, D, M, G, W, C = ACCENT, BODY, SHADE, DARK, METAL, GLOW, LIGHT, GLASS
ROUND = [(math.cos(math.tau * (q + .5) / 10), math.sin(math.tau * (q + .5) / 10)) for q in range(10)]
BOX = [(-1, .7), (-.75, 1), (.75, 1), (1, .7), (1, -.7), (.75, -1), (-.75, -1), (-1, -.7)]
DIAMOND = [(0, 1), (1, 0), (0, -1), (-1, 0)]


def spin(s, steps, tones, sides=10, x=0, y=0, k=1):
    s.lathe(x * R, y * R, -3, [(a * L, b * R * k) for a, b in steps], tones, sides=sides, mirror=False)


def jet(s, body, tones, r=.92, a=.8, sides=10, x=0, y=0):
    """A turned shape that ends in a burning nozzle of radius r, which begins at a."""
    d = 1 - a
    spin(s, body + [(a, r * .86), (a + d * .35, r), (a + d * .5, r * .86), (1, r), (1 - d * .25, r * .72)], tones + [D, M, D, M, G], sides, x, y)


def plain(s, r=1.0, nozzle=.92, a=.8, sides=10, x=0, y=0, tone=A, band=S):
    jet(s, [(.1, .5 * r), (0, .8 * r), (.12, r), (.3, 1.04 * r), (.38, 1.04 * r), (a - .07, .96 * r)], [D, D, tone, band, tone], nozzle, a, sides, x, y)


def hoop(s, steps, tones, n=14, squash=1.0, turn=.5):
    """A hollow ring: steps go once round its wall."""
    rings = [[(b * R * math.cos(math.tau * (q + turn) / n), b * R * squash * math.sin(math.tau * (q + turn) / n), Z(a)) for q in range(n)] for a, b in steps + steps[:1]]
    s.loft(rings, lambda i, j: tones[i], (None, None))


def loft(s, shape, stations, tones, caps=(D, D), x=0, y=0):
    """Any outline drawn back along the engine. stations: a, width, height, and how far it is moved up."""
    return s.loft([[((x + px * w) * R, (y + (up[0] if up else 0) + py * h) * R, Z(a)) for px, py in shape] for a, w, h, *up in stations], lambda i, j: tones[i], caps)


def fire(s, faces, inset=.1, deep=.2):
    s.panel([faces["back"]], G, inset, -deep)


def fin(s, angle, outline, thick, tone, edge=S, rim=.07, x=0, y=0):
    """An upright fin that points out from the middle at an angle (0 is up). outline: a, distance from the middle."""
    q = math.radians(angle); ox, oy = math.sin(q), math.cos(q)
    _cut_out(s, [(x * R + ox * d * R, y * R + oy * d * R, Z(a)) for a, d in outline], (oy * thick * R, -ox * thick * R, 0), tone, edge, False, rim)


def arm(s, path, tones, sides=6, mirror=False, caps=(D, D)):
    horn(s, [(p[0] * R, p[1] * R, Z(p[2]), p[3] * R, (p[4] if len(p) > 4 else p[3]) * R) for p in path], tones, sides, mirror, caps)


def around(n, turn=0):
    return [(math.degrees(math.tau * i / n) + turn, math.sin(math.tau * i / n + math.radians(turn)), math.cos(math.tau * i / n + math.radians(turn))) for i in range(n)]


def bar(s, angle, r0, r1, a0, a1, thick, tone, lean=0.0, tip=1.0):
    s.spoke(0, 0, angle, r0 * R, r1 * R, Z(a0), Z(a1), thick * R, tone, lean * L, tip)


def block(s, x, y, a, w, h, long, tone, taper=1.0):
    s.box(x * R, y * R, Z(a), w * R, h * R, long * L, tone, taper, mirror=False)


# --- the twelve new ones
def fenrir(s):  # rockets that hunt in a pack, with fangs round their fire
    for _, x, y in around(4, 45):
        jet(s, [(.1, .1), (.18, .42), (.7, .42)], [B, A], .4, .82, 6, x * .56, y * .56)
    spin(s, [(.24, .6), (.26, 1.06), (.36, 1.06), (.38, .6)], [D, S, D], 8)
    spin(s, [(.56, .6), (.58, 1.06), (.66, 1.06), (.68, .6)], [D, D, D], 8)
    for _, x, y in around(4):
        arm(s, [(x * .95, y * .95, .6, .17, .1), (x * 1.14, y * 1.14, .74, .13, .09), (x * .98, y * .98, .99, .012)], [S, W])


def roc(s):  # an egg-shaped burner in the grip of two feet
    jet(s, [(.1, .4), (.02, .62), (.14, .9), (.34, 1.0), (.6, .92), (.72, .74)], [D, D, B, A, B], .8, .82)
    for m in (1, -1):
        for y, spread in ((.55, .3), (.0, .0), (-.55, -.3)):
            arm(s, [(m * .75, y * .6, .12, .15, .1), (m * 1.1, y * .9, .3, .16, .12), (m * 1.16, y + spread * .4, .5, .13, .1), (m * .98, y + spread * .5, .68, .09), (m * .74, y * .8 + spread * .4, .8, .012)], [S, A, W, W], 5)


def yaksha(s):  # a vault door in front, bolts and wheel and all, and a square fire behind it
    spin(s, [(.03, .95), (.03, 1.1), (.07, 1.18), (.17, 1.18), (.2, 1.0), (.22, .74), (.34, .74)], [M, A, A, S, D, D], 16)
    for deg, *_ in around(8, 22.5):
        bar(s, deg, .72, .98, .0, .05, .09, M)
        bar(s, deg, 1.1, 1.27, .09, .15, .08, M)
    spin(s, [(-.07, .1), (-.05, .18), (.04, .18)], [B, M], 8)
    hoop(s, [(-.055, .52), (-.055, .62), (-.02, .62), (-.02, .52)], [B, B, B, B], 12)
    for deg, *_ in around(3):
        bar(s, deg, .1, .56, -.045, -.025, .05, B)
    fire(s, loft(s, BOX, [(.3, .8, .7), (.36, .9, .8), (.62, .9, .8), (.68, .74, .62), (.78, .74, .62), (1, 1.0, .74)], [B, A, B, D, M]), .12)


def seraph(s):  # a bare burning heart held in six wings of flame
    spin(s, [(-.02, .04), (.1, .36), (.2, .5), (.24, .3)], [A, S, D], 8)
    spin(s, [(.2, .3), (.32, .66), (.44, .74), (.58, .56), (.74, .3)], [G] * 4, 8)
    jet(s, [(.72, .3), (.76, .52)], [D], .6, .84, 8)
    for i, (deg, *_) in enumerate(around(6, 30)):
        k = 1 if i % 3 else .82
        fin(s, deg, [(.1, .34), (.3, .96 * k), (.36, .84 * k), (.62, 1.28 * k), (.68, 1.06 * k), (.98, 1.24 * k), (.76, .48), (.6, .8), (.36, .78)], .06, A, W, .05)


def azathoth(s):  # a square throat with arms that feel round its fire
    f = loft(s, BOX, [(.0, .74, .74), (.05, .88, .88), (.34, .92, .92), (.36, .98, .98), (.46, .98, .98), (.48, .9, .9), (.72, .84, .84), (.76, .74, .74), (1, .86, .86)], [A, B, D, A, D, B, D, M])
    s.panel([f["front"]], D, .14, -.5)
    fire(s, f, .14)
    for y in (-.36, 0, .36):
        block(s, 0, y, .02, 1.36, .1, .03, M)
    for x, y in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        arm(s, [(x * .74, y * .74, .46, .2), (x * 1.0, y * .98, .62, .17), (x * 1.12, y * 1.0, .8, .13), (x * .98, y * .82, .95, .08), (x * .84, y * .94, .98, .012)], [B, A, A], 5)


def sleipnir(s):  # an arrow: fire runs down its point, and feathers steer it
    spin(s, [(.12, .4), (.02, .62), (.12, .8), (.26, .84), (.33, .84), (.58, .78), (.66, .7), (.62, .5)], [D, D, A, S, A, M, G], 8)
    spin(s, [(-.16, .03), (.04, .22), (.14, .34)], [M, M], 8)
    spin(s, [(.62, .42), (.72, .38), (.78, .3), (1.0, .03)], [G, M, D], 8)
    for deg, *_ in around(3):
        fin(s, deg, [(.18, .74), (.44, 1.24), (.52, 1.1), (.6, 1.28), (.68, 1.12), (.78, 1.28), (.64, .66)], .045, A, B, .06)


def asterion(s):  # two cages one above the other, and the horns in front
    for y in (.52, -.52):
        spin(s, [(.04, .2), (.1, .46), (.24, .5), (.27, .3)], [D, A, D], 8, 0, y)
        spin(s, [(.24, .2), (.36, .34), (.48, .22), (.6, .34), (.72, .2)], [G] * 4, 6, 0, y)
        jet(s, [(.68, .3), (.7, .5), (.78, .5)], [D, A], .5, .8, 8, 0, y)
        for _, x, u in around(4, 45):
            block(s, x * .42, y + u * .42, .47, .08, .08, .48, M)
    block(s, 0, 0, .16, .7, .3, .16, S)
    arm(s, [(.2, .0, .14, .2), (.75, .02, .16, .2), (1.12, .1, .08, .15), (1.24, .34, -.06, .012)], [D, W, W], 6, True)


def bayard(s):  # a mill wheel that shovels the air in, and a box burner behind it
    n, c = 14, .3
    at = lambda x, r, q: (x * R, r * R * math.sin(q), Z(c) - r * R * math.cos(q))
    for m in (1, -1):
        rings = [[at(m * x, r, math.tau * (i + .5) / n) for i in range(n)] for x, r in ((.78, .84), (.78, 1.02), (.98, 1.02), (.98, .84), (.78, .84))]
        s.loft(rings, lambda i, j: [S, A, S, S][i], (None, None))
        s.loft([[at(m * x, r, math.tau * (i + .5) / 8) for i in range(8)] for x, r in ((.0, .22), (1.0, .22), (1.08, .12))], lambda i, j: [M, B][i], (M, B))
        for i in range(4):
            q = math.tau * (i + .5) / 4
            s.loft([[at(m * x, r, q + d) for x, d in ((.84, -w), (.92, -w), (.92, w), (.84, w))] for r, w in ((.18, .3), (.88, .08))], lambda i, j: B, (B, B))
    for i in range(9):
        q = math.tau * i / 9
        s.loft([[at(x, r, q + d + (r - .5) * .35) for x, d in ((-.8, -.02), (.8, -.02), (.8, .05), (-.8, .05))] for r in (.42, .98)], lambda i, j: M, (M, M))
    fire(s, loft(s, BOX, [(.5, .62, .5), (.56, .72, .6), (.72, .72, .6), (.78, .58, .46), (.84, .58, .46), (1, .84, .7)], [D, A, S, D, M]), .12)


def shoggoth(s):  # a heap of bubbles, some of which look at you
    jet(s, [(.08, .3), (.04, .5), (.2, .8), (.5, .8), (.74, .6)], [D, D, S, S], .66, .8, 8)
    for i, (x, y, a, r) in enumerate(((.5, .55, .16, .5), (-.6, .42, .34, .54), (.1, .72, .5, .48), (.7, -.12, .42, .52), (-.68, -.36, .16, .5), (.2, -.72, .28, .5), (-.3, -.66, .6, .46), (.55, .4, .68, .4), (-.62, .22, .68, .4))):
        spin(s, [(a - r * .24, r * .35), (a - r * .12, r * .9), (a + r * .12, r * .9), (a + r * .24, r * .35)], [B, A if i % 3 else S, B], 6, x, y)
    for x, y, a in ((.78, .86, .16), (-1.06, .62, .34), (1.16, -.2, .42), (.3, -1.14, .28)):
        k = math.hypot(x, y)
        horn(s, [(x * R * .88, y * R * .88, Z(a), .28), (x * R, y * R, Z(a), .26), (x * R + x / k * .12, y * R + y / k * .12, Z(a), .12)], [D, C], 6, False, (D, C))


def kanthaka(s):  # a square intake under a blanket, and fire down a spike
    f = loft(s, BOX, [(.0, .78, .72), (.05, .92, .86), (.3, .94, .88), (.5, .8, .78), (.6, .66, .66)], [M, B, B, D])
    s.panel([f["front"]], D, .12, -.6)
    for x in (-.3, .3):
        block(s, x, 0, .02, .08, 1.3, .04, M)
    cloth = lambda a, w: [(x * R, y * R, Z(a)) for x, y in ((-w, -.42), (-1.0, .74), (-.78, 1.0), (.78, 1.0), (1.0, .74), (w, -.42), (w - .1, -.42), (.9, .6), (-.9, .6), (.1 - w, -.42))]
    s.loft([cloth(.08, 1.08), cloth(.13, 1.12), cloth(.46, 1.24), cloth(.52, 1.26)], lambda i, j: [W, A, W][i], (W, W))
    for x in (-.5, 0, .5):
        block(s, x, 1.04, .3, .16, .12, .3, W)
    spin(s, [(.55, .6), (.6, .76), (.7, .72), (.66, .5)], [D, M, G])
    spin(s, [(.62, .46), (.72, .44), (.78, .34), (1.0, .04)], [G, M, D])


def mjolnir(s):  # the head of a hammer, with a wound handle that ends in fire
    f = loft(s, BOX, [(.0, .84, .84), (.05, 1.04, 1.04), (.13, 1.04, 1.04), (.15, .9, .9), (.27, .9, .9), (.29, 1.04, 1.04), (.38, 1.04, 1.04), (.43, .76, .76)], [M, B, D, A, D, B, S])
    s.panel([f["front"]], D, .22, -.5)
    for y in (-.3, 0, .3):
        block(s, 0, y, .015, 1.3, .1, .03, M)
    steps, tones = [(.4, .56)], []
    for i in range(4):
        a = .43 + i * .09
        steps += [(a, .56), (a + .06, .56), (a + .065, .48), (a + .085, .48)]
        tones += [A if not i else D, A, D, D]
    jet(s, steps, tones, .72, .82, 8)


def gungnir(s):  # the blade of a spear, and three thin blades to steer with
    loft(s, DIAMOND, [(-.18, .02, .02), (.0, .5, .16), (.1, .3, .22)], [M, D], (M, D))
    jet(s, [(.08, .3), (.12, .62), (.3, .72), (.36, .72), (.7, .64)], [D, A, S, A], .7, .82, 8)
    for deg, *_ in around(3, 180):
        fin(s, deg, [(.3, .6), (.62, 1.0), (.94, 1.28), (.84, .96), (.74, .55)], .04, A, W, .05)


# --- the ships there were before
def aeolus(s):  # two fans, one behind the other
    for a, k, turn in ((.06, 1.0, 0), (.4, .86, 25)):
        hoop(s, [(a + .02, 1.14 * k), (a, 1.22 * k), (a + .04, 1.3 * k), (a + .14, 1.3 * k), (a + .17, 1.16 * k)], [M, B, A, D, D], 14)
        for deg, *_ in around(6, turn):
            bar(s, deg, .24, 1.17 * k, a + .06, a + .1, .11, M, .03, 1.4)
    jet(s, [(-.04, .04), (.06, .3), (.3, .36), (.66, .42)], [B, S, A], .52, .8, 8)


def apollo_01(s):  # the tail of a fast car: a wedge, four round pipes and a spoiler
    wedge = [(-1, .5), (-.85, 1), (.85, 1), (1, .5), (1, -.5), (.9, -.8), (-.9, -.8), (-1, -.5)]
    f = loft(s, wedge, [(.0, 1.0, .16, -.3), (.05, 1.12, .24, -.28), (.45, 1.2, .46, -.12), (.52, 1.2, .5, -.1), (.8, 1.2, .56, -.08), (.86, 1.08, .44, -.1)], [D, A, S, A, D])
    s.panel([f["front"]], D, .06, -.3)
    for x in (-.84, -.29, .29, .84):
        jet(s, [(.8, .15), (.84, .24)], [D], .3, .88, 8, x, -.12)
    for m in (1, -1):
        s.loft([[((m * .8 + d * .05) * R, y * R, Z(a)) for d, a in ((-1, p), (1, p), (1, q), (-1, q))] for y, p, q in ((.3, .6, .74), (.98, .76, .86))], lambda i, j: S, (S, S))
    s.loft([[(x * R, (y + u) * R, Z(a)) for y, a, u in ((.94, .72, .0), (.98, .8, .07), (1.06, .93, .0), (.96, .8, -.03))] for x in (-1.26, 1.26)], lambda i, j: A, (S, S))
    for i in range(4):
        block(s, 0, .4 + i * .025, .5 + i * .07, 1.1, .08, .035, D)


def apollo_02(s):  # the fire is the sun, and these are its rays
    plain(s, .8, .74, .78)
    for i, (deg, *_) in enumerate(around(10)):
        long = 1.28 if i % 2 == 0 else 1.05
        bar(s, deg, .7, long, .62, .8, .05, A if i % 2 == 0 else B, .14, .3)


def ares(s):  # a drum in armor, with a grille from a muscle car
    f = loft(s, BOX, [(.0, .8, .66), (.04, .9, .76), (.7, .86, .74), (.76, .7, .62)], [S, D, D])
    s.panel([f["front"]], D, .1, -.4)
    for i in range(5):
        block(s, -.52 + .26 * i, 0, .015, .08, 1.1, .03, M)
    for a in (.1, .32, .54):
        loft(s, BOX, [(a, 1.0, .84), (a + .02, 1.1, .94), (a + .15, 1.1, .94), (a + .17, 1.0, .84)], [S, A, S], (S, S))
    jet(s, [(.7, .5), (.74, .7)], [D], .78, .8, 8)


def artemis(s):  # a drawn bow, and the arrow on it burns
    spin(s, [(-.12, .02), (.02, .26), (.03, .14), (.3, .16), (.36, .34), (.42, .5), (.6, .54), (.68, .46), (.65, .34)], [M, M, B, D, A, B, M, G], 8)
    spin(s, [(.64, .3), (.74, .28), (.79, .22), (1.0, .03)], [G, M, D], 8)
    bow = [(1.27, .66, .04), (1.2, .54, .08), (1.0, .34, .13), (.62, .2, .16), (.0, .13, .19)]
    for m in (1, -1):
        s.loft([[(m * x * R + d * w * R * .5, u * w * R * 1.5, Z(a) + d * w * R) for d, u in ((-1, 0), (0, 1), (1, 0), (0, -1))] for x, a, w in bow], lambda i, j: W if i == 0 else A if j in (0, 3) else B, (W, S))
        arm(s, [(m * 1.24, 0, .62, .03), (m * .5, 0, .58, .03)], [W], 4)
    for deg in (0, 90, 180, 270):
        fin(s, deg, [(.46, .46), (.6, .86), (.72, .86), (.64, .42)], .05, A, W, .05)


def ascelpius(s):  # a square burner with the air bottles of an ambulance on it
    f = loft(s, BOX, [(.04, .56, .56), (.1, .7, .7), (.72, .68, .68), (.78, .56, .56), (1, .74, .74)], [D, B, D, M])
    s.panel([f["front"]], D, .1, -.3)
    fire(s, f)
    for x, y in ((.72, .5), (-.72, .5), (.72, -.5), (-.72, -.5)):
        spin(s, [(.08, .1), (.11, .3), (.16, .38), (.6, .38), (.66, .26), (.7, .1)], [M, A, W, A, M], 8, x, y)
    for a in (.24, .5):
        loft(s, BOX, [(a, 1.12, .92), (a + .04, 1.12, .92)], [D], (D, D))


def athena(s):  # a round shield in front, and a crest along the top
    spin(s, [(.0, .1), (.03, .5), (.1, .95), (.18, 1.2), (.22, 1.22), (.24, .8)], [W, A, S, A, D], 12)
    jet(s, [(.2, .7), (.3, .78), (.4, .82), (.47, .82), (.74, .74)], [D, A, S, A], .84, .8)
    fin(s, 0, [(.18, .9), (.3, 1.26), (.56, 1.3), (.74, 1.1), (.7, .7), (.3, .7)], .07, S, A, .07)
    for i in range(3):
        for m in (90, 270):
            bar(s, m, .7, 1.0 - i * .06, .3 + i * .12, .36 + i * .12, .2, B, .04, .6)


def atlas(s):  # a truck's motor with its pipes standing up
    f = loft(s, BOX, [(.02, .74, .7), (.06, .86, .8), (.6, .86, .8), (.66, .7, .66)], [M, A, D], (D, D))
    s.panel([f["front"]], D, .1, -.25)
    for i in range(5):
        block(s, 0, -.44 + .22 * i, .03, 1.3, .07, .03, M)
    for m in (1, -1):
        for i in range(3):
            a = .16 + i * .16
            arm(s, [(m * .7, .0, a, .13), (m * 1.02, .2, a + .02, .14), (m * 1.06, .7, a + .04, .13), (m * 1.06, 1.05, a + .1, .16)], [D, M, M], 6, False, (D, G))
    block(s, 0, .86, .32, .8, .2, .4, S)
    jet(s, [(.6, .5), (.68, .66)], [D], .74, .8, 8)


def boreas(s):  # a crystal of ice with a cold flame in it
    six = [(math.cos(math.tau * q / 6), math.sin(math.tau * q / 6)) for q in range(6)]
    loft(s, six, [(-.1, .03, .03), (.18, .7, .7), (.5, .84, .84), (.74, .6, .6)], [W, A, B], (W, D))
    jet(s, [(.7, .45), (.76, .6)], [D], .66, .82, 6)
    for i, (deg, x, y) in enumerate(around(6, 30)):
        k = .5 if i % 2 else .3
        arm(s, [(x * .62, y * .62, .3, .2), (x * .98, y * .98, .44 + k * .2, .17), (x * 1.24, y * 1.24, .56 + k * .7, .012)], [B, W], 4)


def chronos(s):  # clockwork: toothed wheels on a burning axle
    jet(s, [(-.02, .1), (.04, .34), (.7, .34), (.74, .6)], [M, G, D], .74, .82, 8)
    for a, r, n in ((.06, 1.0, 10), (.3, .78, 8), (.52, 1.0, 10)):
        spin(s, [(a, r * .5), (a + .01, r), (a + .12, r), (a + .13, r * .5)], [S, A, S], n)
        for deg, *_ in around(n):
            bar(s, deg, r * .85, r * 1.2, a + .025, a + .105, .1, A if r > .9 else M, 0, .7)


def demeter(s):  # a keg with a dome of a nose and the biggest bell of all
    spin(s, [(-.06, .04), (.0, .4), (.08, .74), (.2, .96), (.24, 1.02), (.3, 1.02), (.33, .92), (.52, .86), (.6, .6), (.64, .6), (.76, .96), (1.0, 1.24), (.92, .9)], [W, A, A, D, B, D, A, D, D, M, M, G], 12)
    for deg, *_ in around(6, 30):
        bar(s, deg, .8, 1.14, .1, .2, .07, B, .05, .5)


def dionysus(s):  # a wine jar: a pointed foot, a fat belly, two handles, and fire out of its neck
    spin(s, [(-.12, .1), (-.08, .2), (-.02, .14), (.08, .5), (.24, .98), (.34, 1.08), (.42, 1.08), (.54, .92), (.66, .5), (.86, .42), (.9, .74), (1.0, .8), (.94, .5)], [S, S, B, B, A, S, A, B, B, B, S, M, G], 12)
    for m in (1, -1):
        arm(s, [(m * .8, 0, .52, .13), (m * 1.14, 0, .58, .12), (m * 1.2, 0, .7, .11), (m * 1.0, 0, .82, .11), (m * .4, 0, .84, .12)], [A, A, A, A], 6)


def eos(s):  # a diamond-shaped ring round a needle
    for m in (1, -1):
        for y in (1, -1):
            s.loft([[((m * x + d * m) * R * .92, y * u * R * .92, Z(a)) for d, a in ((-.1, .26), (.1, .22), (.1, .5), (-.1, .5))] for x, u in ((0.0, 1.32), (1.3, 0.0))], lambda i, j: [A, B, A, S][j], (A, A))
    spin(s, [(.08, .3), (.0, .46), (.12, .6), (.3, .64), (.36, .64), (.58, .56), (.65, .5), (.61, .36)], [D, D, A, S, A, M, G], 8)
    spin(s, [(.6, .32), (.7, .3), (.76, .24), (1.0, .03)], [G, M, D], 8)
    for deg in (0, 90, 180, 270):
        bar(s, deg, .5, 1.2, .3, .42, .06, D)


def hades(s):  # a black furnace with spikes to the front
    f = loft(s, BOX, [(.1, .8, .6), (.16, .98, .76), (.6, .94, .72), (.66, .8, .6), (.74, .84, .62), (1, .98, .76)], [D, S, D, A, D])
    s.panel([f["front"]], G, .16, -.3)
    fire(s, f, .16)
    for x, y in ((.8, .5), (-.8, .5), (.8, -.5), (-.8, -.5), (.0, .72), (.0, -.72)):
        arm(s, [(x, y, .42, .16), (x * 1.12, y * 1.12, .2, .15), (x * 1.1, y * 1.1, -.08, .012)], [A, A], 4)
    for x in (-.42, 0, .42):
        block(s, x, 0, .985, .1, 1.3, .04, D)


def hecate(s):  # three rotors on one hub
    spin(s, [(.02, .1), (.1, .4), (.4, .44), (.6, .3)], [B, S, D], 6)
    for deg, x, y in around(3):
        x, y = x * .62, y * .62
        spin(s, [(.06, .08), (.14, .28), (.24, .34), (.3, .34), (.7, .28), (.78, .2), (1.0, .3), (.95, .18)], [D, A, S, A, D, M, G], 6, x, y)
        bar(s, deg, .2, .6, .2, .36, .14, S)
        for i in range(5):
            s.spoke(x * R, y * R, 72 * i + deg, .22 * R, .64 * R, Z(.58), Z(.65), .07 * R, B, .1 * L, .6)


def helios(s):  # trumpets round a sun
    spin(s, [(.0, .1), (.06, .46), (.2, .56), (.46, .5), (.6, .3)], [W, A, S, D], 10)
    for deg, x, y in around(6):
        spin(s, [(.12, .06), (.15, .15), (.5, .13), (.74, .2), (.9, .32), (1.0, .46), (.93, .24)], [M, A, A, B, M, G], 6, x * .74, y * .74)
    for a in (.24, .5):
        hoop(s, [(a, .78), (a, .95), (a + .05, .95), (a + .05, .78)], [S, S, S, S], 12)


def hephaestus(s):  # a forge: an iron box, a chimney and a glowing hearth
    f = loft(s, BOX, [(.06, .94, .74), (.1, 1.06, .86), (.56, 1.06, .86), (.6, .92, .74), (.7, .7, .58), (.76, .7, .58), (1, .96, .8)], [S, A, S, D, D, M])
    s.panel([f["front"]], G, .18, -.4)
    fire(s, f, .14)
    for x in (-.5, 0, .5):
        block(s, x, -.02, .06, .12, 1.3, .05, D)
    arm(s, [(0, .7, .4, .36), (0, 1.0, .4, .32), (0, 1.03, .41, .38), (0, 1.16, .42, .36)], [S, D, M], 6, False, (D, G))
    for a in (.16, .5):
        loft(s, BOX, [(a, 1.12, .92), (a + .05, 1.12, .92)], [D], (D, D))


def hermes_01(s):  # two prongs that grow into one jet, with a messenger's wings on it
    for m in (1, -1):
        s.loft([[((m * x + px * w) * R, (py * h) * R, Z(a)) for px, py in BOX] for a, x, w, h in ((-.12, .72, .03, .05), (.08, .7, .2, .3), (.3, .56, .3, .46), (.52, .3, .34, .54), (.62, .24, .3, .46))], lambda i, j: [A, A, S, A][i], (S, D))
    jet(s, [(.46, .3), (.54, .62), (.6, .66), (.7, .62)], [D, S, A], .68, .82, 8)
    for m in (1, -1):
        for i in range(3):
            y = .3 - .26 * i
            s.plate([(m * .5 * R, y * R, Z(.36 + i * .05), Z(.58 + i * .05), .1), (m * (1.28 - .14 * i) * R, (y + .62 - .12 * i) * R, Z(.72 + i * .04), Z(.92 + i * .02), .03)], B if i % 2 else A, W, mirror=False)


def hermes_02(s):  # money behind bars: a wide burner in a round cage
    wide = [(x * 1.15, y * .72) for x, y in ROUND]
    f = loft(s, wide, [(.0, .74, .74), (.06, .96, .96), (.3, 1.06, 1.06), (.36, 1.06, 1.06), (.6, .98, .98), (.64, .84, .84), (.8, .84, .84)], [D, A, S, A, D, G])
    s.panel([f["front"]], D, .12, -.4); fire(s, f, .06, .05)
    for _, x, y in around(10, 18):
        arm(s, [(x * 1.06, y * .67, .58, .06), (x * 1.1, y * .7, .84, .06), (x * .98, y * .62, .985, .06)], [M, M], 4)
    hoop(s, [(.93, .92), (.93, 1.1), (.99, 1.1), (.99, .92)], [M, M, M, D], 10, .64)


def icarus(s):  # a burner in a coat of feathers
    jet(s, [(.08, .4), (.0, .56), (.14, .74), (.4, .76), (.72, .58)], [D, D, A, S], .62, .82)
    for row, n, a, r, tone in ((0, 8, .16, 1.0, B), (1, 8, .36, 1.16, A)):
        for deg, *_ in around(n, 22.5 * row):
            bar(s, deg, .62, r, a, a + .16, .19, tone, .26, .45)


def iris(s):  # a prism that splits its fire in three
    three = [(0, 1.0), (.2, .82), (.98, -.52), (.86, -.7), (-.86, -.7), (-.98, -.52), (-.2, .82)]
    f = loft(s, three, [(.02, .7, .7), (.08, .98, .98), (.4, 1.06, 1.06), (.46, 1.06, 1.06), (.78, .96, .96), (.82, .84, .84), (.9, .84, .84)], [D, A, S, A, D, D])
    s.panel([f["front"]], D, .12, -.4)
    for x, y in ((0, .34), (.4, -.32), (-.4, -.32)):
        jet(s, [(.8, .2), (.84, .26)], [D], .33, .88, 6, x, y)
    for m in (1, -1):
        for i, tone in enumerate((W, C, B)):
            s.plate([(m * .5 * R, (.42 - .0) * R, Z(.16 + i * .1), Z(.22 + i * .1), .05), (m * 1.0 * R, -.46 * R, Z(.16 + i * .1), Z(.22 + i * .1), .05)], tone, tone, mirror=False)


def medusa(s):  # pipes that writhe like snakes, each with its own fire
    for i, (deg, x, y) in enumerate(around(6)):
        w = lambda a, r, turn: (r * math.sin(math.radians(deg + turn)), r * math.cos(math.radians(deg + turn)), a)
        arm(s, [(*w(.02 + .04 * (i % 2), .56, 0), .14), (*w(.12, .66, 0), .25), (*w(.36, .78, 34), .23), (*w(.6, .72, 62), .23), (*w(.84, .82, 48), .25), (*w(.99, .86, 40), .3)], [B, A if i % 2 else B, S, A if i % 2 else B, M], 6, False, (W, G))
    spin(s, [(.0, .1), (.08, .44), (.6, .44), (.86, .4), (1.0, .46), (.93, .3)], [S, D, D, M, G], 8)
    spin(s, [(.44, .6), (.45, 1.1), (.52, 1.1), (.53, .6)], [D, D, D], 10)


def nemesis(s):  # nothing round for a radar to see, and a saw for an end
    flat_ = [(-1.24, 0), (-.5, .52), (.5, .52), (1.24, 0), (.5, -.44), (-.5, -.44)]
    f = loft(s, flat_, [(-.02, .5, .2), (.1, .86, .72), (.36, 1.02, 1.0), (.42, 1.02, 1.0), (.78, .92, .84), (.82, .8, .66), (.9, .8, .66)], [S, A, S, A, D, D])
    s.panel([f["front"]], D, .06, -.2); fire(s, f, .08, .1)
    for i in range(6):
        x = -.85 + .34 * i
        for y in (.3, -.26):
            s.loft([[((x + d * w) * R, (y + u * .05) * R, Z(a)) for d, u in ((-1, 1), (1, 1), (1, -1), (-1, -1))] for a, w in ((.8, .17), (1.0, .015))], lambda q, j: A if y > 0 else S, (D, D))


def nike(s):  # two slim jets in one coat, louvers on top
    egg = [(x * 1.16, y * .62) for x, y in ROUND]
    loft(s, egg, [(.08, .86, .86), (.14, 1.04, 1.04), (.34, 1.08, 1.08), (.4, 1.08, 1.08), (.7, .98, .98), (.76, .8, .8)], [D, A, S, A, D], (D, D))
    for x in (.56, -.56):
        jet(s, [(.06, .28), (.0, .42), (.1, .48), (.72, .46)], [D, M, B], .46, .82, 8, x)
    for i in range(4):
        block(s, 0, .6, .24 + i * .1, .9, .1, .05, D)
    for m in (35, -35):
        fin(s, m, [(.5, .6), (.74, 1.2), (.86, 1.22), (.74, .55)], .045, B, W, .05)


def orion(s):  # a racing tire that breathes fire
    spin(s, [(.12, .5), (.1, .66), (.06, .74), (.08, 1.0), (.14, 1.12), (.42, 1.12), (.48, 1.0), (.5, .74), (.56, .6)], [D, A, D, D, S, D, D, A], 16)
    for deg, *_ in around(5):
        bar(s, deg, .1, .62, .09, .14, .12, M, 0, .8)
    for a in (.2, .32):
        hoop(s, [(a, 1.1), (a, 1.16), (a + .025, 1.16), (a + .025, 1.1)], [D, S, D, D], 12)
    jet(s, [(.5, .5), (.6, .6), (.74, .54)], [A, A], .66, .8, 8)
    for m in (1, -1):
        s.plate([(m * .35 * R, .0, Z(.6), Z(.76), .06), (m * 1.2 * R, .0, Z(.64), Z(.76), .04)], B, A, mirror=False)


def pan(s):  # two rows of cylinders behind a drill
    spin(s, [(-.14, .03), (-.02, .24), (.0, .36), (.08, .4), (.56, .5), (.64, .76), (.74, .8)], [M, D, A, D, S, S], 8)
    for a, turn in ((.12, 0), (.34, 36)):
        for deg, *_ in around(5, turn):
            bar(s, deg, .32, .9, a, a + .16, .19, M)
            bar(s, deg, .88, 1.16, a - .015, a + .175, .24, A)
    jet(s, [(.7, .6), (.74, .72)], [D], .84, .8)


def pegasus(s):  # a propeller, one star of cylinders and a long tail pipe
    spin(s, [(-.08, .04), (-.02, .2), (.06, .28), (.12, .44), (.4, .5), (.46, .66), (.52, .66)], [B, B, S, D, A, D], 8)
    for deg in (20, 140, 260):
        bar(s, deg, .12, 1.28, .01, .05, .1, B, .0, 1.5)
    for deg, *_ in around(5):
        bar(s, deg, .36, .96, .16, .34, .17, M)
        bar(s, deg, .94, 1.1, .14, .36, .2, A)
    jet(s, [(.48, .5), (.56, .54), (.76, .46)], [A, A], .56, .84, 8)


def poseidon(s):  # three rockets with the points of a trident
    for x, y, k in ((0, .1, 1), (.76, -.1, .84), (-.76, -.1, .84)):
        loft(s, DIAMOND, [(-.16 if k == 1 else -.04, .02, .02), (.1, .3 * k, .2 * k), (.18, .2, .2)], [W, D], (W, D), x, y)
        jet(s, [(.14, .2 * k), (.2, .46 * k), (.7, .44 * k)], [B, A], .46 * k, .82, 8, x, y)
    for a in (.32, .56):
        loft(s, BOX, [(a, 1.16, .5), (a + .06, 1.16, .5)], [S], (S, S))


def selene(s):  # a crescent that holds the burner in its horns
    n, rings = 12, []
    for i in range(n + 1):
        t = i / n; q = math.radians(-140 + 280 * t); w = .03 + .27 * math.sin(math.pi * t)
        rings.append([((1.0 + d * w) * R * math.sin(q), -(1.0 + d * w) * R * math.cos(q), Z(a)) for d, a in ((-.9, .3), (0, .2), (1, .28), (1, .52), (0, .58), (-.9, .5))])
    s.loft(rings, lambda i, j: [B, B, A, S, S, D][j], (W, W))
    jet(s, [(.1, .34), (.0, .5), (.12, .64), (.32, .68), (.38, .68), (.7, .58)], [D, D, A, S, A], .64, .82)
    for deg in (180, 100, 260):
        bar(s, deg, .5, .86, .32, .46, .08, D)


def triton(s):  # a shark's head: a wide mouth under a snout, gills, and a fin on top
    lean = [(x, y, .1 * (1 - y)) for x, y in ROUND]
    f = s.loft([[(x * w * R, (y * h + up) * R, Z(a + k * push)) for x, y, k in lean] for a, w, h, push, up in ((-.02, .74, .4, 1, -.02), (-.05, 1.0, .6, 1, 0), (.12, 1.18, .82, .6, .04), (.4, 1.14, .84, 0, .02), (.66, .84, .7, 0, 0), (.74, .66, .6, 0, 0))], lambda i, j: [D, A, A, A, D][i] if j < 5 or i in (0, 4) else W, (D, D))
    s.panel([f["front"]], D, .06, -.6)
    for x, y, k in lean:
        arm(s, [(x * .9, y * .53, -.035 + k, .13), (x * .62, y * .2, -.02 + k, .012)], [W], 4, False, (W, W))
    fin(s, 0, [(.24, .7), (.56, 1.28), (.66, 1.24), (.6, .6)], .07, A, S, .06)
    for m in (1, -1):
        s.plate([(m * .9 * R, -.1 * R, Z(.42), Z(.6), .09), (m * 1.28 * R, -.36 * R, Z(.62), Z(.7), .03)], A, S, mirror=False)
        for i in range(3):
            block(s, m * 1.09, .08, .24 + i * .06, .16, .7 - i * .08, .025, D)
        s.lathe(m * .8 * R, .52 * R, Z(.1), [(-.08, .1), (0, .17), (.1, .1)], [C, C], sides=6, mirror=False)
    jet(s, [(.72, .4), (.76, .54)], [D], .7, .82)


def zeus_01(s):  # a temple: steps, a door, pillars, and the fire inside
    for a, w in ((.0, .7), (.05, .88), (.1, 1.04)):
        f = loft(s, BOX, [(a, w, w * .92), (a + .055, w, w * .92)], [A if w < 1 else S], (B, D))
        if w == .7: s.panel([f["front"]], D, .3, -.2)
    for x, y in ((.8, .7), (-.8, .7), (.8, -.7), (-.8, -.7), (0, .8), (0, -.8)):
        block(s, x, y, .4, .2, .2, .52, B)
    spin(s, [(.14, .5), (.24, .56), (.34, .4), (.44, .56), (.54, .4), (.66, .5)], [G] * 5, 6)
    fire(s, loft(s, BOX, [(.62, 1.04, .96), (.68, 1.04, .96), (.74, .72, .64), (.8, .72, .64), (.84, .6, .54), (1, .84, .76)], [S, A, D, D, M]), .12)


def zeus_02(s):  # two rails with lightning caught between them
    for m in (1, -1):
        loft(s, [(-1, 1), (1, .7), (1, -.7), (-1, -1)], [(-.04, .08 * m, .3), (.1, .26 * m, .6), (.66, .26 * m, .6), (.72, .2 * m, .46)], [S, A, S], (D, D), m * .8)
        for i in range(4):
            block(s, m * .8, 0, .16 + i * .13, .6, 1.24, .035, D)
    bolt = [(-.4, .02), (.42, .14), (-.4, .26), (.42, .38), (-.4, .5), (.3, .62), (0, .74)]
    arm(s, [(x, 0, a, .11) for x, a in bolt], [G], 4, False, (G, G))
    loft(s, BOX, [(.66, .84, .5), (.72, .92, .58), (.78, .92, .58)], [S, A], (D, D))
    fire(s, loft(s, BOX, [(.76, .7, .42), (1, .96, .58)], [M]))


# id, name in the editor, how wide and high its fire is (shares of the radius), and where it starts
ENGINES = {
    "fenrir_01": (fenrir, "Wolf pack", .8, .8, 1), "roc_01": (roc, "Talon egg", .74, .74, 1), "yaksha_01": (yaksha, "Vault door", .86, .6, 1), "seraph_01": (seraph, "Burning heart", .5, .5, 1),
    "azathoth_01": (azathoth, "Hungry throat", .72, .72, 1), "sleipnir_01": (sleipnir, "Feathered bolt", .6, .6, .64), "asterion_01": (asterion, "Bull's lungs", .42, .92, 1), "bayard_01": (bayard, "Mill wheel", .7, .56, 1),
    "shoggoth_01": (shoggoth, "Bubble heap", .6, .6, 1), "kanthaka_01": (kanthaka, "Saddled spike", .62, .62, .68), "mjolnir_01": (mjolnir, "Hammerhead", .66, .66, 1), "gungnir_01": (gungnir, "Spear thrower", .64, .64, 1),
    "aeolus_01": (aeolus, "Twin winds", .47, .47, 1), "apollo_01": (apollo_01, "Quad pipes", 1.1, .26, 1), "apollo_02": (apollo_02, "Sunburst", .68, .68, 1), "ares_01": (ares, "War drum", .7, .7, 1),
    "artemis_01": (artemis, "Bow and arrow", .42, .42, .66), "ascelpius": (ascelpius, "Air bottles", .62, .62, 1), "athena_01": (athena, "Shield jet", .76, .76, 1), "atlas_01": (atlas, "Hauler engines", .67, .67, 1),
    "boreas_01": (boreas, "Ice crystal", .6, .6, 1), "chronos_01": (chronos, "Clockwork", .67, .67, 1), "demeter_01": (demeter, "Big bell", 1.08, 1.08, 1), "dionysus_01": (dionysus, "Wine jar", .6, .6, 1),
    "eos_01": (eos, "Diamond needle", .44, .44, .63), "hades_01": (hades, "Furnace", .8, .6, 1), "hecate_01": (hecate, "Three rotors", .8, .8, 1), "helios_01": (helios, "Trumpets", 1.0, 1.0, 1),
    "hephaestus": (hephaestus, "Forge", .8, .66, 1), "hermes_01": (hermes_01, "Winged heel", .62, .62, 1), "hermes_02": (hermes_02, "Money cage", .9, .56, .8), "icarus_01": (icarus, "Feather coat", .57, .57, 1),
    "iris": (iris, "Prism", .7, .6, 1), "medusa_01": (medusa, "Snake pit", 1.0, 1.0, 1), "nemesis_01": (nemesis, "Saw slot", .8, .28, .9), "nike_01": (nike, "Double jet", .95, .42, 1),
    "orion_01": (orion, "Racing slick", .6, .6, 1), "pan_01": (pan, "Drill radial", .76, .76, 1), "pegasus_01": (pegasus, "Prop star", .5, .5, 1), "poseidon_01": (poseidon, "Trident", 1.05, .4, 1),
    "selene_01": (selene, "Crescent jet", .58, .58, 1), "triton_01": (triton, "Shark mouth", .6, .6, 1), "zeus_01": (zeus_01, "Temple", .7, .62, 1), "zeus_02": (zeus_02, "Caught bolt", .82, .46, 1),
}
