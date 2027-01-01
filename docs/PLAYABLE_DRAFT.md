# Ocean Park 1 playable draft

Use the **assembled** Novino checkout on the MacBook with Godot 4.7.2 Standard,
the O4 arena and forms, the P2.2 Atum candidate and a completed external P0
play tree. Leave the Mac mini idle. From the checkout root, run one at a time.

```sh
sh tools/try.sh --play --cheap
sh tools/try.sh --spar --court
sh tools/try.sh --spar --duel --finish
sh tools/try.sh --spar --plaza
sh tools/try.sh --spar --pressure
sh tools/play_cast.sh --check
sh tools/play_cast.sh --play --cheap
```

The default locations are `/Volumes/NovinoBuild/play` and
`/Volumes/NovinoBuild/atum-integrate`. To specify both explicitly, run

```sh
NOVINO_PLAY_DIR=/Volumes/NovinoBuild/play NOVINO_ATUM_LOCAL=/Volumes/NovinoBuild/atum-integrate sh tools/try.sh --play
```

The disk guard still applies. See [bootstrap](BOOTSTRAP.md) for the build,
imports and external home setup. The draft launcher stages the nine JSON
files, checks for the required packs and creates a temporary project inside
the play tree's ignored build directory. It links the current place, UI,
data and story, the generated town and imports, and the candidate addon,
walkers and close players. It runs the game through the Godot guard and
removes only its own temporary directory on exit. Never import or run the
editor on these links. The regular no-argument, numbers, build and pictures
commands still use the pinned Atum launcher from the prepared play checkout.
Neither engine pin changed. The Hanoi importer keeps the original hashes
of driving and life as host seeds so future place refreshes preserve the
shared fleet, parking and vehicle changes.

## The owner's copy is on the Mac mini (since 2027-01-01)

The owner plays at the Mac mini: `~/Applications/Novino.app` there. Tests stay
on the MacBook, which has no installed copy any more. The mini's bundle holds
every file itself instead of links (471 MB). Its launcher starts
`/Applications/Godot.app`, which is the same Godot 4.7.2 program, and the
private cast is in `~/novino-run/private-studio` on the mini.

To update it, with the game closed: install on the MacBook as below, copy from
there with `rsync -aL nm-macbook:Applications/Novino.app/` into a new folder
beside the old one, change the Godot path in `Contents/MacOS/Novino`, copy
`novino-run/private-studio/` too, compare with `md5`, swap the folders, and
remove the MacBook's copy. Saves are on the mini under
`~/Library/Application Support/Godot/app_userdata/Novino/`; never touch them.

## Install on the MacBook

From the Mac mini checkout with the prepared packs and the integrated addon,
run `sh tools/mac.sh base` once per town build. Then run one of these.

```sh
sh tools/mac.sh app
NOVINO_PRIVATE=1 sh tools/mac.sh app
```

On the MacBook, open the home folder in Finder, open Applications and
double-click **Novino**. Quit before running the install command again to
update. It uses the existing Godot 4.7.2 Standard installation in
`/Applications`, in a window at the same level as `play --play --middle`.
The bundle holds the game's own project and links to `~/novino-run/base`.
Keep that folder. No checkout or test lane is needed. The private option
uses the library verified by `tools/play_cast.sh` and keeps it beside the
base, outside the bundle. Run the plain command to return to the public
cast. Neither command moves saves. Godot keeps the same `user://novino`
slots as regular play under
`~/Library/Application Support/Godot/app_userdata/Novino/`.

Each update moves the previous bundle contents into a fresh
`~/novino-run/previous.XXXXXX` folder and prints its path. Allow about 41 MB
per retained version. Inspect it for local additions before removing it.
Keep personal files out of `~/novino-run/base` and the project mirrors in
`~/novino-run/lanes`, which sync with deletion. A failed drawing transfer
leaves its remaining output in the lane's `out` folder.

To trace opening times in milliseconds, run
`sh tools/mac.sh play --play --middle --timing`. The first picture is a
still from the pier. The `drawn` line marks the first live menu frame.
For a repeatable comparison of the menu and street, use
`sh tools/mac.sh draw out/start tests/startup.gd -- --play --middle --timing`.
Add `--cover` on a public run to draw the unlettered 1280 × 720 frame for
`game/ui/pier.png`. The installer crops its icon from that frame.

## First ride

Choose New Story, set the name, hair and outfit, and start. After the opening
dialogue the senior and Nam are on an Evo200 outside Sapphire S1.02. Head
west to Vinschool. The marker gives distance when the gate is in view.
Arrive within 10 m with Nam aboard, watch the gate scene and press J to
inspect the probation slip. Close it to see the stinger, allowance and
mission card. First Bell opens with Linh and the gate-camera printout.
The draft covers the opening through entry to M01. The remaining missions
have story rules but their activities and encounters still need hosts.

| Context | Controls |
| --- | --- |
| Town | WASD or arrows move, mouse looks, Shift runs, F1 shows the Hanoi guide |
| On foot | F boards the nearest eligible VinFast or your own vehicle. B opens practice. E reads an outstanding item or strikes a reachable car |
| Driving | F dismounts when stopped, C changes view, Space brakes, B lights, E right indicator, R rescue |
| Story | J opens unread evidence first, then cycles acquired items. Esc closes the reader or opens the menu. F5 saves, F9 loads |
| Language and scenes | F8 switches EN and VI. Press Esc twice within 2.5 seconds to skip a scene |
| Practice | Left mouse strikes, R heavy, C counter, Space dodge, F grab, E finisher, Tab settings, Esc returns to practice selection. See [arenas](PLAYABLE_ARENA.md) |

## Runtime and saves

- Capture takes priority. Standalone sparring runs before any town or Keep
  setup. The campaign attaches to normal play with staged story and Journey.
  Hanoi's P0 and scripted test scenes retain the original loop. Menu practice
  uses a separate 3D world with shared Loc, HUD, Menu and Card. Continue
  returns to the town. The time, wallet, heat and mission HUD replaces the
  legacy trip label. Speed and weather controls move below it.
- Trip owns campaign time. Only the host opts into dot grouping for
  `500.000 ₫`. Readers ignoring that field retain their old formatting.
  One Loc drives the UI, Story and Cinema. `play_cutscene(scene)` accepts
  Atum shot dictionaries, anchor IDs and cast roles. Tokens can be UI keys
  or bilingual pairs. Existing dialogue uses one establishing camera and
  timed lines. Cinema refreshes the current line on F8. Natural completion
  and skip commit the captured presentation token once.
- Keep uses `user://novino` separately from Hanoi. Settings have their own
  slot. Campaign snapshots include Story, native Pursuit and Heat counters,
  simulation seconds, grab time, Ride and Wrecks. Loading selects Ride's
  model and parked returns before restoring its damage. Scenes restart at
  presentation boundaries. Practice results do not enter the campaign.
- Ride and Life share Traffic and Fleet. Parked claims survive streaming.
  The host asks Ride to take a nearby donor on foot at up to 0.6 m/s.
  Occupants, nearby walkers and fixed BQL posts can witness a theft.
  Scooter theft gives one star, car theft two. Posts use a 28 m sight
  estimate and grab an identified pedestrian within 2 m after 1.2 s.
  The village alley excludes buggy identification and cools at six times
  base speed. BQL fines are capped by cash. School detention lasts 15 s.
  There is no moving guard or buggy AI in this draft.
- Jolt handles falls. Rider poses use the close player rig, including a
  stand-in for Nam. A separate dressed humanoid receives the mass-scaled
  car impulse through Bears. A seven-second timeout returns control if a
  get-up cannot finish. Each physics tick steps Ride once then syncs joined
  living Wrecks, hulls and riders. Three 150 J strikes stall a car at 450 J.
  The cooling circuit produces white steam. No blast or fire is requested.

## Private cast

`sh tools/play_cast.sh` defaults to play. `--check` and `--prepare` both
verify an existing installation without downloading, fitting or launching.
Discovery tries `ATUM_HUMANS`, `NOVINO_CAST_DIR`, the external volume's
`cast32` and the ignored `build/cast32`. A root with `novino/people.json` comes
first: packs of the studio's performers, described in `docs/PEOPLE.md`. The
command then says who plays whom, and the public cast plays everybody else.
Without packs the selected root must contain
`library/looks.json` and the matching `library/game/*.res` inventory for
every alias mapped in `game/data/novino/cast.json`. Extra looks are optional.
Verification checks metadata and file presence. It cannot authenticate
provenance or validate the rigs. Use trusted private builds only.

For authorized studio recovery, run outside Novino with Git LFS, Python
3.11 or newer and room for a fresh destination.

```sh
GIT_LFS_SKIP_SMUDGE=1 git clone --single-branch -b studio/restore-v32 https://github.com/anka-ventures-labs/atum-world-assets.git Training
cd Training && git checkout a15490a649915a899644043464cea5a6bdea7335 && git lfs pull && python3 Restore.py ../recovered --game-only
```

The recovered Training Hall project and Veil's actor ZIPs use different
formats from Atum People. A separately fitted People library is required.
No fitter, private resources or local installation paths are stored in the
game. The current cast table maps only its named aliases. Other roles use
public stand-ins. Keep the private files outside release builds.

## Verification and handoff

On 31 December 2026 the isolated project used read-only links to Atum
`89b9273e2593d8228b172d1cb5ba143cbd1fcc6b`, generated town data and the O4
work in progress. Godot 4.7.2 ran serially, headless with Dummy audio and
isolated home, temporary and cache paths. Run the host test twice on the
assembled project, once with no user flags and once with
`-- --spar --court --finish`. It needs the Evo200, Klara S, VF 7, close
player, walkers and staged story. The test uses a one-lane fixture and
writes only isolated test slots.

| Check | Outcome before Mac mini testing stopped |
| --- | --- |
| Host and direct arena entry | Passed both modes. The original pre-O4 fighter adapter failed on P2.2's blend_s field. O4 supplies the updated book |
| Fault injection | Replacing F8 with F12 in a disposable copy returned 1 on bindings, live cinema and reader checks |
| Real generated town | Started M00 with two riders, 87 traffic rows and 175 standing rows, then dismounted. Headless cheap mode only |
| Stock P0 | Hanoi start and continue passed using existing generated assets |
| Loc, Bears, Story, Heat, UI | Passed, including six full story walks and zero deaths in the body suite |
| Python and shell | Staged story, Hanoi and light engine checks passed. Shell syntax, ShellCheck, disposable overlay, flag forwarding, mock 100-look inventory and cleanup passed |
| Real private library | Absent. The check returned 1 with recovery guidance |

On the MacBook repeat both host modes after assembly, then check the live
window, capture framing, streamed vehicle transfers, rider contact, crash
recovery, subtitles, HUD, camera, audio, frame time, saves and a complete
ride to the gate. Verify the actual fitted private cast separately. No
rendered walkthrough, private actor fit, packaged export or live launch
from the shared play checkout was performed here.
