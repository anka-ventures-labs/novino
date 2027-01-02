#!/usr/bin/env python3
"""Draws the emblems of the made-up firms, schools and estates of Novino (docs/PARODY_SIGNS.md).

    python3 tools/emblems.py                 writes sources/emblems/*.svg and game/data/novino/emblems.json
    python3 tools/emblems.py --sheet X.png   and a sheet of all of them to look at

Every shape below was made here out of circles, lines and polygons. None was traced from a real emblem, and no real one is in this repository. Each is one unit high with its middle in the
origin, y up. Patches of colour never lie over each other: whatever is drawn later is cut out of what is under it, so the game needs one flat mesh and nothing can flicker at a distance.
The result is always the same, to the byte.
"""
import json
import math
import sys
from pathlib import Path

import shapely
from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

HERE = Path(__file__).resolve().parent.parent
ROUND = 10


def dot(x, y, r, ry=None): return affinity.scale(Point(x, y).buffer(r, quad_segs=ROUND), 1, (ry or r) / r)
def line(points, wide, cap="round", join="round"): return LineString(points).buffer(wide / 2, quad_segs=5, cap_style=cap, join_style=join)
def soft(shape, r): return shape.buffer(-r, quad_segs=5).buffer(r, quad_segs=5)
def eased(shape, r): return shape.buffer(r, quad_segs=5).buffer(-2 * r, quad_segs=5).buffer(r, quad_segs=5)


def curve(points, steps=12):
    """A smooth line through points (Catmull and Rom)."""
    p = [points[0], *points, points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            out.append(tuple(0.5 * (2 * p[i][a] + (p[i + 1][a] - p[i - 1][a]) * t + (2 * p[i - 1][a] - 5 * p[i][a] + 4 * p[i + 1][a] - p[i + 2][a]) * t * t
                                    + (3 * p[i][a] - p[i - 1][a] - 3 * p[i + 1][a] + p[i + 2][a]) * t ** 3) for a in (0, 1)))
    return out + [points[-1]]


def blob(points, steps=10):
    """A closed smooth shape through points."""
    n = len(points)
    wide = curve([points[-1], *points, points[0], points[1]], steps)
    return Polygon(wide[steps:steps * (n + 1)]).buffer(0)


def star(x, y, r, inner=0.5, points=5, turn=0.0):
    return Polygon([(x + (r if k % 2 == 0 else r * inner) * math.sin(turn + math.pi * k / points), y + (r if k % 2 == 0 else r * inner) * math.cos(turn + math.pi * k / points)) for k in range(2 * points)])


def shield(wide, high, top=0.0):
    """Flat top with a small rise in the middle, sides that run together in a point."""
    w, h = wide / 2, high / 2
    right = curve([(w, h), (w, 0.05 * h), (w * 0.74, -0.5 * h), (0, -h)], 10)
    left = [(-x, y) for x, y in reversed(right)]
    return Polygon([(0, h + top), *right, *left[1:]]).buffer(0)


def tick(x, y, s, wide):
    """A mark of approval: a short arm down, a long one up."""
    return line([(x - 0.42 * s, y + 0.02 * s), (x - 0.12 * s, y - 0.3 * s), (x + 0.46 * s, y + 0.4 * s)], wide, "flat", "mitre")


# --- the emblems: [colour, shape] from below to above

def veryfast():
    """The tick of VeryFast with its three lines of wind, by the same numbers as on the vehicles (tools/altered/emblem.py)."""
    rows = [Polygon(shape) for shape in vehicles().SHAPES]
    return [["f2f5f8", rows[0]], ["9fc6f2", unary_union(rows[1:])]]


def vehicles():
    sys.path.insert(0, str(HERE / "tools/altered"))
    import emblem
    return emblem


def name(say, letters, spacing, tone):
    """A name as one shape, its capitals one unit high."""
    x, out = 0.0, Polygon()
    for c in say:
        one = Polygon()
        # An inner outline cuts out of the one round it.
        for ring in letters[c]["outlines"]: one = one.symmetric_difference(Polygon(ring).buffer(0))
        out = out.union(affinity.translate(one, x, 0))
        x += letters[c]["advance"] + spacing
    out = out.simplify(0.0025)
    x0, y0, x1, y1 = out.bounds
    return [[tone, affinity.scale(affinity.translate(out, -(x0 + x1) / 2, -(y0 + y1) / 2), 1 / (y1 - y0), 1 / (y1 - y0), origin=(0, 0))]]


def veryfast_name():
    """VERYFAST in the wide letters of the vehicles (Michroma, SIL OFL 1.1)."""
    return name("VERYFAST", vehicles().letters(), 0.05, "f2f5f8")


def verybighomes_name():
    """VERYBIGHOMES in letters that think highly of themselves (Marcellus, SIL OFL 1.1)."""
    return name("VERYBIGHOMES", json.loads((HERE / "sources/emblems/marcellus.json").read_text())["letters"], 0.06, "c9973c")


def verybighomes():
    """A bird that is far too proud of itself and wears the roof of a house as a hat."""
    body = blob([(-0.44, -0.02), (-0.34, -0.3), (-0.06, -0.41), (0.24, -0.33), (0.41, -0.08), (0.35, 0.1), (0.22, 0.2), (0.16, 0.29), (0.02, 0.33), (-0.1, 0.25), (-0.17, 0.1)])
    tail = Polygon([(-0.3, -0.06), (-0.66, 0.22), (-0.6, 0.02), (-0.73, 0.02), (-0.62, -0.11), (-0.7, -0.17), (-0.3, -0.24)])
    wing = blob([(-0.3, 0.0), (-0.04, 0.0), (0.1, -0.13), (-0.08, -0.25), (-0.27, -0.2), (-0.42, -0.06)])
    lines = unary_union([line(curve([(-0.28 + 0.05 * k, -0.04 - 0.055 * k), (-0.08 + 0.02 * k, -0.065 - 0.05 * k), (0.03, -0.12 - 0.035 * k)]), 0.016) for k in range(3)])
    beak = Polygon([(0.16, 0.245), (0.36, 0.335), (0.17, 0.155)])
    eye = line(curve([(0.04, 0.215), (0.08, 0.238), (0.12, 0.222)]), 0.022)
    legs = unary_union([line([(x, -0.36), (x, -0.475)], 0.028) for x in (-0.06, 0.08)] + [line([(x - 0.05, -0.487), (x + 0.07, -0.487)], 0.026) for x in (-0.06, 0.08)])
    hat = Polygon([(-0.16, 0.29), (0.2, 0.34), (0.0, 0.5)])
    chimney = Polygon([(0.06, 0.38), (0.115, 0.385), (0.105, 0.48), (0.05, 0.475)])
    medal = star(0.225, -0.08, 0.085)
    return [["8f6a24", legs], ["c08f35", tail], ["e3b354", body], ["a87826", wing], ["f0cd7e", lines], ["d9622b", beak], ["3a2a12", eye], ["b9352b", chimney], ["b9352b", hat], ["fff3cf", medal]]


def verygoodschool():
    """A school crest whose gold star is much too large for it."""
    edge = affinity.translate(shield(0.8, 0.86), 0, -0.07)
    inside = edge.buffer(-0.03, join_style="mitre")
    blue = inside.intersection(box(-1, -1, 1, -0.02))
    left = Polygon([(0, -0.36), (-0.02, -0.19), (-0.28, -0.14), (-0.28, -0.275)])
    book = unary_union([left, affinity.scale(left, -1, 1, origin=(0, 0))])
    lines = unary_union([line([(s * 0.06, -0.225 - 0.045 * k), (s * 0.235, -0.19 - 0.045 * k)], 0.014) for s in (-1, 1) for k in range(2)])
    gold = star(0, 0.14, 0.37, 0.52)
    shade = gold.intersection(unary_union([Polygon([(0, 0.14), (0.45 * math.sin(a), 0.14 + 0.45 * math.cos(a)), (0.45 * math.sin(a + 0.6283), 0.14 + 0.45 * math.cos(a + 0.6283))]) for a in [2 * math.pi * k / 5 for k in range(5)]]))
    approve = tick(0.0, 0.1, 0.27, 0.062)
    return [["f4f1e8", edge], ["c5222a", inside], ["233a8c", blue], ["f4f1e8", book], ["8a93b8", lines], ["f4f1e8", gold.buffer(0.022, join_style="mitre").intersection(edge.buffer(0.2))], ["f3bf33", gold], ["d99a1c", shade], ["c5222a", approve]]


def veryuni():
    """A seal with a book for a V and a mortarboard for somebody with a very large head."""
    edge = affinity.translate(shield(0.78, 0.8, 0.0), 0, -0.1)
    inside = edge.buffer(-0.034, join_style="mitre")
    page = Polygon([(-0.03, -0.37), (-0.03, -0.24), (-0.205, 0.07), (-0.325, 0.07)])
    vee = unary_union([page, affinity.scale(page, -1, 1, origin=(0, 0)), box(-0.03, -0.37, 0.03, -0.24)])
    board = Polygon([(-0.52, 0.29), (0, 0.5), (0.52, 0.29), (0, 0.08)])
    rim = Polygon([(-0.52, 0.29), (0, 0.08), (0.52, 0.29), (0.52, 0.255), (0, 0.045), (-0.52, 0.255)])
    cord = line([(0, 0.29), (0.37, 0.235), (0.37, 0.06)], 0.022)
    tassel = Polygon([(0.345, 0.08), (0.395, 0.08), (0.42, -0.07), (0.32, -0.07)])
    stars = unary_union([star(x, -0.135 - 0.0 * x, 0.05) for x in (-0.25, 0.25)])
    return [["c39a3f", edge], ["17305c", inside], ["f3efe3", vee], ["c39a3f", stars], ["0d1d3a", rim], ["2a4a82", board], ["e2b84e", cord], ["e2b84e", tassel]]


def verycom():
    """A shopping bag that has had a very good day."""
    bag = Polygon([(-0.36, 0.17), (0.36, 0.17), (0.43, -0.46), (-0.43, -0.46)]).buffer(0.035, quad_segs=5)
    handle = line(curve([(-0.17, 0.12), (-0.155, 0.34), (0.0, 0.45), (0.155, 0.34), (0.17, 0.12)]), 0.055)
    vee = Polygon([(-0.235, 0.06), (-0.105, 0.06), (0, -0.155), (0.105, 0.06), (0.235, 0.06), (0.062, -0.265), (-0.062, -0.265)])
    smile = line(curve([(-0.25, -0.27), (-0.13, -0.365), (0.0, -0.395), (0.13, -0.365), (0.25, -0.27)]), 0.042)
    return [["8f1420", handle], ["d3202e", bag], ["ffffff", vee], ["ffd34d", smile]]


def verybus():
    """The front of a bus that is glad to see you."""
    disc = dot(0, 0, 0.5)
    ears = unary_union([line([(s * 0.27, 0.1), (s * 0.385, 0.13), (s * 0.385, -0.02)], 0.035) for s in (-1, 1)])
    front = box(-0.25, -0.24, 0.25, 0.3).buffer(0.055, quad_segs=5)
    wheels = unary_union([box(x - 0.055, -0.375, x + 0.055, -0.25) for x in (-0.19, 0.19)])
    pane = box(-0.215, 0.015, 0.215, 0.19).buffer(0.025, quad_segs=4)
    eyes = unary_union([dot(x, 0.095, 0.05) for x in (-0.11, 0.11)])
    title = box(-0.17, 0.255, 0.17, 0.315)
    grin = line(curve([(-0.15, -0.1), (-0.08, -0.17), (0.0, -0.195), (0.08, -0.17), (0.15, -0.1)]), 0.04)
    lamps = unary_union([dot(x, -0.13, 0.034) for x in (-0.235, 0.235)])
    return [["107a54", disc], ["eef3ef", ears], ["123f30", wheels], ["ffffff", front], ["123f30", pane], ["ffffff", eyes], ["ffc93c", title], ["107a54", grin], ["ffc93c", lamps]]


def verybright():
    """The sun in dark glasses on a shield."""
    edge = affinity.translate(shield(0.82, 1.0), 0, 0)
    inside = edge.buffer(-0.034, join_style="mitre")
    rays = unary_union([Polygon([(0.255 * math.cos(a - 0.1), 0.09 + 0.255 * math.sin(a - 0.1)), (0.365 * math.cos(a), 0.09 + 0.365 * math.sin(a)), (0.255 * math.cos(a + 0.1), 0.09 + 0.255 * math.sin(a + 0.1))]) for a in [2 * math.pi * k / 14 for k in range(14)]])
    face = dot(0, 0.09, 0.225)
    glass = unary_union([Polygon([(s * 0.02, 0.155), (s * 0.2, 0.155), (s * 0.185, 0.075), (s * 0.13, 0.04), (s * 0.065, 0.045), (s * 0.03, 0.09)]) for s in (-1, 1)] + [box(-0.225, 0.145, 0.225, 0.175)])
    grin = line(curve([(-0.095, 0.0), (0.0, -0.052), (0.115, 0.01)]), 0.025)
    waves = unary_union([line(curve([(x, y + 0.018 * math.sin(x * 34)) for x in [-0.34 + 0.04 * k for k in range(18)]], 3), 0.028) for y in (-0.25, -0.32, -0.39)]).intersection(inside.buffer(-0.03))
    return [["e8d9b0", edge], ["6d1f2b", inside], ["f2b632", rays], ["ffd257", face], ["221a1c", glass], ["7c3a12", grin], ["e8d9b0", waves]]


def gizmopark():
    """A cog with a bright idea."""
    teeth = [affinity.rotate(Polygon([(-0.095, 0.36), (-0.062, 0.5), (0.062, 0.5), (0.095, 0.36)]), 36 * k, origin=(0, 0)) for k in range(10)]
    cog = unary_union([dot(0, 0, 0.405), *teeth])
    hole = dot(0, 0, 0.3)
    bulb = unary_union([dot(0, 0.055, 0.15), Polygon([(-0.12, -0.02), (0.12, -0.02), (0.065, -0.12), (-0.065, -0.12)])])
    foot = unary_union([line([(-0.058, y), (0.058, y)], 0.03) for y in (-0.15, -0.195)])
    wire = line([(-0.055, -0.1), (-0.06, 0.05), (0.0, -0.01), (0.06, 0.05), (0.055, -0.1)], 0.02)
    return [["e9eef2", cog], ["123a5c", hole], ["ffd95c", bulb], ["e9eef2", foot], ["a86a12", wire]]


MADE = {"veryfast": veryfast, "verybighomes": verybighomes, "verygoodschool": verygoodschool, "veryuni": veryuni, "verycom": verycom, "verybus": verybus, "verybright": verybright, "gizmopark": gizmopark,
        "veryfast_name": veryfast_name, "verybighomes_name": verybighomes_name}


def parts(shape):
    return [p for p in (shape.geoms if isinstance(shape, MultiPolygon) or hasattr(shape, "geoms") else [shape]) if isinstance(p, Polygon) and p.area > 2e-5]


def flat(layers):
    """Cuts each shape out of those under it. [[colour, [polygons]]]"""
    out, above = [], Polygon()
    for tone, shape in reversed(layers):
        shape = shape.buffer(0)
        left = shapely.set_precision(shape.difference(above), 1e-4)
        above = above.union(shape)
        out.append([tone, parts(left)])
    return out[::-1], shapely.set_precision(above.buffer(0.0004).buffer(-0.0004), 1e-4)


def mesh(layers):
    """Triangles for each colour, and the closed lines round the whole, for its edge."""
    patches, whole = flat(layers)
    points, known, faces = [], {}, []

    def corner(p):
        key = (round(p[0], 4) + 0.0, round(p[1], 4) + 0.0)
        if key not in known:
            known[key] = len(points) // 2
            points.extend(key)
        return known[key]
    for tone, shapes in patches:
        three = []
        for shape in shapes:
            for t in shapely.constrained_delaunay_triangles(shape).geoms:
                a, b, c = list(t.exterior.coords)[:3]
                if abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) < 1e-7: continue
                if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) < 0: b, c = c, b
                three += [corner(a), corner(b), corner(c)]
        faces.append({"tone": tone, "triangles": three})
    rims = []
    for shape in parts(whole):
        shape = shapely.geometry.polygon.orient(shape)
        for ring in [shape.exterior, *shape.interiors]: rims.append([v for p in list(ring.coords)[:-1] for v in (round(p[0], 4) + 0.0, round(p[1], 4) + 0.0)])
    x0, y0, x1, y1 = whole.bounds
    return {"box": [round(v, 4) for v in (x0, y0, x1, y1)], "points": points, "faces": faces, "rims": rims}


def svg(name, layers):
    patches, whole = flat(layers)
    x0, y0, x1, y1 = whole.bounds
    way = lambda ring: "M" + " ".join(f"{p[0] * 1000:.1f},{-p[1] * 1000:.1f}" for p in list(ring.coords)[:-1]) + "Z"
    rows = [f'<path fill="#{tone}" fill-rule="evenodd" d="{"".join(way(r) for s in shapes for r in [s.exterior, *s.interiors])}"/>' for tone, shapes in patches]
    about = " ".join(MADE[name].__doc__.split())
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0 * 1000 - 20:.0f} {-y1 * 1000 - 20:.0f} {(x1 - x0) * 1000 + 40:.0f} {(y1 - y0) * 1000 + 40:.0f}">\n'
            f"<title>{name}</title>\n<desc>{about} Made by tools/emblems.py for Novino.</desc>\n" + "\n".join(rows) + "\n</svg>\n")


def picture(name, high, back=None, fine=4):
    """An emblem as a picture with PIL, `high` dots high, for sheets that are drawn in Python."""
    from PIL import Image, ImageDraw
    patches, whole = flat(MADE[name]())
    x0, y0, x1, y1 = whole.bounds
    k = high * fine / (y1 - y0)
    im = Image.new("RGBA", (round((x1 - x0) * k), round((y1 - y0) * k)), (*back, 0) if back else (255, 255, 255, 0))
    d = ImageDraw.Draw(im)
    for tone, shapes in patches:
        # A hair wider, so that no gap shows between two patches.
        for shape in parts(unary_union(shapes).buffer(0.6 / k)) if shapes else []:
            mask = Image.new("L", im.size)
            m = ImageDraw.Draw(mask)
            at = lambda ring: [((x - x0) * k, (y1 - y) * k) for x, y in ring.coords]
            m.polygon(at(shape.exterior), fill=255)
            for hole in shape.interiors: m.polygon(at(hole), fill=0)
            im.paste(tuple(int(tone[i:i + 2], 16) for i in (0, 2, 4)) + (255,), (0, 0), mask)
    return im.resize((max(1, round(im.size[0] / fine)), high), Image.LANCZOS)


def main():
    book = {"about": "Written by tools/emblems.py. Do not edit. Emblems one unit high round their middle, y up: corners, triangles for each colour, and the closed lines round the whole."}
    (HERE / "sources/emblems").mkdir(parents=True, exist_ok=True)
    for name, make in MADE.items():
        layers = make()
        book[name] = mesh(layers)
        (HERE / f"sources/emblems/{name}.svg").write_text(svg(name, layers))
        print(name, len(book[name]["points"]) // 2, "corners", sum(len(f["triangles"]) for f in book[name]["faces"]) // 3, "triangles", book[name]["box"])
    (HERE / "game/data/novino/emblems.json").write_text(json.dumps(book, separators=(",", ":")) + "\n")
    if "--sheet" in sys.argv:
        from PIL import Image
        page = Image.new("RGB", (1680, 980), (118, 124, 130))
        for i, name in enumerate(MADE):
            if name.endswith("_name"):
                one = picture(name, 46)
                page.paste(one, (60 + (i - 8) * 800, 905), one)
                continue
            big = picture(name, 300)
            page.paste(big, (i % 4 * 420 + 210 - big.size[0] // 2, i // 4 * 440 + 20), big)
            for k, high in enumerate((64, 32, 16)):
                small = picture(name, high)
                page.paste(small, (i % 4 * 420 + 90 + k * 110, i // 4 * 440 + 345), small)
        page.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__": main()
