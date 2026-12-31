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
export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
sh tools/disk.sh "$vol"
df -h / "$vol" "/Volumes/My Book"
export TMPDIR="$vol/tmp" PIP_CACHE_DIR="$vol/pip" npm_config_cache="$vol/npm"
export XDG_CACHE_HOME="$vol/xdg-cache" XDG_DATA_HOME="$vol/xdg-data" XDG_CONFIG_HOME="$vol/xdg-config"
export HOME="$vol/home" CFFIXED_USER_HOME="$vol/home" TMP="$TMPDIR" TEMP="$TMPDIR"
mkdir -p "$TMPDIR" "$PIP_CACHE_DIR" "$npm_config_cache" "$HOME" \
  "$XDG_CACHE_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
# First checkout only. For reuse, verify HEAD and the generated inputs first.
git worktree add --detach --lock "$vol/play" "$(git rev-parse HEAD)"
cd "$vol/play"
test ! -e build/atum-world
test ! -e game/data/finish/finish.json
sh tools/godot.sh --run sh -ec '
  python3 tools/ocp1.py check
  python3 engine.py fill "$ENGINE"
  python3 engine.py --full
  python3 tools/stage_story.py
  python3 tests/check_story.py --staged
  sh tools/try.sh numbers middle
'
du -sh build game/.godot game/assets game/data
du -sk build game/.godot game/assets game/data
sh tools/disk.sh "$vol"
df -h / "$vol" "/Volumes/My Book"
```

Godot 4.7.2 comes from `GODOT` or the installed macOS app. The wrapper
holds a host lock in `/tmp/novino-godot.lock` and passes the real executable
to the pinned helpers. A live PID blocks a second launch. A dead PID is
reclaimed. Investigate an empty or damaged lock before clearing it. Probe
Godot's user, cache and log paths before the first heavy run.

Run this in a dedicated shell. The external home changes Git and package
manager configuration too. With `ENGINE` set, the pinned helper reads the
existing clone. A local `build/atum-world` can enable automatic cleaning.
On a warm tree the presence of `finish.json` can skip generation even after
an interrupted build. The Novino launcher now checks for three later outputs
before handing off to Atum. Verify both packs before reusing a warm tree.

### Recovery after an interrupted build

Keep the detached tree and any user changes. Recheck mounts, disk, memory,
HEAD and both pins. Inspect generated files before rebuilding. At P0 the
dresser writes a 36-byte ownership marker to `game/data/finish/finish.json`
before drawing any fronts. Removing just the marker can make the dresser
refuse its own directory. For the same inputs and the verified partial
tree below, use the existing virtual environment and run the whole build
explicitly under the lock. This bypasses the launcher's file-existence
shortcut. Reinstate continuous disk monitoring before starting.

```sh
cd "$vol/play"
sh tools/disk.sh "$vol"
sh tools/godot.sh --run sh -ec '
  python3 tools/ocp1.py check
  python3 engine.py --full
  PYTHON="$PWD/build/venv/bin/python" sh tools/all.sh
  sh tools/try.sh numbers middle
'
```

## Town and picture packs

After a successful build, check for tracked changes and compute the pack
suffix from the Git tree entries and the exact version and renderer lines
below. Use the same build environment. Keep only the current names in
`store.json`. The archive names also include a separate content hash.

```sh
git diff --quiet HEAD -- atum.lock.json ocp1.lock.json engine.py try.json atum game sources tools assets
mkdir -p "$vol/out"
{
  git ls-tree -r HEAD -- atum.lock.json ocp1.lock.json engine.py try.json atum game sources tools assets
  build/venv/bin/python --version
  python3 --version
  node --version
  npm --version
  sh tools/godot.sh --version
  echo 'forward_plus middle 1920x1080'
} > "$vol/out/inputs.txt"
DIGEST=$(shasum -a 256 "$vol/out/inputs.txt" | cut -c1-12)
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

## External P0 attempt · 2026-12-31

**Stopped before Godot import.** The locked play tree is detached at
`f66eeae25adcb294ad101e4f23e7ece9b9187503`. The 8 GiB Apple M2 Mac mini
verified 164 Hanoi files, brought in 467 assets and verified all 1,202
Atum files at `b4833ce8eb19c8c16b999f84d1c2cb5ab59a56b0`. All nine staged
story files matched and the story validator passed. Python 3.13.14 passed
`pip check`. Node 24.18.0 and npm 11.16.0 installed the pinned streets
dependency. No second Atum clone was created.

The Godot 4.7.2 probe put user data, cache and logs under the external
`home/Library`. Its OS temp query still reported macOS's per-user
`/var/folders` path. Python temp and npm cache resolved externally. No
files changed under the internal Godot user or cache directories during
this attempt. Shader and import cache placement still needs a full run.

The one-second monitor stopped the process group during `tools/dress.py`
at 14:13:08 ICT (07:13:08 UTC). Both `/` and Data had **3,144,032 KiB**
free, below the 3,145,728 KiB floor. The post-stop guard also refused
at 3,138,008 KiB. No worker or lock remained. Internal free space fell
from 6,888,624 KiB before fill to 3,144,032 KiB at stop (−3.571121 GiB).
This measures the whole host, including swap and concurrent activity.
NovinoBuild had 62.794407 GiB free and My Book had 1,597.953369 GiB
free at stop. Peak sampled NovinoBuild growth from preflight was
0.897659 GiB including caches and the checkout.

| Partial allocation at stop | KiB (`du -sk`) | GiB |
| --- | ---: | ---: |
| `build` | 390,508 | 0.372417 |
| `game/.godot` | absent | — |
| `game/assets` | 246,556 | 0.235134 |
| `game/data` | 38,196 | 0.036427 |

The generator counted 1,431 streets, 2,840 lanes, 5,701 buildings and
2,977 footways (125 km). It reported 338 tight clearances, 11 corners,
25 overlaps, 18 stuck cases and zero broken cases. Ground and furniture
completed. Only the ownership marker and an empty fronts directory were
present in the finish folder. The launcher fixture rejected the real
marker with missing or empty late outputs and accepted both fresh and
complete fixtures. The detached original still uses the old launcher.

The 15 Hanoi runtime rows had **0 passed, 0 failed, 15 unrun**. The two
Novino Godot unit scripts were also unrun. No `numbers.txt`, town pack,
picture pack or `store.json` was produced. FPS, p95, GPU time, draws and
VRAM remain unmeasured. Stock `numbers.gd` records p95 frame time. A
maximum requires a separate instrumented sample. Build output and disk
samples remain under `/Volumes/NovinoBuild/out/{build.log,disk.tsv}`.

## Light checkout evidence · 2026-12-31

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
