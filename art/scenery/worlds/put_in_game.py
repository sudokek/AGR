"""Puts the world kits into the game. Reads every <kind>.json in this folder and writes
what the game needs into the marked parts of scripts/scenery.gd, scripts/life.gd and
scripts/weather.gd. Run it again after a kit changes:
  python art/scenery/worlds/put_in_game.py
What a kit's own file can't know is in EXTRA below: the air, the sky, the life, and which
models wait for something to move them. How the land lies is in _height_of in
scripts/scenery.gd, by hand.
"""
import glob, json, os, re, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
BEGIN = "# Worlds: from here to the next mark, written by art/scenery/worlds/put_in_game.py."
END = "# End of the worlds."
## thick: how thick the air always is. sky: [model in sky.glb, degrees across, degrees
## above the horizon, compass direction]. life: what Life adds, as its KINDS has it.
## plain: a flat floor far below. skip: models that are not scattered, as they wait for
## something to move them. size: how many times larger the landmark is made. row, face and
## wind, pond, groups and groves: as in KINDS in scripts/scenery.gd. fill: light from everywhere, so that
## shadows are not black. open: the sky below the horizon, as in LOOKS.
## sea, water, swell, anywhere, cave, pillars, steady and apart: as in KINDS in scripts/scenery.gd. A kit's own
## file says what hangs from the ceiling of a cave ("hang"), and "of" there names the kit whose
## models it uses, for another place in the same world.
## per_km: how many of a model there are, where that is not as in the kit's own file.
## bright: how bright its sun is, if not as in the kit's own file. stars: how many of them. airless: nobody can breathe there, so the stands are closed in.
EXTRA = {}
EXTRA_FILE = os.path.join(HERE, "extra.json")
if os.path.exists(EXTRA_FILE):
    EXTRA = json.load(open(EXTRA_FILE, encoding="utf-8"))


def names_in(path):
    """The names of the models in a .glb file."""
    with open(path, "rb") as f:
        f.read(12)
        size, _ = struct.unpack("<II", f.read(8))
        return {n.get("name", "") for n in json.loads(f.read(size)).get("nodes", [])}


def triangles_in(path):
    """Every model's triangles, as lists of three corners, by its name."""
    with open(path, "rb") as f:
        f.read(12)
        size, _ = struct.unpack("<II", f.read(8))
        head = json.loads(f.read(size))
        size, _ = struct.unpack("<II", f.read(8))
        data = f.read(size)

    def read(index):
        a = head["accessors"][index]
        view = head["bufferViews"][a["bufferView"]]
        code, width = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4), 5121: ("B", 1)}[a["componentType"]]
        many = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = view.get("byteStride", width * many)
        return [struct.unpack_from("<%d%s" % (many, code), data, start + i * step) for i in range(a["count"])]

    found = {}
    for node in head.get("nodes", []):
        if "mesh" in node:
            faces = found.setdefault(node["name"], [])
            for part in head["meshes"][node["mesh"]]["primitives"]:
                points = read(part["attributes"]["POSITION"])
                order = [i[0] for i in read(part["indices"])]
                faces += [[points[i] for i in order[k:k + 3]] for k in range(0, len(order), 3)]
    return found


def in_the_way(faces, half, low, high):
    """Whether any triangle reaches into the opening of the road, seen along it."""
    for face in faces:
        shape = [(p[0], p[1]) for p in face]
        for axis, limit, sign in ((0, half, 1), (0, -half, -1), (1, high, 1), (1, low, -1)):
            cut = []
            for i, a in enumerate(shape):
                b = shape[(i + 1) % len(shape)]
                inside = lambda p: (p[axis] - limit) * sign < -0.01
                if inside(a):
                    cut.append(a)
                if inside(a) != inside(b):
                    t = (limit - a[axis]) / (b[axis] - a[axis])
                    cut.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            shape = cut
            if not shape:
                break
        if shape:
            xs, ys = [p[0] for p in shape], [p[1] for p in shape]
            if max(xs) - min(xs) > 0.1 or max(ys) - min(ys) > 0.1:
                return "x %.0f to %.0f, y %.0f to %.0f" % (min(xs), max(xs), min(ys), max(ys))
    return ""


def roadside(kind, kit, faces):
    """The kind's models over the road and at its walls, checked, as GDScript."""
    out = ""
    for what in ("over", "edge"):
        rows = []
        for name, often in kit.get(what, []):
            if name not in faces:
                problems.append("%s: no model called %s in the .glb" % (kind, name))
                continue
            points = [p for face in faces[name] for p in face]
            if what == "over":
                blocked = in_the_way(faces[name], 38.0, -3.0, 30.0)
                if blocked:
                    problems.append("%s: %s is in the way of the road (%s)" % (kind, name, blocked))
            elif min(p[0] for p in points) < -0.05 or max(p[0] for p in points) > 14.5:
                problems.append("%s: %s goes from x %.1f to %.1f" % (kind, name, min(p[0] for p in points), max(p[0] for p in points)))
            rows.append('["%s", %g]' % (name, often))
        if rows:
            out += '"%s": [%s], ' % (what, ", ".join(rows))
        else:
            problems.append("%s: nothing for %s" % (kind, what))
    return out


def color(code):
    return 'Color("%s")' % code.lower().lstrip("#")


def number(value):
    return ("%g" % value) if isinstance(value, (int, float)) else json.dumps(value)


def rgb(values):
    return "Color(%s)" % ", ".join("%g" % v for v in values)


def gd(value):
    """A value from extra.json as GDScript: lists and numbers as they are, hex colours as Color."""
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, str):
        return color(value) if re.fullmatch(r"#[0-9a-fA-F]{6}", value) else json.dumps(value)
    if isinstance(value, list):
        return "[" + ", ".join(gd(v) for v in value) + "]"
    if isinstance(value, dict):
        return "{" + ", ".join("%s: %s" % (json.dumps(k), gd(v)) for k, v in value.items()) + "}"
    return "%g" % value


def put(path, blocks, also=None):
    """Swaps what stands between each pair of marks in a file for the lines given, in order."""
    text = open(path, encoding="utf-8").read()
    parts = text.split(BEGIN)
    assert len(parts) == len(blocks) + 1, (path, len(parts) - 1, "marks")
    out = parts[0]
    for block, rest in zip(blocks, parts[1:]):
        after = rest[rest.index(END):]
        out += BEGIN + "\n" + "".join("\t" + line + "\n" for line in block) + "\t" + after
    if also:
        out, count = re.subn(also[0], lambda m: also[1], out)
        assert count == 1, (path, also[0])
    open(path, "w", encoding="utf-8", newline="\n").write(out)


kinds, looks, lives, marks, falls, sways, problems = [], [], [], [], [], [], []
sky_models = names_in(os.path.join(GAME, "assets", "scenery", "sky.glb")) if os.path.exists(os.path.join(GAME, "assets", "scenery", "sky.glb")) else set()
seen_weather = set(re.findall(r'^\t"(\w+)": \{', open(os.path.join(GAME, "scripts", "weather.gd"), encoding="utf-8").read().split(BEGIN)[0], re.M))
for path in sorted(glob.glob(os.path.join(HERE, "*.json"))):
    kind = os.path.basename(path)[:-5]
    if kind.startswith("_") or kind in ("extra", "sky"):
        continue
    try:
        kit = json.load(open(path, encoding="utf-8"))
    except ValueError as error:
        problems.append("%s: not valid JSON (%s)" % (kind, error))
        continue
    extra = EXTRA.get(kind, {})
    file = kit.get("of", kind)
    glb = os.path.join(GAME, "assets", "scenery", file + ".glb")
    if not os.path.exists(glb):
        problems.append("%s: no assets/scenery/%s.glb" % (kind, file))
        continue
    models = names_in(glb)
    faces = triangles_in(glb)
    own = os.path.join(GAME, "assets", "scenery", kind + ".glb")
    if file != kind and os.path.exists(own):
        models |= names_in(own)
        faces.update(triangles_in(own))
    things = []
    for thing in kit.get("things", []):
        if thing[0] not in models:
            problems.append("%s: no model called %s in the .glb" % (kind, thing[0]))
        elif thing[0] not in extra.get("skip", []) + [row[0] for row in kit.get("over", []) + kit.get("edge", [])] and thing[1] > 0:
            thing[1] = extra.get("per_km", {}).get(thing[0], thing[1])
            things.append("[%s]" % ", ".join(number(v) for v in thing[:5]))
    ground = kit.get("ground", {})
    flags = '"of": "%s", ' % file if file != kind else ""
    if extra.get("plain"):
        flags += '"plain": true, '
    if kit.get("floats"):
        flags += '"floats": true, '
    if all(ground.get(k) for k in ("flat", "steep", "patch")):
        flags += '"ground": [%s, %s, %s], ' % (color(ground["flat"]), color(ground["steep"]), color(ground["patch"]))
    flags += roadside(kind, kit, faces)
    named = extra.get("face", []) + extra.get("wind", []) + [r[0] for r in extra.get("row", [[]])[0]]
    problems += ["%s: extra.json names %s, which is not in the .glb" % (kind, n) for n in named if n not in models]
    if file != kind and os.path.exists(own):
        flags += '"own": true, '
    if kit.get("hang"):
        problems += ["%s: no model called %s in the .glb" % (kind, row[0]) for row in kit["hang"] if row[0] not in models]
        extra["hang"] = [row[:5] for row in kit["hang"] if row[0] in models]
    for key in ("row", "face", "wind", "pond", "groups", "groves", "airless", "sea", "water", "swell", "anywhere", "cave", "hang", "pillars", "steady", "apart"):
        if key in extra:
            flags += '"%s": %s, ' % (key, gd(extra[key]))
    kinds.append('"%s": {"name": %s, %s"things": [' % (kind, json.dumps(kit["name"]), flags))
    for i in range(0, len(things), 4):
        kinds.append("\t" + ", ".join(things[i:i + 4]) + ("]}," if i + 4 >= len(things) else ","))
    look = kit["look"]
    more = ""
    for key in ("thick", "fill", "open", "stars"):
        if key in extra:
            more += ', "%s": %s' % (key, gd(extra[key]))
    sky = [body for body in extra.get("sky", []) if body[0] in sky_models]
    problems += ["%s: no body called %s in sky.glb" % (kind, body[0]) for body in extra.get("sky", []) if body[0] not in sky_models]
    if sky:
        more += ', "sky": %s' % gd(sky)
    looks.append('"%s": {"clear": [%s], "cloudy": [%s], "bright": %g, "low": Vector2(%g, %g), "posts": %s, "bars": %s%s},' % (
        kind, ", ".join(color(c) for c in look["clear"]), ", ".join(color(c) for c in look["cloudy"]),
        extra.get("bright", look["bright"]), look["low"][0], look["low"][1], rgb(look["posts"]), rgb(look["bars"]), more))
    lives.append('"%s": %s,' % (kind, gd(extra.get("life", {}))))
    if kit.get("landmark") in models and kit.get("landmark") not in extra.get("skip", []):
        marks.append('"%s": ["%s", %g],' % (kind, kit["landmark"], extra.get("size", 2.0)))
    sways += [name for name in kit.get("sways", []) if name in models]
    for weather in [kit.get("weather")] + kit.get("more_weather", []):
        if not weather or not weather.get("id") or weather["id"] in seen_weather:
            continue
        seen_weather.add(weather["id"])
        line = '"%s": {"name": %s, ' % (weather["id"], json.dumps(weather.get("name", weather["id"])))
        for key in ("wet", "snow", "heat"):
            if key in weather:
                line += '"%s": %g, ' % (key, weather[key])
        line += '"haze": %g, "sun": %g' % (weather.get("haze", 0.001), weather.get("sun", 0.8))
        fall = weather.get("fall")
        if fall:
            line += ', "fall": {"count": %d, "speed": Vector3(%g, %g, %g), "width": %g, "shutter": %g, "color": %s, "round": %g, "flutter": %g, "shine": %g}' % (
                min(int(fall["count"]), 5000), fall["speed"][0], fall["speed"][1], fall["speed"][2], fall["width"], fall["shutter"],
                rgb(fall["color"]), fall.get("round", 0.0), fall.get("flutter", 0.0), fall.get("shine", 1.0))
        falls.append(line + "},")

put(os.path.join(GAME, "scripts", "scenery.gd"), [kinds, looks], (r"const WORLD_SWAYING: Array\[String\] = \[.*\]", "const WORLD_SWAYING: Array[String] = [%s]" % ", ".join(json.dumps(n) for n in sorted(set(sways)))))
put(os.path.join(GAME, "scripts", "life.gd"), [lives, marks])
put(os.path.join(GAME, "scripts", "weather.gd"), [falls])
# Where the parts of the creatures are joined on.
parts = []
for name in ("giants", "small", "new_worlds"):
    path = os.path.join(HERE, "..", "creatures", name + ".json")
    if os.path.exists(path):
        for model, part in json.load(open(path, encoding="utf-8")).items():
            row = []
            for key, value in part.items():
                if isinstance(value, list):
                    value = "Vector%d(%s)" % (len(value), ", ".join("%g" % v for v in value))
                    row.append('"%s": %s' % (key, value))
                else:
                    row.append('"%s": %s' % (key, repr(float(value))))
            parts.append('"%s": {%s},' % (model, ", ".join(row)))
if parts:
    put(os.path.join(GAME, "scripts", "creatures.gd"), [parts])
print("%d worlds, %d kinds of weather, %d models that sway" % (len(looks), len(falls), len(set(sways))))
for problem in problems:
    print("PROBLEM", problem)
