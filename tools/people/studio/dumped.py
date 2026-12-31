"""Reads what dump.gd.in wrote, and says where each point of a performer lies with a given face."""
import json
import struct
from pathlib import Path

import numpy as np


def unpacked(blob, size):
    # Godot packs with the plain zstd frame.
    try:
        from compression import zstd
        return zstd.decompress(blob)
    except ImportError:
        import zstandard
        return zstandard.ZstdDecompressor().decompress(blob, max_output_size=size)


class Part:
    def __init__(self, row, get):
        self.name, self.surface, self.shown = row["name"], row["surface"], row["shown"]
        self.at, self.normal = get(row["at"], "<f4", 3), get(row["normal"], "<f4", 3)
        # Godot winds clockwise; everything in tools/people the other way.
        self.index = get(row["index"], "<i4", 3)[:, ::-1]
        self.uv = get(row["uv"], "<f4", 2) if "uv" in row else np.zeros((len(self.at), 2))
        self.bones = get(row["bones"], "<i4", -1).reshape(len(self.at), -1) if "bones" in row else None
        self.weights = get(row["weights"], "<f4", -1).reshape(len(self.at), -1) if "weights" in row else None
        self.shapes = {k: (get(v[0], "<i4", -1), get(v[1], "<f4", 3), v[3]) for k, v in row["shapes"].items()}
        self.turned = {k: get(v[2], "<f4", 3) for k, v in row["shapes"].items()}
        self.value = {k: v[3] for k, v in row["shapes"].items()}

    def moved(self, values):
        """The points with these shapes, each on top of what this performer always has."""
        out = self.at.copy()
        for k, v in (self.value | values).items():
            if v and k in self.shapes:
                i, d, _ = self.shapes[k]
                out[i] += d * v
        return out


    def bent(self):
        """The normals of this performer at rest, as the studio smooths them over the folds that its shapes leave in the mesh."""
        out = self.normal.copy()
        for k, v in self.value.items():
            if v and len(self.turned[k]): out[self.shapes[k][0]] += self.turned[k] * v
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


class Performer:
    def __init__(self, path):
        raw = Path(path).read_bytes()
        assert raw[:4] == b"NVS1", path
        n = struct.unpack_from("<I", raw, 4)[0]
        self.facts = json.loads(raw[8:8 + n])
        blob = unpacked(raw[8 + n:], self.facts["size"])
        get = lambda s, kind, wide: (lambda a: a.astype(float if kind == "<f4" else int).reshape(-1, wide) if wide > 0 else a.astype(float if kind == "<f4" else int))(np.frombuffer(blob, kind, s[1] // 4, s[0]))
        self.parts = {(r["name"], r["surface"]): Part(r, get) for r in self.facts["parts"]}
        self.spec, self.id = self.facts["spec"], self.facts["id"]
        # By number of the bind: which of jaw, left eye and right eye it is.
        names = [b[0] for b in self.facts["binds"]]
        self.joint = {names.index(j): k for k, j in enumerate(self.facts["joints"]) if j in names}

    def hinge(self, t):
        """Shapes that the studio adds as the jaw opens, and where jaw and eyes go."""
        rows = self.facts["hinge"]
        x = min(max(t, 0.0), 1.0) * (len(rows) - 1)
        a, b = rows[int(x)], rows[min(int(x) + 1, len(rows) - 1)]
        f = x - int(x)
        values = {k: a["values"].get(k, 0.0) * (1 - f) + b["values"].get(k, 0.0) * f for k in {*a["values"], *b["values"]}}
        # The studio's figure leans its head a little. The hinge at rest says by how much, and that is taken away again.
        at = lambda row: [self._against(m, rows[0]["bones"][0]) for m in row["bones"]]
        return values, np.array(at(a)) * (1 - f) + np.array(at(b)) * f

    @staticmethod
    def _against(m, head):
        turn, off = np.array(m[:9]).reshape(3, 3), np.array(m[9:])
        back = np.array(head[:9]).reshape(3, 3).T
        return np.concatenate([(back @ turn).ravel(), off - np.array(head[9:]) @ back @ turn])

    def where(self, part, values={}, jaw=0.0):
        """Every point of this part, in the studio's own metres, with these shapes and the jaw that far open."""
        added, bones = self.hinge(jaw)
        own = {k.split("/", 1)[1]: v for k, v in added.items() if k.split("/", 1)[0] == part.name}
        p = part.moved({**own, **values})
        if part.bones is None: return p
        out = p.copy()
        for bind, k in self.joint.items():
            w = np.where(part.bones == bind, part.weights, 0).sum(1)
            if not w.any(): continue
            m = bones[k]
            out += w[:, None] * (p @ m[:9].reshape(3, 3) + m[9:] - p)
        return out
