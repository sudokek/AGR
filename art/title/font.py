"""Makes the letters of the menus: a font in the style of the game's name, drawn with the same band
as its letters in letters.py. Small letters are large ones too.

    python art/title/font.py

writes assets/fonts/letters.ttf, where each letter is folded out of three greys, so that it takes on
any color, and assets/fonts/letters_cut.ttf, white above a slanted cut and amber below it.
"""
import struct
from pathlib import Path

BAND, TOP, BOTTOM = 33.0, 23.5, 230.5
WHITE = ["ffffff", "e6eaf5", "cbd2e6"]
AMBER = ["ffc24a", "ffa11f", "e07a10"]
SLANT, APART, SPACE = 0.158, 24.0, 95.0
# Where the cut is in the middle of a letter, how much it rises to the right, and how wide it is.
CUT, RISE, GAP = 138.0, 0.6, 13.0
# Font units: the whole height, and that of a letter, which stands in the middle of a line.
EM, CAP, ASCENT, DESCENT = 2000, 1400, 1700, 300

O = [[90,40],[169,40],[193,64],[193,190],[169,214],[90,214],[66,190],[66,64],[90,40]]
# Each letter as strokes down the middle of the band, as in letters.py.
LETTERS = {
    "A":[[[66,247],[66,64],[90,40],[169,40],[193,64],[193,247]],[[82,160],[177,160]]],
    "B":[[[66,40],[165,40],[187,62],[187,102],[165,124]],[[82,124],[169,124],[193,148],[193,190],[169,214],[66,214]],[[66,23],[66,231]]],
    "C":[[[196,40],[90,40],[66,64],[66,190],[90,214],[196,214]]],
    "D":[[[66,40],[169,40],[193,64],[193,190],[169,214],[66,214]],[[66,23],[66,231]]],
    "E":[[[196,40],[66,40],[66,214],[196,214]],[[82,124],[180,124]]],
    "F":[[[196,40],[66,40],[66,247]],[[82,128],[180,128]]],
    "G":[[[196,40],[90,40],[66,64],[66,190],[90,214],[193,214],[193,130],[130,130]]],
    "H":[[[66,7],[66,247]],[[193,7],[193,247]],[[82,124],[177,124]]],
    "I":[[[66,7],[66,247]]],
    "J":[[[88,40],[193,40],[193,190],[169,214],[90,214],[66,190],[66,170]]],
    "K":[[[66,7],[66,247]],[[82,130],[112,130],[196,8]],[[104,118],[200,250]]],
    "L":[[[66,7],[66,214],[190,214]]],
    "M":[[[66,247],[66,16],[146,122],[226,16],[226,247]]],
    "N":[[[66,247],[66,20],[193,234],[193,7]]],
    "O":[O],
    "P":[[[66,247],[66,40],[169,40],[193,64],[193,118],[169,142],[82,142]]],
    "Q":[O,[[138,166],[206,240]]],
    "R":[[[66,247],[66,40],[169,40],[193,64],[193,112],[169,136],[82,136]],[[126,140],[190,247]]],
    "S":[[[196,40],[90,40],[66,64],[66,100],[90,124],[169,124],[193,148],[193,190],[169,214],[62,214]]],
    "T":[[[44,40],[206,40]],[[125,56],[125,247]]],
    "U":[[[66,7],[66,190],[90,214],[169,214],[193,190],[193,7]]],
    "V":[[[52,7],[128,232],[204,7]]],
    "W":[[[52,7],[96,232],[144,100],[192,232],[236,7]]],
    "X":[[[54,7],[204,247]],[[204,7],[54,247]]],
    "Y":[[[52,7],[125,126],[198,7]],[[125,120],[125,247]]],
    "Z":[[[62,40],[190,40],[72,214],[200,214]]],
    "0":[O],
    "1":[[[86,66],[125,40],[125,247]]],
    "2":[[[62,40],[169,40],[193,64],[193,100],[169,124],[90,124],[66,148],[66,214],[197,214]]],
    "3":[[[62,40],[169,40],[190,61],[190,103],[169,124],[96,124]],[[120,124],[169,124],[193,148],[193,190],[169,214],[62,214]]],
    "4":[[[66,7],[66,140],[193,140]],[[193,7],[193,247]]],
    "5":[[[196,40],[66,40],[66,124],[169,124],[193,148],[193,190],[169,214],[62,214]]],
    "6":[[[193,40],[90,40],[66,64],[66,190],[90,214],[169,214],[193,190],[193,148],[169,124],[82,124]]],
    "7":[[[62,40],[186,40],[112,247]]],
    "8":[O,[[82,124],[177,124]]],
    "9":[[[66,214],[169,214],[193,190],[193,64],[169,40],[90,40],[66,64],[66,100],[90,124],[177,124]]],
    "%":[[[190,23],[70,231]],[[70,40],[70,80]],[[190,174],[190,214]]],
    ":":[[[66,90],[66,123]],[[66,174],[66,207]]],".":[[[66,198],[66,231]]],"-":[[[70,124],[180,124]]],
    "!": [[[66,7],[66,165]],[[66,198],[66,231]]],
    "?": [[[62,40],[169,40],[193,64],[193,100],[169,124],[125,124],[125,165]],[[125,198],[125,231]]],
    "'": [[[66,7],[66,75]]],
    ",": [[[70,198],[50,262]]],
    "/": [[[190,7],[60,247]]],
    "+": [[[70,124],[190,124]],[[130,66],[130,182]]],
    "(": [[[120,40],[90,40],[66,64],[66,190],[90,214],[120,214]]],
    ")": [[[62,40],[92,40],[116,64],[116,190],[92,214],[62,214]]],
    "\u2013": [[[70,124],[180,124]]],
}


def meet(one, two):
    (ax, ay), (bx, by), (cx, cy), (dx, dy) = *one, *two
    under = (bx - ax) * (dy - cy) - (by - ay) * (dx - cx)
    if abs(under) < 1e-6:
        return one[1]
    t = ((cx - ax) * (dy - cy) - (cy - ay) * (dx - cx)) / under
    return ax + (bx - ax) * t, ay + (by - ay) * t


def beside(points, by):
    """The line beside a line, with its corners where the two sides meet."""
    lines = []
    for (ax, ay), (bx, by_) in zip(points, points[1:]):
        far = ((bx - ax) ** 2 + (by_ - ay) ** 2) ** 0.5
        nx, ny = (by_ - ay) / far * -by, (bx - ax) / far * by
        lines.append(((ax + nx, ay + ny), (bx + nx, by_ + ny)))
    closed = points[0] == points[-1]
    out = [meet(lines[-1], lines[0]) if closed else lines[0][0]]
    out += [meet(one, two) for one, two in zip(lines, lines[1:])]
    return out + [out[0] if closed else lines[-1][1]]


def clip(shape, over):
    """What of a shape is where over(point) isn't below 0."""
    out = []
    for i, b in enumerate(shape):
        a = shape[i - 1]
        fa, fb = over(a), over(b)
        if (fa < 0) != (fb < 0):
            t = fa / (fa - fb)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        if fb >= 0:
            out.append(b)
    return out


def pieces(strokes):
    """The folds of a letter as [shade, corners], by the way each one runs."""
    out = []
    for stroke in strokes:
        left, right = beside(stroke, BAND / 2), beside(stroke, -BAND / 2)
        for i in range(len(stroke) - 1):
            (ax, ay), (bx, by) = stroke[i], stroke[i + 1]
            shade = 0 if abs(ay - by) < 1 else 2 if abs(ax - bx) < 1 else 1
            shape = clip(clip([left[i], left[i + 1], right[i + 1], right[i]], lambda p: p[1] - TOP), lambda p: BOTTOM - p[1])
            if len(shape) > 2:
                out.append([shade, shape])
    return out


def outline(shapes):
    """A glyph of these shapes, which all turn the same way."""
    if not shapes:
        return b"", (0, 0, 0, 0)
    ends, points = [], []
    for shape in shapes:
        corners = [p for i, p in enumerate(shape) if p != shape[i - 1]]
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(corners, corners[1:] + corners[:1])) > 0:
            corners.reverse()
        points += corners
        ends.append(len(points) - 1)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    box = min(xs), min(ys), max(xs), max(ys)
    data = struct.pack(">hhhhh", len(ends), *box) + struct.pack(">%dH" % len(ends), *ends) + struct.pack(">H", 0)
    # On the curve, and overlapping others.
    data += bytes([0x41] + [0x01] * (len(points) - 1))
    for along in (xs, ys):
        data += struct.pack(">%dh" % len(along), *[v - w for v, w in zip(along, [0] + along)])
    return data + b"\0" * (-len(data) % 4), box


def make(path, name, is_cut):
    colors = (["ffffff", "f0f2f8", "d8dce8"] if not is_cut else WHITE + AMBER)
    glyphs, wide, layers, codes = [[]], [700], [], {32: 1}
    glyphs.append([])
    wide.append(round(SPACE / (BOTTOM - TOP) * CAP))
    k = CAP / (BOTTOM - TOP)
    bases = []
    for letter, strokes in LETTERS.items():
        folds = pieces(strokes)
        low, most = min(p[0] for _, s in folds for p in s), max(p[0] for _, s in folds for p in s)
        if is_cut:
            over = lambda p: CUT - RISE * (p[0] - 125) - GAP / 2 - p[1]
            under = lambda p: p[1] - (CUT - RISE * (p[0] - 125) + GAP / 2)
            folds = [[c, clip(s, over)] for c, s in folds] + [[c + 3, clip(s, under)] for c, s in folds]
            folds = [f for f in folds if len(f[1]) > 2]
        put = lambda p: (round((p[0] - low + APART / 2 + (BOTTOM - p[1]) * SLANT) * k), round((BOTTOM - p[1]) * k))
        folds = [[c, [put(p) for p in s]] for c, s in folds]
        bases.append((len(glyphs), len(layers)))
        codes[ord(letter)] = len(glyphs)
        if letter.isalpha():
            codes[ord(letter.lower())] = len(glyphs)
        glyphs.append([s for _, s in folds])
        wide.append(round((most - low + APART) * k))
        # All of it in the middle shade first, so that nothing shines through where two folds meet.
        for half in range(len(colors) // 3):
            ours = [f for f in folds if f[0] // 3 == half]
            for shade in (1, 0, 2):
                shapes = [s for c, s in ours if shade == 1 or c % 3 == shade]
                if shapes:
                    layers.append((half * 3 + shade, shapes, wide[-1]))
    bases.append((0, len(layers)))
    first_layer = len(glyphs)
    for _, shapes, far in layers:
        glyphs.append(shapes)
        wide.append(far)
    glyf, loca, boxes = b"", [0], []
    for shapes in glyphs:
        data, box = outline(shapes)
        glyf += data
        loca.append(len(glyf))
        boxes.append(box)
    box = min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)
    points = max(sum(len(s) for s in g) for g in glyphs)
    runs = []
    for code in sorted(codes):
        runs.append((code, code, (codes[code] - code) % 65536))
    runs.append((65535, 65535, 1))
    n = len(runs)
    near = 1
    while near * 2 <= n:
        near *= 2
    table = struct.pack(">HHHHHHH", 4, 16 + 8 * n, 0, n * 2, near * 2, near.bit_length() - 1, (n - near) * 2)
    table += struct.pack(">%dH" % n, *[r[1] for r in runs]) + b"\0\0" + struct.pack(">%dH" % n, *[r[0] for r in runs])
    table += struct.pack(">%dH" % n, *[r[2] for r in runs]) + b"\0\0" * n
    words = {1: name, 2: "Regular", 4: name, 6: name.replace(" ", "")}
    text = b"".join(w.encode("utf-16-be") for w in words.values())
    records, at = b"", 0
    for which, w in words.items():
        records += struct.pack(">HHHHHH", 3, 1, 0x409, which, len(w) * 2, at)
        at += len(w) * 2
    color = struct.pack(">HHIIH", 0, len(bases) - 1, 14, 14 + 6 * (len(bases) - 1), len(layers))
    for (glyph, start), (_, end) in zip(bases, bases[1:]):
        color += struct.pack(">HHH", glyph, start, end - start)
    for i, layer in enumerate(layers):
        color += struct.pack(">HH", first_layer + i, layer[0])
    palette = struct.pack(">HHHHIH", 0, len(colors), 1, len(colors), 14, 0)
    for c in colors:
        r, g, b = bytes.fromhex(c)
        palette += bytes([b, g, r, 255])
    tables = {
        b"COLR": color, b"CPAL": palette,
        b"OS/2": struct.pack(">HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHH", 3, sum(wide) // len(wide), 400, 5, 0, 1000, 1000, 0, 200, 1000, 1000, 0, 700, 100, 700, 0, bytes(10), 1, 0, 0, 0, b"AGR ", 64, 32, max(codes), ASCENT, -DESCENT, 0, ASCENT, DESCENT) + struct.pack(">IIhhHHH", 1, 0, CAP, CAP, 0, 32, 1),
        b"cmap": struct.pack(">HHHHI", 0, 1, 3, 1, 12) + table,
        b"glyf": glyf,
        b"head": struct.pack(">IIIIHHQQhhhhHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 0, EM, 0, 0, *box, 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">IhhhHhhhhhhhhhhhH", 0x10000, ASCENT, -DESCENT, 0, max(wide), 0, 0, box[2], 1, 0, 0, 0, 0, 0, 0, 0, len(wide)),
        b"hmtx": b"".join(struct.pack(">Hh", far, b[0]) for far, b in zip(wide, boxes)),
        b"loca": struct.pack(">%dI" % len(loca), *loca),
        b"maxp": struct.pack(">IHHHHHHHHHHHHHH", 0x10000, len(glyphs), points, max(len(g) for g in glyphs), 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"name": struct.pack(">HHH", 0, len(words), 6 + len(records)) + records + text,
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -200, 100, 0, 0, 0, 0, 0),
    }
    check = lambda data: sum(struct.unpack(">%dI" % ((len(data) + 3) // 4), data + b"\0" * (-len(data) % 4))) & 0xFFFFFFFF
    near = 1
    while near * 2 <= len(tables):
        near *= 2
    head = struct.pack(">IHHHH", 0x10000, len(tables), near * 16, near.bit_length() - 1, (len(tables) - near) * 16)
    at, body, spot = 12 + 16 * len(tables), b"", 0
    for tag, data in sorted(tables.items()):
        if tag == b"head":
            spot = at + len(body) + 8
        head += tag + struct.pack(">III", check(data), at + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    whole = bytearray(head + body)
    whole[spot:spot + 4] = struct.pack(">I", (0xB1B0AFBA - check(bytes(whole))) & 0xFFFFFFFF)
    path.parent.mkdir(exist_ok=True)
    path.write_bytes(whole)
    print(path, len(whole))


if __name__ == "__main__":
    to = Path(__file__).resolve().parents[2] / "assets" / "fonts"
    make(to / "letters.ttf", "Scramjet Letters", False)
    make(to / "letters_cut.ttf", "Scramjet Letters Cut", True)
