# Atum World after release seven

The candidate is `577f2ebbbdbea24e322c1539ca37ac3f90792762`. Its parent
`2feeb7e3` joins `main` at `5766681f` and the five engine commits through
`36a6cab4`. [Bootstrap](BOOTSTRAP.md) describes how to fill a local trial.
Publish the engine before relying on the pin from another computer.

## Required changes

- The merge had no textual conflicts. Git combined the change log, asset
  guide, asset test and front shader include. The shader keeps the shared
  window tones and the far wall details. The test covers horses and the
  90,000 triangle ceiling for every scooter.
- Driving outside the campaign used to pass no models alongside existing
  traffic. Ride now sets its fleet up even for an empty list, which left a
  bus looking up model 26 in that list. Both modes now share Life's fleet.
  Life supplies the driver folders. Fleet already calls `Seated.know(folder)`
  and retains the parts. No place code read Fleet's `_known`. The start test
  checks every driver's mesh and material through the public call.
- Heat uses Pursuit for the level, recognition, state and restore. The
  standalone implementation and access to private fields are gone. An
  additive offence needs the explicit `max_stars` setting in the heat table.
  The engine also enforces it for a saved peak, so loading cannot produce a
  level with no fine or patrol. The old save fields still work.
- Marks had to change with the pin. Both scripts declared `taken`, so the
  HUD could not load. The engine now places the marks and keeps their
  bearing. The small subclass enables edges and preserves circular badges
  for arrows as well as letters.
- Run `tests/shops.gd` through `tools/mac.sh` twice, once without options and
  once with `-- --cheap`. The test fails on a startup warning, including
  the fallback used when a shader fragment disappears. The full check
  still requires every shop's own room. Plain walls use shelves instead,
  with café shelves for restaurants and pharmacy shelves for salons and
  clinics. Both checks cover all 90 signs.

A temporary instrumented run printed each search string after the match
check and before replacement. Metal matched 156 substitutions at full
detail and 141 on plain walls, covering 91 module and string combinations.
Two strings occur in two modules each, leaving 89 distinct strings. There were 27 in shops and walls together, 54 in turf, five in the paving mirror,
four in shade and one in furniture. Life does no shader text replacement at
this revision. Both runs passed the shop test. No shader edits were needed.

## Campaign and save compatibility

- `journey/line.gd` already owns stop and step progress, conditions, facts
  and lessons. Keep the game's presentation queue. It pauses progression
  for talks, commits the payout as a stinger is dismissed and consumes the
  next mission's begin token after the card. Moving the queue inside Line
  would require migrating the top-level `pending` and `once` fields and
  preserving those transitions. It would add an adapter for little gain.
- In the `--release-six` mission fixture the nested Line record contains
  only the seven fields that releases six and seven wrote. New queued
  tokens and stop-entry state must be reconstructed without disturbing
  the game's separate presentations.
- `lab/walker.gd` can simulate a Line given callbacks for actions, time and
  saves. The campaign fixture already drives the sandbox, choices, rides,
  combat results, spoken lines and loads during a step. Providing those
  callbacks and the separate queue would retain the existing driver.
- `tools/story/check.py` expects a manifest of stops and constraints.
  The game's checks bind the authored mission schema to map anchors,
  combat inputs, both languages, staged files and the use of each line.
  Translating to a second schema would leave those checks in place.

## Further candidates for the picture and interface team

These are source comparisons against the pinned engine. No screen, gesture,
camera or landscape below was switched or judged in motion. The filenames
on the left are relative to `addons/anka_world`.

| Engine file | What would change | What a trial would touch |
| --- | --- | --- |
| `interface/choice.gd` | It adds gamepad, touch and reasons for locked answers. It rejects more than four choices and requires Leave to be one of them. The café already has four drinks plus Leave. Our six-key picker returns −1 on cancel or timeout. The new panel also lays out the answers differently. | Compare `ui/choice.gd`, the timed questions and training in `place/activities.gd`, dates, mission choices and the bindings in `place/sandbox.gd`. The engine needs to accommodate five or six choices and the cancellation result before a switch. |
| `interface/story_card.gd` | It queues cards and supports a short strip or a full-screen act. A normal card waits for input. Only the nonblocking strip times itself out. Novino times its full cards too, composes rewards and pictures and queues the act after a mission. Both appearance and when control returns would change. | Compare `ui/card.gd`, `ui/picture.gd` and the card, stinger, arrest and bout callbacks in `place/sandbox.gd`. Verify every ending and the reward on reload. |
| `interface/paper.gd` | Zoom, pages and a plain-text alternative would help reading. A picture or typeset page does not reproduce the live chat bubbles, stamps, fields, tables and badge in `ui/artifact.gd`. Putting paper away is different from the current inspection event. | Revisit all nine artifacts in both languages, `ui/picture.gd`, the inspection grant in Story, the reader in `place/things.gd` and sandbox close and load handling. |
| `interface/menu.gd` | Data-driven pages, confirmations and save slots would simplify navigation. They do not supply the live senior preview, name validation, clothing, practice selection or the same title composition. The existing menu emits separate signals for these actions. | Compare `ui/menu.gd`, the title vista, wardrobe, arena launch and settings handlers in the sandbox, plus the cut from the title in `main.gd`. |
| `interface/presenting.gd` | It draws nothing. It rejects stale callbacks after a reload, which is useful. It listens for `presentation_queued` and advances immediately on completion. Our Story does not emit that signal. The sandbox waits for the orbit, film and any second card. Attaching it to Line would miss the game's queue. | Inspect Story's finish and skip tokens, the sandbox presentation loop, scene teardown and Continue. Test a load during every presentation before changing ownership. |
| `interface/journal.gd` | A book, map, new-item flags and history would be a new player feature. Its default paper list reads finished paper beats, and lessons come from Line. Our artifacts and moves live in Story's acquired, inspected and learned dictionaries, so those pages would miss existing progress. | Needs a product decision, localized entries, map and controls, save rules for read status and tests for unseen branches. There is no local journal to delete. |
| `gestures/pair.gd` | A shared clock and a live contact point could improve handshakes and transfers across heights. It requires two engine people controllers and paired gesture rows. Our actors use their own feet, wrists, clips and prop attachment order. Approach steps and hand timing would change. | Compare `place/actor.gd`, `gestures.gd`, `wrists.gd`, the scene beats and prop ownership. Check hands on slopes and during interruption before replacing a shot. |
| `camera/view.gd` | Its springs, comfort controls and continuous mode transitions could smooth changes of view. Its automatic framing, shoulder, zoom and clearance decisions would change the view at a fence, a column or a vehicle handoff. | Compare camera ownership in `main.gd`, shoulder, driving, street fights, cinematic cuts and the lobby. Repeat the gate, column and stair views while moving. |
| `camera/face_light.gd` | This is separate from View. It offers one marked, shadowless fill with a default 3.2 m range. `place/faces.gd` uses two 60 m lights, warm key and cool rim, on skeletons and crowds. Their energy follows nearby street lamps. One close fill would lose the rim and the people farther away. | Check crowd and attachment layers, the night rig, scene suppression and multiple speakers in the same shot. |
| `landscape/far_country.gd` | It offers configurable crops, settlements, tree lines and haze with a rectangular hole. The local 40 km plane also shows the town's own roads, water, land classes and surface tones wherever sections are unloaded. The seeded delta villages have different silhouettes. Replacing the plane loses that continuity. | Compare `place/ground.gd` around and villages, `delta.gdshader`, `village.gdshader`, finish maps and the far clip. Check from the air and near the map boundary by day and at dusk. |

## Dates and regard

Keep `place/dates.gd`. The four friends use flat `regard.<id>` counters
capped at four, a day number under `date.<id>`, gift and Civic Ed bonuses,
and a jealous reaction that costs no points. The engine's `regard/regard.gd`
keeps per-person state and can track many scales and reasons. Mapping the
counters back to the current saves and scene checks would cost more than
the existing increment. `regard/schedule.gd` adds repeating hours, claims
and timed meetings. Here the chosen date overrides the shift, has no late
penalty, can move to a scooter seat, and yields to a mission immediately.
The actor, route and cancellation code would remain. No new relationship
rules or save fields are needed.

## Shared interactions

The sandbox now creates `interface/spots.gd` directly. Its nearest choice
uses the same horizontal distance, first-offer preference and seat rules.
It also removes a dead callback along with a freed target. All offers here
supply a real callback and nobody consumes the additional action key.
The rows are rebuilt in play and never written to a slot.

## Shared language handling

The local Loc class now configures `interface/loc.gd`. It keeps the
Vietnamese letter rule shared with the menu, the default name, the same
variables, key labels, save messages and digit separators. The engine
reads the existing tables, renders templates, validates names and emits
the change signal. The wallet still calls `format_vnd`. The tables remain
available to the bilingual dialogue and activity code. No text moved.

## Stealth

Pursuit compiles the seven district polygons in the supplied order and
returns the matching row, including the village's alley and buggy rules.
The game now passes the friendship multiplier to each tick. This removes
the second set of polygons and the copy of the cooling table that used to
be rewritten when a friendship changed.

Keep the local offence adapter and patrol. The local table has separate
wreck and guard escalation rows, counters in the existing save and school
conduct and warning effects. The shared offence lookup picks one row and
expects escalation inside that row. Guard and Hunt would also change how
the Brighton diversion, foot pursuit through the village, dispatch and
buggy roadblocks work. They do not replace the town's actor, footing,
vehicle and mission logic without changing those rules.

## Verification on 2 January 2027

Game code `b11a9ff`, Godot 4.7.2, public assets. A clean archive passed
the tracked check, then filled 468 assets and passed `--full`. All 1,675
files matched the engine. The offline workflow's path check, Hanoi pin,
story staging, EN/VI validator and shell syntax checks passed. No authored
text or UI file changed.

The engine's affected `things` cases ran through a temporary engine mode
in a separate copy of the Mac runner. The local candidate could not be
fetched from a public branch. The engine copy used the Acer's memory gate
and shared engine lock. The first stream fixture changed its home directory,
so the temporary runner needed absolute executable paths. Stream then
passed. Both the bike and the front checks passed, as did the asset inventory,
gameplay and guards. The bow fixture exceeded its wall timing threshold
twice on the Acer. Its 169 checks passed unchanged on the MacBook, with
278 and 587 microseconds per step without and with 4,000 walls. The Acer
worker resumed at the next case and finished with no skips. This was a
split run of the affected part, not a run of all engine modules.

| Game checks | Result |
| --- | --- |
| Sandbox in the street and with `--spar --court --finish`, story runtime | Both host modes and all six story walks passed. |
| `play_missions` 0–4, 5–8, 9–12 and 13–16, current and `--release-six` | All eight groups finished with zero failures. No current-save dialogue was missing. These are simulated journeys and fights. The old-save mode checks resumption and allows a load to cut off speech. |
| Arena, wheels, guards, guard pairs, heat, activities, bears | All scenarios passed across runs. See timing details below. |
| UI, screen, speech, swing, words, loc, workshop | Passed, including 1,368 layouts and 56,325 word checks. The built-in font test still notes two absent glyphs. |
| Actor 1/4, 2/4, 3/4, 4/4 | Every quarter passed. |
| Shops, early, pavement, start | Passed. Both detail levels covered 5,530 shops and all 90 names. |
| Fences, courier, load, lobby, lobby save preparation and restore, story places, Continue | Passed. The place survey covered 18 places, 14 shops and 102 objects. |

The Acer was the first test host. With other projects active it often
fell below the 1,500 MB threshold. Headless work waited or ran on the
MacBook. No timeout or cost limit in a test was changed. Two guard timing
assertions failed on the Acer. The same game code on the MacBook passed
all eleven scenarios with quiet stretches of 0.51, 0.54 and 0.48 ms.

The full arena run reported three failures under load. The court and
stick-fight 99th percentiles exceeded 40 ms, and the style test missed
the 65 ms interval before the one-inch strike. The first recheck
recovered the court and pause but still missed the stick timing. With
unchanged code the isolated stick fight passed at 22.5 ms and the joint
court and styles run passed at 22.8 ms for the court. The six errors
prefixed `Forms:` in the full run are deliberate invalid-input fixtures.

At shutdown the guard-pair fixture logged a resource and two renderer
allocations. Its release-seven log was identical. Load, lobby restore,
courier and fences reported four resources still in use after passing.
The Metal runs reported seven texture handles at exit on both versions.

### Matched images

`tests/look_place.gd -- --only s1-plaza,vincom-dusk,haiau-midnight,lagoon-pier`
on the MacBook, Metal Forward+, 1600 × 900, public assets, same cameras and
hours. Sapphire and Vincom were pixel-identical. At Hải Âu 147 pixels
differed, by at most 10 of 255 per channel. At the lagoon 34 differed by
at most one. No visible change in the four pairs or the additional title,
distant title, customization and opening shots from `look_menu.gd`.
These stills do not establish motion parity.

### Frame sampling

MacBook, `look_place.gd -- --pace --middle`, 2560 × 1440 window at 0.50
scale. Each entry is the median and p95 in milliseconds. The first two
candidate passes were slower than the release-seven samples. The last
candidate pass was faster at all three cameras. The machine was shared
and its one-minute load fell from 8.26 to 4.86 over the last baseline and
candidate pair. This does not establish a change in performance.

| Run in order | Sapphire plaza | Vincom dusk | Lagoon pier |
| --- | --- | --- | --- |
| Release seven | 32.2 / 42.2 | 23.8 / 45.5 | 22.4 / 45.7 |
| Candidate | 34.0 / 92.6 | 26.9 / 78.7 | 35.4 / 53.7 |
| Candidate | 49.8 / 62.2 | 48.4 / 63.9 | 52.4 / 63.2 |
| Release seven | 35.2 / 42.3 | 31.4 / 33.5 | 30.4 / 32.9 |
| Candidate | 26.0 / 26.6 | 21.9 / 22.5 | 21.2 / 21.8 |
| Draw calls in every run | 1,310 | 660 | 817 |

### Handoff

The engine still needs publication by the coordinating team. When its
third round incorporates the five release-seven commits, check that
restoring a peak above `max_stars` also carries the fix from `577f2ebb`.
Recreate the pin if the published commit differs. Keep the current
mission queue, UI, visual and date decisions until the respective trials.

## The third round, 2 January 2027

`5f5f0c42b88ec95d4b3152bb0f735514659a7316` is Atum World's third round and
contains `577f2ebb`. It has most of what Novino used to write into the
engine's shaders as settings that are off until a game asks for them. We
take them over one at a time. Each step is compared with the picture of the
release before, from the 37 cameras in `tests/switch_views.json`.

### What the engine alone needs, with no setting on

- `rig.gd`: the engine's light rig has a moon, a colour balance and a film
  curve of its own now. Ours with the same names went, and ours fills the
  engine's. All of `rig.gd` followed, see *Evening light* below.
- `walls.gd` and `marks.gd`: names that the engine declares itself went, and
  `_cap_wide()` takes one argument more.
- `furniture.gd`: the engine's street lamps read `halo` too, from the same
  table as ours, and drew a second glow round each. They were told 0 as
  long as `halo.gdshader` was ours.

### Walls and shop windows

| Ours until now | The engine's, and where it is turned on |
| --- | --- |
| `shops.gd` (lit rooms behind clear panes, tubes, plain upper walls) | `fronts.shops`, `fronts.upper_walls`, `fronts.trading()` in `finish.gd` |
| `shops.gd`, fields of bleached and damp paint | `fronts.weathered_paint` |
| `shops.gd`, `DULL` (a light without gloss stays out of panes) | `fronts.dull_glass` |
| `shops.gd`, `anka_guest()` and `anka_heads` | `fronts.living_guests`, with `assets/cast/guests/heads.json` |
| `shops.gd`, strips of light by the size of a point | `fronts.calm_strips` |
| `walls.gd` (only the cells that the eye sees, panes that mirror no hidden sky) | `fronts.watched`, `fronts.sparing`, `fronts.occlude_panes` |
| `spill.gdshader` | `anka_spill_reach`, `anka_spill_lift`, `anka_spill_strength` |
| `canyon.gdshader` and its lines in the walls | `environment/canyon.gd`, bound in `shade.gd` |

`walls.gd` stays with 19 lines, because `shopfronts.gd` must speak between
the reading of the records and the first thing drawn from them, and the
engine has no public moment for that.

### Wet streets and the mirror

| Ours until now | The engine's, and where it is turned on |
| --- | --- |
| `mirror.gd`, `mirror.gdshaderinc` | `environment/mirror.gd`, set up in `ground.gd` with `lakes.water_places()` |
| `turf.gd`, film, small puddles and dark wet slabs | `paving.wet_film` in `finish.gd` |
| `mirror.gd`, lines that let a street read the mirror | `paving.mirror`, on the full level only |
| `turf.gd`, streaks of street lamps | `paving.street_lamps()`, told by `ground.gd` |
| `turf.gd`, streaks of cars and scooters | `paving.car_lamps()`, told by `beams.gd` |
| `turf.gd`, `SOAKED` (wet leaves and litter) | `wet` in `roadside/ware.gdshader` |

One line stays ours, and for the cheapest level a second one, see *Evening
light*. With `wet_film` and no `mirror` the engine's pattern
never moves (`float f_turn = 0.0;` in `paving/laid.gdshader`), and streaks
on a wet road were a weave of dots again. Turning `mirror` on for that
would put the mirror's lines into every road of a level that has none.
`turf.ground()` therefore changes that line on `--middle`.

### Skyline, water and shore

| Ours until now | The engine's, and where it is turned on |
| --- | --- |
| `skyline.gd` | `environment/skyline.gd`, called with the same words. In the simple renderer, and so in a browser, `skyline_web.gd` extends it until [wish 06](engine-wishes/06-skyline-in-a-browser.md) is granted |
| `water.gdshader` | `lakes.reflections` in `ground.gd`, `lakes.bind_skyline()`, `lakes.light()` |
| `shore.gdshader` | `lakes.detailed_shore`, `lakes.bind_sand()` |
| `ground.gd`, triangles of each lake for the mirror, and its light loop | `lakes.water_places()`, `lakes.set_water_layer()`, `lakes.light()` |

Water mirrors the glow of the city and the blue hour that stand in the sky,
because the engine's light rig tells both the same.

### Evening light

Atum World had these settings since its third round. They were switched on
after the pin had moved to its fourth, one at a time, and compared from the
22 cameras in `tests/evening_views.json`: day, half past six, night, and
rain at night.

| Ours until now | The engine's, and where it is turned on |
| --- | --- |
| `rig.gd` (white balance, table of exposures, moon, haze, film curve) | the profile of `lighting/light_rig.gd`: `grade`, `air_fog`, `moon_energy`, `night_meter`, `adaptation`, filled in `rig.gd` |
| `sky.gdshader`, `air.gdshaderinc` | `lighting/sky.gdshader` with `city_glow`, `dusk_glow`, `city_way` |
| `shade.gd`, text put into `field.gdshaderinc` for ground, people, cars and plants, and a line of `turf.gd` | `environment/canyon.gd`, bound with `environment/still.gd` by a `Still` of `shade.gd` |
| `halo.gdshader`, and in `furniture.gd` the text put into `pool.gdshader`, the weaker pools in the wet and the count of lamps near the eye | `halo`, `cull_pools`, `wet_pool`, `wet_specular`, `dark_stop` in `night` of `data/furniture.json`, `lamps.damp`, `lamps.wet`, `lamps.exposure_open()` |
| `spray.gd`, `spray.gdshader` | `weather/spray.gd` with `warmup`, set up and moved on by `ground.gd` |
| `beams.gd`, `beams.gdshader` | `roadside/beams.gd`, `step_traffic()` called by `ground.gd` |
| `turf.gd`, lawns and roads on the ground (`GROUND`), blades (`BLADES`), `sward`, `thin` and `rows.gdshaderinc` | `paving.detailed_lawns`, `detailed_roads`, `set_lawns()`, `set_sward()`, `set_lamplit()`, and `lush` of `planting/lawn.gd`, told by `turf.gd` and `finish.gd` |
| `tufts.gd`, `tufts.gdshader` | `planting/tufts.gd`, set up in `finish.gd` |

`lens` stays ours: a number by which a scene opens the camera on a face. The
engine's rig has none. `last_red` is ours too, a red in the west at half past
six that hides behind clouds: a row of `grade` knows the sun and no clouds.

On `--cheap` the ground of a lawn has no worn places and no rows of tufts,
as before. `detailed_lawns` has no switch for them alone, so `PLAIN` in
`turf.gd` takes these lines out of the engine's text for that level.

Crowns, hedges, trunks and the dots in which plants change their form stay
ours: `turf.gd` writes them into the engine's text. They were not part of
this work.

## The fourth round, 2 January 2027

`0191d3ab` is Atum World's `main` after its fourth round and contains
`5f5f0c42`. Nothing under `assets/` differs between the two. Its fight
host, menus, papers and far country are not used here.

- **Far vehicles in paint.** `vehicles/distant.gd` gives the shared
  picture for paint its own single copies. `_reflect()` and `_reflected`
  went from `life.gd`. `_paint_at_speed()` in `finish.gd` stays: the
  engine still asks for a new picture every 1.2 m.
- **Books of blows.** `fighting/book.gd` reads every file in `forms/`, and
  three are new. Two hold our own Wing Chun, bat and broom under the same
  names. `forms.gd` keeps boxing and Muay Thai of that book, as before,
  and adds ours.
- **Hands.** `motions.gd` closes both hands round a bat by itself now,
  before collar bones are at rest. `taught.gd` turns that off
  (`grip: false`), because `Forms.grip()` does it after them.
- **Turns.** A rival who misses their turn now steps aside for 0.85 s. Ours
  try again at once: `fighter_host.gd` takes that wait back.
- **Proof.** Every blow, hit, contact, blend time and rule, and all 146
  clips that are baked for a man and a woman, were written out with both
  engines. All 354 lines are equal. In the town every vehicle that the
  picture for paint can see, 1 to 2 nearer than 25 m and 30 or more beyond
  60 m, stands in it once, and 29 of 34 pictures of our streets are the
  same to the last point.
- **Left as the engine has it.** When all five ways round a player are
  taken, a rival may now come from farther to the side than before.

### What Atum World should know

- `roadside/lamps.gd` reads `halo` from the same table in which a game may
  keep its own. Ours had one, and every lamp glowed twice.
- `paving.wet_film` without `paving.mirror` stands still (`f_turn = 0.0`).
- `fronts.watched` and `mirror.setup()` take a `Camera3D` at its word. In a
  cutscene another camera is looking, and walls are then chosen for the
  wrong one. A node at the camera works, which one has to find out.
- There is no public moment between the reading of the fronts' records and
  the drawing of them, and none for a game's own lines in the paving, whose
  `_shader()` is private.
- `lakes.light()` lets a faint moon lie on the water when none is up. It
  could not be seen in our pictures.
- `fighting/book.gd` reads all of `forms/`. A game cannot choose, and one
  that brings a style of the same name has to take the engine's out again.
- `motions.teach()` closes the hands before a game can put collar bones
  right, unless it is told `grip: false`.
- `turns.gd` has no switch for the rivals who step aside.
- The light rig has no factor for a scene that opens the camera on a face.
  We multiply the exposure after `update_light()`.
- A row of `grade` knows the height of the sun and no clouds, and `city`
  grows under a closed sky. A red in the west has to be taken away by us.
- `detailed_lawns` has no cheaper kind without worn places and rows of
  tufts, and `turf` blades fall together into flat leaves from two metres
  on, because their smaller pictures lose the gaps between them.
- Filled holes in asphalt can be a third darker than the road, with a hard
  edge, and nothing sets how dark.
- `canyon.gd` tells every material by itself. Whoever calls `light()` in
  every frame should do so only when the sun has moved.

## Rounds five through ten (`5561e3a2`), 2 January 2027 (Release Ten)

`5561e3a20358a0b94e2ce9ecef2de5e13e4a67ff` is Atum World's `main` after
rounds five through ten (PRs #153–#160). Zero asset files under `assets/`
changed from `0191d3ab`, so all 27 altered-vehicle source hashes in
`tools/altered/{cars,bikes}.lock.json` remain unchanged and verified.

### Retired Novino stand-ins (net −954 LOC in `game/`, −932 LOC total)

| Retired stand-in | Native upstream replacement | Notes |
| --- | --- | --- |
| `game/place/body.gd` (deleted, −13 LOC) | `reacting/body.gd` `rise()` (round 5, `34d9923d`) | `fighter_host.gd` and `knocks.gd` now preload `addons/anka_world/reacting/body.gd` directly. |
| `game/ui/roll.gd` (deleted, −102 LOC) | `interface/pulled.gd` (round 6, `c9161146`) | `Kit.roll()` uses a 9-line `_Roll` subclass of `interface/pulled.gd` for vertical-only scroll and focus-out release (upstream `pulled.gd` does not yet handle `NOTIFICATION_APPLICATION_FOCUS_OUT`). |
| `game/place/fingers.gd` `COMES`, `CALMS`, `_stretch`/`_unstretch()`, `WIDE`/`LOW` (−24 net LOC) | `touch.show_state(to, {"settles": ...})` & `Screen.fit_points()` / `Screen.unfit()` / `Screen.units()` (round 6, `c9161146`) | `ui/choice.gd` and `ui/bus.gd` remain `CanvasLayer` screens (not `Screen` subclasses), so their local `SETTLES` guards stay. |
| `Web.patch_shader()` `textureQueryLod` & `turf.gd` `BLADES` | `planting/lawn.gdshaderinc` `ANKA_SMALLER` (round 6, `c9161146`) | Removed from `game/web.gd` and `game/place/turf.gd`. |
| `game/place/skyline_web.gd` (deleted, −91 LOC) | `environment/skyline.gd` WebGL 2 `FORMAT_RGH` + `parts = 8` (round 7, `f59263d9`) | `ground.gd` uses `Skyline.new()` directly; `tests/test_skyline.gd` now compares native `parts = 1` vs `parts = 8`. |
| `game/place/rig.gd` duplicate `lens` & `last_red` hack (−12 LOC) | `lighting/light_rig.gd` native `lens` & `behind` clouds (round 7, `f59263d9`) | Moved `last_red` onto `"behind"` of the `sun: -14` row in `game/data/look.json`. |
| `game/place/shade.gd` `_said` dirty-check (−6 net LOC) | `environment/canyon.gd` cheap per-frame `light()` (round 7, `f59263d9`) | Calls `canyon.light(_main.rig)` directly. |
| `game/place/turf.gd` `PLAIN` shader patch (−17 net LOC) | `paving.worn_lawns = false` on `--cheap` (round 7, `f59263d9`) | `STIR` (`f_turn`) remains for `--middle` where `paving.mirror` is false. |
| `Web.mend_fronts()`, `Web.bills_as_calls()`, `walls.gd` `_worded()` | `fronts/front.gdshaderinc` unrolled `anka_bills()` (round 8, `b35a4242`, Wish 09) | `tests/test_web_mend.gd` now verifies upstream `front.gdshaderinc` stays unrolled. |
| `game/place/keep_web.gd` (deleted, −344 LOC) | `interface/keep.gd` native `localStorage` mirror (`atum-keep:`), `window.atumSyncFS`, `erase()`, `sync_status()`, `STORAGE_BLOCKED` (round 8, `b35a4242`, Wish 08) | `game/web.gd` keeps a 15-line 1-time `migrate_keep_storage()` helper copying any pre-Release-10 `novino-keep:` entries to `atum-keep:` without overwriting newer saves. |
| `game/place/web_trim.gd` `WATER_PATCH`, `water()`, `furniture_shadows()`, `grove()`, `lawn_and_tufts()`, `toggle()` (−368 net LOC, 412 → 44 LOC) | Native `lagoon.ripple_octaves` / `sky_rays`, `Spread.lay(..., shadow_mesh, shadow_block)`, `Grove` `variants` / `far_shadows` / `min_shadow_height`, and `lawn.setup()` `radius`/`spacing` + `tufts.setup()` rings (round 8, `b35a4242`, Wish 10) | `web_trim.gd` retains only the 13-line `WebGrove` subclass (used on `Web.simple()` only) and the two low-poly shadow proxy mesh builders (`hut_shadow_mesh`, `lounger_shadow_mesh`). |

### Enabled native features & kept stand-ins

- **Water mirror occlusion:** `ground.gd` now wires `mirror.sight = skyline.sight` right after `mirror.setup(...)` (round 5/6) so the live `--full` planar mirror rests when houses hide the lake.
- **Far vehicles by stretch:** `vehicles/distant.gd` now defaults to `stretch = 80.0` (round 6); `web_traffic.gd:info()` updated to tally active instances across `m.parts`.
- **Web tooling & planting compatibility:** Round 8 `pictures.gd` `packed.json` MD5 fallback, `shelf.js` desktop opt-in (`window.atumWeb = { shelf: true }`, desktop remains on `steady.js` + lazy volumes, mobile uses `shelf.js`), Round 9 `lighten.mjs`, and Round 10 `planting/` sloped-terrain uniforms & `turf.gd` narrow-verge detection all verified compatible with Ocean Park 1's flat lawns (`uneven = false`). Novino does not instantiate `audio/acoustics.gd`.
- **Kept until upstreamed (retired in round 11 below):** `game/place/web_traffic.gd` (Wish 12) and `game/place/web_walls.gd` (Wish 13).

### Verification on `acer-aspire` (Linux, GTX 1650, public cast)

- **Static CI checks (11/11 PASS):** `build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py` (`5561e3a2`), `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`, shell syntax, JS syntax, and `node tests/web_recovery.mjs` (quota recovery + `novino-keep:` → `atum-keep:` migration + multi-volume retry).
- **Headless desktop suites (14/14 PASS via `~/tools/heavy.sh`, `NOVINO_MAC=here`):** `start.gd`, `shops.gd` (5,530 shops, 90/90 signs), `shops.gd -- --cheap`, `test_brands.gd`, `test_story_runtime.gd`, `test_ui.gd`, `test_scenes.gd` (16 shots), `test_bus_ride.gd`, `test_wheels.gd`, `test_sandbox_host.gd -- --spar --court --finish`, `test_touch.gd` (1,635 checks), `test_web_restore.gd`, `test_web_mend.gd`, `test_skyline.gd`.
- **Combined Web build & Chrome WebGL 2 (`~/novino-web-r10/site`, `v-305dc4910128`):**
  - `web_bench.mjs --mode play`: **0 console errors, 0 exceptions, 0 failed requests, `glErr = 0`, `strange = 0`**, `122.74 MB` first visit / `0 B` warm, `258.4 MiB` Title JS heap, `1,046.5 MiB` Title VRAM, `1,680 MiB` fight VRAM, `0.2 ms` max play shader link (`0` pauses ≥ 5 ms), visual inspection clean across all 14 captures.
  - `tests/web_saves.mjs --mode game`: passed 0 ms and 50 ms reloads (`distM: 0`, `hourDiff <= 0.004`, native `atum-keep:`) plus `novino-keep:` → `atum-keep:` one-time migration trial (`ok: true`, 0 errors).
- **Caveats for MacBook M2 verification:** Forward+ Metal visual/frame-time parity (`--full` `mirror.sight` savings, `vehicles/distant.gd` `stretch` 80 vs 160 vs 1e9, private studio cast suites, and macOS `cars.lock.json`/`bikes.lock.json` exact-hash build without `--any`) must still be verified on Minh's MacBook Air M2.

## Round eleven (`cbe50e90`, PR #161), 2–3 January 2027 (Release Ten, Wishes 12 & 13)

`cbe50e90d25aaaf548217c5611080f789af0a9a6` folds our final two browser
performance wishes (**Wish 12** traffic/vehicle shadows/reflections and
**Wish 13** fronts/boards/courts) into Atum World `main` with unchanged
desktop defaults. Zero asset files under `assets/` changed from `5561e3a2`.

### Retired Novino stand-ins (net −1,066 LOC in `game/`; cumulative Release Ten −2,027 LOC in `game/`)

| Retired stand-in | Native upstream replacement | Notes |
| --- | --- | --- |
| `game/place/web_traffic.gd` `PROXY_NAME`, `_sync_ride()`, `step_mirror()`, `_apply_mirror()`, `_orig_*`, `_cuts`, `toggle()`, `info()` (−320 net LOC, +28 / −348) | `streets/ride.gd` `light_shadows`, `vehicles/car.gd` `open()` `mirror_every` / `mirror_across` / `mirror_reach` / `mirror_small`, `surroundings.gd` `min_frames` / `light_change` / `include_paint` | `driving.gd` now sets `ride.light_shadows = true` and passes the mirror throttle options into `ride.setup()` under `Web.simple()` (`life` initializes `fleet` before `driving` in `main.gd`); `web_traffic.gd` retains only non-upstream `fleet`/`around`/`STANDS` distance caps and a 13-line `setup_mirror()` configuring native `Surroundings`. |
| `game/place/web_walls.gd` `FastBoards`/`build_signs()`, `_batch_far_decks()`, `_batch_far_bodies()`, `_batch_far_strips()`, `_batch_courts()`, `trim_late()`, `_query_*`, `_state`, `toggle()`, `breakdown()` (−620 net LOC, +56 / −676) | `fronts/fronts.gd` `far_tile_merge` / `far_body_merge` / `far_shadows` / `move_step` / `turn_dot` / `cull_spare` / `_wid` cache / `shade > 0`, `fronts/boards.gd` `by_hand_scale` / `by_hand_strip_rows`, `roadside/courts.gd` `batch_cell` / `shadow_reach` | `web_walls.gd` now wires native `Fronts` properties in `prepare_fronts()`, exports `courts_budget()` for `furniture.gd` → `courts.setup()`, and retains only non-upstream post-dress `finish` cuts (`finish.near`, wire reach, `_batch_shop_glows`, `_cap_finish_shadows`, `_cap_near_bars`). Batched courts share the `Courts` node origin (uniform `ware.gdshader` shade). |
| `game/place/walls.gd` `WEB_STEP`, `WEB_TURN`, `WEB_SPARE`, `web_hysteresis`, `web_fast_signs`, `_next_wid`, `_mesh_sigs`, `_flat_sig`, `reset_web_cache`, `release_memory`, `_show`, `_moved`, `_gather_spared`, `_lay_spared` (−122 net LOC, +8 / −130) | Native `fronts/fronts.gd` hysteresis & `_wid` cache; native `fronts/boards.gd` GPU-merged strips | `walls.gd` shrinks to 28 lines, keeping only `shopfronts` tuning and a 6-line `_enter_tree`/`_tune_boards` hook setting `by_hand_scale = 0.625` and `by_hand_strip_rows = 30` on `Boards` under `Web.simple()`. |
| `game/place/finish.gd` & `game/web.gd` dead harness/step glue (−15 net LOC combined) | Native `Surroundings` frame/light gating and upstream `Fronts`/`Courts` options | Removed `WebTraffic.step_mirror()` from `finish.step()`, `WebWalls.trim_late()` from `finish.lit()`, and 4 dead harness toggle registrations from `game/web.gd`. |

### Verification on `acer-aspire` (Linux, GTX 1650, public cast)

- **Static CI checks (11/11 PASS):** `build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py` (`cbe50e90`), `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`, shell syntax, JS syntax, and `node tests/web_recovery.mjs`.
- **Headless desktop suites (14/14 PASS via `~/tools/heavy.sh`, `NOVINO_MAC=here`):** `start.gd`, `shops.gd` (full & `--cheap`), `test_brands.gd`, `test_story_runtime.gd`, `test_ui.gd`, `test_scenes.gd` (16 shots), `test_bus_ride.gd`, `test_wheels.gd`, `test_sandbox_host.gd -- --spar --court --finish`, `test_touch.gd` (1,635 checks), `test_web_restore.gd`, `test_web_mend.gd`, `test_skyline.gd`.
- **Combined Web build & Chrome WebGL 2 (`~/novino-web-r10/site`, `v-53492f55e09f`):**
  - `web_bench.mjs --mode play`: **0 console errors, 0 exceptions, 0 failed requests, `glErr = 0`, `strange = 0`**, `122.73 MB` first visit (25 reqs) / `0 B` warm (14 reqs), `48.30 s` cold / `49.18 s` warm boot, **`234.9 MiB` Title JS heap**, **`1,023.7 MiB` Title VRAM**, **`1,675.3 MiB` fight VRAM**, `914/914` precompiled programs, **`0.1 ms` max play shader link (`0` pauses ≥ 5 ms — no `tools/web_programs.json` refresh needed)**. Visual inspection of Title, Day street, Car ride, Lake shore, Shop street, and GizmoPark Lobby Continue confirmed crisp `640×80` Vietnamese shop signs, intact near walls & shadows, clean car paint reflections, and exact `[-610, 0.1, 621]` Continue.
  - `tests/web_saves.mjs --mode game`: passed 0 ms (`distM: 0`, `hourDiff: 0.003`, `atum-keep:user://novino.auto` = 3,852 B) and 50 ms (`distM: 0`, `hourDiff: 0.004`, `hand` & `auto` = 3,852 B each) reloads plus `novino-keep:` → `atum-keep:` one-time migration (`ok: true`, `0` errors/exceptions).
