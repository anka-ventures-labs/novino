"""Vehicle files of the engine (.glb.bin) read into numbers, bent, thinned, added to and written again. Needs numpy only, and gives the same bytes on every machine:
all work is done in 64 bits and rounded to a hundredth of a millimetre before it is written.

    car = read("body.glb.bin")                 # {"body_paint": Part, ...} in the order of the file
    bend(car, lambda p: shift)                 # moves every corner by a smooth function of its place and turns its normal as the surface turns
    cut(car, "body_chrome", box)               # takes out the separate pieces of a part that lie wholly in a box
    add(car, "body", "chrome", v, n, f)        # new faces, in a part that is there or in a new one
    write(car, "body.glb.bin")

A part is named <part>_<finish>. Metres, X right, Y up, the nose toward -Z, and faces that turn left seen from outside.
"""
import json
import struct
from fnmatch import fnmatch
from pathlib import Path

import numpy as np

TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Part:
    """`at` has POSITION, NORMAL, perhaps COLOR_0 (r: how open the place is, 0 to 255; a: 0 at a gap between panels) and TEXCOORD_0. `f` has three corners for each face."""
    def __init__(self, at, f): self.at, self.f = at, f

    @property
    def v(self): return self.at["POSITION"]

    @property
    def n(self): return self.at["NORMAL"]


class Car(dict):
    asset = None


def read(path):
    b = Path(path).read_bytes()
    size, = struct.unpack_from("<I", b, 12)
    j = json.loads(b[20:20 + size])
    data = 20 + size + 8

    def get(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        if "byteStride" in v or "sparse" in a: raise ValueError(f"{path}: another layout than the engine writes")
        k = WIDTHS[a["type"]]
        return np.frombuffer(b, TYPES[a["componentType"]], a["count"] * k, data + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)

    out = Car()
    out.asset = j["asset"]
    for node in j["nodes"]:
        if set(node) != {"name", "mesh"}: raise ValueError(f"{path}: {node} has a place of its own")
        one, = j["meshes"][node["mesh"]]["primitives"]
        at = {k: get(i).astype(np.float64) if k != "COLOR_0" else get(i).copy() for k, i in one["attributes"].items()}
        out[node["name"]] = Part(at, get(one["indices"]).reshape(-1, 3).astype(np.int64))
    return out


def write(car, path):
    """One mesh for each part, as the engine's own tool writes them."""
    names = [k for k, p in car.items() if len(p.f)]
    finishes = sorted({k.split("_", 1)[1] for k in names})
    accessors, views, nodes, meshes, blob = [], [], [], [], bytearray()

    def put(a, kind, target, lowest=False):
        raw = a.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        code = {v: k for k, v in TYPES.items()}[a.dtype.type]
        row = {"bufferView": len(views) - 1, "componentType": code, "count": a.size // WIDTHS[kind], "type": kind}
        if code == 5121: row["normalized"] = True
        if lowest: row.update(min=[float(x) for x in a.min(0)], max=[float(x) for x in a.max(0)])
        accessors.append(row)
        blob.extend(raw + b"\0" * (-len(raw) % 4))
        return len(accessors) - 1

    low, high = np.full(3, np.inf), np.full(3, -np.inf)
    for name in names:
        part = tidy(car[name])
        attributes = {}
        for key, a in part.at.items():
            if key == "COLOR_0": attributes[key] = put(a.astype(np.uint8), "VEC4", 34962)
            else: attributes[key] = put((np.round(a, 5 if key == "POSITION" else 4) + 0.0).astype(np.float32), "VEC3" if a.shape[1] == 3 else "VEC2", 34962, key == "POSITION")
        v = part.v
        low, high = np.minimum(low, v.min(0)), np.maximum(high, v.max(0))
        index = put(part.f.ravel().astype(np.uint16 if len(v) < 65536 else np.uint32), "SCALAR", 34963)
        meshes.append({"name": name, "primitives": [{"attributes": attributes, "indices": index, "material": finishes.index(name.split("_", 1)[1])}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1})
    asset = json.loads(json.dumps(car.asset))
    asset["generator"] = "Atum World vehicles, altered for Novino"
    if "box" in asset.get("extras", {}): asset["extras"]["box"] = [[round(float(x), 4) for x in low], [round(float(x), 4) for x in high]]
    head = {"asset": asset, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": [{"name": f} for f in finishes],
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(head, separators=(",", ":"), ensure_ascii=False).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def tidy(part):
    """Only the corners that a face uses."""
    used = np.zeros(len(part.v), bool)
    used[part.f.ravel()] = True
    if used.all(): return part
    to = np.cumsum(used) - 1
    return Part({k: a[used] for k, a in part.at.items()}, to[part.f])


def triangles(car): return sum(len(p.f) for p in car.values())


def unit(a): return a / np.maximum(np.sqrt((a * a).sum(1, keepdims=True)), 1e-12)


def match(car, pattern):
    """The parts that a name such as "body_*" or "body_chrome|name_*" means."""
    return [k for k in car if any(fnmatch(k, one) for one in pattern.split("|"))]


def bend(car, shift, pattern="*"):
    """`shift` takes places (n, 3) and returns how far each goes. It must be smooth: a crack can only come from a jump in it, since two parts that touch ask for the same place."""
    for name in match(car, pattern):
        part = car[name]
        v = part.v
        by = shift(v)
        moved = np.abs(by).max(1) > 1e-9
        h = 1e-4
        slopes = np.stack([(shift(v + e) - shift(v - e)) / (2 * h) for e in np.eye(3) * h], 2)    # [:, i, j]: how the i-th coordinate changes along j
        turned = moved | (np.abs(slopes).max((1, 2)) > 1e-7)
        if not turned.any(): continue
        m = np.eye(3) + slopes[turned]
        # A normal goes with the inverse transposed, which is the matrix of the cofactors but for its length.
        cof = np.stack([np.cross(m[:, 1], m[:, 2]), np.cross(m[:, 2], m[:, 0]), np.cross(m[:, 0], m[:, 1])], 1)
        n = part.n.copy()
        n[turned] = unit((cof * n[turned][:, None, :]).sum(2))
        part.at["NORMAL"] = n
        part.at["POSITION"] = v + by


def pieces(part, near=2e-5):
    """A number for each face: faces that share a corner belong to one piece. Corners at the same place count as one."""
    keys = np.round(part.v / near).astype(np.int64)
    _, at = np.unique(keys, axis=0, return_inverse=True)
    f = at.reshape(-1)[part.f]
    label = np.arange(f.max() + 1 if len(f) else 0)
    while True:
        least = label[f].min(1)
        new = label.copy()
        for k in range(3): np.minimum.at(new, f[:, k], least)
        new = new[new]
        if (new == label).all(): break
        label = new
    _, out = np.unique(label[f[:, 0]], return_inverse=True)
    return out.reshape(-1)


def boxes(part, label=None):
    """Lowest and highest corner of each piece, and how many faces it has."""
    label = pieces(part) if label is None else label
    k = label.max() + 1 if len(label) else 0
    low, high = np.full((k, 3), np.inf), np.full((k, 3), -np.inf)
    v = part.v[part.f]
    np.minimum.at(low, label, v.min(1))
    np.maximum.at(high, label, v.max(1))
    return low, high, np.bincount(label, minlength=k)


def cut(car, pattern, box, when=None):
    """Takes out the pieces that lie wholly in `box` [[x0, y0, z0], [x1, y1, z1]], on both sides if x0 is negative. `when(low, high, faces)` may choose among them. Returns how many faces went."""
    lo, hi = np.asarray(box, float)
    gone = 0
    for name in match(car, pattern):
        part = car[name]
        if not len(part.f): continue
        label = pieces(part)
        low, high, many = boxes(part, label)
        out = ((low >= lo) & (high <= hi)).all(1)
        if when is not None: out &= np.array([bool(when(low[i], high[i], many[i])) for i in range(len(many))], bool)
        keep = ~out[label]
        gone += int((~keep).sum())
        part.f = part.f[keep]
    return gone


def trim(car, pattern, inside):
    """Takes out every face whose middle `inside` (n, 3) -> bool says. Only for what lies hidden behind something else afterwards, since this leaves an open edge."""
    gone = 0
    for name in match(car, pattern):
        part = car[name]
        if not len(part.f): continue
        out = inside(part.v[part.f].mean(1))
        gone += int(out.sum())
        part.f = part.f[~out]
    return gone


def add(car, where, finish, v, n, f, open_=230):
    """New faces of one finish, as <where>_<finish>. `open_`: how much light reaches them, 0 to 255."""
    name = f"{where}_{finish}"
    v, n, f = np.asarray(v, float), unit(np.asarray(n, float)), np.asarray(f, np.int64)
    if name not in car:
        have = next((p for k, p in car.items() if k.startswith(where + "_")), None)
        car[name] = Part({"POSITION": np.zeros((0, 3)), "NORMAL": np.zeros((0, 3)), "COLOR_0": np.zeros((0, 4), np.uint8)}, np.zeros((0, 3), np.int64))
    part = car[name]
    base = len(part.v)
    shade = np.full((len(v), 4), 255, np.uint8)
    shade[:, :3] = np.asarray(open_).reshape(-1, 1) if np.ndim(open_) else open_
    more = {"POSITION": v, "NORMAL": n, "COLOR_0": shade, "TEXCOORD_0": np.zeros((len(v), 2))}
    part.at = {k: np.concatenate([a, more[k].astype(a.dtype)]) for k, a in part.at.items()}
    part.f = np.concatenate([part.f, f + base])


class Skin:
    """Where the outside of a car is, seen along an axis: for laying a badge on it. `side` is "nose", "tail", "left" or "right"."""
    def __init__(self, car, side, box, pattern="*"):
        self.axis, self.sign = {"nose": (2, -1), "tail": (2, 1), "left": (0, -1), "right": (0, 1)}[side]
        self.flat = [i for i in (0, 1, 2) if i != self.axis]
        lo, hi = np.asarray(box, float)
        take, way = [], []
        for name in match(car, pattern):
            part = car[name]
            t = part.v[part.f]
            hit = ((t.max(1) >= lo) & (t.min(1) <= hi)).all(1)
            take.append(t[hit])
            way.append(part.n[part.f][hit])
        self.t, self.n = np.concatenate(take), np.concatenate(way)

    def at(self, p):
        """Places (n, 2) in the other two axes, in their order, to (depth, normal). Where nothing is the depth is not a number."""
        a, b, c = (self.t[:, k][:, self.flat] for k in range(3))
        d = [self.t[:, k, self.axis] for k in range(3)]
        out, ways = np.full(len(p), np.nan), np.zeros((len(p), 3))
        whole = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
        good = np.abs(whole) > 1e-14
        for i, q in enumerate(np.asarray(p, float)):
            u = ((b[:, 0] - q[0]) * (c[:, 1] - q[1]) - (c[:, 0] - q[0]) * (b[:, 1] - q[1]))
            w = ((c[:, 0] - q[0]) * (a[:, 1] - q[1]) - (a[:, 0] - q[0]) * (c[:, 1] - q[1]))
            with np.errstate(all="ignore"): u, w = u / whole, w / whole
            with np.errstate(invalid="ignore"): r = 1 - u - w
            with np.errstate(invalid="ignore"): hit = good & (u >= -1e-9) & (w >= -1e-9) & (r >= -1e-9)
            if not hit.any(): continue
            k = np.flatnonzero(hit)
            depth = u[k] * d[0][k] + w[k] * d[1][k] + r[k] * d[2][k]
            best = k[np.argmax(depth * self.sign)]
            out[i] = (depth * self.sign).max() * self.sign
            ways[i] = u[best] * self.n[best, 0] + w[best] * self.n[best, 1] + r[best] * self.n[best, 2]
        return out, unit(ways)
