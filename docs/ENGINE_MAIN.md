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
