# Novino playable draft UI

Five scripts in `game/ui/`, built in code. No scene, import, font file, texture or autoload.

| File | What it is | Layer |
| --- | --- | --- |
| `hud.gd` | Clock, wallet, stars, mission, conduct, style, flow, slots, cues, prompts, subtitles | 10 |
| `card.gd` | Mission complete, act complete, busted | 30 |
| `artifact.gd` | Reader for `story/artifacts.json` | 40 |
| `menu.gd` | Title, practice arenas, the senior, settings | 50 |
| `kit.gd`, `picture.gd` | Shared colours, plates and words, and all icons and pictures as plain shapes | |

The UI shows state and reports choices. It does not save, pause, quit, bind keys, apply
rewards or start anything. That is the host's work.

## Wiring

```gdscript
var loc := preload("res://place/loc.gd").new()      # one for the whole game
var hud := preload("res://ui/hud.gd").new()
add_child(hud)
hud.setup(loc, keys.cap)                            # the resolver is optional
```

`setup(loc)` is called once per screen. Each then listens to `loc.changed` and redraws what
stands there without restarting a timer. Texts are kept as an `{en, vi}` pair or a UI key.
Values in `vars` may also be pairs, UI keys (`"prop.bat"`), names or numbers.

The resolver must know `use`, `ride`, `skip`, `counter` and `dodge`. `keys.cap` in Atum reports an
error for an id without a row, so add those rows first. Without a resolver, or for an
empty answer, `[E]`, `[F]`, `[Esc]`, `C` and `Space` are shown.

## Where things stand

| Place | On foot, riding | In a fight | Before a question |
| --- | --- | --- | --- |
| Top left | Mission, conduct | | |
| Top middle | Job ticket | Breath, pips, waves and rivals in one row (`arena.gd`) | |
| Top right | Day, money, stars, language, and below them the speed, riding only | Day, money, stars, language | The same without the words for the stars |
| Bottom left | | Style, flow, what is held | |
| Bottom middle | Keys, subtitle, or the grey line of keys | Subtitle | |
| Bottom right | | What lies in reach and one lesson, `aside(true)` | |
| At whoever strikes | | The ring for counter or dodge, `cues_at()` | |

- `arena.gd` sets the ring over the head of whoever strikes, or beside them where there is no room, and never over them or another part. Whoever strikes from behind the camera has it at the player.
- Marks over places of the town (`place/marks.gd`) move beside whatever is in their way: `hud.taken()` and `sandbox.taken()` say what that is.
- While a question is open the prompts go, and a subtitle waits with the rest of its time.
- `tests/test_screen.gd` walks through everything drawn in six states, two languages and six canvases, and fails on any two parts that touch or one that leaves the screen. It does not ask the HUD.
- The project keeps its 16:9 picture on a wider screen, with bars at the sides. The test also looks at wide canvases without bars.

`place/hud.gd` already uses the top left for `trip` and the top right for `gauge` and `dial`.
Hide `trip` and move `gauge` when both HUDs run. `C` and `Space` mean camera and handbrake
in a car, so show the combat cues on foot only.

## HUD

| Call | Notes |
| --- | --- |
| `set_clock(hour, day, days = 10)` | Decimal hour. Redraws only when the minute changes |
| `set_vnd(amount)`, `set_conduct(score)` | Integers. Changes flash green or red. The conduct scale is not decided in the story; 100 is only the starting value |
| `set_heat(0..3)` | Stars and `hud.heat.N` |
| `set_mission(mission, step = 0)`, `set_step(step)`, `clear_mission()` | Entry of `missions.json`, step id or index |
| `set_style(id)` | `boxing`, `muay_thai`, `wing_chun` |
| `set_flow(0..8)`, `flow_full()` | Eight glows: Finisher |
| `set_slot(1..4)` | Hands, bat, stick, brick |
| `show_counter(seconds)`, `show_dodge(seconds)`, `hide_counter()`, `hide_dodge()` | Empty in game time, so slow motion slows them |
| `show_prompt(key, vars)`, `show_prompts([{key, vars}])`, `clear_prompts()` | Leading `[E]` becomes a key cap |
| `aside(on)`, `cues_at(middle)`, `taken()` | Prompts to the right for a fight, the rings to a place, and the rectangles that are in use |
| `say(row, seconds = 0, vars = {})` | Dialogue row `{who, en, vi}`, replaces what is said. 0 means reading time |
| `bark(row, …)`, `hush()` | Waits its turn, at most three in line |
| `toggle_language()` | EN ↔ VI. Bind it to a key in the host |

Subtitles never exceed two lines. Longer rows turn pages within their time.

## Menu

`open()` shows the title over a drawn backdrop. `open("settings")` from a running game leaves the
game visible and returns to it. `set_has_save(bool)` enables Continue.
`apply_settings(kept)` restores settings silently. `show_panel(id)`, `back()` and `close()` navigate;
Esc is `back()`.

| Signal | Carries |
| --- | --- |
| `start_new_game(config)` | `{"player_name": "Phong", "hair": "crop", "outfit": "uniform"}`. The name is already set in `loc` |
| `launch_arena(arena_id)` | `sapphire4`, `vincom6`, `lagoon16`, `chutam`, without the `arena.` prefix |
| `settings_changed(settings)` | `quality` (`cheap`, `middle`, `full`), `combat_camera`, `slow_motion`, `shockwave`, `camera_shake` (0.0–1.0), `language` |
| `continue_game`, `quit_requested`, `closed` | Nothing |

The host closes the menu after `start_new_game`, `continue_game` or `launch_arena`. Hair is `crop`,
`fringe`, `quiff` or `tousled`, outfit is `uniform`, `sapphire`, `haiau` or `lagoon`. The portrait is a drawing and
promises no matching 3D asset yet (stand-in debt D-1). A name that was only typed is dropped on the way back.

## Cards

`show_mission_complete(mission, rewards)`, `show_act_complete(act)`, `show_busted("bql" | "school", fine_vnd)`.
Each takes optional seconds. They queue and `closed(kind)` (`mission`, `act`, `busted`) follows each. `dismiss()` ends
one early. Rewards show `vnd`, `begin <mission>` and `artifact <id>`. Facts stay internal.

## Artifacts

`open(id) -> bool`, `close()`, `showing()`. `inspected(id)` fires on every opening; the host applies `gives` the
first time only. `closed(id)` follows Esc or the cross. All eight kinds have a sheet. In a chat, the first
speaker's messages stand on the right.

## Copy the locked story does not have yet

Nothing was invented here. These places stay without words until Neon adds them.

- **Settings labels.** Quality and the four sliders show icons only. Adding `settings.quality`,
  `settings.combat_camera`, `settings.slow_motion`, `settings.shockwave` and `settings.camera_shake` to both UI files
  makes the words appear without a code change.
- **Speaker names** of `nam`, `chu_tam`, `co_lan` and `chu_hung`. Their subtitles have no name tag. A row may carry
  `name` until then. The other speakers come from `regards.json` and the act bosses.
- **Hairstyles** are pictures without names.

## Test

`tests/test_ui.gd` runs all four screens on the staged story and fails on any engine error or warning. It checks layout
at 1280 × 720, EN → VI → EN, every mission step, dialogue row and bark, all nine artifacts, the signals and the name
rules. The isolated project avoids an import, and the lock is the one `tools/godot.sh` uses.

```sh
python3 tools/stage_story.py && python3 tests/check_story.py --staged
(
  set -eu
  lock=/tmp/novino-godot.lock
  until mkdir -m 700 "$lock" 2>/dev/null; do sleep 5; done
  me=$(sh -c 'echo $PPID'); : > "$lock/$me"
  trap 'unlink "$lock/$me"; rmdir "$lock"' EXIT
  tmp=$(mktemp -d /tmp/novino-ui.XXXXXX)
  mkdir "$tmp/game"
  for part in place story ui; do ln -s "$PWD/game/$part" "$tmp/game/$part"; done
  printf 'config_version=5\n' > "$tmp/game/project.godot"
  HOME="$tmp" godot --headless --no-header --fixed-fps 60 --path "$tmp/game" --script "$PWD/tests/test_ui.gd"
)
```

`UI OK` and exit code 0 mean it passed. `--fixed-fps` runs game time as fast as it can.

On a phone or tablet the same screens stand differently: see [TOUCH.md](TOUCH.md).

## Known limits · 2026-12-31

- Never seen in a rendered window. Headless Godot draws nothing, so the look was judged from a sketch made of the
  real positions, shapes and texts. Contrast against the bright sand and TechnoPark at night, the slider look and the motion of
  cards need a look in the play tree.
- `★` and `↔` are not in Godot's built-in font and come from the system's fonts. That works on macOS. An export for
  the web or a bare Linux needs a font with both. All Vietnamese letters are built in, typed as one letter or with marks.
- Not yet connected to `game/main.gd`. Sizes assume the project's 1280 × 720 canvas stretch.
