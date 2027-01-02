#!/usr/bin/env python3
"""Draws the street names, the bus stops and the chargers of the town with the made-up names, on a sheet with the size and the cells of the town's own.

    python3 tools/parody_plates.py BASE OUT.png [--compare OLD.png]      BASE: the built town, the folder that has data/ground/set.json

data/ground/set.json says which cell a plate takes from the sheet (tools/furniture.py). It belongs to the built town and stays as it is, so nothing is set anew and the sheet takes no more memory
than before. Road signs are taken over dot for dot. tests/pack_plates.gd turns the picture into game/data/novino/signs.bin for the graphics card.
"""
import io
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter, ImageFont

import emblems
import furniture_signs as old
from brands import rename

FINE = old.FINE
# Words that no line may break between.
TOGETHER = ["Ký túc xá", "Thương mại", "Dịch vụ", "Điểm đỗ xe buýt", "Làng nghề", "làng nghề", "Nhà máy Sữa", "Đối diện"]


def fitted(d, text, high, wide):
    """The largest size up to `high` at which a line is no wider than `wide`."""
    size = int(high)
    while size > 10:
        a = d.textbbox((0, 0), text, font=ImageFont.truetype(old.FONT, size))
        if a[2] - a[0] <= wide: break
        size -= 1
    return size


def halves(d, text, high, wide):
    """A name in one line if it stays large that way, or else in the two that stay largest."""
    one = fitted(d, text, high, wide)
    if one >= 0.8 * high: return [text], one
    for whole in TOGETHER: text = text.replace(whole, whole.replace(" ", "\u00a0"))
    words = text.split(" ")
    best = ([text], one)
    for k in range(1, len(words)):
        two = [" ".join(words[:k]), " ".join(words[k:])]
        size = min(fitted(d, line, 0.86 * high, wide) for line in two)
        if size > best[1]: best = (two, size)
    return best


def line(d, text, x, y, size, tone):
    """Its capitals have their middle in y, whatever accents stand above them."""
    font = ImageFont.truetype(old.FONT, size)
    a = d.textbbox((0, 0), text, font=font)
    h = d.textbbox((0, 0), "H", font=font)
    d.text((x - (a[0] + a[2]) / 2, y - (h[1] + h[3]) / 2), text, font=font, fill=(*tone, 255))


def street(name):
    im, d = old.blank(512, 160, old.BLUE)
    w, h = im.size
    d.rectangle([10, 10, w - 11, h - 11], outline=(*old.WHITE, 255), width=9)
    kind, rest = ("ĐƯỜNG", name[6:]) if name.startswith("Đường ") else ("PHỐ", name[4:]) if name.startswith("Phố ") else ("", name)
    if kind: line(d, kind, w / 2, 0.25 * h, int(0.2 * h), old.WHITE)
    rest = rest.upper()
    line(d, rest, w / 2, (0.655 if kind else 0.54) * h, fitted(d, rest, (0.44 if kind else 0.5) * h, 0.88 * w), old.WHITE)
    return old.done(im)


def stop(name, routes):
    im, d = old.blank(512, 256, old.WHITE)
    w, h = im.size
    band = 0.3 * h
    d.rectangle([0, 0, w, band], fill=(*old.GREEN, 255))
    mark = emblems.picture("verybus", int(band * 0.9), fine=2)
    im.alpha_composite(mark, (int(0.02 * w), int(band * 0.05)))
    line(d, "ĐIỂM DỪNG XE BUÝT", 0.56 * w, 0.165 * h, fitted(d, "ĐIỂM DỪNG XE BUÝT", 0.17 * h, 0.8 * w), old.WHITE)
    lines, size = halves(d, name, 0.18 * h, 0.94 * w)
    if len(lines) == 1: line(d, lines[0], w / 2, 0.52 * h, size, old.BLACK)
    else:
        for k, one in enumerate(lines): line(d, one, w / 2, (0.44 + 0.18 * k) * h, size, old.BLACK)
    line(d, routes, w / 2, 0.84 * h, int(0.19 * h), old.GREEN)
    return old.done(im)


def charger():
    """Full, and by whom: the tick of VeryFast over its name."""
    im, d = old.blank(128, 256, (22, 26, 30))
    w, h = im.size
    d.rectangle([10, 10, w - 10, 120 * FINE], fill=(18, 96, 74, 255))
    line(d, "100%", w / 2, 65 * FINE, 120, old.WHITE)
    mark = emblems.picture("veryfast", 60 * FINE, fine=2)
    im.alpha_composite(mark, ((w - mark.size[0]) // 2, 136 * FINE))
    says = emblems.picture("veryfast_name", 32, fine=3)
    says = says.resize((int(w * 0.92), int(says.size[1] * w * 1.15 / says.size[0])), Image.LANCZOS)
    # A stroke thinner than a dot of the sheet would be gone.
    says = Image.merge("RGBA", [*says.split()[:3], says.split()[3].filter(ImageFilter.MaxFilter(5))])
    im.alpha_composite(says, ((w - says.size[0]) // 2, 218 * FINE))
    return old.done(im)


def sheet(base):
    plan = json.loads((base / "data/ground/set.json").read_text())
    was = Image.open(io.BytesIO((base / "data/ground/signs.bin").read_bytes())).convert("RGBA")
    wide, deep = was.size[0] * 2, was.size[1] * 2
    page = Image.new("RGBA", (wide, deep))
    big = np.asarray(was.resize((wide, deep), Image.BILINEAR)).astype(float)
    report = []
    for name, cell in zip(plan["names"], plan["cells"]):
        x, y, w, h = round(cell[0] * wide), round(cell[1] * deep), round(cell[2] * wide), round(cell[3] * deep)
        if name == "charger": im = charger()
        elif name.startswith("name "): im = street(rename(name[5:]))
        elif name.startswith("stop "):
            # Which lines stop there was read off the map of bus routes and stands only on the old plate: whichever of the two looks more like it.
            there = big[y + int(0.66 * h):y + int(0.92 * h), x:x + w, :3]
            test = []
            for lines in ("OCP 1 · OCP 2", "E01 · E02"):
                page_ = Image.new("RGBA", (w, h), (*old.WHITE, 255))
                one = old.Sheet()
                old.stop_plate(one, "x", lines)
                page_.paste(one.cells[0][1], (0, 0))
                test.append(np.abs(np.asarray(page_).astype(float)[int(0.66 * h):int(0.92 * h), :, :3] - there).mean())
            routes = "MBP 1 · MBP 2" if test[0] < test[1] else "E01 · E02"
            im = stop(rename(name[5:]), routes)
            report.append((name[5:], rename(name[5:]), routes, [round(t, 1) for t in test]))
        else: continue
        assert im.size == (w, h), (name, im.size, (w, h))
        page.paste(im, (x, y))
    page = page.resize(was.size, Image.LANCZOS)
    # Road signs stay as they are, dot for dot.
    for name, cell in zip(plan["names"], plan["cells"]):
        if name.startswith(("name ", "stop ")) or name == "charger": continue
        x, y, w, h = (round(cell[k] * was.size[k % 2]) for k in range(4))
        page.paste(was.crop((x, y, x + w, y + h)), (x, y))
    return page, was, plan, report


def main():
    page, was, plan, report = sheet(Path(sys.argv[1]))
    page.save(sys.argv[2])
    for row in report: print(*row, sep="  |  ")
    print({rename(n[5:]) for n in plan["names"] if n.startswith("name ")})
    if "--compare" in sys.argv: was.save(sys.argv[sys.argv.index("--compare") + 1])


if __name__ == "__main__": main()
