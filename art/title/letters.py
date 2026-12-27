"""Draws the game's name in the style of its icon and writes assets/title.svg.

    python art/title/letters.py            the name
    python art/title/letters.py WORD out.svg   another word, of the letters there are

A letter is a list of strokes, each a line of points down the middle of a band 33 wide, on
the icon's own grid: 23.5 is the top and 230.5 the bottom. How a piece is shaded depends on
the way it runs, as if the band were folded. Every letter is white above a slanted cut and
amber below it. The S is the icon itself.
"""
import math
import sys

BAND = 33.0
TOP, BOTTOM = 23.5, 230.5
WHITE = ("#FFFFFF", "#E6EAF5", "#CBD2E6")
AMBER = ("#FFC24A", "#FFA11F", "#E07A10")
SLANT = math.tan(math.radians(9))
APART = 22.0
GAP = 13.0
RISE = 0.6  # of the cut, to the right

ICON = [  # white pieces, then amber ones, with their shade
    (0, 0, [(206, 23.5), (83.2, 23.5), (96.8, 56.5), (206, 56.5)]),
    (0, 1, [(83.2, 23.5), (49.5, 57.2), (82.5, 70.8), (96.8, 56.5)]),
    (0, 2, [(49.5, 57.2), (49.5, 106.8), (82.5, 93.2), (82.5, 70.8)]),
    (0, 1, [(49.5, 106.8), (83.2, 140.5), (96.8, 107.5), (82.5, 93.2)]),
    (0, 0, [(83.2, 140.5), (102, 140.5), (122, 107.5), (96.8, 107.5)]),
    (1, 0, [(121, 140.5), (176.5, 140.5), (209.5, 107.5), (141, 107.5)]),
    (1, 2, [(176.5, 140.5), (176.5, 179.2), (209.5, 192.8), (209.5, 107.5)]),
    (1, 1, [(176.5, 179.2), (158.2, 197.5), (171.8, 230.5), (209.5, 192.8)]),
    (1, 0, [(158.2, 197.5), (98.8, 197.5), (85.2, 230.5), (171.8, 230.5)]),
    (1, 1, [(98.8, 197.5), (82.5, 181.2), (49.5, 194.8), (85.2, 230.5)]),
    (1, 2, [(82.5, 181.2), (82.5, 174), (49.5, 174), (49.5, 194.8)]),
]

# Strokes as [points, what is done with them]: a number is how high the cut goes through its
# stems, and "white" or "amber" is a stroke of one color.
LETTERS = {
    "C": [[[(196, 40), (90, 40), (66, 64), (66, 190), (90, 214), (196, 214)], 124]],
    "R": [[[(66, 247), (66, 40), (169, 40), (193, 64), (193, 100), (169, 124), (82, 124)], 164], [[(126, 128), (190, 247)], "amber"]],
    "A": [[[(66, 247), (66, 64), (90, 40), (169, 40), (193, 64), (193, 247)], 124], [[(82, 172), (177, 172)], "amber"]],
    "M": [[[(66, 247), (66, 16), (146, 122), (226, 16), (226, 247)], 134]],
    "J": [[[(88, 40), (193, 40), (193, 190), (169, 214), (90, 214), (66, 190), (66, 170)], 124]],
    "E": [[[(196, 40), (66, 40), (66, 214), (196, 214)], 164], [[(82, 124), (180, 124)], "white"]],
    "T": [[[(44, 40), (206, 40)], "white"], [[(125, 56), (125, 247)], 124]],
}


def offset(points, side):
    """The line beside a line, with its corners where the two sides meet."""
    lines = []
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        far = math.hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / far * side, (bx - ax) / far * side
        lines.append(((ax + nx, ay + ny), (bx + nx, by + ny)))
    out = [lines[0][0]]
    for one, two in zip(lines, lines[1:]):
        out.append(meet(one, two))
    out.append(lines[-1][1])
    return out


def meet(one, two):
    (x1, y1), (x2, y2) = one
    (x3, y3), (x4, y4) = two
    d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
    a, b = x1 * y2 - y1 * x2, x3 * y4 - y3 * x4
    return ((a * (x3 - x4) - (x1 - x2) * b) / d, (a * (y3 - y4) - (y1 - y2) * b) / d)


def keep(shape, inside):
    """The part of a shape where inside(point) is 0 or more."""
    out = []
    for a, b in zip(shape, shape[1:] + shape[:1]):
        da, db = inside(a), inside(b)
        if da >= 0:
            out.append(a)
        if da * db < 0:
            t = da / (da - db)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def pieces(letter):
    if letter == "S":
        return ICON
    out = []
    for stroke, cut in LETTERS[letter]:
        left, right = offset(stroke, BAND / 2), offset(stroke, -BAND / 2)
        cuts = [i for i in range(len(stroke) - 1) if abs(stroke[i][0] - stroke[i + 1][0]) < 0.1]
        for i in range(len(stroke) - 1):
            (ax, ay), (bx, by) = stroke[i], stroke[i + 1]
            shade = 0 if abs(ay - by) < 0.1 else 2 if i in cuts else 1
            shape = [left[i], left[i + 1], right[i + 1], right[i]]
            shape = keep(keep(shape, lambda p: p[1] - TOP), lambda p: BOTTOM - p[1])
            if cut in ("white", "amber"):
                out.append((cut == "amber", shade, trim(letter, shape)))
            elif shade == 2 and min(ay, by) < cut < max(ay, by):
                wide = GAP / 2 * math.hypot(1, RISE)
                under = lambda p: p[1] - (cut - (p[0] - ax) * RISE)
                out.append((0, shade, keep(shape, lambda p: -under(p) - wide)))
                out.append((1, shade, keep(shape, lambda p: under(p) - wide)))
            else:
                out.append((min(ay, by) >= cut - 1, shade, shape))
    return [(int(color), shade, shape) for color, shade, shape in out if len(shape) > 2]


def trim(letter, shape):
    """The leg of the R starts below its bowl, with the same gap as a cut."""
    return keep(shape, lambda p: p[1] - 140.5 - GAP) if letter == "R" else shape


def word(text):
    shapes, x = [], 0.0
    for letter in text:
        own = pieces(letter)
        low = min(p[0] for _, _, shape in own for p in shape)
        high = max(p[0] for _, _, shape in own for p in shape)
        for color, shade, shape in own:
            fill = (WHITE, AMBER)[color][shade]
            shapes.append((fill, [(px - low + x + (BOTTOM - py) * SLANT, py - TOP) for px, py in shape]))
        x += high - low + APART
    wide = x - APART + (BOTTOM - TOP) * SLANT
    lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2 -2 {wide + 4:.1f} {BOTTOM - TOP + 4:.1f}" width="{wide + 4:.1f}" height="{BOTTOM - TOP + 4:.1f}">']
    for fill, shape in shapes:
        points = " ".join(f"{a:.2f},{b:.2f}" for a, b in shape)
        # The thin edge in the same color closes the seams between two pieces.
        lines.append(f'<polygon points="{points}" fill="{fill}" stroke="{fill}" stroke-width="0.6" stroke-linejoin="round"/>')
    return "\n".join(lines + ["</svg>", ""])


if __name__ == "__main__":
    text, to = (sys.argv[1:] + ["SCRAMJET", "assets/title.svg"][len(sys.argv) - 1:])[:2]
    with open(to, "w", encoding="utf-8", newline="\n") as out:
        out.write(word(text))
