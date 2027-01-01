"""The courier's vest of M10 with its lanyard, made over the school polo of the men and from nothing but numbers.

    python3 tools/people/courier.py game/assets/cast

It reads m_polo.cast.bin there and writes m_courier.cast.bin, .webp.bin and _relief.webp.bin. The vest is a smooth skin a finger's breadth outside the polo, hung
straight over the waist and then cut: neck, armholes and hem. Every point goes with the bones of the polo under it, so neither comes through the other.
Slots as in dress.py: top is the cloth, sole the two reflecting strips, leather the binding and the zip, trim the lanyard. No maker's name and no mark."""
import json
import struct
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes, distance_transform_edt, gaussian_filter, map_coordinates
from scipy.interpolate import CubicSpline
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

import meshoptimizer
from out import normals, open_sky
from pack import coarser, save

TOP, TRIM, LEATHER, SOLE = 0, 4, 6, 7
CELL = 0.004
LOW = np.array([-0.30, 0.84, -0.22])
SIZE = np.array([150, 200, 112])
OFF = 0.011                     # metres outside the polo
HEM, STRIPS, WIDE = 0.932, (1.030, 1.214), 0.025
BIND, ZIP = 0.008, 0.0075
NECK_LOW, NECK_TOP, NECK_WIDE = 1.325, 1.495, 0.104
MIDDLE_Z = 0.008
SHEET = (1024, 1024)
BADGE_ON = "UpperChest"
TALL = (1.60, 0.72)             # the top of the sheet, and how many metres it is high
POCKETS = ((0.042, 0.140, 1.066, 1.176), (-0.140, -0.042, 1.066, 1.176), (0.074, 0.142, 1.262, 1.352))


def read(path):
    raw = Path(path).read_bytes()
    _, head, _ = struct.unpack("<4sII", raw[:12])
    fact = json.loads(raw[12:12 + head])
    blob = zlib.decompress(raw[12 + head:])
    return fact, lambda name, kind, wide: np.frombuffer(blob[fact["parts"][name][0]:sum(fact["parts"][name])], kind).reshape(-1, wide)


def solid(at, index):
    """Everything inside a skin as cells, closed in every slice across."""
    t = at[index]
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2
    many = np.clip((area / (CELL * CELL) * 6).astype(int) + 3, 3, 3000)
    who = np.repeat(np.arange(len(t)), many)
    a, b = np.random.default_rng(5).random((2, len(who)))
    s = np.sqrt(a)
    p = t[who, 0] * (1 - s)[:, None] + t[who, 1] * (s * (1 - b))[:, None] + t[who, 2] * (s * b)[:, None]
    cell = np.round((p - LOW) / CELL).astype(int)
    cell = cell[((cell >= 0) & (cell < SIZE)).all(1)]
    out = np.zeros(SIZE, bool)
    out[tuple(cell.T)] = True
    for j in range(SIZE[1]): out[:, j] = binary_fill_holes(out[:, j])
    return out


def away(full): return (distance_transform_edt(~full) - distance_transform_edt(full)) * CELL


class Skin:
    """The vest before it is cut: how far every point is outside of it, and which way is out."""
    def __init__(self, at, index, arm):
        whole = solid(at, index)
        body = solid(at, index[~arm[index].any(1)])
        # Cloth hangs from chest to hip and does not follow the waist.
        wide = away(body) < 0.055
        hung = distance_transform_edt(wide) * CELL > 0.055
        raw = away(whole | hung)
        self.field = np.minimum(gaussian_filter(raw, 2.6), raw + 0.003) - OFF
        self.field = gaussian_filter(self.field, 0.8)
        self.slope = [gaussian_filter(g, 1.0) for g in np.gradient(self.field, CELL)]

    def _at(self, grid, p): return map_coordinates(grid, ((p - LOW) / CELL).T, order=1, mode="nearest")
    def far(self, p): return self._at(self.field, p)

    def out(self, p):
        n = np.stack([self._at(g, p) for g in self.slope], 1)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def onto(self, p, over=0.0):
        for _ in range(4): p = p - self.out(p) * (self.far(p) - over)[:, None]
        return p

    def mesh(self, every=2):
        """Even faces of about `every` cells."""
        at, index, _, _ = marching_cubes(self.field[::every, ::every, ::every], 0.0)
        at = self.onto(at * CELL * every + LOW)
        # Faces look outwards.
        n = np.cross(at[index[:, 1]] - at[index[:, 0]], at[index[:, 2]] - at[index[:, 0]])
        if (n * self.out(at[index].mean(1))).sum() < 0: index = index[:, ::-1]
        return tidy(at, index.astype(int))


def split(at, index, f):
    """Both sides of the line where `f` is nought: (points, faces where f > 0, faces where f < 0)."""
    f = np.where(np.abs(f) < 1e-6, 1e-6, f)
    points, made, yes, no = [tuple(p) for p in at], {}, [], []

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in made:
            made[key] = len(points)
            points.append(tuple(at[a] + (at[b] - at[a]) * f[a] / (f[a] - f[b])))
        return made[key]
    for tri in index:
        up = f[tri] > 0
        if up.all(): yes.append(tuple(tri)); continue
        if not up.any(): no.append(tuple(tri)); continue
        k = int(np.flatnonzero(up == (up.sum() == 1))[0])       # the one alone on its side
        a, b, c = tri[k], tri[(k + 1) % 3], tri[(k + 2) % 3]
        p, q = between(a, b), between(a, c)
        alone, both = (yes, no) if up.sum() == 1 else (no, yes)
        alone.append((a, p, q))
        both += [(p, b, c), (p, c, q)]
    return np.array(points), np.array(yes, int).reshape(-1, 3), np.array(no, int).reshape(-1, 3)


def tidy(at, index):
    """Without points nobody uses, and without faces that are only a line."""
    _, same = np.unique(np.round(at, 5), axis=0, return_inverse=True)
    same = same.ravel()
    first = np.zeros(same.max() + 1, int)
    first[same] = np.arange(len(at))
    index = first[same][index]
    index = index[(index[:, 0] != index[:, 1]) & (index[:, 1] != index[:, 2]) & (index[:, 2] != index[:, 0])]
    used, turned = np.unique(index, return_inverse=True)
    return at[used], turned.reshape(-1, 3)


def fewer(at, index, share, fault, options=0):
    """Fewer faces where it is flat. `fault` is a share of the whole size."""
    room = np.zeros(index.size, np.uint32)
    n = meshoptimizer.simplify(room, index.astype(np.uint32).ravel(), at.astype(np.float32), target_index_count=int(index.size * share) // 3 * 3, target_error=fault, options=options)
    return room[:n].reshape(-1, 3).astype(int)


def rim(index):
    """The edges that belong to one face only, in its own direction."""
    edges = np.concatenate([index[:, [0, 1]], index[:, [1, 2]], index[:, [2, 0]]])
    known = {tuple(e) for e in edges}
    return np.array([e for e in edges if (e[1], e[0]) not in known], int)


def from_rim(at, index):
    """How far every point is from the nearest edge of its piece."""
    e = rim(index)
    k = np.linspace(0, 1, 6)[:, None, None]
    return cKDTree((at[e[:, 0]] * (1 - k) + at[e[:, 1]] * k).reshape(-1, 3)).query(at)[0]


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def neck(p):
    """Above nought is vest. A V in front, a shallow bow behind, and both as wide where they meet on the shoulder."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    front = NECK_WIDE * np.clip((y - NECK_LOW) / (NECK_TOP - NECK_LOW), -0.3, 1.0)
    behind = 1.482 + 0.036 * (x / NECK_WIDE) ** 2 - y
    k = ramp(z, -0.035, 0.005)
    return (x - front) * k + behind * (1 - k)


def arm(p):
    """Above nought is vest: outside of an oval round the sleeve."""
    y, z = (p[:, 1] - 1.368) / 0.128, (p[:, 2] + 0.026) / 0.102
    oval = (np.sqrt(y * y + z * z) - 1.0) * 0.11
    return np.minimum(np.maximum(oval, 0.120 - np.abs(p[:, 0])), np.where(p[:, 1] > 1.30, 0.186 - np.abs(p[:, 0]), 0.1))


class Cloth:
    """Pieces that are put together, each with its faces, its slot and how far its points are from an edge."""
    def __init__(self, skin): self.skin, self.parts = skin, []

    def add(self, at, index, slot, edge=None, normal=None):
        if not len(index): return
        self.parts.append((at, index, np.full(len(at), slot), np.full(len(at), 0.08) if edge is None else edge, self.skin.out(at) if normal is None else normal))

    def all(self):
        at, index, slot, edge, normal, n = [], [], [], [], [], 0
        for p, i, s, e, o in self.parts:
            # The sheet begins and ends at the middle of the back: no face lies across it, and no point belongs to both sides.
            for sign in (1, -1):
                q, yes, _ = split(p, i, p[:, 0] * sign)
                if not len(yes): continue
                tree = cKDTree(p)
                _, near = tree.query(q)
                used, turned = np.unique(yes, return_inverse=True)
                # A point that was made on the line lies between two old ones.
                w, k = tree.query(q[used], k=2)
                share = (w[:, 1] / np.maximum(w.sum(1), 1e-9))[:, None]
                q = q[used]
                at.append(np.where(np.abs(q[:, :1]) < 1e-5, [[sign * 1e-5, 0, 0]] + q * [[0, 1, 1]], q))
                index.append(turned.reshape(-1, 3) + n)
                slot.append(s[near[used]])
                edge.append(e[k[:, 0]] * share[:, 0] + e[k[:, 1]] * (1 - share[:, 0]))
                way = o[k[:, 0]] * share + o[k[:, 1]] * (1 - share)
                normal.append(way / np.linalg.norm(way, axis=1, keepdims=True))
                n += len(used)
        return tuple(np.concatenate(v) for v in (at, index, slot, edge, normal))



def turned_in(at, index, n, deep):
    """The edge of a piece as thick as its cloth: a wall from it, `deep` metres against `n`."""
    used, e = np.unique(rim(index), return_inverse=True)
    e, m = e.reshape(-1, 2), len(used)
    a, b = e[:, 0], e[:, 1]
    faces = np.concatenate([np.stack([b, a, a + m], 1), np.stack([b, a + m, b + m], 1)])
    there = np.concatenate([at[used], at[used] - n[used] * deep])
    return there, faces, normals(there, faces)


def vest(skin, cloth):
    at, index = skin.mesh()
    for field in (lambda p: p[:, 1] - HEM - 0.010 * ramp(p[:, 2], -0.05, 0.08), neck, arm):
        at, index, _ = split(at, index, field(at))
        at, index = tidy(at, index)
    # What was cut off but still hangs somewhere, such as the end of a sleeve, goes as well.
    _, piece = connected_components(coo_matrix((np.ones(len(index) * 2), (index[:, [0, 1]].ravel(), index[:, [1, 2]].ravel())), (len(at), len(at))), directed=False)
    at, index = tidy(at, index[piece[index[:, 0]] == np.bincount(piece).argmax()])
    at, index = tidy(at, fewer(at, index, 0.35, 0.0015))
    edge = from_rim(at, index)
    there, faces, n = turned_in(at, index, skin.out(at), 0.0075)
    cloth.add(there, faces, LEATHER, np.full(len(there), 0.03), n)
    at, rest, bound = split(at, index, edge - BIND)
    add(cloth, at, bound, LEATHER, np.full(len(at), 0.03))
    for y in STRIPS:
        for line in (y - WIDE, y + WIDE):
            at, over, under = split(at, rest, at[:, 1] - line)
            rest = np.concatenate([over, under])
        on = np.abs(at[rest][:, :, 1].mean(1) - y) < WIDE
        add(cloth, at, rest[on], SOLE, np.full(len(at), 0.03))
        rest = rest[~on]
    for line in (-ZIP, ZIP):
        at, over, under = split(at, rest, at[:, 0] - line)
        rest = np.concatenate([over, under])
    mid = at[rest].mean(1)
    on = (np.abs(mid[:, 0]) < ZIP) & (mid[:, 2] > 0)
    outside, zipped = rest[~on], rest[on]
    # The needle went 18 mm from the edge (cloth.gdshader), and only small faces beside it keep that line straight.
    at, inner, hemmed = split(at, outside, from_rim(at, outside) - 0.024)
    add(cloth, at, hemmed, TOP, np.minimum(from_rim(at, np.concatenate([hemmed, inner])), 0.024))
    add(cloth, at, inner, TOP, np.full(len(at), 0.08))
    add(cloth, at, zipped, LEATHER, np.full(len(at), 0.03))


def add(cloth, at, faces, slot, edge):
    if not len(faces): return
    # The outlines stay, for the next piece begins there.
    used, turned = np.unique(fewer(at, faces, 0.1, 0.004, meshoptimizer.SIMPLIFY_LOCK_BORDER), return_inverse=True)
    cloth.add(at[used], turned.reshape(-1, 3), slot, edge[used])


def patch(skin, cloth, base, x0, x1, y0, y1, up, corner=0.010, slot=TOP, thick=None):
    """A piece of cloth sewn on top, with round corners."""
    at, index = base
    mid, half = np.array([(x0 + x1) / 2, (y0 + y1) / 2]), np.array([(x1 - x0) / 2, (y1 - y0) / 2]) - corner
    q = np.abs(at[:, :2] - mid) - half
    f = corner - np.linalg.norm(np.maximum(q, 0), axis=1) - np.minimum(q.max(1), 0)
    at, yes, _ = split(at, index[(at[index][:, :, 2] > 0).all(1)], f)
    at, yes = tidy(at, yes)
    at, yes = tidy(at, fewer(at, yes, 0.3, 0.004))
    n = skin.out(at)
    edge = from_rim(at, yes)
    # It bulges a little, as if something lay in it.
    high = at + n * (up + 0.004 * ramp(edge, 0.0, 0.03))[:, None]
    add(cloth, high, yes, slot, edge)
    there, faces, side = turned_in(high, yes, n, thick or up + 0.0005)
    cloth.add(there, faces, slot, np.full(len(there), 0.002), side)


def lanyard(skin, cloth, wide=0.0085):
    """A band from under the collar down to the badge. It lies on the shoulders and hangs straight from the chest. Gives the point where it ends."""
    end = np.array([0.0, 1.352])
    key = np.array([[0.078, 1.520, -0.030], [0.084, 1.500, 0.020], [0.077, 1.462, 0.075], [0.056, 1.415, 0.12], [0.028, 1.383, 0.14], [0.0025, end[1], 0.15]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(key, axis=0), axis=1))])
    line = CubicSpline(s, key)(np.linspace(0, s[-1], 60))
    # Under the leaves of the collar there is less room than over the vest.
    for k, p in enumerate(line): line[k] = skin.onto(p[None], -0.006 + 0.0095 * float(ramp(1.475 - p[1], 0.0, 0.03)))[0]
    for _ in range(3): line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    # Taut in front: nowhere deeper than the straight line from one high point to the next.
    front = np.flatnonzero(line[:, 2] > 0.06)
    y, z = line[front, 1], line[front, 2]
    hull = [0]
    for i in range(1, len(front)):
        while len(hull) > 1 and (z[hull[-1]] - z[hull[-2]]) * (y[hull[-2]] - y[i]) <= (z[i] - z[hull[-2]]) * (y[hull[-2]] - y[hull[-1]]): hull.pop()
        hull.append(i)
    line[front, 2] = np.maximum(z, np.interp(-y, -y[hull], z[hull]))
    n = skin.out(line)
    way = np.gradient(line, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    across = np.cross(n, way)
    across /= np.linalg.norm(across, axis=1, keepdims=True)
    for sign in (1, -1):
        mirror = np.array([sign, 1, 1])
        rows = np.stack([(line + across * k * wide + n * lift) * mirror for k, lift in ((-1, -0.002), (-1, 0.0), (1, 0.0), (1, -0.002))], 1)
        ways = np.stack([(n + across * k) * mirror for k in (-0.9, -0.25, 0.25, 0.9)], 1)
        many = len(rows)
        i = np.arange(many - 1)[:, None] * 4 + np.arange(3)
        faces = np.concatenate([np.stack([i, i + 1, i + 5], -1), np.stack([i, i + 5, i + 4], -1)]).reshape(-1, 3)
        at = rows.reshape(-1, 3)
        normal = ways.reshape(-1, 3) / np.linalg.norm(ways.reshape(-1, 3), axis=1, keepdims=True)
        f = np.cross(at[faces[:, 1]] - at[faces[:, 0]], at[faces[:, 2]] - at[faces[:, 0]])
        if (f * normal[faces[:, 0]]).sum() < 0: faces = faces[:, ::-1]
        cloth.add(at, faces, TRIM, np.tile([0.0, 0.03, 0.03, 0.0], many), normal)
    last = (line[-1] * [0, 1, 1]) + n[-1] * 0.003
    return last, n[-1]


def block(cloth, mid, half, turn, slot):
    """A small block, for the clip and the tag of the zip."""
    sides = []
    for axis in range(3):
        for sign in (1, -1):
            n = np.zeros(3); n[axis] = sign
            a, b = np.zeros(3), np.zeros(3)
            a[(axis + 1) % 3], b[(axis + 2) % 3] = 1, sign
            sides.append((np.array([n + a * i + b * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), n))
    for corners, n in sides:
        cloth.add(mid + (corners * half) @ turn.T, np.array([[0, 1, 2], [0, 2, 3]]), slot, np.full(4, 0.03), np.tile(turn @ n, (4, 1)))


def sheet():
    """Light and dark, and the relief: the seams at the sides and on the shoulders, and the soft folds of thin cloth."""
    w, h = SHEET
    u, v = (np.arange(w) + 0.5) / w, (np.arange(h) + 0.5) / h
    angle = (u - 0.5) * 2 * np.pi
    y = TALL[0] - v * TALL[1]
    wide, high = 2 * np.pi * 0.165 / w, TALL[1] / h
    dice = np.random.default_rng(11)

    def folds(across, along, lean):
        a = gaussian_filter(dice.normal(size=(h, w)), (along / high, across / wide), mode=("nearest", "wrap"))
        rows = np.arange(h)[:, None]
        a = a[rows, (np.arange(w)[None] + (rows * lean).astype(int)) % w]
        return a / a.std()
    slack = 0.35 + 0.65 * ramp(1.20 - y, 0.0, 0.16)[:, None]
    under_arm = np.exp(-((np.abs(np.abs(angle) - np.pi / 2) / 0.5) ** 2))[None] * np.exp(-((y - 1.20) / 0.09) ** 2)[:, None]
    bump = 0.0011 * folds(0.012, 0.050, 0.18) * slack + 0.0008 * folds(0.030, 0.016, -0.1) * (slack + under_arm) + 0.0003 * folds(0.006, 0.010, 0.0)
    light = np.full((h, w), 0.5) + 0.018 * folds(0.02, 0.05, 0.1)
    side = np.abs(np.abs(angle) - np.pi / 2)[None] * 0.165
    bump -= 0.0016 * np.exp(-(side / 0.0022) ** 2)
    light *= 1 - 0.34 * np.exp(-(side / 0.0016) ** 2)
    for s in (-1, 1): light *= 1 - 0.16 * np.exp(-((side - 0.007) / 0.0009) ** 2) * (0.5 + 0.5 * (np.sin(y / 0.0032 * np.pi) > -0.2))[:, None]
    for line in STRIPS:
        for edge in (line - WIDE, line + WIDE):
            d = np.abs(y - edge)[:, None]
            bump += 0.0006 * ramp(WIDE - np.abs(y - line), -0.0006, 0.0006)[:, None] * 0.5
            light *= 1 - 0.30 * np.exp(-(d / 0.0012) ** 2)
    gy, gx = np.gradient(bump, high, wide)
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    gloss = np.full((h, w), 0.20)
    for line in STRIPS: gloss += 0.42 * (np.abs(y - line) < WIDE)[:, None]
    relief = np.stack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, gloss], -1)
    return np.stack([light, np.zeros_like(light), np.zeros_like(light)], -1), relief


def main():
    art = Path(sys.argv[1])
    fact, part = read(art / "m_polo.cast.bin")
    at = part("at", "<f4", 3).astype(float)
    index = part("index", "<i4", 3)[:, ::-1]
    slot = np.rint(part("color", "<f4", 4)[:, 2] * 10).astype(int)
    bones, weights = part("bones", "<i4", 4), part("weights", "<f4", 4).astype(float)
    shirt = np.isin(slot, (0, 9)) & (np.abs(at[:, 0]) < 0.29)
    worn = shirt | ((slot == 1) & (at[:, 1] > 0.84))
    # The collar lies over the vest and the band.
    low = worn & ~((slot == 9) & (at[:, 1] > 1.43) & (np.abs(at[:, 0]) < 0.14))
    names = fact["bones"]
    arms = np.array([("Arm" in n) for n in names])
    share = (weights * arms[bones]).sum(1)
    skin = Skin(at, index[low[index].all(1)], share > 0.45)

    cloth = Cloth(skin)
    vest(skin, cloth)
    base = skin.mesh(1)
    for x0, x1, y0, y1 in POCKETS:
        patch(skin, cloth, base, x0, x1, y0, y1, 0.0030)
        patch(skin, cloth, base, x0 - 0.003, x1 + 0.003, y1 - 0.030, y1 + 0.003, 0.0085, 0.006, thick=0.002)
    end, out_ = lanyard(skin, cloth)
    turn = np.stack([np.cross([0, 1.0, 0], out_), [0, 1.0, 0], out_ * [0, 0, 1]], 1)
    turn /= np.linalg.norm(turn, axis=0)
    block(cloth, end + [0, -0.007, 0], np.array([0.0052, 0.0085, 0.0022]), turn, SOLE)
    zip_ = skin.onto(np.array([[0.0, NECK_LOW - 0.012, 0.15]]), 0.003)[0]
    block(cloth, zip_, np.array([0.0035, 0.011, 0.0016]), turn, SOLE)

    p, faces, kind, edge, normal = cloth.all()
    near, who = cKDTree(at[shirt]).query(p, 10)
    pull = 1 / (near ** 2 + 0.012 ** 2)
    pull /= pull.sum(1, keepdims=True)
    full = np.zeros((len(p), len(names)))
    for k in range(10):
        for j in range(4): np.add.at(full, (np.arange(len(p)), bones[shirt][who[:, k], j]), pull[:, k] * weights[shirt][who[:, k], j])
    # The clip and the badge under it are stiff and go with one bone, and the band goes over to it toward its end.
    near_end = 1 - ramp(np.linalg.norm(p - end, axis=1), 0.012, 0.10)
    near_end[(kind != TRIM) & ~((kind == SOLE) & (np.abs(p[:, 0]) < 0.006) & (p[:, 1] > NECK_LOW) & (p[:, 2] > end[2] - 0.006))] = 0
    full *= 1 - near_end[:, None]
    full[:, names.index(BADGE_ON)] += near_end
    order = np.argsort(-full, 1)[:, :4]
    side = np.sign(p[:, 0])
    uv = np.stack([0.5 + side * np.abs(np.arctan2(p[:, 0], p[:, 2] - MIDDLE_Z)) / (2 * np.pi), (TALL[0] - p[:, 1]) / TALL[1]], 1)
    # Band, clip and zip have nothing drawn on them: a plain spot high up, as far across as they are wide, so that the relief has a direction.
    plain = (kind == TRIM) | (kind == LEATHER)
    uv[plain] = np.stack([0.25 + p[plain, 0] * 0.01, 0.02 + 0.01 * (1.6 - p[plain, 1])], 1)
    metres = np.stack([np.arctan2(p[:, 0], p[:, 2] - MIDDLE_Z) * 0.165, -p[:, 1]], 1)
    sky = open_sky(p, normal, [(at, index), (p, faces)], reach=0.20, cell=0.005, bias=0.007)
    color = np.stack([sky, np.minimum(edge, 0.08) / 0.08, kind / 10, np.zeros(len(p))], 1)
    facts = {"kind": "over", "sex": "m", "over": "m_polo", "badge_at": [round(float(c), 4) for c in end + [0, -0.016, 0]], "badge_on": BADGE_ON}
    packed = save(art / "m_courier.cast.bin", facts, p, normal, uv, faces, order, np.take_along_axis(full, order, 1), names, color, uv2=metres, lods=coarser(p, faces, (0.45, 0.18), 1.8))
    tone, relief = sheet()
    Image.fromarray((np.clip(tone, 0, 1) * 255).round().astype(np.uint8)).save(art / "m_courier.webp.bin", "WEBP", quality=86, method=6)
    Image.fromarray((np.clip(relief, 0, 1) * 255).round().astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(art / "m_courier_relief.webp.bin", "WEBP", quality=88, method=6)
    inside = skin.far(at[shirt])
    hidden = (neck(at[shirt]) > 0.01) & (arm(at[shirt]) > 0.01) & (at[shirt][:, 1] > HEM + 0.01)
    print("m_courier", len(p), "points", len(faces), "faces", packed // 1024, "KB; the polo is %.1f mm under it at the least" % (-inside[hidden].max() * 1000), facts["badge_at"], facts["badge_on"])


if __name__ == "__main__":
    main()
