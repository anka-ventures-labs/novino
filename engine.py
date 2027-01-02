"""Run the unmodified Atum pin tool with Novino's light-checkout default."""
import json
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
from atum.tools.play import engine

ROOT = Path(__file__).resolve().parent
engine.HERE = ROOT
engine.LOCK = ROOT / "atum.lock.json"


def main(args):
    if args and args[0] in {"fill", "update", "candidate", "add", "drop"}:
        subprocess.run(["sh", ROOT / "tools/disk.sh", ROOT], check=True)
    if not args:
        pin = json.loads(engine.LOCK.read_bytes())
        # A checkout as Git gives it, with none of the assets that Git leaves out. With some of them but not all it fails.
        tracked = {p: h for p, h in pin["files"].items() if not p.startswith("game/assets/")}
        if engine.held(pin["trees"]) == tracked:
            print(f"Atum World {pin['commit']}: {len(tracked)} verified, "
                  f"{len(pin['files']) - len(tracked)} assets deferred (use fill, then --full)")
            return
    engine.main([] if args == ["--full"] else args)
    if args and args[0] == "fill":
        # Novino's own vehicles, made out of those that have just been filled in (docs/ALTERED_VEHICLES.md).
        subprocess.run(["sh", ROOT / "tools/altered/make.sh", ROOT / "game", ROOT / "game/assets"], check=True)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (engine.Pin, subprocess.CalledProcessError, OSError, ValueError, KeyError) as exc:
        sys.exit(str(exc))
