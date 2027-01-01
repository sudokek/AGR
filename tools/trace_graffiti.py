"""Traces the three graffiti words of a pack by Dark Palette into flat shapes for the logo designer:
python -I tools/trace_graffiti.py <folder with the pictures> data/graffiti.json
What comes out is as much the pack's as the pictures, so it stays out of the public repository.

A word is a stack of layers. Each one is filled under all that lies over it, so that nothing shows
between two of them and one that is taken away leaves no holes. Needs nothing but Python itself."""
import json, struct, sys, zlib
from collections import deque

GREEN, BLUE, PINK = (141, 198, 63), (46, 49, 146), (236, 0, 140)
SHADOW, SHINE = 8, 9
# Splats of a word from the lowest up, then what its letters are parted into by their hue: where that
# begins and ends, in degrees. The first of those is made as big as all the letters.
WORDS = {
    "Japan": {"file": "graffiti-japan.png", "splats": [], "letters": [("Japan letters", 0, 360)], "edge": "Japan edge"},
    "Street": {"file": "graffiti-street.png", "splats": [("Splat", GREEN), ("Splash", BLUE)], "letters": [("Street letters", -40, 38), ("Street yellow", 38, 150), ("Street blue", 150, 320)], "edge": "Street edge", "shadow": "Street shadow", "shine": "Street shine"},
    "Turbo": {"file": "graffiti-turbo.png", "splats": [("Blot", PINK), ("Drip", GREEN)], "letters": [("Turbo letters", -150, 25), ("Turbo yellow", 25, 210)], "edge": "Turbo edge", "shadow": "Turbo shadow", "shine": "Turbo shine"},
}
PATCH = 500  # a patch of another color in the letters that is smaller is taken for a part of what is around it
GAP = 3000  # a hole with fewer pixels is closed
SPECK = 70  # smaller than this many pixels is left out
ROUGH = 0.8  # how far a line may be from the picture's, in pixels


def read(path):
    """Width, height and the pixels of a PNG with 8 bits a channel, as rows of bytes, and its channels."""
    data, at, packed = open(path, "rb").read(), 8, b""
    while at < len(data):
        size, kind = struct.unpack_from(">I4s", data, at)
        body = data[at + 8:at + 8 + size]
        if kind == b"IHDR":
            wide, high, deep, color, _, _, laced = struct.unpack(">IIBBBBB", body)
            assert deep == 8 and color == 6 and not laced, "only plain 8 bit pictures with a see-through part"
        elif kind == b"IDAT":
            packed += body
        at += size + 12
    raw, each, rows = zlib.decompress(packed), 4, []
    last = bytearray(wide * each)
    for y in range(high):
        at = y * (wide * each + 1)
        how, row = raw[at], bytearray(raw[at + 1:at + 1 + wide * each])
        if how == 1:
            for i in range(each, len(row)):
                row[i] = row[i] + row[i - each] & 255
        elif how == 2:
            for i in range(len(row)):
                row[i] = row[i] + last[i] & 255
        elif how == 3:
            for i in range(len(row)):
                row[i] = row[i] + ((row[i - each] if i >= each else 0) + last[i] >> 1) & 255
        elif how == 4:
            for i in range(len(row)):
                a, b, c = row[i - each] if i >= each else 0, last[i], last[i - each] if i >= each else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                row[i] = row[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c) & 255
        rows.append(row)
        last = row
    return wide, high, rows


def hue(r, g, b):
    most, least = max(r, g, b), min(r, g, b)
    if most == least:
        return 0
    d = most - least
    return 60 * ((g - b) / d % 6 if most == r else (b - r) / d + 2 if most == g else (r - g) / d + 4)


def spread(marks, wide, high, seeds, over):
    """Gives each pixel in `over` the mark of the nearest one in `seeds`."""
    found = {i: marks[i] for i in seeds}
    line = deque(seeds)
    while line:
        i = line.popleft()
        for j in (i - 1, i + 1, i - wide, i + wide):
            if j in over and j not in found:
                found[j] = found[i]
                line.append(j)
    return found


def lumps(inside, wide):
    left, found = set(inside), []
    while left:
        line = [left.pop()]
        lump = set(line)
        while line:
            i = line.pop()
            for j in (i - 1, i + 1, i - wide, i + wide):
                if j in left:
                    left.discard(j)
                    lump.add(j)
                    line.append(j)
        found.append(lump)
    return found


def outlines(inside, wide):
    """Around a set of pixels, clockwise, with what lies in holes the other way round."""
    ways = {}
    for i in inside:
        x, y = i % wide, i // wide
        if i - wide not in inside:
            ways.setdefault((x, y), []).append((x + 1, y))
        if i + 1 not in inside:
            ways.setdefault((x + 1, y), []).append((x + 1, y + 1))
        if i + wide not in inside:
            ways.setdefault((x + 1, y + 1), []).append((x, y + 1))
        if i - 1 not in inside:
            ways.setdefault((x, y + 1), []).append((x, y))
    found = []
    while ways:
        first = at = next(iter(ways))
        line, came = [], None
        while True:
            outs = ways[at]
            to = outs[0]
            if len(outs) > 1 and came:
                # Two pixels that only touch at a corner are kept apart.
                to = next(o for o in outs if (came[0] * (o[1] - at[1]) - came[1] * (o[0] - at[0])) > 0)
            outs.remove(to)
            if not outs:
                del ways[at]
            line.append(((at[0] + to[0]) / 2, (at[1] + to[1]) / 2))
            came = (to[0] - at[0], to[1] - at[1])
            at = to
            if at == first:
                break
        found.append(line)
    return found


def smooth(line):
    n = len(line)
    return [tuple(sum(line[(i + k) % n][s] * w for k, w in ((-2, .1), (-1, .2), (0, .4), (1, .2), (2, .1))) for s in (0, 1)) for i in range(n)]


def thinned(line):
    """Without the points that hardly change the line."""
    def go(a, b):
        keep, stack = set(), [(a, b)]
        while stack:
            a, b = stack.pop()
            (ax, ay), (bx, by) = line[a], line[b % len(line)]
            dx, dy = bx - ax, by - ay
            long = (dx * dx + dy * dy) ** .5 or 1e-9
            most, at = 0, -1
            for i in range(a + 1, b):
                px, py = line[i % len(line)]
                off = abs((px - ax) * dy - (py - ay) * dx) / long if long > 1e-6 else ((px - ax) ** 2 + (py - ay) ** 2) ** .5
                if off > most:
                    most, at = off, i
            if most > ROUGH:
                keep.add(at)
                stack += [(a, at), (at, b)]
        return keep
    far = max(range(len(line)), key=lambda i: (line[i][0] - line[0][0]) ** 2 + (line[i][1] - line[0][1]) ** 2)
    keep = sorted({0, far} | go(0, far) | go(far, len(line)))
    return [line[i] for i in keep]


def area(line):
    return sum(line[i - 1][0] * line[i][1] - line[i][0] * line[i - 1][1] for i in range(len(line))) / 2


def trace(inside, wide):
    """A list of lumps, each its outline and then its holes."""
    found = []
    for lump in lumps(inside, wide):
        if len(lump) < SPECK:
            continue
        lines = [thinned(smooth(line)) for line in outlines(lump, wide)]
        lines = [line for line in lines if len(line) > 2 and abs(area(line)) > SPECK * .4]
        lines.sort(key=lambda line: -abs(area(line)))
        found.append(lines)
    return sorted(found, key=lambda lines: -abs(area(lines[0])))


def fade(pixels, marks, which, wide, rows, top, bottom):
    """The colors at the top and at the bottom that come nearest to what it has there."""
    sums = [[0, 0, 0, 0, 0] for _ in range(3)]
    for i in pixels:
        if marks.get(i) == which:
            x, y = i % wide, i // wide
            t = (y - top) / max(bottom - top, 1)
            for c in range(3):
                v, s = rows[y][x * 4 + c], sums[c]
                s[0] += 1; s[1] += t; s[2] += t * t; s[3] += v; s[4] += v * t
    ends = ([], [])
    for n, st, stt, sv, svt in sums:
        k = (n * svt - st * sv) / ((n * stt - st * st) or 1)
        a = (sv - k * st) / max(n, 1)
        for end, t in zip(ends, (0, 1)):
            end.append("%02x" % max(0, min(255, round(a + k * t))))
    return ["".join(end) for end in ends]


def word(name, what, folder):
    wide, high, rows = read(folder + "/" + what["file"])
    marks, letters = {}, set()
    for y in range(high):
        row = rows[y]
        for x in range(wide):
            r, g, b, a = row[x * 4:x * 4 + 4]
            if a < 128:
                continue
            mark = SHADOW
            splat = next((n for n, (_, (sr, sg, sb)) in enumerate(what["splats"]) if abs(r - sr) + abs(g - sg) + abs(b - sb) < 60), None)
            if splat is not None:
                mark = 1 + splat
            elif min(r, g, b) > 185 and "shine" in what:
                mark = SHINE
            elif max(r, g, b) > 115:
                h = hue(r, g, b)
                mark = 10 + next(n for n, (_, a0, a1) in enumerate(what["letters"]) if a0 <= h < a1 or a0 <= h - 360 < a1)
            marks[y * wide + x] = mark
            if mark >= SHINE:
                letters.add(y * wide + x)
    if what["splats"]:
        # Where the picture can be seen through in the middle of a word, the lowest splat closes it.
        for gap in lumps({i for i in range(wide * high) if i not in marks}, wide):
            if len(gap) < GAP:
                marks.update(dict.fromkeys(gap, 1))
    everything = set(marks)
    # The soft rim between two colors looks like a letter's, but is only one pixel thick.
    around = (-wide - 1, -wide, -wide + 1, -1, 1, wide - 1, wide, wide + 1)
    for _ in range(2):
        thin = {i for i in letters if sum(i + k in letters for k in around) < 5}
        letters -= thin
        near = spread(marks, wide, high, [i for i in everything if i not in thin], thin)
        for i in thin:
            marks[i] = near[i] if near.get(i, SHINE) < SHINE else SHADOW
    # Letters may have a splat's color somewhere.
    for lump in lumps({i for i in everything if marks[i] < SHADOW}, wide):
        rim = [i + k for i in lump for k in (-wide, -1, 1, wide) if i + k not in lump]
        if sum(i in letters for i in rim) > len(rim) * .25:
            letters |= lump
            for i in lump:
                h = hue(*rows[i // wide][i % wide * 4:i % wide * 4 + 3])
                marks[i] = next((10 + n for n, (_, a0, a1) in enumerate(what["letters"]) if a0 <= h < a1 or a0 <= h - 360 < a1), 10)
    for lump in lumps(letters, wide):
        if len(lump) < SPECK:
            letters -= lump
            for i in lump:
                marks[i] = SHADOW
    shadow, cracks = set(), set()
    for lump in lumps({i for i in everything if marks[i] == SHADOW}, wide):
        if sum(any(i + k in letters for k in around) for i in lump) > 20:
            shadow |= lump
        elif all(i + k in everything for i in lump for k in around):
            # A crack between two colors.
            cracks |= lump
    over = shadow | letters
    layers = [(what["edge"], everything, None)]
    if "shadow" in what:
        ground = [i for i in everything - over if marks[i] < SHADOW]
        under = spread(marks, wide, high, ground, over | cracks)
        for n, (splat, color) in enumerate(what["splats"]):
            own = {i for i in everything if (marks[i] if i not in over and i not in cracks else under.get(i, 1)) in range(1 + n, 1 + len(what["splats"]))}
            for lump in lumps(own, wide):
                if len(lump - over) < len(lump) * .2:
                    # It would only ever lie under the letters.
                    own -= lump
            layers.append((splat, own, ["%02x%02x%02x" % color] * 2))
        layers.append((what["shadow"], over, None))
    for whole in lumps(letters, wide):
        kinds = [{i for i in whole if marks[i] == 10 + n} for n in range(len(what["letters"]))]
        if sum(map(bool, kinds)) > 1:
            for lump in (lump for kind in kinds for lump in lumps(kind, wide) if len(lump) < PATCH):
                for i in lump:
                    marks[i] = 0
    colored = spread(marks, wide, high, [i for i in letters if marks[i] >= 10], letters)
    for n, (part, _, _) in enumerate(what["letters"]):
        own = letters if n == 0 else {i for i in letters if colored.get(i, 10) >= 10 + n}
        ys = [i // wide for i in own]
        layers.append((part, own, fade(own, marks, 10 + n, wide, rows, min(ys), max(ys))))
    if "shine" in what:
        layers.append((what["shine"], {i for i in letters if marks[i] == SHINE}, ["f2ffff"] * 2))
    shapes, stack = {}, []
    xs, ys = [i % wide for i in everything], [i // wide for i in everything]
    long = max(max(xs) - min(xs), max(ys) - min(ys)) + 1
    middle = ((max(xs) + min(xs) + 1) / 2, (max(ys) + min(ys) + 1) / 2)
    for part, own, colors in layers:
        lumps_of = trace(own, wide)
        points = [p for lines in lumps_of for p in lines[0]]
        low, top = [min(p[s] for p in points) for s in (0, 1)], [max(p[s] for p in points) for s in (0, 1)]
        shapes[part] = [[[round((p[s] - low[s]) * 1000 / long, 1) for p in line for s in (0, 1)] for line in lines] for lines in lumps_of]
        colors = colors or ["000000"] * 2
        piece = {"shape": part, "at": [round(((low[s] + top[s]) / 2 - middle[s]) / long, 4) for s in (0, 1)], "size": [round((top[s] - low[s]) / long, 4) for s in (0, 1)], "color": colors[0]}
        if colors[1] != colors[0]:
            piece["to"] = colors[1]
        stack.append(piece)
        print(part, len(own), "pixels,", len(lumps_of), "lumps,", sum(len(line) for lines in lumps_of for line in lines), "points", colors)
    return shapes, stack


if __name__ == "__main__":
    out = {"shapes": {}, "words": {}}
    for name, what in WORDS.items():
        shapes, out["words"][name] = word(name, what, sys.argv[1])
        out["shapes"].update(shapes)
    with open(sys.argv[2], "w", newline="\n") as file:
        json.dump(out, file, separators=(",", ":"))
