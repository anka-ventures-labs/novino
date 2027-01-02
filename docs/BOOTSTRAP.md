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
offline state, where **all** ignored assets are absent and every other file
matches. A partial fill fails. Use `python3 engine.py --full` to require all
files. The pin is Atum World `0191d3ab`, its `main` after the fourth round,
which contains the third round (`5f5f0c42`) and release eight's `577f2ebb`.
It is published. Any clone of the engine that has fetched `main` can `fill`
it. `fill` also makes our own cars and scooters out of the engine's, which needs a
Python with numpy ([ALTERED_VEHICLES.md](ALTERED_VEHICLES.md)). Set `NOVINO_ATUM_LOCAL` to a checkout of that commit for
`tools/mac.sh`. The offline check works without the assets.

For a local trial, run these in a separate copy on the build volume with
`ENGINE` at the candidate. The empty branch argument on the candidate
command skips the remote ancestry check for this local trial only.

```sh
python3 engine.py fill "$ENGINE"
python3 engine.py candidate "$ENGINE" "$(git -C "$ENGINE" rev-parse HEAD)" ''
python3 engine.py --full
```

For a published candidate, name its remote branch in the last argument.
Check the new engine commits for private content before publishing. The prior
authorization for forward updates to `integrate/ocean-park` does not cover
other branches or `main`. After the engine lands, verify ancestry with
`python3 engine.py landed "$ENGINE"` in a filled checkout.

Only the eleven JSON inputs enter `game/story/`. Staging rewrites stale files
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

## Milestone 0.3 · external build, 2026-12-31

The 8 GiB M2 Mac mini completed the build in `/Volumes/NovinoBuild/play`
at detached commit `af5c87f55e771e33383ff4d2855f00cf97dd926b`.
Only this guide and the launch guard had changed since the interrupted
build. Both pins passed again (164 Hanoi and 1,202 Atum files), all nine
staged files matched and the staged story validator passed.

The unfinished directory contained just the 36-byte ownership marker and
an empty `fronts/`. After verifying that inventory, we removed only
`game/data/finish`, reused the filled assets and existing town through
furniture, and ran the remaining steps of `tools/all.sh` from dressing
onward under the lock. The bus route covers 39 stops and 29.6 km, with
five stops omitted. Parking covers 301 streets. Dressing reported 100
cars and 8 climbers against reference counts of 110 and 9. The placement
check passed with eight exceptions in 75,671 objects (one coconut, one
hedge and six drains), excluding 2,028 high kerbs.

### Immutable packs

The [manifest](../store.json) names two files in
`/Volumes/My Book/mac-mini-rolling-offload/novino/store`. The recipe
above produced `cd59edb843e4` with Python 3.13.14 (venv), Python 3.14.7
(host), Node v24.18.0, npm 11.16.0, Godot 4.7.2.stable.official.ed1daf0bf
and the requested `forward_plus middle 1920x1080` setting.

| Pack | Files | Original bytes | Archive bytes |
| --- | ---: | ---: | ---: |
| `ocp1-town-cd59edb843e4` | 2,140 | 75,925,778 | 37,899,044 |
| `ocp1-pictures-cd59edb843e4` | 63 | 88,198,777 | 84,913,504 |

Godot packed 62 pictures in 195 seconds. The 63rd file is `packed.json`.

Release six needs one file more, the guests behind shop windows
(`c3162a2e0c33d38aae7b8692a691beb4.bin`, 3.5 MB). It was made on the MacBook
on 1 January 2027 and lies in `game/data/pictures` of the build host's play
tree and in the MacBook's `~/novino-run/base`, not in the archive above. To
make it again, run `atum/tools/play/pack.gd` in a test lane whose
`data/pictures` is a **copy** of the base's folder, never the link: the
script deletes what the game did not ask for, and every lane reads that
folder. Then copy only new files over. Without the file the game runs the
same and holds 50 MB for these guests in place of 12.6.
Release seven replaces that file with `c6a28bd147da794a56ee65262949a0f7.bin`
(8.0 MB), since there are now two companies of guests and people behind
counters. It was made in the same way on 2 January 2027 (33 s) and lies in the
same places and in the base of acer-aspire. The pack script did not ask for the
four scans of the VF 7's cabin that time, so its list was joined with the old
one and their files were kept.
Both packs passed `store.py check` in the play tree. In a fresh directory
with the verified assets and Git's tracked `game/data`, `store.py get`
verified both archives and restored 2,203 files without overwriting.
Both checks passed there too, as did `packed.py` and a recursive byte
comparison of all `game/data` paths. The manifest applies to these build
inputs. Recompute the digest before reusing it on a different revision.

### M2 frame measurements

`sh tools/try.sh numbers middle` completed all 13 views on Metal 4.0
Forward+ at 14:22:58 ICT. The actual window was **1920 × 933** despite
the 1920 × 1080 request. Each view settled for 90 frames before a sample
of at least two seconds and five frames. The stock `numbers.txt` reports
rounded FPS and p95. Its GPU column read 0 ms throughout, so GPU time
is unavailable. Godot warned of seven leaked texture RIDs at exit.

| View | FPS | p95 ms | Draw calls, picture + shadows | VRAM GB |
| --- | ---: | ---: | ---: | ---: |
| Sapphire, the start | 6 | 366 | 791 + 466 | 1.3 |
| avenue | 10 | 186 | 867 + 445 | 1.4 |
| avenue, night | 8 | 192 | 829 + 131 | 1.4 |
| TechnoPark | 33 | 34 | 457 + 364 | 1.5 |
| TechnoPark, night | 29 | 41 | 481 + 106 | 1.5 |
| San Hô | 30 | 34 | 658 + 363 | 1.5 |
| San Hô, night | 29 | 36 | 780 + 102 | 1.5 |
| Hải Âu 2 | 28 | 34 | 597 + 401 | 1.5 |
| Hải Âu 2, night | 20 | 72 | 631 + 123 | 1.5 |
| mall | 28 | 36 | 943 + 548 | 1.5 |
| mall, night | 25 | 41 | 1,054 + 122 | 1.5 |
| salt lagoon | 30 | 35 | 755 + 476 | 1.5 |
| salt lagoon, last light | 30 | 35 | 739 + 72 | 1.5 |

The stock run's **worst p95 was 366 ms** at Sapphire. Its individual
maximum is unknown. A second pass at 14:28:17 ICT used an external
copy of `numbers.gd` that also printed `times[-1]` after sorting, with
the same settings and all 13 views. The slowest measured frames in that
pass were **222.740 ms by day and 106.549 ms by night**, both at San Hô.
The samples varied considerably. Sapphire rose from 6 to 20 FPS and
the daytime avenue from 10 to 30 FPS. The second pass also warned of
seven leaked texture RIDs. Repeat on an idle host before budgeting.

### Checks and disk use

`python3 atum/tools/play/check.py tests/checks.json` ran serially on a
temporary copy with its own save directory. **15 passed, 0 failed,
0 skipped** including both destination groups, the 27-vehicle pass,
both VF 7 routes and traffic. The two additional Novino tests passed
for EN/VI localization and the isolated Jolt rig described in
[Runtime core](RUNTIME_CORE.md). These were headless checks. The GPU
passes measured the drive views without a visual quality review.

| Final play tree allocation | KiB (`du -sk`) | GiB |
| --- | ---: | ---: |
| `build` | 390,616 | 0.372520 |
| `game/.godot` | 4,236 | 0.004040 |
| `game/assets` | 246,564 | 0.235142 |
| `game/data` | 165,336 | 0.157677 |

The startup guard passed. The external monitor sampled every two seconds
during work and would stop after five consecutive readings below 1.8 GiB
on `/`. Its minimum was 2,561,612 KiB (2.442944 GiB). Free space on `/`
rose from 5,521,176 KiB at resume to 7,156,108 KiB after checks
(**+1.559193 GiB**, or +0.255093 GiB from before the original fill).
Peak sampled NovinoBuild growth was 0.982941 GiB since resume, with
61.811348 GiB free at the low point. These are whole-volume changes,
including concurrent work, swap on the internal drive and the external
restore fixture. Godot logs went to the external home. No Novino user
directory appeared in the internal Godot app data.

Evidence remains under the external play tree in `numbers.txt`,
`build/m03/` (logs and `disk.tsv`) and `out/m03/` (inputs, second
sample, restore and final disk readings). No generated assets or Godot
caches belong in the light checkout.

## Earlier interrupted P0 attempt · 2026-12-31

**Stopped before Godot import.** The locked play tree was detached at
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
this attempt.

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
complete fixtures. This first attempt used the old launcher.

The 15 Hanoi runtime rows had **0 passed, 0 failed, 15 unrun**. The two
Novino Godot unit scripts were also unrun. No `numbers.txt`, town pack,
picture pack or `store.json` was produced. FPS, p95, GPU time, draws and
VRAM were unmeasured. Stock `numbers.gd` records p95 frame time. A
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

## The Linux test machine: acer-aspire

New in the fleet since 2027-01-01 (owner: *"Decently strong performance with plenty of disk space. Prioritize moving work there as appropriate"*). Ubuntu 26.04, Ryzen 5 5500U with twelve threads, 7.1 GB of memory and 32 GB of swap, GeForce GTX 1650 with 4 GB, about 250 GB free in the home folder. It is the first choice for our tests, for drawing, and for new agents.

| What | Where |
| --- | --- |
| Godot 4.7.2, checked against the sum in Atum World's workflow | `~/novino-run/godot/` |
| The town, cars and public people | `~/novino-run/base`, from `NOVINO_MAC=acer-aspire NOVINO_ATUM_LOCAL=/Volumes/NovinoBuild/atum-batch sh tools/mac.sh base` on the Mac mini, again after each new build of the town or newly packed pictures |
| This repository and the engine (`integrate/ocean-park`) | `~/Projects/novino` (a T3 project), `~/Projects/novino-engine` |

- **From the Mac mini:** `NOVINO_MAC=acer-aspire` before any `sync`, `test` or `draw` of `tools/mac.sh`.
- **From a checkout on the Acer itself:** `NOVINO_MAC=here`. The engine is then `~/Projects/novino-engine`, unless `NOVINO_ATUM_LOCAL` names another.
- **Drawing** gives Godot a screen of its own (Xvfb) and uses the GeForce through Vulkan. It has its own lock, so one lane can draw here while another draws on the MacBook.
- **What it cannot say:** it has no MetalFX. Frame times, and the last look of edges, leaves and anything that MetalFX gathers, are judged on the MacBook. `app` and `play` stay on Macs.
- **Memory is the limit, not the processor.** Other projects test there too. At most two headless runs of ours and one that draws, and none while `free -m` shows less than 1500 MB available.
- **A lane that starts there** gets a worktree of `main`, not of our working branch. Its brief has to name the branch (`feat/...`) when it needs more than that.
- **One heavy program at a time:** `~/tools/heavy.sh COMMAND` (`tools/heavy.sh` here) starts a drawing or exporting Godot, or a Chrome. It waits for the shared lock `~/novino-web/heavy.lock` and for 1,500 MB, tells the kernel to stop this program before any other, and stops it itself with exit code 137 when less than 450 MB are left for three seconds. Every lane of ours there uses it. `HEAVY_FIRST=1 ~/tools/heavy.sh ...` goes before all who wait without that mark; it is only for the lane that others wait for, and the coordinator says which.
- **Waiting for memory:** `~/tools/wait-memory.sh COMMAND` of the Atum World thread starts a command once 1,500 MB are free, and gives up after 30 minutes. `~/tools/atum-check.sh COMMIT [parts]` runs Atum World's own tests, one run at a time. Use them, do not change them.
- **Roles of the machines** (owner's playbook, 2027-01-01): the Acer first for everything that is not for Macs only, the MacBook for what needs a Mac, the Mac mini only as a hub with light work.
- **The private cast is there** since 2027-01-02 (owner: *"yes on private cast"*), in `~/novino-run/private-studio`, a folder that only the user of the machine can open. `NOVINO_PRIVATE=1` works there as on the MacBook, from the Mac mini and, with `NOVINO_MAC=here`, from a checkout on the Acer. The rules are the same as on the Macs: never into a repository, never uploaded, never described.

Measured on 2027-01-01 about 23:57 ICT with other projects running: `test_story_runtime` 2 s, `test_wheels` with all scenarios 21 s, `startup.gd` drawn with title and town 95 s.
