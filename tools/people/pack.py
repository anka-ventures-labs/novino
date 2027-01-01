"""One shape for the game: a small header and plain numbers, deflated. game/place/people/stock.gd reads it."""
import json
import struct
import zlib
from pathlib import Path

import meshoptimizer
import numpy as np

# Godot's humanoid bones after Rocketbox's names, in the order of the figures of assets/walkers. Bones of the face follow, so that lids, eyes and jaw move.
BODY = {"Pelvis": "Hips", "Spine": "Spine", "Spine1": "Chest", "Spine2": "UpperChest", "Neck": "Neck", "Head": "Head"}
for s, side in (("L", "Left"), ("R", "Right")):
    BODY |= {f"{s} Clavicle": side + "Shoulder", f"{s} UpperArm": side + "UpperArm", f"{s} Forearm": side + "LowerArm", f"{s} Hand": side + "Hand",
             f"{s} Thigh": side + "UpperLeg", f"{s} Calf": side + "LowerLeg", f"{s} Foot": side + "Foot", f"{s} Toe0": side + "Toes"}
    for f, finger in enumerate(("Thumb", "Index", "Middle", "Ring", "Little")):
        for j, part in enumerate(("Metacarpal", "Proximal", "Distal") if f == 0 else ("Proximal", "Intermediate", "Distal")):
            BODY[f"{s} Finger{f}{j if j else ''}"] = side + finger + part


def tangents(at, normal, uv, index):
    a, b, c = (index[:, k] for k in range(3))
    e1, e2 = at[b] - at[a], at[c] - at[a]
    d1, d2 = uv[b] - uv[a], uv[c] - uv[a]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(r) < 1e-12, 0, 1 / np.where(np.abs(r) < 1e-12, 1, r))[:, None]
    # Weighted by area on the sheet's own scale, so slivers do not turn their neighbours.
    size = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True)
    t, v = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) * r, (e2 * d1[:, :1] - e1 * d2[:, :1]) * r
    t, v = (q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-12) * size for q in (t, v))
    tt, vv = np.zeros_like(at), np.zeros_like(at)
    for k in range(3):
        np.add.at(tt, index[:, k], t)
        np.add.at(vv, index[:, k], v)
    side = np.where(np.abs(normal[:, :1]) < 0.9, [[1.0, 0, 0]], [[0, 1.0, 0]])
    tt = np.where(np.linalg.norm(tt, axis=1, keepdims=True) < 1e-9, side, tt)
    tt -= normal * (tt * normal).sum(1, keepdims=True)
    tt /= np.maximum(np.linalg.norm(tt, axis=1, keepdims=True), 1e-12)
    # V runs down the sheet, and the relief is drawn with up as light: the hand is turned for it.
    hand = np.where((np.cross(normal, tt) * vv).sum(1) < 0, 1.0, -1.0)
    return np.concatenate([tt, hand[:, None]], 1)


def coarser(at, index, shares, later=1.0, slack=0.05):
    """The same points with fewer faces, for the engine to choose from by size on screen: [(edge in metres, index)]. The measured fault knows only the shape.
    `later` makes it larger, because a picture slides over an eye or a collar long before its outline moves."""
    out, p, whole = [], at.astype(np.float32), index.astype(np.uint32).ravel()
    for share in shares:
        room = np.zeros(len(whole), np.uint32)
        want = int(len(whole) * share) // 3 * 3
        fault = np.zeros(1, np.float32)
        n = meshoptimizer.simplify(room, whole, p, target_index_count=want, target_error=slack, result_error=fault)
        if n < 30 or (out and n > len(out[-1][1]) * 0.9): break
        out.append((later * float(fault[0]) * float(np.ptp(p, axis=0).max()), room[:n].copy()))
    return out


def fine(v, step):
    """Rounded where nobody sees it, so that it packs well."""
    return np.round(np.asarray(v, float) / step) * step


def zstd(blob):
    """Shapes of a face repeat most of their numbers, and only this finds repeats that lie far apart."""
    try:
        from compression import zstd as z       # Python 3.14
        return z.compress(blob, options={z.CompressionParameter.compression_level: 19, z.CompressionParameter.window_log: 24})
    except ImportError:
        import zstandard
        return zstandard.ZstdCompressor(compression_params=zstandard.ZstdCompressionParameters.from_level(19, window_log=24)).compress(blob)


def save(path, facts, at, normal, uv, index, bones, weights, names, color, uv2=None, tangent=None, lods=(), acts=None):
    """`acts` is what moods.py gives: {name: (where every point is in it, its normals)}."""
    keep = sorted({int(b) for b in np.unique(bones[weights > 0])})
    to = np.zeros(len(names), int)
    to[keep] = np.arange(len(keep))
    order = np.argsort(-weights, 1)[:, :4]
    w = np.take_along_axis(weights, order, 1)
    w = fine(w / w.sum(1, keepdims=True), 1 / 255)
    w[:, 0] += 1 - w.sum(1)
    b = np.where(w > 0, to[np.take_along_axis(bones, order, 1)], 0)
    if tangent is None: tangent = tangents(at, normal, uv, index)
    # Godot takes faces clockwise.
    turned = lambda i: np.asarray(i).reshape(-1, 3)[:, ::-1].astype("<i4").ravel()
    parts = {"at": fine(at, 2 ** -15).astype("<f4"), "normal": fine(normal, 2 ** -9).astype("<f4"), "tangent": fine(tangent, 2 ** -8).astype("<f4"), "uv": fine(uv, 2 ** -14).astype("<f4"),
             "color": fine(np.clip(color, 0, 1), 1 / 255).astype("<f4"), "bones": b.astype("<i4"), "weights": w.astype("<f4"), "index": turned(index)}
    if uv2 is not None: parts["uv2"] = fine(uv2, 2 ** -12).astype("<f4")
    for k, (edge, i) in enumerate(lods): parts[f"lod{k}"] = turned(i)
    for k, (there, way) in enumerate((acts or {}).values()): parts |= {f"act{k}": fine(there, 2 ** -15).astype("<f4"), f"bent{k}": fine(way, 2 ** -7).astype("<f4")}
    if acts: facts = dict(facts, acts=list(acts), packed="zstd")
    elif "shown" in facts: facts = dict(facts, packed="zstd")     # hundreds of thousands of numbers, read while the game runs
    facts = dict(facts, bones=[BODY.get(names[k], names[k]) for k in keep], edges=[round(e, 5) for e, _ in lods], points=len(at), faces=len(np.asarray(index).reshape(-1, 3)), parts={})
    blob, start = b"", 0
    for k, v in parts.items():
        v = v.tobytes()
        facts["parts"][k] = [start, len(v)]
        blob += v
        start += len(v)
    head = json.dumps(facts, separators=(",", ":")).encode()
    packed = zstd(blob) if "packed" in facts else zlib.compress(blob, 9)
    Path(path).write_bytes(struct.pack("<4sII", b"NVC1", len(head), len(blob)) + head + packed)
    return len(packed)
