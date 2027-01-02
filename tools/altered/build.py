#!/usr/bin/env python3
"""Novino's own vehicles, made out of the pinned ones of the engine (OR-23, docs/ALTERED_VEHICLES.md). Needs Python 3.9 and numpy.

    python3 tools/altered/build.py ENGINE OUT            makes OUT/cars and OUT/bikes and compares them with the locks
    python3 tools/altered/build.py ENGINE OUT --lock     writes the locks anew, for whoever has changed a design
    python3 tools/altered/build.py ENGINE OUT --only veryfast_8,veryfast_e200
    python3 tools/altered/build.py ENGINE OUT --any      does not mind what the locks say: for trying a design in the game
    python3 tools/altered/build.py --check               without an engine: whether table, locks and tools agree

ENGINE is a checkout of Atum World at the pin, or any folder that holds its assets/cars and assets/bikes, such as `game` after `engine.py fill`. It is only read.
Each vehicle whose source and tool are as they were the last time stays as it is. cars.py makes what has four wheels and more, bikes.py the scooters. The same
input gives the same bytes on every machine.

With --store DIR each also lies in DIR/veryfast_8-<hash>, and OUT/links.txt has a line "cars/veryfast_8 veryfast_8-<hash>" for it: that is how tools/mac.sh sends
them to a machine where lanes with different designs run side by side. States that are no longer built leave DIR.
"""
import hashlib
import json
import os
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TABLE = ROOT / "game/data/novino/vehicles.json"
NAMES = ROOT / "game/data/novino/names.json"
KINDS = ("cars", "bikes")
# What every vehicle depends on, and what one kind does.
SHARED = ["mesh.py", "solids.py", "emblem.py", "carry.py", "emblem/letters.json"]


def sha(data): return hashlib.sha256(data).hexdigest()


def digest(folder):
    """One number for all files of a folder, by name and content."""
    rows = [f"{p.relative_to(folder).as_posix()} {sha(p.read_bytes())}\n" for p in sorted(folder.rglob("*")) if p.is_file() and not p.name.startswith(".")]
    return sha("".join(rows).encode())


def table(): return json.loads(TABLE.read_text())


def lock_of(kind): return HERE / f"{kind}.lock.json"


def locked(kind): return json.loads(lock_of(kind).read_text()) if lock_of(kind).is_file() else {"sources": {}, "made": {}}


def name_of(old):
    """The row of names.json that belongs to an id of the engine."""
    return json.loads(NAMES.read_text())["vehicles_by_id"][old.removeprefix("vinfast_").removesuffix("_taxi")]


def check():
    """What can be said without the engine's models."""
    ids, bad = table(), []
    for kind in KINDS:
        rows, lock = ids[kind], locked(kind)
        if sorted(rows) != sorted(lock["sources"]): bad.append(f"{kind}.lock.json has other sources than vehicles.json")
        if sorted(rows.values()) != sorted(lock["made"]): bad.append(f"{kind}.lock.json has other vehicles than vehicles.json")
        if len(set(rows.values())) != len(rows): bad.append(f"two {kind} have the same new id")
        for old in rows: name_of(old)
    pin = json.loads((ROOT / "atum.lock.json").read_bytes())["files"]
    for kind in KINDS:
        for old, was in locked(kind)["sources"].items():
            head = f"game/assets/{kind}/{old}/"
            rows = sorted((k[len(head):], h) for k, h in pin.items() if k.startswith(head))
            if sha("".join(f"{k} {h}\n" for k, h in sorted(rows, key=lambda r: Path(r[0]))).encode()) != was: bad.append(f"{old} is another one in atum.lock.json. Build with --lock, look at the pictures again")
    return bad


def build(engine, out, only=(), write_lock=False, store=None):
    source = next((p for p in (engine / "assets", engine / "game/assets") if (p / "cars").is_dir()), None)
    if source is None: raise SystemExit(f"No assets/cars in {engine}")
    sys.path.insert(0, str(HERE))
    other = __import__("other_makes")
    other_tools = sha("".join(sha((HERE / n).read_bytes()) for n in SHARED + ["other_makes.py", "draw_letters.py"]).encode() + NAMES.read_bytes())
    wrong, links = [], []
    for kind in KINDS:
        base_maker = __import__(kind)
        rows, lock = table()[kind], locked(kind)
        new_lock = {"about": "Written by tools/altered/build.py --lock: a number for the files of each source in the engine and of each vehicle made from it", "sources": {}, "made": {}}
        kind_tools = sha("".join(sha((HERE / n).read_bytes()) for n in SHARED + [f"{kind}.py"] + getattr(base_maker, "NEEDS", [])).encode() + NAMES.read_bytes())
        sources = {old: digest(source / kind / old) for old in rows}
        for old, new in rows.items():
            maker = other if old in other.RECIPES else base_maker
            tools = other_tools if maker is other else kind_tools
            to = out / kind / new
            stamp = out / f".{new}.json"
            if only and new not in only:
                if to.is_dir(): links.append((kind, new, digest(to)))
                continue
            said = sources[old]
            if said != lock["sources"].get(old) and not write_lock: wrong.append(f"{old} is not the pinned one")
            # One that builds on another car is made with that car's numbers too.
            base = json.loads((source / kind / old / "sheet.json").read_text()).get("base")
            key = sha(f"{tools} {said} {sources.get(base, '')}".encode())
            if not (to.is_dir() and stamp.is_file() and json.loads(stamp.read_text()) == {"key": key, "made": digest(to)}):
                work = out / f".{new}.new"
                if work.exists(): shutil.rmtree(work)
                work.mkdir(parents=True)
                maker.make(source / kind / old, work, old, new, rows)
                # The same time for the same file, or copying by time would send it again and again.
                for p in work.rglob("*"): os.utime(p, (1798761600, 1798761600))
                to.parent.mkdir(parents=True, exist_ok=True)
                if to.exists(): shutil.rmtree(to)
                work.rename(to)
                stamp.write_text(json.dumps({"key": key, "made": digest(to)}))
                print(f"made {new}", flush=True)
            made = digest(to)
            new_lock["sources"][old], new_lock["made"][new] = said, made
            links.append((kind, new, made))
            if made != lock["made"].get(new) and not write_lock: wrong.append(f"{new} is not the one in {kind}.lock.json")
        if write_lock:
            for part in ("sources", "made"): new_lock[part] = {**({k: v for k, v in lock[part].items() if k in (rows if part == "sources" else rows.values())} if only else {}), **new_lock[part]}
            lock_of(kind).write_text(json.dumps(new_lock, indent=1, sort_keys=True) + "\n")
    if store:
        store.mkdir(parents=True, exist_ok=True)
        here = {f"{new}-{made[:12]}": out / kind / new for kind, new, made in links}
        for p in store.iterdir():
            if p.name not in here: shutil.rmtree(p)
        for name, folder in here.items():
            if not (store / name).is_dir():
                work = store / f".{name}"
                if work.exists(): shutil.rmtree(work)
                shutil.copytree(folder, work, copy_function=os.link)
                work.rename(store / name)
    (out / "links.txt").write_text("".join(f"{kind}/{new} {new}-{made[:12]}\n" for kind, new, made in links))
    return wrong


def main(args):
    if "--check" in args:
        bad = check()
        if bad: raise SystemExit("\n".join(bad))
        print("altered vehicles: table, names, pin and locks agree")
        return
    only = args[args.index("--only") + 1].split(",") if "--only" in args else []
    store = Path(args[args.index("--store") + 1]).resolve() if "--store" in args else None
    places = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] not in ("--only", "--store"))]
    if len(places) != 2: raise SystemExit(__doc__)
    wrong = build(Path(places[0]).resolve(), Path(places[1]).resolve(), only, "--lock" in args, store)
    if wrong and "--any" not in args: raise SystemExit("\n".join(wrong))


if __name__ == "__main__": main(sys.argv[1:])
