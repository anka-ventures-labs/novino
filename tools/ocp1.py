#!/usr/bin/env python3
"""Pin Hanoi's place files. Seed the host and Atum once, then leave them alone."""
import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys
import tarfile
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / "ocp1.lock.json"
REPO = "https://github.com/minhnkn22/wanderlust"
REF = "origin/feat/ocean-park"
PREFIX = "hanoi/"
SEEDS = {".gitignore", "engine.py", "CREDITS.md", "try.json", "tools/try.sh", "tools/all.sh",
         "game/place/driving.gd", "game/place/life.gd",
         # Novino's own light, ground, words and key list since 2026-12-31. A later Hanoi never overwrites them.
         "game/place/finish.gd", "game/place/furniture.gd", "game/place/ground.gd", "game/place/hud.gd",
         "game/place/landmarks.gd", "game/place/sound.gd", "game/data/finish.json", "game/data/furniture.json",
         "game/main.gd", "game/main.tscn", "game/project.godot", "game/export_presets.cfg",
         # Asks since 2027-01-01 what stands before each shop as well.
         "tests/shops.gd",
         # Since 2027-01-01 the lawn that runs out into the sand has blades, and haze begins behind the street.
         "game/place/sand.gdshader", "tests/start.gd",
         # Name the altered vehicles since 2027-01-02 (OR-23).
         "tests/vehicle_pass.gd", "tests/vehicle_route.gd", "tests/vehicles.md"}
RESERVED = {"tools/disk.sh", "tools/godot.sh", "tools/ocp1.py", "tools/stage_story.py",
            "tests/check_story.py"}
PLACE = ("sources/", "research/", "tools/", "tests/", "game/data/", "game/assets/", "game/place/")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def canonical(name):
    return unicodedata.normalize("NFC", name).casefold()


def target(name):
    path = PurePosixPath(name)
    require(path.parts and not path.is_absolute() and str(path) == name and "\\" not in name
            and not {"..", ".git"}.intersection(canonical(name).split("/")), f"unsafe path {name!r}")
    dest = ROOT
    for part in path.parts:
        dest /= part
        require(not dest.is_symlink(), f"symlink at {dest}")
        if dest != ROOT / path:
            require(not dest.exists() or dest.is_dir(), f"not a directory: {dest}")
    if dest.is_file():
        require(dest.stat().st_nlink == 1, f"hard link at {dest}")
    return dest


def place(name):
    key = canonical(name)
    return (name == "CREDITS.md" or name.startswith(PLACE)) and name not in SEEDS and (
        key not in RESERVED and not key.startswith(("research/wing_chun/", "game/data/novino/"))
        and "/people/v25/" not in "/" + key)


def engine_owns(name, engine):
    return any((canonical(name) + "/").startswith(canonical(root) + "/")
               for root in engine["trees"].values())


def check():
    require(not LOCK.is_symlink(), "refused symlinked lock")
    pin = json.loads(LOCK.read_bytes())
    require(pin["version"] == 1 and pin["repository"] == REPO and pin["prefix"] == PREFIX
            and pin["ref"] == REF and re.fullmatch("[0-9a-f]{40}", pin["commit"]), "invalid Hanoi lock")
    engine = json.loads(target("atum.lock.json").read_bytes())
    require(pin["files"] and set(pin["seeds"]) == SEEDS, "incomplete Hanoi lock")
    for name, record in pin["files"].items():
        require(place(name) and not engine_owns(name, engine) and record["source"] == PREFIX + name,
                f"unexpected Hanoi destination {name}")
        dest = target(name)
        require(dest.is_file() and sha(dest.read_bytes()) == record["sha256"]
                and ("100755" if dest.stat().st_mode & 0o111 else "100644") == record["mode"],
                f"missing or modified Hanoi file: {name}")
    for name in SEEDS:
        require(target(name).is_file(), f"missing host seed: {name}")
    # Atum can be re-pinned independently. At P0 also check its complete seed inventory.
    if engine["commit"] == pin["engine"]["commit"]:
        require(sha(target("atum.lock.json").read_bytes()) == pin["engine"]["lock_sha256"],
                "changed P0 atum.lock.json")
        for name, digest in engine["files"].items():
            if not name.startswith("game/assets/"):
                require(sha(target(name).read_bytes()) == digest, f"modified Atum file: {name}")
    print(f"Hanoi {pin['commit']}: {len(pin['files'])} place files verified")
    return pin


def archive(repo, revision):
    def git(*args):
        return subprocess.check_output(["git", "-C", repo, *args])

    require(re.fullmatch("[0-9a-fA-F]{7,40}", revision), "expected a commit SHA")
    url = git("remote", "get-url", "origin").decode().strip().removesuffix(".git")
    require(url.replace("git@github.com:", "https://github.com/") == REPO, "unexpected Wanderlust origin")
    commit = git("rev-parse", "--verify", revision + "^{commit}").decode().strip()
    git("merge-base", "--is-ancestor", commit, "refs/remotes/" + REF)
    # No extractall: stage plain bytes in memory, check everything before the first write.
    entries = {}
    seen = {}
    with tarfile.open(fileobj=io.BytesIO(git("archive", "--format=tar", commit, "--", PREFIX))) as tar:
        for member in tar:
            if member.isdir():
                continue
            require(member.isfile() and member.name.startswith(PREFIX), f"refused {member.name}")
            name = member.name[len(PREFIX):]
            target(name)
            for path in (PurePosixPath(name), *PurePosixPath(name).parents):
                require(seen.setdefault(canonical(str(path)), path) == path, f"path collision: {name}")
            require(name not in entries, f"duplicate {name}")
            data = tar.extractfile(member).read()
            entries[name] = (data, {"source": member.name, "sha256": sha(data),
                                    "mode": "100755" if member.mode & 0o111 else "100644"})
    return commit, entries


def update(repo, revision):
    require(not LOCK.is_symlink(), "refused symlinked lock")
    old = check() if LOCK.exists() else None
    commit, entries = archive(repo, revision)
    engine = json.loads(entries["atum.lock.json"][0])
    host_engine = json.loads(target("atum.lock.json").read_bytes()) if old else engine
    files = {}
    writes = set()
    for name, (data, record) in entries.items():
        if place(name):
            require(not engine_owns(name, engine) and not engine_owns(name, host_engine),
                    f"place overlaps engine: {name}")
            files[name] = record
        elif name not in SEEDS and name != "atum.lock.json" and not name.startswith(("atum/", "game/addons/anka_world/")):
            continue
        elif old:
            continue
        dest = target(name)
        if not old or name not in old["files"]:
            require(not dest.exists() or name == ".gitignore", f"unmanaged file in the way: {name}")
            if name == ".gitignore" and dest.exists():
                continue
        if not old or record != old["files"][name]:
            writes.add(name)
    require(files and "CREDITS.md" in entries, "incomplete Hanoi archive")
    if not old:
        require(entries["engine.py"][0] == entries["atum/tools/play/engine.py"][0], "Atum tool mismatch")
        tracked = {n: entries[n][1]["sha256"] for n in writes if n.startswith(("atum/", "game/addons/"))}
        require(tracked == {n: h for n, h in engine["files"].items() if not n.startswith("game/assets/")},
                "archive does not match Atum lock")
    pin = {"version": 1, "repository": REPO, "prefix": PREFIX, "ref": REF, "commit": commit,
           "seed_commit": old["seed_commit"] if old else commit,
           "engine": old["engine"] if old else {"commit": engine["commit"],
                                                "lock_sha256": sha(entries["atum.lock.json"][0])},
           "seeds": old["seeds"] if old else {n: entries[n][1] for n in SEEDS}, "files": files}
    for name in sorted(writes):
        dest = target(name)
        dest.parent.mkdir(parents=True, exist_ok=True)
        data, record = entries[name]
        dest.write_bytes(data)
        dest.chmod(int(record["mode"][-3:], 8))
    if old:
        for name in old["files"].keys() - files.keys():
            target(name).unlink()
    LOCK.write_text(json.dumps(pin, indent=2, sort_keys=True) + "\n")
    check()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("check")
    take = commands.add_parser("update")
    take.add_argument("repo")
    take.add_argument("sha")
    args = parser.parse_args()
    try:
        check() if args.command == "check" else update(args.repo, args.sha)
    except (KeyError, TypeError, ValueError, OSError, tarfile.TarError, subprocess.CalledProcessError) as exc:
        sys.exit(f"ocp1: {exc}")
