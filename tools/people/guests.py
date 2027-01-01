"""The guests behind shop windows: pictures by tests/make_guests.gd, made small enough for the game.

    python3 tools/people/guests.py scans ENGINE WORK          furniture from Poly Haven (CC0), by the list of the engine (a tree of Atum World), into WORK/glb
    scp -r WORK/glb nm-macbook:novino-run/guests-haven        to where it is drawn
    sh tools/mac.sh draw WORK/drawn tests/make_guests.gd -- --haven /Users/NM/novino-run/guests-haven
    python3 tools/people/guests.py pack WORK/drawn game/assets/cast/guests ROOMS

ROOMS is where the engine's pictures of rooms lie (assets/goods/shops/rooms, recipes/goods/rooms.py). Whoever stands at the counter is part of the back wall there, drawn at 160
pixels a metre. The piece of wall round that one is taken from it, freed of them, and given to somebody of ours at twice the size.

Needs Pillow and NumPy, and 200 MB for the scans, which nobody needs afterwards.
"""
import importlib.util
import json
import struct
import sys
from pathlib import Path
from urllib.parse import unquote

KINDS = ["cafe", "restaurant", "salon", "clinic"]
SCANS = """round_wooden_table_02 dining_chair_02 tea_set_01 potted_plant_04 potted_plant_02 WoodenTable_01 bar_chair_round_01 classic_laptop sofa_02
coffee_table_round_01 wooden_table_02 plastic_monobloc_chair_01 wine_bottles_01 painted_wooden_table folding_wooden_stool BarberShopChair_01 multi_cleaner_bottle
potted_plant_01 modern_arm_chair_01 small_wooden_table_01 metal_office_desk medical_box""".split()
SIZE = (1536, 768)
QUALITY = 86


def melted(path):
    """A .gltf with its pictures and numbers in one file: Godot reads nothing beside a model that lies outside of the project."""
    book = json.loads(path.read_text())
    blob = bytearray()
    starts = []

    def add(data):
        blob.extend(bytes(-len(blob) % 4))
        blob.extend(data)
        return len(blob) - len(data)

    for one in book["buffers"]:
        starts.append(add((path.parent / unquote(one["uri"])).read_bytes()))
    for view in book["bufferViews"]:
        view["byteOffset"] = view.get("byteOffset", 0) + starts[view["buffer"]]
        view["buffer"] = 0
    for one in book.get("images", []):
        data = (path.parent / unquote(one.pop("uri"))).read_bytes()
        book["bufferViews"].append({"buffer": 0, "byteOffset": add(data), "byteLength": len(data)})
        one["bufferView"] = len(book["bufferViews"]) - 1
        one["mimeType"] = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
    blob.extend(bytes(-len(blob) % 4))
    book["buffers"] = [{"byteLength": len(blob)}]
    head = json.dumps(book, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head
            + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def scans(engine, work):
    spec = importlib.util.spec_from_file_location("polyhaven", engine / "tools/polyhaven.py")
    haven = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(haven)
    haven.AGENT = "asset-fetch/1.0"
    book = json.loads((engine / "recipes/goods/polyhaven_rooms.json").read_text())
    (work / "scans").mkdir(parents=True, exist_ok=True)
    (work / "glb").mkdir(exist_ok=True)
    (work / "scans/polyhaven.json").write_text(json.dumps({name: book[name] for name in SCANS}))
    haven.restore(work / "scans")
    for path in sorted((work / "scans").glob("*/*.gltf")):
        (work / "glb" / (path.parent.name + ".glb")).write_bytes(melted(path))
    gone = [name for name in SCANS if not (work / "glb" / (name + ".glb")).exists()]
    if gone:
        sys.exit("Scans are missing: " + " ".join(gone))


def small(path):
    """Half the size. What Godot draws before nothing is darker by its own alpha, so it is averaged like that and made light again. And colour goes on past the
    edge, or the smaller pictures of a far window would have a dark seam round everybody."""
    import numpy as np
    from PIL import Image
    image = np.asarray(Image.open(path).convert("RGBA"), dtype=np.float32) / 255
    by = image.shape[1] // SIZE[0]
    if image.shape != (SIZE[1] * by, SIZE[0] * by, 4):
        sys.exit(f"{path.name} is {image.shape[1]} by {image.shape[0]}")
    image[..., :3] = np.where(image[..., :3] < 0.04045, image[..., :3] / 12.92, ((image[..., :3] + 0.055) / 1.055) ** 2.4)
    image = image.reshape(SIZE[1], by, SIZE[0], by, 4).mean((1, 3))
    alpha = image[..., 3:]
    levels = [image]
    while levels[-1].shape[0] % 2 == 0:
        last = levels[-1]
        levels.append(last.reshape(last.shape[0] // 2, 2, last.shape[1] // 2, 2, 4).mean((1, 3)))
    past = levels[-1]
    for level in reversed(levels[:-1]):
        past = past.repeat(2, 0).repeat(2, 1)
        past = level + past * (1 - level[..., 3:])
    colour = np.clip(past[..., :3] / np.maximum(past[..., 3:], 1e-4), 0, 1)
    colour = np.where(colour < 0.0031308, colour * 12.92, 1.055 * colour ** (1 / 2.4) - 0.055)
    out = np.concatenate([colour, alpha], 2)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


# Where the pieces lie in a back wall of 768 by 384 pixels, each 128 by 192: left and upper edge. Then the boxes of it that the one who is drawn there covers, and how emptied() fills
# each of them: None for plain wall, or the columns that show what would be seen there, slats, tiles or a poster. And the boxes of pots that stand before them.
COUNTERS = {
    "cafe": ((448, 32), [((474, 113, 556, 165), None), ((472, 165, 554, 224), (240, 304))], []),
    "restaurant": ((323, 51), [((364, 95, 408, 128), None), ((320, 128, 448, 243), (448, 576))], [(315, 208, 358, 243), (329, 202, 343, 209), (408, 211, 456, 243), (423, 207, 441, 212), (428, 199, 436, 208)]),
    "clinic": ((356, 30), [((368, 138, 377, 168), (368, 377, -30, 0.956)), ((377, 84, 440, 168), (382, 397, 128)), ((440, 138, 472, 168), (288, 320, 0, 0.93)), ((364, 168, 476, 222), None)], []),
}


def counters(drawn, rooms):
    """Twelve pieces of 256 by 384 pixels in one picture of two rows, and the book of them."""
    import numpy as np
    from PIL import Image
    people = [np.asarray(small(drawn / f"counter.{k}.png"), dtype=np.float32) / 255 for k in range(2)]
    sheet = np.zeros((SIZE[1], SIZE[0], 4), dtype=np.float32)
    sheet[..., 3] = 1
    book = {"about": "Who stands behind the counters, for Fronts.guests(): left and upper edge as shares of the back wall, the first picture of counter.bin, and how many."}
    for n, (kind, (at, gone, before)) in enumerate(COUNTERS.items()):
        wall = np.asarray(Image.open(rooms / f"{kind}.back.bin").convert("RGB"), dtype=np.float32) / 255
        clean = emptied(wall, gone, before)
        box = (at[0], at[1], at[0] + 128, at[1] + 192)
        large = lambda image: np.asarray(Image.fromarray((image * 255 + 0.5).astype(np.uint8)).crop(box).resize((256, 384), Image.LANCZOS), dtype=np.float32) / 255
        empty, full = large(clean), large(wall)
        stands = np.zeros(wall.shape[:2], dtype=np.float32)
        for a, b, c, d in before:
            stands[b:d, a:c] = (np.abs(wall - clean).sum(-1) < 1e-6)[b:d, a:c]
        stands = large(np.repeat(stands[..., None], 3, 2))[..., :1]
        for k in range(4):
            i = n * 4 + k
            x = (i % 6) * 256
            one = people[i // 6][:384, x:x + 256]
            seen = one[..., 3:] * (1 - stands)
            piece = empty * (1 - seen) + one[..., :3] * seen
            y = (i // 6) * 384
            sheet[y:y + 384, x:x + 256, :3] = piece * (1 - stands) + full * stands
        book[kind] = [at[0] / 768, at[1] / 384, n * 4, 4]
    return Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA"), book


def emptied(wall, gone, before):
    """The wall without whoever stands there. Each box in turn is drawn on from both of its sides where the wall is plain (None); or taken from elsewhere (from and to
    which column, over and over, how many rows away, how much lighter); or the row above it goes on down and darkens as some columns do that nobody hides (from, to, as
    far down as they are seen). What stands in the boxes `before` stays as it is."""
    import numpy as np
    out = wall.copy()
    for (a, b, c, d), other in gone:
        if other is None:
            left, right = out[b:d, a - 3:a].mean(1, keepdims=True), out[b:d, c:c + 3].mean(1, keepdims=True)
            t = ((np.arange(a, c) - a + 0.5) / (c - a))[None, :, None]
            out[b:d, a:c] = left * (1 - t) + right * t
        elif len(other) == 3:
            start, end, seen = other
            slope, level = np.polyfit(np.arange(b - 1, seen), wall[b - 1:seen, start:end].mean((1, 2)), 1)
            lies = level + slope * np.arange(b - 1, d)
            out[b:d, a:c] = out[b - 3:b, a:c].mean(0)[None] * (lies[1:] / lies[0])[:, None, None]
        else:
            start, end, y, light = (*other, 0, 1.0)[:4] if len(other) == 2 else other
            out[b:d, a:c] = out[b + y:d + y, start + (np.arange(a, c) - a) % (end - start)] * light
    for a, b, c, d in before:
        # A pot, rounder than its box.
        y, x = np.mgrid[b:d, a:c]
        pot = ((x - (a + c) / 2) / ((c - a) / 2)) ** 4 + ((y - d) / (d - b)) ** 8 < 1
        out[b:d, a:c][pot] = wall[b:d, a:c][pot]
    return out


def pack(drawn, out, rooms):
    out.mkdir(parents=True, exist_ok=True)
    total = 0
    for kind in KINDS:
        for row in ["near", "mid", "near.2", "mid.2"]:
            path = out / f"{kind}.{row}.bin"
            # `exact` keeps the colour under what cannot be seen.
            small(drawn / f"{kind}.{row}.png").save(path, "WEBP", quality=QUALITY, method=6, exact=True)
            total += path.stat().st_size
    sheet, book = counters(drawn, rooms)
    sheet.save(out / "counter.bin", "WEBP", quality=QUALITY, method=6, exact=True)
    (out / "counter.json").write_text(json.dumps(book, indent=1) + "\n")
    total += (out / "counter.bin").stat().st_size
    print(f"{len(KINDS) * 4 + 1} pictures, {total // 1024} kB")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if (what, len(sys.argv)) not in (("scans", 4), ("pack", 5)):
        sys.exit(__doc__)
    (scans if what == "scans" else pack)(*map(Path, sys.argv[2:]))
