"""The guests behind shop windows: pictures by tests/make_guests.gd, made small enough for the game.

    python3 tools/people/guests.py scans ENGINE WORK          furniture from Poly Haven (CC0), by the list of the engine (a tree of Atum World), into WORK/glb
    scp -r WORK/glb nm-macbook:novino-run/guests-haven        to where it is drawn
    sh tools/mac.sh draw WORK/drawn tests/make_guests.gd -- --haven /Users/NM/novino-run/guests-haven
    python3 tools/people/guests.py pack WORK/drawn game/assets/cast/guests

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


def pack(drawn, out):
    out.mkdir(parents=True, exist_ok=True)
    total = 0
    for kind in KINDS:
        for row in ["near", "mid"]:
            path = out / f"{kind}.{row}.bin"
            # `exact` keeps the colour under what cannot be seen.
            small(drawn / f"{kind}.{row}.png").save(path, "WEBP", quality=QUALITY, method=6, exact=True)
            total += path.stat().st_size
    print(f"{len(KINDS) * 2} pictures, {total // 1024} kB")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) == 4 else ""
    if what not in ("scans", "pack"):
        sys.exit(__doc__)
    (scans if what == "scans" else pack)(Path(sys.argv[2]), Path(sys.argv[3]))
