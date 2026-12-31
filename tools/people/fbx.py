"""Reads the shape, skeleton and weights of a Rocketbox avatar from its binary FBX, without any program that opens one.

    avatar = Avatar("work/fbx/Male_Adult_10.fbx")
    avatar.parts      {"head": Part, "body": Part, "opacity": Part}. at, normal, uv (V down), index (counterclockwise), bones, weights
    avatar.moved("AU_12_LipCornerPuller")       what a point does in one of the 170 shapes of a <name>_facial.fbx
    avatar.names, avatar.parents, avatar.bind   the skeleton as it stands in the bind pose

Metres, Y up, facing +Z, as the figures of the game."""
import struct
import zlib
from pathlib import Path

import numpy as np


def _nodes(data):
    """The tree of a binary FBX as nested (name, values, children)."""
    version = struct.unpack_from("<I", data, 23)[0]
    head, size = ("<QQQB", 25) if version >= 7500 else ("<IIIB", 13)
    plain = {"Y": "<h", "C": "<?", "I": "<i", "F": "<f", "D": "<d", "L": "<q"}
    many = {"f": "<f4", "d": "<f8", "l": "<i8", "i": "<i4", "b": "<i1"}

    def read(at):
        end, count, _, n = struct.unpack_from(head, data, at)
        if end == 0: return None, at + size
        name = data[at + size:at + size + n].decode()
        at += size + n
        values = []
        for _ in range(count):
            kind = chr(data[at])
            at += 1
            if kind in plain:
                values.append(struct.unpack_from(plain[kind], data, at)[0])
                at += struct.calcsize(plain[kind])
            elif kind in many:
                length, packed, room = struct.unpack_from("<III", data, at)
                at += 12
                blob = data[at:at + room]
                values.append(np.frombuffer(zlib.decompress(blob) if packed else blob, many[kind], length))
                at += room
            else:
                length = struct.unpack_from("<I", data, at)[0]
                values.append(data[at + 4:at + 4 + length])
                at += 4 + length
        kids = []
        while at < end:
            kid, at = read(at)
            if kid is None: break
            kids.append(kid)
        return (name, values, kids), end

    out, at = [], 27
    while at < len(data):
        node, at = read(at)
        if node is None: break
        out.append(node)
    return out


def _kid(node, name):
    return next((k for k in node[2] if k[0] == name), None)


def _name(value):
    return value.split(b"\0")[0].decode(errors="replace")


class Avatar:
    def __init__(self, path):
        top = {n[0]: n for n in _nodes(Path(path).read_bytes())}
        things = {n[1][0]: n for n in top["Objects"][2] if n[1] and isinstance(n[1][0], int)}
        up, down = {}, {}
        for c in top["Connections"][2]:
            if c[1][0] == b"OO":
                up.setdefault(c[1][1], []).append(c[1][2])
                down.setdefault(c[1][2], []).append(c[1][1])
        clusters = [n for n in things.values() if n[0] == "Deformer" and n[1][2] == b"Cluster"]
        # The bones stand Y up already, in centimetres.
        turn = np.diag([0.01, 0.01, 0.01, 1.0])
        limbs = {i: _name(n[1][1]) for i, n in things.items() if n[0] == "Model" and n[1][2] in (b"LimbNode", b"Null", b"Root", b"Limb")}
        world = {}
        for c in clusters:
            bone = next(i for i in down[c[1][0]] if i in things and things[i][0] == "Model")
            world[bone] = turn @ np.asarray(_kid(c, "TransformLink")[1][0]).reshape(4, 4).T
            limbs.setdefault(bone, _name(things[bone][1][1]))
        ids = [i for i in limbs if i in world]
        self.names = [limbs[i].replace("Bip01 ", "") for i in ids]
        self.at = {n: k for k, n in enumerate(self.names)}
        self.bind = np.stack([world[i] for i in ids])
        # Without the scale of the units: a bone is a place and three directions.
        for m in self.bind: m[:3, :3] /= np.linalg.norm(m[:3, :3], axis=0)
        self.parents = []
        for i in ids:
            p = next((q for q in up.get(i, []) if q in limbs), None)
            while p is not None and p not in world: p = next((q for q in up.get(p, []) if q in limbs), None)
            self.parents.append(ids.index(p) if p is not None else -1)
        self.parts, self.points = {}, {}
        self.shapes = {_name(g[1][1]): g for g in things.values() if g[0] == "Geometry" and g[1][2] == b"Shape"}
        for g in things.values():
            if g[0] != "Geometry" or not _kid(g, "PolygonVertexIndex"): continue
            self._mesh(g, things, up, down, ids, turn, world)
        # Female_Adult_14 hangs 1.19 m under her own skeleton.
        low = min(p["at"][:, 1].min() for p in self.parts.values())
        if low < -0.1:
            for p in self.parts.values(): p["at"][:, 1] -= low

    def _mesh(self, g, things, up, down, ids, turn, world):
        at = np.asarray(_kid(g, "Vertices")[1][0]).reshape(-1, 3)
        poly = np.asarray(_kid(g, "PolygonVertexIndex")[1][0]).copy()
        ends = poly < 0
        poly[ends] = ~poly[ends]
        # Which face each corner belongs to, and a fan of triangles for each face.
        starts = np.concatenate([[0], np.flatnonzero(ends)[:-1] + 1])
        sizes = np.flatnonzero(ends) + 1 - starts
        tri, face = [], []
        for f, (s, n) in enumerate(zip(starts, sizes)):
            for k in range(1, n - 1):
                tri.append((s, s + k, s + k + 1))
                face.append(f)
        tri, face = np.array(tri), np.array(face)

        def layer(kind, values, index):
            node = _kid(g, kind)
            v = np.asarray(_kid(node, values)[1][0])
            v = v.reshape(-1, 2 if values == "UV" else 3)
            how = _kid(node, "MappingInformationType")[1][0]
            i = _kid(node, index)
            i = np.asarray(i[1][0]) if i else None
            corner = np.arange(len(poly)) if how == b"ByPolygonVertex" else poly
            return v[i[corner]] if i is not None else v[corner]

        normal, uv = layer("LayerElementNormal", "Normals", "NormalsIndex"), layer("LayerElementUV", "UV", "UVIndex")
        # Weights, and where the bind pose puts each point.
        count = len(at)
        bones, weights, total = np.zeros((count, 12), int), np.zeros((count, 12)), np.zeros(count, int)
        place, turned = np.zeros((count, 3)), np.zeros((count, 3, 3))
        whole = np.concatenate([at, np.ones((count, 1))], 1)
        for skin in down.get(g[1][0], []):
            if skin not in things or things[skin][0] != "Deformer": continue
            for c in down[skin]:
                node = things[c]
                if not _kid(node, "Indexes"): continue
                bone = next(i for i in down[c] if i in things and things[i][0] == "Model")
                i, w = np.asarray(_kid(node, "Indexes")[1][0]), np.asarray(_kid(node, "Weights")[1][0])
                # Transform takes the mesh into the bone, TransformLink the bone into the world.
                m = turn @ np.asarray(_kid(node, "TransformLink")[1][0]).reshape(4, 4).T @ np.asarray(_kid(node, "Transform")[1][0]).reshape(4, 4).T
                bones[i, total[i]] = ids.index(bone)
                weights[i, total[i]] = w
                total[i] += 1
                place[i] += w[:, None] * (whole[i] @ m.T)[:, :3]
                turned[i] += w[:, None, None] * m[:3, :3]
        loose = total == 0        # a few points of the library hang on nothing
        assert not loose[poly].any() or loose.mean() < 0.02, "points without a bone"
        weights[loose, 0] = 1
        place[loose] = (whole[loose] @ np.array([[0.01, 0, 0, 0], [0, 0, 0.01, 0], [0, -0.01, 0, 0], [0, 0, 0, 1]]).T)[:, :3]
        turned[loose] = [[0.01, 0, 0], [0, 0, 0.01], [0, -0.01, 0]]
        s = weights.sum(1)
        place /= s[:, None]
        weights /= s[:, None]
        models = [m for m in up[g[1][0]] if m in things and things[m][0] == "Model"]
        paints = [_name(things[i][1][1]) for i in down.get(models[0], []) if i in things and things[i][0] == "Material"]
        node = _kid(g, "LayerElementMaterial")
        of = np.asarray(_kid(node, "Materials")[1][0])
        of = np.repeat(of, len(sizes)) if len(of) == 1 else of
        way = np.einsum("nab,nb->na", turned[poly], normal)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-12)
        for k, paint in enumerate(paints):
            mine = tri[of[face] == k]
            if not len(mine): continue
            corner = np.unique(mine)
            key = np.concatenate([poly[corner, None], np.round(uv[corner] * 8192), np.round(way[corner] * 64)], 1)
            _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            to = np.zeros(len(poly), int)
            to[corner] = inv.ravel()
            c = corner[first]
            order = np.argsort(-weights[poly[c]], 1)[:, :4]
            w = np.take_along_axis(weights[poly[c]], order, 1)
            word = next((q for q in ("head", "opacity", "body", "equipment", "hat", "glasses") if q in paint.lower()), paint)
            self.points[word] = (poly[c], turned[poly[c]])
            part = dict(at=place[poly[c]], normal=way[c], uv=uv[c] * [1, -1] + [0, 1], index=to[mine], bones=np.take_along_axis(bones[poly[c]], order, 1), weights=w / w.sum(1, keepdims=True))
            assert word not in self.parts, (word, paints)
            self.parts[word] = part

    def moved(self, shape, word="head"):
        """How far each point of a part goes with one of the shapes that only the _facial files have, in metres."""
        g, (point, turned) = self.shapes[shape], self.points[word]
        i = np.asarray(_kid(g, "Indexes")[1][0])
        by = np.zeros((max(point.max(), i.max()) + 1, 3))
        by[i] = np.asarray(_kid(g, "Vertices")[1][0]).reshape(-1, 3)
        return np.einsum("nab,nb->na", turned, by[point])


if __name__ == "__main__":
    import sys
    for f in sys.argv[1:]:
        a = Avatar(f)
        print(Path(f).stem, len(a.names), {k: (len(p["at"]), len(p["index"]), p["at"].min(0).round(2).tolist(), p["at"].max(0).round(2).tolist()) for k, p in a.parts.items()})
        n = [a.names.index(k) for k in ("Pelvis", "Head", "L Hand", "L Foot", "R Hand")]
        print("  ", {a.names[k]: a.bind[k, :3, 3].round(3).tolist() for k in n})
