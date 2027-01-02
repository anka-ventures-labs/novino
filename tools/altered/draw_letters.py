"""Reads the outlines of a few letters out of a TrueType font, once: python3 tools/altered/draw_letters.py Michroma-Regular.ttf

What it writes, emblem/letters.json, lies in the repository, so nobody needs the font to build the vehicles. One em is 1, y is up. Each letter has its
advance, its outlines as corners and the triangles between these. The font is Michroma (SIL Open Font License 1.1, emblem/Michroma-OFL.txt).
"""
import json
import struct
import sys
from pathlib import Path

WANTED = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -./e"
HERE = Path(__file__).resolve().parent


class Font:
    def __init__(self, path):
        self.b = b = Path(path).read_bytes()
        self.t = {b[12 + i * 16:16 + i * 16].decode(): struct.unpack_from(">II", b, 20 + i * 16) for i in range(struct.unpack_from(">H", b, 4)[0])}
        self.em = struct.unpack_from(">H", b, self.t["head"][0] + 18)[0]
        long_ = struct.unpack_from(">h", b, self.t["head"][0] + 50)[0]
        self.many = struct.unpack_from(">H", b, self.t["maxp"][0] + 4)[0]
        at = self.t["loca"][0]
        self.loca = struct.unpack_from(f">{self.many + 1}I", b, at) if long_ else [2 * v for v in struct.unpack_from(f">{self.many + 1}H", b, at)]
        self.metrics = struct.unpack_from(">H", b, self.t["hhea"][0] + 34)[0]
        cmap = self.t["cmap"][0]
        self.map = {}
        for i in range(struct.unpack_from(">H", b, cmap + 2)[0]):
            at = cmap + struct.unpack_from(">I", b, cmap + 8 + i * 8)[0]
            if struct.unpack_from(">H", b, at)[0] != 4: continue
            n = struct.unpack_from(">H", b, at + 6)[0] // 2
            ends = struct.unpack_from(f">{n}H", b, at + 14)
            starts = struct.unpack_from(f">{n}H", b, at + 16 + 2 * n)
            deltas = struct.unpack_from(f">{n}H", b, at + 16 + 4 * n)
            where = at + 16 + 6 * n
            for k in range(n):
                offset = struct.unpack_from(">H", b, where + 2 * k)[0]
                for c in range(starts[k], min(ends[k], 0xFFFE) + 1):
                    g = struct.unpack_from(">H", b, where + 2 * k + offset + 2 * (c - starts[k]))[0] if offset else c
                    if g or not offset: self.map[c] = (g + deltas[k]) & 0xFFFF

    def advance(self, g):
        return struct.unpack_from(">H", self.b, self.t["hmtx"][0] + 4 * min(g, self.metrics - 1))[0] / self.em

    def outlines(self, g, steps=2):
        b, at = self.b, self.t["glyf"][0] + self.loca[g]
        if self.loca[g] == self.loca[g + 1]: return []
        n = struct.unpack_from(">h", b, at)[0]
        if n < 0: raise ValueError("a letter made of others is not needed here")
        ends = struct.unpack_from(f">{n}H", b, at + 10)
        p = at + 10 + 2 * n
        p += 2 + struct.unpack_from(">H", b, p)[0]
        flags = []
        while len(flags) <= ends[-1]:
            f = b[p]; p += 1
            flags.append(f)
            if f & 8:
                flags += [f] * b[p]; p += 1
        axes = []
        for short, same in ((2, 16), (4, 32)):
            v, out = 0, []
            for f in flags:
                if f & short:
                    v += b[p] if f & same else -b[p]; p += 1
                elif not f & same:
                    v += struct.unpack_from(">h", b, p)[0]; p += 2
                out.append(v / self.em)
            axes.append(out)
        out, start = [], 0
        for end in ends:
            pts = [(axes[0][i], axes[1][i], flags[i] & 1) for i in range(start, end + 1)]
            start = end + 1
            full = []
            for i, q in enumerate(pts):
                r = pts[(i + 1) % len(pts)]
                full.append(q)
                if not q[2] and not r[2]: full.append(((q[0] + r[0]) / 2, (q[1] + r[1]) / 2, 1))
            while not full[0][2]: full = full[1:] + full[:1]
            line, i = [], 0
            while i < len(full):
                a = full[i]
                line.append(a[:2])
                c = full[(i + 1) % len(full)]
                if c[2]:
                    i += 1
                    continue
                e = full[(i + 2) % len(full)]
                for k in range(1, steps):
                    t = k / steps
                    line.append(tuple((1 - t) ** 2 * a[j] + 2 * t * (1 - t) * c[j] + t * t * e[j] for j in (0, 1)))
                i += 2
            out.append(thin(line))
        return out


def thin(line, by=0.006):
    """Without the corners that lie on the line between their neighbours."""
    out = list(line)
    again = True
    while again:
        again = False
        for i in range(len(out)):
            a, b, c = out[i - 1], out[i], out[(i + 1) % len(out)]
            if abs(cross(a, b, c)) <= by * max(((c[0] - a[0]) ** 2 + (c[1] - a[1]) ** 2) ** 0.5, 1e-9):
                out.pop(i)
                again = len(out) > 3
                break
    return out


def cross(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def area(line): return sum(line[i - 1][0] * line[i][1] - line[i][0] * line[i - 1][1] for i in range(len(line))) / 2


def triangles(outlines):
    """Cuts ears. An inner outline is first tied to the outer one that holds it. Returns corners and triangles that turn left."""
    if not outlines: return [], []
    big = max(outlines, key=lambda o: abs(area(o)))
    sign = 1 if area(big) > 0 else -1
    outer = [o if sign > 0 else o[::-1] for o in outlines if area(o) * sign > 0]
    inner = [o if sign > 0 else o[::-1] for o in outlines if area(o) * sign < 0]
    points, tris = [], []
    for ring in outer:
        ring = list(ring)
        mine = [h for h in inner if inside(h[0], ring)]
        for hole in sorted(mine, key=lambda h: -max(p[0] for p in h)):
            k = max(range(len(hole)), key=lambda i: hole[i][0])
            hole = hole[k:] + hole[:k]
            order = sorted(range(len(ring)), key=lambda i: (ring[i][0] - hole[0][0]) ** 2 + (ring[i][1] - hole[0][1]) ** 2)
            edges = [(ring[i - 1], ring[i]) for i in range(len(ring))] + [(hole[i - 1], hole[i]) for i in range(len(hole))]
            for i in order:
                if not any(crossing(ring[i], hole[0], *e) for e in edges): break
            ring = ring[:i + 1] + hole + [hole[0]] + ring[i:]
        base = len(points)
        points += ring
        left = list(range(len(ring)))
        while len(left) > 3:
            best = None
            for i in range(len(left)):
                a, b, c = (ring[left[i - 1]], ring[left[i]], ring[left[(i + 1) % len(left)]])
                if cross(a, b, c) <= 1e-12: continue
                if any(within(ring[k], a, b, c) for k in left if ring[k] not in (a, b, c)): continue
                longest = max((a[0] - c[0]) ** 2 + (a[1] - c[1]) ** 2, 1e-12)
                if best is None or longest < best[0]: best = (longest, i)
            if best is None: break
            i = best[1]
            tris.append([base + left[i - 1], base + left[i], base + left[(i + 1) % len(left)]])
            left.pop(i)
        if len(left) == 3: tris.append([base + k for k in left])
    return points, tris


def inside(p, ring):
    out = False
    for i in range(len(ring)):
        a, b = ring[i - 1], ring[i]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]: out = not out
    return out


def within(p, a, b, c): return cross(a, b, p) >= -1e-12 and cross(b, c, p) >= -1e-12 and cross(c, a, p) >= -1e-12


def crossing(p, q, a, b):
    if p in (a, b) or q in (a, b): return False
    return cross(p, q, a) * cross(p, q, b) < 0 and cross(a, b, p) * cross(a, b, q) < 0


if __name__ == "__main__":
    font = Font(sys.argv[1])
    out = {"about": "Outlines of Michroma by Vernon Adams and the Michroma Project Authors, SIL Open Font License 1.1, see Michroma-OFL.txt. Written by draw_letters.py", "letters": {}}
    for c in WANTED:
        g = font.map[ord(c)]
        lines = font.outlines(g)
        points, tris = triangles(lines)
        whole = sum(area(o) for o in lines)
        made = sum(cross(*(points[k] for k in t)) / 2 for t in tris)
        assert abs(abs(whole) - made) < 1e-4, (c, whole, made)
        r = lambda ps: [[round(x, 5), round(y, 5)] for x, y in ps]
        out["letters"][c] = {"advance": round(font.advance(g), 5), "outlines": [r(o) for o in lines], "points": r(points), "triangles": tris}
    (HERE / "emblem/letters.json").write_text(json.dumps(out, separators=(",", ":")) + "\n")
    print({c: len(v["triangles"]) for c, v in out["letters"].items()})
