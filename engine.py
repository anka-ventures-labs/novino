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
        seed = json.loads((ROOT / "ocp1.lock.json").read_bytes())["engine"]
        if engine.digest(engine.LOCK.read_bytes()) == seed["lock_sha256"]:
            # Only the completely unfilled P0 checkout has a light verification mode.
            tracked = {p: h for p, h in pin["files"].items() if not p.startswith("game/assets/")}
            if engine.held(pin["trees"]) == tracked:
                print(f"Atum World {pin['commit']}: {len(tracked)} verified, "
                      f"{len(pin['files']) - len(tracked)} assets deferred (use fill, then --full)")
                return
    engine.main([] if args == ["--full"] else args)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (engine.Pin, subprocess.CalledProcessError, OSError, ValueError, KeyError) as exc:
        sys.exit(str(exc))
