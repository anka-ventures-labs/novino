"""Reads back what tools/people/pack.py wrote, heads too."""
import json
import struct
import zlib

import numpy as np

from dumped import unpacked


def read(path):
    raw = path.read_bytes()
    _, n, size = struct.unpack_from("<4sII", raw)
    facts = json.loads(raw[12:12 + n])
    blob = unpacked(raw[12 + n:], size) if facts.get("packed") == "zstd" else zlib.decompress(raw[12 + n:])
    wide = {"at": 3, "normal": 3, "tangent": 4, "uv": 2, "uv2": 2, "color": 4, "bones": 4, "weights": 4, "index": 3}
    out = {k: np.frombuffer(blob, "<i4" if k in ("bones", "index") else "<f4", facts["parts"][k][1] // 4, facts["parts"][k][0]).reshape(-1, w) for k, w in wide.items() if k in facts["parts"]}
    out = {k: v.astype(int if v.dtype.kind == "i" else float) for k, v in out.items()}
    out["index"] = out["index"][:, ::-1]
    return facts, out
