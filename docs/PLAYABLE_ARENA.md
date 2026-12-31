# Playable arenas

Boxing and Muay Thai against a crowd, on Atum World's `fighting/` and Novino's HUD, menu, cards and words.
Nobody dies, nothing is saved.

| File | What it is |
| --- | --- |
| `game/place/arena.gd` | Four rooms, keys, camera, waves, end card, menu |
| `game/place/fighter_host.gd` | The host that `fighting/freeflow.gd` asks for, the crowd's turns, surrender |
| `game/place/wardrobe.gd` | Who looks like what, clothes and hair changed live |
| `tests/test_arena.gd` | Headless test, a window to play in, pictures |

| Room | Flags | Against |
| --- | --- | --- |
| `chutam` | `--spar --duel` | Chú Tám, put down three times |
| `sapphire4` | `--spar --court`, or `--spar` alone | 4 jocks |
| `vincom6` | `--spar --plaza` | 6 riders |
| `lagoon16` | `--spar --pressure` | 16 guards, four at a time |

`--finish` starts with a full Flow bar when the test script opens the window.

## Keys

WASD or arrows, mouse to look, Shift runs. LMB strike, R heavy, C counter (held: guard), Space dodge, F grab, E Finisher.
F twice aims a throw, F then R is a knee. F8 changes EN ↔ VI at once, Tab opens the settings, Enter plays again after the
end, Esc goes to the menu. All of them are in `BINDINGS`.

## Play it today

Atum's `fighting/` and the walkers are not in Novino's tree yet, so an isolated project links them from the local Atum
checkout. It needs no import. Only one Godot may run at a time.

```sh
python3 tools/stage_story.py
(
  set -eu
  atum=/Volumes/NovinoBuild/atum-fighting
  lock=/tmp/novino-godot.lock
  until ! pgrep -x Godot >/dev/null && mkdir -m 700 "$lock" 2>/dev/null; do sleep 5; done
  me=$(sh -c 'echo $PPID'); : > "$lock/$me"
  trap 'unlink "$lock/$me"; rmdir "$lock"' EXIT
  tmp=$(mktemp -d /tmp/novino-arena.XXXXXX)
  mkdir -p "$tmp/game/addons/anka_world" "$tmp/game/assets"
  for part in place ui data story; do ln -s "$PWD/game/$part" "$tmp/game/$part"; done
  for part in "$PWD"/game/addons/anka_world/*; do ln -s "$part" "$tmp/game/addons/anka_world/"; done
  for part in "$PWD"/game/assets/*; do ln -s "$part" "$tmp/game/assets/"; done
  ln -s "$atum/addons/anka_world/fighting" "$tmp/game/addons/anka_world/fighting"
  ln -s "$atum/assets/walkers" "$tmp/game/assets/walkers"
  printf 'config_version=5\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=720\nwindow/stretch/mode="canvas_items"\n[physics]\n3d/physics_engine="Jolt Physics"\n' > "$tmp/game/project.godot"
  HOME="$tmp" godot --headless --no-header --fixed-fps 60 --path "$tmp/game" --script "$PWD/tests/test_arena.gd"
)
```

`ARENA OK` and exit code 0 mean it passed. For a window, leave out `--headless --fixed-fps 60` and end the line with
`-- --play --spar --court`. `-- --play` alone opens the title. `-- --only court,lost` runs some parts,
`-- --look FOLDER --only sapphire4,outfits` takes pictures in a window.

## Wiring into the game

`game/main.gd` does not know the arena yet, so `tools/try.sh` cannot open it. Its owner needs this at the top of `_ready`,
before the town is read. **This hook has not been run.**

```gdscript
var room := preload("res://place/arena.gd").wanted(OS.get_cmdline_user_args())
if room:
	set_process(false)
	set_process_unhandled_input(false)
	var arena := preload("res://place/arena.gd").new()
	add_child(arena)
	arena.setup()
	arena.play(room)
	return
```

Nothing is saved on closing, because `keep` is only made at the end of `_ready`. In a running game, `setup({"loc", "hud", "menu", "card"})`
takes what is already there and listens to the menu's `launch_arena` itself. Signals: `entered(id)`, `ended(id, won)`,
`left`, `start_new_game(config)`. `play` returns false, with a warning, while `fighting/` is missing.

Two things to settle with the pin:

- **Physics.** `game/project.godot` does not choose Jolt. The falling body (`reacting/body.gd`) was tuned on it, so
  without it everybody sits down by an authored clip instead. `chutam`, `vincom6` and `lost` pass that way too.
- **Packs.** Without `assets/walkers` the wardrobe puts up a jointed mannequin. Dressing it is tested, fighting with it is not.

## Clothes

`Wardrobe.dress(id)` reads `data/novino/cast.json`. It tries the local library that `ATUM_HUMANS` names, then the public walkers, then
the mannequin. No private path is written down anywhere. `wear(who, {"player_name", "hair", "outfit"})` takes what the menu sends.
The eight outfits, and Chú Tám's grey, are one shader over the public figure. `drape.gd` is not used.

## How it stays non-lethal

A blow that empties somebody's wind is raised to the surrender energy of `bears.gd`. They fall, say a knockout bark, get up,
walk to the kerb and sit down. The player surrenders the same way. The test counts deaths and wants none.

## Hands · what was wrong, for `fighting/motions.gd`

The owner saw twisted hands in a test window. That window showed the public **`m01` with `Motions.humanoid()`**, not the Bip01
rig with `Motions.rocketbox()`. Measured on `m01`, `f01` and the `pm` Bip01 rig, the fault is the same on all three:

- **The fingers folded backwards, over the back of the hand.** Direction of the folded middle finger against the true palm, where 1 is
  onto the palm and −1 onto the back:

  | Clip at contact | m01 | f01 | pm Bip01 |
  | --- | --- | --- | --- |
  | fists, block, jab, cross, hook, rising | −0.98 | −0.98 | −0.94 |
  | clinch | −0.90 | −0.92 | −0.81 |

- **Cause.** `_bind` guesses the palm as `Finger1 × Finger4`, times 1 for L and −1 for R. That is the back of the hand. The guess
  against the true palm is −1.0 on both hands of all three rigs. The true palm was found from the resting thumb, and the
  slight bend of the resting fingers agrees.
  In model space at rest, left hand: true (−0.77, −0.63, 0.07) and guess (0.81, 0.59, −0.06) on m01; true (−0.96, −0.15, −0.23)
  and guess (0.97, 0.10, 0.24) on Bip01.
- **Mend.** Turn the sign round: −1 for L, 1 for R. Everything that folds follows `palms`, the thumb too.
- **The wrist was not at fault.** It bends 9° on m01, 6° on f01 and 12° on Bip01 in a fist. Guard palms face inward, jab and cross land palm down.
  No rest-axis fault showed on Bip01 in these clips.
- **Still missing.** A pose has no wrist roll. Wing Chun's upright fist and knife hand need one.

Until then `fighter_host.gd` works the palm out itself (`palms()`) and hands it to `Motions.teach`. It does not use Atum's
guess, so it stays right after the mend and may then go. The test fails if a fist does not close over the palm.
With it, the fists of the player and of Chú Tám close properly in the window. The thumb still turns about the same axis as the
fingers and sticks out a little.

## The body after a fall

`reacting/body.gd` leaves a man physical after he gets up and only lets go of him inside `go()`, which this host does not call while he
fights or walks. His limbs then caught on the kerb: an arm or the whole man was missing in the window, while his animated bones read right.
He also had no collision layer. `Fighter.tick` now lets the body go as soon as he stands, through `body._rest()`. That is a private call, so a
public one in Atum would be better. The test reads the seat from the skeleton as drawn, and failed before this.

## What was seen in a window

Pictures from `--look` on 31 December 2026, not a person playing: all four rooms, the HUD and rings, the Finisher's
wave, the nine outfits, closed fists in guard, and a beaten jock on the kerb with his hands on his knees. After the last fix only the court was looked at again.

## Known limits · 2026-12-31

- No person has played it. Difficulty is set by a simple scripted player.
- Sounds are stand-ins from the public bank that nobody has judged by ear.
- All men are the one public walker with other clothes. Hair changes only in shape and shows patches in grey. Long trousers have a step
  at the knee.
- `ATUM_HUMANS` with a real library is not tested. It was not set here.
- The HUD has no health. The arena draws a wordless bar and a pip for each opponent left.
- Losing has no words of its own. The lagoon shows the BQL card with 0 VND, the other rooms a taunt. Neon owns the copy.
- The plaza riders have no bats yet. Benches and houses are plain boxes, and onlookers sometimes stand in a bunch.
- A new wave on the lagoon can cost one tick of about 0.1 s.
