"""Takes the ships that fly along with the transport garage out of what garage_hold.py made and
writes them to assets/scenery/garage_liners.glb.
blender -b --factory-startup -P garage_pack.py -- <the folder with hold.glb>"""
import json, os, struct, sys
import numpy as np
SRC = os.path.join(sys.argv[sys.argv.index("--") + 1], "")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "scenery", "")
TYPES = {5126: np.float32, 5121: np.uint8, 5123: np.uint16, 5125: np.uint32}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def load(file):
    b = open(SRC + file, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    data = b[28 + n:]
    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = TYPES[a["componentType"]]
        k = SIZES[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride", 0) or np.dtype(t).itemsize * k
        raw = np.frombuffer(data, np.uint8)[start:start + stride * a["count"]] if stride != np.dtype(t).itemsize * k else None
        if raw is None:
            arr = np.frombuffer(data, t, a["count"] * k, start).reshape(-1, k)
        else:
            arr = np.stack([np.frombuffer(raw[i * stride:i * stride + np.dtype(t).itemsize * k].tobytes(), t) for i in range(a["count"])])
        if a.get("normalized"):
            arr = arr.astype(np.float32) / np.iinfo(t).max
        return arr
    found = {}
    for m in j["meshes"]:
        parts = []
        for p in m["primitives"]:
            at = p["attributes"]
            cols = [acc(at["POSITION"]), acc(at["NORMAL"]), acc(at["TEXCOORD_0"]), acc(at["COLOR_0"])]
            if cols[3].shape[1] == 3:
                cols[3] = np.hstack([cols[3], np.ones((len(cols[3]), 1), np.float32)])
            idx = acc(p["indices"]).ravel().astype(int) if "indices" in p else np.arange(len(cols[0]))
            parts.append([c[idx] for c in cols])
        found[m["name"]] = [np.concatenate([p[i] for p in parts]) for i in range(4)]
    return found

def save(file, meshes):
    views, accs, blob, out, nodes = [], [], b"", [], []
    def add(arr, ctype, kind, norm=False, bounds=False):
        nonlocal blob
        while len(blob) % 4:
            blob += b"\0"
        raw = arr.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34962})
        blob += raw
        a = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr), "type": kind}
        if norm:
            a["normalized"] = True
        if bounds:
            a["min"] = arr.min(0).tolist(); a["max"] = arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1
    for name, (p, n, u, c) in meshes.items():
        at = {"POSITION": add(p.astype(np.float32), 5126, "VEC3", bounds=True), "NORMAL": add(n.astype(np.float32), 5126, "VEC3"),
              "TEXCOORD_0": add(u.astype(np.float32), 5126, "VEC2"),
              "COLOR_0": add(np.clip(c * 255 + .5, 0, 255).astype(np.uint8), 5121, "VEC4", True)}
        out.append({"name": name, "primitives": [{"attributes": at}]})
        nodes.append({"name": name, "mesh": len(out) - 1})
    while len(blob) % 4:
        blob += b"\0"
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": out, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(OUT + file, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print(file, round((28 + len(t) + len(blob)) / 1e6, 2), "MB", {k: len(v[0]) for k, v in meshes.items()})

hold = load("hold.glb")
save("garage_liners.glb", {k: hold[k] for k in ("liner", "shuttle")})
