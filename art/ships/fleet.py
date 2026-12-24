"""The other nineteen shapes. Run make_ships.py, which picks these up."""
import bmesh
from make_ships import Ship, palette, BODY, SHADE, DARK, ACCENT, GLASS, GLOW, METAL, LIGHT

UPRIGHT = (1, 0)


def paint(bands=(), strip=DARK, belly=SHADE, slope=BODY, top=BODY, band=ACCENT):
    """Hull colours: bands are the gaps between stations painted all the way over."""
    return lambda i, j: strip if j == 2 else belly if j >= 3 else band if i in bands else slope if j == 1 else top


def poseidon():
    """A trident."""
    s = Ship("poseidon_01", palette("1277b8", "0b4f80", "ffd447", glass="c6fff4", glow="58c8ff"))
    s.hull([(-7.7, .06, .12, .08, -.40, -.48, -.56, .02), (-6.6, .30, .52, .34, -.18, -.45, -.72, .05), (-6.0, .22, .36, .24, -.22, -.45, -.68, .05), (-3.0, .34, .60, .40, .02, -.4, -.84, .08),
            (-1.4, .8, 1.5, .95, .34, -.36, -.98, .12), (1.2, .95, 1.8, 1.1, .5, -.32, -1.0, .15), (2.8, .8, 1.5, .9, .34, -.3, -.84, .12)], paint((0, 1)))
    s.tail()
    for m in (1, -1):
        s.hull([(-6.4, .05, .10, .06, -.46, -.52, -.58, .02), (-5.4, .24, .42, .28, -.26, -.5, -.74, .05), (-4.9, .18, .30, .2, -.28, -.5, -.72, .05), (-2.0, .26, .44, .3, -.12, -.46, -.84, .07), (1.0, .34, .56, .4, .04, -.42, -.88, .1), (2.4, .28, .46, .3, -.08, -.42, -.76, .08)], paint((0, 1)), 2.3 * m)
        s.tail(METAL, .06)
    s.plate([(1.0, -.3, -2.2, 2.2, .16), (2.2, -.42, -1.6, 1.6, .12)], SHADE)
    s.plate([(2.6, -.4, -.6, 1.8, .1), (3.1, -.2, .8, 2.7, .05)], ACCENT)
    s.canopy(-1.9, 1.7, .6, .36, .62, .55)
    s.engine(.66, -.2, 1.4, 3.9, .62, SHADE, kind="cluster")
    s.number("3", 0, 2.1, .7)
    s.emblem(1.05, .3, .28, 3, .35, ACCENT)
    s.emblem(-1.05, .3, .28, 3, .35, ACCENT)
    return s


def hades():
    """A low black slab with a split tail and a jagged jaw."""
    s = Ship("hades_01", palette("2c2a33", "1b1a21", "ff3b1f", glass="ff6a2b", glow="ff5a1e"))
    h = s.hull([(-5.0, 1.1, 1.5, 1.2, -.42, -.56, -.72, .03), (-3.8, 1.3, 1.95, 1.45, -.1, -.52, -.92, .06), (-.8, 1.25, 2.3, 1.6, .22, -.46, -1.0, .09), (1.6, 1.1, 2.4, 1.6, .34, -.42, -1.0, .1), (2.4, 1.0, 2.2, 1.4, .3, -.42, -.9, .1)], paint(strip=ACCENT))
    s.tail()
    for i in (0, 1, 2):
        s.panel(h(i, 1), DARK, .2)
    for x, l in ((.35, 1.0), (1.05, 1.5), (1.75, 2.2)):
        s.plate([(x - .32, -.56, -4.9 - l * .15, -3.6, .07), (x, -.56, -4.9 - l, -3.4, .1), (x + .32, -.56, -4.9 - l * .15, -3.6, .07)], BODY, ACCENT)
    s.cab([(-1.9, .22, .62, .24, .1), (-.9, .30, .7, .56, .18), (.5, .30, .66, .62, .26), (1.9, .18, .4, .42, .3)], [GLASS, DARK, BODY])
    for m in (1, -1):
        s.hull([(.4, .3, .5, .35, .2, -.2, -.8, .08), (2.2, .36, .58, .4, .4, -.2, -.9, .1), (3.8, .3, .5, .34, .3, -.2, -.8, .08)], paint((1,)), 1.9 * m)
        s.panel([s.back], GLOW, .1)
    s.plate([(1.9, .3, 1.4, 3.7, .1, UPRIGHT), (2.5, 1.2, 2.9, 4.3, .05, UPRIGHT)], BODY, ACCENT)
    s.engine(0, -.3, 1.6, 3.7, .74, DARK, mirror=False, kind="slab")
    s.number("13", 0, -2.9, .95, ACCENT)
    return s


def athena():
    """A shield, with a crest along its back."""
    s = Ship("athena_01", palette("f0c24a", "a97b1f", "3a4fd0", glass="8fe0ff", glow="9fb4ff"))
    h = s.hull([(-5.8, .10, .30, .12, -.44, -.52, -.60, .02), (-4.9, .7, 1.5, .8, -.2, -.48, -.8, .05), (-3.6, 1.1, 2.4, 1.3, .06, -.44, -.94, .07), (-1.6, 1.3, 2.95, 1.6, .32, -.4, -1.02, .09), (.8, 1.2, 2.8, 1.5, .44, -.36, -1.0, .1), (2.4, .9, 2.0, 1.1, .36, -.34, -.86, .1), (3.3, .55, 1.1, .7, .18, -.32, -.7, .08)], paint((0,), strip=ACCENT))
    s.tail(DARK)
    s.panel(h(2, 1), SHADE, .2)
    s.panel(h(3, 1), ACCENT, .34)
    s.panel(h(4, 1), SHADE, .24)
    s.canopy(-3.1, .2, .58, .16, .62, .7, ACCENT)
    s.plate([(0, .4, -.6, 3.1, .16, UPRIGHT), (0, .95, -.1, 3.5, .12, UPRIGHT), (0, 1.35, 1.0, 4.0, .04, UPRIGHT)], ACCENT, LIGHT, mirror=False)
    s.engine(1.3, .1, 1.3, 3.9, .74, SHADE, kind="ring")
    s.plate([(2.3, -.38, .6, 2.6, .1), (3.05, -.3, 1.7, 3.3, .05)], ACCENT, LIGHT)
    s.emblem(.62, -4.0, .22, 8, .6, LIGHT)
    s.emblem(-.62, -4.0, .22, 8, .6, LIGHT)
    s.number("1", .8, 1.2, .7, DARK)
    s.number("1", -.8, 1.2, .7, DARK)
    return s


def demeter():
    """A fat barrel with stubby wings and one huge engine."""
    s = Ship("demeter_01", palette("8cc63f", "567f1f", "fff6d6", glass="ffc04d", glow="ffe07a"))
    s.lathe(0, -.12, 0, [(-4.6, .35), (-4.3, .72), (-3.4, 1.08), (-1.6, 1.32), (.6, 1.38), (.8, 1.38), (1.9, 1.3), (2.5, 1.05), (2.8, 1.18), (3.7, .98), (3.5, .7)], [DARK, BODY, BODY, ACCENT, SHADE, BODY, DARK, METAL, METAL, GLOW], sides=14, squash=.8)
    s.fire(0, -.12, 3.6, .75, .6)
    s.lathe(0, -.12, 0, [(-5.4, .05), (-5.0, .2), (-4.55, .3)], [ACCENT, ACCENT], sides=8)
    s.cab([(-3.6, .3, .7, .74, .5), (-2.6, .42, .86, 1.3, .66), (-1.2, .42, .86, 1.38, .8), (.4, .2, .5, 1.0, .85)], [GLASS, GLASS, BODY], sill=-.5)
    for z in (-2.4, .5):
        s.plate([(1.1, -.3, z - .9, z + .9, .2), (2.3, -.5, z - .5, z + .9, .16), (3.0, -.62, z - .2, z + .8, .1)], BODY, DARK)
        s.box(2.75, -.62, z + .25, .7, .34, 2.0, SHADE, .6)
    for i in (0, 1, 2, 6, 7, 8):  # cylinders, none underneath: it would scrape the road
        s.spoke(0, -.12, 20 + 40 * i, .9, 1.52, 1.15, 1.75, .2, METAL)
        s.spoke(0, -.12, 20 + 40 * i, 1.5, 1.68, 1.08, 1.82, .26, SHADE)
    s.plate([(0, .8, .9, 2.9, .12, UPRIGHT), (0, 1.55, 2.2, 3.5, .06, UPRIGHT)], ACCENT, SHADE, mirror=False)
    s.number("64", 1.75, .7, .75, DARK)
    s.number("64", -1.75, .7, .75, DARK)
    for z in (-3.0, -1.7, 2.1):
        s.lathe(0, -.12, z, [(-.09, 1.02), (-.06, 1.44), (.06, 1.44), (.09, 1.02)], [SHADE, SHADE, SHADE], sides=14, squash=.8)
    return s


def dionysus():
    """Lopsided on purpose: the pilot on one side, one great engine on the other."""
    s = Ship("dionysus_01", palette("b13fc4", "74247f", "b8ff3c", glass="ffe45c", glow="c8ff5a"))
    h = s.hull([(-7.0, .12, .3, .16, -.4, -.5, -.6, .03), (-5.6, .42, .74, .48, -.14, -.46, -.8, .06), (-2.4, .66, 1.05, .74, .2, -.4, -.96, .1), (1.2, .7, 1.1, .78, .36, -.36, -.98, .13), (3.0, .5, .82, .56, .16, -.36, -.8, .1)], paint((0,)), -1.7)
    s.tail()
    s.panel(h(1, 1), DARK, .16)
    s.panel(h(2, 1), ACCENT, .22)
    s.canopy(-3.2, .6, .56, .14, .68, .6, x=-1.7)
    s.engine(1.55, .02, -3.4, 4.1, 1.12, BODY, sides=12, mirror=False)
    s.plate([(-1.0, -.3, -1.6, 1.6, .16), (.7, -.2, -1.2, 1.6, .16)], SHADE, mirror=False)
    s.plate([(-1.0, -.45, -4.4, -3.6, .08), (.4, -.5, -4.2, -3.4, .08), (2.5, -.5, -4.6, -3.6, .06)], ACCENT, mirror=False)
    s.plate([(-2.6, -.4, -.2, 2.4, .1), (-3.15, -.6, 1.4, 3.2, .05)], ACCENT, mirror=False)
    s.plate([(1.55, 1.05, .6, 3.0, .12, UPRIGHT), (1.9, 1.75, 2.2, 3.8, .06, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.number("9", -1.7, 1.9, .8)
    for z in (-1.9, -.1, .7):
        s.lathe(1.55, .02, z, [(-.08, 1.0), (-.05, 1.24), (.05, 1.24), (.08, 1.0)], [SHADE, DARK, SHADE], sides=12, mirror=False)
    for z in (-1.0, .1, 1.2):
        s.box(-.3, .0, z, 1.5, .16, .16, METAL, mirror=False)
    s.emblem(-1.7, -4.6, .22, 4, .35, DARK)
    s.vents(-1.7, .34, .9, .7, .1, 1)
    return s


def helios():
    """A pilot's dart inside a great flat ring."""
    s = Ship("helios_01", palette("ff9f1c", "b8620a", "fff2c2", glass="5a2bd8", glow="fff08a"))
    s.arc(0, -.35, -.1, [(a, 2.75 if a % 30 else 2.8, .38, .2) for a in range(0, 361, 15)], BODY, ACCENT)
    s.hull([(-6.6, .08, .16, .1, -.34, -.42, -.5, .02), (-4.4, .36, .58, .4, -.06, -.38, -.7, .06), (-1.4, .6, .95, .66, .3, -.34, -.86, .1), (1.4, .62, 1.0, .7, .42, -.32, -.88, .12), (3.1, .44, .7, .48, .2, -.32, -.72, .09)], paint((0, 2)))
    s.tail()
    s.canopy(-2.6, 1.0, .54, .24, .66, .62)
    for z in (-1.4, .9):
        s.plate([(.7, -.34, z - .45, z + .45, .12), (2.6, -.35, z - .3, z + .3, .1)], SHADE)
    for a in (35, 60, 120, 145):
        import math
        x, z = 2.95 * math.sin(math.radians(a)), -.1 - 2.95 * math.cos(math.radians(a))
        s.box(x, -.35, z, .34, .5, .7, ACCENT, .5)
    s.engine(2.35, -.3, 1.4, 3.7, .46, SHADE)
    s.engine(0, -.24, 2.2, 4.0, .42, DARK, intake=False, mirror=False)
    s.plate([(0, .34, 1.0, 2.9, .1, UPRIGHT), (0, 1.1, 2.2, 3.5, .05, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.emblem(0, -3.6, .26, 8, .5, LIGHT)
    return s


def selene():
    """A crescent moon, horns first."""
    s = Ship("selene_01", palette("cfd6ea", "8791b5", "5b3fd6", glass="1f2a66", glow="b9a8ff"))
    s.arc(0, -.4, -2.6, [(28, 2.72, .04, .03), (42, 2.67, .22, .09), (58, 2.57, .42, .16), (76, 2.44, .62, .24), (94, 2.37, .82, .3), (112, 2.37, 1.0, .36), (132, 2.42, 1.15, .42), (156, 2.52, 1.25, .46), (180, 2.57, 1.3, .48), (204, 2.52, 1.25, .46), (228, 2.42, 1.15, .42), (248, 2.37, 1.0, .36), (266, 2.37, .82, .3), (284, 2.44, .62, .24), (302, 2.57, .42, .16), (318, 2.67, .22, .09), (332, 2.72, .04, .03)], BODY, ACCENT)
    s.hull([(-2.2, .2, .36, .24, -.2, -.4, -.6, .04), (-1.0, .5, .8, .56, .16, -.36, -.8, .08), (1.0, .66, 1.05, .72, .4, -.32, -.94, .12), (2.6, .5, .84, .56, .22, -.32, -.78, .1)], paint((0,)))
    s.tail()
    s.canopy(-1.7, 1.5, .56, .2, .68, .6, SHADE)
    s.engine(1.35, -.1, .8, 3.2, .62, SHADE, kind="ring")
    s.plate([(2.1, -.1, -.6, 1.5, .1, UPRIGHT), (2.7, .95, .9, 2.4, .05, UPRIGHT)], BODY, ACCENT)
    s.emblem(1.75, .2, .3, 5, .45, ACCENT)
    s.emblem(-1.75, .2, .3, 5, .45, ACCENT)
    return s


def eos():
    """A box wing: two pairs of wings joined at the tips."""
    s = Ship("eos_01", palette("ff6f91", "b83a5c", "ffe08a", glass="7af0e0", glow="ffc2a8"))
    h = s.hull([(-7.2, .1, .2, .14, -.34, -.44, -.54, .03), (-5.4, .4, .64, .46, -.02, -.4, -.76, .07), (-2.0, .56, .9, .64, .28, -.36, -.92, .1), (1.4, .6, .96, .68, .4, -.32, -.94, .13), (3.2, .44, .72, .5, .2, -.32, -.76, .1)], paint((0,)))
    s.tail()
    s.panel(h(1, 1), ACCENT, .14)
    s.canopy(-4.6, -1.2, .48, .1, .62, .7, BODY)
    s.plate([(.6, -.5, -2.6, -1.0, .13), (3.0, -.62, -.2, 1.0, .09)], BODY, ACCENT)
    s.plate([(0, 1.35, 2.2, 3.7, .1), (3.0, 1.0, .4, 1.5, .08)], BODY, ACCENT)
    s.plate([(3.0, -.62, -.2, 1.1, .07, UPRIGHT), (3.05, 1.0, .4, 1.6, .06, UPRIGHT)], ACCENT, DARK)
    s.plate([(0, .3, 1.2, 3.1, .13, UPRIGHT), (0, 1.35, 2.3, 3.7, .1, UPRIGHT)], SHADE, ACCENT, mirror=False)
    s.engine(1.0, -.1, .2, 3.9, .56, SHADE, kind="spike")
    s.number("27", 0, -.4, .75, LIGHT)
    return s


def pan():
    """One colossal radial engine out in front, with a capsule bolted on behind."""
    s = Ship("pan_01", palette("a0673a", "6b3f1e", "3fe0c5", glass="ffd98a", glow="66ffe0"))
    s.engine(0, .12, -6.4, -1.9, 1.25, BODY, mirror=False, kind="radial")
    s.fires.clear()  # this one feeds the hull and burns nothing outside
    s.lathe(0, .12, -6.4, [(-.5, .06), (-.1, .3), (.2, .5)], [ACCENT, METAL], sides=8)
    s.hull([(-2.6, .5, .8, .5, .1, -.3, -.7, .1), (-1.6, .72, 1.15, .78, .42, -.3, -.92, .13), (1.2, .78, 1.25, .84, .5, -.3, -.98, .15), (2.8, .5, .85, .56, .2, -.3, -.78, .11)], paint((0,)))
    s.tail()
    s.cab([(-1.9, .34, .7, .44, .3), (-1.1, .46, .8, 1.04, .4), (.2, .46, .8, 1.12, .46), (1.5, .26, .55, .7, .46)], [GLASS, GLASS, BODY])
    s.plate([(.9, -.4, -4.0, -.6, .1), (1.7, -.5, -2.4, .4, .1)], DARK)
    s.plate([(.9, -.3, -.6, 1.6, .16), (2.1, -.2, .2, 2.0, .12)], SHADE)
    s.engine(2.25, -.15, -.6, 3.6, .66, BODY, kind="cage")
    s.plate([(2.25, .4, -.4, .6, .08, UPRIGHT), (2.6, 1.2, .5, 1.4, .04, UPRIGHT)], ACCENT, DARK)
    s.number("5", 0, 2.0, .7)
    return s


def chronos():
    """A hot rod: a long bonnet with the engine sticking out of it."""
    s = Ship("chronos_01", palette("7a1f2b", "4a1018", "e8c36a", glass="bfe3ff", glow="ffb347"))
    h = s.hull([(-6.6, .7, .95, .74, -.2, -.46, -.76, .05), (-6.1, .8, 1.08, .84, -.02, -.44, -.86, .08), (-1.0, .92, 1.25, .98, .2, -.38, -.98, .11), (.4, 1.0, 1.5, 1.1, .3, -.36, -1.0, .13), (3.0, .95, 1.4, 1.0, .26, -.34, -.9, .12)], paint((0,)))
    s.tail(METAL, .16)
    for y in (.08, -.12, -.32, -.52):
        s.box(0, y, -6.62, 1.3, .08, .14, DARK, mirror=False)
    s.box(0, .3, -3.3, .9, .5, 2.9, METAL, .9)
    for i in range(4):
        s.box(.62, .32, -4.4 + i * .72, .5, .26, .34, DARK)
        s.box(.98, .02, -4.3 + i * .72, .2, .5, .24, METAL)
    s.box(0, .78, -3.7, .7, .5, 1.2, ACCENT, .75)
    s.box(0, .82, -4.36, .54, .34, .12, DARK)
    s.cab([(-.5, .4, .8, .36, .26), (.2, .52, .9, .92, .3), (1.3, .52, .9, .98, .3), (2.8, .3, .8, .36, .28)], [GLASS, GLASS, BODY])
    s.plate([(1.0, -.4, 1.0, 3.2, .4), (1.95, -.42, 1.0, 3.4, .38), (2.3, -.42, 1.3, 3.2, .24)], BODY, DARK)
    s.plate([(.9, -.5, -5.9, -4.3, .16), (1.9, -.55, -5.5, -4.3, .12), (2.5, -.58, -5.2, -4.4, .06)], ACCENT)
    s.engine(1.75, -.1, 1.2, 4.1, .7, DARK, kind="cage")
    s.plate([(.7, .2, 2.4, 3.6, .07, UPRIGHT), (.8, 1.0, 3.1, 4.0, .05, UPRIGHT)], ACCENT, DARK)
    s.plate([(0, 1.0, 3.0, 4.0, .06), (1.9, .95, 3.2, 4.1, .05)], BODY, ACCENT)
    s.number("32", 0, -5.4, .85, DARK)
    s.emblem(2.05, 2.0, .24, 4, .35, ACCENT)
    s.emblem(-2.05, 2.0, .24, 4, .35, ACCENT)
    return s


def atlas():
    """A tall truck standing on four corner pods."""
    s = Ship("atlas_01", palette("4d6b7a", "2f434d", "ff8a1f", glass="aef2ff", glow="ffb066"))
    h = s.hull([(-4.6, .95, 1.1, .95, .1, -.2, -.7, .1), (-4.1, 1.1, 1.3, 1.1, .5, -.1, -.9, .2), (-2.0, 1.15, 1.4, 1.15, .72, 0, -1.0, .25), (2.6, 1.15, 1.4, 1.15, .78, 0, -1.0, .25), (3.2, .95, 1.2, .95, .55, 0, -.8, .2)], paint((0,), strip=SHADE))
    s.tail()
    s.panel(h(2, 0), SHADE, .2)
    s.panel(h(2, 2), ACCENT, .1)
    s.cab([(-4.5, .7, .98, .16, .06), (-3.7, .74, 1.02, 1.1, .3), (-2.4, .74, 1.0, 1.24, .6), (-1.5, .6, .9, .9, .66)], [GLASS, GLASS, BODY], sill=-.4)
    for z in (-3.6, 1.0):
        s.plate([(1.2, -.35, z + .3, z + 1.7, .2), (2.2, -.5, z + .3, z + 1.7, .18)], DARK)
        s.engine(2.4, -.5, z, z + 2.9, .66, BODY, kind="cluster" if z > 0 else "radial")
    s.box(.62, .98, .9, .34, .5, 2.6, METAL, .8)
    s.box(.62, 1.3, 1.9, .24, .34, .4, DARK)
    s.box(0, .86, .9, .5, .2, 2.8, ACCENT, .8)
    s.number("18", 0, 2.65, .5, ACCENT)
    return s


def nemesis():
    """A stealth arrowhead with a saw-toothed tail."""
    s = Ship("nemesis_01", palette("5a5f6e", "3a3e4a", "ff2e88", glass="ff9ad0", glow="ff5fb0"))
    welded = {}
    vert = lambda p: welded.setdefault(tuple(round(q, 4) + 0.0 for q in p), None) or welded.__setitem__(tuple(round(q, 4) + 0.0 for q in p), s.vert(p)) or welded[tuple(round(q, 4) + 0.0 for q in p)]
    skin = []
    outline = [(0, -6.6), (3.1, 2.2), (2.3, 1.7), (1.9, 3.5), (1.1, 2.1), (.55, 3.6), (0, 2.4)]
    for m in (1, -1):
        edge = [(m * x, -.42, z) for x, z in outline]
        E = [vert(p) for p in edge]
        a, b, c, d = vert((m * .42, .36, -1.9)), vert((m * .7, .44, .9)), vert((0, .5, -1.9)), vert((0, .58, .9))
        q = vert((m * 1.7, .06, .9))
        low = vert((m * .7, -.9, -1.0)), vert((m * .9, -.9, 1.2)), vert((0, -.9, -1.0)), vert((0, -.9, 1.2))
        for vs, tone in (((E[0], a, c), BODY), ((E[0], E[1], q), SHADE), ((E[0], q, a), BODY), ((a, q, b), SHADE), ((a, b, d, c), DARK), ((q, E[1], E[2]), BODY), ((q, E[2], E[3]), SHADE), ((q, E[3], E[4]), BODY), ((b, q, E[4]), SHADE), ((b, E[4], E[5]), BODY), ((b, E[5], E[6], d), DARK),
                         ((E[0], low[0], low[2]), SHADE), ((E[0], E[1], low[0]), DARK), ((E[1], low[1], low[0]), SHADE), ((low[0], low[1], low[3], low[2]), DARK), ((E[1], E[2], low[1]), DARK), ((E[2], E[3], low[1]), SHADE), ((E[3], E[4], low[1]), DARK), ((E[4], E[5], low[1]), SHADE), ((E[5], E[6], low[3], low[1]), DARK)):
            skin.append(s.face(vs, tone))
    bmesh.ops.recalc_face_normals(s.bm, faces=skin)
    s.skin += skin
    s.plate([(.35, -.42, -5.6, -1.0, .03), (.36, -.38, -5.6, -1.0, .03)], ACCENT, ACCENT)
    s.cab([(-3.2, .12, .34, .24, .12), (-2.2, .26, .5, .66, .3), (-.9, .26, .5, .8, .42), (1.0, .1, .3, .64, .5)], [GLASS, GLASS, BODY])
    s.plate([(.95, .3, .5, 2.4, .08, UPRIGHT), (1.65, 1.15, 2.0, 3.2, .04, UPRIGHT)], BODY, ACCENT)
    s.engine(.6, -.3, .9, 3.4, .42, DARK, sides=6, squash=.6)
    s.plate([(.9, -.3, -3.6, -2.3, .06), (1.7, -.2, -2.3, -1.6, .03)], SHADE, ACCENT)
    s.vents(0, .62, 1.0, .4, .8, 4, -.05)
    s.emblem(1.45, .1, .3, 3, .3, ACCENT)
    s.emblem(-1.45, .1, .3, 3, .3, ACCENT)
    return s


def triton():
    """A shark, gills and all."""
    s = Ship("triton_01", palette("4aa3a8", "e8f4f2", "15505a", glass="10262e", glow="8ffcff"))
    h = s.hull([(-6.8, .16, .34, .2, -.12, -.24, -.36, .02), (-5.6, .46, .84, .5, .12, -.24, -.62, .03), (-3.2, .7, 1.22, .78, .42, -.22, -.92, .03), (-.4, .74, 1.3, .84, .56, -.2, -1.0, .03), (2.0, .48, .86, .54, .4, -.16, -.74, .03), (3.6, .2, .36, .24, .2, -.1, -.4, .03)], paint(strip=SHADE))
    s.canopy(-4.4, -1.6, .52, .28, .5, .72, BODY)
    for i in range(4):
        s.plate([(1.04 + .02 * i, .1, -2.4 + i * .42, -2.2 + i * .42, .03, UPRIGHT), (1.32, -.34, -2.5 + i * .42, -2.3 + i * .42, .03, UPRIGHT)], ACCENT, ACCENT)
    s.box(.7, -.1, -5.6, .16, .16, .3, DARK)
    s.plate([(0, .5, -1.3, 1.3, .16, UPRIGHT), (0, 1.1, -.1, 1.7, .1, UPRIGHT), (0, 1.6, 1.0, 2.0, .04, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.plate([(1.1, -.34, -2.0, .4, .16), (2.2, -.62, -.8, .9, .1), (3.1, -.9, .6, 1.5, .04)], BODY, ACCENT)
    s.plate([(0, .1, 2.6, 3.7, .12, UPRIGHT), (0, 1.35, 3.6, 4.5, .05, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.plate([(0, -.1, 2.7, 3.7, .1, UPRIGHT), (0, -.9, 3.3, 4.1, .05, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.engine(.86, -.14, .8, 3.5, .42, ACCENT)
    for i in range(5):
        s.plate([(.12 + i * .13, -.5, -6.2 + i * .22, -6.0 + i * .22, .04, UPRIGHT), (.12 + i * .13, -.72, -6.1 + i * .22, -6.05 + i * .22, .01, UPRIGHT)], LIGHT, LIGHT)
    s.number("11", 0, 2.4, .5)
    return s


def hecate():
    """Three of everything: three blades, each ending in a bare rotor."""
    s = Ship("hecate_01", palette("6a4bd6", "432c96", "ffb52e", glass="7dff9a", glow="a6ff8f"))
    h = s.hull([(-6.4, .3, .5, .3, -.16, -.3, -.46, .04), (-5.4, .56, .9, .56, .06, -.26, -.6, .06), (-2.6, .72, 1.15, .74, .34, -.2, -.8, .1), (.8, .7, 1.1, .72, .46, -.16, -.84, .13), (3.0, .4, .66, .44, .28, -.14, -.6, .1)], paint((0,)))
    s.tail()
    s.panel(h(1, 1), DARK, .16)
    s.cab([(-4.6, .34, .7, .2, .1), (-3.5, .44, .8, .78, .24), (-2.0, .44, .78, .9, .36), (-.4, .24, .5, .66, .44)], [GLASS, GLASS, BODY])
    s.plate([(0, .3, -.6, 2.2, .14, UPRIGHT), (0, 1.2, .8, 2.4, .1, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.plate([(.7, -.2, -1.4, 1.8, .15), (1.7, -.3, -1.0, 1.6, .12), (2.5, -.62, -.2, 1.6, .1)], BODY, ACCENT)
    s.engine(0, 1.3, .2, 3.4, .5, SHADE, mirror=False, kind="rotor")
    s.engine(2.5, -.6, -.9, 2.5, .5, SHADE, kind="rotor")
    s.plate([(.5, -.3, -6.1, -5.1, .07), (1.5, -.5, -5.4, -4.7, .04)], ACCENT)
    s.emblem(.88, .3, .22, 3, .35, ACCENT)
    s.emblem(-.88, .3, .22, 3, .35, ACCENT)
    s.number("6", 0, 2.55, .45)
    return s


def aeolus():
    """Two great lift fans set into its wings."""
    s = Ship("aeolus_01", palette("e8efe9", "9db0a6", "17b890", glass="2f5dff", glow="7dffd0"))
    s.hull([(-5.6, .2, .4, .26, -.3, -.42, -.56, .03), (-4.2, .56, .9, .62, .0, -.38, -.78, .07), (-1.0, .72, 1.1, .78, .34, -.34, -.92, .11), (1.8, .7, 1.08, .76, .4, -.32, -.92, .12), (3.2, .5, .8, .54, .2, -.32, -.76, .1)], paint((0,)))
    s.tail()
    for z, rad in ((-1.7, 1.12), (1.5, 1.02)):
        s.lathe(2.05, -.42, z, [(-.12, rad * .8), (-.3, rad * .98), (.0, rad * 1.02), (.3, rad * .96), (.32, rad * .8), (.05, rad * .74), (.02, .26), (.22, .2)], [DARK, BODY, ACCENT, BODY, DARK, DARK, METAL], axis="y", sides=16)
        for m in (1, -1):
            for k in range(6):
                import math
                a = math.tau * k / 6
                pts = [(m * 2.05 + .24 * math.cos(a - .5), -.3, z + .24 * math.sin(a - .5)), (m * 2.05 + rad * .74 * math.cos(a - .12), -.26, z + rad * .74 * math.sin(a - .12)), (m * 2.05 + rad * .74 * math.cos(a + .28), -.36, z + rad * .74 * math.sin(a + .28)), (m * 2.05 + .24 * math.cos(a + .5), -.36, z + .24 * math.sin(a + .5))]
                s.loft([pts, [(x, y - .04, zz) for x, y, zz in pts]], lambda i, j: METAL, (METAL, METAL))
    s.box(1.1, -.4, -.1, .6, .4, 4.2, SHADE, .8)
    s.canopy(-3.8, .0, .6, .1, .74, .66, BODY)
    s.plate([(.6, .3, 1.4, 3.2, .1, UPRIGHT), (1.0, 1.3, 2.6, 3.9, .05, UPRIGHT)], BODY, ACCENT)
    s.engine(.5, -.24, 2.0, 3.9, .4, DARK, sides=8, intake=False)
    s.number("21", 0, 1.0, .75, ACCENT)
    return s


def icarus():
    """Feathered wings, three blades a side."""
    s = Ship("icarus_01", palette("ffc29b", "d98f63", "c8281e", glass="ffb400", glow="ff5a3c"))
    h = s.hull([(-6.8, .1, .22, .14, -.3, -.42, -.54, .03), (-5.2, .42, .68, .46, .0, -.38, -.74, .06), (-1.8, .6, .94, .66, .32, -.34, -.9, .1), (1.0, .56, .9, .62, .4, -.32, -.88, .12), (2.8, .34, .56, .38, .16, -.32, -.68, .08)], paint((0, 1)))
    s.tail()
    s.canopy(-4.0, -.2, .52, .16, .62, .66, BODY)
    for z, reach, y, tone in ((-2.6, 3.15, -.36, BODY), (-1.2, 2.9, -.22, SHADE), (.2, 2.55, -.08, BODY)):
        s.plate([(.6, y, z, z + 1.7, .12), (reach * .6, y + .1, z + 1.2, z + 2.6, .09), (reach, y + .02, z + 3.0, z + 3.8, .03)], tone, ACCENT)
    s.plate([(.3, .3, 1.4, 2.8, .08, UPRIGHT), (.95, 1.25, 2.8, 3.9, .04, UPRIGHT)], BODY, ACCENT)
    s.engine(0, -.2, 1.6, 4.4, .6, DARK, mirror=False, kind="spike")
    s.engine(.92, -.42, -2.6, 1.6, .34, SHADE, sides=8)
    s.emblem(0, .6, .34, 8, .4, ACCENT)
    return s


def medusa():
    """A bundle of long pipes, like snakes."""
    s = Ship("medusa_01", palette("24502f", "16321c", "d7ff3e", glass="ff5b5b", glow="eaff7a"))
    for x, y, a, b, rad in ((0, -.62, -6.8, 3.4, .42), (.86, -.42, -6.0, 3.8, .40), (1.62, -.58, -4.8, 3.3, .38), (2.34, -.5, -3.4, 3.7, .36), (.46, .14, -4.4, 3.5, .38)):
        l = b - a
        s.lathe(x, y, 0, [(a, rad * .3), (a + .25, rad * .75), (a + .8, rad), (a + 1.05, rad), (a + l * .45, rad), (a + l * .5, rad * 1.12), (a + l * .56, rad), (b - .7, rad), (b - .55, rad * .84), (b, rad * .98), (b - .1, rad * .7)], [ACCENT, BODY, ACCENT, BODY, SHADE, SHADE, BODY, DARK, METAL, GLOW], sides=8)
        s.fire(x, y, b - .08, rad * .7, rad * .7)
    for z in (-2.2, 1.6):
        s.plate([(0, -.25, z - .35, z + .35, .5), (1.4, -.4, z - .35, z + .35, .42), (2.7, -.5, z - .3, z + .3, .3)], DARK)
    s.canopy(-3.4, .4, .62, .36, .62, .56)
    s.plate([(2.4, -.4, 1.0, 3.0, .08), (3.1, -.1, 2.4, 3.7, .04)], ACCENT)
    s.plate([(.46, .4, 1.7, 3.2, .08, UPRIGHT), (.8, 1.25, 2.8, 3.8, .04, UPRIGHT)], BODY, ACCENT)
    return s


def orion():
    """A formula racer: needle body, wide front and rear wings, four skids."""
    s = Ship("orion_01", palette("9ad4ee", "5f9ab8", "ff6a13", glass="28303c", glow="ff8a3a"))
    h = s.hull([(-7.4, .16, .24, .18, -.5, -.6, -.7, .03), (-5.0, .3, .42, .34, -.18, -.5, -.82, .07), (-2.4, .44, .62, .5, .1, -.44, -.94, .1), (-.4, .6, .8, .7, .24, -.42, -.98, .12), (1.6, .5, .7, .6, .5, -.36, -.96, .12), (3.2, .26, .42, .32, .24, -.34, -.76, .09)], paint((0,)))
    s.tail()
    s.canopy(-2.2, .3, .4, .1, .54, .5)
    s.box(0, .8, .75, .34, .5, .9, BODY, .7)
    s.box(0, .84, .28, .22, .26, .1, DARK)
    for m in (1, -1):
        s.hull([(-1.3, .36, .5, .4, -.3, -.56, -.9, .1), (.2, .46, .6, .5, -.04, -.5, -.96, .14), (2.4, .3, .42, .34, -.2, -.5, -.86, .1)], paint((0,)), 1.2 * m)
    s.plate([(0, -.66, -7.5, -6.7, .05), (2.7, -.7, -7.0, -6.2, .05)], ACCENT, BODY)
    s.plate([(2.7, -.86, -7.2, -6.0, .05, UPRIGHT), (2.75, -.4, -7.0, -5.9, .05, UPRIGHT)], BODY, ACCENT)
    s.plate([(.9, .2, 2.7, 3.6, .05, UPRIGHT), (1.0, 1.2, 3.0, 4.0, .05, UPRIGHT)], DARK, ACCENT)
    s.plate([(0, 1.2, 3.0, 4.0, .07), (2.2, 1.2, 3.0, 4.0, .07)], ACCENT, BODY)
    for z, x in ((-4.9, 2.5), (1.7, 2.6)):
        s.plate([(.3, -.4, z + .1, z + .4, .05), (x, -.6, z + .1, z + .4, .05)], METAL)
        s.plate([(.3, -.5, z + .9, z + 1.2, .05), (x, -.65, z + .9, z + 1.2, .05)], METAL)
        s.engine(x, -.62, z - .5, z + 1.9, .5, DARK, sides=10)
    s.number("44", 0, -3.6, .55, LIGHT)
    return s


def pegasus():
    """A high gull wing with its engine riding on its back."""
    s = Ship("pegasus_01", palette("3aa0ff", "1c5fb0", "ffb3d9", glass="fff3b0", glow="d0ecff"))
    h = s.hull([(-6.2, .3, .46, .34, -.24, -.44, -.66, .05), (-4.8, .56, .82, .6, .02, -.4, -.82, .08), (-1.4, .66, .98, .72, .24, -.36, -.94, .11), (1.2, .5, .78, .56, .2, -.34, -.86, .1), (4.0, .16, .26, .18, .1, -.12, -.36, .05)], paint((0, 2)))
    s.cab([(-4.9, .28, .56, .08, .0), (-4.1, .4, .66, .56, .06), (-2.9, .42, .68, .66, .14), (-1.6, .28, .56, .42, .2)], [GLASS, GLASS, BODY])
    s.plate([(.5, .1, -1.6, .9, .14), (1.5, .78, -1.2, 1.0, .12), (2.4, .5, -.4, 1.3, .08), (3.1, -.2, .7, 1.8, .04)], BODY, ACCENT)
    s.engine(0, 1.0, -1.3, 1.7, .72, SHADE, mirror=False, kind="radial")
    s.plate([(0, .2, -.6, 1.4, .14, UPRIGHT), (0, .55, -.6, 1.4, .14, UPRIGHT)], DARK, mirror=False)
    s.plate([(0, .0, 2.6, 4.0, .09, UPRIGHT), (0, 1.35, 3.6, 4.6, .06, UPRIGHT)], BODY, ACCENT, mirror=False)
    s.plate([(0, 1.35, 3.5, 4.5, .06), (1.4, 1.3, 4.0, 4.7, .03)], ACCENT, BODY)
    s.engine(1.5, -.5, -1.0, 2.6, .36, SHADE, sides=8)
    s.plate([(.6, -.45, -.4, 1.0, .1), (1.4, -.5, -.4, 1.0, .1)], SHADE)
    s.emblem(2.0, .1, .32, 5, .45, LIGHT)
    s.emblem(-2.0, .1, .32, 5, .45, LIGHT)
    return s


SHIPS = {f.__name__: f for f in (poseidon, hades, athena, demeter, dionysus, helios, selene, eos, pan, chronos, atlas, nemesis, triton, hecate, aeolus, icarus, medusa, orion, pegasus)}
