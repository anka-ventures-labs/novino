"""Puts the head of a private performer on the skeleton of this game, with the shapes that its moods, blinks and syllables need.

    python3 tools/people/studio/fit.py /Volumes/NovinoBuild/cast32 linh p078 ...      a role stands for its performers; none means everybody
    python3 tools/people/studio/fit.py /Volumes/NovinoBuild/cast32 --hair linh ...        only the hair, on the head that is there
    python3 tools/people/studio/fit.py /Volumes/NovinoBuild/cast32 --face linh ...        only the pictures of the face

It reads WORK/dump (dump.gd.in) and the pictures of the restored studio, and writes WORK/novino/p078/... in the format of tools/people/pack.py. Nothing it
writes may lie in this repository. Head size and place are those of Veil's tools/workshop/cast32/fit.gd.in, same owner, whose figure has the same head bone.
Everything here goes by the studio's own metres until `placed`."""
import io
import json
import os
import re
import struct
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE), str(HERE.parent)]
import ctypes

import groom

import meshoptimizer
from meshoptimizer import simplifier
from dumped import Performer
from out import curvature, normals, open_sky
from pack import coarser, save
from strands import opened

# The Python side of meshoptimizer declares this one with an argument too few.
simplifier.lib.meshopt_simplifyWithAttributes.argtypes = [ctypes.POINTER(ctypes.c_uint)] * 2 + [ctypes.c_size_t, ctypes.POINTER(ctypes.c_float), ctypes.c_size_t, ctypes.c_size_t, ctypes.POINTER(ctypes.c_float), ctypes.c_size_t, ctypes.POINTER(ctypes.c_float),
                                                                 ctypes.c_size_t, ctypes.POINTER(ctypes.c_ubyte), ctypes.c_size_t, ctypes.c_float, ctypes.c_uint, ctypes.POINTER(ctypes.c_float)]
simplifier.lib.meshopt_simplifyWithAttributes.restype = ctypes.c_size_t

ART = ROOT / "game/assets/cast"
SIZE, OFFSET = np.array([1.036, 1.035, 1.01]), np.array([0, 0.0478, 0.019])
SHIFT = {"m": np.zeros(3), "f": np.array([0, 1.522379 - 1.587057, -0.056141 - 0.008143])}
SKIN, PLAIN, EYE, MOUTH, TONGUE, TOOTH, RIM = range(7)
BONES = ["UpperChest", "Neck", "Head", "LEye", "REye", "LeftShoulder", "RightShoulder"]
SIDES = ("L", "R")
both = lambda name, v: {f"{name}.{s}": v for s in SIDES}
# What the face does for each shape that life.gd mixes: shapes of the studio, and `jaw` for how far its hinge opens. With `side` only that half of the face does it: the
# studio's own one-sided pull folds the corner of the mouth over. L is the person's own left, +X.
ACTS = {
    "open": {"jaw": 1.70, "Lower lip drop": 0.45, "Upper lip lift": 0.22},
    "oh": {"jaw": 0.90, "Lip purse": 0.50, "Funnel": 0.70},
    "eh": {"jaw": 0.38, "Lower lip drop": 0.50, "Upper lip lift": 0.30} | both("Stretch", 0.40),
    "ff": {"jaw": 0.05, "Lower roll": 0.75, "Upper lip lift": 0.35},
    "shut": {"Lip press": 0.70, "Upper roll": 0.25, "Lower roll": 0.25},
    "frown": both("Brow pinch", 0.95),
    "inner": {"Brow centre": 0.95},
    "outer_l": {"Brow outer.L": 0.95},
    "outer_r": {"Brow outer.R": 0.95},
    "squint": both("Squint", 0.85) | both("Cheek lift", 0.45),
    "sneer": both("Sneer", 0.90),
    "smile_l": {"side": 1, "Smile": 0.90, "Cheek lift.L": 0.35},
    "smile_r": {"side": -1, "Smile": 0.90, "Cheek lift.R": 0.35},
    "grin": {"jaw": 0.10, "Smile": 0.25, "Upper lip lift": 0.50, "Lower lip drop": 0.35} | both("Stretch", 0.30) | both("Cheek lift", 0.30),
    "sad": both("Frown", 0.80) | {"Chin raise": 0.30},
    "teeth": {"jaw": 0.18, "Upper lip lift": 0.45, "Lower lip drop": 0.55} | both("Stretch", 0.55),
    "press": {"Lip press": 0.95},
    "lid_half": both("Blink", 0.5),
    "lid": both("Blink", 1.0),
    "wide": both("Blink", -0.32)}


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def placed(p, sex): return p * SIZE + OFFSET + SHIFT[sex]


def values_for(part, act):
    """The act in the words of this part. The rims of the lids and the lashes call a blink `Close`."""
    said = {k: v for k, v in ACTS[act].items() if k not in ("jaw", "side")} if act else {}
    side = part.name[-1] if part.name[-2:] in ("_L", "_R") else ""
    if side and "Close" in part.shapes: said["Close"] = said.get("Blink." + side, 0.0)
    if side and "Lift" in part.shapes: said["Lift"] = 0.45 * said.get("Squint." + side, 0.0) + 0.3 * said.get("Cheek lift." + side, 0.0)
    return said


def went(who, part, act, sex):
    jaw = ACTS[act].get("jaw", 0.0) if act else 0.0
    out = who.where(part, values_for(part, act), min(jaw, 1.0))
    # Their hinge ends at half of what our words expect. The rest of the way goes on in the same direction.
    if jaw > 1: out = out + (who.where(part, {}, 1.0) - who.where(part)) * (jaw - 1)
    if act and "side" in ACTS[act]:
        rest = who.where(part)
        out = rest + (out - rest) * step(rest[:, 0] * ACTS[act]["side"], -0.012, 0.012)[:, None]
    return placed(out, sex)


def ball(p):
    """Middle and radius of the sphere through these points."""
    m = p.mean(0)
    q = p - m
    k = np.linalg.lstsq(np.c_[2 * q, np.ones(len(q))], (q ** 2).sum(1), rcond=None)[0]
    return m + k[:3], float(np.sqrt(k[3] + (k[:3] ** 2).sum()))


def hairline(p, hair):
    """Millimetres above the line where hair begins, and how dark the roots are there, from the studio's own hair25/scalp.gdshaderinc. `p` in the studio's
    metres, `hair` is what the studio tells that shader for this performer."""
    q = p * 1000 - [0, 1600, 0]
    turn = np.degrees(np.arctan2(q[:, 0] * 1.43, q[:, 2] - 4))
    a = np.abs(turn)
    back, fade, phase, _ = hair["roots"]["m25"]
    s = lambda lo, hi: step(a, lo, hi)
    line = 47 + 5.2 * s(3, 26) + back * (0.54 + 0.58 * s(9, 36)) - 7 * s(34, 50) - 7.3 * s(48, 53) - (28 + 1.12 * back) * s(50, 66) - 12 * s(61, 71) - 29 * s(70, 80) + 23 * s(79, 88)
    line += -4 * s(94, 109) - 43 * s(109, 125) - 15 * s(121, 146) - 5 * s(148, 177)
    line += 1.67 * np.sin(turn * 0.272 + phase) + 1.57 * np.cos(turn * 0.11 - phase) + 0.92 * np.sin(turn * 0.655 + phase * 0.365)
    return q[:, 1] - line, hair["roots"]["hair_root25"][3] * (1 - fade * step(a, 35, 68) * (1 - 0.19 - 0.81 * step(q[:, 1], 6, 58)))


def public(sex):
    """Our own neck, that every collar was cut round."""
    from packed import read
    f, a = read(ART / ("player.cast.bin" if sex == "m" else "linh.cast.bin"))
    return f, a


def nearby(at, to, values, near=4):
    d, i = cKDTree(at).query(to, near)
    w = 1 / (d + 1e-4)
    return np.einsum("nk,nk...->n...", w / w.sum(1, keepdims=True), values[i])


class Mesh:
    """Parts of a head, joined. Every part brings all acts."""

    def __init__(self): self.rows = []

    def add(self, at, index, kind, uv, joint, weight, acts, normal=None, turned=None, scalp=0.0, eye=0.0, mouth=0.0):
        n = len(at)
        normal = normals(at, index) if normal is None else normal
        if turned is None:
            turned = {k: normal if np.abs(v - at).max() < 1e-6 else unit(normal + normals(v, index) - normals(at, index)) for k, v in acts.items()}
        one = lambda v: np.broadcast_to(np.asarray(v, float), (n,))
        self.rows.append(dict(at=at, index=index, kind=one(kind), uv=uv, joint=joint, weight=weight, acts=acts, normal=normal, turned=turned, scalp=one(scalp), eye=one(eye), mouth=one(mouth)))

    def joined(self):
        rows, before = self.rows, np.cumsum([0] + [len(r["at"]) for r in self.rows])
        out = {k: np.concatenate([r[k] for r in rows]) for k in ("at", "kind", "uv", "joint", "weight", "normal", "scalp", "eye", "mouth")}
        out["index"] = np.concatenate([r["index"] + b for r, b in zip(rows, before)])
        for k in ("acts", "turned"): out[k] = {a: np.concatenate([r[k][a] for r in rows]) for a in ACTS}
        return out


def thinned(at, index, share, attributes=None, weights=None, lock=None, fault=0.02):
    """Fewer faces, and only the points that they use: (numbers of the points kept, faces)."""
    room = np.zeros(index.size, np.uint32)
    a = np.zeros((len(at), 1), np.float32) if attributes is None else attributes.astype(np.float32)
    w = np.ones(a.shape[1], np.float32) * (0 if attributes is None else 1) if weights is None else np.asarray(weights, np.float32)
    n = meshoptimizer.simplify_with_attributes(room, index.astype(np.uint32).ravel(), np.ascontiguousarray(at, np.float32), np.ascontiguousarray(a), w,
                                               vertex_lock=lock, target_index_count=int(index.size * share) // 3 * 3, target_error=fault)
    keep, new = np.unique(room[:n].astype(int), return_inverse=True)
    return keep, new.reshape(-1, 3)


# In every photograph hair hung or was held back before the ears, and its shade is left there as streaks from temple to jaw, at the same place on each sheet. The cheek goes on there instead.
LOCKS = [{"at": [(0.03, 0.22), (0.13, 0.22), (0.165, 0.30), (0.178, 0.42), (0.178, 0.50), (0.03, 0.50)], "from": [0.15, 0.30]},
         {"at": [(0.03, 0.50), (0.178, 0.50), (0.178, 0.60), (0.150, 0.72), (0.09, 0.78), (0.03, 0.78)], "from": [0.15, 0.0]}]
LOCKS += [{"at": [(1 - x, y) for x, y in lock["at"]], "from": [-lock["from"][0], lock["from"][1]]} for lock in LOCKS]


def mended(a, spots):
    """Takes what the camera saw and does not belong to the face, such as a loose lock on the forehead, out of a picture. Each spot has an outline `at` and,
    both in shares of the picture, how far off (`from`) the fine grain comes from. Without `from` the other half of the face takes its place."""
    size = np.array(a.shape[1::-1])
    for spot in spots:
        mask = Image.new("L", tuple(int(v) for v in size))
        ImageDraw.Draw(mask).polygon([tuple(p * size) for p in np.array(spot["at"], float)], fill=255)
        hard = np.asarray(mask) > 0
        soft = np.clip(gaussian_filter(hard.astype(float), size[0] * 0.006) * 2, 0, 1)[..., None]
        if "from" in spot:
            # The large tones are those round the spot, spread into it from coarse to fine.
            at = np.array(spot["at"], float)
            (x0, y0), (x1, y1) = (np.clip(at.min(0) - 0.12, 0, 1) * size).astype(int), (np.clip(at.max(0) + 0.12, 0, 1) * size).astype(int)
            low, hard = a[y0:y1, x0:x1].copy(), hard[y0:y1, x0:x1]
            for wide in (0.05, 0.025, 0.012, 0.006, 0.004):
                for _ in range(12 if wide < 0.05 else 1):
                    near = ~hard if wide == 0.05 else np.ones_like(hard)
                    weight = gaussian_filter(near.astype(float), size[0] * wide)[..., None] + 1e-6
                    low[hard] = (gaussian_filter(low * near[..., None], (size[0] * wide,) * 2 + (0,)) / weight)[hard]
            grain = a - gaussian_filter(a, (size[0] * 0.006,) * 2 + (0,))
            # A mole stays where it is.
            most = np.quantile(np.abs(grain), 0.96, axis=(0, 1))
            grain = np.clip(grain, -most, most)
            x, y = (np.array(spot["from"]) * size).astype(int)
            new = np.roll(grain, (-y, -x), (0, 1))
            new[y0:y1, x0:x1] += low
        else: new = a[:, ::-1]
        a = a * (1 - soft) + new * soft
    return a


def picture(app, who, metres, spots=()):
    """Colour with the depth of folds in alpha, and a relief: slope in R and G, gloss in B. `metres` is how long a unit of the sheet is across and down."""
    raw = (app / f"dermis25/{who.id}.skin").read_bytes()
    kind, w, h, n, _ = struct.unpack("<5I", raw[:20])
    assert kind == 26, "an older sheet: " + who.id
    colour = np.asarray(Image.open(io.BytesIO(raw[20:20 + n])).convert("RGB")).astype(float) * who.facts["gain"]
    rest = np.frombuffer(zlib.decompress(raw[20 + n:]), np.uint8).reshape(h // 2, w // 2, 4).astype(float) / 255
    colour = mended(colour, spots)
    gloss, height, access, cavity = mended(rest, spots).transpose(2, 0, 1)
    fold = np.clip(0.48 * cavity + 0.22 * access, 0, 0.62)
    high = 0.000047 * 1.47 * (height - 0.5) - 0.000147 * fold
    dy, dx = np.gradient(high)
    # Where the photograph ends the sheet goes on in one plain colour, and the relief must have died away before that.
    small = colour[::2, ::2]
    seen = gaussian_filter((np.abs(gaussian_filter(small, (3, 3, 0)) - np.array(who.facts["colour"]) * who.facts["gain"]).max(2) > 2.5).astype(float), 10)
    fade = step(seen, 0.55, 0.98)
    dx, dy = dx * fade, dy * fade
    # V runs down the sheet and the relief is drawn with up as light, as in tools/people/faces.py.
    nx, ny = -dx * high.shape[1] / metres[0], dy * high.shape[0] / metres[1]
    # Five times as steep as it is, or eight bits would not hold it. studio_skin.gdshader takes that back.
    relief = np.stack([np.clip(nx * 2.5 + 0.5, 0, 1), np.clip(ny * 2.5 + 0.5, 0, 1), gloss], -1)
    big = np.asarray(Image.fromarray((fold * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC))
    return np.dstack([np.clip(colour, 0, 255), 255 - big]).astype(np.uint8), np.clip(relief * 255 + 0.5, 0, 255).astype(np.uint8)


def head(who, app, hair):
    """Face, ears, neck, eyes and mouth as one mesh, and what the hair has to know of them."""
    sex = who.spec["sex"][0]
    m = Mesh()
    f, own = public(sex)
    names = f["bones"]
    # Weights of our neck by place. Jaw, lids and eyes are the head's here.
    share = np.zeros((len(own["at"]), len(BONES)))
    for k, bone in enumerate(names):
        share[:, BONES.index(bone if bone in BONES and "Eye" not in bone else "Head")] += np.where(own["bones"] == k, own["weights"], 0).sum(1)
    face = who.parts[("Head", 0)]
    rest = went(who, face, "", sex)
    necks = own["at"][:, 1] < {"m": 1.60, "f": 1.535}[sex]
    tube_at, tube_share = own["at"][necks], share[necks]

    def weights(at):
        w = nearby(tube_at, at, tube_share)
        up = step(at[:, 1], *{"m": (1.565, 1.615), "f": (1.50, 1.55)}[sex])[:, None]
        w = w * (1 - up) + np.eye(len(BONES))[2] * up
        order = np.argsort(-w, 1)[:, :4]
        return order, np.take_along_axis(w, order, 1)

    # The face with everything it can do, first with all its points, then with those that matter.
    acts = {a: went(who, face, a, sex) for a in ACTS}
    eyes = {}
    for side in SIDES:
        white = went(who, who.parts[(f"Sclera_{side}", 0)], "", sex)
        iris = went(who, who.parts[(f"Iris_{side}", 0)], "", sex)
        middle, radius = ball(white[white[:, 2] > np.quantile(white[:, 2], 0.35)])
        eyes[side] = dict(middle=middle, radius=radius, look=unit((iris.min(0) + iris.max(0)) / 2 - middle), off=np.abs(np.linalg.norm(white - middle, axis=1) - radius))
    # A lid slides on the ball. Half way it is not on the straight line between open and shut.
    for side, s in (("L", 1), ("R", -1)):
        c, r = eyes[side]["middle"], eyes[side]["radius"]
        go = np.linalg.norm(acts["lid"] - rest, axis=1)
        on = (go > 2e-4) & (rest[:, 0] * s > 0)
        a, b = rest[on] - c, acts["lid"][on] - c
        la, lb = np.linalg.norm(a, axis=1), np.linalg.norm(b, axis=1)
        mid = unit(unit(a) + unit(b)) * ((la + lb) / 2)[:, None]
        acts["lid_half"][on] = c + mid
        # Nor does it go into it.
        for k in ("lid_half", "lid", "wide", "squint"):
            q = acts[k][on] - c
            d = np.linalg.norm(q, axis=1)
            least = np.minimum(r + 0.0004, np.linalg.norm(rest[on] - c, axis=1))
            near = (d < r * 1.6) & (q[:, 2] > 0)
            acts[k][on] += np.where(near, np.maximum(least / np.maximum(d, 1e-6), 1) - 1, 0)[:, None] * q
    whole, plain = unit(face.bent() / SIZE), normals(rest, face.index)
    turned = {k: whole if np.abs(v - rest).max() < 1e-6 else unit(whole + (normals(v, face.index) - plain) * (np.linalg.norm(v - rest, axis=1) > 1e-6)[:, None]) for k, v in acts.items()}
    moving = np.stack([np.linalg.norm(acts[k] - rest, axis=1) for k in ("open", "smile_l", "smile_r", "lid", "oh", "inner")], 1)
    keep, index = thinned(rest, face.index, 0.24, np.concatenate([whole * 0.35, face.uv * 0.5, moving * 12, np.clip(hairline(who.where(face), hair)[0] / 24, -0.5, 0.5)[:, None] * 0.6], 1), np.full(12, 1.0), None)
    uv = face.uv.copy()
    scalp, dark = hairline(who.where(face), hair)
    joint, weight = weights(rest[keep])
    m.add(rest[keep], index, SKIN, uv[keep], joint, weight, {k: v[keep] for k, v in acts.items()}, whole[keep], {k: v[keep] for k, v in turned.items()}, scalp=np.clip(scalp[keep] / 24 + 0.5, 0, 1), eye=dark[keep])
    # Ears.
    for side in SIDES:
        part = who.parts[(f"Pinna_{side}", 0)]
        at = went(who, part, "", sex)
        keep, index = thinned(at, part.index, 0.20, normals(at, part.index) * 0.35)
        j, w = np.full((len(keep), 4), 2), np.eye(1, 4).repeat(len(keep), 0)
        m.add(at[keep], index, PLAIN, around(at[keep]) + [4, 0], j, w, {k: at[keep] for k in ACTS}, normals(at, part.index)[keep])
    # The neck: the studio's above, ours below.
    body = who.parts[("Body", 0)]
    at = placed(who.where(body), sex)
    low = own["at"][:, 1].min() - 0.004
    on = (np.abs(body.at[:, 0]) < 0.115) & (at[:, 1] > low)
    index = body.index[on[body.index].all(1)]
    keep, index = np.unique(index, return_inverse=True)
    at, index = at[keep], index.reshape(-1, 3)
    at, inside = necked(at, tube_at, own, sex)
    index = index[inside[index].all(1)]
    # What lies deep under the face is never seen, and would only shade it.
    d, i = cKDTree(rest).query(at)
    under = (d < 0.03) & (((at - rest[i]) * whole[i]).sum(1) < -0.005)
    index = index[~under[index].all(1)]
    keep, index = np.unique(index, return_inverse=True)
    at, index = at[keep], index.reshape(-1, 3)
    # Our own from where the two are one, for it ends exactly where every garment expects it.
    end = {"m": 1.562, "f": 1.500}[sex]
    ours = own["index"][(own["at"][own["index"]][..., 1] < end).all(1)]
    keep, ours = np.unique(ours, return_inverse=True)
    before = len(at)
    # A millimetre deeper, except where it meets the clothes, so that the two do not show in turns.
    sunk = own["at"][keep] - own["normal"][keep] * 0.0011 * step(own["at"][keep][:, 1:2], *{"m": (1.505, 1.53), "f": (1.43, 1.455)}[sex])
    at, index = np.concatenate([at, sunk]), np.concatenate([index, ours.reshape(-1, 3) + before])
    j, w = weights(at)
    n = normals(at, index)
    n[before:] = own["normal"][keep]
    # And the light goes over smoothly from one to the other.
    n = unit(n + (nearby(own["at"][keep], at, own["normal"][keep]) - n) * step(at[:, 1], end + 0.01, end - 0.01)[:, None])
    # What the jaw does under the chin goes on into the throat and dies away there.
    d, i = cKDTree(rest).query(at, 4)
    pull = 1 / (d + 1e-4)
    pull = pull / pull.sum(1, keepdims=True) * step(d.min(1), 0.028, 0.004)[:, None]
    sway = {k: at + np.einsum("nk,nkc->nc", pull, (v - rest)[i]) for k, v in acts.items()}
    # At the seam both sides take the light alike, but not under the jaw, whose skin looks down.
    seam = (step(d.min(1), 0.010, 0.0) * step(whole[i[:, 0], 1], -0.45, -0.10))[:, None]
    n = unit(n * (1 - seam) + whole[i[:, 0]] * seam)
    m.add(at, index, PLAIN, around(at), j, w, sway, n)
    fillet = filleted(m.rows[0], m.rows[-1], eyes["L"]["middle"][2])
    # Eyes: balls of our own, so that they turn in their place and are drawn like everybody's.
    for side in SIDES:
        eye = eyes[side]
        at, index, uv = globe(eye["middle"], eye["radius"], eye["look"])
        rim = went(who, who.parts[(f"Lid lower_{side}", 0)], "", sex)
        front = rim[np.argsort(np.linalg.norm(rim - eye["middle"], axis=1))[:len(rim) // 2]]
        order = np.argsort(front[:, 0])
        height = (at[:, 1] - np.interp(at[:, 0], front[order, 0], gaussian_filter(front[order, 1], 9))) * 1000
        j, w = np.full((len(at), 4), BONES.index(side + "Eye")), np.eye(1, 4).repeat(len(at), 0)
        eye["low"] = np.where(at[:, 2] > eye["middle"][2], height, 8)
        m.add(at, index, EYE, uv, j, w, {k: at for k in ACTS}, unit(at - eye["middle"]), eye=1.0)
    # What is wet and what is hard.
    for (name, surface), part in who.parts.items():
        kind = RIM if name.startswith(("Lid", "Tear")) else MOUTH if name == "Vestibule" else TONGUE if name == "Tongue" else TOOTH if name.startswith("Incisor") else None
        if kind is None or not len(part.index): continue
        if kind == TOOTH and surface: kind = MOUTH
        at = went(who, part, "", sex)
        n = normals(at, part.index)
        keep, index = thinned(at, part.index, {RIM: 0.25, MOUTH: 0.16, TONGUE: 0.2, TOOTH: 0.10}[kind], n * 0.2, fault=0.05)
        if len(index) < 4: continue
        j, w = np.full((len(keep), 4), 2), np.eye(1, 4).repeat(len(keep), 0)
        moved = {a: went(who, part, a, sex)[keep] for a in ACTS}
        m.add(at[keep], index, kind, around(at[keep]) + [4, 0], j, w, moved, n[keep], mouth=float(kind in (MOUTH, TONGUE, TOOTH)))
    out = m.joined()
    # The inside of the lips has no picture. The studio lays it at this corner of the sheet, and it is as red as the rest of the mouth.
    lining = (out["kind"] == SKIN) & (out["uv"][:, 0] > 1.895) & (out["uv"][:, 1] > 0.985)
    out["kind"] = np.where(lining, MOUTH, out["kind"])
    out["mouth"] = np.where(lining, 1.0, out["mouth"])
    out["eyes"] = eyes
    lit = open_sky(out["at"], out["normal"], [(out["at"], out["index"])], rays=64, reach=0.10, cell=0.0022, bias=0.004)
    # What lies tucked under the jaw is quite dark, and that would run out along every edge that comes up from there. It takes the light of the open skin next to it.
    p, kind = out["at"], out["kind"]
    face_at = np.flatnonzero(kind == SKIN)
    neck = np.flatnonzero((kind == PLAIN) & (p[:, 1] < {"m": 1.67, "f": 1.61}[sex]) & (np.linalg.norm(p[:, [0, 2]] - [0, eyes["L"]["middle"][2] - 0.09], axis=1) < 0.075))
    d, i = cKDTree(p[face_at]).query(p[neck])
    hidden = (((p[neck] - p[face_at][i]) * out["normal"][face_at][i]).sum(1) < 0.0005) & (d < 0.03)
    if (~hidden).sum() > 50:
        open_ = neck[~hidden]
        d, i = cKDTree(p[open_]).query(p[neck], 24)
        w = np.exp(-(d / 0.010) ** 2) + 1e-6
        lit[neck] = np.maximum((w * lit[open_][i]).sum(1) / w.sum(1), 0.30)
    # Along the fillet both take the same light.
    first = [0, sum(len(r["at"]) for r in m.rows[:3])]
    on = np.concatenate([np.flatnonzero(h > 0) + b for h, b in zip(fillet, first)])
    much = np.concatenate([h[h > 0] for h in fillet])
    if len(on):
        d, i = cKDTree(p[on]).query(p[on], 32)
        w = np.exp(-(d / 0.008) ** 2) * np.clip(lit[on][i], 0.02, 1)       # what is buried in the other counts for little
        lit[on] += ((w * lit[on][i]).sum(1) / w.sum(1) - lit[on]) * step(much, 0.0, 0.6)
    out["sky"] = np.clip(lit, 0, 1)
    out["bend"] = np.clip(curvature(out["at"], out["normal"], out["index"]) / 200, 0, 1)
    k = 0
    for side in SIDES:
        n = len(eyes[side]["low"])
        on = np.flatnonzero(out["kind"] == EYE)[k:k + n]
        out["bend"][on] = np.clip(eyes[side]["low"] / 8, 0, 1)
        k += n
    return out


def filleted(skull, neck, eye, wide=0.016):
    """Behind the ears the neck only stands in the skull, and where the two cross a ring would run round the nape. Both give way toward each other there, as
    a sculptor would fill it: each point goes out by how near the other surface is, and its light turns to that of the other. Returns where, from 0 to 1."""
    old = [(r["at"].copy(), r["normal"].copy(), r["index"]) for r in (skull, neck)]
    out = []
    for row, (at, normal, index) in ((skull, old[1]), (neck, old[0])):
        used = np.unique(index)
        d, i = cKDTree(at[used]).query(row["at"], 6)
        w = 1 / (d + 1e-3)
        w = (w / w.sum(1, keepdims=True))[..., None]
        near, turn = (at[used][i] * w).sum(1), unit((normal[used][i] * w).sum(1))
        far = np.abs(((row["at"] - near) * turn).sum(1))
        far = np.maximum(far, np.sqrt(np.maximum(d[:, 0] ** 2 - far ** 2, 0)) - 0.006)
        h = np.clip(1 - far / wide, 0, 1) * step(row["at"][:, 2], eye - 0.055, eye - 0.085)
        both = unit(row["normal"] * (1 - h / 2)[:, None] + turn * (h / 2)[:, None])
        push = both * (h * h * wide / 4)[:, None]
        for k in ACTS:
            row["acts"][k] = row["acts"][k] + push
            row["turned"][k] = unit(row["turned"][k] + both - row["normal"])
        row["at"], row["normal"] = row["at"] + push, both
        out.append(h)
    return out


def around(at):
    """A sheet in metres for what has no picture: round the neck and down, beside the picture of the face. One unit is 0.30 m."""
    return np.stack([2.5 + np.arctan2(at[:, 0], at[:, 2]) * 0.06 / 0.30, -at[:, 1] / 0.30 + 6], 1)


def necked(at, tube, own, sex):
    """The throat of the performer goes over into our own, by angle and height, and ends where ours ends."""
    high, low = {"m": (1.602, 1.545), "f": (1.527, 1.483)}[sex]
    # The axis leans forward as ours does.
    lean = lambda y: np.interp(y, {"m": [1.43, 1.585], "f": [1.365, 1.52]}[sex], {"m": [0.010, 0.004], "f": [-0.050, -0.048]}[sex])
    polar = lambda p: (np.arctan2(p[:, 0], p[:, 2] - lean(p[:, 1])), p[:, 1], np.hypot(p[:, 0], p[:, 2] - lean(p[:, 1])))
    # Our neck as many points on its surface, for its own lie far apart.
    t = own["at"][own["index"][(own["at"][own["index"]][..., 1] < high + 0.02).all(1)]]
    rng = np.random.default_rng(5)
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    many = np.einsum("nk,nkc->nc", rng.dirichlet([1, 1, 1], 60000), t[rng.choice(len(t), 60000, p=area / area.sum())])
    a, y, r = polar(many)
    # The chin and the mouth are no neck.
    neck = (r < 0.085) & ~((np.abs(a) < 1.2) & (y > high - 0.02))
    a, y, r = a[neck], y[neck], r[neck]
    ring = lambda a, y: np.stack([np.sin(a) * 0.065, np.cos(a) * 0.065, y], 1)
    pa, py, pr = polar(at)
    d, i = cKDTree(ring(a, y)).query(ring(pa, py), 24)
    w = 1 / (d + 2e-3)
    ours = (w * r[i]).sum(1) / w.sum(1)
    down = step(py, high, low)
    # Nor does it bulge over the collar on the way there.
    new = np.minimum(pr, ours + 0.004 + 0.035 * (1 - down)) * (1 - down) + (ours + 0.0002) * down
    out = np.stack([np.sin(pa) * new, py, lean(py) + np.cos(pa) * new], 1)
    # Ours reaches lower in front than behind, just as far as collars hide it.
    turn = np.linspace(-np.pi, np.pi, 73)
    floor = np.array([y[np.argsort(np.abs(np.angle(np.exp(1j * (a - t)))))[:400]].min() for t in turn])
    return out, (py > np.interp(pa, turn, floor) - 0.003) & (pr < 0.125)


def globe(middle, radius, look, rings=14, spokes=28):
    """The front of a ball round `look`, with the sheet of the public cast's eyes: 0.30 m to a unit, the middle of the iris at (0.5, 0.5)."""
    side = unit(np.cross([0, 1.0, 0], look))
    up = np.cross(look, side)
    t = np.r_[0, np.linspace(0.10, 2.0, rings)]
    pts, uv = [middle + look * radius], [[0.5, 0.5]]
    for a in t[1:]:
        for b in np.arange(spokes) / spokes * 2 * np.pi:
            # The cornea stands out a little.
            r = radius + 0.0006 * (1 - step(a, 0.18, 0.46))
            pts.append(middle + r * (look * np.cos(a) + (side * np.cos(b) + up * np.sin(b)) * np.sin(a)))
            uv.append([0.5 + np.cos(b) * a * radius / 0.30, 0.5 - np.sin(b) * a * radius / 0.30])
    index = [[0, 1 + k, 1 + (k + 1) % spokes] for k in range(spokes)]
    for q in range(rings - 1):
        for k in range(spokes):
            a, b = 1 + q * spokes + k, 1 + q * spokes + (k + 1) % spokes
            index += [[a, a + spokes, b + spokes], [a, b + spokes, b]]
    pts = np.array(pts)
    pts[0] += look * 0.0006
    return pts, np.array(index), np.array(uv)


def fibres(who, label, steps, act, sex):
    """The middles of the hairs of a brow or of a row of lashes: (hairs, steps, 3)."""
    return went(who, who.parts[(label, 0)], act, sex).reshape(-1, steps, 3, 3).mean(2)


def pack(work, id):
    app = work / "studio/restored/v34/app"
    who = Performer(work / f"dump/{id}.studio")
    # What was settled by eye for one performer lies beside the packs, for it says what they look like.
    looks = work / "novino/looks.json"
    said = json.loads(looks.read_text()).get(id, {}) if looks.is_file() else {}
    sex, spec = who.spec["sex"][0], who.spec
    hair, _ = opened(work / f"dump/{id}.hair")
    a = head(who, app, hair)
    skin = a["kind"] == SKIN
    folder = work / "novino" / id
    metres = photograph(app, who, said, folder)
    tone = np.clip(np.array(who.facts["colour"]) * who.facts["gain"], 0, 255)
    dye = np.array(who.facts["dye"] or [70, 48, 34]) / 255
    line = lambda c: [round(float(v), 5) for v in np.where(np.asarray(c) <= 0.04045, np.asarray(c) / 12.92, ((np.asarray(c) + 0.055) / 1.055) ** 2.4)]
    rgb = lambda h: np.array([int(h[k:k + 2], 16) for k in (0, 2, 4)]) / 255
    own = rgb(spec["hair"])
    # Grey is white hair among dark: the studio gives the mean of both.
    light = own @ [0.3, 0.59, 0.11]
    grey = said.get("grey", float(np.clip((light - 0.22) / 0.32, 0, 1)) if spec["age"] > 45 else 0.0)
    base = own * said.get("dark", 0.50) if not grey else np.array([0.13, 0.115, 0.10])
    beard = re.search(rf'"{id}":Vector4\(([^)]*)\)', (app / "hair25/look.gd").read_text())
    beard = [float(v) for v in beard.group(1).split(",")] if beard else [0, 0, 0, 0]
    facts = {"kind": "head", "sex": sex, "iris": [0.5, 0.5], "grey": round(grey, 3), "tone": [int(round(v)) for v in tone], "eyes": [[round(float(v), 5) for v in a["eyes"][s]["middle"]] for s in SIDES],
             "paint": {"flesh": line(tone / 255), "dye": line(dye), "beard": beard[:3], "bristle": line(own * 0.6), "silver": beard[3], "roots": line(hair["roots"]["hair_root25"][:3]), "sheet": [round(float(v), 4) for v in metres] + [0.0]},
             "hair": {"hair": line(base), "tips": line(np.clip(base * said.get("tips", 1.4), 0, 1))}}
    color = np.stack([a["sky"], a["bend"], a["eye"], a["mouth"]], 1)
    uv2 = np.stack([a["kind"], a["scalp"]], 1)
    acts = {k: (a["acts"][k], a["turned"][k]) for k in ACTS}
    # Farther off nobody sees into a mouth, and its many small parts would only keep the rest from getting coarser.
    lods = coarser(a["at"], a["index"], (0.45,), 3.0)
    lods += [q for q in coarser(a["at"], a["index"][(a["kind"][a["index"][:, 0]] <= EYE)], (0.16, 0.05, 0.02), 2.0) if q[0] > lods[-1][0] * 1.5]
    size = [save(folder / f"{id}.cast.bin", facts, a["at"], a["normal"], a["uv"], a["index"], a["joint"], a["weight"], BONES, color, uv2=uv2, lods=lods, acts=acts)]
    scalp = groom.Scalp(a, id, facts["eyes"], worn(id, sex))
    size += [groom.brows(who, scalp, folder, ACTS, fibres)] + groom.hairs(id, sex, scalp, folder, lambda p: placed(p, sex), id in casting()["player"], alone(id), app, work / "dump")
    print(id, len(a["at"]), "points", len(a["index"]), "faces, skin", int(skin.sum()), "eye balls", [round(a["eyes"][s]["radius"] * 1000, 2) for s in SIDES], "off", [round(float(np.quantile(a["eyes"][s]["off"], 0.5) * 1000), 2) for s in SIDES],
          "sheet", metres.round(3), [v // 1024 for v in size], "KB", flush=True)
    (folder / "done").touch()


def photograph(app, who, said, folder):
    """The pictures of the face. Returns how long a unit of the sheet is across and down."""
    id, sex = who.id, who.spec["sex"][0]
    face = who.parts[("Head", 0)]
    p, uv = placed(who.where(face), sex), face.uv
    e = face.index
    # How long the sheet of the face is, across and down.
    q, s = p[e[:, 1:]] - p[e[:, :1]], uv[e[:, 1:]] - uv[e[:, :1]]
    front = (np.abs(p[e[:, 0], 0]) < 0.05) & (p[e[:, 0], 2] > np.quantile(p[:, 2], 0.8)) & (np.abs(np.linalg.det(s)) > 1e-9)
    jac = np.linalg.norm(np.linalg.solve(s[front], q[front]), axis=2)
    metres = np.median(jac, 0)
    colour, relief = picture(app, who, metres, LOCKS + said.get("mend", []))
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(colour).save(folder / f"{id}_face.webp.bin", "WEBP", quality=93, method=6, exact=True)
    Image.fromarray(relief).save(folder / f"{id}_face_relief.webp.bin", "WEBP", quality=96, method=6)
    return metres


def face_again(work, id):
    """Only the pictures of the face."""
    looks = work / "novino/looks.json"
    app = work / "studio/restored/v34/app"
    photograph(app, Performer(work / f"dump/{id}.studio"), json.loads(looks.read_text()).get(id, {}) if looks.is_file() else {}, work / "novino" / id)


def worn(id, sex):
    """The clothes that somebody's hair may hang on."""
    return sorted({o for role, ids in casting().items() if id in ids for o in groom.hair.WEARS.get(role, [])} or ({"f_tee"} if sex == "f" else set()))


def hair_again(work, id):
    """Only the hair, on the head that lies there already."""
    from packed import read
    folder = work / "novino" / id
    facts, a = read(folder / f"{id}.cast.bin")
    a["kind"] = np.round(a["uv2"][:, 0])
    sex = facts["sex"]
    groom.hairs(id, sex, groom.Scalp(a, id, facts["eyes"], worn(id, sex)), folder, lambda p: placed(p, sex), id in casting()["player"], alone(id), work / "studio/restored/v34/app", work / "dump")


def casting():
    text = (ROOT / "game/place/people/studio.gd").read_text().split("const CASTING := {", 1)[1].split("}", 1)[0]
    return {k: re.findall(r"\w+", v) for k, v in re.findall(r'"(\w+)": \[([^\]]*)\]', text)}


def alone(id):
    """Whether somebody plays a person of the story, and not the crowd: these are seen close by."""
    return [id] in casting().values()


def main():
    work = Path(sys.argv[1]).resolve()
    if ROOT in [work, *work.parents]: sys.exit("The packs are private and must lie outside this repository.")
    cast = casting()
    again = "--hair" in sys.argv
    pictures = "--face" in sys.argv
    asked = [a for a in sys.argv[2:] if a[:2] != "--"] or list(cast)
    ids = list(dict.fromkeys(i for a in asked for i in cast.get(a, [a])))
    for id in ids:
        if not all((work / f"dump/{id}.{kind}").is_file() for kind in ("studio", "hair")):
            print("No dump of", id, "yet. tools/people/studio/bake.sh makes it.")
            continue
        (hair_again if again else face_again if pictures else pack)(work, id)
    # The list is made anew from what lies there, so that several of these may run at once.
    there = {d.name: {} for d in sorted((work / "novino").iterdir()) if (d / f"{d.name}.cast.bin").is_file() and (d / "done").is_file()}
    index = work / f"novino/people.{os.getpid()}"
    index.write_text(json.dumps(there))
    index.replace(work / "novino/people.json")


if __name__ == "__main__": main()
