"""Restores the private studio (V34, which holds all 110 performers) outside this repository. Nothing of it may ever be committed here.

    python3 tools/people/studio/restore.py /Volumes/NovinoBuild/cast32/studio

It needs a GitHub login with access to the private asset repository. Git LFS itself is not needed: the volumes are asked for over HTTPS with the login
that git already has, which is neither printed nor stored. The way to do that was first written for Veil (tools/workshop/cast32/build.py), same owner.
About 1.2 GB come down, and as much again is unpacked. What is there already is checked and not fetched again.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import urllib.request
from base64 import b64encode
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = "github.com/anka-ventures-labs/atum-world-assets.git"
BRANCH, PIN = "studio/restore-v34", "d951b6d712cfad538a496c515156f72247f9f6f5"
SKIP = ("review", "tools")


def digest(path):
    with open(path, "rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def tree(work):
    """The small files of the pinned commit. The large ones stay pointers."""
    git, source = work / "git34", work / "assets34"
    quiet = dict(os.environ, GIT_LFS_SKIP_SMUDGE="1")
    if not (source / "Volumes.json").is_file():
        subprocess.run(["git", "clone", "-q", "--bare", "--depth=1", "--single-branch", "--branch", BRANCH, "https://" + REPO, git], check=True, env=quiet)
        source.mkdir(parents=True, exist_ok=True)
        archive = subprocess.run(["git", "-C", git, "archive", PIN], check=True, capture_output=True, env=quiet).stdout
        subprocess.run(["tar", "x", "-C", source], input=archive, check=True)
    return source


def fetch(source):
    volumes = [v for v in json.loads((source / "Volumes.json").read_text())["volumes"].values() if v["type"] not in SKIP]
    missing = {v["oid"]: v for v in volumes if not (source / v["path"]).is_file() or (source / v["path"]).stat().st_size != v["bytes"]}
    if not missing:
        return
    asked = subprocess.run(["git", "credential", "fill"], input=f"protocol=https\nhost=github.com\npath={REPO.split('/', 1)[1]}\n\n",
                           capture_output=True, text=True, check=True).stdout
    login = dict(line.split("=", 1) for line in asked.splitlines() if "=" in line)
    basic = b64encode(f"{login['username']}:{login['password']}".encode()).decode()
    kind = "application/vnd.git-lfs+json"
    body = dict(operation="download", transfers=["basic"], objects=[dict(oid=v["oid"], size=v["bytes"]) for v in missing.values()])
    ask = urllib.request.Request(f"https://{REPO}/info/lfs/objects/batch", json.dumps(body).encode(),
                                 {"Accept": kind, "Content-Type": kind, "Authorization": "Basic " + basic})

    def one(item):
        volume = missing[item["oid"]]
        path = source / volume["path"]
        link = item["actions"]["download"]
        part = path.with_suffix(".part")
        with urllib.request.urlopen(urllib.request.Request(link["href"], headers=link.get("header", {})), timeout=60) as come, part.open("wb") as out:
            shutil.copyfileobj(come, out, 1 << 20)
        if digest(part) != item["oid"]:
            raise SystemExit("Broken download: " + path.name)
        part.replace(path)
        print(path.name, volume["bytes"] >> 20, "MB", flush=True)

    with ThreadPoolExecutor(6) as pool:
        list(pool.map(one, json.load(urllib.request.urlopen(ask, timeout=60))["objects"]))


def main():
    work = Path(sys.argv[1]).resolve()
    if Path(__file__).resolve().parents[3] in [work, *work.parents]:
        sys.exit("The studio is private and must lie outside this repository.")
    source = tree(work)
    fetch(source)
    if not (work / "restored").exists():
        subprocess.run([sys.executable, "-B", source / "Restore.py", work / "restored", "--game-only"], check=True)
    print("The studio is in", work / "restored/v34/app")


if __name__ == "__main__":
    main()
