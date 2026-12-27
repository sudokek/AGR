"""The hold of the transport in three stages, its hull from outside, and what stands in it.
Axes of the game: x right, y up, z back, the window is at the front (-z), the floor at y 0.
UV.y 1 marks a face that takes the tint of its instance (team colours).
blender -b --factory-startup -P garage_hold.py -- <folder>"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
kit.ARGS = [sys.argv[sys.argv.index("--") + 1]]
WHITE = "ffffff"


def tint(m, on=True):
    m.part = 1.0 if on else 0.0


def bar(m, a, b, w, color, kind=PLAIN, h=None):
    """A square beam from a to b."""
    m.tube(a, b, w * .72, color, 4, kind=kind)


def slab(m, x0, x1, y0, y1, z0, z1, color, kind=PLAIN, cap=None):
    m.box((x0 + x1) / 2, y0, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, color, kind, cap_color=cap)


def floor(m, wide, front, back, step, shades, seam="15161a", drop=.3):
    slab(m, -wide, wide, -drop - .3, -.06, front, back, seam)
    nx, nz = round(2 * wide / step), round((back - front) / step)
    sx, sz = 2 * wide / nx, (back - front) / nz
    for i in range(nx):
        for k in range(nz):
            x, z = -wide + sx * i, front + sz * k
            slab(m, x + .025, x + sx - .025, -.1, 0, z + .025, z + sz - .025, shades[(i * 7 + k * 5 + i * k) % len(shades)])


def lamp(m, x, y, z, w, d, case="22242a", glow="fff1d0", kind=GLOW):
    slab(m, x - w / 2, x + w / 2, y, y + .22, z - d / 2, z + d / 2, case)
    slab(m, x - w / 2 + .06, x + w / 2 - .06, y - .05, y + .01, z - d / 2 + .06, z + d / 2 - .06, glow, kind)


# --- The three holds ---

def bay_start(m):
    """The cargo deck of the freighter that carries everybody's freight. It is far too large:
    your corner is only its near right end. x -42 to 26, 27 high, the window 34 m ahead."""
    L, R, H, F, B = -42.0, 26.0, 27.0, -34.0, 22.0
    WALL, RIB, DARK, STEEL, BEAM = "4d4744", "3a3634", "24252a", "4a4d55", "2f2f33"
    slab(m, L, R, -.6, -.06, F, B, "15161a")
    shades = ["3b3d44", "35373d", "40424a", "383a40", "3d3f45"]
    nx, nz = 17, 14
    sx, sz = (R - L) / nx, (B - F) / nz
    for i in range(nx):
        for k in range(nz):
            slab(m, L + sx * i + .03, L + sx * (i + 1) - .03, -.1, 0, F + sz * k + .03, F + sz * (k + 1) - .03, shades[(i * 7 + k * 5 + i * k) % 5])
    # The lane the loaders use, right through the middle.
    for x in (-3.2, 3.2):
        slab(m, x - .09, x + .09, 0, .012, F + 1.5, -8.5, "9a7a2c")
    for x, side in ((L, -1), (R, 1)):
        a = lambda d: (min(x, x - side * d), max(x, x - side * d))
        slab(m, *sorted((x, x + side * .5)), 0, H, F, B, WALL)
        slab(m, *a(.5), 0, 2.2, F, B, DARK)
        slab(m, *a(.56), 2.2, 2.42, F, B, "8a6a24")
        for k in range(28):
            z = F + 1 + k * 2
            slab(m, *a(.2), 2.42, H, z - .4, z + .4, RIB)
        for k in range(8):
            z = F + 3 + k * 7
            slab(m, *a(1.3), 0, H, z - .5, z + .5, BEAM)
        # A walkway with a rail, and the lit windows of whoever works up there.
        slab(m, *a(2.4), 9.0, 9.35, F, B, "3a3c44")
        slab(m, x - side * 2.4 - .05, x - side * 2.4 + .05, 10.3, 10.4, F, B, "8a8d95")
        for k in range(28):
            z = F + 1 + k * 2
            slab(m, x - side * 2.4 - .04, x - side * 2.4 + .04, 9.35, 10.3, z - .04, z + .04, "5a5d66")
        for k in range(8):
            z = F + 6.5 + k * 7
            slab(m, *a(.32), 11.2, 12.6, z - 1.6, z + 1.6, "f0c98a" if k % 3 else "8fa6b8", SOFT)
        m.tube((x - side * .8, 17.5, F), (x - side * .8, 17.5, B), .45, "6b4a3a", 6)
        m.tube((x - side * .7, 19.2, F), (x - side * .7, 19.2, B), .26, "4e5560", 6)
    slab(m, L, R, H, H + .5, F, B, "232225")
    for k in range(8):
        z = F + 3 + k * 7
        slab(m, L, R, H - 1.9, H, z - .32, z + .32, BEAM)
        slab(m, L, R, H - 2.1, H - 1.86, z - .5, z + .5, "3b3b40")
    for x in (-28, -14, 0, 14):
        slab(m, x - .2, x + .2, H - .9, H, F, B, "2a2a2e")
    for x in (-11, 11):
        for z in (-27.5, -13.5, .5):
            m.tube((x, H - 2, z), (x, H - 3.4, z), .06, "151515", 4)
            lamp(m, x, H - 3.7, z, 4.6, .9, glow="dfeaf2")
    # The front: a cargo door as high as a house, with three panes.
    lo, hi = 2.4, 19.0
    slab(m, L, R, 0, lo, F - 1.2, F, "34302f")
    slab(m, L, R, hi, H + .5, F - 1.2, F, "34302f")
    slab(m, L, -30.0, lo, hi, F - 1.2, F, "3d3836")
    slab(m, 23.4, R, lo, hi, F - 1.2, F, "3d3836")
    for x in (-17.2, 5.9):
        slab(m, x - .5, x + .5, lo, hi, F - .9, F + .2, "4c4846")
        for y in (5.0, 9.4, 13.8, 18.0):
            slab(m, x - .68, x + .68, y - .22, y + .22, F, F + .4, "2a2827")
    slab(m, L, R, lo - .3, lo + .1, F - .9, F + .9, "57524e")
    for k in range(34):
        slab(m, L + k * 2 + .1, L + k * 2 + 1.0, lo - 1.3, lo - .5, F, F + .1, "b0892c")
    slab(m, -30, 23.4, hi - .14, hi + .3, F - .8, F + .5, "57524e")
    for k in range(17):
        slab(m, L + k * 4 + .2, L + k * 4 + 3.8, hi + 1.2, H - .4, F, F + .14, "403b39" if k % 2 else "3a3634")
    slab(m, L, R, 0, H, B, B + .5, WALL)
    slab(m, L, R, 0, 2.2, B - .5, B, DARK)
    slab(m, L, R, 2.2, 2.42, B - .56, B, "8a6a24")
    for k in range(17):
        x = L + 2 + k * 4
        slab(m, x - .5, x + .5, 2.42, H, B - .3, B, RIB)


def pad(m):
    """Where the ship of a great team stands on tour: a stage 1.5 m high with light round it and
    four lamp posts. 8 wide, 11 long."""
    slab(m, -3.6, 3.6, 0, 1.2, -5.1, 5.1, "2b2e36")
    slab(m, -4.0, 4.0, 1.2, 1.5, -5.5, 5.5, "6b7280")
    tint(m)
    for s in (-1, 1):
        slab(m, s * 4.02 - .03, s * 4.02 + .03, .15, 1.15, -4.6, 4.6, WHITE)
        slab(m, -3.2, 3.2, .15, 1.15, s * 5.5 - .03, s * 5.5 + .03, WHITE)
        slab(m, s * 4.03 - .04, s * 4.03 + .04, 1.28, 1.42, -5.5, 5.5, WHITE, GLOW)
        slab(m, -4.0, 4.0, 1.28, 1.42, s * 5.53 - .04, s * 5.53 + .04, WHITE, GLOW)
    tint(m, False)
    for k in range(4):
        slab(m, -1.0, 1.0, 0, 1.5 - k * .36, 5.5 + k * .4, 5.9 + k * .4, "59606e")
    for sx in (-1, 1):
        for sz in (-1, 1):
            slab(m, sx * 3.75 - .16, sx * 3.75 + .16, 1.5, 1.75, sz * 5.25 - .16, sz * 5.25 + .16, "20232a")
            slab(m, sx * 3.75 - .13, sx * 3.75 + .13, 1.75, 1.8, sz * 5.25 - .13, sz * 5.25 + .13, "f4f8ff", GLOW)
    for z in (-1.9, 1.9):
        for s in (-1, 1):
            bar(m, (s * 1.35, 1.5, z), (s * .7, 2.35, z), .18, "8f98a6")
            slab(m, s * .62 - .3, s * .62 + .3, 2.32, 2.44, z - .35, z + .35, "20232a")


def crane(m):
    """What hangs from the rails under the roof: a carriage, four cables and a cradle for a
    ship. The middle of the ship is at the origin."""
    slab(m, -2.6, 2.6, 7.2, 8.4, -1.4, 1.4, "b0892c")
    slab(m, -1.2, 1.2, 6.5, 7.2, -.9, .9, "2b2e36")
    for x in (-1.5, 1.5):
        for z in (-2.1, 2.1):
            m.tube((x, .8, z), (x * .55, 6.6, z * .3), .05, "15161a", 4)
    for z in (-2.1, 2.1):
        slab(m, -1.7, 1.7, .72, .86, z - .1, z + .1, "b0892c")
        for x in (-1.6, 1.6):
            slab(m, x - .07, x + .07, -.95, .8, z - .09, z + .09, "8a6a24")
        slab(m, -1.7, 1.7, -1.05, -.92, z - .16, z + .16, "8a6a24")
    for x in (-2.3, 2.3):
        slab(m, x - .16, x + .16, 7.02, 7.2, -.16, .16, "ffb04a", GLOW)


def loader(m):
    """A small machine that carries a box about by itself. It drives to -z."""
    slab(m, -.8, .8, .25, .75, -1.3, 1.3, "b0892c")
    slab(m, -.7, .7, .75, .85, -1.2, 1.2, "2b2e36")
    for x in (-.8, .8):
        for z in (-.85, .85):
            m.tube((x - .1, .28, z), (x + .1, .28, z), .28, "191a1d", 8)
    slab(m, -.55, .55, .85, 1.75, -.7, 1.0, "5d6674")
    slab(m, -.58, .58, 1.2, 1.32, -.73, 1.03, "c8ced8")
    slab(m, -.6, -.3, .45, .6, -1.36, -1.3, "fff1d0", GLOW)
    slab(m, .3, .6, .45, .6, -1.36, -1.3, "fff1d0", GLOW)
    slab(m, -.07, .07, 1.75, 1.95, .7, .84, "ffb04a", GLOW)


def bay_middle(m):
    """A small transport of your own: clean panels, a stripe in your colour, good light."""
    W, H, F, B = 12.0, 9.6, -10.0, 16.0
    PALE, MID, DARK = "b9c0ca", "8f98a6", "3a404b"
    floor(m, W, F, B, 2.6, ["4a505b", "444a55", "4f5561", "474d58"], "22252c")
    for side in (-1, 1):
        x = W * side
        slab(m, min(x, x + side * .4), max(x, x + side * .4), 0, H, F, B, MID)
        for k in range(10):
            z = F + k * 2.6
            slab(m, min(x - side * .18, x), max(x - side * .18, x), .9, 3.1, z + .06, z + 2.54, PALE if k % 3 else "a9b1bd")
            slab(m, min(x - side * .18, x), max(x - side * .18, x), 3.9, 7.6, z + .06, z + 2.54, "aab2be" if k % 2 else PALE)
        slab(m, min(x - side * .1, x), max(x - side * .1, x), 0, .9, F, B, DARK)
        tint(m)
        slab(m, min(x - side * .24, x), max(x - side * .24, x), 3.22, 3.78, F, B, WHITE)
        tint(m, False)
        # The wall leans in at the top, with a row of light under it.
        rings = [[Vector((x, 7.8, z)), Vector((x - side * 1.9, H, z)), Vector((x, H, z))] for z in (F, B)]
        m.shape(rings, "707a88")
        slab(m, min(x - side * .28, x - side * .16), max(x - side * .28, x - side * .16), 7.7, 7.84, F + .4, B - .4, "dff0ff", GLOW)
        for k in range(5):
            z = F + 1.3 + k * 5.2
            slab(m, min(x - side * .42, x), max(x - side * .42, x), 0, 7.9, z - .22, z + .22, "5d6674")
    slab(m, -W, W, H, H + .4, F, B, "4a515d")
    for k in range(5):
        z = F + 1.3 + k * 5.2
        slab(m, -W, W, H - .36, H, z - .22, z + .22, "5d6674")
    for x in (-3.1, 3.1):
        for z in (-5, 1.2, 7.4, 13):
            lamp(m, x, H - .5, z, 3.4, .5, "2d323b", "eaf6ff")
    # The front: three wide panes, slim posts.
    lo, hi = .95, 8.4
    slab(m, -W, W, 0, lo, F - .6, F, DARK)
    slab(m, -W, W, hi, H + .4, F - .6, F, "5d6674")
    for a, b in ((-W, -W + .8), (W - .8, W)):
        slab(m, a, b, lo, hi, F - .6, F, "5d6674")
    for x in (-6.1, 3.4):
        slab(m, x - .15, x + .15, lo, hi, F - .5, F + .05, "78828f")
    slab(m, -W, W, lo, lo + .14, F - .5, F + .7, "78828f")
    tint(m)
    slab(m, -W + .8, W - .8, lo - .3, lo - .12, F, F + .1, WHITE)
    tint(m, False)
    slab(m, -W, W, 0, H, B, B + .4, MID)
    slab(m, -W, W, 0, .9, B - .1, B, DARK)
    tint(m)
    slab(m, -W, W, 3.22, 3.78, B - .24, B, WHITE)
    tint(m, False)


def bay_top(m):
    """The hall of the flagship: high, dark and polished, light that leads to the window."""
    W, H, F, B = 17.0, 14.0, -14.0, 24.0
    floor(m, W, F, B, 4.2, ["23262f", "20232b", "262a33"], "14161b")
    GOLD = "d9a94a"
    for side in (-1, 1):
        x = W * side
        slab(m, min(x, x + side * .5), max(x, x + side * .5), 0, H, F, B, "343a47")
        # A gallery with a rail, where guests stand.
        slab(m, min(x - side * 3.4, x), max(x - side * 3.4, x), 5.2, 5.65, F, B, "2a2f3a")
        slab(m, min(x - side * 3.44, x - side * 3.3), max(x - side * 3.44, x - side * 3.3), 5.28, 5.5, F, B, GOLD, SOFT)
        slab(m, min(x - side * 3.4, x - side * 3.3), max(x - side * 3.4, x - side * 3.3), 6.65, 6.75, F, B, "8c96a8")
        for k in range(20):
            z = F + 1 + k * 1.95
            slab(m, min(x - side * 3.38, x - side * 3.32), max(x - side * 3.38, x - side * 3.32), 5.65, 6.65, z - .03, z + .03, "59616f")
        for k in range(5):
            z = F + 3.5 + k * 7.7
            # Pillars, each with a line of light up its front.
            slab(m, min(x - side * 1.5, x), max(x - side * 1.5, x), 0, 5.2, z - .6, z + .6, "474f5e")
            slab(m, min(x - side * 1.2, x), max(x - side * 1.2, x), 5.65, H, z - .55, z + .55, "3d4452")
            slab(m, min(x - side * 1.54, x - side * 1.5), max(x - side * 1.54, x - side * 1.5), .5, 4.8, z - .07, z + .07, "bfe4ff", GLOW)
            slab(m, min(x - side * 1.24, x - side * 1.2), max(x - side * 1.24, x - side * 1.2), 7.2, H - 1.2, z - .06, z + .06, "bfe4ff", GLOW)
            if k < 4:
                slab(m, min(x - side * .12, x), max(x - side * .12, x), .8, 4.4, z + 1.2, z + 6.5, "3d4452")
                slab(m, min(x - side * .12, x), max(x - side * .12, x), 6.6, 12.2, z + 1.2, z + 6.5, "3d4452")
    slab(m, -W, W, H, H + .5, F, B, "232731")
    for k in range(5):
        z = F + 3.5 + k * 7.7
        slab(m, -W, W, H - .6, H, z - .6, z + .6, "3d4452")
    slab(m, -W, W, 0, H, B, B + .5, "343a47")
    slab(m, -W, W, 5.28, 5.5, B - .14, B, GOLD, SOFT)
    # Lines of light in the floor, to the window.
    for x in (-5.4, 5.4):
        slab(m, x - .07, x + .07, 0, .015, F + 1, B, "ffd27a", GLOW)
    # The front: one great window with thin ribs.
    lo, hi = .8, 12.6
    slab(m, -W, W, 0, lo, F - .6, F, "2a2f3a")
    slab(m, -W, W, hi, H + .5, F - .6, F, "2a2f3a")
    for a, b in ((-W, -W + .7), (W - .7, W)):
        slab(m, a, b, lo, hi, F - .6, F, "343a47")
    for x in (-8.6, 5.0):
        slab(m, x - .13, x + .13, lo, hi, F - .5, F, "8c96a8")
    slab(m, -W, W, lo - .02, lo + .14, F - .3, F + .3, GOLD)


# --- What they look like from outside ---

def rows_of_light(m, x, z0, z1, y, n, w, h, color, kind=GLOW):
    side = 1 if x > 0 else -1
    for k in range(n):
        z = z0 + (z1 - z0) * (k + .5) / n
        slab(m, min(x, x + side * .12), max(x, x + side * .12), y, y + h, z - w / 2, z + w / 2, color, kind)


def hull_start(m):
    W, H, F = 11.6, 10.0, -10.8
    A, D, G = "6b5648", "4a3d36", "3a3d44"
    slab(m, -W - .6, W + .6, -3.2, -.7, F, 44, D)
    slab(m, -W - .6, W + .6, H, H + 1.6, F, 44, A)
    for side in (-1, 1):
        x = side * W
        slab(m, min(x, x + side * 1.0), max(x, x + side * 1.0), -.7, H, F, 44, A)
        for k in range(9):
            z = F + 2 + k * 6
            slab(m, min(x + side, x + side * 1.5), max(x + side, x + side * 1.5), -3, H + 1.4, z, z + .9, D)
        for k in range(4):
            slab(m, min(x + side * 1.2, x + side * 4.8), max(x + side * 1.2, x + side * 4.8), 1, 6, 10 + k * 7.4, 16.6 + k * 7.4, ["7a3b30", "3f5566", "8a6a34", "4d5a48"][k])
        rows_of_light(m, x + side * 1.0, F + 3, 8, 7.4, 6, .8, .5, "ffd9a0")
    slab(m, -W, W, -3.2, H + 1.6, 44, 47, D)
    slab(m, -7, 7, H + 1.6, H + 5.4, 27, 40, "5d4c42")
    slab(m, -7.1, 7.1, H + 3.4, H + 4.4, 26.8, 34, "ffe0a8", SOFT)
    m.tube((4, H + 5.4, 36), (4, H + 13, 36), .25, "8a8d95", 5)
    slab(m, 3.6, 4.4, H + 13, H + 13.8, 35.6, 36.4, "ff5a4a", GLOW)
    for k in range(3):
        slab(m, -9 + k * 6.2, -4 + k * 6.2, H + 1.6, H + 5, 2 + k * 2, 13 + k * 2, ["3f5566", "7a3b30", "8a6a34"][k])
    for x in (-7, 0, 7):
        m.lathe([(3.1, 0), (2.6, 2), (3.4, 5)], 10, [G, "26282d"], x, 0)
    for v in list(m.bm.verts)[-90:]:
        # The engines were made standing: lay them down behind the ship.
        v.co = Vector((v.co.x, v.co.z + 3.4, v.co.y + 47))
    for x in (-7, 0, 7):
        m.tube((x, 3.4, 51.6), (x, 3.4, 52.4), 2.7, "ff9a4a", 10, kind=GLOW)


def hull_middle(m):
    W, H, F = 10.6, 8.3, -10.7
    P, D = "c9d0da", "555e6c"
    def ring(z, w, lo, hi, c):
        return [Vector((-w, lo + c, z)), Vector((-w + c, lo, z)), Vector((w - c, lo, z)), Vector((w, lo + c, z)), Vector((w, hi - c, z)), Vector((w - c, hi, z)), Vector((-w + c, hi, z)), Vector((-w, hi - c, z))]
    slab(m, -W - .4, W + .4, -2.6, -.65, F, 18, D)
    slab(m, -W - .4, W + .4, H, H + 1.2, F, 18, P)
    for side in (-1, 1):
        x = side * W
        slab(m, min(x, x + side * .8), max(x, x + side * .8), -.65, H, F, 18, P)
        tint(m)
        slab(m, min(x + side * .8, x + side * .95), max(x + side * .8, x + side * .95), 2.6, 4.2, F, 24, WHITE)
        tint(m, False)
        rows_of_light(m, x + side * .8, F + 2, 14, 5.6, 7, 1.2, .5, "dff0ff")
        # Stub wings with an engine each.
        m.shape([[Vector((x + side * a, y, z)) for y, z in ((1.2, 4), (2.6, 4), (2.6, 20), (1.2, 20))] for a in (.4, 6)], "9aa4b2")
        m.shape([[Vector((side * 17.4 + math.cos(a) * r, 1.9 + math.sin(a) * r, z)) for a in [math.tau * (i + .5) / 10 for i in range(10)]] for z, r in ((2, 1.4), (6, 2.5), (20, 2.3), (24, 1.8))], [D, P, D])
        m.tube((side * 17.4, 1.9, 24.05), (side * 17.4, 1.9, 24.5), 1.5, "7fd4ff", 10, kind=GLOW)
    m.shape([ring(18, W + .8, -2.6, H + 1.2, .4), ring(24, W - 1, -2, H, 2.2), ring(29, 6, 0, 6, 2)], [P, D])
    m.tube((0, 3, 29.05), (0, 3, 29.6), 2.2, "7fd4ff", 10, kind=GLOW)
    slab(m, -4, 4, H + 1.2, H + 3.4, 4, 13, "9aa4b2")
    slab(m, -4.05, 4.05, H + 1.9, H + 2.8, 3.95, 8, "dff0ff", GLOW)


def hull_top(m):
    W, H, F = 17.8, 14.6, -14.8
    P, D, GOLD = "e6eaf2", "3a4252", "e0b04e"
    slab(m, -W - .6, W + .6, -3.4, -.7, F, 40, D)
    slab(m, -W - .6, W + .6, H, H + 1.6, F, 40, P)
    for side in (-1, 1):
        x = side * W
        slab(m, min(x, x + side * 1.2), max(x, x + side * 1.2), -.7, H, F, 40, P)
        slab(m, min(x + side * 1.2, x + side * 1.4), max(x + side * 1.2, x + side * 1.4), 5.0, 5.6, F, 62, GOLD, SOFT)
        tint(m)
        slab(m, min(x + side * 1.2, x + side * 1.36), max(x + side * 1.2, x + side * 1.36), 5.8, 8.2, F, 62, WHITE)
        tint(m, False)
        for y in (1.5, 3.1, 9.6, 11.2):
            rows_of_light(m, x + side * 1.2, F + 2, 58, y, 26, 1.2, .6, "ffe9c4")
        # Long swept wings.
        m.shape([[Vector((x + side * a, y, z)) for y, z in ((3, z0), (4.6, z0), (4.6, z1), (3, z1))] for a, z0, z1 in ((.8, 6, 56), (15, 34, 60), (24, 50, 62))], ["cfd6e2", "aab4c4"])
        slab(m, x + side * 24 - .5, x + side * 24 + .5, 2.6, 5, 50, 62, GOLD, GLOW)
        for y in (2.2, 9.6):
            m.shape([[Vector((side * 10 + math.cos(a) * r, y + math.sin(a) * r, z)) for a in [math.tau * (i + .5) / 12 for i in range(12)]] for z, r in ((60, 3.4), (66, 3.0), (72, 3.4))], [D, "566073"])
            m.tube((side * 10, y, 72.05), (side * 10, y, 72.8), 2.8, "8fe0ff", 12, kind=GLOW)
    m.shape([[Vector((a * w, y, z)) for a, y in ((-1, -3.4 + c), (1, -3.4 + c), (1, H + 1.6 - c), (-1, H + 1.6 - c))] for z, w, c in ((40, W + 1.2, 0), (54, W + 1.2, 0), (66, 13, 2))], [P, D])
    m.shape([[Vector((a * w, y, z)) for a, y in ((-1, H + 1.6), (1, H + 1.6), (.7, H + 1.6 + h), (-.7, H + 1.6 + h))] for z, w, h in ((6, 5, .4), (20, 8, 7), (44, 8, 8), (56, 5, 4))], P)
    slab(m, -7.2, 7.2, H + 5.6, H + 6.6, 17, 26, "bfe4ff", GLOW)


def tint_all(m):
    pass


def liner(m):
    """The touring ship of a great team, 110 m long, in its color. It flies along x, and there
    is room for the name on each flank between x -14 and 30, y 1 to 7."""
    def cut(x, lo, hi, w, c=.3):
        """Six corners: flat top and bottom, straight flanks."""
        k = (hi - lo) * c
        return [Vector((x, lo, -w * .55)), Vector((x, lo + k, -w)), Vector((x, hi - k * .6, -w)), Vector((x, hi, -w * .6)), Vector((x, hi, w * .6)), Vector((x, hi - k * .6, w)), Vector((x, lo + k, w)), Vector((x, lo, w * .55))]
    tint(m)
    m.shape([cut(-46, -3, 9, 7.0), cut(-18, -5, 11, 8.2), cut(30, -4, 10, 7.6), cut(47, -1, 7, 4.4), cut(60, 1.6, 3.6, .8)], [WHITE] * 4)
    tint(m, False)
    # A dark keel, and a light roof with the bridge on it.
    m.shape([cut(-40, -8.5, -4.4, 4.2), cut(-14, -10, -4.8, 5.0), cut(22, -8.5, -3.9, 4.0), cut(36, -5, -2.6, 1.6)], "262a33")
    m.shape([cut(-42, 9, 12, 4.4), cut(-34, 10.4, 17.5, 4.8), cut(-14, 10.8, 17, 4.6), cut(-4, 11, 13.4, 3.6), cut(20, 10.2, 11.6, 2.4)], "dfe4ec")
    slab(m, -13.4, -8.4, 14.2, 15.4, -4.3, 4.3, "bfe4ff", SOFT)
    for side in (-1, 1):
        # Two decks of windows, small as they are on something this large, and a line of light.
        for y, a, b, w in ((-1.6, -38, 26, 8.12), (8.3, -40, 26, 7.5)):
            n = int((b - a) / 2.0)
            for k in range(n):
                if (k * 7 + int(y * 3)) % 9 in (2, 3, 7):
                    continue
                x = a + (b - a) * (k + .5) / n
                slab(m, x - .42, x + .42, y, y + .42, side * w - .35, side * w + .12, "ffdfa8" if (k * 5 + int(y)) % 5 else "a9d8ff", SOFT)
        # A stripe along the flank, over the name.
        slab(m, -44, 30, 7.35, 7.7, side * 7.9 - .3, side * 7.9 + .28, "f4f6fa")
        # Engines on arms, one on each side.
        m.shape([[Vector((x, y, side * z)) for x, y in ((-40, 1), (-26, 1), (-26, 4), (-40, 4))] for z in (6.5, 12)], "9aa4b2")
        m.shape([[Vector((x, 2.5 + math.cos(a) * r, side * 13.6 + math.sin(a) * r)) for a in [math.tau * (i + .5) / 10 for i in range(10)]] for x, r in ((-14, 1.6), (-20, 3.0), (-44, 3.2), (-52, 2.5))], ["2b2f38", "dfe4ec", "2b2f38"])
        m.tube((-52.05, 2.5, side * 13.6), (-52.7, 2.5, side * 13.6), 2.0, "8fe0ff", 10, kind=GLOW)
    for z in (-3, 3):
        m.shape([[Vector((x, 3.4 + math.cos(a) * r, z + math.sin(a) * r)) for a in [math.tau * (i + .5) / 10 for i in range(10)]] for x, r in ((-45, 2.4), (-53, 2.9))], "2b2f38")
        m.tube((-53.05, 3.4, z), (-53.8, 3.4, z), 2.3, "8fe0ff", 10, kind=GLOW)
    m.tube((-30, 17, 0), (-30, 24, 0), .2, "9aa4b2", 4)
    slab(m, -30.4, -29.6, 24, 24.8, -.4, .4, "ff5a4a", GLOW)


def shuttle(m):
    """A ship of fans, seen as a small thing with lit windows. Nose to -z."""
    tint(m)
    m.shape([[Vector((a * w, y * h, z)) for a, y in ((-1, 0), (-.6, 1), (.6, 1), (1, 0), (.7, -.7), (-.7, -.7))] for z, w, h in ((-4, .5, .4), (-1.5, 1.6, 1.2), (3, 1.7, 1.4), (4.5, 1.2, .9))], WHITE)
    tint(m, False)
    for side in (-1, 1):
        slab(m, side * 1.62 - .12, side * 1.62 + .12, .25, .75, -1.4, 2.6, "ffe6b8", GLOW)
        slab(m, side * .7 - .35, side * .7 + .35, -.2, .5, 4.45, 4.9, "8fe0ff", GLOW)


# --- The things in the hold ---

def trolley(m):
    """Where the ship stands at the start: a borrowed cargo trolley with chocks."""
    Y, D = "8a6a24", "2a2b30"
    for x in (-1.15, 1.15):
        bar(m, (x, .55, -3.4), (x, .55, 3.4), .22, Y)
        for z in (-2.7, 2.7):
            m.tube((x - .16, .28, z), (x + .16, .28, z), .28, "191a1d", 8)
    for z in (-3.1, -1, 1, 3.1):
        bar(m, (-1.2, .55, z), (1.2, .55, z), .16, D)
    for z in (-1.7, 1.7):
        for x in (-.75, .75):
            slab(m, x - .18, x + .18, .6, 1.02, z - .25, z + .25, "6b4a30")
    bar(m, (0, .5, -3.4), (0, .5, -4.6), .14, D)


def cradle(m):
    """The berth of the middle years: two arms under the hull, power lines, a step."""
    slab(m, -1.9, 1.9, 0, .16, -3.6, 3.6, "343a45")
    tint(m)
    for x in (-1.95, 1.95):
        slab(m, x - .08, x + .08, 0, .2, -3.6, 3.6, WHITE)
    tint(m, False)
    for z in (-1.9, 1.9):
        for s in (-1, 1):
            bar(m, (s * 1.35, .1, z), (s * .7, .95, z), .2, "8f98a6")
            slab(m, s * .62 - .3, s * .62 + .3, .92, 1.04, z - .35, z + .35, "20232a")
    for k in range(7):
        slab(m, -1.5, -1.3, .16, .2, -3.2 + k * 1, -2.7 + k * 1, "8fe0ff", GLOW)
        slab(m, 1.3, 1.5, .16, .2, -3.2 + k * 1, -2.7 + k * 1, "8fe0ff", GLOW)


def stage(m):
    """The round platform of the flagship, with rings of light."""
    m.lathe([(6.3, 0), (6.3, .18), (6.0, .34)], 40, ["2a2f3a", "3a414f"], cap_color="2c313c")
    m.lathe([(6.42, .06), (6.42, .14)], 40, "ffd27a", kind=GLOW, cap_color="ffd27a")
    m.lathe([(4.9, .34), (4.9, .38), (4.8, .38)], 40, "ffd27a", kind=GLOW, cap_color="22262f")
    m.lathe([(4.6, .37), (4.6, .42)], 40, "2c313c", cap_color="2c313c")
    for z in (-1.9, 1.9):
        for s in (-1, 1):
            bar(m, (s * 1.3, .4, z), (s * .7, .98, z), .16, "c8ced8")
            slab(m, s * .62 - .28, s * .62 + .28, .95, 1.06, z - .3, z + .3, "20232a")


def container(m):
    """4.8 long (z), 2.5 wide, 2.7 high. It takes the tint."""
    tint(m)
    slab(m, -1.2, 1.2, .1, 2.6, -2.35, 2.35, WHITE)
    for k in range(9):
        for s in (-1, 1):
            slab(m, s * 1.24 - .05, s * 1.24 + .05, .3, 2.4, -2.1 + k * .5, -1.85 + k * .5, "d8d8d8")
    tint(m, False)
    for x in (-1.2, 1.2):
        for z in (-2.35, 2.35):
            slab(m, x - .12, x + .12, 0, 2.7, z - .12, z + .12, "2a2b30")
    for y in (0, 2.52):
        for x in (-1.2, 1.2):
            slab(m, x - .11, x + .11, y, y + .18, -2.35, 2.35, "2a2b30")
        for z in (-2.35, 2.35):
            slab(m, -1.2, 1.2, y, y + .18, z - .11, z + .11, "2a2b30")
    for x in (-.5, .5):
        bar(m, (x, .2, 2.44), (x, 2.5, 2.44), .06, "8a8d95")


def crate(m):
    slab(m, -.5, .5, 0, .84, -.42, .42, "6f7a63")
    slab(m, -.53, .53, .3, .4, -.45, .45, "4a5244")
    slab(m, -.53, .53, .78, .9, -.45, .45, "57604d")
    slab(m, -.12, .12, .5, .66, .42, .46, "c8ced8")


def bunk(m):
    """A cot with a blanket, a lamp and a locker: where you live at the start."""
    for x in (-.95, .95):
        for z in (-.38, .38):
            slab(m, x - .04, x + .04, 0, .46, z - .04, z + .04, "8a8d95")
    slab(m, -1.0, 1.0, .42, .5, -.42, .42, "5d646f")
    slab(m, -.98, .98, .5, .64, -.4, .4, "b8b2a2")
    slab(m, -.3, 1.0, .6, .72, -.44, .44, "b4552e")
    slab(m, -.95, -.5, .64, .78, -.3, .3, "e8e4d8")
    # The locker at its head.
    slab(m, -1.75, -1.15, 0, 1.75, -.35, .35, "4a5a68")
    slab(m, -1.46, -1.44, .1, 1.65, .35, .37, "27313a")
    slab(m, -1.36, -1.3, .8, 1.0, .35, .4, "c8ced8")
    slab(m, -1.7, -1.3, 1.75, 2.0, -.2, .2, "8a6a24")


def worklight(m):
    """A lamp on three legs, pointing to -z."""
    for a in (0, 2.1, 4.2):
        bar(m, (0, 1.3, 0), (math.cos(a) * .5, 0, math.sin(a) * .5), .05, "d0a02c")
    bar(m, (0, 1.2, 0), (0, 2.0, 0), .06, "d0a02c")
    slab(m, -.38, .38, 1.9, 2.4, -.12, .12, "26282d")
    slab(m, -.33, .33, 1.95, 2.35, -.16, -.1, "ffe2a8", GLOW)


def toolwall(m):
    """Tools on a board, 3.4 wide, facing +x."""
    slab(m, 0, .1, .9, 3.0, -1.7, 1.7, "343a45")
    slab(m, 0, .7, 0, .9, -1.7, 1.7, "5d6674")
    slab(m, 0, .76, .86, .94, -1.75, 1.75, "a9b1bd")
    for k in range(3):
        slab(m, .7, .74, .1 + k * .26, .3 + k * .26, -1.6, -.1, "454c58")
        slab(m, .7, .74, .1 + k * .26, .3 + k * .26, .1, 1.6, "454c58")
    for k in range(7):
        h = [.7, .5, .9, .6, .8, .45, .65][k]
        slab(m, .1, .18, 2.8 - h, 2.8, -1.45 + k * .46, -1.35 + k * .46, ["c8ced8", "e0a040", "c8ced8", "c8503a"][k % 4])
        slab(m, .1, .2, 2.7, 2.86, -1.52 + k * .46, -1.28 + k * .46, "8f98a6")


def rail(m):
    """The rail parts hang from, along x, 9 long. Hooks come from the game."""
    for z in (-.12, .12):
        slab(m, -4.6, 4.6, 0, .1, z - .035, z + .035, "8f98a6")
    slab(m, -4.6, 4.6, .1, .16, -.2, .2, "3a404b")
    for x in (-4.4, 0, 4.4):
        slab(m, x - .06, x + .06, .16, 3.0, -.06, .06, "3a404b")


def hook(m):
    slab(m, -.12, .12, -.02, .14, -.16, .16, "3a404b")
    bar(m, (0, 0, 0), (0, -.55, 0), .035, "8f98a6")
    slab(m, -.2, .2, -.62, -.55, -.03, .03, "d9a94a")


def can(m):
    """A paint can that takes the tint."""
    m.lathe([(.3, -.45), (.3, .3), (.16, .42)], 10, ["c8ced8", "8f98a6"])
    tint(m)
    m.lathe([(.32, -.3), (.32, .16)], 10, WHITE, cap_color=WHITE)
    tint(m, False)
    m.lathe([(.08, .42), (.08, .56)], 6, "2a2b30")


def bench(m):
    """The tuning bench: six sockets in a row along x, the cells come from the game."""
    slab(m, -2.9, 2.9, 0, .5, -.5, .5, "3a404b")
    slab(m, -3.0, 3.0, .5, .62, -.6, .6, "59616f")
    slab(m, -3.0, 3.0, .54, .58, .6, .63, "ffd27a", GLOW)
    slab(m, -2.9, 2.9, .62, 2.62, -.42, -.3, "2a2f38")
    for k in range(6):
        x = -2.4 + k * .96
        m.lathe([(.3, .62), (.26, .74)], 10, "8f98a6", x, 0)
        m.lathe([(.26, 2.24), (.3, 2.36)], 10, "8f98a6", x, 0)
        for s in (-1, 1):
            slab(m, x + s * .27 - .025, x + s * .27 + .025, .7, 2.3, -.03, .03, "8f98a6")
        slab(m, x - .05, x + .05, 2.3, 2.5, -.36, .05, "59616f")


def screen_start(m):
    """An old monitor on a freight box. The picture is 2.4 by 1.35, its middle at y 1.75, it faces +z."""
    slab(m, -.8, .8, 0, .9, -.5, .5, "6f7a63")
    slab(m, -.84, .84, .3, .42, -.54, .54, "4a5244")
    slab(m, -1.34, 1.34, .95, 2.56, -.34, -.02, "2c2d31")
    slab(m, -1.34, 1.34, .95, 1.07, -.02, .06, "3a3b40")
    slab(m, -1.34, 1.34, 2.44, 2.56, -.02, .06, "3a3b40")
    for s in (-1, 1):
        slab(m, s * 1.27 - .07, s * 1.27 + .07, 1.07, 2.44, -.02, .06, "3a3b40")
    slab(m, 1.0, 1.1, .99, 1.04, .06, .09, "ff5a4a", GLOW)
    bar(m, (-.8, 2.56, -.2), (-1.3, 3.5, -.3), .03, "8a8d95")
    bar(m, (-.7, 2.56, -.2), (-.3, 3.4, -.3), .03, "8a8d95")


def screen_middle(m):
    """A wall screen, 4.0 by 2.25, its middle at the origin, it faces +z."""
    slab(m, -2.1, 2.1, -1.23, 1.23, -.2, -.02, "20232a")
    for y in (-1.23, 1.13):
        slab(m, -2.1, 2.1, y, y + .1, -.02, .04, "59616f")
    for s in (-1, 1):
        slab(m, s * 2.05 - .05, s * 2.05 + .05, -1.23, 1.23, -.02, .04, "59616f")
        slab(m, s * 1.4 - .1, s * 1.4 + .1, -.4, .4, -.7, -.2, "3a404b")


def screen_top(m):
    """The great screen, 6.4 by 3.6, middle at the origin, faces +z."""
    slab(m, -3.35, 3.35, -1.95, 1.95, -.3, -.02, "20232a")
    for y in (-1.95, 1.83):
        slab(m, -3.35, 3.35, y, y + .12, -.02, .05, "d9a94a", SOFT)
    for s in (-1, 1):
        slab(m, s * 3.29 - .06, s * 3.29 + .06, -1.95, 1.95, -.02, .05, "8c96a8")


def hatch(m):
    """The door out, 2.4 wide, facing -z. A box with the lever stands to its left, seen from inside."""
    slab(m, -1.75, 1.75, 0, 3.7, .1, .5, "3a404b")
    slab(m, -1.2, 1.2, .1, 3.1, 0, .14, "707a88")
    slab(m, -.03, .03, .1, 3.1, -.02, .1, "20232a")
    for s in (-1, 1):
        slab(m, s * 1.36 - .16, s * 1.36 + .16, 0, 3.4, -.1, .2, "59616f")
        slab(m, s * .6 - .4, s * .6 + .4, 1.7, 2.3, -.03, .1, "9fc6e0", SOFT)
        for k in range(4):
            slab(m, s * .6 - .5 + k * .28, s * .6 - .36 + k * .28, .35, .5, -.02, .1, "e0a040")
    slab(m, -1.52, 1.52, 3.1, 3.4, -.1, .2, "59616f")
    slab(m, -.5, .5, 3.16, 3.32, -.14, -.08, "8dffb0", GLOW)


def desk(m):
    """A console, 2.6 wide, facing -z: the lever's slot runs along x on its top."""
    m.shape([[Vector((x, y, z)) for y, z in ((0, -.35), (.95, -.45), (1.25, .35), (0, .35))] for x in (-1.3, 1.3)], "4a505b")
    m.shape([[Vector((x, y, z)) for y, z in ((.955, -.44), (1.0, -.44), (1.28, .33), (1.24, .33))] for x in (-1.2, 1.2)], "20232a")


def lever(m):
    bar(m, (0, 0, 0), (0, .42, 0), .05, "c8ced8")
    m.rock(0, .5, 0, .11, .11, .11, "ffd27a", None, 1, 0, GLOW)


def cup(m, r, h, color, light):
    m.lathe([(r * .7, 0), (r * .7, h * .08), (r * .55, h * .12), (r * .16, h * .2), (r * .13, h * .38), (r * .5, h * .48), (r * .86, h * .7), (r, h), (r * .9, h), (r * .75, h * .72)], 12, ["2a2b30", "2a2b30", color, color, light, color, light, color, "6b5320"], cap_color="6b5320")
    for s in (-1, 1):
        m.path([(s * r * .8, h * .62, 0), (s * r * 1.35, h * .7, 0), (s * r * 1.4, h * .9, 0), (s * r * .95, h * .95, 0)], [h * .025] * 4, color, 5)


def trophy_small(m):
    cup(m, .34, .9, "c9ced8", "eef2f8")


def trophy_middle(m):
    cup(m, .42, 1.3, "e0a848", "f8d47c")


def trophy_top(m):
    """The great one: a ring of light round a globe, on wings."""
    m.lathe([(.6, 0), (.6, .14), (.4, .2), (.14, .4), (.12, .9), (.26, 1.05)], 14, ["2a2b30", "e0a848", "e0a848", "f8d47c", "e0a848"])
    m.rock(0, 1.62, 0, .5, .5, .5, "f8d47c", "fff0c0", 2, 0)
    for s in (-1, 1):
        m.shape([[Vector((s * x, y, z)) for z in (-.05, .05) for y in (([y0, y1] if z < 0 else [y1, y0]))] for x, y0, y1 in ((.4, 1.2, 1.7), (.8, 1.5, 2.2), (1.05, 2.1, 2.7))], ["e0a848", "f8d47c"])
    m.lathe([(.72, 1.6), (.72, 1.66)], 20, "fff0c0", kind=GLOW, cap_color="e0a848")


def bars(m):
    """A stack of credit bars, one layer: 4 bars."""
    for i in range(4):
        m.box(-.36 + i * .24, 0, 0, .2, .1, .46, "e8b84a", top=.86, cap_color="ffdd88")


def drone(m):
    """A camera drone, 1.2 wide, looking to -z."""
    m.shape([[Vector((a * w, y * h, z)) for a, y in ((-1, -.4), (-.7, .8), (.7, .8), (1, -.4), (.5, -1), (-.5, -1))] for z, w, h in ((-.36, .2, .16), (-.1, .36, .24), (.34, .3, .2))], "e6eaf2")
    m.tube((0, -.02, -.36), (0, -.02, -.52), .15, "20232a", 8)
    m.tube((0, -.02, -.52), (0, -.02, -.535), .1, "8fe0ff", 8, kind=GLOW)
    for s in (-1, 1):
        bar(m, (s * .3, .05, .05), (s * .66, .12, .05), .05, "8c96a8")
        m.lathe([(.26, .06), (.28, .1), (.26, .16)], 12, "3a404b", s * .7, .05)
        m.lathe([(.18, .05), (.18, .06)], 10, "8fe0ff", s * .7, .05, kind=GLOW)
    slab(m, -.06, .06, .2, .3, -.04, .04, "ff4a3a", GLOW)


def body(m, lean=0.0, arms=(), legs=None, head=(0, 0), cap=True, skin="b98a68", trim="2a2d35"):
    """A person 1.8 m tall, facing -z. The overall takes the tint."""
    hips, chest = Vector((0, .92, 0)), Vector((0, 1.42, -lean))
    legs = legs or [((-.13, 0, 0), (-.12, .48, -.02)), ((.13, 0, 0), (.12, .48, -.02))]
    tint(m)
    for foot, knee in legs:
        s = -1 if foot[0] < 0 else 1
        bar(m, (foot[0], foot[1] + .06, foot[2]), knee, .13, "b8b8b8")
        bar(m, knee, (s * .1, hips.y, 0), .16, "c8c8c8")
    m.shape([[Vector((a * w, 0, b * d)) + at for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for at, w, d in ((hips, .19, .13), (hips.lerp(chest, .55), .2, .14), (chest, .25, .14), (chest + Vector((0, .1, 0)), .12, .1))], WHITE)
    for s, elbow, hand in arms:
        shoulder = chest + Vector((s * .27, .02, 0))
        bar(m, shoulder, elbow, .1, "d8d8d8")
        bar(m, elbow, hand, .085, "c0c0c0")
    tint(m, False)
    for foot, knee in legs:
        slab(m, foot[0] - .07, foot[0] + .07, foot[1], foot[1] + .1, foot[2] - .17, foot[2] + .09, "1c1d21")
    for s, elbow, hand in arms:
        slab(m, hand[0] - .05, hand[0] + .05, hand[1] - .05, hand[1] + .05, hand[2] - .05, hand[2] + .05, skin)
    top = chest + Vector((head[0], .24, head[1]))
    m.box(top.x, top.y - .1, top.z, .19, .24, .22, skin)
    slab(m, top.x - .11, top.x + .11, top.y + .08, top.y + .19, top.z - .12, top.z + .13, trim)
    if cap:
        slab(m, top.x - .1, top.x + .1, top.y + .07, top.y + .1, top.z - .22, top.z - .1, trim)


def man_stand(m):
    body(m, 0, [(-1, (-.36, 1.16, .03), (-.3, .92, -.06)), (1, (.36, 1.16, .03), (.3, .92, -.06))])


def man_tablet(m):
    body(m, .02, [(-1, (-.36, 1.18, -.08), (-.12, 1.2, -.34)), (1, (.36, 1.18, -.08), (.12, 1.2, -.34))], head=(0, -.05))
    m.shape([[Vector((x, y, z)) for x in ((-.17, .17) if y < 1.25 else (.17, -.17))] for y, z in ((1.16, -.36), (1.32, -.44))] , "9fdcff", GLOW) if False else slab(m, -.18, .18, 1.2, 1.23, -.52, -.3, "9fdcff", GLOW)


def man_wave(m):
    body(m, 0, [(-1, (-.36, 1.16, .03), (-.3, .92, -.06)), (1, (.5, 1.62, -.02), (.42, 1.95, -.05))])


def man_arms(m):
    """Arms crossed, watching."""
    body(m, -.02, [(-1, (-.36, 1.2, -.08), (.1, 1.26, -.24)), (1, (.36, 1.2, -.08), (-.1, 1.24, -.26))], [((-.18, 0, .02), (-.15, .48, 0)), ((.18, 0, -.06), (.15, .48, -.04))])


def man_weld(m):
    """On one knee with a torch, facing -z."""
    def low(v):
        return (v[0], v[1] - .42, v[2])
    legs = [((-.13, .42, .42), (-.12, .5, .02)), ((.13, .42, -.32), (.13, .86, -.3))]
    body(m, .14, [(-1, (-.3, 1.22, -.3), (-.08, 1.18, -.56)), (1, (.32, 1.2, -.28), (.06, 1.2, -.58))], legs, (0, -.06), False, trim="3a404b")
    slab(m, -.12, .12, 1.52, 1.8, -.38, -.33, "20232a")
    m.tube((0, 1.2, -.58), (0, 1.16, -.82), .025, "8f98a6", 5)
    for v in m.bm.verts:
        v.co.y -= .42


def man_walk(m):
    """In the middle of a step, the left foot ahead. Mirrored it is the other step."""
    body(m, .05, [(-1, (-.35, 1.16, .12), (-.3, .95, .1)), (1, (.35, 1.16, -.06), (.3, 1.0, -.24))], [((-.1, .0, -.3), (-.11, .5, -.18)), ((.1, .1, .36), (.11, .47, .04))], head=(0, -.04))


def man_carry(m):
    """The same step with a box in front of the chest."""
    body(m, -.03, [(-1, (-.36, 1.12, -.12), (-.24, .98, -.4)), (1, (.36, 1.12, -.12), (.24, .98, -.4))], [((-.1, .0, -.28), (-.11, .5, -.16)), ((.1, .09, .32), (.11, .47, .04))])
    slab(m, -.3, .3, .95, 1.35, -.72, -.3, "8a6a34")
    slab(m, -.31, .31, 1.1, 1.17, -.73, -.29, "d9b45a")


def man_sit(m):
    """Sitting on something .5 high, elbows on the knees."""
    legs = [((-.14, .42, -.42), (-.13, .92, -.42)), ((.14, .42, -.42), (.13, .92, -.42))]
    body(m, .16, [(-1, (-.28, 1.12, -.26), (-.08, 1.0, -.46)), (1, (.28, 1.12, -.26), (.08, 1.0, -.46))], legs, (0, -.05), False)
    for v in m.bm.verts:
        v.co.y -= .42


def plank(m):
    """A gantry with stairs beside the ship for the top stage."""
    slab(m, -.6, .6, 1.6, 1.7, -2, 2, "59616f")


def satellite(m):
    """A relay of the broadcast, for the star map. About 8 across."""
    m.lathe([(.4, -2.4), (.9, -1.6), (.9, 1.2), (.5, 1.8)], 8, ["d9a94a", "c8ced8", "8f98a6"])
    for s in (-1, 1):
        slab(m, s * 3.1 - 1.9, s * 3.1 + 1.9, -.8, .8, -.05, .05, "2a5cb0")
        slab(m, s * 1.1 - .3, s * 1.1 + .3, -.08, .08, -.08, .08, "c8ced8")
    m.lathe([(.2, 1.8), (1.0, 2.3), (1.7, 3.1), (1.6, 3.1), (.2, 2.1)], 12, ["eef2f8", "eef2f8", "c8ced8", "c8ced8"])
    slab(m, -.14, .14, 3.2, 3.5, -.14, .14, "ff5a4a", GLOW)


kit.run("hold", [bay_start, bay_middle, bay_top, hull_start, hull_middle, hull_top, liner, shuttle, pad, crane, loader, trolley, cradle, stage, container, crate, bunk, worklight, toolwall, rail, hook, can, bench, screen_start, screen_middle, screen_top, hatch, desk, lever, trophy_small, trophy_middle, trophy_top, bars, drone, man_stand, man_tablet, man_wave, man_arms, man_weld, man_walk, man_carry, man_sit, satellite])
