"""Tower city by day: a bright megacity of pale concrete and blue glass, with white and
orange accents. The track runs for long stretches on the side of a tower wall, so the
kit has the traffic of the ground too: truck, bus and car are meant to be moved by the
game. They point to -z (pale lights in front, red ones behind), stand with their wheels
on y = 0 and have no foot.
tower_portal and glass_footbridge go over the road, light_mast and facade_fin stand right
behind its wall."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *

# Pale concrete, its shade, and white for belts, fins and roofs.
CONCRETE, SHADE, WHITE = "d9d5cc", "aeb0b0", "f6f8fa"
# Blue glass: the usual one, a deep one low down, a pale one high up.
GLASS, DEEP, PALE = "3f8fe6", "2866c4", "8fcaf7"
# The accent, and what asphalt, tyres and the landing pad are made of.
ORANGE, DARK = "ff7a1a", "39424e"
# Lights: street lamps, headlights, and tail lights and beacons.
LAMP, HEAD, TAIL = "fff0c0", "fff8dc", "ff2a1a"


def block(m, x0, x1, z0, z1, ys, along, ends=None, top=WHITE, kind=PLAIN, end_kind=None, bottom=None):
    """A box from x0 to x1 and z0 to z1, in bands at the heights ys. along: the colour of
    the two faces that look along z, one per band or one for all. ends: the same for the
    two that look along x. Left out, the ends are as the faces along z."""
    ends = along if ends is None else ends
    end_kind = (kind if ends is along else PLAIN) if end_kind is None else end_kind
    rows = [[m.bm.verts.new((x, y, z)) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))] for y in ys]
    faces = []
    for i in range(len(rows) - 1):
        for j in range(4):
            face = m.bm.faces.new((rows[i][j], rows[i][(j + 1) % 4], rows[i + 1][(j + 1) % 4], rows[i + 1][j]))
            c, k = (along, kind) if j % 2 == 0 else (ends, end_kind)
            faces.append((face, c[i] if isinstance(c, list) else c, k[i] if isinstance(k, list) else k))
    faces += [(m.bm.faces.new(rows[0]), bottom or top, PLAIN), (m.bm.faces.new(rows[-1]), top, PLAIN)]
    m.finish_faces(faces)


def prism(m, points, z0, z1, color, kind=PLAIN):
    """A flat outline of (x, y) points, as thick as from z0 to z1. z1 is its outer side."""
    m.shape([[Vector((x, y, z)) for x, y in points] for z in (z0, z1)], color, kind, True, color, kind)


def wheels(m, half, r, places):
    """One axle with both its tyres at each z."""
    for z in places:
        m.tube((-half, r * .924, z), (half, r * .924, z), r, DARK, 8)


def lights(m, y, w, front, back):
    """Headlights across the nose at z = front, tail lights across the back. They stand
    out far enough to be seen from above."""
    m.box(0, y, front - .2, w, .8, 1, HEAD, GLOW)
    m.box(0, y, back + .2, w, .8, 1, TAIL, GLOW)


# --- Landmarks ---------------------------------------------------------------
def slab_tower(m):
    """A tower face as one great slab: window walls between two concrete end walls, with
    a hole through it high up and a sign on the roof. The two great faces look along z."""
    windows = [PLAIN, WINDOWS, PLAIN]
    block(m, -150, 150, -42, 42, [-12, 4, 17, 22], [SHADE, GLASS, WHITE], kind=windows)
    for s in (-1, 1):
        block(m, s * 133 - 8, s * 133 + 8, -31, 31, [22, 384], CONCRETE)
        block(m, s * 142.5 - 1.5, s * 142.5 + 1.5, -7, 7, [40, 384], ORANGE)
    for y0, y1, color in ((22, 124, DEEP), (134, 236, GLASS), (326, 384, PALE)):
        block(m, -125, 125, -26, 26, [y0, y1], color, kind=WINDOWS)
    for x0, x1 in ((-125, -25), (55, 125)):
        block(m, x0, x1, -26, 26, [246, 316], GLASS, ORANGE, kind=WINDOWS)
    block(m, -126, 126, -30, 30, [124, 134], WHITE)
    block(m, -126, 126, -30, 30, [236, 246], WHITE, top=ORANGE)
    block(m, -126, 126, -30, 30, [316, 326], WHITE, bottom=ORANGE)
    for y in (73, 185):
        block(m, -125.5, 125.5, -27.5, 27.5, [y - 1.5, y + 1.5], WHITE)
    block(m, -145, 145, -34, 34, [384, 392], WHITE)
    for s in (-1, 1):
        for x in (-75, -25, 55, 90):
            block(m, x - 2.5, x + 2.5, s * 27 - 2, s * 27 + 2, [22, 384], WHITE)
        for y0, y1 in ((22, 236), (326, 384)):
            block(m, 12.5, 17.5, s * 27 - 2, s * 27 + 2, [y0, y1], WHITE)
        # The sign on the roof, to both sides.
        block(m, -64, 64, s * 29 - 1, s * 29 + 1, [392, 396], WHITE)
        for i in range(6):
            block(m, i * 21 - 60.5, i * 21 - 44.5, s * 29 - 1.5, s * 29 + 1.5, [396, 416], ORANGE, kind=GLOW, top=ORANGE)
    block(m, -40, 40, -14, 14, [392, 404], CONCRETE)


def antenna_spire(m):
    """A four-legged mast in orange and white bands, with two decks and a red light on top."""
    spread = [(62, -10), (40, 62), (24, 128), (12, 205), (6, 292)]
    thick = [8.5, 6.5, 5, 3.6, 2.8]
    corners = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
    windows = [PLAIN, WINDOWS, PLAIN]
    for i in range(4):
        (a, y0), (b, y1) = spread[i], spread[i + 1]
        color = ORANGE if i % 2 == 0 else WHITE
        for j, (sx, sz) in enumerate(corners):
            tx, tz = corners[(j + 1) % 4]
            m.tube((sx * a, y0, sz * a), (sx * b, y1, sz * b), thick[i], color, 4, thick[i + 1])
            if i < 3:
                m.tube((sx * a, y0, sz * a), (tx * b, y1, tz * b), 2.6 - i * .5, color, 4)
                m.tube((tx * a, y0, tz * a), (sx * b, y1, sz * b), 2.6 - i * .5, color, 4)
                m.tube((sx * b, y1, sz * b), (tx * b, y1, tz * b), 3.4 - i * .6, WHITE if i % 2 == 0 else ORANGE, 4)
    for sx, sz in corners:
        m.box(sx * 62, -12, sz * 62, 30, 16, 30, SHADE, cap_color=CONCRETE)
    block(m, -33, 33, -33, 33, [128, 134, 146, 152], [WHITE, GLASS, WHITE], kind=windows)
    block(m, -18, 18, -18, 18, [205, 209, 217, 221], [ORANGE, GLASS, WHITE], kind=windows)
    block(m, -10, 10, -10, 10, [290, 297], WHITE)
    m.lathe([(5.2, 297), (4.4, 326), (3.6, 355), (2.8, 384), (2, 413), (.8, 440)], 6, [ORANGE, WHITE, ORANGE, WHITE, ORANGE])
    m.box(0, 440, 0, 5, 6, 5, TAIL, GLOW)
    for sx, sz in corners:
        m.box(sx * 31, 152, sz * 31, 4.5, 4.5, 4.5, TAIL, GLOW)
    for a, y in ((.4, 318), (2.5, 336), (4.6, 352)):
        m.tube((math.cos(a) * 3, y, math.sin(a) * 3), (math.cos(a) * 10, y + 1.5, math.sin(a) * 10), 3.5, WHITE, 8, 7)


# --- Middle-sized ------------------------------------------------------------
def slim_tower(m):
    """A thin blade of glass on a white spine, cut at a slant on top."""
    plan = ((-5, -7), (11, -7), (11, 7), (-5, 7))
    block(m, -17, 17, -12, 12, [-10, 5], SHADE)
    block(m, -5, 11, -7, 7, [5, 38, 42, 74, 78], [DEEP, WHITE, GLASS, WHITE], kind=[WINDOWS, PLAIN, WINDOWS, PLAIN])
    m.shape([[Vector((x, 78, z)) for x, z in plan], [Vector((x, 112 if x < 0 else 94, z)) for x, z in plan]], PALE, WINDOWS, True, ORANGE)
    block(m, -11, -5, -9, 9, [5, 116], WHITE, top=ORANGE)
    block(m, 11, 12.2, -2.5, 2.5, [5, 94], ORANGE)
    m.box(-8, 116, 0, 3.5, 3.5, 3.5, TAIL, GLOW)


def sky_bridge(m):
    """Two towers and what joins them: a glass bridge on orange arches, and an open deck."""
    block(m, -60, 60, -21, 21, [-10, 5], SHADE)
    for x0, x1, top in ((-56, -30, 108), (30, 56, 84)):
        block(m, x0, x1, -15, 15, [5, 26, 30, 58, 62, top], [DEEP, WHITE, GLASS, WHITE, GLASS], CONCRETE, kind=[WINDOWS, PLAIN, WINDOWS, PLAIN, WINDOWS])
    for x0, x1, top in ((-57.2, -56, 104), (56, 57.2, 80)):
        block(m, x0, x1, -5, 5, [10, top], PALE, kind=WINDOWS)
    block(m, -53, -33, -11, 11, [108, 115], ORANGE)
    m.box(-43, 115, 0, 3, 3, 3, TAIL, GLOW)
    # The lower tower has a sign on its roof.
    block(m, 28, 58, -17, 17, [84, 86.5], WHITE)
    for x in (34, 52):
        m.box(x, 86.5, 0, 1.6, 5, 1.6, WHITE)
    block(m, 31, 55, -1.2, 1.2, [90, 101], ORANGE, kind=GLOW, top=ORANGE)
    block(m, -30, 30, -6.5, 6.5, [64, 67, 76, 79], [WHITE, GLASS, WHITE], kind=[PLAIN, WINDOWS, PLAIN])
    for z in (-5, 5):
        m.path([(-30, 40, z), (-15, 56, z), (0, 62.5, z), (15, 56, z), (30, 40, z)], [2.6] * 5, ORANGE, 4)
    block(m, -30, 30, -10, 10, [26, 29], ORANGE, top=WHITE)
    for z in (-9.4, 9.4):
        block(m, -30, 30, z - .6, z + .6, [29, 31.2], WHITE)


def pad_tower(m):
    """A block of glass with a round landing pad hung off its roof."""
    ox, px = -12, 4
    block(m, ox - 23, ox + 23, -23, 23, [-10, 5], SHADE)
    block(m, ox - 17, ox + 17, -17, 17, [5, 34, 38, 66], [DEEP, ORANGE, GLASS], kind=[WINDOWS, PLAIN, WINDOWS])
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box(ox + sx * 17, 5, sz * 17, 6, 61, 6, CONCRETE)
    block(m, ox - 21, ox + 21, -21, 21, [66, 70], WHITE)
    block(m, ox - 14, ox - 2, -9, 9, [70, 73, 77, 79], [WHITE, DEEP, WHITE])
    m.lathe([(6, 70), (6, 79)], 8, CONCRETE, px)
    m.lathe([(20, 77), (26, 80), (26, 83.5)], 12, [CONCRETE, ORANGE], px, cap_color=DARK)
    m.lathe([(19.5, 83.5), (19.5, 83.9)], 12, WHITE, px)
    m.lathe([(16.5, 83.9), (16.5, 84.3)], 12, DARK, px)
    for x in (-5, 5):
        m.box(px + x, 84.3, 0, 2.6, .5, 15, WHITE)
    m.box(px, 84.3, 0, 8, .5, 2.6, WHITE)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        m.box(px + math.cos(a) * 24, 83.5, math.sin(a) * 24, 2.4, 1.6, 2.4, HEAD, GLOW)
    for z in (-11, 11):
        m.tube((ox + 20, 46, z), (px + 19, 78, z * .8), 1.6, ORANGE, 4)


def street_deck(m):
    """A street in the air between two lift towers, with lamp posts."""
    for s in (-1, 1):
        block(m, s * 52 - 7, s * 52 + 7, -9, 9, [-10, 25, 34, 38], [CONCRETE, GLASS, ORANGE], kind=[PLAIN, WINDOWS, PLAIN])
        m.box(s * 22, -10, 0, 7, 28, 9, CONCRETE)
        m.box(s * 22, 18, 0, 7, 4, 24, CONCRETE)
        block(m, -45, 45, s * 12.6 - .6, s * 12.6 + .6, [25, 27.4], WHITE)
    m.box(0, 22, 0, 90, 3, 26, ORANGE, cap_color=DARK)
    m.box(0, 25, 0, 86, .3, 1.2, WHITE)
    for x, s in ((-36, 1), (-12, 1), (12, 1), (36, 1), (-24, -1), (0, -1), (24, -1)):
        m.box(x, 25, s * 11.4, 1.1, 14, 1.1, WHITE)
        m.box(x, 39, s * 8.6, 1.1, 1, 6.6, WHITE)
        m.box(x, 37.8, s * 6.4, 2.4, 1.2, 3.6, LAMP, GLOW)


# --- Small -------------------------------------------------------------------
def big_sign(m):
    """A sign board on a mast: orange with arrows to one side, blue with a mark to the other."""
    m.box(0, -8, 0, 4, 21, 4, WHITE)
    block(m, -15, 15, -1.5, 1.5, [13, 30], WHITE)
    block(m, -13.5, 13.5, 1.5, 2.1, [14.5, 28.5], ORANGE, kind=GLOW, top=ORANGE)
    block(m, -13.5, 13.5, -2.1, -1.5, [14.5, 28.5], GLASS, kind=GLOW, top=GLASS)
    for x in (-10, 1):
        prism(m, [(x, 16.5), (x + 4, 16.5), (x + 9, 21.5), (x + 4, 26.5), (x, 26.5), (x + 5, 21.5)], 2.1, 2.6, WHITE, SOFT)
    m.tube((-6.5, 21.5, -2.1), (-6.5, 21.5, -2.6), 5, WHITE, 8, kind=SOFT)
    m.box(6, 19.5, -2.35, 11, 4, .5, WHITE, SOFT)


def car(m):
    """Orange with a white roof, 10 m long."""
    wheels(m, 2.7, 1, (-3.1, 3.1))
    block(m, -2.5, 2.5, -5, 5, [.6, 2.1], ORANGE, top=ORANGE)
    m.box(0, 2.1, .7, 4.6, 1.5, 5.8, DEEP, top=.8, cap_color=WHITE)
    lights(m, 1.2, 4.4, -5, 5)


def bus(m):
    """Blue on top with two white boxes, 18 m long."""
    wheels(m, 2.9, 1.1, (-5.8, 5.4))
    block(m, -2.7, 2.7, -9, 9, [.7, 2.5, 4.5, 5.3], [WHITE, PALE, DEEP], top=DEEP, kind=[PLAIN, SOFT, PLAIN])
    for z in (-4.5, 3.5):
        m.box(0, 5.3, z, 3, .6, 4.4, WHITE)
    m.box(0, 4.55, -9.1, 4, .7, .4, ORANGE, GLOW)
    lights(m, 1.3, 4.8, -9, 9)


def truck(m):
    """An orange cab and a white trailer, 26 m long."""
    wheels(m, 3.1, 1.2, (-10.6, -4.2, 7.4, 10.4))
    block(m, -2.6, 2.6, -12.6, 13, [.9, 1.8], DARK, top=DARK)
    block(m, -2.9, 2.9, -13, -7.4, [1.3, 3.5, 5, 6.2], [ORANGE, DEEP, ORANGE], top=ORANGE)
    block(m, -3, 3, -6.4, 13, [1.8, 3.6, 4.8, 7], [WHITE, ORANGE, WHITE], top=WHITE)
    lights(m, 1.9, 5.2, -13, 13)


# --- By the road itself, at true size: x = 0 is its middle, or the wall, and y = 0 its
# surface. Their feet go down to y = -70. ------------------------------------------------
def tower_portal(m):
    """Over the road: a glass tower that the road runs through, with three frames of light
    inside its opening."""
    fronts = [PLAIN, WINDOWS, PLAIN, WINDOWS]
    for s in (-1, 1):
        x0, x1 = sorted((s * 41.5, s * 66))
        block(m, x0, x1, -15, 15, [-70, -9, 12, 15, 35], [SHADE, DEEP, WHITE, GLASS], [SHADE, CONCRETE, WHITE, CONCRETE], kind=fronts)
        x0, x1 = sorted((s * 66, s * 70))
        block(m, x0, x1, -17, 17, [-70, 104], WHITE, top=ORANGE)
    block(m, -69, 69, -17, 17, [35, 42], WHITE, bottom=ORANGE)
    block(m, -66, 66, -14, 14, [42, 62, 65, 85], [GLASS, WHITE, PALE], CONCRETE, kind=[WINDOWS, PLAIN, WINDOWS])
    block(m, -69, 69, -17, 17, [85, 91], WHITE)
    for z in (-1, 1):
        for x in (-44, -22, 0, 22, 44):
            block(m, x - 1.5, x + 1.5, z * 15 - 1.5, z * 15 + 1.5, [42, 85], WHITE)
        block(m, -30, 30, z * 14.5 - 1, z * 14.5 + 1, [92.5, 103], ORANGE, kind=GLOW, top=ORANGE)
    block(m, -27, 27, -10, 10, [91, 99], CONCRETE)
    # The frames of light: an orange one at each end, a pale one in the middle.
    for z, color in ((-15.5, ORANGE), (0, HEAD), (15.5, ORANGE)):
        for s in (-1, 1):
            x0, x1 = sorted((s * 39, s * 42))
            block(m, x0, x1, z - 1.2, z + 1.2, [-9, 35.5], color, kind=GLOW, top=color)
        block(m, -40, 40, z - 1.2, z + 1.2, [32, 35.5], color, kind=GLOW, top=color)


def glass_footbridge(m):
    """Over the road: a glass tube for people, hung on cables from two white pylons."""
    for s in (-1, 1):
        x = s * 48
        m.shape([[Vector((x + s * (a * w - lean), y, b * w * 1.3)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w, lean in ((-70, 5, -8), (30, 4, 0), (92, 1.8, 0))], [SHADE, WHITE])
        block(m, x - 4.6, x + 4.6, -6, 6, [56, 60], ORANGE, top=ORANGE)
        m.box(x, 92, 0, 3.4, 3.4, 3.4, TAIL, GLOW)
        for z in (-5, 5):
            for reach in (-42, -26, 22):
                m.tube((x, 88, z * .3), (x + s * reach, 48, z), .55, ORANGE, 4)
    block(m, -74, 74, -6, 6, [35, 38, 45, 48], [ORANGE, GLASS, WHITE], kind=[PLAIN, WINDOWS, PLAIN], bottom=ORANGE)
    for x in range(-60, 61, 24):
        block(m, x - .8, x + .8, -6.6, 6.6, [37, 48.6], WHITE)
    # A line of light under it, right across the road.
    block(m, -42, 42, -2, 2, [33.6, 35.2], HEAD, kind=GLOW, top=HEAD, bottom=HEAD)


def light_mast(m):
    """At the wall: a white mast with an orange band, a strip of light and a lamp."""
    m.shape([[Vector((x0, y, -z)), Vector((x1, y, -z)), Vector((x1, y, z)), Vector((x0, y, z))] for y, x0, x1, z in
        ((-70, 2, 9.5, 3.2), (-4, 3, 8.5, 2.4), (24, 4.4, 8, 1.9), (31, 4.8, 7.9, 1.8), (50, 5.6, 7.4, 1.1))], [SHADE, WHITE, ORANGE, WHITE])
    m.shape([[Vector((x, y, -z)), Vector((x + 1.4, y, -z)), Vector((x + 1.4, y, z)), Vector((x, y, z))] for y, x, z in ((1, 2.3, 1), (23, 3.5, .9))], HEAD, GLOW)
    m.tube((6.4, 48.5, 0), (2, 52.5, 0), .9, WHITE, 4, .7)
    m.box(2.7, 50.8, 0, 5, 1.5, 4.4, LAMP, GLOW)
    m.box(2.7, 52.3, 0, 5.4, 1, 5, WHITE)


def facade_fin(m):
    """At the wall: a blade of blue glass with a white edge, a line of light, and a slant top."""
    def plate(x0, x1, z, rows, colors, kinds):
        """rows: y at x0 and y at x1."""
        m.shape([[Vector((x0, a, -z)), Vector((x1, b, -z)), Vector((x1, b, z)), Vector((x0, a, z))] for a, b in rows], colors, kinds)
    plate(2.4, 13, 1.8, [(-70, -70), (-6, -6), (20, 20), (23, 23), (46, 46), (49, 49), (82, 66)], [SHADE, DEEP, WHITE, GLASS, WHITE, PALE], [PLAIN, WINDOWS, PLAIN, WINDOWS, PLAIN, WINDOWS])
    plate(.6, 2.8, 2.4, [(-70, -70), (86, 83)], WHITE, PLAIN)
    plate(12.4, 14, 2.4, [(-70, -70), (68, 66)], WHITE, PLAIN)
    plate(.1, 1.4, 1.1, [(2, 2), (62, 62)], ORANGE, GLOW)


run("towers", [slab_tower, antenna_spire, slim_tower, sky_bridge, pad_tower, street_deck, big_sign, truck, bus, car,
    tower_portal, glass_footbridge, light_mast, facade_fin])
