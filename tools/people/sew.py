"""Parts of a garment that no avatar has: collar, cuffs, turned hems, buttons, a skirt and the shorts under it. dress.py puts them on the clothes that it cut.

Every part is {at, uv, index, bones, weights, kind, edge}. uv is metres times FLAT and lies in the plain corner of the picture, except on the skirt, which has a
drawing of its own (skirt_drawn). edge is metres from the hem, for the seam and the white line of cloth.gdshader."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import shape
from out import normals
from shape import step

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
FLAT = 0.02     # share of the picture that a metre takes in the plain corner
# Half of a collar from the nape to its end in front: how far round, the fold on the neck and the edge of the leaf, in millimetres. The fold follows the collars of the
# avatars that lend the shirts, so every neck of the cast fits.
COLLAR = {
    "m": [(0.00, (0, 1577, -66), (0, 1535, -78)), (0.12, (27, 1577, -62), (32, 1534, -74)), (0.24, (49, 1575, -47), (66, 1533, -55)), (0.36, (66, 1571, -26), (87, 1529, -28)), (0.48, (69, 1561, 1), (94, 1512, 10)),
          (0.60, (64, 1544, 26), (92, 1488, 42)), (0.74, (49, 1522, 50), (80, 1463, 72)), (0.88, (29, 1505, 67), (63, 1445, 90)), (1.00, (15, 1494, 79), (50, 1436, 98))],
    "f": [(0.00, (0, 1520, -111), (0, 1484, -121)), (0.12, (23, 1518, -106), (31, 1483, -115)), (0.24, (43, 1512, -89), (58, 1477, -96)), (0.36, (52, 1503, -66), (76, 1465, -68)), (0.48, (53, 1491, -46), (87, 1446, -42)),
          (0.60, (51, 1475, -21), (87, 1422, -12)), (0.74, (43, 1458, 3), (75, 1399, 14)), (0.88, (29, 1441, 20), (57, 1382, 32)), (1.00, (14, 1426, 28), (43, 1373, 42))],
}


def grid(rows, cols, ring=False):
    """Faces of rows of points, seen from outside when the rows go down and the points go round to the left of whoever wears it."""
    a = (np.arange(rows - 1)[:, None] * cols + np.arange(cols if ring else cols - 1)).ravel()
    b = (np.arange(rows - 1)[:, None] * cols + (np.arange(cols if ring else cols - 1) + 1) % cols).ravel()
    return np.concatenate([np.stack([a, b, a + cols], 1), np.stack([b, b + cols, a + cols], 1)])


def part(at, uv, index, edge, bones=None, weights=None):
    return dict(at=at, uv=uv, index=index, edge=edge, bones=bones, weights=weights)


def follow(one, mesh, on, near=6):
    """Bones for a part from the cloth it is sewn to: the mean of the nearest points."""
    where = np.flatnonzero(on)
    d, i = cKDTree(mesh["at"][where]).query(one["at"], near)
    share = 1 / (d + 0.004)
    share /= share.sum(1, keepdims=True)
    count = mesh["bones"].max() + 1
    all_ = np.zeros((len(one["at"]), count))
    for k in range(near):
        for c in range(mesh["bones"].shape[1]):
            np.add.at(all_, (np.arange(len(all_)), mesh["bones"][where[i[:, k]], c]), share[:, k] * mesh["weights"][where[i[:, k]], c])
    return heaviest(one, all_, mesh["bones"].shape[1])


def heaviest(one, all_, columns=4):
    one["bones"] = np.argsort(-all_, 1)[:, :columns]
    w = np.take_along_axis(all_, one["bones"], 1)
    one["weights"] = w / w.sum(1, keepdims=True)
    return one


def clear(at, mesh, on, room):
    """Moves points out until they are `room` over the cloth that they lie on."""
    i = mesh["index"][on[mesh["index"]].all(1)]
    n = normals(mesh["at"], i)
    used = np.unique(i)
    # The faces are large: their middles count as well.
    p = np.concatenate([mesh["at"][used], mesh["at"][i].mean(1)])
    n = np.concatenate([n[used], unit(n[i].mean(1))])
    for _ in range(3):
        d, j = cKDTree(p).query(at, 5)
        w = 1 / (d + 0.003) ** 2
        w /= w.sum(1, keepdims=True)
        over = (((at[:, None] - p[j]) * n[j]).sum(2) * w).sum(1)
        at = at + unit((n[j] * w[..., None]).sum(1)) * np.maximum(room - over, 0)[:, None]
    return at


def round_neck(sex, shut, s):
    """Fold and edge of a collar at places from -1, its right end, over 0, the nape, to 1. Shut, both ends meet over a tie."""
    table = COLLAR[sex]
    fold, leaf = (PchipInterpolator([row[0] for row in table], np.array([row[k] for row in table]) / 1000)(np.abs(s)) for k in (1, 2))
    for q, near in ((fold, 0.010), (leaf, 0.012)): q[:, 0] = np.sign(s) * (q[:, 0] - shut * near * step(np.abs(s), 0.70, 1.0))
    return fold, leaf


def sunk(at, sex, shut, rim):
    """The neck of a shirt, brought between the stand of the collar and its leaf wherever it reached higher, and all of its `rim`."""
    fold, leaf = round_neck(sex, shut, np.linspace(-1, 1, 121))
    seam = fold * 0.55 + leaf * 0.45 - [0, 0.004, 0]
    d, i = cKDTree(seam).query(at)
    over = ((at[:, 1] > seam[i, 1]) | (cKDTree(rim).query(at)[0] < 1e-6)) & (d < 0.05)
    # On the shoulders it stays low, or it would lift the leaf. In front it closes the opening.
    high = np.where((np.abs(at[:, 0]) < 0.045) & (at[:, 2] > 0), seam[i, 1], np.minimum(seam[i, 1], at[:, 1]))
    return np.where(over[:, None], np.stack([seam[i, 0], high, seam[i, 2]], 1), at)


def collar(mesh, on, sex, shut=False, points=45):
    """A collar, turned over: inside the neck up to the fold, down the leaf to its edge, and a little way back under it."""
    s = np.linspace(-1, 1, points)
    fold, leaf = round_neck(sex, shut, np.sign(s) * np.abs(s) ** 0.92)
    axis = np.array([0, 0, fold[:, 2].mean()])
    out = unit((fold - axis) * [1, 0, 1])
    # Over the shoulders the leaf lies on the shirt, but not on the rim that is under it.
    under = (fold * 0.55 + leaf * 0.45)
    on = on & (cKDTree(under).query(mesh["at"])[0] > 0.011)
    down = np.linspace(0, 1, 9)
    deep = np.stack([0 * s, np.interp(np.abs(s), [0.3, 0.8], [0.050, 0.036]), 0 * s], 1)
    rows = [fold + out * 0.0085 - deep, fold - out * 0.0035 - [0, 0.012, 0], fold - out * 0.0025 + [0, 0.0005, 0], fold + [0, 0.0022, 0]]
    lay = lambda k: fold + (leaf - fold) * k + out * (0.0045 * np.sin(np.pi * min(k * 1.1, 1.0)) + 0.0028)
    body = [clear(lay(k), mesh, on, 0.0055) for k in down[1:]]
    back = [clear(lay(k), mesh, on, 0.0022) - out * 0.0008 for k in (0.995, 0.80)]
    rows = np.array(rows + body + back)
    away = np.linalg.norm(leaf - fold, axis=1)
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff((fold + leaf) / 2, axis=0), axis=1))]
    across = np.array([-0.034, -0.014, -0.003, 0.0] + list(down[1:] * 0.062) + [0.064, 0.076])
    uv = np.stack(np.broadcast_arrays(along[None], across[:, None]), -1) * FLAT + 0.004
    # The white line runs along the edge of the leaf, and up its front ends.
    ends = np.minimum(along, along[-1] - along)
    edge = np.concatenate([np.full((4, points), 0.08), np.minimum(np.outer(1 - down[1:], away), ends[None]), np.full((2, points), 0.08)])
    index = grid(len(rows), points)
    return follow(part(rows.reshape(-1, 3), uv.reshape(-1, 2), index, edge.ravel()), mesh, on)


def loops(mesh, on):
    """The open edges of a piece, each as its points in order."""
    first, w = shape.welded(mesh["at"])
    q = w[mesh["index"][on[mesh["index"]].all(1)]]
    e = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 0]]])
    key, inv, many = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
    after = {}
    for a, b in e[many[inv.ravel()] == 1]: after.setdefault(int(a), []).append(int(b))
    out = []
    while after:
        way = [next(iter(after))]
        while way[-1] in after:
            to = after[way[-1]].pop()
            if not after[way[-1]]: del after[way[-1]]
            if to == way[0]: break
            way.append(to)
        out.append(mesh["at"][first[way]])
    return out


def even(loop, points):
    """The same closed line with its points at equal distances, and rounder."""
    q = np.concatenate([loop, loop[:1]])
    far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    t = np.linspace(0, far[-1], points, endpoint=False)
    p = np.stack([np.interp(t, far, q[:, k]) for k in range(3)], 1)
    return gaussian_filter(p, (points / 34, 0), mode="wrap"), far[-1]


def tucked(at, on, waist, room=0.007):
    """A shirt that goes into a waistband: from a little over it on down it stays inside that line."""
    middle = waist.mean(0)
    turn, far = (lambda p: np.arctan2(p[:, 0] - middle[0], p[:, 2] - middle[2])), (lambda p: np.hypot(p[:, 0] - middle[0], p[:, 2] - middle[2]))
    wide, high = (np.interp(turn(at), turn(waist), v, period=2 * np.pi) for v in (far(waist) - room, waist[:, 1]))
    share = np.minimum(wide / np.maximum(far(at), 1e-6), 1)
    share = 1 - (1 - share) * on * step(at[:, 1], high + 0.040, high + 0.003)
    return middle * [1, 0, 1] + (at - middle * [1, 0, 1]) * np.stack([share, 0 * share + 1, share], 1)


def cuff(mesh, on, loop, up, wide=0.024, room=0.003, deep=0.005, points=26):
    """A ribbed band round the end of a sleeve, with its inside. `up` points along the arm to the shoulder. `deep` is how far the sleeve goes in under it."""
    ring, long_ = even(loop, points)
    if (np.cross(ring - ring.mean(0), np.roll(ring, -1, 0) - ring) @ up).mean() > 0: ring = ring[::-1]
    middle = ring.mean(0)
    out = unit(ring - middle - np.outer((ring - middle) @ up, up))
    # The end of the sleeve makes room for it.
    over = (mesh["at"] - middle) @ up
    away = mesh["at"] - middle - np.outer(over, up)
    mesh["at"] = mesh["at"] - unit(away) * (deep * on * (np.linalg.norm(away, axis=1) < 0.12) * step(over, wide * 1.5, wide * 0.9))[:, None]
    # Hem flat across the arm, as it is sewn.
    ring = ring - np.outer((ring - middle) @ up, up) * 0.75
    rows, across = [], [-wide, -wide + 0.001, -wide * 0.5, 0.0, 0.0012, 0.0016, wide * 0.5, wide * 1.3]
    for a, o in zip([wide, wide - 0.001, wide * 0.5, 0.0, -0.0010, -0.0006, wide * 0.5, wide * 1.3], [-0.75 * deep, room, room + 0.0006, room + 0.0004, room - 0.0008, room - 0.0022, room - 0.0032, room - 0.0045]): rows.append(ring + up * a + out * o)
    rows = np.array(rows)
    uv = np.stack(np.broadcast_arrays(np.linspace(0, long_, points)[None], np.array(across)[:, None]), -1) * FLAT + 0.012
    edge = np.repeat(np.array([wide, wide - 0.001, wide * 0.5, 0.0, 0.08, 0.08, 0.08, 0.08]), points)
    return follow(part(rows.reshape(-1, 3), uv.reshape(-1, 2), grid(len(rows), points, True), edge), mesh, on)


def shoulders(mesh, on, loop, neck, skin):
    """Skin between a wide neckline and the neck, which is part of the head and ends inside. It rises from under the rim into the neck, and in front it lies deeper, where the head brings its own. Where the rim is `skin` and not cloth, nothing would hide a step, so it begins at the rim, and beside it just under the straps."""
    ring, points = loop, len(loop)        # every corner of the neckline
    if np.cross(ring - ring.mean(0), np.roll(ring, -1, 0) - ring)[:, 1].mean() > 0: ring = ring[::-1]
    away = ring * [1, 0, 1] - neck * [1, 0, 1]
    ahead = step(ring[:, 2], -0.045, -0.005)[:, None]
    # Just under the cloth, and then a slope up to the neck, as the muscle there has it.
    cloth = (cKDTree(mesh["at"][on][skin]).query(ring)[0] > 0.001 if skin.any() else np.ones(points, bool))[:, None]
    start = ring - unit(away) * 0.0015 - [0, 0.006, 0] - ahead * [0, 0.016, 0.014] if cloth.all() else ring + cloth * (unit(away) * 0.004 - [0, 0.003, 0])
    end = neck * [1, 0, 1] + unit(away) * 0.036 + np.stack([0 * ring[:, 1], np.maximum(ring[:, 1] + 0.022, 1.452) - 0.05 * ahead[:, 0], 0 * ring[:, 1]], 1)
    rows = np.array([start * (1 - t) + end * t - [0, 0.010 * np.sin(t * np.pi), 0] for t in (1.0, 0.7, 0.4, 0.15, 0.0)])
    uv = np.stack(np.broadcast_arrays(np.linspace(0, 0.5, points)[None], np.linspace(0, 0.06, 5)[:, None]), -1) * FLAT + 0.012
    return follow(part(rows.reshape(-1, 3), uv.reshape(-1, 2), grid(5, points, True), np.full(5 * points, 0.08)), mesh, on)


def button(mesh, on, at, wide, dark):
    """A small round one with a rim, sewn flat on the cloth. `dark` is where the picture is darker."""
    q = mesh["at"][mesh["index"][on[mesh["index"]].all(1)]]
    q = q[cKDTree(q.mean(1)).query(at, 3)[1]]
    n = unit(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]).sum(0))
    a = unit(np.cross([0, 1.0, 0], n))
    b = np.cross(n, a)
    turn = -np.arange(14) / 14 * 2 * np.pi
    circle = lambda r, h: at + (np.outer(np.cos(turn), a) + np.outer(np.sin(turn), b)) * r * wide + n * h
    rows = np.concatenate([circle(0.02, 0.0016), circle(0.62, 0.0016), circle(0.80, 0.0024), circle(0.98, 0.0021), circle(1.0, -0.001)])
    uv = np.concatenate([np.stack([np.cos(turn), np.sin(turn)], 1) * r * wide * FLAT for r in (0.02, 0.62, 0.80, 0.98, 1.0)]) + dark
    return follow(part(rows, uv, grid(5, 14, True), np.full(len(rows), 0.08)), mesh, on)


# Half the breadth of the skirt, and how far it reaches in front and behind, by height. Metres, on the body of the women's avatars.
SKIRT = [(1.062, 0.139, 0.094, -0.118), (1.030, 0.146, 0.099, -0.126), (0.985, 0.163, 0.106, -0.142), (0.930, 0.181, 0.114, -0.156), (0.870, 0.192, 0.121, -0.163), (0.780, 0.201, 0.123, -0.165), (0.680, 0.210, 0.124, -0.169), (0.585, 0.218, 0.127, -0.174)]
WRAP = 0.078    # where the upper half of the wrap ends in front, on the left of whoever wears it


def waist():
    """The upper edge of the skirt."""
    turn = np.linspace(0, 2 * np.pi, 60, endpoint=False)
    y, half, front, behind = SKIRT[0]
    c, s = (np.sign(v) * np.abs(v) ** 0.86 for v in (np.cos(turn), np.sin(turn)))
    return np.stack([half * s, 0 * s + y, np.where(c > 0, front, -behind) * c], 1)


def skirt(names, spot, rows=16, points=54):
    """An A-line skirt over the hips. `spot` is the place of its drawing on the picture: x, y, breadth, height as shares."""
    table = np.array(SKIRT)[::-1]
    y = np.r_[1.062, 1.0615, np.linspace(1.055, 0.585, rows - 2)]
    turn = np.linspace(0, 2 * np.pi, points + 1)     # from the middle of the back round by the left
    half, front, behind = (PchipInterpolator(table[:, 0], table[:, k])(y) for k in (1, 2, 3))
    c, s = -np.cos(turn), np.sin(turn)
    # Between an ellipse and a box, as cloth lies over two legs.
    bent = lambda v: np.sign(v) * np.abs(v) ** 0.86
    loose = step(y, 0.95, 0.62)[:, None]
    wave = loose * (0.0050 * np.sin(turn * 5 + 0.7) + 0.0035 * np.sin(turn * 9 + 2.1))[None]
    x = half[:, None] * bent(s) + wave * s
    z = np.where(c > 0, front[:, None] * bent(c), -behind[:, None] * bent(c)) + wave * c
    # The upper half of the wrap lies a little over the lower one.
    at = np.stack([x, np.broadcast_to(y[:, None], x.shape), z], -1)
    at[0, :, [0, 2]] *= 0.965
    around = np.r_[0, np.cumsum(np.linalg.norm(np.diff(at[-1], axis=0), axis=1))]
    uv = np.stack([spot[0] + spot[2] * np.broadcast_to(turn[None] / (2 * np.pi), x.shape), spot[1] + spot[3] * np.broadcast_to(((1.062 - y) / 0.477)[:, None], x.shape)], -1)
    # Turned in at the hem.
    inner = at[-1] * [0.985, 1, 0.985]
    at = np.concatenate([at, [inner - [0, 0.001, 0], inner * [0.95, 1, 0.94] + [0, 0.035, 0]]])
    uv = np.concatenate([uv, uv[-1:] - [0, 0.002], uv[-1:] - [0, 0.03]])
    edge = np.concatenate([np.broadcast_to((y - 0.585)[:, None], x.shape), np.full((2, points + 1), 0.08)])
    one = part(at.reshape(-1, 3), uv.reshape(-1, 2), grid(len(at), points + 1), np.where(edge > 0.44, 0.08, edge).ravel())
    return heaviest(one, hangs(one["at"], names))


def hangs(p, names):
    """How a skirt goes with the legs: each side with its own thigh, the middle with both, more so toward the hem."""
    out = np.zeros((len(p), len(names)))
    leg = 0.96 * step(p[:, 1], 0.985, 0.76)
    # Narrow in front, where a knee pushes, and wide behind, where the seat is stretched.
    wide = 0.045 + 0.030 * step(p[:, 2], 0.03, -0.08)
    left = step(p[:, 0] / wide, -1, 1)
    high = step(p[:, 1], 0.98, 1.06) * 0.5
    out[:, names.index("L Thigh")], out[:, names.index("R Thigh")] = leg * left, leg * (1 - left)
    out[:, names.index("Spine")] = (1 - leg) * high
    out[:, names.index("Pelvis")] = (1 - leg) * (1 - high)
    return out


def skirt_drawn(w, h):
    """Light and dark, trim and relief of the skirt laid flat, from the middle of the back round by the left."""
    rng = np.random.default_rng(12)
    Y, X = np.mgrid[0:h, 0:w]
    down, turn = Y / h, X / w
    metre = h / 0.477
    fall = lambda a, b, seed: (lambda q: q / q.std())(gaussian_filter(np.random.default_rng(seed).normal(size=(h, w)), (b, a), mode=("nearest", "wrap")))
    # Long folds that open toward the hem, and small ones across the lap.
    high = 0.0022 * fall(w / 34, h / 2.2, 5) * step(down, 0.10, 0.75) + 0.0006 * fall(w / 26, h / 40, 6) * np.exp(-((down - 0.20) / 0.13) ** 2)
    lines = np.zeros((h, w))
    # Past the end of the wrap the cloth steps down by its own thickness.
    front = 0.5 - (WRAP + 0.020 * down) / 1.02
    at = (turn - front) * w
    high += 0.0016 * step(at, -1.5, 1.5)
    stitch = lambda d: np.exp(-(d / 1.3) ** 2)
    lines += 0.55 * np.exp(-(at / 1.6) ** 2) + 0.20 * stitch(at - 0.008 * w / 1.02)
    band = Y - 0.038 * metre
    high -= 0.0010 * step(band, -1.0, 1.0)
    lines += 0.45 * np.exp(-(band / 1.5) ** 2) + 0.18 * stitch(band + 0.003 * metre) + 0.18 * stitch(Y - 0.004 * metre)
    zip_ = np.minimum(X, w - X)
    lines += 0.25 * np.exp(-(zip_ / 1.5) ** 2)
    for side in (0.25, 0.75): lines += 0.22 * np.exp(-((X - side * w) / 1.4) ** 2)
    gx, gy = np.gradient(high * 1.0, axis=1) * w / 1.05, np.gradient(high, axis=0) * metre
    l = np.sqrt(1 + gx ** 2 + gy ** 2)
    soft = gaussian_filter(high, 6) - gaussian_filter(high, 40)
    light = 0.5 * (1 + 22 * soft) * (1 - 0.45 * np.clip(lines, 0, 1)) * (1 + 0.02 * rng.normal(size=(h, w)))
    return np.stack([light, 0 * light, 0 * light], -1), np.stack([0.5 - gx / l / 2, 0.5 + gy / l / 2, 0.25 + 0 * light], -1)


def shorts(mesh, on, low=0.665, high=1.02):
    """Under the skirt, close on the legs that `on` marks."""
    i = mesh["index"][on[mesh["index"]].all(1)]
    y = mesh["at"][i][..., 1]
    n = normals(mesh["at"], i)
    i = i[(y.max(1) > low) & (y.min(1) < high)]
    own, index = np.unique(i, return_inverse=True)
    # A straight hem, a finger off the leg. Between the legs it lies close, or a stride would push it through the skirt.
    free = step(np.abs(mesh["at"][own][:, 0]), 0.045, 0.085)
    at = mesh["at"][own] + n[own] * (0.002 + (0.005 + 0.006 * step(mesh["at"][own][:, 1], low + 0.10, low)) * free)[:, None]
    at[:, 1] = np.maximum(at[:, 1], low)
    # Whoever sits stretches the skirt over the hips, and there they stay well below it.
    at -= n[own] * 0.030 * step(at[:, 1], 0.76, 0.86)[:, None]
    return part(at, mesh["uv"][own] * FLAT * 0.9 + 0.004, index.reshape(-1, 3), np.minimum(at[:, 1] - low, 0.08), mesh["bones"][own], mesh["weights"][own])
