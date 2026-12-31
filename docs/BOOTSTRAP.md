# Novino P0 bootstrap

## Light checkout

Run these offline with Python 3.10+ from the root.

```sh
python3 tools/ocp1.py check
python3 engine.py
python3 tools/stage_story.py
python3 tools/stage_story.py --check
python3 tests/check_story.py --staged
bash -n tools/disk.sh && bash -n tools/godot.sh
```

Hanoi is pinned to Wanderlust `6834201bf477ee45adc8b66755f8185174c52a01`.
Only a place update needs the clone. Run
`python3 tools/ocp1.py update /Users/nmmacmini/wanderlust 6834201b` with
the desired SHA on `origin/feat/ocean-park`. The importer reads a Git archive,
validates the previous pin and incoming paths before writing, and owns only
the destinations under `files` in [the lock](../ocp1.lock.json). Check the
diff before committing. Host seeds retain original hashes for comparison.
Review upstream changes to them manually. Novino owns the guards, story,
application and bundle names, export filters and launch scripts.

The unmodified [Atum tool](../atum/tools/play/engine.py) expects every file
in its v2 lock. The root launcher delegates to it and accepts one additional
offline state for the exact P0 lock, where **all** 467 ignored assets are
absent and the other 735 files match. A partial fill fails. Use
`python3 engine.py --full` to require all 1,202 files. Subsequent engine
updates belong to Atum's tool. Review the launcher when changing that pin.

Only the nine JSON inputs enter `game/story/`. Staging rewrites stale files
and refuses unexpected paths. Inspect extras before removing them. The checker
covers authored contracts. The live loader, gameplay anchors and packaged
cold load still require runtime verification.

## One external play tree

Run only on the build host. Confirm the expected My Book backing image and
APFS mount, normal memory pressure, at least 5 GiB internal to start and
space for peak growth plus 8 GiB on both external filesystems. Monitor
`df -h / "$vol" "/Volumes/My Book"` during work. The guard checks the
resolved mount and **current** 3 GiB internal and 8 GiB target floors.
Image identity, backing capacity, memory pressure and continued monitoring
remain operator checks. `NOVINO_ALLOW_INTERNAL=1` lifts only the location
restriction. Never use it on a light worktree.

From the assembled bootstrap checkout, create the play tree once. Reuse an
existing clean play tree at the intended commit. Keep one owner for the run.

```sh
set -eu
vol=/Volumes/NovinoBuild
export ENGINE=/Users/nmmacmini/anka-world
export ATUM_STORE="/Volumes/My Book/mac-mini-rolling-offload/novino/store"
sh tools/disk.sh "$vol"
git worktree add --detach --lock "$vol/play" "$(git rev-parse HEAD)"
cd "$vol/play"
export TMPDIR="$vol/tmp" PIP_CACHE_DIR="$vol/pip" npm_config_cache="$vol/npm"
mkdir -p "$TMPDIR" "$PIP_CACHE_DIR" "$npm_config_cache"
sh tools/godot.sh --run sh -ec '
  python3 tools/ocp1.py check
  python3 engine.py fill "$ENGINE"
  python3 engine.py --full
  python3 tools/stage_story.py
  python3 tests/check_story.py --staged
  sh tools/try.sh numbers middle
'
du -sh build game/.godot game/assets game/data
```

Godot 4.7.2 comes from `GODOT` or the installed macOS app. The wrapper
holds a host lock in `/tmp/novino-godot.lock` and passes the real executable
to the pinned helpers. A live PID blocks a second launch. A dead PID is
reclaimed. Investigate an empty or damaged lock before clearing it. Probe
Godot's user, cache and log paths before the first heavy run.

## Town and picture packs

After a successful build, set `DIGEST` to a hex digest covering both locks,
tracked build inputs, tool versions and render settings. Keep current names
in `store.json`. Run in the play tree with the same environment.

```sh
TOWN="ocp1-town-${DIGEST:?set the build digest}"
PICTURES="ocp1-pictures-$DIGEST"
store() { sh tools/godot.sh --run python3 atum/tools/play/store.py "$@"; }
store put store.json "$TOWN" game/data/town game/data/finish game/data/ground \
  game/data/plates game/data/furniture_solids.json game/data/paths.json game/data/buses.json
store put store.json "$PICTURES" game/data/pictures
store check store.json "$TOWN" "$PICTURES"
```

For a clean restore, fill and verify the engine first. Before running
`tools/try.sh`, use the same helper with the two exact manifest names.

```sh
store get store.json "$TOWN" "$PICTURES"
store check store.json "$TOWN" "$PICTURES"
python3 atum/tools/play/packed.py game
```

Keep the immutable packs on the external store. Never use `--over` to resolve
a mismatch. Record peak disk consumption, frame results and a clean restore
before relying on the manifest.

## Local evidence · 2026-12-31

- The 33 MiB checkout passed both pin checks and a repeat archive update.
  All 1,202 Atum blob hashes matched `b4833ce8eb19c8c16b999f84d1c2cb5ab59a56b0`
  by streaming Git objects read-only. Full verification correctly refused
  the unfilled checkout.
- Nine staged files matched. The validator passed 55 UI keys, 17 missions,
  four acts, nine artifacts, ten moves and four regards. Temporary mutations
  caught missing, stale and extra files, broken references, duplicate IDs,
  placeholder errors, invalid progression and both malformed branch sets.
- Shell parsing and actionlint passed. Godot reported 4.7.2. A temporary lock
  fixture rejected a live owner and recovered a dead one. The mount passed
  at 5 GiB internal free. The guard later refused a drop below 3 GiB.
- No fill, town generation, project import, pack, export or frame run here.
  Keep [Hanoi credits](../CREDITS.md) and asset notices. Confirm redistribution
  authorization for [Atum](../atum/LICENSE) and Hanoi before publication.
  The place importer stays local until a second consumer needs it.
