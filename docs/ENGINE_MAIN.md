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
detail and 141 on plain walls, with 91 distinct strings in total. Those
were 27 in shops and walls together, 54 in turf, five in the paving mirror,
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
