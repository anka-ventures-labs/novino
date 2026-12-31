#!/usr/bin/env python3
"""Stage only the ten runtime JSON documents. Never prune an unknown file."""
import argparse
import os
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "story"
STAGED = ROOT / "game/story"
FILES = {f"{name}.json" for name in (
    "activities", "artifacts", "barks", "cutscenes", "dialogues_act1", "dialogues_acts2_to_4", "missions",
    "moves", "regards", "loc/ui_en", "loc/ui_vi",
)}


def stage(check=False):
    for path in (SOURCE, SOURCE / "loc", STAGED.parent, STAGED, STAGED / "loc"):
        if path.is_symlink():
            raise ValueError(f"refused story link: {path}")
    source = {p.relative_to(SOURCE).as_posix() for p in SOURCE.rglob("*.json")}
    if source != FILES:
        raise ValueError(f"unexpected or missing source JSON: {sorted(source ^ FILES)}")
    for path in STAGED.rglob("*"):
        name = path.relative_to(STAGED).as_posix()
        if path.is_symlink() or not (name == "loc" and path.is_dir() or name in FILES and path.is_file()):
            raise ValueError(f"extra or unsafe staged path: {path}")
    for name in sorted(FILES):
        src, dest = SOURCE / name, STAGED / name
        if src.is_symlink() or not src.is_file():
            raise ValueError(f"expected a regular file: {src}")
        data = src.read_bytes()
        if not check:
            dest.parent.mkdir(parents=True, exist_ok=True)
            if dest.exists() and dest.stat().st_nlink > 1:
                raise ValueError(f"refused hard link: {dest}")
            # Tests start side by side: nobody may meet a half written file, and what is already right is left alone.
            if not dest.is_file() or dest.read_bytes() != data:
                fresh = STAGED.parent / f".stage-{os.getpid()}"
                fresh.write_bytes(data)
                fresh.replace(dest)
        if not dest.is_file() or dest.read_bytes() != data:
            raise ValueError(f"missing or stale staged file: {name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    try:
        stage(parser.parse_args().check)
    except (OSError, ValueError) as exc:
        sys.exit(f"stage_story: {exc}")
    print(f"OK: {len(FILES)} staged story files match")
