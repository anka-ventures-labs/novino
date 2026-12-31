"""Fetches single avatars of Microsoft Rocketbox (MIT) and shrinks their pictures as they arrive, because the whole library is 4 GB.

    python3 tools/people/fetch.py WORK [avatar ...]

WORK/fbx gets the shapes and WORK/tex the pictures, 2048 points wide. Nothing of WORK belongs in this repository."""
import io
import json
import re
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

COMMIT = "0943055db6ec570bcef9f2c8b41c9e5467c808f9"
RAW = f"https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/{COMMIT}/"
TREE = f"https://api.github.com/repos/microsoft/Microsoft-Rocketbox/git/trees/{COMMIT}?recursive=1"
# Those that lend a face, and those that lend clothes. The rest of the library is not used.
FACES = """Business_Male_02 Male_Adult_09 Male_Adult_10 Military_Male_02 Business_Male_04 Business_Male_07 Male_Adult_02 Male_Adult_07 Male_Adult_08
Female_Adult_03 Female_Adult_11 Sports_Female_02 Medical_Female_01 Female_Adult_06 Female_Adult_07 Female_Adult_10 Female_Party_02 Female_Adult_15 Medical_Female_02
Business_Female_01 Female_Adult_17 Female_Adult_14""".split()
CLOTHES = """Business_Male_06 Male_Adult_01 Male_Adult_14 Male_Adult_17 Male_Adult_20 Sports_Male_04 Police_Male_01 Security_Male_01 Male_Adult_11
Female_Adult_01 Female_Adult_12 Female_Adult_08 Business_Female_02 Female_Adult_05 Female_Adult_09 Pilot_Female_02 Sports_Female_01""".split()

# The two heads whose points all others share. Their expressions are used for everybody (moods.py).
SKULLS = ("Business_Male_04", "Female_Adult_11")


def get(url):
    for wait in (1, 3, 8, 0):
        try:
            return urllib.request.urlopen(url, timeout=60).read()
        except Exception as error:
            if not wait: raise RuntimeError(f"{url}: {error}")
            time.sleep(wait)


def main():
    work = Path(sys.argv[1])
    for d in ("fbx", "tex"): (work / d).mkdir(parents=True, exist_ok=True)
    listing = work / "tree.json"
    if not listing.exists(): listing.write_bytes(get(TREE))
    paths = [t["path"] for t in json.loads(listing.read_text())["tree"]]
    names = sys.argv[2:] or FACES + CLOTHES
    jobs, prefixes = [], {}
    for name in names:
        own = [p for p in paths if re.match(rf"Assets/Avatars/(Adults|Professions)/{name}/", p)]
        for p in own:
            if p.endswith(f"/Export/{name}.fbx"): jobs.append((p, work / "fbx" / f"{name}.fbx"))
            if name in SKULLS and p.endswith(f"/Export/{name}_facial.fbx"): jobs.append((p, work / "fbx" / f"{name}_facial.fbx"))
            m = re.search(r"/Textures/([a-z]+\d+)_((?:head|body|opacity|equipment)_(?:color|normal|specular))(_acu)?\.tga$", p)
            if m and m[2] not in ("opacity_normal", "opacity_specular"):
                # One soldier has a camouflaged and a plain face.
                if name == "Military_Male_02" and m[2] == "head_color" and not m[3]: continue
                prefixes[name] = m[1]
                jobs.append((p, work / "tex" / f"{name}_{m[2]}.webp"))

    def one(job):
        path, out = job
        if out.exists(): return
        data = get(RAW + path)
        if out.suffix == ".fbx": out.write_bytes(data)
        else: Image.open(io.BytesIO(data)).save(out, quality=95, method=2, exact=True, alpha_quality=100)
        print(out.name, flush=True)

    with ThreadPoolExecutor(8) as pool: list(pool.map(one, jobs))


main()
