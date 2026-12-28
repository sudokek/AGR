"""Dionysus: lopsided on purpose. A needle pod, one great banded drum tied beside it, one crooked front wing, odd fins."""
from kit import *

INFO = {
    "nose": {"name": "Crooked fin", "good": ["speed"], "bad": ["handling"]},
    "body": {"name": "Side drum", "seat": [0, .14, -1.6], "side": .75, "back": 0.0, "good": ["boost", "armor"], "bad": ["handling"]},
    "cockpit": {"name": "Sidecar", "good": ["boost"], "bad": ["strafe"]},
    "wings": {"name": "Odd wings", "tip": [3.1, -.42, .75], "root": 0, "good": ["strafe"], "bad": ["speed"]},
}


def drum(s, x, y, z, l, r, sides=10, bands=(.26, .58, .78)):
    """The great engine's shell: dark mouth, clamped by raised bands, one bright stripe, dark end."""
    steps, tones = [(l * .07, r * .5), (0, r * .8), (l * .1, r)], [DARK, DARK]
    for k, b in enumerate(bands):
        if k == 1:
            steps += [(l * .36, r), (l * .47, r)]
            tones += [BODY, ACCENT]
        steps += [(l * (b - .016), r), (l * (b - .012), r * 1.1), (l * (b + .012), r * 1.1), (l * (b + .016), r)]
        tones += [BODY, DARK, DARK, DARK]
    steps += [(l * .87, r * .97), (l * .92, r * .78), (l, r * .84)]
    tones += [BODY, DARK, METAL]
    s.lathe(x, y, z, steps, tones, sides=sides, mirror=False)
    s.lathe(x, y, z, [(-l * .03, r * .05), (l * .08, r * .3)], [METAL], sides=6, mirror=False)


def bar(s, x0, x1, y, z, t=.1):
    s.box((x0 + x1) / 2, y, z, abs(x1 - x0), t, t, METAL, mirror=False)


def nose(s):
    h = s.hull([(-7.9, .12, .28, .16, -.4, -.5, -.6, .03), (-6.5, .32, .56, .38, -.2, -.46, -.78, .05), (-4.0, .46, .74, .52, .04, -.4, -.84, .07), SEAM], skin((0,)))
    s.panel(h(1, 1), DARK, .1)
    s.plate([(.3, -.44, -6.1, -5.2, .08), (.76, -.66, -5.4, -4.6, .08), (1.25, -.32, -6.3, -4.9, .05)], ACCENT, mirror=False)
    for z in (-5.5, -5.15):
        bar(s, .3, 1.12, -.38, z, .07)


def body(s):
    h = s.hull([SEAM, (-1.7, .62, 1.0, .7, .24, -.38, -.94, .1), (1.2, .66, 1.05, .76, .36, -.36, -.98, .13), (3.2, .5, .82, .56, .18, -.36, -.8, .1)], skin())
    s.tail()
    s.panel(h(1, 1), ACCENT, .13)
    drum(s, 1.22, -.06, -1.9, 4.9, .6)
    for z in (.4, 1.2, 2.0):
        bar(s, .4, 1.0, .35 if z < 2 else .3, z, .12)
    # the empty cradle on the other side: what is left when there is only one drum
    s.hull([(-1.1, .04, .08, .04, -.2, -.28, -.36, .03), (-.6, .08, .13, .08, -.12, -.28, -.44, .05), (2.5, .08, .13, .08, -.12, -.28, -.44, .05), (2.9, .04, .08, .04, -.2, -.28, -.36, .03)], lambda i, j: DARK if i != 1 or j == 2 else ACCENT, x=-1.68)
    for z in (-.4, .9, 2.2):
        bar(s, -.7, -1.7, -.28, z, .15)


def cockpit(s):
    s.hull([(-1.9, .16, .24, .2, -.12, -.18, -.25, .02), (-1.0, .44, .54, .48, .06, -.1, -.25, .04), (1.75, .36, .46, .4, .04, -.1, -.25, .03)], lambda i, j: DARK if j > 1 else SHADE)
    s.canopy(-1.85, 1.35, .42, .02, .7, .6, DARK, x=-.2)
    # a small drum of its own, tied to the glass like the great one is to the pod
    s.lathe(.55, .34, -.75, [(-.06, .03), (.14, .12), (0, .2), (.24, .27), (.8, .27), (.83, .31), (1.08, .31), (1.11, .27), (1.65, .25), (1.93, .17)], [METAL, DARK, DARK, BODY, DARK, ACCENT, DARK, BODY, DARK], sides=7, mirror=False)
    for z in (0, .75):
        bar(s, -.1, .5, .42, z, .08)
    s.box(.42, .08, .2, .12, .34, 1.1, DARK, mirror=False)


def wings(s):
    # right: the crooked one, back to its knuckle, then forward again
    s.plate([(.75, -.3, -.65, .6, .14), (2.1, -.46, 1.0, 2.1, .11), (3.1, -.42, -.45, 1.85, .05)], ACCENT, mirror=False)
    for z in (.95, 1.4, 1.85):
        bar(s, .7, 2.1, -.36, z, .1)
    # its one tall fin leans out
    s.plate([(.4, .1, .7, 2.6, .12, UP), (1.0, 1.75, 2.5, 4.2, .05, UP)], BODY, ACCENT, mirror=False)
    # left: a plain arm, and the blade that hangs down
    s.plate([(-.75, -.3, -.65, 1.5, .14), (-3.1, -.42, .2, 1.3, .05)], BODY, ACCENT, mirror=False)
    s.plate([(-.75, -.4, 1.0, 2.6, .1), (-1.45, -1.25, 2.9, 4.5, .04)], ACCENT, mirror=False)
